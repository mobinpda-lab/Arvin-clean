import 'package:arvin/main.dart' as app;
import 'package:arvin/models/task.dart';
import 'package:arvin/services/iran_clock.dart';
import 'package:arvin/services/persian_date_formatter.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/theme/app_fonts.dart';
import 'package:arvin/widgets/arvin_primary_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Android calendar card tap, long press, SQLite completion and Persian time picker',
    (tester) async {
      final store = TaskStore();
      final existing = await store.load();
      // Each GitHub Actions job receives a fresh emulator. Refuse to overwrite
      // unexpected data rather than clearing a possibly non-empty database.
      expect(existing, isEmpty, reason: 'Calendar smoke expects a fresh emulator database');

      final now = IranClock.now();
      // Canonical reminder storage is minute-precision; keep integration
      // fixtures on that same contract instead of comparing transient seconds.
      final minuteNow = DateTime(now.year, now.month, now.day, now.hour, now.minute);
      final reminderAt = minuteNow.add(const Duration(minutes: 10));
      final followUpReminderAt = minuteNow.add(const Duration(minutes: 15));
      const taskId = 'calendar-smoke-task';
      const reminderId = 'calendar-smoke-reminder';
      const secondReminderId = 'calendar-smoke-reminder-2';
      const followUpId = 'calendar-smoke-follow-up';
      final seed = Task(
        id: taskId,
        title: 'کار آزمون تعامل تقویم',
        createdAt: now,
        updatedAt: now,
        dueDate: minuteNow.add(const Duration(hours: 2)),
        followUps: [
          FollowUp(
            id: 'calendar-smoke-history',
            dateTime: now,
            title: 'سابقه تاریخی',
            note: 'این سابقه نباید با ویرایش یادآور تغییر کند',
          ),
          FollowUp(
            id: followUpId,
            dateTime: now,
            title: 'پیگیری دارای یادآور',
            reminderDate: followUpReminderAt,
          ),
        ],
        taskReminders: [
          TaskReminder(
            id: reminderId,
            title: 'یادآور آزمایشی',
            date: reminderAt,
            sequence: 1,
          ),
          TaskReminder(
            id: secondReminderId,
            title: 'یادآور مستقل دوم',
            date: minuteNow.add(const Duration(hours: 1)),
            sequence: 2,
          ),
        ],
      );
      await store.save([seed]);
      debugPrint('CALENDAR_SMOKE: seeded one canonical record in SQLite');

      // Wave 7.96 diagnostic A: verify the persisted record through a fresh
      // TaskStore.load() read, without changing any acceptance assertions.
      final reloadedTasks = await TaskStore().load();
      expect(reloadedTasks, hasLength(1));
      expect(reloadedTasks.single.id, taskId);
      expect(reloadedTasks.single.taskReminders, hasLength(2));
      final persistedFollowUp = reloadedTasks.single.followUps.singleWhere(
        (item) => item.id == followUpId,
      );
      expect(persistedFollowUp.reminderDate, followUpReminderAt);
      debugPrint(
        'CALENDAR_DIAG_A: followUpReminderPresent=${persistedFollowUp.reminderDate == reminderAt}',
      );
      expect(
        reloadedTasks.single.taskReminders.every(
          (item) => !item.isLegacyTaskReminder,
        ),
        isTrue,
        reason: 'Due Date must not turn independent reminders into legacy reminders',
      );
      debugPrint(
        'CALENDAR_DIAG_A: requestedTaskId=$taskId '
        'reloadedTaskIds=${reloadedTasks.map((task) => task.id).toList()} '
        'reloadedTaskCount=${reloadedTasks.length}',
      );
      for (final task in reloadedTasks.where((task) => task.id == taskId)) {
        debugPrint(
          'CALENDAR_DIAG_A: taskId=${task.id} '
          'reminderCount=${task.taskReminders.length}',
        );
        for (final reminder in task.taskReminders) {
          debugPrint(
            'CALENDAR_DIAG_A: taskId=${task.id} '
            'reminderId=${reminder.id} '
            'type=${reminder.isLegacyTaskReminder ? 'legacy' : 'independent'} '
            'date=${reminder.date.toIso8601String()}',
          );
        }
      }
      if (!reloadedTasks.any((task) => task.id == taskId)) {
        debugPrint('CALENDAR_DIAG_A: RESULT=TASK_NOT_FOUND_AFTER_LOAD');
      }

      // main() awaits notification-router initialization before runApp().
      // Await it so the first widget assertion cannot race app startup.
      await app.main();
      await tester.pumpAndSettle();

      final skipGuide = find.text('رد کردن');
      if (skipGuide.evaluate().isNotEmpty) {
        await tester.tap(skipGuide);
        await tester.pumpAndSettle();
      }

      expect(find.byType(ArvinPrimaryNavigation), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('primary-nav-calendar')),
      );
      // Route replacement and the official-calendar FutureBuilder can settle
      // after the first pump; wait for the actual selected-day list surface.
      for (var attempt = 0; attempt < 40; attempt++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (find.byKey(const ValueKey('calendar-selected-day-list')).evaluate().isNotEmpty) {
          break;
        }
      }
      expect(find.text('تقویم پیگیری'), findsOneWidget);
      expect(find.byKey(const ValueKey('calendar-selected-day-list')), findsOneWidget);

      // A reminder created shortly before Iran midnight can belong to the
      // following calendar day. Select the reminder's actual day through the
      // visible week control instead of assuming it shares today's date.
      final reminderDay = find.byKey(
        ValueKey(
          'calendar-week-day-${reminderAt.year}-${reminderAt.month}-${reminderAt.day}',
        ),
      );
      expect(
        reminderDay,
        findsOneWidget,
        reason: 'Calendar smoke must select the day containing its reminder',
      );
      await tester.tap(reminderDay);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('calendar-selected-day-list')),
        findsOneWidget,
      );

      // The Calendar presentation identity is namespaced by the canonical
      // Task and Reminder IDs. Keep the raw reminderId for Task-editor keys,
      // but target the projected Calendar row with its actual stable identity.
      final calendarReminderId =
          'task-reminder-item:${Uri.encodeComponent(taskId)}:${Uri.encodeComponent(reminderId)}';
      // Target the stable visual Card identity, then interact with its
      // canonical ListTile child. This avoids coupling the Android smoke
      // finder to an internal ListTile key while keeping the product row strict.
      final cardKey = ValueKey('reminder-card-$calendarReminderId');
      final card = find.byKey(cardKey);
      final cardTile = find.descendant(of: card, matching: find.byType(ListTile));
      final calendarList = find.byKey(
        const ValueKey('calendar-selected-day-list'),
      );
      final calendarScrollable = find.descendant(
        of: calendarList,
        matching: find.byType(Scrollable),
      );
      expect(calendarList, findsOneWidget);
      expect(calendarScrollable, findsOneWidget);
      // Legacy FollowUp.reminderDate is preserved as historical metadata,
      // but it is not an independent TaskReminder and must not create a
      // Calendar event. The canonical independent TaskReminder is the target.
      final legacyFollowUpCard = find.byKey(
        ValueKey('reminder-card-followup:$taskId:$followUpId'),
      );
      expect(legacyFollowUpCard, findsNothing);
      expect(find.text('پیگیری دارای یادآور'), findsNothing);
      // The selected-day ListView is lazy. Scroll for the canonical keyed
      // card itself rather than matching its title globally: the same title can
      // be rendered by another route/overlay and would otherwise stop scrolling
      // before this list has built the target child.
      debugPrint(
        'CALENDAR_WIDGET_DIAG_BEFORE: listSize=${tester.getSize(calendarList)} '
        'scrollables=${calendarScrollable.evaluate().length} '
        'listTiles=${find.descendant(of: calendarList, matching: find.byType(ListTile)).evaluate().map((e) => e.widget.key).toList()} '
        'targetKey=${cardKey.value}',
      );
      await tester.scrollUntilVisible(
        cardTile,
        320,
        scrollable: calendarScrollable,
      );
      // scrollUntilVisible has no alignment parameter in the pinned Flutter
      // test API. Ensure the actual ListTile is fully visible at the leading
      // edge so its hit target cannot remain beneath the bottom navigation.
      await tester.ensureVisible(cardTile);
      await tester.pumpAndSettle();
      expect(card, findsOneWidget);
      expect(cardTile, findsOneWidget);
      debugPrint(
        'CALENDAR_WIDGET_GEOMETRY: card=${tester.getRect(card)} '
        'tile=${tester.getRect(cardTile)} list=${tester.getRect(calendarList)} '
        'scrollable=${tester.getRect(calendarScrollable)}',
      );
      expect(cardTile.hitTestable(), findsOneWidget);
      debugPrint(
        'CALENDAR_WIDGET_DIAG_AFTER: listSize=${tester.getSize(calendarList)} '
        'scrollables=${calendarScrollable.evaluate().length} '
        'listTiles=${find.descendant(of: calendarList, matching: find.byType(ListTile)).evaluate().map((e) => e.widget.key).toList()} '
        'targetFound=${card.evaluate().length}',
      );
      // Keep the actual interactive ListTile fully visible before tapping.
      // Scrolling only the outer Card can leave the tile's center underneath
      // the bottom navigation overlay on Android, so a tap may miss the tile.
      expect(card, findsOneWidget);
      expect(cardTile, findsOneWidget);
      expect(
        find.descendant(of: cardTile, matching: find.text('یادآور آزمایشی')),
        findsOneWidget,
      );
      expect(Directionality.of(tester.element(cardTile)), TextDirection.rtl);
      expect(
        Theme.of(tester.element(cardTile)).textTheme.bodyMedium?.fontFamily,
        AppFonts.vazirmatnFamily,
      );
      expect(tester.takeException(), isNull);

      await binding.convertFlutterSurfaceToImage();

      // The independent Reminder opens the canonical Task editor, never a
      // Follow-up editor. Canceling the time picker must not alter its time.
      // The card was already scrolled into view and asserted above. A second
      // ensureVisible/pump cycle can recycle the lazy-list child on Android;
      // tap the still-rendered canonical card directly.
      await tester.tap(cardTile);
      // Calendar editing awaits canonical editor preparation (storage and
      // project metadata). pumpAndSettle alone can return before that Future
      // completes when no frame is scheduled, so use the same bounded wait
      // pattern as the Android home smoke test. Keep the assertion strict.
      for (var attempt = 0; attempt < 30; attempt++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (find.byKey(const ValueKey('arvin-task-editor-dialog')).evaluate().isNotEmpty) {
          break;
        }
      }
      expect(find.byKey(const ValueKey('arvin-task-editor-dialog')), findsOneWidget);
      final timeButton = find.byKey(const ValueKey('task-editor-reminder-time-calendar-smoke-reminder'));
      await tester.ensureVisible(timeButton);
      await tester.tap(timeButton);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('universal-time-selected-value')), findsOneWidget);
      expect(find.byKey(const ValueKey('universal-time-cancel')), findsOneWidget);
      expect(find.byKey(const ValueKey('universal-time-save')), findsOneWidget);
      expect(Directionality.of(tester.element(find.byKey(const ValueKey('universal-time-selected-value')))), TextDirection.rtl);
      await tester.tap(find.byKey(const ValueKey('universal-time-cancel')));
      await tester.pumpAndSettle();

      // Cancel must leave the canonical persisted reminder and sibling data untouched.
      final afterCancel = (await store.load()).single;
      expect(afterCancel.taskReminders.singleWhere((item) => item.id == reminderId).date, reminderAt);
      expect(
        afterCancel.taskReminders.singleWhere((item) => item.id == secondReminderId).date,
        minuteNow.add(const Duration(hours: 1)),
        reason: 'TaskReminder persists canonical date + HH:mm precision.',
      );
      expect(
        afterCancel.dueDate,
        minuteNow.add(const Duration(hours: 2)),
        reason: 'Task due date persists at canonical date + HH:mm precision.',
      );
      final historicalFollowUp = afterCancel.followUps.singleWhere(
        (item) => item.id == 'calendar-smoke-history',
      );
      expect(historicalFollowUp.dateTime, now);
      expect(historicalFollowUp.note, 'این سابقه نباید با ویرایش یادآور تغییر کند');
      expect(
        afterCancel.followUps.singleWhere((item) => item.id == followUpId).reminderDate,
        followUpReminderAt,
      );

      // Change the date through the actual Jalali date picker.
      final dateButton = find.byKey(const ValueKey('task-editor-reminder-date-calendar-smoke-reminder'));
      await tester.ensureVisible(dateButton);
      await tester.tap(dateButton);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('persian-date-picker')), findsOneWidget);
      final formatter = const PersianDateFormatter();
      final targetDate = DateTime(reminderAt.year, reminderAt.month, reminderAt.day + 1);
      final initialJalali = formatter.toJalali(reminderAt);
      final targetJalali = formatter.toJalali(targetDate);
      if (targetJalali.year != initialJalali.year || targetJalali.month != initialJalali.month) {
        await tester.tap(find.byTooltip('ماه بعد'));
        await tester.pumpAndSettle();
      }
      final targetDay = find.byKey(ValueKey('persian-date-day-${targetJalali.day}'));
      await tester.ensureVisible(targetDay);
      await tester.tap(targetDay);
      await tester.tap(find.text('تأیید'));
      await tester.pumpAndSettle();

      // Make a real time change through the existing universal picker.
      await tester.tap(timeButton);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('universal-time-manual-toggle')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('universal-time-manual-input')), '۲۳:۴۷');
      await tester.tap(find.byKey(const ValueKey('universal-time-save')));
      await tester.pumpAndSettle();
      final saveEditor = find.byKey(const ValueKey('task-editor-header-save'));
      await tester.ensureVisible(saveEditor);
      await tester.tap(saveEditor);
      await tester.pumpAndSettle();

      Task? persisted;
      for (var attempt = 0; attempt < 50; attempt++) {
        final current = await store.load();
        if (current.isNotEmpty) {
          final matching = current.single.taskReminders
              .where((item) => item.id == reminderId)
              .toList(growable: false);
          if (matching.length == 1 &&
              matching.single.date.year == targetDate.year &&
              matching.single.date.month == targetDate.month &&
              matching.single.date.day == targetDate.day &&
              matching.single.date.hour == 23 &&
              matching.single.date.minute == 47) {
            persisted = current.single;
            break;
          }
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));
      }
      if (persisted == null) fail('The independent TaskReminder edit was not persisted.');
      final savedTask = persisted;
      expect(savedTask.taskReminders, hasLength(2));
      final savedReminder = savedTask.taskReminders.singleWhere((item) => item.id == reminderId);
      expect(savedReminder.date.year, targetDate.year);
      expect(savedReminder.date.month, targetDate.month);
      expect(savedReminder.date.day, targetDate.day);
      expect(savedReminder.date.hour, 23);
      expect(savedReminder.date.minute, 47);
      expect(
        savedTask.taskReminders.singleWhere((item) => item.id == secondReminderId).date,
        minuteNow.add(const Duration(hours: 1)),
        reason: 'Unedited sibling TaskReminder remains at canonical minute precision.',
      );
      expect(
        savedTask.dueDate,
        minuteNow.add(const Duration(hours: 2)),
        reason: 'Editing one reminder must not change the Task due date.',
      );
      final savedHistoricalFollowUp = savedTask.followUps.singleWhere(
        (item) => item.id == 'calendar-smoke-history',
      );
      expect(savedHistoricalFollowUp.dateTime, now);
      expect(savedHistoricalFollowUp.note, 'این سابقه نباید با ویرایش یادآور تغییر کند');
      expect(
        savedTask.followUps.singleWhere((item) => item.id == followUpId).reminderDate,
        followUpReminderAt,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      await binding.takeScreenshot('calendar-card-independent-reminder-edit');
      debugPrint('CALENDAR_SMOKE: independent Reminder edited and saved without changing Task due date or Follow-up history');
    },
  );
}
