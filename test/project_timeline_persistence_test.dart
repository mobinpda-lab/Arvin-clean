import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arvin/models/goal_project.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/follow_up_repository.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/project_timeline_service.dart';
import 'package:arvin/services/task_project_assignment_service.dart';
import 'package:arvin/services/task_store.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('FollowUp keeps event-time Project attribution after reassignment and reopen',
      () async {
    final directory = await Directory.systemTemp.createTemp('project-timeline-');
    final file = File('${directory.path}/arvin.sqlite');
    NativeDatabase? first;
    NativeDatabase? reopened;
    try {
      first = NativeDatabase(file);
      final projects = ProjectStore(executor: first);
      final tasks = TaskStore(executor: first);
      await projects.save([
        ProjectPlan(id: 'project-old', title: 'پروژه قبلی'),
        ProjectPlan(id: 'project-new', title: 'پروژه جدید'),
      ]);
      await tasks.save([
        Task(id: 'task-moving', title: 'کار منتقل‌شونده', projectId: 'project-old'),
      ]);
      await FollowUpRepository(store: tasks).add('task-moving', FollowUp(
        id: 'stable-event',
        dateTime: DateTime(2026, 12, 26, 12),
        note: 'اقدام انجام‌شده',
      ));
      await tasks.addFollowUp('task-moving', FollowUp(
        id: 'task-store-event',
        dateTime: DateTime(2026, 12, 26, 13),
        note: 'اقدام از مسیر TaskStore',
      ));
      await first.close();
      first = null;

      reopened = NativeDatabase(file);
      final reopenedTasks = TaskStore(executor: reopened);
      final beforeMove = (await reopenedTasks.load()).single;
      expect(beforeMove.followUps.map((item) => item.projectIdAtEvent),
          ['project-old', 'project-old']);
      expect(beforeMove.followUps.every((item) => item.hasProjectAtEventSnapshot), isTrue);

      await TaskProjectAssignmentService(
        store: ProjectStore(executor: reopened),
      ).assign(taskId: 'task-moving', projectId: 'project-new');

      final afterMove = (await reopenedTasks.load()).single;
      expect(afterMove.projectId, 'project-new');
      expect(afterMove.followUps.map((item) => item.id).toSet(),
          {'stable-event', 'task-store-event'});
      expect(afterMove.followUps.every((item) => item.projectIdAtEvent == 'project-old'), isTrue);
      await FollowUpRepository(store: reopenedTasks).update('task-moving', FollowUp(
        id: 'stable-event',
        dateTime: DateTime(2026, 12, 26, 14),
        note: 'ویرایش با انتساب متناقض',
        extensionData: const {'projectIdAtEvent': 'project-new'},
      ));
      final afterEdit = (await reopenedTasks.load()).single;
      expect(afterEdit.followUps.singleWhere((item) => item.id == 'stable-event').projectIdAtEvent,
          'project-old');
      final oldProjectTimeline = const ProjectTimelineService().build(
        project: ProjectPlan(id: 'project-old', title: 'پروژه قبلی'),
        tasks: [afterMove],
      );
      expect(oldProjectTimeline.entries.map((entry) => entry.followUp.id),
          ['task-store-event', 'stable-event']);
      await expectLater(
        ProjectStore(executor: reopened).upsert(const <ProjectPlan>[],
          deleteProjectIds: const ['project-old']),
        throwsA(isA<ProjectDeleteBlocked>()),
      );
    } finally {
      await first?.close();
      await reopened?.close();
      if (await directory.exists()) await directory.delete(recursive: true);
    }
  });

  test('legacy FollowUp without snapshot remains unknown instead of guessing current Project',
      () async {
    await TaskStore.resetTestDatabase();
    final projects = ProjectStore();
    await projects.save([ProjectPlan(id: 'project-now', title: 'پروژه فعلی')]);
    final tasks = TaskStore();
    await tasks.save([
      Task(id: 'legacy-task', title: 'کار قدیمی', projectId: 'project-now',
        followUps: [
          FollowUp(id: 'legacy-event', dateTime: DateTime(2026, 12, 20, 10),
            note: 'رویداد قدیمی'),
        ]),
    ]);

    final restored = (await tasks.load()).single.followUps.single;
    expect(restored.hasProjectAtEventSnapshot, isFalse);
    expect(restored.projectIdAtEvent, isNull);
  });
}
