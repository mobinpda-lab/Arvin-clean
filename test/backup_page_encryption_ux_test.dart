import 'dart:async';
import 'package:arvin/backup_manager.dart';
import 'package:arvin/backup_page.dart';
import 'package:arvin/backup_service.dart';
import 'package:arvin/models/task.dart';
import 'package:arvin/models/goal_project.dart';
import 'package:arvin/services/project_store.dart';
import 'package:arvin/services/task_store.dart';
import 'package:arvin/services/task_storage_lock.dart';
import 'package:arvin/services/calendar_sync_plan_service.dart';
import 'package:arvin/services/external_calendar_link_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/flutter_async_cleanup.dart';

class _FixedDirectoryBackupManager extends ArvinBackupManager {
  _FixedDirectoryBackupManager({required super.service});

  @override
  Future<String?> getDirectory() async => 'content://arvin-backups';
}

class _FakeBackupService extends ArvinBackupService {
  int writeCount = 0;
  int writeAttemptCount = 0;
  Object? writeError;
  int readCount = 0;
  String? lastEncryptionPassphrase;
  String? lastReadPassphrase;
  Map<String, dynamic>? readResult;
  Map<String, dynamic>? lastPayload;
  Object? readError;

  @override
  String createBackupFileName(DateTime dateTime) => 'backup.json';

  @override
  Future<void> writeBackup({
    required String directoryUri,
    required Map<String, dynamic> payload,
    required String fileName,
    bool uploadToCloud = true,
    String? encryptionPassphrase,
  }) async {
    writeAttemptCount += 1;
    final error = writeError;
    if (error != null) throw error;
    writeCount += 1;
    lastPayload = payload;
    lastEncryptionPassphrase = encryptionPassphrase;
  }

  @override
  Future<Map<String, dynamic>?> readBackup({String? passphrase}) async {
    readCount += 1;
    lastReadPassphrase = passphrase;
    final error = readError;
    if (error != null) throw error;
    return readResult;
  }
}

Widget _app({
  required _FakeBackupService service,
  ArvinBackupManager? manager,
  Future<List<Map<String, dynamic>>> Function()? loadTasks,
  Future<void> Function(List<Map<String, dynamic>> tasks)? replaceTasks,
  Future<void> Function(String stage)? restoreStageHook,
  VoidCallback? onBackupComplete,
  VoidCallback? onRestoreComplete,
  VoidCallback? onDirectoryLoadComplete,
}) {
  return MaterialApp(
    home: BackupPage(
      manager: manager ?? ArvinBackupManager(service: service),
      loadTasks: loadTasks ??
          () async => <Map<String, dynamic>>[
                <String, dynamic>{'id': 'task-1', 'title': 'کار نمونه'},
              ],
      replaceTasks: replaceTasks ?? (_) async {},
      restoreStageHook: restoreStageHook,
      onBackupComplete: onBackupComplete,
      onRestoreComplete: onRestoreComplete,
      onDirectoryLoadComplete: onDirectoryLoadComplete,
    ),
  );
}

void _installStorageRunner(WidgetTester tester) {
  TaskStorageLock.setWorkRunnerForTesting(
    (work) => runFlutterAsyncWithCleanupHandshake(tester, work),
  );
  addTearDown(TaskStorageLock.resetWorkRunnerForTesting);
}

Future<void> _runAsyncAction(
  WidgetTester tester,
  Future<void> Function() action,
) async {
  // The storage Runner owns tester.runAsync. Await its completion signal
  // without pumping the FakeAsync binding during the Runner handoff.
  await waitForRealAsync(
    tester,
    TaskStorageLock.synchronized<void>(
      () => action().timeout(const Duration(seconds: 30)),
    ),
    timeout: const Duration(seconds: 30),
    operation: 'Backup setup storage operation',
  );
}

Future<T> _pumpFuture<T>(
  WidgetTester tester,
  Future<T> Function() operation,
) async {
  final value = await waitForRealAsync(
    tester,
    operation(),
    timeout: const Duration(seconds: 20),
    operation: 'Backup database operation',
  );
  // The caller advances frames after the storage Runner has fully released.
  return value;
}

