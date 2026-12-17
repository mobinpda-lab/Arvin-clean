import 'package:arvin/models/task.dart';
import 'package:arvin/services/task_timeline_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const service = TaskTimelineService();

  test('timestamps and scheduling fields alone never create history', () {
    final task = Task(
      id: 'task-1',
      title: 'کار بدون پیگیری',
      createdAt: DateTime(2026, 8, 26, 8),
      updatedAt: DateTime(2026, 8, 26, 15),
      dueDate: DateTime(2026, 8, 27, 9),
      reminderDate: DateTime(2026, 8, 26, 12),
      followUpDate: DateTime(2026, 8, 26, 13),
    );

    expect(service.build(task), isEmpty);
    expect(task.lastFollowUp, isNull);
  });

  test('projects exactly canonical FollowUps newest first with stable ids', () {
    final task = Task(
      id: 'task-2',
      title: 'پرونده مشتری',
      createdAt: DateTime(2026, 8, 26, 8),
      reminderDate: DateTime(2026, 8, 26, 12),
      updatedAt: DateTime(2026, 8, 26, 15),
      followUps: [
        FollowUp(
          id: 'early',
          dateTime: DateTime(2026, 8, 26, 10),
          note: 'پیگیری اول',
        ),
        FollowUp(
          id: 'late',
          dateTime: DateTime(2026, 8, 26, 14),
          note: 'پیگیری دوم',
          result: 'پاسخ مثبت',
        ),
      ],
    );

    final history = service.build(task);

    expect(history, hasLength(2));
    expect(history.map((entry) => entry.id).toList(),
        ['followup:late', 'followup:early']);
    expect(history.every((entry) =>
        entry.kind == TaskTimelineEntryKind.followUp), isTrue);
    expect(history.map((entry) => entry.dateTime.hour).toList(), [14, 10]);
    expect(history.first.note, 'پیگیری دوم');
    expect(history.first.result, 'پاسخ مثبت');
    expect(task.lastFollowUp?.id, 'late');
    expect(task.orderedFollowUps.map((item) => item.id).toList(),
        ['late', 'early']);
  });

  test('equal timestamps use stable ID descending in every projection', () {
    final sameTime = DateTime(2026, 8, 26, 12);
    final task = Task(
      id: 'same-time',
      title: 'هم‌زمان',
      followUps: [
        FollowUp(id: 'a', dateTime: sameTime),
        FollowUp(id: 'c', dateTime: sameTime),
        FollowUp(id: 'b', dateTime: sameTime),
      ],
    );

    expect(service.build(task).map((entry) => entry.id).toList(),
        ['followup:c', 'followup:b', 'followup:a']);
    expect(task.lastFollowUp?.id, 'c');
  });

  test('legacy followUpDate alone never creates a history entry', () {
    final task = Task(
      id: 'legacy',
      title: 'قدیمی',
      followUpDate: DateTime(2026, 8, 27, 9),
    );

    expect(service.build(task), isEmpty);
    expect(task.lastFollowUp, isNull);
  });

  test('editing a FollowUp projection keeps its canonical identity', () {
    final task = Task(
      id: 'edit',
      title: 'ویرایش سابقه',
      followUps: [
        FollowUp(
          id: 'stable-id',
          dateTime: DateTime(2026, 8, 28, 10),
          note: 'متن اولیه',
        ),
      ],
    );
    final before = service.build(task).single;
    task.followUps[0] = FollowUp(
      id: 'stable-id',
      dateTime: DateTime(2026, 8, 28, 11),
      note: 'متن اصلاح‌شده',
    );
    final after = service.build(task).single;

    expect(before.id, after.id);
    expect(after.note, 'متن اصلاح‌شده');
    expect(task.followUps, hasLength(1));
  });
}
