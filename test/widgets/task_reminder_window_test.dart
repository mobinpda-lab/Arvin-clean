import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arvin/models/task.dart';
import 'package:arvin/services/follow_up_reminder_projection.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/widgets/task_reminder_window.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await TaskStore.resetTestDatabase();
  });

  tearDown(() async {
    await TaskStore.resetTestDatabase();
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

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TaskReminderWindow(
          candidate: FollowUpReminderCandidate.task(
            taskId: 'window-task-1',
            taskTitle: 'تماس با همکار',
            taskReminderId: 'window-reminder-1',
            label: 'تماس',
            scheduledAt: scheduledAt,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('تماس با همکار'), findsOneWidget);
    expect(find.byKey(const ValueKey('reminder-window-stop')), findsOneWidget);
    expect(find.byKey(const ValueKey('reminder-window-follow-up')), findsOneWidget);
    expect(find.byKey(const ValueKey('reminder-window-snooze')), findsOneWidget);
    expect(find.byKey(const ValueKey('reminder-window-complete')), findsOneWidget);
  });
}
