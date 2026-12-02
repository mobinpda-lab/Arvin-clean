import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/goal_project.dart';
import 'g1_drift_schema.dart';
import 'project_plan_codec.dart';
import 'project_category_sql_writer.dart';
import 'task_store.dart';
import 'task_storage_lock.dart';
import 'arvin_async_trace.dart';

/// Canonical local persistence for Arvin Projects.
///
/// Project membership stores only canonical Task ids through [ProjectPlan].
/// The collection now uses the same SQLite/Drift database as canonical Tasks;
/// legacy SharedPreferences is read only once for migration.
class ProjectStore {
  ProjectStore({
    this.codec = const ProjectPlanCodec(),
    QueryExecutor? executor,
  }) : _injectedExecutor = executor;

  static const String key = 'arvin.projects';
  static QueryExecutor? _sharedDatabase;
  static final Expando<Future<void>> _readyByExecutor =
      Expando<Future<void>>('project-store-ready');

  final ProjectPlanCodec codec;
  final QueryExecutor? _injectedExecutor;

  static Future<void> resetTestDatabase() => TaskStore.resetTestDatabase();

  QueryExecutor get _database {
    final injected = _injectedExecutor;
    if (injected != null) return injected;
    if (Platform.environment['FLUTTER_TEST'] == 'true') {
      return TaskStore.sharedTestExecutor;
    }
    return _sharedDatabase ??= driftDatabase(name: 'arvin');
  }

  Future<void> _ensureReady() {
    final executor = _database;
    final pending = _readyByExecutor[executor];
    if (pending != null) return pending;

    late final Future<void> shared;
    shared = _initialize(executor).catchError((Object error, StackTrace stackTrace) {
      if (identical(_readyByExecutor[executor], shared)) {
        _readyByExecutor[executor] = null;
      }
      Error.throwWithStackTrace(error, stackTrace);
    });
    _readyByExecutor[executor] = shared;
    return shared;
  }

  Future<void> _initialize(QueryExecutor executor) async {
    await arvinTraceOperation<void>(
      'project_store.initialize.schema_install',
      () => TaskStorageLock.synchronized<void>(
        () => G1DriftSchema.install(executor),
        operationName: 'project_store.schema_install',
      ),
    );
    // Tasks own the referenced identity. Initialize them in their own lock
    // operation before the Project migration lock is acquired.
    await arvinTraceFuture(
      'project.store.task_prerequisite',
      TaskStore(executor: executor).load(),
    );

    await arvinTraceOperation<void>(
      'project_store.initialize.legacy_migration',
      () => TaskStorageLock.synchronized<void>(() async {
      final marker = await arvinTraceOperation(
        'project_store.legacy_migration.marker_read',
        () => executor.runSelect(
          "SELECT value FROM arvin_storage_meta WHERE key = 'legacy_projects_migrated'",
          const [],
        ),
      );
      if (marker.isNotEmpty && marker.single['value'] == '1') return;

      final prefs = await arvinTraceOperation<SharedPreferences>(
        'project_store.legacy_migration.preferences_load',
        () => SharedPreferences.getInstance(),
      );
      final raw = prefs.getString(key);
      if (raw != null && raw.trim().isNotEmpty) {
        final projects = codec.decodeList(jsonDecode(raw));
        await executor.runCustom('BEGIN');
        try {
          for (var ordinal = 0; ordinal < projects.length; ordinal++) {
            await _insertProject(executor, projects[ordinal]);
          }
          await executor.runCustom('COMMIT');
        } catch (_) {
          try { await executor.runCustom('ROLLBACK'); } catch (_) {}
          rethrow;
        }
      }

      await executor.runCustom(
        "INSERT INTO arvin_storage_meta (key, value) VALUES ('legacy_projects_migrated', '1') "
        "ON CONFLICT(key) DO UPDATE SET value = '1'",
      );
    }, operationName: 'project_store.legacy_migration'),
    );
  }

