import 'package:arvin/models/task.dart';
import 'package:arvin/models/center.dart' as domain;
import 'package:arvin/models/goal_project.dart';
import 'package:arvin/arvin_colors.dart';
import 'package:arvin/models/recurrence.dart';
import 'package:arvin/task_editor_dialog.dart';
import 'package:arvin/services/iran_clock.dart';
import 'package:arvin/services/arvin_date_time_engine.dart';
import 'package:arvin/services/persian_date_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> selectTodayInCalendar(WidgetTester tester) async {
  final today = DateUtils.dateOnly(IranClock.now());
  final jalali = const PersianDateFormatter().toJalali(today);
  await tester.tap(find.byKey(ValueKey('persian-date-day-${jalali.day}')));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpEditor(
    WidgetTester tester, {
    Task? task,
    List<String> knownTags = const [],
    List<ProjectPlan> projects = const [],
    List<domain.Center> centers = const [],
    String? selectedProjectId,
    ValueChanged<String?>? onProjectChanged,
    ValueChanged<Task?>? onResult,
    DateTime? now,
  }) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  final result = await showDialog<Task>(
                    context: context,
                    builder: (_) => ArvinTaskEditorDialog(task: task, knownTags: knownTags, projects: projects, centers: centers, selectedProjectId: selectedProjectId, onProjectChanged: onProjectChanged, now: now),
                  );
                  onResult?.call(result);
                },
                child: const Text('باز کردن'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('باز کردن'));
    await tester.pumpAndSettle();
  }

  testWidgets('full Task form exposes canonical follow-up records instead of a toggle',
      (tester) async {
    final task = Task(
      id: '1',
      title: 'تماس با علی',
      description: 'پیگیری مشتری',
      followUpEnabled: true,
      followUpDate: DateTime(2026, 8, 27, 10, 30),
      tags: const ['مشتری'],
    );

    await pumpEditor(tester, task: task);

    expect(find.byKey(const ValueKey('arvin-task-editor-dialog')), findsOneWidget);
    expect(find.text('پیگیری‌ها'), findsOneWidget);
    expect(find.byKey(const ValueKey('task-editor-add-followup')), findsOneWidget);
    expect(find.text('کار پیگیری‌دار'), findsNothing);
    expect(find.byKey(const ValueKey('task-editor-followup-enabled')), findsNothing);
    expect(find.text('زمان پیگیری'), findsNothing);
    expect(find.byKey(const ValueKey('task-editor-followup-date-rollbox')), findsNothing);
    expect(find.byKey(const ValueKey('task-editor-followup-time-rollbox')), findsNothing);
    expect(find.text('مشتری'), findsOneWidget);

    final save = tester.widget<FilledButton>(
      find.byKey(const ValueKey('task-editor-header-save')),
    );
    expect(save.style?.backgroundColor?.resolve({}), ArvinColors.primary);
  });

  testWidgets('saving an ordinary Task does not invent follow-up records or timestamps',
      (tester) async {
    Task? result;
    await pumpEditor(tester, onResult: (value) => result = value);
    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.followUpEnabled, isFalse);
    expect(result!.followUpDate, isNull);
    expect(result!.followUps, isEmpty);
  });


  testWidgets('Task editor saves a new follow-up record with separate title and note',
      (tester) async {
    Task? result;
    await pumpEditor(tester, onResult: (value) => result = value);

    await tester.ensureVisible(find.byKey(const ValueKey('task-editor-add-followup')));
    await tester.tap(find.byKey(const ValueKey('task-editor-add-followup')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('follow-up-entry-title')),
      'تماس مجدد',
    );
    await tester.enterText(
      find.byKey(const ValueKey('follow-up-entry-note')),
      'در انتظار ارسال پاسخ',
    );
    await tester.tap(find.byKey(const ValueKey('follow-up-entry-save')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.followUps, hasLength(1));
    expect(result!.followUps.single.title, 'تماس مجدد');
    expect(result!.followUps.single.note, 'در انتظار ارسال پاسخ');
    expect(result!.followUpEnabled, isFalse);
    expect(result!.followUpDate, isNull);
  });


  testWidgets('editing and saving preserves the exact existing follow-up time',
      (tester) async {
    Task? result;
    final task = Task(
      id: 'edit',
      title: 'جلسه',
      followUpEnabled: true,
      followUpDate: DateTime(2026, 8, 27, 10, 30),
    );

    await pumpEditor(
      tester,
      task: task,
      onResult: (value) => result = value,
    );

    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pump();

    expect(result, isNotNull);
    expect(result!.followUpEnabled, isTrue);
    expect(result!.followUpDate, DateTime(2026, 8, 27, 10, 30));
  });

  testWidgets('new ordinary Task exposes the follow-up list without inventing records',
      (tester) async {
    Task? result;
    await pumpEditor(tester, onResult: (value) => result = value);

    expect(find.text('پیگیری‌ها'), findsOneWidget);
    expect(find.byKey(const ValueKey('task-editor-add-followup')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-editor-followup-date-rollbox')), findsNothing);
    expect(find.byKey(const ValueKey('task-editor-followup-time-rollbox')), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('task-editor-title')),
      'کار بدون پیگیری',
    );
    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.followUpEnabled, isFalse);
    expect(result!.followUpDate, isNull);
  });

  testWidgets('editing Task preserves legacy state and all existing follow-up history',
      (tester) async {
    Task? result;
    final history = [
      FollowUp(
        id: 'f1',
        dateTime: DateTime(2026, 8, 20, 9),
        note: 'تماس اول',
      ),
      FollowUp(
        id: 'f2',
        dateTime: DateTime(2026, 8, 22, 11, 15),
        note: 'تماس دوم',
      ),
    ];
    final task = Task(
      id: 'history',
      title: 'پرونده مشتری',
      followUpEnabled: true,
      followUpDate: DateTime(2026, 8, 28, 12),
      followUps: history,
      category: 'مشتریان',
      checklist: const ['[ ] ارسال قرارداد'],
    );

    await pumpEditor(
      tester,
      task: task,
      onResult: (value) => result = value,
    );

    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.id, 'history');
    expect(result!.followUpEnabled, isTrue);
    expect(result!.followUpDate, DateTime(2026, 8, 28, 12));
    expect(result!.followUps, hasLength(2));
    expect(result!.followUps.last.note, 'تماس دوم');
    expect(result!.category, 'مشتریان');
    expect(result!.checklist, const ['[ ] ارسال قرارداد']);
  });
  testWidgets('editing preserves Center, Project, Category and unknown metadata', (tester) async {
    Task? result;
    final task = Task(
      id: 'hierarchy-links',
      title: 'کار دارای ارتباط',
      centerId: 'center-a',
      projectId: 'project-a',
      categoryId: 'category-a',
      extensionData: const <String, dynamic>{'futureMetadata': 'preserve-me'},
    );

    await pumpEditor(tester, task: task, onResult: (value) => result = value);
    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.id, 'hierarchy-links');
    expect(result!.centerId, 'center-a');
    expect(result!.projectId, 'project-a');
    expect(result!.categoryId, 'category-a');
    expect(result!.extensionData['futureMetadata'], 'preserve-me');
  });

  testWidgets('editing returns the selected Project in the canonical Task payload', (tester) async {
    Task? result;
    final task = Task(
      id: 'project-reassignment',
      title: 'کار دارای پروژه',
      projectId: 'project-a',
    );

    await pumpEditor(
      tester,
      task: task,
      projects: [
        ProjectPlan(id: 'project-a', title: 'پروژه الف'),
        ProjectPlan(id: 'project-b', title: 'پروژه ب'),
      ],
      selectedProjectId: 'project-b',
      onResult: (value) => result = value,
    );
    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.projectId, 'project-b');
  });


  testWidgets('changing Center clears an incompatible Project and permits a compatible reassignment', (tester) async {
    Task? result;
    String? callbackProjectId = 'project-old';
    final oldCenter = domain.Center(
      id: 'center-old',
      name: 'مرکز قدیمی',
      createdAt: DateTime(2026, 11, 30),
      updatedAt: DateTime(2026, 11, 30),
    );
    final newCenter = domain.Center(
      id: 'center-new',
      name: 'مرکز جدید',
      createdAt: DateTime(2026, 11, 30),
      updatedAt: DateTime(2026, 11, 30),
    );
    final oldProject = ProjectPlan(
      id: 'project-old',
      title: 'پروژه قدیمی',
      centerIds: const ['center-old'],
    );
    final newProject = ProjectPlan(
      id: 'project-new',
      title: 'پروژه جدید',
      centerIds: const ['center-new'],
    );

    await pumpEditor(
      tester,
      task: Task(
        id: 'simultaneous-hierarchy-change',
        title: 'کار',
        centerId: 'center-old',
        projectId: 'project-old',
      ),
      centers: [oldCenter, newCenter],
      projects: [oldProject, newProject],
      selectedProjectId: 'project-old',
      onProjectChanged: (value) => callbackProjectId = value,
      onResult: (value) => result = value,
    );

    await tester.tap(find.byKey(const ValueKey('task-editor-center')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مرکز جدید').last);
    await tester.pumpAndSettle();
    expect(callbackProjectId, isNull);

    await tester.tap(find.byKey(const ValueKey('task-editor-project')));
    await tester.pumpAndSettle();
    expect(find.text('پروژه قدیمی'), findsNothing);
    expect(find.text('پروژه جدید'), findsOneWidget);
    await tester.tap(find.text('پروژه جدید'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.centerId, 'center-new');
    expect(result!.projectId, 'project-new');
    expect(callbackProjectId, 'project-new');
  });

  testWidgets('editing preserves explicit NULL hierarchy fields', (tester) async {
    Task? result;
    final task = Task.fromJson(<String, dynamic>{
      'id': 'explicit-null-links',
      'title': 'ارتباط‌های خالی صریح',
      'centerId': null,
      'projectId': null,
      'categoryId': null,
    });

    await pumpEditor(tester, task: task, onResult: (value) => result = value);
    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    final json = result!.toJson();
    expect(json.containsKey('centerId'), isTrue);
    expect(json['centerId'], isNull);
    expect(json.containsKey('projectId'), isTrue);
    expect(json['projectId'], isNull);
    expect(json.containsKey('categoryId'), isTrue);
    expect(json['categoryId'], isNull);
  });

  testWidgets('editing preserves absent hierarchy fields as absent', (tester) async {
    Task? result;
    final task = Task.fromJson(<String, dynamic>{
      'id': 'absent-links',
      'title': 'بدون ارتباط',
    });

    await pumpEditor(tester, task: task, onResult: (value) => result = value);
    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    final json = result!.toJson();
    expect(json.containsKey('centerId'), isFalse);
    expect(json.containsKey('projectId'), isFalse);
    expect(json.containsKey('categoryId'), isFalse);
  });

  testWidgets('Back-style close prompts and can save Task edits without data loss',
      (tester) async {
    Task? result;
    await pumpEditor(tester, knownTags: const ['فوری'], onResult: (value) => result = value);

    await tester.enterText(
      find.byKey(const ValueKey('task-editor-title')),
      'کار ذخیره‌شده هنگام خروج',
    );
    await tester.tap(find.byTooltip('برچسب'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('فوری'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اعمال'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('بستن'));
    await tester.pumpAndSettle();

    expect(find.text('تغییرات ذخیره نشده'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('task-editor-exit-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.title, 'کار ذخیره‌شده هنگام خروج');
    expect(result!.tags, contains('فوری'));
  });

  testWidgets('explicit Task cancel remains zero-write', (tester) async {
    Task? result = Task(id: 'sentinel', title: 'sentinel');
    await pumpEditor(tester, onResult: (value) => result = value);

    await tester.enterText(
      find.byKey(const ValueKey('task-editor-title')),
      'نباید ذخیره شود',
    );
    await tester.tap(find.byTooltip('بستن'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('task-editor-exit-discard')));
    await tester.pumpAndSettle();

    expect(result, isNull);
    expect(find.text('تغییرات ذخیره نشده'), findsNothing);
  });

  testWidgets('new Task keeps checklist disabled until explicitly enabled', (tester) async {
    Task? result;
    await pumpEditor(tester, onResult: (value) => result = value);
    expect(find.byKey(const ValueKey('task-editor-checklist-toggle')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-editor-checklist-block')), findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('task-editor-checklist-toggle')));
    await tester.tap(find.byKey(const ValueKey('task-editor-checklist-toggle')));
    await tester.pump();
    expect(find.byKey(const ValueKey('task-editor-checklist-block')), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('task-editor-checklist-input')), 'کیف');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();
    expect(result, isNotNull);
    expect(result!.checklist, const ['[ ] کیف']);
    expect(result!.checklistEnabled, isTrue);
  });

  testWidgets('disabling a checklist preserves its rows and re-enabling restores them',
      (tester) async {
    Task? disabledResult;
    final task = Task(id: 'checklist-toggle', title: 'آماده‌سازی', checklist: const ['[ ] کیف', '[ ] کتاب']);
    await pumpEditor(tester, task: task, onResult: (value) => disabledResult = value);
    expect(find.byKey(const ValueKey('task-editor-checklist-block')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('task-editor-checklist-toggle')));
    await tester.tap(find.byKey(const ValueKey('task-editor-checklist-toggle')));
    await tester.pump();
    expect(find.byKey(const ValueKey('task-editor-checklist-block')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();
    expect(disabledResult, isNotNull);
    expect(disabledResult!.checklist, const ['[ ] کیف', '[ ] کتاب']);
    expect(disabledResult!.checklistEnabled, isFalse);

    Task? enabledResult;
    await pumpEditor(tester, task: disabledResult, onResult: (value) => enabledResult = value);
    expect(find.byKey(const ValueKey('task-editor-checklist-block')), findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('task-editor-checklist-toggle')));
    await tester.tap(find.byKey(const ValueKey('task-editor-checklist-toggle')));
    await tester.pump();
    expect(find.byKey(const ValueKey('task-editor-checklist-block')), findsOneWidget);
    expect(find.text('کیف'), findsOneWidget);
    expect(find.text('کتاب'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();
    expect(enabledResult, isNotNull);
    expect(enabledResult!.checklist, const ['[ ] کیف', '[ ] کتاب']);
    expect(enabledResult!.checklistEnabled, isTrue);
  });

  testWidgets('task editor checklist supports add, toggle, edit and persistence',
      (tester) async {
    Task? result;
    final task = Task(
      id: 'checklist-task',
      title: 'آماده‌سازی مدرسه',
      checklist: const ['[ ] کیف', '[x] خوراکی'],
    );

    await pumpEditor(tester, task: task, onResult: (value) => result = value);

    expect(find.byKey(const ValueKey('task-editor-checklist-block')), findsOneWidget);
    expect(find.text('کیف'), findsOneWidget);
    expect(find.text('خوراکی'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey('task-editor-checklist-check-0')),
    );
    await tester.tap(
      find.byKey(const ValueKey('task-editor-checklist-check-0')),
    );
    await tester.pump();

    await tester.enterText(
      find.byKey(const ValueKey('task-editor-checklist-input')),
      'لباس',
    );
    await tester.tap(
      find.byKey(const ValueKey('task-editor-checklist-add')),
    );
    await tester.pump();

    await tester.tap(
      find.byKey(const ValueKey('task-editor-checklist-edit-1')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('task-editor-checklist-edit-input')),
      'خوراکی اصلاح‌شده',
    );
    await tester.tap(find.byKey(const ValueKey('task-editor-checklist-edit-save')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.checklist, const [
      '[x] کیف',
      '[x] خوراکی اصلاح‌شده',
      '[ ] لباس',
    ]);
  });

  testWidgets('task editor checklist supports drag reorder', (tester) async {
    final task = Task(
      id: 'drag-checklist-task',
      title: 'ترتیب',
      checklist: const ['[ ] اول', '[ ] دوم', '[ ] سوم'],
    );
    await pumpEditor(tester, task: task);

    final handle = find.byKey(const ValueKey('task-editor-checklist-drag-1'));
    await tester.ensureVisible(handle);
    await tester.timedDrag(handle, const Offset(0, 120), const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    final item0 = find.byKey(const ValueKey('task-editor-checklist-item-0'));
    final item1 = find.byKey(const ValueKey('task-editor-checklist-item-1'));
    expect(item0, findsOneWidget);
    expect(item1, findsOneWidget);
  });

  testWidgets('editing a Task preserves its tracking recurrence level', (tester) async {
    Task? result;
    final task = Task(
      id: 'tracking-recurrence-preserve',
      title: 'تعهد مهم',
      recurrence: const RecurrenceRule(
        frequency: RecurrenceFrequency.daily,
        trackingLevel: RecurrenceTrackingLevel.tracking,
      ),
    );

    await pumpEditor(tester, task: task, onResult: (value) => result = value);
    final field = find.byKey(const ValueKey('task-editor-recurrence-tracking-level'));
    await tester.ensureVisible(field);
    expect(field, findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result?.recurrence?.trackingLevel, RecurrenceTrackingLevel.tracking);
  });

  testWidgets('Task editor lets the user choose tracking level after Repeat', (tester) async {
    Task? result;
    final task = Task(
      id: 'tracking-recurrence-select',
      title: 'تعهد قابل پیگیری',
      recurrence: const RecurrenceRule(frequency: RecurrenceFrequency.daily),
    );

    await pumpEditor(tester, task: task, onResult: (value) => result = value);
    final field = find.byKey(const ValueKey('task-editor-recurrence-tracking-level'));
    await tester.ensureVisible(field);
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.tap(find.text('مهم و قابل پیگیری').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result?.recurrence?.trackingLevel, RecurrenceTrackingLevel.tracking);
  });

  testWidgets('task editor recurrence uses RollBox and preserves interval', (tester) async {
    Task? result;
    final task = Task(
      id: 'recurrence-rollbox',
      title: 'کار تکرارشونده',
      recurrence: const RecurrenceRule(
        frequency: RecurrenceFrequency.daily,
        interval: 2,
      ),
    );

    await pumpEditor(tester, task: task, onResult: (value) => result = value);

    final rollBox = find.byKey(const ValueKey('task-editor-recurrence'));
    expect(rollBox, findsOneWidget);
    expect(find.text('روزانه'), findsWidgets);

    await tester.ensureVisible(rollBox);
    await tester.tap(rollBox);
    await tester.pumpAndSettle();

    expect(find.text('بدون تکرار'), findsOneWidget);
    expect(find.text('روزانه'), findsWidgets);
    expect(find.text('هفتگی'), findsOneWidget);

    await tester.tap(find.text('هفتگی').last);
    await tester.pumpAndSettle();
    expect(find.text('هفتگی'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.recurrence, isNotNull);
    expect(result!.recurrence!.frequency, RecurrenceFrequency.weekly);
    expect(result!.recurrence!.interval, 2);
  });


  testWidgets('task editor exposes repeat lifecycle settings and preserves definition', (tester) async {
    Task? result;
    final task = Task(
      id: 'repeat-lifecycle',
      title: 'کار تکرارشونده',
      recurrence: RecurrenceRule(
        frequency: RecurrenceFrequency.weekly,
        interval: 2,
        startDate: DateTime(2026, 10, 10),
        endDate: DateTime(2026, 12, 31),
        count: 7,
        active: true,
      ),
    );

    await pumpEditor(tester, task: task, onResult: (value) => result = value);

    expect(find.byKey(const ValueKey('task-editor-repeat-enabled')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-editor-repeat-start')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-editor-repeat-end')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-editor-recurrence-count')), findsOneWidget);

    final count = find.byKey(const ValueKey('task-editor-recurrence-count'));
    await tester.enterText(count, '7');

    final repeatEnabled = find.byKey(
      const ValueKey('task-editor-repeat-enabled'),
    );
    await tester.ensureVisible(repeatEnabled);
    await tester.pumpAndSettle();
    await tester.tap(repeatEnabled);
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.recurrence, isNotNull);
    expect(result!.recurrence!.frequency, RecurrenceFrequency.weekly);
    expect(result!.recurrence!.interval, 2);
    expect(result!.recurrence!.startDate, DateTime(2026, 10, 10));
    expect(result!.recurrence!.endDate, DateTime(2026, 12, 31));
    expect(result!.recurrence!.count, 7);
    expect(result!.recurrence!.active, isFalse);
  });

  testWidgets('clearing due date and time preserves independent reminders and follow-up history', (tester) async {
    Task? result;
    final due = DateTime(2026, 8, 27, 10, 30);
    final independentReminder = DateTime(2026, 8, 27, 9, 0);
    final task = Task(
      id: 'clear-date-preserves-data',
      title: 'کار دارای سوابق',
      dueDate: due,
      reminderDate: independentReminder,
      allDay: false,
      taskReminders: [
        TaskReminder(
          id: 'independent-reminder-1',
          title: 'یادآور مستقل',
          date: DateTime(2026, 8, 28, 8, 15),
          sequence: 1,
        ),
      ],
      followUps: [
        FollowUp(
          id: 'history-1',
          dateTime: DateTime(2026, 8, 26, 16, 20),
          note: 'سابقه باید باقی بماند',
        ),
      ],
    );

    await pumpEditor(tester, task: task, onResult: (value) => result = value);
    final clear = find.byKey(const ValueKey('task-editor-due-clear'));
    await tester.ensureVisible(clear);
    expect(clear, findsOneWidget);
    await tester.tap(clear);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.dueDate, isNull);
    expect(result!.reminderDate, independentReminder);
    expect(result!.taskReminders, hasLength(1));
    expect(result!.taskReminders.single.id, 'independent-reminder-1');
    expect(result!.followUps, hasLength(1));
    expect(result!.followUps.single.id, 'history-1');
  });

  testWidgets('independent reminder date can be changed to date-only',
      (tester) async {
    Task? result;
    final reminderDate = DateTime(2026, 9, 20, 10, 15);
    final task = Task(
      id: 'date-only-independent-reminder',
      title: 'کار با یادآور',
      taskReminders: [
        TaskReminder(
          id: 'independent-reminder',
          title: 'یادآور مستقل',
          date: reminderDate,
          sequence: 1,
        ),
      ],
    );
    await pumpEditor(tester, task: task, onResult: (value) => result = value);

    final dateButton = find.byKey(
      const ValueKey('task-editor-reminder-date-independent-reminder'),
    );
    await tester.ensureVisible(dateButton);
    await tester.tap(dateButton);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();
    final reminderTimeButton = find.byKey(
      const ValueKey('task-editor-reminder-time-independent-reminder'),
    );
    await tester.ensureVisible(reminderTimeButton);
    await tester.tap(reminderTimeButton);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('universal-time-without-time')));
    await tester.tap(find.byKey(const ValueKey('universal-time-without-time')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('universal-time-save')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.taskReminders, hasLength(1));
    expect(result!.taskReminders.single.isAllDay, isTrue);
    expect(result!.taskReminders.single.date, DateTime(2026, 9, 20));
  });

  testWidgets('timed task automatically gets one reminder at the same time',
      (tester) async {
    Task? result;
    await pumpEditor(tester, onResult: (value) => result = value);

    await tester.enterText(
      find.byKey(const ValueKey('task-editor-title')),
      'کار زمان‌دار',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('task-editor-due-time-rollbox')),
    );
    await tester.tap(
      find.byKey(const ValueKey('task-editor-due-time-rollbox')),
    );
    await tester.pumpAndSettle();
    await selectTodayInCalendar(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('universal-time-manual-toggle')));
    await tester.tap(find.byKey(const ValueKey('universal-time-manual-toggle')));
    await tester.pumpAndSettle();
    final manualTime = find.byKey(const ValueKey('universal-time-manual-input'));
    await tester.ensureVisible(manualTime);
    await tester.enterText(manualTime, '۱۰:۳۰');
    await tester.ensureVisible(find.byKey(const ValueKey('universal-time-save')));
    await tester.tap(find.byKey(const ValueKey('universal-time-save')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.dueDate, isNotNull);
    expect(result!.allDay, isFalse);
    expect(result!.reminderDate, result!.dueDate);
  });

  testWidgets('legacy singular reminder date selection always requires an explicit clock',
      (tester) async {
    Task? result;
    final task = Task(
      id: 'legacy-reminder-date',
      title: 'یادآوری مستقل',
      dueDate: DateTime(2026, 8, 27, 9),
    );

    await pumpEditor(tester, task: task, onResult: (value) => result = value);
    final dateField = find.byKey(
      const ValueKey('task-editor-reminder-date-rollbox'),
    );
    await tester.ensureVisible(dateField);
    await tester.tap(dateField);
    await tester.pumpAndSettle();
    await selectTodayInCalendar(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'تأیید'));
    await tester.pumpAndSettle();

    final reminderTimeField = find.byKey(
      const ValueKey('task-editor-reminder-time-rollbox'),
    );
    await tester.ensureVisible(reminderTimeField);
    await tester.tap(reminderTimeField);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('universal-time-without-time')),
      findsNothing,
      reason: 'legacy Task.reminderDate cannot represent a date-only reminder',
    );
    await tester.tap(find.byKey(const ValueKey('universal-time-manual-toggle')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('universal-time-manual-input')),
      '۱۴:۳۵',
    );
    await tester.tap(find.byKey(const ValueKey('universal-time-save')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.reminderDate, isNotNull);
    expect(result!.reminderDate!.hour, 14);
    expect(result!.reminderDate!.minute, 35);
  });

  testWidgets('manual reminder is not overwritten when due time changes',
      (tester) async {
    Task? result;
    final task = Task(
      id: 'manual-reminder',
      title: 'کار با یادآوری دستی',
      dueDate: DateTime(2026, 8, 27, 10),
      reminderDate: DateTime(2026, 8, 27, 9),
      allDay: false,
    );

    await pumpEditor(tester, task: task, onResult: (value) => result = value);

    await tester.ensureVisible(
      find.byKey(const ValueKey('task-editor-due-time-rollbox')),
    );
    await tester.tap(
      find.byKey(const ValueKey('task-editor-due-time-rollbox')),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('universal-time-manual-toggle')));
    await tester.tap(find.byKey(const ValueKey('universal-time-manual-toggle')));
    await tester.pumpAndSettle();
    final manualTime = find.byKey(const ValueKey('universal-time-manual-input'));
    await tester.ensureVisible(manualTime);
    await tester.enterText(manualTime, '۱۱:۰۰');
    await tester.ensureVisible(find.byKey(const ValueKey('universal-time-save')));
    await tester.tap(find.byKey(const ValueKey('universal-time-save')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.dueDate, DateTime(2026, 8, 27, 11));
    expect(result!.reminderDate, DateTime(2026, 8, 27, 9));
  });
  testWidgets('Task Reminder All-Day toggle preserves the original hour and minute',
      (tester) async {
    Task? result;
    final scheduled = DateTime(2026, 11, 18, 14, 35);
    final task = Task(
      id: 'all-day-time-preservation',
      title: 'یادآور زمان‌دار',
      taskReminders: [
        TaskReminder(
          id: 'reminder-clock-preserve',
          title: 'یادآور',
          date: scheduled,
          sequence: 1,
        ),
      ],
    );

    await pumpEditor(tester, task: task, onResult: (value) => result = value);
    final allDayToggle = find.byKey(
      const ValueKey('task-editor-reminder-all-day-reminder-clock-preserve'),
    );
    await tester.ensureVisible(allDayToggle);
    await tester.tap(allDayToggle);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(allDayToggle).value, isTrue);

    await tester.tap(allDayToggle);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(allDayToggle).value, isFalse);

    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.taskReminders.single.isAllDay, isFalse);
    expect(result!.taskReminders.single.date, scheduled);
    expect(result!.taskReminders.single.date.hour, 14);
    expect(result!.taskReminders.single.date.minute, 35);
  });

  testWidgets('All-Day Reminder to Timed preserves its stored date and clock',
      (tester) async {
    Task? result;
    final scheduled = DateTime(2026, 11, 18, 7, 12);
    final task = Task(
      id: 'all-day-existing-clock',
      title: 'یادآور تمام‌روز',
      taskReminders: [
        TaskReminder(
          id: 'reminder-existing-clock',
          title: 'یادآور',
          date: scheduled,
          isAllDay: true,
          sequence: 1,
        ),
      ],
    );

    await pumpEditor(tester, task: task, onResult: (value) => result = value);
    final allDayToggle = find.byKey(
      const ValueKey('task-editor-reminder-all-day-reminder-existing-clock'),
    );
    await tester.ensureVisible(allDayToggle);
    await tester.tap(allDayToggle);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.taskReminders.single.isAllDay, isFalse);
    expect(result!.taskReminders.single.date, scheduled);
    expect(result!.taskReminders.single.date.hour, 7);
    expect(result!.taskReminders.single.date.minute, 12);
  });

  testWidgets('Task due date Timed to All-Day and back preserves time across save and reopen',
      (tester) async {
    Task? allDayResult;
    Task? timedResult;
    final scheduled = DateTime(2026, 12, 31, 23, 59);
    final task = Task(
      id: 'due-all-day-boundary',
      title: 'موعد مرزی',
      dueDate: scheduled,
      allDay: false,
    );

    await pumpEditor(tester, task: task, onResult: (value) => allDayResult = value);
    final allDayToggle = find.byKey(
      const ValueKey('task-editor-due-all-day'),
    );
    await tester.ensureVisible(allDayToggle);
    await tester.tap(allDayToggle);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(allDayToggle).value, isTrue);
    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(allDayResult, isNotNull);
    expect(allDayResult!.allDay, isTrue);
    expect(allDayResult!.dueDate, scheduled);

    await pumpEditor(
      tester,
      task: allDayResult,
      onResult: (value) => timedResult = value,
    );
    final reopenedToggle = find.byKey(
      const ValueKey('task-editor-due-all-day'),
    );
    await tester.ensureVisible(reopenedToggle);
    await tester.tap(reopenedToggle);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(reopenedToggle).value, isFalse);
    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(timedResult, isNotNull);
    expect(timedResult!.allDay, isFalse);
    expect(timedResult!.dueDate, scheduled);
    expect(timedResult!.dueDate!.hour, 23);
    expect(timedResult!.dueDate!.minute, 59);
  });


  testWidgets('editing Task preserves recurring occurrence checklist and history',
      (tester) async {
    Task? result;
    final first = DateTime(2026, 10, 3, 6);
    final second = DateTime(2026, 10, 4, 6);
    final task = Task(
      id: 'editor-occurrence-preservation',
      title: 'آماده‌سازی مدرسه',
      checklist: const ['[ ] کیف', '[ ] خوراکی'],
      checklistOccurrences: {
        first.toIso8601String(): const ['[x] کیف', '[ ] خوراکی'],
      },
      occurrenceHistory: {
        first.toIso8601String(): {
          'scheduledDate': first.toIso8601String(),
          'status': 'completed',
          'completionDate': DateTime(2026, 10, 3, 6, 5).toIso8601String(),
        },
        second.toIso8601String(): {
          'scheduledDate': second.toIso8601String(),
          'status': 'pending',
        },
      },
    );

    await pumpEditor(tester, task: task, onResult: (value) => result = value);
    await tester.enterText(
      find.byKey(const ValueKey('task-editor-title')),
      'آماده‌سازی مدرسه - ویرایش',
    );
    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.id, task.id);
    expect(result!.title, 'آماده‌سازی مدرسه - ویرایش');
    expect(result!.checklistOccurrences, task.checklistOccurrences);
    expect(result!.occurrenceHistory, task.occurrenceHistory);
  });



  testWidgets('date-time shortcut menu preserves the current clock and shows weekday',
      (tester) async {
    Task? result;
    final fixedNow = DateTime(2026, 8, 27, 12, 30);
    await pumpEditor(tester, now: fixedNow, onResult: (value) => result = value);

    final menu = find.byKey(
      const ValueKey('task-editor-due-date-time-shortcut-menu'),
    );
    await tester.ensureVisible(menu);
    await tester.tap(menu);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('task-editor-due-shortcut-today-later')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-editor-due-shortcut-one-hour-after')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-editor-due-shortcut-one-day-after')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-editor-due-shortcut-tomorrow')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-editor-due-shortcut-next-week')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-editor-due-shortcut-custom')), findsOneWidget);
    expect(find.textContaining('امروز بعداً • '), findsOneWidget);
    expect(find.textContaining('فردا • '), findsOneWidget);
    expect(find.textContaining('هفته بعد • '), findsOneWidget);
    expect(find.text('تاریخ و ساعت را انتخاب کنید'), findsOneWidget);

    final expected = ArvinDateTimeEngine.tomorrow(fixedNow);
    await tester.tap(find.byKey(const ValueKey('task-editor-due-shortcut-tomorrow')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('task-editor-due-date-time-label')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.dueDate, expected);
    expect(result!.allDay, isFalse);
  });



  testWidgets('next-week shortcut selects the next Persian week start preserving the clock',
      (tester) async {
    Task? result;
    final fixedNow = DateTime(2026, 8, 27, 17, 26);
    await pumpEditor(tester, now: fixedNow, onResult: (value) => result = value);
    final menu = find.byKey(
      const ValueKey('task-editor-due-date-time-shortcut-menu'),
    );
    await tester.ensureVisible(menu);
    await tester.tap(menu);
    await tester.pumpAndSettle();

    final expected = ArvinDateTimeEngine.nextWeek(fixedNow);

    await tester.tap(
      find.byKey(const ValueKey('task-editor-due-shortcut-next-week')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('task-editor-header-save')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.dueDate, expected);
    expect(result!.allDay, isFalse);
  });


}
