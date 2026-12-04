import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../models/center.dart';
import 'g1_drift_schema.dart';
import 'project_store.dart';
import 'task_store.dart';
import 'task_storage_lock.dart';
import 'arvin_async_trace.dart';

/// Canonical Center persistence over the existing G1 SQLite database.
///
/// This store does not create a second database or relationship catalog.
/// Center↔Project links are stored only in the schema-v9 center_projects table.
class CenterStore {
  CenterStore({QueryExecutor? executor}) : _injectedExecutor = executor;

  static QueryExecutor? _sharedDatabase;
  static final Expando<Future<void>> _readyByExecutor =
      Expando<Future<void>>('center-store-ready');
  static final Expando<bool> _closingByExecutor =
      Expando<bool>('center-store-closing');

  final QueryExecutor? _injectedExecutor;

  static Future<void> resetTestDatabase() async {
    if (Platform.environment['FLUTTER_TEST'] != 'true') return;

    // Center, Project and Task are one production database. Tests must use
    // that same executor too; closing it is owned by TaskStore so the three
    // stores cannot accidentally retain separate in-memory graphs.
    final executor = TaskStore.sharedTestExecutor;
    _closingByExecutor[executor] = true;
    final pending = _readyByExecutor[executor];
    if (pending != null) {
      try {
        await pending;
      } catch (_) {
        // A failed initialization still has to be drained before close.
      }
    }
    await TaskStore.resetTestDatabase();
    _readyByExecutor[executor] = null;
    _closingByExecutor[executor] = null;
  }

  QueryExecutor get _database {
    final injected = _injectedExecutor;
    if (injected != null) return injected;
    if (Platform.environment['FLUTTER_TEST'] == 'true') {
      return TaskStore.sharedTestExecutor;
    }
    return _sharedDatabase ??= driftDatabase(name: 'arvin');
  }

  void _ensureNotClosing(QueryExecutor executor) {
    if (_closingByExecutor[executor] == true) {
      throw StateError('CenterStore database shutdown has begun');
    }
  }

