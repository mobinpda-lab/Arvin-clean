import 'dart:io';

import 'package:arvin/services/g1_drift_schema.dart';
import 'package:arvin/services/g1_rev10_hierarchy_v9_migration.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late NativeDatabase database;

  setUp(() {
    database = NativeDatabase.memory();
  });

  tearDown(() async {
    await database.close();
  });

  test('creates the complete G1 relational schema', () async {
    await G1DriftSchema.install(database);

    final tables = await database.runSelect(
      "SELECT name FROM sqlite_master "
      "WHERE type = 'table' AND name NOT LIKE 'sqlite_%' "
      "ORDER BY name",
      const [],
    );

    final taskColumns = await database.runSelect(
      "PRAGMA table_info('tasks')",
      const [],
    );
    expect(
      taskColumns.map((row) => row['name']),
      contains('legacy_payload_json'),
    );

    final followUpColumns = await database.runSelect("PRAGMA table_info('follow_ups')", const []);
    expect(followUpColumns.map((row) => row['name']), contains('extension_json'));

    final projectColumns = await database.runSelect(
      "PRAGMA table_info('projects')",
      const [],
    );
    expect(
      projectColumns.map((row) => row['name']),
      containsAll(<String>[
        'color_value',
        'is_archived',
        'legacy_payload_json',
      ]),
    );

    expect(
      tables.map((row) => row['name']),
      containsAll(<String>[
        'tasks',
        'follow_ups',
        'projects',
        'project_items',
        'tags',
        'task_tags',
        'checklist_items',
        'task_people',
        'person_directory_exclusions',
      ]),
    );

    final foreignKeys = await database.runSelect(
      'PRAGMA foreign_keys',
      const [],
    );
    expect(foreignKeys.single['foreign_keys'], 1);
  });


  test('v8 to v9 hierarchy migration preserves legacy rows and classifies ambiguous links', () async {
    // Raw fixture SQL must run only after the Drift executor has been opened.
    await database.ensureOpen(G1DriftSchema());
    await database.runCustom('PRAGMA foreign_keys = ON');
    await database.runCustom('''
      CREATE TABLE tasks (
        id TEXT NOT NULL PRIMARY KEY, storage_ordinal INTEGER NOT NULL DEFAULT 0,
        title TEXT NOT NULL, description TEXT NOT NULL, created_at TEXT NULL,
        updated_at TEXT NULL, due_date TEXT NULL, follow_up_enabled INTEGER NOT NULL,
        follow_up_date TEXT NULL, category TEXT NULL, notebook_kind TEXT NULL,
        reminder_date TEXT NULL, priority TEXT NOT NULL, archived INTEGER NOT NULL,
        trashed INTEGER NOT NULL, completed INTEGER NOT NULL, recurrence_json TEXT NULL
      )
    ''');
    await database.runCustom('CREATE TABLE projects (id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL, color_value INTEGER NOT NULL DEFAULT 4283059371, is_archived INTEGER NOT NULL DEFAULT 0, legacy_payload_json TEXT NULL)');
    await database.runCustom('CREATE TABLE project_items (project_id TEXT NOT NULL, task_id TEXT NOT NULL, ordinal INTEGER NOT NULL, PRIMARY KEY(project_id, task_id))');
    await database.runCustom('CREATE TABLE taxonomy_categories (name TEXT NOT NULL PRIMARY KEY, created_at TEXT NOT NULL)');
    await database.runCustom('CREATE TABLE arvin_storage_meta (key TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL)');
    await database.runCustom("INSERT INTO projects (id, name) VALUES ('project-a', 'پروژه الف'), ('project-b', 'پروژه ب')");
    await database.runCustom("INSERT INTO tasks (id, title, description, follow_up_enabled, category, priority, archived, trashed, completed) VALUES ('task-single', 'تک‌پروژه', '', 0, NULL, 'none', 0, 0, 0), ('task-multi', 'چندپروژه', '', 0, NULL, 'none', 0, 0, 0), ('task-category', 'دسته مستقل', '', 0, 'شخصی', 'none', 0, 0, 0), ('task-ambiguous-category', 'دسته مبهم', '', 0, 'کاری', 'none', 0, 0, 0)");
    await database.runCustom("INSERT INTO project_items (project_id, task_id, ordinal) VALUES ('project-a', 'task-single', 0), ('project-a', 'task-multi', 0), ('project-b', 'task-multi', 1), ('project-a', 'task-ambiguous-category', 0)");
    await database.runCustom("INSERT INTO taxonomy_categories (name, created_at) VALUES ('قدیمی', '2026-01-01T00:00:00Z')");
    await G1DriftSchema.install(database);

    final schemaVersion = await database.runSelect('PRAGMA user_version', const []);
    expect(schemaVersion.single.values.first, 9);
    final single = await database.runSelect("SELECT project_id, category_id, category FROM tasks WHERE id = 'task-single'", const []);
    expect(single.single['project_id'], 'project-a');
    expect(single.single['category_id'], isNull);

    final multi = await database.runSelect("SELECT project_id FROM tasks WHERE id = 'task-multi'", const []);
    expect(multi.single['project_id'], isNull);
    final ambiguousCategory = await database.runSelect("SELECT project_id, category_id, category FROM tasks WHERE id = 'task-ambiguous-category'", const []);
    expect(ambiguousCategory.single['project_id'], 'project-a');
    expect(ambiguousCategory.single['category'], 'کاری');
    final legacyCategoryIdentity = await database.runSelect(
      "SELECT id FROM categories WHERE legacy_name = 'کاری'",
      const [],
    );
    expect(legacyCategoryIdentity, hasLength(1));
    expect(ambiguousCategory.single['category_id'], legacyCategoryIdentity.single['id']);
    // The direct Task assignment is preserved without guessing a separate
    // Project↔Category membership.
    final inferredProjectCategories = await database.runSelect(
      'SELECT project_id, category_id FROM project_categories',
      const [],
    );
    expect(inferredProjectCategories, isEmpty);

    final standaloneCategory = await database.runSelect("SELECT category_id, category FROM tasks WHERE id = 'task-category'", const []);
    expect(standaloneCategory.single['category_id'], isNotNull);
    expect(standaloneCategory.single['category'], 'شخصی');

    final exceptions = await database.runSelect('SELECT code FROM arvin_migration_exceptions ORDER BY code', const []);
    expect(exceptions.map((row) => row['code']), containsAll([
      'TASK_MULTIPLE_LEGACY_PROJECTS',
      'TASK_PROJECT_CATEGORY_EDGE_UNRESOLVED',
    ]));
    final sourceMemberships = await database.runSelect('SELECT task_id FROM project_items ORDER BY task_id, project_id', const []);
    expect(sourceMemberships, hasLength(4));
    final categoryCatalog = await database.runSelect('SELECT name FROM taxonomy_categories WHERE name = ?', const ['قدیمی']);
    expect(categoryCatalog, hasLength(1));
  });

  test('v9 repairs independent Task Category assignments atomically and retries', () async {
    await G1DriftSchema.install(database);
    await database.runCustom(
      "DELETE FROM arvin_storage_meta WHERE key = 'rev10_task_category_assignment_v1'",
    );
    await database.runCustom(
      "INSERT INTO projects (id, name) VALUES ('project-a', 'پروژه الف')",
    );
    await database.runCustom('''
      INSERT INTO categories
        (id, name, legacy_name, is_archived, created_at, updated_at)
      VALUES ('category-a', 'کاری', 'کاری', 0,
        '2026-01-01T00:00:00Z', '2026-01-01T00:00:00Z')
    ''');
    await database.runCustom('''
      INSERT INTO tasks
        (id, title, description, follow_up_enabled, category, priority,
         archived, trashed, completed, project_id, category_id)
      VALUES ('task-a', 'کار دسته‌دار', '', 0, 'کاری', 'none',
        0, 0, 0, 'project-a', NULL)
    ''');
    await database.runCustom('''
      INSERT INTO project_items (project_id, task_id, ordinal)
      VALUES ('project-a', 'task-a', 0)
    ''');

    await G1Rev10HierarchyV9Migration(
      failureInjector: (stage) {
        if (stage == 'after_task_category_assignment_repair') {
          throw StateError('injected Task Category repair failure');
        }
      },
    ).migrate(database).catchError((_) {});

    final rolledBack = await database.runSelect(
      "SELECT category_id FROM tasks WHERE id = 'task-a'",
      const [],
    );
    expect(rolledBack.single['category_id'], isNull);
    final missingRepairMarker = await database.runSelect(
      "SELECT value FROM arvin_storage_meta WHERE key = 'rev10_task_category_assignment_v1'",
      const [],
    );
    expect(missingRepairMarker, isEmpty);

    await G1Rev10HierarchyV9Migration().migrate(database);
    final repaired = await database.runSelect(
      "SELECT project_id, category_id FROM tasks WHERE id = 'task-a'",
      const [],
    );
    expect(repaired.single['project_id'], 'project-a');
    expect(repaired.single['category_id'], 'category-a');
    final projectCategoryLinks = await database.runSelect(
      'SELECT project_id, category_id FROM project_categories',
      const [],
    );
    expect(projectCategoryLinks, isEmpty);
    final repairMarker = await database.runSelect(
      "SELECT value FROM arvin_storage_meta WHERE key = 'rev10_task_category_assignment_v1'",
      const [],
    );
    expect(repairMarker.single['value'], '1');
  });

  test('v8 to v9 migration rolls back atomically and can be retried', () async {
    await G1DriftSchema.install(database, failureInjector: (stage) {
      if (stage == 'after_legacy_relationship_transfer') {
        throw StateError('injected v9 migration failure');
      }
    }).catchError((_) {});
    final marker = await database.runSelect(
      'SELECT value FROM arvin_storage_meta WHERE key = ?',
      const ['rev10_hierarchy_schema_version'],
    );
    expect(marker, isEmpty);
    final columns = await database.runSelect("PRAGMA table_info('tasks')", const []);
    expect(columns.map((row) => row['name']), isNot(contains('project_id')));

    await G1DriftSchema.install(database);
    final installed = await database.runSelect(
      'SELECT value FROM arvin_storage_meta WHERE key = ?',
      const ['rev10_hierarchy_schema_version'],
    );
    expect(installed.single['value'], '9');
    await G1DriftSchema.install(database);
    final duplicate = await database.runSelect(
      'SELECT value FROM arvin_storage_meta WHERE key = ?',
      const ['rev10_hierarchy_schema_version'],
    );
    expect(duplicate, hasLength(1));
  });

  test('coalesces concurrent schema installation on one executor', () async {
    final first = G1DriftSchema.install(database);
    final second = G1DriftSchema.install(database);
    final third = G1DriftSchema.install(database);
    expect(identical(first, second), isTrue);
    expect(identical(second, third), isTrue);
    await Future.wait(<Future<void>>[first, second, third]);

    final integrity = await database.runSelect('PRAGMA integrity_check', const []);
    expect(integrity.single.values.first, 'ok');

    final tables = await database.runSelect(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'tasks'",
      const [],
    );
    expect(tables, hasLength(1));
  });

  test('schema installation is idempotent', () async {
    await G1DriftSchema.install(database);
    await G1DriftSchema.install(database);

    final taskTable = await database.runSelect(
      "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = 'tasks'",
      const [],
    );
    expect(taskTable, hasLength(1));
  });

  test('follow-up ordering and relationship duplicates fail closed', () async {
    await G1DriftSchema.install(database);

    await database.runCustom(
      "INSERT INTO tasks "
      "(id, title, description, follow_up_enabled, priority, archived, trashed, completed) "
      "VALUES ('task-1', 'عنوان', '', 1, 'none', 0, 0, 0)",
    );

    await database.runCustom(
      "INSERT INTO follow_ups "
      "(id, task_id, date_time, note, completed, ordinal) "
      "VALUES ('fu-1', 'task-1', '2026-09-22T10:00:00Z', 'اول', 0, 0)",
    );

    await expectLater(
      database.runCustom(
        "INSERT INTO follow_ups "
        "(id, task_id, date_time, note, completed, ordinal) "
        "VALUES ('fu-2', 'task-1', '2026-09-22T11:00:00Z', 'تکراری', 0, 0)",
      ),
      throwsA(isA<Exception>()),
    );

    final ordered = await database.runSelect(
      'SELECT ordinal FROM follow_ups WHERE task_id = ? ORDER BY ordinal',
      <Object?>['task-1'],
    );
    expect(ordered.single['ordinal'], 0);
  });

  test('foreign-key references prevent orphan relationship rows', () async {
    await G1DriftSchema.install(database);

    await expectLater(
      database.runCustom(
        "INSERT INTO follow_ups "
        "(id, task_id, date_time, note, completed, ordinal) "
        "VALUES ('fu-orphan', 'missing', '2026-09-22T10:00:00Z', '', 0, 0)",
      ),
      throwsA(isA<Exception>()),
    );
  });
  test('upgrades an existing pre-taxonomy schema without losing task data', () async {
    await database.ensureOpen(G1DriftSchema());
    await database.runCustom("CREATE TABLE tasks (id TEXT NOT NULL PRIMARY KEY, storage_ordinal INTEGER NOT NULL DEFAULT 0, title TEXT NOT NULL, description TEXT NOT NULL, created_at TEXT NULL, updated_at TEXT NULL, due_date TEXT NULL, follow_up_enabled INTEGER NOT NULL, follow_up_date TEXT NULL, category TEXT NULL, notebook_kind TEXT NULL, reminder_date TEXT NULL, priority TEXT NOT NULL, archived INTEGER NOT NULL, trashed INTEGER NOT NULL, completed INTEGER NOT NULL, recurrence_json TEXT NULL)");
    await database.runCustom("INSERT INTO tasks (id, title, description, follow_up_enabled, priority, archived, trashed, completed) VALUES ('legacy-task', 'قدیمی', '', 0, 'none', 0, 0, 1)");
    await G1DriftSchema.install(database);
    final taxonomyTables = await database.runSelect("SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'taxonomy_categories'", const []);
    expect(taxonomyTables, hasLength(1));
    final tasks = await database.runSelect("SELECT id, title FROM tasks WHERE id = ?", <Object?>['legacy-task']);
    expect(tasks, hasLength(1));
    expect(tasks.single['title'], 'قدیمی');
    final columns = await database.runSelect("PRAGMA table_info('tasks')", const []);
    expect(columns.map((row) => row['name']), containsAll(<String>['legacy_payload_json', 'completed_at']));
    final migratedTask = await database.runSelect('SELECT completed, completed_at FROM tasks WHERE id = ?', <Object?>['legacy-task']);
    expect(migratedTask.single['completed'], 1);
    // A pre-timestamp completed task stays unknown; migration must not invent a time.
    expect(migratedTask.single['completed_at'], isNull);
  });

  test('file-backed Main v7 database migrates to v9 and preserves data after reopen', () async {
    final directory = await Directory.systemTemp.createTemp('arvin-main-v7-file-');
    final file = File('${directory.path}/arvin-main-v7.sqlite');
    NativeDatabase? fileDatabase;
    try {
      fileDatabase = NativeDatabase(file);
      // Open only the executor. The fixture below intentionally creates the
      // exact protected Main v7 table shape; do not install the current v9
      // schema before exercising the migration under test.
      await fileDatabase.ensureOpen(G1DriftSchema());
      await fileDatabase.runCustom('PRAGMA foreign_keys = ON');
      final v7Statements = <String>[
        '''CREATE TABLE tasks (
          id TEXT NOT NULL PRIMARY KEY, storage_ordinal INTEGER NOT NULL DEFAULT 0,
          title TEXT NOT NULL, description TEXT NOT NULL, created_at TEXT NULL,
          updated_at TEXT NULL, due_date TEXT NULL, follow_up_enabled INTEGER NOT NULL,
          follow_up_date TEXT NULL, category TEXT NULL, notebook_kind TEXT NULL,
          reminder_date TEXT NULL, priority TEXT NOT NULL, archived INTEGER NOT NULL,
          trashed INTEGER NOT NULL, completed INTEGER NOT NULL, completed_at TEXT NULL,
          recurrence_json TEXT NULL, legacy_payload_json TEXT NULL
        )''',
        '''CREATE TABLE follow_ups (
          id TEXT NOT NULL PRIMARY KEY, task_id TEXT NOT NULL REFERENCES tasks(id),
          date_time TEXT NOT NULL, title TEXT NULL, note TEXT NOT NULL, result TEXT NULL,
          reminder_date TEXT NULL, next_follow_up TEXT NULL, completed INTEGER NOT NULL,
          waiting_for_response INTEGER NOT NULL DEFAULT 0,
          ordinal INTEGER NOT NULL, UNIQUE (task_id, ordinal)
        )''',
        '''CREATE TABLE projects (
          id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL,
          color_value INTEGER NOT NULL DEFAULT 4283059371,
          is_archived INTEGER NOT NULL DEFAULT 0, legacy_payload_json TEXT NULL
        )''',
        '''CREATE TABLE project_items (
          project_id TEXT NOT NULL REFERENCES projects(id),
          task_id TEXT NOT NULL REFERENCES tasks(id), ordinal INTEGER NOT NULL,
          PRIMARY KEY (project_id, task_id)
        )''',
        '''CREATE TABLE taxonomy_categories (
          name TEXT NOT NULL PRIMARY KEY, created_at TEXT NOT NULL
        )''',
        '''CREATE TABLE tags (
          id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL
        )''',
        '''CREATE TABLE task_tags (
          task_id TEXT NOT NULL REFERENCES tasks(id),
          tag_id TEXT NOT NULL REFERENCES tags(id), ordinal INTEGER NOT NULL,
          PRIMARY KEY (task_id, tag_id)
        )''',
        '''CREATE TABLE checklist_items (
          task_id TEXT NOT NULL REFERENCES tasks(id), ordinal INTEGER NOT NULL,
          value TEXT NOT NULL, PRIMARY KEY (task_id, ordinal)
        )''',
        '''CREATE TABLE task_people (
          task_id TEXT NOT NULL REFERENCES tasks(id), person_id TEXT NOT NULL,
          person_json TEXT NOT NULL, ordinal INTEGER NOT NULL,
          PRIMARY KEY (task_id, person_id)
        )''',
        '''CREATE TABLE people (
          id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL,
          created_at TEXT NOT NULL, updated_at TEXT NOT NULL
        )''',
        '''CREATE TABLE follow_up_people (
          follow_up_id TEXT NOT NULL REFERENCES follow_ups(id),
          person_id TEXT NOT NULL, ordinal INTEGER NOT NULL,
          PRIMARY KEY (follow_up_id, person_id)
        )''',
        '''CREATE TABLE arvin_storage_meta (
          key TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL
        )''',
      ];
      for (final statement in v7Statements) {
        await fileDatabase.runCustom(statement);
      }

      await fileDatabase.runCustom(
        '''INSERT INTO tasks (
          id, storage_ordinal, title, description, follow_up_enabled,
          category, priority, archived, trashed, completed, legacy_payload_json
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
        <Object?>[
          'task-v7-001', 7, 'کار تاریخی', 'شرح تاریخی', 1,
          'شخصی', 'high', 0, 0, 1,
          '{"unknownTaskField":{"source":"main-v7","revision":4}}',
        ],
      );
      await fileDatabase.runCustom(
        '''INSERT INTO projects (id, name, legacy_payload_json)
           VALUES (?, ?, ?)''',
        <Object?>[
          'project-v7-001', 'پروژه تاریخی',
          '{"unknownProjectField":"preserve-me"}',
        ],
      );
      await fileDatabase.runCustom(
        'INSERT INTO project_items (project_id, task_id, ordinal) VALUES (?, ?, ?)',
        <Object?>['project-v7-001', 'task-v7-001', 3],
      );
      await fileDatabase.runCustom(
        '''INSERT INTO follow_ups (
          id, task_id, date_time, title, note, result, completed, ordinal
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)''',
        <Object?>[
          'follow-up-v7-001', 'task-v7-001',
          '2026-10-01T09:30:00.000Z', 'تماس تاریخی',
          'پیگیری تاریخی', 'منتظر پاسخ', 0, 2,
        ],
      );
      await fileDatabase.runCustom(
        'INSERT INTO tags (id, name) VALUES (?, ?)',
        <Object?>['tag-v7-001', 'برچسب تاریخی'],
      );
      await fileDatabase.runCustom(
        'INSERT INTO task_tags (task_id, tag_id, ordinal) VALUES (?, ?, ?)',
        <Object?>['task-v7-001', 'tag-v7-001', 1],
      );
      await fileDatabase.runCustom(
        'INSERT INTO checklist_items (task_id, ordinal, value) VALUES (?, ?, ?)',
        <Object?>['task-v7-001', 0, 'چک‌لیست تاریخی'],
      );
      await fileDatabase.runCustom(
        'INSERT INTO task_people (task_id, person_id, person_json, ordinal) VALUES (?, ?, ?, ?)',
        <Object?>[
          'task-v7-001', 'person-v7-001',
          '{"id":"person-v7-001","displayName":"مخاطب تاریخی","futurePersonField":"keep"}',
          0,
        ],
      );
      await fileDatabase.runCustom(
        'INSERT INTO people (id, name, created_at, updated_at) VALUES (?, ?, ?, ?)',
        <Object?>[
          'person-v7-001', 'نام قدیمی',
          '2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z',
        ],
      );
      await fileDatabase.runCustom(
        'INSERT INTO follow_up_people (follow_up_id, person_id, ordinal) VALUES (?, ?, ?)',
        <Object?>['follow-up-v7-001', 'person-v7-001', 0],
      );
      await fileDatabase.runCustom(
        'INSERT INTO taxonomy_categories (name, created_at) VALUES (?, ?)',
        <Object?>['شخصی', '2026-01-01T00:00:00.000Z'],
      );

      // The database is still Main v7 here: it has no Center hierarchy,
      // Task foreign-key dimensions, or v8 extension_json column.
      final beforeColumns = await fileDatabase.runSelect(
        "PRAGMA table_info('tasks')",
        const [],
      );
      expect(beforeColumns.map((row) => row['name']), isNot(contains('center_id')));
      final beforeFollowUpColumns = await fileDatabase.runSelect(
        "PRAGMA table_info('follow_ups')",
        const [],
      );
      expect(beforeFollowUpColumns.map((row) => row['name']), isNot(contains('extension_json')));

      await fileDatabase.close();
      fileDatabase = null;

      // Reopen the real v7 file through the canonical v7→v8→v9 installer.
      fileDatabase = NativeDatabase(file);
      await G1DriftSchema.install(fileDatabase);
      await G1DriftSchema.install(fileDatabase);

      final schemaVersion = await fileDatabase.runSelect('PRAGMA user_version', const []);
      expect(schemaVersion.single.values.first, 9);
      final v8Marker = await fileDatabase.runSelect(
        'SELECT value FROM arvin_storage_meta WHERE key = ?',
        const [G1MainV7ToV8Migration.markerKey],
      );
      expect(v8Marker.single['value'], '8');
      final v9Marker = await fileDatabase.runSelect(
        'SELECT value FROM arvin_storage_meta WHERE key = ?',
        const [G1Rev10HierarchyV9Migration.markerKey],
      );
      expect(v9Marker.single['value'], '9');

      final taskRows = await fileDatabase.runSelect(
        '''SELECT id, title, storage_ordinal, legacy_payload_json,
                  project_id, category_id
           FROM tasks WHERE id = ?''',
        const <Object?>['task-v7-001'],
      );
      expect(taskRows, hasLength(1));
      expect(taskRows.single['title'], 'کار تاریخی');
      expect(taskRows.single['storage_ordinal'], 7);
      expect(taskRows.single['project_id'], 'project-v7-001');
      expect(taskRows.single['category_id'], isNotNull);
      expect(
        taskRows.single['legacy_payload_json'],
        '{"unknownTaskField":{"source":"main-v7","revision":4}}',
      );

      final projectRows = await fileDatabase.runSelect(
        'SELECT id, legacy_payload_json, legacy_center_id FROM projects WHERE id = ?',
        const <Object?>['project-v7-001'],
      );
      expect(projectRows, hasLength(1));
      expect(projectRows.single['legacy_payload_json'], '{"unknownProjectField":"preserve-me"}');
      expect(projectRows.single['legacy_center_id'], isNull);

      final membershipRows = await fileDatabase.runSelect(
        'SELECT ordinal FROM project_items WHERE project_id = ? AND task_id = ?',
        const <Object?>['project-v7-001', 'task-v7-001'],
      );
      expect(membershipRows, hasLength(1));
      expect(membershipRows.single['ordinal'], 3);

      final followUpRows = await fileDatabase.runSelect(
        'SELECT id, note, result, ordinal, extension_json FROM follow_ups WHERE task_id = ?',
        const <Object?>['task-v7-001'],
      );
      expect(followUpRows, hasLength(1));
      expect(followUpRows.single['id'], 'follow-up-v7-001');
      expect(followUpRows.single['note'], 'پیگیری تاریخی');
      expect(followUpRows.single['result'], 'منتظر پاسخ');
      expect(followUpRows.single['ordinal'], 2);
      expect(followUpRows.single['extension_json'], isNull);

      final checklistRows = await fileDatabase.runSelect(
        'SELECT value, ordinal FROM checklist_items WHERE task_id = ? ORDER BY ordinal',
        const <Object?>['task-v7-001'],
      );
      expect(checklistRows.map((row) => row['value']), ['چک‌لیست تاریخی']);

      final tagRows = await fileDatabase.runSelect(
        '''SELECT tags.id, tags.name, task_tags.ordinal
           FROM tags JOIN task_tags ON task_tags.tag_id = tags.id
           WHERE task_tags.task_id = ?''',
        const <Object?>['task-v7-001'],
      );
      expect(tagRows, hasLength(1));
      expect(tagRows.single['id'], 'tag-v7-001');
      expect(tagRows.single['name'], 'برچسب تاریخی');
      expect(tagRows.single['ordinal'], 1);

      final taskPeople = await fileDatabase.runSelect(
        'SELECT person_id, person_json FROM task_people WHERE task_id = ?',
        const <Object?>['task-v7-001'],
      );
      expect(taskPeople, hasLength(1));
      expect(
        taskPeople.single['person_json'],
        '{"id":"person-v7-001","displayName":"مخاطب تاریخی","futurePersonField":"keep"}',
      );
      final people = await fileDatabase.runSelect(
        'SELECT id, name, created_at FROM people WHERE id = ?',
        const <Object?>['person-v7-001'],
      );
      expect(people.single['name'], 'مخاطب تاریخی');
      expect(people.single['created_at'], '2026-01-01T00:00:00.000Z');

      final followUpPeople = await fileDatabase.runSelect(
        'SELECT follow_up_id, person_id, ordinal FROM follow_up_people WHERE follow_up_id = ?',
        const <Object?>['follow-up-v7-001'],
      );
      expect(followUpPeople, hasLength(1));
      expect(followUpPeople.single['person_id'], 'person-v7-001');
      expect(followUpPeople.single['ordinal'], 0);

      final projectCategoryLinks = await fileDatabase.runSelect(
        'SELECT project_id, category_id FROM project_categories',
        const [],
      );
      expect(projectCategoryLinks, isEmpty);

      final integrity = await fileDatabase.runSelect('PRAGMA integrity_check', const []);
      expect(integrity.single.values.first, 'ok');
      final foreignKeyViolations = await fileDatabase.runSelect(
        'PRAGMA foreign_key_check',
        const [],
      );
      expect(foreignKeyViolations, isEmpty);
    } finally {
      await fileDatabase?.close();
      await directory.delete(recursive: true);
    }
  });

}
