import 'dart:convert';
import 'dart:io';

import 'package:arvin/services/g1_drift_schema.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/task_store.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MainV7FixtureSchema implements QueryExecutorUser {
  const _MainV7FixtureSchema();

  @override
  int get schemaVersion => 7;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}

class _VersionedFixtureSchema implements QueryExecutorUser {
  const _VersionedFixtureSchema(this.schemaVersion);

  @override
  final int schemaVersion;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}

typedef _LegacySnapshot = ({
  List<String> columns,
  List<Map<String, Object?>> rows,
});

const _legacyTables = <String>[
  'tasks',
  'follow_ups',
  'projects',
  'project_items',
  'taxonomy_categories',
  'tags',
  'task_tags',
  'checklist_items',
  'task_people',
  'people',
  'follow_up_people',
  'arvin_storage_meta',
];

Future<Map<String, _LegacySnapshot>> _captureLegacySnapshot(
  NativeDatabase database,
) async {
  final result = <String, _LegacySnapshot>{};
  for (final table in _legacyTables) {
    final columnRows = await database.runSelect(
      "PRAGMA table_info('$table')",
      const [],
    );
    final columns = columnRows
        .map((row) => row['name'] as String)
        .where((name) {
          // Person Directory migration intentionally refreshes the active
          // display name and updated timestamp from historical Task links.
          return table != 'people' ||
              (name != 'name' && name != 'updated_at');
        })
        .toList(growable: false);
    final rows = await database.runSelect('SELECT * FROM "$table"', const []);
    final projected = rows
        .map((row) => <String, Object?>{
              for (final column in columns) column: row[column],
            })
        .toList(growable: false)
      ..sort((a, b) => jsonEncode(a).compareTo(jsonEncode(b)));
    result[table] = (columns: columns, rows: projected);
  }
  return result;
}

Future<void> _expectLegacySnapshotPreserved(
  NativeDatabase database,
  Map<String, _LegacySnapshot> before,
) async {
  for (final entry in before.entries) {
    final table = entry.key;
    final snapshot = entry.value;
    final columns = snapshot.columns.map((name) => '"$name"').join(', ');
    var rows = await database.runSelect(
      'SELECT $columns FROM "$table"',
      const [],
    );

    if (table == 'arvin_storage_meta') {
      final originalKeys = snapshot.rows.map((row) => row['key']).toSet();
      rows = rows
          .where((row) => originalKeys.contains(row['key']))
          .toList(growable: false);
    }

    final projected = rows
        .map((row) => <String, Object?>{
              for (final column in snapshot.columns) column: row[column],
            })
        .toList(growable: false)
      ..sort((a, b) => jsonEncode(a).compareTo(jsonEncode(b)));

    expect(
      projected,
      snapshot.rows,
      reason: 'Original Main v7 rows changed in $table',
    );
  }
}

Future<NativeDatabase> _copyMainV7Fixture(
  Directory directory,
  String fileName,
) async {
  final compressed = File(
    'test/fixtures/database/historical/main_v7_fixture.sqlite.gz',
  );
  expect(compressed.existsSync(), isTrue,
      reason: 'The committed physical Main v7 fixture must be present.');
  final bytes = GZipCodec().decode(await compressed.readAsBytes());
  final databaseFile = File('${directory.path}/$fileName');
  await databaseFile.writeAsBytes(bytes, flush: true);
  expect(await databaseFile.length(), greaterThan(0));
  return NativeDatabase(databaseFile);
}