  Future<void> _ensureReady() {
    final executor = _database;
    _ensureNotClosing(executor);
    final pending = _readyByExecutor[executor];
    if (pending != null) return pending;

    // Share one initialization Future across every CenterStore instance that
    // references the same executor, not merely one page/store object.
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
      debugPrint('CENTER_STORE_INIT_STAGE=$stage');
    }
  }

  Future<void> _initialize(QueryExecutor executor) async {
    _logInitStage('START');
    await TaskStorageLock.synchronized<void>(
      () => G1DriftSchema.install(executor),
      operationName: 'center_store.schema_install',
    );
    _logInitStage('SCHEMA_INSTALLED');
    // ProjectStore performs its own serialized prerequisite work after this
    // lock has been released; do not nest the non-reentrant storage lock.
    await arvinTraceFuture(
      'center.store.project_prerequisite',
      ProjectStore(executor: executor).load(),
    );
    _logInitStage('PROJECT_PREREQUISITE_COMPLETED');
    _logInitStage('COMPLETED');
  }

  Future<List<Center>> load({bool includeArchived = true}) async {
    await _ensureReady();
    final executor = _database;
    _ensureNotClosing(executor);
    return TaskStorageLock.synchronized<List<Center>>(() async {
      final rows = await executor.runSelect(
        includeArchived
            ? 'SELECT * FROM centers ORDER BY name COLLATE NOCASE, id'
            : 'SELECT * FROM centers WHERE is_archived = 0 ORDER BY name COLLATE NOCASE, id',
        const [],
      );
      return List<Center>.unmodifiable(rows.map(_decode));
    }, operationName: 'center_store.load');
  }

  /// Searches Center names while preserving the store's canonical sort order.
  /// Archived rows are excluded by default and can be included explicitly.
  Future<List<Center>> search(
    String query, {
    bool includeArchived = false,
  }) async {
    final needle = query.trim().toLowerCase();
    final centers = await load(includeArchived: includeArchived);
    if (needle.isEmpty) return centers;
    return List<Center>.unmodifiable(
      centers.where((center) => center.name.toLowerCase().contains(needle)),
    );
  }

  Future<Center?> findById(String centerId) async {
    await _ensureReady();
    final executor = _database;
    _ensureNotClosing(executor);
    return TaskStorageLock.synchronized<Center?>(() async {
      final rows = await executor.runSelect(
        'SELECT * FROM centers WHERE id = ?',
        <Object?>[centerId],
      );
      return rows.isEmpty ? null : _decode(rows.single);
    });
  }

  Future<Center> create({
    required String id,
    required String name,
  }) async {
    final now = DateTime.now().toUtc();
    final center = Center(
      id: id,
      name: name.trim(),
      createdAt: now,
      updatedAt: now,
    );
    await upsert(<Center>[center]);
    return (await findById(id))!;
  }

  /// Additive identity-preserving upsert. Existing created_at is immutable.
  Future<void> upsert(Iterable<Center> centers) async {
    await _ensureReady();
    final executor = _database;
    _ensureNotClosing(executor);
    await TaskStorageLock.synchronized<void>(() async {
    final values = List<Center>.of(centers);
    final ids = values.map((center) => center.id).toSet();
    if (ids.length != values.length) {
      throw ArgumentError('Duplicate Center id in upsert batch.');
    }
    for (final center in values) {
      if (center.id.trim().isEmpty) {
        throw ArgumentError('Center id cannot be empty.');
      }
      if (center.name.trim().isEmpty) {
        throw ArgumentError('Center name cannot be empty.');
      }
    }

    await executor.runCustom('BEGIN');
    try {
      for (final center in values) {
        final existing = await executor.runSelect(
          'SELECT created_at FROM centers WHERE id = ?',
          <Object?>[center.id],
        );
        final createdAt = existing.isEmpty
            ? center.createdAt.toUtc().toIso8601String()
            : existing.single['created_at'] as String;
        await executor.runInsert(
          '''INSERT INTO centers
             (id, name, is_archived, created_at, updated_at)
             VALUES (?, ?, ?, ?, ?)
             ON CONFLICT(id) DO UPDATE SET
               name = excluded.name,
               is_archived = excluded.is_archived,
               updated_at = excluded.updated_at''',
          <Object?>[
            center.id,
            center.name.trim(),
            center.isArchived ? 1 : 0,
            createdAt,
            center.updatedAt.toUtc().toIso8601String(),
          ],
        );
      }
      await executor.runCustom('COMMIT');
    } catch (_) {
      try {
        await executor.runCustom('ROLLBACK');
      } catch (_) {}
      rethrow;
    }
    });
  }

  Future<Center> rename(String centerId, String name) async {
    final current = await findById(centerId);
    if (current == null) throw StateError('Unknown Center: $centerId');
    final nextName = name.trim();
    if (nextName.isEmpty) throw ArgumentError('Center name cannot be empty.');
    await upsert(<Center>[
      current.copyWith(name: nextName, updatedAt: DateTime.now().toUtc()),
    ]);
    return (await findById(centerId))!;
  }

  Future<void> archive(String centerId) => _setArchived(centerId, true);

  Future<void> restore(String centerId) => _setArchived(centerId, false);

  Future<void> _setArchived(String centerId, bool archived) async {
    await _ensureReady();
    final executor = _database;
    _ensureNotClosing(executor);
    await TaskStorageLock.synchronized<void>(() async {
      final changed = await executor.runUpdate(
        'UPDATE centers SET is_archived = ?, updated_at = ? WHERE id = ?',
        <Object?>[
          archived ? 1 : 0,
          DateTime.now().toUtc().toIso8601String(),
          centerId,
        ],
      );
      if (changed != 1) throw StateError('Unknown Center: $centerId');
    });
  }

  /// Idempotently creates one edge. Foreign keys reject unknown endpoints.
  Future<void> linkProject(String centerId, String projectId) async {
    await _ensureReady();
    final executor = _database;
    _ensureNotClosing(executor);
    await TaskStorageLock.synchronized<void>(() => executor.runInsert(
      '''INSERT OR IGNORE INTO center_projects (center_id, project_id)
         VALUES (?, ?)''',
      <Object?>[centerId, projectId],
    ));
  }

  /// Removes only the requested edge; neither endpoint is deleted.
  Future<void> unlinkProject(String centerId, String projectId) async {
    await _ensureReady();
    final executor = _database;
    _ensureNotClosing(executor);
    await TaskStorageLock.synchronized<void>(() => executor.runDelete(
      'DELETE FROM center_projects WHERE center_id = ? AND project_id = ?',
      <Object?>[centerId, projectId],
    ));
  }

  /// Explicitly replaces this Center's Project edges in one transaction.
  /// Omitted Project ids are unlinked only from this Center.
  Future<void> replaceProjectLinks(
    String centerId,
    Iterable<String> projectIds,
  ) async {
    await _ensureReady();
    final executor = _database;
    _ensureNotClosing(executor);
    await TaskStorageLock.synchronized<void>(() async {
    final values = List<String>.of(projectIds);
    if (values.toSet().length != values.length) {
      throw ArgumentError('Duplicate Project id in Center link replacement.');
    }
    await executor.runCustom('BEGIN');
    try {
      final center = await executor.runSelect(
        'SELECT id FROM centers WHERE id = ?',
        <Object?>[centerId],
      );
      if (center.isEmpty) throw StateError('Unknown Center: $centerId');
      await executor.runDelete(
        'DELETE FROM center_projects WHERE center_id = ?',
        <Object?>[centerId],
      );
      for (final projectId in values) {
        await executor.runInsert(
          'INSERT INTO center_projects (center_id, project_id) VALUES (?, ?)',
          <Object?>[centerId, projectId],
        );
      }
      await executor.runCustom('COMMIT');
    } catch (_) {
      try {
        await executor.runCustom('ROLLBACK');
      } catch (_) {}
      rethrow;
    }
    });
  }

  Future<List<Map<String,String>>> loadAllProjectLinks() async {
    await _ensureReady(); final db=_database; _ensureNotClosing(db);
    return TaskStorageLock.synchronized<List<Map<String,String>>>(() async {final rows=await db.runSelect('SELECT center_id,project_id FROM center_projects ORDER BY center_id,project_id',const <Object?>[]);return List<Map<String,String>>.unmodifiable(rows.map((r)=><String,String>{'centerId':r['center_id'] as String,'projectId':r['project_id'] as String}));});
  }
  Future<void> mergeProjectLinks(Iterable<Map<String,dynamic>> links) async {
    await _ensureReady(); final db=_database; _ensureNotClosing(db);
    await TaskStorageLock.synchronized<void>(() async {final values=links.map((v){final c=v['centerId'],p=v['projectId'];if(c is! String||c.trim().isEmpty||p is! String||p.trim().isEmpty)throw const FormatException('Invalid Center↔Project link');return (c:c,p:p);}).toList(growable:false);final keys=values.map((v)=>'${v.c}\\u0000${v.p}').toSet();if(keys.length!=values.length)throw const FormatException('Duplicate Center↔Project link');await db.runCustom('BEGIN');try{for(final v in values){await db.runInsert('INSERT OR IGNORE INTO center_projects(center_id,project_id) VALUES(?,?)',<Object?>[v.c,v.p]);}await db.runCustom('COMMIT');}catch(_){try{await db.runCustom('ROLLBACK');}catch(_){}rethrow;}});
  }
  /// Merges imported Centers and their Project edges atomically.
  /// Existing local Centers and edges are preserved; an invalid endpoint rolls
  /// back every Center and edge written by this import.
  Future<void> mergeGraph({
    required Iterable<Center> centers,
    required Iterable<Map<String, String>> projectLinks,
  }) async {
    await _ensureReady();
    final db = _database;
    _ensureNotClosing(db);
    final centerValues = List<Center>.of(centers);
    final centerIds = centerValues.map((center) => center.id).toSet();
    if (centerIds.length != centerValues.length ||
        centerValues.any((center) =>
            center.id.trim().isEmpty || center.name.trim().isEmpty)) {
      throw ArgumentError('Invalid or duplicate Center in imported graph.');
    }
    final links = List<Map<String, String>>.of(projectLinks);
    final keys = links
        .map((link) => '${link['centerId']}\\u0000${link['projectId']}')
        .toSet();
    if (keys.length != links.length ||
        links.any((link) =>
            (link['centerId'] ?? '').trim().isEmpty ||
            (link['projectId'] ?? '').trim().isEmpty)) {
      throw ArgumentError('Invalid or duplicate Center↔Project link.');
    }

    await TaskStorageLock.synchronized<void>(() async {
      await db.runCustom('BEGIN');
      try {
        for (final center in centerValues) {
          final existing = await db.runSelect(
            'SELECT created_at FROM centers WHERE id = ?',
            <Object?>[center.id],
          );
          final createdAt = existing.isEmpty
              ? center.createdAt.toUtc().toIso8601String()
              : existing.single['created_at'] as String;
          await db.runInsert(
            '''INSERT INTO centers
               (id, name, is_archived, created_at, updated_at)
               VALUES (?, ?, ?, ?, ?)
               ON CONFLICT(id) DO UPDATE SET
                 name = excluded.name,
                 is_archived = excluded.is_archived,
                 updated_at = excluded.updated_at''',
            <Object?>[
              center.id,
              center.name.trim(),
              center.isArchived ? 1 : 0,
              createdAt,
              center.updatedAt.toUtc().toIso8601String(),
            ],
          );
        }
        for (final link in links) {
          await db.runInsert(
            'INSERT OR IGNORE INTO center_projects(center_id, project_id) VALUES(?, ?)',
            <Object?>[link['centerId'], link['projectId']],
          );
        }
        await db.runCustom('COMMIT');
      } catch (_) {
        try {
          await db.runCustom('ROLLBACK');
        } catch (_) {}
        rethrow;
      }
    }, operationName: 'center_store.merge_graph');
  }

  Future<void> restoreGraph({required Iterable<Center> centers,required Iterable<Map<String,String>> projectLinks}) async {
    await _ensureReady(); final db=_database; _ensureNotClosing(db);
    await TaskStorageLock.synchronized<void>(() async {final values=List<Center>.of(centers);final ids=values.map((v)=>v.id).toSet();if(ids.length!=values.length)throw ArgumentError('Duplicate Center id');final links=List<Map<String,String>>.of(projectLinks);final keys=links.map((v)=>'${v['centerId']}\\u0000${v['projectId']}').toSet();if(keys.length!=links.length||links.any((v)=>(v['centerId']??'').isEmpty||(v['projectId']??'').isEmpty))throw ArgumentError('Invalid Center graph snapshot');
      await db.runCustom('BEGIN');try{await db.runCustom('DELETE FROM center_projects');final rows=await db.runSelect('SELECT id FROM centers',const <Object?>[]);for(final row in rows){final id=row['id'] as String;if(ids.contains(id))continue;final tasks=await db.runSelect('SELECT COUNT(*) AS count FROM tasks WHERE center_id=?',<Object?>[id]);if((tasks.single['count'] as num).toInt()>0)throw StateError('Center still referenced by Tasks: $id');await db.runDelete('DELETE FROM centers WHERE id=?',<Object?>[id]);}
        for(final c in values){await db.runInsert('''INSERT INTO centers(id,name,is_archived,created_at,updated_at) VALUES(?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET name=excluded.name,is_archived=excluded.is_archived,created_at=excluded.created_at,updated_at=excluded.updated_at''',<Object?>[c.id,c.name,c.isArchived?1:0,c.createdAt.toUtc().toIso8601String(),c.updatedAt.toUtc().toIso8601String()]);}
        for(final v in links){await db.runInsert('INSERT INTO center_projects(center_id,project_id) VALUES(?,?)',<Object?>[v['centerId'],v['projectId']]);}await db.runCustom('COMMIT');}catch(_){try{await db.runCustom('ROLLBACK');}catch(_){}rethrow;}});
  }

  Future<List<String>> projectIdsForCenter(String centerId) async {
    await _ensureReady();
    final executor = _database;
    _ensureNotClosing(executor);
    return TaskStorageLock.synchronized<List<String>>(() async {
      final rows = await executor.runSelect(
        'SELECT project_id FROM center_projects WHERE center_id = ? ORDER BY project_id',
        <Object?>[centerId],
      );
      return List<String>.unmodifiable(
        rows.map((row) => row['project_id'] as String),
      );
    });
  }

  Future<List<String>> centerIdsForProject(String projectId) async {
    await _ensureReady();
    final executor = _database;
    _ensureNotClosing(executor);
    return TaskStorageLock.synchronized<List<String>>(() async {
      final rows = await executor.runSelect(
        'SELECT center_id FROM center_projects WHERE project_id = ? ORDER BY center_id',
        <Object?>[projectId],
      );
      return List<String>.unmodifiable(
        rows.map((row) => row['center_id'] as String),
      );
    });
  }

  /// Deletion is allowed only after all graph edges and direct Task links end.
  Future<void> delete(String centerId) async {
    await _ensureReady();
    final executor = _database;
    _ensureNotClosing(executor);
    await TaskStorageLock.synchronized<void>(() async {
    await executor.runCustom('BEGIN');
    try {
      final center = await executor.runSelect(
        'SELECT id FROM centers WHERE id = ?',
        <Object?>[centerId],
      );
      if (center.isEmpty) throw StateError('Unknown Center: $centerId');
      final projectRows = await executor.runSelect(
        'SELECT COUNT(*) AS count FROM center_projects WHERE center_id = ?',
        <Object?>[centerId],
      );
      final taskRows = await executor.runSelect(
        'SELECT COUNT(*) AS count FROM tasks WHERE center_id = ?',
        <Object?>[centerId],
      );
      final projectCount = (projectRows.single['count'] as num).toInt();
      final taskCount = (taskRows.single['count'] as num).toInt();
      if (projectCount > 0 || taskCount > 0) {
        throw CenterDeleteBlocked(
          centerId: centerId,
          projectCount: projectCount,
          taskCount: taskCount,
        );
      }
      await executor.runDelete(
        'DELETE FROM centers WHERE id = ?',
        <Object?>[centerId],
      );
      await executor.runCustom('COMMIT');
    } catch (_) {
      try {
        await executor.runCustom('ROLLBACK');
      } catch (_) {}
      rethrow;
    }
    });
  }

  Center _decode(Map<String, Object?> row) {
    return Center(
      id: row['id'] as String,
      name: row['name'] as String,
      isArchived: (row['is_archived'] as num).toInt() == 1,
      createdAt: DateTime.parse(row['created_at'] as String),
      updatedAt: DateTime.parse(row['updated_at'] as String),
    );
  }
}
