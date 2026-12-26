import 'package:arvin/models/goal_project.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/project_timeline_page.dart';
import 'package:arvin/task_timeline_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders Project history and opens the owning Task timeline',
      (tester) async {
    final task = Task(id: 'task-project', title: 'کار وابسته', followUps: [
      FollowUp(id: 'event-project', dateTime: DateTime(2026, 12, 26, 12),
        note: 'تماس واقعی', result: 'پاسخ مثبت',
        extensionData: const {'projectIdAtEvent': 'project'}),
    ]);
    final project = ProjectPlan(id: 'project', title: 'پروژه نمونه',
        itemIds: const ['task-project']);

    await tester.pumpWidget(MaterialApp(
      home: ProjectTimelinePage(project: project, tasks: [task]),
    ));
    await tester.pumpAndSettle();

    expect(find.text('خط زمانی پروژه'), findsOneWidget);
    expect(find.text('پروژه نمونه'), findsOneWidget);
    expect(find.text('تماس واقعی'), findsOneWidget);
    expect(find.text('کار: کار وابسته'), findsOneWidget);
    expect(find.text('نتیجه: پاسخ مثبت'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('project-timeline-entry-event-project')));
    await tester.pumpAndSettle();
    expect(find.byType(TaskTimelinePage), findsOneWidget);
    expect(find.text('خط زمانی کار'), findsOneWidget);
  });

  testWidgets('warns when legacy FollowUps have no event-time Project attribution',
      (tester) async {
    final task = Task(id: 'legacy-task', title: 'کار قدیمی', projectId: 'legacy-project', followUps: [
      FollowUp(id: 'legacy', dateTime: DateTime(2026, 12, 20, 10),
        note: 'پیگیری قدیمی'),
    ]);
    final project = ProjectPlan(id: 'legacy-project', title: 'پروژه قدیمی',
        itemIds: const ['legacy-task']);

    await tester.pumpWidget(MaterialApp(
      home: ProjectTimelinePage(project: project, tasks: [task]),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('برای جلوگیری از انتساب اشتباه'), findsOneWidget);
    expect(find.text('پیگیری قدیمی'), findsNothing);
    expect(find.textContaining('انتساب قطعی'), findsOneWidget);
  });
}
