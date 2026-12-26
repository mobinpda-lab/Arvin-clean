import 'dart:convert';
import 'dart:io';

import 'package:arvin/models/task.dart';
import 'package:arvin/services/g1_drift_schema.dart';
import 'package:arvin/services/task_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/raw_fixture_schema.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('v9 task due timestamps migrate to separate date and optional-time columns',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final directory = await Directory.systemTemp.createTemp('arvin-due-time-v10-');
    final file = File('${directory.path}/tasks.sqlite');
    NativeDatabase? database;

    try {
      database = NativeDatabase(file);
      await G1DriftSchema.install(database);
      final store = TaskStore(executor: database);
      await store.save([
        Task(
          id: 'timed-task',
          title: 'کار زمان‌دار',
          dueDate: DateTime(2026, 12, 22, 9, 37),
          taskReminders: [
            TaskReminder(
              id: 'timed-reminder',
              title: 'یادآور زمان‌دار',
              date: DateTime(2026, 12, 22, 10, 5),
              sequence: 1,
            ),
          ],
        ),
        Task(
          id: 'all-day-task',
          title: 'کار بدون ساعت',
          dueDate: DateTime(2026, 12, 23),
          allDay: true,
          taskReminders: [
            TaskReminder(
              id: 'all-day-reminder',
              title: 'یادآور بدون ساعت',
              date: DateTime(2026, 12, 24),
              isAllDay: true,
              sequence: 1,
            ),
          ],
        ),
      ]);
      await database.close();
      database = null;

      // Recreate a v9 physical schema: the due_date column contains full ISO
      // timestamps and there is no dedicated due_time column.
      database = NativeDatabase(file);
      await database.ensureOpen(const RawFixtureSchema(10));
      await database.runCustom(
        'ALTER TABLE tasks RENAME COLUMN due_time TO previous_due_time',
      );
      await database.runCustom(
        "UPDATE tasks SET due_date = '2026-12-22T09:37:00.000', "
        "legacy_payload_json = '{\"allDay\":false,\"taskReminders\":[{\"id\":\"timed-reminder\",\"title\":\"یادآور زمان‌دار\",\"date\":\"2026-12-22T10:05:00.000\",\"isAllDay\":false,\"sequence\":1}]}' WHERE id = 'timed-task'",
      );
      await database.runCustom(
        "UPDATE tasks SET due_date = '2026-12-23T00:00:00.000', "
        "legacy_payload_json = '{\"allDay\":true,\"taskReminders\":[{\"id\":\"all-day-reminder\",\"title\":\"یادآور بدون ساعت\",\"date\":\"2026-12-24T00:00:00.000\",\"isAllDay\":true,\"sequence\":1}]}' WHERE id = 'all-day-task'",
      );
      await database.runCustom(
        "DELETE FROM arvin_storage_meta WHERE key = 'g1_datetime_v10'",
      );
      await database.runCustom('PRAGMA user_version = 9');
      await database.close();
      database = null;

      database = NativeDatabase(file);
      await G1DriftSchema.install(database);

      final version = await database.runSelect('PRAGMA user_version', const []);
      expect(version.single.values.first, 11);
      final marker = await database.runSelect(
        'SELECT value FROM arvin_storage_meta WHERE key = ?',
        const ['g1_datetime_v10'],
      );
      expect(marker.single['value'], '10');

      final rows = await database.runSelect(
        'SELECT id, due_date, due_time FROM tasks ORDER BY id',
        const [],
      );
      expect(rows, [
        {'id': 'all-day-task', 'due_date': '2026-12-23', 'due_time': null},
        {'id': 'timed-task', 'due_date': '2026-12-22', 'due_time': '09:37'},
      ]);

      final payloadRows = await database.runSelect(
        'SELECT id, legacy_payload_json FROM tasks ORDER BY id',
        const [],
      );
      final allDayPayload = jsonDecode(
        payloadRows.firstWhere((row) => row['id'] == 'all-day-task')
            ['legacy_payload_json'] as String,
      ) as Map<String, dynamic>;
      final allDayReminderPayload =
          (allDayPayload['taskReminders'] as List).single as Map;
      expect(allDayReminderPayload['date'], '2026-12-24');
      expect(allDayReminderPayload['time'], isNull);
      final timedPayload = jsonDecode(
        payloadRows.firstWhere((row) => row['id'] == 'timed-task')
            ['legacy_payload_json'] as String,
      ) as Map<String, dynamic>;
      final timedReminderPayload =
          (timedPayload['taskReminders'] as List).single as Map;
      expect(timedReminderPayload['date'], '2026-12-22');
      expect(timedReminderPayload['time'], '10:05');

      final restored = await TaskStore(executor: database).load();
      final allDay = restored.singleWhere((task) => task.id == 'all-day-task');
      final timed = restored.singleWhere((task) => task.id == 'timed-task');
      expect(allDay.dueDate, DateTime(2026, 12, 23));
      expect(allDay.allDay, isTrue);
      expect(allDay.taskReminders.single.date, DateTime(2026, 12, 24));
      expect(allDay.taskReminders.single.isAllDay, isTrue);
      expect(timed.dueDate, DateTime(2026, 12, 22, 9, 37));
      expect(timed.allDay, isFalse);
      expect(timed.taskReminders.single.date, DateTime(2026, 12, 22, 10, 5));
      expect(timed.taskReminders.single.isAllDay, isFalse);
    } finally {
      await database?.close();
      await directory.delete(recursive: true);
    }
  });
}
