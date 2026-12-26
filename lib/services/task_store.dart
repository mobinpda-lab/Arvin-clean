import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:drift_flutter/drift_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/person_reference.dart';
import '../models/task.dart';
import '../models/task_date_time_codec.dart';
import 'g1_drift_schema.dart';
import 'g1_occurrence_mirror_v1_migration.dart';
import 'sql_task_migration_writer.dart';
import 'task_storage_lock.dart';
import 'project_task_membership_sql_writer.dart';
import 'arvin_async_trace.dart';
import 'calendar_sync_plan_service.dart';
import 'prayer_completion_projection.dart';
import 'g1_domain_data_v11_migration.dart';

typedef TaskMutation<T> = T Function(List<Task> tasks);

/// A stable Category identity from the canonical REV10 categories table.
class TaskCategoryOption {
  const TaskCategoryOption({
    required this.id,
    required this.name,
    required this.isArchived,
    this.legacyName,
  });

  final String id;
  final String name;
  final bool isArchived;
  final String? legacyName;
}

class TaskStore {
  static const key = 'arvin.tasks';
  static DatabaseConnection? _sharedDatabase;
  static QueryExecutor? _testDatabase;
  static final Expando<Future<void>> _readyByExecutor =
      Expando<Future<void>>('task-store-ready');

  /// Clears only the in-memory SQL executor cache used by Flutter tests.
  /// Production databases are never touched.
  static Future<void> resetTestDatabase() async {
    if (Platform.environment['FLUTTER_TEST'] != 'true') return;
    final executor = _testDatabase;
    if (executor == null) return;

    // Queue closure behind all already accepted storage operations. New
    // TaskStore operations resolve the replacement executor only after this
    // close entry has completed.
    await TaskStorageLock.synchronized<void>(() async {
      if (!identical(_testDatabase, executor)) return;
      // Keep ownership if close fails; only publish a fresh executor after
      // the old one has actually completed shutdown.
      await executor.close();
      _testDatabase = null;
      _readyByExecutor[executor] = null;
    });
  }

  final QueryExecutor? _injectedExecutor;

  TaskStore({QueryExecutor? executor}) : _injectedExecutor = executor;

  /// Shared in-memory executor for all canonical stores in Flutter tests.
  /// Production continues to use the persistent Drift database.
  static QueryExecutor get sharedTestExecutor {
    if (Platform.environment['FLUTTER_TEST'] != 'true') {
      throw StateError('The shared test executor is available only in Flutter tests.');
    }
    return _testDatabase ??= NativeDatabase.memory();
  }

  Future<List<Task>> load() => TaskStorageLock.synchronized<List<Task>>(
        () => arvinTraceOperation<List<Task>>(
          'task.store.load_and_lock',
          _loadUnlocked,
        ),
        operationName: 'task_store.load',
      );

  Future<List<String>> loadCategories() async {
    final categories = await loadCategoryOptions();
    return List<String>.unmodifiable(
      categories.where((category) => !category.isArchived).map((category) => category.name),
    );
  }

  Future<List<TaskCategoryOption>> loadCategoryOptions({
    bool includeArchived = false,
  }) async {
    return TaskStorageLock.synchronized<List<TaskCategoryOption>>(() async {
      final executor = _database;
      await _ensureReady();
      final rows = await executor.runSelect(
        includeArchived
            ? 'SELECT id, name, legacy_name, is_archived FROM categories ORDER BY name COLLATE NOCASE, id'
            : 'SELECT id, name, legacy_name, is_archived FROM categories WHERE is_archived = 0 ORDER BY name COLLATE NOCASE, id',
        const [],
      );
      return List<TaskCategoryOption>.unmodifiable(rows.map((row) =>
          TaskCategoryOption(
            id: row['id'] as String,
            name: row['name'] as String,
            isArchived: (row['is_archived'] as num?)?.toInt() == 1,
            legacyName: row['legacy_name'] as String?,
          )));
    });
  }

  Future<List<PersonReference>> loadPeopleDirectory() async {
    return TaskStorageLock.synchronized<List<PersonReference>>(() async {
      final executor = _database;
      await _ensureReady();
      final rows = await executor.runSelect('SELECT id, name FROM people ORDER BY name, id', const []);
      return rows.map((row) => PersonReference(
        id: row['id'] as String,
        displayName: row['name'] as String,
      )).toList(growable: false);
    });
  }

  /// Returns explicit Person Directory exclusions with their original timestamps.
  /// These tombstones prevent legacy Task hydration from resurrecting removed people.
  Future<List<Map<String, String>>> loadPeopleDirectoryExclusions() async {
    return TaskStorageLock.synchronized<List<Map<String, String>>>(() async {
      final executor = _database;
      await _ensureReady();
      final rows = await executor.runSelect(
        'SELECT person_id, excluded_at FROM person_directory_exclusions ORDER BY person_id',
        const [],
      );
      return List<Map<String, String>>.unmodifiable(rows.map((row) => <String, String>{
        'personId': row['person_id'] as String,
        'excludedAt': row['excluded_at'] as String,
      }));
    });
  }

  /// Replaces the canonical directory atomically. Task relations remain in
  /// task_people; the directory is independent and can contain orphan people.
  Future<void> savePeopleDirectory(Iterable<PersonReference> people) async {
    final normalized = <String, PersonReference>{};
    for (final person in people) {
      if (normalized.containsKey(person.id)) {
        throw ArgumentError.value(person.id, 'people', 'Duplicate person id');
      }
      normalized[person.id] = person;
    }
    await TaskStorageLock.synchronized<void>(() async {
      final executor = _database;
      await _ensureReady();
      final oldRows = await executor.runSelect('SELECT id, created_at, updated_at FROM people', const []);
      final oldById = <String, Map<String, Object?>>{
        for (final row in oldRows) row['id'] as String: row,
      };
      final incomingIds = normalized.keys.toSet();
      final removedIds = oldById.keys.toSet().difference(incomingIds);
      await executor.runCustom('BEGIN');
      try {
        final now = DateTime.now().toIso8601String();
        for (final personId in removedIds) {
          await executor.runInsert(
            'INSERT OR IGNORE INTO person_directory_exclusions (person_id, excluded_at) VALUES (?, ?)',
            <Object?>[personId, now],
          );
        }
        for (final personId in incomingIds) {
          await executor.runDelete(
            'DELETE FROM person_directory_exclusions WHERE person_id = ?',
            <Object?>[personId],
          );
        }
        await executor.runCustom('DELETE FROM people');
        for (final person in normalized.values) {
          final old = oldById[person.id];
          await executor.runInsert(
            'INSERT INTO people (id, name, created_at, updated_at) VALUES (?, ?, ?, ?)',
            <Object?>[person.id, person.displayName, old?['created_at'] ?? now, now],
          );
          // The Task relation is the historical identity snapshot. Keep its
          // label synchronized with the canonical Person directory so the
          // idempotent legacy hydrator cannot restore a stale display name.
          await executor.runUpdate(
            'UPDATE task_people SET person_json = ? WHERE person_id = ?',
            <Object?>[jsonEncode(person.toJson()), person.id],
          );
        }
        await executor.runCustom('COMMIT');
      } catch (_) {
        try { await executor.runCustom('ROLLBACK'); } catch (_) {}
        rethrow;
      }
    });
  }

