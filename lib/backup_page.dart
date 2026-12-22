import 'package:flutter/material.dart';

import 'backup_schedule.dart';
import 'android_follow_up_reminder_scheduler.dart';
import 'backup_manager.dart';
import 'services/app_settings_service.dart';
import 'services/daily_content_preferences_service.dart';
import 'models/person_reference.dart';
import 'models/center.dart' as arvin_center;
import 'models/task.dart';
import 'models/goal_project.dart';
import 'services/external_calendar_link_store.dart';
import 'services/calendar_sync_plan_service.dart';
import 'services/project_store.dart';
import 'services/project_category_store.dart';
import 'services/center_store.dart';
import 'services/task_store.dart';
import 'services/arvin_async_trace.dart';

/// UI for portable Backup/Restore. The page receives the current task data
/// through callbacks so it does not duplicate TaskRepository logic.
class BackupPage extends StatefulWidget {
  const BackupPage({
    super.key,
    required this.loadTasks,
    required this.replaceTasks,
    this.manager,
    this.taskStore,
    this.projectStore,
    this.centerStore,
    this.projectCategoryStore,
    this.calendarLinkStore,
    this.restoreStageHook,
    this.onBackupComplete,
    this.onRestoreComplete,
    this.onDirectoryLoadComplete,
  });

  final Future<List<Map<String, dynamic>>> Function() loadTasks;
  final Future<void> Function(List<Map<String, dynamic>> tasks) replaceTasks;
  final ArvinBackupManager? manager;
  final TaskStore? taskStore;
  final ProjectStore? projectStore;
  final CenterStore? centerStore;
  final ProjectCategoryStore? projectCategoryStore;
  final ExternalCalendarLinkStore? calendarLinkStore;

  /// Test-only seam for injecting failures at real restore mutation boundaries.
  /// Production callers leave this unset.
  final Future<void> Function(String stage)? restoreStageHook;
  /// Test synchronization seam for completion of the canonical backup flow.
  final VoidCallback? onBackupComplete;
  /// Test synchronization seam for completion of the canonical restore flow.
  final VoidCallback? onRestoreComplete;
  /// Signals that the saved backup directory preference has finished loading.
  final VoidCallback? onDirectoryLoadComplete;

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  late final ArvinBackupManager manager;
  late final TaskStore _taskStore = widget.taskStore ?? TaskStore();
  late final ProjectStore _projectStore = widget.projectStore ?? ProjectStore();
  late final CenterStore _centerStore = widget.centerStore ?? CenterStore();
  late final ProjectCategoryStore _projectCategoryStore =
      widget.projectCategoryStore ?? ProjectCategoryStore();
  late final ExternalCalendarLinkStore _calendarLinkStore =
      widget.calendarLinkStore ?? ExternalCalendarLinkStore();
  final AppSettingsService settingsService = AppSettingsService();
  String? directory;
  bool directoryLoading = true;
  String? directoryLoadError;
  bool busy = false;
  bool encryptBackup = false;
  @override
  void initState() {
    super.initState();
    manager = widget.manager ?? ArvinBackupManager();
    _loadDirectory();
  }

  Future<void> _loadDirectory() async {
    try {
      final value = await manager.getDirectory();
      if (!mounted) return;
      setState(() {
        directory = value;
        directoryLoading = false;
        directoryLoadError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        directoryLoading = false;
        directoryLoadError = 'بارگذاری پوشه پشتیبان انجام نشد';
      });
    } finally {
      if (mounted) widget.onDirectoryLoadComplete?.call();
    }
  }

