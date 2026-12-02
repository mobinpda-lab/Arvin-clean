import 'dart:async';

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
}
