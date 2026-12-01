import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'g1_drift_schema.dart';
import 'project_store.dart';
import 'task_store.dart';
import 'task_storage_lock.dart';

/// Immutable identity for one canonical Project↔Category relationship.
///
/// The pair is an edge only: it never owns or duplicates either endpoint.
class ProjectCategoryLink {
  const ProjectCategoryLink({
    required this.projectId,
    required this.categoryId,
  });

  final String projectId;
  final String categoryId;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'projectId': projectId,
        'categoryId': categoryId,
      };

  @override
  bool operator ==(Object other) =>
      other is ProjectCategoryLink &&
      other.projectId == projectId &&
      other.categoryId == categoryId;

  @override
  int get hashCode => Object.hash(projectId, categoryId);
}

/// Canonical access to the existing Project↔Category relation.
///
/// This store owns only edges in the existing schema-v9 `project_categories`
/// table. It does not create another Category catalog or database. Its default
/// Flutter-test executor is the same executor owned by TaskStore, so Task,
/// Project and Project↔Category operations exercise one canonical SQL state.
class ProjectCategoryStore {
  ProjectCategoryStore({QueryExecutor? executor}) : _injectedExecutor = executor;

  static QueryExecutor? _sharedDatabase;
  static final Expando<Future<void>> _readyByExecutor =
      Expando<Future<void>>('project-category-store-ready');

  final QueryExecutor? _injectedExecutor;

  QueryExecutor get _database {
    final injected = _injectedExecutor;
    if (injected != null) return injected;
    if (Platform.environment['FLUTTER_TEST'] == 'true') {
      return TaskStore.sharedTestExecutor;
    }
    return _sharedDatabase ??= driftDatabase(name: 'arvin');
  }

  Future<void> _ensureReady() async {
    final executor = _database;
    final pending = _readyByExecutor[executor];
    if (pending != null) {
      await pending;
      return;
    }
    late final Future<void> shared;
    shared = () async {
      await TaskStorageLock.synchronized<void>(
        () => G1DriftSchema.install(executor),
        operationName: 'project_category_store.schema_install',
      );
      // ProjectStore owns Project identity and legacy migration. Reuse it;
      // do not introduce a second Project catalog or migration path.
      await ProjectStore(executor: executor).load();
    }().catchError((Object error, StackTrace stackTrace) {
      if (identical(_readyByExecutor[executor], shared)) {
        _readyByExecutor[executor] = null;
      }
      Error.throwWithStackTrace(error, stackTrace);
    });
    _readyByExecutor[executor] = shared;
    await shared;
  }

  Future<List<ProjectCategoryLink>> loadAllLinks() async {
    await _ensureReady();
    final executor = _database;
    return TaskStorageLock.synchronized<List<ProjectCategoryLink>>(() async {
      final rows = await executor.runSelect(
        'SELECT project_id, category_id FROM project_categories ORDER BY project_id, category_id',
        const [],
      );
      return List<ProjectCategoryLink>.unmodifiable(rows.map((row) =>
          ProjectCategoryLink(
            projectId: row['project_id'] as String,
            categoryId: row['category_id'] as String,
          )));
    }, operationName: 'project_category_store.load_all_links');
  }

  /// Adds backup relationships without removing device-local relationships.
  Future<void> mergeLinks(Iterable<ProjectCategoryLink> links) async {
    final values = List<ProjectCategoryLink>.of(links);
    final keys = values.map((link) => '${link.projectId}\u0000${link.categoryId}').toSet();
    if (keys.length != values.length) {
      throw ArgumentError('Duplicate Project↔Category relationship in backup.');
    }
    await _ensureReady();
    final executor = _database;
    await TaskStorageLock.synchronized<void>(() async {
      await executor.runCustom('BEGIN');
      try {
        for (final link in values) {
          _validateIds(link.projectId, link.categoryId);
          await executor.runInsert(
            'INSERT OR IGNORE INTO project_categories (project_id, category_id) VALUES (?, ?)',
            <Object?>[link.projectId, link.categoryId],
          );
        }
        await executor.runCustom('COMMIT');
      } catch (_) {
        try { await executor.runCustom('ROLLBACK'); } catch (_) {}
        rethrow;
      }
    }, operationName: 'project_category_store.merge_links');
  }

