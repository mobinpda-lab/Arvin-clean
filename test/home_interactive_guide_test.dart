import 'dart:async';

import 'package:arvin/main.dart';
import 'package:arvin/services/center_store.dart';
import 'package:arvin/services/task_storage_lock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/flutter_async_cleanup.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('first-run guide remains disabled', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    TaskStorageLock.setWorkRunnerForTesting(
      (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
    );
    // Teardown runs in reverse registration order: drain and close the shared
    // canonical database while its real-async Runner is still installed.
    addTearDown(TaskStorageLock.resetWorkRunnerForTesting);
    addTearDown(() async {
      await waitForRealAsync(
        tester,
        CenterStore.resetTestDatabase(),
        timeout: const Duration(seconds: 8),
        operation: 'First-run guide shared database teardown',
      );
    });

    final loaded = Completer<void>();
    await tester.pumpWidget(
      ArvinApp(
        onHomeLoadComplete: () {
          if (!loaded.isCompleted) loaded.complete();
        },
      ),
    );
    await waitForRealAsync(
      tester,
      loaded.future,
      timeout: const Duration(seconds: 20),
      operation: 'First-run guide Home bootstrap',
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('1/3'), findsNothing);
    expect(find.text('جست‌وجو'), findsNothing);
    expect(find.text('رد کردن'), findsNothing);
  });
}
