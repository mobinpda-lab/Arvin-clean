import 'dart:io';

import 'package:arvin/models/goal_project.dart';
import 'package:arvin/services/project_category_store.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/task_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _insertCategory(
  NativeDatabase database,
  String id,
  String name,
) async {
  final now = DateTime.utc(2026, 11, 28).toIso8601String();
  await database.runInsert(
    '''INSERT INTO categories
       (id, name, legacy_name, is_archived, created_at, updated_at)
       VALUES (?, ?, ?, 0, ?, ?)''',
    <Object?>[id, name, name, now, now],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Project–Category links are bidirectional, idempotent and edge-scoped',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final database = NativeDatabase.memory();
    try {
      await ProjectStore(executor: database).save(<ProjectPlan>[
        ProjectPlan(id: 'p-a', title: 'پروژه الف'),
        ProjectPlan(id: 'p-b', title: 'پروژه ب'),
      ]);
      await _insertCategory(database, 'c-a', 'دسته الف');
      await _insertCategory(database, 'c-b', 'دسته ب');

      final store = ProjectCategoryStore(executor: database);
      await store.linkCategory('p-a', 'c-a');
      await store.linkCategory('p-a', 'c-b');
      await store.linkCategory('p-b', 'c-b');
      await store.linkCategory('p-a', 'c-a');

      expect(await store.categoryIdsForProject('p-a'), <String>['c-a', 'c-b']);
      expect(
        (await store.loadAllLinks()).map((link) => '${link.projectId}:${link.categoryId}').toList(),
        <String>['p-a:c-a', 'p-a:c-b', 'p-b:c-b'],
      );
      await expectLater(
        store.replaceAllLinks(const [
          ProjectCategoryLink(projectId: 'p-a', categoryId: 'c-a'),
          ProjectCategoryLink(projectId: 'p-a', categoryId: 'missing'),
        ]),
        throwsA(anything),
      );
      // A failed backup restore rolls the entire relationship snapshot back.
      expect(
        (await store.loadAllLinks()).map((link) => '${link.projectId}:${link.categoryId}').toList(),
        <String>['p-a:c-a', 'p-a:c-b', 'p-b:c-b'],
      );
      await store.mergeLinks(const [
        ProjectCategoryLink(projectId: 'p-b', categoryId: 'c-a'),
      ]);
      expect(await store.projectIdsForCategory('c-a'), <String>['p-a', 'p-b']);
      expect(await store.projectIdsForCategory('c-b'), <String>['p-a', 'p-b']);

      await store.unlinkCategory('p-a', 'c-a');
      expect(await store.categoryIdsForProject('p-a'), <String>['c-b']);
      expect(await store.projectIdsForCategory('c-a'), <String>['p-b']);

      // Unlinking an edge never deletes either endpoint or another edge.
      expect(
        (await ProjectStore(executor: database).load())
            .map((project) => project.id)
            .toSet(),
        <String>{'p-a', 'p-b'},
      );
      expect(
        (await database.runSelect(
          'SELECT id FROM categories ORDER BY id',
          const <Object?>[],
        )).map((row) => row['id']).toList(),
        <String>['c-a', 'c-b'],
      );

      await store.replaceProjectCategories('p-a', <String>['c-a', 'c-b']);
      expect(await store.categoryIdsForProject('p-a'), <String>['c-a', 'c-b']);
      await expectLater(
        store.replaceProjectCategories('p-a', <String>['missing-category']),
        throwsA(anything),
      );
      // FK failure rolls back the delete and leaves the original edge set.
      expect(await store.categoryIdsForProject('p-a'), <String>['c-a', 'c-b']);

      await expectLater(
        store.replaceProjectCategories('p-a', <String>['c-a', 'c-a']),
        throwsArgumentError,
      );
      await store.replaceCategoryProjects('c-a', <String>['p-b']);
      expect(await store.projectIdsForCategory('c-a'), <String>['p-b']);
      expect(await store.categoryIdsForProject('p-a'), <String>['c-b']);
      // Replacing the Project set for c-a must not erase p-b's unrelated c-b edge.
      expect(
        await store.categoryIdsForProject('p-b'),
        unorderedEquals(<String>['c-a', 'c-b']),
      );

      final violations = await database.runSelect(
        'PRAGMA foreign_key_check',
        const <Object?>[],
      );
      expect(violations, isEmpty);
    } finally {
      await database.close();
    }
  });

  test('default Task, Project and ProjectCategory stores share one canonical test database', () async {
    await TaskStore.resetTestDatabase();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    addTearDown(TaskStore.resetTestDatabase);

    final tasks = TaskStore();
    final projects = ProjectStore();
    final links = ProjectCategoryStore();

    await projects.save(<ProjectPlan>[
      ProjectPlan(id: 'shared-project', title: 'پروژه مشترک'),
    ]);
    await tasks.createCategory('دسته مشترک');
    final category = (await tasks.loadCategoryOptions()).singleWhere(
      (item) => item.name == 'دسته مشترک',
    );

    await links.linkCategory('shared-project', category.id);

    expect(await links.categoryIdsForProject('shared-project'), <String>[category.id]);
    expect(await links.projectIdsForCategory(category.id), <String>['shared-project']);
    expect((await projects.load()).single.id, 'shared-project');
    expect((await tasks.loadCategoryOptions()).single.name, 'دسته مشترک');
  });

  test('Project–Category links survive physical SQLite close and reopen',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final directory =
        await Directory.systemTemp.createTemp('arvin-project-category-');
    final file = File('${directory.path}/project-category.sqlite');
    try {
      final first = NativeDatabase(file);
      try {
        await ProjectStore(executor: first).save(<ProjectPlan>[
          ProjectPlan(id: 'persisted-project', title: 'پروژه پایدار'),
        ]);
        await _insertCategory(first, 'persisted-category', 'دسته پایدار');
        await ProjectCategoryStore(executor: first).linkCategory(
          'persisted-project',
          'persisted-category',
        );
      } finally {
        await first.close();
      }

      expect(file.existsSync(), isTrue);
      expect(await file.length(), greaterThan(0));

      final reopened = NativeDatabase(file);
      try {
        final store = ProjectCategoryStore(executor: reopened);
        expect(
          await store.categoryIdsForProject('persisted-project'),
          <String>['persisted-category'],
        );
        expect(
          await store.projectIdsForCategory('persisted-category'),
          <String>['persisted-project'],
        );
        expect(
          (await store.loadAllLinks()).single.projectId,
          'persisted-project',
        );
        expect(
          (await ProjectStore(executor: reopened).load()).single.id,
          'persisted-project',
        );
        final integrity = await reopened.runSelect(
          'PRAGMA integrity_check',
          const <Object?>[],
        );
        expect(integrity.single['integrity_check'], 'ok');
        final foreignKeys = await reopened.runSelect(
          'PRAGMA foreign_key_check',
          const <Object?>[],
        );
        expect(foreignKeys, isEmpty);
      } finally {
        await reopened.close();
      }
    } finally {
      await directory.delete(recursive: true);
    }
  });
}
