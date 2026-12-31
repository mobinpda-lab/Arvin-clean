import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arvin/services/reminder_alarm_audio.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('arvin/reminder_alarm_audio');
  final calls = <String>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return true;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('starts the native looping alarm player', () async {
    await ReminderAlarmAudio.start();

    expect(calls, <String>['start']);
  });

  test('stops the native alarm player without touching reminder data', () async {
    await ReminderAlarmAudio.stop();

    expect(calls, <String>['stop']);
  });

  test('reports a native start failure instead of claiming the alarm is active',
      () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => false);

    await expectLater(
      ReminderAlarmAudio.start(),
      throwsA(isA<PlatformException>()),
    );
  });
}
