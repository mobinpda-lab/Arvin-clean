import 'dart:async';

import 'package:arvin/models/task.dart';
import 'package:arvin/models/goal_project.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/project_category_store.dart';
import 'package:arvin/services/task_storage_lock.dart';
import 'package:drift/native.dart';
import 'package:arvin/task_taxonomy_management_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/flutter_async_cleanup.dart';

void main() {
  setUp(() async {
    await TaskStore.resetTestDatabase();
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<void> pumpPage(
    WidgetTester tester, {
    required List<Task> tasks,
  }) async {
    final store = TaskStore();
    await store.save(tasks);
    await tester.pumpWidget(
      MaterialApp(
        home: TaskTaxonomyManagementPage(store: store),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('rename category preserves same canonical tasks', (tester) async {
    await pumpPage(
      tester,
      tasks: <Task>[
        Task(id: '1', title: 'A', category: 'فروش', tags: <String>['مهم']),
        Task(id: '2', title: 'B', category: 'فروش', tags: <String>['دیگر']),
      ],
    );

    await tester.tap(
      find.byKey(const ValueKey('taxonomy-category-rename-فروش')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('taxonomy-category-rename-input')),
      'مشتریان',
    );
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();

    final loaded = await TaskStore().load();
    expect(loaded.map((task) => task.id), containsAll(<String>['1', '2']));
    expect(loaded.every((task) => task.category == 'مشتریان'), isTrue);
    expect(loaded.first.tags, <String>['مهم']);
  });

  testWidgets('referenced tag deletion is blocked and data stays intact',
      (tester) async {
    await pumpPage(
      tester,
      tasks: <Task>[
        Task(
          id: '1',
          title: 'A',
          category: 'فروش',
          tags: <String>['مهم', 'مشتری'],
        ),
      ],
    );

    await tester.tap(find.byKey(const ValueKey('taxonomy-tag-delete-مهم')));
    await tester.pumpAndSettle();

    expect(find.textContaining('قابل حذف نیست'), findsOneWidget);
    expect(find.textContaining('ابتدا موارد را منتقل/تغییرنام دهید'), findsOneWidget);

    final loaded = await TaskStore().load();
    expect(loaded, hasLength(1));
    expect(loaded.single.id, '1');
    expect(loaded.single.category, 'فروش');
    expect(loaded.single.tags, <String>['مهم', 'مشتری']);
  });

  testWidgets('referenced category deletion is blocked and data stays intact',
      (tester) async {
    await pumpPage(
      tester,
      tasks: <Task>[
        Task(id: '1', title: 'A', category: 'فروش'),
        Task(id: '2', title: 'B', category: 'فروش'),
      ],
    );

    await tester.tap(
      find.byKey(const ValueKey('taxonomy-category-delete-فروش')),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('در 2 مورد استفاده می‌شود'), findsOneWidget);

    final loaded = await TaskStore().load();
    expect(loaded, hasLength(2));
    expect(loaded.every((task) => task.category == 'فروش'), isTrue);
  });
  testWidgets('new unused category stays visible and selectable in management',
      (tester) async {
    final store = TaskStore();
    await store.save(<Task>[]);
    await store.createCategory('دسته مستقل');

    await tester.pumpWidget(
      MaterialApp(
        home: TaskTaxonomyManagementPage(store: store),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('دسته مستقل'), findsOneWidget);
    expect(find.text('0 مورد'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('taxonomy-category-delete-دسته مستقل')),
      findsOneWidget,
    );
  });


  testWidgets('category management shows and updates related Projects without deleting endpoints',
      (tester) async {
    final database = NativeDatabase.memory();
    addTearDown(database.close);
    final taskStore = TaskStore(executor: database);
    final projectStore = ProjectStore(executor: database);
    final projectCategoryStore = ProjectCategoryStore(executor: database);

    await taskStore.save(<Task>[
      Task(id: 'category-task', title: 'کار دسته‌بندی‌شده', category: 'فروش'),
    ]);
    await projectStore.save(<ProjectPlan>[
      ProjectPlan(id: 'project-a', title: 'پروژه الف'),
      ProjectPlan(id: 'project-b', title: 'پروژه ب'),
    ]);
    final category = (await taskStore.loadCategoryOptions()).single;
    await projectCategoryStore.linkCategory('project-a', category.id);
    await projectCategoryStore.linkCategory('project-b', category.id);

    await tester.pumpWidget(
      MaterialApp(
        home: TaskTaxonomyManagementPage(
          store: taskStore,
          projectStore: projectStore,
          projectCategoryStore: projectCategoryStore,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('پروژه الف'), findsOneWidget);
    expect(find.textContaining('پروژه ب'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('taxonomy-category-links-فروش')),
    );
    await tester.pumpAndSettle();

    final projectBCheckbox = tester.widget<CheckboxListTile>(
      find.byKey(const ValueKey('taxonomy-category-project-project-b')),
    );
    expect(projectBCheckbox.value, isTrue);

    await tester.tap(
      find.byKey(const ValueKey('taxonomy-category-project-project-b')),
    );
    await tester.tap(
      find.byKey(const ValueKey('taxonomy-category-projects-save')),
    );
    await tester.pumpAndSettle();

    expect(
      await projectCategoryStore.projectIdsForCategory(category.id),
      <String>['project-a'],
    );
    expect(
      (await projectStore.load()).map((project) => project.id).toSet(),
      <String>{'project-a', 'project-b'},
    );
    expect(
      (await taskStore.load()).single.id,
      'category-task',
    );
    expect(find.textContaining('پروژه الف'), findsOneWidget);
    expect(find.textContaining('پروژه ب'), findsNothing);
  });


  testWidgets('archived Category can be restored without losing Project links',
      (tester) async {
    final database = NativeDatabase.memory();
    addTearDown(database.close);
    final taskStore = TaskStore(executor: database);
    final projectStore = ProjectStore(executor: database);
    final projectCategoryStore = ProjectCategoryStore(executor: database);

    await taskStore.save(const <Task>[]);
    await projectStore.save(<ProjectPlan>[
      ProjectPlan(id: 'archive-project', title: 'پروژه بایگانی'),
    ]);
    await taskStore.createCategory('دسته بایگانی');
    final original = (await taskStore.loadCategoryOptions()).single;
    await projectCategoryStore.linkCategory('archive-project', original.id);

    await tester.pumpWidget(
      MaterialApp(
        home: TaskTaxonomyManagementPage(
          store: taskStore,
          projectStore: projectStore,
          projectCategoryStore: projectCategoryStore,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('taxonomy-category-delete-دسته بایگانی')),
    );
    await tester.pumpAndSettle();

    final archived = (await taskStore.loadCategoryOptions(includeArchived: true))
        .singleWhere((category) => category.name == 'دسته بایگانی');
    expect(archived.isArchived, isTrue);
    expect(archived.id, original.id);
    expect(
      await projectCategoryStore.projectIdsForCategory(original.id),
      <String>['archive-project'],
    );
    expect(
      find.byKey(const ValueKey('taxonomy-category-restore-دسته بایگانی')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('taxonomy-category-restore-دسته بایگانی')),
    );
    await tester.pumpAndSettle();

    final restored = (await taskStore.loadCategoryOptions(includeArchived: true))
        .singleWhere((category) => category.name == 'دسته بایگانی');
    expect(restored.isArchived, isFalse);
    expect(restored.id, original.id);
    expect(
      await projectCategoryStore.projectIdsForCategory(original.id),
      <String>['archive-project'],
    );
    expect(
      (await projectStore.load()).single.id,
      'archive-project',
    );
  });

}
