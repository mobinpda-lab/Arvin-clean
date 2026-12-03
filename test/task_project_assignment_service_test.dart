import 'dart:io';

import 'package:arvin/models/goal_project.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/task_project_assignment_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:drift/native.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/services/center_store.dart';
import 'package:arvin/services/project_category_store.dart';

void main() {
  late NativeDatabase database;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    database = NativeDatabase.memory();
  });

  tearDown(() async => database.close());

  test('assign atomically updates Task.projectId and Project membership', () async {
    final projectStore = ProjectStore(executor: database);
    final taskStore = TaskStore(executor: database);
    await taskStore.save([Task(id: 'task-1', title: 'کار')]);
    await projectStore.save([
      ProjectPlan(id: 'a', title: 'الف', itemIds: const ['task-1']),
      ProjectPlan(id: 'b', title: 'ب'),
    ]);
    final service = TaskProjectAssignmentService(store: projectStore);

    final result = await service.assign(taskId: 'task-1', projectId: 'b');

    expect(result.first.itemIds, isEmpty);
    expect(result.last.itemIds, ['task-1']);
    expect((await projectStore.load()).last.itemIds, ['task-1']);
    expect((await taskStore.load()).single.projectId, 'b');
    expect(await service.projectIdForTask('task-1'), 'b');
  });

  test('null Project clears both direct link and Project membership', () async {
    final projectStore = ProjectStore(executor: database);
    final taskStore = TaskStore(executor: database);
    await taskStore.save([Task(id: 'task-1', title: 'کار')]);
    await projectStore.save([
      ProjectPlan(id: 'a', title: 'الف', itemIds: const ['task-1']),
    ]);
    final service = TaskProjectAssignmentService(store: projectStore);

    final result = await service.assign(taskId: 'task-1', projectId: null);

    expect(result.single.itemIds, isEmpty);
    expect((await taskStore.load()).single.projectId, isNull);
    expect(await service.projectIdForTask('task-1'), isNull);
  });

  test('TaskStore direct assignment stays synchronized with Project membership', () async {
    final projectStore = ProjectStore(executor: database);
    final taskStore = TaskStore(executor: database);
    await projectStore.save([ProjectPlan(id: 'project-a', title: 'الف')]);
    await taskStore.save([Task(
      id: 'task-direct',
      title: 'کار مستقیم',
      projectId: 'project-a',
    )]);

    expect((await projectStore.load()).single.itemIds, ['task-direct']);
    expect(
      await database.runSelect(
        'SELECT project_id FROM project_items WHERE task_id = ?',
        const <Object?>['task-direct'],
      ).then((rows) => rows.single['project_id']),
      'project-a',
    );

    await taskStore.save([Task(id: 'task-direct', title: 'کار مستقل')]);
    expect((await projectStore.load()).single.itemIds, isEmpty);
    expect(
      await database.runSelect(
        'SELECT COUNT(*) AS count FROM project_items WHERE task_id = ?',
        const <Object?>['task-direct'],
      ).then((rows) => (rows.single['count'] as num).toInt()),
      0,
    );
  });

  test('createProject persists through the canonical ProjectStore boundary', () async {
    final store = ProjectStore(executor: database);
    final service = TaskProjectAssignmentService(store: store);

    final created = await service.createProject(
      id: 'project-created',
      title: 'پروژه جدید',
    );

    expect(created.id, 'project-created');
    expect(created.title, 'پروژه جدید');
    expect((await store.load()).single.id, 'project-created');
  });

  test('unknown Project fails without changing either Task or Project links', () async {
    final projectStore = ProjectStore(executor: database);
    final taskStore = TaskStore(executor: database);
    await taskStore.save([Task(id: 'task-1', title: 'کار')]);
    await projectStore.save([
      ProjectPlan(id: 'a', title: 'الف', itemIds: const ['task-1']),
    ]);
    final service = TaskProjectAssignmentService(store: projectStore);

    await expectLater(
      service.assign(taskId: 'task-1', projectId: 'missing'),
      throwsArgumentError,
    );
    expect((await projectStore.load()).single.itemIds, ['task-1']);
    expect((await taskStore.load()).single.projectId, isNull);
  });

  test('unknown Task cannot create a dangling Project membership', () async {
    final projectStore = ProjectStore(executor: database);
    await projectStore.save([ProjectPlan(id: 'a', title: 'الف')]);
    final service = TaskProjectAssignmentService(store: projectStore);

    await expectLater(
      service.assign(taskId: 'missing-task', projectId: 'a'),
      throwsArgumentError,
    );
    expect((await projectStore.load()).single.itemIds, isEmpty);
  });

  test('Project assignment enforces Center and Category graph edges atomically', () async {
    final projectStore = ProjectStore(executor: database);
    final taskStore = TaskStore(executor: database);
    final centerStore = CenterStore(executor: database);
    final categoryStore = ProjectCategoryStore(executor: database);

    await centerStore.create(id: 'center-guard', name: 'مرکز');
    await taskStore.save([
      Task(id: 'task-center-guard', title: 'کار مرکز', centerId: 'center-guard'),
    ]);
    await taskStore.createCategory('دسته پیوند');
    final category = (await taskStore.loadCategoryOptions())
        .singleWhere((item) => item.name == 'دسته پیوند');
    await taskStore.save([
      Task(id: 'task-center-guard', title: 'کار مرکز', centerId: 'center-guard'),
      Task(
        id: 'task-category-guard',
        title: 'کار دسته',
        categoryId: category.id,
      ),
    ]);
    await projectStore.save([
      ProjectPlan(id: 'project-center-guard', title: 'پروژه مرکز'),
      ProjectPlan(id: 'project-category-guard', title: 'پروژه دسته'),
    ]);
    final service = TaskProjectAssignmentService(store: projectStore);

    await expectLater(
      service.assign(
        taskId: 'task-center-guard',
        projectId: 'project-center-guard',
      ),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      service.assign(
        taskId: 'task-category-guard',
        projectId: 'project-category-guard',
      ),
      throwsA(isA<StateError>()),
    );
    expect(
      (await taskStore.load()).map((task) => task.projectId),
      everyElement(isNull),
    );
    expect((await projectStore.load()).every((project) => project.itemIds.isEmpty), isTrue);

    await centerStore.linkProject('center-guard', 'project-center-guard');
    await categoryStore.linkCategory('project-category-guard', category.id);
    await service.assign(
      taskId: 'task-center-guard',
      projectId: 'project-center-guard',
    );
    await service.assign(
      taskId: 'task-category-guard',
      projectId: 'project-category-guard',
    );

    final persisted = {
      for (final task in await taskStore.load()) task.id: task.projectId,
    };
    expect(persisted['task-center-guard'], 'project-center-guard');
    expect(persisted['task-category-guard'], 'project-category-guard');
    expect(
      (await projectStore.load())
          .singleWhere((project) => project.id == 'project-center-guard')
          .itemIds,
      ['task-center-guard'],
    );
  });

  test('Task and Project assignment survives file database close and reopen', () async {
    final directory = await Directory.systemTemp.createTemp('arvin-project-assignment-');
    final databaseFile = File('${directory.path}/arvin.sqlite');
    NativeDatabase? firstDatabase;
    NativeDatabase? reopenedDatabase;
    try {
      firstDatabase = NativeDatabase(databaseFile);
      final taskStore = TaskStore(executor: firstDatabase);
      final projectStore = ProjectStore(executor: firstDatabase);
      await taskStore.save([Task(id: 'persistent-task', title: 'کار پایدار')]);
      await projectStore.save([
        ProjectPlan(id: 'persistent-project', title: 'پروژه پایدار'),
      ]);

      await TaskProjectAssignmentService(store: projectStore).assign(
        taskId: 'persistent-task',
        projectId: 'persistent-project',
      );
      await firstDatabase.close();
      firstDatabase = null;

      reopenedDatabase = NativeDatabase(databaseFile);
      final reopenedTasks = TaskStore(executor: reopenedDatabase);
      final reopenedProjects = ProjectStore(executor: reopenedDatabase);

      expect((await reopenedTasks.load()).single.projectId, 'persistent-project');
      expect((await reopenedProjects.load()).single.itemIds, ['persistent-task']);
      expect(
        await TaskProjectAssignmentService(store: reopenedProjects)
            .projectIdForTask('persistent-task'),
        'persistent-project',
      );
    } finally {
      if (firstDatabase != null) await firstDatabase.close();
      if (reopenedDatabase != null) await reopenedDatabase.close();
      await directory.delete(recursive: true);
    }
  });

}
