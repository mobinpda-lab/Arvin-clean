import 'package:arvin/models/center.dart' as domain;
import 'package:arvin/models/task.dart';
import 'package:arvin/services/center_store.dart';
import 'package:arvin/services/task_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await TaskStore.resetTestDatabase();
  });

  tearDown(() async {
    await CenterStore.resetTestDatabase();
  });

  test('CenterStore and TaskStore share one canonical SQLite test graph',
      () async {
    final timestamp = DateTime.utc(2026, 12, 1);
    final centers = CenterStore();
    final tasks = TaskStore();

    await centers.upsert(<domain.Center>[
      domain.Center(
        id: 'shared-center',
        name: 'مرکز مشترک',
        createdAt: timestamp,
        updatedAt: timestamp,
      ),
    ]);

    // This write is valid only when TaskStore sees the Center row created
    // through CenterStore on the same executor, as it does in production.
    await tasks.save(<Task>[
      Task(
        id: 'shared-center-task',
        title: 'کار وابسته به مرکز',
        centerId: 'shared-center',
      ),
    ]);

    expect((await centers.findById('shared-center'))?.name, 'مرکز مشترک');
    expect((await tasks.load()).single.centerId, 'shared-center');

    final integrity = await TaskStore.sharedTestExecutor.runSelect(
      'PRAGMA foreign_key_check',
      const <Object?>[],
    );
    expect(integrity, isEmpty);
  });
}
