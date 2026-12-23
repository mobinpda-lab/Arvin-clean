import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arvin/models/task.dart';
import 'package:arvin/services/follow_up_reminder_projection.dart';
import 'package:arvin/services/task_reminder_action_service.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/follow_up_repository.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await TaskStore.resetTestDatabase();
  });

  final now = DateTime(2026, 11, 29, 12);

  Task seedTask({
    String id = 'task-1',
    List<TaskReminder> reminders = const <TaskReminder>[],
    DateTime? legacyDate,
    int migrationVersion = 1,
  }) =>
      Task(
        id: id,
        title: 'کار اصلی',
        reminderDate: legacyDate,
        taskReminders: reminders,
        legacyTaskReminderMigrationVersion: migrationVersion,
      );

  FollowUpReminderCandidate candidate({
    String taskId = 'task-1',
    String? reminderId = 'reminder-1',
    DateTime? scheduledAt,
  }) =>
      FollowUpReminderCandidate.task(
        taskId: taskId,
        taskTitle: 'کار اصلی',
        taskReminderId: reminderId,
        label: 'یادآور تماس',
        scheduledAt: scheduledAt ?? DateTime(2026, 11, 29, 13),
      );

  test('snooze replaces only the selected canonical Reminder timestamp', () async {
    final store = TaskStore();
    final first = TaskReminder(
      id: 'reminder-1',
      title: 'یادآور تماس',
      date: DateTime(2026, 11, 29, 13),
      sequence: 1,
    );
    final second = TaskReminder(
      id: 'reminder-2',
      title: 'یادآور دوم',
      date: DateTime(2026, 11, 29, 15),
      sequence: 2,
    );
    await store.save(<Task>[seedTask(reminders: <TaskReminder>[first, second])]);

    var reschedules = 0;
    final service = TaskReminderActionService(
      taskStore: store,
      now: () => now,
      reminderReschedule: () async { reschedules++; },
    );
    final replacement = DateTime(2026, 11, 29, 14);

    await service.snooze(candidate(), replacement);

    final updated = (await store.load()).single;
    expect(updated.taskReminders, hasLength(2));
    expect(updated.taskReminders[0].id, 'reminder-1');
    expect(updated.taskReminders[0].date, replacement);
    expect(updated.taskReminders[0].isAllDay, isFalse);
    expect(updated.taskReminders[1].id, 'reminder-2');
    expect(updated.taskReminders[1].date, second.date);
    expect(reschedules, 1);
  });

  test('snooze updates the migrated legacy Reminder without creating a duplicate', () async {
    final store = TaskStore();
    await store.save(<Task>[
      seedTask(
        legacyDate: DateTime(2026, 11, 29, 13),
        migrationVersion: 0,
      ),
    ]);
    final service = TaskReminderActionService(
      taskStore: store,
      now: () => now,
    );

    final replacement = DateTime(2026, 11, 29, 15);
    await service.snooze(candidate(reminderId: null), replacement);

    final updated = (await store.load()).single;
    expect(updated.taskReminders, hasLength(1));
    expect(updated.taskReminders.single.isLegacyTaskReminder, isTrue);
    expect(updated.taskReminders.single.date, replacement);
    expect(updated.legacyTaskReminderMigrationVersion, 1);
  });

  test('stale snooze cannot overwrite a Reminder changed after scheduling', () async {
    final store = TaskStore();
    final reminder = TaskReminder(
      id: 'reminder-1',
      title: 'یادآور تماس',
      date: DateTime(2026, 11, 29, 14),
      sequence: 1,
    );
    await store.save(<Task>[seedTask(reminders: <TaskReminder>[reminder])]);
    final service = TaskReminderActionService(taskStore: store, now: () => now);

    await expectLater(
      service.snooze(candidate(), DateTime(2026, 11, 29, 16)),
      throwsStateError,
    );
    expect((await store.load()).single.taskReminders.single.date, reminder.date);
  });

  test('snooze rejects past time and leaves canonical data unchanged', () async {
    final store = TaskStore();
    final reminder = TaskReminder(
      id: 'reminder-1',
      title: 'یادآور تماس',
      date: DateTime(2026, 11, 29, 13),
      sequence: 1,
    );
    await store.save(<Task>[seedTask(reminders: <TaskReminder>[reminder])]);
    final service = TaskReminderActionService(taskStore: store, now: () => now);

    await expectLater(
      service.snooze(candidate(), DateTime(2026, 11, 29, 10)),
      throwsArgumentError,
    );
    expect((await store.load()).single.taskReminders.single.date, reminder.date);
  });

  test('all-day Reminder identity accepts its configured delivery time', () async {
    final store = TaskStore();
    final reminder = TaskReminder(
      id: 'reminder-1',
      title: 'یادآور تمام‌روز',
      date: DateTime(2026, 11, 29),
      isAllDay: true,
      sequence: 1,
    );
    await store.save(<Task>[seedTask(reminders: <TaskReminder>[reminder])]);
    final service = TaskReminderActionService(taskStore: store, now: () => now);

    await service.completeTask(
      candidate(scheduledAt: DateTime(2026, 11, 29, 10, 45)),
    );

    final updated = (await store.load()).single;
    expect(updated.completed, isTrue);
    expect(updated.taskReminders.single.isAllDay, isTrue);
    expect(updated.taskReminders.single.date, DateTime(2026, 11, 29));
  });

  test('complete persists the same Task and retains its Reminder history', () async {
    final store = TaskStore();
    final reminder = TaskReminder(
      id: 'reminder-1',
      title: 'یادآور تماس',
      date: DateTime(2026, 11, 29, 13),
      sequence: 1,
    );
    await store.save(<Task>[seedTask(reminders: <TaskReminder>[reminder])]);

    var cancelled = 0;
    var rescheduled = 0;
    final service = TaskReminderActionService(
      taskStore: store,
      now: () => now,
      cancelNotification: (_) async { cancelled++; },
      reminderReschedule: () async { rescheduled++; },
    );

    await service.completeTask(candidate());

    final updated = (await store.load()).single;
    expect(updated.id, 'task-1');
    expect(updated.completed, isTrue);
    expect(updated.completedAt, now);
    expect(updated.taskReminders, hasLength(1));
    expect(updated.taskReminders.single.id, 'reminder-1');
    expect(cancelled, 1);
    expect(rescheduled, 1);
  });

  test('stale notification cannot complete a Task after its Reminder changed', () async {
    final store = TaskStore();
    final reminder = TaskReminder(
      id: 'reminder-1',
      title: 'یادآور تماس',
      date: DateTime(2026, 11, 29, 14),
      sequence: 1,
    );
    await store.save(<Task>[seedTask(reminders: <TaskReminder>[reminder])]);
    final service = TaskReminderActionService(taskStore: store, now: () => now);

    await expectLater(
      service.completeTask(candidate()),
      throwsStateError,
    );
    final unchanged = (await store.load()).single;
    expect(unchanged.completed, isFalse);
    expect(unchanged.taskReminders.single.date, reminder.date);
  });

  test('repeated completion is idempotent and still dismisses the notification', () async {
    final store = TaskStore();
    final reminder = TaskReminder(
      id: 'reminder-1',
      title: 'یادآور تماس',
      date: DateTime(2026, 11, 29, 13),
      sequence: 1,
    );
    final completedAt = DateTime(2026, 11, 29, 11);
    final task = seedTask(reminders: <TaskReminder>[reminder]);
    task.setCompleted(true, at: completedAt);
    await store.save(<Task>[task]);

    var cancelled = 0;
    final service = TaskReminderActionService(
      taskStore: store,
      now: () => now,
      cancelNotification: (_) async { cancelled++; },
    );

    await service.completeTask(candidate());
    final unchanged = (await store.load()).single;
    expect(unchanged.completedAt, completedAt);
    expect(unchanged.taskReminders.single.id, reminder.id);
    expect(cancelled, 1);
  });

  test('stop current audio delegates without mutating the Task or Reminder', () async {
    final store = TaskStore();
    final reminder = TaskReminder(
      id: 'reminder-1',
      title: 'یادآور تماس',
      date: DateTime(2026, 11, 29, 13),
      sequence: 1,
    );
    await store.save(<Task>[seedTask(reminders: <TaskReminder>[reminder])]);

    FollowUpReminderCandidate? stopped;
    final service = TaskReminderActionService(
      taskStore: store,
      stopAlarmAudio: (value) async { stopped = value; },
    );
    final selected = candidate();

    await service.stopCurrentAudio(selected);

    expect(stopped, same(selected));
    final unchanged = (await store.load()).single;
    expect(unchanged.completed, isFalse);
    expect(unchanged.taskReminders.single.date, reminder.date);
  });

  test('stale reminder cannot add a FollowUp after the Reminder was edited', () async {
    final store = TaskStore();
    final reminder = TaskReminder(
      id: 'reminder-1',
      title: 'یادآور تماس',
      date: DateTime(2026, 11, 29, 13),
      sequence: 1,
    );
    await store.save(<Task>[seedTask(reminders: <TaskReminder>[reminder])]);
    await store.mutate<void>((tasks) {
      tasks.single.taskReminders = <TaskReminder>[
        tasks.single.taskReminders.single.copyWith(
          date: DateTime(2026, 11, 29, 14),
        ),
      ];
    });

    var reschedules = 0;
    final service = TaskReminderActionService(
      taskStore: store,
      followUpRepository: FollowUpRepository(store: store),
      now: () => now,
      reminderReschedule: () async { reschedules++; },
    );

    await expectLater(
      service.addFollowUp(
        candidate(),
        FollowUp(
          id: 'stale-follow-up',
          dateTime: now,
          title: 'پیگیری قدیمی',
        ),
      ),
      throwsStateError,
    );

    final unchanged = (await store.load()).single;
    expect(unchanged.followUps, isEmpty);
    expect(unchanged.taskReminders.single.date, DateTime(2026, 11, 29, 14));
    expect(reschedules, 0);
  });


}
