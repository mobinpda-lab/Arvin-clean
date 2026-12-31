import 'dart:async';
import 'dart:convert';

import 'package:arvin/services/arvin_async_trace.dart';
import 'package:arvin/services/g1_drift_schema.dart';
import 'package:arvin/services/task_storage_lock.dart';
import 'package:drift/native.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/services/project_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/flutter_async_cleanup.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'TaskStore load enters the real-async storage runner before starting trace',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      TaskStorageLock.setWorkRunnerForTesting(
        (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
      );
      addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

      final database = NativeDatabase.memory();
      final store = TaskStore(executor: database);
      final loaded = await waitForRealAsync(
        tester,
        store.load(),
        timeout: const Duration(seconds: 20),
        operation: 'TaskStore.load must complete through the native storage runner',
      );
      expect(loaded, isEmpty);

      await waitForRealAsync(
        tester,
        TaskStorageLock.synchronized<void>(
          () => database.close(),
          operationName: 'task_store.test_close',
        ),
        timeout: const Duration(seconds: 20),
        operation: 'TaskStore test database must close cleanly',
      );
    },
  );

  testWidgets(
    'TaskStorageLock trace writer starts from the root Zone during native I/O',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final writer = _RecordingTraceWriter();
      TaskStorageLock.setTraceForTesting(ArvinAsyncTrace(writer: writer));
      TaskStorageLock.setWorkRunnerForTesting(
        (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
      );
      addTearDown(TaskStorageLock.resetTraceForTesting);
      addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

      final database = NativeDatabase.memory();
      try {
        final rows = await waitForRealAsync(
          tester,
          TaskStorageLock.synchronized(
            () async {
              await database.ensureOpen(G1DriftSchema());
              return database.runSelect('SELECT 1 AS value', const []);
            },
            operationName: 'task_storage_lock.trace_writer_zone',
          ),
          timeout: const Duration(seconds: 20),
          operation: 'Trace writer and native storage must complete without a frame pump',
        );
        expect(rows.single['value'], 1);
        final events = writer.lines
            .map((line) => (jsonDecode(line) as Map<String, dynamic>)['event'])
            .toList(growable: false);
        expect(events, ['START', 'END']);
      } finally {
        await waitForRealAsync(
          tester,
          TaskStorageLock.synchronized<void>(
            () => database.close(),
            operationName: 'task_storage_lock.trace_writer_zone_close',
          ),
          timeout: const Duration(seconds: 20),
          operation: 'Trace writer regression database must close cleanly',
        );
      }
    },
  );

  testWidgets(
    'TaskStorageLock starts consecutive real-async operations without a frame pump',
    (tester) async {
      TaskStorageLock.setWorkRunnerForTesting(
        (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
      );
      addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

      final database = NativeDatabase.memory();
      try {
        final firstRows = await waitForRealAsync(
          tester,
          TaskStorageLock.synchronized(() async {
            await database.ensureOpen(G1DriftSchema());
            return database.runSelect('SELECT 1 AS value', const []);
          }),
          timeout: const Duration(seconds: 20),
          operation: 'First native storage operation must complete',
        );
        expect(firstRows.single['value'], 1);

        // ProjectStore initialization performs another lock operation
        // immediately after schema installation. This must not re-enter
        // WidgetTester's runAsync before the previous ownership is released.
        final secondRows = await waitForRealAsync(
          tester,
          TaskStorageLock.synchronized(
            () => database.runSelect('SELECT 2 AS value', const []),
          ),
          timeout: const Duration(seconds: 20),
          operation: 'Second native storage operation must complete without pump',
        );
        expect(secondRows.single['value'], 2);
      } finally {
        await waitForRealAsync(
          tester,
          TaskStorageLock.synchronized<void>(
            () => database.close(),
            operationName: 'task_storage_lock.test_close_consecutive',
          ),
          timeout: const Duration(seconds: 20),
          operation: 'Consecutive storage test database must close cleanly',
        );
      }
    },
  );

  testWidgets(
    'ProjectStore initialization completes sequential storage phases without a frame pump',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      TaskStorageLock.setWorkRunnerForTesting(
        (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
      );
      addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

      final database = NativeDatabase.memory();
      final store = ProjectStore(executor: database);
      try {
        final projects = await waitForRealAsync(
          tester,
          store.load(),
          timeout: const Duration(seconds: 20),
          operation:
              'ProjectStore initialization must complete across serialized storage phases',
        );
        expect(projects, isEmpty);
      } finally {
        await waitForRealAsync(
          tester,
          TaskStorageLock.synchronized<void>(
            () => database.close(),
            operationName: 'project_store.test_close_sequential_phases',
          ),
          timeout: const Duration(seconds: 20),
          operation: 'ProjectStore test database must close cleanly',
        );
      }
    },
  );

  test('uses the requested operation name in storage trace events', () async {
    final writer = _FailingTraceWriter(
      failEvent: 'NEVER',
      error: StateError('unused trace failure'),
      stackTrace: StackTrace.current,
    );
    TaskStorageLock.setTraceForTesting(ArvinAsyncTrace(writer: writer));
    addTearDown(TaskStorageLock.resetTraceForTesting);

    await TaskStorageLock.synchronized<void>(
      () async {},
      operationName: 'center_store.load',
    );

    expect(writer.operationNames, ['center_store.load', 'center_store.load']);
  });

  test('serializes queued actions in FIFO order', () async {
    final order = <int>[];
    final firstStarted = Completer<void>();
    final releaseFirst = Completer<void>();

    final first = TaskStorageLock.synchronized<void>(() async {
      order.add(1);
      firstStarted.complete();
      await releaseFirst.future;
      order.add(2);
    });
    final second = TaskStorageLock.synchronized<void>(() async {
      order.add(3);
    });

    await firstStarted.future;
    expect(order, [1]);
    releaseFirst.complete();
    await Future.wait([first, second]);
    expect(order, [1, 2, 3]);
  });

  test('propagates action failures and continues draining the queue', () async {
    var secondActionCompleted = false;

    final failed = TaskStorageLock.synchronized<void>(() async {
      throw StateError('expected storage failure');
    });
    final next = TaskStorageLock.synchronized<void>(() async {
      secondActionCompleted = true;
    });

    await expectLater(failed, throwsA(isA<StateError>()));
    await next;
    expect(secondActionCompleted, isTrue);
  });

  test('preserves the original Action error and StackTrace', () async {
    final actionError = StateError('original action failure');
    final actionStack = StackTrace.current;

    Object? caught;
    StackTrace? caughtStack;
    try {
      await TaskStorageLock.synchronized<void>(() async {
        Error.throwWithStackTrace(actionError, actionStack);
      });
    } catch (error, stackTrace) {
      caught = error;
      caughtStack = stackTrace;
    }

    expect(identical(caught, actionError), isTrue);
    expect(identical(caughtStack, actionStack), isTrue);
  });

  test('fails when Runner exits before invoking Action', () async {
    final runnerError = StateError('runner failed before callback');
    final runnerStack = StackTrace.current;
    var actionCount = 0;
    TaskStorageLock.setWorkRunnerForTesting((_) async {
      Error.throwWithStackTrace(runnerError, runnerStack);
    });
    addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

    Object? caught;
    StackTrace? caughtStack;
    try {
      await TaskStorageLock.synchronized<void>(() async {
        actionCount += 1;
      });
    } catch (error, stackTrace) {
      caught = error;
      caughtStack = stackTrace;
    }

    expect(identical(caught, runnerError), isTrue);
    expect(identical(caughtStack, runnerStack), isTrue);
    expect(actionCount, 0);
  });

  test('Trace START fallback succeeds but original writer failure remains visible',
      () async {
    final startError = StateError('trace START failed');
    final startStack = StackTrace.current;
    final writer = _FailingTraceWriter(
      failEvent: 'START',
      error: startError,
      stackTrace: startStack,
    );
    TaskStorageLock.setTraceForTesting(ArvinAsyncTrace(writer: writer));
    addTearDown(TaskStorageLock.resetTraceForTesting);

    var runnerCount = 0;
    var actionCount = 0;
    TaskStorageLock.setWorkRunnerForTesting((work) async {
      runnerCount += 1;
      await work();
    });
    addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

    Object? caught;
    StackTrace? caughtStack;
    try {
      await TaskStorageLock.synchronized<void>(() async {
        actionCount += 1;
      });
    } catch (error, stackTrace) {
      caught = error;
      caughtStack = stackTrace;
    }

    expect(runnerCount, 1);
    expect(actionCount, 1);
    expect(identical(caught, startError), isTrue);
    expect(identical(caughtStack, startStack), isTrue);
    expect(writer.events, ['START']);
  });

  test('awaits the callback Future even when Runner does not await it', () async {
    final actionStarted = Completer<void>();
    final releaseAction = Completer<void>();
    TaskStorageLock.setWorkRunnerForTesting((work) async {
      unawaited(work());
    });
    addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

    final operation = TaskStorageLock.synchronized<void>(() async {
      actionStarted.complete();
      await releaseAction.future;
    });
    await actionStarted.future;

    var completed = false;
    operation.then((_) => completed = true);
    await Future<void>.delayed(Duration.zero);
    expect(completed, isFalse);

    releaseAction.complete();
    await operation;
    expect(completed, isTrue);
  });

  test('synchronized completes only after the work runner releases', () async {
    final runnerStarted = Completer<void>();
    final releaseRunner = Completer<void>();
    TaskStorageLock.setWorkRunnerForTesting((work) async {
      runnerStarted.complete();
      await work();
      await releaseRunner.future;
    });
    addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

    final operation = TaskStorageLock.synchronized<int>(() async => 42);
    await runnerStarted.future;

    var completed = false;
    operation.then((_) => completed = true);
    await Future<void>.delayed(Duration.zero);
    expect(completed, isFalse);

    releaseRunner.complete();
    expect(await operation, 42);
  });

  test('propagates Runner release failure without repeating the Action', () async {
    var actionCount = 0;
    TaskStorageLock.setWorkRunnerForTesting((work) async {
      await work();
      throw StateError('runner release failed');
    });
    addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

    final operation = TaskStorageLock.synchronized<void>(() async {
      actionCount += 1;
    });

    await expectLater(operation, throwsA(isA<StateError>()));
    expect(actionCount, 1);
  });

  test('does not repeat Action when Trace END fails', () async {
    final endError = StateError('trace END failed');
    final endStack = StackTrace.current;
    final writer = _FailingTraceWriter(
      failEvent: 'END',
      error: endError,
      stackTrace: endStack,
    );
    TaskStorageLock.setTraceForTesting(ArvinAsyncTrace(writer: writer));
    addTearDown(TaskStorageLock.resetTraceForTesting);

    var actionCount = 0;
    Object? caught;
    StackTrace? caughtStack;
    try {
      await TaskStorageLock.synchronized<void>(() async {
        actionCount += 1;
      });
    } catch (error, stackTrace) {
      caught = error;
      caughtStack = stackTrace;
    }

    expect(actionCount, 1);
    expect(identical(caught, endError), isTrue);
    expect(identical(caughtStack, endStack), isTrue);
    expect(writer.events, ['START', 'END', 'ERROR']);
  });

  test('executes an Action at most once if a Runner invokes its callback twice',
      () async {
    var actionCount = 0;
    TaskStorageLock.setWorkRunnerForTesting((work) async {
      await work();
      await work();
    });
    addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

    final operation = TaskStorageLock.synchronized<void>(() async {
      actionCount += 1;
    });

    await expectLater(operation, throwsA(isA<StateError>()));
    expect(actionCount, 1);
  });

  testWidgets(
    'TaskStorageLock isolates native I/O and preserves trace context',
    (tester) async {
      TaskStorageLock.setWorkRunnerForTesting(
        (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
      );
      addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

      final database = NativeDatabase.memory();
      final completed = Completer<void>();

      Future<T> pumpStorage<T>(Future<T> Function() operation) async {
        final value = await waitForRealAsync(
          tester,
          operation(),
          timeout: const Duration(seconds: 20),
          operation: 'TaskStorageLock native I/O operation',
        );
        await tester.pump();
        return value;
      }

      Zone? callerZone;
      Zone? storageZone;
      String? parentOperationId;
      String? parentCorrelationId;
      String? storageOperationId;
      String? storageParentOperationId;
      String? storageCorrelationId;
      Object? storageQueryValue;

      final operation = arvinAsyncTrace.run<void>(
        operationName: 'task.storage_lock.test_parent',
        operation: () async {
          callerZone = Zone.current;
          parentOperationId = arvinAsyncTrace.currentOperationId;
          parentCorrelationId = arvinAsyncTrace.currentCorrelationId;

          await TaskStorageLock.synchronized<void>(() async {
            storageZone = Zone.current;
            storageOperationId = arvinAsyncTrace.currentOperationId;
            storageParentOperationId =
                arvinAsyncTrace.currentParentOperationId;
            storageCorrelationId = arvinAsyncTrace.currentCorrelationId;

            await database.ensureOpen(G1DriftSchema());
            final rows = await database.runSelect(
              'SELECT 1 AS value',
              const [],
            );
            storageQueryValue = rows.single['value'];
          });
        },
      );
      operation.then(
        (_) {
          if (!completed.isCompleted) completed.complete();
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!completed.isCompleted) {
            completed.completeError(error, stackTrace);
          }
        },
      );

      try {
        await waitForRealAsync(
          tester,
          completed.future,
          timeout: const Duration(seconds: 20),
          operation: 'TaskStorageLock did not complete NativeDatabase I/O outside the caller Zone',
        );
        await tester.pump();

        expect(storageQueryValue, 1);
        expect(storageZone, isNot(same(callerZone)));
        expect(parentOperationId, isNotNull);
        expect(parentCorrelationId, isNotNull);
        expect(storageOperationId, isNotNull);
        expect(storageOperationId, isNot(parentOperationId));
        expect(storageParentOperationId, parentOperationId);
        expect(storageCorrelationId, parentCorrelationId);

        // A second lock operation must enter a fresh runAsync only after
        // Flutter has released the first runAsync ownership.
        final sequentialRows = await pumpStorage(
          () => TaskStorageLock.synchronized(
            () => database.runSelect('SELECT 2 AS value', const []),
          ),
        );
        expect(sequentialRows.single['value'], 2);

        // Repeat native open → SQL → close cycles to prove cleanup is stable,
        // not a one-off success caused by the first executor's lifecycle.
        for (var cycle = 0; cycle < 3; cycle++) {
          final repeatedDatabase = NativeDatabase.memory();
          try {
            final repeatedRows = await pumpStorage(
              () => TaskStorageLock.synchronized(
                () async {
                  await repeatedDatabase.ensureOpen(G1DriftSchema());
                  return repeatedDatabase.runSelect(
                    'SELECT ? AS value',
                    <Object?>[cycle],
                  );
                },
              ),
            );
            expect(repeatedRows.single['value'], cycle);
          } finally {
            await pumpStorage(
              () => TaskStorageLock.synchronized<void>(
                () => repeatedDatabase.close(),
                operationName: 'task_storage_lock.test_close_repeated',
              ),
            );
          }
        }
      } finally {
        await pumpStorage(
          () => TaskStorageLock.synchronized<void>(
            () => database.close(),
            operationName: 'task_storage_lock.test_close_primary',
          ),
        );
      }
    },
  );
}

class _RecordingTraceWriter implements ArvinJsonlTraceWriter {
  final List<String> lines = <String>[];

  @override
  Future<void> writeLine(String line) async {
    lines.add(line);
  }

  @override
  Future<void> flush() async {}

  @override
  Future<void> close() async {}
}

class _FailingTraceWriter implements ArvinJsonlTraceWriter {
  _FailingTraceWriter({
    required this.failEvent,
    required this.error,
    required this.stackTrace,
  });

  final String failEvent;
  final Object error;
  final StackTrace stackTrace;
  final List<String> events = [];
  final List<String> operationNames = [];

  @override
  Future<void> writeLine(String line) async {
    final event = jsonDecode(line) as Map<String, dynamic>;
    final type = event['event'] as String;
    events.add(type);
    operationNames.add(event['operation_name'] as String);
    if (type == failEvent) {
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  @override
  Future<void> flush() async {}

  @override
  Future<void> close() async {}
}
