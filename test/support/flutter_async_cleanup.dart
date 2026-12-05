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
}) async {
  assert(tester.binding is TestWidgetsFlutterBinding);

  // The Future must be awaited inside WidgetTester.runAsync. Starting
  // WidgetTester.pump from a Zone.root timer leaves TestAsyncUtils' guard
  // unawaited and can race the binding's own pump. runAsync owns the real
  // asynchronous wait; the test body resumes through Flutter's supported
  // FakeAsync boundary after the callback has settled.
  final result = await tester.runAsync<_RealAsyncResult<T>>(() async {
    final value = await future.timeout(
      timeout,
      onTimeout: () => throw TimeoutException(
        '$operation did not complete within $timeout',
        timeout,
      ),
    );
    return _RealAsyncResult<T>(value);
  });

  if (result == null) {
    final exception = tester.takeException();
    if (exception != null) {
      Error.throwWithStackTrace(exception, StackTrace.current);
    }
    throw StateError(
      '$operation did not return from WidgetTester.runAsync',
    );
  }
  return result.value;
}

class _RealAsyncResult<T> {
  const _RealAsyncResult(this.value);

  final T value;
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