  /// Restores an exact relationship snapshot. It never deletes Project or
  /// Category endpoints and is used only by restore rollback.
  Future<void> replaceAllLinks(Iterable<ProjectCategoryLink> links) async {
    final values = List<ProjectCategoryLink>.of(links);
    final keys = values.map((link) => '${link.projectId}\u0000${link.categoryId}').toSet();
    if (keys.length != values.length) {
      throw ArgumentError('Duplicate Project↔Category relationship in snapshot.');
    }
    await _ensureReady();
    final executor = _database;
    await TaskStorageLock.synchronized<void>(() async {
      await executor.runCustom('BEGIN');
      try {
        await executor.runCustom('DELETE FROM project_categories');
        for (final link in values) {
          _validateIds(link.projectId, link.categoryId);
          await executor.runInsert(
            'INSERT INTO project_categories (project_id, category_id) VALUES (?, ?)',
            <Object?>[link.projectId, link.categoryId],
          );
        }
        await executor.runCustom('COMMIT');
      } catch (_) {
        try { await executor.runCustom('ROLLBACK'); } catch (_) {}
        rethrow;
      }
    }, operationName: 'project_category_store.replace_all_links');
  }

  /// Adds one edge idempotently. Existing SQL foreign keys validate both ends.
  Future<void> linkCategory(String projectId, String categoryId) async {
    _validateIds(projectId, categoryId);
    await _ensureReady();
    final executor = _database;
    await TaskStorageLock.synchronized<void>(() => executor.runInsert(
      '''INSERT OR IGNORE INTO project_categories (project_id, category_id)
         VALUES (?, ?)''',
      <Object?>[projectId, categoryId],
    ), operationName: 'project_category_store.link');
  }

  /// Removes only this edge; Project and Category records remain untouched.
  Future<void> unlinkCategory(String projectId, String categoryId) async {
    _validateIds(projectId, categoryId);
    await _ensureReady();
    final executor = _database;
    await TaskStorageLock.synchronized<void>(() => executor.runDelete(
      'DELETE FROM project_categories WHERE project_id = ? AND category_id = ?',
      <Object?>[projectId, categoryId],
    ), operationName: 'project_category_store.unlink');
  }

  Future<List<String>> categoryIdsForProject(String projectId) async {
    if (projectId.trim().isEmpty) {
      throw ArgumentError('Project id cannot be empty.');
    }
    await _ensureReady();
    final executor = _database;
    return TaskStorageLock.synchronized<List<String>>(() async {
      final rows = await executor.runSelect(
        'SELECT category_id FROM project_categories WHERE project_id = ? ORDER BY category_id',
        <Object?>[projectId],
      );
      return List<String>.unmodifiable(
        rows.map((row) => row['category_id'] as String),
      );
    }, operationName: 'project_category_store.categories_for_project');
  }

  Future<List<String>> projectIdsForCategory(String categoryId) async {
    if (categoryId.trim().isEmpty) {
      throw ArgumentError('Category id cannot be empty.');
    }
    await _ensureReady();
    final executor = _database;
    return TaskStorageLock.synchronized<List<String>>(() async {
      final rows = await executor.runSelect(
        'SELECT project_id FROM project_categories WHERE category_id = ? ORDER BY project_id',
        <Object?>[categoryId],
      );
      return List<String>.unmodifiable(
        rows.map((row) => row['project_id'] as String),
      );
    }, operationName: 'project_category_store.projects_for_category');
  }

