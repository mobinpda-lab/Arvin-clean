import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum TaskSwipeAction { archive, trash, moveToToday, complete, convertToFollowUp, none }

class CalendarIntegrationSettings {
  const CalendarIntegrationSettings({
    this.enabled = false,
    this.showExternalEvents = false,
    this.visibleCalendarIds = const <String>{},
    this.targetCalendarId,
    this.syncDueDates = true,
    this.syncTaskReminders = true,
    this.syncFollowUps = true,
    this.syncFollowUpReminders = true,
    this.syncRecurrence = false,
    this.autoSync = false,
    this.deleteLinkedEventWithTask = false,
  });

  final bool enabled;
  final bool showExternalEvents;
  /// Backward-compatible alias; [autoSync] is the single canonical setting.
  bool get syncArvinToDevice => autoSync;
  final Set<String> visibleCalendarIds;
  final String? targetCalendarId;
  final bool syncDueDates;
  final bool syncTaskReminders;
  final bool syncFollowUps;
  final bool syncFollowUpReminders;
  final bool syncRecurrence;
  final bool autoSync;
  final bool deleteLinkedEventWithTask;

  CalendarIntegrationSettings copyWith({
    bool? enabled,
    bool? showExternalEvents,
    Set<String>? visibleCalendarIds,
    String? targetCalendarId,
    bool clearTargetCalendarId = false,
    bool? syncDueDates,
    bool? syncTaskReminders,
    bool? syncFollowUps,
    bool? syncFollowUpReminders,
    bool? syncRecurrence,
    bool? autoSync,
    bool? deleteLinkedEventWithTask,
  }) {
    return CalendarIntegrationSettings(
      enabled: enabled ?? this.enabled,
      showExternalEvents: showExternalEvents ?? this.showExternalEvents,
      visibleCalendarIds: Set<String>.unmodifiable(
        visibleCalendarIds ?? this.visibleCalendarIds,
      ),
      targetCalendarId: clearTargetCalendarId
          ? null
          : _normalizeOptionalId(targetCalendarId) ?? this.targetCalendarId,
      syncDueDates: syncDueDates ?? this.syncDueDates,
      syncTaskReminders: syncTaskReminders ?? this.syncTaskReminders,
      syncFollowUps: syncFollowUps ?? this.syncFollowUps,
      syncFollowUpReminders:
          syncFollowUpReminders ?? this.syncFollowUpReminders,
      syncRecurrence: syncRecurrence ?? this.syncRecurrence,
      autoSync: autoSync ?? this.autoSync,
      deleteLinkedEventWithTask:
          deleteLinkedEventWithTask ?? this.deleteLinkedEventWithTask,
    );
  }

  static String? _normalizeOptionalId(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }
}

class AppSettings {
  const AppSettings({
    required this.themeMode,
    required this.usePersianDate,
    this.fontSize = 16.0,
    this.allDayReminderHour = 9,
    this.allDayReminderMinute = 0,
    this.swipeRightAction = TaskSwipeAction.trash,
    this.swipeLeftAction = TaskSwipeAction.archive,
    this.calendarIntegration = const CalendarIntegrationSettings(),
  });

  final ThemeMode themeMode;
  final bool usePersianDate;
  final double fontSize;
  final int allDayReminderHour;
  final int allDayReminderMinute;
  final TaskSwipeAction swipeRightAction;
  final TaskSwipeAction swipeLeftAction;
  final CalendarIntegrationSettings calendarIntegration;

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? usePersianDate,
    double? fontSize,
    int? allDayReminderHour,
    int? allDayReminderMinute,
    TaskSwipeAction? swipeRightAction,
    TaskSwipeAction? swipeLeftAction,
    CalendarIntegrationSettings? calendarIntegration,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      usePersianDate: usePersianDate ?? this.usePersianDate,
      fontSize: fontSize ?? this.fontSize,
      allDayReminderHour: allDayReminderHour ?? this.allDayReminderHour,
      allDayReminderMinute: allDayReminderMinute ?? this.allDayReminderMinute,
      swipeRightAction: swipeRightAction ?? this.swipeRightAction,
      swipeLeftAction: swipeLeftAction ?? this.swipeLeftAction,
      calendarIntegration: calendarIntegration ?? this.calendarIntegration,
    );
  }
}

