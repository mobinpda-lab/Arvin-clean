import 'iran_clock.dart';
import '../models/task.dart';

/// The single semantic rule for Task due dates across Home and reminders.
///
/// A timed due date becomes overdue only after its exact local moment. An
/// all-day due date becomes overdue at the start of the following local day.
/// Completed Tasks are never overdue.
class TaskDueDateSemantics {
  const TaskDueDateSemantics._();

  /// Normalizes a persisted due date to the fixed Iran calendar day.
  static DateTime day(DateTime value) {
    final wall = IranClock.wallClockFromStored(value);
    return DateTime(wall.year, wall.month, wall.day);
  }

  /// IranClock intentionally carries Tehran wall-clock fields in a UTC
  /// DateTime so the fixed +03:30 wall time is independent of device TZ.
  /// Rebuild those fields as a local comparison value; calling toLocal()
  /// directly on IranClock.now() applies the device offset a second time.
  static DateTime dayOfNow(DateTime now) =>
      DateTime(now.year, now.month, now.day);

  static DateTime _wallClockNow(DateTime now) => DateTime(
        now.year,
        now.month,
        now.day,
        now.hour,
        now.minute,
        now.second,
        now.millisecond,
        now.microsecond,
      );

  static bool isOverdue(Task task, DateTime now) {
    final due = task.dueDate;
    if (task.completed || due == null) return false;

    final localNow = _wallClockNow(now);
    final localDue = IranClock.wallClockFromStored(due);
    if (task.allDay) {
      final endOfDueDay = day(localDue).add(const Duration(days: 1));
      return !localNow.isBefore(endOfDueDay);
    }
    return localDue.isBefore(localNow);
  }

  static bool isDueToday(Task task, DateTime now) {
    final due = task.dueDate;
    if (due == null || task.completed || isOverdue(task, now)) return false;
    return day(due) == dayOfNow(now);
  }

  static bool isFuture(Task task, DateTime now) {
    final due = task.dueDate;
    if (due == null || task.completed) return false;
    return day(due).isAfter(dayOfNow(now));
  }

  static bool isDueTomorrow(Task task, DateTime now) {
    final due = task.dueDate;
    if (due == null || task.completed) return false;
    return day(due) == dayOfNow(now).add(const Duration(days: 1));
  }

  static bool isBeyondTomorrow(Task task, DateTime now) {
    final due = task.dueDate;
    if (due == null || task.completed) return false;
    return day(due).isAfter(dayOfNow(now).add(const Duration(days: 1)));
  }
}
