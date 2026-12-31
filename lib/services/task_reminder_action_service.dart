import '../follow_up_repository.dart';
import '../models/task.dart';
import 'follow_up_reminder_projection.dart';
import 'iran_clock.dart';
import 'task_store.dart';

/// Executes reminder actions against the existing canonical TaskStore.
class TaskReminderActionService {
  /// TaskReminder persistence is minute-precision. Notification payloads may
  /// carry transient seconds/milliseconds from their original DateTime, so
  /// identity validation must compare the same canonical scheduled minute.
  static bool matchesScheduledMinute(DateTime left, DateTime right) =>
      left.year == right.year &&
      left.month == right.month &&
      left.day == right.day &&
      left.hour == right.hour &&
      left.minute == right.minute;

  static bool matchesScheduledDay(DateTime left, DateTime right) =>
      left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;

  const TaskReminderActionService({
    TaskStore? taskStore,
    FollowUpRepository? followUpRepository,
    this.stopAlarmAudio,
    this.cancelNotification,
    this.reminderReschedule,
    this.now,
    this.wallClockNow,
  })  : _taskStore = taskStore,
        _followUpRepository = followUpRepository;

  final TaskStore? _taskStore;
  final FollowUpRepository? _followUpRepository;
  final Future<void> Function(FollowUpReminderCandidate candidate)? stopAlarmAudio;
  final Future<void> Function(FollowUpReminderCandidate candidate)? cancelNotification;
  final Future<void> Function()? reminderReschedule;
  final DateTime Function()? now;
  final DateTime Function()? wallClockNow;

  TaskStore get _store => _taskStore ?? TaskStore();
  FollowUpRepository get _followUps =>
      _followUpRepository ?? const FollowUpRepository();
  DateTime get _now => (now ?? DateTime.now).call();
  DateTime get _wallClockNow =>
      (wallClockNow ?? now ?? IranClock.wallClockNow).call();

  Future<void> stopCurrentAudio(FollowUpReminderCandidate candidate) async {
    final stop = stopAlarmAudio;
    if (stop == null) {
      throw StateError('Reminder audio control is not connected.');
    }
    await stop(candidate);
  }

  Future<void> addFollowUp(
    FollowUpReminderCandidate candidate,
    FollowUp followUp,
  ) async {
    if (followUp.id.trim().isEmpty) {
      throw ArgumentError.value(followUp.id, 'followUp.id');
    }
    await _followUps.addValidated(
      candidate.taskId,
      followUp,
      validate: (task) {
        if (task.completed || task.archived || task.trashed) {
          throw StateError('Task is no longer active: ${candidate.taskId}');
        }
        // Validate stable Reminder identity and scheduled time while holding
        // the same TaskStore mutation lock used to append the FollowUp.
        _currentReminder(task, candidate);
      },
    );
    await _reschedule();
  }

  /// Rejects stale notifications rather than overwriting a newer Reminder edit.
  Future<void> snooze(
    FollowUpReminderCandidate candidate,
    DateTime newDateTime,
  ) async {
    if (!candidate.isTaskReminder) {
      throw StateError('Only a Task Reminder can be snoozed here.');
    }
    final nowValue = _now;
    if (!newDateTime.isAfter(_wallClockNow)) {
      throw ArgumentError.value(
        newDateTime,
        'newDateTime',
        'Snooze time must be in the future.',
      );
    }

    await _store.mutate<void>((tasks) {
      final task = _requiredActiveTask(tasks, candidate.taskId);
      final reminder = _currentReminder(task, candidate);
      final index = task.taskReminders.indexOf(reminder);
      task.taskReminders[index] = reminder.copyWith(
        date: newDateTime,
        isAllDay: false,
      );
      task.updatedAt = nowValue;
    });
    await _reschedule();
  }

  /// Completes the same Task and retains Reminder history.
  /// Repeated delivery for an already-completed Task is safely idempotent.
  Future<void> completeTask(FollowUpReminderCandidate candidate) async {
    final nowValue = _now;
    await _store.mutate<void>((tasks) {
      final index = tasks.indexWhere((task) => task.id == candidate.taskId);
      if (index < 0) throw StateError('Task not found: ${candidate.taskId}');
      final task = tasks[index];
      if (task.archived || task.trashed) {
        throw StateError('Task is no longer active: ${candidate.taskId}');
      }
      if (task.completed) return;
      if (candidate.isTaskReminder) {
        _currentReminder(task, candidate);
      }
      task.setCompleted(true, at: nowValue);
      task.updatedAt = nowValue;
    });
    await cancelNotification?.call(candidate);
    await _reschedule();
  }

  TaskReminder _currentReminder(
    Task task,
    FollowUpReminderCandidate candidate,
  ) {
    final TaskReminder? reminder;
    if (candidate.taskReminderId != null) {
      final matches = task.taskReminders.where(
        (item) => item.id == candidate.taskReminderId,
      );
      reminder = matches.isEmpty ? null : matches.first;
    } else {
      final matches = task.taskReminders.where(
        (item) => item.isLegacyTaskReminder,
      );
      reminder = matches.isEmpty ? null : matches.first;
    }
    if (reminder == null) {
      throw StateError('Reminder no longer exists for ${candidate.stableKey}.');
    }
    final matchesSchedule = reminder.isAllDay
        ? matchesScheduledDay(reminder.date, candidate.scheduledAt)
        : matchesScheduledMinute(reminder.date, candidate.scheduledAt);
    if (!matchesSchedule) {
      throw StateError('Reminder changed after notification was scheduled.');
    }
    return reminder;
  }

  Task _requiredActiveTask(List<Task> tasks, String taskId) {
    final index = tasks.indexWhere((task) => task.id == taskId);
    if (index < 0) throw StateError('Task not found: $taskId');
    final task = tasks[index];
    if (task.completed || task.archived || task.trashed) {
      throw StateError('Task is no longer active: $taskId');
    }
    return task;
  }

  Future<void> _reschedule() async {
    await reminderReschedule?.call();
  }
}