class AppSettingsService {
  static const _themeModeKey = 'arvin.settings.themeMode';
  static const _persianDateKey = 'arvin.settings.usePersianDate';
  static const _fontSizeKey = 'arvin.settings.fontSize';
  static const _allDayReminderHourKey = 'arvin.settings.allDayReminderHour';
  static const _allDayReminderMinuteKey = 'arvin.settings.allDayReminderMinute';
  static const _swipeRightKey = 'arvin.settings.swipeRightAction';
  static const _swipeLeftKey = 'arvin.settings.swipeLeftAction';

  static const _calendarEnabledKey = 'arvin.settings.calendar.enabled';
  static const _calendarShowExternalKey =
      'arvin.settings.calendar.showExternalEvents';
  static const _calendarSyncOutboundKey =
      'arvin.settings.calendar.syncArvinToDevice';
  static const _calendarVisibleIdsKey =
      'arvin.settings.calendar.visibleCalendarIds';
  static const _calendarTargetIdKey = 'arvin.settings.calendar.targetCalendarId';
  static const _calendarSyncDueKey = 'arvin.settings.calendar.syncDueDates';
  static const _calendarSyncTaskReminderKey =
      'arvin.settings.calendar.syncTaskReminders';
  static const _calendarSyncFollowUpKey =
      'arvin.settings.calendar.syncFollowUps';
  static const _calendarSyncFollowUpReminderKey =
      'arvin.settings.calendar.syncFollowUpReminders';
  static const _calendarSyncRecurrenceKey =
      'arvin.settings.calendar.syncRecurrence';
  static const _calendarAutoSyncKey = 'arvin.settings.calendar.autoSync';
  static const _calendarDeleteLinkedKey =
      'arvin.settings.calendar.deleteLinkedEventWithTask';

