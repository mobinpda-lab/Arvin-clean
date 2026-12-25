import 'package:arvin/arvin_colors.dart';
import 'package:arvin/models/recurrence.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/task_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Task Details exposes action rows with at least 48dp hit areas', (tester) async {
    final task = Task(id: 'action-rows', title: 'بررسی قرارداد', dueDate: DateTime(2026, 8, 27, 14));
    await tester.pumpWidget(MaterialApp(home: TaskDetailPage(
      task: task,
      onEdit: (value) async => value,
      onQuickUpdate: (value) async => value,
    )));
    for (final key in <String>['task-detail-due-row','task-detail-recurrence-row','task-detail-reminders-row']) {
      final row = find.byKey(ValueKey<String>(key));
      expect(row, findsOneWidget);
      expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
    }
    expect(find.byKey(const ValueKey('task-detail-action-rows')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-detail-attachments-row')), findsNothing);
  });

  testWidgets('due-date preset updates the Task using the canonical callback', (tester) async {
    final task = Task(id: 'due-preset', title: 'موعد');
    Task? persisted;
    await tester.pumpWidget(MaterialApp(home: TaskDetailPage(
      task: task,
      now: DateTime(2026, 8, 27, 12, 30),
      onEdit: (value) async => value,
      onQuickUpdate: (value) async { persisted = value; return value; },
    )));
    await tester.tap(find.byKey(const ValueKey('task-detail-due-row')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('فردا · ۰۹:۰۰'));
    await tester.pumpAndSettle();
    expect(persisted!.dueDate, DateTime(2026, 8, 28, 9));
    expect(persisted!.allDay, isFalse);
  });

  testWidgets('recurrence preset preserves unrelated Task fields', (tester) async {
    final task = Task(id: 'repeat-preset', title: 'تکرار', description: 'شرح باید حفظ شود', dueDate: DateTime(2026, 8, 27, 9));
    Task? persisted;
    await tester.pumpWidget(MaterialApp(home: TaskDetailPage(
      task: task,
      onEdit: (value) async => value,
      onQuickUpdate: (value) async { persisted = value; return value; },
    )));
    await tester.tap(find.byKey(const ValueKey('task-detail-recurrence-row')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('هفتگی'));
    await tester.pumpAndSettle();
    expect(persisted!.recurrence?.frequency, RecurrenceFrequency.weekly);
    expect(persisted!.dueDate, DateTime(2026, 8, 27, 9));
    expect(persisted!.description, 'شرح باید حفظ شود');
  });

  testWidgets('reminder preset adds once and rejects duplicate schedule', (tester) async {
    final task = Task(id: 'reminder-preset', title: 'یادآور');
    Task? persisted;
    var writes = 0;
    await tester.pumpWidget(MaterialApp(home: TaskDetailPage(
      task: task,
      now: DateTime(2026, 8, 27, 12),
      onEdit: (value) async => value,
      onQuickUpdate: (value) async { writes++; persisted = value; return value; },
    )));
    final row = find.byKey(const ValueKey('task-detail-reminders-row'));
    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.tap(find.text('فردا · ۰۹:۰۰'));
    await tester.pumpAndSettle();
    expect(persisted!.taskReminders, hasLength(1));
    expect(persisted!.taskReminders.single.date, DateTime(2026, 8, 28, 9));
    expect(persisted!.taskReminders.single.sequence, 1);
    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.tap(find.text('فردا · ۰۹:۰۰'));
    await tester.pumpAndSettle();
    expect(persisted!.taskReminders, hasLength(1));
    expect(writes, 1);
    expect(find.text('این یادآور قبلاً ثبت شده است'), findsOneWidget);
  });

  testWidgets('custom due-date choice reuses the existing editor callback', (tester) async {
    var editCount = 0;
    final task = Task(id: 'custom-preset', title: 'انتخاب سفارشی');
    await tester.pumpWidget(MaterialApp(home: TaskDetailPage(
      task: task,
      onEdit: (value) async { editCount++; return value; },
    )));
    await tester.tap(find.byKey(const ValueKey('task-detail-due-row')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('انتخاب سفارشی'));
    await tester.pumpAndSettle();
    expect(editCount, 1);
  });
  testWidgets('disabling recurrence keeps its rule and tracking metadata', (tester) async {
    final task = Task(
      id: 'repeat-disable',
      title: 'تکرار',
      recurrence: const RecurrenceRule(
        frequency: RecurrenceFrequency.weekly,
        interval: 2,
        count: 8,
        trackingLevel: RecurrenceTrackingLevel.tracking,
      ),
    );
    Task? persisted;
    await tester.pumpWidget(MaterialApp(home: TaskDetailPage(
      task: task,
      onEdit: (value) async => value,
      onQuickUpdate: (value) async { persisted = value; return value; },
    )));
    await tester.tap(find.byKey(const ValueKey('task-detail-recurrence-row')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بدون تکرار'));
    await tester.pumpAndSettle();
    expect(persisted!.recurrence, isNotNull);
    expect(persisted!.recurrence!.active, isFalse);
    expect(persisted!.recurrence!.frequency, RecurrenceFrequency.weekly);
    expect(persisted!.recurrence!.interval, 2);
    expect(persisted!.recurrence!.count, 8);
    expect(persisted!.recurrence!.trackingLevel, RecurrenceTrackingLevel.tracking);
  });

  testWidgets('Task Details Floating surfaces respect the active dark theme', (tester) async {
    final darkTheme = ThemeData.dark().copyWith(
      cardTheme: const CardThemeData(color: ArvinColors.darkSurface),
    );
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData.light(),
      darkTheme: darkTheme,
      themeMode: ThemeMode.dark,
      home: TaskDetailPage(
        task: Task(id: 'dark-detail', title: 'جزئیات تاریک', category: 'دسته', tags: ['برچسب']),
        projectTitle: 'پروژه',
        onEdit: (value) async => value,
        onQuickUpdate: (value) async => value,
      ),
    ));
    final surface = tester.widget<Container>(
      find.byKey(const ValueKey('task-detail-action-rows')),
    );
    final decoration = surface.decoration! as BoxDecoration;
    expect(decoration.color, ArvinColors.darkSurface);
    expect(decoration.border!.top.color, ArvinColors.darkBorder);
    final taxonomyChip = tester.widget<Container>(
      find.byKey(const ValueKey('taxonomy-icon-row-category')),
    );
    final chipDecoration = taxonomyChip.decoration! as BoxDecoration;
    expect(chipDecoration.color, ArvinColors.categoryDark.withValues(alpha: .16));
    final scaffold = tester.widget<Scaffold>(
      find.byKey(const ValueKey('task-detail-page')),
    );
    expect(scaffold.backgroundColor, darkTheme.scaffoldBackgroundColor);
  });

}