  /// Writes Project↔Category edges inside an existing caller-owned SQLite
  /// transaction. ProjectStore uses this to keep Project identity + edge
  /// replacement atomic while this store remains the sole SQL writer.
  ///
  /// The caller must hold TaskStorageLock and have an open transaction on the
  /// exact executor passed here. This method intentionally does not acquire a
  /// second lock or begin/commit a nested transaction.
  Future<void> replaceProjectCategoriesInTransaction({
    required QueryExecutor executor,
    required String projectId,
    required Iterable<String> categoryIds,
  }) async {
    if (!identical(executor, _database)) {
      throw ArgumentError('Project↔Category writes must use the canonical executor.');
    }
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

  /// Replaces one Project's Category edges atomically, preserving all other
  /// Projects' links. Unknown Categories fail via FK and roll back the change.
  Future<void> replaceProjectCategories(
    String projectId,
    Iterable<String> categoryIds,
  ) async {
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
    await _ensureReady();
    final executor = _database;
    await TaskStorageLock.synchronized<void>(() async {
      await executor.runCustom('BEGIN');
      try {
        await replaceProjectCategoriesInTransaction(
          executor: executor,
          projectId: projectId,
          categoryIds: values,
        );
        await executor.runCustom('COMMIT');
      } catch (_) {
        try {
          await executor.runCustom('ROLLBACK');
        } catch (_) {}
        rethrow;
      }
    }, operationName: 'project_category_store.replace_project_categories');
  }

  /// Replaces one Category's Project edges atomically, preserving all other
  /// Categories' links.
  Future<void> replaceCategoryProjects(
    String categoryId,
    Iterable<String> projectIds,
  ) async {
    if (categoryId.trim().isEmpty) {
      throw ArgumentError('Category id cannot be empty.');
    }
    final values = List<String>.of(projectIds);
    if (values.any((id) => id.trim().isEmpty)) {
      throw ArgumentError('Project id cannot be empty.');
    }
    if (values.toSet().length != values.length) {
      throw ArgumentError('Duplicate Project id in Category links.');
    }
    await _ensureReady();
    final executor = _database;
    await TaskStorageLock.synchronized<void>(() async {
      await executor.runCustom('BEGIN');
      try {
        final categories = await executor.runSelect(
          'SELECT id FROM categories WHERE id = ?',
          <Object?>[categoryId],
        );
        if (categories.isEmpty) throw StateError('Unknown Category: $categoryId');
        // Apply only the edge delta. Pair-scoped deletes use the same
        // primitive as unlinkCategory, while unchanged relationships remain
        // untouched. This avoids rebuilding every edge for a Category and
        // keeps the operation strictly scoped to the requested endpoint.
        final existingRows = await executor.runSelect(
          'SELECT project_id FROM project_categories WHERE category_id = ?',
          <Object?>[categoryId],
        );
        final desiredProjects = values.toSet();
        for (final row in existingRows) {
          final projectId = row['project_id'] as String;
          if (desiredProjects.contains(projectId)) continue;
          await executor.runDelete(
            'DELETE FROM project_categories WHERE project_id = ? AND category_id = ?',
            <Object?>[projectId, categoryId],
          );
        }
        for (final projectId in values) {
          await executor.runInsert(
            'INSERT OR IGNORE INTO project_categories (project_id, category_id) VALUES (?, ?)',
            <Object?>[projectId, categoryId],
          );
        }
        await executor.runCustom('COMMIT');
      } catch (_) {
        try {
          await executor.runCustom('ROLLBACK');
        } catch (_) {}
        rethrow;
      }
    }, operationName: 'project_category_store.replace_category_projects');
  }

  static void _validateIds(String projectId, String categoryId) {
    if (projectId.trim().isEmpty) {
      throw ArgumentError('Project id cannot be empty.');
    }
    if (categoryId.trim().isEmpty) {
      throw ArgumentError('Category id cannot be empty.');
    }
  }
}
