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
/// The active count lets waitForRealAsync avoid pumping while runAsync owns
/// the binding. If a widget continuation requests another storage operation
/// during a pump, that runner waits until the current pump has unwound.
Future<void> runFlutterAsyncWithCleanupHandshake(
  WidgetTester tester,
  Future<void> Function() work,
) async {
  var countedAsActiveRunner = false;
  try {
    // Do not count a runner as active while it is waiting for the current
    // FakeAsync pump to unwind. waitForRealAsync must remain free to pump the
    // continuation that releases this wait; otherwise both sides can wait
    // forever. Increment only after the handshake has completed.
    // Wait until any FakeAsync pump has unwound, then yield one real
    // event-loop turn. This also lets a pumpWidget/tap that started the
    // storage operation finish before entering WidgetTester.runAsync.
    while (true) {
      while (_fakeAsyncPumpInProgress) {
        await Zone.root.run(
          () => Future<void>.delayed(const Duration(milliseconds: 1)),
        );
      }
      await Zone.root.run(
        () => Future<void>.delayed(Duration.zero),
      );
      if (!_fakeAsyncPumpInProgress) break;
    }

    _activeFlutterAsyncRunners++;
    countedAsActiveRunner = true;
    await tester.runAsync<void>(() async {
      await work();
    });

    final exception = tester.takeException();
    if (exception != null) {
      Error.throwWithStackTrace(exception, StackTrace.current);
    }
  } finally {
    // A runner waiting for the active FakeAsync pump never incremented the
    // counter, so it must not decrement another runner's ownership here.
    if (countedAsActiveRunner) {
      _activeFlutterAsyncRunners--;
    }
  }
}
