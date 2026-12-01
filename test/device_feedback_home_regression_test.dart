import 'package:arvin/main.dart';
import 'package:arvin/services/task_storage_lock.dart';
import 'package:arvin/services/task_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/flutter_async_cleanup.dart';

Future<T> _pumpStorage<T>(
  WidgetTester tester,
  Future<T> Function() operation,
) async {
  final value = await waitForRealAsync(
    tester,
    operation(),
    timeout: const Duration(seconds: 20),
    operation: 'Home regression test storage operation',
  );
  await tester.pump();
  return value;
}

void _installStorageRunner(WidgetTester tester) {
  TaskStorageLock.setWorkRunnerForTesting(
    (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
  );
  addTearDown(() async {
    await _pumpStorage(tester, TaskStore.resetTestDatabase);
    TaskStorageLock.resetWorkRunnerForTesting();
  });
}

Future<void> _pumpHome(WidgetTester tester) async {
  // Home may retain repeating animation tickers; settle is unbounded in that case.
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Home keeps backup in the More menu instead of the header',
      (tester) async {
    _installStorageRunner(tester);
    await _pumpStorage(tester, TaskStore.resetTestDatabase);
    await tester.pumpWidget(const ArvinApp());
    await _pumpHome(tester);

    expect(find.byKey(const ValueKey('home-menu')), findsOneWidget);
    expect(find.byTooltip('پشتیبان'), findsNothing);
    expect(find.byIcon(Icons.backup_outlined), findsNothing);

    await tester.tap(find.byKey(const ValueKey('home-menu')));
    await _pumpHome(tester);

    expect(find.byIcon(Icons.backup_outlined), findsOneWidget);
    expect(find.text('پشتیبان‌گیری'), findsOneWidget);
  });

  testWidgets('Home uses the canonical header identity block', (tester) async {
    _installStorageRunner(tester);
    await _pumpStorage(tester, TaskStore.resetTestDatabase);
    await tester.pumpWidget(const ArvinApp());
    await _pumpHome(tester);

    expect(find.byType(AppBar), findsNothing);
    expect(find.byKey(const ValueKey('home-bismillah')), findsOneWidget);
    expect(find.text('بسم الله الرحمن الرحیم'), findsOneWidget);
    expect(find.byKey(const ValueKey('home-title-block')), findsOneWidget);
    expect(find.text('مدیریت کارها و پیگیری آروین'), findsOneWidget);
    expect(find.byKey(const ValueKey('home-canonical-search')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-notifications')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-menu')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-canonical-add')), findsOneWidget);
  });

  testWidgets('compact Home keeps Task card and add action clear of navigation',
      (tester) async {
    _installStorageRunner(tester);
    await _pumpStorage(tester, TaskStore.resetTestDatabase);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'arvin.tasks': '[{"id":"compact-task","title":"کار جمع‌وجور"}]',
    });

    await tester.pumpWidget(const ArvinApp());
    await _pumpHome(tester);

    final task = find.byKey(const ValueKey('compact-task'));
    final taskCard = find.descendant(of: task, matching: find.byType(Padding)).first;
    final add = find.byKey(const ValueKey('home-canonical-add'));
    final addBounds = find.byKey(const ValueKey('home-compact-add-bounds'));
    final moreNavigation = find.byKey(const ValueKey('primary-nav-more'));
    final navigationPadding = find.descendant(
      of: moreNavigation,
      matching: find.byType(Padding),
    ).first;
    expect(task, findsOneWidget);
    expect(taskCard, findsOneWidget);
    expect(add, findsOneWidget);
    expect(addBounds, findsOneWidget);
    expect(moreNavigation, findsOneWidget);
    expect(navigationPadding, findsOneWidget);

    final taskRect = tester.getRect(taskCard);
    final listViewportRect = tester.getRect(
      find.byKey(const ValueKey('home-task-list-viewport')),
    );
    final addRect = tester.getRect(addBounds);
    final navigationRect = tester.getRect(navigationPadding);
    expect(taskRect.bottom, lessThanOrEqualTo(listViewportRect.bottom));
    expect(listViewportRect.bottom, lessThanOrEqualTo(addRect.top));
    expect(addRect.bottom, lessThanOrEqualTo(navigationRect.top));
    expect(tester.takeException(), isNull);
  });

  testWidgets('normal-height Home keeps empty groups and floating add action',
      (tester) async {
    _installStorageRunner(tester);
    await _pumpStorage(tester, TaskStore.resetTestDatabase);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'arvin.tasks': '[{"id":"normal-task","title":"کار عادی"}]',
    });

    await tester.pumpWidget(const ArvinApp());
    await _pumpHome(tester);

    expect(find.byKey(const ValueKey('home-canonical-add')), findsOneWidget);
    expect(find.text('تاریخ‌گذشته'), findsOneWidget);
    expect(find.text('امروز'), findsOneWidget);
    expect(find.text('فردا'), findsOneWidget);
    expect(find.text('آینده'), findsOneWidget);
    expect(find.text('فاقد زمان'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('RTL swipe mapping remains configurable and data-safe',
      (tester) async {
    _installStorageRunner(tester);
    await _pumpStorage(tester, TaskStore.resetTestDatabase);
    SharedPreferences.setMockInitialValues({
      'arvin.tasks':
          '[{"id":"archive-me","title":"برای بایگانی"},{"id":"trash-me","title":"برای حذف"}]',
    });

    await tester.pumpWidget(const ArvinApp());
    await _pumpHome(tester);

    final dismissibles =
        tester.widgetList<Dismissible>(find.byType(Dismissible)).toList();
    expect(dismissibles, hasLength(2));

    final archiveDismissible = dismissibles.firstWhere(
      (item) => item.key == const ValueKey('archive-me'),
    );
    final trashDismissible = dismissibles.firstWhere(
      (item) => item.key == const ValueKey('trash-me'),
    );

    expect(archiveDismissible.direction, DismissDirection.horizontal);
    expect(trashDismissible.direction, DismissDirection.horizontal);
    final dismissed = await _pumpStorage(
      tester,
      () => archiveDismissible.confirmDismiss!(DismissDirection.startToEnd),
    );
    expect(dismissed, isTrue);
    await _pumpHome(tester);

    expect(find.text('برای بایگانی'), findsNothing);
    expect(find.text('برای حذف'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('home-menu')));
    await _pumpHome(tester);
    await tester.tap(find.widgetWithText(ListTile, 'بایگانی'));
    await _pumpHome(tester);
    expect(find.text('برای بایگانی'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'بازگردانی به فعال'));
    await _pumpHome(tester);

    expect(find.text('برای بایگانی'), findsOneWidget);
    expect(find.text('برای حذف'), findsOneWidget);
  });
}
