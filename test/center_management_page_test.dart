import 'dart:async';
import 'package:arvin/services/arvin_async_trace.dart';
import 'package:arvin/center_management_page.dart';
import 'package:arvin/models/goal_project.dart';
import 'package:arvin/models/center.dart' as domain;
import 'package:arvin/services/iran_clock.dart';
import 'package:arvin/services/persian_date_formatter.dart';
import 'package:arvin/services/center_store.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/task_storage_lock.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/flutter_async_cleanup.dart';

class _RecordingTraceWriter implements ArvinJsonlTraceWriter {
  final List<String> lines = <String>[];

  @override
  Future<void> writeLine(String line) async => lines.add(line);

  @override
  Future<void> flush() async {}

  @override
  Future<void> close() async {}
}

final _storageTraceWriter = _RecordingTraceWriter();
final _storageTrace = ArvinAsyncTrace(writer: _storageTraceWriter);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late NativeDatabase database;
  late CenterStore centers;
  late ProjectStore projects;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    database = NativeDatabase.memory();
    centers = CenterStore(executor: database);
    projects = ProjectStore(executor: database);
  });

  tearDown(() async {
    await database.close();
  });

  void installStorageRunner(WidgetTester tester) {
    _storageTraceWriter.lines.clear();
    TaskStorageLock.setTraceForTesting(_storageTrace);
    TaskStorageLock.setWorkRunnerForTesting(
      (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
    );
    addTearDown(TaskStorageLock.resetWorkRunnerForTesting);
    addTearDown(TaskStorageLock.resetTraceForTesting);
  }




  Future<void> pumpCenterFrames(WidgetTester tester) async {
    // Center pages keep framework tickers (including text cursor/ink effects)
    // alive. pumpAndSettle waits for every ticker and can therefore hang even
    // after the async page/storage work has completed. Advance a bounded window,
    // while cooperatively waiting for the real SQLite Runner and pumping its
    // FakeAsync continuation before checking the resulting UI.
    for (var frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
      await waitForRealAsync<void>(
        tester,
        Future<void>.value(),
        timeout: const Duration(seconds: 5),
        operation: 'Center UI storage continuation',
      );
    }
  }

  Future<T> pumpFuture<T>(
    WidgetTester tester,
    Future<T> Function() operation,
  ) async {
    try {
      final value = await waitForRealAsync(
        tester,
        operation(),
        timeout: const Duration(seconds: 20),
        operation: 'Center database operation',
      );
      // The storage Runner owns runAsync until its completion handoff unwinds.
      // Do not start a guarded WidgetTester frame from this continuation.
      return value;
    } on TimeoutException {
      debugPrintSynchronously('CENTER_STORAGE_TRACE_BEGIN');
      for (final line in _storageTraceWriter.lines.take(40)) {
        debugPrintSynchronously(line);
      }
      debugPrintSynchronously('CENTER_STORAGE_TRACE_END');
      rethrow;
    }
  }


  Future<void> seedProject(WidgetTester tester) async {
    // Seed only after the native-I/O runner is installed; schema Futures must
    // not be initialized in the FakeAsync Zone before widget storage begins.
    await pumpFuture(tester, () => projects.save(<ProjectPlan>[
      ProjectPlan(id: 'project-a', title: 'پروژه الف'),
    ]));
  }

  Future<void> pumpFutureVoid(
    WidgetTester tester,
    Future<void> Function() operation,
  ) async {
    try {
      await waitForRealAsync(
        tester,
        operation(),
        timeout: const Duration(seconds: 20),
        operation: 'Center database operation',
      );
      // Frame advancement belongs to the widget test after this Future returns.
    } on TimeoutException {
      debugPrintSynchronously('CENTER_STORAGE_TRACE_BEGIN');
      for (final line in _storageTraceWriter.lines.take(40)) {
        debugPrintSynchronously(line);
      }
      debugPrintSynchronously('CENTER_STORAGE_TRACE_END');
      rethrow;
    }
  }


  Future<void> pumpPage(WidgetTester tester) async {
    final loaded = Completer<void>();
    await arvinTraceOperation<void>('center.test_pump', () async {
      await tester.pumpWidget(MaterialApp(home: CenterManagementPage(
        centerStore: centers,
        projectStore: projects,
        onLoadComplete: () {
          if (!loaded.isCompleted) loaded.complete();
        },
      )));
    });
    await waitForRealAsync(
      tester,
      loaded.future,
      timeout: const Duration(seconds: 20),
      operation: 'Center page did not report load completion',
    );
    await pumpCenterFrames(tester);
  }

  test('concurrent CenterStore reads share one initialization path', () async {
    await projects.save(<ProjectPlan>[
      ProjectPlan(id: 'project-a', title: 'پروژه الف'),
    ]);
    await centers.create(id: 'center-concurrent', name: 'مرکز هم‌زمان');

    final results = await Future.wait([
      centers.load(),
      centers.search('مرکز هم‌زمان'),
      centers.projectIdsForCenter('center-concurrent'),
      centers.centerIdsForProject('project-a'),
    ]);

    expect((results[0] as List).map((center) => center.id), contains('center-concurrent'));
    expect((results[1] as List).map((center) => center.id), ['center-concurrent']);
    expect(results[2], isEmpty);
    expect(results[3], isEmpty);
  });

  testWidgets('Center details display canonical Persian Jalali Iran dates',
      (tester) async {
    installStorageRunner(tester);
    final createdAt = DateTime.utc(2026, 8, 27, 12);
    final updatedAt = DateTime.utc(2026, 8, 28, 12);
    await pumpFutureVoid(
      tester,
      () => centers.upsert(<domain.Center>[
        domain.Center(
          id: 'center-date',
          name: 'مرکز تاریخ',
          createdAt: createdAt,
          updatedAt: updatedAt,
        ),
      ]),
    );
    await pumpPage(tester);
    await tester.tap(find.text('مرکز تاریخ'));
    await pumpCenterFrames(tester);

    const formatter = PersianDateFormatter();
    expect(
      find.text('ایجاد: ${formatter.formatDateLabel(IranClock.wallClockFromUtc(createdAt))}'),
      findsOneWidget,
    );
    expect(
      find.text('آخرین تغییر: ${formatter.formatDateLabel(IranClock.wallClockFromUtc(updatedAt))}'),
      findsOneWidget,
    );
  });

  testWidgets('creates, searches, edits and sorts Centers', (tester) async {
    installStorageRunner(tester);
    debugPrintSynchronously('CENTER_CASE_STAGE=storage_runner_installed');
    await seedProject(tester);
    debugPrintSynchronously('CENTER_CASE_STAGE=project_seeded');
    await pumpFuture(tester, () => centers.create(id: 'center-a', name: 'مرکز الف'));
    debugPrintSynchronously('CENTER_CASE_STAGE=center_a_created');
    await pumpFuture(tester, () => centers.create(id: 'center-b', name: 'مرکز ب'));
    debugPrintSynchronously('CENTER_CASE_STAGE=center_b_created');
    await pumpPage(tester);
    debugPrintSynchronously('CENTER_CASE_STAGE=page_loaded');

    expect(find.byKey(const ValueKey('center-row-center-a')), findsOneWidget);
    expect(find.byKey(const ValueKey('center-row-center-b')), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('center-search')), 'مرکز ب');
    debugPrintSynchronously('CENTER_CASE_STAGE=search_entered');
    // A focused TextField keeps its cursor ticker alive; pump one frame rather
    // than waiting for an impossible global settle while it remains focused.
    await tester.pump();
    expect(find.byKey(const ValueKey('center-row-center-b')), findsOneWidget);
    expect(find.byKey(const ValueKey('center-row-center-a')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('center-search')));
    await tester.enterText(find.byKey(const ValueKey('center-search')), '');
    await tester.pump();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();

    final centerARow = find.byKey(const ValueKey('center-row-center-a'));
    final centerActions = find.descendant(
      of: centerARow,
      matching: find.byTooltip('عملیات مرکز'),
    );
    expect(centerActions, findsOneWidget);
    await tester.ensureVisible(centerActions);
    await tester.tap(centerActions);
    debugPrintSynchronously('CENTER_CASE_STAGE=actions_opened');
    await pumpCenterFrames(tester);
    expect(find.text('ویرایش'), findsOneWidget);
    await tester.tap(find.text('ویرایش'));
    debugPrintSynchronously('CENTER_CASE_STAGE=edit_opened');
    // The edit dialog autofocuses its TextField; do not wait for the cursor
    // ticker to settle while the field is focused.
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, 'مرکز الف ویرایش');
    await tester.tap(find.text('ذخیره').last);
    debugPrintSynchronously('CENTER_CASE_STAGE=save_tapped');
    await pumpCenterFrames(tester);

    expect(find.text('مرکز الف ویرایش'), findsOneWidget);
    debugPrintSynchronously('CENTER_CASE_STAGE=assertions_complete');
  }, timeout: Timeout(const Duration(minutes: 2)));

  testWidgets('creates a Center and archives/restores without deleting it',
      (tester) async {
    installStorageRunner(tester);
    await seedProject(tester);
    await pumpPage(tester);

    await tester.tap(find.byKey(const ValueKey('center-create')));
    // The create dialog autofocuses its TextField; one frame is sufficient.
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, 'مرکز تازه');
    await tester.tap(find.text('ذخیره').last);
    await pumpCenterFrames(tester);
    expect(find.text('مرکز تازه'), findsOneWidget);

    await tester.tap(find.byTooltip('عملیات مرکز').first);
    await pumpCenterFrames(tester);
    await tester.tap(find.text('بایگانی').last);
    await pumpCenterFrames(tester);
    await tester.tap(find.text('بایگانی').last);
    await pumpCenterFrames(tester);

    expect(find.text('مرکز تازه'), findsNothing);
    final loadedCenters = await pumpFuture(tester, () => centers.load());
    expect(
      await pumpFuture(tester, () => centers.findById(loadedCenters.single.id)),
      isNotNull,
    );

    await tester.tap(find.byKey(const ValueKey('center-archived-filter')));
    await pumpCenterFrames(tester);
    expect(find.text('مرکز تازه'), findsOneWidget);

    await tester.tap(find.byTooltip('عملیات مرکز').first);
    await pumpCenterFrames(tester);
    await tester.tap(find.text('بازیابی').last);
    await pumpCenterFrames(tester);
    await tester.tap(find.text('بازیابی').last);
    await pumpCenterFrames(tester);

    expect(
      await pumpFuture(tester, () => centers.load(includeArchived: false)),
      hasLength(1),
    );
  });

  testWidgets('deletes an unreferenced Center through the guarded lifecycle',
      (tester) async {
    installStorageRunner(tester);
    await seedProject(tester);
    await pumpFuture(tester, () => centers.create(id: 'center-delete', name: 'مرکز قابل حذف'));
    await pumpPage(tester);

    await tester.tap(find.byTooltip('عملیات مرکز').first);
    await pumpCenterFrames(tester);
    await tester.tap(find.text('حذف').last);
    await pumpCenterFrames(tester);
    expect(find.text('حذف مرکز'), findsOneWidget);
    await tester.tap(find.text('حذف').last);
    await pumpCenterFrames(tester);

    expect(await pumpFuture(tester, () => centers.findById('center-delete')), isNull);
    expect(find.text('مرکز قابل حذف'), findsNothing);
  });

  testWidgets('refuses to delete a Center that still has Project links',
      (tester) async {
    installStorageRunner(tester);
    await seedProject(tester);
    await pumpFuture(tester, () => centers.create(id: 'center-protected', name: 'مرکز محافظت‌شده'));
    await pumpFutureVoid(
      tester,
      () => centers.linkProject('center-protected', 'project-a'),
    );
    await pumpPage(tester);

    await tester.tap(find.byTooltip('عملیات مرکز').first);
    await pumpCenterFrames(tester);
    await tester.tap(find.text('حذف').last);
    await pumpCenterFrames(tester);
    await tester.tap(find.text('حذف').last);
    await pumpCenterFrames(tester);

    expect(
      find.textContaining('به 1 پروژه و 0 کار متصل است'),
      findsOneWidget,
    );
    expect(
      await pumpFuture(tester, () => centers.findById('center-protected')),
      isNotNull,
    );
    expect(
      await pumpFuture(tester, () => centers.projectIdsForCenter('center-protected')),
      <String>['project-a'],
    );
  });

  testWidgets('loads all Center Project counts from the canonical link snapshot',
      (tester) async {
    installStorageRunner(tester);
    await seedProject(tester);
    await pumpFuture(tester, () => centers.create(id: 'center-a', name: 'مرکز الف'));
    await pumpFuture(tester, () => centers.create(id: 'center-b', name: 'مرکز ب'));
    await pumpFutureVoid(tester, () => centers.linkProject('center-a', 'project-a'));
    await pumpPage(tester);

    expect(find.text('فعال • 1 پروژه'), findsOneWidget);
    expect(find.text('فعال • 0 پروژه'), findsOneWidget);

    await tester.tap(find.text('مرکز الف'));
    await pumpCenterFrames(tester);

    expect(find.text('پروژه‌های مرتبط (1)'), findsOneWidget);
    expect(find.text('پروژه الف'), findsOneWidget);
  });

  testWidgets('manages Center to Project links through the existing store',
      (tester) async {
    installStorageRunner(tester);
    await seedProject(tester);
    await pumpFuture(tester, () => centers.create(id: 'center-a', name: 'مرکز الف'));
    await pumpPage(tester);

    await tester.tap(find.text('مرکز الف'));
    await pumpCenterFrames(tester);
    await tester.tap(find.byKey(const ValueKey('center-edit-project-links')));
    await pumpCenterFrames(tester);

    expect(find.text('پروژه‌های «مرکز الف»'), findsOneWidget);
    await tester.tap(find.text('پروژه الف'));
    await tester.tap(find.text('ذخیره ارتباط‌ها'));
    await pumpCenterFrames(tester);

    expect(
      await pumpFuture(tester, () => centers.projectIdsForCenter('center-a')),
      <String>['project-a'],
    );
  });

}
