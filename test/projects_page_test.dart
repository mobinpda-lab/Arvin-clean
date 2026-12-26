import 'package:arvin/arvin_colors.dart';
import 'package:arvin/models/goal_project.dart';
import 'package:arvin/projects_page.dart';
import 'package:arvin/services/task_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'renders project cards, blocks referenced delete and supports archive',
      (tester) async {
    var changed = <ProjectPlan>[];
    final projects = [
      ProjectPlan(
        id: 'work',
        title: 'کاری',
        colorValue: 0xFF2F80ED,
        itemIds: const ['task-1'],
      ),
      ProjectPlan(id: 'personal', title: 'شخصی', colorValue: 0xFF27AE60),
    ];

    await tester.pumpWidget(MaterialApp(
      home: ProjectsPage(
        projects: projects,
        onChanged: (value) async { changed = value; },
      ),
    ));

    expect(find.text('پروژه‌ها'), findsOneWidget);
    expect(find.text('کاری'), findsOneWidget);
    expect(find.text('شخصی'), findsOneWidget);
    expect(find.text('1 مورد'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('project-delete-work')));
    await tester.pump();
    expect(find.textContaining('قابل حذف نیست'), findsOneWidget);
    expect(changed, isEmpty);

    await tester.tap(find.byKey(const ValueKey('project-archive-work')));
    await tester.pump();
    expect(changed.singleWhere((item) => item.id == 'work').isArchived, isTrue);
    expect(find.textContaining('بایگانی‌شده'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('project-archive-work')));
    await tester.pump();
    expect(changed.singleWhere((item) => item.id == 'work').isArchived, isFalse);

    await tester.tap(find.byKey(const ValueKey('project-delete-personal')));
    await tester.pump();
    expect(changed.map((item) => item.id), ['work']);
  });

  testWidgets('opens the selected Project timeline without changing Project data',
      (tester) async {
    ProjectPlan? opened;
    await tester.pumpWidget(MaterialApp(
      home: ProjectsPage(
        projects: [ProjectPlan(id: 'timeline-project', title: 'پروژه خط زمانی')],
        onChanged: (_) async {},
        onOpenTimeline: (project) async { opened = project; },
      ),
    ));
    await tester.tap(find.byKey(const ValueKey('project-open-timeline-timeline-project')));
    await tester.pump();
    expect(opened?.id, 'timeline-project');
    expect(opened?.title, 'پروژه خط زمانی');
  });

  testWidgets('blocks Project deletion while Category links remain', (tester) async {
    var changed = <ProjectPlan>[];
    await tester.pumpWidget(MaterialApp(
      home: ProjectsPage(
        projects: [ProjectPlan(id: 'linked', title: 'پروژه متصل')],
        categoryIdsByProject: const {'linked': ['category-a']},
        onChanged: (value) async { changed = value; },
      ),
    ));

    await tester.tap(find.byKey(const ValueKey('project-delete-linked')));
    await tester.pump();

    expect(changed, isEmpty);
    expect(find.textContaining('به دسته‌ها متصل است'), findsOneWidget);
  });

  testWidgets('can add a project with title and selected color', (tester) async {
    var changed = <ProjectPlan>[];

    await tester.pumpWidget(MaterialApp(
      home: ProjectsPage(
        projects: const [],
        onChanged: (value) async { changed = value; },
      ),
    ));

    await tester.tap(find.byKey(const ValueKey('projects-add')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('project-title-input')),
      'آروین',
    );
    await tester.tap(find.byKey(ValueKey('project-color-${ArvinColors.project.toARGB32()}')));
    await tester.tap(find.byKey(const ValueKey('project-dialog-save')));
    await tester.pumpAndSettle();

    expect(changed, hasLength(1));
    expect(changed.single.title, 'آروین');
    expect(changed.single.colorValue, ArvinColors.project.toARGB32());
    expect(changed.single.isArchived, isFalse);
  });
  testWidgets('edits multiple Category links without changing Project identity',
      (tester) async {
    List<String>? savedCategoryIds;
    var savedProjects = <ProjectPlan>[];
    await tester.pumpWidget(MaterialApp(
      home: ProjectsPage(
        projects: [ProjectPlan(id: 'p1', title: 'پروژه پایدار')],
        categories: const [
          TaskCategoryOption(id: 'c1', name: 'کاری', isArchived: false),
          TaskCategoryOption(id: 'c2', name: 'شخصی', isArchived: false),
        ],
        categoryIdsByProject: const {'p1': ['c1']},
        onChanged: (value) async { savedProjects = value; },
        onCategoryLinksChanged: (projectId, ids) async {
          expect(projectId, 'p1');
          savedCategoryIds = ids;
        },
      ),
    ));

    await tester.tap(find.byKey(const ValueKey('project-edit-p1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('project-category-c1')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('project-category-c2')));
    await tester.tap(find.byKey(const ValueKey('project-dialog-save')));
    await tester.pumpAndSettle();

    expect(savedProjects.single.id, 'p1');
    expect(savedProjects.single.title, 'پروژه پایدار');
    expect(savedCategoryIds, ['c1', 'c2']);
  });

  testWidgets('failed atomic Project and Category edit does not save Project alone',
      (tester) async {
    var ordinarySaveCalls = 0;
    ProjectPlan? attemptedProject;
    List<String>? attemptedCategoryIds;

    await tester.pumpWidget(MaterialApp(
      home: ProjectsPage(
        projects: [ProjectPlan(id: 'atomic-edit', title: 'عنوان قبلی')],
        categories: const [
          TaskCategoryOption(id: 'category-new', name: 'دسته جدید', isArchived: false),
        ],
        onChanged: (_) async { ordinarySaveCalls++; },
        categoryIdsByProject: const {'atomic-edit': []},
        onEditProjectWithCategories: (project, categoryIds) async {
          attemptedProject = project;
          attemptedCategoryIds = categoryIds;
          throw StateError('injected category persistence failure');
        },
      ),
    ));

    await tester.tap(find.byKey(const ValueKey('project-edit-atomic-edit')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('project-title-input')),
      'عنوان جدید',
    );
    await tester.tap(find.byKey(const ValueKey('project-category-category-new')));
    await tester.tap(find.byKey(const ValueKey('project-dialog-save')));
    await tester.pumpAndSettle();

    expect(attemptedProject?.title, 'عنوان جدید');
    expect(attemptedCategoryIds, ['category-new']);
    expect(ordinarySaveCalls, 0);
    expect(find.text('عنوان قبلی'), findsOneWidget);
    expect(
      find.text('ویرایش پروژه و دسته‌های آن انجام نشد؛ اطلاعات قبلی حفظ شد.'),
      findsOneWidget,
    );
  });

}
