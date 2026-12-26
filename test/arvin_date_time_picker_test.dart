import 'package:arvin/services/iran_clock.dart';
import 'package:arvin/services/persian_date_formatter.dart';
import 'package:arvin/widgets/arvin_date_time_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> selectTodayInCalendar(WidgetTester tester) async {
  final today = DateUtils.dateOnly(IranClock.now());
  final jalali = const PersianDateFormatter().toJalali(today);
  await tester.tap(find.byKey(ValueKey('persian-date-day-${jalali.day}')));
  await tester.pumpAndSettle();
}

void main() {
  Future<void> openPicker(
    WidgetTester tester,
    ValueChanged<ArvinDateTimeSelection?> onSelected, {
    bool initialHasTime = true,
    bool openCustom = true,
    DateTime? now,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              key: const ValueKey('open-date-time-picker'),
              onPressed: () async {
                final result = await showArvinDateTimePicker(
                  context: context,
                  initialDate: DateUtils.dateOnly(IranClock.now()),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                  initialTime: const TimeOfDay(hour: 9, minute: 30),
                  initialHasTime: initialHasTime,
                  helpText: 'موعد کار',
                  now: now,
                );
                onSelected(result);
              },
              child: const Text('باز کردن'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open-date-time-picker')));
    await tester.pumpAndSettle();
    if (openCustom) {
      await tester.tap(
        find.byKey(const ValueKey('arvin-date-time-preset-custom')),
      );
      await tester.pumpAndSettle();
    }
  }

  testWidgets('floating quick menu shows exact presets and matching weekdays',
      (tester) async {
    final now = DateTime(2026, 8, 27, 12, 30);
    final today = DateUtils.dateOnly(now);
    final tomorrow = today.add(const Duration(days: 1));
    final daysUntilSaturday =
        (DateTime.saturday - today.weekday + DateTime.daysPerWeek) %
            DateTime.daysPerWeek;
    final nextWeek = today.add(
      Duration(days: daysUntilSaturday == 0 ? 7 : daysUntilSaturday),
    );
    const formatter = PersianDateFormatter();
    ArvinDateTimeSelection? result;

    await openPicker(
      tester,
      (value) => result = value,
      openCustom: false,
      now: now,
    );

    for (final key in const [
      'arvin-date-time-preset-today-later',
      'arvin-date-time-preset-tomorrow',
      'arvin-date-time-preset-next-week',
      'arvin-date-time-preset-custom',
    ]) {
      expect(find.byKey(ValueKey(key)), findsOneWidget, reason: key);
    }
    expect(
      tester.widget<Text>(
        find.byKey(const ValueKey('arvin-date-time-preset-date-today-later')),
      ).data,
      'امروز بعداً (۱۷:۰۰) • ${formatter.formatDateLabel(today)}',
    );
    expect(
      tester.widget<Text>(
        find.byKey(const ValueKey('arvin-date-time-preset-date-tomorrow')),
      ).data,
      'فردا (۰۹:۰۰) • ${formatter.formatDateLabel(tomorrow)}',
    );
    expect(
      tester.widget<Text>(
        find.byKey(const ValueKey('arvin-date-time-preset-date-next-week')),
      ).data,
      'هفته آینده (۰۹:۰۰) • ${formatter.formatDateLabel(nextWeek)}',
    );

    await tester.tap(
      find.byKey(const ValueKey('arvin-date-time-preset-tomorrow')),
    );
    await tester.pumpAndSettle();
    expect(result!.date, tomorrow);
    expect(result!.time, const TimeOfDay(hour: 9, minute: 0));

    result = null;
    await tester.tap(find.byKey(const ValueKey('open-date-time-picker')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('arvin-date-time-preset-today-later')),
    );
    await tester.pumpAndSettle();
    expect(result!.date, today);
    expect(result!.time, const TimeOfDay(hour: 17, minute: 0));

    result = null;
    await tester.tap(find.byKey(const ValueKey('open-date-time-picker')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('arvin-date-time-preset-next-week')),
    );
    await tester.pumpAndSettle();
    expect(result!.date, nextWeek);
    expect(result!.time, const TimeOfDay(hour: 9, minute: 0));
  });

  testWidgets('date-time flow can explicitly save a date without a time',
      (tester) async {
    ArvinDateTimeSelection? result;
    final expectedDate = DateUtils.dateOnly(IranClock.now());
    await openPicker(tester, (value) => result = value);

    await selectTodayInCalendar(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('universal-time-without-time')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('universal-time-without-time')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('universal-time-no-time-value')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('universal-time-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.date, expectedDate);
    expect(result!.hasTime, isFalse);
    expect(result!.time, isNull);
  });

  testWidgets('direct confirmation preserves a date-only selection',
      (tester) async {
    ArvinDateTimeSelection? result;
    final expectedLabel = const PersianDateFormatter().formatDateLabel(
      DateUtils.dateOnly(IranClock.now()),
    );
    await openPicker(
      tester,
      (value) => result = value,
      initialHasTime: false,
    );

    await selectTodayInCalendar(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('universal-time-save')), findsOneWidget);
    expect(find.byKey(const ValueKey('universal-time-no-time-value')), findsOneWidget);
    expect(find.textContaining(expectedLabel), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('universal-time-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.hasTime, isFalse);
    expect(result!.time, isNull);
  });

  testWidgets('date-time flow saves an exact Persian-digit clock value',
      (tester) async {
    ArvinDateTimeSelection? result;
    await openPicker(tester, (value) => result = value);

    await selectTodayInCalendar(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('universal-time-manual-toggle')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('universal-time-manual-input')),
      '۰۹:۳۷',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('universal-time-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.hasTime, isTrue);
    expect(result!.time, const TimeOfDay(hour: 9, minute: 37));
  });

  testWidgets('cancelling the clock cancels the entire date-time edit',
      (tester) async {
    ArvinDateTimeSelection? result = ArvinDateTimeSelection(
      date: DateTime(2026, 8, 27),
      time: TimeOfDay(hour: 16, minute: 30),
    );
    await openPicker(tester, (value) => result = value);

    await selectTodayInCalendar(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('universal-time-cancel')));
    await tester.pumpAndSettle();

    expect(result, isNull);
  });
}
