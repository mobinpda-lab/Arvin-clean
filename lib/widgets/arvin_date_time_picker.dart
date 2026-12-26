import 'package:flutter/material.dart';

import '../services/iran_clock.dart';
import '../services/persian_date_formatter.dart';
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

PopupMenuItem<Object?> _dateTimePresetItem(
  BuildContext context, {
  required String keyPrefix,
  required String keySuffix,
  required String title,
  required DateTime date,
  required TimeOfDay time,
  required PersianDateFormatter formatter,
  bool enabled = true,
}) {
  return PopupMenuItem<Object?>(
    key: ValueKey('$keyPrefix-$keySuffix'),
    value: ArvinDateTimeSelection(date: date, time: time),
    enabled: enabled,
    height: 66,
    child: Text(
      '$title • ${formatter.formatDateLabel(date)}',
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

/// Builds the one canonical four-option date/time preset menu.
///
/// Arvin's current calendar week begins on Saturday, matching the existing
/// calendar and Quick Capture convention. If a configurable week-start setting
/// is introduced, this calculation is the single integration point to update.
List<PopupMenuEntry<Object?>> buildArvinDateTimePresetMenuItems(
  BuildContext context, {
  DateTime? now,
  String keyPrefix = 'arvin-date-time-preset',
  bool presetsEnabled = true,
  bool customEnabled = true,
}) {
  final today = DateUtils.dateOnly(now ?? IranClock.wallClockNow());
  final tomorrow = today.add(const Duration(days: 1));
  final daysUntilSaturday =
      (DateTime.saturday - today.weekday + DateTime.daysPerWeek) %
          DateTime.daysPerWeek;
  final daysToNextWeek = daysUntilSaturday == 0 ? 7 : daysUntilSaturday;
  final nextWeek = today.add(Duration(days: daysToNextWeek));
  const formatter = PersianDateFormatter();

  return [
    _dateTimePresetItem(
      context,
      keyPrefix: keyPrefix,
      keySuffix: 'today-later',
      enabled: presetsEnabled,
      title: 'امروز بعداً (۱۷:۰۰)',
      date: today,
      time: const TimeOfDay(hour: 17, minute: 0),
      formatter: formatter,
    ),
    _dateTimePresetItem(
      context,
      keyPrefix: keyPrefix,
      keySuffix: 'tomorrow',
      enabled: presetsEnabled,
      title: 'فردا (۰۹:۰۰)',
      date: tomorrow,
      time: const TimeOfDay(hour: 9, minute: 0),
      formatter: formatter,
    ),
    _dateTimePresetItem(
      context,
      keyPrefix: keyPrefix,
      keySuffix: 'next-week',
      enabled: presetsEnabled,
      title: 'هفته آینده (۰۹:۰۰)',
      date: nextWeek,
      time: const TimeOfDay(hour: 9, minute: 0),
      formatter: formatter,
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
  final referenceNow = now ?? IranClock.wallClockNow();

  if (showQuickMenu) {
    final preset = await showArvinFloatingMenuAt<Object?>(
      context: context,
      anchorContext: context,
      items: buildArvinDateTimePresetMenuItems(
        context,
        now: referenceNow,
      ),
    );
    if (preset == null || !context.mounted) return null;
    if (preset is ArvinDateTimeSelection) return preset;
    if (preset != 'custom') return null;
  }

  final date = await showPersianDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: firstDate,
    lastDate: lastDate,
    helpText: helpText,
  );
  if (date == null || !context.mounted) return null;

  final clock = await showUniversalArvinTimeSelectionPicker(
    context: context,
    initialTime: initialTime,
    initialHasTime: initialHasTime,
    allowNoTime: allowNoTime,
    helpText:
        '$timeHelpText • ${const PersianDateFormatter().formatDateLabel(date)}',
  );
  if (clock == null || !context.mounted) return null;

  return ArvinDateTimeSelection(
    date: DateTime(date.year, date.month, date.day),
    time: clock.time,
  );
}
