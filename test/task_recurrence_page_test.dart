import 'package:arvin/models/recurrence.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/services/task_recurrence_repository.dart';
import 'package:arvin/widgets/recurrence_tracking_level_field.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/task_recurrence_page.dart';
import 'package:arvin/task_timeline_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 50; attempt++) {
    if (finder.evaluate().length == 1) return;
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(finder, findsOneWidget);
}

Future<void> _ensureVisibleWhenReady(
  WidgetTester tester,
  Finder finder, {
  bool reverse = false,
}) async {
  final pageList = find.byKey(const ValueKey('recurrence-page-list'));
  await _pumpUntilFound(tester, pageList);
  expect(pageList, findsOneWidget);

  // Drag the actual page ListView. This avoids resolving a transient
  // DropdownButton overlay Scrollable after the popup has been dismissed.
  await tester.dragUntilVisible(
    finder,
    pageList,
    reverse ? const Offset(0, 400) : const Offset(0, -400),
  );
  await _pumpUntilFound(tester, finder);
  await tester.ensureVisible(finder);
}

class _CapturingTaskRecurrenceRepository extends TaskRecurrenceRepository {
  _CapturingTaskRecurrenceRepository({
    required super.store,
    required super.now,
  });

  final List<RecurrenceRule?> submittedRules = <RecurrenceRule?>[];
  final List<Task> returnedTasks = <Task>[];

  @override
  Future<Task> setRule(String taskId, RecurrenceRule? rule) async {
    submittedRules.add(rule);
    final saved = await super.setRule(taskId, rule);
    returnedTasks.add(saved);
    return saved;
  }
}

