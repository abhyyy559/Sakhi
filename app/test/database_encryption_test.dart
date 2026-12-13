import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakhi/core/database/encrypted_database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;

/// Tests for SQLCipher-at-rest (SQLite3MultipleCiphers, SQLCipher
/// v4-compatible): fresh encrypted creation, wrong-key typing, crash-safe
/// plaintext→encrypted migration, and the verified start-fresh path.
///
/// These tests run against the real sqlite3mc build bundled by the
/// `hooks.user_defines.sqlite3.source: sqlite3mc` build hook — the same
/// native library shipped in the APK.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// 64-char hex of 32 random bytes — the form [verifyDatabaseKey] and
  /// [migratePlaintextToEncrypted] consume.
  String newHexKey() {
    final bytes = List<int>.generate(32, (_) => Random.secure().nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Builds a PLAINTEXT sqlite file (opened with no key/cipher) containing
  /// representative app-like tables and a sentinel string.
  File makePlaintextDb(Directory dir, String name) {
    final file = File('${dir.path}/$name');
    final db = sqlite3.sqlite3.open(file.path);
    try {
      db.execute('CREATE TABLE cycles (id INTEGER PRIMARY KEY, start TEXT);');
      db.execute(
        'CREATE TABLE daily_logs (id INTEGER PRIMARY KEY, note TEXT);',
      );
      db.execute("INSERT INTO cycles (start) VALUES ('2026-09-01');");
      db.execute("INSERT INTO cycles (start) VALUES ('2026-09-29');");
      db.execute(
        "INSERT INTO daily_logs (note) VALUES ('sentinel-plaintext-marker');",
      );
    } finally {
      db.close();
    }
    expect(isPlaintextDatabase(file), isTrue);
    return file;
  }

  int rowCount(File file, String hexKey, String table) {
    final db = sqlite3.sqlite3.open(file.path);
    try {
      applyCipherPragmas(db);
      db.execute("PRAGMA hexkey = '$hexKey';");
      return db.select('SELECT COUNT(*) AS c FROM "$table";').first['c'] as int;
    } finally {
      db.close();
    }
  }

  group('encrypted creation and readback', () {
    test('fresh database is encrypted at rest and round-trips', () async {
      final dir = await Directory.systemTemp.createTemp('enc_create');
      final file = File('${dir.path}/$databaseFileName');
      final hexKey = newHexKey();

      createEncryptedDatabase(file, hexKey);

      // Header is binary, not "SQLite format 3".
      expect(isPlaintextDatabase(file), isFalse);
      // Raw bytes do not contain inserted content.
      final db = sqlite3.sqlite3.open(file.path);
      try {
        applyCipherPragmas(db);
        db.execute("PRAGMA hexkey = '$hexKey';");
        db.execute("INSERT INTO _sakhi_init (id) VALUES (42);");
        // Use a long distinctive sentinel: a 2-char string like '42' occurs
        // by chance in ciphertext, making this assertion intermittently flaky.
        db.execute('CREATE TABLE _probe (note TEXT);');
        db.execute(
          "INSERT INTO _probe (note) VALUES "
          "('UNIQUE-SENTINEL-7f3a91c2-DO-NOT-APPEAR');",
        );
      } finally {
        db.close();
      }
      final raw = await file.readAsBytes();
      expect(
        utf8
            .decode(raw, allowMalformed: true)
            .contains('UNIQUE-SENTINEL-7f3a91c2-DO-NOT-APPEAR'),
        isFalse,
        reason: 'row content must not appear in raw file bytes',
      );

      // Correct key reads back.
      verifyDatabaseKey(file, hexKey);
      final again = sqlite3.sqlite3.open(file.path);
      try {
        applyCipherPragmas(again);
        again.execute("PRAGMA hexkey = '$hexKey';");
        expect(again.select('SELECT id FROM _sakhi_init;').single['id'], 42);
      } finally {
        again.close();
      }
    });

    test('databaseKeyToHex produces the 64-char hex of the 32-byte key', () {
      final bytes = List<int>.generate(32, (i) => i);
      final hex = databaseKeyToHex(base64Encode(bytes));
      expect(
        hex,
        '000102030405060708090a0b0c0d0e0f'
        '101112131415161718191a1b1c1d1e1f',
      );
      expect(hex.length, 64);
    });
  });

  test(
    'empty, shortened or malformed stored keys fail before opening SQLite',
    () {
      for (final encoded in [
        '',
        base64Encode(List.filled(31, 0)),
        '!invalid!',
      ]) {
        expect(
          () => databaseKeyToHex(encoded),
          throwsA(isA<DatabaseKeyMismatchException>()),
        );
      }
    },
  );

  group('wrong key', () {
    test(
      'opening with the wrong key throws DatabaseKeyMismatchException',
      () async {
        final dir = await Directory.systemTemp.createTemp('enc_wrongkey');
        final file = File('${dir.path}/$databaseFileName');
        createEncryptedDatabase(file, newHexKey());

        expect(
          () => verifyDatabaseKey(file, newHexKey()),
          throwsA(isA<DatabaseKeyMismatchException>()),
        );
      },
    );

    test(
      'a damaged file also surfaces as DatabaseKeyMismatchException',
      () async {
        final dir = await Directory.systemTemp.createTemp('enc_damaged');
        final file = File('${dir.path}/$databaseFileName');
        final hexKey = newHexKey();
        createEncryptedDatabase(file, hexKey);

        // Flip a byte deep in the file to simulate corruption/tampering.
        final raf = await file.open(mode: FileMode.write);
        await raf.setPosition(100);
        await raf.writeByte(0xFF);
        await raf.close();

        expect(
          () => verifyDatabaseKey(file, hexKey),
          throwsA(isA<DatabaseKeyMismatchException>()),
        );
      },
    );
  });

  group('plaintext migration', () {
    test('migrates all rows, verifies, and removes plaintext traces', () async {
      final dir = await Directory.systemTemp.createTemp('enc_migrate');
      final file = makePlaintextDb(dir, databaseFileName);
      final hexKey = newHexKey();

      await migratePlaintextToEncrypted(plaintext: file, hexKey: hexKey);

      // Promoted file is encrypted and complete.
      expect(isPlaintextDatabase(file), isFalse);
      expect(rowCount(file, hexKey, 'cycles'), 2);
      expect(rowCount(file, hexKey, 'daily_logs'), 1);
      verifyDatabaseKey(file, hexKey);

      // No plaintext remnants on disk.
      expect(await File('${file.path}$migrationTempSuffix').exists(), isFalse);
      expect(
        await File('${file.path}$plaintextBackupSuffix').exists(),
        isFalse,
      );
      final raw = await file.readAsBytes();
      expect(
        utf8
            .decode(raw, allowMalformed: true)
            .contains('sentinel-plaintext-marker'),
        isFalse,
        reason: 'migrated content must not appear in raw file bytes',
      );
    });

    test(
      'prepareDatabaseFile skips migration for already-encrypted files',
      () async {
        final dir = await Directory.systemTemp.createTemp('enc_skip');
        final file = File('${dir.path}/$databaseFileName');
        final hexKey = newHexKey();
        createEncryptedDatabase(file, hexKey);
        final before = await file.lastModified();

        await prepareDatabaseFile(file, hexKey);

        expect(await file.lastModified(), before);
        verifyDatabaseKey(file, hexKey);
      },
    );

    test(
      'stale .migrating temp from a crashed run is swept and retried',
      () async {
        final dir = await Directory.systemTemp.createTemp('enc_stale');
        final file = makePlaintextDb(dir, databaseFileName);
        // Leftover temp from an interrupted migration.
        await File('${file.path}$migrationTempSuffix').writeAsString('junk');
        final hexKey = newHexKey();

        await prepareDatabaseFile(file, hexKey);

        expect(rowCount(file, hexKey, 'cycles'), 2);
        expect(isPlaintextDatabase(file), isFalse);
      },
    );

    test(
      'an active WAL source is left intact and migrates after it closes',
      () async {
        final dir = await Directory.systemTemp.createTemp('enc_wal');
        addTearDown(() => dir.delete(recursive: true));
        final file = makePlaintextDb(dir, databaseFileName);
        final key = newHexKey();
        final source = sqlite3.sqlite3.open(file.path);
        try {
          source.execute('PRAGMA journal_mode = WAL;');
          source.execute('PRAGMA wal_checkpoint(TRUNCATE);');
          source.execute("UPDATE daily_logs SET note = 'updated-in-WAL'");
          await expectLater(
            prepareDatabaseFile(file, key),
            throwsA(isA<Exception>()),
          );
          expect(isPlaintextDatabase(file), isTrue);
          expect(
            source.select('SELECT note FROM daily_logs').single['note'],
            'updated-in-WAL',
          );
        } finally {
          source.close();
        }
        await prepareDatabaseFile(file, key);
        final migrated = sqlite3.sqlite3.open(file.path);
        try {
          applyCipherPragmas(migrated);
          migrated.execute("PRAGMA hexkey = '$key';");
          expect(
            migrated.select('SELECT note FROM daily_logs').single['note'],
            'updated-in-WAL',
          );
        } finally {
          migrated.close();
        }
      },
    );

    test(
      'preserves the original until an interrupted promotion verifies',
      () async {
        final dir = await Directory.systemTemp.createTemp('enc_unverified');
        addTearDown(() => dir.delete(recursive: true));
        final backup = makePlaintextDb(
          dir,
          '$databaseFileName$plaintextBackupSuffix',
        );
        final file = File('${dir.path}/$databaseFileName');
        createEncryptedDatabase(file, newHexKey());
        await expectLater(
          prepareDatabaseFile(file, newHexKey()),
          throwsA(isA<DatabaseKeyMismatchException>()),
        );
        expect(isPlaintextDatabase(backup), isTrue);
      },
    );

    test('crash between renames restores the backup and retries', () async {
      final dir = await Directory.systemTemp.createTemp('enc_crash');
      final file = File('${dir.path}/$databaseFileName');
      makePlaintextDb(dir, 'staged.sqlite');
      // Simulate: original was renamed to backup, promoted copy never landed.
      await File('${dir.path}/staged.sqlite')
          .rename('${file.path}$plaintextBackupSuffix');
      final hexKey = newHexKey();

      await prepareDatabaseFile(file, hexKey);

      expect(await file.exists(), isTrue);
      expect(rowCount(file, hexKey, 'cycles'), 2);
      expect(isPlaintextDatabase(file), isFalse);
      expect(
        await File('${file.path}$plaintextBackupSuffix').exists(),
        isFalse,
      );
    });
  });

  group('verified start-fresh (UI-02)', () {
    late Directory docsDir;
    late Map<String, String> secureValues;
    late Directory exports;

    setUp(() async {
      docsDir = await Directory.systemTemp.createTemp('enc_fresh');
      secureValues = {};
      exports = await Directory.systemTemp.createTemp('sakhi_exports');
      addTearDown(() => exports.delete(recursive: true));
      addTearDown(() => docsDir.delete(recursive: true));

      const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathChannel, (call) async {
            if (call.method == 'getTemporaryDirectory') return exports.path;
            if (call.method == 'getApplicationDocumentsDirectory') {
              return docsDir.path;
            }
            return null;
          });

      const storageChannel = MethodChannel(
        'plugins.it_nomads.com/flutter_secure_storage',
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(storageChannel, (call) async {
            switch (call.method) {
              case 'readAll':
                return Map<String, String>.of(secureValues);
              case 'read':
                return secureValues[call.arguments['key'] as String];
              case 'write':
                secureValues[call.arguments['key'] as String] =
                    call.arguments['value'] as String;
                return null;
              case 'deleteAll':
                secureValues.clear();
                return null;
              default:
                return null;
            }
          });

      SharedPreferences.setMockInitialValues({
        'app_lock_enabled': true,
        'user_role': 'tracker',
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            null,
          );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
            null,
          );
    });

    test(
      'wipes database files, preferences, and secure-storage keys',
      () async {
        // Seed the pre-fresh state: encrypted db + migration leftovers.
        final hexKey = newHexKey();
        createEncryptedDatabase(
          File('${docsDir.path}/$databaseFileName'),
          hexKey,
        );
        await File('${docsDir.path}/$databaseFileName$migrationTempSuffix')
            .writeAsString('junk');
        for (final suffix in [
          '-wal',
          '-shm',
          '-journal',
          '$migrationTempSuffix-journal',
          '$plaintextBackupSuffix-wal',
        ]) {
          await File('${docsDir.path}/$databaseFileName$suffix')
              .writeAsString('old data');
        }
        for (final photo in [
          'sakhi_profile_photo.jpg',
          'sakhi_profile_photo.jpg.tmp',
        ]) {
          await File('${docsDir.path}/$photo').writeAsString('photo');
        }
        for (final name in [
          'sakhi-cycle-summary-20261210.pdf',
          'sakhi-backup-20261210.sakhibak',
          'unrelated.txt',
        ]) {
          await File('${exports.path}/$name').writeAsString('test');
        }
        secureValues[databaseKeyStorageKey] = 'key-material';
        secureValues['pin_salt'] = 'salt';

        await performStartFresh();

        expect(
          await File('${docsDir.path}/$databaseFileName').exists(),
          isFalse,
        );
        expect(
          await File('${docsDir.path}/$databaseFileName$migrationTempSuffix')
              .exists(),
          isFalse,
        );
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getKeys(), isEmpty);
        expect(secureValues, isEmpty);
        expect(await docsDir.list().toList(), isEmpty);
        expect(
          await exports
              .list()
              .map((file) => file.path.split('/').last)
              .toList(),
          ['unrelated.txt'],
        );
      },
    );

    test('retry finishes an interrupted notification cleanup without restoring old data', () async {
      final oldPhoto = File('${docsDir.path}/sakhi_profile_photo.jpg');
      await oldPhoto.writeAsString('image');
      await expectLater(
        performStartFresh(
          cancelReminders: () async => throw StateError('OS is busy'),
        ),
        throwsStateError,
      );
      expect(await oldPhoto.exists(), isFalse);
      await expectLater(
        openEncryptedDatabase(),
        throwsA(isA<LocalErasurePendingException>()),
      );
      var cancelled = false;
      await performStartFresh(
        cancelReminders: () async {
          cancelled = true;
        },
      );
      expect(cancelled, isTrue);
      expect(await docsDir.list().toList(), isEmpty);
    });

    test('throws StateError when secure storage refuses the wipe', () async {
      // Storage backend that ignores deleteAll: verification must catch it.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
            (call) async {
              if (call.method == 'readAll') {
                return {'stubborn': 'key'};
              }
              return null; // deleteAll/write are no-ops
            },
          );

      await expectLater(
        performStartFresh(),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('secure storage'),
          ),
        ),
      );
      await expectLater(
        openEncryptedDatabase(),
        throwsA(isA<LocalErasurePendingException>()),
      );
    });
  });
}
