import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('main restore rebuilds reminder alarms after applying restored settings', () async {
    final source = await File('lib/main.dart').readAsString();
    final settingsRestore = source.indexOf('restorePortableJson(mergedSettings)');
    expect(settingsRestore, isNonNegative);

    final settingsStage = source.indexOf(
      "restoreStageHook?.call('settings')",
      settingsRestore,
    );
    final reschedule = source.indexOf(
      'AndroidFollowUpReminderScheduler().reschedule()',
      settingsStage,
    );

    expect(settingsStage, greaterThan(settingsRestore));
    expect(
      reschedule,
      greaterThan(settingsStage),
      reason: 'the scheduler must read the restored all-day reminder time',
    );
  });

  test('both restore surfaces reschedule after settings and after rollback', () async {
    for (final path in ['lib/main.dart', 'lib/backup_page.dart']) {
      final source = await File(path).readAsString();

      final applySettings = source.indexOf('restorePortableJson(mergedSettings)');
      expect(applySettings, isNonNegative, reason: path);
      final applySchedule = source.indexOf(
        'AndroidFollowUpReminderScheduler().reschedule()',
        applySettings,
      );
      expect(applySchedule, greaterThan(applySettings), reason: path);

      final rollbackSettings = source.indexOf('restorePortableJson(previousSettings!)');
      expect(rollbackSettings, isNonNegative, reason: path);
      final rollbackSchedule = source.indexOf(
        'AndroidFollowUpReminderScheduler().reschedule()',
        rollbackSettings,
      );
      expect(rollbackSchedule, greaterThan(rollbackSettings), reason: path);
    }
  });
}
