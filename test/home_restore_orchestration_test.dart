import 'dart:async';

import 'package:arvin/backup_manager.dart';
import 'package:arvin/backup_schedule.dart';
import 'package:arvin/backup_service.dart';
import 'package:arvin/main.dart';
import 'package:arvin/models/goal_project.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/services/app_settings_service.dart';
import 'package:arvin/services/calendar_sync_plan_service.dart';
import 'package:arvin/services/external_calendar_link_store.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/services/task_storage_lock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/flutter_async_cleanup.dart';

class _HomeRestoreBackupService extends ArvinBackupService {
  _HomeRestoreBackupService(this.document, {this.onWriteComplete});

  final Map<String, dynamic> document;
  final Completer<void>? onWriteComplete;
  int writeCount = 0;
  int readCount = 0;

  @override
  String createBackupFileName(DateTime dateTime) => 'emergency-backup.json';

  @override
  Future<void> writeBackup({
    required String directoryUri,
    required Map<String, dynamic> payload,
    required String fileName,
    bool uploadToCloud = true,
    String? encryptionPassphrase,
  }) async {
    writeCount += 1;
    if (onWriteComplete != null && !onWriteComplete!.isCompleted) {
      onWriteComplete!.complete();
    }
  }

  @override
  Future<Map<String, dynamic>?> readBackup({String? passphrase}) async {
    readCount += 1;
    return document;
  }
}

