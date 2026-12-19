import '../models/task.dart';

enum TaskTimelineEntryKind { followUp }

class TaskTimelineEntry {
  const TaskTimelineEntry({
    required this.id,
    required this.kind,
    required this.dateTime,
    this.note = '',
    this.result,
  });

  final String id;
  final TaskTimelineEntryKind kind;
  final DateTime dateTime;
  final String note;
  final String? result;
}

/// A read-only projection of the Task's one canonical FollowUp history.
/// No timestamps or scheduling fields create synthetic history entries.
class TaskTimelineService {
  const TaskTimelineService();

  List<TaskTimelineEntry> build(Task task) => task.orderedFollowUps
      .map(
        (followUp) => TaskTimelineEntry(
          id: 'followup:${followUp.id}',
          kind: TaskTimelineEntryKind.followUp,
          dateTime: followUp.dateTime,
          note: followUp.note,
          result: followUp.result,
        ),
      )
      .toList(growable: false);
}
