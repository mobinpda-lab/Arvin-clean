import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:collection';

import 'arvin_async_trace.dart';

/// A Runner must complete only after its execution ownership is released.
/// The lock separately awaits the callback Future, including for runners that
/// return before observing the callback's completion.
typedef TaskStorageWorkRunner = Future<void> Function(
  Future<void> Function() work,
);

/// Retains a storage/trace operation failure and a distinct Runner failure.
class TaskStorageLockDualFailure implements Exception {
  const TaskStorageLockDualFailure({
    required this.operationError,
    required this.operationStackTrace,
    required this.runnerError,
    required this.runnerStackTrace,
  });

  final Object operationError;
  final StackTrace operationStackTrace;
  final Object runnerError;
  final StackTrace runnerStackTrace;

  @override
  String toString() =>
      'Storage operation failed: $operationError; Runner failed: $runnerError';
}

/// Process-local serialization boundary for canonical TaskStore operations.
class TaskStorageLock {
  TaskStorageLock._();

  static final Queue<_TaskStorageLockEntry> _queue =
      Queue<_TaskStorageLockEntry>();
  static bool _running = false;
  static TaskStorageWorkRunner _workRunner = _runInCallerZone;
  // Widget tests execute storage callbacks through a real-async runner while
  // their caller remains in FakeAsync. Delivering the lock's terminal callback
  // through that FakeAsync microtask queue requires a frame pump, which cannot
  // run while the native runner owns the test binding. Test-only synchronous
  // delivery preserves the caller Zone without changing production semantics.
  static bool _synchronousCompletionForTesting = false;
  static ArvinAsyncTrace _trace = arvinAsyncTrace;

  static Future<void> _runInCallerZone(Future<void> Function() work) => work();

  /// Overrides storage execution for widget tests using Flutter FakeAsync.
  ///
  /// Production callers keep the default caller-Zone behavior.
  static void setWorkRunnerForTesting(TaskStorageWorkRunner runner) {
    _workRunner = runner;
    _synchronousCompletionForTesting = true;
    debugPrintSynchronously('ARVIN_STORAGE_LOCK_DIAG=runner_installed');
  }

  static void resetWorkRunnerForTesting() {
    _workRunner = _runInCallerZone;
    _synchronousCompletionForTesting = false;
  }

  /// Injects a trace instance so START/END writer failures can be tested
  /// without mutating the process-wide production trace writer.
  static void setTraceForTesting(ArvinAsyncTrace trace) {
    _trace = trace;
  }

  static void resetTraceForTesting() {
    _trace = arvinAsyncTrace;
  }

