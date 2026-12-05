import 'dart:convert';
import 'dart:io';

import 'package:arvin/models/task.dart';
import 'package:arvin/models/person_reference.dart';
import 'package:arvin/services/g1_drift_schema.dart';
import 'package:arvin/services/task_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test(
    'REV10 schema 9 preserves Task identity, relations, Occurrence, Checklist, metadata and NULLs across five SQLite durability cycles',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'arvin-rev10-five-cycle-',
      );
      final file = File('${directory.path}/arvin.sqlite');
      addTearDown(() => directory.delete(recursive: true));

      const occurrenceKey = '2026-11-20T06:00:00.000';
      final initialTask = Task(
        id: 'rev10-occurrence-persistence-task',
        title: 'آزمون ماندگاری رخداد',
        tags: const <String>['پشتیبان'],
        checklist: const <String>['آماده‌سازی کیف', 'آماده‌کردن خوراکی'],
        checklistEnabled: true,
        checklistOccurrences: const <String, List<String>>{
          occurrenceKey: <String>['آماده‌سازی کیف'],
        },
        occurrenceHistory: const <String, Map<String, dynamic>>{
          occurrenceKey: <String, dynamic>{
            'scheduledDate': occurrenceKey,
            'status': 'completed',
            'completionDate': null,
            'result': null,
            'unknownStateField': <String, dynamic>{
              'source': 'rev10-fixture',
              'nested': <Object?>['keep', null, 17],
            },
          },
        },
        taskReminders: <TaskReminder>[
          TaskReminder(
            id: 'reminder-rev10-stable-01',
            title: 'یادآوری پایدار',
            date: DateTime(2026, 11, 20, 6),
            sequence: 1,
            extensionData: const <String, dynamic>{
              'futureReminderField': <String, dynamic>{'kept': true},
            },
          ),
        ],
        nextReminderSequence: 2,
        people: const <PersonReference>[
          PersonReference(id: 'rev10-person-01', displayName: 'شخص پایدار'),
        ],
        followUps: <FollowUp>[
          FollowUp(
            id: 'rev10-follow-up-01',
            dateTime: DateTime(2026, 11, 20, 8),
            note: 'رابطه پیگیری باید حفظ شود',
            personIds: const <String>['rev10-person-01'],
            extensionData: const <String, dynamic>{
              'futureFollowUpField': <String, dynamic>{'revision': 3},
            },
          ),
        ],
        extensionData: const <String, dynamic>{
          'futureTaskField': <String, dynamic>{
            'retained': true,
            'revision': 4,
          },
        },
      );

      final explicitOptionalTask = Task(
        id: 'rev10-explicit-optional-null-task',
        title: 'آزمون حفظ NULL و فیلد خالی',
        extensionData: const <String, dynamic>{
          'notebookKind': null,
          'priority': null,
          'recurrence': null,
          'people': <Object?>[],
        },
      );

      var expectedTask = initialTask;
      for (var cycle = 1; cycle <= 5; cycle++) {
        // WRITE: install the schema and persist the current canonical snapshot.
        final writeDatabase = NativeDatabase(file);
        try {
          await G1DriftSchema.install(writeDatabase);
          final writeStore = TaskStore(executor: writeDatabase);

          if (cycle > 1) {
            final beforeWrite = await writeStore.load();
            final beforeTask = beforeWrite.singleWhere(
              (value) => value.id == expectedTask.id,
            );
            expect(
              beforeTask.toJson(),
              expectedTask.toJson(),
              reason: 'Cycle $cycle must begin from the previous verified snapshot.',
            );
            expectedTask = Task.fromJson(<String, dynamic>{
              ...expectedTask.toJson(),
              'title': 'آزمون ماندگاری چرخه $cycle',
              'durabilityCycle': cycle,
            });
          }

          await writeStore.save(<Task>[expectedTask, explicitOptionalTask]);
          final written = await writeStore.load();
          expect(
            written.singleWhere((value) => value.id == expectedTask.id).toJson(),
            expectedTask.toJson(),
          );
          expect(
            written
                .singleWhere((value) => value.id == explicitOptionalTask.id)
                .toJson(),
            explicitOptionalTask.toJson(),
          );
        } finally {
          // CLOSE: force the native SQLite executor to release the file.
          await writeDatabase.close();
        }

        expect(await file.exists(), isTrue);
        expect(await file.length(), greaterThan(0));

        // REOPEN: use a fresh NativeDatabase and TaskStore for this cycle.
        final readDatabase = NativeDatabase(file);
        try {
          await G1DriftSchema.install(readDatabase);
          final readStore = TaskStore(executor: readDatabase);

          // READ + VERIFY: compare the full canonical JSON, not only title/count.
          final restoredTasks = await readStore.load();
          final restored = restoredTasks.singleWhere(
            (value) => value.id == expectedTask.id,
          );
          final restoredOptional = restoredTasks.singleWhere(
            (value) => value.id == explicitOptionalTask.id,
          );

          expect(restored.toJson(), expectedTask.toJson());
          expect(restoredOptional.toJson(), explicitOptionalTask.toJson());
          expect(restored.id, 'rev10-occurrence-persistence-task');
          expect(restored.taskReminders.single.id, 'reminder-rev10-stable-01');
          expect(restored.people.single.id, 'rev10-person-01');
          expect(restored.followUps.single.id, 'rev10-follow-up-01');
          expect(restored.followUps.single.personIds, ['rev10-person-01']);
          expect(restored.tags, ['پشتیبان']);
          expect(restored.checklistOccurrences, expectedTask.checklistOccurrences);
          expect(restored.occurrenceHistory, expectedTask.occurrenceHistory);

          final state = restored.occurrenceHistory[occurrenceKey]!;
          expect(state.containsKey('completionDate'), isTrue);
          expect(state['completionDate'], isNull);
          expect(state.containsKey('result'), isTrue);
          expect(state['result'], isNull);
          expect(state.containsKey('skippedReason'), isFalse);
          expect(state['unknownStateField'], <String, dynamic>{
            'source': 'rev10-fixture',
            'nested': <Object?>['keep', null, 17],
          });

          final taskPeople = await readDatabase.runSelect(
            'SELECT task_id, person_id FROM task_people WHERE task_id = ?',
            <Object?>[expectedTask.id],
          );
          expect(taskPeople, hasLength(1));
          expect(taskPeople.single['person_id'], 'rev10-person-01');

          final followUpPeople = await readDatabase.runSelect(
            'SELECT follow_up_id, person_id FROM follow_up_people WHERE follow_up_id = ?',
            const <Object?>['rev10-follow-up-01'],
          );
          expect(followUpPeople, hasLength(1));
          expect(followUpPeople.single['person_id'], 'rev10-person-01');

          final followUpRows = await readDatabase.runSelect(
            'SELECT id, task_id FROM follow_ups WHERE id = ?',
            const <Object?>['rev10-follow-up-01'],
          );
          expect(followUpRows, hasLength(1));
          expect(followUpRows.single['task_id'], expectedTask.id);

          final tagLinks = await readDatabase.runSelect(
            'SELECT task_id FROM task_tags WHERE task_id = ?',
            <Object?>[expectedTask.id],
          );
          expect(tagLinks, hasLength(1));

          final optionalRows = await readDatabase.runSelect(
            'SELECT notebook_kind, reminder_date, completed_at FROM tasks WHERE id = ?',
            <Object?>[explicitOptionalTask.id],
          );
          expect(optionalRows, hasLength(1));
          expect(optionalRows.single['notebook_kind'], isNull);
          expect(optionalRows.single['reminder_date'], isNull);
          expect(optionalRows.single['completed_at'], isNull);

          final integrity = await readDatabase.runSelect(
            'PRAGMA integrity_check',
            const [],
          );
          final foreignKeys = await readDatabase.runSelect(
            'PRAGMA foreign_key_check',
            const [],
          );
          expect(integrity.single.values.first, 'ok');
          expect(foreignKeys, isEmpty);

          final envelopeRows = await readDatabase.runSelect(
            'SELECT legacy_payload_json FROM tasks WHERE id = ?',
            <Object?>[expectedTask.id],
          );
          expect(envelopeRows, hasLength(1));
          final envelope = jsonDecode(
            envelopeRows.single['legacy_payload_json'] as String,
          ) as Map<String, dynamic>;
          expect(envelope['occurrenceHistory'], expectedTask.toJson()['occurrenceHistory']);
          expect(envelope['checklistOccurrences'], expectedTask.toJson()['checklistOccurrences']);
          expect(envelope['futureTaskField'], expectedTask.toJson()['futureTaskField']);

          // The explicit-null extension envelope must retain key presence.
          final optionalEnvelopeRows = await readDatabase.runSelect(
            'SELECT legacy_payload_json FROM tasks WHERE id = ?',
            <Object?>[explicitOptionalTask.id],
          );
          final optionalEnvelope = jsonDecode(
            optionalEnvelopeRows.single['legacy_payload_json'] as String,
          ) as Map<String, dynamic>;
          expect(optionalEnvelope.containsKey('notebookKind'), isTrue);
          expect(optionalEnvelope['notebookKind'], isNull);
          expect(optionalEnvelope.containsKey('priority'), isTrue);
          expect(optionalEnvelope['priority'], isNull);
        } finally {
          await readDatabase.close();
        }
      }
    },
  );
}
