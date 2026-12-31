import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:arvin/services/encrypted_backup_envelope.dart';

void main() {
  const passphrase = 'arvin-test-passphrase-2026';
  final envelope = ArvinEncryptedBackupEnvelope(
    memoryKiB: ArvinEncryptedBackupEnvelope.minMemoryKiB,
    iterations: ArvinEncryptedBackupEnvelope.minIterations,
    parallelism: ArvinEncryptedBackupEnvelope.minParallelism,
  );

  final plaintext = Uint8List.fromList(
    utf8.encode(
      '{"type":"arvin_backup","formatVersion":1,"tasks":[{"id":"task-1"}]}',
    ),
  );

  test('encrypted envelope round-trips canonical backup bytes', () async {
    final encrypted = await envelope.encrypt(plaintext, passphrase: passphrase);

    expect(utf8.decode(encrypted), isNot(contains('"arvin_backup"')));
    final restored = await envelope.decodeForRestore(
      encrypted,
      passphrase: passphrase,
    );

    expect(restored, orderedEquals(plaintext));
  });

  test('wrong passphrase is rejected by authenticated decryption', () async {
    final encrypted = await envelope.encrypt(plaintext, passphrase: passphrase);

    await expectLater(
      envelope.decodeForRestore(encrypted, passphrase: 'incorrect-passphrase'),
      throwsA(isA<FormatException>()),
    );
  });

  test('tampered ciphertext is rejected before plaintext is returned', () async {
    final encrypted = await envelope.encrypt(plaintext, passphrase: passphrase);
    final document = Map<String, dynamic>.from(
      jsonDecode(utf8.decode(encrypted)) as Map,
    );
    final cipher = Map<String, dynamic>.from(document['cipher'] as Map);
    final cipherText = base64Decode(cipher['cipherText'] as String);
    cipherText[0] ^= 0x01;
    cipher['cipherText'] = base64Encode(cipherText);
    document['cipher'] = cipher;
    final tampered = Uint8List.fromList(utf8.encode(jsonEncode(document)));

    await expectLater(
      envelope.decodeForRestore(tampered, passphrase: passphrase),
      throwsA(isA<FormatException>()),
    );
  });

  test('encrypted envelope requires a non-empty passphrase', () async {
    await expectLater(
      envelope.encrypt(plaintext, passphrase: '  '),
      throwsA(isA<FormatException>()),
    );
    final encrypted = await envelope.encrypt(plaintext, passphrase: passphrase);
    await expectLater(
      envelope.decodeForRestore(encrypted),
      throwsA(isA<FormatException>()),
    );
  });

  test('rejects attacker-controlled KDF parameters above the resource bound', () async {
    final encrypted = await envelope.encrypt(plaintext, passphrase: passphrase);
    final document = Map<String, dynamic>.from(
      jsonDecode(utf8.decode(encrypted)) as Map,
    );
    final kdf = Map<String, dynamic>.from(document['kdf'] as Map);
    kdf['memoryKiB'] = ArvinEncryptedBackupEnvelope.maxMemoryKiB + 1;
    document['kdf'] = kdf;
    final malformed = Uint8List.fromList(utf8.encode(jsonEncode(document)));

    await expectLater(
      envelope.decodeForRestore(malformed, passphrase: passphrase),
      throwsA(isA<FormatException>()),
    );
  });

  test('legacy plaintext JSON remains unchanged for the existing validator', () async {
    final decoded = await envelope.decodeForRestore(plaintext);

    expect(decoded, orderedEquals(plaintext));
  });
}
