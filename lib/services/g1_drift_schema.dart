import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../models/task_date_time_codec.dart';
import 'g1_rev10_hierarchy_v9_migration.dart';
import 'g1_person_directory_exclusion_v1_migration.dart';
import 'g1_occurrence_mirror_v1_migration.dart';
import 'g1_domain_data_v11_migration.dart';
import 'arvin_async_trace.dart';

/// G1-DRIFT relational schema foundation.
class G1DriftSchema implements QueryExecutorUser {
  G1DriftSchema({this.failureInjector});

  static const int version = 11;

  final G1HierarchyFailureInjector? failureInjector;
  bool _migrationsCompleted = false;

  static const List<String> _statements = <String>[
    '''CREATE TABLE IF NOT EXISTS tasks (
  id TEXT NOT NULL PRIMARY KEY, storage_ordinal INTEGER NOT NULL DEFAULT 0, title TEXT NOT NULL, description TEXT NOT NULL,
  created_at TEXT NULL, updated_at TEXT NULL, due_date TEXT NULL, due_time TEXT NULL,
  follow_up_enabled INTEGER NOT NULL, follow_up_date TEXT NULL, category TEXT NULL,
  notebook_kind TEXT NULL, reminder_date TEXT NULL, priority TEXT NOT NULL,
  archived INTEGER NOT NULL, trashed INTEGER NOT NULL, completed INTEGER NOT NULL,
  completed_at TEXT NULL, recurrence_json TEXT NULL, legacy_payload_json TEXT NULL)''',
    '''CREATE TABLE IF NOT EXISTS follow_ups (
  id TEXT NOT NULL PRIMARY KEY, task_id TEXT NOT NULL REFERENCES tasks(id),
  date_time TEXT NOT NULL, title TEXT NULL, note TEXT NOT NULL, result TEXT NULL,
  reminder_date TEXT NULL, next_follow_up TEXT NULL, completed INTEGER NOT NULL,
  waiting_for_response INTEGER NOT NULL DEFAULT 0,
  extension_json TEXT NULL,
  ordinal INTEGER NOT NULL, UNIQUE (task_id, ordinal))''',
    '''CREATE TABLE IF NOT EXISTS projects (
  id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL,
  color_value INTEGER NOT NULL DEFAULT 4283059371, is_archived INTEGER NOT NULL DEFAULT 0,
  legacy_center_id TEXT NULL, legacy_payload_json TEXT NULL)''',
    '''CREATE TABLE IF NOT EXISTS project_items (
  project_id TEXT NOT NULL REFERENCES projects(id), task_id TEXT NOT NULL REFERENCES tasks(id),
  ordinal INTEGER NOT NULL, PRIMARY KEY (project_id, task_id))''',
    '''CREATE TABLE IF NOT EXISTS taxonomy_categories (
  name TEXT NOT NULL PRIMARY KEY, created_at TEXT NOT NULL)''',
    '''CREATE TABLE IF NOT EXISTS tags (
  id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL)''',
    '''CREATE TABLE IF NOT EXISTS task_tags (
  task_id TEXT NOT NULL REFERENCES tasks(id), tag_id TEXT NOT NULL REFERENCES tags(id),
  ordinal INTEGER NOT NULL, PRIMARY KEY (task_id, tag_id))''',
    '''CREATE TABLE IF NOT EXISTS checklist_items (
  task_id TEXT NOT NULL REFERENCES tasks(id), ordinal INTEGER NOT NULL,
  value TEXT NOT NULL, PRIMARY KEY (task_id, ordinal))''',
    '''CREATE TABLE IF NOT EXISTS task_people (
  task_id TEXT NOT NULL REFERENCES tasks(id), person_id TEXT NOT NULL,
  person_json TEXT NOT NULL, ordinal INTEGER NOT NULL, PRIMARY KEY (task_id, person_id))''',
    '''CREATE TABLE IF NOT EXISTS people (
  id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL,
  created_at TEXT NOT NULL, updated_at TEXT NOT NULL)''',
    '''CREATE TABLE IF NOT EXISTS follow_up_people (
  follow_up_id TEXT NOT NULL REFERENCES follow_ups(id), person_id TEXT NOT NULL,
  ordinal INTEGER NOT NULL, PRIMARY KEY (follow_up_id, person_id))''',
    '''CREATE TABLE IF NOT EXISTS arvin_storage_meta (
  key TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL)''',
  ];

