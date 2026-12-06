import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arvin/services/wave2_product_fast_track.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/task_project_assignment_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Wave 2 project creation delegates to the injected canonical assignment service', () async {
    final database = NativeDatabase.memory();
    addTearDown(database.close);
    final store = ProjectStore(executor: database);
    final assignment = TaskProjectAssignmentService(store: store);
    final coordinator = Wave2ProductFastTrack(assignmentService: assignment);

    final createdId = await coordinator.createProject('  پروژه واحد  ');

    final projects = await store.load();
    expect(projects, hasLength(1));
    expect(projects.single.id, createdId);
    expect(projects.single.title, 'پروژه واحد');
  });

  test('Wave 2 coordinator prepares the canonical editor context', () async {
    final coordinator = Wave2ProductFastTrack();
    final context = await coordinator.prepareEditor(tasks: const []);

    expect(context.projects, isEmpty);
    expect(context.knownCategories, isEmpty);
    expect(context.selectedProjectId, isNull);
  });
}
