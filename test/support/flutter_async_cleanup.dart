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
Future<void>? _sharedWidgetPump;

/// Starts at most one awaited WidgetTester pump for all concurrent real-async
/// waiters. The pump is created in the owning test Zone and every waiter awaits
/// the same Future, so TestAsyncUtils sees a completed guarded call rather
/// than a detached pump started by a root-zone timer.
Future<void> _pumpSharedWidgetBinding(WidgetTester tester) {
  final current = _sharedWidgetPump;
  if (current != null) return current;

  _fakeAsyncPumpInProgress = true;
  late final Future<void> pump;
  try {
    pump = tester.pump();
  } catch (_) {
    _fakeAsyncPumpInProgress = false;
    rethrow;
  }
  _sharedWidgetPump = pump;

  // Clear shared pump state outside FakeAsync. The pump itself remains
  // awaited by the caller(s) that requested it.
  Zone.root.run(() {
    pump.then<void>(
      (_) {
        if (identical(_sharedWidgetPump, pump)) {
          _sharedWidgetPump = null;
          _fakeAsyncPumpInProgress = false;
        }
      },
      onError: (Object _, StackTrace __) {
        if (identical(_sharedWidgetPump, pump)) {
          _sharedWidgetPump = null;
          _fakeAsyncPumpInProgress = false;
        }
      },
    );
  });
  return pump;
}

/// Awaits a real-async operation while cooperatively pumping FakeAsync.
///
/// Multiple waiters share one awaited WidgetTester pump. Storage work runs in
/// Zone.root and never calls guarded WidgetTester APIs. The runner waits for a
/// current pump to finish before reading the test binding's pending exception.
Future<T> waitForRealAsync<T>(
  WidgetTester tester,
  Future<T> future, {
  required Duration timeout,
  required String operation,
}) async {
  assert(tester.binding is TestWidgetsFlutterBinding);

  var operationCompleted = false;
  var operationFailed = false;
  late T result;
  Object? operationError;
  StackTrace? operationStackTrace;
  final stopwatch = Stopwatch()..start();

  // Observe completion in Zone.root so a synchronous lock completer cannot
  // make progress depend on a FakeAsync microtask that has not been pumped.
  Zone.root.run(() {
    future.then<void>(
      (value) {
        result = value;
        operationCompleted = true;
      },
      onError: (Object error, StackTrace stackTrace) {
        operationError = error;
        operationStackTrace = stackTrace;
        operationFailed = true;
        operationCompleted = true;
      },
    );
  });

  while (true) {
    if (operationCompleted &&
        _activeFlutterAsyncRunners == 0 &&
        _pendingFlutterAsyncRunners == 0 &&
        !_fakeAsyncPumpInProgress) {
      if (operationFailed) {
        Error.throwWithStackTrace(
          operationError ?? StateError('$operation failed without an error'),
          operationStackTrace ?? StackTrace.current,
        );
      }
      return result;
    }

    if (stopwatch.elapsed >= timeout) {
      throw TimeoutException(
        '$operation did not complete within $timeout',
        timeout,
      );
    }

    // Awaited inside this async helper; never start a guarded pump from a
    // detached Zone.root callback. Pumping is safe while storage is active
    // because the storage callback itself is isolated in Zone.root.
    await _pumpSharedWidgetBinding(tester);
  }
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
        // Do not race WidgetTester.takeException against a pump. The pump is
        // owned and awaited by waitForRealAsync; this root-zone delay yields
        // until its cleanup handshake releases the binding.
        while (_fakeAsyncPumpInProgress) {
          await Future<void>.delayed(const Duration(milliseconds: 1));
        }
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
