import 'package:arvin/services/calendar_sync_plan_service.dart';
import 'package:arvin/services/external_calendar_link_store.dart';
import 'package:arvin/services/task_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await TaskStore.resetTestDatabase();
  });

  tearDown(() async {
    await TaskStore.resetTestDatabase();
  });

  ExternalCalendarEventLink link(String reminderId, String taskId) =>
      ExternalCalendarEventLink(
        reminderId: reminderId,
        calendarId: 'calendar-$taskId',
        eventId: 'event-$taskId',
        lastSyncedFingerprint: 'imported-task:$taskId',
      );

  test('stores and reloads provider links through canonical SQLite', () async {
    final store = ExternalCalendarLinkStore();
    final expected = [
      link('task-reminder:task-a', 'task-a'),
      link('task-reminder:task-b', 'task-b'),
    ];
    await store.save(expected);
    final reloaded = await ExternalCalendarLinkStore().load();
    expect(reloaded, hasLength(2));
    expect(reloaded.map((item) => item.reminderId),
        ['task-reminder:task-a', 'task-reminder:task-b']);
    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getString(ExternalCalendarLinkStore.legacyPreferencesKey),
      isNull,
    );
    final rows = await TaskStore.sharedTestExecutor.runSelect(
      'SELECT reminder_id FROM external_calendar_links ORDER BY reminder_id',
      const [],
    );
    expect(rows, hasLength(2));
  });

  test('import registration is idempotent by provider instance identity', () async {
    final store = ExternalCalendarLinkStore();
    final first = await store.registerImportedEvent(
      reminderId: 'external-calendar:calendar-a:event-a',
      calendarId: 'calendar-a',
      instanceId: 'event-a',
      taskId: 'task-a',
    );
    final duplicate = await store.registerImportedEvent(
      reminderId: 'external-calendar:calendar-a:event-a',
      calendarId: 'calendar-a',
      instanceId: 'event-a',
      taskId: 'task-a',
    );
    expect(first, isTrue);
    expect(duplicate, isFalse);
    expect(
      await store.hasImportedEvent('external-calendar:calendar-a:event-a'),
      isTrue,
    );
  });

  test('restore keeps local provider identity and detaches links for absent Tasks',
      () async {
    final store = ExternalCalendarLinkStore();
    final local = link('task-reminder:task-a', 'task-a');
    await store.save([
      local,
      link('task-reminder:task-removed', 'task-removed'),
    ]);
    await store.restoreForTasks(
      restoredTaskIds: const ['task-a'],
      backupLinks: [
        ExternalCalendarEventLink(
          reminderId: 'task-reminder:task-a',
          calendarId: 'older-calendar',
          eventId: 'older-event',
          lastSyncedFingerprint: 'older-fingerprint',
        ),
      ],
    );
    final restored = await store.load();
    expect(restored, hasLength(1));
    expect(restored.single.calendarId, local.calendarId);
    expect(restored.single.eventId, local.eventId);
  });
}
