import 'package:arvin/category_management_page.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/services/task_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await TaskStore.resetTestDatabase();
  });

  tearDown(() async {
    await TaskStore.resetTestDatabase();
  });

  testWidgets('Category management preserves stable Task assignment through rename, archive and restore',
      (tester) async {
    final store = TaskStore();
    await store.createCategory('دسته اولیه');
    final category = (await store.loadCategoryOptions()).single;
    await store.save(<Task>[
      Task(
        id: 'category-linked-task',
        title: 'کار وابسته به دسته',
        category: category.name,
        categoryId: category.id,
      ),
    ]);

    await tester.pumpWidget(MaterialApp(home: CategoryManagementPage(store: store)));
    await tester.pumpAndSettle();
    expect(find.text('دسته اولیه'), findsOneWidget);

    await tester.tap(find.byTooltip('عملیات دسته'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ویرایش'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'دسته ویرایش‌شده');
    await tester.tap(find.widgetWithText(FilledButton, 'ذخیره'));
    await tester.pumpAndSettle();

    final renamedTask = (await store.load()).single;
    expect(renamedTask.categoryId, category.id);
    expect(renamedTask.category, 'دسته ویرایش‌شده');

    await tester.tap(find.byTooltip('عملیات دسته'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بایگانی'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'بایگانی'));
    await tester.pumpAndSettle();

    final archived = (await store.loadCategoryOptions(includeArchived: true)).single;
    expect(archived.id, category.id);
    expect(archived.isArchived, isTrue);
    expect((await store.load()).single.categoryId, category.id);

    await tester.tap(find.byKey(const ValueKey('category-archived-filter')));
    await tester.pumpAndSettle();
    expect(find.text('دسته ویرایش‌شده'), findsOneWidget);
    await tester.tap(find.byTooltip('عملیات دسته'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بازیابی'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'بازیابی'));
    await tester.pumpAndSettle();

    final restored = (await store.loadCategoryOptions()).single;
    expect(restored.id, category.id);
    expect(restored.isArchived, isFalse);
    expect((await store.load()).single.categoryId, category.id);
  });
}
