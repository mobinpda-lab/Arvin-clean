import 'package:arvin/services/persian_date_formatter.dart';
import 'package:arvin/widgets/persian_date_picker.dart';
import 'package:flutter/material.dart';
import 'package:arvin/services/iran_clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const formatter = PersianDateFormatter();

  test('Gregorian and Jalali conversion round-trip known Iran date', () {
    final jalali = formatter.toJalali(DateTime(2026, 8, 27));

    expect(jalali.year, 1405);
    expect(jalali.month, 6);
    expect(jalali.day, 5);
    expect(
      formatter.format(DateTime(2026, 8, 27), usePersianDate: true),
      '۱۴۰۵/۰۶/۰۵',
    );

    final gregorian = formatter.fromJalali(jalali);
    expect(gregorian, DateTime(2026, 8, 27));
  });

  testWidgets('quick today shortcut selects the current Iran calendar date',
      (tester) async {
    DateTime? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                selected = await showPersianDatePicker(
                  context: context,
                  initialDate: DateTime(2026, 8, 27),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
              },
              child: const Text('باز کردن'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('باز کردن'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('persian-date-quick-today')));
    await tester.pumpAndSettle();

    final expected = DateUtils.dateOnly(IranClock.now());
    final confirm = find.widgetWithText(FilledButton, 'تأیید');
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(selected, expected);
  });

  testWidgets('all six Jalali quick-date shortcuts select their expected dates',
      (tester) async {
    DateTime? selected;
    final today = DateUtils.dateOnly(IranClock.now());
    final toFriday = (DateTime.friday - today.weekday + 7) % 7;
    final toNextSaturday =
        (DateTime.saturday - today.weekday + 7) % 7 + 7;
    final cases = <String, DateTime>{
      'persian-date-quick-yesterday': today.subtract(const Duration(days: 1)),
      'persian-date-quick-today': today,
      'persian-date-quick-tomorrow': today.add(const Duration(days: 1)),
      'persian-date-quick-day-after': today.add(const Duration(days: 2)),
      'persian-date-quick-weekend': today.add(Duration(days: toFriday)),
      'persian-date-quick-next-week': today.add(Duration(days: toNextSaturday)),
    };

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                selected = await showPersianDatePicker(
                  context: context,
                  initialDate: today,
                  firstDate: ArvinPersianDateLimits.firstDate,
                  lastDate: ArvinPersianDateLimits.lastDate,
                );
              },
              child: const Text('باز کردن'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('باز کردن'));
    await tester.pumpAndSettle();

    for (final entry in cases.entries) {
      final shortcut = find.byKey(ValueKey(entry.key));
      await tester.ensureVisible(shortcut);
      await tester.tap(shortcut);
      await tester.pumpAndSettle();
      final expected = formatter.formatDateLabel(entry.value);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('persian-date-selected-label')),
          matching: find.text(expected),
        ),
        findsOneWidget,
        reason: entry.key,
      );
    }

    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();
    expect(selected, cases['persian-date-quick-next-week']);
  });

  testWidgets('month and year are selected together in one panel',
      (tester) async {
    DateTime? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                selected = await showPersianDatePicker(
                  context: context,
                  initialDate: DateTime(2026, 8, 27),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
              },
              child: const Text('باز کردن'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('باز کردن'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('persian-date-month-year-trigger')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('persian-date-month-year-panel')), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNWidgets(12));
    await tester.tap(find.byKey(const ValueKey('persian-date-year-next')));
    await tester.pump();
    expect(find.text('۱۴۰۶'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('persian-date-panel-month-7')));
    await tester.tap(find.byKey(const ValueKey('persian-date-panel-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('مهر'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('persian-date-day-10')));
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();
    expect(selected, formatter.fromJalali(JalaliDate(1406, 7, 10)));
  });

  testWidgets('clear action is below the calendar and invokes its clear callback', (tester) async {
    var cleared = false;
    DateTime? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                selected = await showPersianDatePicker(
                  context: context,
                  initialDate: DateTime(2026, 8, 27),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                  onClear: () => cleared = true,
                );
              },
              child: const Text('باز کردن'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('باز کردن'));
    await tester.pumpAndSettle();
    final grid = find.byType(Table);
    final clear = find.byKey(const ValueKey('persian-date-clear'));
    expect(grid, findsOneWidget);
    expect(clear, findsOneWidget);
    expect(tester.getTopLeft(clear).dy, greaterThan(tester.getBottomLeft(grid).dy));
    await tester.ensureVisible(clear);
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(cleared, isTrue);
    expect(selected, isNull);
  });

  testWidgets('picker is Persian Jalali and returns selected Gregorian value',
      (tester) async {
    DateTime? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  selected = await showPersianDatePicker(
                    context: context,
                    initialDate: DateTime(2026, 8, 27),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                    helpText: 'انتخاب تاریخ پیگیری',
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

    expect(find.byKey(const ValueKey('persian-date-picker')), findsOneWidget);
    expect(find.text('انتخاب تاریخ پیگیری'), findsOneWidget);
    expect(find.text('شهریور'), findsOneWidget);
    expect(find.text('۱۴۰۵'), findsOneWidget);
    expect(find.text('پنجشنبه ۵ شهریور ۱۴۰۵'), findsOneWidget);
    expect(find.textContaining('Aug'), findsNothing);
    expect(find.textContaining('Thu'), findsNothing);
    expect(find.text('August'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('persian-date-day-6')));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();

    expect(selected, DateTime(2026, 8, 28));
  });
}
