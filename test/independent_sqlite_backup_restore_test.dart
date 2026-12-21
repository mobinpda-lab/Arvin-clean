import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:arvin/backup_manager.dart';
import 'support/flutter_async_cleanup.dart';
import 'package:flutter/material.dart';
import 'package:arvin/services/task_storage_lock.dart';
import 'package:arvin/services/external_calendar_link_store.dart';
import 'package:arvin/backup_page.dart';
import 'package:arvin/backup_service.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/models/person_reference.dart';
import 'package:arvin/models/center.dart' as domain;
import 'package:arvin/services/center_store.dart';
import 'package:arvin/models/goal_project.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/project_category_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FileBackedBackupService extends ArvinBackupService {
  _FileBackedBackupService(this.file);

  final File file;

  @override
  String createBackupFileName(DateTime dateTime) => file.uri.pathSegments.last;

  @override
  Future<void> writeBackup({
    required String directoryUri,
    required Map<String, dynamic> payload,
    required String fileName,
    bool uploadToCloud = true,
    String? encryptionPassphrase,
  }) async {
    final bytes = await prepareBackupBytes(
      payload,
      passphrase: encryptionPassphrase,
    );
    await file.writeAsBytes(bytes, flush: true);
  }

  @override
  Future<Map<String, dynamic>?> readBackup({String? passphrase}) async {
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    return decodeBackupBytes(
      Uint8List.fromList(bytes),
      passphrase: passphrase,
    );
  }
}


class _DirectoryBackupService extends ArvinBackupService {
  _DirectoryBackupService(this.directory);

  final Directory directory;
  String sourceFileName = 'source.json';
  String nextWriteName = 'backup.json';

  @override
  String createBackupFileName(DateTime dateTime) => nextWriteName;

  @override
  Future<void> writeBackup({
    required String directoryUri,
    required Map<String, dynamic> payload,
    required String fileName,
    bool uploadToCloud = true,
    String? encryptionPassphrase,
  }) async {
    final bytes = await prepareBackupBytes(
      payload,
      passphrase: encryptionPassphrase,
    );
    // This fake is used by a WidgetTest. Keep the filesystem boundary
    // synchronous so dart:io does not depend on FakeAsync event-loop pumping;
    // the bytes still round-trip through a real temporary file.
    File('${directory.path}/$fileName').writeAsBytesSync(bytes, flush: true);
  }

  @override
  Future<Map<String, dynamic>?> readBackup({String? passphrase}) async {
    final file = File('${directory.path}/$sourceFileName');
    if (!file.existsSync()) return null;
    return decodeBackupBytes(
      Uint8List.fromList(file.readAsBytesSync()),
      passphrase: passphrase,
    );
  }
}


