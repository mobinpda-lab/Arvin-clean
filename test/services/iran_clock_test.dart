import 'package:flutter_test/flutter_test.dart';

import 'package:arvin/services/iran_clock.dart';

void main() {
  test('IranClock uses the fixed Iran UTC+03:30 offset', () {
    final now = DateTime.now().toUtc();
    final iran = IranClock.now();

    expect(iran.isUtc, isTrue);
    expect(iran.difference(now).inMilliseconds, IranClock.utcOffset.inMilliseconds);
    expect(IranClock.utcOffset, const Duration(hours: 3, minutes: 30));
  });

  test('Iran wall-clock scheduling converts to the matching device-local instant', () {
    final utcInstant = DateTime.utc(2026, 12, 23, 16, 10);
    final iranWallClock = IranClock.wallClockFromUtc(utcInstant);

    expect(iranWallClock.isUtc, isFalse);
    expect(iranWallClock.year, 2026);
    expect(iranWallClock.month, 12);
    expect(iranWallClock.day, 23);
    expect(iranWallClock.hour, 19);
    expect(iranWallClock.minute, 40);
    expect(
      IranClock.toDeviceLocalInstant(iranWallClock).toUtc(),
      utcInstant,
    );
  });
}
