import 'package:flutter/material.dart';

import 'arvin_colors.dart';

import 'android_follow_up_reminder_scheduler.dart';
import 'follow_up_entry_page.dart';
import 'follow_up_repository.dart';
import 'models/task.dart';
import 'models/recurrence.dart';
import 'services/follow_up_elapsed_formatter.dart';
import 'services/iran_clock.dart';
import 'services/follow_up_write_coordinator.dart';
import 'services/persian_date_formatter.dart';
import 'services/waiting_for_response_service.dart';
import 'task_report_page.dart';
import 'widgets/taxonomy_icon_row.dart';
import 'widgets/expandable_text.dart';

class TaskDetailPage extends StatefulWidget {
  const TaskDetailPage({
    super.key,
    required this.task,
    this.projectTitle,
    this.centerTitleForId,
    this.onEdit,
    this.onQuickUpdate,
    this.onAddFollowUp,
    this.onEditFollowUp,
    this.onComplete,
    this.onChecklistChanged,
    this.onOccurrenceChecklistChanged,
    this.initialOccurrence,
    this.now,
  });

  final Task task;
  final String? projectTitle;
  final String? Function(String? centerId)? centerTitleForId;
  final Future<Task?> Function(Task task)? onEdit;
  final Future<Task?> Function(Task task)? onQuickUpdate;
  final Future<Task> Function(Task task, FollowUp followUp)? onAddFollowUp;
  final Future<FollowUp> Function(Task task, FollowUp followUp)? onEditFollowUp;
  final Future<Task?> Function(Task task)? onComplete;
  final Future<Task?> Function(Task task, List<String> checklist)? onChecklistChanged;
  final Future<Task?> Function(Task task, DateTime occurrence, List<String> checklist)? onOccurrenceChecklistChanged;
  final DateTime? initialOccurrence;
  final DateTime? now;

  @override
  State<TaskDetailPage> createState() => _TaskDetailPageState();
}

class _TaskDetailPageState extends State<TaskDetailPage> {
  static const _brand = ArvinColors.primary;
  static const _waiting = ArvinColors.reminder;
  static const _done = ArvinColors.tag;
  static const _danger = ArvinColors.error;
  static const _muted = ArvinColors.neutral;
  static const _formatter = PersianDateFormatter();
  static const _elapsedFormatter = FollowUpElapsedFormatter();
  static const _waitingService = WaitingForResponseService();

  late Task _task;
  DateTime? _selectedOccurrence;

  List<DateTime> _availableChecklistOccurrences([DateTime? reference]) {
    final rule = _task.recurrence;
    if (rule == null || !rule.active) return const <DateTime>[];
    final now = reference ?? widget.now ?? DateTime.now();
    final anchor = rule.startDate ?? _task.dueDate ?? _task.reminderDate ?? now;
    late final Duration before;
    late final Duration after;
    switch (rule.frequency) {
      case RecurrenceFrequency.minutes:
        before = Duration(minutes: rule.interval * 5);
        after = Duration(minutes: rule.interval * 10);
        break;
      case RecurrenceFrequency.hours:
        before = Duration(hours: rule.interval * 5);
        after = Duration(hours: rule.interval * 10);
        break;
      case RecurrenceFrequency.weekly:
        before = const Duration(days: 28);
        after = const Duration(days: 56);
        break;
      case RecurrenceFrequency.monthly:
        before = const Duration(days: 180);
        after = const Duration(days: 365);
        break;
      case RecurrenceFrequency.yearly:
        before = const Duration(days: 730);
        after = const Duration(days: 1095);
        break;
      case RecurrenceFrequency.daily:
      case RecurrenceFrequency.oncePerDay:
        before = const Duration(days: 7);
        after = const Duration(days: 14);
        break;
    }
    return rule.occurrencesBetween(
      anchor: anchor,
      from: now.subtract(before),
      to: now.add(after),
    ).take(25).toList(growable: false);
  }

  DateTime? _resolveSelectedOccurrence(DateTime? preferred, [DateTime? reference]) {
    final now = reference ?? widget.now ?? DateTime.now();
    final occurrences = _availableChecklistOccurrences(now);
    if (occurrences.isEmpty) return null;
    if (preferred != null) {
      for (final occurrence in occurrences) {
        if (occurrence.isAtSameMomentAs(preferred)) return occurrence;
      }
    }
    for (final occurrence in occurrences) {
      if (occurrence.year == now.year && occurrence.month == now.month && occurrence.day == now.day) {
        return occurrence;
      }
    }
    for (final occurrence in occurrences) {
      if (!occurrence.isBefore(now)) return occurrence;
    }
    return occurrences.last;
  }

