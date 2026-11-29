import 'package:flutter/services.dart';

/// Controls the single Android alarm player used by the active reminder window.
/// Reminder scheduling and persisted Task/Reminder data remain in their
/// existing canonical services.
abstract final class ReminderAlarmAudio {
  static const MethodChannel _channel =
      MethodChannel('arvin/reminder_alarm_audio');

  static Future<void> start() async {
    final started = await _channel.invokeMethod<bool>('start');
    if (started != true) {
      throw PlatformException(
        code: 'alarm_audio_start_failed',
        message: 'Android did not start reminder alarm audio.',
      );
    }
  }

  static Future<void> stop() async {
    await _channel.invokeMethod<void>('stop');
  }
}
