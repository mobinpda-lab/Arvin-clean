import 'dart:io';
import 'dart:typed_data';

import 'package:arvin/backup_manager.dart';
import 'package:arvin/backup_service.dart';
import 'package:arvin/models/task.dart';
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
      final task = Task.fromJson(<String, dynamic>{
        'id': taskId,
        'centerId': 'independent-backup-center',
        'title': 'داده مستقل پایگاه A',
        'description': 'رابطه‌ها و فیلدهای nullable باید حفظ شوند',
        'category': 'پروژه مستقل',
        'tags': <String>['پشتیبان'],
        'checklist': <String>['مرحله اول', 'مرحله دوم'],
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
            'title': 'پیگیری ثبت‌شده',
            'note': 'تاریخچه و رابطه شخص',
            'completed': false,
            'waitingForResponse': true,
            'futureFollowUpField': <String, dynamic>{'retained': true, 'revision': 3},
            'personIds': <String>[personId],
          },
        ],
      });

      await storeA.save(<Task>[task]);
      await projectStoreA.upsert(<ProjectPlan>[projectA]);
      await centerStoreA.linkProject(centerA.id, projectA.id);
      await storeA.createCategory('دسته مستقل بدون اتکا به UI');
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
      await storeA.savePeopleDirectory(task.people);

      final sourceTasks = await storeA.load();
      expect(sourceTasks, hasLength(1));
      expect(sourceTasks.single.id, taskId);
      expect(sourceTasks.single.followUps.single.id, followUpId);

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
        await storeB.save(candidateToApply.tasks);
        await storeB.mergeCatalogs(
          categories: candidateToApply.categoryRecords == null
              ? candidateToApply.categories ?? const <String>[]
              : const <String>[],
          tags: candidateToApply.tags ?? const <String>[],
        );
        if (candidateToApply.people != null) {
          await storeB.savePeopleDirectory(candidateToApply.people!);
        }
        await ProjectStore(executor: databaseB).replaceAll(
          candidateToApply.projects,
        );
        if (candidateToApply.projectCategoryLinks != null) {
          await ProjectCategoryStore(executor: databaseB)
              .mergeLinks(candidateToApply.projectCategoryLinks!);
        }
        if (candidateToApply.centerProjectLinks != null) {
          await CenterStore(executor: databaseB)
              .mergeProjectLinks(candidateToApply.centerProjectLinks!);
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
        expect(restored.followUps, hasLength(1));
        expect(restored.followUps.single.id, followUpId);
        expect(restored.followUps.single.personIds, <String>[personId]);
        expect(restored.followUps.single.extensionData['futureFollowUpField'], {'retained': true, 'revision': 3});
        expect(restored.taskReminders.single.extensionData['futureReminderField'], {'retained': true, 'revision': 2});
        expect(restored.extensionData['futureTaskField'], {'retained': true, 'revision': 4});
        expect(restored.people.map((person) => person.id), <String>[personId]);
        expect(restored.categoryId, taskCategory.id);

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
          <String>[projectCategory.id],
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
      expect((followUpCount.single['count'] as num).toInt(), 1);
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
      await databaseA.close();
      await databaseB.close();
      await directory.delete(recursive: true);
    }
  });
}
