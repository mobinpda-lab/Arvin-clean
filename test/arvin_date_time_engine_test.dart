import 'package:arvin/services/arvin_date_time_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('today later adds twelve hours when still on the same day', () {
    expect(ArvinDateTimeEngine.todayLater(DateTime(2026, 12, 26, 4, 15)), DateTime(2026, 12, 26, 16, 15));
  });
  test('today later falls back to tomorrow 07:00 after crossing midnight', () {
    expect(ArvinDateTimeEngine.todayLater(DateTime(2026, 12, 26, 20, 30)), DateTime(2026, 12, 27, 7));
  });
  test('one hour and one day are elapsed-time offsets', () {
    final now = DateTime(2026, 12, 26, 14, 35);
    expect(ArvinDateTimeEngine.oneHourAfter(now), DateTime(2026, 12, 26, 15, 35));
    expect(ArvinDateTimeEngine.oneDayAfter(now), DateTime(2026, 12, 27, 14, 35));
  });
  test('tomorrow preserves local wall-clock time', () {
    expect(ArvinDateTimeEngine.tomorrow(DateTime(2026, 12, 26, 14, 35)), DateTime(2026, 12, 27, 14, 35));
  });
  test('week start day itself selects seven days later and preserves time', () {
    expect(ArvinDateTimeEngine.nextWeek(DateTime(2026, 12, 26, 17, 26)), DateTime(2027, 1, 2, 17, 26));
  });
  test('next week follows the configured weekday', () {
    expect(ArvinDateTimeEngine.nextWeek(DateTime(2026, 12, 28, 17, 26), weekStartsOn: DateTime.saturday), DateTime(2027, 1, 2, 17, 26));
  });
  test('reminder offsets are calculated from the subject date-time', () {
    final subject = DateTime(2026, 12, 27, 7);
    expect(ArvinDateTimeEngine.reminderBefore(subject, const Duration(minutes: 15)), DateTime(2026, 12, 27, 6, 45));
    expect(ArvinDateTimeEngine.reminderBefore(subject, const Duration(hours: 1)), DateTime(2026, 12, 27, 6));
    expect(ArvinDateTimeEngine.reminderBefore(subject, const Duration(days: 1)), DateTime(2026, 12, 26, 7));
  });
}
