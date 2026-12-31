import 'package:arvin/services/arvin_date_time_engine.dart';
import 'package:arvin/services/iran_clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ArvinDateTimeEngine', () {
    test('wallClockNow uses the canonical Iran clock', () {
      final actual = ArvinDateTimeEngine.wallClockNow();
      final expected = IranClock.wallClockNow();
      expect(actual.isUtc, isFalse);
      expect(
        DateTime(actual.year, actual.month, actual.day, actual.hour, actual.minute),
        DateTime(expected.year, expected.month, expected.day, expected.hour, expected.minute),
      );
    });
    test('today later uses +12h unless it crosses the local date', () {
      final sameDay = ArvinDateTimeEngine.todayLater(
        DateTime(2026, 8, 27, 8, 15),
      );
      expect(sameDay, DateTime(2026, 8, 27, 20, 15));

      final crossed = ArvinDateTimeEngine.todayLater(
        DateTime(2026, 8, 27, 18, 15),
      );
      expect(crossed, DateTime(2026, 8, 28, 7));
    });

    test('one hour and one day are exact elapsed offsets', () {
      final now = DateTime(2026, 8, 27, 12, 30, 45);
      expect(
        ArvinDateTimeEngine.oneHourAfter(now).difference(now),
        const Duration(hours: 1),
      );
      expect(
        ArvinDateTimeEngine.oneDayAfter(now).difference(now),
        const Duration(hours: 24),
      );
    });

    test('tomorrow preserves local wall-clock fields', () {
      final now = DateTime(2026, 8, 27, 14, 35, 42, 123, 456);
      expect(
        ArvinDateTimeEngine.tomorrow(now),
        DateTime(2026, 8, 28, 14, 35, 42, 123, 456),
      );
    });

    test('next week uses the configured start and preserves time', () {
      final thursday = DateTime(2026, 8, 27, 17, 26);
      expect(
        ArvinDateTimeEngine.nextWeek(thursday),
        DateTime(2026, 8, 29, 17, 26),
      );

      final saturday = DateTime(2026, 8, 29, 17, 26);
      expect(
        ArvinDateTimeEngine.nextWeek(saturday),
        DateTime(2026, 9, 5, 17, 26),
      );

      expect(
        ArvinDateTimeEngine.nextWeek(
          thursday,
          weekStartsOn: DateTime.monday,
        ),
        DateTime(2026, 8, 31, 17, 26),
      );
    });

    test('weekend resolves to Friday for a Saturday-start week', () {
      expect(
        ArvinDateTimeEngine.endOfWeek(DateTime(2026, 8, 27)),
        DateTime(2026, 8, 28),
      );
      expect(
        ArvinDateTimeEngine.endOfWeek(DateTime(2026, 8, 28)),
        DateTime(2026, 8, 28),
      );
    });

    test('reminder offsets are calculated from the timed subject value', () {
      final due = DateTime(2026, 8, 27, 17, 0);
      expect(
        ArvinDateTimeEngine.reminderBefore(
          due,
          const Duration(minutes: 15),
        ),
        DateTime(2026, 8, 27, 16, 45),
      );
      expect(
        ArvinDateTimeEngine.reminderBefore(
          due,
          const Duration(hours: 1),
        ),
        DateTime(2026, 8, 27, 16, 0),
      );
      expect(
        ArvinDateTimeEngine.reminderBefore(
          due,
          const Duration(days: 1),
        ),
        DateTime(2026, 8, 26, 17, 0),
      );
    });

    test('date-time formatting delegates to the canonical Jalali formatter', () {
      final value = DateTime(2026, 8, 27, 17, 26);
      expect(
        ArvinDateTimeEngine.formatDateTime(value),
        contains(' _ ۱۷:۲۶'),
      );
    });

    test('rejects an invalid configured week start', () {
      expect(
        () => ArvinDateTimeEngine.nextWeek(
          DateTime(2026, 8, 27),
          weekStartsOn: 0,
        ),
        throwsRangeError,
      );
    });
  });
}
