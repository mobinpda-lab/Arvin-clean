import 'package:arvin/models/task.dart';
import 'package:arvin/services/task_due_date_semantics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('timed due dates become overdue only after the selected moment', () {
    final task = Task(
      id: 'timed',
      title: 'کار زمان‌دار',
      dueDate: DateTime(2026, 12, 22, 12),
    );

    expect(
      TaskDueDateSemantics.isOverdue(task, DateTime(2026, 12, 22, 11, 59)),
      isFalse,
    );
    expect(
      TaskDueDateSemantics.isOverdue(task, DateTime(2026, 12, 22, 12)),
      isFalse,
    );
    expect(
      TaskDueDateSemantics.isOverdue(task, DateTime(2026, 12, 22, 12, 1)),
      isTrue,
    );
  });

  test('later-today timed tasks remain in Today and do not enter Future', () {
    final task = Task(
      id: 'later-today',
      title: 'کار امروز',
      dueDate: DateTime(2026, 12, 22, 23),
    );
    final now = DateTime(2026, 12, 22, 13);

    expect(TaskDueDateSemantics.isDueToday(task, now), isTrue);
    expect(TaskDueDateSemantics.isFuture(task, now), isFalse);
    expect(TaskDueDateSemantics.isOverdue(task, now), isFalse);
  });

  test('all-day due dates become overdue only after their selected day ends', () {
    final task = Task(
      id: 'all-day',
      title: 'کار تمام‌روز',
      dueDate: DateTime(2026, 12, 22),
      allDay: true,
    );

    expect(
      TaskDueDateSemantics.isOverdue(task, DateTime(2026, 12, 22, 23, 59)),
      isFalse,
    );
    expect(
      TaskDueDateSemantics.isOverdue(task, DateTime(2026, 12, 23)),
      isTrue,
    );
  });

  test('completed and future tasks are never overdue', () {
    final completed = Task(
      id: 'completed',
      title: 'کار تکمیل‌شده',
      dueDate: DateTime(2026, 12, 20, 8),
      completed: true,
    );
    final future = Task(
      id: 'future',
      title: 'کار آینده',
      dueDate: DateTime(2026, 12, 23, 8),
    );

    final now = DateTime(2026, 12, 22, 13);
    expect(TaskDueDateSemantics.isOverdue(completed, now), isFalse);
    expect(TaskDueDateSemantics.isOverdue(future, now), isFalse);
    expect(TaskDueDateSemantics.isFuture(future, now), isTrue);
  });
}
