import '../models/task.dart';

/// The single semantic rule for Task due dates across Home and reminders.
///
/// A timed due date becomes overdue only after its exact local moment. An
/// all-day due date becomes overdue at the start of the following local day.
/// Completed Tasks are never overdue.
class TaskDueDateSemantics {
  const TaskDueDateSemantics._();

  static DateTime day(DateTime value) =>
      DateTime(value.toLocal().year, value.toLocal().month, value.toLocal().day);

  static bool isOverdue(Task task, DateTime now) {
    final due = task.dueDate;
    if (task.completed || due == null) return false;

    final localNow = now.toLocal();
    final localDue = due.toLocal();
    if (task.allDay) {
      final endOfDueDay = day(localDue).add(const Duration(days: 1));
      return !localNow.isBefore(endOfDueDay);
    }
    return localDue.isBefore(localNow);
  }

  static bool isDueToday(Task task, DateTime now) {
    final due = task.dueDate;
    if (due == null || task.completed || isOverdue(task, now)) return false;
    return day(due) == day(now);
  }

  static bool isFuture(Task task, DateTime now) {
    final due = task.dueDate;
    if (due == null || task.completed) return false;
    final dueDay = day(due);
    final today = day(now);
    if (dueDay.isAfter(today)) return true;
    return dueDay == today && !task.allDay && due.toLocal().isAfter(now.toLocal());
  }

  static bool isDueTomorrow(Task task, DateTime now) {
    final due = task.dueDate;
    if (due == null || task.completed) return false;
    return day(due) == day(now).add(const Duration(days: 1));
  }

  static bool isBeyondTomorrow(Task task, DateTime now) {
    final due = task.dueDate;
    if (due == null || task.completed) return false;
    return day(due).isAfter(day(now).add(const Duration(days: 1)));
  }
}
