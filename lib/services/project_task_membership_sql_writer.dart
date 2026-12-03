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
    // A deliberate reassignment resolves only the two Project-membership
    // exceptions produced by the one-time legacy reconciliation.
    await executor.runDelete(
      '''DELETE FROM arvin_migration_exceptions
         WHERE entity_type = 'task' AND entity_id = ?
           AND code IN (
             'TASK_MULTIPLE_LEGACY_PROJECTS',
             'TASK_PROJECT_MEMBERSHIP_MISMATCH'
           )''',
      <Object?>[taskId],
    );
  }
}
