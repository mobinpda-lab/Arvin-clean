import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

int _activeFlutterAsyncRunners = 0;
bool _fakeAsyncPumpInProgress = false;

/// Awaits an operation that is completed by Flutter's real-async runner.
///
/// The timeout remains a wall-clock watchdog in Zone.root. While native work
/// owns WidgetTester's runAsync boundary, this helper never pumps. Between
/// runner calls it pumps zero-duration frames so async widget continuations
/// queued in FakeAsync can resume and start their next serialized operation.
Future<T> waitForRealAsync<T>(
  WidgetTester tester,
  Future<T> future, {
  required Duration timeout,
  required String operation,
}) async {
  final completion = Completer<T>.sync();
  late final Timer timer;
  timer = Zone.root.createTimer(timeout, () {
    if (completion.isCompleted) return;
    completion.completeError(
      TimeoutException('$operation did not complete within $timeout', timeout),
      StackTrace.current,
    );
  });

  future.then(
    (value) {
      timer.cancel();
      if (!completion.isCompleted) completion.complete(value);
    },
    onError: (Object error, StackTrace stackTrace) {
      timer.cancel();
      if (!completion.isCompleted) {
        completion.completeError(error, stackTrace);
      }
    },
  );

  while (!completion.isCompleted) {
    if (_activeFlutterAsyncRunners == 0 && !_fakeAsyncPumpInProgress) {
      _fakeAsyncPumpInProgress = true;
      try {
        // Flush only FakeAsync continuations. A runner that is requested by
        // one of these continuations waits for this pump to release the test
        // binding before entering tester.runAsync.
        await tester.pump();
      } finally {
        _fakeAsyncPumpInProgress = false;
      }
    }

    if (!completion.isCompleted) {
      await Zone.root.run(
        () => Future<void>.delayed(const Duration(milliseconds: 1)),
      );
    }
  }

  return completion.future;
}

/// Runs storage callbacks through Flutter's supported real-async boundary.
///
/// The runner is invoked in the captured test Zone, but its completion handler
/// is registered in Zone.root. This is important: awaiting runAsync directly
/// from FakeAsync keeps the active-runner counter raised until a FakeAsync
/// continuation runs, while waitForRealAsync deliberately does not pump while
/// that counter is raised. Releasing ownership from the root Zone breaks that
/// cycle; the next wait loop can then pump the caller's continuation safely.
Future<void> runFlutterAsyncWithCleanupHandshake(
  WidgetTester tester,
  Future<void> Function() work,
) {
  final callerZone = Zone.current;
  final completion = Completer<void>();
  var countedAsActiveRunner = false;

  void finishSuccess() {
    if (countedAsActiveRunner) {
      _activeFlutterAsyncRunners--;
      countedAsActiveRunner = false;
    }
    if (!completion.isCompleted) completion.complete();
  }

  void finishError(Object error, StackTrace stackTrace) {
    if (countedAsActiveRunner) {
      _activeFlutterAsyncRunners--;
      countedAsActiveRunner = false;
    }
    if (!completion.isCompleted) {
      completion.completeError(error, stackTrace);
    }
  }

  void startAfterPumpRelease() {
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

      try {
        callerZone.run(() {
          _activeFlutterAsyncRunners++;
          countedAsActiveRunner = true;

          final runFuture = tester.runAsync<void>(() async {
            await work();
          });
          if (runFuture == null) {
            finishError(
              StateError('WidgetTester.runAsync did not start the storage Runner'),
              StackTrace.current,
            );
            return;
          }

          // Register the completion callback in the real root Zone. The
          // callback releases the active count before the lock's Future
          // continuation is pumped in the original FakeAsync Zone.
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
