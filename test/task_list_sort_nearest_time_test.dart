import 'package:flutter_test/flutter_test.dart';

import 'package:arvin/models/task.dart';
import 'package:arvin/services/task_list_sort_service.dart';

void main() {
  final now = DateTime(2026, 12, 31, 12);

  test('nearest-time sort uses the absolute distance from Iran wall clock', () {
    final justPast = Task(
      id: 'past',
      title: 'گذشته نزدیک',
      dueDate: now.subtract(const Duration(minutes: 20)),
    );
    final farFuture = Task(
      id: 'future',
      title: 'آینده دور',
      dueDate: now.add(const Duration(days: 2)),
    );
    final justFuture = Task(
      id: 'near-future',
      title: 'آینده نزدیک',
      dueDate: now.add(const Duration(minutes: 35)),
    );
    final utcInstant = Task(
      id: 'utc',
      title: 'زمان ذخیره‌شده UTC',
      dueDate: DateTime.utc(2026, 12, 31, 8, 40),
    );
    final noTime = Task(id: 'none', title: 'بدون زمان');

    final result = const TaskListSortService().sort(
      <Task>[farFuture, noTime, justFuture, justPast, utcInstant],
      by: TaskListSort.nearestTime,
      now: now,
    );

    expect(result.map((task) => task.id),
        <String>['utc', 'past', 'near-future', 'future', 'none']);
  });

  test('nearest-time sort considers independent reminders and follow-up actions', () {
    final reminderDriven = Task(
      id: 'reminder',
      title: 'یادآور مستقل',
      taskReminders: <TaskReminder>[
        TaskReminder(
          id: 'r1',
          title: 'اعلان',
          date: now.add(const Duration(minutes: 8)),
          sequence: 1,
        ),
      ],
    );
    final followUpDriven = Task(
      id: 'follow-up',
      title: 'اقدام بعدی',
      followUps: <FollowUp>[
        FollowUp(
          id: 'f1',
          dateTime: now.subtract(const Duration(days: 4)),
          nextFollowUp: now.add(const Duration(minutes: 3)),
        ),
      ],
    );
    final oldHistoryOnly = Task(
      id: 'history',
      title: 'فقط سابقه',
      followUps: <FollowUp>[
        FollowUp(
          id: 'f2',
          dateTime: now.subtract(const Duration(days: 30)),
        ),
      ],
    );

    final result = const TaskListSortService().sort(
      <Task>[oldHistoryOnly, reminderDriven, followUpDriven],
      by: TaskListSort.nearestTime,
      now: now,
    );

    expect(result.map((task) => task.id),
        <String>['follow-up', 'reminder', 'history']);
  });

  test('nearest-time sort retains stable id ordering for equal distances', () {
    final b = Task(
      id: 'b',
      title: 'ب',
      dueDate: now.add(const Duration(minutes: 10)),
    );
    final a = Task(
      id: 'a',
      title: 'الف',
      dueDate: now.subtract(const Duration(minutes: 10)),
    );

    final result = const TaskListSortService().sort(
      <Task>[b, a],
      by: TaskListSort.nearestTime,
      now: now,
    );

    expect(result.map((task) => task.id), <String>['a', 'b']);
  });
}
