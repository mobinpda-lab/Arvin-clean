import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'calendar_sync_plan_service.dart';
import 'prayer_completion_projection.dart';
import '../models/task_date_time_codec.dart';

/// One-time migration of domain records that historically lived in
/// SharedPreferences into the canonical G1 SQLite database.
class G1DomainDataV11Migration {
  const G1DomainDataV11Migration();

  static const int targetSchemaVersion = 11;
  static const String markerKey = 'domain_data_v11_migrated';
  static const String externalCalendarLinksKey = 'arvin.calendar.externalLinks';
  static const String prayerCompletionsKey = 'arvin.prayer_completion.v1';

  static Future<void> createSchema(QueryExecutor executor) async {
    await executor.runCustom('''
      CREATE TABLE IF NOT EXISTS external_calendar_links (
        reminder_id TEXT NOT NULL PRIMARY KEY,
        calendar_id TEXT NOT NULL,
        event_id TEXT NOT NULL,
        last_synced_fingerprint TEXT NOT NULL
      )
    ''');
    await executor.runCustom('''
      CREATE TABLE IF NOT EXISTS prayer_completions (
        day TEXT NOT NULL,
        prayer_id TEXT NOT NULL,
        status TEXT NOT NULL CHECK(status IN ('completed', 'notCompleted')),
        updated_at TEXT NOT NULL,
        PRIMARY KEY (day, prayer_id)
      )
    ''');
  }

  static Future<void> migrateLegacyPreferences(QueryExecutor executor) async {
    final marker = await executor.runSelect(
      'SELECT value FROM arvin_storage_meta WHERE key = ?',
      const [markerKey],
    );
    if (marker.isNotEmpty && marker.single['value'] == '$targetSchemaVersion') {
      return;
    }
    final preferences = await SharedPreferences.getInstance();
    final rawLinks = preferences.getString(externalCalendarLinksKey);
    final rawPrayerRecords = preferences.getString(prayerCompletionsKey);
    final links = _decodeLegacyLinks(rawLinks);
    final prayerRecords = _decodeLegacyPrayerRecords(rawPrayerRecords);

    await executor.runCustom('BEGIN');
    try {
      for (final link in links) {
        await executor.runInsert(
          '''INSERT INTO external_calendar_links
             (reminder_id, calendar_id, event_id, last_synced_fingerprint)
             VALUES (?, ?, ?, ?)
             ON CONFLICT(reminder_id) DO NOTHING''',
          <Object?>[link.reminderId, link.calendarId, link.eventId, link.lastSyncedFingerprint],
        );
      }
      for (final record in const PrayerCompletionProjection().latestRecords(prayerRecords)) {
        await executor.runInsert(
          '''INSERT INTO prayer_completions (day, prayer_id, status, updated_at)
             VALUES (?, ?, ?, ?)
             ON CONFLICT(day, prayer_id) DO UPDATE SET
               status = excluded.status,
               updated_at = excluded.updated_at
             WHERE excluded.updated_at >= prayer_completions.updated_at''',
          <Object?>[
            TaskDateTimeCodec.dateOnly(record.localDay, preserveDate: true),
            record.prayerId,
            record.status.name,
            record.updatedAt.toUtc().toIso8601String(),
          ],
        );
      }
      await executor.runInsert(
        '''INSERT INTO arvin_storage_meta (key, value) VALUES (?, ?)
           ON CONFLICT(key) DO UPDATE SET value = excluded.value''',
        <Object?>[markerKey, '$targetSchemaVersion'],
      );
      await executor.runCustom('COMMIT');
    } catch (_) {
      try { await executor.runCustom('ROLLBACK'); } catch (_) {}
      rethrow;
    }
    if (rawLinks != null) await preferences.remove(externalCalendarLinksKey);
    if (rawPrayerRecords != null) await preferences.remove(prayerCompletionsKey);
  }

  static List<ExternalCalendarEventLink> _decodeLegacyLinks(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) throw const FormatException('Legacy external Calendar links are invalid.');
    final result = <ExternalCalendarEventLink>[];
    for (var index = 0; index < decoded.length; index++) {
      final item = decoded[index];
      if (item is! Map) throw FormatException('Legacy external Calendar link $index is invalid.');
      final value = Map<String, Object?>.from(item);
      try {
        result.add(ExternalCalendarEventLink(
          reminderId: value['reminderId'] as String? ?? '',
          calendarId: value['calendarId'] as String? ?? '',
          eventId: value['eventId'] as String? ?? '',
          lastSyncedFingerprint: value['lastSyncedFingerprint'] as String? ?? '',
        ));
      } on ArgumentError {
        throw FormatException('Legacy external Calendar link $index is incomplete.');
      }
    }
    return result;
  }

  static List<PrayerCompletionRecord> _decodeLegacyPrayerRecords(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) throw const FormatException('Legacy prayer completion payload is invalid.');
    final result = <PrayerCompletionRecord>[];
    for (var index = 0; index < decoded.length; index++) {
      final item = decoded[index];
      if (item is! Map) throw FormatException('Legacy prayer completion $index is invalid.');
      final value = Map<String, Object?>.from(item);
      final prayerId = value['prayerId'];
      final day = DateTime.tryParse(value['day']?.toString() ?? '');
      final updatedAt = DateTime.tryParse(value['updatedAt']?.toString() ?? '');
      final statusName = value['status']?.toString();
      PrayerCompletionStatus? status;
      for (final candidate in PrayerCompletionStatus.values) {
        if (candidate.name == statusName) { status = candidate; break; }
      }
      if (prayerId is! String || prayerId.trim().isEmpty || day == null ||
          updatedAt == null || status == null) {
        throw FormatException('Legacy prayer completion $index is incomplete.');
      }
      result.add(PrayerCompletionRecord(
        day: DateTime(day.year, day.month, day.day),
        prayerId: prayerId.trim(),
        status: status,
        updatedAt: updatedAt,
      ));
    }
    return const PrayerCompletionProjection().latestRecords(result);
  }
}
