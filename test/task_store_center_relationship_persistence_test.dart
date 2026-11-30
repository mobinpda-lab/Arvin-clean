import 'package:arvin/models/task.dart';
import 'package:arvin/services/center_store.dart';
import 'package:arvin/services/task_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('Task Center relationship round-trips through the canonical SQLite FK', () async {
    final database = NativeDatabase.memory();
    addTearDown(database.close);
    final centers = CenterStore(executor: database);
    final tasks = TaskStore(executor: database);

    await centers.create(id: 'center-canonical', name: 'مرکز اصلی');
    await tasks.save([
      Task(id: 'task-center', title: 'کار متصل به مرکز', centerId: 'center-canonical'),
    ]);

    final raw = await database.runSelect(
      'SELECT center_id FROM tasks WHERE id = ?',
      const <Object?>['task-center'],
    );
    expect(raw.single['center_id'], 'center-canonical');
    expect((await tasks.load()).single.centerId, 'center-canonical');

    final edited = (await tasks.load()).single..centerId = null;
    await tasks.save([edited]);

    final cleared = await database.runSelect(
      'SELECT center_id FROM tasks WHERE id = ?',
      const <Object?>['task-center'],
    );
    expect(cleared.single['center_id'], isNull);
    expect((await tasks.load()).single.centerId, isNull);
  });

  test('unresolved legacy Task Center identity is preserved without a dangling SQL FK', () async {
    final database = NativeDatabase.memory();
    addTearDown(database.close);
    final tasks = TaskStore(executor: database);

    await tasks.save([
      Task(id: 'task-legacy-center', title: 'کار قدیمی', centerId: 'legacy-center-not-found'),
    ]);

    final raw = await database.runSelect(
      'SELECT center_id FROM tasks WHERE id = ?',
      const <Object?>['task-legacy-center'],
    );
    expect(raw.single['center_id'], isNull);
    expect((await tasks.load()).single.centerId, 'legacy-center-not-found');
  });
}
