import '../services/iran_clock.dart';

/// Storage codec for Arvin's explicit date + optional clock-time contract.
///
/// Date-only values are persisted as YYYY-MM-DD with a null time. Timed
/// values persist the same date plus HH:mm. Legacy ISO timestamps remain
/// readable during the migration window. Calendar dates and scheduled clock
/// values are interpreted as Iran wall time, never as the device timezone.
class TaskDateTimeCodec {
  const TaskDateTimeCodec._();

  static String dateOnly(DateTime value, {bool preserveDate = false}) {
    final date = preserveDate
        ? DateTime(value.year, value.month, value.day)
        : IranClock.wallClockFromStored(value);
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  static String clockTime(DateTime value) {
    final wall = IranClock.wallClockFromStored(value);
    return '${wall.hour.toString().padLeft(2, '0')}:'
        '${wall.minute.toString().padLeft(2, '0')}';
  }

  /// Reads the new date + optional-time contract and legacy ISO timestamps.
  static DateTime? decode(
    Object? rawDate,
    Object? rawTime, {
    required bool hasSeparateTime,
    bool legacyAllDay = false,
  }) {
    if (rawDate == null) return null;
    if (rawDate is! String) {
      throw const FormatException('Stored date must be a string');
    }

    final dateParts = rawDate.split('-');
    final isCanonicalDateOnly = dateParts.length == 3 &&
        dateParts[0].length == 4 &&
        dateParts[1].length == 2 &&
        dateParts[2].length == 2 &&
        dateParts.every((part) => int.tryParse(part) != null);

    final parsedDate = isCanonicalDateOnly
        ? DateTime(
            int.parse(dateParts[0]),
            int.parse(dateParts[1]),
            int.parse(dateParts[2]),
          )
        : DateTime.tryParse(rawDate);
    if (parsedDate == null ||
        (isCanonicalDateOnly &&
            (parsedDate.year != int.parse(dateParts[0]) ||
                parsedDate.month != int.parse(dateParts[1]) ||
                parsedDate.day != int.parse(dateParts[2])))) {
      throw const FormatException('Stored date is invalid');
    }

    // All-day dates are calendar values, not instants: preserve their date.
    if (legacyAllDay) {
      return DateTime(parsedDate.year, parsedDate.month, parsedDate.day);
    }

    // A canonical YYYY-MM-DD value is already Iran wall time. Legacy ISO
    // timestamps are normalized from their instant to Iran wall-clock fields.
    final wallDate = isCanonicalDateOnly
        ? DateTime(parsedDate.year, parsedDate.month, parsedDate.day)
        : IranClock.wallClockFromStored(parsedDate);

    if (!hasSeparateTime) return wallDate;
    if (rawTime == null) {
      return DateTime(wallDate.year, wallDate.month, wallDate.day);
    }
    if (rawTime is! String) {
      throw const FormatException('Stored clock time is invalid');
    }
    final timeParts = rawTime.split(':');
    if (timeParts.length != 2 ||
        timeParts[0].length != 2 ||
        timeParts[1].length != 2) {
      throw const FormatException('Stored clock time is invalid');
    }
    final hour = int.tryParse(timeParts[0]);
    final minute = int.tryParse(timeParts[1]);
    if (hour == null || minute == null || hour < 0 || hour > 23 ||
        minute < 0 || minute > 59) {
      throw const FormatException('Stored clock time is invalid');
    }
    return DateTime(
      wallDate.year,
      wallDate.month,
      wallDate.day,
      hour,
      minute,
    );
  }
}
