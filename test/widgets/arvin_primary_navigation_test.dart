import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:arvin/widgets/arvin_primary_navigation.dart';

void main() {
  testWidgets('primary navigation exposes Next Action instead of Reports',
      (tester) async {
    ArvinPrimaryDestination? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: ArvinPrimaryNavigation(
            selected: ArvinPrimaryDestination.home,
            onSelected: (destination) => selected = destination,
          ),
        ),
      ),
    );

    expect(find.text('خانه'), findsOneWidget);
    expect(find.text('تقویم'), findsOneWidget);
    expect(find.text('دفترچه'), findsOneWidget);
    expect(find.text('اقدام بعدی'), findsOneWidget);
    expect(find.text('بیشتر'), findsOneWidget);
    expect(find.text('گزارش‌ها'), findsNothing);

    await tester.tap(find.text('اقدام بعدی'));
    expect(selected, ArvinPrimaryDestination.nextAction);
  });
}
