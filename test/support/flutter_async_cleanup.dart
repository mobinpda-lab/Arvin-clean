import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

/// Awaits an operation that is completed by Flutter's real-async runner.
///
/// The timeout is driven by Zone.root so it remains a wall-clock watchdog,
/// while the result is delivered to the awaiting test Zone. No WidgetTester
/// frame pump is performed here: pumping while runAsync owns the test binding
/// creates a guarded-function conflict during normal work or teardown.
Future<T> waitForRealAsync<T>(
  WidgetTester tester,
  Future<T> future, {
  required Duration timeout,
  required String operation,
}) {
  // A synchronous completer is deliberate here. TaskStorageLock's injected
  // test runner completes after Flutter's real-async boundary has released
  // the binding. Await continuations must be delivered immediately in their
  // registered caller Zone; scheduling another FakeAsync microtask would
  // require a pump while a storage runner may still own the binding.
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

  return completion.future;
}

/// Runs storage callbacks through Flutter's supported real-async boundary.
///
/// runAsync owns the transition out of FakeAsync and does not return until the
/// callback has settled. TaskStorageLock therefore publishes its caller
/// completion only after the binding has released that ownership. Tests must
/// await the returned storage Future; they must not poll it by calling pump.
Future<void> runFlutterAsyncWithCleanupHandshake(
  WidgetTester tester,
  Future<void> Function() work,
) async {
  await tester.runAsync<void>(() async {
    await work();
  });

  final exception = tester.takeException();
  if (exception != null) {
    Error.throwWithStackTrace(exception, StackTrace.current);
  }
}
