import 'package:flutter/foundation.dart';
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

int _activeFlutterAsyncRunners = 0;
int _pendingFlutterAsyncRunners = 0;
bool _fakeAsyncPumpInProgress = false;

/// Awaits an operation completed through Flutter's real-async Runner.
///
/// Runner-idle waits use one shared WidgetTester.runAsync boundary. Widget
/// continuations use one shared, explicitly awaited pump. Root-zone timers
/// only start storage callbacks; they never start guarded WidgetTester pumps.
Future<void>? _sharedWidgetPump;
Future<void>? _sharedRunnerIdleWait;
Stopwatch? _sharedRunnerWaitClock;
Duration? _sharedRunnerWaitDeadline;

/// Starts at most one awaited WidgetTester pump for all concurrent waiters.
/// Pumps are created in the owning test Zone and every waiter awaits the same
/// Future, so TestAsyncUtils never sees a detached guarded pump.
Future<void> _pumpSharedWidgetBinding(WidgetTester tester) {
  final current = _sharedWidgetPump;
  if (current != null) return current;

  final runnerWait = _sharedRunnerIdleWait;
  if (runnerWait != null) {
    return runnerWait.then<void>((_) => _pumpSharedWidgetBinding(tester));
  }

  _fakeAsyncPumpInProgress = true;
  late final Future<void> pump;
  try {
    // Advance the FakeAsync clock by the smallest useful interval. A zero-
    // duration pump does not complete 1ms delayed continuations awaited by
    // waitForRealAsync, leaving the waiter stuck even after all storage
    // Runners have drained.
    pump = tester.pump(const Duration(milliseconds: 1)).whenComplete(() {
      if (identical(_sharedWidgetPump, pump)) {
        _sharedWidgetPump = null;
        _fakeAsyncPumpInProgress = false;
      }
    });
  } catch (_) {
    _fakeAsyncPumpInProgress = false;
    rethrow;
  }
  _sharedWidgetPump = pump;
  return pump;
}

/// Waits for the process-local Runner queue to become idle in one shared
/// WidgetTester.runAsync call. Concurrent waiters join the same guarded Future
/// instead of trying to enter runAsync twice.
Future<void> _waitForSharedRunnerIdle(
  WidgetTester tester, {
  required Duration remaining,
}) {
  final currentPump = _sharedWidgetPump;
  if (currentPump != null) {
    return currentPump.then<void>(
      (_) => _waitForSharedRunnerIdle(tester, remaining: remaining),
    );
  }

  final current = _sharedRunnerIdleWait;
  if (current != null) {
    final clock = _sharedRunnerWaitClock!;
    final candidateDeadline = clock.elapsed + remaining;
    final deadline = _sharedRunnerWaitDeadline!;
    if (candidateDeadline < deadline) {
      _sharedRunnerWaitDeadline = candidateDeadline;
    }
    return current;
  }

  final clock = Stopwatch()..start();
  _sharedRunnerWaitClock = clock;
  _sharedRunnerWaitDeadline = remaining;

  final runAsync = tester.runAsync<bool>(() async {
    while (true) {
      while (_activeFlutterAsyncRunners != 0) {
        final deadline = _sharedRunnerWaitDeadline!;
        if (clock.elapsed >= deadline) {
          throw TimeoutException(
            'Active storage Runner did not finish within $deadline',
            deadline,
          );
        }
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }

      // Yield one real-async turn after active work finishes. Do not wait for
      // queued entries here: a pending Runner may require a widget pump before
      // TaskStorageLock can start it.
      await Future<void>.delayed(const Duration(milliseconds: 1));
      if (_activeFlutterAsyncRunners == 0) {
        return true;
      }
    }
  });

  late final Future<void> wait;
  wait = runAsync.then<void>((completed) {
    if (completed != true) {
      final exception = tester.takeException();
      if (exception != null) {
        Error.throwWithStackTrace(exception, StackTrace.current);
      }
      throw StateError('WidgetTester.runAsync did not complete the Runner wait');
    }
  }).whenComplete(() {
    if (identical(_sharedRunnerIdleWait, wait)) {
      _sharedRunnerIdleWait = null;
      _sharedRunnerWaitClock = null;
      _sharedRunnerWaitDeadline = null;
    }
  });
  _sharedRunnerIdleWait = wait;
  return wait;
}

/// Awaits a real-async operation while cooperatively pumping FakeAsync.
/// Runner execution and WidgetTester pumping are deliberately separate:
/// runAsync waits only for active storage work. If work remains queued while no
/// Runner is active, an awaited pump resumes the widget continuation needed to
/// start the next serialized storage operation.
Future<T> waitForRealAsync<T>(
  WidgetTester tester,
  Future<T> future, {
  required Duration timeout,
  required String operation,
}) async {
  var operationCompleted = false;
  var operationFailed = false;
  late T result;
  Object? operationError;
  StackTrace? operationStackTrace;
  final stopwatch = Stopwatch()..start();
  var yieldedRootTurn = false;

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
      final exception = tester.takeException();
      if (exception != null) {
        Error.throwWithStackTrace(exception, StackTrace.current);
      }
      if (operationFailed) {
        Error.throwWithStackTrace(
          operationError ?? StateError('$operation failed without an error'),
          operationStackTrace ?? StackTrace.current,
        );
      }
      return result;
    }

    final remaining = timeout - stopwatch.elapsed;
    if (remaining <= Duration.zero) {
      debugPrintSynchronously(
        'ARVIN_ASYNC_WAIT_TIMEOUT operation=$operation active=$_activeFlutterAsyncRunners pending=$_pendingFlutterAsyncRunners pump=$_fakeAsyncPumpInProgress sharedPump=${_sharedWidgetPump != null} sharedIdleWait=${_sharedRunnerIdleWait != null} yieldedRootTurn=$yieldedRootTurn',
      );
      throw TimeoutException(
        '$operation did not complete within $timeout',
        timeout,
      );
    }

    if (_activeFlutterAsyncRunners != 0) {
      await _waitForSharedRunnerIdle(tester, remaining: remaining);
      yieldedRootTurn = false;
    } else if (_pendingFlutterAsyncRunners != 0 && !yieldedRootTurn) {
      // A pending Runner has been scheduled with a Zone.root timer but has
      // not entered its callback yet. Give the real event loop a turn first;
      // pumping FakeAsync here can starve that timer until the test times out.
      // If the Runner still has not entered after this real turn, the next
      // loop must pump the widget binding rather than repeatedly re-entering
      // runAsync. That pump releases queued widget continuations and lets the
      // deferred Zone.root Timer dispatch the next serialized storage action.
      await _waitForSharedRunnerIdle(tester, remaining: remaining);
      yieldedRootTurn = true;
    } else if (!yieldedRootTurn) {
      // A TaskStorageLock entry may already be queued while its next Runner
      // is deferred to a Zone.root Timer. Give that real event loop one turn
      // before pumping FakeAsync continuations.
      await _waitForSharedRunnerIdle(tester, remaining: remaining);
      yieldedRootTurn = true;
    } else {
      await _pumpSharedWidgetBinding(tester);
      yieldedRootTurn = false;
    }
  }
}
/// Runs storage-only callbacks outside the Flutter FakeAsync zone.
///
/// The callback must not call WidgetTester APIs. It performs native/IO work
/// (SQLite, preferences and file operations) in Zone.root. The coordinator
/// waits for active work through a shared WidgetTester.runAsync boundary, then
/// pumps when queued work needs a widget continuation to start.
Future<void> runFlutterAsyncWithCleanupHandshake(
  WidgetTester tester,
  Future<void> Function() work,
) {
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
