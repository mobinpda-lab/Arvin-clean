import 'package:arvin/models/center.dart' as domain;
import 'package:arvin/arvin_colors.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/models/goal_project.dart';
import 'package:arvin/models/person_reference.dart';
import 'package:arvin/report_center_page.dart';
import 'package:arvin/task_detail_page.dart';
import 'package:arvin/task_timeline_page.dart';
import 'package:arvin/project_timeline_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _scrollReportSheetTargetIntoView(
  WidgetTester tester,
  Finder target,
  int delta, {
  bool fixedFooter = false,
}) async {
  final sheetList = find.byKey(const ValueKey('report-filter-sheet-list'));
  expect(sheetList, findsOneWidget);
  if (fixedFooter) {
    // Apply/Clear live in the fixed sheet footer, outside the ListView.
    expect(
      target.hitTestable(),
      findsOneWidget,
      reason: 'Fixed Report Center sheet controls must remain hit-testable.',
    );
    return;
  }
  final sheetScrollable = find.descendant(
    of: sheetList,
    matching: find.byType(Scrollable),
  );
  expect(
    sheetScrollable,
    findsOneWidget,
    reason: 'The Report Center filter ListView must own one unambiguous Scrollable.',
  );
  await tester.scrollUntilVisible(
    target,
    delta.toDouble(),
    scrollable: sheetScrollable,
  );
  await tester.pumpAndSettle();
  for (var attempt = 0; attempt < 8; attempt++) {
    final viewportRect = tester.getRect(sheetList);
    final targetRect = tester.getRect(target);
    final topOverflow = viewportRect.top - targetRect.top;
    final bottomOverflow = targetRect.bottom - viewportRect.bottom;
    if (topOverflow <= 0 && bottomOverflow <= 0) break;
    final required = bottomOverflow > 0
        ? bottomOverflow + 24
        : topOverflow + 24;
    final step = required.clamp(24.0, delta.toDouble()).toDouble();
    final offset = bottomOverflow > 0
        ? Offset(0, -step)
        : Offset(0, step);
    await tester.drag(sheetScrollable, offset);
    await tester.pumpAndSettle();
  }
  final viewportRect = tester.getRect(sheetList);
  final targetRect = tester.getRect(target);
  expect(
    targetRect.top >= viewportRect.top && targetRect.bottom <= viewportRect.bottom,
    isTrue,
    reason: 'Report Center filter target must fit inside the sheet viewport before tap. '
        'target=$targetRect viewport=$viewportRect',
  );
  expect(target.hitTestable(), findsOneWidget);
}

