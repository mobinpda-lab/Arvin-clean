import 'dart:convert';

import 'package:drift/drift.dart';

/// Additive, restart-safe mirror of Task occurrence state.
///
/// The Task JSON envelope remains authoritative during this compatibility
/// phase. This migration never removes or rewrites envelope keys.
class G1OccurrenceMirrorV1Migration {
  const G1OccurrenceMirrorV1Migration();

  static const markerKey = 'occurrence_mirror_v1_backfilled';

  Future<void> migrate(QueryExecutor executor, {bool forceRebuild = false}) async {
    await executor.runCustom('BEGIN');
    try {
      await executor.runCustom('''
        CREATE TABLE IF NOT EXISTS arvin_storage_meta (
          key TEXT NOT NULL PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');
      await executor.runCustom('''
        CREATE TABLE IF NOT EXISTS task_occurrences (
          task_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
          occurrence_key TEXT NOT NULL,
          state_json TEXT NOT NULL,
          PRIMARY KEY (task_id, occurrence_key)
        )
      ''');
      await executor.runCustom('''
        CREATE TABLE IF NOT EXISTS task_occurrence_checklist_items (
          task_id TEXT NOT NULL,
          occurrence_key TEXT NOT NULL,
          item_ordinal INTEGER NOT NULL,
          value TEXT NOT NULL,
          PRIMARY KEY (task_id, occurrence_key, item_ordinal),
          FOREIGN KEY (task_id, occurrence_key)
            REFERENCES task_occurrences(task_id, occurrence_key)
            ON DELETE CASCADE
        )
      ''');

      // The marker makes schema installation idempotent across executor
      // restarts. A post-SharedPreferences import explicitly forces one rebuild
      // because those Tasks arrive after the initial schema installation.
      final markerRows = await executor.runSelect(
        'SELECT value FROM arvin_storage_meta WHERE key = ?',
        <Object?>[markerKey],
      );
      if (!forceRebuild &&
          markerRows.any((row) => row['value'] == '1')) {
        await executor.runCustom('COMMIT');
        return;
      }

      await executor.runCustom('DELETE FROM task_occurrence_checklist_items');
      await executor.runCustom('DELETE FROM task_occurrences');
      final rows = await executor.runSelect(
        'SELECT id, legacy_payload_json FROM tasks ORDER BY storage_ordinal, id',
        const [],
      );
      for (final row in rows) {
        final taskId = row['id'];
        final raw = row['legacy_payload_json'];
        if (taskId is! String || raw is! String || raw.trim().isEmpty) continue;
        final decoded = jsonDecode(raw);
        if (decoded is! Map) {
          throw const FormatException('Task occurrence envelope must be a JSON object');
        }
        final history = decoded['occurrenceHistory'];
        if (history != null && history is! Map) {
          throw const FormatException('occurrenceHistory must be a JSON object');
        }
        if (history is Map) {
          for (final entry in history.entries) {
            if (entry.key is! String || entry.value is! Map) {
              throw const FormatException('Invalid occurrence history entry');
            }
            await executor.runInsert(
              '''INSERT INTO task_occurrences
                 (task_id, occurrence_key, state_json) VALUES (?, ?, ?)''',
              <Object?>[taskId, entry.key, jsonEncode(entry.value)],
            );
          }
        }
        final checklist = decoded['checklistOccurrences'];
        if (checklist != null && checklist is! Map) {
          throw const FormatException('checklistOccurrences must be a JSON object');
        }
        if (checklist is Map) {
          for (final entry in checklist.entries) {
            if (entry.key is! String || entry.value is! List) {
              throw const FormatException('Invalid checklist occurrence entry');
            }
            final occurrenceKey = entry.key as String;
            await executor.runInsert(
              '''INSERT OR IGNORE INTO task_occurrences
                 (task_id, occurrence_key, state_json) VALUES (?, ?, ?)''',
              <Object?>[taskId, occurrenceKey, '{}'],
            );
            final values = entry.value as List;
            for (var ordinal = 0; ordinal < values.length; ordinal++) {
              final value = values[ordinal];
              if (value is! String) {
                throw const FormatException('Checklist occurrence item must be text');
              }
              await executor.runInsert(
                '''INSERT INTO task_occurrence_checklist_items
                   (task_id, occurrence_key, item_ordinal, value)
                   VALUES (?, ?, ?, ?)''',
                <Object?>[taskId, occurrenceKey, ordinal, value],
              );
            }
          }
        }
      }
      await executor.runCustom(
        'INSERT OR REPLACE INTO arvin_storage_meta (key, value) VALUES (?, ?)',
        <Object?>[markerKey, '1'],
      );
      await executor.runCustom('COMMIT');
    } catch (_) {
      try { await executor.runCustom('ROLLBACK'); } catch (_) {}
      rethrow;
    }
  }
}
