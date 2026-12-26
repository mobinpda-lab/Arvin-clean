import 'package:arvin/services/app_settings_service.dart';
import 'package:arvin/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('settings exposes date, swipe, projects and canonical backup controls',
      (tester) async {
    final service = AppSettingsService();
    AppSettings? changed;
    var backupOpened = false;

    await tester.pumpWidget(
      MaterialApp(
        home: SettingsPage(
          service: service,
          onSettingsChanged: (value) => changed = value,
          onOpenBackup: () => backupOpened = true,
          onOpenBackupSchedule: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('راهنمای استفاده'), findsNothing);
    expect(find.text('راهنمای تعاملی صفحه اصلی'), findsNothing);

    expect(find.text('تنظیمات'), findsOneWidget);
    expect(find.text('نمایش تاریخ فارسی'), findsOneWidget);
    expect((await service.load()).usePersianDate, isTrue);
    expect(find.byKey(const ValueKey('swipe-settings-title')), findsOneWidget);
    expect(find.byKey(const ValueKey('swipe-right-action')), findsOneWidget);
    expect(find.byKey(const ValueKey('swipe-left-action')), findsOneWidget);
    expect(find.text('اندازه متن'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('calendar-swipe-settings-title')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('calendar-swipe-settings-title')), findsOneWidget);
    expect(find.byKey(const ValueKey('calendar-swipe-right-action')), findsOneWidget);
    expect(find.byKey(const ValueKey('calendar-swipe-left-action')), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, 900));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('swipe-right-action')));
    await tester.pumpAndSettle();
    expect(find.text('ثبت پیگیری'), findsNothing);
    expect(find.text('انتقال به تقویم گوشی'), findsNothing);
    await tester.tap(find.text('انجام‌شدن').last);
    await tester.pumpAndSettle();
    expect((await service.load()).swipeRightAction, TaskSwipeAction.complete);

    await tester.tap(find.byKey(const ValueKey('swipe-right-action')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بایگانی').last);
    await tester.pumpAndSettle();
    expect(
      (await service.load()).swipeRightAction,
      TaskSwipeAction.archive,
    );

    await tester.tap(find.text('تیره'));
    await tester.pumpAndSettle();
    expect((await service.load()).themeMode, ThemeMode.dark);
    expect(changed?.themeMode, ThemeMode.dark);

    await tester.tap(find.text('نمایش تاریخ فارسی'));
    await tester.pumpAndSettle();
    expect((await service.load()).usePersianDate, isFalse);
    expect(changed?.usePersianDate, isFalse);

    expect(find.text('انتخاب فونت'), findsNothing);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('projects-settings-entry')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('projects-settings-entry')), findsOneWidget);
    expect(find.byKey(const ValueKey('taxonomy-settings-entry')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('taxonomy-settings-entry')));
    await tester.pumpAndSettle();
    expect(find.text('دسته‌ها و برچسب‌ها'), findsOneWidget);
    expect(find.byKey(const ValueKey('taxonomy-create-category')), findsOneWidget);
    expect(find.byKey(const ValueKey('taxonomy-create-tag')), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('projects-settings-entry')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('projects-settings-entry')));
    await tester.pumpAndSettle();
    expect(find.text('پروژه‌ها'), findsOneWidget);
    expect(find.text('هنوز پروژه‌ای ساخته نشده است.'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    for (var i = 0; i < 6; i++) {
      await tester.dragFrom(const Offset(400, 400), const Offset(0, -250));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.text('پشتیبان‌گیری و بازیابی'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('پشتیبان‌گیری و بازیابی'));
    await tester.pumpAndSettle();
    expect(backupOpened, isTrue);
  });
  testWidgets('settings allow changing the default time for date-only reminders',
      (tester) async {
    final service = AppSettingsService();
    AppSettings? changed;
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsPage(
          service: service,
          onSettingsChanged: (value) => changed = value,
          onOpenBackup: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final setting = find.byKey(const ValueKey('all-day-reminder-time-setting'));
    await tester.scrollUntilVisible(
      setting,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('زمان پیش‌فرض یادآورهای بدون ساعت'), findsOneWidget);

    await tester.tap(setting);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('universal-time-manual-toggle')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('universal-time-manual-input')),
      '۱۴:۳۵',
    );
    await tester.tap(find.byKey(const ValueKey('universal-time-save')));
    await tester.pumpAndSettle();

    final saved = await service.load();
    expect(saved.allDayReminderHour, 14);
    expect(saved.allDayReminderMinute, 35);
    expect(changed?.allDayReminderHour, 14);
    expect(changed?.allDayReminderMinute, 35);
  });

}
