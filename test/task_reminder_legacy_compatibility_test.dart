import 'package:flutter_test/flutter_test.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/services/iran_clock.dart';

void main() {
  group('TaskReminder legacy compatibility', () {
    test('a Due Date alone does not synthesize a reminder', () {
      final dueAt = DateTime.utc(2026, 10, 28, 9, 30);
      final task = Task.fromJson(<String, dynamic>{
        'id': 'due-date-only',
        'title': 'Due Date only',
        'dueDate': dueAt.toIso8601String(),
      });

      expect(task.dueDate, IranClock.wallClockFromUtc(dueAt));
      expect(IranClock.toDeviceLocalInstant(task.dueDate!).toUtc(), dueAt);
      expect(task.taskReminders, isEmpty);
      expect(task.legacyTaskReminderMigrationVersion, 0);
    });

    test('legacy all-day due date remains date-only through the new contract', () {
      final task = Task.fromJson(<String, dynamic>{
        'id': 'legacy-all-day',
        'title': 'کار قدیمی بدون ساعت',
        'dueDate': '2026-10-05T00:00:00.000',
        'allDay': true,
      });

      expect(task.dueDate, DateTime(2026, 10, 5));
      expect(task.allDay, isTrue);

      final json = task.toJson();
      expect(json['dueDate'], '2026-10-05');
      expect(json['dueTime'], isNull);

      final reloaded = Task.fromJson(json);
      expect(reloaded.dueDate, DateTime(2026, 10, 5));
      expect(reloaded.allDay, isTrue);
    });

    test('a valid legacy reminder retains identity and date after reload', () {
      final dueAt = DateTime.utc(2026, 10, 29, 12);
      final legacyReminderAt = DateTime(2026, 10, 28, 8, 15);
      final legacyJson = <String, dynamic>{
        'id': 'legacy-reminder-task',
        'title': 'Legacy reminder',
        'dueDate': dueAt.toIso8601String(),
        'reminderDate': legacyReminderAt.toIso8601String(),
      };

      final migrated = Task.fromJson(legacyJson);
      expect(migrated.taskReminders, hasLength(1));
      expect(migrated.taskReminders.single.id, 'legacy-task-reminder');
      expect(migrated.taskReminders.single.date, legacyReminderAt);
      expect(migrated.taskReminders.single.isLegacyTaskReminder, isTrue);
      expect(migrated.dueDate, IranClock.wallClockFromUtc(dueAt));

      final reloaded = Task.fromJson(migrated.toJson());
      expect(reloaded.taskReminders, hasLength(1));
      expect(reloaded.taskReminders.single.id, 'legacy-task-reminder');
      expect(reloaded.taskReminders.single.date, legacyReminderAt);
      expect(reloaded.taskReminders.single.isLegacyTaskReminder, isTrue);
      expect(reloaded.dueDate, IranClock.wallClockFromUtc(dueAt));
      expect(IranClock.toDeviceLocalInstant(reloaded.dueDate!).toUtc(), dueAt);
    });
  });
}
