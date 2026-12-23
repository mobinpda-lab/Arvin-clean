import 'dart:async';
import 'package:flutter/material.dart';
import '../android_follow_up_reminder_scheduler.dart';
import '../arvin_colors.dart';
import '../follow_up_entry_page.dart';
import '../models/task.dart';
import '../models/goal_project.dart';
import '../follow_up_reminder_notification_service.dart';
import '../services/follow_up_reminder_projection.dart';
import '../services/persian_date_formatter.dart';
import '../services/reminder_alarm_audio.dart';
import '../services/task_reminder_action_service.dart';
import '../services/task_store.dart';
import '../services/project_store.dart';
import 'persian_date_picker.dart';
import 'universal_arvin_time_picker.dart';

typedef ReminderWindowDatePicker = Future<DateTime?> Function(
  BuildContext context,
  DateTime initialDate,
);
typedef ReminderWindowTimePicker = Future<TimeOfDay?> Function(
  BuildContext context,
  TimeOfDay initialTime,
);

class TaskReminderWindow extends StatefulWidget {
  const TaskReminderWindow({
    super.key,
    required this.candidate,
    this.actionService,
    this.datePicker,
    this.timePicker,
  });
  final FollowUpReminderCandidate candidate;
  final TaskReminderActionService? actionService;
  final ReminderWindowDatePicker? datePicker;
  final ReminderWindowTimePicker? timePicker;

  @override
  State<TaskReminderWindow> createState() => _TaskReminderWindowState();
}

class _TaskReminderWindowState extends State<TaskReminderWindow> {
  final _store = TaskStore();
  final _notifications = FollowUpReminderNotificationService();
  static const _format = PersianDateFormatter();
  late final _actions = widget.actionService ?? TaskReminderActionService(
    taskStore: _store,
    stopAlarmAudio: (candidate) async {
      await ReminderAlarmAudio.stop();
      _alarmAudioStarted = false;
      await _notifications.dismiss(candidate);
    },
    cancelNotification: _notifications.dismiss,
    reminderReschedule: AndroidFollowUpReminderScheduler().reschedule,
  );
  Task? _task;
  ProjectPlan? _project;
  bool _busy = false;
  bool _stale = false;
  bool _alarmAudioStarted = false;
  bool _audioUnavailable = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final tasks = await _store.load();
      final matches = tasks.where((task) => task.id == widget.candidate.taskId);
      if (!mounted) return;
      if (matches.isEmpty) {
        setState(() => _stale = true);
        return;
      }
      final task = matches.first;
      final reminders = task.taskReminders.where((item) =>
          widget.candidate.taskReminderId == null
              ? item.isLegacyTaskReminder
              : item.id == widget.candidate.taskReminderId);
      if (reminders.isEmpty || task.completed || task.archived || task.trashed) {
        setState(() => _stale = true);
        return;
      }
      final reminder = reminders.first;
      final at = reminder.isAllDay
          ? DateTime(reminder.date.year, reminder.date.month, reminder.date.day, 9)
          : reminder.date;
      // TaskReminder is persisted as a local date plus HH:mm. The
      // notification payload may still carry sub-minute seconds from the
      // original DateTime; comparing full instants would incorrectly mark a
      // valid reminder stale after the canonical round-trip.
      bool sameScheduledMinute(DateTime left, DateTime right) {
        final a = left.toLocal();
        final b = right.toLocal();
        return a.year == b.year &&
            a.month == b.month &&
            a.day == b.day &&
            a.hour == b.hour &&
            a.minute == b.minute;
      }

