import 'package:arvin/models/goal_project.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/services/project_timeline_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const service = ProjectTimelineService();
  final project = ProjectPlan(id: 'project-a', title: 'پروژه الف');

  test('aggregates only FollowUps explicitly attributed to this Project', () {
    final tasks = [
      Task(id: 'task-a', title: 'کار اول', projectId: 'project-b',
        dueDate: DateTime(2026, 12, 27, 9),
        reminderDate: DateTime(2026, 12, 26, 18),
        followUps: [
          FollowUp(id: 'old-project-event', dateTime: DateTime(2026, 12, 25, 10),
            note: 'رویداد متعلق به پروژه الف',
            extensionData: const {'projectIdAtEvent': 'project-a'}),
          FollowUp(id: 'new-project-event', dateTime: DateTime(2026, 12, 26, 10),
            note: 'رویداد متعلق به پروژه ب',
            extensionData: const {'projectIdAtEvent': 'project-b'}),
          FollowUp(id: 'unassigned-event', dateTime: DateTime(2026, 12, 26, 11),
            note: 'هنگام ثبت بدون پروژه',
            extensionData: const {'projectIdAtEvent': null}),
          FollowUp(id: 'legacy-event', dateTime: DateTime(2026, 12, 24, 10),
            note: 'انتساب تاریخی نامشخص'),
        ]),
      Task(id: 'task-b', title: 'کار دوم', followUps: [
        FollowUp(id: 'second-project-event', dateTime: DateTime(2026, 12, 26, 12),
          note: 'رویداد دوم',
          extensionData: const {'projectIdAtEvent': 'project-a'}),
      ]),
    ];

    final result = service.build(project: project, tasks: [
      ...tasks,
      Task(id: 'task-legacy', title: 'کار دارای سابقه قدیمی', projectId: 'project-a',
        followUps: [FollowUp(id: 'legacy-for-a', dateTime: DateTime(2026, 12, 24, 9))]),
    ]);
    expect(result.entries.map((entry) => entry.followUp.id).toList(),
        ['second-project-event', 'old-project-event']);
    expect(result.entries.map((entry) => entry.task.id).toSet(), {'task-a', 'task-b'});
    expect(result.legacyUnattributedCount, 1);
  });

  test('empty Project and scheduling-only Task fields create no timeline events', () {
    final emptyProject = ProjectPlan(id: 'empty', title: 'خالی',
        itemIds: const ['task-empty']);
    final task = Task(id: 'task-empty', title: 'بدون پیگیری', projectId: 'empty',
      dueDate: DateTime(2026, 12, 27, 9),
      reminderDate: DateTime(2026, 12, 26, 18));
    final result = service.build(project: emptyProject, tasks: [task]);
    expect(result.entries, isEmpty);
    expect(result.legacyUnattributedCount, 0);
  });

  test('duplicate membership cannot duplicate a canonical FollowUp identity', () {
    final duplicateProject = ProjectPlan(id: 'project-a', title: 'پروژه الف',
        itemIds: const ['task-a', 'task-a']);
    final task = Task(id: 'task-a', title: 'کار', followUps: [
      FollowUp(id: 'stable-follow-up', dateTime: DateTime(2026, 12, 26, 12),
        extensionData: const {'projectIdAtEvent': 'project-a'}),
    ]);
    final result = service.build(project: duplicateProject, tasks: [task]);
    expect(result.entries, hasLength(1));
    expect(result.entries.single.id, 'followup:stable-follow-up');
  });
}
