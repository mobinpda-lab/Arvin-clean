import 'dart:async';

import 'package:arvin/services/center_store.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/services/task_storage_lock.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'flutter_async_cleanup.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'TaskStorageLock completes through Flutter real-async boundary',
    (tester) async {
      TaskStorageLock.setWorkRunnerForTesting(
        (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
      );
      addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

      final result = await waitForRealAsync(
        tester,
        TaskStorageLock.synchronized<int>(() async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return 42;
        }),
        timeout: const Duration(seconds: 2),
        operation: 'TaskStorageLock real async regression',
      );

      expect(result, 42);
    },
  );

  testWidgets(
    'waitForRealAsync resumes widget continuations between serialized storage operations',
    (tester) async {
      TaskStorageLock.setWorkRunnerForTesting(
        (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
      );
      addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

      final completed = Completer<void>();
      var completedOperations = 0;

      Future<void> startWidgetAsyncFlow() async {
        await TaskStorageLock.synchronized<void>(() async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        });
        completedOperations++;

        await TaskStorageLock.synchronized<void>(() async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        });
        completedOperations++;
        completed.complete();
      }

      unawaited(startWidgetAsyncFlow());

      await waitForRealAsync(
        tester,
        completed.future,
        timeout: const Duration(seconds: 2),
        operation: 'Widget continuation after sequential storage handoffs',
      );

      expect(completedOperations, 2);
    },
  );

  testWidgets(
    'TaskStorageLock does not re-enter runAsync from synchronous completion listeners',
    (tester) async {
      var completionListenerActive = false;
      var runnerReenteredDuringCompletion = false;

      TaskStorageLock.setWorkRunnerForTesting((work) async {
        if (completionListenerActive) runnerReenteredDuringCompletion = true;
        await runFlutterAsyncWithCleanupHandshake(tester, work);
      });
      addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

      final first = TaskStorageLock.synchronized<int>(() async => 41);
      final second = first.then((value) {
        completionListenerActive = true;
        // The lock must defer its next Runner until after this completion
        // callback unwinds. This earlier microtask clears the guard before a
        // correctly deferred queue drain, but not before a synchronous drain.
        Zone.root.scheduleMicrotask(() {
          completionListenerActive = false;
        });
        return TaskStorageLock.synchronized<int>(() async => value + 1);
      });

      final result = await waitForRealAsync(
        tester,
        second,
        timeout: const Duration(seconds: 2),
        operation: 'TaskStorageLock completion-listener queue handoff',
      );

      expect(result, 42);
      expect(runnerReenteredDuringCompletion, isFalse);
    },
  );

  testWidgets(
    'TaskStorageLock serializes a queued second action without overlapping runAsync',
    (tester) async {
      TaskStorageLock.setWorkRunnerForTesting(
        (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
      );
      addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

      // Enqueue both operations before awaiting either one. The second action
      // must remain queued until the first runner has fully released runAsync.
      final first = TaskStorageLock.synchronized<int>(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return 42;
      });
      final second = TaskStorageLock.synchronized<int>(() async => 43);

      final results = await waitForRealAsync(
        tester,
        Future.wait<int>([first, second]),
        timeout: const Duration(seconds: 2),
        operation: 'TaskStorageLock queued actions',
      );

      expect(results, [42, 43]);
    },
    timeout: const Timeout(Duration(seconds: 8)),
  );

  testWidgets(
    'storage started from initState waits until pumpWidget releases the binding',
    (tester) async {
      TaskStorageLock.setWorkRunnerForTesting(
        (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
      );
      addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

      final completed = Completer<void>();
      await tester.pumpWidget(_StorageStartedInInitState(completed: completed));

      await waitForRealAsync(
        tester,
        completed.future,
        timeout: const Duration(seconds: 2),
        operation: 'Storage started during pumpWidget must complete after pump release',
      );

      print('ARVIN_HOME_HANDOFF=test_body_completed');
      expect(completed.isCompleted, isTrue);
    },
  );


  testWidgets(
    'Home-style concurrent store bootstrap pumps queued Runner work',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await CenterStore.resetTestDatabase();
      TaskStorageLock.setWorkRunnerForTesting(
        (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
      );
      // addTearDown callbacks run in reverse registration order. Close the
      // shared database while the real-async test Runner is still installed.
      addTearDown(() {
        print('ARVIN_HOME_HANDOFF=runner_reset_started');
        TaskStorageLock.resetWorkRunnerForTesting();
        print('ARVIN_HOME_HANDOFF=runner_reset_completed');
      });
      addTearDown(() async {
        print('ARVIN_HOME_HANDOFF=database_cleanup_started');
        await CenterStore.resetTestDatabase();
        print('ARVIN_HOME_HANDOFF=database_cleanup_completed');
      });

      final completed = Completer<void>();
      await tester.pumpWidget(
        _ConcurrentHomeBootstrap(completed: completed),
      );
      await waitForRealAsync(
        tester,
        completed.future,
        timeout: const Duration(seconds: 8),
        operation: 'Home-style concurrent Task/Project/Center bootstrap',
      );

      expect(completed.isCompleted, isTrue);
    },
  );

  testWidgets(
    'CenterStore bootstrap completes across Task and Project storage handoffs',
    (tester) async {
      TaskStorageLock.setWorkRunnerForTesting(
        (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
      );
      addTearDown(TaskStorageLock.resetWorkRunnerForTesting);
      SharedPreferences.setMockInitialValues({});

      final database = NativeDatabase.memory();
      addTearDown(database.close);

      final centers = await waitForRealAsync(
        tester,
        CenterStore(executor: database).load(),
        timeout: const Duration(seconds: 20),
        operation: 'CenterStore multi-store bootstrap regression',
      );

      expect(centers, isEmpty);
    },
  );


  testWidgets(
    'serialized storage work runs in Zone.root without a WidgetTester async guard',
    (tester) async {
      TaskStorageLock.setWorkRunnerForTesting(
        (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
      );
      addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

      final workZone = await waitForRealAsync(
        tester,
        TaskStorageLock.synchronized<Zone>(
          () async => Zone.current,
          operationName: 'root-zone-runner-regression',
        ),
        timeout: const Duration(seconds: 20),
        operation: 'root-zone storage runner regression',
      );

      expect(workZone, isNot(same(Zone.root)));
      expect(workZone.parent, same(Zone.root));
    },
  );

}


class _StorageStartedInInitState extends StatefulWidget {
  const _StorageStartedInInitState({required this.completed});

  final Completer<void> completed;

  @override
  State<_StorageStartedInInitState> createState() =>
      _StorageStartedInInitStateState();
}

class _StorageStartedInInitStateState
    extends State<_StorageStartedInInitState> {
  @override
  void initState() {
    super.initState();
    unawaited(
      TaskStorageLock.synchronized<void>(() async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }).then<void>(
        (_) {
          if (!widget.completed.isCompleted) {
            widget.completed.complete();
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!widget.completed.isCompleted) {
            widget.completed.completeError(error, stackTrace);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _ConcurrentHomeBootstrap extends StatefulWidget {
  const _ConcurrentHomeBootstrap({required this.completed});

  final Completer<void> completed;

  @override
  State<_ConcurrentHomeBootstrap> createState() =>
      _ConcurrentHomeBootstrapState();
}

class _ConcurrentHomeBootstrapState extends State<_ConcurrentHomeBootstrap> {
  bool _loaded = false;
  bool _completionScheduled = false;

  @override
  void initState() {
    super.initState();
    final taskLoad = TaskStore().load();
    final projectLoad = ProjectStore().load();
    final centerLoad = CenterStore().load();
    taskLoad.then((_) => print('ARVIN_HOME_HANDOFF=task_future_completed'));
    projectLoad.then((_) => print('ARVIN_HOME_HANDOFF=project_future_completed'));
    centerLoad.then((_) => print('ARVIN_HOME_HANDOFF=center_future_completed'));
    unawaited(
      Future.wait<Object?>([taskLoad, projectLoad, centerLoad]).then<void>(
        (_) {
          print('ARVIN_HOME_HANDOFF=all_store_futures_completed mounted=$mounted');
          if (!mounted) return;
          setState(() {
            _loaded = true;
            print('ARVIN_HOME_HANDOFF=set_state_loaded');
          });
        },
        onError: (Object error, StackTrace stackTrace) {
          print('ARVIN_HOME_HANDOFF=store_future_error error=$error');
          if (!widget.completed.isCompleted) {
            widget.completed.completeError(error, stackTrace);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loaded && !_completionScheduled) {
      _completionScheduled = true;
      print('ARVIN_HOME_HANDOFF=loaded_build_schedule_post_frame');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        print('ARVIN_HOME_HANDOFF=post_frame_callback_fired');
        if (!widget.completed.isCompleted) {
          widget.completed.complete();
          print('ARVIN_HOME_HANDOFF=completion_future_completed');
        }
      });
    }
    return const SizedBox.shrink();
  }
}
