import 'package:flutter/material.dart';

import '../services/persian_date_formatter.dart';
import '../services/iran_clock.dart';
import 'persian_date_picker.dart';
import 'universal_arvin_time_picker.dart';

/// A confirmed date plus an optional clock time.
///
/// [time] is null only when the user explicitly selects «بدون ساعت».
/// A null result from [showArvinDateTimePicker] always means cancellation.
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

/// One shared flow: Jalali date first, then the shared 24-hour clock.
///
/// Confirming «بدون ساعت» returns a date-only selection. Cancelling either
/// dialog returns null and leaves the caller's existing value untouched.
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
  DateTime Function()? now,
}) async {
  final current = now?.call() ?? IranClock.now();
  final today = DateTime(current.year, current.month, current.day);
  final tomorrow = today.add(const Duration(days: 1));
  final daysSinceSaturday = (today.weekday + 1) % 7;
  final nextWeek = today
      .subtract(Duration(days: daysSinceSaturday))
      .add(const Duration(days: 7));
  const formatter = PersianDateFormatter();
  final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
  final choice = await showMenu<String>(
    context: context,
    position: RelativeRect.fromLTRB(
      24,
      overlay.size.height * .24,
      24,
      overlay.size.height * .24,
    ),
    items: [
      PopupMenuItem<String>(
        key: const ValueKey('arvin-date-time-shortcut-today'),
        value: 'today',
        child: Text('امروز بعداً (۱۷:۰۰) • ${formatter.formatDateLabel(today)}'),
      ),
      PopupMenuItem<String>(
        key: const ValueKey('arvin-date-time-shortcut-tomorrow'),
        value: 'tomorrow',
        child: Text('فردا (۰۹:۰۰) • ${formatter.formatDateLabel(tomorrow)}'),
      ),
      PopupMenuItem<String>(
        key: const ValueKey('arvin-date-time-shortcut-next-week'),
        value: 'next-week',
        child: Text('هفته آینده (۰۹:۰۰) • ${formatter.formatDateLabel(nextWeek)}'),
      ),
      const PopupMenuItem<String>(
        key: ValueKey('arvin-date-time-shortcut-custom'),
        value: 'custom',
        child: Text('تاریخ و ساعت را انتخاب کنید'),
      ),
    ],
  );
  if (!context.mounted || choice == null) return null;
  switch (choice) {
    case 'today':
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
    helpText: '$timeHelpText • ${const PersianDateFormatter().formatDateLabel(date)}',
  );
  if (clock == null || !context.mounted) return null;

  return ArvinDateTimeSelection(
    date: DateTime(date.year, date.month, date.day),
    time: clock.time,
  );
}