  Future<AppSettings> load() async {
    final preferences = await SharedPreferences.getInstance();
    return AppSettings(
      themeMode: _decodeThemeMode(preferences.getString(_themeModeKey)),
      usePersianDate: preferences.getBool(_persianDateKey) ?? true,
      fontSize: _normalizeFontSize(preferences.getDouble(_fontSizeKey)),
      allDayReminderHour: _validHour(preferences.getInt(_allDayReminderHourKey) ?? 9),
      allDayReminderMinute: _validMinute(preferences.getInt(_allDayReminderMinuteKey) ?? 0),
      swipeRightAction: _decodeSwipeAction(
        preferences.getString(_swipeRightKey),
        fallback: TaskSwipeAction.trash,
      ),
      swipeLeftAction: _decodeSwipeAction(
        preferences.getString(_swipeLeftKey),
        fallback: TaskSwipeAction.archive,
      ),
      calendarIntegration: _loadCalendarIntegration(preferences),
    );
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_themeModeKey, mode.name);
  }

  Future<void> saveUsePersianDate(bool enabled) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_persianDateKey, enabled);
  }

  Future<void> saveFontSize(double size) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setDouble(_fontSizeKey, _normalizeFontSize(size));
  }

  Future<void> saveAllDayReminderTime({
    required int hour,
    required int minute,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(_allDayReminderHourKey, _validHour(hour));
    await preferences.setInt(_allDayReminderMinuteKey, _validMinute(minute));
  }

  Future<void> saveSwipeActions({
    required TaskSwipeAction right,
    required TaskSwipeAction left,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_swipeRightKey, _normalizeSwipeAction(right).name);
    await preferences.setString(_swipeLeftKey, _normalizeSwipeAction(left).name);
  }

  Future<void> saveCalendarIntegrationSettings(
    CalendarIntegrationSettings settings,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_calendarEnabledKey, settings.enabled);
    await preferences.setBool(
      _calendarShowExternalKey,
      settings.showExternalEvents,
    );
    await preferences.setBool(_calendarAutoSyncKey, settings.autoSync);
    await preferences.remove(_calendarSyncOutboundKey);
    final visibleIds = settings.visibleCalendarIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    await preferences.setStringList(_calendarVisibleIdsKey, visibleIds);

    final targetId = _normalizeCalendarId(settings.targetCalendarId);
    if (targetId == null) {
      await preferences.remove(_calendarTargetIdKey);
    } else {
      await preferences.setString(_calendarTargetIdKey, targetId);
    }

    await preferences.setBool(_calendarSyncDueKey, settings.syncDueDates);
    await preferences.setBool(
      _calendarSyncTaskReminderKey,
      settings.syncTaskReminders,
    );
    await preferences.setBool(
      _calendarSyncFollowUpKey,
      settings.syncFollowUps,
    );
    await preferences.setBool(
      _calendarSyncFollowUpReminderKey,
      settings.syncFollowUpReminders,
    );
    await preferences.setBool(
      _calendarSyncRecurrenceKey,
      settings.syncRecurrence,
    );
    await preferences.setBool(
      _calendarDeleteLinkedKey,
      settings.deleteLinkedEventWithTask,
    );
  }

  Map<String, dynamic> toPortableJson(AppSettings settings) {
    final calendar = settings.calendarIntegration;
    return <String, dynamic>{
      'themeMode': settings.themeMode.name,
      'usePersianDate': settings.usePersianDate,
      'fontSize': _normalizeFontSize(settings.fontSize),
      'allDayReminderHour': _validHour(settings.allDayReminderHour),
      'allDayReminderMinute': _validMinute(settings.allDayReminderMinute),
      'swipeRightAction': _normalizeSwipeAction(settings.swipeRightAction).name,
      'swipeLeftAction': _normalizeSwipeAction(settings.swipeLeftAction).name,
      'calendarIntegration': <String, dynamic>{
        'enabled': calendar.enabled,
        'showExternalEvents': calendar.showExternalEvents,
          'visibleCalendarIds': calendar.visibleCalendarIds.toList()..sort(),
        'targetCalendarId': calendar.targetCalendarId,
        'syncDueDates': calendar.syncDueDates,
        'syncTaskReminders': calendar.syncTaskReminders,
        'syncFollowUps': calendar.syncFollowUps,
        'syncFollowUpReminders': calendar.syncFollowUpReminders,
        'syncRecurrence': calendar.syncRecurrence,
        'autoSync': calendar.autoSync,
        'deleteLinkedEventWithTask': calendar.deleteLinkedEventWithTask,
      },
    };
  }

  /// Applies only settings keys actually present in the backup. Legacy
  /// backups may omit newer fields, so absent values must keep the current
  /// device's settings rather than falling back to defaults.
  static Map<String, dynamic> mergePortableJson({
    required Map<String, dynamic> current,
    required Map<String, dynamic> incoming,
  }) {
    final merged = Map<String, dynamic>.from(current);
    for (final entry in incoming.entries) {
      if (entry.key == 'fontFamily') continue;
      final value = entry.value;
      if ((entry.key == 'calendarIntegration' ||
              entry.key == 'backupSchedule' ||
              entry.key == 'dailyContentPreferences') &&
          value is Map) {
        final existingNested = merged[entry.key];
        merged[entry.key] = <String, dynamic>{
          if (existingNested is Map)
            ...Map<String, dynamic>.from(existingNested),
          ...Map<String, dynamic>.from(value),
        };
      } else {
        merged[entry.key] = value;
      }
    }
    // Font selection is no longer a portable preference. Strip any legacy
    // device value so restores converge on the app's bundled Vazirmatn theme.
    merged.remove('fontFamily');
    return merged;
  }

  AppSettings decodePortableJson(Map<String, dynamic> json) {
    final rawThemeMode = json['themeMode'];
    final rawPersianDate = json['usePersianDate'];
    final rawFontSize = json['fontSize'];
    final rawAllDayReminderHour = json['allDayReminderHour'];
    final rawAllDayReminderMinute = json['allDayReminderMinute'];
    final rawSwipeRight = json['swipeRightAction'];
    final rawSwipeLeft = json['swipeLeftAction'];
    final rawCalendar = json['calendarIntegration'];

    if (rawThemeMode != null && rawThemeMode is! String) {
      throw const FormatException('Arvin backup theme setting is invalid');
    }
    if (rawPersianDate != null && rawPersianDate is! bool) {
      throw const FormatException('Arvin backup Persian-date setting is invalid');
    }
    if (rawFontSize != null && rawFontSize is! num) {
      throw const FormatException('Arvin backup font size setting is invalid');
    }
    if (rawAllDayReminderHour != null &&
        (rawAllDayReminderHour is! int ||
            rawAllDayReminderHour < 0 ||
            rawAllDayReminderHour > 23)) {
      throw const FormatException('Arvin backup all-day reminder hour is invalid');
    }
    if (rawAllDayReminderMinute != null &&
        (rawAllDayReminderMinute is! int ||
            rawAllDayReminderMinute < 0 ||
            rawAllDayReminderMinute > 59)) {
      throw const FormatException('Arvin backup all-day reminder minute is invalid');
    }
    if (rawSwipeRight != null && rawSwipeRight is! String) {
      throw const FormatException('Arvin backup right-swipe setting is invalid');
    }
    if (rawSwipeLeft != null && rawSwipeLeft is! String) {
      throw const FormatException('Arvin backup left-swipe setting is invalid');
    }
    if (rawCalendar != null && rawCalendar is! Map) {
      throw const FormatException('Arvin backup calendar settings are invalid');
    }

    final calendarMap = rawCalendar is Map
        ? Map<String, dynamic>.from(rawCalendar)
        : const <String, dynamic>{};
    final visibleIdsRaw = calendarMap['visibleCalendarIds'];
    if (visibleIdsRaw != null &&
        (visibleIdsRaw is! List ||
            visibleIdsRaw.any((item) => item is! String))) {
      throw const FormatException('Arvin backup calendar ids are invalid');
    }
    for (final key in <String>[
      'enabled',
      'showExternalEvents',
      'syncDueDates',
      'syncTaskReminders',
      'syncFollowUps',
      'syncFollowUpReminders',
      'syncRecurrence',
      'autoSync',
      'deleteLinkedEventWithTask',
    ]) {
      final value = calendarMap[key];
      if (value != null && value is! bool) {
        throw FormatException('Arvin backup calendar setting is invalid: $key');
      }
    }
    final targetCalendarId = calendarMap['targetCalendarId'];
    if (targetCalendarId != null && targetCalendarId is! String) {
      throw const FormatException('Arvin backup target calendar is invalid');
    }

    ThemeMode themeMode = ThemeMode.system;
    if (rawThemeMode is String) {
      final matching = ThemeMode.values.where((mode) => mode.name == rawThemeMode);
      if (matching.isEmpty) {
        throw const FormatException('Arvin backup theme setting is unsupported');
      }
      themeMode = matching.first;
    }

    return AppSettings(
      themeMode: themeMode,
      usePersianDate: rawPersianDate is bool ? rawPersianDate : true,
      fontSize: _normalizeFontSize((rawFontSize as num?)?.toDouble()),
      allDayReminderHour: rawAllDayReminderHour as int? ?? 9,
      allDayReminderMinute: rawAllDayReminderMinute as int? ?? 0,
      swipeRightAction: _decodePortableSwipeAction(
        rawSwipeRight as String?,
        fallback: TaskSwipeAction.trash,
        side: 'right',
      ),
      swipeLeftAction: _decodePortableSwipeAction(
        rawSwipeLeft as String?,
        fallback: TaskSwipeAction.archive,
        side: 'left',
      ),
      calendarIntegration: CalendarIntegrationSettings(
        enabled: calendarMap['enabled'] as bool? ?? false,
        showExternalEvents: calendarMap['showExternalEvents'] as bool? ?? false,
        visibleCalendarIds: (visibleIdsRaw is List ? visibleIdsRaw : const <dynamic>[])
            .whereType<String>()
            .map((id) => id.trim())
            .where((id) => id.isNotEmpty)
            .toSet(),
        targetCalendarId: _normalizeCalendarId(targetCalendarId as String?),
        syncDueDates: calendarMap['syncDueDates'] as bool? ?? true,
        syncTaskReminders: calendarMap['syncTaskReminders'] as bool? ?? true,
        syncFollowUps: calendarMap['syncFollowUps'] as bool? ?? true,
        syncFollowUpReminders:
            calendarMap['syncFollowUpReminders'] as bool? ?? true,
        syncRecurrence: calendarMap['syncRecurrence'] as bool? ?? false,
        autoSync: calendarMap['autoSync'] as bool? ??
            calendarMap['syncArvinToDevice'] as bool? ?? false,
        deleteLinkedEventWithTask:
            calendarMap['deleteLinkedEventWithTask'] as bool? ?? false,
      ),
    );
  }

  Future<void> saveSettings(AppSettings settings) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_themeModeKey, settings.themeMode.name);
    await preferences.setBool(_persianDateKey, settings.usePersianDate);
    await preferences.setDouble(_fontSizeKey, _normalizeFontSize(settings.fontSize));
    await preferences.setInt(_allDayReminderHourKey, _validHour(settings.allDayReminderHour));
    await preferences.setInt(_allDayReminderMinuteKey, _validMinute(settings.allDayReminderMinute));
    await preferences.setString(_swipeRightKey, _normalizeSwipeAction(settings.swipeRightAction).name);
    await preferences.setString(_swipeLeftKey, _normalizeSwipeAction(settings.swipeLeftAction).name);
  }

  Future<AppSettings> restorePortableJson(Map<String, dynamic> json) async {
    final restored = decodePortableJson(json);
    await saveSettings(restored);
    await saveCalendarIntegrationSettings(restored.calendarIntegration);
    return restored;
  }

  CalendarIntegrationSettings _loadCalendarIntegration(
    SharedPreferences preferences,
  ) {
    final rawVisibleIds =
        preferences.getStringList(_calendarVisibleIdsKey) ?? const <String>[];
    final visibleIds = rawVisibleIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet();

    return CalendarIntegrationSettings(
      enabled: preferences.getBool(_calendarEnabledKey) ?? false,
      showExternalEvents:
          preferences.getBool(_calendarShowExternalKey) ?? false,
      autoSync: preferences.getBool(_calendarAutoSyncKey) ??
          preferences.getBool(_calendarSyncOutboundKey) ?? false,
      visibleCalendarIds: Set<String>.unmodifiable(visibleIds),
      targetCalendarId:
          _normalizeCalendarId(preferences.getString(_calendarTargetIdKey)),
      syncDueDates: preferences.getBool(_calendarSyncDueKey) ?? true,
      syncTaskReminders:
          preferences.getBool(_calendarSyncTaskReminderKey) ?? true,
      syncFollowUps: preferences.getBool(_calendarSyncFollowUpKey) ?? true,
      syncFollowUpReminders:
          preferences.getBool(_calendarSyncFollowUpReminderKey) ?? true,
      syncRecurrence: preferences.getBool(_calendarSyncRecurrenceKey) ?? false,
      deleteLinkedEventWithTask:
          preferences.getBool(_calendarDeleteLinkedKey) ?? false,
    );
  }

  ThemeMode _decodeThemeMode(String? raw) {
    return ThemeMode.values.where((mode) => mode.name == raw).firstOrNull ??
        ThemeMode.system;
  }

  TaskSwipeAction _decodeSwipeAction(
    String? raw, {
    required TaskSwipeAction fallback,
  }) {
    return _normalizeSwipeAction(TaskSwipeAction.values
            .where((action) => action.name == raw)
            .firstOrNull ??
        fallback);
  }

  TaskSwipeAction _decodePortableSwipeAction(
    String? raw, {
    required TaskSwipeAction fallback,
    required String side,
  }) {
    if (raw == null) return fallback;
    final matching = TaskSwipeAction.values.where((action) => action.name == raw);
    if (matching.isEmpty) {
      throw FormatException('Arvin backup $side-swipe setting is unsupported');
    }
    return _normalizeSwipeAction(matching.first);
  }

  TaskSwipeAction _normalizeSwipeAction(TaskSwipeAction action) =>
      action == TaskSwipeAction.convertToFollowUp ? TaskSwipeAction.none : action;

  double _normalizeFontSize(double? value) {
    final size = value ?? 16.0;
    return size.clamp(12.0, 24.0).toDouble();
  }

  int _validHour(int value) => value.clamp(0, 23).toInt();

  int _validMinute(int value) => value.clamp(0, 59).toInt();

  String? _normalizeCalendarId(String? id) {
    final value = id?.trim();
    return value == null || value.isEmpty ? null : value;
  }
}
