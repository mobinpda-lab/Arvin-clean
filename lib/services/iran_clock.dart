class IranClock {
  IranClock._();

  static const Duration utcOffset = Duration(hours: 3, minutes: 30);

  /// UTC instant shifted to Tehran wall-clock fields (a DateTime carrier).
  static DateTime now() => DateTime.now().toUtc().add(utcOffset);

  /// Returns a device-local DateTime whose fields represent Iran wall time.
  ///
  /// The value is intentionally a wall-clock representation, not an instant.
  /// Use [toDeviceLocalInstant] before passing it to APIs that schedule by
  /// absolute timestamp, such as Android AlarmManager.
  static DateTime wallClockFromUtc(DateTime instant) {
    final iran = instant.toUtc().add(utcOffset);
    return DateTime(
      iran.year,
      iran.month,
      iran.day,
      iran.hour,
      iran.minute,
      iran.second,
      iran.millisecond,
      iran.microsecond,
    );
  }

  static DateTime wallClockNow() => wallClockFromUtc(DateTime.now().toUtc());

  /// Normalizes persisted values to Iran wall-clock fields without consulting
  /// the device timezone. UTC values are treated as instants; local values
  /// are treated as already-normalized Iran wall-clock fields.
  static DateTime wallClockFromStored(DateTime value) {
    if (value.isUtc) return wallClockFromUtc(value);
    return DateTime(
      value.year,
      value.month,
      value.day,
      value.hour,
      value.minute,
      value.second,
      value.millisecond,
      value.microsecond,
    );
  }

  /// Converts Iran wall-clock fields into the corresponding device-local
  /// DateTime instant. This keeps notification delivery on Iran time even
  /// when Android's system timezone is not Asia/Tehran.
  static DateTime toDeviceLocalInstant(DateTime iranWallClock) {
    final utcInstant = DateTime.utc(
      iranWallClock.year,
      iranWallClock.month,
      iranWallClock.day,
      iranWallClock.hour,
      iranWallClock.minute,
      iranWallClock.second,
      iranWallClock.millisecond,
      iranWallClock.microsecond,
    ).subtract(utcOffset);
    return utcInstant.toLocal();
  }
}