void main() {
  testWidgets('Report Center opens canonical Task and Project timelines', (tester) async {
    final task = Task(
      id: 'report-timeline-task',
      title: 'کار دارای تاریخچه',
      followUps: [
        FollowUp(
          id: 'report-timeline-event',
          dateTime: DateTime(2026, 12, 26, 12, 30),
          note: 'رویداد اصلی گزارش',
          extensionData: const {'projectIdAtEvent': 'report-project'},
        ),
      ],
    );
    final project = ProjectPlan(
      id: 'report-project',
      title: 'پروژه گزارش',
      colorValue: 0xFF4169A1,
      itemIds: const ['report-timeline-task'],
    );
    await tester.pumpWidget(MaterialApp(
      home: ReportCenterPage(tasks: [task], projects: [project]),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('report-center-open-project-timeline')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('report-project-timeline-choice-report-project')));
    await tester.pumpAndSettle();
    expect(find.byType(ProjectTimelinePage), findsOneWidget);
    expect(find.text('خط زمانی پروژه'), findsOneWidget);
    expect(find.text('رویداد اصلی گزارش'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('report-task-timeline-report-timeline-task')));
    await tester.pumpAndSettle();
    expect(find.byType(TaskTimelinePage), findsOneWidget);
    expect(find.text('خط زمانی کار'), findsOneWidget);
  });


  testWidgets('Report Center opens an Arvin bottom-sheet filter panel', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ReportCenterPage(
          now: DateTime(2026, 10, 7, 10),
          tasks: [
            Task(id: 'one', title: 'اول', dueDate: DateTime(2026, 10, 7, 15)),
          ],
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('report-center-filters')));
    await tester.pumpAndSettle();

    expect(find.text('فیلتر گزارش‌ها'), findsOneWidget);
    expect(find.text('امروز'), findsOneWidget);
    expect(find.text('بازه دقیق'), findsOneWidget);
    expect(tester.getSize(find.byKey(const ValueKey('report-filter-header'))).height, 64);

    final applyBeforeScroll = tester.getRect(find.byKey(const ValueKey('report-filter-apply')));
    final sheetScrollable = find.descendant(
      of: find.byKey(const ValueKey('report-filter-sheet-list')),
      matching: find.byType(Scrollable),
    );
    expect(sheetScrollable, findsOneWidget);
    await tester.drag(sheetScrollable, const Offset(0, -700));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('report-filter-apply')), findsOneWidget);
    expect(find.byKey(const ValueKey('report-filter-clear')), findsOneWidget);
    expect(tester.getRect(find.byKey(const ValueKey('report-filter-apply'))), applyBeforeScroll);
    expect(find.text('بازنشانی'), findsOneWidget);
    expect(find.text('اعمال فیلتر'), findsOneWidget);
  });

  testWidgets(
    'Report Center combines time and category filters and opens that exact report scope',
    (tester) async {
      final now = DateTime(2026, 10, 7, 10);
      await tester.pumpWidget(
        MaterialApp(
          home: ReportCenterPage(
            now: now,
            tasks: [
              Task(
                id: 'match',
                title: 'جلسه امروز',
                category: 'کار',
                tags: ['مهم'],
                dueDate: DateTime(2026, 10, 7, 15),
              ),
              Task(
                id: 'wrong-time',
                title: 'جلسه فردا',
                category: 'کار',
                tags: ['مهم'],
                dueDate: DateTime(2026, 10, 8, 15),
              ),
              Task(
                id: 'wrong-category',
                title: 'خرید امروز',
                category: 'خرید',
                tags: ['مهم'],
                dueDate: DateTime(2026, 10, 7, 15),
              ),
            ],
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('report-center-filters')));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ChoiceChip, 'امروز'));
      await tester.pumpAndSettle();

      await _scrollReportSheetTargetIntoView(tester, find.byKey(const ValueKey('report-filter-section-دسته')), 200);
      await tester.tap(find.byKey(const ValueKey('report-filter-section-دسته')));
      await tester.pumpAndSettle();
      await _scrollReportSheetTargetIntoView(tester, find.byKey(const ValueKey('report-filter-category-کار')), 200);
      await tester.tap(find.byKey(const ValueKey('report-filter-category-کار')));
      await tester.pumpAndSettle();

      await _scrollReportSheetTargetIntoView(tester, find.byKey(const ValueKey('report-filter-apply')), 200, fixedFooter: true);
      await tester.tap(find.byKey(const ValueKey('report-filter-apply')));
      await tester.pumpAndSettle();

      expect(find.text('نتیجه: 1 کار'), findsOneWidget);
      expect(find.text('جلسه امروز'), findsOneWidget);
      expect(find.text('خرید امروز'), findsNothing);
      expect(find.text('جلسه فردا'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('report-center-open-report')));
      await tester.pumpAndSettle();

      expect(find.text('گزارش و اشتراک‌گذاری'), findsOneWidget);
      expect(find.byKey(const ValueKey('report-task-match')), findsOneWidget);
      expect(find.byKey(const ValueKey('report-task-wrong-time')), findsNothing);
      expect(find.byKey(const ValueKey('report-task-wrong-category')), findsNothing);
    },
  );
  testWidgets('Report Center overdue colors respect timed and all-day deadlines',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ReportCenterPage(
          now: DateTime(2026, 10, 7, 10),
          tasks: [
            Task(
              id: 'timed-overdue',
              title: 'موعد ساعت‌دار گذشته',
              dueDate: DateTime(2026, 10, 7, 9),
            ),
            Task(
              id: 'all-day-today',
              title: 'موعد امروز بدون ساعت',
              dueDate: DateTime(2026, 10, 7),
              allDay: true,
            ),
            Task(
              id: 'completed-overdue',
              title: 'کار تکمیل‌شده',
              dueDate: DateTime(2026, 10, 6, 9),
              completed: true,
            ),
          ],
        ),
      ),
    );

    expect(
      tester.widget<Card>(
        find.byKey(const ValueKey('report-task-card-timed-overdue')),
      ).color,
      ArvinColors.errorSoft,
    );
    expect(
      tester.widget<Card>(
        find.byKey(const ValueKey('report-task-card-all-day-today')),
      ).color,
      ArvinColors.projectSoft,
    );
    expect(
      tester.widget<Card>(
        find.byKey(const ValueKey('report-task-card-completed-overdue')),
      ).color,
      ArvinColors.timeSoft,
    );
  });

  testWidgets('Report Center shows separate person-specific active waiting rows', (tester) async {
    final ana = PersonReference(id: 'ana', displayName: 'آنا');
    final reza = PersonReference(id: 'reza', displayName: 'رضا');
    await tester.pumpWidget(
      MaterialApp(
        home: ReportCenterPage(
          now: DateTime(2026, 10, 15, 10),
          people: [ana, reza],
          tasks: [
            Task(
              id: 'task-waiting',
              title: 'پرونده مشتری',
              followUps: [
                FollowUp(
                  id: 'waiting-ana',
                  dateTime: DateTime(2026, 10, 15, 9),
                  note: 'پاسخ آنا',
                  personIds: ['ana'],
                  waitingForResponse: true,
                  nextFollowUp: DateTime(2026, 10, 16, 9),
                  reminderDate: DateTime(2026, 10, 15, 18),
                ),
                FollowUp(
                  id: 'waiting-reza',
                  dateTime: DateTime(2026, 10, 15, 9),
                  note: 'پاسخ رضا',
                  personIds: ['reza'],
                  waitingForResponse: true,
                ),
              ],
            ),
          ],
        ),
      ),
    );

    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    expect(find.byType(SwitchListTile), findsNothing);
    await tester.tap(find.byKey(const ValueKey('report-center-filters')));
    await tester.pumpAndSettle();
    final typeSection = find.byKey(const ValueKey('report-filter-section-نوع'));
    await _scrollReportSheetTargetIntoView(tester, typeSection, 200);
    await tester.tap(typeSection);
    await tester.pumpAndSettle();
    final waitingChip = find.text('منتظر پاسخ');
    await _scrollReportSheetTargetIntoView(tester, waitingChip, 200);
    await tester.tap(waitingChip);
    await tester.pumpAndSettle();
    final applyFilters = find.byKey(const ValueKey('report-filter-apply'));
    await _scrollReportSheetTargetIntoView(tester, applyFilters, 200, fixedFooter: true);
    await tester.tap(applyFilters);
    await tester.pumpAndSettle();

    expect(find.text('نتیجه: 2 پیگیری'), findsOneWidget);
    expect(find.textContaining('پاسخ آنا'), findsOneWidget);
    expect(find.textContaining('پاسخ رضا'), findsOneWidget);
    expect(find.textContaining('اقدام بعدی:'), findsNothing);
    expect(find.textContaining('یادآور:'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('report-center-filters')));
    await tester.pumpAndSettle();
    await _scrollReportSheetTargetIntoView(tester, find.byKey(const ValueKey('report-filter-section-اشخاص')), 200);
    await tester.tap(find.byKey(const ValueKey('report-filter-section-اشخاص')));
    await tester.pumpAndSettle();
    await _scrollReportSheetTargetIntoView(tester, find.byKey(const ValueKey('report-filter-person-ana')), 200);
    await tester.tap(find.byKey(const ValueKey('report-filter-person-ana')));
    await tester.pumpAndSettle();
    await _scrollReportSheetTargetIntoView(tester, find.byKey(const ValueKey('report-filter-apply')), 200, fixedFooter: true);
    await tester.tap(find.byKey(const ValueKey('report-filter-apply')));
    await tester.pumpAndSettle();

    expect(find.text('نتیجه: 1 پیگیری'), findsOneWidget);
    expect(find.textContaining('پاسخ آنا'), findsOneWidget);
    expect(find.textContaining('پاسخ رضا'), findsNothing);
    final personFilterChip = find.byKey(const ValueKey('report-active-person-ana'));
    expect(personFilterChip, findsOneWidget);
    tester.widget<InputChip>(personFilterChip).onDeleted!();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('report-active-person-ana')), findsNothing);
    expect(find.textContaining('پاسخ رضا'), findsOneWidget);
  });

  testWidgets('Report Center keeps deleted people selectable by stable label', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ReportCenterPage(
          now: DateTime(2026, 10, 7, 10),
          tasks: [
            Task(
              id: 'historical',
              title: 'کار تاریخی',
              followUps: [
                FollowUp(
                  id: 'follow-up-deleted-person',
                  dateTime: DateTime(2026, 10, 7, 9),
                  personIds: ['person-deleted-stable-id'],
                ),
              ],
            ),
          ],
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('report-center-filters')));
    await tester.pumpAndSettle();
    await _scrollReportSheetTargetIntoView(tester, find.byKey(const ValueKey('report-filter-section-اشخاص')), 200);
    await tester.tap(find.byKey(const ValueKey('report-filter-section-اشخاص')));
    await tester.pumpAndSettle();
    await _scrollReportSheetTargetIntoView(tester, find.byKey(const ValueKey('report-filter-person-person-deleted-stable-id')), 200);

    expect(find.text('شخص حذف‌شده'), findsOneWidget);
    expect(find.byKey(const ValueKey('report-filter-person-person-deleted-stable-id')), findsOneWidget);
  });


  testWidgets('task and waiting follow-up cards open canonical TaskDetailPage', (tester) async {
    final person = PersonReference(id: 'ana', displayName: 'آنا');
    final task = Task(
      id: 'task-open-from-report',
      title: 'کار با پیگیری',
      followUps: [
        FollowUp(
          id: 'waiting-open-from-report',
          dateTime: DateTime(2026, 10, 15, 9),
          note: 'پاسخ مشتری',
          personIds: ['ana'],
          waitingForResponse: true,
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ReportCenterPage(
          now: DateTime(2026, 10, 15, 10),
          people: [person],
          tasks: [task],
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('report-task-card-task-open-from-report')));
    await tester.pumpAndSettle();
    expect(find.byType(TaskDetailPage), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('report-center-filters')));
    await tester.pumpAndSettle();
    final typeSection = find.byKey(
      const ValueKey('report-filter-section-نوع'),
    );
    await _scrollReportSheetTargetIntoView(tester, typeSection, 200);
    await tester.tap(typeSection);
    await tester.pumpAndSettle();
    final waitingChip = find.text('منتظر پاسخ');
    await _scrollReportSheetTargetIntoView(tester, waitingChip, 200);
    expect(waitingChip.hitTestable(), findsOneWidget);
    await tester.tap(waitingChip);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('report-filter-apply')));
    await tester.pumpAndSettle();

    expect(find.text('نتیجه: 1 پیگیری'), findsOneWidget);
    await tester.tap(find.text('کار با پیگیری'));
    await tester.pumpAndSettle();
    expect(find.byType(TaskDetailPage), findsOneWidget);
  });


  testWidgets('Report Center filters by selected Centers and unassigned Tasks',
      (tester) async {
    final now = DateTime(2026, 11, 30, 10);
    await tester.pumpWidget(
      MaterialApp(
        home: ReportCenterPage(
          now: now,
          centers: [
            domain.Center(
              id: 'report-center-a',
              name: 'مرکز الف',
              createdAt: DateTime.utc(2026, 1, 1),
              updatedAt: DateTime.utc(2026, 1, 1),
            ),
            domain.Center(
              id: 'report-center-b',
              name: 'مرکز ب',
              createdAt: DateTime.utc(2026, 1, 1),
              updatedAt: DateTime.utc(2026, 1, 1),
            ),
          ],
          tasks: [
            Task(
              id: 'report-task-a',
              title: 'کار مرکز الف',
              centerId: 'report-center-a',
              category: 'عملیاتی',
            ),
            Task(
              id: 'report-task-b',
              title: 'کار مرکز ب',
              centerId: 'report-center-b',
              category: 'عملیاتی',
            ),
            Task(
              id: 'report-task-none',
              title: 'کار بدون مرکز',
              category: 'عملیاتی',
            ),
            Task(
              id: 'report-task-other',
              title: 'کار خارج از دسته',
              centerId: 'report-center-a',
              category: 'شخصی',
            ),
          ],
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('report-center-filters')));
    await tester.pumpAndSettle();
    await _scrollReportSheetTargetIntoView(tester, find.byKey(const ValueKey('report-filter-section-مرکز')), 160);
    await tester.tap(find.byKey(const ValueKey('report-filter-section-مرکز')));
    await tester.pumpAndSettle();
    await _scrollReportSheetTargetIntoView(tester, find.byKey(const ValueKey('report-filter-center-report-center-a')), 160);
    await tester.tap(find.byKey(const ValueKey('report-filter-center-report-center-a')));
    await tester.pumpAndSettle();
    await _scrollReportSheetTargetIntoView(tester, find.byKey(const ValueKey('report-filter-center-report-center-b')), 160);
    await tester.tap(find.byKey(const ValueKey('report-filter-center-report-center-b')));
    await tester.pumpAndSettle();
    await _scrollReportSheetTargetIntoView(tester, find.byKey(const ValueKey('report-filter-center-__report_no_center__')), 160);
    await tester.tap(find.byKey(const ValueKey('report-filter-center-__report_no_center__')));
    await tester.pumpAndSettle();

    await _scrollReportSheetTargetIntoView(tester, find.byKey(const ValueKey('report-filter-section-دسته')), 160);
    await tester.tap(find.byKey(const ValueKey('report-filter-section-دسته')));
    await tester.pumpAndSettle();
    await _scrollReportSheetTargetIntoView(tester, find.byKey(const ValueKey('report-filter-category-عملیاتی')), 160);
    await tester.tap(find.byKey(const ValueKey('report-filter-category-عملیاتی')));
    await tester.pumpAndSettle();

    await _scrollReportSheetTargetIntoView(tester, find.byKey(const ValueKey('report-filter-apply')), 160, fixedFooter: true);
    await tester.tap(find.byKey(const ValueKey('report-filter-apply')));
    await tester.pumpAndSettle();

    expect(find.text('کار مرکز الف'), findsOneWidget);
    expect(find.text('کار مرکز ب'), findsOneWidget);
    expect(find.text('کار بدون مرکز'), findsOneWidget);
    expect(find.text('کار خارج از دسته'), findsNothing);
    expect(find.byKey(const ValueKey('report-active-centers')), findsOneWidget);
  });

}