  @override
  int get schemaVersion => version;

  @override
  Future<void> beforeOpen(QueryExecutor executor, OpeningDetails details) async {
    // Drift passes a before-open executor wrapper that must be explicitly
    // marked ready before it can issue SQL.
    await executor.ensureOpen(this);
    await _runMigrations(
      executor,
      sourceVersion: details.versionBefore,
      failureInjector: failureInjector,
    );
    // Drift persists schemaVersion only after this callback completes.
    _migrationsCompleted = true;
  }

  // Successful installation is shared for the lifetime of one executor.
  // Multiple Stores use the same executor; rerunning PRAGMA and DDL from each
  // Store can otherwise overlap with another Store's transaction.
  static final Expando<Future<void>> _installations =
      Expando<Future<void>>('G1DriftSchema.installations');
  static final Map<QueryExecutor, Future<void>> _installTails =
      HashMap<QueryExecutor, Future<void>>.identity();

  static Future<void> install(
    QueryExecutor executor, {
    G1HierarchyFailureInjector? failureInjector,
  }) {
    // Failure-injection callers must execute the migration path even if this
    // executor was previously initialized, so they bypass the success cache.
    if (failureInjector != null) {
      return arvinTraceFuture('schema.install.failure_injection', _serializeInstall(executor, failureInjector: failureInjector));
    }

    final existing = _installations[executor];
    if (existing != null) return existing;

    final installation = arvinTraceFuture('schema.install', _serializeInstall(executor));
    final tracked = installation.catchError((Object error, StackTrace stackTrace) {
      _installations[executor] = null;
      Error.throwWithStackTrace(error, stackTrace);
    });
    _installations[executor] = tracked;
    return tracked;
  }

  static Future<void> _serializeInstall(
    QueryExecutor executor, {
    G1HierarchyFailureInjector? failureInjector,
  }) async {
    final previous = _installTails[executor];
    final turn = Completer<void>();
    _installTails[executor] = turn.future;
    try {
      if (previous != null) await previous;
      await _installNow(executor, failureInjector: failureInjector);
    } finally {
      turn.complete();
      if (identical(_installTails[executor], turn.future)) {
        _installTails.remove(executor);
      }
    }
  }

