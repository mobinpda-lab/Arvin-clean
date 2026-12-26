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

PopupMenuItem<String> _dateTimePresetItem(
  BuildContext context, {
  required String value,
  required String title,
  required DateTime date,
  required PersianDateFormatter formatter,
}) {
  return PopupMenuItem<String>(
    key: ValueKey('arvin-date-time-preset-$value'),
    value: value,
    height: 66,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(
          formatter.formatDateLabel(date),
          key: ValueKey('arvin-date-time-preset-date-$value'),
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

/// One shared flow: a four-option floating quick menu, then the Jalali date
/// picker and shared 24-hour clock when the user chooses a custom value.
///
/// The quick presets always use the Iran wall-clock date. «هفته آینده» means
/// the same weekday seven calendar days later. The displayed weekday is
/// generated from the exact selected date, not hard-coded text.
Future<ArvinDateTimeSelection?> showArvinDateTimePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  required TimeOfDay initialTime,
  bool initialHasTime = true,
  bool allowNoTime = true,
  required String helpText,
  String timeHelpText = 'انتخاب ساعت',
  DateTime? now,
}) async {
  final referenceNow = now ?? IranClock.wallClockNow();
  final today = DateUtils.dateOnly(referenceNow);
  final tomorrow = today.add(const Duration(days: 1));
  final nextWeek = today.add(const Duration(days: 7));
  const formatter = PersianDateFormatter();

  final preset = await showArvinFloatingMenuAt<String>(
    context: context,
    anchorContext: context,
    items: [
      _dateTimePresetItem(
        context,
        value: 'today-later',
        title: 'امروز بعداً (۱۷:۰۰)',
        date: today,
        formatter: formatter,
      ),
      _dateTimePresetItem(
        context,
        value: 'tomorrow',
        title: 'فردا (۰۹:۰۰)',
        date: tomorrow,
        formatter: formatter,
      ),
      _dateTimePresetItem(
        context,
        value: 'next-week',
        title: 'هفته آینده (۰۹:۰۰)',
        date: nextWeek,
        formatter: formatter,
      ),
      const PopupMenuDivider(height: 12),
      const PopupMenuItem<String>(
        key: ValueKey('arvin-date-time-preset-custom'),
        value: 'custom',
        height: 52,
        child: Text('تاریخ و ساعت را انتخاب کنید'),
      ),
    ],
  );
  if (preset == null || !context.mounted) return null;

  switch (preset) {
    case 'today-later':
      return ArvinDateTimeSelection(
        date: today,
        time: const TimeOfDay(hour: 17, minute: 0),
      );
    case 'tomorrow':
      return ArvinDateTimeSelection(
        date: tomorrow,
        time: const TimeOfDay(hour: 9, minute: 0),
      );
    case 'next-week':
      return ArvinDateTimeSelection(
        date: nextWeek,
        time: const TimeOfDay(hour: 9, minute: 0),
      );
    case 'custom':
      break;
    default:
      return null;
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