  Future<List<ProjectPlan>> load() async {
    await _ensureReady();
    final executor = _database;
    return TaskStorageLock.synchronized<List<ProjectPlan>>(() async {
      final rows = await executor.runSelect(
        'SELECT * FROM projects ORDER BY id',
        const [],
      );
      final result = <ProjectPlan>[];
      for (final row in rows) {
        final itemRows = await executor.runSelect(
          'SELECT task_id FROM project_items WHERE project_id = ? ORDER BY ordinal',
          <Object?>[row['id']],
        );
        // Hydrate the complete REV10 graph from its normalized relations.
        // These are read projections only: CenterStore and ProjectCategoryStore
        // remain the sole writers for their respective join tables.
        final centerRows = await executor.runSelect(
          'SELECT center_id FROM center_projects WHERE project_id = ? ORDER BY center_id',
          <Object?>[row['id']],
        );
        final categoryRows = await executor.runSelect(
          'SELECT category_id FROM project_categories WHERE project_id = ? ORDER BY category_id',
          <Object?>[row['id']],
        );
        final rawEnvelope = row['legacy_payload_json'];
        Map<String, dynamic> envelope = <String, dynamic>{};
        if (rawEnvelope is String && rawEnvelope.trim().isNotEmpty) {
          final decoded = jsonDecode(rawEnvelope);
          if (decoded is! Map) {
            throw FormatException('Project metadata is invalid for ${row['id']}');
          }
          envelope = Map<String, dynamic>.from(decoded);
        }
        final projectEnvelope = <String, dynamic>{
          ...envelope,
          'id': row['id'],
          'title': row['name'],
          'colorValue': row['color_value'],
          'isArchived': (row['is_archived'] as num?)?.toInt() == 1,
          'itemIds': itemRows.map((item) => item['task_id'] as String).toList(),
        };
        final legacyCenterId = row['legacy_center_id'];
        if (legacyCenterId is String) {
          projectEnvelope['legacyCenterId'] = legacyCenterId;
        }
        result.add(
          codec.decode(projectEnvelope).copyWith(
            centerIds: centerRows.map((item) => item['center_id'] as String),
            categoryIds: categoryRows.map((item) => item['category_id'] as String),
          ),
        );
      }
      return List<ProjectPlan>.unmodifiable(result);
    }, operationName: 'project_store.load');
  }

  /// Backward-compatible entry point; saves are additive upserts, never a
  /// collection-wide delete/recreate operation.
  Future<void> save(Iterable<ProjectPlan> projects) => upsert(projects);

  /// Transactionally upserts only the supplied Project identities. Existing
  /// membership is changed only when itemIds was explicitly supplied. Deletes
  /// are explicit and blocked while a Project still references Tasks.
  Future<void> upsert(
    Iterable<ProjectPlan> projects, {
    Iterable<String> deleteProjectIds = const <String>[],
  }) async {
    await _ensureReady();
    final executor = _database;
    await TaskStorageLock.synchronized<void>(() async {
    final values = List<ProjectPlan>.of(projects);
    final ids = values.map((project) => project.id).toSet();
    if (ids.length != values.length) {
      throw ArgumentError('Duplicate Project id in upsert batch.');
    }
    final deletes = deleteProjectIds.toSet();
    if (deletes.length != deleteProjectIds.length) {
      throw ArgumentError('Duplicate Project id in delete batch.');
    }
    if (deletes.any(ids.contains)) {
      throw ArgumentError('A Project cannot be upserted and deleted in one batch.');
    }

    await executor.runCustom('BEGIN');
    try {
      for (final project in values) {
        await _upsertProject(executor, project);
      }
      for (final projectId in deletes) {
        await _assertProjectCanDelete(executor, projectId);
        final deleted = await executor.runDelete(
          'DELETE FROM projects WHERE id = ?',
          <Object?>[projectId],
        );
        if (deleted != 1) throw StateError('Unknown Project: $projectId');
      }
      await executor.runCustom('COMMIT');
    } catch (_) {
      try { await executor.runCustom('ROLLBACK'); } catch (_) {}
      rethrow;
    }
    });
  }

