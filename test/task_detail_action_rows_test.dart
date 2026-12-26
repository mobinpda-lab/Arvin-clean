import 'package:arvin/arvin_colors.dart';
import 'package:arvin/models/recurrence.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/task_detail_page.dart';
import 'package:arvin/widgets/arvin_action_row.dart';
import 'package:arvin/widgets/arvin_floating_menu.dart';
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
    await tester.tap(
      find.byKey(const ValueKey('task-detail-due-preset-tomorrow')),
    );
    await tester.pumpAndSettle();
    expect(persisted!.dueDate, DateTime(2026, 8, 28, 12, 30));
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
    await tester.tap(
      find.byKey(const ValueKey('task-detail-reminders-preset-tomorrow')),
    );
    await tester.pumpAndSettle();
    expect(persisted!.taskReminders, hasLength(1));
    expect(persisted!.taskReminders.single.date, DateTime(2026, 8, 28, 12));
    expect(persisted!.taskReminders.single.sequence, 1);
    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('task-detail-reminders-preset-tomorrow')),
    );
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
    await tester.tap(
      find.byKey(const ValueKey('task-detail-due-preset-custom')),
    );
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

  testWidgets('shared floating menu stays inside viewport when its row is near the bottom', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final theme = ThemeData.light().copyWith(
      popupMenuTheme: const PopupMenuThemeData(
        color: Colors.white,
        elevation: 8,
      ),
    );
    await tester.pumpWidget(MaterialApp(
      theme: theme,
      home: Scaffold(
        body: SafeArea(
          child: ListView(
            children: [
              const SizedBox(height: 560),
              Directionality(
                textDirection: TextDirection.rtl,
                child: ArvinActionRow(
                  key: const ValueKey('floating-bottom-row'),
                  icon: Icons.event_outlined,
                  title: 'موعد انجام',
                  value: 'بدون موعد',
                  items: const [
                    PopupMenuItem(value: 'tomorrow', child: Text('فردا')),
                    PopupMenuItem(value: 'custom', child: Text('انتخاب سفارشی')),
                  ],
                  onSelected: (_) {},
                ),
              ),
            ],
          ),
        ),
      ),
    ));

    final row = find.byKey(const ValueKey('floating-bottom-row'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();

    final menuItem = find.text('فردا');
    expect(menuItem, findsOneWidget);
    final rect = tester.getRect(menuItem);
    expect(rect.left, greaterThanOrEqualTo(0));
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.right, lessThanOrEqualTo(360));
    expect(rect.bottom, lessThanOrEqualTo(640));
    final rowRect = tester.getRect(row);
    expect(
      rect.bottom,
      lessThan(rowRect.top),
      reason: 'A bottom-edge menu must flip above its invoking row, not cover it.',
    );
    // Exercise Back dismissal and avoid leaking a popup route into the next test.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('فردا'), findsNothing);
  });

  testWidgets('shared action row places its icon on the right in RTL', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: ArvinActionRow(
            icon: Icons.event_outlined,
            title: 'موعد انجام',
            value: 'فردا',
            items: const [PopupMenuItem(value: 'tomorrow', child: Text('فردا'))],
            onSelected: (_) {},
          ),
        ),
      ),
    ));
    final iconRect = tester.getRect(find.byIcon(Icons.event_outlined));
    final titleRect = tester.getRect(find.text('موعد انجام'));
    expect(iconRect.center.dx, greaterThan(titleRect.center.dx));
    final iconTarget = find.ancestor(
      of: find.byIcon(Icons.event_outlined),
      matching: find.byType(SizedBox),
    ).first;
    expect(tester.getSize(iconTarget).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(iconTarget).width, greaterThanOrEqualTo(48));
  });

  testWidgets('Task Details routes action rows and AppBar overflow through one floating menu', (tester) async {
    Task? persisted;
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: TaskDetailPage(
        task: Task(id: 'shared-menu', title: 'منوی یکپارچه'),
        now: DateTime(2026, 8, 27, 12),
        onEdit: (value) async => value,
        onQuickUpdate: (value) async { persisted = value; return value; },
      ),
    ));

    expect(find.byKey(const ValueKey('task-detail-more')), findsOneWidget);
    final moreTarget = tester.getSize(find.byKey(const ValueKey('task-detail-more')));
    expect(moreTarget.width, greaterThanOrEqualTo(48));
    expect(moreTarget.height, greaterThanOrEqualTo(48));
    expect(find.byKey(const ValueKey('task-detail-due-row')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('task-detail-due-row')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('task-detail-due-preset-tomorrow')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('task-detail-due-preset-tomorrow')));
    await tester.pumpAndSettle();
    expect(persisted!.dueDate, DateTime(2026, 8, 28, 12, 30));
    expect(find.byKey(const ValueKey('task-detail-due-preset-tomorrow')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('task-detail-more')));
    await tester.pumpAndSettle();
    expect(find.text('PDF، چاپ و اشتراک‌گذاری'), findsOneWidget);
    expect(find.byKey(const ValueKey('task-detail-due-preset-tomorrow')), findsNothing);
    final reportIcon = tester.getRect(find.byIcon(Icons.picture_as_pdf_outlined));
    final reportTitle = tester.getRect(find.text('PDF، چاپ و اشتراک‌گذاری'));
    expect(reportIcon.center.dx, greaterThan(reportTitle.center.dx));
    expect(find.byType(ArvinFloatingMenu<String>), findsWidgets);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('PDF، چاپ و اشتراک‌گذاری'), findsNothing);
  });

}
