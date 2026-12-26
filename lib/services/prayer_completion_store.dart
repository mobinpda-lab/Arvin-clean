import 'dart:convert';

import 'prayer_completion_projection.dart';
import '../models/task_date_time_codec.dart';
import 'task_store.dart';

/// Canonical SQLite adapter for user-owned prayer completion state.
/// Calculated prayer times remain read-only official Calendar data.
class PrayerCompletionStore {
  const PrayerCompletionStore();

  static const String legacyKey = 'arvin.prayer_completion.v1';

  TaskStore get _taskStore => TaskStore();

  Future<List<PrayerCompletionRecord>> load() =>
      _taskStore.loadPrayerCompletionRecords();

  Future<void> setStatus({
    required DateTime day,
    required String prayerId,
    required PrayerCompletionStatus status,
    DateTime? updatedAt,
  }) =>
      _taskStore.upsertPrayerCompletionRecord(
        PrayerCompletionRecord(
          day: DateTime(day.year, day.month, day.day),
          prayerId: prayerId,
          status: status,
          updatedAt: updatedAt ?? DateTime.now(),
        ),
      );

  Future<void> replaceAll(Iterable<PrayerCompletionRecord> records) =>
      _taskStore.replacePrayerCompletionRecords(records);

  Future<void> mergeRecords(Iterable<PrayerCompletionRecord> incoming) async {
    final existing = await load();
    await replaceAll([...existing, ...incoming]);
  }

  String encode(Iterable<PrayerCompletionRecord> records) => jsonEncode([
        for (final record in const PrayerCompletionProjection().latestRecords(records))
          {
            'day': TaskDateTimeCodec.dateOnly(record.localDay, preserveDate: true),
            'prayerId': record.prayerId,
            'status': record.status.name,
            'updatedAt': record.updatedAt.toUtc().toIso8601String(),
          },
      ]);

  List<PrayerCompletionRecord> decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final payload = jsonDecode(raw);
      if (payload is! List) return const [];
      final records = <PrayerCompletionRecord>[];
      for (final item in payload) {
        if (item is! Map) continue;
        final prayerId = item['prayerId'];
        final day = DateTime.tryParse(item['day']?.toString() ?? '');
        final updatedAt = DateTime.tryParse(item['updatedAt']?.toString() ?? '');
        final statusName = item['status']?.toString();
        PrayerCompletionStatus? status;
        for (final value in PrayerCompletionStatus.values) {
          if (value.name == statusName) {
            status = value;
            break;
          }
        }
        if (prayerId is! String || prayerId.trim().isEmpty ||
            day == null || updatedAt == null || status == null) {
          continue;
        }
        records.add(PrayerCompletionRecord(
          day: DateTime(day.year, day.month, day.day),
          prayerId: prayerId.trim(),
          status: status,
          updatedAt: updatedAt,
        ));
      }
      return const PrayerCompletionProjection().latestRecords(records);
    } catch (_) {
      return const [];
    }
  }
}