  static Future<T> synchronized<T>(
    Future<T> Function() action, {
    String operationName = 'task.storage_lock.owner',
  }) {
    final synchronousCompletionForTesting = _synchronousCompletionForTesting;
    final completer = synchronousCompletionForTesting
        ? Completer<T>.sync()
        : Completer<T>();
    final zone = Zone.current;
    Object? completionError;
    StackTrace? completionStackTrace;
    late T actionResult;
    var actionStarted = false;
    final runner = _workRunner;
    final trace = _trace;
    final parentOperationId = trace.currentOperationId;
    final correlationId = trace.currentCorrelationId;

    _queue.add(
      _TaskStorageLockEntry(
        zone: zone,
        synchronousCompletionForTesting: synchronousCompletionForTesting,
        run: () async {
          Object? traceStartError;
          StackTrace? traceStartStackTrace;
          Object? callbackError;
          StackTrace? callbackStackTrace;
          Object? runnerError;
          StackTrace? runnerStackTrace;
          Object? duplicateInvocationError;
          StackTrace? duplicateInvocationStackTrace;
          Future<void>? callbackFuture;
          var runnerSettled = false;

          Future<void> executeAction() async {
            if (actionStarted) {
              throw StateError('Storage Runner invoked one Action more than once');
            }
            actionStarted = true;
            actionResult = await action();
          }

          Future<void> runTracedAction() async {
            try {
              await trace.run<void>(
                operationName: operationName,
                parentOperationId: parentOperationId,
                correlationId: correlationId,
                operation: executeAction,
              );
            } catch (error, stackTrace) {
              if (actionStarted) {
                // Action, trace END, and trace ERROR failures are terminal.
                // Never execute an action again after it has started.
                Error.throwWithStackTrace(error, stackTrace);
              }

              // Only a failure before Action start can be a trace START
              // failure. Run the fallback inside this same Runner callback;
              // starting a second runAsync here can re-enter the test binding.
              traceStartError = error;
              traceStartStackTrace = stackTrace;
              try {
                await executeAction();
              } catch (actionError, actionStackTrace) {
                Error.throwWithStackTrace(
                  ArvinTraceDualFailure(
                    productError: actionError,
                    productStackTrace: actionStackTrace,
                    writerError: error,
                    writerStackTrace: stackTrace,
                  ),
                  actionStackTrace,
                );
              }
            }
          }

          Future<void> invokeWork() {
            if (runnerSettled || callbackFuture != null) {
              final error = StateError(
                runnerSettled
                    ? 'Storage Runner invoked Action after completing'
                    : 'Storage Runner invoked one Action more than once',
              );
              duplicateInvocationError ??= error;
              duplicateInvocationStackTrace ??= StackTrace.current;
              // The lock reports the duplicate after Runner settles. Returning
              // a successful Future here avoids an unobserved async error when
              // a defective Runner ignores the duplicate callback Future.
              return Future<void>.value();
            }
            callbackFuture = runTracedAction();
            return callbackFuture!;
          }

          try {
            try {
              await runner(invokeWork);
            } catch (error, stackTrace) {
              runnerError = error;
              runnerStackTrace = stackTrace;
            } finally {
              runnerSettled = true;
            }

            // Some injected runners return before awaiting the callback they
            // were given. The callback Future is part of the lock contract and
            // must settle before the caller can observe completion.
            final work = callbackFuture;
            if (work != null) {
              try {
                await work;
              } catch (error, stackTrace) {
                callbackError = error;
                callbackStackTrace = stackTrace;
              }
            }

            if (duplicateInvocationError != null && callbackError == null) {
              callbackError = duplicateInvocationError;
              callbackStackTrace = duplicateInvocationStackTrace;
            }

            if (work == null && runnerError == null) {
              callbackError = StateError(
                'Storage Runner completed without invoking Action',
              );
              callbackStackTrace = StackTrace.current;
            }

            if (callbackError != null && runnerError != null &&
                !identical(callbackError, runnerError)) {
              throw TaskStorageLockDualFailure(
                operationError: callbackError,
                operationStackTrace: callbackStackTrace ?? StackTrace.current,
                runnerError: runnerError,
                runnerStackTrace: runnerStackTrace ?? StackTrace.current,
              );
            }
            if (callbackError != null) {
              Error.throwWithStackTrace(
                callbackError,
                callbackStackTrace ?? StackTrace.current,
              );
            }
            // Snapshot closure-mutated nullable fields into final locals so
            // Dart can promote them without redundant non-null assertions.
            final startError = traceStartError;
            final startStack = traceStartStackTrace;
            final runError = runnerError;
            final runStack = runnerStackTrace;
            if (startError != null && runError != null) {
              throw TaskStorageLockDualFailure(
                operationError: startError,
                operationStackTrace: startStack ?? StackTrace.current,
                runnerError: runError,
                runnerStackTrace: runStack ?? StackTrace.current,
              );
            }
            if (startError != null) {
              Error.throwWithStackTrace(
                startError,
                startStack ?? StackTrace.current,
              );
            }
            if (runError != null) {
              Error.throwWithStackTrace(
                runError,
                runStack ?? StackTrace.current,
              );
            }
          } catch (error, stackTrace) {
            completionError = error;
            completionStackTrace = stackTrace;
          }
        },
        complete: () {
          if (completer.isCompleted) return;
          if (completionError != null) {
            completer.completeError(
              completionError!,
              completionStackTrace ?? StackTrace.current,
            );
          } else if (actionStarted) {
            completer.complete(actionResult);
          } else {
            completer.completeError(
              StateError('Storage Runner completed without executing Action'),
              StackTrace.current,
            );
          }
        },
        fail: (Object error, StackTrace stackTrace) {
          completionError = error;
          completionStackTrace = stackTrace;
        },
      ),
    );
    _drain();
    return completer.future;
  }

