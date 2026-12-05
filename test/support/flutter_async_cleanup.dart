import 'package:flutter/foundation.dart';
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

int _activeFlutterAsyncRunners = 0;
int _pendingFlutterAsyncRunners = 0;
bool _fakeAsyncPumpInProgress = false;

/// Awaits an operation completed through Flutter's real-async Runner.
///
/// The watchdog and scheduler live in Zone.root. No async/await continuation
/// in FakeAsync is used to drive this loop: that continuation itself requires
/// a pump, so awaiting a root Timer here can recreate the exact deadlock this
/// helper is meant to prevent. Pumps are started only when no Runner is queued
/// or active, and their completion is observed from Zone.root.
Future<T> waitForRealAsync<T>(
  WidgetTester tester,
  Future<T> future, {
  required Duration timeout,
  required String operation,
}) {
  assert(tester.binding is TestWidgetsFlutterBinding);
  final callerZone = Zone.current;
  final completion = Completer<T>.sync();
  var operationCompleted = false;
  var operationFailed = false;
  late T result;
  Object? operationError;
  StackTrace? operationStackTrace;
  var pumpInFlight = false;
  var finished = false;
  late final Timer watchdog;

  // Completing a Future awaited by a testWidgets body schedules its
  // continuation in the caller's FakeAsync Zone. That continuation cannot run
  // until the binding pumps again. Do this only after every real-async Runner
  // has released ownership; pumping while a Runner is active causes the
  // TestAsyncUtils guarded-function conflict seen in the CI shards.
  void scheduleCallerContinuationPump() {
    Zone.root.createTimer(Duration.zero, () {
      if (_activeFlutterAsyncRunners != 0 ||
          _pendingFlutterAsyncRunners != 0 ||
          _fakeAsyncPumpInProgress ||
          pumpInFlight) {
        Zone.root.createTimer(
          const Duration(milliseconds: 1),
          scheduleCallerContinuationPump,
        );
        return;
      }

      _fakeAsyncPumpInProgress = true;
      late final Future<void> pump;
      try {
        pump = callerZone.run(() => tester.pump());
      } catch (error, stackTrace) {
        _fakeAsyncPumpInProgress = false;
        callerZone.handleUncaughtError(error, stackTrace);
        return;
      }

      // Observe the pump outside FakeAsync so its release cannot itself wait
      // for another frame. Preserve pump errors in the owning test Zone.
      Zone.root.run(() {
        pump.then<void>(
          (_) {
            _fakeAsyncPumpInProgress = false;
          },
          onError: (Object error, StackTrace stackTrace) {
            _fakeAsyncPumpInProgress = false;
            callerZone.handleUncaughtError(error, stackTrace);
          },
        );
      });
    });
  }

  void completeError(Object error, StackTrace stackTrace) {
    if (finished) return;
    finished = true;
    watchdog.cancel();
    callerZone.run(() {
      if (!completion.isCompleted) {
        completion.completeError(error, stackTrace);
      }
    });
    scheduleCallerContinuationPump();
  }

  void completeSuccess() {
    if (finished) return;
    finished = true;
    watchdog.cancel();
    callerZone.run(() {
      if (!completion.isCompleted) completion.complete(result);
    });
    scheduleCallerContinuationPump();
  }

  late void Function() tick;

  void scheduleTick([Duration delay = Duration.zero]) {
    if (finished) return;
    Zone.root.createTimer(delay, tick);
  }

  tick = () {
    if (finished) return;

    if (operationCompleted &&
        _activeFlutterAsyncRunners == 0 &&
        _pendingFlutterAsyncRunners == 0 &&
        !_fakeAsyncPumpInProgress &&
        !pumpInFlight) {
      if (operationFailed) {
        completeError(
          operationError ?? StateError('$operation failed without an error'),
          operationStackTrace ?? StackTrace.current,
        );
      } else {
        completeSuccess();
      }
      return;
    }

    if (_activeFlutterAsyncRunners == 0 &&
        _pendingFlutterAsyncRunners == 0 &&
        !_fakeAsyncPumpInProgress &&
        !pumpInFlight) {
      _fakeAsyncPumpInProgress = true;
      pumpInFlight = true;
      late final Future<void> pump;
      try {
        pump = callerZone.run(() => tester.pump());
      } catch (error, stackTrace) {
        _fakeAsyncPumpInProgress = false;
        pumpInFlight = false;
        completeError(error, stackTrace);
        return;
      }

      // Register in Zone.root so a completed pump can schedule the next
      // decision without waiting for a FakeAsync continuation.
      Zone.root.run(() {
        pump.then<void>(
          (_) {
            _fakeAsyncPumpInProgress = false;
            pumpInFlight = false;
            scheduleTick();
          },
          onError: (Object error, StackTrace stackTrace) {
            _fakeAsyncPumpInProgress = false;
            pumpInFlight = false;
            completeError(error, stackTrace);
          },
        );
      });
      return;
    }

    scheduleTick(const Duration(milliseconds: 1));
  };

  watchdog = Zone.root.createTimer(timeout, () {
    completeError(
      TimeoutException('$operation did not complete within $timeout', timeout),
      StackTrace.current,
    );
  });

  // Attach operation listeners in Zone.root. The Future may be completed by
  // a synchronous lock completer in FakeAsync; its observer must not depend
  // on another FakeAsync microtask pump to notice that completion.
  Zone.root.run(() {
    future.then<void>(
      (value) {
        result = value;
        operationCompleted = true;
        scheduleTick();
      },
      onError: (Object error, StackTrace stackTrace) {
        operationError = error;
        operationStackTrace = stackTrace;
        operationFailed = true;
        operationCompleted = true;
        scheduleTick();
      },
    );
  });

  scheduleTick();
  return completion.future;
}

