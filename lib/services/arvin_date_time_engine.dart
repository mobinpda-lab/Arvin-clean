import 'package:arvin/services/persian_date_formatter.dart';

/// Canonical calculations for Arvin's relative date/time interactions.
///
/// This class deliberately does not own persistence, alarm scheduling or
/// timezone conversion for stored instants. Relative shortcuts are calculated
/// from the device's local clock; persisted domain values continue through
/// their existing canonical repositories and schedulers.
abstract final class ArvinDateTimeEngine {
  static DateTime deviceNow() => DateTime.now();

  /// Adds twelve elapsed hours. If the result lands on another local date,
  /// use tomorrow at 07:00 as the product's "later today" fallback.
  static DateTime todayLater(DateTime now) {
    final result = now.add(const Duration(hours: 12));
    if (_sameDate(result, now)) return result;
    return DateTime(now.year, now.month, now.day + 1, 7);
  }

  /// Exactly one elapsed hour after [now].
  static DateTime oneHourAfter(DateTime now) =>
      now.add(const Duration(hours: 1));

  /// Exactly 24 elapsed hours after [now].
  static DateTime oneDayAfter(DateTime now) =>
      now.add(const Duration(hours: 24));

  /// The next local calendar day, preserving the wall-clock fields.
  static DateTime tomorrow(DateTime now) => _sameWallClockOnDate(
        now,
        DateTime(now.year, now.month, now.day + 1),
      );

  /// The next configured week-start date, preserving local wall-clock time.
  /// If [now] is already on the configured start day, choose seven days later.
  static DateTime nextWeek(
    DateTime now, {
    int weekStartsOn = DateTime.saturday,
  }) {
    if (weekStartsOn < DateTime.monday ||
        weekStartsOn > DateTime.sunday) {
      throw RangeError.range(
        weekStartsOn,
        DateTime.monday,
        DateTime.sunday,
        'weekStartsOn',
      );
    }
    final delta =
        (weekStartsOn - now.weekday + DateTime.daysPerWeek) %
            DateTime.daysPerWeek;
    final days = delta == 0 ? DateTime.daysPerWeek : delta;
    final targetDate = DateTime(now.year, now.month, now.day + days);
    return _sameWallClockOnDate(now, targetDate);
  }

  /// Returns a date-only value [days] calendar days from [source].
  /// Reconstructing the local date avoids fixed-duration DST day shifts.
  static DateTime calendarDayOffset(DateTime source, int days) =>
      DateTime(source.year, source.month, source.day + days);

  /// Final day of the current configured week (Friday for Saturday-start).
  static DateTime endOfWeek(
    DateTime now, {
    int weekStartsOn = DateTime.saturday,
  }) {
    if (weekStartsOn < DateTime.monday ||
        weekStartsOn > DateTime.sunday) {
      throw RangeError.range(
        weekStartsOn,
        DateTime.monday,
        DateTime.sunday,
        'weekStartsOn',
      );
    }
    final endWeekday =
        ((weekStartsOn - 1 + DateTime.daysPerWeek - 1) %
            DateTime.daysPerWeek) + 1;
    final delta =
        (endWeekday - now.weekday + DateTime.daysPerWeek) %
            DateTime.daysPerWeek;
    return calendarDayOffset(now, delta);
  }

  /// Applies a reminder offset to the Task's actual timed subject value.
  /// Callers must not invoke this for a missing or date-only subject.
  static DateTime reminderBefore(DateTime subjectDateTime, Duration offset) =>
      subjectDateTime.subtract(offset);

  static String formatDateTime(DateTime value) =>
      const PersianDateFormatter().formatDateTime(value);

  static String formatDateLabel(DateTime value) =>
      const PersianDateFormatter().formatDateLabel(value);

  static bool _sameDate(DateTime left, DateTime right) =>
      left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;

  static DateTime _sameWallClockOnDate(DateTime source, DateTime date) =>
      DateTime(
        date.year,
        date.month,
        date.day,
        source.hour,
        source.minute,
        source.second,
        source.millisecond,
        source.microsecond,
      );
}