  static Future<void> _runMigrations(
    QueryExecutor executor, {
    required int? sourceVersion,
    G1HierarchyFailureInjector? failureInjector,
  }) async {
    if (sourceVersion != null &&
        sourceVersion != 0 &&
        sourceVersion < 7) {
      throw StateError(
        'Unsupported Arvin SQLite schema version $sourceVersion; '
        'the canonical v10 path only accepts Main v7/v8/v9-B/v10.',
      );
    }
    if (sourceVersion != null && sourceVersion > version) {
      throw StateError(
        'Arvin SQLite schema version $sourceVersion is a historical '
        'v19/v20-or-later lineage. No verified upgrade edge to canonical '
        'v10 exists; refusing to downgrade or rewrite this database.',
      );
    }

    await executor.runCustom('PRAGMA foreign_keys = ON');
    final foreignKeys = await executor.runSelect(
      'PRAGMA foreign_keys',
      const [],
    );
    if (foreignKeys.isEmpty ||
        (foreignKeys.single.values.first as num).toInt() != 1) {
      throw StateError('Canonical G1 migration requires SQLite foreign_keys=ON.');
    }
    await executor.runCustom('PRAGMA busy_timeout = 5000');
    await executor.runCustom('PRAGMA synchronous = NORMAL');

    if (sourceVersion != null && sourceVersion >= 9) {
      final metaTable = await executor.runSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'arvin_storage_meta'",
        const [],
      );
      var hierarchyMarker = <Map<String, Object?>>[];
      if (metaTable.isNotEmpty) {
        hierarchyMarker = await executor.runSelect(
          'SELECT value FROM arvin_storage_meta WHERE key = ?',
          const [G1Rev10HierarchyV9Migration.markerKey],
        );
      }
      final taskTemplateTables = await executor.runSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'task_templates'",
        const [],
      );
      if (hierarchyMarker.isEmpty && taskTemplateTables.isNotEmpty) {
        throw StateError(
          'Schema version $sourceVersion belongs to the historical v9-A Task Template '
          'lineage, not canonical v9-B/v10. No verified migration edge exists.',
        );
      }
    }

    await G1MainV7ToV8Migration().migrate(
      executor,
      failureInjector: failureInjector,
    );
    await G1Rev10HierarchyV9Migration(failureInjector: failureInjector)
        .migrate(executor);
    await const G1PersonDirectoryExclusionV1Migration().migrate(executor);
    await const G1OccurrenceMirrorV1Migration().migrate(executor);
    await const G1DateTimeV10Migration().migrate(executor);
    await G1DomainDataV11Migration.createSchema(executor);
  }

  static Future<void> _installNow(
    QueryExecutor executor, {
    G1HierarchyFailureInjector? failureInjector,
  }) async {
    final schema = G1DriftSchema(failureInjector: failureInjector);
    await executor.ensureOpen(schema);

    // QueryExecutor.ensureOpen skips beforeOpen for an executor that another
    // Store or fixture already opened. In that case run the same guarded
    // migration pipeline explicitly and publish user_version only on success.
    if (!schema._migrationsCompleted) {
      final rows = await executor.runSelect('PRAGMA user_version', const []);
      final sourceVersion =
          (rows.single.values.first as num?)?.toInt() ?? 0;
      await _runMigrations(
        executor,
        sourceVersion: sourceVersion == 0 ? null : sourceVersion,
        failureInjector: failureInjector,
      );
      await executor.runCustom('PRAGMA user_version = $version');
    }

    await executor.runCustom('PRAGMA foreign_keys = ON');
    await executor.runCustom('PRAGMA busy_timeout = 5000');
    await executor.runCustom('PRAGMA synchronous = NORMAL');
  }

  /// Copies historical task-person identities into the canonical directory.
  /// Existing directory rows win for creation time; names are refreshed from
  /// the current task relation. Re-running this migration is safe.
  static Future<void> migrateTaskPeople(QueryExecutor executor) async {
    final rows = await executor.runSelect(
      'SELECT person_id, person_json FROM task_people ORDER BY task_id, ordinal',
      const [],
    );
    // Explicit directory removals are distinct from historical Task/Follow-up references.
    // The exclusion table is created by an additive marker-versioned migration.
    final exclusionTable = await executor.runSelect(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'person_directory_exclusions'",
      const [],
    );
    final excludedIds = exclusionTable.isEmpty
        ? <String>{}
        : (await executor.runSelect(
            'SELECT person_id FROM person_directory_exclusions',
            const [],
          )).map((row) => row['person_id'] as String).toSet();
    final now = DateTime.now().toIso8601String();
    for (final row in rows) {
      final id = row['person_id'];
      final raw = row['person_json'];
      if (id is! String || id.trim().isEmpty || raw is! String) continue;
      if (excludedIds.contains(id.trim())) continue;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is! Map) continue;
        final name = (decoded['displayName'] ?? decoded['name']);
        if (name is! String || name.trim().isEmpty) continue;
        await executor.runInsert(
          '''INSERT INTO people (id, name, created_at, updated_at) VALUES (?, ?, ?, ?)
             ON CONFLICT(id) DO UPDATE SET name = excluded.name, updated_at = excluded.updated_at''',
          <Object?>[id.trim(), name.trim(), now, now],
        );
      } on FormatException {
        continue;
      }
    }
  }

  static Future<bool> isLegacyMigrationComplete(QueryExecutor executor) async {
    final rows = await executor.runSelect(
      "SELECT value FROM arvin_storage_meta WHERE key = 'legacy_tasks_migrated'",
      const [],
    );
    return rows.isNotEmpty && rows.single['value'] == '1';
  }

  static Future<void> markLegacyMigrationComplete(QueryExecutor executor) async {
    await executor.runCustom(
      "INSERT INTO arvin_storage_meta (key, value) VALUES ('legacy_tasks_migrated', '1') "
      "ON CONFLICT(key) DO UPDATE SET value = '1'",
    );
  }
}


/// Explicit, transactional base-schema migration from the protected Main v7
/// database to the canonical REV10 v8 foundation. The v9 hierarchy migration
/// runs only after this stage has committed and validated its marker.
class G1MainV7ToV8Migration {
  const G1MainV7ToV8Migration();

  static const int sourceSchemaVersion = 7;
  static const int targetSchemaVersion = 8;
  static const String markerKey = 'g1_main_v7_to_v8_base_schema';

