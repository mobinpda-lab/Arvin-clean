import 'backup_notification_service.dart';
import 'backup_schedule.dart';
import 'backup_service.dart';
import 'services/app_settings_service.dart';
import 'services/daily_content_preferences_service.dart';
import 'services/external_calendar_link_store.dart';
import 'services/project_plan_codec.dart';
import 'services/project_store.dart';
import 'services/project_category_store.dart';
import 'services/task_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BackupBackgroundRunner {
  const BackupBackgroundRunner({
    ArvinBackupService? backupService,
    BackupNotificationSink? notificationSink,
    TaskStore? taskStore,
    ProjectStore? projectStore,
    ProjectCategoryStore? projectCategoryStore,
    AppSettingsService? settingsService,
  })  : _backupService = backupService,
        _notificationSink = notificationSink,
        _taskStore = taskStore,
        _projectStore = projectStore,
        _projectCategoryStore = projectCategoryStore,
        _settingsService = settingsService;

  final ArvinBackupService? _backupService;
  final BackupNotificationSink? _notificationSink;
  final TaskStore? _taskStore;
  final ProjectStore? _projectStore;
  final ProjectCategoryStore? _projectCategoryStore;
  final AppSettingsService? _settingsService;

  static const String directoryUriKey = 'arvin.backup.directoryUri';
  static const String _legacyPayloadKey = 'arvin.backup.payload';

  static Future<void> saveConfiguration({
    required String directoryUri,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    // Older versions persisted a duplicate, potentially stale task snapshot.
    // The background runner always reads the canonical SQLite stores instead.
    await prefs.remove(_legacyPayloadKey);
    await prefs.setString(directoryUriKey, directoryUri);
  }

  static Future<void> clearConfiguration() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(directoryUriKey);
    await prefs.remove(_legacyPayloadKey);
  }

  Future<BackupNotificationSink> _notifications() async =>
      _notificationSink ?? BackupNotificationService();

  Future<void> _notifyFailure(String message) async {
    try {
      await (await _notifications()).showFailure(message);
    } catch (_) {}
  }

  Future<bool> run() async {
    final prefs = await SharedPreferences.getInstance();

    try {
      // Remove the obsolete plaintext snapshot even when no schedule is active.
      await prefs.remove(_legacyPayloadKey);
      final directoryUri = prefs.getString(directoryUriKey);
      if (directoryUri == null || directoryUri.isEmpty) return false;

      final taskStore = _taskStore ?? TaskStore();
      final projectStore = _projectStore ?? ProjectStore();
      final projectCategoryStore = _projectCategoryStore ?? ProjectCategoryStore();
      final settingsService = _settingsService ?? AppSettingsService();
      final tasks = await taskStore.load();
      final projects = await projectStore.load();
      final settings = await settingsService.load();
      final schedule = await BackupSchedule.load();
      final dailyContentService = DailyContentPreferencesService();
      final dailyContent = await dailyContentService.load();
      final calendarLinks = await ExternalCalendarLinkStore().load();
      final categories = await taskStore.loadCategories();
      final categoryRecords = await taskStore.loadCategoryOptions(includeArchived: true);
      final projectCategoryLinks = await projectCategoryStore.loadAllLinks();
      final tags = await taskStore.loadTags();
      final codec = const ProjectPlanCodec();
      final payload = <String, dynamic>{
        'tasks': tasks.map((task) => task.toJson()).toList(growable: false),
        'projects': projects.map(codec.encode).toList(growable: false),
        'settings': <String, dynamic>{
          ...settingsService.toPortableJson(settings),
          'backupSchedule': schedule.toPortableJson(),
          'dailyContentPreferences':
              dailyContentService.toPortableJson(dailyContent),
        },
        'calendarLinks': calendarLinks.map((link) => link.toJson()).toList(
              growable: false,
            ),
        'categories': categories,
        'categoryRecords': categoryRecords.map((category) => <String, dynamic>{
          'id': category.id,
          'name': category.name,
          'legacyName': category.legacyName ?? category.name,
          'isArchived': category.isArchived,
        }).toList(growable: false),
        'projectCategoryLinks': projectCategoryLinks.map((link) => link.toJson()).toList(growable: false),
        'tags': tags,
      };

      final service = _backupService ?? ArvinBackupService();
      final fileName = service.createBackupFileName(DateTime.now());
      await service.writeBackup(
        directoryUri: directoryUri,
        payload: payload,
        fileName: fileName,
      );

      try {
        await (await _notifications()).showSuccess(fileName);
      } catch (_) {}
      return true;
    } catch (error) {
      await _notifyFailure('پشتیبان‌گیری انجام نشد: $error');
      return false;
    }
  }
}