Future<void> _pumpStableFrames(
  WidgetTester tester, {
  int frames = 10,
}) async {
  for (var index = 0; index < frames; index++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      ArvinBackupManager.directoryKey: 'content://arvin-backups',
    });
    await TaskStore.resetTestDatabase();
    await ProjectStore.resetTestDatabase();
  });

  tearDown(() async {
    await TaskStore.resetTestDatabase();
    await ProjectStore.resetTestDatabase();
    TaskStorageLock.resetWorkRunnerForTesting();
  });

  testWidgets(
    'Home restore rolls back Task, Project, calendar links and settings after a late failure',
    (tester) async {
      TaskStorageLock.setWorkRunnerForTesting(
        (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
      );
      addTearDown(TaskStorageLock.resetWorkRunnerForTesting);

      Future<T> storage<T>(Future<T> operation, String label) =>
          waitForRealAsync(
            tester,
            operation,
            timeout: const Duration(seconds: 30),
            operation: label,
          );

      final taskStore = TaskStore();
      await storage(taskStore.save([
        Task.fromJson(<String, dynamic>{
          'id': 'local-task',
          'title': 'کار محلی',
        }),
      ]), 'Seed local Task');
      await storage(ProjectStore().save([
        ProjectPlan(
          id: 'local-project',
          title: 'پروژه محلی',
          itemIds: const <String>[],
        ),
      ]), 'Seed local Project');
      final localLink = ExternalCalendarEventLink(
        reminderId: 'task-due:local-task',
        calendarId: 'local-calendar',
        eventId: 'local-event',
        lastSyncedFingerprint: 'local-fingerprint',
      );
      await storage(ExternalCalendarLinkStore().save([localLink]), 'Seed local Calendar link');
      await storage(taskStore.createCategory('دسته محلی'), 'Seed local Category');
      await storage(taskStore.createTag('برچسب محلی'), 'Seed local Tag');

      final settingsService = AppSettingsService();
      final settingsBefore = await storage(settingsService.load(), 'Read initial settings');
      final scheduleBefore = await storage(BackupSchedule.load(), 'Read initial backup schedule');
      final restoreFailureReached = Completer<void>();
      final rollbackCompleted = Completer<void>();
      final emergencyBackupWritten = Completer<void>();
      final rollbackEvidence =
          <String, Map<String, List<Map<String, Object?>>>>{};
      final backupService = _HomeRestoreBackupService(<String, dynamic>{
        'type': ArvinBackupService.backupType,
        'formatVersion': ArvinBackupService.backupFormatVersion,
        'tasks': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'restored-task',
            'title': 'کار بازیابی‌شده',
          },
        ],
        'projects': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'restored-project',
            'title': 'پروژه بازیابی‌شده',
            'colorValue': 0xFF4A4CAB,
            'isArchived': false,
            'itemIds': <String>[],
          },
        ],
        'calendarLinks': <Map<String, dynamic>>[
          <String, dynamic>{
            'reminderId': 'task-due:restored-task',
            'calendarId': 'restored-calendar',
            'eventId': 'restored-event',
            'lastSyncedFingerprint': 'restored-fingerprint',
          },
        ],
        'settings': <String, dynamic>{
          'themeMode': 'dark',
          'usePersianDate': false,
          'fontSize': 22.0,
          'backupSchedule': <String, dynamic>{
            'enabled': true,
            'hour': 6,
            'minute': 15,
            'frequency': 'daily',
          },
        },
        'categories': <String>['دسته بازیابی‌شده'],
        'tags': <String>['برچسب بازیابی‌شده'],
      }, onWriteComplete: emergencyBackupWritten);
      final manager = ArvinBackupManager(service: backupService);

      await tester.pumpWidget(
        MaterialApp(
          home: HomePage(
            backupManager: manager,
            restoreStageHook: (stage) async {
              if (stage == 'catalogs') {
                if (!restoreFailureReached.isCompleted) {
                  restoreFailureReached.complete();
                }
                throw StateError('injected after catalogs');
              }
              if (stage.startsWith('rollback:')) {
                rollbackEvidence[stage] =
                    await TaskStorageLock.synchronized(() async {
                  final executor = TaskStore.sharedTestExecutor;
                  return <String, List<Map<String, Object?>>>{
                    'categories': await executor.runSelect(
                      'SELECT id, name, legacy_name, is_archived FROM categories ORDER BY id',
                      const [],
                    ),
                    'legacyCategories': await executor.runSelect(
                      'SELECT name FROM taxonomy_categories ORDER BY name',
                      const [],
                    ),
                    'tasks': await executor.runSelect(
                      'SELECT id, category, category_id FROM tasks ORDER BY id',
                      const [],
                    ),
                  };
                });
                if (stage == 'rollback:reload' && !rollbackCompleted.isCompleted) {
                  rollbackCompleted.complete();
                }
              }
            },
          ),
        ),
      );
      await _pumpStableFrames(tester);

      await tester.tap(find.byKey(const ValueKey('primary-nav-more')));
      await _pumpStableFrames(tester);
      await tester.tap(find.text('پشتیبان‌گیری'));
      await _pumpStableFrames(tester);
      // Home's More → Backup menu uses its own Restore-from-file action;
      // it does not navigate to the standalone BackupPage widget.
      await tester.tap(find.text('Restore از فایل'));
      await waitForRealAsync(
        tester,
        emergencyBackupWritten.future,
        timeout: const Duration(seconds: 30),
        operation: 'Wait for Home restore emergency backup before confirmation',
      );
      await _pumpStableFrames(tester);

      expect(find.text('بازیابی اطلاعات'), findsOneWidget);
      final confirmRestore = find.widgetWithText(FilledButton, 'بازیابی');
      await tester.ensureVisible(confirmRestore);
      await tester.tap(confirmRestore);
      await waitForRealAsync(
        tester,
        restoreFailureReached.future,
        timeout: const Duration(seconds: 30),
        operation: 'Reach injected late restore failure',
      );
      await waitForRealAsync(
        tester,
        rollbackCompleted.future,
        timeout: const Duration(seconds: 30),
        operation: 'Wait for Home restore rollback completion',
      );
      await _pumpStableFrames(tester);

      expect(backupService.readCount, 1);
      expect(backupService.writeCount, 1);
      expect((await storage(taskStore.load(), 'Verify Task rollback')).map((task) => task.id), ['local-task']);
      expect(await storage(taskStore.loadCategories(), 'Verify local Category'), contains('دسته محلی'));
      expect(await storage(taskStore.loadCategories(), 'Verify removed restored Category'), isNot(contains('دسته بازیابی‌شده')));
      expect(
        rollbackEvidence.keys,
        containsAll(<String>[
          'rollback:category-records',
          'rollback:legacy-category-cleanup',
          'rollback:reload',
        ]),
      );
      for (final stage in <String>[
        'rollback:category-records',
        'rollback:legacy-category-cleanup',
        'rollback:reload',
      ]) {
        final rows = rollbackEvidence[stage]!['categories']!;
        expect(
          rows.map((row) => row['name']).toList(),
          <String>['دسته محلی'],
          reason: 'Direct SQLite Category rows after $stage must equal the pre-restore snapshot.',
        );
      }
      expect(await storage(taskStore.loadTags(), 'Verify local Tag'), contains('برچسب محلی'));
      expect(await storage(taskStore.loadTags(), 'Verify removed restored Tag'), isNot(contains('برچسب بازیابی‌شده')));
      expect(
        (await storage(ProjectStore().load(), 'Verify Project rollback')).map((project) => project.id),
        ['local-project'],
      );
      final restoredLinks = await storage(ExternalCalendarLinkStore().load(), 'Verify Calendar link rollback');
      expect(restoredLinks, hasLength(1));
      expect(restoredLinks.single.toJson(), localLink.toJson());
      expect((await storage(settingsService.load(), 'Verify settings rollback')).fontSize, settingsBefore.fontSize);
      final scheduleAfter = await storage(BackupSchedule.load(), 'Verify backup schedule rollback');
      expect(scheduleAfter.enabled, scheduleBefore.enabled);
      expect(scheduleAfter.hour, scheduleBefore.hour);
      expect(scheduleAfter.minute, scheduleBefore.minute);
      expect(scheduleAfter.frequency, scheduleBefore.frequency);
      expect(
        find.text('بازیابی کامل نشد؛ اطلاعات قبلی به حالت پیشین بازگردانده شد.'),
        findsOneWidget,
      );
    },
  );
}