  Future<void> _chooseDirectory() async {
    setState(() => busy = true);
    try {
      final value = await manager.chooseAndRememberDirectory();
      if (!mounted) return;
      setState(() => directory = value);
      _message(value == null ? 'پوشه‌ای انتخاب نشد' : 'پوشه پشتیبان انتخاب شد');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<String?> _requestNewPassphrase() {
    var passphrase = '';
    var confirmation = '';

    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        String? errorText;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('رمز پشتیبان'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'اگر این رمز را فراموش کنید، فایل رمزگذاری‌شده قابل بازیابی نخواهد بود. آروین رمز را ذخیره نمی‌کند.',
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    key: const Key('backup_passphrase_field'),
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    onChanged: (value) => passphrase = value,
                    decoration: const InputDecoration(
                      labelText: 'رمز',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('backup_passphrase_confirm_field'),
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    onChanged: (value) => confirmation = value,
                    decoration: const InputDecoration(
                      labelText: 'تکرار رمز',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (errorText != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      errorText!,
                      key: const Key('backup_passphrase_error'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                key: const Key('backup_passphrase_cancel'),
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('انصراف'),
              ),
              FilledButton(
                key: const Key('backup_passphrase_confirm'),
                onPressed: () async {
                  await arvinTraceOperation<void>('backup.password_validation', () async {
                    if (passphrase.trim().isEmpty) {
                      setDialogState(() => errorText = 'رمز نمی‌تواند خالی باشد');
                      return;
                    }
                    if (passphrase != confirmation) {
                      setDialogState(() => errorText = 'دو رمز یکسان نیستند');
                      return;
                    }
                    Navigator.of(dialogContext).pop(passphrase);
                  });
                },
                child: const Text('ادامه'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<String?> _requestRestorePassphrase() {
    var passphrase = '';

    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        String? errorText;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('رمز فایل پشتیبان'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'رمزی را وارد کنید که هنگام ساخت این فایل استفاده شده است.',
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    key: const Key('restore_passphrase_field'),
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    onChanged: (value) => passphrase = value,
                    decoration: const InputDecoration(
                      labelText: 'رمز',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (errorText != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      errorText!,
                      key: const Key('restore_passphrase_error'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                key: const Key('restore_passphrase_cancel'),
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('انصراف'),
              ),
              FilledButton(
                key: const Key('restore_passphrase_confirm'),
                onPressed: () {
                  if (passphrase.trim().isEmpty) {
                    setDialogState(() => errorText = 'رمز را وارد کنید');
                    return;
                  }
                  Navigator.of(dialogContext).pop(passphrase);
                },
                child: const Text('انتخاب فایل'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<Map<String, dynamic>> _portableBackupSettings() async {
    final settings = await settingsService.load();
    final schedule = await BackupSchedule.load();
    final dailyContentService = DailyContentPreferencesService();
    final dailyContent = await dailyContentService.load();
    return <String, dynamic>{
      ...settingsService.toPortableJson(settings),
      'backupSchedule': schedule.toPortableJson(),
      'dailyContentPreferences': dailyContentService.toPortableJson(dailyContent),
    };
  }

  Future<void> _backup() async {
    try {
      await arvinTraceOperation<void>('backup.page', _backupTraced);
    } catch (_) {
      // _backupTraced has already emitted the error trace and shown the
      // user-facing failure message. Consume the exception at the UI action
      // boundary so an expected write failure does not escape as an
      // unhandled asynchronous error; its finally block still releases busy.
    }
  }

  Future<void> _backupTraced() async {
    if (directory == null || directory!.isEmpty) {
      _message('ابتدا پوشه پشتیبان را انتخاب کنید');
      return;
    }

    String? passphrase;
    if (encryptBackup) {
      passphrase = await arvinTraceOperation<String?>('backup.password_request', _requestNewPassphrase);
      final confirmed = await arvinTraceOperation<bool>('backup.confirmation',
          () async => passphrase != null && passphrase.isNotEmpty && mounted);
      if (!confirmed) return;
    }

    await arvinTraceOperation<void>('backup.busy_start', () async { if (mounted) setState(() => busy = true); });
    try {
      final tasks = await arvinTraceFutureFactory('backup.load_tasks', widget.loadTasks);
      final settings = await arvinTraceFutureFactory('backup.load_settings', _portableBackupSettings);
      final calendarLinks = await arvinTraceFutureFactory('backup.load_calendar_links', () => _calendarLinkStore.load());
      final projects = await arvinTraceFutureFactory('backup.load_projects', () => _projectStore.load());
      final categories = await arvinTraceFutureFactory('backup.load_categories', () => _taskStore.loadCategories());
      final categoryRecords = await arvinTraceFutureFactory(
        'backup.load_category_records',
        () => _taskStore.loadCategoryOptions(includeArchived: true),
      );
      final projectCategoryLinks = await arvinTraceFutureFactory(
        'backup.load_project_category_links',
        () => _projectCategoryStore.loadAllLinks(),
      );
      final tags = await arvinTraceFutureFactory('backup.load_tags', () => _taskStore.loadTags());
      final people = await arvinTraceFutureFactory('backup.load_people', () => _taskStore.loadPeopleDirectory());
      final peopleExclusions = await arvinTraceFutureFactory(
        'backup.load_people_exclusions',
        () => _taskStore.loadPeopleDirectoryExclusions(),
      );
      final centers = await arvinTraceFutureFactory('backup.load_centers', () => _centerStore.load());
      final centerProjectLinks = await arvinTraceFutureFactory('backup.load_center_project_links', () => _centerStore.loadAllProjectLinks());
      final fileName = await arvinTraceFutureFactory(
        'backup.manager_write',
        () => manager.backupTasks(
          tasks,
          settings: settings,
          calendarLinks: calendarLinks.map((link) => link.toJson()).toList(growable: false),
          projects: manager.projectCodec.encodeList(projects),
          categories: categories,
          categoryRecords: categoryRecords
              .map((category) => <String, dynamic>{
                    'id': category.id,
                    'name': category.name,
                    'legacyName': category.legacyName ?? category.name,
                    'isArchived': category.isArchived,
                  })
              .toList(growable: false),
          projectCategoryLinks: projectCategoryLinks.map((link)=>link.toJson()).toList(growable:false),
          centers: centers.map((c)=><String,dynamic>{'id':c.id,'name':c.name,'isArchived':c.isArchived,'createdAt':c.createdAt.toUtc().toIso8601String(),'updatedAt':c.updatedAt.toUtc().toIso8601String()}).toList(growable:false),
          centerProjectLinks: centerProjectLinks,
          tags: tags,
          peopleDirectory: people.map((person) => person.toJson()).toList(growable: false),
          personDirectoryExclusions: peopleExclusions
              .map((entry) => <String, dynamic>{
                    'personId': entry['personId'],
                    'excludedAt': entry['excludedAt'],
                  })
              .toList(growable: false),
          encryptionPassphrase: passphrase,
        ),
      );
      if (!mounted) return;
      _message(
        fileName == null
            ? 'ابتدا پوشه پشتیبان را انتخاب کنید'
            : encryptBackup
                ? 'پشتیبان رمزگذاری‌شده ساخته شد: $fileName'
                : 'پشتیبان ساخته شد: $fileName',
      );
    } catch (_) {
      if (mounted) {
        _message(
          encryptBackup
              ? 'ساخت پشتیبان رمزگذاری‌شده انجام نشد'
              : 'پشتیبان‌گیری انجام نشد',
        );
      }
      rethrow;
    } finally {
      try {
        await arvinTraceOperation<void>('backup.busy_reset', () async { if (mounted) setState(() => busy = false); });
      } catch (_) {
        if (mounted) setState(() => busy = false);
      }
      await arvinTraceOperation<void>('backup.completion_callback', () async { widget.onBackupComplete?.call(); });
    }
  }

  Future<bool> _confirmRestore(
    int taskCount, {
    required bool hasSettings,
    required bool hasCalendarLinks,
    required bool isPlaintext,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تأیید بازیابی'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'از $taskCount مورد موجود در پشتیبان، ابتدا اطلاعات فعلی با فایل بر اساس شناسه‌های اصلی مقایسه می‌شود. موارد هم‌شناسه به‌روز می‌شوند، موارد موجود در پشتیبان اضافه می‌شوند و مواردی که فقط روی این دستگاه هستند حفظ می‌شوند؛ عنوان یا تاریخ مبنای تطبیق نیست.${hasSettings ? ' فقط تنظیمات موجود در فایل پشتیبان به‌روز می‌شوند.' : ' چون این فایل تنظیمات ندارد، تنظیمات فعلی حفظ می‌شوند.'}${hasCalendarLinks ? ' پیوندهای تقویم ادغام می‌شوند؛ پیوندهای این دستگاه اولویت دارند.' : ' پیوندهای فعلیِ تقویم حفظ می‌شوند.'} پیش از تغییر، از اطلاعات فعلی پشتیبان اضطراری ساخته می‌شود.',
            ),
            if (isPlaintext) ...[
              const SizedBox(height: 12),
              Container(
                key: const Key('restore_plaintext_warning'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(dialogContext).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'هشدار امنیتی: این فایل پشتیبان Plaintext (متنِ بدون رمزگذاری) است. محتوای آن بدون رمز قابل خواندن است. فقط در صورت اعتماد به فایل و پذیرش این خطر، بازیابی را ادامه دهید.',
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            key: const Key('restore_confirm_cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            key: const Key('restore_confirm_apply'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('بازیابی'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _restore({String? passphrase}) async {
    setState(() => busy = true);
    List<Map<String, dynamic>>? previousTasks;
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
      final candidate = await manager.restoreCanonicalBackup(
        passphrase: passphrase,
      );
      if (candidate == null) return;
      await widget.restoreStageHook?.call('pipeline:candidate-decoded');
      if (candidate.settings != null) {
        settingsService.decodePortableJson(candidate.settings!);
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
      if (!mounted) return;
      await widget.restoreStageHook?.call('pipeline:confirmation-start');
      final confirmed = await _confirmRestore(
        candidate.tasks.length,
        hasSettings: candidate.settings != null,
        hasCalendarLinks: candidate.calendarLinks != null,
        isPlaintext: passphrase == null,
      );
      await widget.restoreStageHook?.call('pipeline:confirmation-returned');
      await widget.restoreStageHook?.call(
        'pipeline:confirmation-decision confirmed=$confirmed mounted=$mounted',
      );
      if (!confirmed || !mounted) return;
      await widget.restoreStageHook?.call('pipeline:snapshot-start');
      // Snapshot every store this restore flow can mutate before the first write.
      final tasksBeforeRestore = (await widget.loadTasks())
          .map((value) => Map<String, dynamic>.from(value))
          .toList(growable: false);
      previousTasks = tasksBeforeRestore;
      previousProjects = await _projectStore.load();
      previousCalendarLinks = await _calendarLinkStore.load();
      previousCategories = await _taskStore.loadCategories();
      previousCategoryRecords =
          await _taskStore.loadCategoryOptions(includeArchived: true);
      previousProjectCategoryLinks = await _projectCategoryStore.loadAllLinks();
      previousCenters = await _centerStore.load();
      previousCenterProjectLinks = await _centerStore.loadAllProjectLinks();
      previousTags = await _taskStore.loadTags();
      previousPeople = await _taskStore.loadPeopleDirectory();
      previousPeopleExclusions = await _taskStore.loadPeopleDirectoryExclusions();
      previousSettings = await _portableBackupSettings();
      await widget.restoreStageHook?.call('pipeline:snapshot-complete');
      final currentTasks = tasksBeforeRestore
          .map((value) => Task.fromJson(value))
          .toList(growable: false);
      final emergencyBackup = await manager.backupCanonicalTasks(
        currentTasks,
        settings: previousSettings,
        projects: await _projectStore.load(),
        calendarLinks: previousCalendarLinks,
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
          _message(
            'برای حفظ اطلاعات فعلی، پشتیبان اضطراری ساخته نشد؛ بازیابی لغو شد',
          );
        }
        return;
      }

      final backupTaskIds = candidate.tasks.map((task) => task.id).toSet();
      final localOnlyTaskIds = currentTasks
          .map((task) => task.id)
          .where((id) => !backupTaskIds.contains(id))
          .toSet();
      final reconciledTasks = ArvinBackupManager.reconcileTasksById(
        current: currentTasks,
        backup: candidate.tasks,
      );
      final reconciledProjects = candidate.hasProjects
          ? ArvinBackupManager.reconcileProjectsById(
              current: previousProjects,
              backup: candidate.projects,
              localOnlyTaskIds: localOnlyTaskIds,
            )
          : previousProjects;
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
      await widget.restoreStageHook?.call('pipeline:apply-start');
      await runRestoreWithRollback<void>(
        recoveryBackup: emergencyBackup,
        apply: () async {
          if (candidate.hasCenters) {
            await _centerStore.upsert(reconciledCenters);
          }
          await widget.restoreStageHook?.call('centers');
          // Restore graph endpoints and edges before Tasks: TaskStore validates
          // Center↔Project↔Category paths and SQL enforces their foreign keys.
          await _taskStore.mergeCategoryRecords(
            candidate.categoryRecords ?? const <TaskCategoryOption>[],
          );
          await widget.restoreStageHook?.call('category-records');
          if (candidate.hasProjects) {
            await _projectStore.upsert(
              reconciledProjects.map(
                (project) => project.copyWith(itemIdsSpecified: false),
              ),
            );
          }
          await widget.restoreStageHook?.call('project-records');
          if (candidate.projectCategoryLinks != null) {
            await _projectCategoryStore.mergeLinks(candidate.projectCategoryLinks!);
          }
          await widget.restoreStageHook?.call('project-category-links');
          if (candidate.centerProjectLinks != null) {
            await _centerStore.mergeProjectLinks(candidate.centerProjectLinks!);
          }
          await widget.restoreStageHook?.call('center-project-links');
          await widget.restoreStageHook?.call('projects');
          await widget.replaceTasks(
            reconciledTasks.map((task) => task.toJson()).toList(growable: false),
          );
          await widget.restoreStageHook?.call('tasks');
          // Project membership references Task rows, so restore it only after
          // canonical Tasks exist. This also removes obsolete membership edges.
          if (candidate.hasProjects) {
            await _projectStore.replaceAll(reconciledProjects);
          }
          await widget.restoreStageHook?.call('project-membership');
          await _calendarLinkStore.restoreForTasks(
            restoredTaskIds: reconciledTasks.map((task) => task.id),
            backupLinks: candidate.calendarLinks ?? const [],
            currentLinks: previousCalendarLinks!,
          );
          await widget.restoreStageHook?.call('calendar-links');
          if (candidate.settings != null) {
            final mergedSettings = AppSettingsService.mergePortableJson(
              current: previousSettings!,
              incoming: candidate.settings!,
            );
            await settingsService.restorePortableJson(mergedSettings);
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
          }
          await widget.restoreStageHook?.call('settings');
          // Rebuild alarms after restored Task data and settings are both durable.
          try {
            await AndroidFollowUpReminderScheduler().reschedule();
          } catch (_) {
            // The next lifecycle/scheduler pass can retry from canonical storage.
          }
          // TaskStore commits both catalogs together; they are applied last.
          await _taskStore.mergeCatalogs(
            categories: candidate.categoryRecords == null
                ? candidate.categories ?? const <String>[]
                : const <String>[],
            tags: candidate.tags ?? const <String>[],
          );
          await widget.restoreStageHook?.call('catalogs');
          if (candidate.hasPeople) {
            await _taskStore.savePeopleDirectory(reconciledPeople);
          }
          if (candidate.hasPersonDirectoryExclusions) {
            await _taskStore.restorePeopleDirectoryExclusions(
              reconciledPeopleExclusions,
            );
          }
          await widget.restoreStageHook?.call('people-directory-exclusions');
          await widget.restoreStageHook?.call('people-directory');
        },
        rollback: () async {
          // Remove all Project↔Task edges before deleting imported Task rows.
          // Otherwise project_items can retain FKs to Tasks absent from the
          // pre-restore snapshot and make the rollback itself fail.
          final currentProjects = await _projectStore.load();
          await _projectStore.upsert(
            currentProjects.map(
              (project) => project.copyWith(
                itemIds: const <String>[],
                itemIdsSpecified: true,
              ),
            ),
          );
          await widget.replaceTasks(previousTasks!);
          if(previousCenters!=null&&previousCenterProjectLinks!=null) await _centerStore.restoreGraph(centers:previousCenters,projectLinks:previousCenterProjectLinks);
          // Remove imported edges before deleting any imported Project
          // endpoints; ProjectStore correctly blocks deletion while referenced.
          await _projectCategoryStore.replaceAllLinks(previousProjectCategoryLinks!);
          await _projectStore.replaceAll(previousProjects!);
          await _taskStore.restoreCategoryRecords(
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
          await _calendarLinkStore.save(previousCalendarLinks!);
          await settingsService.restorePortableJson(previousSettings!);
          // Restore the pre-restore alarm plan only after Tasks and settings roll back.
          try {
            await AndroidFollowUpReminderScheduler().reschedule();
          } catch (_) {
            // The next lifecycle/scheduler pass can retry from canonical storage.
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
              await _taskStore.deleteCategoryCatalog(category);
            }
          }
          for (final tag in (candidate.tags ?? const <String>[])
              .map((value) => value.trim()).toSet()) {
            if (!previousTags!.contains(tag)) {
              await _taskStore.deleteTagCatalog(tag);
            }
          }
          await _taskStore.savePeopleDirectory(previousPeople!);
          await _taskStore.restorePeopleDirectoryExclusions(
            previousPeopleExclusions ?? const <Map<String, String>>[],
          );
        },
      );
      if (mounted) {
        _message(
          'بازیابی انجام شد: اطلاعات هم‌شناسه به‌روز شد، موارد پشتیبان اضافه شد و اطلاعات فقط-محلی حفظ شد${candidate.settings == null ? '؛ تنظیمات فعلی حفظ شدند' : '؛ تنظیمات موجود در پشتیبان اعمال شدند'}${candidate.calendarLinks == null ? '؛ پیوندهای فعلی تقویم حفظ شدند' : '؛ پیوندهای تقویم ادغام شدند'}${candidate.hasPeople ? '؛ فهرست افراد بازیابی شد' : '؛ فهرست افراد فعلی حفظ شد'}',
        );
      }
    } catch (error) {
      if (mounted) {
        if (error is RestoreExecutionFailure) {
          _message(
            error.rolledBack
                ? 'بازیابی کامل نشد؛ اطلاعات قبلی به حالت پیشین بازگردانده شد.'
                : 'بازیابی کامل نشد و بازگردانی خودکار هم کامل نشد؛ فایل پشتیبان اضطراری را نگه دارید و از همین صفحه بازیابی کنید: ${error.recoveryBackup}',
          );
        } else {
          _message(
            passphrase == null
                ? 'بازیابی از فایل پشتیبان انجام نشد؛ اطلاعات قبلی دست‌نخورده باقی ماند.'
                : 'بازیابی رمزگذاری‌شده انجام نشد؛ رمز نادرست است یا فایل معتبر نیست',
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
        widget.onRestoreComplete?.call();
      }
    }
  }

  Future<void> _restoreEncrypted() async {
    final passphrase = await _requestRestorePassphrase();
    if (passphrase == null || !mounted) return;
    await _restore(passphrase: passphrase);
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('پشتیبان‌گیری و بازیابی')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: const Text('پوشه پشتیبان'),
              subtitle: Text(
                directoryLoading
                    ? 'در حال بارگذاری پوشه...'
                    : directoryLoadError ??
                        (directory == null ? 'انتخاب نشده است' : 'پوشه انتخاب شده است'),
              ),
              trailing: const Icon(Icons.chevron_left),
              onTap: busy || directoryLoading ? null : _chooseDirectory,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              key: const Key('backup_encryption_toggle'),
              secondary: const Icon(Icons.lock_outline),
              value: encryptBackup,
              onChanged: busy
                  ? null
                  : (value) => setState(() => encryptBackup = value),
              title: const Text('رمزگذاری پشتیبان'),
              subtitle: const Text(
                'اختیاری؛ رمز فقط برای همین عملیات استفاده می‌شود و ذخیره نمی‌شود.',
              ),
            ),
          ),
          if (!encryptBackup) ...[
            const SizedBox(height: 8),
            Card(
              key: const Key('plaintext_backup_warning'),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Icon(Icons.warning_amber_rounded),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'هشدار امنیتی: فایل پشتیبان در این حالت به‌صورت Plaintext (متنِ بدون رمزگذاری) ذخیره می‌شود و هر فردی که به فایل دسترسی داشته باشد ممکن است محتوای آن را بخواند. برای محافظت از فایل، رمزگذاری را فعال کنید.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (encryptBackup) ...[
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Icon(Icons.warning_amber_rounded),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'رمز را در جای امن نگه دارید. بدون آن، بازیابی فایل رمزگذاری‌شده ممکن نیست.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('create_backup_button'),
            onPressed: busy || directoryLoading ? null : _backup,
            icon: Icon(encryptBackup ? Icons.lock : Icons.backup_outlined),
            label: Text(
              encryptBackup ? 'ایجاد پشتیبان رمزگذاری‌شده' : 'ایجاد پشتیبان',
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('restore_plain_backup_button'),
            onPressed: busy ? null : _restore,
            icon: const Icon(Icons.restore),
            label: const Text('بازیابی از فایل پشتیبان'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('restore_encrypted_backup_button'),
            onPressed: busy ? null : _restoreEncrypted,
            icon: const Icon(Icons.lock_open_outlined),
            label: const Text('بازیابی فایل رمزگذاری‌شده'),
          ),
          if (busy) ...[
            const SizedBox(height: 20),
            const Center(child: CircularProgressIndicator()),
          ],
          const SizedBox(height: 20),
          const Text(
            'فایل پشتیبان قابل انتقال به گوشی دیگر است. برای فایل رمزگذاری‌شده، رمز فقط نزد شماست و آروین آن را ذخیره نمی‌کند.',
          ),
        ],
      ),
    );
  }
}