  Future<String?> _readMarker(QueryExecutor executor, String key) async {
    final metaTable = await executor.runSelect(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'arvin_storage_meta'",
      const [],
    );
    if (metaTable.isEmpty) return null;
    final rows = await executor.runSelect(
      'SELECT value FROM arvin_storage_meta WHERE key = ?',
      <Object?>[key],
    );
    return rows.isEmpty ? null : rows.single['value']?.toString();
  }

  Future<void> _writeMarker(QueryExecutor executor) async {
    await executor.runInsert(
      '''INSERT INTO arvin_storage_meta (key, value) VALUES (?, ?)
         ON CONFLICT(key) DO UPDATE SET value = excluded.value''',
      <Object?>[markerKey, '$targetSchemaVersion'],
    );
  }

  Future<void> _validateV8(QueryExecutor executor) async {
    const requiredColumns = <String, List<String>>{
      'tasks': <String>['id', 'storage_ordinal', 'legacy_payload_json', 'completed_at'],
      'follow_ups': <String>['id', 'task_id', 'title', 'waiting_for_response', 'extension_json'],
      'projects': <String>['id', 'color_value', 'is_archived', 'legacy_payload_json'],
      'project_items': <String>['project_id', 'task_id', 'ordinal'],
      'taxonomy_categories': <String>['name'],
      'tags': <String>['id', 'name'],
      'task_tags': <String>['task_id', 'tag_id', 'ordinal'],
      'checklist_items': <String>['task_id', 'ordinal', 'value'],
      'task_people': <String>['task_id', 'person_id', 'person_json', 'ordinal'],
      'people': <String>['id', 'name', 'created_at', 'updated_at'],
      'follow_up_people': <String>['follow_up_id', 'person_id', 'ordinal'],
      'arvin_storage_meta': <String>['key', 'value'],
    };

    final missing = <String>[];
    for (final entry in requiredColumns.entries) {
      final rows = await executor.runSelect(
        "PRAGMA table_info('${entry.key}')",
        const [],
      );
      final present = rows.map((row) => row['name'] as String).toSet();
      for (final column in entry.value) {
        if (!present.contains(column)) {
          missing.add('${entry.key}.$column');
        }
      }
    }
    if (missing.isNotEmpty) {
      throw StateError(
        'G1 v8 base schema validation failed; missing: ${missing.join(', ')}',
      );
    }
  }

