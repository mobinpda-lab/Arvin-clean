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
