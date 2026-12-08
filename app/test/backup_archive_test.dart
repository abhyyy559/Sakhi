import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakhi/features/backup/domain/backup_archive.dart';

void main() {
  final passphrase = 'correct horse battery';
  final plaintext = Uint8List.fromList(utf8.encode('{"hello":"sakhi"}'));

  test('round-trips the payload with the same passphrase', () async {
    final sealed = await sealBackupBytes(plaintext, passphrase: passphrase);
    final opened = await openBackupBytes(sealed, passphrase: passphrase);
    expect(utf8.decode(opened), utf8.decode(plaintext));
  });

  test('a wrong passphrase is rejected, not silently garbled', () async {
    final sealed = await sealBackupBytes(plaintext, passphrase: passphrase);
    await expectLater(
      () => openBackupBytes(sealed, passphrase: 'wrong passphrase'),
      throwsA(isA<BackupAuthenticationException>()),
    );
  });

  test('tampered ciphertext is rejected by the GCM tag', () async {
    final sealed = await sealBackupBytes(plaintext, passphrase: passphrase);
    sealed[sealed.length - 1] ^= 0xFF;
    await expectLater(
      () => openBackupBytes(sealed, passphrase: passphrase),
      throwsA(isA<BackupAuthenticationException>()),
    );
  });

  test('a non-Sakhi file is rejected before decryption', () async {
    final notABackup = Uint8List.fromList(List.filled(64, 7));
    await expectLater(
      () => openBackupBytes(notABackup, passphrase: passphrase),
      throwsA(isA<BackupFileException>()),
    );
  });

  test('a truncated header is rejected', () async {
    final sealed = await sealBackupBytes(plaintext, passphrase: passphrase);
    await expectLater(
      () => openBackupBytes(
        sealed.sublist(0, 10),
        passphrase: passphrase,
      ),
      throwsA(isA<BackupFileException>()),
    );
  });

  test('each seal uses a fresh salt and nonce', () async {
    final a = await sealBackupBytes(plaintext, passphrase: passphrase);
    final b = await sealBackupBytes(plaintext, passphrase: passphrase);
    // Same plaintext and passphrase must never produce identical bytes.
    expect(a, isNot(equals(b)));
    // ... and both still decrypt.
    expect(
      utf8.decode(await openBackupBytes(a, passphrase: passphrase)),
      utf8.decode(plaintext),
    );
    expect(
      utf8.decode(await openBackupBytes(b, passphrase: passphrase)),
      utf8.decode(plaintext),
    );
  });

  test('short passphrases are refused at seal time', () async {
    await expectLater(
      () => sealBackupBytes(plaintext, passphrase: 'short'),
      throwsA(isA<BackupArchiveException>()),
    );
  });
}
