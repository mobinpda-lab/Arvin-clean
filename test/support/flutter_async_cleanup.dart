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

  final value = await completion.future;
  // Read Flutter's asynchronous test exception only after the storage runner
  // has fully released ownership and no guarded pump is in progress. Calling
  // WidgetTester APIs from the runner's Zone.root callback can overlap an
  // active pump and produce a Guarded function conflict.
  final exception = tester.takeException();
  if (exception != null) {
    Error.throwWithStackTrace(exception, StackTrace.current);
  }
  return value;
}

/// Runs storage callbacks outside the widget test's FakeAsync zone.
///
/// Native SQLite and platform-backed Futures must progress on real async time,
/// but entering WidgetTester.runAsync from a frame pump creates a guarded
/// boundary cycle: the pump awaits the storage Future while runAsync waits for
/// the pump boundary. Zone.root preserves real timers and Future scheduling
/// without re-entering the guarded WidgetTester pump/runAsync APIs.
Future<void> runFlutterAsyncWithCleanupHandshake(
  WidgetTester _tester,
  Future<void> Function() work,
) async {
  var countedAsActiveRunner = false;
  try {
    // Leave FakeAsync before invoking native work, but do not call
    // tester.runAsync: the callback can be requested by a widget continuation
    // while WidgetTester.pump is still active. Waiting for that pump to finish
    // would deadlock; entering runAsync there causes a guarded API conflict.
    _activeFlutterAsyncRunners++;
    countedAsActiveRunner = true;
    await Zone.root.run(work);

    // Do not call WidgetTester APIs from this Zone.root runner. It may finish
    // while WidgetTester.pump is still unwinding; exception collection belongs
    // to waitForRealAsync after the runner has released its ownership.
  } finally {
    // A runner waiting for the active FakeAsync pump never incremented the
    // counter, so it must not decrement another runner's ownership here.
    if (countedAsActiveRunner) {
      _activeFlutterAsyncRunners--;
    }
  }
}
