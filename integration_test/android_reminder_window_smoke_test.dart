import 'dart:convert';

import 'package:arvin/main.dart' as app;
import 'package:arvin/models/task.dart';
import 'package:arvin/services/reminder_notification_router.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/widgets/task_reminder_window.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Android notification payload routes to the canonical Task Reminder window and Stop preserves Task data',
    (tester) async {
      final store = TaskStore();
      final suffix = DateTime.now().microsecondsSinceEpoch;
      final taskId = 'device-reminder-task-$suffix';
      final reminderId = 'device-reminder-item-$suffix';
      final taskTitle = 'آزمون یادآور اندروید';
      final scheduledAt = DateTime.now().add(const Duration(hours: 2));

      await store.mutate<void>((tasks) {
        tasks.removeWhere((task) => task.id == taskId);
        tasks.add(
          Task(
            id: taskId,
            title: taskTitle,
            taskReminders: <TaskReminder>[
              TaskReminder(
                id: reminderId,
                title: 'یادآور آزمایشی',
                date: scheduledAt,
                sequence: 1,
              ),
            ],
          ),
        );
      });

      app.main();
      await tester.pumpAndSettle();

      final skipGuide = find.text('رد کردن');
      if (skipGuide.evaluate().isNotEmpty) {
        await tester.tap(skipGuide);
        await tester.pumpAndSettle();
      }

      Future<void> waitFor(Finder finder, {int attempts = 100}) async {
        for (var attempt = 0; attempt < attempts; attempt++) {
          if (finder.evaluate().isNotEmpty) return;
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(finder, findsOneWidget);
      }

      await waitFor(find.byKey(const ValueKey('home-canonical-add')));

      final payload = jsonEncode(<String, Object?>{
        'taskId': taskId,
        'taskTitle': taskTitle,
        'taskReminderId': reminderId,
        'followUpId': null,
        'label': 'یادآور آزمایشی',
        'scheduledAt': scheduledAt.toIso8601String(),
      });

      // Exercise the same payload validator/route handler registered for
      // Android notification taps. The test intentionally does not claim to
      // simulate Android's system notification shade or cold-start delivery.
      expect(ReminderNotificationRouter.navigatorKey.currentState, isNotNull);
      expect(ReminderNotificationRouter.navigatorKey.currentContext, isNotNull);
      ReminderNotificationRouter.handleNotificationPayload(payload);

      final stopButton =
          find.byKey(const ValueKey('reminder-window-stop'));
      await waitFor(stopButton);
      expect(
        find.descendant(
          of: find.byType(TaskReminderWindow),
          matching: find.text(taskTitle),
        ),
        findsOneWidget,
      );
      expect(find.text('توقف زنگ'), findsOneWidget);
      expect(find.text('پیگیری'), findsOneWidget);
      expect(find.text('تعویق'), findsOneWidget);
      expect(find.text('تکمیل'), findsOneWidget);

      // A failed native MethodChannel/audio start is surfaced in the window.
      // Wait for the async start result before accepting the Android lane.
      await tester.pump(const Duration(seconds: 2));
      expect(
        find.text(
          'صدای زنگ در این دستگاه فعال نشد؛ عملیات یادآور همچنان در دسترس است.',
        ),
        findsNothing,
      );

      await binding.convertFlutterSurfaceToImage();
      await tester.pumpAndSettle();
      await binding.takeScreenshot('reminder-window');

      await tester.tap(stopButton);
      await tester.pumpAndSettle();

      final persisted = await store.load();
      final unchanged = persisted.singleWhere((task) => task.id == taskId);
      expect(unchanged.completed, isFalse);
      expect(unchanged.taskReminders, hasLength(1));
      expect(unchanged.taskReminders.single.id, reminderId);
      expect(
        unchanged.taskReminders.single.date,
        DateTime(
          scheduledAt.year,
          scheduledAt.month,
          scheduledAt.day,
          scheduledAt.hour,
          scheduledAt.minute,
        ),
      );

      await store.mutate<void>(
        (tasks) => tasks.removeWhere((task) => task.id == taskId),
      );
    },
  );
}