/// Runs storage-only callbacks outside the Flutter FakeAsync zone.
///
/// The callback must not call WidgetTester APIs. It performs native/IO work
/// (SQLite, preferences and file operations) in Zone.root, so it does not
/// acquire TestAsyncUtils' runAsync guard while a frame pump is in progress.
/// One real root-zone event-loop turn lets the initiating pumpWidget/tap yield;
/// a queued storage callback can then finish even when a later serialized
/// operation was enqueued by a FakeAsync continuation.
Future<void> runFlutterAsyncWithCleanupHandshake(
  WidgetTester tester,
  Future<void> Function() work,
) {
  final callerZone = Zone.current;
  final completion = Completer<void>();
  _pendingFlutterAsyncRunners++;
  debugPrintSynchronously(
    'ARVIN_ASYNC_RUNNER_DIAG=queued pending=$_pendingFlutterAsyncRunners active=$_activeFlutterAsyncRunners',
  );

  Zone.root.createTimer(Duration.zero, () {
    _pendingFlutterAsyncRunners--;
    _activeFlutterAsyncRunners++;
    debugPrintSynchronously(
      'ARVIN_ASYNC_RUNNER_DIAG=root_zone_work_enter pending=$_pendingFlutterAsyncRunners active=$_activeFlutterAsyncRunners pump=$_fakeAsyncPumpInProgress',
    );

    unawaited(Zone.root.run(() async {
      Object? failure;
      StackTrace? failureStack;
      try {
        await work();
        debugPrintSynchronously('ARVIN_ASYNC_RUNNER_DIAG=work_callback_complete');
        final exception = callerZone.run(tester.takeException);
        if (exception != null) {
          failure = exception;
          failureStack = StackTrace.current;
        }
      } catch (error, stackTrace) {
        failure = error;
        failureStack = stackTrace;
      } finally {
        _activeFlutterAsyncRunners--;
        debugPrintSynchronously(
          'ARVIN_ASYNC_RUNNER_DIAG=root_zone_work_exit pending=$_pendingFlutterAsyncRunners active=$_activeFlutterAsyncRunners',
        );
      }

      if (failure != null) {
        completion.completeError(failure, failureStack!);
      } else {
        completion.complete();
      }
    }));
  });

  return completion.future;
}
