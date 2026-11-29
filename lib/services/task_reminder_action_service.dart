import '../models/task.dart';
import 'follow_up_reminder_projection.dart';
import 'task_store.dart';

typedef ReminderDismiss = Future<void> Function(
  FollowUpReminderCandidate candidate,
);
typedef ReminderReschedule = Future<void> Function();

/// Applies reminder-window actions to the existing canonical TaskStore.
///
/// The service deliberately does not own reminder data, notification IDs, or
/// an alarm engine. It updates the existing TaskReminder in place and asks the
/// existing scheduler to rebuild its next alarm.
class TaskReminderActionService {
  const TaskReminderActionService({
    TaskStore? taskStore,
    ReminderDismiss? dismiss,
    ReminderReschedule? reschedule,
  })  : _taskStore = taskStore,
        _dismiss = dismiss,
        _reschedule = reschedule;

  final TaskStore? _taskStore;
  final ReminderDismiss? _dismiss;
  final ReminderReschedule? _reschedule;

  /// Stops the current alert only. The Task and Reminder remain unchanged.
  Future<void> stop(FollowUpReminderCandidate candidate) async {
    await _dismiss?.call(candidate);
  }

  /// Moves the same reminder to a new time without changing its identity,
  /// title, sequence, or any other reminder on the Task.
  Future<bool> snooze(
    FollowUpReminderCandidate candidate, {
    required DateTime until,
  }) async {
    if (!candidate.isTaskReminder) return false;
    final updated = await (_taskStore ?? TaskStore()).mutate<bool>((tasks) {
      final taskIndex = tasks.indexWhere((task) => task.id == candidate.taskId);
      if (taskIndex < 0) return false;
      final task = tasks[taskIndex];
      final reminderIndex = task.taskReminders.indexWhere((reminder) {
        if (candidate.taskReminderId == null) {
          return reminder.isLegacyTaskReminder;
        }
        return reminder.id == candidate.taskReminderId;
      });
      if (reminderIndex < 0) return false;
      final reminders = List<TaskReminder>.of(task.taskReminders);
      reminders[reminderIndex] = reminders[reminderIndex].copyWith(date: until);
      task.taskReminders = reminders;
      task.updatedAt = DateTime.now();
      return true;
    });
    if (!updated) return false;
    await _dismiss?.call(candidate);
    await _reschedule?.call();
    return true;
  }

  /// Completes the same Task in canonical storage and rebuilds reminder
  /// scheduling so its active reminders are no longer delivered.
  Future<bool> complete(FollowUpReminderCandidate candidate) async {
    if (!candidate.isTaskReminder) return false;
    final updated = await (_taskStore ?? TaskStore()).mutate<bool>((tasks) {
      final taskIndex = tasks.indexWhere((task) => task.id == candidate.taskId);
      if (taskIndex < 0) return false;
      tasks[taskIndex].setCompleted(true);
      tasks[taskIndex].updatedAt = DateTime.now();
      return true;
    });
    if (!updated) return false;
    await _dismiss?.call(candidate);
    await _reschedule?.call();
    return true;
  }
}
