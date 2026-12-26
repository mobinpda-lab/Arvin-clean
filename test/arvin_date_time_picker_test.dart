import 'package:arvin/services/arvin_date_time_engine.dart';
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
                  initialDate: DateUtils.dateOnly(now ?? DateTime.now()),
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

  testWidgets('floating quick menu uses dynamic presets and preserves every clock value', (tester) async {
    final now = DateTime(2026, 8, 27, 12, 30);
    final values = <String, (String, DateTime)>{
      'today-later': ('امروز بعداً', ArvinDateTimeEngine.todayLater(now)),
      'one-hour-after': ('یک ساعت بعد', ArvinDateTimeEngine.oneHourAfter(now)),
      'one-day-after': ('یک روز بعد', ArvinDateTimeEngine.oneDayAfter(now)),
      'tomorrow': ('فردا', ArvinDateTimeEngine.tomorrow(now)),
      'next-week': ('هفته بعد', ArvinDateTimeEngine.nextWeek(now)),
    };
    const formatter = PersianDateFormatter();
    ArvinDateTimeSelection? result;
    await openPicker(tester, (value) => result = value, openCustom: false, now: now);

    for (final entry in values.entries) {
      expect(find.byKey(ValueKey('arvin-date-time-preset-${entry.key}')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(ValueKey('arvin-date-time-preset-date-${entry.key}'))).data,
        '${entry.value.$1} • ${formatter.formatDateTime(entry.value.$2)}',
      );
    }
    expect(find.byKey(const ValueKey('arvin-date-time-preset-custom')), findsOneWidget);

    for (final key in values.keys) {
      result = null;
      await tester.tap(find.byKey(ValueKey('arvin-date-time-preset-$key')));
      await tester.pumpAndSettle();
      final expected = values[key]!.$2;
      expect(result, isNotNull);
      expect(result!.date, DateUtils.dateOnly(expected));
      expect(result!.time, TimeOfDay.fromDateTime(expected));
      if (key != values.keys.last) {
        await tester.tap(find.byKey(const ValueKey('open-date-time-picker')));
        await tester.pumpAndSettle();
      }
    }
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