void main() {

  test(
    'the Main v7 to v8 base migration is explicit, atomic, retryable and idempotent',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'arvin-main-v7-to-v8-stage-',
      );
      NativeDatabase? database;
      try {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final db = await _copyMainV7Fixture(directory, 'stage.sqlite');
        database = db;
        await db.ensureOpen(const _MainV7FixtureSchema());
        final original = await _captureLegacySnapshot(db);

        await expectLater(
          const G1MainV7ToV8Migration().migrate(
            db,
            failureInjector: (stage) {
              if (stage == 'after_v7_to_v8_schema') {
                throw StateError('injected Main v7→v8 stage failure');
              }
            },
          ),
          throwsStateError,
        );

        expect(
          await db.runSelect(
            'SELECT value FROM arvin_storage_meta WHERE key = ?',
            const [G1MainV7ToV8Migration.markerKey],
          ),
          isEmpty,
          reason: 'A failed v7→v8 transaction must not publish its marker.',
        );
        await _expectLegacySnapshotPreserved(db, original);

        await const G1MainV7ToV8Migration().migrate(db);
        final v8Marker = await db.runSelect(
          'SELECT value FROM arvin_storage_meta WHERE key = ?',
          const [G1MainV7ToV8Migration.markerKey],
        );
        expect(v8Marker.single['value'], '8');

        final centersBeforeV9 = await db.runSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'centers'",
          const [],
        );
        expect(
          centersBeforeV9,
          isEmpty,
          reason: 'Center hierarchy belongs to the subsequent v8→v9 stage.',
        );

        final v8Snapshot = await _captureLegacySnapshot(db);
        await const G1MainV7ToV8Migration().migrate(db);
        await _expectLegacySnapshotPreserved(db, v8Snapshot);

        await G1DriftSchema.install(db);
        final v9Marker = await db.runSelect(
          'SELECT value FROM arvin_storage_meta WHERE key = ?',
          const ['rev10_hierarchy_schema_version'],
        );
        expect(v9Marker.single['value'], '9');
        expect(
          (await db.runSelect('PRAGMA user_version', const []))
              .single.values.first,
          11,
          reason: 'user_version advances only after the full canonical v11 install succeeds.',
        );
        expect(
          (await db.runSelect('PRAGMA integrity_check', const []))
              .single.values.first,
          'ok',
        );
        expect(
          await db.runSelect('PRAGMA foreign_key_check', const []),
          isEmpty,
        );
      } finally {
        await database?.close();
        await directory.delete(recursive: true);
      }
    },
  );


  test(
    'the committed physical Main v7 SQLite fixture migrates to v9, '
    'rolls back, retries, reopens and preserves original rows',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'arvin-real-main-v7-migration-',
      );
      NativeDatabase? legacy;
      NativeDatabase? migrated;
      NativeDatabase? reopened;

      try {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        legacy = await _copyMainV7Fixture(directory, 'source.sqlite');
        await legacy.ensureOpen(const _MainV7FixtureSchema());
        final version = await legacy.runSelect(
          'PRAGMA user_version',
          const [],
        );
        expect(version.single.values.first, 7);

        final original = await _captureLegacySnapshot(legacy);
        expect(
          (await legacy.runSelect('SELECT id FROM tasks ORDER BY id', const []))
              .map((row) => row['id'])
              .toList(),
          ['task-active-001', 'task-done-002'],
        );
        expect(
          (await legacy.runSelect('SELECT id FROM projects', const []))
              .map((row) => row['id'])
              .toList(),
          ['project-001'],
        );
        expect(
          (await legacy.runSelect('SELECT id FROM follow_ups', const []))
              .map((row) => row['id'])
              .toList(),
          ['followup-001'],
        );
        expect(
          (await legacy.runSelect('SELECT id FROM people', const []))
              .map((row) => row['id'])
              .toList(),
          ['person-001'],
        );
        expect(
          (await legacy.runSelect('SELECT id FROM tags', const []))
              .map((row) => row['id'])
              .toList(),
          ['tag-001'],
        );
        await legacy.close();
        legacy = null;

        migrated = await _copyMainV7Fixture(directory, 'migration.sqlite');
        await expectLater(
          G1DriftSchema.install(
            migrated,
            failureInjector: (stage) {
              if (stage == 'after_legacy_relationship_transfer') {
                throw StateError('injected physical Main v7 migration failure');
              }
            },
          ),
          throwsStateError,
        );

        // Drift marks this executor unusable after beforeOpen fails. Close it,
        // inspect the unchanged physical file through the v7 reader, then retry
        // with a fresh executor exactly as an app restart would.
        await migrated.close();
        migrated = null;
        migrated = NativeDatabase(File('${directory.path}/migration.sqlite'));
        await migrated.ensureOpen(const _MainV7FixtureSchema());
        expect(
          (await migrated.runSelect('PRAGMA user_version', const []))
              .single.values.first,
          7,
          reason: 'A failed v8→v9 open must not publish schema version 9.',
        );
        final markerAfterRollback = await migrated.runSelect(
          'SELECT value FROM arvin_storage_meta WHERE key = ?',
          const ['rev10_hierarchy_schema_version'],
        );
        expect(markerAfterRollback, isEmpty);
        final centersAfterRollback = await migrated.runSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'centers'",
          const [],
        );
        expect(centersAfterRollback, isEmpty);
        expect(
          (await migrated.runSelect('SELECT id FROM tasks ORDER BY id', const []))
              .map((row) => row['id'])
              .toList(),
          ['task-active-001', 'task-done-002'],
        );
        await migrated.close();
        migrated = null;
        migrated = NativeDatabase(File('${directory.path}/migration.sqlite'));

        await G1DriftSchema.install(migrated);
        await _expectLegacySnapshotPreserved(migrated, original);

        final hierarchyMarker = await migrated.runSelect(
          'SELECT value FROM arvin_storage_meta WHERE key = ?',
          const ['rev10_hierarchy_schema_version'],
        );
        expect(hierarchyMarker.single['value'], '9');
        expect(
          (await migrated.runSelect('PRAGMA user_version', const []))
              .single.values.first,
          11,
        );

        expect(
          await migrated.runSelect('SELECT id FROM tasks ORDER BY id', const []),
          hasLength(2),
        );
        expect(
          await migrated.runSelect(
            'SELECT project_id, task_id FROM project_items '
            'ORDER BY project_id, task_id',
            const [],
          ),
          hasLength(2),
        );
        expect(
          await migrated.runSelect(
            'SELECT task_id, ordinal, value FROM checklist_items '
            'ORDER BY task_id, ordinal',
            const [],
          ),
          hasLength(2),
        );
        expect(
          await migrated.runSelect('SELECT id FROM follow_ups', const []),
          hasLength(1),
        );
        expect(
          await migrated.runSelect(
            'SELECT task_id, person_id FROM task_people',
            const [],
          ),
          hasLength(1),
        );
        expect(
          await migrated.runSelect(
            'SELECT task_id, tag_id FROM task_tags',
            const [],
          ),
          hasLength(1),
        );
        expect(
          await migrated.runSelect(
            'SELECT follow_up_id, person_id FROM follow_up_people',
            const [],
          ),
          hasLength(1),
        );
        expect(
          await migrated.runSelect('PRAGMA foreign_key_check', const []),
          isEmpty,
        );
        expect(
          (await migrated.runSelect('PRAGMA integrity_check', const []))
              .single.values.first,
          'ok',
        );

        await migrated.close();
        migrated = null;
        reopened = NativeDatabase(File('${directory.path}/migration.sqlite'));
        await G1DriftSchema.install(reopened);
        await _expectLegacySnapshotPreserved(reopened, original);
        expect(
          await reopened.runSelect(
            'SELECT value FROM arvin_storage_meta WHERE key = ?',
            const ['rev10_hierarchy_schema_version'],
          ),
          hasLength(1),
        );
        expect(
          await reopened.runSelect(
            'SELECT project_id, task_id FROM project_items',
            const [],
          ),
          hasLength(2),
        );
        expect(
          await reopened.runSelect('PRAGMA foreign_key_check', const []),
          isEmpty,
        );
        expect(
          (await reopened.runSelect('PRAGMA integrity_check', const []))
              .single.values.first,
          'ok',
        );

        // SQL-level preservation is not enough: prove that the canonical
        // application repositories can read the migrated physical Main v7
        // database after close/reopen, without falling back to legacy stores.
        final canonicalTasks = await TaskStore(executor: reopened).load();
        expect(
          canonicalTasks.map((task) => task.id).toSet(),
          <String>{'task-active-001', 'task-done-002'},
        );
        final canonicalProjects =
            await ProjectStore(executor: reopened).load();
        expect(
          canonicalProjects.map((project) => project.id).toSet(),
          <String>{'project-001'},
        );

        // Repository readback must preserve the actual Project → Task
        // membership, not merely return the Project identity. These are the
        // two canonical Task rows linked by the committed Main v7 fixture.
        expect(
          canonicalProjects.single.itemIds.toSet(),
          <String>{'task-active-001', 'task-done-002'},
        );
      } finally {
        await legacy?.close();
        await migrated?.close();
        await reopened?.close();
        await directory.delete(recursive: true);
      }
    },
  );
  test(
    'historical v9-A, v19 and v20 databases are rejected without downgrade or mutation',
    () async {
      final cases = <({int version, bool taskTemplates})>[
        (version: 9, taskTemplates: true),
        (version: 19, taskTemplates: false),
        (version: 20, taskTemplates: false),
      ];
      for (final fixture in cases) {
        final directory = await Directory.systemTemp.createTemp(
          'arvin-unsupported-schema-${fixture.version}-',
        );
        final file = File('${directory.path}/historical.sqlite');
        NativeDatabase? seed;
        NativeDatabase? candidate;
        NativeDatabase? verify;
        try {
          seed = NativeDatabase(file);
          await seed.ensureOpen(_VersionedFixtureSchema(fixture.version));
          if (fixture.taskTemplates) {
            await seed.runCustom(
              'CREATE TABLE task_templates (id TEXT NOT NULL PRIMARY KEY, payload TEXT NOT NULL)',
            );
            await seed.runInsert(
              'INSERT INTO task_templates (id, payload) VALUES (?, ?)',
              const ['historical-template-1', 'preserve-me'],
            );
          } else {
            await seed.runCustom(
              'CREATE TABLE historical_sentinel (id TEXT NOT NULL PRIMARY KEY, payload TEXT NOT NULL)',
            );
            await seed.runInsert(
              'INSERT INTO historical_sentinel (id, payload) VALUES (?, ?)',
              <Object?>['historical-${fixture.version}', 'preserve-me'],
            );
          }
          await seed.close();
          seed = null;

          candidate = NativeDatabase(file);
          await expectLater(
            G1DriftSchema.install(candidate),
            throwsA(isA<StateError>()),
          );
          await candidate.close();
          candidate = null;

          verify = NativeDatabase(file);
          await verify.ensureOpen(_VersionedFixtureSchema(fixture.version));
          expect(
            (await verify.runSelect('PRAGMA user_version', const []))
                .single.values.first,
            fixture.version,
          );
          if (fixture.taskTemplates) {
            expect(
              await verify.runSelect(
                'SELECT id, payload FROM task_templates',
                const [],
              ),
              <Map<String, Object?>>[
                <String, Object?>{
                  'id': 'historical-template-1',
                  'payload': 'preserve-me',
                },
              ],
            );
          } else {
            expect(
              await verify.runSelect(
                'SELECT id, payload FROM historical_sentinel',
                const [],
              ),
              <Map<String, Object?>>[
                <String, Object?>{
                  'id': 'historical-${fixture.version}',
                  'payload': 'preserve-me',
                },
              ],
            );
          }
        } finally {
          await seed?.close();
          await candidate?.close();
          await verify?.close();
          await directory.delete(recursive: true);
        }
      }
    },
  );

}
