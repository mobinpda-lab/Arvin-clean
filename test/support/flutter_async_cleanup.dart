import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Starts native asynchronous work in WidgetTester.runAsync without holding
/// that runner open until the work completes.
///
/// The lock observes and awaits the callback Future after the Runner returns.
/// This lets waitForRealAsync alternate FakeAsync frame pumps with short real
/// Zone turns, avoiding a busy loop that starves native I/O.
var _cleanupRunSequence = 0;

/// Awaits work completed by a real async Zone while the test body is in
/// FakeAsync. The watchdog uses Zone.root so its duration is wall-clock time,
/// not simulated frames. Each wait iteration yields through a Zone.root timer
/// so native I/O can progress without re-entering WidgetTester.runAsync.
Future<T> waitForRealAsync<T>(
  WidgetTester tester,
  Future<T> future, {
  required Duration timeout,
  required String operation,
}) async {
  var settled = false;
  late T value;
  Object? failure;
  StackTrace? failureStack;
  final timer = Zone.root.createTimer(timeout, () {
    if (settled) return;
    failure = TimeoutException(
      '$operation did not complete within $timeout',
      timeout,
    );
    failureStack = StackTrace.current;
    settled = true;
  });
  future.then(
    (result) {
      if (settled) return;
      value = result;
      settled = true;
    },
    onError: (Object error, StackTrace stackTrace) {
      if (settled) return;
      failure = error;
      failureStack = stackTrace;
      settled = true;
    },
  );
  try {
    // TaskStorageLock completes its caller Future after the native Runner has
    // returned. That completion is queued in Flutter's FakeAsync Zone, so an
    // ordinary await here deadlocks before the caller can pump. Keep pumping
    // the binding while the Runner performs real I/O in runAsync.
    while (!settled) {
      // Yield to the real event loop BEFORE pumping FakeAsync. If the pump is
      // started first, its guarded Future can remain pending while the native
      // runner needs a real-Zone turn to finish the callback/completion chain.
      // That leaves WidgetTester.pump open until the test watchdog fires, and
      // the framework's cleanup pump then reports a Guarded function conflict.
      // The runner has already returned ownership from runAsync; yielding via
      // Zone.root does not re-enter it or overlap its native callback.
      await Zone.root.run(
        () => Future<void>.delayed(const Duration(milliseconds: 16)),
      );
      if (settled) break;
      // A completed storage Future can schedule a State update only after its
      // caller-Zone continuation is delivered. Explicitly request a frame before
      // pumping so this handshake also progresses when the app has no pending
      // transient frame callback (for example, during initial Home loading).
      tester.binding.scheduleFrame();
      await tester.pump(const Duration(milliseconds: 16));
    }
    if (failure != null) {
      Error.throwWithStackTrace(
        failure!,
        failureStack ?? StackTrace.current,
      );
    }
    return value;
  } finally {
    timer.cancel();
  }
}
Future<void> runFlutterAsyncWithCleanupHandshake(
  WidgetTester tester,
  Future<void> Function() work,
) async {
  final runId = ++_cleanupRunSequence;
  void logPhase(String phase) =>
      debugPrintSynchronously('ARVIN_ASYNC_CLEANUP[$runId] $phase');

  logPhase('run_async_enter');
  var started = false;

  try {
    await tester.runAsync(() {
      started = true;
      logPhase('callback_enter');
      logPhase('work_enter');
      // Start the callback in the real async Zone, but do not await it here.
      // TaskStorageLock separately awaits this exact Future after the Runner
      // settles. Returning now allows the caller's wait loop to yield through
      // runAsync between FakeAsync pumps instead of starving this callback.
      final pending = work();
      pending.then<void>(
        (_) => logPhase('work_complete'),
        onError: (Object error, StackTrace stackTrace) {
          logPhase('work_error type=${error.runtimeType} error=$error');
        },
      );
      return Future<void>.value();
    });
    logPhase('run_async_return');
  } catch (error, stackTrace) {
    logPhase('run_async_error type=${error.runtimeType} error=$error');
    Error.throwWithStackTrace(error, stackTrace);
  }

  if (!started) {
    final exception = tester.takeException();
    if (exception != null) {
      Error.throwWithStackTrace(exception, StackTrace.current);
    }
    throw StateError('WidgetTester.runAsync did not start storage work');
  }

  // The Runner deliberately returns before callback completion. The
  // TaskStorageLock owns that Future and waitForRealAsync pumps FakeAsync
  // while yielding real Zone turns until the callback has settled.
  final exception = tester.takeException();
  if (exception != null) {
    logPhase('binding_exception type=${exception.runtimeType} error=$exception');
    Error.throwWithStackTrace(exception, StackTrace.current);
  }
}