  String? get _resolvedCenterTitle {
    final resolver = widget.centerTitleForId;
    return resolver == null ? null : resolver(_task.centerId);
  }

  /// The detail screen presents the canonical TaskReminder collection.
  /// A pre-migration singular date remains visible only until its legacy
  /// record has been migrated; migrated records are never shown twice.
  List<TaskReminder> get _detailReminders {
    final reminders = List<TaskReminder>.of(_task.taskReminders);
    final hasLegacyRecord = reminders.any((item) => item.isLegacyTaskReminder);
    final legacyDate = _task.reminderDate;
    if (_task.legacyTaskReminderMigrationVersion < 1 &&
        legacyDate != null &&
        !hasLegacyRecord) {
      reminders.insert(
        0,
        TaskReminder(
          id: 'legacy-task-reminder',
          title: 'یادآور',
          date: legacyDate,
          sequence: 0,
          isLegacyTaskReminder: true,
        ),
      );
    }
    return reminders;
  }

  @override
  void initState() {
    super.initState();
    _task = widget.task;
    _selectedOccurrence = _resolveSelectedOccurrence(widget.initialOccurrence);
  }

  String _date(DateTime value) => _formatter.format(value, usePersianDate: true);

  String _dateTime(DateTime value) => _formatter.formatDateTime(value);

  String _statusLabel() {
    if (_task.completed) return 'انجام شده';
    final latest = _task.lastFollowUp;
    if (latest != null && _waitingService.isWaitingResult(latest.result)) {
      return 'در انتظار پاسخ';
    }
    return 'در انتظار انجام';
  }

  Color _statusColor() {
    if (_task.completed) return _done;
    final latest = _task.lastFollowUp;
    if (latest != null && _waitingService.isWaitingResult(latest.result)) {
      return _waiting;
    }
    return _task.priority == TaskPriority.high ? _danger : _brand;
  }

