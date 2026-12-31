import 'calendar_sync_plan_service.dart';
import 'task_store.dart';

/// Canonical SQLite adapter for provider-link metadata used by idempotent sync.
/// The former SharedPreferences key is read only by G1 v11 migration.
class ExternalCalendarLinkStore {
  ExternalCalendarLinkStore({TaskStore? taskStore})
      : _taskStore = taskStore ?? TaskStore();

  static const String legacyPreferencesKey = 'arvin.calendar.externalLinks';

  final TaskStore _taskStore;

  Future<List<ExternalCalendarEventLink>> load() =>
      _taskStore.loadExternalCalendarLinks();

  Future<bool> hasImportedEvent(String reminderId) async {
    final normalized = reminderId.trim();
    if (normalized.isEmpty) return false;
    return (await load()).any(
      (link) =>
          link.reminderId == normalized &&
          link.lastSyncedFingerprint.startsWith('imported-task:'),
    );
  }

  Future<bool> registerImportedEvent({
    required String reminderId,
    required String calendarId,
    required String instanceId,
    required String taskId,
  }) async {
    final normalizedReminderId = reminderId.trim();
    final normalizedCalendarId = calendarId.trim();
    final normalizedInstanceId = instanceId.trim();
    final normalizedTaskId = taskId.trim();
    if (normalizedReminderId.isEmpty ||
        normalizedCalendarId.isEmpty ||
        normalizedInstanceId.isEmpty ||
        normalizedTaskId.isEmpty) {
      throw ArgumentError('Imported event identity and Task id must not be empty.');
    }
    final existing = await load();
    if (existing.any((link) => link.reminderId == normalizedReminderId)) {
      return false;
    }
    await save([
      ...existing,
      ExternalCalendarEventLink(
        reminderId: normalizedReminderId,
        calendarId: normalizedCalendarId,
        eventId: normalizedInstanceId,
        lastSyncedFingerprint: 'imported-task:$normalizedTaskId',
      ),
    ]);
    return true;
  }

  Future<void> removeByReminderIds(Iterable<String> reminderIds) async {
    final ids = reminderIds.map((id) => id.trim()).where((id) => id.isNotEmpty).toSet();
    if (ids.isEmpty) return;
    final existing = await load();
    await save(existing.where((link) => !ids.contains(link.reminderId)));
  }

  Future<void> restoreForTasks({
    required Iterable<String> restoredTaskIds,
    Iterable<ExternalCalendarEventLink> backupLinks =
        const <ExternalCalendarEventLink>[],
    Iterable<ExternalCalendarEventLink>? currentLinks,
  }) async {
    final taskIds = restoredTaskIds.map((id) => id.trim()).where((id) => id.isNotEmpty).toSet();
    final merged = <String, ExternalCalendarEventLink>{};
    bool belongsToRestoredTask(ExternalCalendarEventLink link) {
      var taskId = calendarTaskIdForReminderId(link.reminderId);
      if (taskId == null && link.lastSyncedFingerprint.startsWith('imported-task:')) {
        taskId = link.lastSyncedFingerprint.substring('imported-task:'.length);
      }
      return taskId != null && taskIds.contains(taskId);
    }
    final existingLinks = currentLinks ?? await load();
    for (final link in existingLinks) {
      if (belongsToRestoredTask(link)) merged.putIfAbsent(link.reminderId, () => link);
    }
    for (final link in backupLinks) {
      if (belongsToRestoredTask(link)) merged.putIfAbsent(link.reminderId, () => link);
    }
    await save(merged.values);
  }

  Future<void> save(Iterable<ExternalCalendarEventLink> links) =>
      _taskStore.saveExternalCalendarLinks(links);
}
