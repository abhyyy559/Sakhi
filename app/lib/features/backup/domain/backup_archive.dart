import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Encrypted, portable backup archive.
///
/// Layout (all big-endian bytes, no padding):
///
/// ```
/// magic     5 bytes  "SKBK1"
/// version   1 byte
/// salt     16 bytes  PBKDF2 salt
/// nonce    12 bytes  AES-GCM nonce
/// mac      16 bytes  AES-GCM tag
/// cipher   n bytes   AES-256-GCM ciphertext of UTF-8 JSON
/// ```
///
/// The key is derived from the user's passphrase with PBKDF2-HMAC-SHA256.
/// Everything is local: the archive is only as safe as the passphrase, and
/// Sakhi never stores or transmits it.
const _magic = [0x53, 0x4B, 0x42, 0x4B, 0x31]; // SKBK1
const _version = 1;
const _saltLength = 16;
const _nonceLength = 12;
const _macLength = 16;
const _headerLength = 5 + 1 + _saltLength + _nonceLength + _macLength;
const _kdfIterations = 210000;

/// Minimum passphrase length enforced by the UI and by [sealBackup].
const minBackupPassphraseLength = 8;

class BackupArchiveException implements Exception {
  const BackupArchiveException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Wrong passphrase or tampered archive (AES-GCM authentication failed).
class BackupAuthenticationException extends BackupArchiveException {
  const BackupAuthenticationException()
    : super(
        'Could not open the backup. Check the passphrase, or the file may '
        'be damaged.',
      );
}

/// The file is not a Sakhi backup (bad magic, version or truncation).
class BackupFileException extends BackupArchiveException {
  const BackupFileException(super.message);
}

Future<SecretKey> _deriveKey(String passphrase, List<int> salt) {
  final pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: _kdfIterations,
    bits: 256,
  );
  return pbkdf2.deriveKey(
    secretKey: SecretKey(utf8.encode(passphrase)),
    nonce: salt,
  );
}

/// Encrypt [plaintext] JSON bytes into a portable archive.
///
/// A fresh random salt and nonce are generated per call, so sealing the same
/// payload twice produces different files.
Future<Uint8List> sealBackupBytes(
  Uint8List plaintext, {
  required String passphrase,
}) async {
  if (passphrase.length < minBackupPassphraseLength) {
    throw BackupArchiveException(
      'Use at least $minBackupPassphraseLength characters for the backup '
      'passphrase.',
    );
  }
  final algorithm = AesGcm.with256bits();
  final random = Random.secure();
  final salt = List<int>.generate(_saltLength, (_) => random.nextInt(256));
  final nonce = algorithm.newNonce();
  final key = await _deriveKey(passphrase, salt);
  final box = await algorithm.encrypt(plaintext, secretKey: key, nonce: nonce);

  final out = BytesBuilder(copy: false)
    ..add(_magic)
    ..addByte(_version)
    ..add(salt)
    ..add(box.nonce)
    ..add(box.mac.bytes)
    ..add(box.cipherText);
  return out.takeBytes();
}

/// Decrypt an archive produced by [sealBackupBytes].
///
/// Throws [BackupFileException] when the file is not a Sakhi backup, and
/// [BackupAuthenticationException] when the passphrase is wrong or the bytes
/// were modified.
Future<Uint8List> openBackupBytes(
  Uint8List archive, {
  required String passphrase,
}) async {
  if (archive.length < _headerLength) {
    throw const BackupFileException('This file is not a Sakhi backup.');
  }
  for (var i = 0; i < _magic.length; i++) {
    if (archive[i] != _magic[i]) {
      throw const BackupFileException('This file is not a Sakhi backup.');
    }
  }
  var offset = _magic.length;
  final version = archive[offset++];
  if (version != _version) {
    throw const BackupFileException(
      'This backup was made by a different version of Sakhi.',
    );
  }
  final salt = archive.sublist(offset, offset + _saltLength);
  offset += _saltLength;
  final nonce = archive.sublist(offset, offset + _nonceLength);
  offset += _nonceLength;
  final mac = archive.sublist(offset, offset + _macLength);
  offset += _macLength;
  final cipherText = archive.sublist(offset);

  final key = await _deriveKey(passphrase, salt);
  try {
    final clear = await AesGcm.with256bits().decrypt(
      SecretBox(cipherText, nonce: nonce, mac: Mac(mac)),
      secretKey: key,
    );
    return Uint8List.fromList(clear);
  } on SecretBoxAuthenticationError {
    throw const BackupAuthenticationException();
  }
}
