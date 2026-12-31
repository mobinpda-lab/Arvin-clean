import 'dart:io';

import 'package:arvin/models/task.dart';
import 'package:arvin/services/task_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('multiple Task reminders survive fresh file-backed SQLite reopen and CRUD',
      () async {
    final directory =
        await Directory.systemTemp.createTemp('arvin-task-reminders-sqlite-');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/arvin.sqlite');

    final originalDueDate = DateTime(2026, 10, 27, 16, 20);
    final legacyReminderDate = DateTime(2026, 10, 28, 8, 15);
    final secondReminderDate = DateTime(2026, 10, 29);

    // Decode the legacy singular field through the real migration boundary.
    final task = Task.fromJson(<String, dynamic>{
      'id': 'sqlite-multi-reminder-task',
      'title': 'File-backed reminder test',
      'dueDate': originalDueDate.toIso8601String(),
      'reminderDate': legacyReminderDate.toIso8601String(),
    });
    expect(task.taskReminders, hasLength(1));
    expect(task.taskReminders.single.id, 'legacy-task-reminder');
    expect(task.legacyTaskReminderMigrationVersion, 1);

    task.taskReminders.add(
      TaskReminder(
        id: 'reminder-second',
        title: 'Second reminder',
        date: secondReminderDate,
        isAllDay: true,
        sequence: 2,
        extensionData: const <String, dynamic>{
          'futureReminderField': <String, dynamic>{
            'retained': true,
            'revision': 2,
          },
        },
      ),
    );
    task.nextReminderSequence = 3;

    final firstDatabase = NativeDatabase(file);
    try {
      await TaskStore(executor: firstDatabase).save(<Task>[task]);
    } finally {
      await firstDatabase.close();
    }

    // A distinct executor and Store must recover the same on-disk SQLite file.
    final reopenedDatabase = NativeDatabase(file);
    try {
      final reopenedStore = TaskStore(executor: reopenedDatabase);
      final reopened = await reopenedStore.load();
      expect(reopened, hasLength(1));
      var loaded = reopened.single;
      expect(loaded.id, 'sqlite-multi-reminder-task');
      expect(loaded.dueDate, originalDueDate);
      expect(loaded.reminderDate, legacyReminderDate);
      expect(loaded.taskReminders, hasLength(2));
      expect(
        loaded.taskReminders.map((r) => r.id).toList(),
        <String>['legacy-task-reminder', 'reminder-second'],
      );
      expect(loaded.taskReminders.map((r) => r.sequence).toList(), <int>[1, 2]);
      expect(loaded.taskReminders[0].date, legacyReminderDate);
      expect(loaded.taskReminders[0].isAllDay, isFalse);
      expect(loaded.taskReminders[1].date, secondReminderDate);
      expect(loaded.taskReminders[1].isAllDay, isTrue);
      expect(loaded.taskReminders[1].extensionData['futureReminderField'], {
        'retained': true,
        'revision': 2,
      });

      final editedFirstDate = DateTime(2026, 10, 28, 9, 35);
      loaded.taskReminders[0] = loaded.taskReminders[0].copyWith(
        date: editedFirstDate,
      );
      await reopenedStore.save(reopened);

      final afterEdit = (await reopenedStore.load()).single;
      expect(
        afterEdit.dueDate,
        originalDueDate,
        reason: 'editing a reminder must not mutate the Task due date',
      );
      expect(
        afterEdit.reminderDate,
        legacyReminderDate,
        reason: 'editing a migrated reminder must preserve the legacy field',
      );
      expect(afterEdit.taskReminders, hasLength(2));
      expect(afterEdit.taskReminders[0].id, 'legacy-task-reminder');
      expect(afterEdit.taskReminders[0].date, editedFirstDate);
      expect(afterEdit.taskReminders[0].isAllDay, isFalse);
      expect(afterEdit.taskReminders[1].id, 'reminder-second');
      expect(afterEdit.taskReminders[1].date, secondReminderDate);
      expect(afterEdit.taskReminders[1].isAllDay, isTrue);
      expect(afterEdit.taskReminders[1].extensionData['futureReminderField'], {
        'retained': true,
        'revision': 2,
      });
      final persistedContract = afterEdit.toJson();
      expect(persistedContract['dueDate'], '2026-10-27');
      expect(persistedContract['dueTime'], '16:20');
      final persistedReminders =
          persistedContract['taskReminders'] as List<dynamic>;
      final persistedAllDayReminder =
          Map<String, dynamic>.from(persistedReminders[1] as Map);
      expect(persistedAllDayReminder['date'], '2026-10-29');
      expect(persistedAllDayReminder['time'], isNull);
      expect(persistedAllDayReminder['isAllDay'], isTrue);

      afterEdit.taskReminders.removeWhere((r) => r.id == 'reminder-second');
      await reopenedStore.save(<Task>[afterEdit]);
    } finally {
      await reopenedDatabase.close();
    }

    // Reopen again to prove deletion and the migration marker are durable.
    final finalDatabase = NativeDatabase(file);
    try {
      final finalTask =
          (await TaskStore(executor: finalDatabase).load()).single;
      expect(finalTask.taskReminders, hasLength(1));
      expect(finalTask.taskReminders.single.id, 'legacy-task-reminder');
      expect(finalTask.taskReminders.single.date, DateTime(2026, 10, 28, 9, 35));
      expect(finalTask.taskReminders.single.isAllDay, isFalse);
      expect(finalTask.dueDate, originalDueDate);
      expect(finalTask.reminderDate, legacyReminderDate);
      expect(finalTask.legacyTaskReminderMigrationVersion, 1);

      // Re-running the JSON migration boundary must not resurrect or duplicate
      // the removed legacy-derived reminder because the migration marker persists.
      final migratedAgain = Task.fromJson(finalTask.toJson());
      expect(migratedAgain.taskReminders, hasLength(1));
      expect(migratedAgain.taskReminders.single.id, 'legacy-task-reminder');
      expect(migratedAgain.taskReminders.single.date, DateTime(2026, 10, 28, 9, 35));
      expect(migratedAgain.legacyTaskReminderMigrationVersion, 1);
    } finally {
      await finalDatabase.close();
    }
  });

  test('unknown and explicit-null Task envelope fields survive file-backed SQLite reopen and edit', () async {
    final directory =
        await Directory.systemTemp.createTemp('arvin-task-envelope-sqlite-');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/arvin.sqlite');
    final original = Task.fromJson(<String, dynamic>{
      'id': 'unknown-task-envelope',
      'title': 'حفظ فیلدهای آینده',
      'templateTaskId': null,
      'focusDate': null,
      'futureTaskField': <String, dynamic>{
        'retained': true,
        'revision': 7,
      },
      'notebookKind': null,
      'recurrence': null,
      'taskReminders': <dynamic>[],
      'people': <dynamic>[],
      'checklistOccurrences': <String, dynamic>{},
      'occurrenceHistory': <String, dynamic>{},
      'nextReminderSequence': 1,
      'legacyTaskReminderMigrationVersion': 0,
      'priority': 'none',
    });

    final firstDatabase = NativeDatabase(file);
    try {
      await TaskStore(executor: firstDatabase).save(<Task>[original]);
    } finally {
      await firstDatabase.close();
    }

    final reopenedDatabase = NativeDatabase(file);
    try {
      final store = TaskStore(executor: reopenedDatabase);
      final loaded = (await store.load()).single;
      expect(loaded.extensionData['futureTaskField'], {
        'retained': true,
        'revision': 7,
      });
      expect(loaded.toJson().containsKey('templateTaskId'), isTrue);
      expect(loaded.toJson()['templateTaskId'], isNull);
      expect(loaded.toJson().containsKey('focusDate'), isTrue);
      expect(loaded.toJson()['focusDate'], isNull);
      expect(loaded.toJson().containsKey('notebookKind'), isTrue);
      expect(loaded.toJson()['notebookKind'], isNull);
      expect(loaded.toJson().containsKey('recurrence'), isTrue);
      expect(loaded.toJson()['recurrence'], isNull);
      expect(loaded.toJson()['taskReminders'], isEmpty);
      expect(loaded.toJson()['people'], isEmpty);
      expect(loaded.toJson()['checklistOccurrences'], isEmpty);
      expect(loaded.toJson()['occurrenceHistory'], isEmpty);
      expect(loaded.toJson()['nextReminderSequence'], 1);
      expect(loaded.toJson()['legacyTaskReminderMigrationVersion'], 0);
      expect(loaded.toJson()['priority'], 'none');

      loaded.title = 'ویرایش بدون حذف اطلاعات آینده';
      await store.save(<Task>[loaded]);
      final afterEdit = (await store.load()).single;
      expect(afterEdit.title, 'ویرایش بدون حذف اطلاعات آینده');
      expect(afterEdit.extensionData['futureTaskField'], {
        'retained': true,
        'revision': 7,
      });
      expect(afterEdit.toJson().containsKey('templateTaskId'), isTrue);
      expect(afterEdit.toJson()['templateTaskId'], isNull);
      expect(afterEdit.toJson().containsKey('focusDate'), isTrue);
      expect(afterEdit.toJson()['focusDate'], isNull);
      expect(afterEdit.toJson().containsKey('notebookKind'), isTrue);
      expect(afterEdit.toJson()['notebookKind'], isNull);
      expect(afterEdit.toJson().containsKey('recurrence'), isTrue);
      expect(afterEdit.toJson()['recurrence'], isNull);
      expect(afterEdit.toJson()['taskReminders'], isEmpty);
      expect(afterEdit.toJson()['people'], isEmpty);
      expect(afterEdit.toJson()['checklistOccurrences'], isEmpty);
      expect(afterEdit.toJson()['occurrenceHistory'], isEmpty);
    } finally {
      await reopenedDatabase.close();
    }
  });
}
