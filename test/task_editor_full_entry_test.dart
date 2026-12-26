import 'package:arvin/models/recurrence.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/services/iran_clock.dart';
import 'package:arvin/services/persian_date_formatter.dart';
import 'package:arvin/task_editor_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> openEditor(
    WidgetTester tester, {
    Task? task,
    Size logicalSize = const Size(540, 960),
    ValueChanged<Task?>? onResult,
  }) async {
    tester.view.physicalSize = logicalSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  final result = await showDialog<Task>(
                    context: context,
                    builder: (_) => ArvinTaskEditorDialog(task: task),
                  );
                  onResult?.call(result);
                },
                child: const Text('باز کردن'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('باز کردن'));
    await tester.pumpAndSettle();
  }

  testWidgets('same canonical editor preserves full-entry Task fields',
      (tester) async {
    Task? result;
    final due = DateTime(2026, 9, 20, 14, 30);
    final reminder = DateTime(2026, 9, 20, 13, 45);
    final task = Task(
      id: 'full-entry',
      title: 'کار کامل',
      dueDate: due,
      reminderDate: reminder,
      recurrence: const RecurrenceRule(
        frequency: RecurrenceFrequency.weekly,
        interval: 2,
      ),
      priority: TaskPriority.high,
      completed: true,
      followUpEnabled: true,
      followUpDate: DateTime(2026, 9, 22, 11, 15),
    );

    await openEditor(
      tester,
      task: task,
      onResult: (value) => result = value,
    );

    expect(find.byKey(const ValueKey('task-editor-more-details')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-editor-due-date-rollbox')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-editor-reminder-date-rollbox')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-editor-recurrence')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-editor-priority')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-editor-completed')), findsOneWidget);

    final save = find.byKey(const ValueKey('task-editor-header-save'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.id, 'full-entry');
    expect(result!.dueDate, due);
    expect(result!.reminderDate, reminder);
    expect(result!.recurrence?.frequency, RecurrenceFrequency.weekly);
    expect(result!.recurrence?.interval, 2);
    expect(result!.priority, TaskPriority.high);
    expect(result!.completed, isTrue);
    expect(result!.followUpEnabled, isTrue);
    expect(result!.followUpDate, DateTime(2026, 9, 22, 11, 15));
  });


  testWidgets('toggling All-Day off restores the previously selected due time',
      (tester) async {
    Task? result;
    final due = DateTime(2026, 9, 20, 14, 30);
    final task = Task(id: 'all-day-time-restore', title: 'حفظ ساعت', dueDate: due);
    await openEditor(tester, task: task, onResult: (value) => result = value);
    final allDay = find.byKey(const ValueKey('task-editor-due-all-day'));
    await tester.ensureVisible(allDay);
    await tester.tap(allDay);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(allDay).value, isTrue);
    await tester.tap(allDay);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(allDay).value, isFalse);
    final save = find.byKey(const ValueKey('task-editor-header-save'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(result, isNotNull);
    expect(result!.allDay, isFalse);
    expect(result!.dueDate, due);
  });

  testWidgets('full-entry controls remain scroll-accessible on short RTL viewport',
      (tester) async {
    await openEditor(
      tester,
      logicalSize: const Size(360, 560),
    );

    expect(find.byKey(const ValueKey('arvin-task-editor-dialog')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-editor-title')), findsOneWidget);

    final moreDetails = find.byKey(const ValueKey('task-editor-more-details'));
    await tester.ensureVisible(moreDetails);
    await tester.tap(moreDetails);
    await tester.pumpAndSettle();

    final priority = find.byKey(const ValueKey('task-editor-priority'));
    await tester.ensureVisible(priority);
    await tester.pumpAndSettle();
    expect(priority, findsOneWidget);

    final save = find.byKey(const ValueKey('task-editor-header-save'));
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    expect(save, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hiding keyboard keeps draft and one save returns one Task',
      (tester) async {
    final results = <Task?>[];
    await openEditor(
      tester,
      onResult: results.add,
    );

    final title = find.byKey(const ValueKey('task-editor-title'));
    await tester.enterText(title, 'پیش‌نویس حفظ شود');
    await tester.pump();
    tester.testTextInput.hide();
    await tester.pumpAndSettle();

    expect(find.text('پیش‌نویس حفظ شود'), findsOneWidget);
    expect(find.byKey(const ValueKey('arvin-task-editor-dialog')), findsOneWidget);

    final save = find.byKey(const ValueKey('task-editor-header-save'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(results, hasLength(1));
    expect(results.single, isNotNull);
    expect(results.single!.title, 'پیش‌نویس حفظ شود');
  });

  testWidgets('custom due time opens the circular Clock Dial and preserves the task time',
      (tester) async {
    Task? result;
    final task = Task(
      id: 'custom-time',
      title: 'زمان سفارشی',
      dueDate: DateTime(2026, 9, 20, 14, 30),
    );

    await openEditor(
      tester,
      task: task,
      onResult: (value) => result = value,
    );

    final timeField =
        find.byKey(const ValueKey('task-editor-due-time-field'));
    await tester.ensureVisible(timeField);
    await tester.tap(timeField);
    await tester.pumpAndSettle();

    // The time field now opens the shared circular clock directly; the
    // obsolete half-hour RollBox menu is intentionally absent.
    expect(find.text('ساعت سفارشی'), findsNothing);
    expect(
      find.byKey(const ValueKey('universal-time-selected-value')),
      findsOneWidget,
    );

    // The owner-accepted product contract uses Flutter's circular Clock Dial;
    // the old custom RollBox confirmation dialog must no longer be expected.
    expect(find.byKey(const ValueKey('task-editor-time-confirm')), findsNothing);
    expect(find.text('۱۴:۳۰'), findsWidgets);

    // Close the canonical time picker without changing the selected time.
    final cancel = find.text('لغو');
    expect(cancel, findsOneWidget);
    await tester.tap(cancel);
    await tester.pumpAndSettle();

    final save = find.byKey(const ValueKey('task-editor-header-save'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.dueDate, DateTime(2026, 9, 20, 14, 30));
  });

  testWidgets('explicit no-time choice removes an existing due clock',
      (tester) async {
    Task? result;
    final initial = DateTime(2026, 9, 20, 14, 30);
    final task = Task(
      id: 'remove-due-clock',
      title: 'کار زمان‌دار',
      dueDate: initial,
      allDay: false,
    );
    await openEditor(tester, task: task, onResult: (value) => result = value);

    final dateBox = find.byKey(const ValueKey('task-editor-due-date-rollbox'));
    await tester.ensureVisible(dateBox);
    await tester.tap(dateBox);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('persian-date-picker')), findsOneWidget);
    final dateConfirm = find.widgetWithText(FilledButton, 'تأیید');
    await tester.ensureVisible(dateConfirm);
    await tester.tap(dateConfirm);
    await tester.pumpAndSettle();

    final timeBox = find.byKey(const ValueKey('task-editor-due-time-rollbox'));
    await tester.ensureVisible(timeBox);
    await tester.tap(timeBox);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('universal-time-without-time')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('universal-time-save')));
    await tester.pumpAndSettle();
    final save = find.byKey(const ValueKey('task-editor-header-save'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.allDay, isTrue);
    expect(result!.dueDate, DateTime(2026, 9, 20));
  });

  testWidgets('cancelling the clock after choosing a date preserves old due value',
      (tester) async {
    Task? result;
    final initial = DateTime(2026, 9, 20, 14, 30);
    final task = Task(
      id: 'cancel-due-clock',
      title: 'کار زمان‌دار',
      dueDate: initial,
      allDay: false,
    );
    await openEditor(tester, task: task, onResult: (value) => result = value);

    final dateBox = find.byKey(const ValueKey('task-editor-due-date-rollbox'));
    await tester.ensureVisible(dateBox);
    await tester.tap(dateBox);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('persian-date-picker')), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();
    final timeBox = find.byKey(const ValueKey('task-editor-due-time-rollbox'));
    await tester.ensureVisible(timeBox);
    await tester.tap(timeBox);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('universal-time-cancel')));
    await tester.pumpAndSettle();

    final save = find.byKey(const ValueKey('task-editor-header-save'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.allDay, isFalse);
    expect(result!.dueDate, initial);
  });

  testWidgets('date-only due date persists as explicit All-Day without a time', (tester) async {
    Task? result;
    await openEditor(tester, onResult: (value) => result = value);

    final dateBox = find.byKey(const ValueKey('task-editor-due-date-rollbox'));
    await tester.ensureVisible(dateBox);
    await tester.tap(dateBox);
    await tester.pumpAndSettle();

    final today = DateUtils.dateOnly(IranClock.now());
    final jalaliToday = const PersianDateFormatter().toJalali(today);
    final todayCell = find.byKey(
      ValueKey('persian-date-day-${jalaliToday.day}'),
    );
    expect(todayCell, findsOneWidget);
    await tester.ensureVisible(todayCell);
    await tester.tap(todayCell);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();

    // A quick date preset on a new Task is date-only; it must not open a
    // clock picker or manufacture a midnight alarm.
    expect(find.byKey(const ValueKey('universal-time-save')), findsNothing);

    final allDay = find.byKey(const ValueKey('task-editor-due-all-day'));
    await tester.ensureVisible(allDay);
    await tester.pumpAndSettle();
    final allDayTile = tester.widget<CheckboxListTile>(allDay);
    expect(allDayTile.value, isTrue);

    final save = find.byKey(const ValueKey('task-editor-header-save'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.dueDate, isNotNull);
    expect(result!.allDay, isTrue);
    expect(result!.dueDate!.hour, 0);
    expect(result!.dueDate!.minute, 0);
  });

  testWidgets('full Task editor adds independent numbered reminders without replacing legacy reminder', (tester) async {
    Task? result;
    final legacyDate = DateTime(2026, 10, 20, 9, 30);
    final task = Task(
      id: 'editor-multi',
      title: 'خرید فرش',
      reminderDate: legacyDate,
    );
    await openEditor(tester, task: task, onResult: (value) => result = value);

    final add = find.byKey(const ValueKey('task-editor-add-reminder'));
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();

    final save = find.byKey(const ValueKey('task-editor-header-save'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.reminderDate, legacyDate);
    expect(result!.taskReminders, hasLength(2));
    expect(result!.taskReminders.map((item) => item.sequence), [1, 2]);
    expect(result!.taskReminders.map((item) => item.id).toSet().length, 2);
    expect(result!.taskReminders.first.title, 'خرید فرش — یادآور ۱');
    expect(result!.nextReminderSequence, 3);
  });


  testWidgets('editor keeps a migrated legacy reminder in the independent collection', (tester) async {
    Task? result;
    final legacyDate = DateTime(2026, 10, 20, 9, 30);
    final task = Task.fromJson({
      'id': 'editor-migrated-legacy',
      'title': 'کار قدیمی',
      'reminderDate': legacyDate.toIso8601String(),
    });

    await openEditor(tester, task: task, onResult: (value) => result = value);

    final migratedTitle = find.byKey(
      const ValueKey('task-editor-reminder-title-legacy-task-reminder'),
    );
    expect(migratedTitle, findsOneWidget);
    await tester.enterText(migratedTitle, 'یادآور مستقل ویرایش‌شده');

    final save = find.byKey(const ValueKey('task-editor-header-save'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.title, 'کار قدیمی');
    expect(result!.reminderDate, legacyDate);
    expect(result!.legacyTaskReminderMigrationVersion, 1);
    expect(result!.taskReminders, hasLength(1));
    expect(result!.taskReminders.single.id, 'legacy-task-reminder');
    expect(result!.taskReminders.single.isLegacyTaskReminder, isTrue);
    expect(result!.taskReminders.single.title, 'یادآور مستقل ویرایش‌شده');
  });
}
