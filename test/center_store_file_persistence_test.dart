import 'dart:io';

import 'package:arvin/models/center.dart';
import 'package:arvin/models/goal_project.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/services/center_store.dart';
import 'package:arvin/services/g1_drift_schema.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/task_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Center deletion preserves and reports linked Project and Task records',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final directory =
        await Directory.systemTemp.createTemp('arvin-center-delete-guard-');
    final file = File('${directory.path}/center-delete-guard.sqlite');
    NativeDatabase? database;

    try {
      database = NativeDatabase(file);
      final projects = ProjectStore(executor: database);
      final centers = CenterStore(executor: database);
      final tasks = TaskStore(executor: database);

      await projects.save(<ProjectPlan>[
        ProjectPlan(id: 'delete-guard-project', title: 'پروژه محفوظ'),
      ]);
      await centers.create(id: 'delete-guard-center', name: 'مرکز محفوظ');
      await centers.linkProject('delete-guard-center', 'delete-guard-project');
      await tasks.save(<Task>[
        Task(
          id: 'delete-guard-task',
          title: 'کار محفوظ',
          centerId: 'delete-guard-center',
          projectId: 'delete-guard-project',
        ),
      ]);

      await expectLater(
        centers.delete('delete-guard-center'),
        throwsA(
          isA<CenterDeleteBlocked>()
              .having((error) => error.centerId, 'centerId', 'delete-guard-center')
              .having((error) => error.projectCount, 'projectCount', 1)
              .having((error) => error.taskCount, 'taskCount', 1),
        ),
      );

      expect(await centers.findById('delete-guard-center'), isNotNull);
      expect(
        await centers.projectIdsForCenter('delete-guard-center'),
        <String>['delete-guard-project'],
      );
      expect(
        (await tasks.load()).single.centerId,
        'delete-guard-center',
      );
      expect(
        (await projects.load()).single.id,
        'delete-guard-project',
      );

      // Explicitly unlink, then delete only the Center. The Task and Project
      // endpoints must remain intact after the guarded deletion succeeds.
      await tasks.save(<Task>[
        Task(
          id: 'delete-guard-task',
          title: 'کار محفوظ',
          projectId: 'delete-guard-project',
        ),
      ]);
      await centers.unlinkProject('delete-guard-center', 'delete-guard-project');
      await centers.delete('delete-guard-center');

      expect(await centers.findById('delete-guard-center'), isNull);
      expect((await tasks.load()).single.title, 'کار محفوظ');
      expect((await tasks.load()).single.centerId, isNull);
      expect((await projects.load()).single.id, 'delete-guard-project');

      final integrity = await database.runSelect(
        'PRAGMA integrity_check',
        const <Object?>[],
      );
      expect(integrity.single['integrity_check'], 'ok');
      expect(
        await database.runSelect(
          'PRAGMA foreign_key_check',
          const <Object?>[],
        ),
        isEmpty,
      );
    } finally {
      await database?.close();
      await directory.delete(recursive: true);
    }
  });

  test('concurrent Center and Project loads share one file-backed executor safely',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final directory =
        await Directory.systemTemp.createTemp('arvin-center-concurrent-init-');
    final file = File('${directory.path}/center-concurrent.sqlite');
    final database = NativeDatabase(file);

    try {
      final centerA = CenterStore(executor: database);
      final centerB = CenterStore(executor: database);
      final projectStore = ProjectStore(executor: database);

      final results = await Future.wait<Object>([
        centerA.load(),
        centerB.load(),
        projectStore.load(),
      ]);
      expect(results[0], isEmpty);
      expect(results[1], isEmpty);
      expect(results[2], isEmpty);

      final created = await centerA.create(
        id: 'concurrent-center',
        name: 'مرکز هم‌زمان',
      );
      expect((await centerB.findById(created.id))?.name, 'مرکز هم‌زمان');
    } finally {
      await database.close();
      await directory.delete(recursive: true);
    }
  });

  test('Center CRUD, M2M links and archive state survive SQLite close/reopen',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final directory =
        await Directory.systemTemp.createTemp('arvin-center-store-');
    final file = File('${directory.path}/center-store.sqlite');
    NativeDatabase? database;

    try {
      database = NativeDatabase(file);
      final projects = ProjectStore(executor: database);
      await projects.save(<ProjectPlan>[
        ProjectPlan(id: 'center-store-project-a', title: 'پروژه الف'),
        ProjectPlan(id: 'center-store-project-b', title: 'پروژه ب'),
      ]);

      final centers = CenterStore(executor: database);
      final centerA = await centers.create(id: 'center-a', name: 'مرکز الف');
      final centerB = await centers.create(id: 'center-b', name: 'مرکز ب');
      expect(centerA.name, 'مرکز الف');
      expect(centerB.name, 'مرکز ب');

      await centers.linkProject('center-a', 'center-store-project-a');
      await centers.linkProject('center-a', 'center-store-project-b');
      await centers.linkProject('center-b', 'center-store-project-a');
      await centers.linkProject('center-a', 'center-store-project-a');

      expect(
        await centers.projectIdsForCenter('center-a'),
        <String>['center-store-project-a', 'center-store-project-b'],
      );
      expect(
        await centers.centerIdsForProject('center-store-project-a'),
        <String>['center-a', 'center-b'],
      );

      await centers.rename('center-a', 'مرکز الف ویرایش‌شده');
      await centers.archive('center-b');
      expect(
        (await centers.load(includeArchived: false)).map((item) => item.id),
        <String>['center-a'],
      );
      expect(
        (await centers.search('  الف  ')).map((item) => item.id),
        <String>['center-a'],
      );
      expect(
        (await centers.search('مرکز')).map((item) => item.id),
        <String>['center-a'],
      );
      expect(
        (await centers.search('مرکز', includeArchived: true))
            .map((item) => item.id),
        <String>['center-a', 'center-b'],
      );
      expect(await centers.search('مرکز ناموجود'), isEmpty);
      await centers.restore('center-b');

      await expectLater(
        centers.delete('center-a'),
        throwsA(isA<CenterDeleteBlocked>()),
      );

      await database.close();
      database = null;
      expect(file.existsSync(), isTrue);
      expect(await file.length(), greaterThan(0));

      database = NativeDatabase(file);
      final reopened = CenterStore(executor: database);
      final loaded = await reopened.load();
      expect(loaded, hasLength(2));
      final restoredA = loaded.singleWhere((item) => item.id == 'center-a');
      expect(restoredA.name, 'مرکز الف ویرایش‌شده');
      expect(restoredA.isArchived, isFalse);
      expect(
        await reopened.projectIdsForCenter('center-a'),
        <String>['center-store-project-a', 'center-store-project-b'],
      );
      expect(
        await reopened.centerIdsForProject('center-store-project-a'),
        <String>['center-a', 'center-b'],
      );

      await reopened.unlinkProject('center-a', 'center-store-project-b');
      expect(
        await reopened.projectIdsForCenter('center-a'),
        <String>['center-store-project-a'],
      );
      final reopenedProjects = ProjectStore(executor: database);
      expect(await reopenedProjects.load(), hasLength(2));

      await reopened.unlinkProject('center-a', 'center-store-project-a');
      await reopened.delete('center-a');
      expect(await reopened.findById('center-a'), isNull);
      expect(await reopened.findById('center-b'), isNotNull);
      expect(
        await reopened.centerIdsForProject('center-store-project-a'),
        <String>['center-b'],
      );

      final integrity = await database.runSelect(
        'PRAGMA integrity_check',
        const <Object?>[],
      );
      expect(integrity.single['integrity_check'], 'ok');
      final foreignKeys = await database.runSelect(
        'PRAGMA foreign_key_check',
        const <Object?>[],
      );
      expect(foreignKeys, isEmpty);
    } finally {
      await database?.close();
      await directory.delete(recursive: true);
    }
  });

  test('Center graph restore removes imported rows and reinstates the prior graph', () async {
    SharedPreferences.setMockInitialValues(<String,Object>{});final dir=await Directory.systemTemp.createTemp('arvin-center-graph-');final file=File('${dir.path}/graph.sqlite');NativeDatabase? db;
    try{db=NativeDatabase(file);final projects=ProjectStore(executor:db);await projects.save([ProjectPlan(id:'ga',title:'الف'),ProjectPlan(id:'gb',title:'ب')]);final store=CenterStore(executor:db);await store.create(id:'ca',name:'مرکز الف');await store.linkProject('ca','ga');final centers=await store.load();final links=await store.loadAllProjectLinks();await store.create(id:'new-center',name:'واردشده');await store.linkProject('new-center','gb');await store.restoreGraph(centers:centers,projectLinks:links);expect((await store.load()).map((c)=>c.id),['ca']);expect(await store.loadAllProjectLinks(),[{'centerId':'ca','projectId':'ga'}]);expect((await db.runSelect('PRAGMA integrity_check',const <Object?>[])).single['integrity_check'],'ok');expect(await db.runSelect('PRAGMA foreign_key_check',const <Object?>[]),isEmpty);}finally{await db?.close();await dir.delete(recursive:true);}
  });

  test('Center Project replacement is scoped and rolls back atomically',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final directory =
        await Directory.systemTemp.createTemp('arvin-center-replace-');
    final file = File('${directory.path}/center-replace.sqlite');
    NativeDatabase? database;

    try {
      database = NativeDatabase(file);
      // Open/install the canonical schema first; this also enables foreign keys.
      await G1DriftSchema.install(database);
      final projects = ProjectStore(executor: database);
      await projects.save(<ProjectPlan>[
        ProjectPlan(id: 'project-a', title: 'پروژه الف'),
        ProjectPlan(id: 'project-b', title: 'پروژه ب'),
      ]);

      final centers = CenterStore(executor: database);
      await centers.create(id: 'center-a', name: 'مرکز الف');
      await centers.create(id: 'center-b', name: 'مرکز ب');
      await centers.linkProject('center-a', 'project-a');
      await centers.linkProject('center-b', 'project-a');

      // A successful replacement must not mutate another Center's edges.
      await centers.replaceProjectLinks('center-a', <String>['project-b']);
      expect(await centers.projectIdsForCenter('center-a'), <String>['project-b']);
      expect(await centers.projectIdsForCenter('center-b'), <String>['project-a']);

      // The invalid second insert forces a failure after the old edges have
      // been deleted and the first new edge inserted. The transaction must
      // restore the original Center A edge and leave Center B untouched.
      await expectLater(
        centers.replaceProjectLinks(
          'center-a',
          <String>['project-a', 'missing-project'],
        ),
        throwsA(anything),
      );
      expect(await centers.projectIdsForCenter('center-a'), <String>['project-b']);
      expect(await centers.projectIdsForCenter('center-b'), <String>['project-a']);

      await database.close();
      database = NativeDatabase(file);
      final reopened = CenterStore(executor: database);
      expect(await reopened.projectIdsForCenter('center-a'), <String>['project-b']);
      expect(await reopened.projectIdsForCenter('center-b'), <String>['project-a']);
      expect(
        await database.runSelect('PRAGMA integrity_check', const <Object?>[]),
        isNotEmpty,
      );
      expect(
        await database.runSelect('PRAGMA foreign_key_check', const <Object?>[]),
        isEmpty,
      );
    } finally {
      await database?.close();
      await directory.delete(recursive: true);
    }
  });

  test('Center backup graph merge is atomic and preserves local-only relationships',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final database = NativeDatabase.memory();
    try {
      final projects = ProjectStore(executor: database);
      await projects.save(<ProjectPlan>[
        ProjectPlan(id: 'merge-project', title: 'پروژه موجود'),
      ]);
      final centers = CenterStore(executor: database);
      await centers.create(id: 'local-center', name: 'مرکز محلی');
      await centers.linkProject('local-center', 'merge-project');

      final importedCenter = Center(
        id: 'imported-center',
        name: 'مرکز واردشده',
        createdAt: DateTime.utc(2026, 11, 29),
        updatedAt: DateTime.utc(2026, 11, 29),
      );
      await centers.mergeGraph(
        centers: <Center>[importedCenter],
        projectLinks: const <Map<String, String>>[
          <String, String>{
            'centerId': 'imported-center',
            'projectId': 'merge-project',
          },
        ],
      );

      expect(
        (await centers.load()).map((center) => center.id).toSet(),
        <String>{'local-center', 'imported-center'},
      );
      expect(
        await centers.projectIdsForCenter('local-center'),
        <String>['merge-project'],
      );
      expect(
        await centers.projectIdsForCenter('imported-center'),
        <String>['merge-project'],
      );

      final invalidCenter = Center(
        id: 'must-rollback',
        name: 'نباید ذخیره شود',
        createdAt: DateTime.utc(2026, 11, 29),
        updatedAt: DateTime.utc(2026, 11, 29),
      );
      await expectLater(
        centers.mergeGraph(
          centers: <Center>[invalidCenter],
          projectLinks: const <Map<String, String>>[
            <String, String>{
              'centerId': 'must-rollback',
              'projectId': 'missing-project',
            },
          ],
        ),
        throwsA(anything),
      );
      expect(await centers.findById('must-rollback'), isNull);
      expect(
        (await centers.load()).map((center) => center.id).toSet(),
        <String>{'local-center', 'imported-center'},
      );
      expect(
        await centers.projectIdsForCenter('local-center'),
        <String>['merge-project'],
      );
      expect(
        await database.runSelect('PRAGMA foreign_key_check', const <Object?>[]),
        isEmpty,
      );
    } finally {
      await database.close();
    }
  });

}
