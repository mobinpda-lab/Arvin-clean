import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arvin/main.dart';
import 'package:arvin/services/app_settings_service.dart';
import 'package:arvin/services/task_store.dart';



// Avoid waiting for global ticker idleness: the app shell may keep cursor and
// repeating animation tickers active after the requested UI work is complete.
Future<void> _pumpStableFrames(WidgetTester tester) async {
  for (var frame = 0; frame < 10; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  test('Swipe action labels retain Persian wording while retired action stays unavailable', () {
    final source = File('lib/settings_page.dart').readAsStringSync();
    expect(source, contains("TaskSwipeAction.complete => 'انجام‌شدن'"));
    expect(source, contains("TaskSwipeAction.convertToFollowUp => 'ثبت پیگیری'"));
    expect(source, contains('where((action) => action != TaskSwipeAction.convertToFollowUp)'));
  });

  setUp(() async {
    await TaskStore.resetTestDatabase();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('RTL physical right swipe uses the configured right action',
      (tester) async {
    final settings = const AppSettings(
      themeMode: ThemeMode.light,
      usePersianDate: true,
      swipeRightAction: TaskSwipeAction.archive,
      swipeLeftAction: TaskSwipeAction.trash,
    );

    SharedPreferences.setMockInitialValues({
      'arvin.tasks': '[{"id":"rtl-right","title":"حرکت به راست"}]',
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: HomePage(settings: settings),
        ),
      ),
    );
    await _pumpStableFrames(tester);

    final dismissible = tester.widget<Dismissible>(find.byType(Dismissible));
    final result =
        await dismissible.confirmDismiss!(DismissDirection.endToStart);
    await _pumpStableFrames(tester);

    expect(result, isTrue);
    expect(find.text('حرکت به راست'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('home-menu')));
    await _pumpStableFrames(tester);
    await tester.tap(find.widgetWithText(ListTile, 'بایگانی'));
    await _pumpStableFrames(tester);

    expect(find.text('حرکت به راست'), findsOneWidget);
  });

  testWidgets('RTL Move-to-Today keeps the task and does not dismiss it',
      (tester) async {
    const taskTitle = 'انتقال به امروز بدون حذف';

    final settings = const AppSettings(
      themeMode: ThemeMode.light,
      usePersianDate: true,
      swipeRightAction: TaskSwipeAction.moveToToday,
      swipeLeftAction: TaskSwipeAction.none,
    );

    SharedPreferences.setMockInitialValues({
      'arvin.tasks':
          '[{"id":"move-today","title":"$taskTitle","dueDate":"2026-09-20T10:00:00.000Z"}]',
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: HomePage(settings: settings),
        ),
      ),
    );
    await _pumpStableFrames(tester);

    final dismissible = tester.widget<Dismissible>(find.byType(Dismissible));
    final result =
        await dismissible.confirmDismiss!(DismissDirection.endToStart);
    await _pumpStableFrames(tester);

    expect(result, isFalse);
    expect(find.text(taskTitle), findsOneWidget);
    expect(find.text('«$taskTitle» به امروز منتقل شد'), findsOneWidget);
  });

  testWidgets('RTL physical left swipe uses the configured left action',
      (tester) async {
    final settings = const AppSettings(
      themeMode: ThemeMode.light,
      usePersianDate: true,
      swipeRightAction: TaskSwipeAction.archive,
      swipeLeftAction: TaskSwipeAction.trash,
    );

    SharedPreferences.setMockInitialValues({
      'arvin.tasks': '[{"id":"rtl-left","title":"حرکت به چپ"}]',
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: HomePage(settings: settings),
        ),
      ),
    );
    await _pumpStableFrames(tester);

    final dismissible = tester.widget<Dismissible>(find.byType(Dismissible));
    final result =
        await dismissible.confirmDismiss!(DismissDirection.startToEnd);
    await _pumpStableFrames(tester);

    expect(result, isTrue);
    expect(find.text('حرکت به چپ'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('home-menu')));
    await _pumpStableFrames(tester);
    await tester.tap(find.widgetWithText(ListTile, 'سطل زباله'));
    await _pumpStableFrames(tester);

    expect(find.text('حرکت به چپ'), findsOneWidget);
  });


  testWidgets('RTL right swipe rejects the retired Follow-up action without mutation',
      (tester) async {
    const taskId = 'rtl-convert-right';
    const taskTitle = 'تبدیل به پیگیری از راست';
    const settings = AppSettings(
      themeMode: ThemeMode.light,
      usePersianDate: true,
      swipeRightAction: TaskSwipeAction.convertToFollowUp,
      swipeLeftAction: TaskSwipeAction.none,
    );
    SharedPreferences.setMockInitialValues({
      'arvin.tasks': '[{"id":"$taskId","title":"$taskTitle"}]',
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: HomePage(settings: settings),
        ),
      ),
    );
    await _pumpStableFrames(tester);

    final dismissible = tester.widget<Dismissible>(find.byType(Dismissible).first);
    final result = await dismissible.confirmDismiss!(DismissDirection.endToStart);
    await _pumpStableFrames(tester);

    expect(result, isFalse);
    expect(find.text('ثبت پیگیری'), findsNothing);
    expect(find.text(taskTitle), findsOneWidget);
    final stored = await TaskStore().load();
    expect(stored, hasLength(1));
    expect(stored.single.id, taskId);
    expect(stored.single.followUpEnabled, isFalse);
    expect(stored.single.completed, isFalse);
    expect(stored.single.completedAt, isNull);
    expect(stored.single.followUps, isEmpty);
  });

  testWidgets('RTL left swipe rejects the retired Follow-up action without mutation',
      (tester) async {
    const taskId = 'rtl-convert-left';
    const taskTitle = 'تبدیل به پیگیری از چپ';
    const settings = AppSettings(
      themeMode: ThemeMode.light,
      usePersianDate: true,
      swipeRightAction: TaskSwipeAction.none,
      swipeLeftAction: TaskSwipeAction.convertToFollowUp,
    );
    SharedPreferences.setMockInitialValues({
      'arvin.tasks': '[{"id":"$taskId","title":"$taskTitle"}]',
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: HomePage(settings: settings),
        ),
      ),
    );
    await _pumpStableFrames(tester);

    final dismissible = tester.widget<Dismissible>(find.byType(Dismissible).first);
    final result = await dismissible.confirmDismiss!(DismissDirection.startToEnd);
    await _pumpStableFrames(tester);

    expect(result, isFalse);
    expect(find.text('ثبت پیگیری'), findsNothing);
    expect(find.text(taskTitle), findsOneWidget);
    final stored = await TaskStore().load();
    expect(stored, hasLength(1));
    expect(stored.single.id, taskId);
    expect(stored.single.followUpEnabled, isFalse);
    expect(stored.single.completed, isFalse);
    expect(stored.single.completedAt, isNull);
    expect(stored.single.followUps, isEmpty);
  });

}
