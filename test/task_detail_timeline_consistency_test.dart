import 'package:arvin/models/task.dart';
import 'package:arvin/task_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Task Details latest summary and history share one newest-first FollowUp source',
    (tester) async {
      final task = Task(
        id: 'detail-history',
        title: 'پرونده مشتری',
        createdAt: DateTime(2026, 12, 1, 8),
        dueDate: DateTime(2026, 12, 5, 9),
        reminderDate: DateTime(2026, 12, 2, 10),
        updatedAt: DateTime(2026, 12, 3, 11),
        followUps: [
          FollowUp(
            id: 'older',
            dateTime: DateTime(2026, 12, 2, 12),
            note: 'تماس قدیمی‌تر',
          ),
          FollowUp(
            id: 'newer',
            dateTime: DateTime(2026, 12, 3, 14),
            note: 'تماس جدیدتر',
            result: 'پاسخ مثبت',
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: TaskDetailPage(
            task: task,
            now: DateTime(2026, 12, 4, 9),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final timeline = find.byKey(const ValueKey('task-detail-timeline'));
      await tester.scrollUntilVisible(
        timeline,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('سوابق پیگیری کار'), findsOneWidget);
      expect(find.text('آخرین پیگیری'), findsOneWidget);
      // The newest entry appears once as the latest-summary projection and
      // once in the full history list; both are backed by the same stable ID.
      expect(find.text('تماس جدیدتر'), findsNWidgets(2));
      expect(find.text('تماس قدیمی‌تر'), findsOneWidget);
      // The latest result is presented in the latest-follow-up summary badge;
      // the same FollowUp's note and date also appear in the full history.
      expect(find.text('پاسخ مثبت'), findsOneWidget);

      final newest = find.byKey(const ValueKey('task-detail-followup-newer'));
      final older = find.byKey(const ValueKey('task-detail-followup-older'));
      expect(newest, findsOneWidget);
      expect(older, findsOneWidget);
      expect(
        tester.getTopLeft(newest).dy,
        lessThan(tester.getTopLeft(older).dy),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
