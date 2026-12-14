import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arvin/backup_manager.dart';
import 'package:arvin/backup_page.dart';
import 'package:arvin/backup_service.dart';
import 'package:arvin/services/encrypted_backup_envelope.dart';

class _EncryptedBytesBackupService extends ArvinBackupService {
  _EncryptedBytesBackupService(
    this.encryptedBytes,
    ArvinEncryptedBackupEnvelope envelope,
  ) : super(encryptedEnvelope: envelope);

  final Uint8List encryptedBytes;

  @override
  Future<Map<String, dynamic>?> readBackup({String? passphrase}) {
    return decodeBackupBytes(encryptedBytes, passphrase: passphrase);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'wrong encrypted-backup passphrase is rejected before any restore snapshot or write',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final envelope = ArvinEncryptedBackupEnvelope(
        memoryKiB: ArvinEncryptedBackupEnvelope.minMemoryKiB,
        iterations: ArvinEncryptedBackupEnvelope.minIterations,
        parallelism: ArvinEncryptedBackupEnvelope.minParallelism,
      );
      final writer = ArvinBackupService(encryptedEnvelope: envelope);
      // Argon2id uses real asynchronous work. Generate the encrypted fixture
      // outside WidgetTest's FakeAsync zone; otherwise its isolate/crypto
      // continuation can never run and the test stalls before mounting UI.
      final encryptedBytes = (await tester.runAsync<Uint8List>(
        () => writer.prepareBackupBytes(
          <String, dynamic>{
            'tasks': <Map<String, dynamic>>[
              <String, dynamic>{'id': 'remote-task', 'title': 'Remote task'},
            ],
          },
          passphrase: 'correct-passphrase',
        ),
      ))!;
      final manager = ArvinBackupManager(
        service: _EncryptedBytesBackupService(encryptedBytes, envelope),
      );

      var loadTasksCalls = 0;
      var replaceTasksCalls = 0;
      var restoreCompleteCalls = 0;
      final restoreCompleted = Completer<void>();
      final restoreStages = <String>[];

      await tester.pumpWidget(
        MaterialApp(
          home: BackupPage(
            manager: manager,
            loadTasks: () async {
              loadTasksCalls++;
              return <Map<String, dynamic>>[
                <String, dynamic>{'id': 'local-task', 'title': 'Keep local'},
              ];
            },
            replaceTasks: (_) async {
              replaceTasksCalls++;
            },
            restoreStageHook: (stage) async {
              restoreStages.add(stage);
            },
            onRestoreComplete: () {
              restoreCompleteCalls++;
              if (!restoreCompleted.isCompleted) restoreCompleted.complete();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final restoreButton = tester.widget<OutlinedButton>(
        find.byKey(const Key('restore_encrypted_backup_button')),
      );
      // Start the UI callback in the real root Zone. Argon2id and its async
      // continuation must not be captured by WidgetTest's FakeAsync Zone.
      Zone.root.run(() => restoreButton.onPressed!.call());
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('restore_passphrase_field')),
        'wrong-passphrase',
      );
      await tester.tap(find.byKey(const Key('restore_passphrase_confirm')));

      // Finish the password dialog's reverse transition before entering
      // real async work. A single 16 ms pump leaves the route future pending;
      // runAsync then suspends fake time before _restoreEncrypted can continue.
      await tester.pump(const Duration(milliseconds: 300));
      // Restore performs asynchronous Argon2id work while the page displays an
      // indeterminate busy indicator. Do not pumpAndSettle that animation.
      await tester.runAsync(
        () => restoreCompleted.future.timeout(const Duration(seconds: 45)),
      );
      await tester.pump();

      expect(
        find.text('بازیابی رمزگذاری‌شده انجام نشد؛ رمز نادرست است یا فایل معتبر نیست'),
        findsOneWidget,
      );
      expect(loadTasksCalls, 0);
      expect(replaceTasksCalls, 0);
      expect(restoreStages, isEmpty);
      expect(restoreCompleteCalls, 1);
    },
  );
}
