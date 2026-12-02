import 'package:arvin/services/task_storage_lock.dart';
import 'package:flutter_test/flutter_test.dart';

import 'flutter_async_cleanup.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'TaskStorageLock real runner completes while FakeAsync yields to real Zone',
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
    'TaskStorageLock hands real completion back to the caller and drains the next action',
    (tester) async {
      TaskStorageLock.setWorkRunnerForTesting(
        (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
      );
      addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

      final first = await waitForRealAsync(
        tester,
        TaskStorageLock.synchronized<int>(() async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return 42;
        }),
        timeout: const Duration(seconds: 2),
        operation: 'TaskStorageLock first queued action',
      );
      expect(first, 42);

      // Every caller Future is completed in the Widget test's FakeAsync Zone.
      // Awaiting it directly prevents the Zone from delivering that completion;
      // use the same pump/yield handshake as the first action so this assertion
      // actually exercises queue draining rather than deadlocking the test.
      final second = await waitForRealAsync(
        tester,
        TaskStorageLock.synchronized<int>(() async => 43),
        timeout: const Duration(seconds: 2),
        operation: 'TaskStorageLock second queued action',
      );
      expect(second, 43);
    },
    timeout: const Timeout(Duration(seconds: 8)),
  );
}
