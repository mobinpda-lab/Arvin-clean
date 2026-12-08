import 'package:arvin/backup_manager.dart';
import 'package:arvin/models/goal_project.dart';
import 'package:arvin/models/person_reference.dart';
import 'package:arvin/models/center.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/services/project_backup_bridge.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/project_category_store.dart';
import 'package:arvin/services/center_store.dart';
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
  List<Center>? capturedCenters;
  List<Map<String,dynamic>>? capturedCenterProjectLinks;
  List<Map<String, String>>? capturedPersonDirectoryExclusions;

  @override
  Future<String?> backupCanonicalTasks(
    Iterable<Task> tasks, {
    Map<String, dynamic>? settings,
    Iterable<ProjectPlan>? projects,
    Iterable<ExternalCalendarEventLink>? calendarLinks,
    Iterable<String>? categories,
    Iterable<TaskCategoryOption>? categoryRecords,
    Iterable<ProjectCategoryLink>? projectCategoryLinks,
    Iterable<Center>? centers,
    Iterable<Map<String,dynamic>>? centerProjectLinks,
    Iterable<String>? tags,
    Iterable<PersonReference>? people,
    Iterable<Map<String, String>>? personDirectoryExclusions,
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
    capturedPersonDirectoryExclusions = personDirectoryExclusions == null
        ? null
        : personDirectoryExclusions
            .map((entry) => Map<String, String>.from(entry))
            .toList();
    capturedCenters=centers==null?null:List<Center>.of(centers);capturedCenterProjectLinks=centerProjectLinks?.map((v)=>Map<String,dynamic>.from(v)).toList();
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
    final centerStore=CenterStore(executor:database);await centerStore.create(id:'center-p1',name:'مرکز پروژه');await centerStore.linkProject('center-p1','p1');
    final link = ExternalCalendarEventLink(
      reminderId: 'task-due:t1',
      calendarId: '42',
      eventId: 'event-t1',
      lastSyncedFingerprint: 'fingerprint-t1',
    );
    await ExternalCalendarLinkStore().save([link]);
    await taskStore.restorePeopleDirectoryExclusions([
      <String, String>{
        'personId': 'excluded-person',
        'excludedAt': '2026-12-08T08:00:00.000Z',
      },
    ]);
    final manager = _RecordingBackupManager();
    final bridge = ProjectBackupBridge(
      projectStore: store,
      backupManager: manager,
      taskStore: taskStore,
      projectCategoryStore: categoryLinks,
      centerStore: centerStore,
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
    expect(manager.capturedPersonDirectoryExclusions, [
      <String, String>{
        'personId': 'excluded-person',
        'excludedAt': '2026-12-08T08:00:00.000Z',
      },
    ]);
    expect(manager.capturedCenters?.single.id,'center-p1');expect(manager.capturedCenterProjectLinks?.single['centerId'],'center-p1');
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
    final CanonicalBackupCandidate candidate = (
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
      centers: const [], centerProjectLinks: const [], hasCenters: false,
      tags: null,
      people: null,
      hasPeople: false,
      personDirectoryExclusions: null,
      hasPersonDirectoryExclusions: false,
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

  test('failed restore rolls Project links back before Project endpoints', () async {
    final projectStore = ProjectStore(executor: database);
    final taskStore = TaskStore(executor: database);
    final relationStore = ProjectCategoryStore(executor: database);
    final oldProject = ProjectPlan(id: 'old-project', title: 'پروژه قبلی');
    await projectStore.save([oldProject]);
    await taskStore.createCategory('دسته قبلی');
    final oldCategory = (await taskStore.loadCategoryOptions()).single;
    await relationStore.linkCategory(oldProject.id, oldCategory.id);
    final previousCategories =
        await taskStore.loadCategoryOptions(includeArchived: true);
    final previousCategoryRows = await database.runSelect(
      'SELECT id, name, is_archived FROM categories ORDER BY id',
      const [],
    );
    final previousProjectRows = await database.runSelect(
      'SELECT id FROM projects ORDER BY id',
      const [],
    );
    final previousProjectCategoryRows = await database.runSelect(
      'SELECT project_id, category_id FROM project_categories ORDER BY project_id, category_id',
      const [],
    );
    final previousTaskCategoryRows = await database.runSelect(
      'SELECT id, category_id FROM tasks ORDER BY id',
      const [],
    );
    final previousLinks = await relationStore.loadAllLinks();

    await expectLater(
      runRestoreWithRollback<void>(
        recoveryBackup: 'emergency.json',
        apply: () async {
          await taskStore.mergeCategoryRecords(const [
            TaskCategoryOption(
              id: 'new-category',
              name: 'دسته واردشده',
              isArchived: false,
            ),
          ]);
          await projectStore.save([
            oldProject,
            ProjectPlan(id: 'new-project', title: 'پروژه واردشده'),
          ]);
          await relationStore.mergeLinks(const [
            ProjectCategoryLink(
              projectId: 'new-project',
              categoryId: 'new-category',
            ),
          ]);
          throw StateError('injected after Project-Category restore');
        },
        rollback: () async {
          await relationStore.replaceAllLinks(previousLinks);
          await projectStore.replaceAll([oldProject]);
          await taskStore.restoreCategoryRecords(
            previousCategories,
            importedIds: const <String>['new-category'],
            importedNames: const <String>['دسته واردشده'],
          );
        },
      ),
      throwsA(isA<RestoreExecutionFailure>().having(
        (failure) => failure.rolledBack,
        'rolledBack',
        isTrue,
      )),
    );

    expect((await projectStore.load()).map((project) => project.id), ['old-project']);
    expect(
      (await relationStore.loadAllLinks())
          .map((link) => '${link.projectId}:${link.categoryId}'),
      ['old-project:${oldCategory.id}'],
    );
    final categories = await taskStore.loadCategoryOptions(includeArchived: true);
    // The imported Category was absent from the pre-restore snapshot. Rollback
    // must restore that exact state; only previously existing Categories keep
    // their original Archived value.
    expect(
      categories.map((category) => '${category.id}|${category.name}|${category.isArchived}').toList(),
      previousCategories
          .map((category) => '${category.id}|${category.name}|${category.isArchived}')
          .toList(),
    );
    expect(
      await database.runSelect(
        'SELECT id, name, is_archived FROM categories ORDER BY id',
        const [],
      ),
      previousCategoryRows,
    );
    expect(
      await database.runSelect('SELECT id FROM projects ORDER BY id', const []),
      previousProjectRows,
    );
    expect(
      await database.runSelect(
        'SELECT project_id, category_id FROM project_categories ORDER BY project_id, category_id',
        const [],
      ),
      previousProjectCategoryRows,
    );
    expect(
      await database.runSelect(
        'SELECT id, category_id FROM tasks ORDER BY id',
        const [],
      ),
      previousTaskCategoryRows,
    );
  });

  test('restore writes candidate Projects through canonical ProjectStore', () async {
    final store = ProjectStore(executor: database);
    final bridge = ProjectBackupBridge(
      projectStore: store,
      taskStore: TaskStore(executor: database),
      projectCategoryStore: ProjectCategoryStore(executor: database),
    );
    final CanonicalBackupCandidate candidate = (
      tasks: <Task>[],
      settings: null,
      projects: [ProjectPlan(id: 'p2', title: 'بازیابی')],
      hasProjects: true,
      calendarLinks: null,
      categories: null,
      categoryRecords: null,
      projectCategoryLinks: null,
      centers: const [], centerProjectLinks: const [], hasCenters: false,
      tags: null,
      people: null,
      hasPeople: false,
      personDirectoryExclusions: null,
      hasPersonDirectoryExclusions: false,
    );

    await bridge.restoreProjects(candidate);

    final restored = await store.load();
    expect(restored, hasLength(1));
    expect(restored.single.id, 'p2');
    expect(restored.single.title, 'بازیابی');
  });

  test('restore merges Center graph atomically without deleting local Centers or links',
      () async {
    final projectStore = ProjectStore(executor: database);
    final taskStore = TaskStore(executor: database);
    final centerStore = CenterStore(executor: database);
    await projectStore.save(<ProjectPlan>[
      ProjectPlan(id: 'local-project', title: 'پروژه محلی'),
      ProjectPlan(id: 'imported-project', title: 'پروژه واردشده'),
    ]);
    await centerStore.create(id: 'local-center', name: 'مرکز محلی');
    await centerStore.linkProject('local-center', 'local-project');

    final bridge = ProjectBackupBridge(
      projectStore: projectStore,
      taskStore: taskStore,
      projectCategoryStore: ProjectCategoryStore(executor: database),
      centerStore: centerStore,
    );
    final importedCenter = Center(
      id: 'imported-center',
      name: 'مرکز واردشده',
      createdAt: DateTime.utc(2026, 11, 29),
      updatedAt: DateTime.utc(2026, 11, 29),
    );
    CanonicalBackupCandidate candidate({
      required List<Map<String, dynamic>> links,
    }) => (
      tasks: <Task>[],
      settings: null,
      projects: <ProjectPlan>[
        ProjectPlan(id: 'imported-project', title: 'پروژه واردشده'),
      ],
      hasProjects: false,
      calendarLinks: null,
      categories: null,
      categoryRecords: null,
      projectCategoryLinks: null,
      centers: <Center>[importedCenter],
      centerProjectLinks: links,
      hasCenters: true,
      tags: null,
      people: null,
      hasPeople: false,
      personDirectoryExclusions: null,
      hasPersonDirectoryExclusions: false,
    );

    await bridge.restoreProjects(candidate(
      links: <Map<String, dynamic>>[
        <String, dynamic>{
          'centerId': 'imported-center',
          'projectId': 'imported-project',
        },
      ],
    ));

    expect(
      (await centerStore.load()).map((center) => center.id).toSet(),
      <String>{'local-center', 'imported-center'},
    );
    expect(
      await centerStore.projectIdsForCenter('local-center'),
      <String>['local-project'],
    );
    expect(
      await centerStore.projectIdsForCenter('imported-center'),
      <String>['imported-project'],
    );

    final invalidCenter = Center(
      id: 'center-must-rollback',
      name: 'مرکز نامعتبر',
      createdAt: DateTime.utc(2026, 11, 29),
      updatedAt: DateTime.utc(2026, 11, 29),
    );
    final invalidCandidate = (
      tasks: <Task>[],
      settings: null,
      projects: <ProjectPlan>[],
      hasProjects: false,
      calendarLinks: null,
      categories: null,
      categoryRecords: null,
      projectCategoryLinks: null,
      centers: <Center>[invalidCenter],
      centerProjectLinks: <Map<String, dynamic>>[
        <String, dynamic>{
          'centerId': 'center-must-rollback',
          'projectId': 'missing-project',
        },
      ],
      hasCenters: true,
      tags: null,
      people: null,
      hasPeople: false,
      personDirectoryExclusions: null,
      hasPersonDirectoryExclusions: false,
    );
    await expectLater(
      bridge.restoreProjects(invalidCandidate),
      throwsA(anything),
    );
    expect(await centerStore.findById('center-must-rollback'), isNull);
    expect(
      (await centerStore.load()).map((center) => center.id).toSet(),
      <String>{'local-center', 'imported-center'},
    );
    expect(
      await centerStore.projectIdsForCenter('local-center'),
      <String>['local-project'],
    );
    expect(
      await centerStore.projectIdsForCenter('imported-center'),
      <String>['imported-project'],
    );
  });

}
