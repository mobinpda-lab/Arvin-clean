import 'package:arvin/arvin_colors.dart';
import 'package:arvin/models/goal_project.dart';
import 'package:arvin/projects_launcher.dart';
import 'package:arvin/services/project_plan_codec.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/services/project_category_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late NativeDatabase database;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  setUp(() {
    database = NativeDatabase.memory();
  });

  tearDown(() async => database.close());

  testWidgets('loads persisted Projects and saves lifecycle changes', (tester) async {
    final store = ProjectStore(
      codec: const ProjectPlanCodec(),
      executor: database,
    );
    await store.save([
      ProjectPlan(
        id: 'existing',
        title: 'پروژه موجود',
        colorValue: 0xFF27AE60,
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(home: ProjectsLauncher(
        store: store,
        taskStore: TaskStore(executor: database),
        projectCategoryStore: ProjectCategoryStore(executor: database),
      )),
    );
    await tester.pumpAndSettle();

    expect(find.text('پروژه موجود'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('projects-add')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('project-title-input')),
      'پروژه جدید',
    );
    await tester.tap(find.byKey(const ValueKey('project-dialog-save')));
    await tester.pumpAndSettle();

    var restored = await store.load();
    expect(
      restored.map((project) => project.title),
      containsAll(['پروژه موجود', 'پروژه جدید']),
    );

    // Rename and recolor the newly created Project through the same Settings
    // launcher path, then verify the committed values in canonical storage.
    await tester.tap(find.byTooltip('ویرایش').at(1));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('project-title-input')),
      'پروژه ویرایش‌شده',
    );
    await tester.tap(
      find.byKey(
        ValueKey('project-color-${ArvinColors.project.toARGB32()}'),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('project-dialog-save')));
    await tester.pumpAndSettle();

    restored = await store.load();
    final edited = restored.singleWhere((project) => project.title == 'پروژه ویرایش‌شده');
    expect(edited.colorValue, ArvinColors.project.toARGB32());

    // Reopen the management surface to prove it reads the durable state,
    // rather than merely retaining the previous widget's in-memory list.
    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    await tester.pumpWidget(MaterialApp(home: ProjectsLauncher(
      store: store,
      taskStore: TaskStore(executor: database),
      projectCategoryStore: ProjectCategoryStore(executor: database),
    )));
    await tester.pumpAndSettle();
    expect(find.text('پروژه ویرایش‌شده'), findsOneWidget);
  });
  testWidgets('new Project and selected Category links persist atomically',
      (tester) async {
    final projectStore = ProjectStore(executor: database);
    final taskStore = TaskStore(executor: database);
    final categoryLinks = ProjectCategoryStore(executor: database);
    await taskStore.createCategory('دسته انتخابی');
    final category = (await taskStore.loadCategoryOptions()).single;

    await tester.pumpWidget(MaterialApp(
      home: ProjectsLauncher(
        store: projectStore,
        taskStore: taskStore,
        projectCategoryStore: categoryLinks,
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('projects-add')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('project-title-input')),
      'پروژه با دسته',
    );
    await tester.tap(find.byKey(ValueKey('project-category-${category.id}')));
    await tester.tap(find.byKey(const ValueKey('project-dialog-save')));
    await tester.pumpAndSettle();

    final saved = (await projectStore.load()).single;
    expect(saved.title, 'پروژه با دسته');
    expect(await categoryLinks.categoryIdsForProject(saved.id), <String>[category.id]);
    expect(await categoryLinks.projectIdsForCategory(category.id), <String>[saved.id]);
  });

  testWidgets('Project editor and existing Category manager share the same links',
      (tester) async {
    final projectStore = ProjectStore(executor: database);
    final taskStore = TaskStore(executor: database);
    final categoryLinks = ProjectCategoryStore(executor: database);
    await taskStore.createCategory('دسته روزانه');
    final category = (await taskStore.loadCategoryOptions()).single;
    await projectStore.save([
      ProjectPlan(id: 'daily-project', title: 'پروژه روزانه'),
    ]);
    await categoryLinks.linkCategory('daily-project', category.id);

    await tester.pumpWidget(MaterialApp(
      home: ProjectsLauncher(
        store: projectStore,
        taskStore: taskStore,
        projectCategoryStore: categoryLinks,
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('project-edit-daily-project')));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('project-category-${category.id}')), findsOneWidget);
    await tester.tap(find.byKey(ValueKey('project-category-${category.id}')));
    await tester.tap(find.byKey(const ValueKey('project-dialog-save')));
    await tester.pumpAndSettle();
    expect(await categoryLinks.projectIdsForCategory(category.id), isEmpty);

    await tester.tap(find.byKey(const ValueKey('projects-manage-categories')));
    await tester.pumpAndSettle();
    expect(find.text('دسته‌ها و برچسب‌ها'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('taxonomy-category-links-دسته روزانه')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('taxonomy-category-project-daily-project')),
    );
    await tester.tap(
      find.byKey(const ValueKey('taxonomy-category-projects-save')),
    );
    await tester.pumpAndSettle();

    expect(
      await categoryLinks.projectIdsForCategory(category.id),
      ['daily-project'],
    );
    expect((await projectStore.load()).single.id, 'daily-project');
  });

}
