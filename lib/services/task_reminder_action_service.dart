import '../follow_up_repository.dart';
import '../models/task.dart';
import 'follow_up_reminder_projection.dart';
import 'task_store.dart';

/// Executes the four Task-reminder actions against the existing canonical
/// TaskStore. It never creates a second reminder store or scheduler.
class TaskReminderActionService {
  const TaskReminderActionService({
    TaskStore? taskStore,
    FollowUpRepository? followUpRepository,
    this.stopAlarmAudio,
    this.cancelNotification,
    this.reminderReschedule,
    this.now,
  })  : _taskStore = taskStore,
        _followUpRepository = followUpRepository;

  final TaskStore? _taskStore;
  final FollowUpRepository? _followUpRepository;

  /// Platform audio control is injected by the notification presentation layer.
  /// It must not mutate Task or TaskReminder state.
  final Future<void> Function(FollowUpReminderCandidate candidate)?
      stopAlarmAudio;

  /// Dismisses only the active notification after a successful Task completion.
  final Future<void> Function(FollowUpReminderCandidate candidate)?
      cancelNotification;

  /// Re-arms the existing canonical Android reminder scheduler.
  final Future<void> Function()? reminderReschedule;

  final DateTime Function()? now;

  TaskStore get _store => _taskStore ?? TaskStore();
  FollowUpRepository get _followUps =>
      _followUpRepository ?? const FollowUpRepository();
  DateTime get _now => (now ?? DateTime.now).call();

  /// Stops the currently playing alert only. Canonical Task data is untouched.
  Future<void> stopCurrentAudio(
    FollowUpReminderCandidate candidate,
  ) async {
    final stop = stopAlarmAudio;
    if (stop == null) {
      throw StateError('Reminder audio control is not connected.');
    }
    await stop(candidate);
  }

  /// Adds history to the same Task through the canonical FollowUp repository.
  Future<void> addFollowUp(
    FollowUpReminderCandidate candidate,
    FollowUp followUp,
  ) async {
    if (followUp.id.trim().isEmpty) {
      throw ArgumentError.value(followUp.id, 'followUp.id');
    }
    await _followUps.add(candidate.taskId, followUp);
    await _reschedule();
  }

  /// Moves exactly the selected Reminder; the old timestamp is replaced.
  /// A legacy singular reminder remains supported until its canonical
  /// TaskReminder migration has completed.
  Future<void> snooze(
    FollowUpReminderCandidate candidate,
    DateTime newDateTime,
  ) async {
    final nowValue = _now;
    if (!newDateTime.isAfter(nowValue)) {
      throw ArgumentError.value(
        newDateTime,
        'newDateTime',
        'Snooze time must be in the future.',
      );
    }

    await _store.mutate<void>((tasks) {
      final task = _requiredActiveTask(tasks, candidate.taskId);
      if (candidate.taskReminderId != null) {
        final index = task.taskReminders.indexWhere(
          (item) => item.id == candidate.taskReminderId,
        );
        if (index < 0) {
          throw StateError('Reminder not found: ${candidate.taskReminderId}');
        }
        task.taskReminders[index] = task.taskReminders[index].copyWith(
          date: newDateTime,
          isAllDay: false,
        );
      } else {
        final legacyIndex = task.taskReminders.indexWhere(
          (item) => item.isLegacyTaskReminder,
        );
        if (legacyIndex >= 0) {
          task.taskReminders[legacyIndex] =
              task.taskReminders[legacyIndex].copyWith(
            date: newDateTime,
            isAllDay: false,
          );
        } else if (task.legacyTaskReminderMigrationVersion < 1 &&
            task.reminderDate != null) {
          task.reminderDate = newDateTime;
        } else {
          throw StateError('Legacy Reminder no longer exists.');
        }
      }
      task.updatedAt = nowValue;
    });
    await _reschedule();
  }

  /// Completes the same Task without deleting its Reminder history.
  /// The scheduler excludes completed Tasks; the active notification is
  /// dismissed only after the canonical completion has been persisted.
  Future<void> completeTask(
    FollowUpReminderCandidate candidate,
  ) async {
    final nowValue = _now;
    await _store.mutate<void>((tasks) {
      final task = _requiredActiveTask(tasks, candidate.taskId);
      task.setCompleted(true, at: nowValue);
      task.updatedAt = nowValue;
    });
    await cancelNotification?.call(candidate);
    await _reschedule();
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
