import 'package:arvin/models/goal_project.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/task_project_assignment_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:drift/native.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/services/task_store.dart';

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
}
