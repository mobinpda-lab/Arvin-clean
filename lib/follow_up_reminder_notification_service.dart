import 'dart:convert';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'services/follow_up_reminder_projection.dart';

abstract interface class FollowUpReminderNotificationSink {
  Future<void> showDue(FollowUpReminderCandidate candidate);
}

class FollowUpReminderNotificationService
    implements FollowUpReminderNotificationSink {
  FollowUpReminderNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
  }) : _plugin = plugin ?? _sharedPlugin;

  static final FlutterLocalNotificationsPlugin _sharedPlugin =
      FlutterLocalNotificationsPlugin();
  static bool _sharedInitialized = false;

  static FlutterLocalNotificationsPlugin get sharedPlugin => _sharedPlugin;

  static Future<void> initializeForApp({
    required DidReceiveNotificationResponseCallback onResponse,
  }) async {
    if (_sharedInitialized) return;
    const settings = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _sharedPlugin.initialize(
      settings: const InitializationSettings(android: settings),
      onDidReceiveNotificationResponse: onResponse,
    );
    final android = _sharedPlugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(_channel);
    _sharedInitialized = true;
  }

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const AndroidNotificationChannel _channel =
      AndroidNotificationChannel(
    'arvin_followup_reminder',
    'یادآور پیگیری‌های آروین',
    description: 'یادآور مستقل هر پیگیری آروین',
    importance: Importance.high,
  );

  Future<void> _ensureInitialized() async {
    if (identical(_plugin, _sharedPlugin) && _sharedInitialized) return;
    if (_initialized) return;
    const settings = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
      settings: const InitializationSettings(android: settings),
    );
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(_channel);
    if (identical(_plugin, _sharedPlugin)) {
      _sharedInitialized = true;
    } else {
      _initialized = true;
    }
  }

  int notificationIdFor(FollowUpReminderCandidate candidate) {
    final value = candidate.stableKey;
    var hash = 23;
    for (final codeUnit in value.codeUnits) {
      hash = ((hash * 31) + codeUnit) & 0x7fffffff;
    }
    return hash == 0 ? 42002 : hash;
  }

  Future<void> dismiss(FollowUpReminderCandidate candidate) async {
    await _ensureInitialized();
    await _plugin.cancel(id: notificationIdFor(candidate));
  }

  String _payload(FollowUpReminderCandidate candidate) => jsonEncode({
        'taskId': candidate.taskId,
        'taskTitle': candidate.taskTitle,
        'taskReminderId': candidate.taskReminderId,
        'followUpId': candidate.followUpId,
        'label': candidate.label,
        'scheduledAt': candidate.scheduledAt.toIso8601String(),
      });

  @override
  Future<void> showDue(FollowUpReminderCandidate candidate) async {
    await _ensureInitialized();
    await _plugin.show(
      id: notificationIdFor(candidate),
      title: candidate.label,
      body: candidate.taskTitle,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'arvin_followup_reminder',
          'یادآور پیگیری‌های آروین',
          channelDescription: 'یادآور مستقل هر پیگیری آروین',
          importance: Importance.high,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          fullScreenIntent: true,
          ongoing: true,
          autoCancel: false,
          playSound: false,
          visibility: NotificationVisibility.public,
        ),
      ),
      payload: _payload(candidate),
    );
  }
}
