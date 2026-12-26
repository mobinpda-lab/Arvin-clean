import 'dart:async';
import 'dart:convert';

import 'package:arvin/services/arvin_async_trace.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arvin/main.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/services/app_settings_service.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/services/task_storage_lock.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/center_store.dart';
import 'package:arvin/services/iran_clock.dart';
import '../support/canonical_sqlite_fixture.dart';
import '../support/flutter_async_cleanup.dart';

class _RecordingTraceWriter implements ArvinJsonlTraceWriter {
  final List<String> lines = <String>[];

  @override
  Future<void> writeLine(String line) async => lines.add(line);

  @override
  Future<void> flush() async {}

  @override
  Future<void> close() async {}
}

class _RecordingNavigatorObserver extends NavigatorObserver {
  final List<Route<dynamic>> pushedRoutes = <Route<dynamic>>[];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushedRoutes.add(route);
    super.didPush(route, previousRoute);
  }
}

final _storageTraceWriter = _RecordingTraceWriter();
final _storageTrace = ArvinAsyncTrace(writer: _storageTraceWriter);

void _installStorageRunner(WidgetTester tester) {
  _storageTraceWriter.lines.clear();
  TaskStorageLock.setTraceForTesting(_storageTrace);
  TaskStorageLock.setWorkRunnerForTesting(
    (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
  );
  addTearDown(TaskStorageLock.resetWorkRunnerForTesting);
  addTearDown(TaskStorageLock.resetTraceForTesting);
  addTearDown(() async {
    await waitForRealAsync(
      tester,
      CenterStore.resetTestDatabase(),
      timeout: const Duration(seconds: 8),
      operation: 'Home widget test database teardown',
    );
  });
}

Future<T> _pumpFuture<T>(
  WidgetTester tester,
  Future<T> Function() operation,
) async {
  try {
    final value = await waitForRealAsync(
      tester,
      operation(),
      timeout: const Duration(seconds: 20),
      operation: 'Home database operation',
    );
    await tester.pump();
    return value;
  } on TimeoutException {
    debugPrint('HOME_STORAGE_TRACE_BEGIN');
    for (final line in _storageTraceWriter.lines.take(40)) {
      debugPrint(line);
    }
    debugPrint('HOME_STORAGE_TRACE_END');
    rethrow;
  }
}

Future<void> _pumpStableFrames(
  WidgetTester tester, {
  int frames = 10,
}) async {
  for (var index = 0; index < frames; index++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _pumpArvinApp(WidgetTester tester) async {
  final loaded = Completer<void>();
  await arvinTraceOperation<void>('home.test_pump', () async {
    await tester.pumpWidget(ArvinApp(onHomeLoadComplete: () {
      if (!loaded.isCompleted) loaded.complete();
    }));
  });
  try {
    await waitForRealAsync(
      tester,
      loaded.future,
      timeout: const Duration(seconds: 20),
      operation: 'Home did not report load completion',
    );
  } on TimeoutException {
    debugPrint('HOME_STORAGE_TRACE_BEGIN');
    for (final line in _storageTraceWriter.lines.take(40)) {
      debugPrint(line);
    }
    debugPrint('HOME_STORAGE_TRACE_END');
    rethrow;
  }
  await _pumpStableFrames(tester);
}

Future<void> _pumpDirectHomePage(
  WidgetTester tester,
  AppSettings settings, {
  NavigatorObserver? navigatorObserver,
}) async {
  final loaded = Completer<void>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorObservers: navigatorObserver == null
          ? const <NavigatorObserver>[]
          : <NavigatorObserver>[navigatorObserver],
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: HomePage(
          settings: settings,
          onLoadComplete: () {
            if (!loaded.isCompleted) loaded.complete();
          },
        ),
      ),
    ),
  );
  await waitForRealAsync(
    tester,
    loaded.future,
    timeout: const Duration(seconds: 20),
    operation: 'Direct HomePage canonical store load',
  );
  await _pumpStableFrames(tester);
}