  Future<void> migrate(
    QueryExecutor executor, {
    G1HierarchyFailureInjector? failureInjector,
  }) async {
    await executor.runCustom('PRAGMA foreign_keys = ON');
    final foreignKeys = await executor.runSelect('PRAGMA foreign_keys', const []);
    if (foreignKeys.isEmpty ||
        (foreignKeys.single.values.first as num).toInt() != 1) {
      throw StateError('G1 v7→v8 requires SQLite foreign_keys=ON.');
    }

    final existingMarker = await _readMarker(executor, markerKey);
    if (existingMarker != null) {
      if (existingMarker != '$targetSchemaVersion') {
        throw StateError('Unexpected G1 v7→v8 marker: $existingMarker');
      }
      await _validateV8(executor);
      return;
    }

    // Databases created by the previous canonical installer already committed
    // v9, which necessarily ran after the same base-schema work. Validate that
    // schema and backfill the new audit marker without replaying data updates.
    final hierarchyMarker = await _readMarker(
      executor,
      G1Rev10HierarchyV9Migration.markerKey,
    );
    if (hierarchyMarker != null) {
      if (hierarchyMarker != '${G1Rev10HierarchyV9Migration.targetSchemaVersion}') {
        throw StateError('Unexpected existing hierarchy marker: $hierarchyMarker');
      }
      await _validateV8(executor);
      await executor.runCustom('BEGIN');
      try {
        await _writeMarker(executor);
        await executor.runCustom('COMMIT');
      } catch (_) {
        try {
          await executor.runCustom('ROLLBACK');
        } catch (_) {}
        rethrow;
      }
      return;
    }

    await executor.runCustom('BEGIN');
    try {
      for (final statement in G1DriftSchema._statements) {
        await executor.runCustom(statement);
      }

      final taskColumns = await executor.runSelect(
        "PRAGMA table_info('tasks')",
        const [],
      );
      if (!taskColumns.any((row) => row['name'] == 'storage_ordinal')) {
        await executor.runCustom(
          'ALTER TABLE tasks ADD COLUMN storage_ordinal INTEGER NOT NULL DEFAULT 0',
        );
      }
      if (!taskColumns.any((row) => row['name'] == 'legacy_payload_json')) {
        await executor.runCustom(
          'ALTER TABLE tasks ADD COLUMN legacy_payload_json TEXT NULL',
        );
      }
      if (!taskColumns.any((row) => row['name'] == 'completed_at')) {
        await executor.runCustom(
          'ALTER TABLE tasks ADD COLUMN completed_at TEXT NULL',
        );
      }

      final followUpColumns = await executor.runSelect(
        "PRAGMA table_info('follow_ups')",
        const [],
      );
      if (!followUpColumns.any((row) => row['name'] == 'title')) {
        await executor.runCustom(
          'ALTER TABLE follow_ups ADD COLUMN title TEXT NULL',
        );
      }
      if (!followUpColumns.any((row) => row['name'] == 'waiting_for_response')) {
        await executor.runCustom(
          'ALTER TABLE follow_ups ADD COLUMN waiting_for_response INTEGER NOT NULL DEFAULT 0',
        );
      }
      if (!followUpColumns.any((row) => row['name'] == 'extension_json')) {
        await executor.runCustom(
          'ALTER TABLE follow_ups ADD COLUMN extension_json TEXT NULL',
        );
      }

      final projectColumns = await executor.runSelect(
        "PRAGMA table_info('projects')",
        const [],
      );
      if (!projectColumns.any((row) => row['name'] == 'color_value')) {
        await executor.runCustom(
          'ALTER TABLE projects ADD COLUMN color_value INTEGER NOT NULL DEFAULT 4283059371',
        );
      }
      if (!projectColumns.any((row) => row['name'] == 'is_archived')) {
        await executor.runCustom(
          'ALTER TABLE projects ADD COLUMN is_archived INTEGER NOT NULL DEFAULT 0',
        );
      }
      if (!projectColumns.any((row) => row['name'] == 'legacy_payload_json')) {
        await executor.runCustom(
          'ALTER TABLE projects ADD COLUMN legacy_payload_json TEXT NULL',
        );
      }

      await G1DriftSchema.migrateTaskPeople(executor);
      await _validateV8(executor);
      if (failureInjector != null) {
        await failureInjector('after_v7_to_v8_schema');
      }
      await _writeMarker(executor);
      await executor.runCustom('COMMIT');
    } catch (_) {
      try {
        await executor.runCustom('ROLLBACK');
      } catch (_) {}
      rethrow;
    }
  }
}


/// Additive v10 migration: stores a due calendar date separately from its
/// optional clock time, while preserving existing task deadlines.
class G1DateTimeV10Migration {
  const G1DateTimeV10Migration();

  static const int targetSchemaVersion = 10;
  static const String markerKey = 'g1_datetime_v10';

