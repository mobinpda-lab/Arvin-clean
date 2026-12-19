import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arvin/main.dart';
import 'package:arvin/arvin_colors.dart';
import 'package:arvin/models/center.dart' as domain;
import 'package:arvin/models/task.dart';
import 'package:arvin/services/center_store.dart';
import 'package:arvin/home/home_filter_ui.dart';
import 'package:arvin/services/iran_clock.dart';
import 'package:arvin/services/task_store.dart';
import '../support/canonical_sqlite_fixture.dart';



// Avoid waiting for global ticker idleness: the app shell may keep cursor and
// repeating animation tickers active after the requested UI work is complete.
Future<void> _pumpStableFrames(WidgetTester tester) async {
  for (var frame = 0; frame < 10; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('Home renders five collapsible time groups and hides empty filtered groups', (tester) async {
    await TaskStore.resetTestDatabase();
    addTearDown(() => TaskStore.resetTestDatabase());
    final now = IranClock.now();
    final today = DateTime(now.year, now.month, now.day, 10);
    final tomorrow = today.add(const Duration(days: 1));
    final future = today.add(const Duration(days: 4));
    final past = today.subtract(const Duration(days: 1));
    await setCanonicalSqliteFixture({'arvin.tasks':
      '[{"id":"past","title":"گذشته","dueDate":"${past.toIso8601String()}"},{"id":"completed-past","title":"گذشته تکمیل‌شده","dueDate":"${past.toIso8601String()}","completed":true},{"id":"today","title":"امروز","dueDate":"${today.toIso8601String()}"},{"id":"tomorrow","title":"کار فردا","dueDate":"${tomorrow.toIso8601String()}"},{"id":"future","title":"آینده","dueDate":"${future.toIso8601String()}"},{"id":"none","title":"بی‌زمان"}]'});

    await tester.pumpWidget(const ArvinApp());
    await _pumpStableFrames(tester);

    expect(find.text('تاریخ‌گذشته'), findsOneWidget);
    expect(find.text('گذشته تکمیل‌شده'), findsOneWidget);
    expect(find.text('امروز'), findsAtLeastNWidgets(1));
    expect(find.byKey(const ValueKey('home-filter-card-time')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-filter-card-project')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-filter-card-category')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-filter-card-tags')), findsOneWidget);

    final scrollable = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(find.byKey(const ValueKey('home-group-tomorrow')), 400, scrollable: scrollable);
    expect(find.byKey(const ValueKey('home-group-tomorrow')), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('home-group-future')), 400, scrollable: scrollable);
    expect(find.byKey(const ValueKey('home-group-future')), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('home-group-no_date')), 400, scrollable: scrollable);
    expect(find.byKey(const ValueKey('home-group-no_date')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('home-filter-card-time')));
    await _pumpStableFrames(tester);
    await tester.tap(find.text('امروز').last);
    await _pumpStableFrames(tester);

    expect(find.byKey(const ValueKey('home-group-today')), findsOneWidget);
    expect(find.text('تاریخ‌گذشته'), findsNothing);
    expect(find.byKey(const ValueKey('home-group-tomorrow')), findsNothing);
    expect(find.text('آینده'), findsNothing);
    expect(find.text('فاقد زمان'), findsNothing);
  });

  testWidgets('Home filter cards reduce vertical density on compact screens', (tester) async {
    Widget buildFilter(Size size) => MediaQuery(
      data: MediaQueryData(size: size),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Row(
          children: [
            HomeFilterCard(
              dimension: HomeFilterDimension.time,
              title: 'زمان',
              value: 'امروز',
              accent: ArvinColors.primary,
              soft: ArvinColors.primarySoft,
              icon: Icons.schedule_rounded,
              onTap: () {},
            ),
          ],
        ),
      ),
    );

    await tester.pumpWidget(buildFilter(const Size(320, 640)));
    expect(
      tester.getSize(find.byKey(const ValueKey('home-filter-card-time'))).height,
      72,
    );

    await tester.pumpWidget(buildFilter(const Size(320, 800)));
    // The same AnimatedContainer transitions from 72 px to 88 px.
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      tester.getSize(find.byKey(const ValueKey('home-filter-card-time'))).height,
      88,
    );
  });

  testWidgets('Home multi-tag selection is OR within Tags and excludes unmatched tasks', (tester) async {
    await TaskStore.resetTestDatabase();
    addTearDown(() => TaskStore.resetTestDatabase());
    await setCanonicalSqliteFixture({
      'arvin.tasks':
      '[{"id":"tag-first","title":"فقط برچسب اول","tags":["برچسب اول"]},'
      '{"id":"tag-second","title":"فقط برچسب دوم","tags":["برچسب دوم"]},'
      '{"id":"tag-both","title":"هر دو برچسب","tags":["برچسب اول","برچسب دوم"]},'
      '{"id":"tag-other","title":"برچسب نامرتبط","tags":["برچسب دیگر"]}]',
    });
    await TaskStore().load();

    await tester.pumpWidget(const ArvinApp());
    await _pumpStableFrames(tester);
    await tester.tap(find.byKey(const ValueKey('home-filter-card-tags')));
    await _pumpStableFrames(tester);

    await tester.tap(find.text('برچسب اول'));
    await _pumpStableFrames(tester);
    await tester.tap(find.text('برچسب دوم'));
    await _pumpStableFrames(tester);
    expect(find.byTooltip('بستن'), findsOneWidget);
    await tester.tap(find.byTooltip('بستن'));
    await _pumpStableFrames(tester);

    // Closing a staged filter sheet must discard unconfirmed selections.
    expect(find.text('برچسب نامرتبط'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('home-filter-card-tags')));
    await _pumpStableFrames(tester);
    await tester.tap(find.text('برچسب اول'));
    await _pumpStableFrames(tester);
    await tester.tap(find.text('برچسب دوم'));
    await _pumpStableFrames(tester);
    await tester.tap(find.text('اعمال فیلتر'));
    await _pumpStableFrames(tester);

    expect(find.text('فقط برچسب اول'), findsOneWidget);
    expect(find.text('فقط برچسب دوم'), findsOneWidget);
    expect(find.text('هر دو برچسب'), findsOneWidget);
    expect(find.text('برچسب نامرتبط'), findsNothing);
  });

  testWidgets(
      'Home combines multi-center OR and multi-tag OR with AND across dimensions',
      (tester) async {
    await TaskStore.resetTestDatabase();
    addTearDown(() => TaskStore.resetTestDatabase());

    final timestamp = DateTime.utc(2026, 11, 30);
    await CenterStore().upsert(<domain.Center>[
      domain.Center(
        id: 'home-center-a',
        name: 'مرکز الف',
        createdAt: timestamp,
        updatedAt: timestamp,
      ),
      domain.Center(
        id: 'home-center-b',
        name: 'مرکز ب',
        createdAt: timestamp,
        updatedAt: timestamp,
      ),
    ]);
    await TaskStore().save(<Task>[
      Task(
        id: 'home-center-a-tag-a',
        title: 'کار مرکز الف با برچسب الف',
        centerId: 'home-center-a',
        tags: const <String>['برچسب الف'],
      ),
      Task(
        id: 'home-center-b-tag-b',
        title: 'کار مرکز ب با برچسب ب',
        centerId: 'home-center-b',
        tags: const <String>['برچسب ب'],
      ),
      Task(
        id: 'home-center-a-tag-other',
        title: 'کار مرکز الف با برچسب دیگر',
        centerId: 'home-center-a',
        tags: const <String>['برچسب دیگر'],
      ),
      Task(
        id: 'home-no-center-tag-a',
        title: 'کار بدون مرکز با برچسب الف',
        tags: const <String>['برچسب الف'],
      ),
      Task(
        id: 'home-center-b-tag-other',
        title: 'کار مرکز ب با برچسب دیگر',
        centerId: 'home-center-b',
        tags: const <String>['برچسب دیگر'],
      ),
    ]);

    await tester.pumpWidget(const ArvinApp());
    await _pumpStableFrames(tester);

    expect(find.byKey(const ValueKey('home-filter-card-center')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('home-filter-card-center')));
    await _pumpStableFrames(tester);
    await tester.tap(find.text('مرکز الف'));
    await _pumpStableFrames(tester);
    await tester.tap(find.text('مرکز ب'));
    await _pumpStableFrames(tester);
    await tester.tap(find.text('اعمال فیلتر'));
    await _pumpStableFrames(tester);

    await tester.tap(find.byKey(const ValueKey('home-filter-card-tags')));
    await _pumpStableFrames(tester);
    await tester.tap(find.text('برچسب الف'));
    await _pumpStableFrames(tester);
    await tester.tap(find.text('برچسب ب'));
    await _pumpStableFrames(tester);
    await tester.tap(find.text('اعمال فیلتر'));
    await _pumpStableFrames(tester);

    // Two Centers are OR-combined, and two Tags are OR-combined. The
    // Center and Tag dimensions are AND-combined in the actual Home list.
    expect(find.text('کار مرکز الف با برچسب الف'), findsOneWidget);
    expect(find.text('کار مرکز ب با برچسب ب'), findsOneWidget);
    expect(find.text('کار مرکز الف با برچسب دیگر'), findsNothing);
    expect(find.text('کار بدون مرکز با برچسب الف'), findsNothing);
    expect(find.text('کار مرکز ب با برچسب دیگر'), findsNothing);

    await tester.tap(find.text('پاک کردن فیلترها'));
    await _pumpStableFrames(tester);
    expect(find.text('کار مرکز الف با برچسب الف'), findsOneWidget);
    expect(find.text('کار مرکز ب با برچسب ب'), findsOneWidget);
    expect(find.text('کار مرکز الف با برچسب دیگر'), findsOneWidget);
    expect(find.text('کار بدون مرکز با برچسب الف'), findsOneWidget);
    expect(find.text('کار مرکز ب با برچسب دیگر'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('home-filter-card-center')));
    await _pumpStableFrames(tester);
    await tester.tap(find.text('بدون مرکز'));
    await _pumpStableFrames(tester);
    await tester.tap(find.text('اعمال فیلتر'));
    await _pumpStableFrames(tester);
    expect(find.text('کار بدون مرکز با برچسب الف'), findsOneWidget);
    expect(find.text('کار مرکز الف با برچسب الف'), findsNothing);
    expect(find.text('کار مرکز ب با برچسب ب'), findsNothing);
  });

  testWidgets('Home Center filter searches Persian Center names before applying selection',
      (tester) async {
    await TaskStore.resetTestDatabase();
    addTearDown(() => TaskStore.resetTestDatabase());
    await setCanonicalSqliteFixture({});
    final timestamp = DateTime.utc(2026, 11, 30);
    await CenterStore().upsert(<domain.Center>[
      domain.Center(
        id: 'center-search-a',
        name: 'مرکز الف',
        createdAt: timestamp,
        updatedAt: timestamp,
      ),
      domain.Center(
        id: 'center-search-b',
        name: 'مرکز ب',
        createdAt: timestamp,
        updatedAt: timestamp,
      ),
    ]);
    await TaskStore().save(<Task>[
      Task(id: 'center-search-task-a', title: 'کار مرکز الف', centerId: 'center-search-a'),
      Task(id: 'center-search-task-b', title: 'کار مرکز ب', centerId: 'center-search-b'),
    ]);

    await tester.pumpWidget(const ArvinApp());
    await _pumpStableFrames(tester);
    await tester.tap(find.byKey(const ValueKey('home-filter-card-center')));
    await _pumpStableFrames(tester);

    final search = find.byKey(const ValueKey('home-center-filter-search'));
    expect(search, findsOneWidget);
    await tester.enterText(search, 'مرکز ب');
    await _pumpStableFrames(tester);
    final centerBOption = find.byKey(
      const ValueKey('home-center-filter-option-center-search-b'),
    );
    expect(centerBOption, findsOneWidget);
    expect(
      find.byKey(const ValueKey('home-center-filter-option-center-search-a')),
      findsNothing,
    );

    await tester.tap(centerBOption);
    await _pumpStableFrames(tester);
    await tester.tap(find.text('اعمال فیلتر'));
    await _pumpStableFrames(tester);

    expect(find.text('کار مرکز ب'), findsOneWidget);
    expect(find.text('کار مرکز الف'), findsNothing);
    expect(find.text('مرکز ب'), findsOneWidget); // Applied Center chip remains visible.
  });

}