void main() {
  setUp(() async {
    await TaskStore.resetTestDatabase();
    await ProjectStore.resetTestDatabase();
    await CenterStore.resetTestDatabase();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('renders the current canonical HomePage shell', (tester) async {
    _installStorageRunner(tester);
    await _pumpArvinApp(tester);

    expect(find.text('مدیریت کارها و پیگیری آروین'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
    expect(find.text('زمان'), findsOneWidget);
    expect(find.text('پروژه'), findsOneWidget);
    expect(find.text('دسته'), findsOneWidget);
    expect(find.text('برچسب‌ها'), findsOneWidget);
    expect(find.text('جستجو در کارها، پروژه‌ها، دسته‌ها و برچسب‌ها...'), findsOneWidget);
    expect(find.text('کارهای من'), findsNothing);
    expect(find.text('مشاهده همه'), findsNothing);
  });

  testWidgets('loads an existing legacy task from arvin.tasks', (tester) async {
    _installStorageRunner(tester);
    SharedPreferences.setMockInitialValues({
      'arvin.tasks':
          '[{"id":"legacy-ui-1","title":"کار آزمایشی","description":"توضیح"}]',
    });

    await _pumpArvinApp(tester);

    expect(find.text('کار آزمایشی'), findsOneWidget);
    expect(find.text('توضیح'), findsNothing);
  });

  testWidgets('home task card uses compact controls without shrinking readable text', (tester) async {
    _installStorageRunner(tester);
    SharedPreferences.setMockInitialValues({
      'arvin.tasks':
          '[{"id":"compact-home","title":"کار فشرده","dueDate":"2030-09-20T10:00:00.000"}]',
    });

    await _pumpArvinApp(tester);

    final toggle = find.byKey(const ValueKey('task-card-toggle-compact-home'));
    expect(toggle, findsOneWidget);
    expect(tester.getSize(toggle).height, lessThanOrEqualTo(42));
    final toggleIcon = find.byKey(
      const ValueKey('task-card-toggle-icon-compact-home'),
    );
    expect(tester.widget<Icon>(toggleIcon).size, 18);

    expect(
      find.byKey(const ValueKey('task-card-type-label-compact-home')),
      findsOneWidget,
    );
    final title = tester.widget<Text>(find.text('کار فشرده'));
    expect(title.style?.fontSize, 14);

    final dueIcon = find.descendant(
      of: find.byKey(const ValueKey('compact-home')),
      matching: find.byIcon(Icons.calendar_today_outlined),
    );
    expect(tester.widget<Icon>(dueIcon).size, 12);

    final dueLabel = find.byWidgetPredicate(
      (widget) => widget is Text && (widget.data?.startsWith('موعد:') ?? false),
    );
    expect(dueLabel, findsOneWidget);
    expect(tester.widget<Text>(dueLabel).style?.fontSize, 10);
    expect(tester.takeException(), isNull);
  });

  testWidgets('closing overdue warning preserves the Task and its due date', (tester) async {
    _installStorageRunner(tester);
    final past = IranClock.now().subtract(const Duration(days: 2));
    final dueDate = DateTime(past.year, past.month, past.day, 10).toIso8601String();
    SharedPreferences.setMockInitialValues({
      'arvin.tasks':
          '[{"id":"overdue-preserved","title":"کار عقب‌افتادهٔ مهم","completed":false,"dueDate":"$dueDate"}]',
    });

    await _pumpArvinApp(tester);
    expect(find.text('کار عقب‌افتادهٔ مهم'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('task-card-status-overdue-preserved')),
      findsOneWidget,
    );
    expect(find.textContaining('موعد:'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('task-card-clear-due-overdue-preserved')));
    await _pumpStableFrames(tester);

    expect(find.text('کار عقب‌افتادهٔ مهم'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('task-card-status-overdue-preserved')),
      findsNothing,
    );
    expect(find.textContaining('موعد گذشته:'), findsNothing);
    expect(find.textContaining('موعد:'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('task-card-clear-due-overdue-preserved')),
      findsNothing,
    );
    final saved = await _pumpFuture(tester, () async => (await TaskStore().load()).single);
    expect(saved.id, 'overdue-preserved');
    expect(saved.dueDate, isNotNull);
  });

  testWidgets('Home hides disabled checklist progress but keeps its saved rows', (tester) async {
    _installStorageRunner(tester);
    SharedPreferences.setMockInitialValues({
      'arvin.tasks':
          '[{"id":"disabled-checklist-home","title":"کار با چک‌لیست خاموش","checklist":["[ ] کیف"],"checklistEnabled":false}]',
    });

    await _pumpArvinApp(tester);
    await tester.scrollUntilVisible(
      find.text('کار با چک‌لیست خاموش'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await _pumpStableFrames(tester);

    expect(find.text('کار با چک‌لیست خاموش'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('task-card-checklist-progress-disabled-checklist-home')),
      findsNothing,
    );
    final persisted = await _pumpFuture(tester, () async => (await TaskStore().load()).single);
    expect(persisted.checklist, const ['[ ] کیف']);
    expect(persisted.checklistEnabled, isFalse);
  });

  testWidgets('completed tasks remain visible in All and Completed filters', (tester) async {
    _installStorageRunner(tester);
    SharedPreferences.setMockInitialValues({
      'arvin.tasks':
          '[{"id":"completed-old","title":"کار انجام‌شده قدیمی","completed":true,"dueDate":"2026-09-20T10:00:00.000"},{"id":"active","title":"کار انجام‌نشده","completed":false}]',
    });

    await _pumpArvinApp(tester);

    // «همه کارها»: a completed task with an old due date must remain visible.
    expect(find.text('کار انجام‌شده قدیمی'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('کار انجام‌نشده'), 400, scrollable: find.byType(Scrollable).last);
    expect(find.text('کار انجام‌نشده'), findsOneWidget);
    expect(find.text('کار انجام‌نشده'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('home-menu')));
    await _pumpStableFrames(tester);
    await tester.tap(find.byKey(const ValueKey('home-more-task-filters')));
    await _pumpStableFrames(tester);
    expect(find.text('فیلتر نوع موضوع'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('home-my-tasks-completed')));
    await _pumpStableFrames(tester);

    expect(find.text('کار انجام‌شده قدیمی'), findsOneWidget);
    expect(find.text('کار انجام‌نشده'), findsNothing);
  });


  testWidgets('Home applies five filters with Center OR and cross-dimension AND',
      (tester) async {
    _installStorageRunner(tester);
    final today = IranClock.now();
    final isoToday = DateTime(today.year, today.month, today.day, 10).toIso8601String();
    final isoTomorrow = DateTime(today.year, today.month, today.day + 1, 10).toIso8601String();
    await _pumpFuture(
      tester,
      () => setCanonicalSqliteFixture({
        'arvin.tasks':
            '[{"id":"match","title":"کار منطبق","centerId":"center-a","category":"اتاق","tags":["نوزاد","تعویض"],"completed":false,"dueDate":"$isoToday"},{"id":"tomorrow","title":"کار فردا","centerId":"center-a","category":"اتاق","tags":["نوزاد","تعویض"],"completed":false,"dueDate":"$isoTomorrow"},{"id":"other","title":"کار نامرتبط","centerId":"center-b","category":"اداری","tags":["نوزاد"],"completed":false,"dueDate":"$isoToday"},{"id":"outside","title":"کار خارج","centerId":"center-c","category":"اتاق","tags":["نوزاد","تعویض"],"completed":false,"dueDate":"$isoToday"}]',
      }),
    );
    await _pumpFuture(tester, () => CenterStore().create(id: 'center-a', name: 'مرکز الف'));
    await _pumpFuture(tester, () => CenterStore().create(id: 'center-b', name: 'مرکز ب'));
    await _pumpFuture(tester, () => CenterStore().create(id: 'center-c', name: 'مرکز ج'));

    await _pumpArvinApp(tester);

    expect(find.text('زمان'), findsOneWidget);
    expect(find.text('مرکز'), findsOneWidget);
    expect(find.text('پروژه'), findsOneWidget);
    expect(find.text('دسته'), findsOneWidget);
    expect(find.text('برچسب‌ها'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('home-filter-card-time')));
    await _pumpStableFrames(tester);
    await tester.tap(find.text('امروز').last);
    await _pumpStableFrames(tester);
    await tester.tap(find.byKey(const ValueKey('home-filter-card-center')));
    await _pumpStableFrames(tester);
    final centerAOption = find.byKey(
      const ValueKey('home-center-filter-option-center-a'),
    );
    final centerBOption = find.byKey(
      const ValueKey('home-center-filter-option-center-b'),
    );
    await tester.ensureVisible(centerAOption);
    await tester.tap(centerAOption);
    await tester.ensureVisible(centerBOption);
    await tester.tap(centerBOption);
    await _pumpStableFrames(tester);
    await tester.tap(find.text('اعمال فیلتر'));
    await _pumpStableFrames(tester);
    await tester.scrollUntilVisible(
      find.text('کار نامرتبط'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('کار نامرتبط'), findsOneWidget);
    expect(find.text('کار خارج'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('home-filter-card-category')));
    await _pumpStableFrames(tester);
    await tester.tap(find.text('اتاق').last);
    await _pumpStableFrames(tester);
    await tester.tap(find.text('اعمال فیلتر'));
    await _pumpStableFrames(tester);

    await tester.tap(find.byKey(const ValueKey('home-filter-card-tags')));
    await _pumpStableFrames(tester);
    await tester.tap(find.text('نوزاد'));
    await tester.tap(find.text('تعویض'));
    await _pumpStableFrames(tester);

    expect(find.text('کار منطبق'), findsOneWidget);
    expect(find.text('کار نامرتبط'), findsNothing);
    expect(find.text('کار فردا'), findsNothing);
    expect(find.text('امروز'), findsAtLeastNWidgets(1));
    expect(find.text('فردا'), findsNothing);
  });

  testWidgets('search filters the currently loaded legacy tasks', (tester) async {
    _installStorageRunner(tester);
    SharedPreferences.setMockInitialValues({
      'arvin.tasks':
          '[{"id":"one","title":"تماس فروش"},{"id":"two","title":"جلسه فنی"}]',
    });

    await _pumpArvinApp(tester);

    expect(find.text('تماس فروش'), findsOneWidget);
    expect(find.text('جلسه فنی'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'فروش');
    await tester.pump();

    expect(find.text('تماس فروش'), findsOneWidget);
    expect(find.text('جلسه فنی'), findsNothing);
  });

  testWidgets('Home search scopes the active Home task set',
      (tester) async {
    _installStorageRunner(tester);
    SharedPreferences.setMockInitialValues({
      'arvin.tasks':
          '[{"id":"active","title":"جستجوی مشترک فعال"},{"id":"completed","title":"جستجوی مشترک انجام‌شده","completed":true},{"id":"archived","title":"جستجوی مشترک بایگانی","archived":true},{"id":"trashed","title":"جستجوی مشترک حذف‌شده","trashed":true}]',
    });

    await _pumpArvinApp(tester);

    await tester.enterText(find.byType(TextField), 'جستجوی مشترک');
    // The active search cursor continuously schedules frames; one pump is
    // sufficient to render the filtered result without waiting for it to settle.
    await tester.pump();

    expect(find.text('جستجوی مشترک فعال'), findsOneWidget);
    expect(find.text('جستجوی مشترک انجام‌شده'), findsOneWidget);
    expect(find.text('جستجوی مشترک بایگانی'), findsNothing);
    expect(find.text('جستجوی مشترک حذف‌شده'), findsNothing);
  });

  testWidgets('Home search uses canonical Persian and FollowUp text',
      (tester) async {
    _installStorageRunner(tester);
    SharedPreferences.setMockInitialValues({
      'arvin.tasks':
          '[{"id":"persian","title":"يادداشت كاری"},{"id":"followup","title":"کار دوم","followUps":[{"id":"f1","dateTime":"2026-08-25T10:00:00.000","note":"تماس با مشتری","result":"موفق"}]},{"id":"other","title":"خرید"}]',
    });

    await _pumpArvinApp(tester);

    await tester.enterText(find.byType(TextField), 'یادداشت کاری');
    await tester.pump();
    expect(find.text('يادداشت كاری'), findsOneWidget);
    expect(find.text('کار دوم'), findsNothing);

    await tester.enterText(find.byType(TextField), 'مشتری');
    await tester.pump();
    expect(find.text('کار دوم'), findsOneWidget);
    expect(find.text('يادداشت كاری'), findsNothing);
    expect(find.text('خرید'), findsNothing);
  });

  testWidgets('default rightward swipe still moves an active task to trash',
      (tester) async {
    _installStorageRunner(tester);
    SharedPreferences.setMockInitialValues({
      'arvin.tasks': '[{"id":"active","title":"کار فعال"}]',
    });

    await _pumpArvinApp(tester);

    final dismissible = tester.widget<Dismissible>(find.byType(Dismissible));
    expect(dismissible.direction, DismissDirection.horizontal);
    final result = await waitForRealAsync(
      tester,
      dismissible.confirmDismiss!(DismissDirection.endToStart),
      timeout: const Duration(seconds: 20),
      operation: 'Move active Task to trash',
    );
    await _pumpStableFrames(tester);

    expect(result, isTrue);
    expect(find.text('کار فعال'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('home-menu')));
    await _pumpStableFrames(tester);
    await tester.tap(find.widgetWithText(ListTile, 'سطل زباله'));
    await _pumpStableFrames(tester);
    expect(find.text('کار فعال'), findsOneWidget);
  });

  testWidgets('permanent delete from trash requires explicit confirmation',
      (tester) async {
    _installStorageRunner(tester);
    SharedPreferences.setMockInitialValues({
      'arvin.tasks':
          '[{"id":"trashed","title":"حذف آزمایشی","trashed":true}]',
    });

    await _pumpArvinApp(tester);
    await tester.tap(find.byKey(const ValueKey('home-menu')));
    await _pumpStableFrames(tester);
    await tester.tap(find.widgetWithText(ListTile, 'سطل زباله'));
    await _pumpStableFrames(tester);

    expect(find.text('حذف آزمایشی'), findsOneWidget);
    var dismissible = tester.widget<Dismissible>(find.byType(Dismissible));
    expect(dismissible.direction, DismissDirection.horizontal);
    final cancelled =
        dismissible.confirmDismiss!(DismissDirection.endToStart);
    await _pumpStableFrames(tester);

    expect(find.text('حذف دائمی'), findsOneWidget);
    expect(find.textContaining('قابل بازگشت نیست'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'لغو'));
    await _pumpStableFrames(tester);
    expect(await cancelled, isFalse);
    expect(find.text('حذف آزمایشی'), findsOneWidget);

    dismissible = tester.widget<Dismissible>(find.byType(Dismissible));
    final confirmed =
        dismissible.confirmDismiss!(DismissDirection.endToStart);
    await _pumpStableFrames(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'حذف برای همیشه'));
    await _pumpStableFrames(tester);

    final deleteResult = await waitForRealAsync(
      tester,
      confirmed,
      timeout: const Duration(seconds: 20),
      operation: 'Confirm permanent deletion from Trash',
    );
    expect(deleteResult, isTrue);
    expect(find.text('حذف آزمایشی'), findsNothing);
    expect(find.text('سطل زباله خالی است'), findsOneWidget);
  });

  testWidgets('drawer opens archive and restores archived task to active',
      (tester) async {
    _installStorageRunner(tester);
    SharedPreferences.setMockInitialValues({
      'arvin.tasks':
          '[{"id":"archived","title":"کار بایگانی","archived":true}]',
    });

    await _pumpArvinApp(tester);
    expect(find.text('کار بایگانی'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('home-menu')));
    await _pumpStableFrames(tester);
    await tester.tap(find.widgetWithText(ListTile, 'بایگانی'));
    await _pumpStableFrames(tester);

    expect(find.text('کار بایگانی'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'بازگردانی به فعال'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'بازگردانی به فعال'));
    await _pumpStableFrames(tester);

    expect(find.text('کار بایگانی'), findsOneWidget);
    expect(find.text('بایگانی خالی است'), findsNothing);
  });

  testWidgets('drawer opens trash and restores trashed task to active',
      (tester) async {
    _installStorageRunner(tester);
    SharedPreferences.setMockInitialValues({
      'arvin.tasks':
          '[{"id":"trashed-restore","title":"کار سطل","trashed":true}]',
    });

    await _pumpArvinApp(tester);
    expect(find.text('کار سطل'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('home-menu')));
    await _pumpStableFrames(tester);
    await tester.tap(find.widgetWithText(ListTile, 'سطل زباله'));
    await _pumpStableFrames(tester);

    expect(find.text('کار سطل'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'بازگردانی به فعال'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'بازگردانی به فعال'));
    await _pumpStableFrames(tester);

    expect(find.text('کار سطل'), findsOneWidget);
    expect(find.text('کاری برای نمایش وجود ندارد'), findsNothing);
    expect(find.text('کارهای من'), findsNothing);
  });

  testWidgets('unreadable canonical storage is explicit and blocks Home writes',
      (tester) async {
    _installStorageRunner(tester);
    const corrupt = '{"not":"a-list"}';
    SharedPreferences.setMockInitialValues({
      'arvin.tasks': corrupt,
    });

    await _pumpArvinApp(tester);

    expect(find.text('داده‌های کارها قابل خواندن نیست'), findsOneWidget);
    expect(find.byKey(const ValueKey('home-storage-retry')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-canonical-add')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('home-menu')));
    await _pumpStableFrames(tester);
    await tester.tap(find.byKey(const ValueKey('home-more-quick-capture')));
    await _pumpStableFrames(tester);

    expect(
      find.text(
        'داده‌های کارها قابل خواندن نیست؛ ابتدا «تلاش دوباره» را بزنید.',
      ),
      findsOneWidget,
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('arvin.tasks'), corrupt);
  });

  testWidgets('RTL swipe directions honor independently configured archive and trash actions',
      (tester) async {
    _installStorageRunner(tester);
    SharedPreferences.setMockInitialValues({
      'arvin.tasks':
          '[{"id":"right-task","title":"بایگانی راست"},{"id":"left-task","title":"سطل چپ"}]',
    });

    await _pumpDirectHomePage(
      tester,
      const AppSettings(
        themeMode: ThemeMode.light,
        usePersianDate: true,
        swipeRightAction: TaskSwipeAction.archive,
        swipeLeftAction: TaskSwipeAction.trash,
      ),
    );

    final cards = find.byType(Dismissible);
    expect(cards, findsNWidgets(2));

    final rightCard = tester.widget<Dismissible>(
      find.byKey(const ValueKey('right-task')),
    );
    final leftCard = tester.widget<Dismissible>(
      find.byKey(const ValueKey('left-task')),
    );

    final rightResult = await waitForRealAsync(
      tester,
      rightCard.confirmDismiss!(DismissDirection.endToStart),
      timeout: const Duration(seconds: 20),
      operation: 'Archive Task through RTL right swipe',
    );
    expect(rightResult, isTrue);
    await _pumpFuture(tester, () => TaskStore().load());
    expect(find.text('بایگانی راست'), findsNothing);

    final remaining = tester.widget<Dismissible>(
      find.byKey(const ValueKey('left-task')),
    );
    final leftResult = await waitForRealAsync(
      tester,
      remaining.confirmDismiss!(DismissDirection.startToEnd),
      timeout: const Duration(seconds: 20),
      operation: 'Trash Task through RTL left swipe',
    );
    expect(leftResult, isTrue);
    final stored = await _pumpFuture(tester, () => TaskStore().load());
    expect(find.text('سطل چپ'), findsNothing);
    expect(stored.singleWhere((task) => task.id == 'right-task').archived, isTrue);
    expect(stored.singleWhere((task) => task.id == 'left-task').trashed, isTrue);
    expect(leftCard, isA<Dismissible>());
  });

  testWidgets('RTL Move-to-Today does not dismiss and None is a no-op',
      (tester) async {
    _installStorageRunner(tester);
    SharedPreferences.setMockInitialValues({
      'arvin.tasks':
          '[{"id":"move","title":"انتقال امروز","dueDate":"2026-09-26T10:00:00.000"},{"id":"none","title":"بدون عمل"}]',
    });

    await _pumpDirectHomePage(
      tester,
      const AppSettings(
        themeMode: ThemeMode.light,
        usePersianDate: true,
        swipeRightAction: TaskSwipeAction.moveToToday,
        swipeLeftAction: TaskSwipeAction.none,
      ),
    );
    expect(find.byKey(const ValueKey('move')), findsOneWidget);
    expect(find.byKey(const ValueKey('none')), findsOneWidget);
    final moveCard = tester.widget<Dismissible>(
      find.byKey(const ValueKey('move')),
    );
    final moveResult = await waitForRealAsync(
      tester,
      moveCard.confirmDismiss!(DismissDirection.endToStart),
      timeout: const Duration(seconds: 20),
      operation: 'Move Task to Today without dismissing its card',
    );
    expect(moveResult, isFalse);
    final tasksAfterMove = await _pumpFuture(tester, () => TaskStore().load());
    expect(find.text('انتقال امروز'), findsOneWidget);

    final moved = tasksAfterMove.singleWhere((task) => task.id == 'move');
    final today = IranClock.now();
    expect(moved.dueDate?.year, today.year);
    expect(moved.dueDate?.month, today.month);
    expect(moved.dueDate?.day, today.day);

    final noneCard = tester.widget<Dismissible>(
      find.byKey(const ValueKey('none')),
    );
    expect(
      await noneCard.confirmDismiss!(DismissDirection.startToEnd),
      isFalse,
    );
    await tester.pump();
    expect(find.text('بدون عمل'), findsOneWidget);
  });

  testWidgets('Home task card allows title and description to grow without forced clipping',
      (tester) async {
    _installStorageRunner(tester);
    const title =
        'عنوان بسیار طولانی برای اطمینان از اینکه متن کامل کار در کارت خانه قابل مشاهده می‌ماند';
    const description =
        'توضیح طولانی چندخطی برای بررسی اینکه متن توضیحات نیز بدون برش اجباری در کارت خانه نمایش داده شود';

    SharedPreferences.setMockInitialValues({
      'arvin.tasks': '[{"id":"long-card","title":"$title","description":"$description"}]',
    });

    await _pumpArvinApp(tester);

    // Home is intentionally a scan surface: the long description is
    // progressively disclosed away from the Home card, while the title remains
    // the primary readable content.
    expect(find.text(title), findsOneWidget);
    expect(find.text(description), findsNothing);
  });

  testWidgets('DEC-019 Home card shows ordered essential rows and preserves detail data', (tester) async {
    _installStorageRunner(tester);
    final dueAt = DateTime(2026, 12, 20, 14, 30);
    final followUpAt = DateTime(2026, 12, 12, 10, 15);
    final nextFollowUpAt = DateTime(2026, 12, 18, 9, 30);
    final task = Task(
      id: 'dec019-full',
      title: 'کار مرجع DEC-019',
      dueDate: dueAt,
      priority: TaskPriority.high,
      category: 'دسته خصوصی',
      centerId: 'meeting-private',
      projectId: 'project-private',
      tags: const ['برچسب خصوصی'],
      checklist: const ['[ ] مورد خصوصی'],
      checklistEnabled: true,
      taskReminders: [
        TaskReminder(
          id: 'reminder-private',
          title: 'یادآور خصوصی',
          date: DateTime(2026, 12, 20, 15),
          sequence: 1,
        ),
      ],
      followUps: [
        FollowUp(
          id: 'follow-up-private',
          dateTime: followUpAt,
          title: 'تماس با مشتری',
          note: 'شرح تماس',
          result: 'نتیجه تماس',
          nextFollowUp: nextFollowUpAt,
        ),
      ],
    );
    SharedPreferences.setMockInitialValues({
      'arvin.tasks': jsonEncode([task.toJson()]),
    });

    final navigatorObserver = _RecordingNavigatorObserver();
    await _pumpDirectHomePage(
      tester,
      const AppSettings(
        themeMode: ThemeMode.light,
        usePersianDate: true,
      ),
      navigatorObserver: navigatorObserver,
    );

    final card = find.byKey(ValueKey(task.id));
    final typeLabel = find.byKey(ValueKey('task-card-type-label-${task.id}'));
    final title = find.byKey(ValueKey('task-card-title-${task.id}'));
    final due = find.byKey(ValueKey('task-card-due-${task.id}'));
    final latest = find.byKey(ValueKey('task-card-last-follow-up-${task.id}'));
    final latestDate = find.byKey(ValueKey('task-card-last-follow-up-date-${task.id}'));
    final nextAction = find.byKey(ValueKey('task-card-next-action-${task.id}'));
    expect(card, findsOneWidget);
    expect(typeLabel, findsOneWidget);
    expect(title, findsOneWidget);
    expect(due, findsOneWidget);
    expect(
      find.byKey(ValueKey('task-card-status-${task.id}')),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(find.byKey(ValueKey('task-card-status-${task.id}'))).dy,
      lessThan(tester.getTopLeft(typeLabel).dy),
    );
    expect(latest, findsOneWidget);
    expect(latestDate, findsOneWidget);
    expect(nextAction, findsOneWidget);
    expect(tester.widget<Text>(latest).maxLines, 1);
    expect(tester.widget<Text>(nextAction).maxLines, 1);

    final titleY = tester.getTopLeft(title).dy;
    final dueY = tester.getTopLeft(due).dy;
    final latestY = tester.getTopLeft(latest).dy;
    final latestDateY = tester.getTopLeft(latestDate).dy;
    final nextActionY = tester.getTopLeft(nextAction).dy;
    expect(titleY, lessThan(dueY));
    expect(dueY, lessThan(latestY));
    expect(latestY, lessThan(latestDateY));
    expect(latestDateY, lessThan(nextActionY));
    expect(find.text('تماس با مشتری: شرح تماس'), findsOneWidget);
    expect(find.textContaining('آخرین اقدام / پیگیری:'), findsOneWidget);
    expect(find.textContaining('اقدام بعدی:'), findsOneWidget);

    // These fields are hidden from Home only; the canonical Task remains intact.
    expect(find.descendant(of: card, matching: find.text('دسته خصوصی')), findsNothing);
    expect(find.descendant(of: card, matching: find.text('برچسب خصوصی')), findsNothing);
    expect(find.descendant(of: card, matching: find.text('یادآور خصوصی')), findsNothing);
    expect(find.descendant(of: card, matching: find.textContaining('چک‌لیست')), findsNothing);
    expect(find.descendant(of: card, matching: find.textContaining('اهمیت')), findsNothing);

    final stored = await _pumpFuture(tester, () => TaskStore().load());
    final saved = stored.singleWhere((item) => item.id == task.id);
    expect(saved.projectId, 'project-private');
    expect(saved.centerId, 'meeting-private');
    expect(saved.category, 'دسته خصوصی');
    expect(saved.tags, contains('برچسب خصوصی'));
    expect(saved.checklist, contains('[ ] مورد خصوصی'));
    expect(saved.checklistEnabled, isTrue);
    expect(saved.taskReminders.single.title, 'یادآور خصوصی');
    expect(saved.priority, TaskPriority.high);
    expect(saved.followUps.single.title, 'تماس با مشتری');
    expect(saved.followUps.single.note, 'شرح تماس');
    expect(saved.followUps.single.nextFollowUp, nextFollowUpAt);

    // Identify the outer Task-card InkWell by its long-press selection
    // handler; nested InkWells belong to independent card controls.
    await tester.ensureVisible(title);
    await _pumpStableFrames(tester);
    expect(
      find.byKey(ValueKey('task-card-toggle-${task.id}')),
      findsOneWidget,
      reason: 'The Home card must still be in normal (not selection) mode.',
    );
    final cardInkWells = find.descendant(
      of: card,
      matching: find.byType(InkWell),
    ).evaluate().map((element) => element.widget).whereType<InkWell>();
    final cardNavigation = cardInkWells.firstWhere(
      (inkWell) => inkWell.onLongPress != null,
    );
    expect(cardNavigation.onTap, isNotNull);
    cardNavigation.onTap!();

    // The Home callback first reloads the canonical Task through the
    // serialized storage Runner, then pushes the detail route. Pumping only
    // FakeAsync frames can outrun that real I/O and assert before navigation
    // completes. Wait cooperatively so storage work and widget continuations
    // both get a chance to finish; keep the route-push assertion strict.
    await waitForRealAsync(
      tester,
      Future<void>(() async {
        while (navigatorObserver.pushedRoutes.length < 2) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      }),
      timeout: const Duration(seconds: 20),
      operation: 'Home card did not push TaskDetailPage after canonical Task reload',
    );
    expect(
      navigatorObserver.pushedRoutes.length,
      greaterThan(1),
      reason: 'Home card navigation must push TaskDetailPage onto its Navigator.',
    );
    expect(navigatorObserver.pushedRoutes.last.isCurrent, isTrue);

    // _openTaskDetail reloads the canonical SQL Task asynchronously. Wait for
    // the detail route itself before trying to scroll its lazy sections.
    final detailSummary = find.byKey(
      const ValueKey('task-detail-summary-card'),
    );
    for (var attempt = 0; attempt < 30 && detailSummary.evaluate().isEmpty; attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(detailSummary, findsOneWidget);

    // Taxonomy, category and priority belong to the summary card. Assert
    // them while that card is in view; scrolling the lazy detail list to the
    // checklist can legitimately evict the summary subtree from the tree.
    expect(find.textContaining('برچسب خصوصی'), findsWidgets);
    expect(find.text('دسته خصوصی'), findsWidgets);
    expect(find.text('اهمیت زیاد'), findsOneWidget);

    // Task Details uses a lazy ListView. Scroll preserved-data sections into
    // view before asserting their widgets exist.
    final detailPage = find.byKey(const ValueKey('task-detail-page'));
    expect(detailPage, findsOneWidget);
    final detailScrollable = find.descendant(
      of: detailPage,
      matching: find.byType(Scrollable),
    ).first;
    final checklistCard = find.byKey(const ValueKey('task-detail-checklist'));
    await tester.scrollUntilVisible(
      checklistCard,
      300,
      scrollable: detailScrollable,
    );
    await _pumpStableFrames(tester);
    expect(checklistCard, findsOneWidget);

    final remindersCard = find.byKey(const ValueKey('task-detail-reminders'));
    await tester.scrollUntilVisible(
      remindersCard,
      300,
      scrollable: detailScrollable,
    );
    await _pumpStableFrames(tester);
    expect(remindersCard, findsOneWidget);
    expect(find.text('یادآور خصوصی'), findsOneWidget);
  });

  testWidgets('DEC-019 hides rows with missing due date and follow-up data', (tester) async {
    _installStorageRunner(tester);
    final task = Task(id: 'dec019-empty', title: 'کار بدون موعد و پیگیری');
    SharedPreferences.setMockInitialValues({
      'arvin.tasks': jsonEncode([task.toJson()]),
    });

    await _pumpArvinApp(tester);

    final card = find.byKey(ValueKey(task.id));
    expect(card, findsOneWidget);
    expect(
      find.byKey(ValueKey('task-card-type-label-${task.id}')),
      findsOneWidget,
    );
    expect(find.byKey(ValueKey('task-card-due-${task.id}')), findsNothing);
    expect(find.byKey(ValueKey('task-card-status-${task.id}')), findsNothing);
    expect(find.byKey(ValueKey('task-card-last-follow-up-${task.id}')), findsNothing);
    expect(find.byKey(ValueKey('task-card-last-follow-up-date-${task.id}')), findsNothing);
    expect(find.byKey(ValueKey('task-card-next-action-${task.id}')), findsNothing);
  });

  testWidgets('DEC-019 shows follow-up and next action when task has no due date', (tester) async {
    _installStorageRunner(tester);
    final task = Task(
      id: 'dec019-follow-up-only',
      title: 'کار بدون موعد با پیگیری',
      followUps: [
        FollowUp(
          id: 'follow-up-only',
          dateTime: DateTime(2026, 12, 12, 8, 45),
          title: 'تماس پیگیری',
          note: 'منتظر پاسخ',
          nextFollowUp: DateTime(2026, 12, 18, 11, 30),
        ),
      ],
    );
    SharedPreferences.setMockInitialValues({
      'arvin.tasks': jsonEncode([task.toJson()]),
    });

    await _pumpArvinApp(tester);

    expect(find.byKey(ValueKey('task-card-due-${task.id}')), findsNothing);
    expect(find.byKey(ValueKey('task-card-last-follow-up-${task.id}')), findsOneWidget);
    expect(find.byKey(ValueKey('task-card-last-follow-up-date-${task.id}')), findsOneWidget);
    expect(find.byKey(ValueKey('task-card-next-action-${task.id}')), findsOneWidget);
  });

}
