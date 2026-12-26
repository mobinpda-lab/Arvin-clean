import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/goal_project.dart';
import 'g1_drift_schema.dart';
import 'project_plan_codec.dart';
import 'project_category_sql_writer.dart';
import 'project_task_membership_sql_writer.dart';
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

  void _logInitStage(String stage) {
    if (Platform.environment['FLUTTER_TEST'] == 'true') {
      debugPrint('PROJECT_STORE_INIT_STAGE=$stage');
    }
  }

  Future<void> _initialize(QueryExecutor executor) async {
    _logInitStage('START');
    // Enter the storage Runner before starting the outer trace span.
    // In widget tests, tracing START in the caller's FakeAsync zone before
    // TaskStorageLock invokes its real-async Runner can stall initialization
    // before the schema-install callback is reached.
    await TaskStorageLock.synchronized<void>(
      () => arvinTraceOperation<void>(
        'project_store.initialize.schema_install',
        () => G1DriftSchema.install(executor),
      ),
      operationName: 'project_store.schema_install',
    );
    _logInitStage('SCHEMA_INSTALLED');
    // Tasks own the referenced identity. Initialize them in their own lock
    // operation before the Project migration lock is acquired.
    await arvinTraceFuture(
      'project.store.task_prerequisite',
      TaskStore(executor: executor).load(),
    );
    _logInitStage('TASK_PREREQUISITE_COMPLETED');

    await TaskStorageLock.synchronized<void>(
      () => arvinTraceOperation<void>(
        'project_store.initialize.legacy_migration',
        () async {
      final marker = await arvinTraceOperation(
        'project_store.legacy_migration.marker_read',
        () => executor.runSelect(
          "SELECT value FROM arvin_storage_meta WHERE key = 'legacy_projects_migrated'",
          const [],
        ),
      );
      _logInitStage('LEGACY_MARKER_READ:${marker.isNotEmpty}');
      if (marker.isEmpty || marker.single['value'] != '1') {
        final prefs = await arvinTraceOperation<SharedPreferences>(
          'project_store.legacy_migration.preferences_load',
          () => SharedPreferences.getInstance(),
        );
        _logInitStage('PREFERENCES_LOADED');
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
      }
      await _reconcileLegacyTaskProjectMemberships(executor);
      _logInitStage('LEGACY_MIGRATION_COMPLETED');
        },
      ),
      operationName: 'project_store.legacy_migration',
    );
    _logInitStage('COMPLETED');
  }

  Future<void> _reconcileLegacyTaskProjectMemberships(
    QueryExecutor executor,
  ) async {
    const markerKey = 'project_task_membership_sync_v1';
    final marker = await executor.runSelect(
      'SELECT value FROM arvin_storage_meta WHERE key = ?',
      <Object?>[markerKey],
    );
    if (marker.isNotEmpty) {
      if (marker.single['value'] != '1') {
        throw StateError('Unexpected Project membership repair marker.');
      }
      return;
    }

    await executor.runCustom('BEGIN');
    try {
      final rows = await executor.runSelect(
        'SELECT task_id, project_id, ordinal FROM project_items ORDER BY task_id, ordinal',
        const <Object?>[],
      );
      final byTask = <String, List<Map<String, Object?>>>{};
      for (final row in rows) {
        final taskId = row['task_id'] as String;
        (byTask[taskId] ??= <Map<String, Object?>>[]).add(row);
      }
      for (final entry in byTask.entries) {
        final taskId = entry.key;
        final memberships = entry.value;
        final taskRows = await executor.runSelect(
          'SELECT project_id FROM tasks WHERE id = ?',
          <Object?>[taskId],
        );
        if (taskRows.isEmpty) continue;
        final directProjectId = taskRows.single['project_id'] as String?;
        String? code;
        Map<String, Object?> details = <String, Object?>{};
        if (memberships.length > 1) {
          code = 'TASK_MULTIPLE_LEGACY_PROJECTS';
          details = <String, Object?>{
            'projectIds': memberships.map((row) => row['project_id']).toList(),
            'directProjectId': directProjectId,
          };
        } else {
          final legacyProjectId = memberships.single['project_id'] as String;
          if (directProjectId == null) {
            await ProjectTaskMembershipSqlWriter.assign(
              executor: executor,
              taskId: taskId,
              projectId: legacyProjectId,
              ordinal: (memberships.single['ordinal'] as num).toInt(),
            );
          } else if (directProjectId != legacyProjectId) {
            code = 'TASK_PROJECT_MEMBERSHIP_MISMATCH';
            details = <String, Object?>{
              'legacyProjectId': legacyProjectId,
              'directProjectId': directProjectId,
            };
          }
        }
        if (code != null) {
          final existingExceptions = await executor.runSelect(
            '''SELECT id FROM arvin_migration_exceptions
               WHERE entity_type = 'task' AND entity_id = ? AND code = ?
               LIMIT 1''',
            <Object?>[taskId, code],
          );
          if (existingExceptions.isEmpty) {
            await executor.runInsert(
              '''INSERT OR IGNORE INTO arvin_migration_exceptions
                 (id, migration_key, entity_type, entity_id, code, details_json, created_at)
                 VALUES (?, ?, 'task', ?, ?, ?, ?)''',
              <Object?>[
                'project-membership-v1:$taskId:$code',
                markerKey,
                taskId,
                code,
                jsonEncode(details),
                DateTime.now().toUtc().toIso8601String(),
              ],
            );
          }
        }
      }
      await executor.runInsert(
        '''INSERT INTO arvin_storage_meta(key, value) VALUES (?, '1')
           ON CONFLICT(key) DO UPDATE SET value = '1' ''',
        <Object?>[markerKey],
      );
      await executor.runCustom('COMMIT');
    } catch (_) {
      try { await executor.runCustom('ROLLBACK'); } catch (_) {}
      rethrow;
    }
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
          '''SELECT tasks.id
             FROM tasks
             LEFT JOIN project_items
               ON project_items.task_id = tasks.id
              AND project_items.project_id = ?
             WHERE tasks.project_id = ?
             ORDER BY COALESCE(project_items.ordinal, tasks.storage_ordinal),
                      tasks.storage_ordinal, tasks.id''',
          <Object?>[row['id'], row['id']],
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
          'itemIds': itemRows.map((item) => item['id'] as String).toList(),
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

        await ProjectTaskMembershipSqlWriter.assign(
          executor: executor,
          taskId: normalizedTaskId,
          projectId: projectId,
        );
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
      'tasks',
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
    // Historical FollowUps may outlive the Task's current Project membership.
    // Keep the referenced Project identity durable; archive it instead of
    // deleting the Project and orphaning its event-time timeline attribution.
    final historicalFollowUps = await executor.runSelect(
      'SELECT extension_json FROM follow_ups WHERE extension_json IS NOT NULL',
      const <Object?>[],
    );
    for (final row in historicalFollowUps) {
      final raw = row['extension_json'];
      if (raw is! String || raw.trim().isEmpty) continue;
      final payload = jsonDecode(raw);
      if (payload is Map && payload['projectIdAtEvent'] == projectId) {
        throw ProjectDeleteBlocked(projectId);
      }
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
    } else {
      Map<String, dynamic> previousEnvelope = <String, dynamic>{};
      final raw = existing.single['legacy_payload_json'];
      if (raw is String && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is! Map) {
          throw FormatException('Project metadata is invalid for ${project.id}');
        }
        previousEnvelope = Map<String, dynamic>.from(decoded);
      }
      final envelope = <String, dynamic>{
        ...previousEnvelope,
        ...codec.encode(project),
      };
      final legacyCenterId = project.legacyFields.containsKey('legacyCenterId')
          ? project.legacyFields['legacyCenterId']
          : existing.single['legacy_center_id'];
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
    }
    if (project.itemIdsSpecified) {
      await _synchronizeProjectTaskMembership(executor, project);
    }
  }

  Future<void> _synchronizeProjectTaskMembership(
    QueryExecutor executor,
    ProjectPlan project,
  ) async {
    final desiredTaskIds = project.itemIds.toSet();
    if (desiredTaskIds.length != project.itemIds.length) {
      throw ArgumentError('Duplicate Task id in Project ${project.id}.');
    }

    // Compare against the canonical direct assignment, not the legacy join
    // table. Unresolved multi-membership evidence is deliberately left intact.
    final activeRows = await executor.runSelect(
      'SELECT id FROM tasks WHERE project_id = ? ORDER BY storage_ordinal, id',
      <Object?>[project.id],
    );
    final activeTaskIds = activeRows.map((row) => row['id'] as String).toSet();

    for (final taskId in activeTaskIds.difference(desiredTaskIds)) {
      final taskRows = await executor.runSelect(
        'SELECT center_id, category_id FROM tasks WHERE id = ?',
        <Object?>[taskId],
      );
      if (taskRows.isEmpty) {
        throw StateError('Project ${project.id} references missing Task $taskId.');
      }
      final memberships = await executor.runSelect(
        'SELECT project_id FROM project_items WHERE task_id = ?',
        <Object?>[taskId],
      );
      if (memberships.length > 1) {
        throw StateError('Ambiguous historical Project membership for Task $taskId.');
      }
      await _validateProjectTaskAssignmentEdges(
        executor,
        taskId: taskId,
        projectId: null,
        centerId: taskRows.single['center_id'] as String?,
        categoryId: taskRows.single['category_id'] as String?,
      );
      await ProjectTaskMembershipSqlWriter.assign(
        executor: executor,
        taskId: taskId,
        projectId: null,
      );
    }

    for (var ordinal = 0; ordinal < project.itemIds.length; ordinal++) {
      final taskId = project.itemIds[ordinal];
      final taskRows = await executor.runSelect(
        'SELECT project_id, center_id, category_id FROM tasks WHERE id = ?',
        <Object?>[taskId],
      );
      if (taskRows.isEmpty) {
        throw ArgumentError('Unknown Task in Project membership: $taskId');
      }
      final directProjectId = taskRows.single['project_id'] as String?;
      final memberships = await executor.runSelect(
        'SELECT project_id FROM project_items WHERE task_id = ?',
        <Object?>[taskId],
      );

      if (memberships.length > 1) {
        // If the canonical direct link already selects this Project, preserve
        // the old conflicting rows as unresolved evidence rather than rewriting
        // them during an unrelated Project metadata edit.
        if (directProjectId == project.id) continue;
        throw StateError('Ambiguous historical Project membership for Task $taskId.');
      }
      if (directProjectId != null && directProjectId != project.id) {
        throw StateError('Task $taskId is already assigned to Project $directProjectId.');
      }
      await _validateProjectTaskAssignmentEdges(
        executor,
        taskId: taskId,
        projectId: project.id,
        centerId: taskRows.single['center_id'] as String?,
        categoryId: taskRows.single['category_id'] as String?,
      );
      if (memberships.isNotEmpty &&
          memberships.single['project_id'] != project.id) {
        throw StateError('Task $taskId has a conflicting legacy Project membership.');
      }
      await ProjectTaskMembershipSqlWriter.assign(
        executor: executor,
        taskId: taskId,
        projectId: project.id,
        ordinal: ordinal,
      );
    }
  }

  Future<void> _validateProjectTaskAssignmentEdges(
    QueryExecutor executor, {
    required String taskId,
    required String? projectId,
    required String? centerId,
    required String? categoryId,
  }) async {
    if (projectId != null && centerId != null) {
      final centerEdges = await executor.runSelect(
        'SELECT 1 FROM center_projects WHERE center_id = ? AND project_id = ? LIMIT 1',
        <Object?>[centerId, projectId],
      );
      if (centerEdges.isEmpty) {
        throw StateError(
          'Task $taskId cannot join Center $centerId to Project $projectId: the relationship does not exist.',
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
          'Task $taskId cannot join Project $projectId to Category $categoryId: the relationship does not exist.',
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
          'Task $taskId cannot clear its Project while Center $centerId and Category $categoryId have no shared Project path.',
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
