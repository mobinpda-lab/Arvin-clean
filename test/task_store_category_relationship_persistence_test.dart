import 'package:arvin/models/task.dart';
import 'package:arvin/models/goal_project.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/task_taxonomy_mutation_service.dart';
import 'package:arvin/services/task_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('Task category is persisted as the canonical Category relationship', () async {
    final database = NativeDatabase.memory();
    addTearDown(database.close);
    final store = TaskStore(executor: database);

    await store.createCategory('پیگیری');
    await store.save([
      Task(id: 'task-category', title: 'تماس با مشتری', category: 'پیگیری'),
    ]);

    final categoryRows = await database.runSelect(
      'SELECT id, name FROM categories WHERE name = ?',
      const ['پیگیری'],
    );
    expect(categoryRows, hasLength(1));

    final taskRows = await database.runSelect(
      'SELECT category, category_id FROM tasks WHERE id = ?',
      const ['task-category'],
    );
    expect(taskRows, [
      {'category': 'پیگیری', 'category_id': categoryRows.single['id']},
    ]);
    expect(await store.loadCategories(), contains('پیگیری'));
    expect(await database.runSelect('PRAGMA foreign_key_check', const []), isEmpty);
  });

  test('Task save creates a canonical Category when legacy text is the only input', () async {
    final database = NativeDatabase.memory();
    addTearDown(database.close);
    final store = TaskStore(executor: database);

    await store.save([
      Task(id: 'task-legacy-category', title: 'کار قدیمی', category: 'بدون دسته'),
    ]);

    final categoryRows = await database.runSelect(
      'SELECT id, name FROM categories WHERE name = ?',
      const ['بدون دسته'],
    );
    expect(categoryRows, hasLength(1));
    final taskRows = await database.runSelect(
      'SELECT category_id FROM tasks WHERE id = ?',
      const ['task-legacy-category'],
    );
    expect(taskRows.single['category_id'], categoryRows.single['id']);
    expect(await database.runSelect('PRAGMA foreign_key_check', const []), isEmpty);
  });
  test('Category rename transfers Project links and deletion protects them', () async {
    final database = NativeDatabase.memory();
    addTearDown(database.close);
    final categories = TaskStore(executor: database);
    final projects = ProjectStore(executor: database);

    await categories.createCategory('قدیمی');
    final oldCategory = await database.runSelect(
      'SELECT id FROM categories WHERE name = ?',
      const ['قدیمی'],
    );
    final oldId = oldCategory.single['id'] as String;
    await projects.save([
      ProjectPlan(id: 'project-category', title: 'پروژه دسته', categoryIds: [oldId]),
    ]);
    await categories.save([
      Task(id: 'task-rename-category', title: 'کار', category: 'قدیمی'),
    ]);

    final renamedTask = (await categories.load()).single..category = 'جدید';
    await categories.renameCategoryAndTasks(
      [renamedTask],
      from: 'قدیمی',
      to: 'جدید',
    );

    final newCategory = await database.runSelect(
      'SELECT id FROM categories WHERE name = ?',
      const ['جدید'],
    );
    expect(newCategory, hasLength(1));
    final newId = newCategory.single['id'];
    expect(
      await database.runSelect(
        'SELECT category_id FROM tasks WHERE id = ?',
        const ['task-rename-category'],
      ),
      [{'category_id': newId}],
    );
    expect(
      await database.runSelect(
        'SELECT category_id FROM project_categories WHERE project_id = ?',
        const ['project-category'],
      ),
      [{'category_id': newId}],
    );
    expect(await database.runSelect('PRAGMA foreign_key_check', const []), isEmpty);

    await categories.save(const []);
    await expectLater(
      categories.deleteCategoryCatalog('جدید'),
      throwsA(isA<TaskTaxonomyDeleteBlocked>()),
    );
    await projects.removeCategoryRelationship('project-category', newId as String);
    await categories.deleteCategoryCatalog('جدید');
    expect(
      await database.runSelect('SELECT id FROM categories WHERE id = ?', [newId]),
      isEmpty,
    );
  });

}
