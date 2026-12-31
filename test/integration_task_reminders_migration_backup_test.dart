import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:arvin/backup_manager.dart';
import 'package:arvin/backup_service.dart';
import 'package:arvin/models/person_reference.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/services/calendar_sync_plan_service.dart';
import 'package:arvin/services/external_calendar_link_store.dart';
import 'package:arvin/services/follow_up_reminder_delivery_service.dart';
import 'package:arvin/services/task_store.dart';
import 'package:drift/native.dart';
import 'package:arvin/services/g1_drift_schema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';



class _FileBackedBackupService extends ArvinBackupService {
  _FileBackedBackupService(this.backupFile)
      : super(localWriter: _writerFor(backupFile));

  final File backupFile;

  static BackupLocalWriter _writerFor(File file) =>
      (directoryUri, fileName, mimeType, bytes) async {
        await file.writeAsBytes(bytes, flush: true);
      };

  @override
  Future<Map<String, dynamic>?> readBackup({String? passphrase}) async {
    if (!await backupFile.exists()) return null;
    return decodeBackupBytes(
      await backupFile.readAsBytes(),
      passphrase: passphrase,
    );
  }
}

Future<(NativeDatabase, TaskStore)> _openIndependentTaskStore(
  String databasePath,
) async {
  final executor = NativeDatabase(File(databasePath));
  await G1DriftSchema.install(executor);
  await G1DriftSchema.markLegacyMigrationComplete(executor);
  return (executor, TaskStore(executor: executor));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('deleted migrated legacy reminder does not return after SQL and backup restore',
      () async {
    final executor = NativeDatabase.memory();
    addTearDown(executor.close);
    final store = TaskStore(executor: executor);
    final legacyDate = DateTime(2026, 10, 10, 8, 30);
    final task = Task.fromJson(<String, dynamic>{
      'id': 'deleted-legacy-reminder',
      'title': 'یادآور حذف‌شده',
      'reminderDate': legacyDate.toIso8601String(),
    });

    expect(task.legacyTaskReminderMigrationVersion, 1);
    expect(task.taskReminders.map((reminder) => reminder.id),
        <String>['legacy-task-reminder']);

    // Deletion is represented by an empty canonical collection plus the
    // persisted migration tombstone; the old compatibility field stays intact.
    task.taskReminders.clear();
    await store.save(<Task>[task]);
    final afterSql = await store.load();
    expect(afterSql.single.legacyTaskReminderMigrationVersion, 1);
    expect(afterSql.single.reminderDate, legacyDate);
    expect(afterSql.single.taskReminders, isEmpty);

    final payload = <String, dynamic>{
      'tasks': afterSql.map((value) => value.toJson()).toList(growable: false),
      'calendarLinks': <Map<String, dynamic>>[],
    };
    final bytes = ArvinBackupService.encodeBackupDocument(payload);
    final decoded = ArvinBackupService.validateBackupDocument(
      jsonDecode(utf8.decode(Uint8List.fromList(bytes))),
    );
    final restoredTasks = (decoded['tasks'] as List)
        .map((value) => Task.fromJson(Map<String, dynamic>.from(value as Map)))
        .toList(growable: false);
    expect(restoredTasks.single.legacyTaskReminderMigrationVersion, 1);
    expect(restoredTasks.single.taskReminders, isEmpty);

    await store.save(restoredTasks);
    final afterRestore = await store.load();
    expect(afterRestore.single.taskReminders, isEmpty,
        reason: 'legacy compatibility data must not resurrect a deleted reminder');
    expect(afterRestore.single.legacyTaskReminderMigrationVersion, 1);
  });

  test('legacy Task reminder survives SQL and canonical backup/restore exactly once',
      () async {
    final executor = NativeDatabase.memory();
    addTearDown(executor.close);
    final store = TaskStore(executor: executor);
    final legacyDate = DateTime(2026, 10, 10, 8, 30);
    final oldTask = Task.fromJson(<String, dynamic>{
      'id': 'task-reminder-integration',
      'title': 'پیگیری قرارداد',
      'reminderDate': legacyDate.toIso8601String(),
      'people': <Map<String, dynamic>>[
        PersonReference(id: 'person-7', displayName: 'مخاطب آزمایشی').toJson(),
      ],
    });

    expect(oldTask.taskReminders, hasLength(1));
    expect(oldTask.taskReminders.single.id, 'legacy-task-reminder');
    expect(oldTask.taskReminders.single.isLegacyTaskReminder, isTrue);

    oldTask.taskReminders.addAll(<TaskReminder>[
      TaskReminder(
        id: 'task-reminder-integration:reminder:2',
        title: 'یادآور مستقل اول',
        date: DateTime(2026, 10, 12, 9),
        sequence: 2,
      ),
      TaskReminder(
        id: 'task-reminder-integration:reminder:3',
        title: 'یادآور مستقل دوم',
        date: DateTime(2026, 10, 12, 10),
        sequence: 3,
      ),
    ]);
    oldTask.nextReminderSequence = 4;

    final eventLink = ExternalCalendarEventLink(
      reminderId: 'task-reminder-item:task-reminder-integration:legacy-task-reminder',
      calendarId: 'calendar-local-1',
      eventId: 'provider-event-stable-42',
      lastSyncedFingerprint: 'fingerprint-v1',
    );
    final linkStore = ExternalCalendarLinkStore();
    await linkStore.save(<ExternalCalendarEventLink>[eventLink]);

    // The old scheduler key was task:<taskId>; it must still suppress the
    // migrated legacy reminder after SQL reload and restore.
    const delivery = FollowUpReminderDeliveryService();
    final preMigrationIdentity = 'task:task-reminder-integration@'
        '${legacyDate.toIso8601String()}';

    await store.save(<Task>[oldTask]);
    final sqlReloaded = await TaskStore(executor: executor).load();
    expect(sqlReloaded, hasLength(1));
    expect(sqlReloaded.single.id, oldTask.id);
    expect(sqlReloaded.single.people.single.id, 'person-7');
    expect(sqlReloaded.single.taskReminders.map((r) => r.id).toSet(), {
      'legacy-task-reminder',
      'task-reminder-integration:reminder:2',
      'task-reminder-integration:reminder:3',
    });

    final payload = <String, dynamic>{
      'tasks': sqlReloaded.map((task) => task.toJson()).toList(),
      'calendarLinks': (await linkStore.load()).map((link) => link.toJson()).toList(),
    };
    final bytes = ArvinBackupService.encodeBackupDocument(payload);
    final decoded = ArvinBackupService.validateBackupDocument(
      jsonDecode(utf8.decode(Uint8List.fromList(bytes))),
    );
    final backupTasks = (decoded['tasks'] as List)
        .map((value) => Task.fromJson(Map<String, dynamic>.from(value as Map)))
        .toList();
    final reconciled = ArvinBackupManager.reconcileTasksById(
      current: sqlReloaded,
      backup: backupTasks,
    );
    await store.save(reconciled);

    final restored = await TaskStore(executor: executor).load();
    expect(restored, hasLength(1), reason: 'restore must not duplicate Tasks');
    final task = restored.single;
    expect(task.id, 'task-reminder-integration');
    expect(task.people.map((person) => person.id), <String>['person-7']);
    expect(task.taskReminders, hasLength(3),
        reason: 'restore must not duplicate any Reminder');
    expect(task.taskReminders.map((r) => r.id).toSet(), {
      'legacy-task-reminder',
      'task-reminder-integration:reminder:2',
      'task-reminder-integration:reminder:3',
    });
    expect(task.legacyTaskReminderMigrationVersion, 1);
    expect(task.taskReminders.singleWhere((r) => r.isLegacyTaskReminder).date,
        legacyDate);

    final restoredLinks = (decoded['calendarLinks'] as List)
        .map((value) => Map<String, dynamic>.from(value as Map))
        .map((value) => ExternalCalendarEventLink(
              reminderId: value['reminderId'] as String,
              calendarId: value['calendarId'] as String,
              eventId: value['eventId'] as String,
              lastSyncedFingerprint: value['lastSyncedFingerprint'] as String,
            ))
        .toList();
    await linkStore.restoreForTasks(
      restoredTaskIds: restored.map((value) => value.id),
      backupLinks: restoredLinks,
      currentLinks: const <ExternalCalendarEventLink>[],
    );
    final linksAfterRestore = await linkStore.load();
    expect(linksAfterRestore, hasLength(1));
    expect(linksAfterRestore.single.eventId, 'provider-event-stable-42');

    final dueAfterRestore = delivery.due(
      restored,
      now: DateTime(2026, 10, 11),
      deliveredIdentities: <String>{preMigrationIdentity},
    );
    expect(dueAfterRestore, isEmpty,
        reason: 'a previously delivered legacy alarm must not be reactivated');
  });

  test(
    'portable canonical backup restores between independent SQLite files, '
    'is idempotent, preserves metadata, and rolls back a failed Database B write',
    () async {
      final directory =
          await Directory.systemTemp.createTemp('arvin-independent-restore-');
      final backupFile = File('${directory.path}/portable-backup.json');
      NativeDatabase? sourceExecutor;
      NativeDatabase? targetExecutor;

      try {
        final source = await _openIndependentTaskStore(
          '${directory.path}/database-a.sqlite',
        );
        sourceExecutor = source.$1;
        final sourceStore = source.$2;
        final person = PersonReference(
          id: 'portable-person-1',
          displayName: 'شخص مرتبط',
        );

        await sourceStore.createCategory('دسته پشتیبان');
        await sourceStore.createTag('برچسب پشتیبان');
        await sourceStore.savePeopleDirectory(<PersonReference>[person]);

        final sourceTask = Task.fromJson(<String, dynamic>{
          ...Task(
            id: 'portable-task-a',
            title: 'تعهد قابل انتقال',
            description: 'داده باید بین دو فایل مستقل حفظ شود',
            people: <PersonReference>[person],
            taskReminders: <TaskReminder>[
              TaskReminder(
                id: 'portable-reminder-a',
                title: 'یادآور مستقل',
                date: DateTime.utc(2026, 12, 2, 9),
                sequence: 1,
                extensionData: const <String, dynamic>{
                  'futureReminderField': <String, dynamic>{'keep': true},
                },
              ),
            ],
            followUps: <FollowUp>[
              FollowUp(
                id: 'portable-follow-up-a',
                dateTime: DateTime.utc(2026, 11, 28, 10),
                title: 'تماس ثبت‌شده',
                note: 'تاریخچه مستقل',
                result: 'منتظر پاسخ',
                personIds: const <String>['portable-person-1'],
                extensionData: const <String, dynamic>{
                  'futureFollowUpField': <String, dynamic>{'keep': true},
                },
              ),
            ],
            extensionData: const <String, dynamic>{
              'futureTaskField': <String, dynamic>{
                'nested': <String, dynamic>{'keep': true},
              },
            },
          ).toJson(),
          // Keep nullable SQL fields NULL through the portable backup and restore.
          'notebookKind': null,
          'recurrence': null,
        });

        await sourceStore.save(<Task>[sourceTask]);
        final sourceSnapshot = await sourceStore.load();
        expect(sourceSnapshot, hasLength(1));
        expect(sourceSnapshot.single.followUps.single.id,
            'portable-follow-up-a');

        final backupService = _FileBackedBackupService(backupFile);
        final backupManager = ArvinBackupManager(service: backupService);
        await backupManager.setDirectory(directory.path);
        final backupName = await backupManager.backupCanonicalTasks(
          sourceSnapshot,
          categories: await sourceStore.loadCategories(),
          categoryRecords:
              await sourceStore.loadCategoryOptions(includeArchived: true),
          tags: await sourceStore.loadTags(),
          people: await sourceStore.loadPeopleDirectory(),
        );

        expect(backupName, isNotNull);
        expect(await backupFile.exists(), isTrue);
        expect(await backupFile.length(), greaterThan(0));

        // Database A is closed before Database B is created. The backup is a
        // real file produced by the existing portable backup writer.
        await sourceExecutor.close();
        sourceExecutor = null;

        final candidate = await backupManager.restoreCanonicalBackup();
        expect(candidate, isNotNull);
        final restoredCandidate = candidate!;
        expect(restoredCandidate.tasks.single.id, 'portable-task-a');
        expect(restoredCandidate.people!.single.id, 'portable-person-1');
        expect(restoredCandidate.categoryRecords!.single.name, 'دسته پشتیبان');
        expect(restoredCandidate.tags, contains('برچسب پشتیبان'));

        final target = await _openIndependentTaskStore(
          '${directory.path}/database-b.sqlite',
        );
        targetExecutor = target.$1;
        final targetStore = target.$2;
        await targetStore.save(<Task>[
          Task(id: 'local-only-b', title: 'اطلاعات فقط محلی'),
        ]);

        Future<void> applyCandidate() async {
          if (restoredCandidate.people != null) {
            await targetStore.savePeopleDirectory(restoredCandidate.people!);
          }
          await targetStore.mergeCategoryRecords(
            restoredCandidate.categoryRecords ?? const <TaskCategoryOption>[],
          );
          await targetStore.mergeCatalogs(
            categories: restoredCandidate.categoryRecords == null
                ? restoredCandidate.categories ?? const <String>[]
                : const <String>[],
            tags: restoredCandidate.tags ?? const <String>[],
          );
          final current = await targetStore.load();
          await targetStore.save(
            ArvinBackupManager.reconcileTasksById(
              current: current,
              backup: restoredCandidate.tasks,
            ),
          );
        }

        await applyCandidate();
        await applyCandidate();

        var restoredTasks = await targetStore.load();
        expect(restoredTasks.map((task) => task.id).toSet(), <String>{
          'portable-task-a',
          'local-only-b',
        }, reason: 'repeat restore must not duplicate Tasks or erase local-only work');
        var restored = restoredTasks.singleWhere(
          (task) => task.id == 'portable-task-a',
        );
        expect(restored.followUps.single.id, 'portable-follow-up-a');
        expect(restored.followUps.single.personIds,
            <String>['portable-person-1']);
        expect(restored.followUps.single.extensionData['futureFollowUpField'],
            <String, dynamic>{'keep': true});
        expect(restored.taskReminders.single.id, 'portable-reminder-a');
        expect(restored.taskReminders.single.extensionData['futureReminderField'],
            <String, dynamic>{'keep': true});
        expect(restored.extensionData['futureTaskField'],
            <String, dynamic>{
              'nested': <String, dynamic>{'keep': true},
            });
        expect(restored.people.single.id, 'portable-person-1');
        final nullColumns = await targetExecutor.runSelect(
          'SELECT notebook_kind, recurrence_json FROM tasks WHERE id = ?',
          const <Object?>['portable-task-a'],
        );
        expect(nullColumns, hasLength(1));
        expect(nullColumns.single['notebook_kind'], isNull);
        expect(nullColumns.single['recurrence_json'], isNull);
        expect(await targetStore.loadCategories(), contains('دسته پشتیبان'));
        expect(await targetStore.loadTags(), contains('برچسب پشتیبان'));
        expect((await targetStore.loadPeopleDirectory()).single.id,
            'portable-person-1');

        // Inject a failure only after a real write to Database B. The existing
        // rollback coordinator must restore the exact pre-write Task snapshot.
        final beforeFailure = await targetStore.load();
        final changed = Task.fromJson(<String, dynamic>{
          ...restored.toJson(),
          'title': 'نباید پس از Rollback باقی بماند',
        });
        final failedSnapshot = beforeFailure
            .map((task) => task.id == changed.id ? changed : task)
            .toList(growable: false);

        await expectLater(
          runRestoreWithRollback<void>(
            recoveryBackup: backupFile.path,
            apply: () async {
              await targetStore.save(failedSnapshot);
              throw StateError('injected failure after Database B write');
            },
            rollback: () => targetStore.save(beforeFailure),
          ),
          throwsA(
            isA<RestoreExecutionFailure>().having(
              (error) => error.rolledBack,
              'rolledBack',
              isTrue,
            ),
          ),
        );

        restoredTasks = await targetStore.load();
        restored = restoredTasks.singleWhere(
          (task) => task.id == 'portable-task-a',
        );
        expect(restored.title, 'تعهد قابل انتقال');
        expect(restoredTasks.map((task) => task.id).toSet(), <String>{
          'portable-task-a',
          'local-only-b',
        });

        final integrity = await targetExecutor.runSelect(
          'PRAGMA integrity_check',
          const <Object?>[],
        );
        expect(integrity.single.values.single, 'ok');
        final foreignKeyViolations = await targetExecutor.runSelect(
          'PRAGMA foreign_key_check',
          const <Object?>[],
        );
        expect(foreignKeyViolations, isEmpty);

        await targetExecutor.close();
        targetExecutor = null;
        final reopened = await _openIndependentTaskStore(
          '${directory.path}/database-b.sqlite',
        );
        targetExecutor = reopened.$1;
        final reopenedTasks = await reopened.$2.load();
        expect(reopenedTasks.map((task) => task.id).toSet(), <String>{
          'portable-task-a',
          'local-only-b',
        });
        final reopenedTask = reopenedTasks.singleWhere(
          (task) => task.id == 'portable-task-a',
        );
        expect(reopenedTask.followUps.single.id, 'portable-follow-up-a');
        expect(reopenedTask.people.single.id, 'portable-person-1');
        expect(reopenedTask.taskReminders.single.id, 'portable-reminder-a');
        expect(reopenedTask.extensionData['futureTaskField'],
            restored.extensionData['futureTaskField']);
      } finally {
        await sourceExecutor?.close();
        await targetExecutor?.close();
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      }
    },
  );

}
