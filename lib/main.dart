import 'dart:async';
// ignore_for_file: curly_braces_in_flow_control_structures, deprecated_member_use, unused_field

import 'package:flutter/material.dart';

import 'category_management_page.dart';

import 'services/reminder_notification_router.dart';

import 'arvin_colors.dart';
import 'services/arvin_async_trace.dart';

import 'android_follow_up_reminder_scheduler.dart';
import 'backup_manager.dart';
import 'backup_schedule_page.dart';
import 'backup_schedule.dart';
import 'calendar_page.dart';
import 'center_management_page.dart';
import 'person_directory_page.dart';
import 'calendar_integration_settings_page.dart';
import 'models/center.dart' as arvin_center;
import 'models/goal_project.dart';
import 'models/person_reference.dart';
import 'models/task.dart';
import 'home/grouping/home_group.dart';
import 'home/home_filter_ui.dart';
import 'home/home_filter_membership.dart';
import 'services/iran_clock.dart';
import 'notebook_page.dart';
import 'quick_capture_dialog.dart';
import 'report_center_page.dart';
import 'widgets/universal_arvin_time_picker.dart';
import 'services/app_settings_service.dart';
import 'services/daily_content_preferences_service.dart';
import 'services/calendar_outbound_sync_service.dart';
import 'services/calendar_inbound_sync_service.dart';
import 'services/follow_up_calendar_projection.dart';

import 'services/calendar_provider_sync_executor.dart';
import 'services/calendar_sync_plan_service.dart';
import 'services/external_calendar_link_store.dart';

import 'services/home_list_projection.dart';
import 'services/home_search_projection.dart';
import 'services/task_due_scope_service.dart';
import 'services/task_due_date_semantics.dart';
import 'services/task_list_scope_service.dart';
import 'services/task_list_sort_service.dart';
import 'services/task_move_to_today_service.dart';
import 'services/persian_date_formatter.dart';
import 'services/center_store.dart';
import 'services/project_store.dart';
import 'services/project_category_store.dart';
import 'services/arvin_route_observer.dart';
import 'services/task_edit_apply_service.dart';
import 'services/task_bulk_mutation_service.dart';
import 'services/task_bulk_selection_service.dart';
import 'services/task_store.dart';
import 'services/task_recurrence_repository.dart';
import 'services/startup_permission_service.dart';
import 'services/wave2_product_fast_track.dart';
import 'services/widget_task_bridge.dart';
import 'services/widget_task_selection_service.dart';
import 'settings_page.dart';
import 'task_detail_page.dart';
import 'task_editor_dialog.dart';
import 'task_next_action_page.dart';
import 'task_report_page.dart';
import 'widgets/persian_date_picker.dart';
import 'theme/app_fonts.dart';
import 'theme/arvin_design_tokens.dart';
import 'widgets/arvin_primary_navigation.dart';
import 'widgets/arvin_home_primary_add_button.dart';
import 'widgets/canonical_calendar_launcher.dart';
import 'widgets/home_my_tasks_sheet.dart';
import 'widgets/task_bulk_selection_bar.dart';

const String _noCenterFilter = '__no_center__';

class _SettingsTextScaler extends TextScaler {
  const _SettingsTextScaler({
    required this.systemScaler,
    required this.userScale,
  });

  final TextScaler systemScaler;
  final double userScale;

  @override
  double scale(double fontSize) => systemScaler.scale(fontSize * userScale);

  @override
  double get textScaleFactor => systemScaler.textScaleFactor * userScale;

  @override
  TextScaler clamp({
    double minScaleFactor = 0,
    double maxScaleFactor = double.infinity,
  }) {
    assert(userScale > 0);
    return _SettingsTextScaler(
      systemScaler: systemScaler.clamp(
        minScaleFactor: minScaleFactor / userScale,
        maxScaleFactor: maxScaleFactor / userScale,
      ),
      userScale: userScale,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _SettingsTextScaler &&
      other.systemScaler == systemScaler &&
      other.userScale == userScale;

  @override
  int get hashCode => Object.hash(systemScaler, userScale);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ReminderNotificationRouter.initialize();
  runApp(const ArvinApp());
}

class ArvinApp extends StatefulWidget {
  const ArvinApp({super.key, this.onHomeLoadComplete});

  /// Test synchronization seam for the canonical Home SQLite initialization.
  final VoidCallback? onHomeLoadComplete;

  @override
  State<ArvinApp> createState() => _ArvinAppState();
}

class _ArvinAppState extends State<ArvinApp> {
  final AppSettingsService settingsService = AppSettingsService();
  AppSettings settings = const AppSettings(
    themeMode: ThemeMode.system,
    usePersianDate: true,
    fontSize: 16.0,
  );

  @override
  void initState() {
    super.initState();
    _loadSettings();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      StartupPermissionService().requestOnStartup();
      ReminderNotificationRouter.openPending();
    });
  }

  Future<void> _loadSettings() async {
    final value = await settingsService.load();
    if (!mounted) return;
    setState(() => settings = value);
  }

  void _updateSettings(AppSettings value) {
    if (!mounted) return;
    setState(() => settings = value);
  }

