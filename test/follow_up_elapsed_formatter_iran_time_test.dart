import 'package:arvin/services/follow_up_elapsed_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FollowUp elapsed Iran wall-clock normalization', () {
    const formatter = FollowUpElapsedFormatter();

    test('UTC event timestamp is compared after conversion to Iran time', () {
      final event = DateTime.utc(2026, 9, 2, 22, 0);
      final now = DateTime(2026, 9, 3, 2, 30);

      expect(
        formatter.since(event, now: now),
        '۱ ساعت از آخرین پیگیری گذشته',
      );
    });

    test('interval normalizes both stored UTC timestamps to Iran time', () {
      final older = DateTime.utc(2026, 9, 2, 21, 0);
      final newer = DateTime.utc(2026, 9, 2, 22, 0);

      expect(formatter.interval(newer, older), '۱ ساعت');
    });
  });
}
