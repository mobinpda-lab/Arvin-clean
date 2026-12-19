import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:arvin/models/task.dart';
import 'package:arvin/task_detail_page.dart';

void main() {
  testWidgets('task detail shows every canonical independent Reminder', (tester) async {
    final task = Task(
      id: 'detail-reminders',
      title: 'کار دارای چند یادآور',
      taskReminders: [
        TaskReminder(
          id: 'reminder-one',
          title: 'تماس اول',
          date: DateTime(2026, 11, 30, 9),
          sequence: 1,
        ),
        TaskReminder(
          id: 'reminder-two',
          title: 'ارسال مدرک',
          date: DateTime(2026, 12, 1),
          sequence: 2,
          isAllDay: true,
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp(home: TaskDetailPage(task: task)));

    expect(find.byKey(const ValueKey('task-detail-reminders')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-detail-reminder-reminder-one')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-detail-reminder-reminder-two')), findsOneWidget);
    expect(find.text('تماس اول'), findsOneWidget);
    expect(find.text('ارسال مدرک'), findsOneWidget);
  });

  testWidgets('pre-migration singular reminder remains visible without duplication', (tester) async {
    final task = Task(
      id: 'legacy-detail-reminder',
      title: 'کار قدیمی',
      reminderDate: DateTime(2026, 11, 30, 10, 15),
    );

    await tester.pumpWidget(MaterialApp(home: TaskDetailPage(task: task)));

    expect(find.byKey(const ValueKey('task-detail-reminders')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-detail-reminder-legacy-task-reminder')), findsOneWidget);
    expect(find.text('یادآور'), findsOneWidget);
  });

  testWidgets('migrated legacy date is not displayed after its reminder record is removed', (tester) async {
    final task = Task(
      id: 'migrated-detail-reminder',
      title: 'کار مهاجرت‌یافته',
      reminderDate: DateTime(2026, 11, 30, 10, 15),
      legacyTaskReminderMigrationVersion: 1,
    );

    await tester.pumpWidget(MaterialApp(home: TaskDetailPage(task: task)));

    expect(find.byKey(const ValueKey('task-detail-reminders')), findsNothing);
  });
}
