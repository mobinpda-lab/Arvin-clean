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

  void completeError(Object error, StackTrace stackTrace) {
    if (finished) return;
    finished = true;
    watchdog.cancel();
    callerZone.run(() {
      if (!completion.isCompleted) {
        completion.completeError(error, stackTrace);
      }
    });
  }

  void completeSuccess() {
    if (finished) return;
    finished = true;
    watchdog.cancel();
    callerZone.run(() {
      if (!completion.isCompleted) completion.complete(result);
    });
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
        pump = Zone.root.run(() => tester.binding.pump());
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

/// Runs storage callbacks through Flutter's supported real-async boundary.
///
/// The runner is invoked in the captured test Zone, but its completion handler
/// is registered in Zone.root. The active count is released before the lock's
/// Future continuation is pumped in the original FakeAsync Zone.
Future<void> runFlutterAsyncWithCleanupHandshake(
  WidgetTester tester,
  Future<void> Function() work,
) {
  final callerZone = Zone.current;
  final completion = Completer<void>();
  var countedAsActiveRunner = false;
  _pendingFlutterAsyncRunners++;
  debugPrintSynchronously('ARVIN_ASYNC_RUNNER_DIAG=queued pending=$_pendingFlutterAsyncRunners active=$_activeFlutterAsyncRunners');

  void finishSuccess() {
    debugPrintSynchronously('ARVIN_ASYNC_RUNNER_DIAG=finish_success pending=$_pendingFlutterAsyncRunners active=$_activeFlutterAsyncRunners');
    if (countedAsActiveRunner) {
      _activeFlutterAsyncRunners--;
      countedAsActiveRunner = false;
    }
    if (!completion.isCompleted) completion.complete();
  }

  void finishError(Object error, StackTrace stackTrace) {
    debugPrintSynchronously('ARVIN_ASYNC_RUNNER_DIAG=finish_error type=${error.runtimeType} pending=$_pendingFlutterAsyncRunners active=$_activeFlutterAsyncRunners');
    if (countedAsActiveRunner) {
      _activeFlutterAsyncRunners--;
      countedAsActiveRunner = false;
    }
    if (!completion.isCompleted) {
      completion.completeError(error, stackTrace);
    }
  }

  var startLogged = false;
  void startAfterPumpRelease() {
    if (!startLogged) {
      startLogged = true;
      debugPrintSynchronously('ARVIN_ASYNC_RUNNER_DIAG=start_after_pump_release pending=$_pendingFlutterAsyncRunners active=$_activeFlutterAsyncRunners pump=$_fakeAsyncPumpInProgress');
    }
    if (_fakeAsyncPumpInProgress) {
      Zone.root.createTimer(
        const Duration(milliseconds: 1),
        startAfterPumpRelease,
      );
      return;
    }

    // Give pumpWidget/tap and its caller continuation one real event-loop
    // turn to unwind before attempting to acquire runAsync ownership.
    Zone.root.createTimer(Duration.zero, () {
      if (_fakeAsyncPumpInProgress) {
        startAfterPumpRelease();
        return;
      }

      _pendingFlutterAsyncRunners--;
      try {
        callerZone.run(() {
          _activeFlutterAsyncRunners++;
          countedAsActiveRunner = true;

          final runFuture = tester.runAsync<void>(() async {
            debugPrintSynchronously('ARVIN_ASYNC_RUNNER_DIAG=run_async_callback_enter');
            await work();
            debugPrintSynchronously('ARVIN_ASYNC_RUNNER_DIAG=work_callback_complete');
          });
          debugPrintSynchronously('ARVIN_ASYNC_RUNNER_DIAG=run_async_future_returned');
          Zone.root.run(() {
            runFuture.then<void>(
              (_) {
                try {
                  final exception = callerZone.run(tester.takeException);
                  if (exception != null) {
                    finishError(exception, StackTrace.current);
                  } else {
                    finishSuccess();
                  }
                } catch (error, stackTrace) {
                  finishError(error, stackTrace);
                }
              },
              onError: (Object error, StackTrace stackTrace) {
                finishError(error, stackTrace);
              },
            );
          });
        });
      } catch (error, stackTrace) {
        finishError(error, stackTrace);
      }
    });
  }

  startAfterPumpRelease();
  return completion.future;
}
