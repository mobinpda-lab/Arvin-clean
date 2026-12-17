import 'dart:convert';
import 'package:flutter/material.dart';
import '../follow_up_reminder_notification_service.dart';
import '../services/follow_up_reminder_projection.dart';
import '../widgets/task_reminder_window.dart';

/// Supported notification-tap entry. It is not a system overlay and does not
/// bypass Android full-screen or lock-screen restrictions.
abstract final class ReminderNotificationRouter {
  static final navigatorKey = GlobalKey<NavigatorState>();
  static final _plugin = FollowUpReminderNotificationService.sharedPlugin;
  static String? _pending;
  static bool _opening = false;
  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;
    await FollowUpReminderNotificationService.initializeForApp(
      onResponse: (response) => handleNotificationPayload(response.payload),
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      _pending = launch?.notificationResponse?.payload;
    }
    _initialized = true;
  }

  /// Routes a notification payload through the same validated handler used by
  /// Android notification taps. This is not proof of OS-origin launch behavior.
  static void handleNotificationPayload(String? payload) => _open(payload);

  static void openPending() {
    final payload = _pending;
    if (payload == null) return;
    _pending = null;
    _open(payload);
  }

  static void _open(String? payload) {
    if (payload == null || payload.isEmpty) return;
    final context = navigatorKey.currentContext;
    final navigator = navigatorKey.currentState;
    if (context == null || navigator == null) {
      _pending = payload;
      return;
    }
    if (_opening) return;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map) return;
      final data = Map<String, dynamic>.from(decoded);
      if (data['taskId'] is! String || data['scheduledAt'] is! String) return;
      final scheduledAt = DateTime.tryParse(data['scheduledAt'] as String);
      if (scheduledAt == null) return;
      final candidate = FollowUpReminderCandidate(
        taskId: data['taskId'] as String,
        taskTitle: data['taskTitle'] as String? ?? '',
        taskReminderId: data['taskReminderId'] as String?,
        followUpId: data['followUpId'] as String?,
        label: data['label'] as String? ?? 'یادآوری',
        scheduledAt: scheduledAt,
      );
      if (!candidate.isTaskReminder) return;
      _opening = true;
      navigator.push<void>(DialogRoute<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => TaskReminderWindow(candidate: candidate),
      )).whenComplete(() => _opening = false);
    } catch (_) {
      _opening = false;
    }
  }
}
