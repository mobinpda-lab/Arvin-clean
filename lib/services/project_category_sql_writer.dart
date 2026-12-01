import 'package:drift/drift.dart';

/// The only SQL writer for the canonical Project↔Category join table.
///
/// Callers must already hold TaskStorageLock and an open transaction on
/// [executor]. Keeping this primitive transaction-neutral lets ProjectStore
/// atomically upsert a Project identity and its Category edges without nested
/// locks or transactions.
Future<void> replaceProjectCategoriesInTransaction({
  required QueryExecutor executor,
  required String projectId,
  required Iterable<String> categoryIds,
}) async {
  if (projectId.trim().isEmpty) {
    throw ArgumentError('Project id cannot be empty.');
  }
  final values = List<String>.of(categoryIds);
  if (values.any((id) => id.trim().isEmpty)) {
    throw ArgumentError('Category id cannot be empty.');
  }
  if (values.toSet().length != values.length) {
    throw ArgumentError('Duplicate Category id in Project links.');
  }
  final projects = await executor.runSelect(
    'SELECT id FROM projects WHERE id = ?',
    <Object?>[projectId],
  );
  if (projects.isEmpty) throw StateError('Unknown Project: $projectId');
  await executor.runDelete(
    'DELETE FROM project_categories WHERE project_id = ?',
    <Object?>[projectId],
  );
  for (final categoryId in values) {
    await executor.runInsert(
      'INSERT INTO project_categories (project_id, category_id) VALUES (?, ?)',
      <Object?>[projectId, categoryId],
    );
  }
}