  /// Replaces only the exclusion snapshot. Call after restoring the active
  /// directory so its active IDs and the exclusion IDs remain mutually exclusive.
  Future<void> restorePeopleDirectoryExclusions(
    Iterable<Map<String, String>> exclusions,
  ) async {
    final normalized = <String, String>{};
    for (final entry in exclusions) {
      final id = entry['personId']?.trim() ?? '';
      final timestamp = entry['excludedAt']?.trim() ?? '';
      if (id.isEmpty || timestamp.isEmpty || DateTime.tryParse(timestamp) == null) {
        throw const FormatException('Person Directory exclusion entry is invalid');
      }
      if (normalized.containsKey(id)) {
        throw FormatException('Duplicate Person Directory exclusion ID: $id');
      }
      normalized[id] = timestamp;
    }
    await TaskStorageLock.synchronized<void>(() async {
      final executor = _database;
      await _ensureReady();
      final activeRows = await executor.runSelect('SELECT id FROM people', const []);
      final activeIds = activeRows.map((row) => row['id'] as String).toSet();
      if (normalized.keys.any(activeIds.contains)) {
        throw const FormatException(
          'A Person Directory ID cannot be both active and excluded',
        );
      }
      await executor.runCustom('BEGIN');
      try {
        await executor.runCustom('DELETE FROM person_directory_exclusions');
        for (final entry in normalized.entries) {
          await executor.runInsert(
            'INSERT INTO person_directory_exclusions (person_id, excluded_at) VALUES (?, ?)',
            <Object?>[entry.key, entry.value],
          );
        }
        await executor.runCustom('COMMIT');
      } catch (_) {
        try { await executor.runCustom('ROLLBACK'); } catch (_) {}
        rethrow;
      }
    });
  }

  Future<void> mergePeopleDirectory(Iterable<PersonReference> incoming) async {
    final merged = <String, PersonReference>{
      for (final person in await loadPeopleDirectory()) person.id: person,
    };
    for (final person in incoming) {
      merged[person.id] = person;
    }
    await savePeopleDirectory(merged.values);
  }


  Future<List<ExternalCalendarEventLink>> loadExternalCalendarLinks() =>
      TaskStorageLock.synchronized<List<ExternalCalendarEventLink>>(() async {
        final executor = _database;
        await _ensureReady();
        final rows = await executor.runSelect(
          '''SELECT reminder_id, calendar_id, event_id, last_synced_fingerprint
             FROM external_calendar_links ORDER BY reminder_id''',
          const [],
        );
        return List<ExternalCalendarEventLink>.unmodifiable(
          rows.map(
            (row) => ExternalCalendarEventLink(
              reminderId: row['reminder_id'] as String,
              calendarId: row['calendar_id'] as String,
              eventId: row['event_id'] as String,
              lastSyncedFingerprint: row['last_synced_fingerprint'] as String,
            ),
          ),
        );
      }, operationName: 'external_calendar_links.load');

