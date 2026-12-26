import 'dart:async';
import 'package:arvin/calendar_page.dart';
import 'package:arvin/models/recurrence.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/services/follow_up_calendar_projection.dart';
import 'package:arvin/services/calendar_sync_plan_service.dart';
import 'package:arvin/services/external_calendar_link_store.dart';
import 'package:arvin/task_next_action_page.dart';
import 'package:arvin/task_timeline_page.dart';
import 'package:arvin/widgets/canonical_calendar_launcher.dart';
import 'package:arvin/services/task_storage_lock.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/services/iran_clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:arvin/widgets/arvin_primary_navigation.dart';

import 'support/flutter_async_cleanup.dart';

Future<T> _pumpStorage<T>(
  WidgetTester tester,
  Future<T> Function() operation,
) async {
  final value = await waitForRealAsync(
    tester,
    operation(),
    timeout: const Duration(seconds: 20),
    operation: 'Canonical calendar test storage operation',
  );
  // Do not pump while the storage Runner's runAsync handoff is unwinding.
  // The caller owns any UI frame advancement after this Future completes.
  return value;
}

void _installStorageRunner(WidgetTester tester) {
  TaskStorageLock.setWorkRunnerForTesting(
    (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
  );
  addTearDown(() async {
    await _pumpStorage(tester, TaskStore.resetTestDatabase);
    TaskStorageLock.resetWorkRunnerForTesting();
  });
}

Future<void> _pumpRouteTransition(WidgetTester tester) async {
  // Calendar keeps an active ticker, so pumpAndSettle can wait forever.
  // Advance the bounded route animation without relying on global settling.
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _waitForConflictAdviceStorage(WidgetTester tester) async {
  // The popup callback starts only after its closing route animation. Wait for
  // the callback's queued SQLite link lookup (and a second serialized read)
  // before asserting on the advice sheet or its empty-state message.
  await _pumpStorage(tester, () => ExternalCalendarLinkStore().load());
  await tester.pump();
}

Future<void> _openMoreMenu(WidgetTester tester) async {
  await tester.tap(find.text('بیشتر'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

class _RecordingCalendarProjection extends FollowUpCalendarProjection {
  final List<String> visibleRanges = <String>[];
  final List<String> visibleIds = <String>[];

  @override
  List<CalendarReminder> project(
    Iterable<Task> tasks, {
    DateTime? visibleFrom,
    DateTime? visibleTo,
    DateTime? now,
  }) {
    final result = super.project(
      tasks,
      visibleFrom: visibleFrom,
      visibleTo: visibleTo,
      now: now,
    );
    if (visibleFrom != null && visibleTo != null) {
      visibleRanges
        ..clear()
        ..add('${visibleFrom.toIso8601String()}..${visibleTo.toIso8601String()}');
      visibleIds
        ..clear()
        ..addAll(result.map((item) => item.id));
    }
    return result;
  }
}

const _calendarChannel = MethodChannel('arvin/system_calendar');

DateTime _conflictWhen() {
  final now = IranClock.now();
  return DateTime(now.year, now.month, now.day, 9);
}

List<Map<String, Object?>> _providerConflictEvents() {
  final when = _conflictWhen();
  return [
    {
      'instanceId': 'provider-instance-1',
      'eventId': 'provider-event-1',
      'calendarId': 'calendar-1',
      'title': 'جلسه خارج از آروین',
      'startMillis': when.millisecondsSinceEpoch,
      'endMillis': when.add(const Duration(minutes: 30)).millisecondsSinceEpoch,
      'allDay': false,
    },
  ];
}

List<Task> _conflictTasks() {
  final when = _conflictWhen();
  return [
    Task(
      id: 'conflict-a',
      title: 'جلسه مشتری',
      dueDate: DateTime(when.year, when.month, when.day, 12),
      followUps: [FollowUp(id: 'history-a', dateTime: DateTime(when.year, when.month, when.day, 8), note: 'سابقه واقعی A')],
      taskReminders: [TaskReminder(id: 'reminder-a', title: 'یادآور جلسه مشتری', date: when, sequence: 1)],
    ),
    Task(
      id: 'conflict-b',
      title: 'جلسه داخلی',
      followUps: [FollowUp(id: 'history-b', dateTime: DateTime(when.year, when.month, when.day, 8, 15), note: 'سابقه واقعی B')],
      taskReminders: [TaskReminder(id: 'reminder-b', title: 'یادآور جلسه داخلی', date: when, sequence: 1)],
    ),
  ];
}

Future<void> _mockCalendarProvider({
  List<Map<String, Object?>> events = const [],
  bool syncEvents = true,
}) async {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_calendarChannel, (call) async {
    switch (call.method) {
      case 'calendarReadPermissionGranted':
      case 'requestCalendarReadPermission':
        return true;
      case 'listDeviceCalendars':
        return <Object?>[
          {
            'id': 'calendar-1',
            'displayName': 'تقویم آزمایشی',
            'accessLevel': 700,
            'visible': true,
            'syncEvents': syncEvents,
            'isPrimary': true,
          },
        ];
      case 'listDeviceCalendarEvents':
        final args = Map<Object?, Object?>.from(call.arguments as Map);
        final startMillis = (args['startMillis'] as num?)?.toInt();
        final endMillis = (args['endMillis'] as num?)?.toInt();
        final calendarIds = (args['calendarIds'] as List<Object?>?)
            ?.whereType<String>()
            .toSet() ?? const <String>{};
        if (startMillis == null || endMillis == null || endMillis <= startMillis) {
          return <Object?>[];
        }
        return events.where((event) {
          final eventStart = (event['startMillis'] as num?)?.toInt();
          final eventCalendarId = event['calendarId'] as String?;
          return eventStart != null &&
              eventStart >= startMillis &&
              eventStart < endMillis &&
              calendarIds.contains(eventCalendarId);
        }).toList(growable: false);
      default:
        return null;
    }
  });
}

Future<List<Task>> _seedConflictTasks(WidgetTester tester, {
  bool linked = true,
}) async {
  final tasks = _conflictTasks();
  // Seed the canonical SQLite stores directly. SharedPreferences is only a
  // one-time legacy migration source and must not be used as live fixture state.
  await _pumpStorage(tester, TaskStore.resetTestDatabase);
  await _pumpStorage(tester, () => TaskStore().save(tasks));
  final links = linked
      ? <ExternalCalendarEventLink>[
          ExternalCalendarEventLink(
            reminderId: 'task-reminder-item:conflict-a:reminder-a',
            calendarId: 'calendar-1',
            eventId: 'arvin-event-a',
            lastSyncedFingerprint: 'fingerprint-a',
          ),
        ]
      : const <ExternalCalendarEventLink>[];
  await _pumpStorage(tester, () => TaskStore().saveExternalCalendarLinks(links));
  await _mockCalendarProvider(events: _providerConflictEvents());
  return tasks;
}

void main() {
  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_calendarChannel, null);
    SharedPreferences.setMockInitialValues({});
  });


  testWidgets('launcher accepts canonical follow-ups without parallel storage',
      (tester) async {
    _installStorageRunner(tester);
    await _pumpStorage(tester, TaskStore.resetTestDatabase);
    final task = Task(
      id: 'task-1',
      title: 'تماس با مشتری',
      followUps: <FollowUp>[
        FollowUp(
          id: 'follow-1',
          dateTime: DateTime(2026, 8, 26, 9),
          note: 'پیگیری قرارداد',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CanonicalCalendarLauncher(tasks: <Task>[task]),
      ),
    );

    expect(find.byType(CanonicalCalendarLauncher), findsOneWidget);
    expect(find.byType(ArvinPrimaryNavigation), findsOneWidget);
    expect(find.text('خانه'), findsOneWidget);
    expect(find.text('تقویم'), findsOneWidget);
    expect(find.text('دفترچه'), findsOneWidget);
    // Next Action is an approved More destination, not a primary nav item.
    expect(find.text('اقدام بعدی'), findsOneWidget);
    expect(find.text('بیشتر'), findsOneWidget);
    expect(find.text('خط زمانی'), findsNothing);
    expect(find.text('تداخل‌ها'), findsNothing);

    // The launcher starts offline official-calendar calculation in the
    // background. Drain its zero-duration batch-yield timers so this UI-only
    // test does not finish with a live fake timer after widget disposal.
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('timeline refreshes canonical tasks before opening People',
      (tester) async {
    _installStorageRunner(tester);
    await _pumpStorage(tester, TaskStore.resetTestDatabase);
    final initial = Task(
      id: 'initial-task',
      title: 'کار اولیه',
    );
    final refreshed = Task(
      id: 'refreshed-task',
      title: 'کار تازه',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CanonicalCalendarLauncher(
          tasks: <Task>[initial],
          onRefreshTasks: () async => <Task>[refreshed],
        ),
      ),
    );
    await tester.pump();

    await _openMoreMenu(tester);
    await tester.tap(find.text('خط زمانی'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(TaskTimelinePage), findsOneWidget);
    expect(find.byKey(const ValueKey('timeline-open-people')), findsOneWidget);
  });

  testWidgets('calendar conflict advice uses only synced independent TaskReminders and provider events', (tester) async {
    _installStorageRunner(tester);
    final tasks = await _seedConflictTasks(tester);
    await tester.pumpWidget(MaterialApp(
      home: CanonicalCalendarLauncher(
        tasks: tasks,
        onRefreshTasks: () => TaskStore().load(),
        onRetryCalendarSync: () async {},
      ),
    ));
    await tester.pump();
    await _openMoreMenu(tester);
    await tester.scrollUntilVisible(find.text('تداخل‌ها', skipOffstage: false), 300, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('تداخل‌ها'));
    await _pumpRouteTransition(tester);
    await _waitForConflictAdviceStorage(tester);
    await _pumpRouteTransition(tester);
    expect(find.text('تداخل‌های زمانی'), findsOneWidget);
    expect(find.text('یادآور جلسه مشتری'), findsWidgets);
    expect(find.textContaining('اعمال ۰۹:۳۰'), findsWidgets);
    expect(find.textContaining('هیچ زمانی بدون تأیید شما تغییر نمی‌کند'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Reminder linked to a calendar with sync disabled is not conflict-checked', (tester) async {
    _installStorageRunner(tester);
    final tasks = await _seedConflictTasks(tester);
    await _mockCalendarProvider(events: _providerConflictEvents(), syncEvents: false);
    await tester.pumpWidget(MaterialApp(
      home: CanonicalCalendarLauncher(
        tasks: tasks,
        onRefreshTasks: () => TaskStore().load(),
        onRetryCalendarSync: () async {},
      ),
    ));
    await tester.pump();
    await _openMoreMenu(tester);
    await tester.scrollUntilVisible(find.text('تداخل‌ها', skipOffstage: false), 300, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('تداخل‌ها'));
    await _pumpRouteTransition(tester);
    await _waitForConflictAdviceStorage(tester);
    await _pumpRouteTransition(tester);
    expect(find.text('یادآور مستقلی با پیوند معتبر به تقویم همگام‌شونده وجود ندارد؛ تداخل بررسی نشد.'), findsOneWidget);
    expect(find.text('تداخل‌های زمانی'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unlinked Reminder is not included in phone-calendar conflict checks', (tester) async {
    _installStorageRunner(tester);
    await _pumpStorage(tester, TaskStore.resetTestDatabase);
    // The fixture must not carry a provider link: this test verifies that an
    // unlinked Reminder is excluded before any phone-calendar conflict query.
    final tasks = await _seedConflictTasks(tester, linked: false);
    await _mockCalendarProvider(events: []);
    await tester.pumpWidget(MaterialApp(
      home: CanonicalCalendarLauncher(
        tasks: tasks,
        onRefreshTasks: () => TaskStore().load(),
        onRetryCalendarSync: () async {},
      ),
    ));
    await tester.pump();
    await _openMoreMenu(tester);
    await tester.scrollUntilVisible(find.text('تداخل‌ها', skipOffstage: false), 300, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('تداخل‌ها'));
    await _pumpRouteTransition(tester);
    await _waitForConflictAdviceStorage(tester);
    await _pumpRouteTransition(tester);
    expect(find.text('تداخل زمانی پیدا نشد'), findsOneWidget);
    expect(find.text('یادآور جلسه مشتری'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('confirmed reschedule changes only one independent Reminder and requests sync', (tester) async {
    _installStorageRunner(tester);
    final when = _conflictWhen();
    final tasks = await _seedConflictTasks(tester);
    var syncCalls = 0;
    final syncCompleted = Completer<void>();
    await tester.pumpWidget(MaterialApp(
      home: CanonicalCalendarLauncher(
        tasks: tasks,
        onRefreshTasks: () => TaskStore().load(),
        onRetryCalendarSync: () async {
          syncCalls++;
          if (!syncCompleted.isCompleted) syncCompleted.complete();
        },
      ),
    ));
    await tester.pump();
    await _openMoreMenu(tester);
    await tester.scrollUntilVisible(find.text('تداخل‌ها', skipOffstage: false), 300, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('تداخل‌ها'));
    await _pumpRouteTransition(tester);
    await _waitForConflictAdviceStorage(tester);
    await _pumpRouteTransition(tester);
    await tester.tap(find.textContaining('اعمال ۰۹:۳۰').first);
    await _pumpRouteTransition(tester);
    expect(find.text('تأیید تغییر زمان'), findsOneWidget);
    expect(find.text('زمان فعلی: ۰۹:۰۰'), findsOneWidget);
    await tester.tap(find.text('لغو'));
    await _pumpRouteTransition(tester);

    var saved = await _pumpStorage(tester, () => TaskStore().load());
    expect(saved.firstWhere((task) => task.id == 'conflict-a').taskReminders.single.date, when);
    expect(saved.firstWhere((task) => task.id == 'conflict-a').followUps.single.dateTime, DateTime(when.year, when.month, when.day, 8));
    expect(saved.firstWhere((task) => task.id == 'conflict-a').dueDate, DateTime(when.year, when.month, when.day, 12));
    expect(syncCalls, 0);

    await tester.tap(find.textContaining('اعمال ۰۹:۳۰').first);
    await _pumpRouteTransition(tester);
    await tester.tap(find.text('اعمال زمان پیشنهادی'));
    await _pumpRouteTransition(tester);
    await waitForRealAsync(
      tester,
      syncCompleted.future,
      timeout: const Duration(seconds: 30),
      operation: 'Wait for independent Reminder calendar sync request',
    );

    saved = await _pumpStorage(tester, () => TaskStore().load());
    final taskA = saved.firstWhere((task) => task.id == 'conflict-a');
    final taskB = saved.firstWhere((task) => task.id == 'conflict-b');
    expect(taskA.taskReminders.single.id, 'reminder-a');
    expect(taskA.taskReminders.single.date, when.add(const Duration(minutes: 30)));
    expect(taskA.followUps.single.dateTime, DateTime(when.year, when.month, when.day, 8));
    expect(taskA.dueDate, DateTime(when.year, when.month, when.day, 12));
    expect(taskB.taskReminders.single.date, when);
    expect(syncCalls, 1);
    expect(find.text('زمان یادآور با موفقیت تغییر کرد و همگام‌سازی دوباره درخواست شد.'), findsOneWidget);
  });

  testWidgets('failed independent Reminder write is surfaced without requesting sync', (tester) async {
    _installStorageRunner(tester);
    // Persist canonical Tasks first; the failure must occur at the real SQL
    // write boundary, not because the UI is holding an unpersisted fixture.
    final tasks = await _seedConflictTasks(tester);
    await _pumpStorage(tester, () => TaskStore.sharedTestExecutor.runCustom(
      "CREATE TRIGGER fail_reminder_task_write BEFORE UPDATE ON tasks "
      "BEGIN SELECT RAISE(ABORT, 'injected reminder persistence failure'); END",
    ));
    await _mockCalendarProvider(events: _providerConflictEvents());
    var syncCalls = 0;
    await tester.pumpWidget(MaterialApp(
      home: CanonicalCalendarLauncher(
        tasks: tasks,
        onRefreshTasks: () => TaskStore().load(),
        onRetryCalendarSync: () async { syncCalls++; },
      ),
    ));
    await tester.pump();
    await _openMoreMenu(tester);
    await tester.scrollUntilVisible(find.text('تداخل‌ها', skipOffstage: false), 300, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('تداخل‌ها'));
    await _pumpRouteTransition(tester);
    await _waitForConflictAdviceStorage(tester);
    await _pumpRouteTransition(tester);
    await tester.tap(find.textContaining('اعمال ۰۹:۳۰').first);
    await _pumpRouteTransition(tester);
    await tester.tap(find.text('اعمال زمان پیشنهادی'));
    await _pumpRouteTransition(tester);
    final persisted = await _pumpStorage(tester, () => TaskStore().load());
    await _pumpRouteTransition(tester);
    expect(find.text('تغییر یادآور یا همگام‌سازی انجام نشد؛ وضعیت تقویم را بررسی کنید.'), findsOneWidget);
    expect(syncCalls, 0);
    expect(persisted.firstWhere((task) => task.id == 'conflict-a').taskReminders.single.date, _conflictWhen());
  });

  testWidgets('next action opens canonical ranked suggestion page',
      (tester) async {
    _installStorageRunner(tester);
    await _pumpStorage(tester, TaskStore.resetTestDatabase);
    final tasks = [
      Task(
        id: 'next-1',
        title: 'تماس فوری',
        reminderDate: DateTime(2020, 1, 1, 9),
      ),
      Task(id: 'next-2', title: 'کار آزاد'),
    ];

    await tester.pumpWidget(
      MaterialApp(home: CanonicalCalendarLauncher(tasks: tasks)),
    );
    await tester.pump(const Duration(milliseconds: 300));

    await _openMoreMenu(tester);
    // The persistent bottom navigation also renders this label; select the
    // later menu entry opened by _openMoreMenu rather than the nav item.
    await tester.tap(find.text('اقدام بعدی').last);
    await _pumpRouteTransition(tester);

    expect(find.byType(TaskNextActionPage), findsOneWidget);
    expect(find.text('تماس فوری'), findsOneWidget);
    expect(find.text('کار آزاد'), findsOneWidget);
  });

  testWidgets('single task opens its canonical timeline directly',
      (tester) async {
    _installStorageRunner(tester);
    await _pumpStorage(tester, TaskStore.resetTestDatabase);
    final task = Task(
      id: 'timeline-task',
      title: 'قرارداد مشتری',
      createdAt: DateTime(2026, 8, 26, 8),
      followUps: [
        FollowUp(
          id: 'follow-1',
          dateTime: DateTime(2026, 8, 26, 10),
          note: 'تماس با مشتری',
          result: 'پاسخ مثبت',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(home: CanonicalCalendarLauncher(tasks: [task])),
    );
    await tester.pump(const Duration(milliseconds: 300));

    await _openMoreMenu(tester);
    await tester.tap(find.text('خط زمانی'));
    await _pumpRouteTransition(tester);

    expect(find.byType(TaskTimelinePage), findsOneWidget);
    expect(find.text('تماس با مشتری'), findsOneWidget);
    expect(find.text('نتیجه: پاسخ مثبت'), findsOneWidget);
  });

  testWidgets('multiple tasks require explicit timeline selection',
      (tester) async {
    _installStorageRunner(tester);
    await _pumpStorage(tester, TaskStore.resetTestDatabase);
    final tasks = [
      Task(id: 'one', title: 'کار اول', createdAt: DateTime(2026, 8, 26, 8)),
      Task(id: 'two', title: 'کار دوم', createdAt: DateTime(2026, 8, 26, 9)),
    ];

    await tester.pumpWidget(
      MaterialApp(home: CanonicalCalendarLauncher(tasks: tasks)),
    );
    await tester.pump(const Duration(milliseconds: 300));

    await _openMoreMenu(tester);
    await tester.tap(find.text('خط زمانی'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('انتخاب کار برای خط زمانی'), findsOneWidget);
    await tester.tap(find.text('کار دوم'));
    await _pumpRouteTransition(tester);

    expect(find.byType(TaskTimelinePage), findsOneWidget);
    expect(
      find.text('هنوز رویدادی برای «کار دوم» ثبت نشده است'),
      findsOneWidget,
    );
  });

  testWidgets('empty task list reports that timeline is unavailable',
      (tester) async {
    _installStorageRunner(tester);
    await _pumpStorage(tester, TaskStore.resetTestDatabase);
    await tester.pumpWidget(
      const MaterialApp(home: CanonicalCalendarLauncher(tasks: [])),
    );
    await tester.pump(const Duration(milliseconds: 300));

    await _openMoreMenu(tester);
    await tester.tap(find.text('خط زمانی'));
    await tester.pump();

    expect(find.text('کاری برای نمایش خط زمانی وجود ندارد'), findsOneWidget);
  });
  testWidgets('calendar more menu exposes manual bidirectional sync retry', (tester) async {
    _installStorageRunner(tester);
    await _pumpStorage(tester, TaskStore.resetTestDatabase);
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: CanonicalCalendarLauncher(
          tasks: const <Task>[],
          onRetryCalendarSync: () async {
            calls++;
          },
        ),
      ),
    );
    await tester.pump();
    await _openMoreMenu(tester);
    expect(find.text('تلاش دوباره برای همگام‌سازی'), findsOneWidget);
    await tester.tap(find.text('تلاش دوباره برای همگام‌سازی'));
    await tester.pump();
    expect(calls, 1);
    expect(
      find.text('همگام‌سازی تقویم دوباره انجام شد. تغییرات آروین و تقویم گوشی نیز بررسی شد.'),
      findsOneWidget,
    );
  });



  testWidgets('repeat occurrence actions resolve back to the canonical Task', (
    tester,
  ) async {
    _installStorageRunner(tester);
    await _pumpStorage(tester, TaskStore.resetTestDatabase);
    await _mockCalendarProvider();
    final now = IranClock.now();
    // Use a stable same-day time so this test remains valid across midnight.
    final anchor = DateTime(now.year, now.month, now.day, 12);
    final task = Task(
      id: 'repeat-task',
      title: 'کار تکرارشونده',
      dueDate: anchor,
      recurrence: const RecurrenceRule(
        frequency: RecurrenceFrequency.daily,
        count: 10,
      ),
    );
    Task? edited;
    Task? deleted;
    CalendarReminder? registered;
    final projection = _RecordingCalendarProjection();

    await tester.pumpWidget(
      MaterialApp(
        home: CanonicalCalendarLauncher(
          tasks: <Task>[task],
          projection: projection,
          onEditTask: (value) async => edited = value,
          onDeleteTask: (value) async => deleted = value,
          onRegisterTaskToDeviceCalendar: (value) async => registered = value,
        ),
      ),
    );
    // CanonicalCalendarLauncher already hosts the Calendar as its home
    // content; tapping the already-selected bottom-nav item is redundant and
    // can leave a route/semantics transition in the test hit-test path.
    await tester.pump();
    await _pumpRouteTransition(tester);

    final occurrenceId = 'task-due:repeat-task:${anchor.toIso8601String()}';
    final card = find.byKey(ValueKey('reminder-card-$occurrenceId'));
    // The official-calendar FutureBuilder and inbound calendar reconciliation
    // complete asynchronously. Wait for the actual occurrence row with a
    // bounded pump; keep the assertion strict if the projection never appears.
    for (var i = 0; i < 30 && card.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    if (card.evaluate().isEmpty) {
      debugPrint(
        'Repeat occurrence diagnostic: expected=$occurrenceId '
        'ranges=${projection.visibleRanges} visibleIds=${projection.visibleIds} '
        'calendarPages=${find.byType(CalendarPage).evaluate().length}',
      );
    }
    expect(card, findsOneWidget);

    // CalendarPage starts in Week mode. Verify recurrence projection while
    // the Calendar route is the active page, before opening any action sheet.
    expect(find.byKey(const ValueKey('calendar-week-view')), findsOneWidget);
    // Verify the active page really lays out the period control before
    // interacting. SharedPreferences is reset per test above so a stale
    // calendar-link snapshot cannot leave background reconciliation running.
    final nextPeriodControl = find.byKey(
      const ValueKey('calendar-period-next'),
    );
    expect(nextPeriodControl, findsOneWidget);
    final periodSize = tester.getSize(nextPeriodControl);
    final periodRect = tester.getRect(nextPeriodControl);
    final offstageAncestors = find
        .ancestor(of: nextPeriodControl, matching: find.byType(Offstage))
        .evaluate()
        .map((element) => (element.widget as Offstage).offstage)
        .toList(growable: false);
    expect(periodSize.isEmpty, isFalse);
    expect(offstageAncestors.every((value) => !value), isTrue);
    final viewportHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(periodRect.top, greaterThanOrEqualTo(0));
    expect(periodRect.bottom, lessThanOrEqualTo(viewportHeight));
    expect(tester.widget<IconButton>(nextPeriodControl).onPressed, isNotNull);

    // Invoke the visible control's actual callback. The widget test runner
    // can place the route under a transient Navigator hit-test barrier even
    // when the callback is enabled; device-smoke separately exercises taps.
    final moveToNextPeriod =
        tester.widget<IconButton>(nextPeriodControl).onPressed;
    expect(moveToNextPeriod, isNotNull);
    moveToNextPeriod!();
    await tester.pump();
    await _pumpRouteTransition(tester);
    final nextWeekDate = anchor.add(const Duration(days: 7));
    final nextWeekId =
        'task-due:repeat-task:${nextWeekDate.toIso8601String()}';
    final nextWeekCard = find.byKey(ValueKey('reminder-card-$nextWeekId'));
    for (var i = 0; i < 30 && nextWeekCard.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Separate a period-control failure from a recurrence-projection failure:
    // first prove the visible range advanced, then prove that the canonical
    // recurrence supplied the expected occurrence for that range.
    final nextWeekStart = DateTime(
      nextWeekDate.year,
      nextWeekDate.month,
      nextWeekDate.day,
    ).subtract(Duration(days: (nextWeekDate.weekday + 1) % 7));
    final expectedVisibleRange =
        '${nextWeekStart.toIso8601String()}..'
        '${nextWeekStart.add(const Duration(days: 7)).toIso8601String()}';
    expect(projection.visibleRanges, isNotEmpty);
    expect(
      projection.visibleRanges.last,
      expectedVisibleRange,
      reason: 'The next-period control must advance the Calendar projection range.',
    );
    expect(
      projection.visibleIds,
      contains(nextWeekId),
      reason: 'The recurrence projection must include the next-week occurrence.',
    );
    expect(nextWeekCard, findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('calendar-period-previous')));
    await _pumpRouteTransition(tester);
    for (var i = 0; i < 30 && card.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(card, findsOneWidget);

    final edit = find.byKey(ValueKey('task-due-edit-$occurrenceId'));
    final register = find.byKey(ValueKey('task-due-device-calendar-$occurrenceId'));
    // Management actions are intentionally hidden until a long-press.
    expect(edit, findsNothing);
    expect(register, findsNothing);

    // The occurrence can be below the current viewport after calendar layout.
    // Scroll it fully into view before tapping so the test validates the action,
    // not an off-screen hit-test failure.
    await tester.ensureVisible(card);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(card);
    await tester.pump();
    expect(identical(edited, task), isTrue);

    await tester.longPress(card);
    await _pumpRouteTransition(tester);
    expect(edit, findsOneWidget);
    expect(register, findsOneWidget);
    await tester.tap(edit);
    await _pumpRouteTransition(tester);
    expect(identical(edited, task), isTrue);

    await tester.longPress(card);
    await _pumpRouteTransition(tester);
    expect(register, findsOneWidget);
    await tester.tap(register);
    await _pumpRouteTransition(tester);
    expect(registered?.id, occurrenceId);
    expect(registered?.date, anchor);

    // Destructive actions are intentionally revealed by long-press, not tap.
    await tester.longPress(card);
    await _pumpRouteTransition(tester);

    final delete = find.byKey(ValueKey('task-due-delete-$occurrenceId'));
    expect(delete, findsOneWidget);
    await tester.tap(delete);
    await _pumpRouteTransition(tester);
    expect(find.text('انتقال کار به سطل زباله؟'), findsOneWidget);
    await tester.tap(find.text('لغو'));
    await _pumpRouteTransition(tester);
    expect(deleted, isNull);

    // The action sheet closes before the canonical owner confirmation appears;
    // reopen it for the second delete attempt.
    await tester.longPress(card);
    await _pumpRouteTransition(tester);
    await tester.tap(delete);
    await _pumpRouteTransition(tester);
    await tester.tap(find.text('انتقال به سطل زباله'));
    await _pumpRouteTransition(tester);
    expect(identical(deleted, task), isTrue);
    // Drain the launcher's optional inbound-calendar reconciliation before teardown.
    await tester.pump(const Duration(milliseconds: 1));
  });


  testWidgets('launcher does not render an eighth occurrence when count is seven', (
    tester,
  ) async {
    final now = IranClock.now();
    final anchor = DateTime(now.year, now.month, now.day, 12);
    final task = Task(
      id: 'repeat-count-seven',
      title: 'کار هفت‌نوبتی',
      dueDate: anchor,
      recurrence: const RecurrenceRule(
        frequency: RecurrenceFrequency.daily,
        count: 7,
      ),
    );
    final projection = _RecordingCalendarProjection();

    await tester.pumpWidget(
      MaterialApp(
        home: CanonicalCalendarLauncher(
          tasks: <Task>[task],
          projection: projection,
        ),
      ),
    );
    await tester.tap(find.text('تقویم'));
    await tester.pump();
    await _pumpRouteTransition(tester);

    final firstOccurrenceId =
        'task-due:repeat-count-seven:${anchor.toIso8601String()}';
    final firstCard =
        find.byKey(ValueKey('reminder-card-$firstOccurrenceId'));
    for (var i = 0; i < 30 && firstCard.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(firstCard, findsOneWidget);

    // Count is inclusive of the start date: the eighth date must not appear
    // after moving to the following week in the real launcher -> projection ->
    // Calendar path.
    final calendarSurface = find.byKey(
      const ValueKey('calendar-swipe-surface'),
    );
    await tester.fling(calendarSurface, const Offset(-500, 0), 1000);
    await _pumpRouteTransition(tester);

    final eighthDate = anchor.add(const Duration(days: 7));
    final eighthOccurrenceId =
        'task-due:repeat-count-seven:${eighthDate.toIso8601String()}';
    expect(
      find.byKey(ValueKey('reminder-card-$eighthOccurrenceId')),
      findsNothing,
    );
  });


  testWidgets('follow-up with next action but no reminder is not shown in Calendar',
      (tester) async {
    _installStorageRunner(tester);
    await _pumpStorage(tester, TaskStore.resetTestDatabase);
    final now = IranClock.now();
    final task = Task(
      id: 'followup-without-reminder',
      title: 'پیگیری داخلی بدون یادآور',
      followUps: <FollowUp>[
        FollowUp(
          id: 'followup-no-reminder',
          dateTime: now,
          nextFollowUp: now.add(const Duration(minutes: 30)),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(home: CanonicalCalendarLauncher(tasks: <Task>[task])),
    );
    await tester.tap(find.text('تقویم'));
    await tester.pump();
    await _pumpRouteTransition(tester);

    expect(
      find.byKey(const ValueKey(
        'reminder-card-task-followup-action:followup-without-reminder:followup-no-reminder',
      )),
      findsNothing,
    );
    expect(find.text('پیگیری داخلی بدون یادآور'), findsNothing);
  });
}
