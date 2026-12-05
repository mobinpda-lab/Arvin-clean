import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arvin/models/task.dart';
import 'package:arvin/models/person_reference.dart';
import 'package:arvin/models/recurrence.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/project_category_store.dart';
import 'package:arvin/models/goal_project.dart';
import 'package:arvin/services/task_storage_lock.dart';
import 'package:arvin/services/g1_drift_schema.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('TaskStore preserves completed state across save and load', () async {
    final store = TaskStore();
    await store.save(<Task>[
      Task(
        id: 'completed-1',
        title: 'Completed task',
        description: 'Must survive scheduled backup',
        tags: <String>['backup'],
        completed: true,
      ),
    ]);

    final loaded = await store.load();

    expect(loaded, hasLength(1));
    expect(loaded.single.id, 'completed-1');
    expect(loaded.single.title, 'Completed task');
    expect(loaded.single.completed, isTrue);
  });


  test('TaskStore preserves disabled checklist rows without activating them', () async {
    await TaskStore.resetTestDatabase();
    final store = TaskStore();
    await store.save(<Task>[
      Task(
        id: 'checklist-disabled',
        title: 'آماده‌سازی',
        checklist: const ['[ ] کیف', '[x] کتاب'],
        checklistEnabled: false,
      ),
    ]);

    final loaded = (await TaskStore().load()).single;
    expect(loaded.checklistEnabled, isFalse);
    expect(loaded.checklist, const ['[ ] کیف', '[x] کتاب']);
    expect(loaded.isNotebookItem, isFalse);
  });

  test('legacy checklist payload stays enabled and Notebook membership stays explicit', () {
    final legacyTask = Task.fromJson(<String, dynamic>{
      'id': 'legacy-task-checklist',
      'title': 'کار قدیمی',
      'checklist': <String>['[ ] کیف'],
    });
    expect(legacyTask.checklistEnabled, isTrue);
    expect(legacyTask.isNotebookItem, isFalse);

    final notebookChecklist = Task(
      id: 'legacy-checklist-note',
      title: 'چک‌لیست دفترچه',
      checklist: const ['[ ] مورد'],
      notebookKind: NotebookItemKind.checklist,
    );
    expect(notebookChecklist.isNotebookChecklist, isTrue);
    expect(notebookChecklist.isNotebookItem, isTrue);
  });

  test('TaskStore preserves explicit All-Day due-date state', () async {
    final store = TaskStore();
    await store.save(<Task>[
      Task(
        id: 'all-day-1',
        title: 'All day',
        dueDate: DateTime(2026, 10, 5),
        allDay: true,
      ),
    ]);

    final loaded = await store.load();
    expect(loaded.single.dueDate, DateTime(2026, 10, 5));
    expect(loaded.single.allDay, isTrue);
  });

  test('TaskStore keeps legacy tasks timed when All-Day flag is absent', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      TaskStore.key,
      '[{"id":"legacy-timed","title":"Legacy","dueDate":"2026-10-05T00:00:00.000"}]',
    );

    final loaded = await TaskStore().load();
    expect(loaded.single.allDay, isFalse);
  });

  test('TaskStore remains compatible with older data without completed', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      TaskStore.key,
      '[{"id":"old-1","title":"Old task","description":"legacy","tags":[],"archived":false,"trashed":false}]',
    );

    final loaded = await TaskStore().load();

    expect(loaded, hasLength(1));
    expect(loaded.single.id, 'old-1');
    expect(loaded.single.completed, isFalse);
  });

  test('TaskStore preserves FollowUp completion state across save and load', () async {
    final store = TaskStore();
    final followUpDate = DateTime.utc(2026, 9, 3, 10);
    await store.save(<Task>[
      Task(
        id: 'followup-1',
        title: 'Follow-up task',
        followUpEnabled: true,
        followUps: <FollowUp>[
          FollowUp(
            id: 'fu-1',
            dateTime: followUpDate,
            note: 'Call customer',
            reminderDate: DateTime.utc(2026, 9, 3, 9, 45),
            completed: true,
          ),
        ],
      ),
    ]);

    final loaded = await store.load();

    expect(loaded.single.followUps, hasLength(1));
    expect(loaded.single.followUps.single.id, 'fu-1');
    expect(loaded.single.followUps.single.note, 'Call customer');
    expect(
      loaded.single.followUps.single.reminderDate,
      DateTime.utc(2026, 9, 3, 9, 45),
    );
    expect(loaded.single.followUps.single.completed, isTrue);
  });

  test('concurrent canonical mutations preserve both changes', () async {
    final store = TaskStore();
    await store.save(<Task>[Task(id: 'task-1', title: 'Original')]);

    await Future.wait<void>([
      store.mutate<void>((tasks) {
        tasks.single.title = 'Renamed';
      }),
      store.mutate<void>((tasks) {
        tasks.single.tags = <String>['important'];
      }),
    ]);

    final loaded = await store.load();
    expect(loaded.single.title, 'Renamed');
    expect(loaded.single.tags, <String>['important']);
  });

  test('concurrent TaskStore initialization shares one ready executor', () async {
    await TaskStore.resetTestDatabase();
    final first = TaskStore();
    final second = TaskStore();

    final results = await Future.wait<List<Task>>([
      first.load(),
      second.load(),
    ]);

    expect(results, hasLength(2));
    expect(results.every((tasks) => tasks.isEmpty), isTrue);
    await first.save(<Task>[Task(id: 'shared-init', title: 'Ready')]);
    expect((await second.load()).single.id, 'shared-init');
  });

  test('TaskStore reset waits for accepted work before closing its database',
      () async {
    await TaskStore.resetTestDatabase();
    await TaskStore().load();

    final workStarted = Completer<void>();
    final releaseWork = Completer<void>();
    final acceptedWork = TaskStorageLock.synchronized<void>(() async {
      workStarted.complete();
      await releaseWork.future;
    });
    await workStarted.future;

    var resetCompleted = false;
    final reset = TaskStore.resetTestDatabase().then((_) {
      resetCompleted = true;
    });
    await Future<void>.delayed(Duration.zero);
    expect(resetCompleted, isFalse);

    releaseWork.complete();
    await Future.wait<void>([acceptedWork, reset]);
    expect(resetCompleted, isTrue);

    // A later operation receives a fresh executor, not the closed instance.
    expect(await TaskStore().load(), isEmpty);
  });

  test('a fresh TaskStore instance sees the canonical write', () async {
    final writer = TaskStore();
    await writer.save(<Task>[
      Task(id: 'fresh-read-1', title: 'Persisted task'),
    ]);

    final reader = TaskStore();
    final loaded = await reader.load();

    expect(loaded, hasLength(1));
    expect(loaded.single.id, 'fresh-read-1');
    expect(loaded.single.title, 'Persisted task');
  });


  test('canonical taxonomy catalog preserves unassigned categories and tags', () async {
    final store = TaskStore();
    await store.save(<Task>[
      Task(id: 'taxonomy-1', title: 'A', category: 'موجود', tags: <String>['مهم']),
    ]);

    await store.createCategory('بدون استفاده');
    await store.createTag('برچسب مستقل');

    expect(await store.loadCategories(), containsAll(<String>['موجود', 'بدون استفاده']));
    expect(await store.loadTags(), containsAll(<String>['مهم', 'برچسب مستقل']));

    await store.deleteCategoryCatalog('بدون استفاده');
    await store.deleteTagCatalog('برچسب مستقل');

    expect(await store.loadCategories(), isNot(contains('بدون استفاده')));
    expect(await store.loadTags(), isNot(contains('برچسب مستقل')));
    expect(await store.load(), hasLength(1));
  });

  test('Category rename and archive preserve one stable identity and Project links', () async {
    final database = NativeDatabase.memory();
    try {
      final store = TaskStore(executor: database);
      final projects = ProjectStore(executor: database);
      final links = ProjectCategoryStore(executor: database);
      await store.save([
        Task(id: 'category-task', title: 'کار دسته‌دار', category: 'دسته اول'),
      ]);
      final before = (await store.loadCategoryOptions()).single;
      await projects.save([
        ProjectPlan(id: 'category-project', title: 'پروژه مرتبط'),
      ]);
      await links.linkCategory('category-project', before.id);

      await store.renameCategoryCatalog('دسته اول', 'دسته دوم');
      final renamed = (await store.loadCategoryOptions()).single;
      expect(renamed.id, before.id);
      expect(renamed.name, 'دسته دوم');
      expect((await store.load()).single.category, 'دسته دوم');
      expect(await links.projectIdsForCategory(before.id), ['category-project']);

      await store.deleteCategoryCatalog('دسته دوم');
      final archived = (await store.loadCategoryOptions(includeArchived: true)).single;
      expect(archived.id, before.id);
      expect(archived.isArchived, isTrue);
      expect(await links.projectIdsForCategory(before.id), ['category-project']);
      expect((await projects.load()).single.id, 'category-project');
    } finally {
      await database.close();
    }
  });

  test('TaskStore rejects malformed canonical document instead of empty fallback',
      () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(TaskStore.key, '{"not":"a-list"}');

    expect(TaskStore().load(), throwsA(isA<FormatException>()));
  });

  test('FollowUp remains compatible with older data without completed', () {
    final followUp = FollowUp.fromJson(<String, dynamic>{
      'id': 'legacy-fu',
      'dateTime': '2026-09-03T10:00:00.000Z',
      'note': 'Legacy follow-up',
    });

    expect(followUp.completed, isFalse);
  });
  test('TaskStore preserves repeat definition and occurrence history', () async {
    final store = TaskStore();
    final occurrence = DateTime(2026, 10, 8, 9);
    await store.save(<Task>[
      Task(
        id: 'repeat-history-1',
        title: 'Recurring task',
        reminderDate: occurrence,
        recurrence: RecurrenceRule(
          frequency: RecurrenceFrequency.weekly,
          interval: 1,
          startDate: occurrence,
          count: 4,
        ),
        occurrenceHistory: <String, Map<String, dynamic>>{
          occurrence.toIso8601String(): <String, dynamic>{
            'scheduledDate': occurrence.toIso8601String(),
            'status': RecurrenceOccurrenceStatus.completed.name,
            'completionDate': DateTime(2026, 10, 8, 9, 15).toIso8601String(),
            'result': 'done',
          },
        },
      ),
    ]);

    final loaded = await TaskStore().load();
    final task = loaded.single;

    expect(task.recurrence?.count, 4);
    expect(task.recurrence?.startDate, occurrence);
    expect(
      task.occurrenceHistory[occurrence.toIso8601String()]?['status'],
      RecurrenceOccurrenceStatus.completed.name,
    );
    expect(
      task.occurrenceHistory[occurrence.toIso8601String()]?['result'],
      'done',
    );
  });


  test('TaskStore recovers recurrence from preserved legacy envelope when dedicated column is null', () async {
    final executor = NativeDatabase.memory();
    await G1DriftSchema.install(executor);
    await G1DriftSchema.markLegacyMigrationComplete(executor);
    final recurrence = const RecurrenceRule(
      frequency: RecurrenceFrequency.daily,
      interval: 2,
      active: true,
    ).toJson();
    final payload = <String, dynamic>{
      'id': 'legacy-repeat',
      'title': 'تکرار قدیمی',
      'reminderDate': DateTime(2026, 10, 8, 9).toIso8601String(),
      'recurrence': recurrence,
      'archived': false,
      'trashed': false,
      'completed': false,
      'followUps': <dynamic>[],
      'tags': <String>[],
      'checklist': <String>[],
    };
    await executor.runInsert(
      '''INSERT INTO tasks (
        id, storage_ordinal, title, description, created_at, updated_at, due_date,
        follow_up_enabled, follow_up_date, category, notebook_kind, reminder_date,
        priority, archived, trashed, completed, recurrence_json, legacy_payload_json
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
      <Object?>[
        'legacy-repeat', 0, 'تکرار قدیمی', '', null, null, null,
        0, null, null, null, DateTime(2026, 10, 8, 9).toIso8601String(),
        'none', 0, 0, 0, null, jsonEncode(payload),
      ],
    );

    final loaded = await TaskStore(executor: executor).load();
    expect(loaded.single.recurrence?.active, isTrue);
    expect(loaded.single.recurrence?.interval, 2);
    await executor.close();
  });


  test('removing a Person directory entry preserves Task and Follow-up relations in SQLite', () async {
    await TaskStore.resetTestDatabase();
    final store = TaskStore();
    const personId = 'person-deleted-history';
    final person = PersonReference(id: personId, displayName: 'شخص آزمون');
    await store.savePeopleDirectory(<PersonReference>[person]);
    await store.save(<Task>[
      Task(
        id: 'task-deleted-person-history',
        title: 'کار دارای سابقه پیگیری',
        followUpEnabled: true,
        followUps: <FollowUp>[
          FollowUp(
            id: 'followup-deleted-person-history',
            dateTime: DateTime.utc(2026, 10, 15, 10),
            note: 'حفظ سابقه پس از حذف شخص',
            personIds: const <String>[personId],
            waitingForResponse: true,
          ),
        ],
      ),
    ]);

    final before = await store.load();
    expect(before, hasLength(1));
    expect(before.single.followUps.single.personIds, contains(personId));

    // Person directory records are independent of canonical Task/Follow-up rows.
    await store.savePeopleDirectory(const <PersonReference>[]);

    final reloaded = await TaskStore().load();
    expect(await TaskStore().loadPeopleDirectory(), isEmpty);
    expect(reloaded, hasLength(1));
    expect(reloaded.single.id, 'task-deleted-person-history');
    expect(reloaded.single.followUps, hasLength(1));
    expect(reloaded.single.followUps.single.id, 'followup-deleted-person-history');
    expect(reloaded.single.followUps.single.personIds, <String>[personId]);
    expect(reloaded.single.followUps.single.waitingForResponse, isTrue);
  });

  test('TaskStore persists completedAt and Follow-up history together', () async {
    await TaskStore.resetTestDatabase();
    try {
      final store = TaskStore();
      final completedAt = DateTime(2026, 10, 30, 13, 45);
      final followUp = FollowUp(
        id: 'completed-history-follow-up',
        dateTime: DateTime(2026, 10, 29, 10),
        note: 'Actual recorded action',
      );
      await store.save(<Task>[
        Task(
          id: 'completed-with-history',
          title: 'Completed task',
          completed: true,
          completedAt: completedAt,
          followUps: <FollowUp>[followUp],
        ),
      ]);

      final loaded = (await TaskStore().load()).single;
      expect(loaded.completed, isTrue);
      expect(loaded.completedAt, completedAt);
      expect(loaded.followUps, hasLength(1));
      expect(loaded.followUps.single.id, followUp.id);
      expect(loaded.followUps.single.note, followUp.note);
    } finally {
      await TaskStore.resetTestDatabase();
    }
  });


  test('does not resurrect the last deleted Task Reminder after SQLite reopen', () async {
    final directory =
        await Directory.systemTemp.createTemp('arvin-task-reminder-delete-');
    final databaseFile = File('${directory.path}/arvin.sqlite');
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(TaskStore.key, '[]');
    var database = NativeDatabase(databaseFile);

    try {
      var store = TaskStore(executor: database);
      final reminderDate = DateTime.utc(2026, 10, 31, 9, 30);
      await store.save(<Task>[
        Task(
          id: 'delete-last-reminder',
          title: 'Reminder deletion',
          taskReminders: <TaskReminder>[
            TaskReminder(
              id: 'last-reminder',
              title: 'آخرین یادآور',
              date: reminderDate,
              sequence: 1,
            ),
          ],
        ),
      ]);

      await database.close();
      database = NativeDatabase(databaseFile);
      store = TaskStore(executor: database);
      final taskBeforeDelete = (await store.load()).single;
      expect(taskBeforeDelete.taskReminders, hasLength(1));
      expect(taskBeforeDelete.taskReminders.single.id, 'last-reminder');

      taskBeforeDelete.taskReminders.clear();
      await store.save(<Task>[taskBeforeDelete]);

      await database.close();
      database = NativeDatabase(databaseFile);
      final taskAfterReopen =
          (await TaskStore(executor: database).load()).single;

      expect(taskAfterReopen.taskReminders, isEmpty);
    } finally {
      await database.close();
      await directory.delete(recursive: true);
    }
  });


  test('legacy preference import seeds canonical Category identity after v9 migration and survives reopen', () async {
    final preferences = await SharedPreferences.getInstance();
    const categoryName = 'دسته مهاجرتی';
    await preferences.setString(
      TaskStore.key,
      jsonEncode(<Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'legacy-category-task',
          'title': 'کار قدیمی',
          'description': '',
          'category': categoryName,
          'tags': <String>[],
          'archived': false,
          'trashed': false,
          'completed': false,
        },
      ]),
    );

    final directory = await Directory.systemTemp.createTemp('arvin-legacy-category-');
    final file = File('${directory.path}/legacy-category.sqlite');
    final firstDatabase = NativeDatabase(file);
    try {
      final firstStore = TaskStore(executor: firstDatabase);
      final tasks = await firstStore.load();
      expect(tasks, hasLength(1));
      expect(tasks.single.category, categoryName);

      final categories = await firstStore.loadCategoryOptions();
      final canonical = categories.singleWhere((item) => item.name == categoryName);
      expect(canonical.id, isNotEmpty);

      final taskRows = await firstDatabase.runSelect(
        'SELECT category_id FROM tasks WHERE id = ?',
        const <Object?>['legacy-category-task'],
      );
      expect(taskRows.single['category_id'], canonical.id);

      final legacyCatalog = await firstDatabase.runSelect(
        'SELECT name FROM taxonomy_categories WHERE name = ?',
        const <Object?>[categoryName],
      );
      expect(legacyCatalog, isEmpty,
          reason: 'New imports must not write to the retired taxonomy catalog.');
    } finally {
      await firstDatabase.close();
    }

    final reopenedDatabase = NativeDatabase(file);
    try {
      final reopenedStore = TaskStore(executor: reopenedDatabase);
      final reopenedCategories = await reopenedStore.loadCategoryOptions();
      final canonical = reopenedCategories.singleWhere(
        (item) => item.name == categoryName,
      );
      final taskRows = await reopenedDatabase.runSelect(
        'SELECT category_id FROM tasks WHERE id = ?',
        const <Object?>['legacy-category-task'],
      );
      expect(taskRows.single['category_id'], canonical.id);
      expect((await reopenedStore.load()).single.id, 'legacy-category-task');
    } finally {
      await reopenedDatabase.close();
      await directory.delete(recursive: true);
    }
  });


  test('reconciles post-v9 taxonomy writes on every open without unarchiving Categories', () async {
    final directory =
        await Directory.systemTemp.createTemp('arvin-post-v9-category-reconcile-');
    final file = File('${directory.path}/arvin.sqlite');
    var database = NativeDatabase(file);
    final now = DateTime.utc(2026, 11, 28).toIso8601String();

    try {
      await G1DriftSchema.install(database);
      await G1DriftSchema.markLegacyMigrationComplete(database);

      for (final name in <String>['دسته قدیمی', 'دسته بدون کار', 'دسته بایگانی']) {
        await database.runInsert(
          'INSERT INTO taxonomy_categories (name, created_at) VALUES (?, ?)',
          <Object?>[name, now],
        );
      }
      await database.runInsert(
        '''INSERT INTO categories
           (id, name, legacy_name, is_archived, created_at, updated_at)
           VALUES (?, ?, ?, 1, ?, ?)''',
        <Object?>[
          'archived-category-id',
          'دسته بایگانی',
          'دسته بایگانی',
          now,
          now,
        ],
      );
      await database.runInsert(
        '''INSERT INTO tasks
           (id, storage_ordinal, title, description, follow_up_enabled,
            priority, archived, trashed, completed, category)
           VALUES (?, 0, ?, ?, 0, ?, 0, 0, 0, ?)''',
        <Object?>[
          'legacy-post-v9-task',
          'کار قدیمی',
          '',
          'none',
          'دسته قدیمی',
        ],
      );

      final store = TaskStore(executor: database);
      final tasks = await store.load();
      final categories = await store.loadCategoryOptions(includeArchived: true);
      final legacyCategory = categories.singleWhere(
        (category) => category.name == 'دسته قدیمی',
      );
      final unusedCategory = categories.singleWhere(
        (category) => category.name == 'دسته بدون کار',
      );
      final archivedCategory = categories.singleWhere(
        (category) => category.name == 'دسته بایگانی',
      );

      expect(tasks.single.id, 'legacy-post-v9-task');
      expect(tasks.single.categoryId, legacyCategory.id);
      expect(legacyCategory.id, startsWith('category-legacy-'));
      expect(unusedCategory.id, startsWith('category-legacy-'));
      expect(archivedCategory.id, 'archived-category-id');
      expect(archivedCategory.isArchived, isTrue);
      expect(
        await database.runSelect('SELECT * FROM project_categories', const []),
        isEmpty,
        reason: 'Legacy Task Category names must never infer Project↔Category links.',
      );
      expect(
        (await database.runSelect(
          'SELECT COUNT(*) AS count FROM categories',
          const [],
        )).single['count'],
        3,
      );

      await database.close();
      database = NativeDatabase(file);
      final reopened = TaskStore(executor: database);
      final reopenedCategories =
          await reopened.loadCategoryOptions(includeArchived: true);
      expect(
        reopenedCategories.where((category) => category.name == 'دسته قدیمی'),
        hasLength(1),
      );
      expect(
        reopenedCategories.singleWhere(
          (category) => category.id == 'archived-category-id',
        ).isArchived,
        isTrue,
      );
      expect(
        (await database.runSelect(
          'SELECT COUNT(*) AS count FROM categories',
          const [],
        )).single['count'],
        3,
      );
    } finally {
      await database.close();
      await directory.delete(recursive: true);
    }
  });

  test('five SQLite close reopen cycles preserve Task identity, relations, metadata and NULLs',
      () async {
    final directory =
        await Directory.systemTemp.createTemp('arvin-five-sqlite-cycles-');
    final databaseFile = File('${directory.path}/durability.sqlite');
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(TaskStore.key, '[]');
    var database = NativeDatabase(databaseFile);

    final occurrence = DateTime.utc(2026, 10, 3, 6);
    String? canonicalCategoryId;
    final followUp = FollowUp(
      id: 'durability-follow-up',
      dateTime: DateTime.utc(2026, 10, 2, 8),
      note: 'رابطه باید حفظ شود',
      result: null,
    );
    final original = Task(
      id: 'durability-task',
      title: 'چرخه دوام SQLite',
      description: 'چرخه صفر',
      tags: const ['durability-tag'],
      category: 'دسته دوام',
      centerId: null,
      projectId: null,
      categoryId: null,
      checklist: const ['[ ] مورد اول', '[ ] مورد دوم'],
      checklistOccurrences: {
        occurrence.toIso8601String(): const ['[x] مورد اول', '[ ] مورد دوم'],
      },
      occurrenceHistory: {
        occurrence.toIso8601String(): {
          'scheduledDate': occurrence.toIso8601String(),
          'status': 'completed',
          'completionDate': DateTime.utc(2026, 10, 3, 6, 5).toIso8601String(),
        },
      },
      followUps: [followUp],
      extensionData: const {
        'durabilityMetadata': {'source': 'five-cycle-test', 'version': 1},
        'nullableMetadata': null,
      },
    );

    try {
      await TaskStore(executor: database).save([original]);

      for (var cycle = 1; cycle <= 5; cycle++) {
        final store = TaskStore(executor: database);
        final current = (await store.load()).single;
        current.description = 'پس از چرخه $cycle';
        await store.save([current]);

        await database.close();
        database = NativeDatabase(databaseFile);
        final reopenedStore = TaskStore(executor: database);
        final loaded = (await reopenedStore.load()).single;

        final mirroredOccurrences = await database.runSelect(
          'SELECT occurrence_key FROM task_occurrences WHERE task_id = ?',
          <Object?>[loaded.id],
        );
        expect(
          mirroredOccurrences.map((row) => row['occurrence_key']).toList(),
          <String>[occurrence.toIso8601String()],
          reason: 'normalized occurrence mirror must be replaced exactly in cycle $cycle',
        );
        final mirroredChecklistItems = await database.runSelect(
          '''SELECT value FROM task_occurrence_checklist_items
             WHERE task_id = ? AND occurrence_key = ? ORDER BY item_ordinal''',
          <Object?>[loaded.id, occurrence.toIso8601String()],
        );
        expect(
          mirroredChecklistItems.map((row) => row['value']).toList(),
          <String>['[x] مورد اول', '[ ] مورد دوم'],
          reason: 'normalized checklist occurrence must remain exact in cycle $cycle',
        );

        expect(loaded.description, 'پس از چرخه $cycle',
            reason: 'write survived cycle $cycle');
        expect(loaded.id, 'durability-task', reason: 'cycle $cycle');
        expect(loaded.title, 'چرخه دوام SQLite', reason: 'cycle $cycle');
        expect(loaded.tags, const ['durability-tag'], reason: 'cycle $cycle');
        expect(loaded.category, 'دسته دوام', reason: 'cycle $cycle');
        expect(loaded.centerId, isNull, reason: 'cycle $cycle');
        expect(loaded.projectId, isNull, reason: 'cycle $cycle');
        final categoryRows = await database.runSelect(
          'SELECT id FROM categories WHERE name = ? COLLATE NOCASE',
          <Object?>['دسته دوام'],
        );
        expect(categoryRows, hasLength(1), reason: 'cycle $cycle');
        final persistedCategoryId = categoryRows.single['id'] as String;
        canonicalCategoryId ??= persistedCategoryId;
        expect(
          persistedCategoryId,
          canonicalCategoryId,
          reason: 'canonical Category identity must remain stable in cycle $cycle',
        );
        expect(
          loaded.categoryId,
          canonicalCategoryId,
          reason: 'Task Category relation must survive cycle $cycle',
        );
        expect(loaded.checklistOccurrences[occurrence.toIso8601String()],
            const ['[x] مورد اول', '[ ] مورد دوم'], reason: 'cycle $cycle');
        expect(loaded.occurrenceHistory[occurrence.toIso8601String()]?['status'],
            'completed', reason: 'cycle $cycle');
        expect(loaded.followUps.single.id, 'durability-follow-up',
            reason: 'cycle $cycle');
        expect(loaded.followUps.single.result, isNull, reason: 'cycle $cycle');
        expect(loaded.extensionData['durabilityMetadata'],
            const {'source': 'five-cycle-test', 'version': 1},
            reason: 'cycle $cycle');
        expect(loaded.extensionData.containsKey('nullableMetadata'), isTrue,
            reason: 'cycle $cycle');
        expect(loaded.extensionData['nullableMetadata'], isNull,
            reason: 'cycle $cycle');

      }
    } finally {
      await database.close();
      await directory.delete(recursive: true);
    }
  });


}
