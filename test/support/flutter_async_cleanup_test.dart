import 'dart:async';

import 'package:arvin/services/task_storage_lock.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
