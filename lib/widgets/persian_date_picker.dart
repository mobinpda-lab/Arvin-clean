import 'package:flutter/material.dart';

import '../services/persian_date_formatter.dart';
import '../services/arvin_date_time_engine.dart';
import '../services/iran_clock.dart';

/// Broad conversion bounds for Arvin's Jalali picker. These are technical
/// calendar bounds, not product restrictions such as a 2000–2100 window.
class ArvinPersianDateLimits {
  static final DateTime firstDate = DateTime(1600, 1, 1);
  static final DateTime lastDate = DateTime(9999, 12, 31);
}

Future<DateTime?> showPersianDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  String helpText = 'انتخاب تاریخ',
  String cancelText = 'لغو',
  String confirmText = 'تأیید',
  VoidCallback? onClear,
  String clearText = 'حذف تاریخ و ساعت',
  DateTime? now,
}) {
  final first = DateUtils.dateOnly(firstDate);
  final last = DateUtils.dateOnly(lastDate);
  assert(!last.isBefore(first));

  var initial = DateUtils.dateOnly(initialDate);
  if (initial.isBefore(first)) initial = first;
  if (initial.isAfter(last)) initial = last;

  return showDialog<DateTime>(
    context: context,
    builder: (dialogContext) => Directionality(
      textDirection: TextDirection.rtl,
      child: _PersianDatePickerDialog(
        initialDate: initial,
        firstDate: first,
        lastDate: last,
        helpText: helpText,
        cancelText: cancelText,
        confirmText: confirmText,
        onClear: onClear,
        clearText: clearText,
        now: now ?? IranClock.now(),
      ),
    ),
  );
}

class _PersianDatePickerDialog extends StatefulWidget {
  const _PersianDatePickerDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.helpText,
    required this.cancelText,
    required this.confirmText,
    this.onClear,
    required this.clearText,
    required this.now,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final String helpText;
  final String cancelText;
  final String confirmText;
  final VoidCallback? onClear;
  final String clearText;
  final DateTime now;

  @override
  State<_PersianDatePickerDialog> createState() =>
      _PersianDatePickerDialogState();
}