Future<void> _pumpStableFrames(WidgetTester tester) async {
  for (var frame = 0; frame < 10; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('independent SQLite A to file backup to SQLite B survives repeated restore and rollback',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      ArvinBackupManager.directoryKey: 'file-backed-independent-restore',
    });

    final directory = await Directory.systemTemp.createTemp(
      'arvin-independent-backup-restore-',
    );
    final databaseAFile = File('${directory.path}/database-a.sqlite');
    final databaseBFile = File('${directory.path}/database-b.sqlite');
    final backupFile = File('${directory.path}/database-a-backup.json');
    final secondBackupFile = File('${directory.path}/database-a-backup-second.json');
    var databaseA = NativeDatabase(databaseAFile);
    var databaseB = NativeDatabase(databaseBFile);

    try {
      expect(databaseAFile.path, isNot(databaseBFile.path));

      final storeA = TaskStore(executor: databaseA);
      final projectStoreA = ProjectStore(executor: databaseA);
      final centerStoreA = CenterStore(executor: databaseA);
      final centerA = domain.Center(
        id: 'independent-backup-center',
        name: 'مرکز مستقل',
        createdAt: DateTime.utc(2026, 11, 20),
        updatedAt: DateTime.utc(2026, 11, 21),
      );
      await centerStoreA.upsert(<domain.Center>[centerA]);
      const taskId = 'independent-backup-task';
      final projectA = ProjectPlan(
        id: 'independent-backup-project',
        title: 'پروژه با شناسه تاریخی مرکز',
        itemIds: const <String>[taskId],
        legacyFields: const <String, dynamic>{
          'legacyCenterId': 'historical-center-42',
        },
      );
      const personId = 'independent-backup-person';
      const followUpId = 'independent-backup-follow-up';
      const olderFollowUpId = 'independent-backup-follow-up-older';
      final task = Task.fromJson(<String, dynamic>{
        'id': taskId,
        'centerId': 'independent-backup-center',
        'title': 'داده مستقل پایگاه A',
        'description': 'رابطه‌ها و فیلدهای nullable باید حفظ شوند',
        'category': 'پروژه مستقل',
        'tags': <String>['پشتیبان'],
        'checklist': <String>['مرحله اول', 'مرحله دوم'],
        'occurrenceHistory': <String, dynamic>{
          '2026-11-20T08:00:00.000Z': <String, dynamic>{
            'status': 'completed',
            'completionDate': null,
            'result': null,
            'futureOccurrenceField': <String, dynamic>{'revision': 9, 'kept': true},
          },
        },
        'checklistOccurrences': <String, dynamic>{
          '2026-11-20T08:00:00.000Z': <String>['مرحله اول انجام شد', 'مرحله دوم باقی است'],
        },
        'notebookKind': null,
        'templateTaskId': null,
        'focusDate': null,
        'recurrence': null,
        'futureTaskField': <String, dynamic>{'retained': true, 'revision': 4},
        'taskReminders': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'backup-reminder',
            'title': 'یادآور پشتیبان',
            'date': '2026-11-20T07:15:00.000',
            'isAllDay': false,
            'sequence': 1,
            'futureReminderField': <String, dynamic>{'retained': true, 'revision': 2},
          },
        ],
        'people': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': personId,
            'displayName': 'شخص پشتیبان',
          },
        ],
        'followUps': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': followUpId,
            'dateTime': '2026-11-20T07:00:00.000',
            'title': 'پیگیری جدیدتر',
            'note': 'تاریخچه و رابطه شخص',
            'completed': false,
            'waitingForResponse': true,
            'futureFollowUpField': <String, dynamic>{'retained': true, 'revision': 3},
            'personIds': <String>[personId],
          },
          <String, dynamic>{
            'id': olderFollowUpId,
            'dateTime': '2026-11-19T07:00:00.000',
            'title': 'پیگیری قدیمی‌تر',
            'note': 'سابقه قبلی باید حفظ شود',
            'completed': true,
            'waitingForResponse': false,
          },
        ],
      });

      // Establish Project endpoints before Task membership. SQLite enforces
      // project_items.task_id immediately, so linking the not-yet-inserted Task
      // here would make this independent-backup fixture invalid at source.
      await projectStoreA.upsert(<ProjectPlan>[
        projectA.copyWith(itemIdsSpecified: false),
      ]);
      await centerStoreA.linkProject(centerA.id, projectA.id);
      await storeA.createCategory('دسته مستقل بدون اتکا به UI');
      await storeA.createCategory('پروژه مستقل');
      await storeA.createTag('برچسب مستقل');
      final sourceCategoryRecords =
          await storeA.loadCategoryOptions(includeArchived: true);
      final projectCategory = sourceCategoryRecords.singleWhere(
        (category) => category.name == 'دسته مستقل بدون اتکا به UI',
      );
      final taskCategory = sourceCategoryRecords.singleWhere(
        (category) => category.name == 'پروژه مستقل',
      );
      final projectCategoryStoreA = ProjectCategoryStore(executor: databaseA);
      await projectCategoryStoreA.linkCategory(projectA.id, projectCategory.id);
      await projectCategoryStoreA.linkCategory(projectA.id, taskCategory.id);
      await storeA.save(<Task>[task]);
      await storeA.savePeopleDirectory(task.people);
      // Add the relationship only after both foreign-key endpoints exist.
      await projectStoreA.replaceAll(<ProjectPlan>[projectA]);

      final sourceTasks = await storeA.load();
      expect(sourceTasks, hasLength(1));
      expect(sourceTasks.single.id, taskId);
      expect(sourceTasks.single.followUps, hasLength(2));
      expect(
        sourceTasks.single.orderedFollowUps.map((item) => item.id).toList(),
        <String>[followUpId, olderFollowUpId],
        reason: 'The source snapshot must contain both canonical FollowUps before backup.',
      );

      final backupService = _FileBackedBackupService(backupFile);
      final manager = ArvinBackupManager(service: backupService);
      final backupName = await manager.backupCanonicalTasks(
        sourceTasks,
        projects: await projectStoreA.load(),
        categories: await storeA.loadCategories(),
        categoryRecords: sourceCategoryRecords,
        projectCategoryLinks: await projectCategoryStoreA.loadAllLinks(),
        tags: await storeA.loadTags(),
        people: await storeA.loadPeopleDirectory(),
        centers: await centerStoreA.load(),
        centerProjectLinks: await centerStoreA.loadAllProjectLinks(),
      );

      expect(backupName, 'database-a-backup.json');
      expect(await backupFile.exists(), isTrue);
      expect(await backupFile.length(), greaterThan(0));

      // Database B is a separate SQLite file and starts with no user records.
      expect(await TaskStore(executor: databaseB).load(), isEmpty);
      expect(await ProjectStore(executor: databaseB).load(), isEmpty);
      final candidate = await manager.restoreCanonicalBackup();
      expect(candidate, isNotNull);
      final firstCandidate = candidate!;
      expect(firstCandidate.tasks, hasLength(1));
      expect(firstCandidate.tasks.single.id, taskId);
      expect(firstCandidate.projects, hasLength(1));
      expect(
        firstCandidate.projectCategoryLinks,
        unorderedEquals(<ProjectCategoryLink>[
          ProjectCategoryLink(projectId: projectA.id, categoryId: projectCategory.id),
          ProjectCategoryLink(projectId: projectA.id, categoryId: taskCategory.id),
        ]),
      );
      expect(firstCandidate.hasCenters, isTrue);
      expect(firstCandidate.centers?.single.id, centerA.id);
      expect(firstCandidate.centerProjectLinks, <Map<String, dynamic>>[
        <String, dynamic>{'centerId': centerA.id, 'projectId': projectA.id},
      ]);
      expect(
        firstCandidate.projects.single.legacyFields['legacyCenterId'],
        'historical-center-42',
      );

      Future<void> applyCandidate(
        CanonicalBackupCandidate candidateToApply,
      ) async {
        final storeB = TaskStore(executor: databaseB);
        if (candidateToApply.hasCenters) {
          await CenterStore(executor: databaseB).upsert(candidateToApply.centers!);
        }
        if (candidateToApply.categoryRecords != null) {
          await storeB.mergeCategoryRecords(candidateToApply.categoryRecords!);
        }
        final projectStoreB = ProjectStore(executor: databaseB);
        if (candidateToApply.hasProjects) {
          // First create only Project endpoints; project_items must wait until
          // Task rows exist in the independent destination database.
          await projectStoreB.upsert(
            candidateToApply.projects.map(
              (project) => project.copyWith(itemIdsSpecified: false),
            ),
          );
        }
        if (candidateToApply.projectCategoryLinks != null) {
          await ProjectCategoryStore(executor: databaseB)
              .mergeLinks(candidateToApply.projectCategoryLinks!);
        }
        if (candidateToApply.centerProjectLinks != null) {
          await CenterStore(executor: databaseB)
              .mergeProjectLinks(candidateToApply.centerProjectLinks!);
        }
        await storeB.save(candidateToApply.tasks);
        if (candidateToApply.hasProjects) {
          await projectStoreB.replaceAll(candidateToApply.projects);
        }
        await storeB.mergeCatalogs(
          categories: candidateToApply.categoryRecords == null
              ? candidateToApply.categories ?? const <String>[]
              : const <String>[],
          tags: candidateToApply.tags ?? const <String>[],
        );
        if (candidateToApply.people != null) {
          await storeB.savePeopleDirectory(candidateToApply.people!);
        }
      }

      await applyCandidate(firstCandidate);

      Future<void> verifyDatabaseB({required Task expectedTask}) async {
        final storeB = TaskStore(executor: databaseB);
        final restoredTasks = await storeB.load();
        expect(restoredTasks, hasLength(1));
        final restored = restoredTasks.single;
        expect(restored.id, taskId);
        expect(restored.centerId, 'independent-backup-center');
        expect(restored.title, expectedTask.title);
        expect(restored.description, expectedTask.description);
        expect(restored.checklist, <String>['مرحله اول', 'مرحله دوم']);
        expect(restored.followUps, hasLength(2));
        expect(
          restored.orderedFollowUps.map((item) => item.id).toList(),
          <String>[followUpId, olderFollowUpId],
          reason: 'Backup/Restore must preserve every FollowUp and canonical newest-first order',
        );
        expect(restored.orderedFollowUps.last.note, 'سابقه قبلی باید حفظ شود');
        final restoredLatestFollowUp = restored.followUps.singleWhere(
          (item) => item.id == followUpId,
        );
        expect(restoredLatestFollowUp.personIds, <String>[personId]);
        expect(restoredLatestFollowUp.extensionData['futureFollowUpField'], {'retained': true, 'revision': 3});
        expect(restored.taskReminders.single.extensionData['futureReminderField'], {'retained': true, 'revision': 2});
        expect(restored.extensionData['futureTaskField'], {'retained': true, 'revision': 4});
        expect(restored.people.map((person) => person.id), <String>[personId]);
        expect(restored.categoryId, taskCategory.id);

        expect(
          restored.occurrenceHistory['2026-11-20T08:00:00.000Z'],
          <String, dynamic>{
            'status': 'completed',
            'completionDate': null,
            'result': null,
            'futureOccurrenceField': <String, dynamic>{'revision': 9, 'kept': true},
          },
        );
        expect(
          restored.checklistOccurrences['2026-11-20T08:00:00.000Z'],
          <String>['مرحله اول انجام شد', 'مرحله دوم باقی است'],
        );
        final occurrenceRows = await databaseB.runSelect(
          'SELECT state_json FROM task_occurrences WHERE task_id = ? AND occurrence_key = ?',
          <Object?>[taskId, '2026-11-20T08:00:00.000Z'],
        );
        expect(occurrenceRows, hasLength(1));
        expect(
          jsonDecode(occurrenceRows.single['state_json'] as String),
          restored.occurrenceHistory['2026-11-20T08:00:00.000Z'],
        );
        final occurrenceChecklistRows = await databaseB.runSelect(
          '''SELECT item_ordinal, value FROM task_occurrence_checklist_items
             WHERE task_id = ? AND occurrence_key = ? ORDER BY item_ordinal''',
          <Object?>[taskId, '2026-11-20T08:00:00.000Z'],
        );
        expect(
          occurrenceChecklistRows.map((row) => row['value']).toList(),
          <String>['مرحله اول انجام شد', 'مرحله دوم باقی است'],
        );
        expect(
          occurrenceChecklistRows.map((row) => row['item_ordinal']).toList(),
          <int>[0, 1],
        );

        // Compare the complete canonical Task envelope, not only selected
        // fields, so unknown/nullable/model-owned data cannot silently drift.
        expect(restored.toJson(), expectedTask.toJson());
        final portable = restored.toJson();
        for (final key in const <String>[
          'notebookKind',
          'templateTaskId',
          'focusDate',
          'recurrence',
        ]) {
          expect(portable.containsKey(key), isTrue, reason: '$key was omitted');
          expect(portable[key], isNull, reason: '$key changed');
        }

        expect(await storeB.loadCategories(), contains('دسته مستقل بدون اتکا به UI'));
        expect(await storeB.loadTags(), contains('برچسب مستقل'));
        final restoredCategoryRecords =
            await storeB.loadCategoryOptions(includeArchived: true);
        expect(
          restoredCategoryRecords.singleWhere(
            (category) => category.name == projectCategory.name,
          ).id,
          projectCategory.id,
        );
        expect(
          restoredCategoryRecords.singleWhere(
            (category) => category.name == taskCategory.name,
          ).id,
          taskCategory.id,
        );
        final restoredCategoryLinks =
            ProjectCategoryStore(executor: databaseB);
        expect(
          await restoredCategoryLinks.categoryIdsForProject(
            'independent-backup-project',
          ),
          unorderedEquals(<String>[projectCategory.id, taskCategory.id]),
        );
        expect(
          await restoredCategoryLinks.projectIdsForCategory(projectCategory.id),
          <String>['independent-backup-project'],
        );
        expect(
          (await TaskStore(executor: databaseB).loadPeopleDirectory())
              .map((person) => person.id),
          contains(personId),
        );
        final restoredCenters = await CenterStore(executor: databaseB).load();
        expect(restoredCenters, hasLength(1));
        expect(restoredCenters.single.id, 'independent-backup-center');
        expect(restoredCenters.single.name, 'مرکز مستقل');
        expect(
          await CenterStore(executor: databaseB)
              .projectIdsForCenter('independent-backup-center'),
          <String>['independent-backup-project'],
        );
        final restoredProjects = await ProjectStore(executor: databaseB).load();
        expect(restoredProjects, hasLength(1));
        expect(restoredProjects.single.id, 'independent-backup-project');
        expect(restoredProjects.single.itemIds, <String>[taskId]);
        expect(restoredProjects.single.centerIds, <String>['independent-backup-center']);
        expect(
          restoredProjects.single.categoryIds,
          unorderedEquals(<String>[projectCategory.id, taskCategory.id]),
        );
        final projectItems = await databaseB.runSelect(
          'SELECT task_id FROM project_items WHERE project_id = ? ORDER BY ordinal',
          const <Object?>['independent-backup-project'],
        );
        expect(projectItems.map((row) => row['task_id']), <String>[taskId]);
        expect(
          restoredProjects.single.legacyFields['legacyCenterId'],
          'historical-center-42',
        );

        final taskPeople = await databaseB.runSelect(
          'SELECT person_id FROM task_people WHERE task_id = ?',
          <Object?>[taskId],
        );
        expect(taskPeople.map((row) => row['person_id']), <String>[personId]);
        final followUpPeople = await databaseB.runSelect(
          'SELECT person_id FROM follow_up_people WHERE follow_up_id = ?',
          <Object?>[followUpId],
        );
        expect(followUpPeople.map((row) => row['person_id']), <String>[personId]);

        final integrity = await databaseB.runSelect(
          'PRAGMA integrity_check',
          const [],
        );
        expect(integrity.single.values.single, 'ok');
        expect(
          await databaseB.runSelect('PRAGMA foreign_key_check', const []),
          isEmpty,
        );
      }

      await verifyDatabaseB(expectedTask: sourceTasks.single);

      // Reopen the independent destination database before the second backup
      // and verify both Task and historical Project metadata survive process
      // restart, not just the in-memory restore session.
      await databaseB.close();
      databaseB = NativeDatabase(databaseBFile);
      await verifyDatabaseB(expectedTask: sourceTasks.single);

      // Create a genuinely independent second backup file from a newer
      // Database A snapshot. The second restore must read this different file,
      // not invoke the first manager/service again.
      final secondSourceTask = Task.fromJson(<String, dynamic>{
        ...sourceTasks.single.toJson(),
        'description': 'نسخه دوم مستقل پایگاه A',
      });
      await storeA.save(<Task>[secondSourceTask]);
      final secondSourceTasks = await storeA.load();
      expect(secondSourceTasks, hasLength(1));
      expect(secondSourceTasks.single.id, taskId);
      final secondBackupService = _FileBackedBackupService(secondBackupFile);
      final secondManager = ArvinBackupManager(service: secondBackupService);
      final secondBackupName = await secondManager.backupCanonicalTasks(
        secondSourceTasks,
        projects: await projectStoreA.load(),
        categories: await storeA.loadCategories(),
        categoryRecords: await storeA.loadCategoryOptions(includeArchived: true),
        projectCategoryLinks: await projectCategoryStoreA.loadAllLinks(),
        tags: await storeA.loadTags(),
        people: await storeA.loadPeopleDirectory(),
        centers: await centerStoreA.load(),
        centerProjectLinks: await centerStoreA.loadAllProjectLinks(),
      );
      expect(secondBackupName, 'database-a-backup-second.json');
      expect(await secondBackupFile.exists(), isTrue);
      expect(await secondBackupFile.length(), greaterThan(0));
      expect(secondBackupFile.path, isNot(backupFile.path));
      expect(
        await secondBackupFile.readAsBytes(),
        isNot(equals(await backupFile.readAsBytes())),
      );

      // Re-read through the second manager, proving the independent file is
      // the actual restore input.
      final secondCandidate = await secondManager.restoreCanonicalBackup();
      expect(secondCandidate, isNotNull);
      expect(secondCandidate!.tasks.single.description, 'نسخه دوم مستقل پایگاه A');
      expect(secondCandidate.projects, hasLength(1));
      expect(secondCandidate.hasCenters, isTrue);
      expect(secondCandidate.centers?.single.id, centerA.id);
      expect(secondCandidate.centerProjectLinks, isNotEmpty);
      expect(
        secondCandidate.projects.single.legacyFields['legacyCenterId'],
        'historical-center-42',
      );
      await applyCandidate(secondCandidate);
      await verifyDatabaseB(expectedTask: secondSourceTasks.single);
      final taskCount = await databaseB.runSelect(
        'SELECT COUNT(*) AS count FROM tasks',
        const [],
      );
      final followUpCount = await databaseB.runSelect(
        'SELECT COUNT(*) AS count FROM follow_ups',
        const [],
      );
      expect((taskCount.single['count'] as num).toInt(), 1);
      expect((followUpCount.single['count'] as num).toInt(), 2);
      final taskPersonCount = await databaseB.runSelect(
        'SELECT COUNT(*) AS count FROM task_people',
        const [],
      );
      final followUpPersonCount = await databaseB.runSelect(
        'SELECT COUNT(*) AS count FROM follow_up_people',
        const [],
      );
      expect((taskPersonCount.single['count'] as num).toInt(), 1);
      expect((followUpPersonCount.single['count'] as num).toInt(), 1);

      // Inject a failure after a real write to Database B and require the
      // rollback path to restore the complete prior Task snapshot.
      final storeB = TaskStore(executor: databaseB);
      final beforeFailure = await storeB.load();
      await expectLater(
        runRestoreWithRollback<void>(
          recoveryBackup: secondBackupFile.path,
          apply: () async {
            await storeB.save(<Task>[
              Task(id: 'failed-candidate-task', title: 'نباید باقی بماند'),
            ]);
            throw StateError('injected failure after Database B write');
          },
          rollback: () => storeB.save(beforeFailure),
        ),
        throwsA(
          isA<RestoreExecutionFailure>().having(
            (failure) => failure.rolledBack,
            'rolledBack',
            isTrue,
          ),
        ),
      );
      await verifyDatabaseB(expectedTask: secondSourceTasks.single);
      final failedCandidateRows = await databaseB.runSelect(
        'SELECT id FROM tasks WHERE id = ?',
        const <Object?>['failed-candidate-task'],
      );
      expect(failedCandidateRows, isEmpty);
    } finally {
      // This is a plain Flutter test, not a WidgetTest. Always attempt both
      // executor closes and directory cleanup, even if an earlier close fails.
      try {
        await databaseA.close();
      } finally {
        try {
          await databaseB.close();
        } finally {
          await directory.delete(recursive: true);
        }
      }
    }
  });
  testWidgets('BackupPage restores through the production pipeline and rolls back all touched stores',
      (tester) async {
    TaskStorageLock.setWorkRunnerForTesting(
      (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
    );
    addTearDown(TaskStorageLock.resetWorkRunnerForTesting);
    SharedPreferences.setMockInitialValues(<String, Object>{
      ArvinBackupManager.directoryKey: 'unused',
    });

    Future<T> storage<T>(Future<T> future, String operation) =>
        waitForRealAsync(
          tester,
          future,
          timeout: const Duration(seconds: 30),
          operation: operation,
        );

    final directory = await storage(
      Directory.systemTemp.createTemp('arvin-backup-page-independent-restore-'),
      'Create isolated BackupPage SQLite directory',
    );
    final fileA = File('${directory.path}/database-a.sqlite');
    final fileB = File('${directory.path}/database-b.sqlite');
    final databaseA = NativeDatabase(fileA);
    final databaseB = NativeDatabase(fileB);
    final taskA = TaskStore(executor: databaseA);
    final taskB = TaskStore(executor: databaseB);
    final projectA = ProjectStore(executor: databaseA);
    final projectB = ProjectStore(executor: databaseB);
    final centerA = CenterStore(executor: databaseA);
    final centerB = CenterStore(executor: databaseB);
    final categoryLinksB = ProjectCategoryStore(executor: databaseB);
    final calendarLinksA = ExternalCalendarLinkStore(
      preferencesKey: 'arvin.test.independent.restore.source.calendar',
    );
    final calendarLinksB = ExternalCalendarLinkStore(
      preferencesKey: 'arvin.test.independent.restore.calendar',
    );

    final service = _DirectoryBackupService(directory);
    final manager = ArvinBackupManager(service: service);
    try {
      await storage(
        manager.setDirectory(directory.path),
        'Set independent BackupPage directory',
      );
      final center = domain.Center(
        id: 'restore-center-a',
        name: 'مرکز نسخه پشتیبان',
        createdAt: DateTime.utc(2026, 11, 20),
        updatedAt: DateTime.utc(2026, 11, 21),
      );
      await storage(centerA.upsert([center]), 'Create source Center');
      await storage(taskA.createCategory('دسته پشتیبان'), 'Create source Category');
      await storage(taskA.createTag('برچسب پشتیبان'), 'Create source Tag');
      await storage(
        taskA.createTag('برچسب مستقل بدون کار'),
        'Create unused source Tag catalog entry',
      );
      final sourceCategoryRecords = await storage(
        taskA.loadCategoryOptions(includeArchived: true),
        'Load source Category records',
      );
      final sourceCategory = sourceCategoryRecords.singleWhere(
        (category) => category.name == 'دسته پشتیبان',
      );
      final sourceProject = ProjectPlan(
        id: 'restore-project-a',
        title: 'پروژه نسخه پشتیبان',
        itemIds: const <String>['restore-task-a'],
      );
      // Establish the Center → Project → Category path before saving the
      // Center+Category Task. Add project_items only after the Task endpoint
      // exists, because SQLite enforces that foreign key immediately.
      await storage(
        projectA.upsert([sourceProject.copyWith(itemIdsSpecified: false)]),
        'Save source Project endpoint',
      );
      await storage(
        centerA.linkProject(center.id, sourceProject.id),
        'Link source Center and Project',
      );
      final sourceProjectCategoryLinks =
          ProjectCategoryStore(executor: databaseA);
      await storage(
        sourceProjectCategoryLinks.linkCategory(
          sourceProject.id,
          sourceCategory.id,
        ),
        'Link source Project and Category',
      );
      const occurrenceKey = '2026-11-20T08:00:00.000Z';
      const sourceOccurrenceState = <String, dynamic>{
        'status': 'completed',
        'completionDate': null,
        'result': 'تاریخچه باید در مسیر واقعی پشتیبان حفظ شود',
      };
      const sourceChecklistOccurrence = <String>['مرحله حفظ اطلاعات انجام شد'];
      final sourceTask = Task.fromJson(<String, dynamic>{
        'id': 'restore-task-a',
        'title': 'کار موجود در پشتیبان',
        'description': 'باید از پایگاه A به B منتقل شود',
        'centerId': center.id,
        'category': 'دسته پشتیبان',
        'tags': <String>['برچسب پشتیبان'],
        'checklist': <String>['مرحله حفظ اطلاعات'],
        'occurrenceHistory': <String, dynamic>{
          occurrenceKey: sourceOccurrenceState,
        },
        'checklistOccurrences': <String, dynamic>{
          occurrenceKey: sourceChecklistOccurrence,
        },
        'people': <Map<String, dynamic>>[
          <String, dynamic>{'id': 'restore-person-a', 'displayName': 'شخص پشتیبان'},
        ],
        'followUps': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'restore-follow-up-a',
            'dateTime': '2026-11-20T08:00:00.000',
            'title': 'پیگیری پشتیبان',
            'note': 'رابطه شخص باید حفظ شود',
            'completed': false,
            'waitingForResponse': true,
            'personIds': <String>['restore-person-a'],
          },
        ],
      });
      await storage(taskA.save([sourceTask]), 'Save source Task');
      await storage(projectA.replaceAll([sourceProject]), 'Link source Task to Project');
      await storage(taskA.savePeopleDirectory(sourceTask.people), 'Save source People');
      await storage(
        calendarLinksA.registerImportedEvent(
          reminderId: 'restore-source-reminder',
          calendarId: 'restore-source-calendar',
          instanceId: 'restore-source-event',
          taskId: sourceTask.id,
        ),
        'Create source Calendar link',
      );

      service.nextWriteName = 'source.json';
      await storage(
        manager.backupCanonicalTasks(
          await storage(taskA.load(), 'Load source Tasks'),
          projects: await storage(projectA.load(), 'Load source Projects'),
          categories: await storage(taskA.loadCategories(), 'Load source Categories'),
          categoryRecords: sourceCategoryRecords,
          projectCategoryLinks: await storage(
            sourceProjectCategoryLinks.loadAllLinks(),
            'Load source Project↔Category links',
          ),
          tags: await storage(taskA.loadTags(), 'Load source Tags'),
          people: await storage(taskA.loadPeopleDirectory(), 'Load source People'),
          calendarLinks: await storage(calendarLinksA.load(), 'Load source Calendar links'),
          centers: await storage(centerA.load(), 'Load source Centers'),
          centerProjectLinks: await storage(
            centerA.loadAllProjectLinks(),
            'Load source Center links',
          ),
        ),
        'Write source backup file',
      );
      service.sourceFileName = 'source.json';
      service.nextWriteName = 'emergency-1.json';

      // Destination Database B already has local-only records. Restore must
      // preserve those records while adding the source graph from Database A.
      await storage(
        taskB.save([Task(id: 'restore-local-task', title: 'کار فقط محلی')]),
        'Seed destination Task',
      );
      await storage(
        calendarLinksB.registerImportedEvent(
          reminderId: 'restore-local-reminder',
          calendarId: 'restore-local-calendar',
          instanceId: 'restore-local-event',
          taskId: 'restore-local-task',
        ),
        'Seed local-only Task Calendar link',
      );
      await storage(
        projectB.upsert([
          ProjectPlan(
            id: 'restore-local-project',
            title: 'پروژه فقط محلی',
            itemIds: const ['restore-local-task'],
          ),
        ]),
        'Seed destination Project',
      );
      await storage(
        taskB.createCategory('دسته فقط محلی'),
        'Seed destination local Category',
      );
      await storage(taskB.createTag('برچسب فقط محلی'), 'Seed destination local Tag');
      await storage(
        taskB.savePeopleDirectory([
          PersonReference(id: 'restore-local-person', displayName: 'شخص فقط محلی'),
        ]),
        'Seed destination local Person',
      );
      final localCategory = (await storage(
        taskB.loadCategoryOptions(includeArchived: true),
        'Load destination local Category',
      )).singleWhere((category) => category.name == 'دسته فقط محلی');
      await storage(
        categoryLinksB.linkCategory(
          'restore-local-project',
          localCategory.id,
        ),
        'Link destination local Project and Category',
      );

      String? failAfterStage;
      var completion = Completer<void>();
      final pipelineStages = <String>[];
      final directoryLoaded = Completer<void>();
      await tester.pumpWidget(
        MaterialApp(
          home: BackupPage(
            manager: manager,
            onDirectoryLoadComplete: () {
              if (!directoryLoaded.isCompleted) directoryLoaded.complete();
            },
            taskStore: taskB,
            projectStore: projectB,
            centerStore: centerB,
            projectCategoryStore: categoryLinksB,
            calendarLinkStore: calendarLinksB,
            loadTasks: () async => (await taskB.load())
                .map((task) => task.toJson())
                .toList(growable: false),
            replaceTasks: (values) => taskB.save(
              values.map((value) => Task.fromJson(value)).toList(growable: false),
            ),
            restoreStageHook: (stage) async {
              pipelineStages.add(stage);
              debugPrint('ARVIN_BACKUP_RESTORE_STAGE=$stage');
              if (failAfterStage == stage) {
                failAfterStage = null;
                throw StateError('injected failure after restore mutation stage: $stage');
              }
            },
            onRestoreComplete: () {
              debugPrint('ARVIN_BACKUP_RESTORE_TEST=on_restore_complete completed=${completion.isCompleted}');
              if (!completion.isCompleted) completion.complete();
            },
          ),
        ),
      );
      await waitForRealAsync(
        tester,
        directoryLoaded.future,
        timeout: const Duration(seconds: 30),
        operation: 'Load BackupPage directory preference',
      );
      await _pumpStableFrames(tester);

      await tester.tap(find.byKey(const Key('restore_plain_backup_button')));
      debugPrint('ARVIN_BACKUP_RESTORE_TEST=restore_button_tapped');
      await _pumpStableFrames(tester);
      debugPrint('ARVIN_BACKUP_RESTORE_TEST=restore_frames_pumped');
      final plaintextWarning = find.byKey(const Key('restore_plaintext_warning'));
      final plaintextLabel = find.descendant(
        of: plaintextWarning,
        matching: find.textContaining('Plaintext (متنِ بدون رمزگذاری)'),
      );
      final confirmRestore = find.byKey(const Key('restore_confirm_apply'));
      final warningCount = plaintextWarning.evaluate().length;
      final plaintextLabelCount = plaintextLabel.evaluate().length;
      final confirmCount = confirmRestore.evaluate().length;
      debugPrint('ARVIN_BACKUP_RESTORE_TEST=confirmation_elements warning=$warningCount plaintext=$plaintextLabelCount confirm=$confirmCount');
      if (warningCount != 1 || plaintextLabelCount != 1 || confirmCount != 1) {
        final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
        if (navigator.canPop()) {
          navigator.pop(false);
          await _pumpStableFrames(tester);
        }
        fail('Restore confirmation dialog did not render expected elements: warning=$warningCount plaintext=$plaintextLabelCount confirm=$confirmCount');
      }
      // Reveal the real production action through the dialog's scrollable
      // content before hit-testing. This preserves the user's actual scroll path.
      debugPrint('ARVIN_BACKUP_RESTORE_TEST=before_ensure_visible');
      await tester.ensureVisible(confirmRestore);
      debugPrint('ARVIN_BACKUP_RESTORE_TEST=after_ensure_visible');
      await tester.pump();
      debugPrint('ARVIN_BACKUP_RESTORE_TEST=after_ensure_visible_pump');
      final confirmRect = tester.getRect(confirmRestore);
      debugPrint('ARVIN_BACKUP_RESTORE_TEST=after_confirm_get_rect rect=$confirmRect');
      final confirmHitTestableCount = confirmRestore.hitTestable().evaluate().length;
      debugPrint('ARVIN_BACKUP_RESTORE_TEST=confirm_hit_testable count=$confirmHitTestableCount rect=$confirmRect');
      if (confirmHitTestableCount != 1) {
        final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
        if (navigator.canPop()) {
          navigator.pop(false);
          await _pumpStableFrames(tester);
        }
        fail('Restore confirmation button is not hit-testable.');
      }
      debugPrint('ARVIN_BACKUP_RESTORE_TEST=before_confirm_tap');
      await tester.tap(confirmRestore);
      debugPrint('ARVIN_BACKUP_RESTORE_TEST=after_confirm_tap');
      // Let the dialog route complete and resume the restore Future before
      // waiting on the production pipeline's completion callback.
      await tester.pump();
      debugPrint('ARVIN_BACKUP_RESTORE_TEST=after_dialog_pump');
      await _pumpStableFrames(tester);
      debugPrint('ARVIN_BACKUP_RESTORE_TEST=before_completion_wait stages=${pipelineStages.join('|')}');
      await waitForRealAsync(
        tester,
        completion.future,
        timeout: const Duration(seconds: 45),
        operation: 'Production BackupPage restore to independent Database B',
      );
      await _pumpStableFrames(tester);
      expect(
        pipelineStages,
        containsAll(<String>[
          'pipeline:candidate-decoded',
          'pipeline:confirmation-start',
          'pipeline:confirmation-returned',
          'pipeline:confirmation-decision confirmed=true mounted=true',
          'pipeline:snapshot-start',
          'pipeline:snapshot-complete',
          'pipeline:apply-start',
        ]),
      );
      expect(
        pipelineStages.indexOf('pipeline:confirmation-returned'),
        lessThan(pipelineStages.indexOf('pipeline:confirmation-decision confirmed=true mounted=true')),
      );
      expect(
        pipelineStages.indexOf('pipeline:confirmation-decision confirmed=true mounted=true'),
        lessThan(pipelineStages.indexOf('pipeline:snapshot-start')),
      );
      expect(
        pipelineStages.indexOf('pipeline:snapshot-complete'),
        lessThan(pipelineStages.indexOf('pipeline:apply-start')),
      );

      final restoredTasks = await storage(taskB.load(), 'Verify restored Tasks');
      expect(restoredTasks.map((task) => task.id),
          containsAll(['restore-task-a', 'restore-local-task']));
      final restoredCalendarLinks = await storage(
        calendarLinksB.load(),
        'Verify restored Calendar links',
      );
      expect(
        restoredCalendarLinks.map((link) => link.reminderId).toSet(),
        {'restore-local-reminder', 'restore-source-reminder'},
      );
      final restored = restoredTasks.singleWhere((task) => task.id == sourceTask.id);
      expect(restored.title, sourceTask.title);
      expect(restored.checklist, sourceTask.checklist);
      expect(restored.followUps.single.id, 'restore-follow-up-a');
      expect(restored.followUps.single.personIds, ['restore-person-a']);
      expect(restored.tags, ['برچسب پشتیبان']);
      expect(restored.occurrenceHistory[occurrenceKey], sourceOccurrenceState);
      expect(restored.checklistOccurrences[occurrenceKey], sourceChecklistOccurrence);
      final restoredOccurrenceRows = await databaseB.runSelect(
        'SELECT state_json FROM task_occurrences WHERE task_id = ? AND occurrence_key = ?',
        <Object?>[sourceTask.id, occurrenceKey],
      );
      expect(restoredOccurrenceRows, hasLength(1));
      expect(
        jsonDecode(restoredOccurrenceRows.single['state_json'] as String),
        sourceOccurrenceState,
      );
      final restoredChecklistRows = await databaseB.runSelect(
        '''SELECT item_ordinal, value FROM task_occurrence_checklist_items
           WHERE task_id = ? AND occurrence_key = ? ORDER BY item_ordinal''',
        <Object?>[sourceTask.id, occurrenceKey],
      );
      expect(restoredChecklistRows.map((row) => row['value']).toList(),
          sourceChecklistOccurrence);
      expect(restoredChecklistRows.map((row) => row['item_ordinal']).toList(), [0]);
      expect(
        await storage(taskB.loadTags(), 'Verify restored Tag catalog'),
        containsAll(['برچسب پشتیبان', 'برچسب مستقل بدون کار']),
      );
      expect(
        (await storage(taskB.loadPeopleDirectory(), 'Verify restored People'))
            .map((person) => person.id),
        contains('restore-person-a'),
      );
      final restoredProjects = await storage(projectB.load(), 'Verify restored Projects');
      expect(restoredProjects.map((project) => project.id),
          containsAll(['restore-project-a', 'restore-local-project']));
      expect(
        (await storage(centerB.load(), 'Verify restored Centers')).single.name,
        'مرکز نسخه پشتیبان',
      );
      expect(
        await storage(
          centerB.projectIdsForCenter(center.id),
          'Verify restored Center↔Project link',
        ),
        ['restore-project-a'],
      );
      expect(
        await storage(
          categoryLinksB.categoryIdsForProject(sourceProject.id),
          'Verify restored Project↔Category link',
        ),
        [sourceCategory.id],
      );
      expect(
        await storage(
          categoryLinksB.categoryIdsForProject('restore-local-project'),
          'Verify preserved local Project↔Category link',
        ),
        [localCategory.id],
      );

      // Reapply the exact same source backup through BackupPage's production
      // restore path. Identity-based reconciliation and idempotent relation
      // merges must not duplicate any destination rows.
      completion = Completer<void>();
      debugPrint('ARVIN_BACKUP_RESTORE_TEST=repeat_restore_before_button_tap');
      await tester.tap(find.byKey(const Key('restore_plain_backup_button')));
      debugPrint('ARVIN_BACKUP_RESTORE_TEST=repeat_restore_after_button_tap');
      await _pumpStableFrames(tester);
      debugPrint('ARVIN_BACKUP_RESTORE_TEST=repeat_restore_after_dialog_frames');
      await tester.tap(find.byKey(const Key('restore_confirm_apply')));
      debugPrint('ARVIN_BACKUP_RESTORE_TEST=repeat_restore_after_confirm_tap');
      await tester.pump();
      await _pumpStableFrames(tester);
      debugPrint('ARVIN_BACKUP_RESTORE_TEST=repeat_restore_before_completion_wait');
      await waitForRealAsync(
        tester,
        completion.future,
        timeout: const Duration(seconds: 45),
        operation: 'Repeat production restore of the same source backup',
      );
      debugPrint('ARVIN_BACKUP_RESTORE_TEST=repeat_restore_completion_received');
      await _pumpStableFrames(tester);

      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=repeated_tasks:start');
      final repeatedTasks = await storage(taskB.load(), 'Verify repeated Task restore');
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=repeated_tasks:done');
      expect(repeatedTasks.map((task) => task.id).toList()..sort(),
          ['restore-local-task', 'restore-task-a']);
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=repeated_followups:start');
      final repeatedFollowUps = await databaseB.runSelect(
        'SELECT id FROM follow_ups WHERE id = ?',
        const <Object?>['restore-follow-up-a'],
      );
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=repeated_followups:done');
      expect(repeatedFollowUps, hasLength(1));
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=occurrence_rows:start');
      expect(
        await databaseB.runSelect(
          'SELECT task_id FROM task_occurrences WHERE task_id = ? AND occurrence_key = ?',
          <Object?>[sourceTask.id, occurrenceKey],
        ),
        hasLength(1),
      );
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=occurrence_rows:done');
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=checklist_rows:start');
      expect(
        await databaseB.runSelect(
          'SELECT item_ordinal FROM task_occurrence_checklist_items WHERE task_id = ? AND occurrence_key = ?',
          <Object?>[sourceTask.id, occurrenceKey],
        ),
        hasLength(1),
      );
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=checklist_rows:done');
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=repeated_projects:start');
      final repeatedProjects = await storage(projectB.load(), 'Verify repeated Project restore');
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=repeated_projects:done');
      expect(repeatedProjects.map((project) => project.id).toList()..sort(),
          ['restore-local-project', 'restore-project-a']);
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=repeated_centers:start');
      final repeatedCenters = await storage(centerB.load(), 'Verify repeated Center restore');
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=repeated_centers:done');
      expect(repeatedCenters, hasLength(1));
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=center_links:start');
      final repeatedCenterLinks = await databaseB.runSelect(
        'SELECT center_id, project_id FROM center_projects WHERE center_id = ? AND project_id = ?',
        <Object?>[center.id, sourceProject.id],
      );
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=center_links:done');
      expect(repeatedCenterLinks, hasLength(1));
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=project_category_links:start');
      final repeatedProjectCategoryLinks = await databaseB.runSelect(
        'SELECT project_id, category_id FROM project_categories ORDER BY project_id, category_id',
        const <Object?>[],
      );
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=project_category_links:done');
      expect(repeatedProjectCategoryLinks, hasLength(2));
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=source_category_ids:start');
      expect(
        await storage(
          categoryLinksB.categoryIdsForProject(sourceProject.id),
          'Verify source Project Category links',
        ),
        [sourceCategory.id],
      );
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=source_category_ids:done');
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=local_category_ids:start');
      expect(
        await storage(
          categoryLinksB.categoryIdsForProject('restore-local-project'),
          'Verify local Project Category links',
        ),
        [localCategory.id],
      );
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=local_category_ids:done');
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=task_people:start');
      final repeatedTaskPeople = await databaseB.runSelect(
        'SELECT task_id, person_id FROM task_people WHERE task_id = ? AND person_id = ?',
        const <Object?>['restore-task-a', 'restore-person-a'],
      );
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=task_people:done');
      expect(repeatedTaskPeople, hasLength(1));
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=follow_up_people:start');
      final repeatedFollowUpPeople = await databaseB.runSelect(
        'SELECT follow_up_id, person_id FROM follow_up_people WHERE follow_up_id = ? AND person_id = ?',
        const <Object?>['restore-follow-up-a', 'restore-person-a'],
      );
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=follow_up_people:done');
      expect(repeatedFollowUpPeople, hasLength(1));
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=integrity_check:start');
      final repeatedIntegrity = await databaseB.runSelect(
        'PRAGMA integrity_check',
        const [],
      );
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=integrity_check:done');
      expect(repeatedIntegrity.single.values.single, 'ok');
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=foreign_key_check:start');
      expect(await databaseB.runSelect('PRAGMA foreign_key_check', const []), isEmpty);
      debugPrint('ARVIN_BACKUP_RESTORE_VERIFY=foreign_key_check:done');

      // Update the source file and inject failure after the production restore
      // has written Tasks, Project membership, Centers and graph edges into B.
      final changedTask = Task.fromJson(<String, dynamic>{
        ...sourceTask.toJson(),
        'title': 'نسخه‌ای که باید Rollback شود',
        'occurrenceHistory': <String, dynamic>{
          occurrenceKey: <String, dynamic>{
            'status': 'rollback-probe',
            'completionDate': null,
            'result': 'این تغییر نباید در مقصد بماند',
          },
        },
        'checklistOccurrences': <String, dynamic>{
          occurrenceKey: <String>['نسخه‌ای که باید Rollback شود'],
        },
      });
      await storage(taskA.save([changedTask]), 'Update source Task');
      await storage(
        projectA.upsert([
          ProjectPlan(
            id: sourceProject.id,
            title: 'پروژه‌ای که باید Rollback شود',
            itemIds: [sourceTask.id],
          ),
        ]),
        'Update source Project',
      );
      await storage(
        centerA.upsert([
          center.copyWith(
            name: 'مرکزی که باید Rollback شود',
            updatedAt: DateTime.utc(2026, 11, 22),
          ),
        ]),
        'Update source Center',
      );
      service.nextWriteName = 'failure-source.json';
      await storage(
        manager.backupCanonicalTasks(
          await storage(taskA.load(), 'Load changed source Tasks'),
          projects: await storage(projectA.load(), 'Load changed source Projects'),
          categories: await storage(taskA.loadCategories(), 'Load changed Categories'),
          categoryRecords: await storage(
            taskA.loadCategoryOptions(includeArchived: true),
            'Load changed Category records',
          ),
          tags: await storage(taskA.loadTags(), 'Load changed Tags'),
          people: await storage(taskA.loadPeopleDirectory(), 'Load changed People'),
          centers: await storage(centerA.load(), 'Load changed Centers'),
          projectCategoryLinks: await storage(
            sourceProjectCategoryLinks.loadAllLinks(),
            'Load changed Project↔Category links',
          ),
          centerProjectLinks: await storage(
            centerA.loadAllProjectLinks(),
            'Load changed Center links',
          ),
        ),
        'Write second source backup file',
      );
      service.sourceFileName = 'failure-source.json';
      service.nextWriteName = 'emergency-2.json';
      Future<void> verifyRollbackState(String stage) async {
        debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=verify_all_state:$stage');
        debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=task_load');
        final afterRollback = await storage(taskB.load(), 'Verify Task rollback');
        final rolledBackTask = afterRollback.singleWhere((task) => task.id == sourceTask.id);
        expect(rolledBackTask.title, sourceTask.title);
        expect(rolledBackTask.occurrenceHistory[occurrenceKey], sourceOccurrenceState);
        expect(rolledBackTask.checklistOccurrences[occurrenceKey], sourceChecklistOccurrence);
        debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=occurrence_state_query');
        expect(
          jsonDecode((await databaseB.runSelect(
            'SELECT state_json FROM task_occurrences WHERE task_id = ? AND occurrence_key = ?',
            <Object?>[sourceTask.id, occurrenceKey],
          )).single['state_json'] as String),
          sourceOccurrenceState,
        );
        debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=checklist_query');
        expect(
          (await databaseB.runSelect(
            'SELECT value FROM task_occurrence_checklist_items WHERE task_id = ? AND occurrence_key = ? ORDER BY item_ordinal',
            <Object?>[sourceTask.id, occurrenceKey],
          )).map((row) => row['value']).toList(),
          sourceChecklistOccurrence,
        );
        expect(afterRollback.map((task) => task.id), contains('restore-local-task'));
        debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=project_load');
        final projectsAfterRollback = await storage(projectB.load(), 'Verify Project rollback');
        expect(
          projectsAfterRollback.singleWhere((project) => project.id == sourceProject.id).title,
          sourceProject.title,
        );
        expect(
          projectsAfterRollback.map((project) => project.id),
          contains('restore-local-project'),
        );
        debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=center_load');
        expect(
          (await storage(centerB.load(), 'Verify Center rollback')).single.name,
          'مرکز نسخه پشتیبان',
        );
        debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=center_links');
        expect(
          await storage(
            centerB.projectIdsForCenter(center.id),
            'Verify Center link rollback',
          ),
          ['restore-project-a'],
        );
        debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=source_category_links');
        expect(
          await storage(
            categoryLinksB.categoryIdsForProject(sourceProject.id),
            'Verify imported Project↔Category link rollback',
          ),
          [sourceCategory.id],
        );
        debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=local_category_links');
        expect(
          await storage(
            categoryLinksB.categoryIdsForProject('restore-local-project'),
            'Verify local Project↔Category link rollback',
          ),
          [localCategory.id],
        );
        debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=category_catalog');
        expect(
          (await storage(
            taskB.loadCategoryOptions(includeArchived: true),
            'Verify Category catalog rollback',
          )).map((category) => category.id),
          unorderedEquals([sourceCategory.id, localCategory.id]),
        );
        debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=tags');
        expect(
          await storage(taskB.loadTags(), 'Verify Tag catalog rollback'),
          unorderedEquals([
            'برچسب پشتیبان',
            'برچسب مستقل بدون کار',
            'برچسب فقط محلی',
          ]),
        );
        debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=people_directory');
        expect(
          (await storage(taskB.loadPeopleDirectory(), 'Verify People directory rollback'))
              .map((person) => person.id),
          unorderedEquals(['restore-local-person', 'restore-person-a']),
        );
        debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=calendar_links');
        expect(
          (await storage(calendarLinksB.load(), 'Verify Calendar link rollback'))
              .map((link) => link.reminderId),
          unorderedEquals(['restore-local-reminder', 'restore-source-reminder']),
        );
        debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=file_b_exists');
        expect(fileB.existsSync(), isTrue);
        debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=file_a_exists');
        expect(fileA.existsSync(), isTrue);
        debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=integrity_check');
        final rollbackIntegrity = await databaseB.runSelect(
          'PRAGMA integrity_check',
          const [],
        );
        expect(rollbackIntegrity.single.values.single, 'ok');
        debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=foreign_key_check');
        expect(
          await databaseB.runSelect('PRAGMA foreign_key_check', const []),
          isEmpty,
        );
      }

      // Inject one failure immediately after each real restore mutation.
      // Every iteration must complete rollback before the next stage is tried.
      const failureStages = <String>[
        'centers',
        'category-records',
        'project-records',
        'project-category-links',
        'center-project-links',
        'projects',
        'tasks',
        'project-membership',
        'calendar-links',
        'settings',
        'catalogs',
        'people-directory-exclusions',
        'people-directory',
      ];
      for (final injectedStage in failureStages) {
        // The preceding successful restore may still have its SnackBar visible.
        // Flutter queues the next SnackBar until that one leaves; clear it so
        // this iteration verifies its own rollback message, not the old queue.
        ScaffoldMessenger.of(
          tester.element(find.byKey(const Key('restore_plain_backup_button'))),
        ).clearSnackBars();
        await _pumpStableFrames(tester);
        pipelineStages.clear();
        failAfterStage = injectedStage;
        completion = Completer<void>();

        debugPrint('ARVIN_BACKUP_RESTORE_TEST=rollback_stage_start:$injectedStage');
        await tester.tap(find.byKey(const Key('restore_plain_backup_button')));
        await _pumpStableFrames(tester);
        final rollbackConfirm = find.byKey(const Key('restore_confirm_apply'));
        expect(rollbackConfirm, findsOneWidget);
        await tester.ensureVisible(rollbackConfirm);
        await tester.tap(rollbackConfirm);
        await tester.pump();
        await _pumpStableFrames(tester);
        await waitForRealAsync(
          tester,
          completion.future,
          timeout: const Duration(seconds: 45),
          operation: 'Production restore rollback after injected $injectedStage failure',
        );
        await _pumpStableFrames(tester);

        expect(
          pipelineStages,
          contains(injectedStage),
          reason: 'The restore pipeline must reach the injected mutation boundary.',
        );
        expect(
          find.text('بازیابی کامل نشد؛ اطلاعات قبلی به حالت پیشین بازگردانده شد.'),
          findsOneWidget,
          reason: 'Failure at $injectedStage must report a completed rollback.',
        );
        await verifyRollbackState(injectedStage);
        debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=stage_verified:$injectedStage');
      }
      debugPrint('ARVIN_BACKUP_RESTORE_TEST=all_mutation_stage_failures_rolled_back');
    } finally {
      debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=database_a_close');
      await databaseA.close();
      debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=database_b_close');
      await databaseB.close();
      debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=directory_delete');
      await waitForRealAsync(
        tester,
        directory.delete(recursive: true),
        timeout: const Duration(seconds: 30),
        operation: 'Delete independent BackupPage SQLite temporary directory',
      );
      debugPrint('ARVIN_BACKUP_RESTORE_ROLLBACK=cleanup_complete');
    }
  });

}
