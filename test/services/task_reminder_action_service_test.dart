import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arvin/models/task.dart';
import 'package:arvin/services/follow_up_reminder_projection.dart';
import 'package:arvin/services/task_reminder_action_service.dart';
import 'package:arvin/services/task_store.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await TaskStore.resetTestDatabase();
  });

  tearDown(() async {
    await TaskStore.resetTestDatabase();
  });

  test('stop dismisses the alert without changing Task or Reminder', () async {
    final store = TaskStore();
    final scheduledAt = DateTime(2026, 11, 30, 9);
    await store.save([
      Task(
        id: 'task-stop',
        title: 'تماس با مشتری',
        taskReminders: [
          TaskReminder(
            id: 'reminder-stop',
            title: 'تماس',
            date: scheduledAt,
            sequence: 1,
          ),
        ],
      ),
    ]);
    final candidate = FollowUpReminderCandidate.task(
      taskId: 'task-stop',
      taskTitle: 'تماس با مشتری',
      taskReminderId: 'reminder-stop',
      scheduledAt: scheduledAt,
      label: 'تماس',
    );
    var dismissed = 0;
    final actions = TaskReminderActionService(
      taskStore: store,
      dismiss: (_) async => dismissed++,
    );

    await actions.stop(candidate);

    final loaded = await store.load();
    expect(dismissed, 1);
    expect(loaded.single.completed, isFalse);
    expect(loaded.single.taskReminders.single.id, 'reminder-stop');
    expect(loaded.single.taskReminders.single.date, scheduledAt);
  });

  test('snooze moves only the selected reminder and preserves its identity', () async {
    final store = TaskStore();
    final firstAt = DateTime(2026, 11, 30, 9);
    final secondAt = DateTime(2026, 12, 1, 10);
    final snoozedAt = DateTime(2026, 11, 30, 11, 30);
    await store.save([
      Task(
        id: 'task-snooze',
        title: 'ارسال پیشنهاد',
        taskReminders: [
          TaskReminder(
            id: 'reminder-one',
            title: 'پیگیری اول',
            date: firstAt,
            sequence: 1,
          ),
          TaskReminder(
            id: 'reminder-two',
            title: 'پیگیری دوم',
            date: secondAt,
            sequence: 2,
          ),
        ],
      ),
    ]);
    final candidate = FollowUpReminderCandidate.task(
      taskId: 'task-snooze',
      taskTitle: 'ارسال پیشنهاد',
      taskReminderId: 'reminder-one',
      scheduledAt: firstAt,
      label: 'پیگیری اول',
    );
    var dismissed = 0;
    var rescheduled = 0;
    final actions = TaskReminderActionService(
      taskStore: store,
      dismiss: (_) async => dismissed++,
      reschedule: () async => rescheduled++,
    );

    expect(await actions.snooze(candidate, until: snoozedAt), isTrue);

    final loaded = await store.load();
    final reminders = loaded.single.taskReminders;
    expect(reminders, hasLength(2));
    expect(reminders[0].id, 'reminder-one');
    expect(reminders[0].title, 'پیگیری اول');
    expect(reminders[0].sequence, 1);
    expect(reminders[0].date, snoozedAt);
    expect(reminders[1].id, 'reminder-two');
    expect(reminders[1].date, secondAt);
    expect(dismissed, 1);
    expect(rescheduled, 1);
  });

  test('complete updates the canonical Task and dismisses its active alert', () async {
    final store = TaskStore();
    final scheduledAt = DateTime(2026, 11, 30, 9);
    await store.save([
      Task(
        id: 'task-complete',
        title: 'ارسال قرارداد',
        taskReminders: [
          TaskReminder(
            id: 'reminder-complete',
            title: 'ارسال',
            date: scheduledAt,
            sequence: 1,
          ),
        ],
      ),
    ]);
    final candidate = FollowUpReminderCandidate.task(
      taskId: 'task-complete',
      taskTitle: 'ارسال قرارداد',
      taskReminderId: 'reminder-complete',
      scheduledAt: scheduledAt,
    );
    var dismissed = 0;
    var rescheduled = 0;
    final actions = TaskReminderActionService(
      taskStore: store,
      dismiss: (_) async => dismissed++,
      reschedule: () async => rescheduled++,
    );

    expect(await actions.complete(candidate), isTrue);

    final loaded = await store.load();
    expect(loaded.single.completed, isTrue);
    expect(loaded.single.completedAt, isNotNull);
    expect(loaded.single.taskReminders.single.id, 'reminder-complete');
    expect(dismissed, 1);
    expect(rescheduled, 1);
  });

  test('snooze and complete safely reject a missing Task', () async {
    final store = TaskStore();
    final candidate = FollowUpReminderCandidate.task(
      taskId: 'missing-task',
      taskTitle: 'کار حذف‌شده',
      taskReminderId: 'missing-reminder',
      scheduledAt: DateTime(2026, 11, 30, 9),
    );
    final actions = TaskReminderActionService(taskStore: store);

    expect(
      await actions.snooze(candidate, until: DateTime(2026, 11, 30, 10)),
      isFalse,
    );
    expect(await actions.complete(candidate), isFalse);
  });
}
