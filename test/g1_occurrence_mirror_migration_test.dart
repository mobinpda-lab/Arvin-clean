import 'dart:convert';

import 'package:arvin/services/g1_occurrence_mirror_v1_migration.dart';
import 'package:drift/native.dart';
import 'package:arvin/services/g1_drift_schema.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('backfills an existing populated database and rolls back a failed rebuild', () async {
    final database = NativeDatabase.memory();
    const taskId = 'legacy-occurrence-task';
    const occurrenceKey = '2026-11-12T09:00:00.000Z';
    final initialState = <String, dynamic>{
      'status': 'completed',
      'completionDate': null,
      'result': null,
      'futureField': <String, dynamic>{'version': 27},
    };

    try {
      await database.ensureOpen(G1DriftSchema());
      await database.runCustom('PRAGMA foreign_keys = ON');
      await database.runCustom('''
        CREATE TABLE tasks (
          id TEXT NOT NULL PRIMARY KEY,
          storage_ordinal INTEGER NOT NULL DEFAULT 0,
          legacy_payload_json TEXT NULL
        )
      ''');
      await database.runInsert(
        'INSERT INTO tasks (id, storage_ordinal, legacy_payload_json) VALUES (?, ?, ?)',
        <Object?>[
          taskId,
          1,
          jsonEncode(<String, dynamic>{
            'occurrenceHistory': <String, dynamic>{occurrenceKey: initialState},
            'checklistOccurrences': <String, dynamic>{
              occurrenceKey: <String>['first', 'second'],
            },
          }),
        ],
      );

      // Simulates migration of a database that already contains user Tasks.
      await const G1OccurrenceMirrorV1Migration().migrate(database);
      var states = await database.runSelect(
        'SELECT state_json FROM task_occurrences WHERE task_id = ?',
        <Object?>[taskId],
      );
      expect(states, hasLength(1));
      expect(jsonDecode(states.single['state_json'] as String), initialState);

      var checklist = await database.runSelect(
        '''SELECT value FROM task_occurrence_checklist_items
           WHERE task_id = ? ORDER BY item_ordinal''',
        <Object?>[taskId],
      );
      expect(checklist.map((row) => row['value']).toList(), <String>['first', 'second']);

      // Once the marker is present, ordinary executor initialization must
      // not erase or rebuild the mirror. TaskStore dual-writes future changes.
      // An explicit post-legacy-import rebuild is the only forced path.
      final replacementState = <String, dynamic>{
        'status': 'skipped',
        'completionDate': null,
        'opaque': 'retained',
      };
      await database.runCustom(
        'UPDATE tasks SET legacy_payload_json = ? WHERE id = ?',
        <Object?>[
          jsonEncode(<String, dynamic>{
            'occurrenceHistory': <String, dynamic>{occurrenceKey: replacementState},
            'checklistOccurrences': <String, dynamic>{
              occurrenceKey: <String>['replacement'],
            },
          }),
          taskId,
        ],
      );
      await const G1OccurrenceMirrorV1Migration().migrate(database);
      states = await database.runSelect(
        'SELECT state_json FROM task_occurrences WHERE task_id = ?',
        <Object?>[taskId],
      );
      expect(jsonDecode(states.single['state_json'] as String), initialState);
      checklist = await database.runSelect(
        '''SELECT value FROM task_occurrence_checklist_items
           WHERE task_id = ? ORDER BY item_ordinal''',
        <Object?>[taskId],
      );
      expect(checklist.map((row) => row['value']).toList(), <String>['first', 'second']);

      await const G1OccurrenceMirrorV1Migration().migrate(
        database,
        forceRebuild: true,
      );
      states = await database.runSelect(
        'SELECT state_json FROM task_occurrences WHERE task_id = ?',
        <Object?>[taskId],
      );
      expect(jsonDecode(states.single['state_json'] as String), replacementState);
      checklist = await database.runSelect(
        '''SELECT value FROM task_occurrence_checklist_items
           WHERE task_id = ? ORDER BY item_ordinal''',
        <Object?>[taskId],
      );
      expect(checklist.map((row) => row['value']).toList(), <String>['replacement']);

      // Force a failure after the migration has deleted the derived rows.
      // The transaction must restore the previous mirror intact.
      await database.runCustom(
        'UPDATE tasks SET legacy_payload_json = ? WHERE id = ?',
        <Object?>[
          jsonEncode(<String, dynamic>{'occurrenceHistory': <String>[]}),
          taskId,
        ],
      );
      await expectLater(
        const G1OccurrenceMirrorV1Migration().migrate(
          database,
          forceRebuild: true,
        ),
        throwsA(isA<FormatException>()),
      );

      states = await database.runSelect(
        'SELECT state_json FROM task_occurrences WHERE task_id = ?',
        <Object?>[taskId],
      );
      expect(states, hasLength(1));
      expect(jsonDecode(states.single['state_json'] as String), replacementState);
      checklist = await database.runSelect(
        '''SELECT value FROM task_occurrence_checklist_items
           WHERE task_id = ? ORDER BY item_ordinal''',
        <Object?>[taskId],
      );
      expect(checklist.map((row) => row['value']).toList(), <String>['replacement']);
    } finally {
      await database.close();
    }
  });
}
