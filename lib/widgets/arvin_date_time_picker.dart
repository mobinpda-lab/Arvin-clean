import 'package:flutter/material.dart';

import '../services/arvin_date_time_engine.dart';
import 'arvin_floating_menu.dart';
import 'persian_date_picker.dart';
import 'universal_arvin_time_picker.dart';

/// A confirmed date plus an optional clock time.
///
/// [time] is null only when the user explicitly selects «بدون ساعت».
class ArvinDateTimeSelection {
  const ArvinDateTimeSelection({
    required this.date,
    required this.time,
  });

  final DateTime date;
  final TimeOfDay? time;

  bool get hasTime => time != null;

  /// Adapts the semantic selection to legacy DateTime + all-day models.
  /// Callers must persist [hasTime] through their canonical all-day flag.
  DateTime toLegacyDateTime() => DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? 0,
        time?.minute ?? 0,
      );
}

enum ArvinDateTimePickerOutcome {
  dateTime,
  dateOnly,
  cleared,
  cancelled,
}

/// A typed transaction result: selection, explicit clear, and cancellation
/// are distinct. A cancelled flow never changes the caller's previous value.
class ArvinDateTimePickerResult {
  const ArvinDateTimePickerResult._({
    required this.outcome,
    this.selection,
  });

  factory ArvinDateTimePickerResult.selected(
    ArvinDateTimeSelection selection,
  ) =>
      ArvinDateTimePickerResult._(
        outcome: selection.hasTime
            ? ArvinDateTimePickerOutcome.dateTime
            : ArvinDateTimePickerOutcome.dateOnly,
        selection: selection,
      );

  const ArvinDateTimePickerResult.cleared()
      : this._(outcome: ArvinDateTimePickerOutcome.cleared);

  const ArvinDateTimePickerResult.cancelled()
      : this._(outcome: ArvinDateTimePickerOutcome.cancelled);

  final ArvinDateTimePickerOutcome outcome;
  final ArvinDateTimeSelection? selection;

  bool get isSelected => selection != null;
}

