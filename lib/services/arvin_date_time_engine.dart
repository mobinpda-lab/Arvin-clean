abstract final class ArvinDateTimeEngine {
  static const int defaultWeekStart = DateTime.saturday;
  static DateTime deviceNow() => DateTime.now();

  static DateTime todayLater(DateTime now) {
    final candidate = now.add(const Duration(hours: 12));
    if (candidate.year != now.year || candidate.month != now.month || candidate.day != now.day) {
      return DateTime(now.year, now.month, now.day + 1, 7);
    }
    return candidate;
  }

  static DateTime oneHourAfter(DateTime now) => now.add(const Duration(hours: 1));
  static DateTime oneDayAfter(DateTime now) => now.add(const Duration(days: 1));

  static DateTime tomorrow(DateTime now) => DateTime(
    now.year, now.month, now.day + 1, now.hour, now.minute,
    now.second, now.millisecond, now.microsecond,
  );

  static DateTime nextWeek(DateTime now, {int weekStartsOn = defaultWeekStart}) {
    if (weekStartsOn < DateTime.monday || weekStartsOn > DateTime.sunday) {
      throw RangeError.range(weekStartsOn, DateTime.monday, DateTime.sunday, 'weekStartsOn');
    }
    var days = (weekStartsOn - now.weekday + DateTime.daysPerWeek) % DateTime.daysPerWeek;
    if (days == 0) days = DateTime.daysPerWeek;
    return DateTime(
      now.year, now.month, now.day + days, now.hour, now.minute,
      now.second, now.millisecond, now.microsecond,
    );
  }

  static DateTime reminderBefore(DateTime subjectDateTime, Duration lead) =>
      subjectDateTime.subtract(lead);
}