void main() {
  setUp(() async {
    await TaskStore.resetTestDatabase();
  });

  testWidgets('UI enables recurrence and persists interval on canonical Task', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = TaskStore();
    await store.save([
      Task(
        id: 'ui-task',
        title: 'تمرین روزانه',
        reminderDate: DateTime(2026, 8, 20, 9),
      ),
    ]);
    final repository = TaskRecurrenceRepository(
      store: store,
      now: () => DateTime(2026, 8, 26, 8),
    );


    await tester.pumpWidget(
      MaterialApp(home: TaskRecurrencePage(repository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('تمرین روزانه'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('recurrence-enabled')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const ValueKey('recurrence-interval')),
      '2',
    );
    await _ensureVisibleWhenReady(tester,
      find.byKey(const ValueKey('recurrence-save')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('recurrence-save')));
    await tester.pumpAndSettle();

    final task = (await store.load()).single;
    expect(task.recurrence?.frequency, RecurrenceFrequency.daily);
    expect(task.recurrence?.interval, 2);
    expect(find.text('تکرار ذخیره شد'), findsOneWidget);
  });

  testWidgets('Resume From Today advances reminder and keeps canonical recurrence', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = TaskStore();
    await store.save([
      Task(
        id: 'resume-task',
        title: 'پیگیری تکراری',
        dueDate: DateTime(2026, 8, 20, 9),
        reminderDate: DateTime(2026, 8, 19, 8),
        recurrence: const RecurrenceRule(
          frequency: RecurrenceFrequency.daily,
          interval: 2,
          active: true,
        ),
      ),
    ]);
    final repository = TaskRecurrenceRepository(
      store: store,
      now: () => DateTime(2026, 8, 26, 8),
    );

    final stored = (await store.load()).single;
    expect(stored.id, 'resume-task');
    expect(stored.reminderDate, DateTime(2026, 8, 20, 9));
    expect(stored.recurrence?.active, isTrue);
    expect(stored.recurrence?.interval, 2);
    expect(stored.completed, isFalse);
    expect(stored.archived, isFalse);
    expect(stored.trashed, isFalse);
    final repositoryTasks = await repository.loadTasks();
    expect(repositoryTasks.single.id, 'resume-task');
    expect(repositoryTasks.single.completed, isFalse);
    expect(repositoryTasks.single.archived, isFalse);
    expect(repositoryTasks.single.trashed, isFalse);

    await tester.pumpWidget(
      MaterialApp(
        home: TaskRecurrencePage(
          initialTaskId: 'resume-task',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final picker = find.byKey(
      const ValueKey('recurrence-task-picker-resume-task'),
    );
    await _pumpUntilFound(tester, picker);
    expect(picker, findsOneWidget);

    final resume = find.byKey(const ValueKey('recurrence-resume-today'));
    await tester.scrollUntilVisible(
      resume,
      500,
      scrollable: find.byType(Scrollable).first,
    );
    await _pumpUntilFound(tester, resume);
    expect(resume, findsOneWidget);
    await tester.tap(resume);
    await tester.pumpAndSettle();

    final task = (await store.load()).single;
    expect(task.recurrence?.startDate, DateTime(2026, 8, 26, 9));
    expect(task.dueDate, DateTime(2026, 8, 20, 9));
    expect(task.reminderDate, DateTime(2026, 8, 19, 8));
    expect(task.recurrence?.interval, 2);
    expect(find.text('برنامه تکرار از امروز ادامه پیدا کرد'), findsOneWidget);
  });

  testWidgets('recurrence lifecycle and resume work with due date and no reminder', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = TaskStore();
    final dueDate = DateTime(2026, 8, 20, 9);
    await store.save([
      Task(
        id: 'due-date-only-repeat',
        title: 'تکرار مستقل از یادآور',
        dueDate: dueDate,
        recurrence: const RecurrenceRule(
          frequency: RecurrenceFrequency.daily,
          interval: 2,
        ),
      ),
    ]);
    final repository = TaskRecurrenceRepository(
      store: store,
      now: () => DateTime(2026, 8, 26, 8),
    );

    await tester.pumpWidget(MaterialApp(
      home: TaskRecurrencePage(
        initialTaskId: 'due-date-only-repeat',
        repository: repository,
      ),
    ));
    await tester.pumpAndSettle();

    final resume = find.byKey(const ValueKey('recurrence-resume-today'));
    await tester.scrollUntilVisible(
      resume,
      500,
      scrollable: find.byType(Scrollable).first,
    );
    await _pumpUntilFound(tester, resume);
    expect(resume, findsOneWidget);
    await tester.tap(resume);
    await tester.pumpAndSettle();

    final task = (await store.load()).single;
    expect(task.recurrence?.startDate, DateTime(2026, 8, 26, 9));
    expect(task.dueDate, dueDate);
    expect(task.reminderDate, isNull);
    expect(find.text('برنامه تکرار از امروز ادامه پیدا کرد'), findsOneWidget);
  });

  testWidgets('Timeline opens recurrence UI on the same canonical Task', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = TaskStore();
    final first = Task(id: 'first', title: 'کار اول', createdAt: DateTime(2026, 8, 1));
    final second = Task(id: 'second', title: 'کار دوم', createdAt: DateTime(2026, 8, 2));
    await store.save([first, second]);

    await tester.pumpWidget(MaterialApp(home: TaskTimelinePage(task: second)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('timeline-open-recurrence')));
    await tester.pumpAndSettle();

    expect(find.text('تکرار کارها'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('recurrence-task-picker-second')),
      findsOneWidget,
    );
  });

  testWidgets('Repeat lifecycle shows progress next last and history and records the next occurrence', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = TaskStore();
    final occurrence = DateTime(2026, 10, 8, 9);
    await store.save([
      Task(
        id: 'lifecycle-ui',
        title: 'کار تکرارشونده',
        reminderDate: occurrence,
        recurrence: const RecurrenceRule(
          frequency: RecurrenceFrequency.daily,
          interval: 1,
          count: 3,
          active: true,
        ),
        occurrenceHistory: {
          occurrence.toIso8601String(): {
            'scheduledDate': occurrence.toIso8601String(),
            'status': RecurrenceOccurrenceStatus.completed.name,
            'completionDate': DateTime(2026, 10, 8, 9, 30).toIso8601String(),
          },
        },
      ),
    ]);
    final repository = TaskRecurrenceRepository(
      store: store,
      now: () => DateTime(2026, 10, 8, 10),
    );

    final stored = (await store.load()).single;
    expect(stored.id, 'lifecycle-ui');
    expect(stored.reminderDate, occurrence);
    expect(stored.recurrence?.active, isTrue);
    expect(stored.occurrenceHistory.length, 1);
    expect(stored.completed, isFalse);
    expect(stored.archived, isFalse);
    expect(stored.trashed, isFalse);
    final repositoryTasks = await repository.loadTasks();
    expect(repositoryTasks.single.id, 'lifecycle-ui');
    expect(repositoryTasks.single.completed, isFalse);
    expect(repositoryTasks.single.archived, isFalse);
    expect(repositoryTasks.single.trashed, isFalse);
    expect(repositoryTasks.single.recurrence?.active, isTrue);
    expect(repositoryTasks.single.recurrence?.interval, 1);
    expect(repositoryTasks.single.recurrence?.count, 3);

    await tester.pumpWidget(MaterialApp(home: TaskRecurrencePage(initialTaskId: 'lifecycle-ui', repository: repository)));
    await tester.pumpAndSettle();

    final lifecycleCard = find.byKey(const ValueKey('recurrence-lifecycle-card'));
    await _ensureVisibleWhenReady(tester, lifecycleCard);
    expect(lifecycleCard, findsOneWidget);
    expect(find.textContaining('انجام‌شده: 1'), findsOneWidget);
    expect(find.byKey(const ValueKey('recurrence-next')), findsOneWidget);
    expect(find.byKey(const ValueKey('recurrence-last')), findsOneWidget);
    expect(find.byKey(ValueKey('recurrence-history-${occurrence.toIso8601String()}')), findsOneWidget);
    expect(find.text('پنجشنبه ۱۶ مهر ۱۴۰۵ _ ۰۹:۰۰'), findsNWidgets(2));
    expect(find.text('انجام‌شده'), findsWidgets);

    final next = find.byKey(const ValueKey('recurrence-complete-next'));
    expect(next, findsOneWidget);
    await _ensureVisibleWhenReady(tester,next);
    await tester.pumpAndSettle();
    await tester.tap(next);
    await tester.pumpAndSettle();

    final updated = (await store.load()).single;
    expect(updated.id, 'lifecycle-ui');
    expect(updated.completed, isFalse);
    expect(updated.occurrenceHistory.length, 2);
    expect(
      updated.occurrenceHistory[DateTime(2026, 10, 9, 9).toIso8601String()]?['status'],
      RecurrenceOccurrenceStatus.completed.name,
    );
    final nextDate = tester.widget<Text>(
      find.byKey(const ValueKey('recurrence-next-date')),
    );
    expect(nextDate.data, contains('۱۸ مهر ۱۴۰۵'));
  });

  testWidgets('bounded recurrence does not offer a next occurrence after its count is exhausted', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = TaskStore();
    final first = DateTime(2026, 10, 8, 9);
    final second = DateTime(2026, 10, 9, 9);
    await store.save([
      Task(
        id: 'bounded-repeat-exhausted',
        title: 'تکرار محدود',
        reminderDate: first,
        recurrence: RecurrenceRule(
          frequency: RecurrenceFrequency.daily,
          count: 2,
          startDate: first,
          active: true,
        ),
        occurrenceHistory: {
          first.toIso8601String(): {'status': RecurrenceOccurrenceStatus.completed.name},
          second.toIso8601String(): {'status': RecurrenceOccurrenceStatus.completed.name},
        },
      ),
    ]);
    final repository = TaskRecurrenceRepository(
      store: store,
      now: () => DateTime(2026, 10, 10, 8),
    );

    await tester.pumpWidget(MaterialApp(
      home: TaskRecurrencePage(initialTaskId: 'bounded-repeat-exhausted', repository: repository),
    ));
    await tester.pumpAndSettle();

    final card = find.byKey(const ValueKey('recurrence-lifecycle-card'));
    await tester.scrollUntilVisible(card, 500, scrollable: find.byType(Scrollable).first);
    await _pumpUntilFound(tester, card);
    expect(find.byKey(const ValueKey('recurrence-next')), findsNothing);
    expect(find.byKey(const ValueKey('recurrence-complete-next')), findsNothing);
  });

  testWidgets('Tracking Level persists and is visible on the existing Repeat lifecycle card', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = TaskStore();
    final reminder = DateTime(2026, 10, 8, 9);
    await store.save([
      Task(
        id: 'tracking-level-ui',
        title: 'تعهد قابل پیگیری',
        reminderDate: reminder,
        recurrence: const RecurrenceRule(frequency: RecurrenceFrequency.daily),
      ),
    ]);
    final repository = _CapturingTaskRecurrenceRepository(
      store: store,
      now: () => DateTime(2026, 10, 8, 8),
    );

    await tester.pumpWidget(MaterialApp(home: TaskRecurrencePage(
      initialTaskId: 'tracking-level-ui',
      repository: repository,
    )));
    await tester.pumpAndSettle();

    expect(find.text('این کار مهم و قابل پیگیری است'), findsNothing);
    // RecurrenceRule defaults to active=true; do not toggle it off before
    // editing the tracking level.
    final saveFinder = find.byKey(const ValueKey('recurrence-save'));
    await _ensureVisibleWhenReady(tester, saveFinder);
    await tester.pumpAndSettle();
    expect(saveFinder.hitTestable(), findsOneWidget);
    expect(tester.widget<FilledButton>(saveFinder).onPressed, isNotNull);
    await tester.tap(saveFinder);
    await tester.pump();
    expect(
      repository.submittedRules,
      hasLength(1),
      reason: 'The first save must invoke the injected repository exactly once.',
    );
    await tester.pumpAndSettle();

    final normalTask = (await store.load()).single;
    expect(normalTask.recurrence?.active, isTrue);
    expect(normalTask.recurrence?.trackingLevel, RecurrenceTrackingLevel.normal);

    // The rule remains enabled after the first save. Scroll back to the
    // tracking control without toggling recurrence off and disabling the field.
    final trackingField = find.byKey(const ValueKey('recurrence-tracking-level'));
    await _ensureVisibleWhenReady(tester, trackingField, reverse: true);
    // Keep the dropdown below the pinned app bar; ensureVisible's default
    // top alignment can place its hit target underneath the system inset.
    await Scrollable.ensureVisible(
      tester.element(trackingField),
      alignment: 0.35,
    );
    await tester.pumpAndSettle();
    final trackingDropdown = find.descendant(
      of: trackingField,
      matching: find.byType(DropdownButton<RecurrenceTrackingLevel>),
    );
    expect(trackingDropdown, findsOneWidget);
    final dropdownWidget = tester.widget<DropdownButton<RecurrenceTrackingLevel>>(
      trackingDropdown,
    );
    expect(dropdownWidget.onChanged, isNotNull);
    await tester.tap(trackingDropdown);
    await tester.pumpAndSettle();
    final trackingOption = find
        .text('مهم و قابل پیگیری')
        .hitTestable();
    expect(trackingOption, findsOneWidget);
    await tester.tap(trackingOption);
    await tester.pumpAndSettle();
    expect(
      tester.widget<RecurrenceTrackingLevelField>(trackingField).value,
      RecurrenceTrackingLevel.tracking,
      reason: 'Selecting the visible tracking menu item must update the form state before save.',
    );
    await _ensureVisibleWhenReady(tester,
      find.byKey(const ValueKey('recurrence-save')),
    );
    await tester.pumpAndSettle();
    // The recurrence form is lazily built while scrolling. Bring the field
    // back into the widget tree before verifying the retained selection.
    await _ensureVisibleWhenReady(tester, trackingField, reverse: true);
    await Scrollable.ensureVisible(
      tester.element(trackingField),
      alignment: 0.35,
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<RecurrenceTrackingLevelField>(trackingField).value,
      RecurrenceTrackingLevel.tracking,
      reason: 'Scrolling away and back must not discard the selected tracking level.',
    );
    await _ensureVisibleWhenReady(tester, saveFinder);
    await tester.pumpAndSettle();
    expect(saveFinder.hitTestable(), findsOneWidget);
    expect(tester.widget<FilledButton>(saveFinder).onPressed, isNotNull);
    await tester.tap(saveFinder);
    await tester.pump();
    expect(
      repository.submittedRules,
      hasLength(2),
      reason: 'The tracking-level save must invoke the same injected repository.',
    );
    await tester.pumpAndSettle();

    // Trace the exact value across the UI/repository/SQLite boundary so a
    // regression identifies where the tracking metadata is lost.
    expect(repository.submittedRules, hasLength(2));
    expect(
      repository.submittedRules.last?.trackingLevel,
      RecurrenceTrackingLevel.tracking,
      reason: 'The page must submit the selected tracking level to its repository.',
    );
    expect(
      repository.returnedTasks.last.recurrence?.trackingLevel,
      RecurrenceTrackingLevel.tracking,
      reason: 'The repository mutation must return the updated canonical Task.',
    );
    expect(find.text('تکرار ذخیره شد'), findsOneWidget);
    final persistedTrackingTask = (await store.load()).single;
    expect(
      persistedTrackingTask.recurrence?.trackingLevel,
      RecurrenceTrackingLevel.tracking,
      reason: 'SQLite reload must preserve recurrence tracking metadata.',
    );

    await tester.pumpWidget(MaterialApp(
      home: KeyedSubtree(
        key: const ValueKey('tracking-level-second-mount'),
        child: TaskRecurrencePage(
          initialTaskId: 'tracking-level-ui',
          repository: repository,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final card = find.byKey(const ValueKey('recurrence-lifecycle-card'));
    await tester.scrollUntilVisible(card, 500, scrollable: find.byType(Scrollable).first);
    await _pumpUntilFound(tester, card);
    await tester.ensureVisible(find.text('این کار مهم و قابل پیگیری است'));
    await tester.pumpAndSettle();
    expect(find.text('این کار مهم و قابل پیگیری است'), findsOneWidget);
    final trackedTask = (await store.load()).single;
    expect(trackedTask.recurrence?.trackingLevel, RecurrenceTrackingLevel.tracking);
  });

  testWidgets('Repeat editor persists start end and count on canonical Task', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = TaskStore();
    final reminder = DateTime(2026, 10, 8, 9);
    await store.save([
      Task(
        id: 'repeat-editor-contract',
        title: 'تعهد دوره‌ای',
        reminderDate: reminder,
      ),
    ]);
    final repository = TaskRecurrenceRepository(
      store: store,
      now: () => DateTime(2026, 10, 8, 8),
    );

    await tester.pumpWidget(MaterialApp(home: TaskRecurrencePage(repository: repository)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('recurrence-enabled')));
    await tester.pump();
    await tester.enterText(find.byKey(const ValueKey('recurrence-interval')), '2');
    await tester.enterText(find.byKey(const ValueKey('recurrence-count')), '5');
    await _ensureVisibleWhenReady(tester,
      find.byKey(const ValueKey('recurrence-save')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('recurrence-save')));
    await tester.pumpAndSettle();

    final task = (await store.load()).single;
    expect(task.recurrence?.startDate, reminder);
    expect(task.recurrence?.endDate, isNull);
    expect(task.recurrence?.count, 5);
    expect(task.recurrence?.interval, 2);
  });
}
