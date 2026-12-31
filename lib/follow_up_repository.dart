import 'models/task.dart';
import 'services/task_store.dart';

/// Canonical persistence boundary for FollowUp data.
///
/// FollowUps remain embedded in the canonical Task document. All mutations are
/// routed through [TaskStore.mutate] so FollowUp writes cannot race with Home,
/// Notebook, recurrence, People, or Sync writes to `arvin.tasks`.
class FollowUpRepository {
  const FollowUpRepository({TaskStore? store}) : _injectedStore = store;

  final TaskStore? _injectedStore;

  TaskStore get _store => _injectedStore ?? TaskStore();

  Future<List<FollowUp>> loadForTask(String taskId) async {
    final tasks = await _store.load();
    for (final task in tasks) {
      if (task.id == taskId) return _decodeFollowUps(task);
    }
    return const [];
  }

  Future<void> add(String taskId, FollowUp followUp) =>
      _add(taskId, followUp);

  /// Adds a FollowUp only after validating the current Task inside the same
  /// canonical mutation, preventing stale reminder actions from racing edits.
  Future<void> addValidated(
    String taskId,
    FollowUp followUp, {
    required void Function(Task task) validate,
  }) =>
      _add(taskId, followUp, validate: validate);

  Future<void> _add(
    String taskId,
    FollowUp followUp, {
    void Function(Task task)? validate,
  }) async {
    await _store.mutate<void>((tasks) {
      final task = _requiredTask(tasks, taskId);
      validate?.call(task);
      final existing = _decodeFollowUps(task);
      if (existing.any((item) => item.id == followUp.id)) {
        throw StateError('Duplicate FollowUp id for Task $taskId: ${followUp.id}');
      }
      // This repository is also used by Follow-up Office. Capture attribution
      // here as well as in TaskStore.addFollowUp so every canonical write path
      // records the same event-time Project context.
      task.followUps = [
        ...existing,
        followUp.withProjectAtEventSnapshot(task.projectId),
      ];
      task.updatedAt = DateTime.now();
    });
  }

  Future<void> update(String taskId, FollowUp followUp) async {
    await _store.mutate<void>((tasks) {
      final task = _requiredTask(tasks, taskId);
      final existing = _decodeFollowUps(task);
      final index = existing.indexWhere((item) => item.id == followUp.id);
      if (index < 0) {
        throw StateError('FollowUp not found: ${followUp.id}');
      }

      // Preserve the original event-time Project snapshot and forward-compatible
      // metadata even if an older caller submits an edit without those fields.
      final mergedExtensionData = <String, dynamic>{
        ...existing[index].extensionData,
        ...followUp.extensionData,
      };
      if (existing[index].hasProjectAtEventSnapshot) {
        // Event-time Project ownership is immutable even if an older caller
        // submits conflicting metadata while editing the event.
        mergedExtensionData[FollowUp.projectIdAtEventKey] =
            existing[index].extensionData[FollowUp.projectIdAtEventKey];
      } else {
        // Editing a legacy event must not invent historical attribution.
        mergedExtensionData.remove(FollowUp.projectIdAtEventKey);
      }
      final updatedFollowUp = FollowUp(
        id: followUp.id,
        dateTime: followUp.dateTime,
        title: followUp.title,
        note: followUp.note,
        result: followUp.result,
        reminderDate: followUp.reminderDate,
        nextFollowUp: followUp.nextFollowUp,
        completed: followUp.completed,
        waitingForResponse: followUp.waitingForResponse,
        personIds: followUp.personIds,
        extensionData: mergedExtensionData,
      );
      final updated = List<FollowUp>.of(existing)..[index] = updatedFollowUp;
      task.followUps = updated;
      task.updatedAt = DateTime.now();
    });
  }

  Future<FollowUp> setCompleted(
    String taskId,
    String followUpId,
    bool completed,
  ) {
    return _store.mutate<FollowUp>((tasks) {
      final task = _requiredTask(tasks, taskId);
      final existing = _decodeFollowUps(task);
      final index = existing.indexWhere((item) => item.id == followUpId);
      if (index < 0) {
        throw StateError('FollowUp not found: $followUpId');
      }

      final current = existing[index];
      final updatedFollowUp = FollowUp(
        id: current.id,
        dateTime: current.dateTime,
        title: current.title,
        note: current.note,
        result: current.result,
        reminderDate: current.reminderDate,
        nextFollowUp: current.nextFollowUp,
        completed: completed,
        waitingForResponse: current.waitingForResponse,
        personIds: current.personIds,
        // Unknown fields may belong to a newer app version or an integration.
        // Preserve them when changing lifecycle state to avoid destructive edits.
        extensionData: current.extensionData,
      );
      final updated = List<FollowUp>.of(existing)..[index] = updatedFollowUp;
      task.followUps = updated;
      task.updatedAt = DateTime.now();
      return updatedFollowUp;
    });
  }

  Task _requiredTask(List<Task> tasks, String taskId) {
    final index = tasks.indexWhere((task) => task.id == taskId);
    if (index < 0) throw StateError('Task not found: $taskId');
    return tasks[index];
  }

  List<FollowUp> _decodeFollowUps(Task task) =>
      List<FollowUp>.of(task.followUps);
}
