import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('independent FollowUp reminder runtime reuses reboot-safe AlarmManager', () {
    final scheduler =
        File('lib/android_follow_up_reminder_scheduler.dart').readAsStringSync();
    final runner =
        File('lib/follow_up_reminder_background_runner.dart').readAsStringSync();
    final planner =
        File('lib/services/follow_up_reminder_alarm_planner.dart').readAsStringSync();
    final notification = File('lib/follow_up_reminder_notification_service.dart')
        .readAsStringSync();

    expect(scheduler, contains('followUpReminderAlarmId = 42002'));
    expect(scheduler, contains('rescheduleOnReboot: true'));
    expect(scheduler, contains('FollowUpReminderBackgroundRunner().run()'));
    expect(runner, contains('FollowUpReminderDeliveryState.storageKey'));
    expect(runner, contains('await notifications.showDue(candidate)'));
    expect(runner, contains('stateService.markDelivered(state, candidate)'));
    expect(notification, contains('candidate.label'));
    expect(notification, contains('candidate.taskTitle'));
    expect(notification, contains('payload: _payload(candidate)'));
    expect(notification, contains('jsonEncode({'));
    expect(notification, contains("'taskId': candidate.taskId"));
    expect(notification, contains("'followUpId': candidate.followUpId"));
    expect(notification, contains("'scheduledAt': candidate.scheduledAt.toIso8601String()"));
    expect(planner, contains("'task:"));
    expect(runner, contains('FollowUpReminderDeliveryService'));
  });

  test('canonical Home Task writes reschedule the shared reminder foundation', () {
    final home = File('lib/main.dart').readAsStringSync();

    expect(home, contains('await taskStore.save(snapshot);'));
    // Five direct canonical save sites exist. Completion-specific flows
    // explicitly reschedule outside the shared _save path, giving seven
    // scheduler call sites while preserving all five save integrations.
    final saveCount = home.split('await taskStore.save(').length - 1;
    final rescheduleCount =
        home.split('AndroidFollowUpReminderScheduler().reschedule()').length - 1;
    expect(saveCount, 5);
    expect(rescheduleCount, 7);
  });

  test('canonical FollowUp write paths request reminder rescheduling', () {
    final coordinator =
        File('lib/services/follow_up_write_coordinator.dart').readAsStringSync();
    final detail = File('lib/task_detail_page.dart').readAsStringSync();
    final office = File('lib/follow_up_office_page.dart').readAsStringSync();
    final home = File('lib/main.dart').readAsStringSync();

    expect(coordinator, contains('reminderReschedule'));
    expect(detail, contains('AndroidFollowUpReminderScheduler().reschedule'));
    expect(office, contains('AndroidFollowUpReminderScheduler().reschedule'));
    expect(home, contains('AndroidFollowUpReminderScheduler().reschedule'));
  });
}
