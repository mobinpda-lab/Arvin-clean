import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arvin/services/task_store.dart';

void main() {
  test('imports legacy domain preferences into SQLite once and removes source keys',
      () async {
    final executor = NativeDatabase.memory();
    addTearDown(executor.close);
    SharedPreferences.setMockInitialValues({
      'arvin.calendar.externalLinks': jsonEncode([
        {
          'reminderId': 'task-reminder:legacy-task',
          'calendarId': 'calendar-legacy',
          'eventId': 'event-legacy',
          'lastSyncedFingerprint': 'sha256:legacy',
        },
      ]),
      'arvin.prayer_completion.v1': jsonEncode([
        {
          'day': '2026-09-15T00:00:00.000',
          'prayerId': 'prayer-tehran-2026-09-15-fajr',
          'status': 'completed',
          'updatedAt': '2026-09-15T06:00:00.000',
        },
      ]),
    });

    final store = TaskStore(executor: executor);
    await store.load();
    final links = await store.loadExternalCalendarLinks();
    final prayers = await store.loadPrayerCompletionRecords();
    expect(links, hasLength(1));
    expect(links.single.reminderId, 'task-reminder:legacy-task');
    expect(prayers, hasLength(1));
    expect(prayers.single.status.name, 'completed');

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('arvin.calendar.externalLinks'), isNull);
    expect(preferences.getString('arvin.prayer_completion.v1'), isNull);

    await store.load();
    expect(await store.loadExternalCalendarLinks(), hasLength(1));
    expect(await store.loadPrayerCompletionRecords(), hasLength(1));
  });
}
