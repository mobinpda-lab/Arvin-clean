import 'dart:async';

import 'package:arvin/category_management_page.dart';
import 'package:arvin/models/goal_project.dart';
import 'package:arvin/services/project_category_store.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/services/task_storage_lock.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/flutter_async_cleanup.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late NativeDatabase database;
  late TaskStore categories;
  late ProjectStore projects;
  late ProjectCategoryStore links;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    database = NativeDatabase.memory();
    categories = TaskStore(executor: database);
    projects = ProjectStore(executor: database);
    links = ProjectCategoryStore(executor: database);
  });

  tearDown(() async {
    await database.close();
  });

  void installStorageRunner(WidgetTester tester) {
    TaskStorageLock.setWorkRunnerForTesting(
      (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
    );
    addTearDown(TaskStorageLock.resetWorkRunnerForTesting);
  }

  Future<T> runDb<T>(WidgetTester tester, Future<T> Function() operation) async {
    final result = await waitForRealAsync(
      operation(),
      timeout: const Duration(seconds: 20),
      operation: 'Category management SQLite operation',
    );
    await tester.pump();
    return result;
  }

  testWidgets('shows Projects in a Category and edits only their relationship',
      (tester) async {
    installStorageRunner(tester);
    await runDb(tester, () => categories.createCategory('دسته کاری'));
    await runDb(tester, () => projects.save([
      ProjectPlan(id: 'p-a', title: 'پروژه الف'),
      ProjectPlan(id: 'p-b', title: 'پروژه ب'),
    ]));
    final category = (await runDb(
      tester,
      () => categories.loadCategoryOptions(),
    )).single;

    await runDb(tester, () => links.linkCategory('p-a', category.id));
    await tester.pumpWidget(MaterialApp(
      home: CategoryManagementPage(
        taskStore: categories,
        projectStore: projects,
        projectCategoryStore: links,
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('دسته کاری'), findsOneWidget);
    expect(find.textContaining('پروژه الف'), findsOneWidget);

    await tester.tap(find.byKey(ValueKey('category-card-${category.id}')));
    await tester.pumpAndSettle();
    expect(find.text('پروژه‌های دسته «دسته کاری»'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('category-project-p-b')));
    await tester.tap(find.byKey(const ValueKey('category-project-links-save')));
    await tester.pumpAndSettle();

    expect(
      await runDb(tester, () => links.projectIdsForCategory(category.id)),
      ['p-a', 'p-b'],
    );
    expect(
      (await runDb(tester, () => projects.load())).map((project) => project.id),
      ['p-a', 'p-b'],
    );
  });

  testWidgets('renames and archives Category without deleting its relationships',
      (tester) async {
    installStorageRunner(tester);
    await runDb(tester, () => categories.createCategory('دسته قدیمی'));
    await runDb(tester, () => projects.save([
      ProjectPlan(id: 'p-keep', title: 'پروژه حفظ‌شده'),
    ]));
    final category = (await runDb(
      tester,
      () => categories.loadCategoryOptions(),
    )).single;
    await runDb(tester, () => links.linkCategory('p-keep', category.id));

    await tester.pumpWidget(MaterialApp(
      home: CategoryManagementPage(
        taskStore: categories,
        projectStore: projects,
        projectCategoryStore: links,
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('ویرایش نام'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('category-name-input')),
      'دسته جدید',
    );
    await tester.tap(find.byKey(const ValueKey('category-dialog-save')));
    await tester.pumpAndSettle();

    expect(find.text('دسته جدید'), findsOneWidget);
    expect(
      await runDb(tester, () => links.projectIdsForCategory(category.id)),
      ['p-keep'],
    );

    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('بایگانی'));
    await tester.pumpAndSettle();

    final archived = await runDb(
      tester,
      () => categories.loadCategoryOptions(includeArchived: true),
    );
    expect(archived.single.id, category.id);
    expect(archived.single.isArchived, isTrue);
    expect(await runDb(tester, () => links.projectIdsForCategory(category.id)), ['p-keep']);
    expect((await runDb(tester, () => projects.load())).single.id, 'p-keep');
  });
}
