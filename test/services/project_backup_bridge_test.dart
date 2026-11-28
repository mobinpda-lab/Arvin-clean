import 'package:arvin/backup_manager.dart';
import 'package:arvin/models/goal_project.dart';
import 'package:arvin/models/person_reference.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/services/project_backup_bridge.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/project_category_store.dart';
import 'package:arvin/services/calendar_sync_plan_service.dart';
import 'package:arvin/services/external_calendar_link_store.dart';
import 'package:arvin/services/task_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:drift/native.dart';

class _RecordingBackupManager extends ArvinBackupManager {
  List<ProjectPlan>? capturedProjects;
  List<Task>? capturedTasks;
  List<ExternalCalendarEventLink>? capturedCalendarLinks;
  List<String>? capturedCategories;
  List<TaskCategoryOption>? capturedCategoryRecords;
  List<ProjectCategoryLink>? capturedProjectCategoryLinks;
  List<String>? capturedTags;
  List<PersonReference>? capturedPeople;

  @override
  Future<String?> backupCanonicalTasks(
    Iterable<Task> tasks, {
    Map<String, dynamic>? settings,
    Iterable<ProjectPlan>? projects,
    Iterable<ExternalCalendarEventLink>? calendarLinks,
    Iterable<String>? categories,
    Iterable<TaskCategoryOption>? categoryRecords,
    Iterable<ProjectCategoryLink>? projectCategoryLinks,
    Iterable<String>? tags,
    Iterable<PersonReference>? people,
    String? encryptionPassphrase,
  }) async {
    capturedTasks = List<Task>.of(tasks);
    capturedProjects = projects == null ? null : List<ProjectPlan>.of(projects);
    capturedCalendarLinks = calendarLinks == null
        ? null
        : List<ExternalCalendarEventLink>.of(calendarLinks);
    capturedCategories = categories == null ? null : List<String>.of(categories);
    capturedCategoryRecords = categoryRecords == null ? null : List<TaskCategoryOption>.of(categoryRecords);
    capturedProjectCategoryLinks = projectCategoryLinks == null ? null : List<ProjectCategoryLink>.of(projectCategoryLinks);
    capturedTags = tags == null ? null : List<String>.of(tags);
    capturedPeople = people == null ? null : List<PersonReference>.of(people);
    return 'arvin-test-backup.json';
  }
}

void main() {
  late NativeDatabase database;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    database = NativeDatabase.memory();
  });

  tearDown(() async => database.close());

  test('backup always includes Projects from canonical ProjectStore', () async {
    final store = ProjectStore(executor: database);
    await TaskStore(executor: database).save([Task(id: 't1', title: 'کار')]);
    await store.save([
      ProjectPlan(id: 'p1', title: 'پروژه', itemIds: ['t1']),
    ]);
    final taskStore = TaskStore(executor: database);
    await taskStore.createCategory('دسته پروژه');
    final category = (await taskStore.loadCategoryOptions()).single;
    final categoryLinks = ProjectCategoryStore(executor: database);
    await categoryLinks.linkCategory('p1', category.id);
    final link = ExternalCalendarEventLink(
      reminderId: 'task-due:t1',
      calendarId: '42',
      eventId: 'event-t1',
      lastSyncedFingerprint: 'fingerprint-t1',
    );
    await ExternalCalendarLinkStore().save([link]);
    final manager = _RecordingBackupManager();
    final bridge = ProjectBackupBridge(
      projectStore: store,
      backupManager: manager,
      taskStore: taskStore,
      projectCategoryStore: categoryLinks,
    );
    final task = Task(id: 't1', title: 'کار');

    final fileName = await bridge.backup([task]);

    expect(fileName, 'arvin-test-backup.json');
    expect(manager.capturedTasks?.single.id, 't1');
    expect(manager.capturedProjects?.single.id, 'p1');
    expect(manager.capturedProjects?.single.itemIds, ['t1']);
    expect(manager.capturedCalendarLinks?.single.eventId, 'event-t1');
    expect(manager.capturedCategories, isNotNull);
    expect(manager.capturedCategoryRecords, isNotNull);
    expect(manager.capturedProjectCategoryLinks?.single.projectId, 'p1');
    expect(manager.capturedProjectCategoryLinks?.single.categoryId, category.id);
    expect(manager.capturedCategoryRecords?.single.id, category.id);
    expect(manager.capturedTags, isNotNull);
    expect(manager.capturedPeople, isNotNull);
  });

  test('restore recreates stable Category and Project links after a clean import', () async {
    final store = ProjectStore(executor: database);
    final taskStore = TaskStore(executor: database);
    final relationStore = ProjectCategoryStore(executor: database);
    final bridge = ProjectBackupBridge(
      projectStore: store,
      taskStore: taskStore,
      projectCategoryStore: relationStore,
    );
    final candidate = (
      tasks: <Task>[],
      settings: null,
      projects: [ProjectPlan(id: 'restore-project', title: 'پروژه بازیابی')],
      hasProjects: true,
      calendarLinks: null,
      categories: null,
      categoryRecords: const [
        TaskCategoryOption(
          id: 'restore-category-id',
          name: 'دسته بازیابی',
          isArchived: false,
        ),
      ],
      projectCategoryLinks: const [
        ProjectCategoryLink(
          projectId: 'restore-project',
          categoryId: 'restore-category-id',
        ),
      ],
      tags: null,
      people: null,
      hasPeople: false,
    );

    await bridge.restoreProjects(candidate);

    expect(
      (await taskStore.loadCategoryOptions()).single.id,
      'restore-category-id',
    );
    expect(
      await relationStore.categoryIdsForProject('restore-project'),
      ['restore-category-id'],
    );
    expect(
      await relationStore.projectIdsForCategory('restore-category-id'),
      ['restore-project'],
    );
  });

  test('restore writes candidate Projects through canonical ProjectStore', () async {
    final store = ProjectStore(executor: database);
    final bridge = ProjectBackupBridge(
      projectStore: store,
      taskStore: TaskStore(executor: database),
      projectCategoryStore: ProjectCategoryStore(executor: database),
    );
    final candidate = (
      tasks: <Task>[],
      settings: null,
      projects: [ProjectPlan(id: 'p2', title: 'بازیابی')],
      hasProjects: true,
      calendarLinks: null,
      categories: null,
      categoryRecords: null,
      projectCategoryLinks: null,
      tags: null,
      people: null,
      hasPeople: false,
    );

    await bridge.restoreProjects(candidate);

    final restored = await store.load();
    expect(restored, hasLength(1));
    expect(restored.single.id, 'p2');
    expect(restored.single.title, 'بازیابی');
  });
}
