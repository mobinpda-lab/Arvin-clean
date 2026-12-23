import 'package:arvin/services/persian_date_formatter.dart';
import 'package:arvin/services/iran_clock.dart';
import 'package:arvin/widgets/persian_date_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const formatter = PersianDateFormatter();

  test('all quick-date shortcuts resolve from an explicit reference date', () {
    final cases = <(PersianQuickDateShortcut, DateTime, DateTime)>[
      (
        PersianQuickDateShortcut.yesterday,
        DateTime(2026, 12, 23, 18, 45),
        DateTime(2026, 12, 22),
      ),
      (
        PersianQuickDateShortcut.today,
        DateTime(2026, 12, 23, 18, 45),
        DateTime(2026, 12, 23),
      ),
      (
        PersianQuickDateShortcut.tomorrow,
        DateTime(2026, 12, 23, 18, 45),
        DateTime(2026, 12, 24),
      ),
      (
        PersianQuickDateShortcut.dayAfterTomorrow,
        DateTime(2026, 12, 23, 18, 45),
        DateTime(2026, 12, 25),
      ),
      (
        PersianQuickDateShortcut.weekend,
        DateTime(2026, 12, 23),
        DateTime(2026, 12, 25),
      ),
      (
        PersianQuickDateShortcut.weekend,
        DateTime(2026, 12, 25),
        DateTime(2026, 12, 25),
      ),
      (
        PersianQuickDateShortcut.weekend,
        DateTime(2026, 12, 26),
        DateTime(2027, 1, 1),
      ),
      (
        PersianQuickDateShortcut.nextWeek,
        DateTime(2026, 12, 23),
        DateTime(2026, 12, 26),
      ),
      (
        PersianQuickDateShortcut.nextWeek,
        DateTime(2026, 12, 25),
        DateTime(2026, 12, 26),
      ),
      (
        PersianQuickDateShortcut.nextWeek,
        DateTime(2026, 12, 26),
        DateTime(2027, 1, 2),
      ),
    ];

    for (final (shortcut, reference, expected) in cases) {
      expect(
        resolvePersianQuickDate(shortcut, reference),
        expected,
        reason: '$shortcut from $reference',
      );
    }
  });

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

  test('long date-time formatter follows the approved Persian contract', () {
    // 2026-12-21 is Monday, 30 Azar 1405.
    final value = DateTime(2026, 12, 21, 15, 23);
    expect(
      formatter.formatDateTime(value),
      'دوشنبه ۳۰ آذر ۱۴۰۵ _ ۱۵:۲۳',
    );
    expect(
      formatter.formatDateTime(value, includeTime: false),
      'دوشنبه ۳۰ آذر ۱۴۰۵',
    );
  });

  test('long date formatter does not invent a midnight time', () {
    final value = DateTime(2026, 12, 23);
    expect(formatter.formatDateOnly(value), 'چهارشنبه ۲ دی ۱۴۰۵');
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
    expect(find.text('شهریور ۱۴۰۵'), findsOneWidget);
    expect(find.byKey(const ValueKey('persian-date-month-year')), findsOneWidget);
    final monthYearDropdown = tester.widget<DropdownButton<int>>(
      find.byKey(const ValueKey('persian-date-month-year')),
    );
    expect(monthYearDropdown.value, 140506);
    expect(find.text('۵ شهریور ۱۴۰۵'), findsOneWidget);
    expect(find.textContaining('Aug'), findsNothing);
    expect(find.textContaining('Thu'), findsNothing);
    expect(find.text('August'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('persian-date-day-6')));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();

    expect(selected, DateTime(2026, 8, 28));
  });

  testWidgets('next week shortcut selects the next Persian-week Saturday',
      (tester) async {
    final today = DateUtils.dateOnly(IranClock.now());
    final daysUntilSaturday = (DateTime.saturday - today.weekday + 7) % 7;
    final expected = today.add(
      Duration(days: daysUntilSaturday == 0 ? 7 : daysUntilSaturday),
    );
    final expectedJalali = formatter.toJalali(expected);
    final expectedLabel = '${formatter.toPersianDigits('${expectedJalali.day}')} '
        '${formatter.monthName(expectedJalali.month)} '
        '${formatter.toPersianDigits('${expectedJalali.year}')}';
    PersianDateSelectionResult? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showPersianDateSelection(
                  context: context,
                  initialDate: today,
                  firstDate: DateTime(2000),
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
    await tester.tap(find.text('هفته آینده'));
    await tester.pump();
    expect(find.text(expectedLabel), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();
    expect(result?.kind, PersianDateSelectionKind.confirmed);
    expect(result?.date, expected);
  });

  testWidgets('typed date picker distinguishes clear from cancel',
      (tester) async {
    PersianDateSelectionResult? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showPersianDateSelection(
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
    await tester.ensureVisible(
      find.byKey(const ValueKey('persian-date-clear')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('persian-date-clear')));
    await tester.pumpAndSettle();
    expect(result?.kind, PersianDateSelectionKind.cleared);
    expect(result?.date, isNull);

    await tester.tap(find.text('باز کردن'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'لغو'));
    await tester.pumpAndSettle();
    expect(result?.kind, PersianDateSelectionKind.cancelled);
    expect(result?.date, isNull);
  });

  testWidgets('legacy date picker does not expose a clear action it cannot report',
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
    expect(find.byKey(const ValueKey('persian-date-clear')), findsNothing);
    await tester.tap(find.widgetWithText(TextButton, 'لغو'));
    await tester.pumpAndSettle();
    expect(selected, isNull);
  });

}
