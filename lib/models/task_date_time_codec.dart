/// Storage codec for Arvin's explicit date + optional clock-time contract.
///
/// Date-only values are persisted as YYYY-MM-DD with a null time. Timed
/// values persist the same date plus HH:mm. Legacy ISO timestamps remain
/// readable during the migration window.
class TaskDateTimeCodec {
  const TaskDateTimeCodec._();

  static String dateOnly(DateTime value, {bool preserveDate = false}) {
    final date = preserveDate ? value : value.toLocal();
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  static String clockTime(DateTime value) {
    final local = value.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  /// Reads both the new date + optional-time contract and legacy ISO timestamps.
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
    final parsedDate = DateTime.tryParse(rawDate);
    if (parsedDate == null) {
      throw const FormatException('Stored date is invalid');
    }

    if (!hasSeparateTime) {
      return legacyAllDay
          ? DateTime(parsedDate.year, parsedDate.month, parsedDate.day)
          : parsedDate;
    }
    if (rawTime == null) {
      return DateTime(parsedDate.year, parsedDate.month, parsedDate.day);
    }
    if (rawTime is! String ||
        !RegExp(r'^([0-1][0-9]|2[0-3]):[0-5][0-9]$').hasMatch(rawTime)) {
      throw const FormatException('Stored clock time is invalid');
    }
    final localDate = parsedDate.toLocal();
    final hour = int.parse(rawTime.substring(0, 2));
    final minute = int.parse(rawTime.substring(3, 5));
    return DateTime(
      localDate.year,
      localDate.month,
      localDate.day,
      hour,
      minute,
    );
  }
}