  /// Assigns one canonical Task to at most one Project.
  ///
  /// The Task's direct project_id and the Project's historical itemIds edge
  /// are kept in sync in the same SQLite transaction. This is the single
  /// persistence boundary for the user-facing Task → Project assignment.
  Future<void> assignTaskMembership({
    required String taskId,
    required String? projectId,
  }) async {
    final normalizedTaskId = taskId.trim();
    if (normalizedTaskId.isEmpty) {
      throw ArgumentError.value(taskId, 'taskId', 'Task id cannot be empty.');
    }
    await _ensureReady();
    final executor = _database;
    await TaskStorageLock.synchronized<void>(() async {
      await executor.runCustom('BEGIN');
      try {
        final taskRows = await executor.runSelect(
          'SELECT id FROM tasks WHERE id = ?',
          <Object?>[normalizedTaskId],
        );
        if (taskRows.isEmpty) {
          throw ArgumentError.value(normalizedTaskId, 'taskId', 'Unknown Task');
        }
        if (projectId != null) {
          final projectRows = await executor.runSelect(
            'SELECT id FROM projects WHERE id = ?',
            <Object?>[projectId],
          );
          if (projectRows.isEmpty) {
            throw ArgumentError.value(projectId, 'projectId', 'Unknown Project');
          }
        }

        final assignmentRows = await executor.runSelect(
          'SELECT center_id, category_id FROM tasks WHERE id = ?',
          <Object?>[normalizedTaskId],
        );
        final centerId = assignmentRows.single['center_id'] as String?;
        final categoryId = assignmentRows.single['category_id'] as String?;
        if (projectId != null && centerId != null) {
          final centerEdges = await executor.runSelect(
            'SELECT 1 FROM center_projects WHERE center_id = ? AND project_id = ? LIMIT 1',
            <Object?>[centerId, projectId],
          );
          if (centerEdges.isEmpty) {
            throw StateError(
              'Task $normalizedTaskId cannot join Center $centerId to Project $projectId: the relationship does not exist.',
            );
          }
        }
        if (projectId != null && categoryId != null) {
          final categoryEdges = await executor.runSelect(
            'SELECT 1 FROM project_categories WHERE project_id = ? AND category_id = ? LIMIT 1',
            <Object?>[projectId, categoryId],
          );
          if (categoryEdges.isEmpty) {
            throw StateError(
              'Task $normalizedTaskId cannot join Project $projectId to Category $categoryId: the relationship does not exist.',
            );
          }
        }
        if (projectId == null && centerId != null && categoryId != null) {
          final paths = await executor.runSelect(
            '''SELECT 1
               FROM center_projects cp
               INNER JOIN project_categories pc ON pc.project_id = cp.project_id
               WHERE cp.center_id = ? AND pc.category_id = ?
               LIMIT 1''',
            <Object?>[centerId, categoryId],
          );
          if (paths.isEmpty) {
            throw StateError(
              'Task $normalizedTaskId cannot clear its Project while Center $centerId and Category $categoryId have no shared Project path.',
            );
          }
        }

        await executor.runDelete(
          'DELETE FROM project_items WHERE task_id = ?',
          <Object?>[normalizedTaskId],
        );
        await executor.runUpdate(
          'UPDATE tasks SET project_id = ? WHERE id = ?',
          <Object?>[projectId, normalizedTaskId],
        );
        if (projectId != null) {
          await executor.runInsert(
            'INSERT INTO project_items (project_id, task_id, ordinal) VALUES (?, ?, 0)',
            <Object?>[projectId, normalizedTaskId],
          );
        }
        await executor.runCustom('COMMIT');
      } catch (_) {
        try { await executor.runCustom('ROLLBACK'); } catch (_) {}
        rethrow;
      }
    }, operationName: 'project_store.assign_task_membership');
  }

  /// Creates or updates one Project and its Category edges in one SQLite
  /// transaction. A failed edge validation rolls back the Project write too.
  Future<void> upsertWithCategories(
    ProjectPlan project,
    Iterable<String> categoryIds,
  ) async {
    final values = List<String>.of(categoryIds);
    if (values.any((id) => id.trim().isEmpty)) {
      throw ArgumentError('Category id cannot be empty.');
    }
    if (values.toSet().length != values.length) {
      throw ArgumentError('Duplicate Category id in Project links.');
    }
    await _ensureReady();
    final executor = _database;
    await TaskStorageLock.synchronized<void>(() async {
      await executor.runCustom('BEGIN');
      try {
        await _upsertProject(executor, project);
        // ProjectCategoryStore is the only writer of project_categories.
        // This transaction still owns both operations, so endpoint + edges
        // commit or roll back together without a nested lock/transaction.
        await replaceProjectCategoriesInTransaction(
          executor: executor,
          projectId: project.id,
          categoryIds: values,
        );
        await executor.runCustom('COMMIT');
      } catch (_) {
        try { await executor.runCustom('ROLLBACK'); } catch (_) {}
        rethrow;
      }
    }, operationName: 'project_store.upsert_with_categories');
  }

  /// Explicit full-snapshot replacement, reserved for restore/clear flows.
  /// Ordinary editing and assignment must use [upsert].
  Future<void> replaceAll(Iterable<ProjectPlan> projects) async {
    await _ensureReady();
    final executor = _database;
    await TaskStorageLock.synchronized<void>(() async {
    final values = List<ProjectPlan>.of(projects);
    final ids = values.map((project) => project.id).toSet();
    if (ids.length != values.length) {
      throw ArgumentError('Duplicate Project id in replacement snapshot.');
    }
    await executor.runCustom('BEGIN');
    try {
      // Restore updates matching Project identities in place. Deleting and
      // reinserting the whole table would break Center↔Project and
      // Project↔Category foreign-key edges even when the Project IDs are
      // unchanged. Membership is changed only when the incoming snapshot
      // explicitly contains itemIds; omitted membership preserves local edges.
      final existingRows = await executor.runSelect(
        'SELECT id FROM projects ORDER BY id',
        const [],
      );
      final existingIds = existingRows.map((row) => row['id'] as String).toSet();
      final incomingIds = values.map((project) => project.id).toSet();

      for (final project in values) {
        await _upsertProject(executor, project);
      }
      for (final projectId in existingIds.difference(incomingIds)) {
        await _assertProjectCanDelete(executor, projectId);
        await executor.runDelete(
          'DELETE FROM projects WHERE id = ?',
          <Object?>[projectId],
        );
      }
      await executor.runCustom('COMMIT');
    } catch (_) {
      try { await executor.runCustom('ROLLBACK'); } catch (_) {}
      rethrow;
    }
    });
  }

