import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/canonical_sqlite_fixture.dart';
import 'support/async_page_harness.dart';



// Avoid waiting for global ticker idleness: the app shell may keep cursor and
// repeating animation tickers active after the requested UI work is complete.
Future<void> _pumpStableFrames(WidgetTester tester) async {
  for (var frame = 0; frame < 10; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await setCanonicalSqliteFixture({
      'arvin.tasks': '[\n        {"id":"active","title":"کار فعال","category":"اداری","tags":["مهم"],"completed":false},\n        {"id":"done","title":"کار انجام شده","category":"شخصی","completed":true},\n        {"id":"late","title":"کار عقب افتاده","completed":false,"dueDate":"2020-01-01T08:00:00.000"},\n        {"id":"archived","title":"کار بایگانی","archived":true}\n      ]',
    });
  });

  testWidgets('Home exposes all five final filter dimensions', (tester) async {
    await pumpArvinAppAndWaitForHomeLoad(tester);

    expect(find.text('زمان'), findsOneWidget);
    expect(find.text('مرکز'), findsOneWidget);
    expect(find.text('پروژه'), findsOneWidget);
    expect(find.text('دسته'), findsOneWidget);
    expect(find.text('برچسب‌ها'), findsOneWidget);

    final scrollable = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(find.byKey(const ValueKey('active')), 400, scrollable: scrollable);
    expect(find.text('کار فعال'), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('done')), 400, scrollable: scrollable);
    expect(find.text('کار انجام شده'), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('late')), 400, scrollable: scrollable);
    expect(find.text('کار عقب افتاده'), findsOneWidget);

    expect(find.text('کار بایگانی'), findsNothing);
  });

  testWidgets('Home notification remains physically left of menu in RTL',
      (tester) async {
    await pumpArvinAppAndWaitForHomeLoad(tester);

    final notificationCenter = tester.getCenter(
      find.byKey(const ValueKey('home-notifications')),
    );
    final menuCenter = tester.getCenter(find.byKey(const ValueKey('home-menu')));

    expect(notificationCenter.dx, greaterThan(menuCenter.dx));
  });

  testWidgets('Home keeps core controls reachable on a short Android viewport',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 1800);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpArvinAppAndWaitForHomeLoad(tester);

    expect(find.text('بسم الله الرحمن الرحیم'), findsOneWidget);
    expect(find.byKey(const ValueKey('home-canonical-search')), findsOneWidget);
    expect(find.text('زمان'), findsOneWidget);
    expect(find.text('پروژه'), findsOneWidget);
    expect(find.text('مرکز'), findsOneWidget);
    expect(find.text('دسته'), findsOneWidget);
    expect(find.text('برچسب‌ها'), findsOneWidget);
    expect(find.byKey(const ValueKey('home-canonical-add')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home grouping does not mutate canonical task storage',
      (tester) async {
    await pumpArvinAppAndWaitForHomeLoad(tester);

    final prefs = await SharedPreferences.getInstance();
    final before = prefs.getString('arvin.tasks');

    await tester.tap(find.text('دسته'));
    await _pumpStableFrames(tester);
    await tester.tap(find.byTooltip('بستن').last);
    await _pumpStableFrames(tester);
    await tester.tap(find.text('برچسب‌ها'));
    await _pumpStableFrames(tester);

    expect(prefs.getString('arvin.tasks'), before);
  });
  testWidgets('Home time filter exposes precise date and time range controls',
      (tester) async {
    await pumpArvinAppAndWaitForHomeLoad(tester);

    await tester.tap(find.text('زمان'));
    await _pumpStableFrames(tester);

    final sheetScrollable = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(find.text('از تاریخ'), 300, scrollable: sheetScrollable);
    expect(find.text('از تاریخ'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('تا تاریخ'), 300, scrollable: sheetScrollable);
    expect(find.text('تا تاریخ'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('از ساعت'), 300, scrollable: sheetScrollable);
    expect(find.text('از ساعت'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('تا ساعت'), 300, scrollable: sheetScrollable);
    expect(find.text('تا ساعت'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('اعمال بازه'), 300, scrollable: sheetScrollable);
    expect(find.text('اعمال بازه'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.ancestor(
      of: find.text('اعمال بازه'),
      matching: find.byType(FilledButton),
    ).first).onPressed, isNull);
  });

}
