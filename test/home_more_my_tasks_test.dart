import 'package:arvin/main.dart';
import 'package:arvin/category_management_page.dart';
import 'package:arvin/center_management_page.dart';
import 'package:arvin/person_directory_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';



// Avoid waiting for global ticker idleness: the app shell may keep cursor and
// repeating animation tickers active after the requested UI work is complete.
Future<void> _pumpStableFrames(WidgetTester tester) async {
  for (var frame = 0; frame < 10; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('More exposes report center entry', (tester) async {
    await tester.pumpWidget(const ArvinApp());
    await _pumpStableFrames(tester);

    await tester.tap(find.byKey(const ValueKey('home-menu')));
    await _pumpStableFrames(tester);

    final moreSheet = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('home-more-report')),
      300,
      scrollable: moreSheet,
    );
    expect(find.byKey(const ValueKey('home-more-report')), findsOneWidget);
    expect(find.text('گزارش‌ها'), findsWidgets);
  });

  testWidgets('More opens canonical Center and Person management pages', (tester) async {
    await tester.pumpWidget(const ArvinApp());
    await _pumpStableFrames(tester);

    await tester.tap(find.byKey(const ValueKey('home-menu')));
    await _pumpStableFrames(tester);
    var moreSheet = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('home-more-centers')),
      250,
      scrollable: moreSheet,
    );
    await tester.tap(find.byKey(const ValueKey('home-more-centers')));
    await _pumpStableFrames(tester);
    expect(find.byType(CenterManagementPage), findsOneWidget);
    expect(find.text('مدیریت مراکز'), findsOneWidget);

    Navigator.of(tester.element(find.byType(CenterManagementPage))).pop();
    await _pumpStableFrames(tester);

    await tester.tap(find.byKey(const ValueKey('home-menu')));
    await _pumpStableFrames(tester);
    moreSheet = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('home-more-people')),
      250,
      scrollable: moreSheet,
    );
    await tester.tap(find.byKey(const ValueKey('home-more-people')));
    await _pumpStableFrames(tester);
    expect(find.byType(PersonDirectoryPage), findsOneWidget);
    expect(find.text('دفترچه اشخاص'), findsOneWidget);
  });

  testWidgets('More opens canonical Category management page', (tester) async {
    await tester.pumpWidget(const ArvinApp());
    await _pumpStableFrames(tester);

    await tester.tap(find.byKey(const ValueKey('home-menu')));
    await _pumpStableFrames(tester);
    final moreSheet = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('home-more-categories')),
      250,
      scrollable: moreSheet,
    );
    await tester.tap(find.byKey(const ValueKey('home-more-categories')));
    await _pumpStableFrames(tester);

    expect(find.byType(CategoryManagementPage), findsOneWidget);
    expect(find.text('مدیریت دسته‌ها'), findsOneWidget);
  });
}
