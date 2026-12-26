import 'package:arvin/models/task.dart';
import 'package:arvin/services/home_list_projection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const projection = HomeListProjection();
  final now = DateTime(2026, 8, 28, 16);

  Task task(
    String id, {
    String? title,
    DateTime? dueDate,
    DateTime? followUpDate,
    bool followUpEnabled = false,
    bool completed = false,
    bool allDay = false,
    bool archived = false,
    bool trashed = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<FollowUp> followUps = const [],
    NotebookItemKind? notebookKind,
  }) =>
      Task(
        id: id,
        title: title ?? id,
        dueDate: dueDate,
        followUpDate: followUpDate,
        followUpEnabled: followUpEnabled,
        completed: completed,
        allDay: allDay,
        archived: archived,
        trashed: trashed,
        createdAt: createdAt,
        updatedAt: updatedAt,
        followUps: followUps,
        notebookKind: notebookKind,
      );

  test('all notes and follow-up scopes reuse canonical items', () {
    final note = task('note', notebookKind: NotebookItemKind.note);
    final tracked = task('tracked', followUpEnabled: true);
    final history = task(
      'history',
      followUps: [FollowUp(id: 'fu', dateTime: now)],
    );
    final archived = task('archived', archived: true);

    expect(
      projection
          .project(
            [note, tracked, history, archived],
            scope: HomeListScope.all,
            sort: HomeListSort.title,
          )
          .map((item) => item.id),
      ['history', 'note', 'tracked'],
    );
    expect(
      projection
          .project(
            [note, tracked, history],
            scope: HomeListScope.notes,
            sort: HomeListSort.title,
          )
          .map((item) => item.id),
      ['note'],
    );
    expect(
      projection
          .project(
            [note, tracked, history],
            scope: HomeListScope.hasFollowUps,
            sort: HomeListSort.title,
          )
          .map((item) => item.id),
      ['history'],
    );
  });

  test('today future and overdue use Task due date only, never legacy follow-up date', () {
    final tasks = [
      task(
        'today-due',
        dueDate: DateTime(2026, 8, 28, 23),
        followUpDate: DateTime(2026, 8, 30, 9),
      ),
      task('all-day-today', dueDate: DateTime(2026, 8, 28), allDay: true),
      task('timed-overdue-today', dueDate: DateTime(2026, 8, 28, 9)),
      task('future', dueDate: DateTime(2026, 8, 29, 9)),
      task('overdue', dueDate: DateTime(2026, 8, 27, 23)),
      task(
        'legacy-fallback',
        followUpDate: DateTime(2026, 8, 28, 20),
        followUpEnabled: true,
      ),
      task(
        'completed-old',
        dueDate: DateTime(2026, 8, 27, 8),
        completed: true,
      ),
    ];

    expect(
      projection
          .project(
            tasks,
            scope: HomeListScope.today,
            sort: HomeListSort.title,
            now: now,
          )
          .map((item) => item.id),
      ['all-day-today', 'today-due'],
    );
    expect(
      projection
          .project(
            tasks,
            scope: HomeListScope.future,
            sort: HomeListSort.title,
            now: now,
          )
          .map((item) => item.id),
      ['future'],
    );
    expect(
      projection
          .project(
            tasks,
            scope: HomeListScope.overdue,
            sort: HomeListSort.title,
            now: now,
          )
          .map((item) => item.id),
      ['overdue', 'timed-overdue-today'],
    );
  });

  test('date sort puts undated items last and reverses deterministically', () {
    final tasks = [
      task('b', dueDate: DateTime(2026, 8, 29)),
      task('none'),
      task('a', dueDate: DateTime(2026, 8, 28)),
    ];

    expect(
      projection
          .project(
            tasks,
            scope: HomeListScope.all,
            sort: HomeListSort.date,
          )
          .map((item) => item.id),
      ['a', 'b', 'none'],
    );
    expect(
      projection
          .project(
            tasks,
            scope: HomeListScope.all,
            sort: HomeListSort.date,
            ascending: false,
          )
          .map((item) => item.id),
      ['none', 'b', 'a'],
    );
  });

  test('latest sort uses newest meaningful update including FollowUp history', () {
    final tasks = [
      task('created', createdAt: DateTime(2026, 8, 20)),
      task('updated', updatedAt: DateTime(2026, 8, 25)),
      task(
        'followup',
        updatedAt: DateTime(2026, 8, 22),
        followUps: [
          FollowUp(id: 'fu', dateTime: DateTime(2026, 8, 27)),
        ],
      ),
    ];

    expect(
      projection
          .project(
            tasks,
            scope: HomeListScope.all,
            sort: HomeListSort.latest,
            ascending: false,
          )
          .map((item) => item.id),
      ['followup', 'updated', 'created'],
    );
  });

  test('projection excludes archived and trashed without mutating input', () {
    final active = task('active');
    final tasks = [active, task('archived', archived: true), task('trash', trashed: true)];

    final result = projection.project(
      tasks,
      scope: HomeListScope.all,
      sort: HomeListSort.title,
    );

    expect(result.map((item) => item.id), ['active']);
    expect(identical(result.single, active), isTrue);
    expect(tasks, hasLength(3));
  });

  test('home reminder projection keeps independent reminders and ignores Follow-up history', () {
    final followUpAt = now.add(const Duration(hours: 2));
    final duplicateAt = now.add(const Duration(hours: 1));
    final reminders = <TaskReminder>[
      TaskReminder(id: 'same-as-follow-up', title: 'پیگیری هم‌زمان', date: followUpAt, sequence: 1),
      TaskReminder(id: 'first-at-time', title: 'یادآور اول', date: duplicateAt, sequence: 2),
      TaskReminder(id: 'second-at-time', title: 'یادآور دوم', date: duplicateAt, sequence: 3),
      TaskReminder(id: 'unique-time', title: 'یادآور دیگر', date: now.add(const Duration(hours: 3)), sequence: 4),
    ];

    final projected = projection.projectReminders(reminders, followUpDate: followUpAt);

    expect(projected.map((item) => item.id), ['same-as-follow-up', 'first-at-time', 'unique-time']);
    expect(reminders, hasLength(4));
    expect(identical(projected.first, reminders[0]), isTrue);

    final coincident = task(
      'coincident',
      dueDate: followUpAt,
      followUps: [FollowUp(id: 'same-time-follow-up', dateTime: followUpAt)],
    );
    final distinct = task(
      'distinct',
      dueDate: followUpAt.add(const Duration(minutes: 1)),
      followUps: [FollowUp(id: 'other-time-follow-up', dateTime: followUpAt)],
    );
    expect(projection.shouldProjectDueDate(coincident), isTrue);
    expect(projection.shouldProjectDueDate(distinct), isTrue);
  });


}
