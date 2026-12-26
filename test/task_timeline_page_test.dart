import 'package:arvin/models/task.dart';
import 'package:arvin/task_timeline_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders only the canonical follow-up history newest first',
      (tester) async {
    final task = Task(
      id: 'timeline-1',
      title: 'پرونده مشتری',
      createdAt: DateTime(2026, 8, 26, 8),
      reminderDate: DateTime(2026, 8, 26, 12),
      updatedAt: DateTime(2026, 8, 26, 16),
      followUps: [
        FollowUp(
          id: 'f1',
          dateTime: DateTime(2026, 8, 26, 10),
          note: 'تماس اول',
        ),
        FollowUp(
          id: 'f2',
          dateTime: DateTime(2026, 8, 26, 14),
          note: 'تماس دوم',
          result: 'پاسخ مثبت',
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp(home: TaskTimelinePage(task: task)));
    await tester.pumpAndSettle();

    expect(find.text('سوابق پیگیری کار'), findsOneWidget);
    expect(find.text('پیگیری'), findsNWidgets(2));
    expect(find.text('تماس اول'), findsOneWidget);
    expect(find.text('تماس دوم'), findsOneWidget);
    expect(find.text('نتیجه: پاسخ مثبت'), findsOneWidget);
    expect(find.text('ایجاد کار'), findsNothing);
    expect(find.text('یادآور'), findsNothing);
    expect(find.text('آخرین ویرایش'), findsNothing);

    final labels = tester
        .widgetList<Text>(find.byType(Text))
        .map((widget) => widget.data)
        .whereType<String>()
        .toList();
    expect(labels.indexOf('تماس دوم'), lessThan(labels.indexOf('تماس اول')));
  });

  testWidgets('timestamps without FollowUps still show the empty history state',
      (tester) async {
    final task = Task(
      id: 'empty',
      title: 'کار بدون تاریخچه',
      createdAt: DateTime(2026, 8, 26, 8),
      updatedAt: DateTime(2026, 8, 26, 16),
      dueDate: DateTime(2026, 8, 27, 9),
      reminderDate: DateTime(2026, 8, 26, 12),
      followUpDate: DateTime(2026, 8, 26, 13),
    );

    await tester.pumpWidget(MaterialApp(home: TaskTimelinePage(task: task)));
    await tester.pumpAndSettle();

    expect(find.text('سوابق پیگیری کار'), findsOneWidget);
    expect(
      find.textContaining('هنوز رویدادی برای «کار بدون تاریخچه» ثبت نشده است'),
      findsOneWidget,
    );
    expect(find.text('ایجاد کار'), findsNothing);
    expect(find.text('یادآور'), findsNothing);
    expect(find.text('آخرین ویرایش'), findsNothing);
  });
}
