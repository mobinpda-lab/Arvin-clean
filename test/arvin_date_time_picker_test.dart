import 'package:arvin/services/iran_clock.dart';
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

String _presetTitle(String key) => switch (key) {
      'today-later' => 'امروز بعداً',
      'one-hour-after' => 'یک ساعت بعد',
      'one-day-after' => 'یک روز بعد',
      'tomorrow' => 'فردا',
      'next-week' => 'هفته بعد',
      _ => key,
    };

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

  Future<void> openTypedPicker(
    WidgetTester tester,
    ValueChanged<ArvinDateTimePickerResult> onSelected, {
    bool allowClear = false,
    bool initialHasTime = true,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              key: const ValueKey('open-typed-date-time-picker'),
              onPressed: () async {
                final result = await showArvinDateTimePickerResult(
                  context: context,
                  initialDate: DateUtils.dateOnly(IranClock.now()),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                  initialTime: const TimeOfDay(hour: 9, minute: 30),
                  initialHasTime: initialHasTime,
                  allowClear: allowClear,
                  helpText: 'موعد کار',
                  now: DateTime(2026, 8, 27, 12, 30),
                );
                onSelected(result);
              },
              child: const Text('باز کردن نتیجه‌دار'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open-typed-date-time-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('arvin-date-time-preset-custom')));
    await tester.pumpAndSettle();
  }

  testWidgets('typed date-time result distinguishes selected, date-only, clear and cancel',
      (tester) async {
    ArvinDateTimePickerResult? result;

    await openTypedPicker(tester, (value) => result = value);
    await selectTodayInCalendar(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('universal-time-save')));
    await tester.pumpAndSettle();
    expect(result!.outcome, ArvinDateTimePickerOutcome.dateTime);
    expect(result!.selection!.hasTime, isTrue);

    result = null;
    await openTypedPicker(
      tester,
      (value) => result = value,
      initialHasTime: false,
    );
    await selectTodayInCalendar(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('universal-time-without-time')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('universal-time-save')));
    await tester.pumpAndSettle();
    expect(result!.outcome, ArvinDateTimePickerOutcome.dateOnly);
    expect(result!.selection!.hasTime, isFalse);

    result = null;
    await openTypedPicker(
      tester,
      (value) => result = value,
      allowClear: true,
    );
    await tester.tap(find.byKey(const ValueKey('persian-date-clear')));
    await tester.pumpAndSettle();
    expect(result!.outcome, ArvinDateTimePickerOutcome.cleared);
    expect(result!.selection, isNull);

    result = null;
    await openTypedPicker(tester, (value) => result = value);
    await tester.tap(find.text('لغو'));
    await tester.pumpAndSettle();
    expect(result!.outcome, ArvinDateTimePickerOutcome.cancelled);
    expect(result!.selection, isNull);
  });

  testWidgets('relative presets retain exact local date and clock values',
      (tester) async {
    final now = DateTime(2026, 8, 27, 12, 30);
    final expected = <String, DateTime>{
      'today-later': ArvinDateTimeEngine.todayLater(now),
      'one-hour-after': ArvinDateTimeEngine.oneHourAfter(now),
      'one-day-after': ArvinDateTimeEngine.oneDayAfter(now),
      'tomorrow': ArvinDateTimeEngine.tomorrow(now),
      'next-week': ArvinDateTimeEngine.nextWeek(now),
    };
    const formatter = PersianDateFormatter();
    ArvinDateTimeSelection? result;

    await openPicker(
      tester,
      (value) => result = value,
      openCustom: false,
      now: now,
    );

    for (final entry in expected.entries) {
      final key = 'arvin-date-time-preset-${entry.key}';
      expect(find.byKey(ValueKey(key)), findsOneWidget, reason: key);
      expect(
        find.text('${_presetTitle(entry.key)} • ${formatter.formatDateTime(entry.value)}'),
        findsOneWidget,
      );
    }
    expect(
      find.byKey(const ValueKey('arvin-date-time-preset-custom')),
      findsOneWidget,
    );

    for (final entry in expected.entries) {
      if (result != null) {
        await tester.tap(find.byKey(const ValueKey('open-date-time-picker')));
        await tester.pumpAndSettle();
      }
      await tester.tap(
        find.byKey(ValueKey('arvin-date-time-preset-${entry.key}')),
      );
      await tester.pumpAndSettle();
      expect(result, isNotNull);
      expect(result!.date, DateUtils.dateOnly(entry.value));
      expect(result!.time, TimeOfDay.fromDateTime(entry.value));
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