  static void _drain() {
    if (_synchronousCompletionForTesting) {
      debugPrintSynchronously('ARVIN_STORAGE_LOCK_DIAG=drain running=$_running queued=${_queue.length}');
    }
    if (_running || _queue.isEmpty) return;

    _running = true;
    if (_synchronousCompletionForTesting) {
      debugPrintSynchronously('ARVIN_STORAGE_LOCK_DIAG=entry_started queued=${_queue.length}');
    }
    final entry = _queue.removeFirst();
    final work = entry.zone.run(entry.run);

    void scheduleNextEntry() {
      if (entry.synchronousCompletionForTesting) {
        // A microtask can run before WidgetTester's runAsync Future has fully
        // unwound and released its guarded ownership. Start the next test Runner
        // on the next real event-loop turn; production keeps microtask latency.
        Zone.root.createTimer(Duration.zero, _drain);
      } else {
        Zone.root.scheduleMicrotask(_drain);
      }
    }

    void completeEntry() {
      // Keep the queue owned while synchronous Completer listeners run.
      // A listener may enqueue the next storage operation immediately; if
      // _running is cleared first, _drain can re-enter WidgetTester's runAsync
      // before this completion stack has unwound.
      try {
        entry.complete();
      } finally {
        _running = false;
        if (_synchronousCompletionForTesting) {
          debugPrintSynchronously('ARVIN_STORAGE_LOCK_DIAG=entry_completed queued=${_queue.length}');
        }
        // Defer the next Runner until this completion callback has unwound.
        // Flutter's runAsync boundary must not be re-entered from the
        // previous Runner's completion stack.
        scheduleNextEntry();
      }
    }

    void failEntry(Object error, StackTrace stackTrace) {
      // Match the success path: synchronous failure listeners must not start
      // another runner re-entrantly while this queue entry is completing.
      try {
        entry.fail(error, stackTrace);
        entry.complete();
      } finally {
        _running = false;
        if (_synchronousCompletionForTesting) {
          debugPrintSynchronously('ARVIN_STORAGE_LOCK_DIAG=entry_failed queued=${_queue.length}');
        }
        // Defer the next Runner until this completion callback has unwound.
        // Flutter's runAsync boundary must not be re-entered from the
        // previous Runner's completion stack.
        scheduleNextEntry();
      }
    }

    if (entry.synchronousCompletionForTesting) {
      // The callback itself must not be queued in the caller's FakeAsync Zone:
      // that queue is intentionally frozen while a real-async runner is active.
      // The synchronous test Completer then delivers to listeners in their
      // original Zones without requiring a guarded WidgetTester.pump().
      Zone.root.run(() {
        work.then<void>(
          (_) => completeEntry(),
          onError: failEntry,
        );
      });
    } else {
      work.then<void>(
        (_) => completeEntry(),
        onError: failEntry,
      );
    }
  }
}

class _TaskStorageLockEntry {
  const _TaskStorageLockEntry({
    required this.zone,
    required this.synchronousCompletionForTesting,
    required this.run,
    required this.complete,
    required this.fail,
  });

  final Zone zone;
  final bool synchronousCompletionForTesting;
  final Future<void> Function() run;
  final void Function() complete;
  final void Function(Object error, StackTrace stackTrace) fail;
}
