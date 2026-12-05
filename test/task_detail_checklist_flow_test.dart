import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:arvin/models/task.dart';
import 'package:arvin/models/recurrence.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/services/task_recurrence_repository.dart';
import 'package:arvin/services/task_storage_lock.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:arvin/task_detail_page.dart';
import 'support/flutter_async_cleanup.dart';

Future<void> _pumpStableFrames(
  WidgetTester tester, {
  int frames = 10,
}) async {
  for (var index = 0; index < frames; index++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('task detail displays checklist and toggles an item', (tester) async {
    var task = Task(
      id: 'checklist-detail-1',
      title: 'آماده‌سازی مدرسه',
      checklist: const ['[ ] کیف', '[x] خوراکی', '[ ] لباس'],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: TaskDetailPage(
          task: task,
          onChecklistChanged: (current, checklist) async {
            current.checklist = List<String>.of(checklist);
            task = current;
            return current;
          },
        ),
      ),
    );

    final progress = find.byKey(const ValueKey('task-detail-checklist-progress'));
    expect(find.byKey(const ValueKey('task-detail-checklist')), findsOneWidget);
    expect(progress, findsOneWidget);
    expect(tester.widget<Text>(progress).data, isNotEmpty);
    expect(find.text('کیف'), findsOneWidget);
    expect(find.text('خوراکی'), findsOneWidget);
    expect(find.text('لباس'), findsOneWidget);

    final item = find.byKey(const ValueKey('task-detail-checklist-item-0'));
    await tester.tap(item);
    await _pumpStableFrames(tester);

    expect(task.checklist, contains('[x] کیف'));
    expect(tester.widget<Text>(progress).data, isNotEmpty);
  });

  testWidgets(
    'recurring Task detail persists independent checklist state for each selected occurrence',
    (tester) async {
      // Native SQLite work must run outside FakeAsync, then hand control back
      // to the widget test before the next UI assertion or interaction.
      TaskStorageLock.setWorkRunnerForTesting(
        (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
      );
      addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

      Future<T> storage<T>(Future<T> operation, String label) =>
          waitForRealAsync(
            tester,
            operation,
            timeout: const Duration(seconds: 20),
            operation: label,
          );

      SharedPreferences.setMockInitialValues(<String, Object>{});
      final directory = await storage(
        Directory.systemTemp.createTemp('arvin-checklist-occurrence-ui-'),
        'Create isolated Checklist SQLite directory',
      );
      final databaseFile = File('${directory.path}/arvin.sqlite');
      var database = NativeDatabase(databaseFile);
      var store = TaskStore(executor: database);
      var repository = TaskRecurrenceRepository(store: store);
      final first = DateTime(2026, 12, 5, 6);
      final second = DateTime(2026, 12, 6, 6);

      try {
        await storage(store.save([
        Task(
          id: 'school-checklist-occurrences',
          title: 'آماده‌سازی مدرسه',
          dueDate: first,
          reminderDate: first,
          recurrence: RecurrenceRule(
            frequency: RecurrenceFrequency.daily,
            startDate: first,
          ),
          checklist: const ['[ ] کیف', '[ ] خوراکی'],
          checklistEnabled: true,
        ),
      ]), 'Seed recurring checklist Task');

      Completer<Task?>? pendingOccurrenceSave;

      Future<Task?> saveOccurrence(
        Task current,
        DateTime occurrence,
        List<String> checklist,
      ) {
        final completion = pendingOccurrenceSave;
        if (completion == null) {
          throw StateError('Occurrence checklist save was not initiated by the test');
        }
        return () async {
          await repository.setChecklistForOccurrence(
            current.id,
            occurrence,
            checklist,
          );
          return (await store.load()).single;
        }().then((updated) {
          if (!completion.isCompleted) completion.complete(updated);
          return updated;
        }, onError: (Object error, StackTrace stackTrace) {
          if (!completion.isCompleted) {
            completion.completeError(error, stackTrace);
          }
          Error.throwWithStackTrace(error, stackTrace);
        });
      }

      Widget detail(Task current) => MaterialApp(
            home: TaskDetailPage(
              task: current,
              now: first,
              onOccurrenceChecklistChanged: saveOccurrence,
            ),
          );

      var current = (await storage(store.load(), 'Load recurring Task')).single;
      await tester.pumpWidget(detail(current));

      final item = find.byKey(const ValueKey('task-detail-checklist-item-0'));
      final selector = find.byKey(
        const ValueKey('task-detail-occurrence-selector'),
      );
      final firstOption = find.byKey(ValueKey(
        'task-detail-occurrence-option-${first.toIso8601String()}',
      ));
      final secondOption = find.byKey(ValueKey(
        'task-detail-occurrence-option-${second.toIso8601String()}',
      ));

      expect(selector, findsOneWidget);
      pendingOccurrenceSave = Completer<Task?>();
      await tester.tap(item);
      current = (await storage(
        pendingOccurrenceSave!.future,
        'Complete first occurrence checklist save',
      ))!;
      pendingOccurrenceSave = null;
      await _pumpStableFrames(tester);
      expect(
        current.checklistOccurrences[first.toIso8601String()],
        const ['[x] کیف', '[ ] خوراکی'],
      );

      await tester.tap(selector);
      await _pumpStableFrames(tester);
      await tester.tap(secondOption);
      await _pumpStableFrames(tester);

      expect(tester.widget<CheckboxListTile>(item).value, isFalse);
      pendingOccurrenceSave = Completer<Task?>();
      await tester.tap(item);
      current = (await storage(
        pendingOccurrenceSave!.future,
        'Complete second occurrence checklist save',
      ))!;
      pendingOccurrenceSave = null;
      await _pumpStableFrames(tester);
      expect(
        current.checklistOccurrences[second.toIso8601String()],
        const ['[x] کیف', '[ ] خوراکی'],
      );
      expect(
        current.checklistOccurrences[first.toIso8601String()],
        const ['[x] کیف', '[ ] خوراکی'],
      );

      await tester.tap(selector);
      await _pumpStableFrames(tester);
      await tester.tap(firstOption);
      await _pumpStableFrames(tester);
      expect(tester.widget<CheckboxListTile>(item).value, isTrue);

        // Simulate closing the app: dispose the screen and close the actual SQLite file.
        await tester.pumpWidget(const SizedBox.shrink());
        await _pumpStableFrames(tester);
        await storage(database.close(), 'Close Checklist SQLite database');

        // Reopen the same file with a new TaskStore/Repository instance.
        database = NativeDatabase(databaseFile);
        store = TaskStore(executor: database);
        repository = TaskRecurrenceRepository(store: store);
        current = (await storage(store.load(), 'Reload Task after app restart')).single;
        await tester.pumpWidget(detail(current));
        await _pumpStableFrames(tester);
        expect(tester.widget<CheckboxListTile>(item).value, isTrue);

        await tester.tap(selector);
        await _pumpStableFrames(tester);
        await tester.tap(secondOption);
        await _pumpStableFrames(tester);
        expect(tester.widget<CheckboxListTile>(item).value, isTrue);
      } finally {
        await storage(database.close(), 'Close reopened Checklist SQLite database');
        await storage(
          directory.delete(recursive: true),
          'Delete Checklist SQLite directory',
        );
      }
    },
  );

  testWidgets('task detail hides disabled checklist while retaining its rows', (tester) async {
    final task = Task(
      id: 'disabled-checklist-detail',
      title: 'کار با چک‌لیست خاموش',
      checklist: const ['[ ] کیف'],
      checklistEnabled: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: TaskDetailPage(task: task),
      ),
    );

    expect(find.byKey(const ValueKey('task-detail-checklist')), findsNothing);
    expect(task.checklist, const ['[ ] کیف']);
  });

  testWidgets('task detail hides checklist section when task has no checklist', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TaskDetailPage(
          task: Task(id: 'no-checklist', title: 'کار ساده'),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('task-detail-checklist')), findsNothing);
  });
}
