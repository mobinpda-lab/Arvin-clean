import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:arvin/models/task.dart';
import 'package:arvin/models/goal_project.dart';
import 'package:arvin/models/center.dart' as domain;
import 'package:arvin/quick_capture_dialog.dart';

void main() {
  testWidgets('quick capture returns canonical Task with Persian title and tags',
      (tester) async {
    Task? captured;
    final fixedNow = DateTime(2026, 8, 26, 12, 0);

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () async {
                    captured = await showModalBottomSheet<Task>(
                      context: context,
                      builder: (_) => QuickCaptureDialog(
                        idFactory: () => 'quick-1',
                        now: () => fixedNow,
                      ),
                    );
                  },
                  child: const Text('باز کردن'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('باز کردن'));
    await tester.pumpAndSettle();
    expect(find.text('ثبت سریع کار'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('quick-capture-input')),
      'تماس با علی #مشتری #فوری',
    );
    final submit = find.byKey(const ValueKey('quick-capture-submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(captured, isNotNull);
    expect(captured!.id, 'quick-1');
    expect(captured!.title, 'تماس با علی');
    expect(captured!.tags, ['مشتری', 'فوری']);
    expect(captured!.createdAt, fixedNow);
  });

  testWidgets('quick capture rejects empty input with visible feedback',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () => showModalBottomSheet<Task>(
                  context: context,
                  builder: (_) => const QuickCaptureDialog(),
                ),
                child: const Text('باز کردن'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('باز کردن'));
    await tester.pumpAndSettle();
    final submit = find.byKey(const ValueKey('quick-capture-submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();

    expect(find.text('عنوان برای ثبت کافی است'), findsNWidgets(2));
    expect(find.text('ثبت سریع کار'), findsOneWidget);
  });

  testWidgets('reminder offsets are unavailable without a timed due value',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: QuickCaptureDialog(
              now: () => DateTime(2026, 9, 27, 14, 35),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('quick-capture-reminder-rollbox')),
    );
    await tester.pumpAndSettle();

    expect(find.text('۱۵ دقیقه قبل'), findsNothing);
    expect(find.text('یک ساعت قبل'), findsNothing);
    expect(find.text('یک روز قبل'), findsNothing);
    expect(find.text('یک هفته قبل'), findsNothing);
    expect(find.text('همان زمان موعد'), findsNothing);
    expect(find.text('تاریخ و ساعت سفارشی'), findsOneWidget);
  });

  testWidgets('full form continues the same draft identity without quick save',
      (tester) async {
    final quickSaved = <Task>[];
    Task? continued;
    var nextId = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  builder: (_) => QuickCaptureDialog(
                    idFactory: () => 'quick-${++nextId}',
                    now: () => DateTime(2026, 9, 19, 12),
                    onCaptured: (task) async => quickSaved.add(task),
                    onFullForm: (draft) async {
                      continued = draft;
                      return true;
                    },
                  ),
                ),
                child: const Text('باز کردن'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('باز کردن'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('quick-capture-input')), 'ادامه در فرم #مهم');
    final fullForm = find.byKey(const ValueKey('quick-capture-full-form'));
    await tester.ensureVisible(fullForm);
    await tester.tap(fullForm);
    await tester.pumpAndSettle();

    expect(quickSaved, isEmpty);
    expect(continued, isNotNull);
    expect(continued!.id, 'quick-1');
    expect(continued!.title, 'ادامه در فرم');
    expect(continued!.tags, ['مهم']);
    expect(find.text('ثبت سریع کار'), findsOneWidget);
  });

  testWidgets('captures three tasks sequentially without closing the dialog',
      (tester) async {
    final captured = <Task>[];
    var nextId = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  builder: (_) => QuickCaptureDialog(
                    idFactory: () => 'quick-${++nextId}',
                    now: () => DateTime(2026, 9, 17, 12),
                    onCaptured: (task) async => captured.add(task),
                  ),
                ),
                child: const Text('باز کردن'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('باز کردن'));
    await tester.pumpAndSettle();

    for (final title in ['کار اول', 'کار دوم', 'کار سوم']) {
      await tester.enterText(find.byKey(const ValueKey('quick-capture-input')), title);
      final submit = find.byKey(const ValueKey('quick-capture-submit'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.text('ثبت سریع کار'), findsOneWidget);
      expect(find.byKey(const ValueKey('quick-capture-input')), findsOneWidget);
      expect(find.text(title), findsNothing);
    }

    expect(captured.map((task) => task.id), ['quick-1', 'quick-2', 'quick-3']);
    expect(
      captured.map((task) => task.title),
      ['کار اول', 'کار دوم', 'کار سوم'],
    );
  });
  testWidgets('canonical capture keeps title-only path and optional choices',
      (tester) async {
    final captured = <Task>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: QuickCaptureDialog(
              idFactory: () => 'canonical-1',
              now: () => DateTime(2026, 9, 26, 12),
              onCaptured: (task) async => captured.add(task),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ثبت سریع کار'), findsOneWidget);
    expect(find.byKey(const ValueKey('quick-capture-description')), findsNothing);
    expect(find.text('پروژه'), findsOneWidget);
    expect(find.text('یادآور'), findsOneWidget);
    expect(find.text('تکرار'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('quick-capture-input')),
      'کار فقط با عنوان',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('quick-capture-submit')));
    await tester.tap(find.byKey(const ValueKey('quick-capture-submit')));
    await tester.pumpAndSettle();

    expect(captured.single.title, 'کار فقط با عنوان');
  });


  testWidgets('Quick Add scheduling uses the canonical circular date/time picker',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: QuickCaptureDialog(
              now: () => DateTime(2026, 9, 27, 14, 35),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('موعد'), findsOneWidget);
    expect(find.text('تکرار'), findsOneWidget);
    expect(find.text('یادآور'), findsOneWidget);

    await tester.tap(find.text('موعد'));
    await tester.pumpAndSettle();
    expect(find.textContaining('امروز بعداً • '), findsOneWidget);
    expect(find.text('تاریخ و ساعت را انتخاب کنید'), findsOneWidget);
    await tester.tap(find.text('تاریخ و ساعت را انتخاب کنید'));
    await tester.pumpAndSettle();
    expect(find.text('انتخاب موعد کار'), findsWidgets);
    expect(find.text('فروردین'), findsNothing);
    final dateConfirm = find.widgetWithText(FilledButton, 'تأیید');
    await tester.tap(dateConfirm);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('universal-time-selected-value')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('universal-time-cancel')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('universal-time-selected-value')), findsNothing);
  });
  testWidgets('full form cancel preserves quick-entry text for retry', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  builder: (_) => QuickCaptureDialog(
                    idFactory: () => 'quick-cancel',
                    now: () => DateTime(2026, 9, 19, 12),
                    onCaptured: (_) async {},
                    onFullForm: (_) async => false,
                  ),
                ),
                child: const Text('باز کردن'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('باز کردن'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('quick-capture-input')),
      'متن باید بماند #مهم',
    );
    await tester.tap(find.byKey(const ValueKey('quick-capture-full-form')));
    await tester.pumpAndSettle();

    final input = tester.widget<TextField>(
      find.byKey(const ValueKey('quick-capture-input')),
    );
    expect(input.controller?.text, 'متن باید بماند #مهم');
  });

  testWidgets('Quick Capture opens a usable Persian date/time picker', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: QuickCaptureDialog(
              now: () => DateTime(2026, 9, 27, 14, 35),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('موعد'), findsOneWidget);
    await tester.tap(find.text('موعد'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تاریخ و ساعت را انتخاب کنید'));
    await tester.pumpAndSettle();
    expect(find.text('انتخاب موعد کار'), findsWidgets);
    final dateConfirm = find.widgetWithText(FilledButton, 'تأیید');
    expect(dateConfirm, findsOneWidget);
    await tester.tap(dateConfirm);
    await tester.pumpAndSettle();
    expect(find.textContaining('زمان انجام کار'), findsWidgets);
    expect(find.byKey(const ValueKey('universal-time-selected-value')), findsOneWidget);
  });

  testWidgets('Quick Add preserves selected due time from custom date/time',
      (tester) async {
    final captured = <Task>[];

    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: QuickCaptureDialog(
              now: () => DateTime(2026, 9, 27, 16, 35),
              onCaptured: (task) async => captured.add(task),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('موعد'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تاریخ و ساعت را انتخاب کنید'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('universal-time-selected-value')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('universal-time-manual-toggle')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('universal-time-manual-input')),
      '۱۶:۳۵',
    );
    await tester.tap(find.byKey(const ValueKey('universal-time-save')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('quick-capture-input')),
      'کار با ساعت',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('quick-capture-submit')));
    await tester.tap(find.byKey(const ValueKey('quick-capture-submit')));
    await tester.pumpAndSettle();

    expect(captured.single.dueDate, DateTime(2026, 9, 27, 16, 35));
  });


  testWidgets('Quick Add can save a date-only due date without creating a midnight alarm',
      (tester) async {
    final captured = <Task>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: QuickCaptureDialog(
              now: () => DateTime(2026, 9, 27, 16, 35),
              onCaptured: (task) async => captured.add(task),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('quick-capture-input')),
      'کار با موعد بدون ساعت',
    );
    await tester.tap(find.byKey(const ValueKey('quick-capture-due-rollbox')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تاریخ و ساعت را انتخاب کنید'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('universal-time-save')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('quick-capture-submit')));
    await tester.tap(find.byKey(const ValueKey('quick-capture-submit')));
    await tester.pumpAndSettle();

    expect(captured, hasLength(1));
    expect(captured.single.dueDate, isNotNull);
    expect(captured.single.allDay, isTrue);
    expect(captured.single.reminderDate, isNull);
    expect(captured.single.taskReminders, isEmpty);
  });

  testWidgets('Quick Add can save an independent date-only reminder',
      (tester) async {
    final captured = <Task>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: QuickCaptureDialog(
              now: () => DateTime(2026, 9, 27, 16, 35),
              onCaptured: (task) async => captured.add(task),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('quick-capture-input')),
      'کار با یادآور بدون ساعت',
    );
    await tester.tap(find.byKey(const ValueKey('quick-capture-reminder-rollbox')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تاریخ و ساعت سفارشی'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('arvin-date-time-preset-custom')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('universal-time-save')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('quick-capture-submit')));
    await tester.tap(find.byKey(const ValueKey('quick-capture-submit')));
    await tester.pumpAndSettle();

    expect(captured, hasLength(1));
    expect(captured.single.reminderDate, isNull);
    expect(captured.single.taskReminders, hasLength(1));
    expect(captured.single.taskReminders.single.isAllDay, isTrue);
    expect(captured.single.taskReminders.single.date.hour, 0);
    expect(captured.single.taskReminders.single.date.minute, 0);
  });

  testWidgets('Quick Add opens an independent Persian reminder date/time picker',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: QuickCaptureDialog(
              now: () => DateTime(2026, 9, 27, 14, 35),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('یادآور'));
    await tester.pumpAndSettle();
    expect(find.text('تاریخ و ساعت سفارشی'), findsOneWidget);
    await tester.tap(find.text('تاریخ و ساعت سفارشی'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('arvin-date-time-preset-custom')),
    );
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, 'تأیید'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();

    expect(find.textContaining('زمان یادآوری'), findsWidgets);
    expect(find.byKey(const ValueKey('universal-time-selected-value')), findsOneWidget);
  });
  testWidgets('Quick Add supports minute precision and all custom recurrence units', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: QuickCaptureDialog(
              now: () => DateTime(2026, 9, 27, 14, 37),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('موعد'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تاریخ و ساعت را انتخاب کنید'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('universal-time-selected-value')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('universal-time-save')));
    await tester.pumpAndSettle();
  });



  testWidgets('Quick Add next-week shortcut is the next Saturday at 09:00',
      (tester) async {
    final fixedNow = DateTime(2026, 8, 27, 12, 30);
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: QuickCaptureDialog(now: () => fixedNow),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('quick-capture-due-rollbox')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('quick-capture-due-shortcut-today-later')), findsOneWidget);
    expect(find.byKey(const ValueKey('quick-capture-due-shortcut-tomorrow')), findsOneWidget);
    expect(find.byKey(const ValueKey('quick-capture-due-shortcut-next-week')), findsOneWidget);
    expect(find.byKey(const ValueKey('quick-capture-due-shortcut-custom')), findsOneWidget);
    expect(find.textContaining('هفته آینده (۰۹:۰۰) • شنبه ۷ شهریور ۱۴۰۵'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('quick-capture-due-shortcut-next-week')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('quick-capture-due-rollbox')),
        matching: find.textContaining('شنبه ۷ شهریور ۱۴۰۵ _ ۰۹:۰۰'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Quick Add shows the selected scheduling time and uses injected now',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: QuickCaptureDialog(
              now: () => DateTime(2026, 9, 27, 14, 35),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('موعد'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('امروز بعداً • '));
    await tester.pumpAndSettle();
    expect(find.textContaining('۱۷:۰۰'), findsNWidgets(2));
    expect(find.text('یکشنبه ۵ مهر ۱۴۰۵ _ ۱۷:۰۰'), findsNWidgets(2));

    final reminderRollBox = find.byKey(const ValueKey('quick-capture-reminder-rollbox'));
    await tester.ensureVisible(reminderRollBox);
    await tester.tap(reminderRollBox);
    await tester.pumpAndSettle();
    expect(find.text('۱۵ دقیقه قبل'), findsOneWidget);
    await tester.tap(find.text('۱۵ دقیقه قبل'));
    await tester.pumpAndSettle();
    expect(find.textContaining('۱۶:۴۵'), findsOneWidget);
  });


  testWidgets('Quick Add reminder presets match the product contract', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: QuickCaptureDialog(
              now: () => DateTime(2026, 9, 27, 14, 35),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('یادآور'));
    await tester.pumpAndSettle();

    expect(find.text('همان زمان موعد'), findsOneWidget);
    expect(find.text('۱۵ دقیقه قبل'), findsOneWidget);
    expect(find.text('یک ساعت قبل'), findsOneWidget);
    expect(find.text('یک روز قبل'), findsOneWidget);
    expect(find.text('یک هفته قبل'), findsOneWidget);
  });

  testWidgets('Quick Add custom recurrence exposes every canonical time unit',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: QuickCaptureDialog(
              now: () => DateTime(2026, 9, 27, 14, 37),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('تکرار'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تکرار سفارشی'));
    await tester.pumpAndSettle();

    final frequencyField = find.byKey(const ValueKey('quick-capture-custom-recurrence-frequency'));
    expect(frequencyField, findsOneWidget);
    await tester.tap(frequencyField);
    await tester.pumpAndSettle();

    for (final label in ['دقیقه', 'ساعت', 'روز', 'هفته', 'ماه', 'سال']) {
      expect(find.text(label, skipOffstage: false), findsWidgets);
    }

    await tester.tap(find.text('دقیقه').last);
    await tester.pumpAndSettle();

    final interval = find.byType(TextField).last;
    await tester.enterText(interval, '5');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.tap(find.text('ثبت'));
    await tester.pump();

    expect(find.text('هر ۵ دقیقه'), findsOneWidget);
  });


  testWidgets('timed Quick Add automatically uses the due time as reminder',
      (tester) async {
    Task? captured;
    final fixedNow = DateTime(2026, 8, 26, 12, 0);

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () async {
                  captured = await showModalBottomSheet<Task>(
                    context: context,
                    builder: (_) => QuickCaptureDialog(
                      idFactory: () => 'quick-auto-reminder',
                      now: () => fixedNow,
                    ),
                  );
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
    await tester.enterText(
      find.byKey(const ValueKey('quick-capture-input')),
      'کار زمان‌دار',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('quick-capture-due-rollbox')));
    await tester.tap(find.byKey(const ValueKey('quick-capture-due-rollbox')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('امروز بعداً • '));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('quick-capture-submit')));
    await tester.ensureVisible(find.byKey(const ValueKey('quick-capture-submit')));
    await tester.tap(find.byKey(const ValueKey('quick-capture-submit')));
    await tester.pumpAndSettle();

    expect(captured, isNotNull);
    expect(captured!.dueDate, DateTime(2026, 8, 26, 17));
    expect(captured!.reminderDate, isNull);
    expect(captured!.taskReminders, hasLength(1));
    expect(captured!.taskReminders.single.date, DateTime(2026, 8, 26, 17));
    expect(captured!.taskReminders.single.isAllDay, isFalse);
  });

  testWidgets('Quick Add manual reminder remains independent from due time',
      (tester) async {
    Task? captured;
    final fixedNow = DateTime(2026, 8, 26, 12, 0);

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () async {
                  captured = await showModalBottomSheet<Task>(
                    context: context,
                    builder: (_) => QuickCaptureDialog(
                      idFactory: () => 'quick-manual-reminder',
                      now: () => fixedNow,
                    ),
                  );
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
    await tester.enterText(
      find.byKey(const ValueKey('quick-capture-input')),
      'کار با یادآوری دستی',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('quick-capture-due-rollbox')));
    await tester.tap(find.byKey(const ValueKey('quick-capture-due-rollbox')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('امروز بعداً • '));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('quick-capture-reminder-rollbox')));
    await tester.tap(find.byKey(const ValueKey('quick-capture-reminder-rollbox')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('۱۵ دقیقه قبل'));
    await tester.tap(find.text('۱۵ دقیقه قبل'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('quick-capture-submit')));
    await tester.tap(find.byKey(const ValueKey('quick-capture-submit')));
    await tester.pumpAndSettle();

    expect(captured, isNotNull);
    expect(captured!.dueDate, DateTime(2026, 8, 26, 17));
    expect(captured!.reminderDate, isNull);
    expect(captured!.taskReminders, hasLength(1));
    expect(captured!.taskReminders.single.date, DateTime(2026, 8, 26, 16, 45));
    expect(captured!.taskReminders.single.isAllDay, isFalse);
  });


  testWidgets('Quick Entry follow-up and checklist controls activate Task-owned Roll Boxes',
      (tester) async {
    Task? captured;
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () async {
                  captured = await showModalBottomSheet<Task>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => QuickCaptureDialog(
                      idFactory: () => 'quick-follow-up-checklist',
                      now: () => DateTime(2026, 10, 12, 9),
                    ),
                  );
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
    await tester.enterText(
      find.byKey(const ValueKey('quick-capture-input')),
      'خرید فرش اتاق',
    );

    expect(find.byKey(const ValueKey('quick-capture-follow-up-enabled')), findsNothing);
    expect(find.byKey(const ValueKey('quick-capture-follow-up-rollbox')), findsNothing);

    final checklistToggle = find.byKey(
      const ValueKey('quick-capture-checklist-enabled'),
    );
    await tester.ensureVisible(checklistToggle);
    await tester.tap(checklistToggle);
    await tester.pumpAndSettle();
    final checklistRollBox = find.byKey(
      const ValueKey('quick-capture-checklist-rollbox'),
    );
    expect(checklistRollBox, findsOneWidget);

    await tester.ensureVisible(checklistRollBox);
    await tester.tap(checklistRollBox);
    await tester.pumpAndSettle();
    await tester.tap(find.text('افزودن مورد چک‌لیست'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('quick-capture-checklist-item-input')),
      'تماس با فروشنده',
    );
    await tester.tap(
      find.byKey(const ValueKey('quick-capture-checklist-item-save')),
    );
    await tester.pumpAndSettle();

    final submit = find.byKey(const ValueKey('quick-capture-submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(captured, isNotNull);
    expect(captured!.followUpEnabled, isFalse);
    expect(captured!.followUps, isEmpty);

    expect(captured!.checklistEnabled, isTrue);
    expect(captured!.checklist, ['[ ] تماس با فروشنده']);
    expect(captured!.followUps, isEmpty);
  });

  testWidgets('Quick Entry exposes reminder controls without legacy follow-up scheduling',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: QuickCaptureDialog(idFactory: () => 'quick-no-follow-up'),
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('quick-capture-follow-up-enabled')), findsNothing);
    expect(find.byKey(const ValueKey('quick-capture-follow-up-rollbox')), findsNothing);
    expect(find.text('دارای پیگیری'), findsNothing);
  });


  testWidgets('Quick Capture assigns the selected canonical Center to the Task draft',
      (tester) async {
    Task? captured;
    const centerId = 'quick-capture-center';
    final center = domain.Center(
      id: centerId,
      name: 'مرکز آزمون',
      createdAt: DateTime.utc(2026, 11, 30),
      updatedAt: DateTime.utc(2026, 11, 30),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Builder(
              builder: (context) => FilledButton(
                onPressed: () async {
                  captured = await showModalBottomSheet<Task>(
                    context: context,
                    builder: (_) => QuickCaptureDialog(
                      idFactory: () => 'quick-center-task',
                      centers: <domain.Center>[center],
                    ),
                  );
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
    final centerPicker = find.byKey(
      const ValueKey('quick-capture-center-rollbox'),
    );
    expect(centerPicker, findsOneWidget);
    await tester.ensureVisible(centerPicker);
    await tester.tap(centerPicker);
    await tester.pumpAndSettle();
    await tester.tap(find.text('مرکز آزمون'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('quick-capture-input')),
      'کار با مرکز مشخص',
    );
    final submit = find.byKey(const ValueKey('quick-capture-submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(captured, isNotNull);
    expect(captured!.id, 'quick-center-task');
    expect(captured!.centerId, centerId);
  });

  testWidgets('Quick Capture assigns the selected canonical Center to the Task',
      (tester) async {
    final captured = <Task>[];
    final timestamp = DateTime(2026, 11, 30, 9);
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: QuickCaptureDialog(
              idFactory: () => 'quick-center-task',
              now: () => timestamp,
              centers: <domain.Center>[
                domain.Center(
                  id: 'quick-center-a',
                  name: 'مرکز فروش',
                  createdAt: timestamp,
                  updatedAt: timestamp,
                ),
              ],
              onCaptured: (task) async => captured.add(task),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('quick-capture-center-rollbox')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مرکز فروش').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('quick-capture-input')),
      'تماس با مشتری مرکز فروش',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('quick-capture-submit')),
    );
    await tester.tap(find.byKey(const ValueKey('quick-capture-submit')));
    await tester.pumpAndSettle();

    expect(captured, hasLength(1));
    expect(captured.single.id, 'quick-center-task');
    expect(captured.single.title, 'تماس با مشتری مرکز فروش');
    expect(captured.single.centerId, 'quick-center-a');
  });

  testWidgets('changing Center clears and reports an incompatible Quick Capture Project', (tester) async {
    final captured = <Task>[];
    final reportedProjectIds = <String?>[];
    final timestamp = DateTime(2026, 11, 30, 9);
    final oldCenter = domain.Center(
      id: 'quick-center-old',
      name: 'مرکز قدیمی',
      createdAt: timestamp,
      updatedAt: timestamp,
    );
    final newCenter = domain.Center(
      id: 'quick-center-new',
      name: 'مرکز جدید',
      createdAt: timestamp,
      updatedAt: timestamp,
    );
    final oldProject = ProjectPlan(
      id: 'quick-project-old',
      title: 'پروژه قدیمی',
      centerIds: const ['quick-center-old'],
    );
    final newProject = ProjectPlan(
      id: 'quick-project-new',
      title: 'پروژه جدید',
      centerIds: const ['quick-center-new'],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: QuickCaptureDialog(
              idFactory: () => 'quick-hierarchy-task',
              now: () => timestamp,
              centers: [oldCenter, newCenter],
              projects: [oldProject, newProject],
              initialCenterId: 'quick-center-old',
              initialProjectId: 'quick-project-old',
              onProjectChanged: reportedProjectIds.add,
              onCaptured: (task) async => captured.add(task),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('quick-capture-center-rollbox')));
    await tester.pumpAndSettle();
    expect(find.text('مرکز جدید'), findsOneWidget);
    await tester.tap(find.text('مرکز جدید').last);
    await tester.pumpAndSettle();
    expect(reportedProjectIds, contains(null));

    await tester.tap(find.byKey(const ValueKey('quick-capture-project-rollbox')));
    await tester.pumpAndSettle();
    expect(find.text('پروژه قدیمی'), findsNothing);
    expect(find.text('پروژه جدید'), findsOneWidget);
    await tester.tap(find.text('پروژه جدید'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('quick-capture-input')),
      'کار با مرکز و پروژه جدید',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('quick-capture-submit')));
    await tester.tap(find.byKey(const ValueKey('quick-capture-submit')));
    await tester.pumpAndSettle();

    expect(captured, hasLength(1));
    expect(captured.single.centerId, 'quick-center-new');
    expect(reportedProjectIds.last, 'quick-project-new');
  });

}