  Future<void> _assertProjectCanDelete(
    QueryExecutor executor,
    String projectId,
  ) async {
    for (final table in const <String>[
      'project_items',
      'center_projects',
      'project_categories',
    ]) {
      final references = await executor.runSelect(
        'SELECT 1 FROM $table WHERE project_id = ? LIMIT 1',
        <Object?>[projectId],
      );
      if (references.isNotEmpty) throw ProjectDeleteBlocked(projectId);
    }
  }

  /// Explicitly removes only unreferenced Projects. If any Project still owns
  /// Task links, the whole clear is rejected and all records remain intact.
  Future<void> clear() async {
    final current = await load();
    await upsert(
      const <ProjectPlan>[],
      deleteProjectIds: current.map((project) => project.id),
    );
  }

  Future<void> _upsertProject(QueryExecutor executor, ProjectPlan project) async {
    final existing = await executor.runSelect(
      'SELECT legacy_payload_json, legacy_center_id FROM projects WHERE id = ?',
      <Object?>[project.id],
    );
    if (existing.isEmpty) {
      await _insertProject(executor, project);
      return;
    }
    Map<String, dynamic> previousEnvelope = <String, dynamic>{};
    if (existing.isNotEmpty) {
      final raw = existing.single['legacy_payload_json'];
      if (raw is String && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is! Map) {
          throw FormatException('Project metadata is invalid for ${project.id}');
        }
        previousEnvelope = Map<String, dynamic>.from(decoded);
      }
    }
    final envelope = <String, dynamic>{
      ...previousEnvelope,
      ...codec.encode(project),
    };
    final legacyCenterId = project.legacyFields.containsKey('legacyCenterId')
        ? project.legacyFields['legacyCenterId']
        : existing.isNotEmpty
            ? existing.single['legacy_center_id']
            : null;
    if (legacyCenterId is String) {
      envelope['legacyCenterId'] = legacyCenterId;
    }
    await executor.runInsert(
      '''INSERT INTO projects
         (id, name, color_value, is_archived, legacy_center_id, legacy_payload_json)
         VALUES (?, ?, ?, ?, ?, ?)
         ON CONFLICT(id) DO UPDATE SET
           name = excluded.name,
           color_value = excluded.color_value,
           is_archived = excluded.is_archived,
           legacy_center_id = excluded.legacy_center_id,
           legacy_payload_json = excluded.legacy_payload_json''',
      <Object?>[
        project.id,
        project.title,
        project.colorValue,
        project.isArchived ? 1 : 0,
        legacyCenterId,
        jsonEncode(envelope),
      ],
    );
    if (project.itemIdsSpecified) {
      await executor.runDelete(
        'DELETE FROM project_items WHERE project_id = ?',
        <Object?>[project.id],
      );
      final seenTaskIds = <String>{};
      for (var ordinal = 0; ordinal < project.itemIds.length; ordinal++) {
        final taskId = project.itemIds[ordinal];
        if (!seenTaskIds.add(taskId)) {
          throw ArgumentError('Duplicate Task id $taskId in Project ${project.id}.');
        }
        await executor.runInsert(
          '''INSERT INTO project_items (project_id, task_id, ordinal)
             VALUES (?, ?, ?)''',
          <Object?>[project.id, taskId, ordinal],
        );
      }
    }
  }

  Future<void> _insertProject(QueryExecutor executor, ProjectPlan project) async {
    final legacyCenterId = project.legacyFields['legacyCenterId'];
    await executor.runInsert(
      '''INSERT INTO projects
         (id, name, color_value, is_archived, legacy_center_id, legacy_payload_json)
         VALUES (?, ?, ?, ?, ?, ?)''',
      <Object?>[
        project.id,
        project.title,
        project.colorValue,
        project.isArchived ? 1 : 0,
        legacyCenterId,
        jsonEncode(codec.encode(project)),
      ],
    );
    if (project.itemIdsSpecified) {
      final seenTaskIds = <String>{};
      for (var ordinal = 0; ordinal < project.itemIds.length; ordinal++) {
        final taskId = project.itemIds[ordinal];
        if (!seenTaskIds.add(taskId)) {
          throw ArgumentError('Duplicate Task id $taskId in Project ${project.id}.');
        }
        await executor.runInsert(
          '''INSERT INTO project_items (project_id, task_id, ordinal)
             VALUES (?, ?, ?)''',
          <Object?>[project.id, taskId, ordinal],
        );
      }
    }
  }
}
