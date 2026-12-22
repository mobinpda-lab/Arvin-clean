import '../models/task.dart';
import 'task_due_date_semantics.dart';

enum TaskDueScope { today, future, overdue, undated }

/// Pure projection for the owner-approved Today / Future / Overdue task scopes.
///
/// Scope membership is derived only from [Task.dueDate]. Reminder timestamps
/// and FollowUp history are deliberately ignored so these concepts cannot drift
/// together again. This service never mutates Tasks or persistence.
class TaskDueScopeService {
  const TaskDueScopeService();

  List<Task> project(
    Iterable<Task> tasks, {
    required DateTime now,
    required TaskDueScope scope,
  }) {
    return tasks.where((task) {
      if (task.archived || task.trashed || task.completed) return false;
      final due = task.dueDate;
      if (due == null) return scope == TaskDueScope.undated;
      return switch (scope) {
        TaskDueScope.today => TaskDueDateSemantics.isDueToday(task, now),
        TaskDueScope.future => TaskDueDateSemantics.isFuture(task, now),
        TaskDueScope.overdue => TaskDueDateSemantics.isOverdue(task, now),
        TaskDueScope.undated => false,
      };
    }).toList(growable: false);
  }
}
