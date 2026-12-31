import 'package:arvin/models/task.dart';
import 'package:arvin/services/task_due_scope_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const service = TaskDueScopeService();
  final now = DateTime(2026, 8, 28, 12, 0);

  Task task(
    String id, {
    DateTime? dueDate,
    DateTime? reminderDate,
    DateTime? followUpDate,
    bool archived = false,
    bool trashed = false,
    bool completed = false,
    bool allDay = false,
  }) {
    return Task(
      id: id,
      title: id,
      dueDate: dueDate,
      reminderDate: reminderDate,
      followUpDate: followUpDate,
      archived: archived,
      trashed: trashed,
      completed: completed,
      allDay: allDay,
    );
  }

  test('Today Future Overdue use dueDate only', () {
    final items = [
      task('today', dueDate: DateTime(2026, 8, 28, 23, 30)),
      task('all-day-today', dueDate: DateTime(2026, 8, 28), allDay: true),
      task('future', dueDate: DateTime(2026, 8, 29, 8)),
      task('overdue', dueDate: DateTime(2026, 8, 27, 20)),
      task('timed-overdue-today', dueDate: DateTime(2026, 8, 28, 11, 59)),
      task('all-day-yesterday', dueDate: DateTime(2026, 8, 27), allDay: true),
      task(
        'reminder-is-not-due',
        dueDate: DateTime(2026, 8, 30),
        reminderDate: DateTime(2026, 8, 28),
        followUpDate: DateTime(2026, 8, 28),
      ),
      task('undated'),
    ];

    expect(
      service
          .project(items, now: now, scope: TaskDueScope.today)
          .map((item) => item.id),
      ['today', 'all-day-today'],
    );
    expect(
      service
          .project(items, now: now, scope: TaskDueScope.future)
          .map((item) => item.id),
      ['future', 'reminder-is-not-due'],
    );
    expect(
      service
          .project(items, now: now, scope: TaskDueScope.overdue)
          .map((item) => item.id),
      ['overdue', 'timed-overdue-today', 'all-day-yesterday'],
    );
  });

  test('inactive or completed items do not enter active due scopes', () {
    final items = [
      task('archived', dueDate: DateTime(2026, 8, 28), archived: true),
      task('trashed', dueDate: DateTime(2026, 8, 27), trashed: true),
      task('completed', dueDate: DateTime(2026, 8, 27), completed: true),
      task('open', dueDate: DateTime(2026, 8, 27)),
    ];

    expect(
      service
          .project(items, now: now, scope: TaskDueScope.overdue)
          .map((item) => item.id),
      ['open'],
    );
  });

  test('projection is read-only and preserves input order', () {
    final first = task('first', dueDate: DateTime(2026, 8, 29));
    final second = task('second', dueDate: DateTime(2026, 8, 30));

    final result = service.project(
      [first, second],
      now: now,
      scope: TaskDueScope.future,
    );

    expect(result, hasLength(2));
    expect(result[0], same(first));
    expect(result[1], same(second));
    expect(first.dueDate, DateTime(2026, 8, 29));
    expect(second.dueDate, DateTime(2026, 8, 30));
  });
  test('Undated scope returns only active incomplete tasks without dueDate', () {
    final undated = Task(id: 'undated', title: 'بدون زمان');
    final dated = Task(id: 'dated', title: 'زمان‌دار', dueDate: now);
    final completed = Task(id: 'completed', title: 'تمام‌شده')..completed = true;

    final result = service.project(
      [undated, dated, completed],
      now: now,
      scope: TaskDueScope.undated,
    );

    expect(result.map((task) => task.id), ['undated']);
  });

}
