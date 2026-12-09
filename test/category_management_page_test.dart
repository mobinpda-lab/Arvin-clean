import 'package:arvin/category_management_page.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/services/task_storage_lock.dart';
import 'package:arvin/services/task_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/flutter_async_cleanup.dart';

Future<void> _pumpStableFrames(WidgetTester tester) async {
  for (var frame = 0; frame < 10; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _pumpUntilFinder(
  WidgetTester tester,
  Finder finder, {
  int maxFrames = 40,
}) async {
  // CategoryManagementPage refreshes from native SQLite after save. Pumping
  // FakeAsync frames alone does not drain that real-async Runner; wait for its
  // queue and widget continuations before checking the rendered catalog.
  await waitForRealAsync(
    tester,
    Future<void>.delayed(const Duration(milliseconds: 1)),
    timeout: const Duration(seconds: 20),
    operation: 'Category management real-async UI refresh',
  );
  for (var frame = 0; frame < maxFrames && finder.evaluate().isEmpty; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(finder, findsOneWidget);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await TaskStore.resetTestDatabase();
  });

  testWidgets(
    'Category management preserves stable Task assignment through rename, archive and restore',
    (tester) async {
      // NativeDatabase I/O must run in a real async Zone. Without this runner,
      // direct store calls execute inside Flutter FakeAsync and can stall the
      // entire widget test until its 10-minute timeout.
      TaskStorageLock.setWorkRunnerForTesting(
        (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
      );
      addTearDown(TaskStorageLock.resetWorkRunnerForTesting);
      addTearDown(() async {
        await waitForRealAsync(
          tester,
          TaskStore.resetTestDatabase(),
          timeout: const Duration(seconds: 20),
          operation: 'Category test database cleanup',
        );
        await tester.pump();
      });

      Future<T> pumpStorage<T>(Future<T> Function() operation) async {
        final value = await waitForRealAsync(
          tester,
          operation(),
          timeout: const Duration(seconds: 20),
          operation: 'Category management storage operation',
        );
        await tester.pump();
        return value;
      }

      final store = TaskStore();
      await pumpStorage(() => store.createCategory('دسته اولیه'));
      final category = (await pumpStorage(store.loadCategoryOptions)).single;
      await pumpStorage(() => store.save(<Task>[
            Task(
              id: 'category-linked-task',
              title: 'کار وابسته به دسته',
              category: category.name,
              categoryId: category.id,
            ),
          ]));

      await tester.pumpWidget(MaterialApp(home: CategoryManagementPage(store: store)));
      // Flush the page's initState load through the same serial storage runner
      // before asserting its first rendered category.
      await pumpStorage(() => store.loadCategoryOptions(includeArchived: true));
      await _pumpStableFrames(tester);
      expect(find.text('دسته اولیه'), findsOneWidget);

      await tester.tap(find.byKey(ValueKey('category-actions-${category.id}')));
      await _pumpStableFrames(tester);
      await tester.tap(find.text('ویرایش'));
      await _pumpStableFrames(tester);
      await tester.enterText(find.byType(TextField).last, 'دسته ویرایش‌شده');
      await tester.tap(find.widgetWithText(FilledButton, 'ذخیره'));
      await _pumpStableFrames(tester);

      final persistedRename = (await pumpStorage(store.loadCategoryOptions)).single;
      expect(persistedRename.id, category.id);
      expect(persistedRename.name, 'دسته ویرایش‌شده');
      await _pumpStableFrames(tester);
      await _pumpUntilFinder(tester, find.text('دسته ویرایش‌شده'));
      final renamedRow = find.byKey(ValueKey('category-row-${category.id}'));
      final renamedMenu = find.byKey(ValueKey('category-actions-${category.id}'));
      await _pumpUntilFinder(tester, renamedRow);
      await _pumpUntilFinder(tester, renamedMenu);
      final renamedCategory = (await pumpStorage(store.loadCategoryOptions)).single;
      expect(renamedCategory.id, category.id);
      expect(
        tester.widget<ListTile>(renamedRow).key,
        ValueKey('category-row-${category.id}'),
      );

      final renamedTask = (await pumpStorage(store.load)).single;
      expect(renamedTask.categoryId, category.id);
      expect(renamedTask.category, 'دسته ویرایش‌شده');

      await tester.tap(renamedMenu);
      await _pumpStableFrames(tester);
      await tester.tap(find.text('بایگانی'));
      await _pumpStableFrames(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'بایگانی'));
      await _pumpStableFrames(tester);

      final archived = (await pumpStorage(
        () => store.loadCategoryOptions(includeArchived: true),
      )).single;
      expect(archived.id, category.id);
      expect(archived.isArchived, isTrue);
      expect((await pumpStorage(store.load)).single.categoryId, category.id);

      await tester.tap(find.byKey(const ValueKey('category-archived-filter')));
      await _pumpStableFrames(tester);
      await _pumpUntilFinder(tester, find.text('دسته ویرایش‌شده'));
      await tester.tap(find.byKey(ValueKey('category-actions-${category.id}')));
      await _pumpStableFrames(tester);
      await tester.tap(find.text('بازیابی'));
      await _pumpStableFrames(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'بازیابی'));
      await _pumpStableFrames(tester);

      final restored = (await pumpStorage(store.loadCategoryOptions)).single;
      expect(restored.id, category.id);
      expect(restored.isArchived, isFalse);
      expect((await pumpStorage(store.load)).single.categoryId, category.id);
    },
  );
}