class _PersianDatePickerDialogState extends State<_PersianDatePickerDialog> {
  static const _calendar = PersianDateFormatter();
  static const _weekdays = <String>['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];

  late JalaliDate _selected;
  late int _visibleYear;
  late int _visibleMonth;
  late JalaliDate _firstJalali;
  late JalaliDate _lastJalali;

  @override
  void initState() {
    super.initState();
    _selected = _calendar.toJalali(widget.initialDate);
    _visibleYear = _selected.year;
    _visibleMonth = _selected.month;
    _firstJalali = _calendar.toJalali(widget.firstDate);
    _lastJalali = _calendar.toJalali(widget.lastDate);
  }

  bool _isSameJalali(JalaliDate a, JalaliDate b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _isAllowed(JalaliDate date) {
    final gregorian = _calendar.fromJalali(date);
    return !gregorian.isBefore(widget.firstDate) &&
        !gregorian.isAfter(widget.lastDate);
  }

  JalaliDate _monthShift(int delta) {
    final zeroBased = (_visibleYear * 12) + (_visibleMonth - 1) + delta;
    final year = zeroBased ~/ 12;
    final month = zeroBased % 12 + 1;
    return JalaliDate(year, month, 1);
  }

  bool _canShift(int delta) {
    final candidate = _monthShift(delta);
    final firstDay = _calendar.fromJalali(candidate);
    final lastDay = _calendar.fromJalali(
      JalaliDate(
        candidate.year,
        candidate.month,
        _calendar.monthLength(candidate.year, candidate.month),
      ),
    );
    return !lastDay.isBefore(widget.firstDate) &&
        !firstDay.isAfter(widget.lastDate);
  }

  void _shift(int delta) {
    if (!_canShift(delta)) return;
    final candidate = _monthShift(delta);
    setState(() {
      _visibleYear = candidate.year;
      _visibleMonth = candidate.month;
    });
  }

  bool _monthAllowed(int year, int month) {
    final firstDay = _calendar.fromJalali(JalaliDate(year, month, 1));
    final lastDay = _calendar.fromJalali(
      JalaliDate(year, month, _calendar.monthLength(year, month)),
    );
    return !lastDay.isBefore(widget.firstDate) &&
        !firstDay.isAfter(widget.lastDate);
  }

  bool _yearCanShift(int year) {
    return List<int>.generate(12, (index) => index + 1)
        .any((month) => _monthAllowed(year, month));
  }

  Future<void> _showMonthYearSelector() async {
    var selectedYear = _visibleYear;
    var selectedMonth = _visibleMonth;
    final result = await showDialog<JalaliDate>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateDialog) {
          final months = List<int>.generate(12, (index) => index + 1);
          return AlertDialog(
            key: const ValueKey('persian-date-month-year-panel'),
            title: const Text('انتخاب ماه و سال'),
            content: SizedBox(
              width: 320,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        key: const ValueKey('persian-date-year-previous'),
                        tooltip: 'سال قبل',
                        onPressed: _yearCanShift(selectedYear - 1)
                            ? () => updateDialog(() => selectedYear--)
                            : null,
                        icon: const Icon(Icons.chevron_right),
                      ),
                      Text(
                        _calendar.toPersianDigits('$selectedYear'),
                        key: const ValueKey('persian-date-panel-year'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      IconButton(
                        key: const ValueKey('persian-date-year-next'),
                        tooltip: 'سال بعد',
                        onPressed: _yearCanShift(selectedYear + 1)
                            ? () => updateDialog(() => selectedYear++)
                            : null,
                        icon: const Icon(Icons.chevron_left),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.1,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      for (final month in months)
                        ChoiceChip(
                          key: ValueKey('persian-date-panel-month-$month'),
                          label: Text(_calendar.monthName(month)),
                          selected: selectedMonth == month,
                          onSelected: _monthAllowed(selectedYear, month)
                              ? (_) => updateDialog(() => selectedMonth = month)
                              : null,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('لغو'),
              ),
              FilledButton(
                key: const ValueKey('persian-date-panel-confirm'),
                onPressed: _monthAllowed(selectedYear, selectedMonth)
                    ? () => Navigator.of(dialogContext).pop(
                          JalaliDate(selectedYear, selectedMonth, 1),
                        )
                    : null,
                child: const Text('تأیید'),
              ),
            ],
          );
        },
      ),
    );
    if (result == null || !mounted) return;
    _selectYear(result.year);
    if (!mounted) return;
    setState(() {
      _visibleMonth = result.month;
    });
  }

  void _selectYear(int? year) {
    if (year == null) return;
    var month = _visibleMonth;
    if (year == _firstJalali.year && month < _firstJalali.month) {
      month = _firstJalali.month;
    }
    if (year == _lastJalali.year && month > _lastJalali.month) {
      month = _lastJalali.month;
    }
    setState(() {
      _visibleYear = year;
      _visibleMonth = month;
    });
  }

  Widget _buildDayCell({
    required int index,
    required int firstOffset,
    required int daysInMonth,
    required JalaliDate today,
    required ThemeData theme,
    required ColorScheme colorScheme,
  }) {
    final day = index - firstOffset + 1;
    if (day < 1 || day > daysInMonth) {
      return const SizedBox(height: 38);
    }

    final value = JalaliDate(_visibleYear, _visibleMonth, day);
    final selected = _isSameJalali(value, _selected);
    final isToday = _isSameJalali(value, today);
    final enabled = _isAllowed(value);

    return SizedBox(
      height: 38,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: InkWell(
          key: ValueKey('persian-date-day-$day'),
          borderRadius: BorderRadius.circular(999),
          onTap: enabled
              ? () => setState(() {
                    _selected = value;
                  })
              : null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? colorScheme.primary : null,
              border: isToday && !selected
                  ? Border.all(color: colorScheme.primary)
                  : null,
            ),
            child: Center(
              child: Text(
                _calendar.toPersianDigits('$day'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: !enabled
                      ? colorScheme.onSurface.withValues(alpha: 0.35)
                      : selected
                          ? colorScheme.onPrimary
                          : colorScheme.onSurface,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _selectGregorianDate(DateTime value) {
    final date = DateUtils.dateOnly(value);
    if (date.isBefore(widget.firstDate) || date.isAfter(widget.lastDate)) return;
    final selected = _calendar.toJalali(date);
    setState(() {
      _selected = selected;
      _visibleYear = selected.year;
      _visibleMonth = selected.month;
    });
  }

  Widget _quickDateButton({
    required String key,
    required String label,
    required VoidCallback onPressed,
    bool enabled = true,
  }) {
    return TextButton(
      key: ValueKey(key),
      onPressed: enabled ? onPressed : null,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final monthStart =
        _calendar.fromJalali(JalaliDate(_visibleYear, _visibleMonth, 1));
    final firstOffset = (monthStart.weekday + 1) % 7;
    final daysInMonth = _calendar.monthLength(_visibleYear, _visibleMonth);
    final todayDate = DateUtils.dateOnly(widget.now);
    final today = _calendar.toJalali(todayDate);
    final yesterday = ArvinDateTimeEngine.calendarDayOffset(todayDate, -1);
    final tomorrow = ArvinDateTimeEngine.calendarDayOffset(todayDate, 1);
    final dayAfterTomorrow =
        ArvinDateTimeEngine.calendarDayOffset(todayDate, 2);
    final weekend = ArvinDateTimeEngine.endOfWeek(todayDate);
    final nextWeek = DateUtils.dateOnly(
      ArvinDateTimeEngine.nextWeek(todayDate),
    );

    final dayCells = <Widget>[
      for (var index = 0; index < 42; index++)
        _buildDayCell(
          index: index,
          firstOffset: firstOffset,
          daysInMonth: daysInMonth,
          today: today,
          theme: theme,
          colorScheme: colorScheme,
        ),
    ];

    return AlertDialog(
      key: const ValueKey('persian-date-picker'),
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.helpText,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _calendar.formatDateLabel(_calendar.fromJalali(_selected)),
            key: const ValueKey('persian-date-selected-label'),
            style: theme.textTheme.titleMedium?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 2,
              runSpacing: 0,
              children: [
                _quickDateButton(
                  key: 'persian-date-quick-yesterday',
                  label: 'دیروز',
                  onPressed: () => _selectGregorianDate(yesterday),
                  enabled: !yesterday.isBefore(widget.firstDate) &&
                      !yesterday.isAfter(widget.lastDate),
                ),
                _quickDateButton(
                  key: 'persian-date-quick-today',
                  label: 'امروز',
                  onPressed: () => _selectGregorianDate(todayDate),
                  enabled: !todayDate.isBefore(widget.firstDate) &&
                      !todayDate.isAfter(widget.lastDate),
                ),
                _quickDateButton(
                  key: 'persian-date-quick-tomorrow',
                  label: 'فردا',
                  onPressed: () => _selectGregorianDate(tomorrow),
                  enabled: !tomorrow.isBefore(widget.firstDate) &&
                      !tomorrow.isAfter(widget.lastDate),
                ),
                _quickDateButton(
                  key: 'persian-date-quick-day-after',
                  label: 'پس‌فردا',
                  onPressed: () => _selectGregorianDate(dayAfterTomorrow),
                  enabled: !dayAfterTomorrow.isBefore(widget.firstDate) &&
                      !dayAfterTomorrow.isAfter(widget.lastDate),
                ),
                _quickDateButton(
                  key: 'persian-date-quick-weekend',
                  label: 'آخر هفته',
                  onPressed: () => _selectGregorianDate(weekend),
                  enabled: !weekend.isBefore(widget.firstDate) &&
                      !weekend.isAfter(widget.lastDate),
                ),
                _quickDateButton(
                  key: 'persian-date-quick-next-week',
                  label: 'هفته آینده',
                  onPressed: () => _selectGregorianDate(nextWeek),
                  enabled: !nextWeek.isBefore(widget.firstDate) &&
                      !nextWeek.isAfter(widget.lastDate),
                ),
                _quickDateButton(
                  key: 'persian-date-quick-custom',
                  label: 'تاریخ دلخواه',
                  onPressed: _showMonthYearSelector,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                IconButton(
                  tooltip: 'ماه قبل',
                  onPressed: _canShift(-1) ? () => _shift(-1) : null,
                  icon: const Icon(Icons.chevron_right),
                ),
                Expanded(
                  child: Center(
                    child: InkWell(
                      key: const ValueKey('persian-date-month-year-trigger'),
                      borderRadius: BorderRadius.circular(10),
                      onTap: _showMonthYearSelector,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _calendar.monthName(_visibleMonth),
                              key: const ValueKey('persian-date-month-name'),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _calendar.toPersianDigits('$_visibleYear'),
                              key: const ValueKey('persian-date-year'),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.expand_more, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'ماه بعد',
                  onPressed: _canShift(1) ? () => _shift(1) : null,
                  icon: const Icon(Icons.chevron_left),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final weekday in _weekdays)
                  Expanded(
                    child: Center(
                      child: Text(
                        weekday,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Table(
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                for (var row = 0; row < 6; row++)
                  TableRow(
                    children: [
                      for (var column = 0; column < 7; column++)
                        dayCells[(row * 7) + column],
                    ],
                  ),
              ],
            ),
            if (widget.onClear != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.center,
                child: TextButton.icon(
                  key: const ValueKey('persian-date-clear'),
                  onPressed: () {
                    widget.onClear?.call();
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.event_busy_outlined),
                  label: Text(widget.clearText),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.cancelText),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            _calendar.fromJalali(_selected),
          ),
          child: Text(widget.confirmText),
        ),
      ],
    );
  }
}