  Future<void> migrate(QueryExecutor executor) async {
    final markerRows = await executor.runSelect(
      'SELECT value FROM arvin_storage_meta WHERE key = ?',
      const [markerKey],
    );
    final columns = await executor.runSelect(
      "PRAGMA table_info('tasks')",
      const [],
    );
    bool hasColumn(String name) =>
        columns.any((row) => row['name'] == name);
    final hasDueDateColumn = hasColumn('due_date');
    final hasDueTimeColumn = hasColumn('due_time');
    final hasLegacyPayloadColumn = hasColumn('legacy_payload_json');
    if (markerRows.isNotEmpty) {
      if (markerRows.single['value'] != '$targetSchemaVersion' ||
          !hasDueDateColumn ||
          !hasDueTimeColumn ||
          !hasLegacyPayloadColumn) {
        throw StateError('Date/time migration marker and schema disagree');
      }
      return;
    }

    await executor.runCustom('BEGIN');
    try {
      // Historical v8 files did not always contain the v10 date columns or
      // the legacy payload envelope. Add each column independently so the
      // migration is safe for every supported v8/v9 lineage.
      if (!hasDueDateColumn) {
        await executor.runCustom('ALTER TABLE tasks ADD COLUMN due_date TEXT NULL');
      }
      if (!hasDueTimeColumn) {
        await executor.runCustom('ALTER TABLE tasks ADD COLUMN due_time TEXT NULL');
      }
      if (!hasLegacyPayloadColumn) {
        await executor.runCustom(
          'ALTER TABLE tasks ADD COLUMN legacy_payload_json TEXT NULL',
        );
      }
      final rows = await executor.runSelect(
        'SELECT id, due_date, legacy_payload_json FROM tasks',
        const [],
      );
      for (final row in rows) {
        final id = row['id'];
        if (id is! String) continue;

        var payload = <String, dynamic>{};
        final rawPayload = row['legacy_payload_json'];
        if (rawPayload is String && rawPayload.trim().isNotEmpty) {
          final decoded = jsonDecode(rawPayload);
          if (decoded is! Map) {
            throw const FormatException('Task payload must be a JSON object');
          }
          payload = Map<String, dynamic>.from(decoded);
        } else if (rawPayload != null) {
          throw const FormatException('Task payload must be text');
        }

        // Prefer the canonical SQL date when present, but recover a legacy
        // JSON dueDate when upgrading an older schema that had no due_date
        // column at all.
        final rawDueDate = row['due_date'] ?? payload['dueDate'];
        final hasSeparateTime = payload.containsKey('dueTime');
        final rawTime = payload['dueTime'];
        final legacyAllDay = payload['allDay'] as bool? ?? false;
        final due = TaskDateTimeCodec.decode(
          rawDueDate,
          rawTime,
          hasSeparateTime: hasSeparateTime,
          legacyAllDay: legacyAllDay,
        );
        final allDay =
            due != null && (hasSeparateTime ? rawTime == null : legacyAllDay);
        final dateOnly = due == null
            ? null
            : TaskDateTimeCodec.dateOnly(due, preserveDate: allDay);
        final time = due == null || allDay
            ? null
            : TaskDateTimeCodec.clockTime(due);
        // Do not manufacture optional date fields for legacy Tasks that
        // never had a due date. Their original JSON envelope is an audit and
        // forward-compatibility boundary; absence is distinct from explicit null.
        if (payload.containsKey('dueDate') || rawDueDate != null) {
          payload['dueDate'] = dateOnly;
          payload['dueTime'] = time;
          payload['allDay'] = allDay;
        }

        final rawReminders = payload['taskReminders'];
        if (rawReminders is List) {
          payload['taskReminders'] = rawReminders.map((rawReminder) {
            if (rawReminder is! Map) {
              throw const FormatException('Task reminder payload must be an object');
            }
            final reminder = Map<String, dynamic>.from(rawReminder);
            final reminderHasTime = reminder.containsKey('time');
            final rawReminderTime = reminder['time'];
            final legacyReminderAllDay =
                reminder['isAllDay'] as bool? ?? false;
            final reminderDate = TaskDateTimeCodec.decode(
              reminder['date'],
              rawReminderTime,
              hasSeparateTime: reminderHasTime,
              legacyAllDay: legacyReminderAllDay,
            );
            if (reminderDate == null) {
              throw const FormatException('Task reminder date is required');
            }
            final reminderIsAllDay = reminderHasTime
                ? rawReminderTime == null
                : legacyReminderAllDay;
            reminder['date'] = TaskDateTimeCodec.dateOnly(
              reminderDate,
              preserveDate: reminderIsAllDay,
            );
            reminder['time'] = reminderIsAllDay
                ? null
                : TaskDateTimeCodec.clockTime(reminderDate);
            reminder['isAllDay'] = reminderIsAllDay;
            return reminder;
          }).toList();
        }

        final migratedPayload = rawPayload == null && payload.isEmpty
            ? null
            : jsonEncode(payload);
        await executor.runCustom(
          'UPDATE tasks SET due_date = ?, due_time = ?, '
          'legacy_payload_json = ? WHERE id = ?',
          <Object?>[dateOnly, time, migratedPayload, id],
        );
      }

      await executor.runInsert(
        '''INSERT INTO arvin_storage_meta (key, value) VALUES (?, ?)
           ON CONFLICT(key) DO UPDATE SET value = excluded.value''',
        <Object?>[markerKey, '$targetSchemaVersion'],
      );
      await executor.runCustom('COMMIT');
    } catch (_) {
      try {
        await executor.runCustom('ROLLBACK');
      } catch (_) {}
      rethrow;
    }
  }
}
