import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:arvin/calendar_page.dart';

void main() {
  testWidgets('calendar date jump uses the canonical Persian date picker',
      (tester) async {
    final initial = DateTime(2026, 8, 12, 9, 30); // 1405/05/21
    final target = DateTime(2026, 8, 13, 10, 15); // 1405/05/22

    await tester.pumpWidget(
      MaterialApp(
        home: CalendarPage(
          initialSelectedDay: initial,
          reminders: [
            CalendarReminder(
              id: 'initial',
              title: 'رویداد روز مبنا',
              date: initial,
            ),
            CalendarReminder(
              id: 'target',
              title: 'رویداد روز انتخابی',
              date: target,
            ),
          ],
        ),
      ),
    );

    expect(find.byKey(const ValueKey('calendar-date-jump')), findsOneWidget);
    expect(find.text('برو به تاریخ'), findsOneWidget);
    expect(find.text('رویداد روز مبنا'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('calendar-date-jump')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('persian-date-picker')), findsOneWidget);

    final targetDay = find.byKey(const ValueKey('persian-date-day-22'));
    await tester.ensureVisible(targetDay);
    await tester.tap(targetDay);
    final go = find.widgetWithText(FilledButton, 'رفتن');
    await tester.ensureVisible(go);
    await tester.tap(go);
    await tester.pumpAndSettle();

    expect(find.text('رویداد روز انتخابی'), findsOneWidget);
    expect(find.text('رویداد روز مبنا'), findsNothing);
    expect(find.text('مرداد ۱۴۰۵'), findsOneWidget);
  });

  testWidgets('cancelling calendar date jump has zero side effects',
      (tester) async {
    final initial = DateTime(2026, 8, 12, 9, 30);
    final target = DateTime(2026, 8, 13, 10, 15);

    await tester.pumpWidget(
      MaterialApp(
        home: CalendarPage(
          initialSelectedDay: initial,
          reminders: [
            CalendarReminder(
              id: 'initial',
              title: 'انتخاب بدون تغییر',
              date: initial,
            ),
            CalendarReminder(
              id: 'target',
              title: 'نباید انتخاب شود',
              date: target,
            ),
          ],
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('calendar-date-jump')));
    await tester.pumpAndSettle();
    final targetDay = find.byKey(const ValueKey('persian-date-day-22'));
    await tester.ensureVisible(targetDay);
    await tester.tap(targetDay);
    await tester.pumpAndSettle();
    final cancel = find.widgetWithText(TextButton, 'لغو');
    await tester.ensureVisible(cancel);
    await tester.tap(cancel);
    await tester.pumpAndSettle();

    expect(find.text('انتخاب بدون تغییر'), findsOneWidget);
    expect(find.text('نباید انتخاب شود'), findsNothing);
    expect(find.text('مرداد ۱۴۰۵'), findsOneWidget);
  });

  testWidgets('calendar month and year jump uses the shared selection panel',
      (tester) async {
    final initial = DateTime(2026, 9, 22); // 1405/06/31

    await tester.pumpWidget(
      MaterialApp(
        home: CalendarPage(
          initialSelectedDay: initial,
          reminders: const [],
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('calendar-date-jump')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('persian-date-month-year-trigger')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('persian-date-month-year-panel')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('persian-date-panel-month-7')));
    final panelConfirm = find.byKey(const ValueKey('persian-date-panel-confirm'));
    await tester.ensureVisible(panelConfirm);
    await tester.tap(panelConfirm);
    await tester.pumpAndSettle();

    expect(find.text('مهر'), findsOneWidget);
    final day30 = find.byKey(const ValueKey('persian-date-day-30'));
    await tester.ensureVisible(day30);
    await tester.tap(day30);
    final go = find.widgetWithText(FilledButton, 'رفتن');
    await tester.ensureVisible(go);
    await tester.tap(go);
    await tester.pumpAndSettle();

    expect(find.text('مهر ۱۴۰۵'), findsOneWidget);
  });
}