  @override
  Widget build(BuildContext context) {
    final lightBaseTextTheme = ThemeData.light().textTheme.apply(
      fontFamily: AppFonts.vazirmatnFamily,
      bodyColor: ArvinColors.textPrimary,
      displayColor: ArvinColors.textPrimary,
    );
    final darkBaseTextTheme = ThemeData.dark().textTheme.apply(
      fontFamily: AppFonts.vazirmatnFamily,
    );
    final readableLightTextTheme = lightBaseTextTheme.copyWith(
      bodyLarge: lightBaseTextTheme.bodyLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.w400),
      bodyMedium: lightBaseTextTheme.bodyMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w400),
      bodySmall: lightBaseTextTheme.bodySmall?.copyWith(fontSize: 14, fontWeight: FontWeight.w300),
      titleLarge: lightBaseTextTheme.titleLarge?.copyWith(fontSize: 22, fontWeight: FontWeight.w700),
      titleMedium: lightBaseTextTheme.titleMedium?.copyWith(fontSize: 18, fontWeight: FontWeight.w700),
      titleSmall: lightBaseTextTheme.titleSmall?.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
      labelLarge: lightBaseTextTheme.labelLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w500),
    );
    final readableDarkTextTheme = darkBaseTextTheme.copyWith(
      bodyLarge: darkBaseTextTheme.bodyLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.w400),
      bodyMedium: darkBaseTextTheme.bodyMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w400),
      bodySmall: darkBaseTextTheme.bodySmall?.copyWith(fontSize: 14, fontWeight: FontWeight.w300),
      titleLarge: darkBaseTextTheme.titleLarge?.copyWith(fontSize: 22, fontWeight: FontWeight.w700),
      titleMedium: darkBaseTextTheme.titleMedium?.copyWith(fontSize: 18, fontWeight: FontWeight.w700),
      titleSmall: darkBaseTextTheme.titleSmall?.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
      labelLarge: darkBaseTextTheme.labelLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w500),
    );
    return MaterialApp(
      navigatorKey: ReminderNotificationRouter.navigatorKey,
      debugShowCheckedModeBanner: false,
      navigatorObservers: [arvinRouteObserver],
      title: 'مدیریت کارها و پیگیری آروین',
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        return Directionality(
          // Keep Navigator overlays (including showMenu routes) RTL as well as
          // page content; page-local Directionality alone does not reach them.
          textDirection: TextDirection.rtl,
          child: MediaQuery(
            data: mediaQuery.copyWith(
              textScaler: _SettingsTextScaler(
                systemScaler: mediaQuery.textScaler,
                userScale: settings.fontSize / 16.0,
              ),
            ),
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: ArvinColors.primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: ArvinColors.primary,
          onPrimary: ArvinColors.surface,
          secondary: ArvinColors.project,
          onSecondary: ArvinColors.surface,
          error: ArvinColors.error,
          onError: ArvinColors.surface,
          surface: ArvinColors.surface,
          onSurface: ArvinColors.textPrimary,
          outline: ArvinColors.border,
        ),
        scaffoldBackgroundColor: ArvinColors.background,
        cardTheme: const CardThemeData(
          color: ArvinColors.surface,
          elevation: ArvinElevation.card,
          shadowColor: ArvinColors.shadowSoft,
          margin: EdgeInsets.symmetric(vertical: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(ArvinRadius.card)),
            side: BorderSide(color: ArvinColors.border),
          ),
        ),
        fontFamily: AppFonts.vazirmatnFamily,
        textTheme: readableLightTextTheme,
        iconTheme: const IconThemeData(color: ArvinColors.neutral, size: 24),
        dividerTheme: const DividerThemeData(color: ArvinColors.border, thickness: 1),
        popupMenuTheme: PopupMenuThemeData(
          color: ArvinColors.surface,
          surfaceTintColor: Colors.transparent,
          shadowColor: ArvinColors.shadowSoft,
          elevation: ArvinElevation.menu,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ArvinRadius.menu),
            side: const BorderSide(color: ArvinColors.border),
          ),
          menuPadding: const EdgeInsets.symmetric(vertical: 6),
          textStyle: readableLightTextTheme.bodyMedium?.copyWith(
            color: ArvinColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: ArvinColors.homeHeader,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: ArvinColors.surface,
          labelStyle: TextStyle(color: ArvinColors.textSecondary, fontWeight: FontWeight.w600),
          hintStyle: TextStyle(color: ArvinColors.textSecondary),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: ArvinColors.border, width: 1.2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: ArvinColors.border, width: 1.2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: ArvinColors.primary, width: 1.8),
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: ArvinColors.primary,
          brightness: Brightness.dark,
        ).copyWith(
          primary: ArvinColors.darkPrimary,
          onPrimary: ArvinColors.darkOnPrimary,
          secondary: ArvinColors.darkSecondary,
          error: ArvinColors.darkError,
        ),
        cardTheme: const CardThemeData(
          color: ArvinColors.darkSurface,
          elevation: 1,
          shadowColor: ArvinColors.shadowDark,
          margin: EdgeInsets.symmetric(vertical: 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
            side: BorderSide(color: ArvinColors.darkBorder),
          ),
        ),
        fontFamily: AppFonts.vazirmatnFamily,
        textTheme: readableDarkTextTheme,
        dividerTheme: const DividerThemeData(color: ArvinColors.darkDivider, thickness: 1),
        popupMenuTheme: PopupMenuThemeData(
          color: ArvinColors.darkSurface,
          surfaceTintColor: Colors.transparent,
          shadowColor: ArvinColors.shadowDark,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: ArvinColors.darkBorder),
          ),
          menuPadding: const EdgeInsets.symmetric(vertical: 6),
          textStyle: readableDarkTextTheme.bodyMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
        appBarTheme: const AppBarTheme(),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: ArvinColors.darkSurface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: ArvinColors.darkOutline, width: 1.2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: ArvinColors.darkOutline, width: 1.2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: ArvinColors.darkPrimary, width: 1.8),
          ),
        ),
      ),
      themeMode: settings.themeMode,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: HomePage(
          settings: settings,
          onSettingsChanged: _updateSettings,
          onLoadComplete: widget.onHomeLoadComplete,
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.settings = const AppSettings(
      themeMode: ThemeMode.system,
      usePersianDate: true,
      ),
    this.onSettingsChanged,
    this.onLoadComplete,
    this.enableFirstRunGuide = false,
    this.backupManager,
    this.restoreStageHook,
  });

  final AppSettings settings;
  final ValueChanged<AppSettings>? onSettingsChanged;
  /// Signals completion of the page's single canonical Store load.
  final VoidCallback? onLoadComplete;
  final bool enableFirstRunGuide;

  /// Optional seam for exercising the existing Home restore flow in tests.
  /// Production callers continue to use the canonical default manager.
  final ArvinBackupManager? backupManager;
  final Future<void> Function(String stage)? restoreStageHook;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TaskEditApplyService taskEditApplyService = TaskEditApplyService();
  final TaskStore taskStore = TaskStore();
  final ProjectStore projectStore = ProjectStore();
  final CenterStore centerStore = CenterStore();
  final Wave2ProductFastTrack wave2ProductFastTrack = Wave2ProductFastTrack();
  late final ArvinBackupManager backupManager =
      widget.backupManager ?? ArvinBackupManager();
  final AppSettingsService appSettingsService = AppSettingsService();
  final FollowUpCalendarProjection calendarProjection =
      const FollowUpCalendarProjection();
  final CalendarOutboundSyncService calendarOutboundSyncService =
      CalendarOutboundSyncService();
  final HomeSearchProjection homeSearchProjection =
      const HomeSearchProjection();
  final TaskListScopeService taskListScopeService =
      const TaskListScopeService();
  final TaskDueScopeService taskDueScopeService = const TaskDueScopeService();
  final TaskListSortService taskListSortService = const TaskListSortService();
  final PersianDateFormatter persianDateFormatter = const PersianDateFormatter();
  final WidgetTaskBridge widgetTaskBridge = WidgetTaskBridge();
  final WidgetTaskSelectionService widgetTaskSelectionService =
      WidgetTaskSelectionService();
  final TaskBulkSelectionService taskBulkSelectionService =
      const TaskBulkSelectionService();
  final TaskBulkMutationService taskBulkMutationService =
      TaskBulkMutationService();

  List<Task> tasks = [];
  List<ProjectPlan> projects = [];
  List<arvin_center.Center> centers = [];
  final Set<String> selected = <String>{};
  bool loading = true;
  Object? loadFailure;
  bool selectionMode = false;
  String query = '';
  String filter = 'کل';
  TaskListScope _listScope = TaskListScope.all;
  TaskDueScope? _dueScope;
  final Set<String> _categoryFilters = <String>{};
  final Set<String> _projectFilters = <String>{};
  final Set<String> _centerFilters = <String>{};
  final Set<String> _tagFilters = <String>{};
  String _timeFilter = 'all';
  DateTime? _specificDateFilter;
  DateTime? _fromDateFilter;
  DateTime? _toDateFilter;
  TimeOfDay? _fromTimeFilter;
  TimeOfDay? _toTimeFilter;
  final Set<String> _collapsedGroups = <String>{};
  final Map<String, DateTime> _dismissedOverdueWarnings = <String, DateTime>{};
  final TaskListSort _listSort = TaskListSort.date;
  final bool _sortDescending = false;

  String get _emptyVisibleLabel => filter == 'سطل زباله'
      ? 'سطل زباله خالی است'
      : 'بایگانی خالی است';


  @override
  void initState() {
    super.initState();
    unawaited(arvinTraceOperation<void>('home.init', () async {
      widgetTaskBridge.listen(_openWidgetTask);
      _load();
      WidgetsBinding.instance.addPostFrameCallback((_) async { await _consumeInitialWidgetTask(); });
    }));
  }

  @override
  void dispose() {
    widgetTaskBridge.dispose();
    super.dispose();
  }

  Future<void> _consumeInitialWidgetTask() async {
    final taskId = await widgetTaskBridge.consumeInitialTaskId();
    if (taskId != null) await _openWidgetTask(taskId);
  }

  Future<void> _openWidgetTask(String taskId) async {
    final task = await widgetTaskSelectionService.loadTask(taskId);
    if (!mounted) return;
    if (task == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('کار انتخاب‌شده از ویجت پیدا نشد')),
        );
      return;
    }

    await _openTaskDetail(task);
  }

  Future<void> _load() => arvinTraceOperation<void>('home.load', () async {
        try {
          final value = await arvinTraceFutureFactory('home.task_store_load', () => taskStore.load());
          final loadedProjects = await arvinTraceFutureFactory('home.project_store_load', () => projectStore.load());
          final loadedCenters = await arvinTraceFutureFactory('home.center_store_load', () => centerStore.load(includeArchived: true));
          if (!mounted) return;
          await arvinTraceOperation<void>('home.state_update', () async {
            if (!mounted) return;
            setState(() { tasks = List<Task>.of(value); projects = List<ProjectPlan>.of(loadedProjects); centers = List<arvin_center.Center>.of(loadedCenters); loadFailure = null; loading = false; });
          });
          await _notifyHomeLoadComplete();
        } catch (error) {
          if (!mounted) return;
          await arvinTraceOperation<void>('home.state_update', () async {
            if (!mounted) return;
            setState(() { loadFailure = error; loading = false; });
          });
          await _notifyHomeLoadComplete();
        }
      });

  Future<void> _notifyHomeLoadComplete() => arvinTraceOperation<void>('home.on_load_complete', () async {
        if (mounted) widget.onLoadComplete?.call();
      });

  List<Task> get _searchSource => List<Task>.of(tasks);

  List<String> get _homeCategories {
    final values =
        tasks
            .map((task) => task.category?.trim())
            .whereType<String>()
            .where((value) => value.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    return values;
  }

  Future<String?> _createCategory(String value) async {
    final name = value.trim();
    if (name.isEmpty) return null;
    return TaskStore().createCategory(name);
  }

  Future<String?> _createTag(String value) async {
    final name = value.trim();
    if (name.isEmpty) return null;
    return TaskStore().createTag(name);
  }

  Set<String> _trashedTaskIds(Iterable<Task> snapshot) => snapshot
      .where((task) => task.trashed)
      .map((task) => task.id)
      .toSet();

  Future<void> _save() async {
    if (loadFailure != null) {
      throw StateError(
        'Canonical task storage is unreadable; refusing Home write.',
      );
    }
    final snapshot = List<Task>.of(tasks);
    await taskStore.save(snapshot);
    try {
      await AndroidFollowUpReminderScheduler().reschedule();
    } catch (_) {
      // Canonical Task storage already succeeded; the existing alarm foundation
      // can retry on the next lifecycle/scheduler trigger.
    }
    try {
      await calendarOutboundSyncService.sync(
        calendarProjection.project(snapshot),
        preserveUnprojectedTaskIds: _trashedTaskIds(snapshot),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('همگام‌سازی کار با تقویم مقصد انجام نشد.'),
            action: SnackBarAction(
              label: 'تلاش دوباره',
              onPressed: () => _retryCalendarSync(snapshot),
            ),
            duration: const Duration(seconds: 6),
          ),
        );
    }
  }

  Future<void> _retryCalendarSync(List<Task> snapshot) async {
    try {
      await calendarOutboundSyncService.sync(
        calendarProjection.project(snapshot),
        force: true,
        preserveUnprojectedTaskIds: _trashedTaskIds(snapshot),
      );
      final now = DateTime.now().toLocal();
      final today = DateTime(now.year, now.month, now.day);
      final inbound = await CalendarInboundSyncService().reconcile(
        start: today.subtract(const Duration(days: 31)),
        end: today.add(const Duration(days: 62)),
      );
      if (inbound.changed) {
        await _load();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('همگام‌سازی دوباره انجام شد؛ تغییرات آروین و تقویم گوشی بررسی و به‌روزرسانی شد.'),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('همگام‌سازی انجام نشد؛ تنظیمات و دسترسی تقویم را بررسی کنید.'),
          ),
        );
    }
  }

  DateTime? _homeLastFollowUpDate(Task task) => task.lastFollowUp?.dateTime;

  String? _projectTitleForTask(Task task) {
    for (final project in projects) {
      if (project.itemIds.contains(task.id)) return project.title.trim();
    }
    return null;
  }

  bool _overdue(Task task) {
    final date = task.dueDate;
    if (date == null || task.completed) return false;
    if (_dismissedOverdueWarnings[task.id] == date) return false;
    return TaskDueDateSemantics.isOverdue(task, IranClock.now());
  }

  bool get _homeFilterActive =>
      query.trim().isNotEmpty ||
      _timeFilter != 'all' ||
      _centerFilters.isNotEmpty ||
      _projectFilters.isNotEmpty ||
      _categoryFilters.isNotEmpty ||
      _tagFilters.isNotEmpty;

  String get _timeFilterLabel {
    if (_timeFilter == 'customRange') {
      final from = _fromDateFilter == null ? 'شروع' : _date(_fromDateFilter!);
      final to = _toDateFilter == null ? 'پایان' : _date(_toDateFilter!);
      return '$from تا $to';
    }
    switch (_timeFilter) {
      case 'today': return 'امروز';
      case 'tomorrow': return 'فردا';
      case 'next7': return '۷ روز آینده';
      case 'next30': return '۳۰ روز آینده';
      case 'custom': return _specificDateFilter == null ? 'تاریخ مشخص' : _date(_specificDateFilter!);
      case 'undated': return 'فاقد زمان';
      default: return 'همه';
    }
  }

  String? _projectTitle(String? id) {
    if (id == null) return null;
    for (final project in projects) {
      if (project.id == id) return project.title.trim();
    }
    return null;
  }

  String _centerTitle(String id) {
    if (id == _noCenterFilter) return 'بدون مرکز';
    for (final center in centers) {
      if (center.id == id) return center.name;
    }
    return 'مرکز حذف‌شده';
  }

  bool _matchesTimeFilter(Task task) {
    final due = task.dueDate;
    if (_timeFilter == 'all') return true;
    if (_timeFilter == 'undated') return due == null;
    if (due == null) return false;
    final now = IranClock.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(due.year, due.month, due.day);
    if (_timeFilter == 'today') return day == today;
    if (_timeFilter == 'tomorrow') return day == today.add(const Duration(days: 1));
    if (_timeFilter == 'next7') return !day.isBefore(today) && day.isBefore(today.add(const Duration(days: 7)));
    if (_timeFilter == 'next30') return !day.isBefore(today) && day.isBefore(today.add(const Duration(days: 30)));
    if (_timeFilter == 'custom') {
      final selected = _specificDateFilter;
      if (selected == null) return true;
      return day == DateTime(selected.year, selected.month, selected.day);
    }
    if (_timeFilter == 'customRange') {
      final from = _fromDateFilter == null ? null : DateTime(_fromDateFilter!.year, _fromDateFilter!.month, _fromDateFilter!.day);
      final to = _toDateFilter == null ? null : DateTime(_toDateFilter!.year, _toDateFilter!.month, _toDateFilter!.day);
      final dayMatches = (from == null || !day.isBefore(from)) && (to == null || !day.isAfter(to));
      if (!dayMatches) return false;
      if (_fromTimeFilter != null) {
        final minutes = due.hour * 60 + due.minute;
        final fromMinutes = _fromTimeFilter!.hour * 60 + _fromTimeFilter!.minute;
        if (minutes < fromMinutes && (from == null || day == from)) return false;
      }
      if (_toTimeFilter != null) {
        final minutes = due.hour * 60 + due.minute;
        final toMinutes = _toTimeFilter!.hour * 60 + _toTimeFilter!.minute;
        if (minutes > toMinutes && (to == null || day == to)) return false;
      }
      return true;
    }
    return true;
  }


  List<Task> get visible {
    final searchActive = query.trim().isNotEmpty;
    final matchingIds = searchActive ? homeSearchProjection.matchingIds(_searchSource, query) : null;
    Iterable<Task> scoped = tasks;
    if (filter == 'کل') {
      scoped = scoped.where((task) => !task.archived && !task.trashed);
    } else if (filter == 'فعال') {
      scoped = scoped.where((task) => !task.archived && !task.trashed && !task.completed);
    } else if (filter == 'انجام‌شده') {
      scoped = scoped.where((task) => !task.archived && !task.trashed && task.completed);
    } else if (filter == 'بایگانی') {
      scoped = scoped.where((task) => task.archived && !task.trashed);
    } else if (filter == 'سطل زباله') {
      scoped = scoped.where((task) => task.trashed);
    }

    if (matchingIds != null) scoped = scoped.where((task) => matchingIds.contains(task.id));

    if (filter != 'بایگانی' && filter != 'سطل زباله') {
      scoped = scoped.where(_matchesTimeFilter);
      if (_centerFilters.isNotEmpty) {
        scoped = scoped.where((task) => _centerFilters.contains(task.centerId ?? _noCenterFilter));
      }
      if (_categoryFilters.isNotEmpty) {
        scoped = scoped.where((task) => HomeFilterMembership.matchesCategoryDimension(
          taskCategory: task.category,
          selectedCategoryNames: _categoryFilters,
        ));
      }
      if (_projectFilters.isNotEmpty) {
        scoped = scoped.where((task) => HomeFilterMembership.matchesProjectDimension(
          taskId: task.id,
          taskProjectId: task.projectId,
          projects: projects,
          selectedProjectIds: _projectFilters,
        ));
      }
      if (_tagFilters.isNotEmpty) {
        scoped = scoped.where((task) {
          final tags = task.tags.map((value) => value.trim()).where((value) => value.isNotEmpty).toSet();
          // Tags are one filter dimension: any selected Tag may match.
          // Different dimensions remain AND-combined by the surrounding projection.
          return _tagFilters.any(tags.contains);
        });
      }
    }

    return taskListSortService.sort(scoped.toList(growable: false), by: _listSort, descending: _sortDescending);
  }

  List<HomeGroup<Task>> get _homeGroups {
    if (filter == 'بایگانی' || filter == 'سطل زباله') {
      return [HomeGroup<Task>(id: 'filtered', title: filter, items: visible)];
    }
    final now = IranClock.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    DateTime dayOf(DateTime value) => DateTime(value.year, value.month, value.day);
    final grouped = <String, List<Task>>{
      'overdue': <Task>[], 'today': <Task>[], 'tomorrow': <Task>[], 'future': <Task>[], 'no_date': <Task>[],
    };
    for (final task in visible) {
      final due = task.dueDate;
      if (due == null) {
        grouped['no_date']!.add(task);
      } else {
        final day = dayOf(due);
        if (day.isBefore(today)) grouped['overdue']!.add(task);
        else if (day == today) grouped['today']!.add(task);
        else if (day == tomorrow) grouped['tomorrow']!.add(task);
        else grouped['future']!.add(task);
      }
    }
    grouped['overdue']!.sort((a, b) {
      if (a.completed != b.completed) return a.completed ? 1 : -1;
      return a.dueDate!.compareTo(b.dueDate!);
    });
    return [
      HomeGroup<Task>(id: 'overdue', title: 'تاریخ‌گذشته', items: grouped['overdue']!),
      HomeGroup<Task>(id: 'today', title: 'امروز', items: grouped['today']!),
      HomeGroup<Task>(id: 'tomorrow', title: 'فردا', items: grouped['tomorrow']!),
      HomeGroup<Task>(id: 'future', title: 'آینده', items: grouped['future']!),
      HomeGroup<Task>(id: 'no_date', title: 'فاقد زمان', items: grouped['no_date']!),
    ];
  }


  Widget _homeFilterCards() {
    final centerLabel = _centerFilters.isEmpty ? 'همه' : '${_centerFilters.length} مورد';
    final projectLabel = _projectFilters.isEmpty ? 'همه' : '${_projectFilters.length} مورد';
    final categoryLabel = _categoryFilters.isEmpty ? 'همه' : '${_categoryFilters.length} مورد';
    final tagLabel = _tagFilters.isEmpty ? 'همه' : '${_tagFilters.length} مورد';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          textDirection: TextDirection.rtl,
          children: [
            HomeFilterCard(dimension: HomeFilterDimension.time, title: 'زمان', value: _timeFilterLabel, accent: ArvinColors.time, soft: ArvinColors.timeSoft, icon: Icons.schedule_rounded, onTap: _showTimeFilterSheet),
            const SizedBox(width: 8),
            HomeFilterCard(dimension: HomeFilterDimension.center, title: 'مرکز', value: centerLabel, accent: ArvinColors.primary, soft: ArvinColors.primarySoft, icon: Icons.business_outlined, onTap: _showCenterFilterSheet),
            const SizedBox(width: 8),
            HomeFilterCard(dimension: HomeFilterDimension.project, title: 'پروژه', value: projectLabel, accent: ArvinColors.project, soft: ArvinColors.projectSoft, icon: Icons.folder_rounded, onTap: _showProjectFilterSheet),
            const SizedBox(width: 8),
            HomeFilterCard(dimension: HomeFilterDimension.category, title: 'دسته', value: categoryLabel, accent: ArvinColors.category, soft: ArvinColors.categorySoft, icon: Icons.layers_rounded, onTap: _showCategoryFilterSheet),
            const SizedBox(width: 8),
            HomeFilterCard(dimension: HomeFilterDimension.tags, title: 'برچسب‌ها', value: tagLabel, accent: ArvinColors.tag, soft: ArvinColors.tagSoft, icon: Icons.sell_rounded, onTap: _showTagFilterSheet),
          ],
        ),
      ),
    );
  }

  Widget _homeActiveFilterChips() {
    if (!_homeFilterActive) return const SizedBox.shrink();
    final chips = <Widget>[];
    if (_timeFilter != 'all') {
      chips.add(HomeFilterChip(
        label: _timeFilterLabel,
        accent: ArvinColors.time,
        soft: ArvinColors.timeSoft,
        icon: Icons.schedule_rounded,
        onRemove: () => setState(() {
          _timeFilter = 'all';
          _specificDateFilter = null;
        }),
      ));
    }
    for (final centerId in _centerFilters) {
      chips.add(HomeFilterChip(label: _centerTitle(centerId), accent: ArvinColors.primary, soft: ArvinColors.primarySoft, icon: Icons.business_outlined, onRemove: () => setState(() => _centerFilters.remove(centerId))));
    }
    for (final projectId in _projectFilters) {
      chips.add(HomeFilterChip(
        label: projectId == HomeFilterMembership.noProjectId
            ? 'بدون پروژه'
            : (_projectTitle(projectId) ?? 'پروژه حذف‌شده'),
        accent: ArvinColors.project,
        soft: ArvinColors.projectSoft,
        icon: Icons.folder_rounded,
        onRemove: () => setState(() => _projectFilters.remove(projectId)),
      ));
    }
    for (final category in _categoryFilters) {
      chips.add(HomeFilterChip(
        label: category,
        accent: ArvinColors.category,
        soft: ArvinColors.categorySoft,
        icon: Icons.layers_rounded,
        onRemove: () => setState(() => _categoryFilters.remove(category)),
      ));
    }
    for (final tag in _tagFilters) chips.add(HomeFilterChip(label: tag, accent: ArvinColors.tag, soft: ArvinColors.tagSoft, icon: Icons.sell_rounded, onRemove: () => setState(() => _tagFilters.remove(tag))));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(spacing: 6, runSpacing: 6, children: chips),
          Align(alignment: AlignmentDirectional.centerStart, child: TextButton(onPressed: _clearHomeFilters, child: const Text('پاک کردن فیلترها'))),
        ],
      ),
    );
  }

  void _clearHomeFilters() {
    setState(() {
      _timeFilter = 'all';
      _specificDateFilter = null;
      _fromDateFilter = null;
      _toDateFilter = null;
      _fromTimeFilter = null;
      _toTimeFilter = null;
      _projectFilters.clear();
      _centerFilters.clear();
      _categoryFilters.clear();
      _tagFilters.clear();
    });
  }

  Future<void> _showTimeFilterSheet() async {
    const options = <Map<String, Object>>[
      {'id': 'all', 'title': 'همه', 'icon': Icons.all_inclusive_rounded},
      {'id': 'today', 'title': 'امروز', 'icon': Icons.today_rounded},
      {'id': 'tomorrow', 'title': 'فردا', 'icon': Icons.event_rounded},
      {'id': 'next7', 'title': '۷ روز آینده', 'icon': Icons.date_range_rounded},
      {'id': 'next30', 'title': '۳۰ روز آینده', 'icon': Icons.calendar_month_rounded},
      {'id': 'custom', 'title': 'تاریخ مشخص', 'icon': Icons.event_rounded},
      {'id': 'undated', 'title': 'فاقد زمان', 'icon': Icons.event_busy_rounded},
    ];
    var fromDate = _fromDateFilter;
    var toDate = _toDateFilter;
    var fromTime = _fromTimeFilter;
    var toTime = _toTimeFilter;
    var selectedQuick = _timeFilter == 'customRange' ? 'all' : _timeFilter;

    await HomeFilterSheet.show<void>(
      context,
      title: 'انتخاب زمان',
      accent: ArvinColors.time,
      child: StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          Future<void> pickFromDate() async {
            final picked = await showPersianDatePicker(
              context: sheetContext,
              initialDate: fromDate ?? DateTime.now(),
              firstDate: ArvinPersianDateLimits.firstDate,
              lastDate: ArvinPersianDateLimits.lastDate,
              helpText: 'از تاریخ',
            );
            if (picked != null) setSheetState(() => fromDate = picked);
          }
          Future<void> pickToDate() async {
            final picked = await showPersianDatePicker(
              context: sheetContext,
              initialDate: toDate ?? fromDate ?? DateTime.now(),
              firstDate: ArvinPersianDateLimits.firstDate,
              lastDate: ArvinPersianDateLimits.lastDate,
              helpText: 'تا تاریخ',
            );
            if (picked != null) setSheetState(() => toDate = picked);
          }
          Future<void> pickFromTime() async {
            final picked = await showUniversalArvinTimePicker(context: sheetContext, initialTime: fromTime ?? TimeOfDay.now(), helpText: 'از ساعت');
            if (picked != null) setSheetState(() => fromTime = picked);
          }
          Future<void> pickToTime() async {
            final picked = await showUniversalArvinTimePicker(context: sheetContext, initialTime: toTime ?? TimeOfDay.now(), helpText: 'تا ساعت');
            if (picked != null) setSheetState(() => toTime = picked);
          }
          String dateLabel(DateTime? value, String empty) => value == null ? empty : _date(value);
          String timeLabel(TimeOfDay? value, String empty) => value == null ? empty : value.format(sheetContext);
          return ListView(
            padding: const EdgeInsets.only(bottom: 8),
            children: [
              for (final option in options)
                RadioListTile<String>(
                  value: option['id'] as String,
                  groupValue: selectedQuick,
                  activeColor: ArvinColors.time,
                  title: Text(option['title'] as String),
                  secondary: Icon(option['icon'] as IconData, color: ArvinColors.time),
                  onChanged: (value) async {
                    final next = value ?? 'all';
                    if (next == 'custom') {
                      final picked = await showPersianDatePicker(
                        context: sheetContext,
                        initialDate: _specificDateFilter ?? DateTime.now(),
                        firstDate: ArvinPersianDateLimits.firstDate,
                        lastDate: ArvinPersianDateLimits.lastDate,
                        helpText: 'تاریخ مشخص',
                      );
                      if (picked == null) return;
                      setState(() {
                        _timeFilter = 'custom';
                        _specificDateFilter = picked;
                        _fromDateFilter = null;
                        _toDateFilter = null;
                        _fromTimeFilter = null;
                        _toTimeFilter = null;
                      });
                      if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                      return;
                    }
                    setState(() {
                      _timeFilter = next;
                      _specificDateFilter = null;
                      _fromDateFilter = null;
                      _toDateFilter = null;
                      _fromTimeFilter = null;
                      _toTimeFilter = null;
                    });
                    Navigator.of(sheetContext).pop();
                  },
                ),
              const Divider(height: 18),
              ListTile(
                leading: const Icon(Icons.calendar_month_rounded, color: ArvinColors.time),
                title: const Text('از تاریخ'),
                subtitle: Text(dateLabel(fromDate, 'انتخاب نشده')),
                onTap: () { selectedQuick = 'all'; pickFromDate(); },
              ),
              ListTile(
                leading: const Icon(Icons.event_rounded, color: ArvinColors.time),
                title: const Text('تا تاریخ'),
                subtitle: Text(dateLabel(toDate, 'انتخاب نشده')),
                onTap: () { selectedQuick = 'all'; pickToDate(); },
              ),
              ListTile(
                leading: const Icon(Icons.schedule_rounded, color: ArvinColors.time),
                title: const Text('از ساعت'),
                subtitle: Text(timeLabel(fromTime, 'انتخاب نشده')),
                onTap: () { selectedQuick = 'all'; pickFromTime(); },
              ),
              ListTile(
                leading: const Icon(Icons.access_time_rounded, color: ArvinColors.time),
                title: const Text('تا ساعت'),
                subtitle: Text(timeLabel(toTime, 'انتخاب نشده')),
                onTap: () { selectedQuick = 'all'; pickToTime(); },
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: ArvinColors.time),
                  onPressed: fromDate == null && toDate == null && fromTime == null && toTime == null
                      ? null
                      : () {
                          setState(() {
                            _timeFilter = 'customRange';
                            _specificDateFilter = null;
                            _fromDateFilter = fromDate;
                            _toDateFilter = toDate;
                            _fromTimeFilter = fromTime;
                            _toTimeFilter = toTime;
                          });
                          Navigator.of(sheetContext).pop();
                        },
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('اعمال بازه'),
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _timeFilter = 'all';
                    _specificDateFilter = null;
                    _fromDateFilter = null;
                    _toDateFilter = null;
                    _fromTimeFilter = null;
                    _toTimeFilter = null;
                  });
                  Navigator.of(sheetContext).pop();
                },
                child: const Text('پاک کردن'),
              ),

            ],
          );
        },
      ),
    );
  }

  Future<void> _showCenterFilterSheet() async {
    String search = '';
    final selected = <String>{..._centerFilters};
    await HomeFilterSheet.show<void>(
      context,
      title: 'انتخاب مرکز',
      accent: ArvinColors.primary,
      child: StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final filteredCenters = centers
              .where((center) => center.name.toLowerCase().contains(search.trim().toLowerCase()))
              .toList(growable: false);
          return SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * .58,
            child: Column(
              children: [
                TextField(
                  key: const ValueKey('home-center-filter-search'),
                  onChanged: (value) => setSheetState(() => search = value),
                  decoration: const InputDecoration(
                    hintText: 'جستجو در مراکز...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.all_inclusive_rounded, color: ArvinColors.primary),
                  title: const Text('همه مراکز'),
                  trailing: Icon(selected.isEmpty ? Icons.check_circle : Icons.circle_outlined, color: ArvinColors.primary),
                  onTap: () => setSheetState(selected.clear),
                ),
                CheckboxListTile(
                  value: selected.contains(_noCenterFilter),
                  activeColor: ArvinColors.primary,
                  title: const Text('بدون مرکز'),
                  onChanged: (checked) => setSheetState(() {
                    if (checked == true) selected.add(_noCenterFilter);
                    else selected.remove(_noCenterFilter);
                  }),
                ),
                Expanded(
                  child: filteredCenters.isEmpty
                      ? const Center(child: Text('مرکزی پیدا نشد'))
                      : ListView(
                          children: [
                            for (final center in filteredCenters)
                              CheckboxListTile(
                                key: ValueKey('home-center-filter-option-${center.id}'),
                                value: selected.contains(center.id),
                                activeColor: ArvinColors.primary,
                                title: Text(center.name),
                                secondary: const Icon(Icons.business_outlined, color: ArvinColors.primary),
                                onChanged: (checked) => setSheetState(() {
                                  if (checked == true) selected.add(center.id);
                                  else selected.remove(center.id);
                                }),
                              ),
                          ],
                        ),
                ),
                FilledButton.icon(
                  onPressed: () {
                    setState(() {
                      _centerFilters
                        ..clear()
                        ..addAll(selected);
                    });
                    Navigator.of(sheetContext).pop();
                  },
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('اعمال فیلتر'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showProjectFilterSheet() async {
    String search = '';
    final selected = <String>{..._projectFilters};
    await HomeFilterSheet.show<void>(
      context,
      title: 'انتخاب پروژه‌ها',
      accent: ArvinColors.project,
      child: StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final values = projects.where((p) => !p.isArchived).toList()
            ..sort((a, b) => a.title.compareTo(b.title));
          final filtered = values.where((p) =>
            p.title.toLowerCase().contains(search.toLowerCase())).toList();
          return SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * .58,
            child: Column(children: [
              TextField(
                onChanged: (value) => setSheetState(() => search = value),
                decoration: const InputDecoration(
                  hintText: 'جستجو در پروژه‌ها...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              Expanded(child: ListView(children: [
                ListTile(
                  leading: const Icon(Icons.folder_open_rounded, color: ArvinColors.project),
                  title: const Text('همه پروژه‌ها'),
                  trailing: Icon(selected.isEmpty ? Icons.check_circle : Icons.circle_outlined, color: ArvinColors.project),
                  onTap: () => setSheetState(selected.clear),
                ),
                CheckboxListTile(
                  value: selected.contains(HomeFilterMembership.noProjectId),
                  activeColor: ArvinColors.project,
                  title: const Text('بدون پروژه'),
                  secondary: const Icon(Icons.folder_off_outlined, color: ArvinColors.project),
                  onChanged: (checked) => setSheetState(() {
                    if (checked == true) {
                      selected.add(HomeFilterMembership.noProjectId);
                    } else {
                      selected.remove(HomeFilterMembership.noProjectId);
                    }
                  }),
                ),
                for (final project in filtered)
                  CheckboxListTile(
                    value: selected.contains(project.id),
                    activeColor: ArvinColors.project,
                    title: Text(project.title),
                    secondary: const Icon(Icons.folder_rounded, color: ArvinColors.project),
                    onChanged: (checked) => setSheetState(() {
                      if (checked == true) selected.add(project.id);
                      else selected.remove(project.id);
                    }),
                  ),
              ])),
              FilledButton.icon(
                onPressed: () {
                  setState(() {
                    _projectFilters
                      ..clear()
                      ..addAll(selected);
                  });
                  Navigator.of(sheetContext).pop();
                },
                icon: const Icon(Icons.check_rounded),
                label: const Text('اعمال فیلتر'),
              ),
            ]),
          );
        },
      ),
    );
  }

  Future<void> _showCategoryFilterSheet() async {
    final selected = <String>{..._categoryFilters};
    await HomeFilterSheet.show<void>(
      context,
      title: 'انتخاب دسته‌ها',
      accent: ArvinColors.category,
      child: StatefulBuilder(
        builder: (sheetContext, setSheetState) => SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * .58,
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.layers_rounded, color: ArvinColors.category),
              title: const Text('همه دسته‌ها'),
              trailing: Icon(selected.isEmpty ? Icons.check_circle : Icons.circle_outlined, color: ArvinColors.category),
              onTap: () => setSheetState(selected.clear),
            ),
            Expanded(child: ListView(children: [
              for (final category in _homeCategories)
                CheckboxListTile(
                  value: selected.contains(category),
                  activeColor: ArvinColors.category,
                  title: Text(category),
                  secondary: const Icon(Icons.layers_rounded, color: ArvinColors.category),
                  onChanged: (checked) => setSheetState(() {
                    if (checked == true) selected.add(category);
                    else selected.remove(category);
                  }),
                ),
            ])),
            FilledButton.icon(
              onPressed: () {
                setState(() {
                  _categoryFilters
                    ..clear()
                    ..addAll(selected);
                });
                Navigator.of(sheetContext).pop();
              },
              icon: const Icon(Icons.check_rounded),
              label: const Text('اعمال فیلتر'),
            ),
          ]),
        ),
      ),
    );
  }

  Future<void> _showTagFilterSheet() async {
    final tags = tasks.expand((task) => task.tags).map((tag) => tag.trim()).where((tag) => tag.isNotEmpty).toSet().toList()..sort();
    final selectedTags = <String>{..._tagFilters};
    String search = '';
    await HomeFilterSheet.show<void>(context, title: 'انتخاب برچسب‌ها', accent: ArvinColors.tag, child: StatefulBuilder(
      builder: (sheetContext, setSheetState) {
        final filtered = tags.where((tag) => tag.toLowerCase().contains(search.toLowerCase())).toList();
        return SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * .58,
          child: Column(children: [
            TextField(onChanged: (value) => setSheetState(() => search = value), decoration: const InputDecoration(hintText: 'جستجو در برچسب‌ها...', prefixIcon: Icon(Icons.search_rounded))),
            Expanded(child: ListView(children: [
              ListTile(
                leading: const Icon(Icons.sell_outlined, color: ArvinColors.tag),
                title: const Text('همه برچسب‌ها'),
                trailing: Icon(selectedTags.isEmpty ? Icons.check_circle : Icons.circle_outlined, color: ArvinColors.tag),
                onTap: () => setSheetState(selectedTags.clear),
              ),
              for (final tag in filtered)
                CheckboxListTile(
                  value: selectedTags.contains(tag),
                  activeColor: ArvinColors.tag,
                  title: Text(tag),
                  secondary: const Icon(Icons.sell_rounded, color: ArvinColors.tag),
                  onChanged: (checked) => setSheetState(() {
                    if (checked == true) selectedTags.add(tag);
                    else selectedTags.remove(tag);
                  }),
                ),
            ])),
            FilledButton.icon(
              onPressed: () {
                setState(() {
                  _tagFilters
                    ..clear()
                    ..addAll(selectedTags);
                });
                Navigator.of(sheetContext).pop();
              },
              icon: const Icon(Icons.check_rounded),
              label: const Text('اعمال فیلتر'),
            ),
          ]),
        );
      },
    ));
  }




  Color _groupAccent(String id) {
    switch (id) {
      case 'overdue': return ArvinColors.error;
      case 'today': return ArvinColors.project;
      case 'tomorrow': return ArvinColors.groupingTomorrow;
      case 'future': return ArvinColors.groupingFuture;
      case 'no_date': return ArvinColors.neutral;
      default: return ArvinColors.primary;
    }
  }

  Color _groupSoft(String id) {
    switch (id) {
      case 'overdue': return ArvinColors.errorSoft;
      case 'today': return ArvinColors.groupingTodaySoft;
      case 'tomorrow': return ArvinColors.groupingTomorrowSoft;
      case 'future': return ArvinColors.groupingFutureSoft;
      case 'no_date': return ArvinColors.groupingNoDateSoft;
      default: return ArvinColors.primarySoft;
    }
  }

  IconData _groupIcon(String id) {
    switch (id) {
      case 'overdue': return Icons.warning_amber_rounded;
      case 'today': return Icons.wb_sunny_rounded;
      case 'tomorrow': return Icons.event_available_rounded;
      case 'future': return Icons.auto_awesome_rounded;
      case 'no_date': return Icons.schedule_rounded;
      default: return Icons.schedule_rounded;
    }
  }

  Widget _groupedTaskList() {
    final compactHome = MediaQuery.sizeOf(context).height < 700;
    final groups = _homeGroups
        .where((group) => group.items.isNotEmpty || (!_homeFilterActive && !compactHome))
        .toList(growable: false);
    if (groups.isEmpty || groups.every((group) => group.items.isEmpty)) {
      return LayoutBuilder(
        builder: (context, constraints) {
          // The available Home viewport can be much shorter than the full
          // screen (for example with the persistent bottom navigation).
          // Size the empty state from its actual constraints to avoid a
          // RenderFlex overflow on compact layouts.
          final compactEmptyState =
              compactHome || constraints.maxHeight < 140;
          return Center(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compactEmptyState ? 12 : 24,
                vertical: compactEmptyState ? 6 : 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.search_off_rounded,
                    size: compactEmptyState ? 26 : 38,
                    color: ArvinColors.neutral,
                  ),
                  SizedBox(height: compactEmptyState ? 4 : 10),
                  Text(
                    (filter == 'سطل زباله' || filter == 'بایگانی')
                        ? _emptyVisibleLabel
                        : (_timeFilter == 'today' && filter == 'فعال'
                            ? 'کاری برای امروز وجود ندارد'
                            : (_homeFilterActive
                                ? 'کاری با این فیلترها پیدا نشد'
                                : 'کاری برای نمایش وجود ندارد')),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (_homeFilterActive)
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 28),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: _clearHomeFilters,
                      child: const Text('پاک کردن فیلترها'),
                    ),
                ],
              ),
            ),
          );
        },
      );
    }
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(16, 5, 16, MediaQuery.sizeOf(context).height < 700 ? 12 : 96),
      itemCount: groups.length,
      itemBuilder: (context, index) {
        final group = groups[index];
        final collapsed = _collapsedGroups.contains(group.id);
        final accent = _groupAccent(group.id);
        final soft = _groupSoft(group.id);
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Material(key: ValueKey('home-group-${group.id}'), color: soft, borderRadius: BorderRadius.circular(15), child: InkWell(
              borderRadius: BorderRadius.circular(15),
              onTap: () => setState(() { if (collapsed) _collapsedGroups.remove(group.id); else _collapsedGroups.add(group.id); }),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                child: Row(children: [
                  Icon(collapsed ? Icons.chevron_left_rounded : Icons.expand_more_rounded, size: 21, color: accent),
                  const SizedBox(width: 5),
                  Icon(_groupIcon(group.id), size: 18, color: accent),
                  const SizedBox(width: 7),
                  Expanded(child: Text(group.title, style: TextStyle(color: accent, fontSize: 14, fontWeight: FontWeight.w700))),
                  Container(
                    constraints: const BoxConstraints(minWidth: 28),
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(color: ArvinColors.surface.withAlpha(190), borderRadius: BorderRadius.circular(12)),
                    child: Text(persianDateFormatter.toPersianDigits('${group.items.length}'), textAlign: TextAlign.center, style: TextStyle(color: accent, fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ),
                ]),
              ),
            )),
            if (!collapsed) ...[
              const SizedBox(height: 6),
              Material(color: ArvinColors.surface, borderRadius: BorderRadius.circular(14), child: Column(children: [
                for (var i = 0; i < group.items.length; i++) ...[
                  _taskCard(group.items[i]),
                  if (i != group.items.length - 1) Divider(height: 1, indent: 58, endIndent: 10, color: ArvinColors.border),
                ],
              ])),
            ],
          ]),
        );
      },
    );
  }




  String _date(DateTime date) => persianDateFormatter.format(
    date,
    usePersianDate: true,
  );

  String _time(DateTime date) =>
      persianDateFormatter.formatTime(date.hour, date.minute);

  Future<Task?> _addFromCalendarEvent(CalendarReminder reminder) async {
    if (!reminder.id.startsWith('external-calendar:')) return null;
    final sourceParts = reminder.id
        .substring('external-calendar:'.length)
        .split(':');
    if (sourceParts.length < 2 || sourceParts.first.trim().isEmpty) return null;
    final calendarId = sourceParts.first.trim();
    final instanceId = sourceParts.skip(1).join(':').trim();
    if (instanceId.isEmpty) return null;

    final importLinks = ExternalCalendarLinkStore();
    if (await importLinks.hasImportedEvent(reminder.id)) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('این رویداد قبلاً در آروین ثبت شده است.')));
      }
      return null;
    }

    final editorContext = await wave2ProductFastTrack.prepareEditor(
      tasks: tasks,
    );
    if (!mounted) return null;
    final availableCenters = await centerStore.load(includeArchived: true);
    if (!mounted) return null;
    String? selectedProjectId = editorContext.selectedProjectId;
    final rawTitle = reminder.title.split(' • ').first.trim();
    final task = await showDialog<Task>(
      context: context,
      builder: (_) => ArvinTaskEditorDialog(
        initialTitle: rawTitle,
        initialDescription: reminder.description,
        initialDueDate: reminder.date,
        projects: editorContext.projects,
        centers: availableCenters,
        selectedProjectId: editorContext.selectedProjectId,
        onProjectChanged: (value) => selectedProjectId = value,
        onCreateProject: (title) => wave2ProductFastTrack.createProject(title),
        knownCategories: editorContext.knownCategories,
        knownTags: editorContext.knownTags,
        onCreateCategory: _createCategory,
        onCreateTag: _createTag,
      ),
    );
    if (task == null) return null;

    final registered = await importLinks.registerImportedEvent(
      reminderId: reminder.id,
      calendarId: calendarId,
      instanceId: instanceId,
      taskId: task.id,
    );
    if (!registered) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('این رویداد قبلاً در آروین ثبت شده است.')));
      }
      return null;
    }

    setState(() => tasks.add(task));
    try {
      await _save();
    } catch (_) {
      await importLinks.removeByReminderIds([reminder.id]);
      if (mounted) {
        setState(() => tasks.removeWhere((item) => item.id == task.id));
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('ثبت کار انجام نشد؛ دوباره تلاش کنید.')));
      }
      return null;
    }
    await wave2ProductFastTrack.persistProjectSelection(
      taskId: task.id,
      projectId: selectedProjectId,
    );
    await _load();
    return task;
  }

  Future<Task?> _addForDate(DateTime date) async {
    final editorContext = await wave2ProductFastTrack.prepareEditor(
      tasks: tasks,
    );
    if (!mounted) return null;
    final availableCenters = await centerStore.load(includeArchived: true);
    if (!mounted) return null;
    String? selectedProjectId = editorContext.selectedProjectId;
    final task = await showDialog<Task>(
      context: context,
      builder: (_) => ArvinTaskEditorDialog(
        initialDueDate: DateTime(date.year, date.month, date.day),
        projects: editorContext.projects,
        centers: availableCenters,
        selectedProjectId: editorContext.selectedProjectId,
        onProjectChanged: (value) => selectedProjectId = value,
        onCreateProject: (title) => wave2ProductFastTrack.createProject(title),
        knownCategories: editorContext.knownCategories,
        knownTags: editorContext.knownTags,
        onCreateCategory: _createCategory,
        onCreateTag: _createTag,
      ),
    );
    if (task == null) return null;
    setState(() => tasks.add(task));
    await _save();
    await wave2ProductFastTrack.persistProjectSelection(
      taskId: task.id,
      projectId: selectedProjectId,
    );
    await _load();
    return task;
  }

  Future<void> _syncCalendarAfterQuickCapture(List<Task> snapshot) async {
    try {
      await calendarOutboundSyncService.sync(
        calendarProjection.project(snapshot),
        preserveUnprojectedTaskIds: _trashedTaskIds(snapshot),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('همگام‌سازی کار با تقویم مقصد انجام نشد.'),
            action: SnackBarAction(
              label: 'تلاش دوباره',
              onPressed: () => _retryCalendarSync(snapshot),
            ),
            duration: const Duration(seconds: 6),
          ),
        );
    }
  }

  Future<void> _quickCapture() async {
    if (loadFailure != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'داده‌های کارها قابل خواندن نیست؛ ابتدا «تلاش دوباره» را بزنید.',
            ),
          ),
        );
      return;
    }

    final editorContext = await wave2ProductFastTrack.prepareEditor(tasks: tasks);
    if (!mounted) return;
    final availableCenters = await centerStore.load(includeArchived: true);
    if (!mounted) return;
    String? selectedProjectId = editorContext.selectedProjectId;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      useSafeArea: true,
      builder: (_) => QuickCaptureDialog(
        projects: editorContext.projects,
        centers: availableCenters,
        knownCategories: editorContext.knownCategories,
        knownTags: editorContext.knownTags,
        onCreateCategory: _createCategory,
        onCreateTag: _createTag,
        initialProjectId: selectedProjectId,
        onProjectChanged: (value) => selectedProjectId = value,
        onFullForm: (draft) async {
          final editedContext = await wave2ProductFastTrack.prepareEditor(
            tasks: tasks,
            task: draft,
          );
          if (!mounted) return false;
          final edited = await showDialog<Task>(
            context: context,
            builder: (_) => ArvinTaskEditorDialog(
              task: draft,
              projects: editedContext.projects,
              centers: availableCenters,
              selectedProjectId: selectedProjectId ?? editedContext.selectedProjectId,
              onProjectChanged: (value) => selectedProjectId = value,
        onCreateProject: (title) => wave2ProductFastTrack.createProject(title),
              knownCategories: editedContext.knownCategories,
              knownTags: editedContext.knownTags,
            ),
          );
          if (edited == null) return false;
          await taskStore.mutate<void>((stored) {
            if (stored.any((task) => task.id == edited.id)) {
              throw StateError('Duplicate Task id: ${edited.id}');
            }
            stored.add(edited);
          });
          await wave2ProductFastTrack.persistProjectSelection(
            taskId: edited.id,
            projectId: selectedProjectId,
          );
          final refreshed = await taskStore.load();
          if (!mounted) return false;
          setState(() {
            tasks = List<Task>.of(refreshed);
            loadFailure = null;
            loading = false;
          });
          await _syncCalendarAfterQuickCapture(refreshed);
          return true;
        },
        onCaptured: (captured) async {
          await taskStore.mutate<void>((stored) {
            if (stored.any((task) => task.id == captured.id)) {
              throw StateError('Duplicate Task id: ${captured.id}');
            }
            stored.add(captured);
          });
          await wave2ProductFastTrack.persistProjectSelection(
            taskId: captured.id,
            projectId: selectedProjectId,
          );

          final refreshed = await taskStore.load();
          if (!mounted) return;
          setState(() {
            tasks = List<Task>.of(refreshed);
            loadFailure = null;
            loading = false;
          });
          await _syncCalendarAfterQuickCapture(refreshed);
          if (!mounted) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text('«${captured.title}» ثبت شد')),
            );
        },
      ),
    );
  }

  Future<void> _edit(Task old) async {
    final editorContext = await wave2ProductFastTrack.prepareEditor(
      tasks: tasks,
      task: old,
    );
    if (!mounted) return;
    final availableCenters = await centerStore.load(includeArchived: true);
    if (!mounted) return;
    String? selectedProjectId = editorContext.selectedProjectId;
    final edited = await showDialog<Task>(
      context: context,
      builder: (_) => ArvinTaskEditorDialog(
        task: old,
        projects: editorContext.projects,
        centers: availableCenters,
        selectedProjectId: editorContext.selectedProjectId,
        onProjectChanged: (value) => selectedProjectId = value,
        onCreateProject: (title) => wave2ProductFastTrack.createProject(title),
        knownCategories: editorContext.knownCategories,
        knownTags: editorContext.knownTags,
        onCreateCategory: _createCategory,
        onCreateTag: _createTag,
      ),
    );
    if (edited == null) return;
    setState(() => taskEditApplyService.apply(old, edited));
    await _save();
    await wave2ProductFastTrack.persistProjectSelection(
      taskId: edited.id,
      projectId: selectedProjectId,
    );
  }

  Future<void> _trashTaskFromCalendar(Task task) async {
    if (loadFailure != null) {
      throw StateError(
        'Canonical task storage is unreadable; refusing Calendar write.',
      );
    }
    final index = tasks.indexWhere((item) => item.id == task.id);
    if (index < 0 || tasks[index].trashed) return;
    setState(() {
      final canonical = tasks[index];
      canonical.trashed = true;
      canonical.archived = false;
      canonical.updatedAt = DateTime.now();
    });
    await _save();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('کار به سطل زباله منتقل شد.')),
      );
  }

  Future<Task?> _editFromDetail(Task task) async {
    await _edit(task);
    if (!mounted) return task;
    // Ordinary auto-sync may be disabled even though this Task was explicitly
    // linked to the phone calendar earlier. Reconcile only existing links so
    // editing one Task cannot create events for unrelated Tasks.
    await _syncLinkedCalendarAfterTaskEdit(List<Task>.of(tasks));
    return task;
  }

  Future<Task?> _quickUpdateFromDetail(Task edited) async {
    final index = tasks.indexWhere((item) => item.id == edited.id);
    if (index < 0) throw StateError('Task not found: ${edited.id}');
    final target = tasks[index];
    final before = Task.fromJson(Map<String, dynamic>.from(target.toJson()));
    setState(() => taskEditApplyService.apply(target, edited));
    try {
      await _save();
    } catch (_) {
      taskEditApplyService.apply(target, before);
      target.updatedAt = before.updatedAt;
      rethrow;
    }
    if (!mounted) return target;
    try {
      await _syncLinkedCalendarAfterTaskEdit(List<Task>.of(tasks));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('به‌روزرسانی رویداد پیوندخورده تقویم انجام نشد.')));
      }
    }
    return target;
  }

  Future<Task?> _checklistChangedFromDetail(
    Task task,
    List<String> checklist,
  ) async {
    final target = tasks.firstWhere((item) => item.id == task.id);
    target.checklist = List<String>.of(checklist);
    target.updatedAt = DateTime.now();
    await taskStore.save(List<Task>.of(tasks));
    // Checklist-only edits do not change any reminder schedule.
    final refreshed = await taskStore.load();
    if (!mounted) return target;
    setState(() => tasks = List<Task>.of(refreshed));
    return refreshed.firstWhere((item) => item.id == task.id);
  }

  Future<Task?> _occurrenceChecklistChangedFromDetail(
    Task task,
    DateTime occurrence,
    List<String> checklist,
  ) async {
    final repository = TaskRecurrenceRepository(store: taskStore);
    await repository.setChecklistForOccurrence(task.id, occurrence, checklist);
    final refreshed = await taskStore.load();
    final updated = refreshed.firstWhere((item) => item.id == task.id);
    if (!mounted) return updated;
    setState(() => tasks = List<Task>.of(refreshed));
    return updated;
  }

  Future<Task?> _completeFromDetail(Task task) async {
    // The detail action is a true toggle: a second tap returns the task to
    // the active/undone state. Done remains independent from archive/trash.
    task.setCompleted(!task.completed);
    task.updatedAt = DateTime.now();
    await taskStore.save(List<Task>.of(tasks));
    try {
      await AndroidFollowUpReminderScheduler().reschedule();
    } catch (_) {
      // Canonical Task storage already succeeded; the existing alarm foundation
      // can retry on the next lifecycle/scheduler trigger.
    }
    final refreshed = await taskStore.load();
    if (!mounted) return task;
    setState(() => tasks = List<Task>.of(refreshed));
    await _syncCalendarAfterDetailTaskUpdate(refreshed);
    if (!mounted) return task;
    return refreshed.firstWhere((item) => item.id == task.id);
  }

  Future<void> _syncCalendarAfterDetailTaskUpdate(
    List<Task> snapshot,
  ) async {
    try {
      await calendarOutboundSyncService.sync(
        calendarProjection.project(snapshot),
        preserveUnprojectedTaskIds: _trashedTaskIds(snapshot),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('همگام‌سازی کار با تقویم مقصد انجام نشد.'),
            action: SnackBarAction(
              label: 'تلاش دوباره',
              onPressed: () => _retryCalendarSync(snapshot),
            ),
            duration: const Duration(seconds: 6),
          ),
        );
    }
  }

  Future<void> _syncLinkedCalendarAfterTaskEdit(List<Task> snapshot) async {
    try {
      final result = await calendarOutboundSyncService.sync(
        calendarProjection.project(snapshot),
        force: true,
        linkedOnly: true,
      );
      if (!mounted || result == null || result.updated == 0) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('تغییرات کار در تقویم گوشی هم به‌روز شد.')),
        );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('کار در آروین ذخیره شد، اما رویداد پیوندخوردهٔ گوشی به‌روز نشد.'),
            action: SnackBarAction(
              label: 'تلاش دوباره',
              onPressed: () => _syncLinkedCalendarAfterTaskEdit(snapshot),
            ),
            duration: const Duration(seconds: 6),
          ),
        );
    }
  }

  Future<Task> _addFollowUpFromDetail(Task task, FollowUp followUp) async {
    await taskStore.addFollowUp(task.id, followUp);
    try {
      await AndroidFollowUpReminderScheduler().reschedule();
    } catch (_) {
      // Canonical write already succeeded; scheduler retries from TaskStore.
    }
    final updatedTasks = await taskStore.load();
    final updated = updatedTasks.firstWhere((item) => item.id == task.id);
    if (mounted) {
      setState(() => tasks = List<Task>.of(updatedTasks));
    }
    return updated;
  }

  Future<void> _openTaskDetail(Task task) async {
    if (!mounted) return;
    // Re-read the canonical Task before opening Details. Home cards are a
    // projection surface; the detail page must receive the latest complete
    // record, including reminder/checklist/tag relations that are not shown
    // on the card.
    final latestTasks = await taskStore.load();
    var detailTask = task;
    for (final candidate in latestTasks) {
      if (candidate.id == task.id) {
        detailTask = candidate;
        break;
      }
    }
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TaskDetailPage(
          task: detailTask,
          projectTitle: _projectTitleForTask(task),
          centerTitleForId: (centerId) {
            if (centerId == null) return null;
            for (final center in centers) {
              if (center.id == centerId) return center.name;
            }
            return 'مرکز حذف‌شده';
          },
          onEdit: _editFromDetail,
          onQuickUpdate: _quickUpdateFromDetail,
          onAddFollowUp: _addFollowUpFromDetail,
          onComplete: _completeFromDetail,
          onChecklistChanged: _checklistChangedFromDetail,
          onOccurrenceChecklistChanged: _occurrenceChecklistChangedFromDetail,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _archiveSelected() async {
    setState(() {
      for (final task in tasks) {
        if (selected.contains(task.id)) {
          task.archived = true;
          task.trashed = false;
        }
      }
      selected.clear();
      selectionMode = false;
    });
    await _save();
  }

  Future<void> _trashSelected() async {
    setState(() {
      for (final task in tasks) {
        if (selected.contains(task.id)) {
          task.trashed = true;
          task.archived = false;
        }
      }
      selected.clear();
      selectionMode = false;
    });
    await _save();
  }

  Future<void> _completeSelected() async {
    if (selected.isEmpty) return;
    final changed = taskBulkMutationService.complete(tasks, selected);
    if (changed == 0) return;
    setState(() {
      selected.clear();
      selectionMode = false;
    });
    await _save();
    try {
      await AndroidFollowUpReminderScheduler().reschedule();
    } catch (_) {
      // Completion is already persisted; a later scheduler pass can retry.
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$changed کار انجام شد')));
  }

  void _toggleAllVisibleSelection() {
    setState(() {
      final next = taskBulkSelectionService.selectAll(selected, visible);
      selected
        ..clear()
        ..addAll(next);
      selectionMode = selected.isNotEmpty;
    });
  }

  void _clearBulkSelection() {
    setState(() {
      selected.clear();
      selectionMode = false;
    });
  }

  Future<void> _openSelectedReport() async {
    final selectedIds = Set<String>.of(selected);
    if (selectedIds.isEmpty) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TaskReportPage(
          tasks: List<Task>.of(tasks),
          initialSelectedIds: selectedIds,
        ),
      ),
    );
  }

  Future<void> _moveSelectedToCategory() async {
    if (selected.isEmpty) return;
    var value = '';
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تغییر دسته موارد انتخاب‌شده'),
        content: TextFormField(
          key: const ValueKey('task-bulk-category-input'),
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'نام دسته',
            hintText: 'برای بدون دسته خالی بگذارید',
            border: OutlineInputBorder(),
          ),
          onChanged: (next) => value = next,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('لغو'),
          ),
          FilledButton(
            key: const ValueKey('task-bulk-category-apply'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('اعمال'),
          ),
        ],
      ),
    );
    if (approved != true || !mounted) return;

    final changed = taskBulkMutationService.moveToCategory(
      tasks,
      selected,
      value,
    );
    if (changed == 0) return;

    setState(() {
      selected.clear();
      selectionMode = false;
    });
    await _save();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('دسته برای $changed مورد به‌روز شد')),
      );
  }

  Future<void> _addTagsToSelected() async {
    if (selected.isEmpty) return;
    var value = '';
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('افزودن برچسب به موارد انتخاب‌شده'),
        content: TextFormField(
          key: const ValueKey('task-bulk-tags-input'),
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'برچسب‌ها',
            hintText: 'با ویرگول جدا کنید',
            border: OutlineInputBorder(),
          ),
          onChanged: (next) => value = next,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('لغو'),
          ),
          FilledButton(
            key: const ValueKey('task-bulk-tags-apply'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('اعمال'),
          ),
        ],
      ),
    );
    if (approved != true || !mounted) return;

    final tags = value
        .split(RegExp(r'[,،]'))
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty);
    final changed = taskBulkMutationService.addTags(tasks, selected, tags);
    if (changed == 0) return;

    setState(() {
      selected.clear();
      selectionMode = false;
    });
    await _save();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('برچسب‌ها برای $changed مورد به‌روز شد')),
      );
  }

  Future<void> _restore(Task task) async {
    setState(() {
      task.trashed = false;
      task.archived = false;
      filter = 'کل';
      _listScope = TaskListScope.all;
      _dueScope = null;
      _categoryFilters.clear();
      selected.clear();
      selectionMode = false;
    });
    await _save();
  }

  void _selectHomeStat(String nextFilter) {
    setState(() {
      _listScope = TaskListScope.all;
      _categoryFilters.clear();
      _projectFilters.clear();
      _tagFilters.clear();
      _specificDateFilter = null;
      if (nextFilter == 'امروز') {
        filter = 'فعال';
        _timeFilter = 'today';
        _dueScope = TaskDueScope.today;
      } else if (nextFilter == 'عقب‌افتاده') {
        filter = 'فعال';
        _timeFilter = 'all';
        _dueScope = TaskDueScope.overdue;
      } else {
        filter = nextFilter;
        _timeFilter = 'all';
        _dueScope = null;
      }
      selected.clear();
      selectionMode = false;
    });
  }

  void _selectListScope(TaskListScope scope) {
    setState(() {
      filter = 'کل';
      _listScope = scope;
      _dueScope = null;
      _categoryFilters.clear();
      selected.clear();
      selectionMode = false;
    });
  }

  void _selectDueScope(TaskDueScope scope) {
    setState(() {
      filter = 'کل';
      _listScope = TaskListScope.all;
      _dueScope = scope;
      _categoryFilters.clear();
      selected.clear();
      selectionMode = false;
    });
  }

  void _selectCategory(String category) {
    setState(() {
      filter = 'کل';
      _listScope = TaskListScope.all;
      _dueScope = null;
      _categoryFilters
        ..clear()
        ..add(category);
      selected.clear();
      selectionMode = false;
    });
  }

  Future<bool> _confirmDeleteForever(Task task) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف دائمی'),
        content: Text(
          '«${task.title}» برای همیشه حذف شود؟ این کار قابل بازگشت نیست.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('لغو'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('حذف برای همیشه'),
          ),
        ],
      ),
    );
    return approved == true;
  }

  Future<void> _deleteForever(Task task) async {
    setState(() => tasks.removeWhere((item) => item.id == task.id));
    await _save();
  }

  Future<void> _toggle(Task task) async {
    setState(() => task.setCompleted(!task.completed));
    await _save();
  }

  Future<void> _chooseBackupDirectory() async {
    try {
      final uri = await backupManager.chooseAndRememberDirectory();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            uri == null
                ? 'انتخاب پوشه لغو شد'
                : 'پوشه پشتیبان با موفقیت انتخاب شد',
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('انتخاب پوشه ناموفق بود: $error')),
        );
      }
    }
  }

  Future<Map<String, dynamic>> _portableBackupSettings() async {
    final settings = await appSettingsService.load();
    final schedule = await BackupSchedule.load();
    final dailyContentService = DailyContentPreferencesService();
    final dailyContent = await dailyContentService.load();
    return <String, dynamic>{
      ...appSettingsService.toPortableJson(settings),
      'backupSchedule': schedule.toPortableJson(),
      'dailyContentPreferences': dailyContentService.toPortableJson(dailyContent),
    };
  }

  Future<void> _backupToFolder() async {
    try {
      var directory = await backupManager.getDirectory();
      if (directory == null || directory.isEmpty) {
        directory = await backupManager.chooseAndRememberDirectory();
      }
      if (directory == null || directory.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('ابتدا یک پوشه برای پشتیبان انتخاب کنید'),
            ),
          );
        }
        return;
      }

      final fileName = await backupManager.backupCanonicalTasks(
        await taskStore.load(),
        settings: await _portableBackupSettings(),
        projects: await ProjectStore().load(),
        calendarLinks: await ExternalCalendarLinkStore().load(),
        categories: await taskStore.loadCategories(),
        categoryRecords: await taskStore.loadCategoryOptions(includeArchived: true),
        projectCategoryLinks: await ProjectCategoryStore().loadAllLinks(),
        centers: await CenterStore().load(),
        centerProjectLinks: await CenterStore().loadAllProjectLinks(),
        tags: await taskStore.loadTags(),
        people: await taskStore.loadPeopleDirectory(),
        personDirectoryExclusions: await taskStore.loadPeopleDirectoryExclusions(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            fileName == null
                ? 'پشتیبان‌گیری انجام نشد'
                : 'پشتیبان کامل ذخیره شد: $fileName',
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('پشتیبان‌گیری ناموفق بود: $error')),
        );
      }
    }
  }

  Future<void> _restoreFromFile() async {
    List<Task>? previousTasks;
    List<ProjectPlan>? previousProjects;
    List<ExternalCalendarEventLink>? previousCalendarLinks;
    List<String>? previousCategories;
    List<TaskCategoryOption>? previousCategoryRecords;
    List<ProjectCategoryLink>? previousProjectCategoryLinks;
    List<arvin_center.Center>? previousCenters;
    List<Map<String,String>>? previousCenterProjectLinks;
    List<String>? previousTags;
    List<PersonReference>? previousPeople;
    List<Map<String, String>>? previousPeopleExclusions;
    Map<String, dynamic>? previousSettings;
    try {
      final candidate = await backupManager.restoreCanonicalBackup();
      if (candidate == null) return;

      final list = candidate.tasks;
      final restoredSettings = candidate.settings == null
          ? null
          : appSettingsService.decodePortableJson(candidate.settings!);
      if (candidate.settings != null) {
        final rawSchedule = candidate.settings!['backupSchedule'];
        if (rawSchedule != null && rawSchedule is! Map) {
          throw const FormatException('Arvin backup schedule settings are invalid');
        }
        if (rawSchedule is Map) {
          BackupSchedule.decodePortableJson(
            Map<String, dynamic>.from(rawSchedule),
          );
        }
        final rawDailyContent = candidate.settings!['dailyContentPreferences'];
        if (rawDailyContent != null && rawDailyContent is! Map) {
          throw const FormatException('Daily Content preferences are invalid');
        }
        if (rawDailyContent is Map) {
          DailyContentPreferencesService.validatePortableJson(
            Map<String, dynamic>.from(rawDailyContent),
          );
        }
      }
      final tasksBeforeRestore = await taskStore.load();
      previousTasks = tasksBeforeRestore;
      final projectsBeforeRestore = await ProjectStore().load();
      previousProjects = projectsBeforeRestore;
      final calendarLinksBeforeRestore = await ExternalCalendarLinkStore().load();
      previousCalendarLinks = calendarLinksBeforeRestore;
      previousCategories = await taskStore.loadCategories();
      previousCategoryRecords =
          await taskStore.loadCategoryOptions(includeArchived: true);
      previousProjectCategoryLinks = await ProjectCategoryStore().loadAllLinks();
      previousCenters = await CenterStore().load();
      previousCenterProjectLinks = await CenterStore().loadAllProjectLinks();
      previousTags = await taskStore.loadTags();
      previousPeople = await taskStore.loadPeopleDirectory();
      previousPeopleExclusions = await taskStore.loadPeopleDirectoryExclusions();
      final settingsBeforeRestore = await _portableBackupSettings();
      previousSettings = settingsBeforeRestore;
      final emergencyBackup = await backupManager.backupCanonicalTasks(
        tasksBeforeRestore,
        settings: settingsBeforeRestore,
        projects: projectsBeforeRestore,
        calendarLinks: calendarLinksBeforeRestore,
        categories: previousCategories,
        categoryRecords: previousCategoryRecords,
        projectCategoryLinks: previousProjectCategoryLinks,
        centers: previousCenters,
        centerProjectLinks: previousCenterProjectLinks,
        tags: previousTags,
        people: previousPeople,
        personDirectoryExclusions: previousPeopleExclusions,
      );
      if (emergencyBackup == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'برای حفظ اطلاعات فعلی، پشتیبان اضطراری ساخته نشد؛ بازیابی لغو شد',
              ),
            ),
          );
        }
        return;
      }

      if (!mounted) return;
      final approved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('بازیابی اطلاعات'),
          content: Text(
            'تعداد ${list.length} کار از پشتیبان بررسی می‌شود؛ موارد هم‌شناسه به‌روز، موارد پشتیبان اضافه و موارد فقط-محلی حفظ می‌شوند.\n'
            '${restoredSettings == null ? 'این پشتیبان تنظیمات ندارد و تنظیمات فعلی حفظ می‌شوند.' : 'فقط تنظیمات موجود در فایل پشتیبان به‌روز می‌شوند.'}\n'
            '${candidate.calendarLinks == null ? 'این فایل قدیمی اطلاعات پیوند تقویم گوشی را ندارد؛ پیوندهای فعلیِ کارهای بازیابی‌شده حفظ می‌شوند.' : 'پیوندهای فایل با پیوندهای فعلی ادغام می‌شوند؛ پیوندهای این دستگاه اولویت دارند و پیش از همگام‌سازی بررسی می‌شوند.'}\n\n'
            'قبل از بازیابی، یک پشتیبان اضطراری کامل نیز ساخته شد.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('لغو'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('بازیابی'),
            ),
          ],
        ),
      );
      if (approved != true) return;

      final backupTaskIds = list.map((task) => task.id).toSet();
      final localOnlyTaskIds = tasksBeforeRestore
          .map((task) => task.id)
          .where((id) => !backupTaskIds.contains(id))
          .toSet();
      final reconciledTasks = ArvinBackupManager.reconcileTasksById(
        current: tasksBeforeRestore,
        backup: list,
      );
      final reconciledProjects = candidate.hasProjects
          ? ArvinBackupManager.reconcileProjectsById(
              current: projectsBeforeRestore,
              backup: candidate.projects,
              localOnlyTaskIds: localOnlyTaskIds,
            )
          : projectsBeforeRestore;
      final reconciledCenters = candidate.hasCenters ? ArvinBackupManager.reconcileCentersById(current:previousCenters,backup:candidate.centers!) : previousCenters;
      final reconciledPeople = candidate.hasPeople
          ? ArvinBackupManager.reconcilePeopleById(
              current: previousPeople,
              backup: candidate.people ?? const <PersonReference>[],
            )
          : previousPeople;
      final reconciledPeopleExclusions = candidate.hasPersonDirectoryExclusions
          ? ArvinBackupManager.reconcilePeopleDirectoryExclusionsById(
              current: previousPeopleExclusions,
              backup: candidate.personDirectoryExclusions ?? const <Map<String, String>>[],
              activePeople: reconciledPeople,
            )
          : previousPeopleExclusions;

      await runRestoreWithRollback<void>(
        recoveryBackup: emergencyBackup,
        apply: () async {
          if (candidate.hasCenters) {
            await CenterStore().upsert(reconciledCenters);
          }
          // Materialize all referenced endpoints and graph edges before Task
          // writes; TaskStore validates the complete Center/Project/Category path.
          await taskStore.mergeCategoryRecords(
            candidate.categoryRecords ?? const <TaskCategoryOption>[],
          );
          if (candidate.hasProjects) {
            await ProjectStore().upsert(
              reconciledProjects.map(
                (project) => project.copyWith(itemIdsSpecified: false),
              ),
            );
          }
          if (candidate.projectCategoryLinks != null) {
            await ProjectCategoryStore().mergeLinks(candidate.projectCategoryLinks!);
          }
          if (candidate.centerProjectLinks != null) {
            await CenterStore().mergeProjectLinks(candidate.centerProjectLinks!);
          }
          await widget.restoreStageHook?.call('projects');
          await taskStore.save(List<Task>.of(reconciledTasks));
          await widget.restoreStageHook?.call('tasks');
          // project_items references Task rows; apply the full membership
          // snapshot only after the canonical Task rows have been written.
          if (candidate.hasProjects) {
            await ProjectStore().replaceAll(reconciledProjects);
          }
          await widget.restoreStageHook?.call('project-membership');
          await ExternalCalendarLinkStore().restoreForTasks(
            restoredTaskIds: list.map((task) => task.id),
            backupLinks: candidate.calendarLinks ?? const [],
            currentLinks: previousCalendarLinks!,
          );
          await widget.restoreStageHook?.call('calendar-links');
          if (restoredSettings != null) {
            final mergedSettings = AppSettingsService.mergePortableJson(
              current: settingsBeforeRestore,
              incoming: candidate.settings!,
            );
            await appSettingsService.restorePortableJson(mergedSettings);
            final rawSchedule = mergedSettings['backupSchedule'];
            if (rawSchedule is Map) {
              final restoredSchedule = BackupSchedule.decodePortableJson(
                Map<String, dynamic>.from(rawSchedule),
              );
              await restoredSchedule.save();
            }
            final rawDailyContent = mergedSettings['dailyContentPreferences'];
            if (rawDailyContent is Map) {
              await DailyContentPreferencesService().restorePortableJson(
                Map<String, dynamic>.from(rawDailyContent),
              );
            }
            final appliedSettings = await appSettingsService.load();
            if (mounted) widget.onSettingsChanged?.call(appliedSettings);
          }
          await widget.restoreStageHook?.call('settings');
          // Tasks and their imported settings must both be committed before
          // rebuilding alarms; otherwise restored all-day reminders use the
          // device's pre-restore default clock time.
          try {
            await AndroidFollowUpReminderScheduler().reschedule();
          } catch (_) {
            // Restored data is durable; a later lifecycle/scheduler pass retries.
          }
          // Catalog writes are last and transactional within TaskStore.
          await taskStore.mergeCatalogs(
            categories: candidate.categoryRecords == null
                ? candidate.categories ?? const <String>[]
                : const <String>[],
            tags: candidate.tags ?? const <String>[],
          );
          await widget.restoreStageHook?.call('catalogs');
          if (candidate.hasPeople) {
            await taskStore.savePeopleDirectory(reconciledPeople);
          }
          if (candidate.hasPersonDirectoryExclusions) {
            await taskStore.restorePeopleDirectoryExclusions(
              reconciledPeopleExclusions,
            );
          }
          await widget.restoreStageHook?.call('people-directory');
        },
        rollback: () async {
          // Clear Project↔Task join rows before replacing the Task snapshot;
          // otherwise newly imported project_items can block FK-safe rollback.
          final currentProjects = await ProjectStore().load();
          await ProjectStore().upsert(
            currentProjects.map(
              (project) => project.copyWith(
                itemIds: const <String>[],
                itemIdsSpecified: true,
              ),
            ),
          );
          await taskStore.save(previousTasks!);
          if(previousCenters!=null&&previousCenterProjectLinks!=null) await CenterStore().restoreGraph(centers:previousCenters,projectLinks:previousCenterProjectLinks);
          // Remove imported edges before deleting any imported Project
          // endpoints; ProjectStore correctly blocks deletion while referenced.
          await ProjectCategoryStore().replaceAllLinks(previousProjectCategoryLinks!);
          await ProjectStore().replaceAll(previousProjects!);
          await taskStore.restoreCategoryRecords(
            previousCategoryRecords!,
            importedIds: candidate.categoryRecords?.map((category) => category.id) ?? const <String>[],
            importedNames: <String>[
              ...(candidate.categories ?? const <String>[]),
              ...?candidate.categoryRecords?.expand((category) => <String>[
                    category.name,
                    if (category.legacyName != null) category.legacyName!,
                  ]),
            ],
          );
          await widget.restoreStageHook?.call('rollback:category-records');
          await ExternalCalendarLinkStore().save(previousCalendarLinks!);
          await appSettingsService.restorePortableJson(previousSettings!);
          // Restore the old alarm schedule only after both the old Tasks and
          // their matching settings have been put back.
          try {
            await AndroidFollowUpReminderScheduler().reschedule();
          } catch (_) {
            // Rollback data is durable; a later lifecycle/scheduler pass retries.
          }
          final oldSchedule = previousSettings!['backupSchedule'];
          if (oldSchedule is Map) {
            await BackupSchedule.decodePortableJson(
              Map<String, dynamic>.from(oldSchedule),
            ).save();
          }
          final oldDailyContent = previousSettings!['dailyContentPreferences'];
          if (oldDailyContent is Map) {
            await DailyContentPreferencesService().restorePortableJson(
              Map<String, dynamic>.from(oldDailyContent),
            );
          }
          for (final category in (candidate.categories ?? const <String>[])
              .map((value) => value.trim()).toSet()) {
            if (!previousCategories!.contains(category)) {
              await taskStore.deleteCategoryCatalog(category);
            }
          }
          for (final tag in (candidate.tags ?? const <String>[])
              .map((value) => value.trim()).toSet()) {
            if (!previousTags!.contains(tag)) {
              await taskStore.deleteTagCatalog(tag);
            }
          }
          await widget.restoreStageHook?.call('rollback:legacy-category-cleanup');
          await taskStore.savePeopleDirectory(previousPeople ?? const <PersonReference>[]);
          await taskStore.restorePeopleDirectoryExclusions(
            previousPeopleExclusions ?? const <Map<String, String>>[],
          );
          final appliedSettings = await appSettingsService.load();
          if (mounted) widget.onSettingsChanged?.call(appliedSettings);
          await _load();
          await widget.restoreStageHook?.call('rollback:reload');
        },
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${list.length} کار${restoredSettings == null ? '' : ' و تنظیمات برنامه'} با همه جزئیات بازیابی شد${candidate.calendarLinks == null ? '؛ پیوندهای فعلیِ کارهای بازیابی‌شده حفظ شدند' : '؛ پیوندهای تقویم ادغام شدند و پیش از همگام‌سازی بررسی می‌شوند'}${candidate.hasPeople ? '؛ فهرست افراد بازیابی شد' : '؛ فهرست افراد فعلی حفظ شد'}',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        final message = error is RestoreExecutionFailure
            ? error.rolledBack
                ? 'بازیابی کامل نشد؛ اطلاعات قبلی به حالت پیشین بازگردانده شد.'
                : 'بازیابی کامل نشد و بازگردانی خودکار هم کامل نشد؛ فایل پشتیبان اضطراری را نگه دارید و از صفحه پشتیبان بازیابی کنید: ${error.recoveryBackup}'
            : 'بازیابی ناموفق بود؛ اطلاعات فعلی بدون تغییر عمدی حفظ شدند.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    }
  }

  Future<void> _backupMenu() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: const Text('انتخاب پوشه پشتیبان'),
              onTap: () {
                Navigator.pop(sheetContext);
                _chooseBackupDirectory();
              },
            ),
            ListTile(
              leading: const Icon(Icons.backup_outlined),
              title: const Text('ایجاد Backup'),
              onTap: () {
                Navigator.pop(sheetContext);
                _backupToFolder();
              },
            ),
            ListTile(
              leading: const Icon(Icons.restore),
              title: const Text('Restore از فایل'),
              onTap: () {
                Navigator.pop(sheetContext);
                _restoreFromFile();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<List<Task>> _refreshCanonicalTasksForCalendar() async {
    await _load();
    return List<Task>.of(_searchSource);
  }
  Future<void> _registerTaskInDeviceCalendar(CalendarReminder reminder) async {
    final isTaskCalendarItem = reminder.id.startsWith('task-due:') ||
        reminder.id.startsWith('task-reminder-item:') ||
        reminder.id.startsWith('task-reminder:');
    if (!isTaskCalendarItem) return;
    var settings = await appSettingsService.load();
    var targetCalendarId = settings.calendarIntegration.targetCalendarId?.trim();
    if (targetCalendarId == null || targetCalendarId.isEmpty) {
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => CalendarIntegrationSettingsPage(
            service: appSettingsService,
          ),
        ),
      );
      if (!mounted) return;
      settings = await appSettingsService.load();
      targetCalendarId = settings.calendarIntegration.targetCalendarId?.trim();
    }
    if (targetCalendarId == null || targetCalendarId.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ابتدا یک تقویم مقصد را انتخاب کنید.')),
      );
      return;
    }

    Task? task;
    for (final prefix in const <String>[
      'task-reminder-item:',
      'task-due:',
      'task-reminder:',
    ]) {
      if (!reminder.id.startsWith(prefix)) continue;
      final suffix = reminder.id.substring(prefix.length);
      for (final candidate in _searchSource) {
        // Repeat occurrences append an ISO timestamp to the canonical Task
        // ID (which itself is stable). Match the Task prefix, not the entire
        // occurrence ID, so each occurrence can still edit/register its Task.
        if (suffix == candidate.id || suffix.startsWith('${candidate.id}:')) {
          task = candidate;
          break;
        }
      }
      if (task != null) break;
    }
    if (task == null) return;

    final canonical = CalendarReminder(
      id: reminder.id,
      title: task.title,
      // Keep the selected calendar row's date. For recurrence, this is the
      // occurrence date, not the Task's original anchor date.
      date: reminder.date,
      completed: task.completed,
      isAllDay: reminder.isAllDay,
      description: task.description,
    );
    try {
      final revision = await CalendarSyncRevisionService().fromReminder(canonical);
      final links = await ExternalCalendarLinkStore().load();
      final plan = const CalendarSyncPlanService().plan(
        revisions: <CalendarSyncRevision>[revision],
        links: links,
        targetCalendarId: targetCalendarId,
      );
      final result = await CalendarProviderSyncExecutor().execute(
        plan: plan,
        targetCalendarId: targetCalendarId,
      );
      if (!mounted) return;
      final alreadyLinked = links.any((link) => link.reminderId == reminder.id);
      final message = result.created > 0
          ? 'کار در تقویم گوشی ثبت شد.'
          : result.updated > 0
          ? 'رویداد تقویم گوشی به‌روزرسانی شد.'
          : alreadyLinked
          ? 'این مورد قبلاً در تقویم گوشی ثبت شده است.'
          : 'رویداد تقویم گوشی از قبل به‌روز بود.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!mounted) return;
      final detail = error.toString();
      final message = detail.contains('این مورد قبلاً در تقویم گوشی ثبت شده است.')
          ? 'این مورد قبلاً در تقویم گوشی ثبت شده است.'
          : 'ثبت در تقویم گوشی انجام نشد: $error';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }



  Future<void> _openPrimaryCalendar() async {
    if (!mounted) return;
    // Re-read canonical SQL before opening calendar/timeline so navigation never
    // depends on a stale in-memory Home snapshot after a write/migration.
    await _load();
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CanonicalCalendarLauncher(
          tasks: _searchSource,
          onOpenReports: _openPrimaryReports,
          onRefreshTasks: _refreshCanonicalTasksForCalendar,
          onCreateTaskForDate: _addForDate,
          onCreateTaskFromCalendarEvent: _addFromCalendarEvent,
          onEditTask: (task) async { await _editFromDetail(task); },
          onDeleteTask: _trashTaskFromCalendar,
          onRegisterTaskToDeviceCalendar: _registerTaskInDeviceCalendar,
          onRetryCalendarSync: () => _retryCalendarSync(tasks),
        ),
      ),
    );
    if (mounted) await _load();
  }

  Widget _primaryNotebookShell() {
    return ArvinPrimaryPageShell(
      selected: ArvinPrimaryDestination.notebook,
      onSelected: (destination) => _onPrimaryChildDestinationSelected(
        destination,
        current: ArvinPrimaryDestination.notebook,
      ),
      child: NotebookPage(),
    );
  }

  Widget _primaryNextActionShell() {
    // Next Action is opened from More; keep More selected because it is not
    // one of the five owner-approved primary destinations.
    return ArvinPrimaryPageShell(
      selected: ArvinPrimaryDestination.more,
      onSelected: (destination) => _onPrimaryChildDestinationSelected(
        destination,
        // The visible More destination must remain actionable even though
        // Next Action is a subpage reached from More.
        current: ArvinPrimaryDestination.nextAction,
      ),
      child: TaskNextActionPage(tasks: _searchSource),
    );
  }

  Future<void> _openPrimaryNotebook() async {
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => _primaryNotebookShell()),
    );
  }

  Future<void> _openPrimaryReports() async {
    final people = await taskStore.loadPeopleDirectory();
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ReportCenterPage(
          tasks: List<Task>.of(tasks),
          projects: List<ProjectPlan>.of(projects),
          centers: List<arvin_center.Center>.of(centers),
          people: people,
        ),
      ),
    );
  }

  Future<void> _openPrimaryNextAction() async {
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => _primaryNextActionShell()),
    );
  }

  void _onPrimaryChildDestinationSelected(
    ArvinPrimaryDestination destination, {
    required ArvinPrimaryDestination current,
  }) {
    if (destination == current) return;

    switch (destination) {
      case ArvinPrimaryDestination.home:
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      case ArvinPrimaryDestination.calendar:
        _openPrimaryCalendar();
        return;
      case ArvinPrimaryDestination.notebook:
        Navigator.of(context).pushReplacement<void, void>(
          MaterialPageRoute<void>(builder: (_) => _primaryNotebookShell()),
        );
        return;
      case ArvinPrimaryDestination.reports:
        _openPrimaryReports();
        return;
      case ArvinPrimaryDestination.nextAction:
        Navigator.of(context).pushReplacement<void, void>(
          MaterialPageRoute<void>(builder: (_) => _primaryNextActionShell()),
        );
        return;
      case ArvinPrimaryDestination.more:
        _openPrimaryMore();
        return;
    }
  }

  Future<void> _openPrimarySettings() async {
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SettingsPage(
          service: appSettingsService,
          onSettingsChanged: (value) => widget.onSettingsChanged?.call(value),
          onOpenBackup: () {
            Navigator.of(context).pop();
            Future<void>.delayed(Duration.zero, _backupMenu);
          },
          onOpenBackupSchedule: () {
            Navigator.of(context).pop();
            Future<void>.delayed(
              Duration.zero,
              () {
                if (!mounted) return;
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const BackupSchedulePage(),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  void _showAbout() {
    showAboutDialog(
      context: context,
      applicationName: 'آروین',
      applicationLegalese: 'مدیریت کارها و پیگیری‌ها',
    );
  }

  Future<void> _openMyTasks() async {
    final selection = await showHomeMyTasksSheet(
      context: context,
      categories: _homeCategories,
    );
    if (selection == null || !mounted) return;

    switch (selection.kind) {
      case HomeTaskFilterKind.all:
        _selectHomeStat('کل');
        return;
      case HomeTaskFilterKind.today:
        _selectDueScope(TaskDueScope.today);
        return;
      case HomeTaskFilterKind.followUp:
        _selectListScope(TaskListScope.hasFollowUps);
        return;
      case HomeTaskFilterKind.withoutFollowUp:
        _selectListScope(TaskListScope.simpleNotes);
        return;
      case HomeTaskFilterKind.completed:
        _selectHomeStat('انجام‌شده');
        return;
      case HomeTaskFilterKind.incomplete:
        _selectHomeStat('فعال');
        return;
      case HomeTaskFilterKind.category:
        final category = selection.category;
        if (category != null) _selectCategory(category);
        return;
    }
  }

  Future<void> _openPrimaryMore() async {
    final action = await showModalBottomSheet<_HomeMoreAction>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.82,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            children: [
              ListTile(
                key: const ValueKey('home-more-quick-capture'),
                leading: const Icon(Icons.bolt_outlined),
                title: const Text('ثبت سریع'),
                onTap: () =>
                    Navigator.of(sheetContext)
                        .pop(_HomeMoreAction.quickCapture),
              ),
              const Divider(),
              ListTile(
                key: const ValueKey('home-more-task-filters'),
                leading: const Icon(Icons.filter_list_outlined),
                title: const Text('فیلتر نوع موضوع'),
                subtitle: const Text('همه موضوع‌ها، پیگیری‌دار، بدون پیگیری و دسته‌ها'),
                onTap: () => Navigator.of(sheetContext).pop(_HomeMoreAction.myTasks),
              ),
              ListTile(
                leading: const Icon(Icons.today_outlined),
                title: const Text('امروز'),
                onTap: () =>
                    Navigator.of(sheetContext).pop(_HomeMoreAction.today),
              ),
              ListTile(
                key: const ValueKey('home-more-undated'),
                leading: const Icon(Icons.event_busy_outlined),
                title: const Text('کارهای فاقد زمان'),
                onTap: () =>
                    Navigator.of(sheetContext).pop(_HomeMoreAction.undated),
              ),
              ListTile(
                leading: const Icon(Icons.archive_outlined),
                title: const Text('بایگانی'),
                onTap: () =>
                    Navigator.of(sheetContext).pop(_HomeMoreAction.archive),
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('سطل زباله'),
                onTap: () =>
                    Navigator.of(sheetContext).pop(_HomeMoreAction.trash),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.backup_outlined),
                title: const Text('پشتیبان‌گیری'),
                onTap: () =>
                    Navigator.of(sheetContext).pop(_HomeMoreAction.backup),
              ),
              ListTile(
                key: const ValueKey('home-more-next-action'),
                leading: const Icon(Icons.next_plan_outlined),
                title: const Text('اقدام بعدی'),
                subtitle: const Text('پیشنهاد بهترین کار بعدی'),
                onTap: () =>
                    Navigator.of(sheetContext).pop(_HomeMoreAction.nextAction),
              ),
              ListTile(
                key: const ValueKey('home-more-report'),
                leading: const Icon(Icons.assessment_outlined),
                title: const Text('گزارش‌ها'),
                subtitle: const Text('فیلتر، تحلیل و اشتراک‌گذاری کارها'),
                onTap: () => Navigator.of(sheetContext)
                    .pop(_HomeMoreAction.report),
              ),
              ListTile(
                key: const ValueKey('home-more-categories'),
                leading: const Icon(Icons.category_outlined),
                title: const Text('مدیریت دسته‌ها'),
                subtitle: const Text('ساخت، ویرایش و بایگانی دسته‌ها'),
                onTap: () => Navigator.of(sheetContext)
                    .pop(_HomeMoreAction.categories),
              ),
              ListTile(
                key: const ValueKey('home-more-centers'),
                leading: const Icon(Icons.business_outlined),
                title: const Text('مدیریت مراکز'),
                subtitle: const Text('مراکز و ارتباط آن‌ها با پروژه‌ها'),
                onTap: () => Navigator.of(sheetContext)
                    .pop(_HomeMoreAction.centers),
              ),
              ListTile(
                key: const ValueKey('home-more-people'),
                leading: const Icon(Icons.people_outline),
                title: const Text('دفترچه اشخاص'),
                subtitle: const Text('مدیریت اشخاص و سوابق ارتباط'),
                onTap: () => Navigator.of(sheetContext)
                    .pop(_HomeMoreAction.people),
              ),
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: const Text('تنظیمات'),
                onTap: () =>
                    Navigator.of(sheetContext).pop(_HomeMoreAction.settings),
              ),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('درباره آروین'),
                onTap: () =>
                    Navigator.of(sheetContext).pop(_HomeMoreAction.about),
              ),
            ],
          ),
        ),
      ),
    );

    if (action == null || !mounted) return;
    switch (action) {
      case _HomeMoreAction.quickCapture:
        await _quickCapture();
        return;
      case _HomeMoreAction.myTasks:
        await _openMyTasks();
        return;
      case _HomeMoreAction.today:
        Navigator.of(context).popUntil((route) => route.isFirst);
        _selectHomeStat('امروز');
        return;
      case _HomeMoreAction.undated:
        Navigator.of(context).popUntil((route) => route.isFirst);
        _selectDueScope(TaskDueScope.undated);
        return;
      case _HomeMoreAction.archive:
        Navigator.of(context).popUntil((route) => route.isFirst);
        _selectHomeStat('بایگانی');
        return;
      case _HomeMoreAction.trash:
        Navigator.of(context).popUntil((route) => route.isFirst);
        _selectHomeStat('سطل زباله');
        return;
      case _HomeMoreAction.backup:
        await _backupMenu();
        return;
      case _HomeMoreAction.categories:
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(builder: (_) => const CategoryManagementPage()),
        );
        return;
      case _HomeMoreAction.centers:
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(builder: (_) => const CenterManagementPage()),
        );
        return;
      case _HomeMoreAction.people:
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(builder: (_) => const PersonDirectoryPage()),
        );
        return;
      case _HomeMoreAction.settings:
        await _openPrimarySettings();
        return;
      case _HomeMoreAction.nextAction:
        await _openPrimaryNextAction();
        return;
      case _HomeMoreAction.report:
        await _openPrimaryReports();
        return;
      case _HomeMoreAction.about:
        _showAbout();
        return;
    }
  }

  void _onPrimaryDestinationSelected(ArvinPrimaryDestination destination) {
    switch (destination) {
      case ArvinPrimaryDestination.home:
        return;
      case ArvinPrimaryDestination.calendar:
        _openPrimaryCalendar();
        return;
      case ArvinPrimaryDestination.notebook:
        _openPrimaryNotebook();
        return;
      case ArvinPrimaryDestination.reports:
        _openPrimaryReports();
        return;
      case ArvinPrimaryDestination.nextAction:
        _openPrimaryNextAction();
        return;
      case ArvinPrimaryDestination.more:
        _openPrimaryMore();
        return;
    }
  }

  TaskSwipeAction _actionForSwipe(DismissDirection direction) {
    return switch (direction) {
      DismissDirection.endToStart => widget.settings.swipeRightAction,
      DismissDirection.startToEnd => widget.settings.swipeLeftAction,
      _ => TaskSwipeAction.none,
    };
  }

  Future<bool> _applySwipe(Task task, DismissDirection direction) async {
    if (task.trashed) {
      if (direction != DismissDirection.endToStart) return false;
      final approved = await _confirmDeleteForever(task);
      if (!approved) return false;
      await _deleteForever(task);
      return true;
    }

    final action = _actionForSwipe(direction);
    switch (action) {
      case TaskSwipeAction.archive:
        if (task.archived) return false;
        setState(() {
          task.archived = true;
          task.trashed = false;
        });
        await _save();
        return true;
      case TaskSwipeAction.trash:
        setState(() {
          task.trashed = true;
          task.archived = false;
        });
        await _save();
        return true;
      case TaskSwipeAction.moveToToday:
        await TaskMoveToTodayService(store: taskStore).move(task.id);
        await _load();
        if (mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text('«${task.title}» به امروز منتقل شد')),
            );
        }
        return false;
      case TaskSwipeAction.complete:
        if (task.completed) return false;
        task.setCompleted(true);
        task.updatedAt = DateTime.now();
        await _save();
        try {
          await AndroidFollowUpReminderScheduler().reschedule();
        } catch (_) {
          // Completion is persisted; a later scheduler pass can retry.
        }
        return true;
      case TaskSwipeAction.convertToFollowUp:
        // Retired legacy preference: the supported shortcut is the explicit
        // «افزودن یادآور» control in the Task editor.
        return false;
      case TaskSwipeAction.none:
        return false;
    }
  }

  Widget _swipeBackground(TaskSwipeAction action) {
    final colors = Theme.of(context).colorScheme;
    final icon = switch (action) {
      TaskSwipeAction.archive => Icons.archive_outlined,
      TaskSwipeAction.trash => Icons.delete_outline,
      TaskSwipeAction.moveToToday => Icons.today_outlined,
      TaskSwipeAction.complete => Icons.check_circle_outline,
      TaskSwipeAction.convertToFollowUp => Icons.block,
      TaskSwipeAction.none => Icons.block,
    };
    final label = switch (action) {
      TaskSwipeAction.archive => 'بایگانی',
      TaskSwipeAction.trash => 'سطل زباله',
      TaskSwipeAction.moveToToday => 'انتقال به امروز',
      TaskSwipeAction.complete => 'انجام‌شدن',
      TaskSwipeAction.convertToFollowUp => 'بدون عمل',
      TaskSwipeAction.none => 'بدون عمل',
    };
    return Container(
      color: action == TaskSwipeAction.trash
          ? colors.errorContainer
          : colors.secondaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  String? _latestFollowUpPreview(Task task) {
    final followUp = task.lastFollowUp;
    if (followUp == null) return null;
    final title = (followUp.title ?? '').trim();
    final note = followUp.note.trim();
    final result = (followUp.result ?? '').trim();
    final text = note.isNotEmpty ? note : result;
    if (title.isEmpty && text.isEmpty) return null;
    if (title.isEmpty) return text;
    if (text.isEmpty) return title;
    return '$title: $text';
  }

  Widget _taskCard(Task task) {
    final lastFollowUp = task.lastFollowUp;
    final lastFollowUpDate = _homeLastFollowUpDate(task);
    final nextActionDate = lastFollowUp?.nextFollowUp;
    final dueDate = task.dueDate;
    final showDueDate = const HomeListProjection().shouldProjectDueDate(task);
    final late = _overdue(task);
    final colors = Theme.of(context).colorScheme;
    final preview = _latestFollowUpPreview(task);
    final dueText = dueDate == null
        ? ''
        : task.allDay
            ? 'موعد: ${_date(dueDate)}'
            : 'موعد: ${persianDateFormatter.formatDateTime(dueDate)}';
    return Dismissible(
      key: ValueKey(task.id),
      direction: selectionMode
          ? DismissDirection.none
          : DismissDirection.horizontal,
      confirmDismiss: (direction) => _applySwipe(task, direction),
      background: task.trashed
          ? _swipeBackground(TaskSwipeAction.none)
          : _swipeBackground(widget.settings.swipeLeftAction),
      secondaryBackground: task.trashed
          ? _swipeBackground(TaskSwipeAction.trash)
          : _swipeBackground(widget.settings.swipeRightAction),
      child: Material(
        // DEC-019: do not infer Eisenhower quadrants from linear TaskPriority.
        // The approved quadrant-to-color mapping is still awaiting owner definition.
        color: ArvinColors.surface,
        elevation: 2,
        shadowColor: ArvinColors.shadowSoft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            InkWell(
          borderRadius: BorderRadius.circular(16),
          onLongPress: () => setState(() {
            selectionMode = true;
            selected
              ..clear()
              ..addAll(taskBulkSelectionService.toggle(selected, task.id));
          }),
          onTap: selectionMode
              ? () => setState(() {
                  final next = taskBulkSelectionService.toggle(
                    selected,
                    task.id,
                  );
                  selected
                    ..clear()
                    ..addAll(next);
                  selectionMode = selected.isNotEmpty;
                })
              : () => _openTaskDetail(task),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              5,
              late && showDueDate && dueDate != null ? 23 : 1,
              5,
              1,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                selectionMode
                    ? Checkbox(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        value: selected.contains(task.id),
                        onChanged: (_) => setState(() {
                          final next = taskBulkSelectionService.toggle(
                            selected,
                            task.id,
                          );
                          selected
                            ..clear()
                            ..addAll(next);
                          selectionMode = selected.isNotEmpty;
                        }),
                      )
                    : IconButton(
                        key: ValueKey('task-card-toggle-${task.id}'),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 34,
                          minHeight: 34,
                        ),
                        onPressed: () => _toggle(task),
                        icon: Icon(
                          task.completed
                              ? Icons.check_circle_rounded
                              : late
                                  ? Icons.warning_amber_rounded
                                  : Icons.radio_button_unchecked_rounded,
                          key: ValueKey('task-card-toggle-icon-${task.id}'),
                          size: 18,
                          color: task.completed
                              ? ArvinColors.taskStatusGreen
                              : late
                                  ? ArvinColors.taskStatusAmber
                                  : colors.primary,
                        ),
                      ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            'عنوان کار:',
                            key: ValueKey('task-card-type-label-${task.id}'),
                            style: const TextStyle(
                              color: ArvinColors.textSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              task.title,
                              key: ValueKey('task-card-title-${task.id}'),
                              style: TextStyle(
                                color: ArvinColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                decoration: task.completed
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (showDueDate && dueDate != null) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 12,
                              color: late
                                  ? ArvinColors.error
                                  : ArvinColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                dueText,
                                key: ValueKey('task-card-due-${task.id}'),
                                style: TextStyle(
                                  color: late
                                      ? ArvinColors.error
                                      : ArvinColors.textSecondary,
                                  fontSize: 10,
                                  fontWeight: late
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                            if (_dismissedOverdueWarnings[task.id] != dueDate)
                              IconButton(
                                key: ValueKey('task-card-clear-due-${task.id}'),
                                tooltip: late ? 'بستن هشدار تاریخ گذشته' : 'حذف موعد',
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),
                                onPressed: () async {
                                  final currentDueDate = task.dueDate;
                                  if (currentDueDate == null) return;
                                  if (late) {
                                    setState(() => _dismissedOverdueWarnings[task.id] = currentDueDate);
                                    return;
                                  }
                                  setState(() => task.dueDate = null);
                                  await _save();
                                },
                                icon: const Icon(Icons.close_rounded, size: 17),
                                color: late
                                    ? ArvinColors.error
                                    : ArvinColors.textSecondary,
                              ),
                          ],
                        ),
                      ],
                      if (preview != null) ...[
                        Text(
                          preview,
                          key: ValueKey('task-card-last-follow-up-${task.id}'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: ArvinColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                      if (lastFollowUpDate != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          'آخرین اقدام / پیگیری: ${_date(lastFollowUpDate)} • ${_time(lastFollowUpDate)}',
                          key: ValueKey('task-card-last-follow-up-date-${task.id}'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: ArvinColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                      if (nextActionDate != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          'اقدام بعدی: ${_date(nextActionDate)} • ${_time(nextActionDate)}',
                          key: ValueKey('task-card-next-action-${task.id}'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: ArvinColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      if (task.trashed || task.archived)
                        TextButton(
                          onPressed: () => _restore(task),
                          child: const Text('بازگردانی به فعال'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
            if (late && showDueDate && dueDate != null)
              PositionedDirectional(
                end: 8,
                top: 3,
                child: IgnorePointer(
                  child: Container(
                    key: ValueKey('task-card-status-${task.id}'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: ArvinColors.error,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'موعد گذشته',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final compactHome = MediaQuery.sizeOf(context).height < 700;
    return Scaffold(
      backgroundColor: ArvinColors.background,
      body: SafeArea(
        child: Column(children: [
          Container(
            key: const ValueKey('home-reference-header'),
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(12, compactHome ? 2 : 8, 12, 16),
            decoration: const BoxDecoration(
              color: ArvinColors.homeHeader,
              boxShadow: [
                BoxShadow(
                  color: ArvinColors.homeHeaderShadow,
                  blurRadius: 14,
                  offset: Offset(0, 5),
                ),
              ],
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: [
                  IconButton(
                    key: const ValueKey('home-notifications'),
                    tooltip: 'اعلان‌ها',
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('اعلان‌ها در بخش اعلان‌های برنامه مدیریت می‌شوند')),
                    ),
                    color: Colors.white,
                    icon: const Icon(Icons.notifications_none_rounded),
                  ),
                  Expanded(child: Column(children: const [
                    Text(
                      'بسم الله الرحمن الرحیم',
                      key: ValueKey('home-bismillah'),
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'مدیریت کارها و پیگیری آروین',
                      key: ValueKey('home-title-block'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFFEAF4FF), fontSize: 11, fontWeight: FontWeight.w500),
                    ),
                  ])),
                  IconButton(
                    key: const ValueKey('home-menu'),
                    tooltip: 'منو',
                    onPressed: _openPrimaryMore,
                    color: Colors.white,
                    icon: const Icon(Icons.menu_rounded),
                  ),
                ]),
                const SizedBox(height: 10),
                TextField(
                  key: const ValueKey('home-canonical-search'),
                  onChanged: (value) => setState(() => query = value),
                  decoration: InputDecoration(
                    hintText: 'جستجو در کارها، پروژه‌ها، دسته‌ها و برچسب‌ها...',
                    hintStyle: const TextStyle(color: ArvinColors.textSecondary, fontSize: 12),
                    prefixIcon: const Icon(Icons.search_rounded, color: ArvinColors.primary),
                    filled: true,
                    fillColor: ArvinColors.surface,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: ArvinColors.primary, width: 1.4)),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: compactHome ? 8 : 12),
          _homeFilterCards(),
          _homeActiveFilterChips(),
          Expanded(child: SizedBox.expand(key: const ValueKey('home-task-list-viewport'), child: loading ? Center(child: CircularProgressIndicator(color: ArvinColors.primary)) : loadFailure != null
            ? SingleChildScrollView(padding: const EdgeInsets.all(24), child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.storage_outlined, size: 40), SizedBox(height: 12),
                Text('داده‌های کارها قابل خواندن نیست', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text('برای جلوگیری از از دست رفتن اطلاعات، تا بازیابی موفق هیچ تغییری ذخیره نمی‌شود.', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton.icon(key: const ValueKey('home-storage-retry'), onPressed: () { setState(() => loading = true); _load(); }, icon: const Icon(Icons.refresh), label: const Text('تلاش دوباره')),
              ])))
            : _groupedTaskList())),
          if (compactHome && selected.isEmpty && loadFailure == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: KeyedSubtree(
                  key: const ValueKey('home-canonical-add'),
                  child: SizedBox(
                    key: const ValueKey('home-compact-add-bounds'),
                    width: 56,
                    height: 56,
                    child: ArvinHomePrimaryAddButton(onPressed: _quickCapture),
                  ),
                ),
              ),
            ),
        ]),
      ),
      floatingActionButton: !compactHome && selected.isEmpty && loadFailure == null ? Padding(padding: const EdgeInsets.only(bottom: 2), child: KeyedSubtree(key: const ValueKey('home-canonical-add'), child: ArvinHomePrimaryAddButton(onPressed: _quickCapture))) : null,
      bottomNavigationBar: selected.isEmpty ? ArvinPrimaryNavigation(selected: ArvinPrimaryDestination.home, onSelected: _onPrimaryDestinationSelected) : TaskBulkSelectionBar(
        selectedCount: selected.length,
        allVisibleSelected: taskBulkSelectionService.allVisibleSelected(selected, visible),
        onToggleAll: _toggleAllVisibleSelection,
        onClearSelection: _clearBulkSelection,
        onArchive: _archiveSelected,
        onTrash: _trashSelected,
        onCategory: _moveSelectedToCategory,
        onTags: _addTagsToSelected,
        onShare: _openSelectedReport,
        onComplete: _completeSelected,
      ),
    );
  }
}

enum _HomeMoreAction {
  report,
  quickCapture,
  myTasks,
  today,
  undated,
  archive,
  trash,
  backup,
  categories,
  centers,
  people,
  settings,
  nextAction,
  about,
}

/// Backward-compatible public entry retained for existing callers/tests.
class TaskDialog extends StatelessWidget {
  const TaskDialog({super.key, this.task});

  final Task? task;

  @override
  Widget build(BuildContext context) => ArvinTaskEditorDialog(task: task);
}