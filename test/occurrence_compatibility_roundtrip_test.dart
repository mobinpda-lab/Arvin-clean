import 'dart:convert';
import 'dart:io';

import 'package:arvin/models/task.dart';
import 'package:arvin/services/task_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Occurrence JSON preserves explicit nulls and unknown fields across save, retry and reopen', () async {
    final directory = await Directory.systemTemp.createTemp('arvin-occurrence-compat-');
    final file = File('${directory.path}/arvin.sqlite');
    final scheduledAt = DateTime.utc(2026, 11, 12, 9).toIso8601String();
    final expectedState = <String, dynamic>{
      'scheduledDate': scheduledAt,
      'status': 'completed',
      'completionDate': null,
      'result': null,
      'futureField': <String, dynamic>{
        'sourceVersion': 27,
        'opaque': true,
      },
    };
    final task = Task(
      id: 'occurrence-compat-task',
      title: 'Occurrence compatibility',
      occurrenceHistory: <String, Map<String, dynamic>>{
        scheduledAt: Map<String, dynamic>.from(expectedState),
      },
      checklistOccurrences: <String, List<String>>{
        scheduledAt: <String>['[x] retained', '[ ] pending'],
      },
    );

    var database = NativeDatabase(file);
    try {
      final store = TaskStore(executor: database);
      await store.save(<Task>[task]);

      var loaded = (await store.load()).single;
      expect(loaded.occurrenceHistory[scheduledAt], expectedState);
      expect(loaded.occurrenceHistory[scheduledAt]!.containsKey('completionDate'), isTrue);
      expect(loaded.occurrenceHistory[scheduledAt]!.containsKey('result'), isTrue);
      expect(loaded.checklistOccurrences[scheduledAt], <String>['[x] retained', '[ ] pending']);

      // A repeated canonical save must be idempotent and preserve opaque state.
      await store.save(<Task>[loaded]);
      loaded = (await store.load()).single;
      expect(loaded.occurrenceHistory[scheduledAt], expectedState);

      final rawRows = await database.runSelect(
        'SELECT legacy_payload_json FROM tasks WHERE id = ?',
        const <Object?>['occurrence-compat-task'],
      );
      expect(rawRows, hasLength(1));
      final envelope = jsonDecode(rawRows.single['legacy_payload_json'] as String) as Map;
      final rawHistory = envelope['occurrenceHistory'] as Map;
      final rawState = rawHistory[scheduledAt] as Map;
      expect(rawState.containsKey('completionDate'), isTrue);
      expect(rawState['completionDate'], isNull);
      expect(rawState.containsKey('result'), isTrue);
      expect(rawState['result'], isNull);
      expect(rawState['futureField'], expectedState['futureField']);
    } finally {
      await database.close();
    }

    // A new SQLite executor proves the result is durable, not an in-memory cache.
    database = NativeDatabase(file);
    try {
      final reopened = (await TaskStore(executor: database).load()).single;
      expect(reopened.id, task.id);
      expect(reopened.occurrenceHistory[scheduledAt], expectedState);
      expect(reopened.checklistOccurrences[scheduledAt], <String>['[x] retained', '[ ] pending']);
    } finally {
      await database.close();
      await directory.delete(recursive: true);
    }
  });
}
