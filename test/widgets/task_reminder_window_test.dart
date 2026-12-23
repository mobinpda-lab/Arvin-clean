import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arvin/models/task.dart';
import 'package:arvin/services/follow_up_reminder_projection.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/services/task_reminder_action_service.dart';
import 'package:arvin/services/task_storage_lock.dart';
import 'package:arvin/follow_up_repository.dart';
import 'package:arvin/widgets/task_reminder_window.dart';

import '../support/flutter_async_cleanup.dart';

Future<void> _openReminderDialog(
  WidgetTester tester, {
  required FollowUpReminderCandidate candidate,
  TaskReminderActionService? actionService,
  ReminderWindowDatePicker? datePicker,
  ReminderWindowTimePicker? timePicker,
}) async {
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          key: const ValueKey('open-reminder-window'),
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => TaskReminderWindow(
              candidate: candidate,
              actionService: actionService,
              datePicker: datePicker,
              timePicker: timePicker,
            ),
          ),
          child: const Text('open reminder'),
        ),
      ),
    ),
  ));
  await tester.tap(find.byKey(const ValueKey('open-reminder-window')));
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const reminderAlarmAudioChannel = MethodChannel('arvin/reminder_alarm_audio');

  setUp(() async {
    TaskStorageLock.resetWorkRunnerForTesting();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(reminderAlarmAudioChannel, (call) async => true);
    SharedPreferences.setMockInitialValues({});
    await TaskStore.resetTestDatabase();
  });

  tearDown(() async {
    await TaskStore.resetTestDatabase();
    TaskStorageLock.resetWorkRunnerForTesting();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(reminderAlarmAudioChannel, null);
  });

  testWidgets('reminder window shows all four actions for the same active reminder',
      (tester) async {
    final scheduledAt = DateTime(2026, 11, 30, 9);
    await TaskStore().save([
      Task(
        id: 'window-task-1',
        title: 'تماس با همکار',
        taskReminders: [
          TaskReminder(
            id: 'window-reminder-1',
            title: 'تماس',
            date: scheduledAt,
            sequence: 1,
          ),
        ],
      ),
    ]);

    await _openReminderDialog(
      tester,
      candidate: FollowUpReminderCandidate.task(
        taskId: 'window-task-1',
        taskTitle: 'تماس با همکار',
        taskReminderId: 'window-reminder-1',
        label: 'تماس',
        scheduledAt: scheduledAt,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('تماس با همکار'), findsOneWidget);
    expect(find.text('بدون پروژه'), findsOneWidget);
    expect(find.text('توقف زنگ'), findsOneWidget);
    expect(find.text('پیگیری'), findsOneWidget);
    expect(find.text('تعویق'), findsOneWidget);
    expect(find.text('تکمیل'), findsOneWidget);
    expect(find.byKey(const ValueKey('reminder-window-stop')), findsOneWidget);
    expect(find.byKey(const ValueKey('reminder-window-follow-up')), findsOneWidget);
    expect(find.byKey(const ValueKey('reminder-window-snooze')), findsOneWidget);
    expect(find.byKey(const ValueKey('reminder-window-complete')), findsOneWidget);
    final actionKeys = <ValueKey<String>>[
      const ValueKey('reminder-window-stop'),
      const ValueKey('reminder-window-follow-up'),
      const ValueKey('reminder-window-snooze'),
      const ValueKey('reminder-window-complete'),
    ];
    final actionTopPositions = actionKeys
        .map((key) => tester.getTopLeft(find.byKey(key)).dy)
        .toList(growable: false);
    expect(
      actionTopPositions,
      orderedEquals(actionTopPositions.toList()..sort()),
      reason: 'The four actions must remain in the owner-approved order.',
    );
    final reminderContext = tester.element(find.byType(TaskReminderWindow));
    Navigator.of(reminderContext).pop();
    await tester.pumpAndSettle();
  });

  testWidgets('all-day Reminder remains actionable at its configured delivery time',
      (tester) async {
    final reminderDate = DateTime(2026, 11, 30);
    final scheduledAt = DateTime(2026, 11, 30, 10, 45);
    await TaskStore().save([
      Task(
        id: 'all-day-window-task',
        title: 'کار تمام‌روز',
        taskReminders: [
          TaskReminder(
            id: 'all-day-window-reminder',
            title: 'یادآور تمام‌روز',
            date: reminderDate,
            isAllDay: true,
            sequence: 1,
          ),
        ],
      ),
    ]);

    await _openReminderDialog(
      tester,
      candidate: FollowUpReminderCandidate.task(
        taskId: 'all-day-window-task',
        taskTitle: 'کار تمام‌روز',
        taskReminderId: 'all-day-window-reminder',
        scheduledAt: scheduledAt,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('کار تمام‌روز'), findsOneWidget);
    expect(find.byKey(const ValueKey('reminder-window-stop')), findsOneWidget);
    expect(find.byKey(const ValueKey('reminder-window-complete')), findsOneWidget);
    final context = tester.element(find.byType(TaskReminderWindow));
    Navigator.of(context).pop();
    await tester.pumpAndSettle();
  });

  testWidgets('Stop action delegates audio stop and preserves the same Task and Reminder',
      (tester) async {
    final scheduledAt = DateTime(2026, 11, 30, 9);
    final store = TaskStore();
    await store.save([
      Task(
        id: 'stop-task-1',
        title: 'کار برای توقف زنگ',
        taskReminders: [
          TaskReminder(
            id: 'stop-reminder-1',
            title: 'یادآور توقف',
            date: scheduledAt,
            sequence: 1,
          ),
        ],
      ),
    ]);
    var stopCalls = 0;
    final actions = TaskReminderActionService(
      taskStore: store,
      stopAlarmAudio: (_) async { stopCalls++; },
    );

    await _openReminderDialog(
      tester,
      candidate: FollowUpReminderCandidate.task(
        taskId: 'stop-task-1',
        taskTitle: 'کار برای توقف زنگ',
        taskReminderId: 'stop-reminder-1',
        scheduledAt: scheduledAt,
      ),
      actionService: actions,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('reminder-window-stop')));
    await tester.pumpAndSettle();
    expect(find.byType(TaskReminderWindow), findsNothing);

    final unchanged = (await store.load()).single;
    expect(stopCalls, 1);
    expect(unchanged.completed, isFalse);
    expect(unchanged.taskReminders.single.id, 'stop-reminder-1');
    expect(unchanged.taskReminders.single.date, scheduledAt);
  });

  testWidgets('Complete action changes the same Task and retains Reminder history',
      (tester) async {
    final scheduledAt = DateTime(2026, 11, 30, 9);
    final store = TaskStore();
    await store.save([
      Task(
        id: 'complete-task-1',
        title: 'کار برای تکمیل',
        taskReminders: [
          TaskReminder(
            id: 'complete-reminder-1',
            title: 'یادآور تکمیل',
            date: scheduledAt,
            sequence: 1,
          ),
        ],
      ),
    ]);
    final actions = TaskReminderActionService(
      taskStore: store,
      cancelNotification: (_) async {},
      reminderReschedule: () async {},
    );

    await _openReminderDialog(
      tester,
      candidate: FollowUpReminderCandidate.task(
        taskId: 'complete-task-1',
        taskTitle: 'کار برای تکمیل',
        taskReminderId: 'complete-reminder-1',
        scheduledAt: scheduledAt,
      ),
      actionService: actions,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('reminder-window-complete')));
    await tester.pumpAndSettle();
    expect(find.byType(TaskReminderWindow), findsNothing);

    final completed = (await store.load()).single;
    expect(completed.id, 'complete-task-1');
    expect(completed.completed, isTrue);
    expect(completed.taskReminders.single.id, 'complete-reminder-1');
    expect(completed.taskReminders.single.date, scheduledAt);
  });

  testWidgets('Follow-up action saves a record against the same Task',
      (tester) async {
    final scheduledAt = DateTime(2026, 11, 30, 9);
    final store = TaskStore();
    await store.save([
      Task(
        id: 'followup-task-1',
        title: 'کار برای پیگیری',
        taskReminders: [
          TaskReminder(
            id: 'followup-reminder-1',
            title: 'یادآور پیگیری',
            date: scheduledAt,
            sequence: 1,
          ),
        ],
      ),
    ]);
    final actions = TaskReminderActionService(
      taskStore: store,
      followUpRepository: FollowUpRepository(store: store),
      reminderReschedule: () async {},
    );

    await _openReminderDialog(
      tester,
      candidate: FollowUpReminderCandidate.task(
        taskId: 'followup-task-1',
        taskTitle: 'کار برای پیگیری',
        taskReminderId: 'followup-reminder-1',
        scheduledAt: scheduledAt,
      ),
      actionService: actions,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('reminder-window-follow-up')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('follow-up-entry-save')));
    await tester.pumpAndSettle();
    expect(find.byType(TaskReminderWindow), findsNothing);

    final saved = (await store.load()).single;
    expect(saved.id, 'followup-task-1');
    expect(saved.followUps, hasLength(1));
    expect(saved.followUps.single.id, isNotEmpty);
    expect(saved.taskReminders.single.id, 'followup-reminder-1');
    expect(saved.taskReminders.single.date, scheduledAt);
  });

  testWidgets('Snooze action updates the same Reminder through the picker flow',
      (tester) async {
    TaskStorageLock.setWorkRunnerForTesting(
      (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
    );

    final now = DateTime.now();
    final scheduledAt = now.add(const Duration(days: 1));
    final nextDate = DateTime(now.year, now.month, now.day + 2);
    final store = TaskStore();
    await waitForRealAsync(
      tester,
      store.save([
        Task(
          id: 'snooze-task-1',
          title: 'کار برای تعویق',
          taskReminders: [
            TaskReminder(
              id: 'snooze-reminder-1',
              title: 'یادآور تعویق',
              date: scheduledAt,
              sequence: 7,
            ),
          ],
        ),
      ]),
      timeout: const Duration(seconds: 10),
      operation: 'seed Task and Reminder for Snooze widget test',
    );
    final actions = TaskReminderActionService(
      taskStore: store,
      reminderReschedule: () async {},
    );

    await _openReminderDialog(
      tester,
      candidate: FollowUpReminderCandidate.task(
        taskId: 'snooze-task-1',
        taskTitle: 'کار برای تعویق',
        taskReminderId: 'snooze-reminder-1',
        scheduledAt: scheduledAt,
      ),
      actionService: actions,
      datePicker: (_, __) async => nextDate,
      timePicker: (_, __) async => const TimeOfDay(hour: 10, minute: 30),
    );
    // Exercise the real dialog route used by the app. Popping the root home
    // route is intentionally not a substitute for dismissing the reminder.
    await waitForRealAsync(
      tester,
      store.load(),
      timeout: const Duration(seconds: 10),
      operation: 'wait for Reminder Window initial Task and Reminder load',
    );
    await tester.pump();
    expect(find.text('کار برای تعویق'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('reminder-window-snooze')));
    await tester.pump();
    final snoozed = (await waitForRealAsync(
      tester,
      store.load(),
      timeout: const Duration(seconds: 10),
      operation: 'Snooze action persistence and storage queue completion',
    )).single;
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(TaskReminderWindow), findsNothing);
    expect(snoozed.id, 'snooze-task-1');
    expect(snoozed.taskReminders, hasLength(1));
    expect(snoozed.taskReminders.single.id, 'snooze-reminder-1');
    expect(snoozed.taskReminders.single.sequence, 7);
    expect(
      snoozed.taskReminders.single.date,
      DateTime(nextDate.year, nextDate.month, nextDate.day, 10, 30),
    );
    expect(snoozed.completed, isFalse);
  });
}