      if (!sameScheduledMinute(at, widget.candidate.scheduledAt)) {
        setState(() => _stale = true);
        return;
      }
      ProjectPlan? project;
      final projectId = task.projectId;
      if (projectId != null && projectId.trim().isNotEmpty) {
        try {
          final projects = await ProjectStore().load();
          for (final value in projects) {
            if (value.id == projectId) {
              project = value;
              break;
            }
          }
        } catch (_) {
          // Task and Reminder remain usable when project metadata is unavailable.
        }
      }
      if (!mounted) return;
      setState(() {
        _task = task;
        _project = project;
      });
      try {
        await ReminderAlarmAudio.start();
        if (!mounted) {
          await ReminderAlarmAudio.stop();
          return;
        }
        _alarmAudioStarted = true;
      } catch (_) {
        if (mounted) setState(() => _audioUnavailable = true);
      }
    } catch (_) {
      if (mounted) setState(() => _stale = true);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy || _stale) return;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('یادآور تغییر کرده یا عملیات انجام نشد؛ اطلاعات حفظ شد.')),
        );
      }
    }
  }

  Future<void> _followUp() async {
    if (_busy || _stale) return;
    final result = await Navigator.of(context).push<FollowUp>(
      MaterialPageRoute<FollowUp>(
        builder: (_) => FollowUpEntryPage(initialDateTime: DateTime.now()),
      ),
    );
    if (!mounted || result == null) return;
    await _run(() => _actions.addFollowUp(widget.candidate, result));
  }

  Future<void> _snooze() async {
    if (_busy || _stale) return;
    final now = DateTime.now();
    final date = await (widget.datePicker ??
        (context, initialDate) => showPersianDatePicker(
              context: context,
              initialDate: initialDate,
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
              helpText: 'تاریخ یادآوری دوباره',
            ))(context, now);
    if (date == null || !mounted) return;
    final time = await (widget.timePicker ??
        (context, initialTime) => showUniversalArvinTimePicker(
              context: context,
              initialTime: initialTime,
              helpText: 'ساعت یادآوری دوباره',
            ))(
      context,
      TimeOfDay.fromDateTime(now.add(const Duration(minutes: 15))),
    );
    if (time == null || !mounted) return;
    final next = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    if (!next.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('زمان جدید باید در آینده باشد.')),
      );
      return;
    }
    await _run(() => _actions.snooze(widget.candidate, next));
  }

  Widget _button(String text, IconData icon, Color color, VoidCallback action,
      {bool primary = false, Key? key}) {
    final child = Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, size: 19), const SizedBox(width: 8), Text(text),
    ]);
    return SizedBox(
      width: double.infinity,
      child: primary
          ? FilledButton(
              key: key, onPressed: _busy ? null : action,
              style: FilledButton.styleFrom(
                backgroundColor: color, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                minimumSize: const Size.fromHeight(48),
              ), child: child)
          : OutlinedButton(
              key: key, onPressed: _busy ? null : action,
              style: OutlinedButton.styleFrom(
                foregroundColor: color,
                side: BorderSide(color: color.withValues(alpha: .5)),
                padding: const EdgeInsets.symmetric(vertical: 13),
                minimumSize: const Size.fromHeight(48),
              ), child: child),
    );
  }

  @override
  void dispose() {
    if (_alarmAudioStarted) {
      unawaited(ReminderAlarmAudio.stop());
      _alarmAudioStarted = false;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final task = _task;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        backgroundColor: ArvinColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: _stale
                ? Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.notifications_off_outlined, size: 38),
                    const SizedBox(height: 12),
                    const Text('این یادآور دیگر فعال نیست',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    const Text('زمان یا وضعیت کار تغییر کرده است.'),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: () => Navigator.pop(context), child: const Text('بستن')),
                  ])
                : task == null
                    ? const SizedBox(height: 150, child: Center(child: CircularProgressIndicator()))
                    : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.notifications_active_outlined,
                                color: ArvinColors.reminder,
                                size: 28,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Directionality(
                                  textDirection: TextDirection.rtl,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        task.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 19,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      if (_project != null)
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width: 9,
                                              height: 9,
                                              decoration: BoxDecoration(
                                                color: Color(_project!.colorValue),
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Flexible(
                                              child: Text(
                                                _project!.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: ArvinColors.textSecondary,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                          ],
                                        )
                                      else
                                        Text(
                                          task.projectId == null
                                              ? 'بدون پروژه'
                                              : 'پروژه در دسترس نیست',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: ArvinColors.textSecondary,
                                            fontSize: 13,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Directionality(
                                textDirection: TextDirection.rtl,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      _format.formatTime(
                                        widget.candidate.scheduledAt.hour,
                                        widget.candidate.scheduledAt.minute,
                                      ),
                                      style: const TextStyle(
                                        color: ArvinColors.reminderDark,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      _format.format(
                                        widget.candidate.scheduledAt,
                                        usePersianDate: true,
                                      ),
                                      style: const TextStyle(
                                        color: ArvinColors.textSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (_audioUnavailable) ...[
                          const Text(
                            'صدای زنگ در این دستگاه فعال نشد؛ عملیات یادآور همچنان در دسترس است.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: ArvinColors.textSecondary),
                          ),
                          const SizedBox(height: 8),
                        ],
                        const SizedBox(height: 16),
                        _button('توقف زنگ', Icons.volume_off_outlined, ArvinColors.neutral,
                            () => _run(() => _actions.stopCurrentAudio(widget.candidate)),
                            key: const ValueKey('reminder-window-stop')),
                        const SizedBox(height: 8),
                        _button('پیگیری', Icons.reply_rounded, ArvinColors.project, _followUp,
                            key: const ValueKey('reminder-window-follow-up')),
                        const SizedBox(height: 8),
                        _button('تعویق', Icons.snooze_rounded, ArvinColors.reminderDark, _snooze,
                            key: const ValueKey('reminder-window-snooze')),
                        const SizedBox(height: 8),
                        _button('تکمیل', Icons.check_circle_outline_rounded, ArvinColors.taskStatusGreen,
                            () => _run(() => _actions.completeTask(widget.candidate)),
                            primary: true, key: const ValueKey('reminder-window-complete')),
                        if (_busy) ...[
                          const SizedBox(height: 12), const LinearProgressIndicator(),
                        ],
                      ]),
          ),
        ),
      ),
    );
  }
}