Future<void> _pumpFutureVoid(
  WidgetTester tester,
  Future<void> Function() operation,
) async {
  await waitForRealAsync(
    tester,
    operation(),
    timeout: const Duration(seconds: 20),
    operation: 'Backup database operation',
  );
  // The caller advances frames after the storage Runner has fully released.
}


Future<void> _pumpStableFrames(WidgetTester tester) async {
  for (var frame = 0; frame < 10; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _pumpUntilComplete(
  WidgetTester tester,
  Completer<void> completion, {
  required String operation,
}) async {
  await waitForRealAsync(
    tester,
    completion.future,
    timeout: const Duration(seconds: 20),
    operation: operation,
  );
  await tester.pump();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      ArvinBackupManager.directoryKey: 'content://arvin-backups',
    });
  });

  testWidgets('plaintext backup remains default and does not prompt',
      (tester) async {
    _installStorageRunner(tester);
    final service = _FakeBackupService();
    final backupComplete = Completer<void>();
    final link = ExternalCalendarEventLink(
      reminderId: 'task-due:task-1',
      calendarId: '42',
      eventId: 'event-1',
      lastSyncedFingerprint: 'fingerprint-1',
    );
    await _runAsyncAction(tester, () => ExternalCalendarLinkStore().save([link]));
    final directoryLoaded = Completer<void>();
    await tester.pumpWidget(_app(
      service: service,
      onBackupComplete: () {
        if (!backupComplete.isCompleted) backupComplete.complete();
      },
      onDirectoryLoadComplete: () {
        if (!directoryLoaded.isCompleted) directoryLoaded.complete();
      },
    ));
    await _pumpUntilComplete(tester, directoryLoaded, operation: 'Backup directory load');
    await _pumpStableFrames(tester);

    expect(find.byKey(const Key('plaintext_backup_warning')), findsOneWidget);
    expect(
      find.textContaining('Plaintext (متنِ بدون رمزگذاری)'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('backup_passphrase_field')), findsNothing);
    expect(
      tester.widget<SwitchListTile>(
        find.byKey(const Key('backup_encryption_toggle')),
      ).value,
      isFalse,
    );

    await tester.tap(find.byKey(const Key('create_backup_button')));
    await _pumpUntilComplete(tester, backupComplete, operation: 'Plaintext backup');
    await _pumpStableFrames(tester);

    expect(service.writeCount, 1);
    expect(service.lastEncryptionPassphrase, isNull);
    expect(service.lastPayload?['calendarLinks'], [link.toJson()]);
    expect(find.textContaining('پشتیبان ساخته شد'), findsOneWidget);
  });

  testWidgets('encrypted backup requires matching non-empty confirmation',
      (tester) async {
    _installStorageRunner(tester);
    final service = _FakeBackupService();
    final backupComplete = Completer<void>();
    final directoryLoaded = Completer<void>();
    await tester.pumpWidget(_app(service: service, onBackupComplete: () {
      if (!backupComplete.isCompleted) backupComplete.complete();
    }, onDirectoryLoadComplete: () {
      if (!directoryLoaded.isCompleted) directoryLoaded.complete();
    }));
    await _pumpUntilComplete(tester, directoryLoaded, operation: 'Backup directory load');
    await _pumpStableFrames(tester);

    final encryptionTile = find.byKey(const Key('backup_encryption_toggle'));
    await tester.ensureVisible(encryptionTile);
    await tester.tap(
      find.descendant(of: encryptionTile, matching: find.byType(Switch)),
    );
    await _pumpStableFrames(tester);
    expect(
      tester.widget<SwitchListTile>(encryptionTile).value,
      isTrue,
      reason: 'Encrypted backup test must prove encryption is enabled before requesting the password.',
    );

    // Enabling encryption inserts a warning card that can move the action
    // below the viewport. Make the real button visible and hit-testable first.
    final createBackupButton = find.byKey(const Key('create_backup_button'));
    await tester.ensureVisible(createBackupButton);
    await _pumpStableFrames(tester);
    expect(createBackupButton.hitTestable(), findsOneWidget);
    await tester.tap(createBackupButton);
    await waitForRealAsync(
      tester,
      Zone.root.run(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      ),
      timeout: const Duration(seconds: 2),
      operation: 'Encrypted backup passphrase dialog',
    );
    await _pumpStableFrames(tester);
    expect(find.byKey(const Key('backup_passphrase_field')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('backup_passphrase_field')),
      'secret-123',
    );
    await tester.enterText(
      find.byKey(const Key('backup_passphrase_confirm_field')),
      'different',
    );
    await tester.tap(find.byKey(const Key('backup_passphrase_confirm')));
    await tester.pump();

    expect(find.text('دو رمز یکسان نیستند'), findsOneWidget);
    expect(service.writeCount, 0);

    await tester.enterText(
      find.byKey(const Key('backup_passphrase_confirm_field')),
      'secret-123',
    );
    await tester.tap(find.byKey(const Key('backup_passphrase_confirm')));
    await tester.pump();
    // The UI starts the real async backup pipeline; await its completion
    // signal rather than settling frames while SQLite Futures are in flight.
    // The backup action starts in tester.runAsync, so TaskStorageLock captures
    // a real async zone; wait for its completion signal before settling frames.
    await _pumpUntilComplete(tester, backupComplete, operation: 'Encrypted backup');
    await _pumpStableFrames(tester);

    expect(service.writeCount, 1);
    expect(service.lastEncryptionPassphrase, 'secret-123');
    expect(find.textContaining('پشتیبان رمزگذاری‌شده ساخته شد'), findsOneWidget);
  });

  testWidgets('cancelling encrypted backup performs no write', (tester) async {
    _installStorageRunner(tester);
    final service = _FakeBackupService();
    var loadCount = 0;
    final directoryLoaded = Completer<void>();
    await tester.pumpWidget(
      _app(
        service: service,
        manager: _FixedDirectoryBackupManager(service: service),
        loadTasks: () async {
          loadCount += 1;
          return <Map<String, dynamic>>[];
        },
        onDirectoryLoadComplete: () {
          if (!directoryLoaded.isCompleted) directoryLoaded.complete();
        },
      ),
    );
    await _pumpUntilComplete(tester, directoryLoaded, operation: 'Backup directory load');
    await _pumpStableFrames(tester);
    expect(find.text('پوشه انتخاب شده است'), findsOneWidget);

    final encryptionTile = find.byKey(const Key('backup_encryption_toggle'));
    await tester.ensureVisible(encryptionTile);
    await tester.tap(
      find.descendant(of: encryptionTile, matching: find.byType(Switch)),
    );
    await _pumpStableFrames(tester);
    expect(
      tester.widget<SwitchListTile>(encryptionTile).value,
      isTrue,
      reason: 'The encrypted-cancel test must prove encryption is enabled before backup is requested.',
    );

    // Enabling encryption inserts an additional warning card and can move the
    // action below the test viewport. Scroll it into view before tapping so
    // this test exercises the password dialog rather than an off-screen tap.
    final createBackupButton = find.byKey(const Key('create_backup_button'));
    await tester.ensureVisible(createBackupButton);
    // ensureVisible updates the scroll position; pump the new layout before
    // calculating the gesture's hit-test location.
    await _pumpStableFrames(tester);
    expect(tester.widget<FilledButton>(createBackupButton).onPressed, isNotNull);
    expect(
      createBackupButton.hitTestable(),
      findsOneWidget,
      reason: 'The encrypted backup action must be inside the viewport before tapping.',
    );
    await tester.tap(createBackupButton);
    // _backup records its trace START before presenting the passphrase
    // dialog. Yield to the real event loop without opening a second
    // WidgetTester.runAsync scope.
    await waitForRealAsync(
      tester,
      Zone.root.run(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      ),
      timeout: const Duration(seconds: 2),
      operation: 'Encrypted backup passphrase dialog',
    );
    await _pumpStableFrames(tester);
    expect(find.byKey(const Key('backup_passphrase_cancel')), findsOneWidget);
    await tester.tap(find.byKey(const Key('backup_passphrase_cancel')));
    await _pumpStableFrames(tester);

    expect(loadCount, 0);
    expect(service.writeCount, 0);
  });

  testWidgets('restore confirmation cancel never replaces local tasks',
      (tester) async {
    _installStorageRunner(tester);
    final service = _FakeBackupService()
      ..readResult = <String, dynamic>{
        'type': ArvinBackupService.backupType,
        'formatVersion': ArvinBackupService.backupFormatVersion,
        'tasks': <Map<String, dynamic>>[
          <String, dynamic>{'id': 'restored-1', 'title': 'بازیابی‌شده'},
        ],
      };
    var replaceCount = 0;

    await tester.pumpWidget(
      _app(
        service: service,
        replaceTasks: (_) async => replaceCount += 1,
      ),
    );
    await _pumpStableFrames(tester);

    await tester.tap(find.byKey(const Key('restore_plain_backup_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(service.readCount, 1);
    expect(find.text('تأیید بازیابی'), findsOneWidget);
    expect(find.byKey(const Key('restore_plaintext_warning')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('restore_plaintext_warning')),
        matching: find.textContaining('Plaintext (متنِ بدون رمزگذاری)'),
      ),
      findsOneWidget,
    );
    expect(replaceCount, 0);

    await tester.tap(find.byKey(const Key('restore_confirm_cancel')));
    await _pumpStableFrames(tester);

    expect(replaceCount, 0);
    expect(find.text('اطلاعات با موفقیت بازیابی شد'), findsNothing);
  });

  testWidgets('encrypted restore reconciles backup and local tasks by ID',
      (tester) async {
    _installStorageRunner(tester);
    await _pumpFutureVoid(
      tester,
      () => TaskStore().save(<Task>[
        Task(id: 'task-1', title: 'کار محلی از SQLite'),
      ]),
    );
    final service = _FakeBackupService()
      ..readResult = <String, dynamic>{
        'type': ArvinBackupService.backupType,
        'formatVersion': ArvinBackupService.backupFormatVersion,
        'tasks': <Map<String, dynamic>>[
          <String, dynamic>{'id': 'restored-1', 'title': 'بازیابی‌شده'},
        ],
      };
    var replaceCount = 0;
    List<Map<String, dynamic>>? replaced;
    final restoreComplete = Completer<void>();

    await tester.pumpWidget(
      _app(
        service: service,
        onRestoreComplete: () {
          if (!restoreComplete.isCompleted) restoreComplete.complete();
        },
        replaceTasks: (tasks) async {
          replaceCount += 1;
          replaced = tasks;
        },
      ),
    );
    await _pumpStableFrames(tester);

    await tester.tap(find.byKey(const Key('restore_encrypted_backup_button')));
    await _pumpStableFrames(tester);
    await tester.enterText(
      find.byKey(const Key('restore_passphrase_field')),
      'restore-secret',
    );
    await tester.tap(find.byKey(const Key('restore_passphrase_confirm')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(service.readCount, 1);
    expect(service.lastReadPassphrase, 'restore-secret');
    expect(find.text('تأیید بازیابی'), findsOneWidget);
    expect(find.byKey(const Key('restore_plaintext_warning')), findsNothing);
    expect(replaceCount, 0);

    await tester.tap(find.byKey(const Key('restore_confirm_apply')));
    await _pumpUntilComplete(tester, restoreComplete, operation: 'Encrypted restore');
    await _pumpStableFrames(tester);

    expect(replaceCount, 1);
    expect(replaced, hasLength(2));
    expect(replaced!.map((task) => task['id']), containsAll(['task-1', 'restored-1']));
    expect(find.textContaining('بازیابی انجام شد'), findsOneWidget);
  });

  testWidgets('wrong encrypted restore passphrase never mutates local tasks',
      (tester) async {
    _installStorageRunner(tester);
    final service = _FakeBackupService()
      ..readError = const FormatException('authentication failed');
    var replaceCount = 0;

    await tester.pumpWidget(
      _app(
        service: service,
        replaceTasks: (_) async => replaceCount += 1,
      ),
    );
    await _pumpStableFrames(tester);

    await tester.tap(find.byKey(const Key('restore_encrypted_backup_button')));
    await _pumpStableFrames(tester);
    await tester.enterText(
      find.byKey(const Key('restore_passphrase_field')),
      'wrong-secret',
    );
    await tester.tap(find.byKey(const Key('restore_passphrase_confirm')));
    await _pumpStableFrames(tester);

    expect(service.readCount, 1);
    expect(service.lastReadPassphrase, 'wrong-secret');
    expect(replaceCount, 0);
    expect(find.textContaining('رمز نادرست است'), findsOneWidget);
  });

  testWidgets('Backup task snapshot is read from canonical SQLite, not the legacy callback', (tester) async {
    _installStorageRunner(tester);
    await _pumpFutureVoid(tester, TaskStore.resetTestDatabase);
    try {
      final store = TaskStore();
      await _pumpFutureVoid(
        tester,
        () => store.save(<Task>[
          Task(id: 'sqlite-canonical-task', title: 'کار ثبت‌شده در SQLite'),
        ]),
      );
      final service = _FakeBackupService();
      final backupComplete = Completer<void>();
      final directoryLoaded = Completer<void>();
      await tester.pumpWidget(_app(
        service: service,
        loadTasks: () async => <Map<String, dynamic>>[
          <String, dynamic>{'id': 'stale-callback-task', 'title': 'داده قدیمی'},
        ],
        onBackupComplete: () {
          if (!backupComplete.isCompleted) backupComplete.complete();
        },
        onDirectoryLoadComplete: () {
          if (!directoryLoaded.isCompleted) directoryLoaded.complete();
        },
      ));
      await _pumpUntilComplete(tester, directoryLoaded, operation: 'SQLite backup directory load');
      await _pumpStableFrames(tester);
      await tester.tap(find.byKey(const Key('create_backup_button')));
      await _pumpUntilComplete(tester, backupComplete, operation: 'SQLite canonical task backup');
      await _pumpStableFrames(tester);

      final rawTasks = service.lastPayload?['tasks'] as List<dynamic>;
      expect(rawTasks, hasLength(1));
      expect((rawTasks.single as Map)['id'], 'sqlite-canonical-task');
      expect(
        rawTasks.map((raw) => (raw as Map)['id']),
        isNot(contains('stale-callback-task')),
      );
    } finally {
      await _pumpFutureVoid(tester, TaskStore.resetTestDatabase);
    }
  });

  testWidgets('Backup page includes canonical Projects in the existing backup', (tester) async {
    _installStorageRunner(tester);
    await _pumpFutureVoid(tester, ProjectStore.resetTestDatabase);
    try {
      final project = ProjectPlan(
        id: 'backup-page-project',
        title: 'پروژه پشتیبان',
        itemIds: const [],
      );
      await _pumpFutureVoid(tester, () => ProjectStore().save([project]));
      final service = _FakeBackupService();
      final backupComplete = Completer<void>();
      final directoryLoaded = Completer<void>();

      await tester.pumpWidget(_app(
        service: service,
        onBackupComplete: () {
          if (!backupComplete.isCompleted) backupComplete.complete();
        },
        onDirectoryLoadComplete: () {
          if (!directoryLoaded.isCompleted) directoryLoaded.complete();
        },
      ));
      await _pumpUntilComplete(tester, directoryLoaded, operation: 'Backup directory load');
      await _pumpStableFrames(tester);
      await tester.tap(find.byKey(const Key('create_backup_button')));
      await _pumpUntilComplete(tester, backupComplete, operation: 'Project backup');
      await _pumpStableFrames(tester);

      final projects = service.lastPayload?['projects'] as List<dynamic>?;
      expect(projects, hasLength(1));
      expect((projects!.single as Map)['id'], 'backup-page-project');
      expect((projects.single as Map)['title'], 'پروژه پشتیبان');
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await _pumpFutureVoid(tester, ProjectStore.resetTestDatabase);
    }
  });

  testWidgets('Backup page restores Projects and rolls back taxonomy after a late restore failure', (tester) async {
    _installStorageRunner(tester);
    await _pumpFutureVoid(tester, TaskStore.resetTestDatabase);
    await _pumpFutureVoid(tester, ProjectStore.resetTestDatabase);
    try {
      final oldProject = ProjectPlan(
        id: 'old-project',
        title: 'پروژه قبلی',
        itemIds: const [],
      );
      final restoredProject = ProjectPlan(
        id: 'restored-project',
        title: 'پروژه جدید',
        itemIds: const [],
      );
      await _pumpFutureVoid(tester, () => ProjectStore().save([oldProject]));
      await _pumpFutureVoid(tester, () => TaskStore().save(<Task>[
        Task(id: 'old-task', title: 'کار قبلی'),
      ]));
      await _pumpFutureVoid(tester, () => TaskStore().createCategory('دسته محلی'));
      await _pumpFutureVoid(tester, () => TaskStore().createTag('برچسب محلی'));
      final service = _FakeBackupService()
        ..readResult = <String, dynamic>{
          'type': ArvinBackupService.backupType,
          'formatVersion': ArvinBackupService.backupFormatVersion,
          'tasks': <Map<String, dynamic>>[
            <String, dynamic>{'id': 'restored-task', 'title': 'کار بازیابی‌شده'},
          ],
          'projects': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': restoredProject.id,
              'title': restoredProject.title,
              'colorValue': restoredProject.colorValue,
              'isArchived': restoredProject.isArchived,
              'itemIds': restoredProject.itemIds,
            },
          ],
          'settings': <String, dynamic>{
            'themeMode': 'light',
            'backupSchedule': <String, dynamic>{
              'enabled': true,
              'hour': 6,
              'minute': 15,
              'frequency': 'daily',
            },
          },
          'calendarLinks': <Map<String, dynamic>>[],
          'categories': <String>['دسته بازیابی‌شده'],
          'tags': <String>['برچسب بازیابی‌شده'],
        };
      var localTasks = <Map<String, dynamic>>[
        <String, dynamic>{'id': 'old-task', 'title': 'کار قبلی'},
      ];
      final restoreComplete = Completer<void>();

      await tester.pumpWidget(
        _app(
          service: service,
          onRestoreComplete: () {
            if (!restoreComplete.isCompleted) restoreComplete.complete();
          },
          loadTasks: () async => localTasks,
          replaceTasks: (tasks) async {
            localTasks = tasks.map((task) => Map<String, dynamic>.from(task)).toList();
            await TaskStore().save(
              tasks.map(Task.fromJson).toList(growable: false),
            );
          },
          restoreStageHook: (stage) async {
            if (stage == 'catalogs') throw StateError('injected after catalogs');
          },
        ),
      );
      await _pumpStableFrames(tester);
      await tester.tap(find.byKey(const Key('restore_plain_backup_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.byKey(const Key('restore_confirm_apply')));
      await _pumpUntilComplete(tester, restoreComplete, operation: 'Restore rollback');
      await _pumpStableFrames(tester);

      expect(localTasks.single['id'], 'old-task');
      final categoriesAfterRollback = await _pumpFuture(tester, () => TaskStore().loadCategories());
      expect(categoriesAfterRollback, contains('دسته محلی'));
      expect(categoriesAfterRollback, isNot(contains('دسته بازیابی‌شده')));
      final tagsAfterRollback = await _pumpFuture(tester, () => TaskStore().loadTags());
      expect(tagsAfterRollback, contains('برچسب محلی'));
      expect(tagsAfterRollback, isNot(contains('برچسب بازیابی‌شده')));
      final projectsAfterRollback = await _pumpFuture(tester, () => ProjectStore().load());
      expect(projectsAfterRollback.map((project) => project.id), ['old-project']);
      expect(
        find.text('بازیابی کامل نشد؛ اطلاعات قبلی به حالت پیشین بازگردانده شد.'),
        findsOneWidget,
      );
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await _pumpFutureVoid(tester, TaskStore.resetTestDatabase);
      await _pumpFutureVoid(tester, ProjectStore.resetTestDatabase);
    }
  });

  testWidgets('Backup page applies Projects from a modern backup', (tester) async {
    _installStorageRunner(tester);
    await _pumpFutureVoid(tester, ProjectStore.resetTestDatabase);
    try {
      final restoreComplete = Completer<void>();
      final service = _FakeBackupService()
        ..readResult = <String, dynamic>{
          'type': ArvinBackupService.backupType,
          'formatVersion': ArvinBackupService.backupFormatVersion,
          'tasks': <Map<String, dynamic>>[
            <String, dynamic>{'id': 'restored-task', 'title': 'کار بازیابی‌شده'},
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
        };

      await tester.pumpWidget(_app(
        service: service,
        onRestoreComplete: () {
          if (!restoreComplete.isCompleted) restoreComplete.complete();
        },
      ));
      await _pumpStableFrames(tester);
      await tester.tap(find.byKey(const Key('restore_plain_backup_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.byKey(const Key('restore_confirm_apply')));
      await _pumpUntilComplete(tester, restoreComplete, operation: 'Modern Project restore');
      await _pumpStableFrames(tester);

      final projects = await _pumpFuture(tester, () => ProjectStore().load());
      expect(projects.map((project) => project.id), ['restored-project']);
      expect(projects.single.title, 'پروژه بازیابی‌شده');
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await _pumpFutureVoid(tester, ProjectStore.resetTestDatabase);
    }
  });

  testWidgets('Backup page preserves local Projects for a legacy backup without Projects', (tester) async {
    _installStorageRunner(tester);
    await _pumpFutureVoid(tester, ProjectStore.resetTestDatabase);
    try {
      final localProject = ProjectPlan(
        id: 'local-project',
        title: 'پروژه محلی',
        itemIds: const [],
      );
      await _pumpFutureVoid(tester, () => ProjectStore().save([localProject]));
      final restoreComplete = Completer<void>();
      final service = _FakeBackupService()
        ..readResult = <String, dynamic>{
          'type': ArvinBackupService.backupType,
          'formatVersion': ArvinBackupService.backupFormatVersion,
          'tasks': <Map<String, dynamic>>[
            <String, dynamic>{'id': 'legacy-task', 'title': 'کار قدیمی'},
          ],
        };

      await tester.pumpWidget(_app(
        service: service,
        onRestoreComplete: () {
          if (!restoreComplete.isCompleted) restoreComplete.complete();
        },
      ));
      await _pumpStableFrames(tester);
      await tester.tap(find.byKey(const Key('restore_plain_backup_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.byKey(const Key('restore_confirm_apply')));
      await _pumpUntilComplete(tester, restoreComplete, operation: 'Legacy Project restore');
      await _pumpStableFrames(tester);

      final projects = await _pumpFuture(tester, () => ProjectStore().load());
      expect(projects.map((project) => project.id), ['local-project']);
      expect(projects.single.title, 'پروژه محلی');
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await _pumpFutureVoid(tester, ProjectStore.resetTestDatabase);
    }
  });

  testWidgets('passphrase is operation scoped and never persisted',
      (tester) async {
    _installStorageRunner(tester);
    final service = _FakeBackupService();
    final backupComplete = Completer<void>();
    final directoryLoaded = Completer<void>();
    await tester.pumpWidget(_app(
      service: service,
      onBackupComplete: () {
        if (!backupComplete.isCompleted) backupComplete.complete();
      },
      onDirectoryLoadComplete: () {
        if (!directoryLoaded.isCompleted) directoryLoaded.complete();
      },
    ));
    await _pumpUntilComplete(tester, directoryLoaded, operation: 'Backup directory load');
    await _pumpStableFrames(tester);

    await tester.tap(find.byKey(const Key('backup_encryption_toggle')));
    await _pumpStableFrames(tester);
    await tester.tap(find.byKey(const Key('create_backup_button')));
    await _pumpStableFrames(tester);
    await tester.enterText(
      find.byKey(const Key('backup_passphrase_field')),
      'memory-only-secret',
    );
    await tester.enterText(
      find.byKey(const Key('backup_passphrase_confirm_field')),
      'memory-only-secret',
    );
    await tester.tap(find.byKey(const Key('backup_passphrase_confirm')));
    await _pumpUntilComplete(tester, backupComplete, operation: 'Passphrase backup');
    await _pumpStableFrames(tester);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), <String>{ArvinBackupManager.directoryKey});
    expect(service.lastEncryptionPassphrase, 'memory-only-secret');
  });
  testWidgets(
      'encrypted backup write failure releases busy state and permits retry',
      (tester) async {
    _installStorageRunner(tester);
    final service = _FakeBackupService()
      ..writeError = StateError('simulated encrypted backup write failure');
    var completion = Completer<void>();
    final directoryLoaded = Completer<void>();

    await tester.pumpWidget(_app(
      service: service,
      onBackupComplete: () {
        if (!completion.isCompleted) completion.complete();
      },
      onDirectoryLoadComplete: () {
        if (!directoryLoaded.isCompleted) directoryLoaded.complete();
      },
    ));
    await _pumpUntilComplete(
      tester,
      directoryLoaded,
      operation: 'Backup directory load',
    );
    await _pumpStableFrames(tester);

    final encryptionTile = find.byKey(const Key('backup_encryption_toggle'));
    await tester.ensureVisible(encryptionTile);
    await tester.tap(
      find.descendant(of: encryptionTile, matching: find.byType(Switch)),
    );
    await _pumpStableFrames(tester);

    final createBackupButton = find.byKey(const Key('create_backup_button'));
    Future<void> submitEncryptedBackup() async {
      await tester.ensureVisible(createBackupButton);
      await _pumpStableFrames(tester);
      expect(createBackupButton.hitTestable(), findsOneWidget);
      await tester.tap(createBackupButton);
      await waitForRealAsync(
        tester,
        Zone.root.run(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        ),
        timeout: const Duration(seconds: 2),
        operation: 'Encrypted backup passphrase dialog',
      );
      await _pumpStableFrames(tester);
      await tester.enterText(
        find.byKey(const Key('backup_passphrase_field')),
        'retry-secret',
      );
      await tester.enterText(
        find.byKey(const Key('backup_passphrase_confirm_field')),
        'retry-secret',
      );
      await tester.tap(find.byKey(const Key('backup_passphrase_confirm')));
      await tester.pump();
    }

    await submitEncryptedBackup();
    await _pumpUntilComplete(
      tester,
      completion,
      operation: 'Encrypted backup failure recovery',
    );
    await _pumpStableFrames(tester);

    expect(service.writeAttemptCount, 1);
    expect(service.writeCount, 0);
    expect(
      find.textContaining('ساخت پشتیبان رمزگذاری‌شده انجام نشد'),
      findsOneWidget,
    );
    expect(tester.widget<FilledButton>(createBackupButton).onPressed, isNotNull);
    expect(tester.widget<SwitchListTile>(encryptionTile).onChanged, isNotNull);
    expect(tester.takeException(), isNull);

    // Dismiss the failure snackbar before asserting the retry's success
    // snackbar; ScaffoldMessenger queues messages rather than replacing an
    // active snackbar immediately.
    ScaffoldMessenger.of(tester.element(createBackupButton)).hideCurrentSnackBar();
    await tester.pump(const Duration(milliseconds: 250));
    await _pumpStableFrames(tester);

    // Retry the same operation after the transient write failure. The UI
    // must have released its busy state and must still perform one real write.
    service.writeError = null;
    completion = Completer<void>();
    await submitEncryptedBackup();
    await _pumpUntilComplete(
      tester,
      completion,
      operation: 'Encrypted backup retry',
    );
    await _pumpStableFrames(tester);

    expect(service.writeAttemptCount, 2);
    expect(service.writeCount, 1);
    expect(service.lastEncryptionPassphrase, 'retry-secret');
    expect(find.textContaining('پشتیبان رمزگذاری‌شده ساخته شد'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

}
