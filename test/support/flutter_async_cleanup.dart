import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs storage callbacks in Dart's real root Zone while the widget test
/// remains in FakeAsync.
///
/// The runner awaits the callback to completion. waitForRealAsync alternates
/// real Zone turns with FakeAsync frame pumps, so the caller-zone completion
/// can be delivered without leaving a WidgetTester.runAsync callback in flight.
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
  final testZone = Zone.current;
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
    // TaskStorageLock publishes its caller Future in the test's FakeAsync
    // Zone. An ordinary await cannot deliver that completion until the test
    // pumps, while the storage callback itself progresses in Zone.root.
    while (!settled) {
      // Yield to the real event loop BEFORE pumping FakeAsync so native I/O
      // can progress. The storage callback runs in Zone.root and does not hold
      // a WidgetTester.runAsync scope while this pump advances the caller Zone.
      await Zone.root.run(
        () => Future<void>.delayed(const Duration(milliseconds: 16)),
      );
      if (settled) break;
      // Guarded WidgetTester APIs must be invoked in the original test Zone.
      // Awaiting a root-Zone timer can otherwise resume this loop in a different
      // Zone, leaving TestAsyncUtils' guard active when the test binding pumps.
      await testZone.run<Future<void>>(() async {
        // A completed storage Future can schedule a State update only after its
        // caller-Zone continuation is delivered. Explicitly request a frame
        // before pumping so this handshake also progresses when the app has no
        // pending transient frame callback (for example, during initial Home loading).
        tester.binding.scheduleFrame();
        await tester.pump(const Duration(milliseconds: 16));
      });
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

  logPhase('real_zone_enter');
  try {
    // Execute and await the complete storage callback in the real root Zone.
    // Do not return from WidgetTester.runAsync while native work is still in
    // flight: doing so releases the test binding too early and lets a later
    // FakeAsync pump overlap an unfinished guarded operation.
    await Zone.root.run(work);
    logPhase('work_complete');
  } catch (error, stackTrace) {
    logPhase('real_zone_error type=${error.runtimeType} error=$error');
    Error.throwWithStackTrace(error, stackTrace);
  }

  final exception = tester.takeException();
  if (exception != null) {
    logPhase('binding_exception type=${exception.runtimeType} error=$exception');
    Error.throwWithStackTrace(exception, StackTrace.current);
  }
}
