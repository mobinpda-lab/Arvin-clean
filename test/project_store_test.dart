// G1 current-main validation checkpoint: this test must run against the live main base before merge.
import 'dart:convert';

import 'package:arvin/models/goal_project.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/center_store.dart';
import 'package:arvin/services/project_category_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/models/task.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    await ProjectStore.resetTestDatabase();
    await TaskStore.resetTestDatabase();
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('saves and restores canonical project identity color and membership', () async {
    final database = NativeDatabase.memory();
    addTearDown(database.close);
    final taskStore = TaskStore(executor: database);
    await taskStore.save([
      Task(id: 'task-1', title: 'یک'),
      Task(id: 'task-2', title: 'دو'),
    ]);
    final store = ProjectStore(executor: database);
    final projects = [
      ProjectPlan(
        id: 'project-1',
        title: 'کاری',
        colorValue: 0xFF2F80ED,
        itemIds: const ['task-2', 'task-1'],
      ),
    ];

    await store.save(projects);
    final restored = await store.load();

    expect(restored, hasLength(1));
    expect(restored.single.id, 'project-1');
    expect(restored.single.title, 'کاری');
    expect(restored.single.colorValue, 0xFF2F80ED);
    expect(restored.single.itemIds, ['task-2', 'task-1']);
    expect(
      (await taskStore.load()).map((task) => task.projectId).toList(),
      ['project-1', 'project-1'],
    );
    expect(
      await database.runSelect(
        'SELECT task_id FROM project_items WHERE project_id = ? ORDER BY ordinal',
        const <Object?>['project-1'],
      ).then((rows) => rows.map((row) => row['task_id']).toList()),
      ['task-2', 'task-1'],
    );
  });

  test('empty storage loads safely and clear removes project collection', () async {
    final store = ProjectStore();
    expect(await store.load(), isEmpty);

    await store.save([ProjectPlan(id: 'p', title: 'پروژه')]);
    expect(await store.load(), hasLength(1));

    await store.clear();
    expect(await store.load(), isEmpty);
  });


  test('upsert preserves omitted Projects and existing membership when itemIds is absent', () async {
    final database = NativeDatabase.memory();
    addTearDown(database.close);
    final taskStore = TaskStore(executor: database);
    await taskStore.save([Task(id: 'task-keep', title: 'کار')]);
    final store = ProjectStore(executor: database);
    await store.save([
      ProjectPlan(id: 'keep', title: 'پروژه باقی', itemIds: const ['task-keep']),
      ProjectPlan(id: 'untouched', title: 'پروژه دیگر'),
    ]);

    await store.upsert([ProjectPlan(id: 'keep', title: 'عنوان تازه')]);

    final loaded = await store.load();
    expect(loaded.map((project) => project.id).toSet(), {'keep', 'untouched'});
    final kept = loaded.singleWhere((project) => project.id == 'keep');
    expect(kept.title, 'عنوان تازه');
    expect(kept.itemIds, ['task-keep']);
  });

  test('explicit empty membership removes only that Project relationship', () async {
    final database = NativeDatabase.memory();
    addTearDown(database.close);
    final taskStore = TaskStore(executor: database);
    await taskStore.save([
      Task(id: 'task-a', title: 'الف'),
      Task(id: 'task-b', title: 'ب'),
    ]);
    final store = ProjectStore(executor: database);
    await store.save([
      ProjectPlan(id: 'a', title: 'الف', itemIds: const ['task-a']),
      ProjectPlan(id: 'b', title: 'ب', itemIds: const ['task-b']),
    ]);

    await store.upsert([
      ProjectPlan(id: 'a', title: 'الف', itemIds: const []),
    ]);

    final loaded = await store.load();
    expect(loaded.singleWhere((project) => project.id == 'a').itemIds, isEmpty);
    expect(loaded.singleWhere((project) => project.id == 'b').itemIds, ['task-b']);
  });

  test('unknown Project metadata survives load and transactional upsert', () async {
    final database = NativeDatabase.memory();
    addTearDown(database.close);
    final store = ProjectStore(executor: database);
    await store.save([ProjectPlan(id: 'metadata', title: 'پروژه')]);
    await database.runUpdate(
      'UPDATE projects SET legacy_payload_json = ? WHERE id = ?',
      [jsonEncode({
        'id': 'metadata',
        'title': 'پروژه',
        'colorValue': 0xFF4A4CAB,
        'isArchived': false,
        'itemIds': [],
        'historicalMarker': {'source': 'legacy', 'revision': 3},
      }), 'metadata'],
    );

    final loaded = (await store.load()).single;
    expect(loaded.legacyFields['historicalMarker'], {
      'source': 'legacy',
      'revision': 3,
    });

    await store.upsert([loaded.copyWith(title: 'پروژه ویرایش‌شده')]);
    final stored = await database.runSelect(
      'SELECT legacy_payload_json FROM projects WHERE id = ?',
      const ['metadata'],
    );
    final envelope = jsonDecode(stored.single['legacy_payload_json'] as String) as Map;
    expect(envelope['historicalMarker'], {
      'source': 'legacy',
      'revision': 3,
    });
  });

  test('Project creation and editing with Category edges commit or roll back together', () async {
    final database = NativeDatabase.memory();
    addTearDown(database.close);
    final tasks = TaskStore(executor: database);
    await tasks.createCategory('دسته معتبر');
    final category = (await tasks.loadCategoryOptions()).single;
    final store = ProjectStore(executor: database);

    await store.upsertWithCategories(
      ProjectPlan(id: 'atomic-project', title: 'پروژه اتمی'),
      <String>[category.id],
    );
    expect((await store.load()).single.id, 'atomic-project');
    final links = await database.runSelect(
      'SELECT category_id FROM project_categories WHERE project_id = ?',
      const <Object?>['atomic-project'],
    );
    expect(links.map((row) => row['category_id']).toList(), <String>[category.id]);

    await expectLater(
      store.upsertWithCategories(
        ProjectPlan(id: 'atomic-project', title: 'ویرایش ناموفق'),
        const <String>['missing-category'],
      ),
      throwsA(anything),
    );
    final afterRollback = (await store.load()).single;
    expect(afterRollback.title, 'پروژه اتمی');
    final retainedLinks = await database.runSelect(
      'SELECT category_id FROM project_categories WHERE project_id = ?',
      const <Object?>['atomic-project'],
    );
    expect(retainedLinks.map((row) => row['category_id']).toList(), <String>[category.id]);

    await tasks.createCategory('دسته جایگزین');
    final replacement = (await tasks.loadCategoryOptions())
        .singleWhere((item) => item.name == 'دسته جایگزین');
    await store.upsertWithCategories(
      afterRollback.copyWith(title: 'ویرایش موفق'),
      <String>[replacement.id],
    );
    final updated = (await store.load()).single;
    expect(updated.title, 'ویرایش موفق');
    expect(await database.runSelect(
      'SELECT category_id FROM project_categories WHERE project_id = ?',
      const <Object?>['atomic-project'],
    ).then((rows) => rows.map((row) => row['category_id']).toList()),
      <String>[replacement.id],
    );
  });

  test('explicit deletion is transactional and blocks Projects with Task links', () async {
    final database = NativeDatabase.memory();
    addTearDown(database.close);
    final taskStore = TaskStore(executor: database);
    await taskStore.save([Task(id: 'linked-task', title: 'کار')]);
    final store = ProjectStore(executor: database);
    await store.save([
      ProjectPlan(id: 'linked', title: 'دارای کار', itemIds: const ['linked-task']),
      ProjectPlan(id: 'empty', title: 'خالی'),
    ]);

    await expectLater(store.clear(), throwsA(isA<ProjectDeleteBlocked>()));
    expect((await store.load()).map((project) => project.id).toSet(), {'linked', 'empty'});

    await expectLater(
      store.upsert(const [], deleteProjectIds: const ['linked']),
      throwsA(isA<ProjectDeleteBlocked>()),
    );
    expect((await store.load()).map((project) => project.id).toSet(), {'linked', 'empty'});

    await store.upsert(const [], deleteProjectIds: const ['empty']);
    expect((await store.load()).map((project) => project.id).toSet(), {'linked'});
  });

  test('legacy project membership migrates after canonical task migration', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      TaskStore.key: '[{"id":"legacy-task","title":"کار قدیمی"}]',
      ProjectStore.key: '[{"id":"legacy-project","title":"پروژه قدیمی","itemIds":["legacy-task"]}]',
    });

    final projects = await ProjectStore().load();
    final tasks = await TaskStore().load();

    expect(tasks.map((task) => task.id), contains('legacy-task'));
    expect(projects.single.id, 'legacy-project');
    expect(projects.single.itemIds, ['legacy-task']);
  });

  test('ambiguous legacy Project memberships stay unassigned and preserved', () async {
    final database = NativeDatabase.memory();
    addTearDown(database.close);
    final tasks = TaskStore(executor: database);
    await tasks.save([Task(id: 'ambiguous-task', title: 'کار مبهم')]);

    await database.runInsert(
      '''INSERT INTO projects
         (id, name, color_value, is_archived, legacy_payload_json)
         VALUES (?, ?, ?, 0, ?)''',
      <Object?>['legacy-a', 'الف', 0xFF4A4CAB, '{}'],
    );
    await database.runInsert(
      '''INSERT INTO projects
         (id, name, color_value, is_archived, legacy_payload_json)
         VALUES (?, ?, ?, 0, ?)''',
      <Object?>['legacy-b', 'ب', 0xFF4A4CAB, '{}'],
    );
    await database.runInsert(
      'INSERT INTO project_items(project_id, task_id, ordinal) VALUES (?, ?, ?)',
      <Object?>['legacy-a', 'ambiguous-task', 0],
    );
    await database.runInsert(
      'INSERT INTO project_items(project_id, task_id, ordinal) VALUES (?, ?, ?)',
      <Object?>['legacy-b', 'ambiguous-task', 0],
    );

    final store = ProjectStore(executor: database);
    final loaded = await store.load();
    expect(loaded.every((project) => project.itemIds.isEmpty), isTrue);
    expect((await tasks.load()).single.projectId, isNull);
    expect(
      await database.runSelect(
        'SELECT COUNT(*) AS count FROM project_items WHERE task_id = ?',
        const <Object?>['ambiguous-task'],
      ).then((rows) => (rows.single['count'] as num).toInt()),
      2,
    );
    expect(
      await database.runSelect(
        "SELECT code FROM arvin_migration_exceptions WHERE entity_id = ?",
        const <Object?>['ambiguous-task'],
      ).then((rows) => rows.map((row) => row['code']).toList()),
      contains('TASK_MULTIPLE_LEGACY_PROJECTS'),
    );

    await store.upsert([loaded.first.copyWith(title: 'الف ویرایش‌شده')]);
    expect(
      await database.runSelect(
        'SELECT COUNT(*) AS count FROM project_items WHERE task_id = ?',
        const <Object?>['ambiguous-task'],
      ).then((rows) => (rows.single['count'] as num).toInt()),
      2,
    );

    // An explicit owner selection resolves the active assignment while the
    // original conflicting Project IDs remain available in migration history.
    await store.assignTaskMembership(
      taskId: 'ambiguous-task',
      projectId: 'legacy-a',
    );
    final resolved = await store.load();
    expect(resolved.singleWhere((project) => project.id == 'legacy-a').itemIds,
        ['ambiguous-task']);
    expect(resolved.singleWhere((project) => project.id == 'legacy-b').itemIds,
        isEmpty);
    final exception = await database.runSelect(
      "SELECT details_json FROM arvin_migration_exceptions WHERE entity_id = ? AND code = 'TASK_MULTIPLE_LEGACY_PROJECTS'",
      const <Object?>['ambiguous-task'],
    );
    expect(exception, hasLength(1));
    expect(exception.single['details_json'], contains('legacy-b'));
  });

  test('legacy project json migrates into SQL and stays canonical', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      ProjectStore.key: '[{"id":"legacy","title":"قدیمی"}]',
    });

    final restored = await ProjectStore().load();

    expect(restored.single.id, 'legacy');
    expect(restored.single.itemIds, isEmpty);

    SharedPreferences.setMockInitialValues(<String, Object>{
      ProjectStore.key: '[{"id":"legacy","title":"تغییر قدیمی"}]',
    });
    final fresh = await ProjectStore().load();
    expect(fresh.single.title, 'قدیمی');
  });

  test('ProjectStore hydrates canonical Center and Category graph edges without owning writes', () async {
    final database = NativeDatabase.memory();
    addTearDown(database.close);
    SharedPreferences.setMockInitialValues(<String, Object>{});

    final projects = ProjectStore(executor: database);
    final centers = CenterStore(executor: database);
    final categories = TaskStore(executor: database);
    final categoryLinks = ProjectCategoryStore(executor: database);

    await projects.save(<ProjectPlan>[
      ProjectPlan(id: 'graph-project', title: 'پروژه گراف'),
    ]);
    await centers.create(id: 'graph-center-a', name: 'مرکز الف');
    await centers.create(id: 'graph-center-b', name: 'مرکز ب');
    await centers.linkProject('graph-center-a', 'graph-project');
    await centers.linkProject('graph-center-b', 'graph-project');
    await categories.createCategory('دسته گراف');
    final category = (await categories.loadCategoryOptions()).single;
    await categoryLinks.linkCategory('graph-project', category.id);

    final loaded = (await projects.load()).single;
    expect(loaded.centerIds, <String>['graph-center-a', 'graph-center-b']);
    expect(loaded.categoryIds, <String>[category.id]);

    // A normal Project edit must not replace or duplicate independently-owned
    // graph edges; the same projection is returned after the edit.
    await projects.upsert(<ProjectPlan>[
      loaded.copyWith(title: 'پروژه گراف ویرایش‌شده'),
    ]);
    final edited = (await projects.load()).single;
    expect(edited.title, 'پروژه گراف ویرایش‌شده');
    expect(edited.centerIds, <String>['graph-center-a', 'graph-center-b']);
    expect(edited.categoryIds, <String>[category.id]);
    expect(await centers.centerIdsForProject('graph-project'),
        <String>['graph-center-a', 'graph-center-b']);
    expect(await categoryLinks.categoryIdsForProject('graph-project'),
        <String>[category.id]);
  });
}