PopupMenuItem<Object?> _dateTimePresetItem(
  BuildContext context, {
  required String keyPrefix,
  required String keySuffix,
  required String title,
  required DateTime value,
  bool enabled = true,
}) {
  return PopupMenuItem<Object?>(
    key: ValueKey('$keyPrefix-$keySuffix'),
    value: ArvinDateTimeSelection(
      date: DateUtils.dateOnly(value),
      time: TimeOfDay.fromDateTime(value),
    ),
    enabled: enabled,
    height: 72,
    child: Text(
      '$title • ${ArvinDateTimeEngine.formatDateTime(value)}',
      key: ValueKey('$keyPrefix-date-$keySuffix'),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// Builds the canonical contextual date/time preset menu.
///
/// Relative values use device-local time. Saturday remains the backward-
/// compatible week-start until the shared persisted week-start setting lands.
List<PopupMenuEntry<Object?>> buildArvinDateTimePresetMenuItems(
  BuildContext context, {
  DateTime? now,
  int weekStartsOn = DateTime.saturday,
  String keyPrefix = 'arvin-date-time-preset',
  bool presetsEnabled = true,
  bool customEnabled = true,
}) {
  final referenceNow = now ?? ArvinDateTimeEngine.wallClockNow();
  final presets = <(String, String, DateTime)>[
    ('today-later', 'امروز بعداً', ArvinDateTimeEngine.todayLater(referenceNow)),
    ('one-hour-after', 'یک ساعت بعد', ArvinDateTimeEngine.oneHourAfter(referenceNow)),
    ('one-day-after', 'یک روز بعد', ArvinDateTimeEngine.oneDayAfter(referenceNow)),
    ('tomorrow', 'فردا', ArvinDateTimeEngine.tomorrow(referenceNow)),
    ('next-week', 'هفته بعد', ArvinDateTimeEngine.nextWeek(referenceNow, weekStartsOn: weekStartsOn)),
  ];

  return [
    for (final preset in presets)
      _dateTimePresetItem(
        context,
        keyPrefix: keyPrefix,
        keySuffix: preset.$1,
        enabled: presetsEnabled,
        title: preset.$2,
        value: preset.$3,
      ),
    const PopupMenuDivider(height: 12),
    PopupMenuItem<Object?>(
      key: ValueKey('$keyPrefix-custom'),
      value: 'custom',
      enabled: customEnabled,
      height: 52,
      child: const Text('تاریخ و ساعت را انتخاب کنید'),
    ),
  ];
}

/// One shared flow: the canonical floating preset menu, then the Jalali date
/// picker and shared 24-hour clock when the user chooses a custom value.
///
/// Callers that already present this same preset menu can set [showQuickMenu]
/// to false to avoid showing duplicate nested menus.
/// Canonical date/time transaction. This API preserves four distinct outcomes:
/// date+time, date-only, explicit clear, and cancel. Relative shortcuts use
/// device-local time; the Jalali calendar and stored legacy contracts remain
/// owned by their existing canonical components.
Future<ArvinDateTimePickerResult> showArvinDateTimePickerResult({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  required TimeOfDay initialTime,
  bool initialHasTime = true,
  bool allowNoTime = true,
  bool showQuickMenu = true,
  bool allowClear = false,
  int weekStartsOn = DateTime.saturday,
  required String helpText,
  String timeHelpText = 'انتخاب ساعت',
  DateTime? now,
}) async {
  final referenceNow = now ?? ArvinDateTimeEngine.wallClockNow();

  if (showQuickMenu) {
    final preset = await showArvinFloatingMenuAt<Object?>(
      context: context,
      anchorContext: context,
      items: buildArvinDateTimePresetMenuItems(
        context,
        now: referenceNow,
        weekStartsOn: weekStartsOn,
      ),
    );
    if (preset == null || !context.mounted) {
      return const ArvinDateTimePickerResult.cancelled();
    }
    if (preset is ArvinDateTimeSelection) {
      return ArvinDateTimePickerResult.selected(preset);
    }
    if (preset != 'custom') {
      return const ArvinDateTimePickerResult.cancelled();
    }
  }

  var wasCleared = false;
  final date = await showPersianDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: firstDate,
    lastDate: lastDate,
    helpText: helpText,
    onClear: allowClear ? () => wasCleared = true : null,
  );
  if (wasCleared) return const ArvinDateTimePickerResult.cleared();
  if (date == null || !context.mounted) {
    return const ArvinDateTimePickerResult.cancelled();
  }

  final clock = await showUniversalArvinTimeSelectionPicker(
    context: context,
    initialTime: initialTime,
    initialHasTime: initialHasTime,
    allowNoTime: allowNoTime,
    helpText:
        '$timeHelpText • ${ArvinDateTimeEngine.formatDateLabel(date)}',
  );
  if (clock == null || !context.mounted) {
    return const ArvinDateTimePickerResult.cancelled();
  }

  return ArvinDateTimePickerResult.selected(
    ArvinDateTimeSelection(
      date: DateTime(date.year, date.month, date.day),
      time: clock.time,
    ),
  );
}

/// Backward-compatible selection-only facade. Existing callers continue to
/// receive null for cancel/clear; new flows should use the typed result API.
Future<ArvinDateTimeSelection?> showArvinDateTimePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  required TimeOfDay initialTime,
  bool initialHasTime = true,
  bool allowNoTime = true,
  bool showQuickMenu = true,
  required String helpText,
  String timeHelpText = 'انتخاب ساعت',
  DateTime? now,
}) async {
  final result = await showArvinDateTimePickerResult(
    context: context,
    initialDate: initialDate,
    firstDate: firstDate,
    lastDate: lastDate,
    initialTime: initialTime,
    initialHasTime: initialHasTime,
    allowNoTime: allowNoTime,
    showQuickMenu: showQuickMenu,
    helpText: helpText,
    timeHelpText: timeHelpText,
    now: now,
  );
  return result.selection;
}
