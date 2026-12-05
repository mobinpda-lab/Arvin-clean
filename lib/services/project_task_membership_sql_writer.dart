import 'package:drift/drift.dart';

/// Shared transactional writer for the optional Task → Project assignment.
/// The direct Task foreign key and the compatibility membership row are
/// changed together so old Project snapshots cannot drift from Task records.
class ProjectTaskMembershipSqlWriter {
  const ProjectTaskMembershipSqlWriter._();

  static Future<void> assign({
    required QueryExecutor executor,
    required String taskId,
    required String? projectId,
    int ordinal = 0,
  }) async {
    final tasks = await executor.runSelect(
      'SELECT id FROM tasks WHERE id = ?',
      <Object?>[taskId],
    );
    if (tasks.isEmpty) {
      throw ArgumentError.value(taskId, 'taskId', 'Unknown Task');
    }
    if (projectId != null) {
      final projects = await executor.runSelect(
        'SELECT id FROM projects WHERE id = ?',
        <Object?>[projectId],
      );
      if (projects.isEmpty) {
        throw ArgumentError.value(projectId, 'projectId', 'Unknown Project');
      }
    }
    await executor.runDelete(
      'DELETE FROM project_items WHERE task_id = ?',
      <Object?>[taskId],
    );
    await executor.runUpdate(
      'UPDATE tasks SET project_id = ? WHERE id = ?',
      <Object?>[projectId, taskId],
    );
    if (projectId != null) {
      await executor.runInsert(
        'INSERT INTO project_items (project_id, task_id, ordinal) VALUES (?, ?, ?)',
        <Object?>[projectId, taskId, ordinal],
      );
    }
    // Keep migration exceptions as immutable history. The current direct link
    // records the explicit resolution; deleting the exception would erase the
    // evidence of which legacy edges were reconciled.
  }
}
