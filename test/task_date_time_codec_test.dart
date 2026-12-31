import 'package:arvin/models/task_date_time_codec.dart';
import 'package:arvin/services/iran_clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TaskDateTimeCodec Iran wall-clock contract', () {
    test('UTC timed values normalize to fixed Iran wall-clock fields', () {
      final utc = DateTime.utc(2026, 9, 2, 22, 0);

      expect(IranClock.wallClockFromStored(utc), DateTime(2026, 9, 3, 1, 30));
      expect(TaskDateTimeCodec.dateOnly(utc), '2026-09-03');
      expect(TaskDateTimeCodec.clockTime(utc), '01:30');
    });

    test('canonical date-only string plus clock remains Iran wall time', () {
      final decoded = TaskDateTimeCodec.decode(
        '2026-09-02',
        '08:45',
        hasSeparateTime: true,
      );

      expect(decoded, DateTime(2026, 9, 2, 8, 45));
      expect(decoded!.isUtc, isFalse);
    });

    test('canonical date-only string is parsed as calendar fields', () {
      final decoded = TaskDateTimeCodec.decode(
        '2026-09-02',
        null,
        hasSeparateTime: true,
      );

      expect(decoded, DateTime(2026, 9, 2));
      expect(decoded!.isUtc, isFalse);
    });

    test('legacy UTC timestamp converts to Iran wall time', () {
      final decoded = TaskDateTimeCodec.decode(
        '2026-09-02T22:00:00.000Z',
        null,
        hasSeparateTime: false,
      );

      expect(decoded, DateTime(2026, 9, 3, 1, 30));
    });

    test('legacy all-day UTC value preserves its stored calendar date', () {
      final decoded = TaskDateTimeCodec.decode(
        '2026-09-02T22:00:00.000Z',
        null,
        hasSeparateTime: false,
        legacyAllDay: true,
      );

      expect(decoded, DateTime(2026, 9, 2));
    });

    test('preserveDate keeps all-day date fields while timed values convert', () {
      final utc = DateTime.utc(2026, 9, 2, 22, 0);

      expect(TaskDateTimeCodec.dateOnly(utc, preserveDate: true), '2026-09-02');
      expect(TaskDateTimeCodec.clockTime(utc), '01:30');
    });
  });
}