  String? _resultLabel(FollowUp followUp) {
    if (_waitingService.isWaitingResult(followUp.result)) return 'منتظر پاسخ';
    final value = followUp.result?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  Future<void> _edit() async {
    final edit = widget.onEdit;
    if (edit == null) return;
    final updated = await edit(_task);
    if (!mounted || updated == null) return;
    setState(() {
      _task = updated;
      _selectedOccurrence = _resolveSelectedOccurrence(_selectedOccurrence);
    });
  }

  Task _copyTaskForQuickUpdate() =>
      Task.fromJson(Map<String, dynamic>.from(_task.toJson()));

  Future<void> _commitQuickUpdate(Task updated) async {
    final save = widget.onQuickUpdate;
    if (save == null) return;
    try {
      updated.updatedAt = DateTime.now();
      final persisted = await save(updated);
      if (!mounted || persisted == null) return;
      setState(() {
        _task = persisted;
        _selectedOccurrence = _resolveSelectedOccurrence(_selectedOccurrence);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('ذخیره تغییر انجام نشد؛ دوباره تلاش کنید')));
    }
  }

  DateTime _quickPresetDate(String preset) {
    final now = widget.now ?? IranClock.wallClockNow();
    final today = DateTime(now.year, now.month, now.day);
    switch (preset) {
      case 'today': return today.add(const Duration(hours: 17));
      case 'tomorrow': return today.add(const Duration(days: 1, hours: 9));
      case 'next-week': return today.add(const Duration(days: 7, hours: 9));
      default: throw ArgumentError.value(preset, 'preset');
    }
  }

  Future<void> _selectDuePreset(String preset) async {
    if (preset == 'custom') { await _edit(); return; }
    if (widget.onQuickUpdate == null) return;
    final updated = _copyTaskForQuickUpdate();
    if (preset == 'clear') {
      updated.dueDate = null;
      updated.allDay = false;
    } else {
      updated.dueDate = _quickPresetDate(preset);
      updated.allDay = false;
    }
    await _commitQuickUpdate(updated);
  }

  Future<void> _selectRecurrencePreset(String preset) async {
    if (preset == 'custom') { await _edit(); return; }
    if (widget.onQuickUpdate == null) return;
    final updated = _copyTaskForQuickUpdate();
    if (preset == 'off') {
      final existing = updated.recurrence;
      if (existing != null) {
        updated.recurrence = RecurrenceRule(
          frequency: existing.frequency,
          interval: existing.interval,
          startDate: existing.startDate,
          endDate: existing.endDate,
          count: existing.count,
          active: false,
          trackingLevel: existing.trackingLevel,
        );
      }
    } else {
      final existing = updated.recurrence;
      updated.recurrence = RecurrenceRule(
        frequency: preset == 'daily' ? RecurrenceFrequency.daily : RecurrenceFrequency.weekly,
        interval: existing?.interval ?? 1,
        startDate: existing?.startDate ?? updated.dueDate,
        endDate: existing?.endDate,
        count: existing?.count,
        active: true,
        trackingLevel: existing?.trackingLevel ?? RecurrenceTrackingLevel.normal,
      );
    }
    await _commitQuickUpdate(updated);
  }

  bool _sameReminderMinute(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day &&
      a.hour == b.hour && a.minute == b.minute;

  Future<void> _selectReminderPreset(String preset) async {
    if (preset == 'custom') { await _edit(); return; }
    if (widget.onQuickUpdate == null) return;
    final updated = _copyTaskForQuickUpdate();
    final scheduledAt = _quickPresetDate(preset);
    final hasUnmigratedLegacyReminder =
        updated.legacyTaskReminderMigrationVersion < 1 &&
        updated.reminderDate != null &&
        !updated.taskReminders.any((item) => item.isLegacyTaskReminder);
    final duplicateReminder = updated.taskReminders.any(
          (r) => !r.isAllDay && _sameReminderMinute(r.date, scheduledAt),
        ) ||
        (hasUnmigratedLegacyReminder &&
            _sameReminderMinute(updated.reminderDate!, scheduledAt));
    if (duplicateReminder) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('این یادآور قبلاً ثبت شده است')));
      }
      return;
    }
    var sequence = updated.nextReminderSequence;
    for (final item in updated.taskReminders) {
      if (item.sequence >= sequence) sequence = item.sequence + 1;
    }
    updated.taskReminders = <TaskReminder>[
      ...updated.taskReminders,
      TaskReminder(
        id: 'task-reminder-${_task.id}-${DateTime.now().microsecondsSinceEpoch}',
        title: 'یادآور',
        date: scheduledAt,
        sequence: sequence,
      ),
    ];
    updated.nextReminderSequence = sequence + 1;
    await _commitQuickUpdate(updated);
  }

  String _recurrenceSummary() {
    final rule = _task.recurrence;
    if (rule == null || !rule.active) return 'بدون تکرار';
    switch (rule.frequency) {
      case RecurrenceFrequency.daily: return rule.interval == 1 ? 'روزانه' : 'هر ${rule.interval} روز';
      case RecurrenceFrequency.weekly: return rule.interval == 1 ? 'هفتگی' : 'هر ${rule.interval} هفته';
      case RecurrenceFrequency.monthly: return rule.interval == 1 ? 'ماهانه' : 'هر ${rule.interval} ماه';
      case RecurrenceFrequency.yearly: return rule.interval == 1 ? 'سالانه' : 'هر ${rule.interval} سال';
      case RecurrenceFrequency.oncePerDay: return 'یک‌بار در روز';
      case RecurrenceFrequency.minutes: return 'هر ${rule.interval} دقیقه';
      case RecurrenceFrequency.hours: return 'هر ${rule.interval} ساعت';
    }
  }

  String _remindersSummary() {
    final reminders = List<TaskReminder>.of(_detailReminders)..sort((a,b)=>a.date.compareTo(b.date));
    if (reminders.isEmpty) return 'ثبت نشده';
    final next = reminders.first;
    return '${reminders.length} مورد · بعدی: ${next.isAllDay ? _date(next.date) : _dateTime(next.date)}';
  }

  Widget _actionRow({
    required Key key, required IconData icon, required String title,
    required String value, required List<PopupMenuEntry<String>> items,
    required ValueChanged<String> onSelected, Key? valueKey,
  }) {
    return PopupMenuButton<String>(
      key: key,
      enabled: widget.onQuickUpdate != null || widget.onEdit != null,
      tooltip: '$title؛ تغییر',
      onSelected: onSelected,
      itemBuilder: (_) => items,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56, minWidth: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Row(children: [
            SizedBox(width: 48, height: 48, child: Center(child: Icon(icon, color: _brand, size: 21))),
            const SizedBox(width: 8),
            Expanded(child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(value, key: valueKey, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            )),
            const SizedBox(width: 8),
            const Icon(Icons.expand_more, color: _muted),
          ]),
        ),
      ),
    );
  }

  Widget _operationalActionsCard() {
    final dueValue = _task.dueDate == null ? 'بدون موعد انجام'
        : _task.allDay ? _date(_task.dueDate!) : _dateTime(_task.dueDate!);
    final quickEnabled = widget.onQuickUpdate != null;
    final customEnabled = widget.onEdit != null;
    return _card(
      key: const ValueKey('task-detail-action-rows'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitle('زمان‌بندی و یادآورها', Icons.tune_rounded),
        const SizedBox(height: 8),
        _actionRow(
          key: const ValueKey('task-detail-due-row'), icon: Icons.event_outlined,
          title: 'موعد انجام', value: dueValue,
          valueKey: const ValueKey('task-detail-due-date'),
          onSelected: _selectDuePreset,
          items: [
            PopupMenuItem(value: 'today', enabled: quickEnabled, child: const Text('امروز · ۱۷:۰۰')),
            PopupMenuItem(value: 'tomorrow', enabled: quickEnabled, child: const Text('فردا · ۰۹:۰۰')),
            PopupMenuItem(value: 'next-week', enabled: quickEnabled, child: const Text('هفته آینده · ۰۹:۰۰')),
            PopupMenuItem(value: 'clear', enabled: quickEnabled && _task.dueDate != null, child: const Text('حذف موعد')),
            const PopupMenuDivider(),
            PopupMenuItem(value: 'custom', enabled: customEnabled, child: const Text('انتخاب سفارشی')),
          ],
        ),
        const Divider(height: 1, color: ArvinColors.border),
        _actionRow(
          key: const ValueKey('task-detail-recurrence-row'), icon: Icons.repeat_rounded,
          title: 'تکرار', value: _recurrenceSummary(),
          onSelected: _selectRecurrencePreset,
          items: [
            PopupMenuItem(value: 'off', enabled: quickEnabled && _task.recurrence != null, child: const Text('بدون تکرار')),
            PopupMenuItem(value: 'daily', enabled: quickEnabled, child: const Text('روزانه')),
            PopupMenuItem(value: 'weekly', enabled: quickEnabled, child: const Text('هفتگی')),
            const PopupMenuDivider(),
            PopupMenuItem(value: 'custom', enabled: customEnabled, child: const Text('تنظیم سفارشی')),
          ],
        ),
        const Divider(height: 1, color: ArvinColors.border),
        _actionRow(
          key: const ValueKey('task-detail-reminders-row'), icon: Icons.notifications_none_outlined,
          title: 'یادآورها', value: _remindersSummary(),
          onSelected: _selectReminderPreset,
          items: [
            PopupMenuItem(value: 'today', enabled: quickEnabled, child: const Text('امروز · ۱۷:۰۰')),
            PopupMenuItem(value: 'tomorrow', enabled: quickEnabled, child: const Text('فردا · ۰۹:۰۰')),
            PopupMenuItem(value: 'next-week', enabled: quickEnabled, child: const Text('هفته آینده · ۰۹:۰۰')),
            const PopupMenuDivider(),
            PopupMenuItem(value: 'custom', enabled: customEnabled, child: const Text('مدیریت یادآورها')),
          ],
        ),
      ]),
    );
  }

  Future<void> _openReport() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => TaskReportPage(tasks: [_task])),
    );
  }

  Future<void> _addFollowUp() async {
    final add = widget.onAddFollowUp;
    if (add == null) return;
    final followUp = await Navigator.of(context).push<FollowUp>(
      MaterialPageRoute<FollowUp>(builder: (_) => const FollowUpEntryPage()),
    );
    if (!mounted || followUp == null) return;
    final updated = await add(_task, followUp);
    if (mounted) setState(() => _task = updated);
  }

  Future<void> _editFollowUp(FollowUp existing) async {
    final updated = await Navigator.of(context).push<FollowUp>(
      MaterialPageRoute<FollowUp>(
        builder: (_) => FollowUpEntryPage(initialFollowUp: existing),
      ),
    );
    if (!mounted || updated == null) return;

    try {
      final handler = widget.onEditFollowUp;
      final persisted = handler != null
          ? await handler(_task, updated)
          : await _persistFollowUpUpdate(updated);
      if (!mounted) return;
      final index = _task.followUps.indexWhere((item) => item.id == persisted.id);
      if (index < 0) return;
      setState(() {
        final history = List<FollowUp>.of(_task.followUps);
        history[index] = persisted;
        _task.followUps = history;
        _task.updatedAt = DateTime.now();
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('ویرایش پیگیری انجام نشد؛ دوباره تلاش کنید')));
    }
  }

  Future<FollowUp> _persistFollowUpUpdate(FollowUp updated) async {
    final writer = FollowUpWriteCoordinator(
      repository: const FollowUpRepository(),
      reminderReschedule: AndroidFollowUpReminderScheduler().reschedule,
    );
    await writer.update(_task.id, updated);
    return updated;
  }

  Widget _badge(String label, Color color, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: .20)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 4)],
          Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _card({required Widget child, Key? key}) {
    return Container(
      key: key,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ArvinColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ArvinColors.border),
        boxShadow: const [BoxShadow(color: ArvinColors.shadowSoft, blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: child,
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 19, color: _brand),
        const SizedBox(width: 7),
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _summaryCard() {
    final statusColor = _statusColor();
    return _card(
      key: const ValueKey('task-detail-summary-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  _task.title,
                  key: const ValueKey('task-detail-title'),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.25),
                ),
              ),
              _badge(_statusLabel(), statusColor, icon: _task.completed ? Icons.check_circle_outline : Icons.track_changes_outlined),
            ],
          ),
          if (_task.description.trim().isNotEmpty) ...[
            const SizedBox(height: 9),
            ArvinExpandableText(
              text: _task.description.trim(),
              textKey: const ValueKey('task-detail-description'),
              maxLines: 3,
              style: const TextStyle(color: Color(0xFF55566B), height: 1.55),
            ),
          ],
          const SizedBox(height: 12),
          if (_task.category?.trim().isNotEmpty == true ||
              _task.tags.isNotEmpty ||
              widget.projectTitle?.trim().isNotEmpty == true ||
              _resolvedCenterTitle?.trim().isNotEmpty == true) ...[
            TaxonomyIconRow(
              project: widget.projectTitle,
              category: _task.category,
              tags: _task.tags,
              maxTags: 3,
            ),
            const SizedBox(height: 7),
          ],
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (_task.category?.trim().isNotEmpty == true)
                _badge(_task.category!.trim(), ArvinColors.category, icon: Icons.folder_outlined),
              if (_resolvedCenterTitle?.trim().isNotEmpty == true)
                _badge(
                  _resolvedCenterTitle!.trim(),
                  ArvinColors.primary,
                  icon: Icons.business_outlined,
                ),
              if (_task.priority != TaskPriority.none)
                _badge(
                  switch (_task.priority) {
                    TaskPriority.high => 'اهمیت زیاد',
                    TaskPriority.medium => 'اهمیت متوسط',
                    TaskPriority.low => 'اهمیت کم',
                    TaskPriority.none => '',
                  },
                  _task.priority == TaskPriority.high ? _danger : _waiting,
                  icon: Icons.flag_outlined,
                ),
              for (final tag in _task.tags.take(4))
                _badge('#${tag.trim()}', ArvinColors.tag, icon: Icons.sell_outlined),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _actionRowsCard() => _operationalActionsCard();

  static String _uncheckedChecklistItem(String item) {
    final value = item.trim();
    final label = value.startsWith('[x]') || value.startsWith('[ ]')
        ? value.substring(3).trim()
        : value;
    return '[ ] $label';
  }

  List<String> _normalizedChecklist() {
    final occurrence = _selectedOccurrence;
    final stored = occurrence == null
        ? null
        : _task.checklistOccurrences[occurrence.toIso8601String()];
    final source = stored ??
        (occurrence == null
            ? _task.checklist
            : _task.checklist.map(_uncheckedChecklistItem).toList());
    return source.map((item) {
      final value = item.trim();
      if (value.startsWith('[x] ')) return value;
      if (value.startsWith('[ ] ')) return value;
      if (value.startsWith('[x]')) return '[x] ${value.substring(3).trim()}';
      if (value.startsWith('[ ]')) return '[ ] ${value.substring(3).trim()}';
      return '[ ] $value';
    }).toList();
  }

  Future<void> _toggleChecklistItem(int index) async {
    final occurrence = _selectedOccurrence;
    final next = _normalizedChecklist();
    final current = next[index];
    next[index] = current.startsWith('[x] ')
        ? '[ ] ${current.substring(4)}'
        : '[x] ${current.substring(4)}';
    final Task? updated;
    if (occurrence != null) {
      final handler = widget.onOccurrenceChecklistChanged;
      if (handler == null) return;
      updated = await handler(_task, occurrence, next);
    } else {
      if (_task.recurrence?.active == true) return;
      final handler = widget.onChecklistChanged;
      if (handler == null) return;
      updated = await handler(_task, next);
    }
    final updatedTask = updated;
    if (!mounted || updatedTask == null) return;
    setState(() => _task = updatedTask);
  }

  Widget _checklistCard() {
    if (!_task.checklistEnabled || _task.checklist.isEmpty) {
      return const SizedBox.shrink();
    }
    final occurrences = _availableChecklistOccurrences();
    final recurring = _task.recurrence?.active == true;
    final occurrence = _selectedOccurrence;
    final items = _normalizedChecklist();
    final completed = items.where((item) => item.startsWith('[x] ')).length;
    final canEdit = recurring
        ? occurrence != null && widget.onOccurrenceChecklistChanged != null
        : widget.onChecklistChanged != null;
    return _card(
      key: const ValueKey('task-detail-checklist'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _sectionTitle('چک‌لیست', Icons.checklist_rounded),
              const Spacer(),
              Text(
                '$completed/${items.length}',
                key: const ValueKey('task-detail-checklist-progress'),
                style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          if (recurring && occurrences.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('نوبت اجرا', style: TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButton<DateTime>(
                    key: const ValueKey('task-detail-occurrence-selector'),
                    isExpanded: true,
                    value: occurrence,
                    items: occurrences.map((date) => DropdownMenuItem<DateTime>(
                      key: ValueKey('task-detail-occurrence-option-${date.toIso8601String()}'),
                      value: date,
                      child: Text(_dateTime(date)),
                    )).toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _selectedOccurrence = value);
                    },
                  ),
                ),
              ],
            ),
          ],
          if (recurring && occurrences.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('برای این کار نوبت فعالی در برنامه وجود ندارد.'),
            ),
          const SizedBox(height: 8),
          for (var index = 0; index < items.length; index++)
            Material(
              color: Colors.transparent,
              child: CheckboxListTile(
                key: ValueKey('task-detail-checklist-item-$index'),
                value: items[index].startsWith('[x] '),
                onChanged: !canEdit
                    ? null
                    : (_) => _toggleChecklistItem(index),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(items[index].substring(4)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _latestCard(FollowUp? latest, DateTime now) {
    return _card(
      key: const ValueKey('task-detail-latest-followup'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('آخرین پیگیری', Icons.bolt_outlined),
          const SizedBox(height: 10),
          if (latest == null)
            const Text('هنوز پیگیری ثبت نشده است', style: TextStyle(color: _muted))
          else ...[
            Text(
              latest.note.trim().isEmpty ? 'پیگیری' : latest.note.trim(),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 5),
            Text(_dateTime(latest.dateTime), style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w700)),
            const SizedBox(height: 7),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '● ${_elapsedFormatter.since(latest.dateTime, now: now)}',
                    key: const ValueKey('task-detail-latest-followup-elapsed'),
                    style: const TextStyle(color: _brand, fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ),
                if (_resultLabel(latest) != null) _badge(_resultLabel(latest)!, _waitingService.isWaitingResult(latest.result) ? _waiting : _brand),
                IconButton(
                  key: ValueKey('task-detail-latest-edit-followup-${latest.id}'),
                  onPressed: () => _editFollowUp(latest),
                  tooltip: 'ویرایش پیگیری',
                  icon: const Icon(Icons.edit_outlined, size: 19),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _timeline(List<FollowUp> history) {
    if (history.isEmpty) return const SizedBox.shrink();
    return _card(
      key: const ValueKey('task-detail-timeline'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('سوابق پیگیری کار', Icons.timeline_outlined),
          const SizedBox(height: 12),
          for (var index = 0; index < history.length; index++)
            _timelineItem(
              history[index],
              previous: index + 1 < history.length ? history[index + 1] : null,
              isLast: index == history.length - 1,
              isLatest: index == 0,
            ),
        ],
      ),
    );
  }

  Widget _timelineItem(FollowUp followUp, {required FollowUp? previous, required bool isLast, required bool isLatest}) {
    final result = _resultLabel(followUp);
    final color = _waitingService.isWaitingResult(followUp.result) ? _waiting : _brand;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 24,
          child: Column(
            children: [
              Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              if (!isLast)
                Container(width: 2, height: 65, color: ArvinColors.timelineLine),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            key: ValueKey('task-detail-followup-${followUp.id}'),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  followUp.note.trim().isEmpty ? 'پیگیری' : followUp.note.trim(),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(_dateTime(followUp.dateTime), style: const TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w700)),
                if (result != null && !isLatest) ...[
                  const SizedBox(height: 5),
                  Text(result, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
                ],
                if (previous != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'فاصله از پیگیری قبلی: ${_elapsedFormatter.interval(followUp.dateTime, previous.dateTime)}',
                      key: ValueKey('task-detail-followup-interval-${followUp.id}'),
                      style: const TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
                IconButton(
                  key: ValueKey('task-detail-edit-followup-${followUp.id}'),
                  onPressed: () => _editFollowUp(followUp),
                  tooltip: 'ویرایش پیگیری',
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }


  @override
  Widget build(BuildContext context) {
    final latest = _task.lastFollowUp;
    final history = _task.orderedFollowUps;
    final now = widget.now ?? DateTime.now();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        key: const ValueKey('task-detail-page'),
        backgroundColor: ArvinColors.background,
        appBar: AppBar(
          backgroundColor: ArvinColors.homeHeader,
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Text('جزئیات کار'),
          actions: [
            IconButton(
              key: const ValueKey('task-detail-edit'),
              tooltip: 'ویرایش',
              onPressed: widget.onEdit == null ? null : _edit,
              icon: const Icon(Icons.edit_outlined),
            ),
            PopupMenuButton<String>(
              key: const ValueKey('task-detail-more'),
              tooltip: 'بیشتر',
              onSelected: (value) {
                if (value == 'report') _openReport();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'report',
                  child: ListTile(
                    key: ValueKey('task-detail-report'),
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.picture_as_pdf_outlined),
                    title: Text('PDF، چاپ و اشتراک‌گذاری'),
                  ),
                ),
              ],
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              if (!(_task.completed))
                Expanded(
                  child: FilledButton.icon(
                    key: const ValueKey('task-detail-add-followup'),
                    onPressed: widget.onAddFollowUp == null ? null : _addFollowUp,
                    icon: const Icon(Icons.add),
                    label: const Text('افزودن پیگیری'),
                  ),
                ),
              if (!_task.completed) const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('task-detail-complete'),
                  onPressed: widget.onComplete == null
                      ? null
                      : () async {
                          final updated = await widget.onComplete!(_task);
                          if (!mounted || updated == null) return;
                          setState(() => _task = updated);
                        },
                  icon: Icon(
                    _task.completed
                        ? Icons.check_circle
                        : Icons.check_circle_outline,
                    color: _task.completed ? ArvinColors.tag : ArvinColors.primary,
                  ),
                  label: Text(
                    _task.completed ? 'بازگشت به انجام‌نشده' : 'انجام کار',
                  ),
                ),
              ),
            ],
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          children: [
            _summaryCard(),
            const SizedBox(height: 10),
            _actionRowsCard(),
            if (_task.checklistEnabled && _task.checklist.isNotEmpty) ...[
              const SizedBox(height: 10),
              _checklistCard(),
            ],
            const SizedBox(height: 10),
            _latestCard(latest, now),
            if (history.isNotEmpty) ...[
              const SizedBox(height: 10),
              _timeline(history),
            ],
            if (_detailReminders.isNotEmpty) ...[
              const SizedBox(height: 10),
              _card(
                key: const ValueKey('task-detail-reminders'),
                child: Column(
                  children: [
                    for (var index = 0; index < _detailReminders.length; index++) ...[
                      if (index > 0)
                        const Divider(height: 18, color: ArvinColors.border),
                      Row(
                        key: ValueKey('task-detail-reminder-${_detailReminders[index].id}'),
                        children: [
                          const Icon(Icons.notifications_none_outlined, color: ArvinColors.reminder),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              _detailReminders[index].title.trim().isEmpty
                                  ? 'یادآور'
                                  : _detailReminders[index].title.trim(),
                              style: const TextStyle(color: _muted, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _detailReminders[index].isAllDay
                                ? _date(_detailReminders[index].date)
                                : _dateTime(_detailReminders[index].date),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