  Future<void> saveExternalCalendarLinks(
    Iterable<ExternalCalendarEventLink> links,
  ) =>
      TaskStorageLock.synchronized<void>(() async {
        final values = links.toList(growable: false)
          ..sort((a, b) => a.reminderId.compareTo(b.reminderId));
        final ids = values.map((link) => link.reminderId).toSet();
        if (ids.length != values.length) {
          throw ArgumentError('External Calendar Link identities must be unique.');
        }
        final executor = _database;
        await _ensureReady();
        await executor.runCustom('BEGIN');
        try {
          await executor.runCustom('DELETE FROM external_calendar_links');
          for (final link in values) {
            await executor.runInsert(
              '''INSERT INTO external_calendar_links
                 (reminder_id, calendar_id, event_id, last_synced_fingerprint)
                 VALUES (?, ?, ?, ?)''',
              <Object?>[
                link.reminderId,
                link.calendarId,
                link.eventId,
                link.lastSyncedFingerprint,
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
      }, operationName: 'external_calendar_links.save');

  Future<List<PrayerCompletionRecord>> loadPrayerCompletionRecords() =>
      TaskStorageLock.synchronized<List<PrayerCompletionRecord>>(() async {
        final executor = _database;
        await _ensureReady();
        final rows = await executor.runSelect(
          '''SELECT day, prayer_id, status, updated_at
             FROM prayer_completions ORDER BY day, prayer_id''',
          const [],
        );
        return List<PrayerCompletionRecord>.unmodifiable(
          rows.map((row) {
            final day = DateTime.parse(row['day'] as String);
            final statusName = row['status'] as String;
            final status = PrayerCompletionStatus.values.firstWhere(
              (value) => value.name == statusName,
              orElse: () => throw FormatException(
                'Unknown prayer completion status: $statusName',
              ),
            );
            return PrayerCompletionRecord(
              day: DateTime(day.year, day.month, day.day),
              prayerId: row['prayer_id'] as String,
              status: status,
              updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
            );
          }),
        );
      }, operationName: 'prayer_completions.load');

  Future<void> upsertPrayerCompletionRecord(
    PrayerCompletionRecord record,
  ) =>
      TaskStorageLock.synchronized<void>(() async {
        if (record.prayerId.trim().isEmpty) {
          throw ArgumentError('Prayer identity must not be empty.');
        }
        final executor = _database;
        await _ensureReady();
        await executor.runInsert(
          '''INSERT INTO prayer_completions (day, prayer_id, status, updated_at)
             VALUES (?, ?, ?, ?)
             ON CONFLICT(day, prayer_id) DO UPDATE SET
               status = excluded.status,
               updated_at = excluded.updated_at
             WHERE excluded.updated_at >= prayer_completions.updated_at''',
          <Object?>[
            TaskDateTimeCodec.dateOnly(record.localDay, preserveDate: true),
            record.prayerId.trim(),
            record.status.name,
            record.updatedAt.toUtc().toIso8601String(),
          ],
        );
      }, operationName: 'prayer_completions.upsert');

  Future<void> replacePrayerCompletionRecords(
    Iterable<PrayerCompletionRecord> records,
  ) =>
      TaskStorageLock.synchronized<void>(() async {
        final values = const PrayerCompletionProjection().latestRecords(records);
        final executor = _database;
        await _ensureReady();
        await executor.runCustom('BEGIN');
        try {
          await executor.runCustom('DELETE FROM prayer_completions');
          for (final record in values) {
            await executor.runInsert(
              '''INSERT INTO prayer_completions (day, prayer_id, status, updated_at)
                 VALUES (?, ?, ?, ?)''',
              <Object?>[
                TaskDateTimeCodec.dateOnly(record.localDay, preserveDate: true),
                record.prayerId,
                record.status.name,
                record.updatedAt.toUtc().toIso8601String(),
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
      }, operationName: 'prayer_completions.replace');

  Future<List<String>> loadTags() async {
    return TaskStorageLock.synchronized<List<String>>(() async {
      final executor = _database;
      await _ensureReady();
      final rows = await executor.runSelect(
        'SELECT name FROM tags ORDER BY name',
        const [],
      );
      return rows.map((row) => row['name'] as String).toList(growable: false);
    });
  }

  /// Merges stable Category identities from a portable backup. Existing
  /// local Categories are retained; matching IDs are updated in place.
  Future<void> mergeCategoryRecords(Iterable<TaskCategoryOption> incoming) async {
    final values = List<TaskCategoryOption>.of(incoming);
    final ids = values.map((category) => category.id).toSet();
    final names = values.map((category) => category.name.trim().toLowerCase()).toSet();
    final legacyNames = values
        .map((category) => (category.legacyName ?? category.name).trim().toLowerCase())
        .toSet();
    if (ids.length != values.length ||
        names.length != values.length ||
        legacyNames.length != values.length ||
        values.any((category) =>
            category.id.trim().isEmpty ||
            category.name.trim().isEmpty ||
            (category.legacyName?.trim().isEmpty ?? false))) {
      throw ArgumentError('Backup Category identities must be non-empty and unique.');
    }
    await TaskStorageLock.synchronized<void>(() async {
      final executor = _database;
      await _ensureReady();
      await executor.runCustom('BEGIN');
      try {
        for (final category in values) {
          final nameOwner = await executor.runSelect(
            'SELECT id FROM categories WHERE name = ? COLLATE NOCASE AND id <> ?',
            <Object?>[category.name.trim(), category.id],
          );
          if (nameOwner.isNotEmpty) {
            throw StateError('Category name conflicts with a different stable identity: ${category.name}');
          }
          final now = DateTime.now().toUtc().toIso8601String();
          await executor.runInsert(
            '''INSERT INTO categories
               (id, name, legacy_name, is_archived, created_at, updated_at)
               VALUES (?, ?, ?, ?, ?, ?)
               ON CONFLICT(id) DO UPDATE SET
                 name = excluded.name,
                 legacy_name = excluded.legacy_name,
                 is_archived = excluded.is_archived,
                 updated_at = excluded.updated_at''',
            <Object?>[
              category.id,
              category.name.trim(),
              (category.legacyName?.trim().isNotEmpty == true
                  ? category.legacyName!.trim()
                  : category.name.trim()),
              category.isArchived ? 1 : 0,
              now,
              now,
            ],
          );
        }
        await executor.runCustom('COMMIT');
      } catch (_) {
        try { await executor.runCustom('ROLLBACK'); } catch (_) {}
        rethrow;
      }
    });
  }

  /// Restores the Category state after a failed multi-stage backup restore.
  ///
  /// Only IDs explicitly present in the failed restore payload are eligible
  /// for removal. This avoids sweeping unrelated Category rows. Callers must
  /// first restore Task and Project↔Category relations so SQLite foreign keys
  /// can reject any deletion that would affect data outside this operation.
  Future<void> restoreCategoryRecords(
    Iterable<TaskCategoryOption> previous, {
    Iterable<String> importedIds = const <String>[],
    Iterable<String> importedNames = const <String>[],
  }) async {
    final values = List<TaskCategoryOption>.of(previous);
    final retainedIds = values.map((category) => category.id).toSet();
    final names = importedNames.map((value) => value.trim()).where((value) => value.isNotEmpty).toSet();
    final ownedIds = <String>{
      ...importedIds.map((value) => value.trim()).where((value) => value.isNotEmpty),
      ...names.map(_categoryId),
    }..removeAll(retainedIds);
    if (retainedIds.length != values.length ||
        values.any((category) => category.id.trim().isEmpty || category.name.trim().isEmpty)) {
      throw ArgumentError('Previous Category snapshot contains invalid identities.');
    }

    await TaskStorageLock.synchronized<void>(() async {
      final executor = _database;
      await _ensureReady();
      await executor.runCustom('BEGIN');
      try {
        // Remove only Category rows owned by this restore payload. A foreign
        // key violation aborts the transaction instead of cascading into
        // unrelated Task or Project data.
        for (final id in ownedIds) {
          await executor.runDelete(
            'DELETE FROM categories WHERE id = ?',
            <Object?>[id],
          );
        }
        // Restore prior identity fields without changing timestamps on
        // pre-existing rows; the failed import must not rewrite their history.
        for (final category in values) {
          await executor.runUpdate(
            '''UPDATE categories
               SET name = ?, legacy_name = ?, is_archived = ?
               WHERE id = ?''',
            <Object?>[
              category.name.trim(),
              (category.legacyName?.trim().isNotEmpty == true
                  ? category.legacyName!.trim()
                  : category.name.trim()),
              category.isArchived ? 1 : 0,
              category.id,
            ],
          );
        }
        await executor.runCustom('COMMIT');
      } catch (_) {
        try { await executor.runCustom('ROLLBACK'); } catch (_) {}
        rethrow;
      }
    });
  }

  Future<String> createCategory(String value) async {
    final name = value.trim();
    if (name.isEmpty) throw ArgumentError.value(value, 'value');
    return TaskStorageLock.synchronized<String>(() async {
      final executor = _database;
      await _ensureReady();
      final existing = await executor.runSelect(
        'SELECT id, name FROM categories WHERE name = ? COLLATE NOCASE OR legacy_name = ?',
        <Object?>[name, name],
      );
      if (existing.length > 1) {
        throw StateError('Ambiguous canonical Category identity: $name');
      }
      if (existing.isEmpty) {
        final now = DateTime.now().toUtc().toIso8601String();
        await executor.runInsert(
          '''INSERT INTO categories
             (id, name, legacy_name, is_archived, created_at, updated_at)
             VALUES (?, ?, ?, 0, ?, ?)''',
          <Object?>[_categoryId(name), name, name, now, now],
        );
      } else {
        final id = existing.single['id'] as String;
        await executor.runUpdate(
          'UPDATE categories SET name = ?, is_archived = 0, updated_at = ? WHERE id = ?',
          <Object?>[name, DateTime.now().toUtc().toIso8601String(), id],
        );
        await executor.runUpdate(
          'UPDATE tasks SET category = ? WHERE category_id = ?',
          <Object?>[name, id],
        );
      }
      return name;
    });
  }

  Future<String> createTag(String value) async {
    final name = value.trim();
    if (name.isEmpty) throw ArgumentError.value(value, 'value');
    return TaskStorageLock.synchronized<String>(() async {
      final executor = _database;
      await _ensureReady();
      await executor.runInsert(
        'INSERT OR IGNORE INTO tags (id, name) VALUES (?, ?)',
        <Object?>[_tagId(name), name],
      );
      return name;
    });
  }

  /// Adds portable taxonomy catalog entries without deleting any local
  /// entries. Both catalogs are written in one transaction so a failed restore
  /// cannot leave only half of the incoming catalog applied.
  Future<void> mergeCatalogs({
    Iterable<String> categories = const <String>[],
    Iterable<String> tags = const <String>[],
  }) async {
    final normalizedCategories = categories.map((value) => value.trim()).toList();
    final normalizedTags = tags.map((value) => value.trim()).toList();
    if (normalizedCategories.any((value) => value.isEmpty) ||
        normalizedTags.any((value) => value.isEmpty)) {
      throw ArgumentError('Catalog entries must not be empty');
    }
    if (normalizedCategories.toSet().length != normalizedCategories.length ||
        normalizedTags.toSet().length != normalizedTags.length) {
      throw ArgumentError('Catalog entries must be unique');
    }

    await TaskStorageLock.synchronized<void>(() async {
      final executor = _database;
      await _ensureReady();
      await executor.runCustom('BEGIN');
      try {
        for (final category in normalizedCategories) {
          final existing = await executor.runSelect(
            'SELECT id FROM categories WHERE name = ? COLLATE NOCASE OR legacy_name = ?',
            <Object?>[category, category],
          );
          if (existing.isEmpty) {
            final now = DateTime.now().toUtc().toIso8601String();
            await executor.runInsert(
              '''INSERT INTO categories
                 (id, name, legacy_name, is_archived, created_at, updated_at)
                 VALUES (?, ?, ?, 0, ?, ?)''',
              <Object?>[_categoryId(category), category, category, now, now],
            );
          } else {
            await executor.runUpdate(
              'UPDATE categories SET is_archived = 0, updated_at = ? WHERE id = ?',
              <Object?>[DateTime.now().toUtc().toIso8601String(), existing.single['id']],
            );
          }
        }
        for (final tag in normalizedTags) {
          await executor.runInsert(
            'INSERT OR IGNORE INTO tags (id, name) VALUES (?, ?)',
            <Object?>[_tagId(tag), tag],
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

  Future<void> renameCategoryCatalog(String from, String to) async {
    final source = from.trim();
    final target = to.trim();
    if (source.isEmpty || target.isEmpty || source == target) return;
    await TaskStorageLock.synchronized<void>(() async {
      final executor = _database;
      await _ensureReady();
      await executor.runCustom('BEGIN');
      try {
        final sourceRows = await executor.runSelect(
          'SELECT id FROM categories WHERE name = ? COLLATE NOCASE',
          <Object?>[source],
        );
        if (sourceRows.isEmpty) throw StateError('Unknown Category: $source');
        final duplicate = await executor.runSelect(
          '''SELECT id FROM categories
             WHERE (name = ? COLLATE NOCASE OR legacy_name = ?)
               AND id <> ?''',
          <Object?>[target, target, sourceRows.single['id']],
        );
        if (duplicate.isNotEmpty) {
          throw ArgumentError('A Category with this name already exists.');
        }
        await executor.runUpdate(
          'UPDATE categories SET name = ?, updated_at = ? WHERE id = ?',
          <Object?>[target, DateTime.now().toUtc().toIso8601String(), sourceRows.single['id']],
        );
        await executor.runUpdate(
          'UPDATE tasks SET category = ? WHERE category_id = ?',
          <Object?>[target, sourceRows.single['id']],
        );
        await executor.runCustom('COMMIT');
      } catch (_) {
        try { await executor.runCustom('ROLLBACK'); } catch (_) {}
        rethrow;
      }
    });
  }

  /// Archives a Category instead of deleting it, preserving Task assignments
  /// and Project↔Category edges for history and future restoration.
  Future<void> deleteCategoryCatalog(String value) async {
    final name = value.trim();
    if (name.isEmpty) return;
    await TaskStorageLock.synchronized<void>(() async {
      final executor = _database;
      await _ensureReady();
      await executor.runUpdate(
        'UPDATE categories SET is_archived = 1, updated_at = ? WHERE name = ? COLLATE NOCASE',
        <Object?>[DateTime.now().toUtc().toIso8601String(), name],
      );
    });
  }

  Future<void> renameTagCatalog(String from, String to) async {
    final source = from.trim();
    final target = to.trim();
    if (source.isEmpty || target.isEmpty || source == target) return;
    await TaskStorageLock.synchronized<void>(() async {
      final executor = _database;
      await _ensureReady();
      await executor.runInsert(
        'INSERT OR IGNORE INTO tags (id, name) VALUES (?, ?)',
        <Object?>[_tagId(target), target],
      );
      await executor.runDelete(
        'DELETE FROM tags WHERE name = ?',
        <Object?>[source],
      );
    });
  }

  Future<void> deleteTagCatalog(String value) async {
    final name = value.trim();
    if (name.isEmpty) return;
    await TaskStorageLock.synchronized<void>(() async {
      final executor = _database;
      await _ensureReady();
      await executor.runDelete(
        'DELETE FROM tags WHERE name = ?',
        <Object?>[name],
      );
    });
  }

  Future<void> save(List<Task> tasks) =>
      TaskStorageLock.synchronized<void>(() => _saveUnlocked(tasks));

  Future<T> mutate<T>(TaskMutation<T> mutation) {
    return TaskStorageLock.synchronized<T>(() async {
      final tasks = await _loadUnlocked();
      final result = mutation(tasks);
      await _saveUnlocked(tasks);
      return result;
    });
  }

  Future<void> addFollowUp(String taskId, FollowUp followUp) async {
    await mutate<void>((tasks) {
      final index = tasks.indexWhere((task) => task.id == taskId);
      if (index < 0) throw StateError('Task not found: $taskId');
      final task = tasks[index];
      // Capture Project attribution at event time in the FollowUp's existing
      // extension_json. This adds no table, event copy or parallel history.
      // Missing legacy keys remain unknown; they are never inferred from the
      // Task's current Project during a later read or reassignment.
      final eventData = Map<String, dynamic>.from(followUp.extensionData);
      eventData.putIfAbsent(FollowUp.projectIdAtEventKey, () => task.projectId);
      final attributedFollowUp = FollowUp(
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
        extensionData: eventData,
      );
      task.followUps = [...task.followUps, attributedFollowUp];
      task.updatedAt = DateTime.now();
    });
  }

  Future<List<FollowUp>> loadFollowUps(String taskId) async {
    final tasks = await load();
    for (final task in tasks) {
      if (task.id == taskId) return List<FollowUp>.of(task.followUps);
    }
    return const [];
  }

  QueryExecutor get _database {
    final injected = _injectedExecutor;
    if (injected != null) return injected;

    // Flutter tests run sequentially in this process. Use one in-memory
    // executor per test so every TaskStore instance in the test sees the same
    // SQL state, regardless of async callback Zone changes.
    if (Platform.environment['FLUTTER_TEST'] == 'true') {
      return sharedTestExecutor;
    }

    return _sharedDatabase ??= driftDatabase(name: 'arvin');
  }

  Future<void> _ensureReady() {
    final executor = _database;
    final pending = _readyByExecutor[executor];
    if (pending != null) return pending;

    // Every TaskStore instance that owns the same executor observes one
    // initialization Future. Failed initialization is evicted so a later
    // operation can retry instead of inheriting a permanently failed Future.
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

  void _logInitializationStage(String stage) {
    // Test-only diagnostics: identify a stalled migration stage without
    // exposing task contents or adding production logging.
    if (Platform.environment['FLUTTER_TEST'] == 'true') {
      debugPrint('TASK_STORE_INIT_STAGE=$stage');
    }
  }

  Future<void> _initialize(QueryExecutor executor) async {
    _logInitializationStage('START');
    await G1DriftSchema.install(executor);
    _logInitializationStage('SCHEMA_INSTALLED');
    await G1DomainDataV11Migration.migrateLegacyPreferences(executor);
    _logInitializationStage('DOMAIN_DATA_V11_MIGRATED');
    // Reconcile legacy rows on every open, including databases that already
    // carry the v9 completion marker. Older app builds could still write to
    // taxonomy_categories after that marker had been set.
    await _seedCategoryCatalog(executor);
    _logInitializationStage('CATEGORY_CATALOG_RECONCILED');
    final migrationComplete =
        await G1DriftSchema.isLegacyMigrationComplete(executor);
    _logInitializationStage('LEGACY_MARKER_READ:$migrationComplete');
    if (migrationComplete) {
      await G1DriftSchema.migrateTaskPeople(executor);
      _logInitializationStage('TASK_PEOPLE_RECONCILED');
      // G1DriftSchema.install already reconciles the Occurrence mirror for
      // every newly opened executor. Do not rebuild it a second time here.
      return;
    }

    final preferences = await SharedPreferences.getInstance();
    _logInitializationStage('PREFERENCES_LOADED');
    await const SqlTaskMigrationWriter().migrateFromPreferences(
      executor: executor,
      preferences: preferences,
    );
    _logInitializationStage('LEGACY_TASKS_IMPORTED');
    await G1DriftSchema.migrateTaskPeople(executor);
    _logInitializationStage('TASK_PEOPLE_MIGRATED');
    await _verifyLegacySourceBeforeCutover(executor, preferences);
    _logInitializationStage('LEGACY_SOURCE_VERIFIED');
    // The SharedPreferences import runs after schema installation, so reconcile
    // once more to include its newly inserted Task category values.
    await _seedCategoryCatalog(executor);
    _logInitializationStage('CATEGORY_CATALOG_RECONCILED_AFTER_IMPORT');
    await G1DriftSchema.markLegacyMigrationComplete(executor);
    _logInitializationStage('LEGACY_MARKER_COMMITTED');
    await const G1OccurrenceMirrorV1Migration().migrate(
      executor,
      forceRebuild: true,
    );
    _logInitializationStage('OCCURRENCE_MIRROR_REBUILT');
  }

  Future<void> _seedCategoryCatalog(QueryExecutor executor) async {
    final legacyRows = await executor.runSelect(
      'SELECT name FROM taxonomy_categories WHERE TRIM(name) <> ? ORDER BY name COLLATE NOCASE',
      <Object?>[''],
    );
    final taskRows = await executor.runSelect(
      'SELECT DISTINCT category FROM tasks WHERE category IS NOT NULL AND TRIM(category) <> ? ORDER BY category COLLATE NOCASE',
      <Object?>[''],
    );
    final namesByKey = <String, String>{};
    for (final row in <Map<String, Object?>>[
      ...legacyRows,
      ...taskRows.map((row) => <String, Object?>{'name': row['category']}),
    ]) {
      final name = (row['name'] as String).trim();
      if (name.isNotEmpty) namesByKey.putIfAbsent(name.toLowerCase(), () => name);
    }
    final names = namesByKey.values.toList()..sort();

    // This additive reconciliation runs on every open. It covers both
    // SharedPreferences imports that occur after v9 installation and legacy
    // app builds that wrote taxonomy_categories after the v9 marker existed.
    // The historical table is retained as migration evidence; it is no longer
    // a runtime write target.
    await executor.runCustom('BEGIN');
    try {
      for (final name in names) {
        final existing = await executor.runSelect(
          '''SELECT id FROM categories
             WHERE name = ? COLLATE NOCASE OR legacy_name = ? COLLATE NOCASE''',
          <Object?>[name, name],
        );
        if (existing.length > 1) {
          throw StateError('Ambiguous canonical Category identity for: $name');
        }

        final now = DateTime.now().toUtc().toIso8601String();
        final categoryId = existing.isEmpty
            ? _categoryId(name)
            : existing.single['id'] as String;
        if (existing.isEmpty) {
          await executor.runInsert(
            '''INSERT INTO categories
               (id, name, legacy_name, is_archived, created_at, updated_at)
               VALUES (?, ?, ?, 0, ?, ?)''',
            <Object?>[categoryId, name, name, now, now],
          );
        }

        // Preserve explicit Task→Category IDs and archived state. Only fill
        // missing direct links from an unambiguous legacy Category name.
        await executor.runUpdate(
          '''UPDATE tasks SET category_id = ?
             WHERE category_id IS NULL AND category = ? COLLATE NOCASE''',
          <Object?>[categoryId, name],
        );
      }
      await executor.runCustom('COMMIT');
    } catch (_) {
      try {
        await executor.runCustom('ROLLBACK');
      } catch (_) {}
      rethrow;
    }
  }

  Future<void> _verifyLegacySourceBeforeCutover(
    QueryExecutor executor,
    SharedPreferences preferences,
  ) async {
    final raw = preferences.getString(key);
    if (raw == null || raw.trim().isEmpty) return;

    final source = jsonDecode(raw);
    if (source is! List) {
      throw const FormatException('Canonical task storage must contain a list');
    }
    final rows = await executor.runSelect(
      'SELECT id FROM tasks ORDER BY storage_ordinal, id',
      const [],
    );
    final sqlIds = rows.map((row) => row['id'] as String).toList(growable: false);
    final sourceIds = <String>[];
    for (final item in source) {
      if (item is! Map || item['id'] is! String) {
        throw const FormatException('Legacy task entry must contain a string id');
      }
      sourceIds.add(item['id'] as String);
    }
    if (sqlIds.length != sourceIds.length ||
        !List<String>.from(sqlIds).toSet().containsAll(sourceIds) ||
        !List<String>.from(sourceIds).toSet().containsAll(sqlIds)) {
      throw StateError(
        'SQL migration identity mismatch: legacy=${sourceIds.length}, sql=${sqlIds.length}',
      );
    }
  }

  void _logLoadStage(String stage) {
    // Test-only diagnostics: locate post-initialization SQL/decode stalls
    // without logging task identifiers or user content.
    if (Platform.environment['FLUTTER_TEST'] == 'true') {
      debugPrint('TASK_STORE_LOAD_STAGE=$stage');
    }
  }

  Future<List<Task>> _loadUnlocked() async {
    _logLoadStage('START');
    final executor = _database;
    await arvinTraceFuture('task.store.ensure_ready', _ensureReady());
    _logLoadStage('ENSURE_READY_COMPLETED');
    _logLoadStage('TASK_SELECT_STARTED');
    final rows = await executor.runSelect(
      'SELECT * FROM tasks ORDER BY storage_ordinal, id',
      const [],
    );
    _logLoadStage('TASK_SELECT_COMPLETED:count=${rows.length}');
    final tasks = <Task>[];
    for (var index = 0; index < rows.length; index++) {
      _logLoadStage('TASK_DECODE_STARTED:index=$index');
      tasks.add(await _decodeTask(executor, rows[index]));
      _logLoadStage('TASK_DECODE_COMPLETED:index=$index');
    }
    _logLoadStage('COMPLETED:count=${tasks.length}');
    return tasks;
  }

  Future<Task> _decodeTask(
    QueryExecutor executor,
    Map<String, Object?> row,
  ) async {
    final envelope = _decodeEnvelope(row['legacy_payload_json']);
    envelope['id'] = row['id'];
    envelope['title'] = row['title'];
    envelope['description'] = row['description'];
    envelope['createdAt'] = row['created_at'];
    envelope['updatedAt'] = row['updated_at'];
    envelope['dueDate'] = row['due_date'];
    envelope['dueTime'] = row['due_time'];
    envelope['followUpEnabled'] =
        (row['follow_up_enabled'] as num?)?.toInt() == 1;
    envelope['followUpDate'] = row['follow_up_date'];
    envelope['category'] = row['category'];
    final centerId = row['center_id'];
    if (centerId is String) envelope['centerId'] = centerId;
    final projectId = row['project_id'];
    if (projectId is String) envelope['projectId'] = projectId;
    final categoryId = row['category_id'];
    if (categoryId is String) envelope['categoryId'] = categoryId;
    final notebookKind = row['notebook_kind'];
    if (notebookKind != null) {
      envelope['notebookKind'] = notebookKind;
    }
    envelope['reminderDate'] = row['reminder_date'];
    final priority = row['priority'];
    if (priority is String && priority != 'none') {
      envelope['priority'] = priority;
    }
    envelope['archived'] = (row['archived'] as num?)?.toInt() == 1;
    envelope['trashed'] = (row['trashed'] as num?)?.toInt() == 1;
    envelope['completed'] = (row['completed'] as num?)?.toInt() == 1;
    final completedAt = row['completed_at'];
    if (completedAt is String && completedAt.isNotEmpty) {
      envelope['completedAt'] = completedAt;
    }

    final recurrence = row['recurrence_json'];
    // Backward compatibility: older canonical rows may not have the dedicated
    // recurrence column populated, while their preserved legacy envelope still
    // contains the valid canonical recurrence definition. Prefer the dedicated
    // column when present; otherwise retain the existing envelope value.
    if (recurrence is String && recurrence.trim().isNotEmpty) {
      envelope['recurrence'] = jsonDecode(recurrence);
    } else if (envelope['recurrence'] is Map) {
      envelope['recurrence'] = Map<String, dynamic>.from(envelope['recurrence'] as Map);
    }
    // When the dedicated column is NULL, keep the legacy envelope untouched.
    // It distinguishes an omitted optional field from an explicitly stored NULL.

    final followUps = await executor.runSelect(
      'SELECT * FROM follow_ups WHERE task_id = ? ORDER BY ordinal',
      <Object?>[row['id']],
    );
    final followUpJson = <Map<String, dynamic>>[];
    for (final followUpRow in followUps) {
      final personRows = await executor.runSelect(
        'SELECT person_id FROM follow_up_people WHERE follow_up_id = ? ORDER BY ordinal',
        <Object?>[followUpRow['id']],
      );
      final value = _followUpJson(followUpRow);
      value['personIds'] = personRows.map((item) => item['person_id'] as String).toList();
      followUpJson.add(value);
    }
    envelope['followUps'] = followUpJson;

    final checklist = await executor.runSelect(
      'SELECT value FROM checklist_items WHERE task_id = ? ORDER BY ordinal',
      <Object?>[row['id']],
    );
    envelope['checklist'] =
        checklist.map((item) => item['value'] as String).toList();

    final tags = await executor.runSelect(
      '''SELECT tags.name FROM task_tags
         JOIN tags ON tags.id = task_tags.tag_id
         WHERE task_tags.task_id = ? ORDER BY task_tags.ordinal''',
      <Object?>[row['id']],
    );
    envelope['tags'] = tags.map((item) => item['name'] as String).toList();

    final people = await executor.runSelect(
      'SELECT person_json FROM task_people WHERE task_id = ? ORDER BY ordinal',
      <Object?>[row['id']],
    );
    if (people.isNotEmpty) {
      envelope['people'] =
          people.map((item) => jsonDecode(item['person_json'] as String)).toList();
    }

    return Task.fromJson(envelope);
  }

  Map<String, dynamic> _decodeEnvelope(Object? raw) {
    if (raw is! String || raw.trim().isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('SQL legacy envelope must be an object');
    }
    return Map<String, dynamic>.from(decoded);
  }

  Map<String, dynamic> _followUpJson(Map<String, Object?> row) =>
      <String, dynamic>{
        ..._decodeEnvelope(row['extension_json']),
        'id': row['id'],
        'dateTime': row['date_time'],
        'title': row['title'],
        'note': row['note'],
        'result': row['result'],
        'reminderDate': row['reminder_date'],
        'nextFollowUp': row['next_follow_up'],
        'completed': (row['completed'] as num?)?.toInt() == 1,
        'waitingForResponse': (row['waiting_for_response'] as num?)?.toInt() == 1,
      };

  Future<void> _saveUnlocked(List<Task> tasks) async {
    final executor = _database;
    await _ensureReady();

    await executor.runCustom('BEGIN');
    try {
      // ProjectTaskMembershipSqlWriter is the shared writer for the direct
      // Task.project_id and its compatibility membership row. Defer FK checks
      // while changed assignments and true Task deletions are reconciled.
      await executor.runCustom('PRAGMA defer_foreign_keys = ON');
      // Keep unknown legacy fields when an existing SQL Task is rewritten.
      // Read them before any Task-row deletion; otherwise _canonicalEnvelope
      // cannot recover the previous envelope after the DELETE.
      final legacyPayloads = <String, Map<String, dynamic>>{};
      final existingAssignments = <String, Map<String, Object?>>{};
      final categoryIdsByTaskId = <String, String?>{};
      final existingTasks = await executor.runSelect(
        'SELECT id, category, center_id, project_id, category_id, legacy_payload_json FROM tasks',
        const [],
      );
      for (final row in existingTasks) {
        final id = row['id'];
        if (id is String) {
          existingAssignments[id] = <String, Object?>{
            'category': row['category'],
            'center_id': row['center_id'],
            'project_id': row['project_id'],
            'category_id': row['category_id'],
          };
        }
        final raw = row['legacy_payload_json'];
        if (id is String && raw is String && raw.trim().isNotEmpty) {
          final decoded = jsonDecode(raw);
          if (decoded is Map) {
            legacyPayloads[id] = Map<String, dynamic>.from(decoded);
          }
        }
      }

      // Validate only new or changed assignments. Existing legacy combinations
      // are grandfathered so an ordinary edit cannot make older user data
      // unsavable; every newly selected relationship must follow the canonical
      // Center↔Project↔Category graph.
      for (final task in tasks) {
        final categoryId = await _resolveTaskCategoryId(executor, task);
        categoryIdsByTaskId[task.id] = categoryId;
        final previous = existingAssignments[task.id];
        final categoryChanged = previous == null ||
            (task.categoryId != null
                ? task.categoryId != previous['category_id']
                : task.category != previous['category']);
        final assignmentChanged = previous == null ||
            task.centerId != previous['center_id'] ||
            task.projectId != previous['project_id'] ||
            categoryChanged;
        if (assignmentChanged) {
          await _validateTaskAssignmentEdges(executor, task, categoryId);
        }
      }
      await executor.runCustom('DELETE FROM task_tags');
      await executor.runCustom('DELETE FROM task_people');
      await executor.runCustom('DELETE FROM checklist_items');
      await executor.runCustom('DELETE FROM follow_up_people');
      await executor.runCustom('DELETE FROM follow_ups');
      // Occurrence tables are the normalized mirror of the canonical Task JSON snapshot.
      // Replace both levels inside this transaction so repeated saves update state,
      // remove obsolete occurrences, and never collide with the unique occurrence key.
      await executor.runCustom('DELETE FROM task_occurrence_checklist_items');
      await executor.runCustom('DELETE FROM task_occurrences');
      // TaskStore owns task rows and their child relations, while ProjectStore
      // owns project_items. Preserve existing Task rows in place so ordinary
      // edits never transiently orphan ProjectStore's foreign keys.
      final incomingTaskIds = <String>{};
      for (final task in tasks) {
        if (!incomingTaskIds.add(task.id)) {
          throw ArgumentError.value(
            task.id,
            'tasks',
            'Duplicate Task IDs are not allowed in a snapshot.',
          );
        }
      }
      for (final row in existingTasks) {
        final existingId = row['id'];
        if (existingId is String && !incomingTaskIds.contains(existingId)) {
          await executor.runCustom(
            'DELETE FROM tasks WHERE id = ?',
            <Object?>[existingId],
          );
        }
      }

      for (var ordinal = 0; ordinal < tasks.length; ordinal++) {
        final task = tasks[ordinal];
        final envelope = _canonicalEnvelope(
          task,
          previousPayload: legacyPayloads[task.id],
        );
        await executor.runInsert(
          '''INSERT INTO tasks (
            id, storage_ordinal, title, description, created_at, updated_at, due_date, due_time,
            follow_up_enabled, follow_up_date, category, center_id, project_id, category_id,
            notebook_kind, reminder_date, priority, archived, trashed, completed,
            completed_at, recurrence_json, legacy_payload_json
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
          ON CONFLICT(id) DO UPDATE SET
            storage_ordinal = excluded.storage_ordinal,
            title = excluded.title,
            description = excluded.description,
            created_at = excluded.created_at,
            updated_at = excluded.updated_at,
            due_date = excluded.due_date,
            due_time = excluded.due_time,
            follow_up_enabled = excluded.follow_up_enabled,
            follow_up_date = excluded.follow_up_date,
            category = excluded.category,
            center_id = excluded.center_id,
            project_id = excluded.project_id,
            category_id = excluded.category_id,
            notebook_kind = excluded.notebook_kind,
            reminder_date = excluded.reminder_date,
            priority = excluded.priority,
            archived = excluded.archived,
            trashed = excluded.trashed,
            completed = excluded.completed,
            completed_at = excluded.completed_at,
            recurrence_json = excluded.recurrence_json,
            legacy_payload_json = excluded.legacy_payload_json''',
          <Object?>[
            task.id,
            ordinal,
            task.title,
            task.description,
            task.createdAt?.toIso8601String(),
            task.updatedAt?.toIso8601String(),
            task.dueDate == null
                ? null
                : TaskDateTimeCodec.dateOnly(
                    task.dueDate!,
                    preserveDate: task.allDay,
                  ),
            task.dueDate == null || task.allDay
                ? null
                : TaskDateTimeCodec.clockTime(task.dueDate!),
            task.followUpEnabled ? 1 : 0,
            task.followUpDate?.toIso8601String(),
            task.category,
            task.centerId,
            task.projectId,
            categoryIdsByTaskId[task.id],
            task.notebookKind?.name,
            task.reminderDate?.toIso8601String(),
            task.priority.name,
            task.archived ? 1 : 0,
            task.trashed ? 1 : 0,
            task.completed ? 1 : 0,
            task.completedAt?.toIso8601String(),
            task.recurrence == null ? null : jsonEncode(task.recurrence!.toJson()),
            jsonEncode(envelope),
          ],
        );
        await _writeRelations(executor, task);
      }
      for (final task in tasks) {
        final previousProjectId =
            existingAssignments[task.id]?['project_id'] as String?;
        if (previousProjectId != task.projectId) {
          await ProjectTaskMembershipSqlWriter.assign(
            executor: executor,
            taskId: task.id,
            projectId: task.projectId,
          );
        }
      }
      await G1DriftSchema.migrateTaskPeople(executor);
      await executor.runCustom('COMMIT');
    } catch (_) {
      try {
        await executor.runCustom('ROLLBACK');
      } catch (_) {}
      rethrow;
    }
  }

  Future<void> _validateTaskAssignmentEdges(
    QueryExecutor executor,
    Task task,
    String? categoryId,
  ) async {
    final centerId = task.centerId?.trim();
    final projectId = task.projectId?.trim();
    final hasCenter = centerId != null && centerId.isNotEmpty;
    final hasProject = projectId != null && projectId.isNotEmpty;
    final hasCategory = categoryId != null && categoryId.trim().isNotEmpty;

    if (hasCenter && hasProject) {
      final edges = await executor.runSelect(
        'SELECT 1 FROM center_projects WHERE center_id = ? AND project_id = ? LIMIT 1',
        <Object?>[centerId, projectId],
      );
      if (edges.isEmpty) {
        throw StateError(
          'Task ${task.id} cannot combine Center $centerId with Project $projectId: the relationship does not exist.',
        );
      }
    }

    if (hasProject && hasCategory) {
      final edges = await executor.runSelect(
        'SELECT 1 FROM project_categories WHERE project_id = ? AND category_id = ? LIMIT 1',
        <Object?>[projectId, categoryId],
      );
      if (edges.isEmpty) {
        throw StateError(
          'Task ${task.id} cannot combine Project $projectId with Category $categoryId: the relationship does not exist.',
        );
      }
    }

    if (hasCenter && hasCategory && !hasProject) {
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
          'Task ${task.id} cannot combine Center $centerId with Category $categoryId without a related Project path.',
        );
      }
    }
  }

  Map<String, dynamic> _canonicalEnvelope(
    Task task, {
    Map<String, dynamic>? previousPayload,
  }) {
    final knownKeys = Task.jsonFieldNames;
    final preserved = <String, dynamic>{};
    final previous = previousPayload;
    if (previous != null) {
      for (final entry in previous.entries) {
        if (!knownKeys.contains(entry.key)) preserved[entry.key] = entry.value;
      }
    }
    final canonical = Map<String, dynamic>.from(task.toJson());
    preserved.addAll(canonical);
    return preserved;
  }

  Future<void> _writeRelations(QueryExecutor executor, Task task) async {
    for (var ordinal = 0; ordinal < task.followUps.length; ordinal++) {
      final followUp = task.followUps[ordinal];
      await executor.runInsert(
        '''INSERT INTO follow_ups
           (id, task_id, date_time, title, note, result, reminder_date, next_follow_up, completed, waiting_for_response, extension_json, ordinal)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
        <Object?>[
          followUp.id, task.id, followUp.dateTime.toIso8601String(), followUp.title,
          followUp.note, followUp.result, followUp.reminderDate?.toIso8601String(),
          followUp.nextFollowUp?.toIso8601String(), followUp.completed ? 1 : 0,
          followUp.waitingForResponse ? 1 : 0,
          followUp.extensionData.isEmpty ? null : jsonEncode(followUp.extensionData),
          ordinal,
        ],
      );
      for (var personOrdinal = 0; personOrdinal < followUp.personIds.length; personOrdinal++) {
        await executor.runInsert(
          'INSERT INTO follow_up_people (follow_up_id, person_id, ordinal) VALUES (?, ?, ?)',
          <Object?>[followUp.id, followUp.personIds[personOrdinal], personOrdinal],
        );
      }
    }
    for (var ordinal = 0; ordinal < task.checklist.length; ordinal++) {
      await executor.runInsert(
        'INSERT INTO checklist_items (task_id, ordinal, value) VALUES (?, ?, ?)',
        <Object?>[task.id, ordinal, task.checklist[ordinal]],
      );
    }
    for (var ordinal = 0; ordinal < task.people.length; ordinal++) {
      final person = task.people[ordinal];
      await executor.runInsert(
        'INSERT INTO task_people (task_id, person_id, person_json, ordinal) VALUES (?, ?, ?, ?)',
        <Object?>[task.id, person.id, jsonEncode(person.toJson()), ordinal],
      );
    }
    for (var ordinal = 0; ordinal < task.tags.length; ordinal++) {
      final tag = task.tags[ordinal];
      final tagId = _tagId(tag);
      await executor.runInsert(
        'INSERT OR IGNORE INTO tags (id, name) VALUES (?, ?)',
        <Object?>[tagId, tag],
      );
      await executor.runInsert(
        'INSERT INTO task_tags (task_id, tag_id, ordinal) VALUES (?, ?, ?)',
        <Object?>[task.id, tagId, ordinal],
      );
    }

    // Dual-write normalized Occurrence rows while the JSON Task envelope
    // remains the authoritative compatibility source. The enclosing TaskStore
    // transaction makes this write atomic with the Task and its other relations.
    final occurrenceKeys = <String>{
      ...task.occurrenceHistory.keys,
      ...task.checklistOccurrences.keys,
    }.toList()..sort();
    for (final occurrenceKey in occurrenceKeys) {
      final state = task.occurrenceHistory[occurrenceKey] ?? const <String, dynamic>{};
      await executor.runInsert(
        '''INSERT INTO task_occurrences (task_id, occurrence_key, state_json)
           VALUES (?, ?, ?)''',
        <Object?>[task.id, occurrenceKey, jsonEncode(state)],
      );
      final checklistValues = task.checklistOccurrences[occurrenceKey] ?? const <String>[];
      for (var itemOrdinal = 0; itemOrdinal < checklistValues.length; itemOrdinal++) {
        await executor.runInsert(
          '''INSERT INTO task_occurrence_checklist_items
             (task_id, occurrence_key, item_ordinal, value)
             VALUES (?, ?, ?, ?)''',
          <Object?>[task.id, occurrenceKey, itemOrdinal, checklistValues[itemOrdinal]],
        );
      }
    }
  }

  Future<String?> _resolveTaskCategoryId(QueryExecutor executor, Task task) async {
    final explicitId = task.categoryId?.trim();
    if (explicitId != null && explicitId.isNotEmpty) {
      final rows = await executor.runSelect(
        'SELECT id FROM categories WHERE id = ?',
        <Object?>[explicitId],
      );
      if (rows.isEmpty) {
        throw StateError('Task ${task.id} references an unknown Category: $explicitId');
      }
      return explicitId;
    }
    final name = task.category?.trim();
    if (name == null || name.isEmpty) return null;
    final rows = await executor.runSelect(
      'SELECT id FROM categories WHERE name = ? COLLATE NOCASE OR legacy_name = ?',
      <Object?>[name, name],
    );
    if (rows.length > 1) {
      throw StateError('Task ${task.id} has an ambiguous Category identity: $name');
    }
    if (rows.isNotEmpty) return rows.single['id'] as String;
    final now = DateTime.now().toUtc().toIso8601String();
    final id = _categoryId(name);
    await executor.runInsert(
      '''INSERT INTO categories
         (id, name, legacy_name, is_archived, created_at, updated_at)
         VALUES (?, ?, ?, 0, ?, ?)''',
      <Object?>[id, name, name, now, now],
    );
    return id;
  }

  static String _categoryId(String value) =>
      'category-legacy-${base64UrlEncode(utf8.encode(value)).replaceAll('=', '')}';

  static String _tagId(String value) =>
      'legacy-tag-${base64UrlEncode(utf8.encode(value)).replaceAll('=', '')}';
}
