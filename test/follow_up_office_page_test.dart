import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arvin/services/task_store.dart';

import 'package:arvin/follow_up_entry_page.dart';
import 'package:arvin/follow_up_office_page.dart';
import 'package:arvin/follow_up_repository.dart';
import 'package:arvin/models/follow_up.dart';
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
  Future<void> tapVisible(WidgetTester tester, String label) async {
    final finder = find.text(label);
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
  }

  testWidgets('shows dedicated follow-up office shell', (tester) async {
    await setCanonicalSqliteFixture(<String, Object>{});
    await pumpFollowUpOfficePageAndWait(tester);

    expect(find.text('دفتر پیگیری'), findsOneWidget);
    expect(find.text('ثبت پیگیری'), findsOneWidget);
  });

  testWidgets('adds and persists a follow-up for the only task',
      (tester) async {
    await setCanonicalSqliteFixture({
      'arvin.tasks': jsonEncode([
        {
          'id': 't1',
          'title': 'قرارداد مشتری',
          'followUps': <Object>[],
        },
      ]),
    });

    await pumpFollowUpOfficePageAndWait(tester);

    await tester.tap(find.text('ثبت پیگیری'));
    await _pumpStableFrames(tester);
    expect(find.byType(FollowUpEntryPage), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('follow-up-entry-note')), 'تماس با مشتری');
    await tester.enterText(find.byKey(const ValueKey('follow-up-entry-result')), 'پاسخ دریافت شد');
    await tapVisible(tester, 'ذخیره پیگیری');
    await _pumpStableFrames(tester);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(FollowUpEntryPage), findsNothing);
    expect(
      find.byKey(const ValueKey('follow-up-entry-note')),
      findsNothing,
    );

    final tasks = (await TaskStore().load()).map((task) => task.toJson()).toList();
    final task = Map<String, dynamic>.from(tasks.single as Map);
    final followUps = task['followUps'] as List<dynamic>;
    final saved = Map<String, dynamic>.from(followUps.single as Map);

    expect(saved['note'], 'تماس با مشتری');
    expect(saved['result'], 'پاسخ دریافت شد');
    expect(DateTime.tryParse(saved['dateTime'] as String), isNotNull);
    expect(find.text('تماس با مشتری'), findsOneWidget);
  });

  testWidgets('marks a new follow-up as waiting and persists canonical token',
      (tester) async {
    await setCanonicalSqliteFixture({
      'arvin.tasks': jsonEncode([
        {
          'id': 't1',
          'title': 'مشتری منتظر',
          'followUps': <Object>[],
        },
      ]),
    });

    await pumpFollowUpOfficePageAndWait(tester);

    await tester.tap(find.text('ثبت پیگیری'));
    await _pumpStableFrames(tester);
    await tester.enterText(find.byKey(const ValueKey('follow-up-entry-note')), 'پیام ارسال شد');
    await tester.tap(find.text('منتظر پاسخ دیگران'));
    await tester.pump();

    final switchTile = tester.widget<SwitchListTile>(
      find.byType(SwitchListTile),
    );
    expect(switchTile.value, isTrue);
    expect(tester.widget<TextField>(find.byKey(const ValueKey('follow-up-entry-result'))).enabled, isFalse);

    await tapVisible(tester, 'ذخیره پیگیری');
    await _pumpStableFrames(tester);

    final tasks = (await TaskStore().load()).map((task) => task.toJson()).toList();
    final task = Map<String, dynamic>.from(tasks.single as Map);
    final followUps = task['followUps'] as List<dynamic>;
    final saved = Map<String, dynamic>.from(followUps.single as Map);

    expect(saved['result'], 'waiting_for_response');
    expect(find.text('منتظر پاسخ'), findsOneWidget);
  });

  testWidgets('selects one of multiple tasks and persists only to that task',
      (tester) async {
    await setCanonicalSqliteFixture({
      'arvin.tasks': jsonEncode([
        {
          'id': 't1',
          'title': 'کار اول',
          'followUps': <Object>[],
        },
        {
          'id': 't2',
          'title': 'کار دوم',
          'followUps': <Object>[],
        },
      ]),
    });

    await pumpFollowUpOfficePageAndWait(tester);

    await tester.tap(find.text('ثبت پیگیری'));
    await _pumpStableFrames(tester);

    expect(find.text('انتخاب کار'), findsOneWidget);
    expect(find.text('کار اول'), findsOneWidget);
    expect(find.text('کار دوم'), findsOneWidget);

    await tester.tap(find.text('کار دوم'));
    await _pumpStableFrames(tester);
    expect(find.byType(FollowUpEntryPage), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('follow-up-entry-note')), 'پیگیری کار دوم');
    await tapVisible(tester, 'ذخیره پیگیری');
    await _pumpStableFrames(tester);

    final tasks = (await TaskStore().load()).map((task) => task.toJson()).toList();
    final first = Map<String, dynamic>.from(tasks[0] as Map);
    final second = Map<String, dynamic>.from(tasks[1] as Map);
    final firstFollowUps = first['followUps'] as List<dynamic>;
    final secondFollowUps = second['followUps'] as List<dynamic>;
    final saved =
        Map<String, dynamic>.from(secondFollowUps.single as Map);

    expect(firstFollowUps, isEmpty);
    expect(saved['note'], 'پیگیری کار دوم');
    expect(find.text('پیگیری برای «کار دوم» ثبت شد'), findsOneWidget);
  });

  testWidgets('waiting filter uses only each task latest follow-up result',
      (tester) async {
    await setCanonicalSqliteFixture({
      'arvin.tasks': jsonEncode([
        {
          'id': 'waiting',
          'title': 'کار منتظر',
          'followUps': [
            {
              'id': 'w1',
              'dateTime': '2026-08-25T10:00:00.000',
              'note': 'ارسال شد',
              'result': 'waiting_for_response',
              'nextFollowUp': null,
            },
          ],
        },
        {
          'id': 'resolved',
          'title': 'کار پاسخ‌گرفته',
          'followUps': [
            {
              'id': 'r1',
              'dateTime': '2026-08-24T10:00:00.000',
              'note': 'قدیمی',
              'result': 'منتظر پاسخ',
              'nextFollowUp': null,
            },
            {
              'id': 'r2',
              'dateTime': '2026-08-26T10:00:00.000',
              'note': 'پاسخ آمد',
              'result': 'resolved',
              'nextFollowUp': null,
            },
          ],
        },
        {
          'id': 'alias',
          'title': 'کار منتظر فارسی',
          'followUps': [
            {
              'id': 'a1',
              'dateTime': '2026-08-26T09:00:00.000',
              'note': 'پیام',
              'result': 'در انتظار پاسخ',
              'nextFollowUp': null,
            },
          ],
        },
      ]),
    });

    await pumpFollowUpOfficePageAndWait(tester);

    expect(find.text('کار منتظر'), findsOneWidget);
    expect(find.text('کار پاسخ‌گرفته'), findsNWidgets(2));
    expect(find.text('کار منتظر فارسی'), findsOneWidget);

    await tester.tap(find.byTooltip('فقط منتظر پاسخ'));
    await _pumpStableFrames(tester);

    expect(find.text('کار منتظر'), findsOneWidget);
    expect(find.text('کار منتظر فارسی'), findsOneWidget);
    expect(find.text('کار پاسخ‌گرفته'), findsNothing);
    expect(find.text('منتظر پاسخ'), findsNWidgets(2));
  });

  testWidgets('legacy Next Follow-up dates never create an automatic due filter', (tester) async {
    await setCanonicalSqliteFixture({
      'arvin.tasks': jsonEncode([
        {
          'id': 'due',
          'title': 'کار موعدرسیده',
          'followUps': [
            {
              'id': 'f1',
              'dateTime': '2026-08-25T10:00:00.000',
              'note': 'سابقه واقعی',
              'result': null,
              'nextFollowUp': '2020-01-01T09:00:00.000',
            },
          ],
        },
        {
          'id': 'replaced',
          'title': 'کار جایگزین‌شده',
          'followUps': [
            {
              'id': 'f2',
              'dateTime': '2026-08-25T10:30:00.000',
              'note': 'سابقه دوم',
              'result': null,
              'nextFollowUp': '2026-08-25T11:00:00.000',
            },
          ],
        },
        {
          'id': 'future',
          'title': 'کار آینده',
          'followUps': [
            {
              'id': 'f3',
              'dateTime': '2026-08-25T11:00:00.000',
              'note': 'سابقه سوم',
              'result': null,
              'nextFollowUp': '2099-01-01T09:00:00.000',
            },
          ],
        },
        {
          'id': 'completed',
          'title': 'کار تکمیل‌شده',
          'completed': true,
          'followUps': [
            {
              'id': 'c1',
              'dateTime': '2026-08-25T12:00:00.000',
              'note': 'سابقه تکمیل‌شده',
              'result': null,
              'nextFollowUp': '2020-01-01T09:00:00.000',
            },
          ],
        },
      ]),
    });

    await pumpFollowUpOfficePageAndWait(tester);

    expect(find.byTooltip('فقط پیگیری‌های موعدرسیده'), findsNothing);
    expect(find.text('کار موعدرسیده'), findsOneWidget);
    expect(find.text('کار جایگزین‌شده'), findsOneWidget);
    expect(find.text('کار آینده'), findsOneWidget);
    expect(find.text('کار تکمیل‌شده'), findsNothing);
    expect(find.text('موعد پیگیری'), findsNothing);
  });

  testWidgets('edits an existing follow-up without creating a duplicate',
      (tester) async {
    await setCanonicalSqliteFixture({
      'arvin.tasks': jsonEncode([
        {
          'id': 't1',
          'title': 'قرارداد مشتری',
          'followUps': [
            {
              'id': 'f1',
              'dateTime': '2026-08-25T10:00:00.000',
              'note': 'تماس اولیه',
              'result': 'منتظر پاسخ',
              'nextFollowUp': null,
            },
          ],
        },
      ]),
    });

    await pumpFollowUpOfficePageAndWait(tester);

    expect(find.text('تماس اولیه'), findsOneWidget);
    await tester.tap(find.byTooltip('ویرایش پیگیری'));
    await _pumpStableFrames(tester);

    expect(find.byType(FollowUpEntryPage), findsOneWidget);
    expect(find.text('ویرایش پیگیری'), findsOneWidget);
    expect(find.text('ذخیره تغییرات'), findsOneWidget);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );

    await tester.tap(find.text('منتظر پاسخ دیگران'));
    await tester.pump();
    await tester.enterText(find.byKey(const ValueKey('follow-up-entry-note')), 'تماس ویرایش‌شده');
    await tester.enterText(find.byKey(const ValueKey('follow-up-entry-result')), 'پاسخ نهایی');
    await tapVisible(tester, 'ذخیره تغییرات');
    await _pumpStableFrames(tester);
    // Let the pushed editor route finish its bounded reverse transition; the
    // editable field and the saved list row briefly share the same text.
    await tester.pump(const Duration(milliseconds: 1000));

    final tasks = (await TaskStore().load()).map((task) => task.toJson()).toList();
    final task = Map<String, dynamic>.from(tasks.single as Map);
    final followUps = task['followUps'] as List<dynamic>;
    final saved = Map<String, dynamic>.from(followUps.single as Map);

    expect(followUps, hasLength(1));
    expect(saved['id'], 'f1');
    expect(saved['note'], 'تماس ویرایش‌شده');
    expect(saved['result'], 'پاسخ نهایی');
    expect(find.byType(FollowUpEntryPage), findsNothing);
    expect(
      find.descendant(
        of: find.byType(FollowUpOfficePage),
        matching: find.text('تماس ویرایش‌شده'),
      ),
      findsOneWidget,
    );
    expect(find.text('پیگیری «قرارداد مشتری» ویرایش شد'), findsOneWidget);
  });

  testWidgets('shows a retry message and keeps data unchanged on write error',
      (tester) async {
    await setCanonicalSqliteFixture({
      'arvin.tasks': jsonEncode([
        {
          'id': 't1',
          'title': 'کار خطاپذیر',
          'followUps': <Object>[],
        },
      ]),
    });

    await pumpFollowUpOfficePageAndWait(
      tester,
      repository: const _ThrowingFollowUpRepository(),
    );

    await tester.tap(find.text('ثبت پیگیری'));
    await _pumpStableFrames(tester);
    await tester.enterText(find.byKey(const ValueKey('follow-up-entry-note')), 'نباید ذخیره شود');
    await tapVisible(tester, 'ذخیره پیگیری');
    await _pumpStableFrames(tester);

    expect(
      find.text('ثبت پیگیری انجام نشد؛ دوباره تلاش کنید'),
      findsOneWidget,
    );

    final tasks = (await TaskStore().load()).map((task) => task.toJson()).toList();
    final task = Map<String, dynamic>.from(tasks.single as Map);

    expect(task['followUps'], isEmpty);
    final button = tester.widget<FloatingActionButton>(
      find.byType(FloatingActionButton),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets(
      'uses canonical stable ID order for equal-time office and waiting projections',
      (tester) async {
    const timestamp = '2026-08-26T12:00:00.000';
    await setCanonicalSqliteFixture({
      'arvin.tasks': jsonEncode([
        {
          'id': 'same-time',
          'title': 'کار با پیگیری هم‌زمان',
          // Deliberately reverse canonical ID order to expose dependence on
          // persisted list order when timestamps are equal.
          'followUps': [
            {
              'id': 'a',
              'dateTime': timestamp,
              'note': 'پیگیری با شناسه کوچک‌تر',
              'result': 'waiting_for_response',
            },
            {
              'id': 'z',
              'dateTime': timestamp,
              'note': 'پیگیری با شناسه بزرگ‌تر',
              'result': 'resolved',
            },
          ],
        },
      ]),
    });

    await pumpFollowUpOfficePageAndWait(tester);

    final latest = find.text('پیگیری با شناسه بزرگ‌تر');
    final earlier = find.text('پیگیری با شناسه کوچک‌تر');
    expect(latest, findsOneWidget);
    expect(earlier, findsOneWidget);
    expect(
      tester.getTopLeft(latest).dy,
      lessThan(tester.getTopLeft(earlier).dy),
    );

    // Stable ID descending makes "z" the latest record. Its resolved state
    // must win over the older waiting record regardless of stored list order.
    await tester.tap(find.byTooltip('فقط منتظر پاسخ'));
    await _pumpStableFrames(tester);
    expect(find.text('کار با پیگیری هم‌زمان'), findsNothing);
  });

  testWidgets('asks the user to create a task when the list is empty',
      (tester) async {
    await setCanonicalSqliteFixture(<String, Object>{});
    await pumpFollowUpOfficePageAndWait(tester);

    await tester.tap(find.text('ثبت پیگیری'));
    await tester.pump();

    expect(find.text('ابتدا یک کار ثبت کنید'), findsOneWidget);
    expect(find.byType(FollowUpEntryPage), findsNothing);
  });
}

class _ThrowingFollowUpRepository extends FollowUpRepository {
  const _ThrowingFollowUpRepository();

  @override
  Future<void> add(String taskId, FollowUp followUp) async {
    throw StateError('simulated write failure');
  }
}
