import '../models/goal_project.dart';
import '../models/task.dart';

class ProjectTimelineEntry {
  const ProjectTimelineEntry({required this.task, required this.followUp});
  final Task task;
  final FollowUp followUp;
  String get id => 'followup:${followUp.id}';
}

class ProjectTimelineResult {
  const ProjectTimelineResult({required this.entries, required this.legacyUnattributedCount});
  final List<ProjectTimelineEntry> entries;
  /// Legacy events without an event-time Project snapshot cannot be assigned safely.
  final int legacyUnattributedCount;
}

/// Read-only projection of canonical Task-owned FollowUps for one Project.
class ProjectTimelineService {
  const ProjectTimelineService();

  ProjectTimelineResult build({required ProjectPlan project, required Iterable<Task> tasks}) {
    final taskById = <String, Task>{for (final task in tasks) task.id: task};
    final entries = <ProjectTimelineEntry>[];
    final seenIds = <String>{};
    var legacyUnattributedCount = 0;

    // Scan all canonical Tasks, not only today's Project members: an event
    // remains in the Project where it happened after its Task is reassigned.
    for (final task in taskById.values) {
      for (final followUp in task.followUps) {
        if (!followUp.hasProjectAtEventSnapshot) {
          if (task.projectId == project.id) legacyUnattributedCount++;
          continue;
        }
        if (followUp.projectIdAtEvent != project.id || !seenIds.add(followUp.id)) continue;
        entries.add(ProjectTimelineEntry(task: task, followUp: followUp));
      }
    }

    entries.sort((a, b) {
      final byDate = b.followUp.dateTime.compareTo(a.followUp.dateTime);
      if (byDate != 0) return byDate;
      return b.followUp.id.compareTo(a.followUp.id);
    });
    return ProjectTimelineResult(
      entries: List<ProjectTimelineEntry>.unmodifiable(entries),
      legacyUnattributedCount: legacyUnattributedCount,
    );
  }
}
