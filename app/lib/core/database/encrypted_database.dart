import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;

import '../utils/stale_temp_files.dart';
import 'device_secure_storage.dart';

/// Secure-storage key for the per-install 256-bit database encryption key.
const databaseKeyStorageKey = 'sakhi_db_key_v1';

/// Name of the app's SQLite file inside the app documents directory.
const databaseFileName = 'sakhi.sqlite';

/// Suffix for the encrypted migration copy (deleted on success or retry).
const migrationTempSuffix = '.migrating';

/// Suffix for the pre-migration plaintext backup (deleted after verify).
const plaintextBackupSuffix = '.plaintext-bak';

const _erasureMarkerName = 'sakhi-erasure-pending';

/// A confirmed erase was interrupted. Never open a partially erased session.
class LocalErasurePendingException implements Exception {
  const LocalErasurePendingException();
}

/// The database file is encrypted but this install's key does not decrypt
/// it — the key was lost/rotated (keychain cleared, restore edge case) or
/// the file is damaged. Unrecoverable by design: the UI must offer the
/// verified start-fresh path, never a key-recovery flow.
class DatabaseKeyMismatchException implements Exception {
  const DatabaseKeyMismatchException([this.detail = '']);
  final String detail;

  @override
  String toString() =>
      'DatabaseKeyMismatchException: this install cannot unlock the saved '
      'database. ${detail.isEmpty ? '' : '($detail)'}';
}

/// The bundled SQLite cannot encrypt, or a database file that must be
/// encrypted is plaintext. Thrown fail-closed: the app must NEVER silently
/// write health data to a plaintext file (e.g. if a build ever ships without
/// the sqlite3mc build-hook output).
class DatabaseNotEncryptedException implements Exception {
  const DatabaseNotEncryptedException([this.detail = '']);
  final String detail;

  @override
  String toString() =>
      'DatabaseNotEncryptedException: refusing to use a plaintext database. '
      '${detail.isEmpty ? '' : '($detail)'}';
}

/// Reads the per-install 256-bit database key from secure storage
/// (iOS Keychain / Android Keystore), generating and persisting it on first
/// launch.
///
/// If the key is ever lost (keychain cleared), the database is unrecoverable
/// by design. Callers must surface the start-fresh flow, never key recovery.
/// The key value is never logged.
Future<String>? _pendingKey;

Future<String> ensureDatabaseKey() =>
    _pendingKey ??= _readOrCreateKey().whenComplete(() => _pendingKey = null);

Future<String> _readOrCreateKey() async {
  var encoded = await deviceSecureStorage.read(key: databaseKeyStorageKey);
  if (encoded == null) {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    encoded = base64Encode(bytes);
    await deviceSecureStorage.write(key: databaseKeyStorageKey, value: encoded);
  }
  return encoded;
}

/// Raw hex form of the database key, for `PRAGMA hexkey = '<hex>'`.
String databaseKeyToHex(String base64Key) {
  try {
    final bytes = base64Decode(base64Key);
    if (bytes.length == 32) {
      return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    }
  } on FormatException {
    // Treat a malformed stored key just like a lost one.
  }
  throw const DatabaseKeyMismatchException('invalid stored key');
}

/// Selects the SQLCipher v4-compatible cipher. Must run BEFORE any
/// `PRAGMA hexkey` / `hexrekey` on every connection — the cipher choice is
/// per-connection, so every open path (create, migrate, verify, tests) must
/// apply it identically or files become unreadable.
void applyCipherPragmas(sqlite3.Database db) {
  db.execute("PRAGMA cipher = 'sqlcipher';");
  db.execute('PRAGMA legacy = 4;');
}

/// True when [file] is a readable plaintext SQLite database (16-byte
/// `"SQLite format 3\0"` header). Encrypted, empty, and non-database files
/// all return false.
bool isPlaintextDatabase(File file) {
  if (!file.existsSync()) return false;
  final reader = file.openSync();
  try {
    return String.fromCharCodes(reader.readSync(16)) == 'SQLite format 3\x00';
  } finally {
    reader.closeSync();
  }
}

/// Fail-closed guard against the silent-plaintext trap: if the bundled
/// SQLite has no cipher support, `PRAGMA cipher` reads back empty (stock
/// SQLite silently ignores the unknown pragma) and the database must NOT
/// be used.
void assertCipherAvailable(sqlite3.Database db) {
  if (db.select('PRAGMA cipher;').isEmpty) {
    throw const DatabaseNotEncryptedException(
      'bundled SQLite reports no cipher — refusing to write plaintext',
    );
  }
}

void _assertReadable(sqlite3.Database db) {
  try {
    db.execute('SELECT count(*) FROM sqlite_master;');
  } on sqlite3.SqliteException catch (e) {
    // Busy, read-only and temporary I/O errors are retryable, not lost keys.
    if (e.resultCode != sqlite3.SqlError.SQLITE_NOTADB &&
        e.resultCode != sqlite3.SqlError.SQLITE_CORRUPT) {
      rethrow;
    }
    throw DatabaseKeyMismatchException(e.message);
  }
}

/// Opens [file] with [hexKey] and verifies the key actually decrypts it.
/// Throws [DatabaseKeyMismatchException] on a wrong key / damaged file and
/// [DatabaseNotEncryptedException] when the file is plaintext at rest.
void verifyDatabaseKey(File file, String hexKey) {
  final db = sqlite3.sqlite3.open(file.path);
  try {
    applyCipherPragmas(db);
    assertCipherAvailable(db);
    db.execute("PRAGMA hexkey = '$hexKey';");
    _assertReadable(db);
    if (isPlaintextDatabase(file)) {
      throw const DatabaseNotEncryptedException(
        'key accepted but file is plaintext at rest',
      );
    }
  } finally {
    db.close();
  }
}

/// Row counts for every user table — used to prove a migration moved all
/// data. Schema-agnostic: reads table names from sqlite_master.
Map<String, int> tableRowCounts(sqlite3.Database db) {
  final counts = <String, int>{};
  final tables = db.select(
    "SELECT name FROM sqlite_master "
    "WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
  );
  for (final row in tables) {
    final name = row['name'] as String;
    final escaped = name.replaceAll('"', '""');
    final result = db.select('SELECT COUNT(*) AS c FROM "$escaped";');
    counts[name] = result.first['c'] as int;
  }
  return counts;
}

bool _mapsEqual(Map<String, int> a, Map<String, int> b) {
  if (a.length != b.length) return false;
  for (final key in a.keys) {
    if (b[key] != a[key]) return false;
  }
  return true;
}

/// Crash-safe plaintext → encrypted migration.
///
/// Only call when [plaintext] is a readable plaintext SQLite file:
///  1. Copy to `<name>.migrating` (the original is untouched).
///  2. Open the copy WITHOUT a key and `PRAGMA hexrekey` it in place
///     (sqlite3mc encrypts plaintext databases in place; the copy keeps
///     the original safe).
///  3. Verify: reopen the copy with the key, confirm every user table's
///     row count matches the source, and the header is no longer plaintext.
///  4. Rename the original to `<name>.plaintext-bak`, promote the copy,
///     delete the backup. Renames are atomic; a crash between them is
///     repaired by [prepareDatabaseFile] on the next launch.
///
/// Any failure deletes the temp copy and rethrows — the original plaintext
/// file is left intact so migration retries on the next launch.
Future<void> migratePlaintextToEncrypted({
  required File plaintext,
  required String hexKey,
}) async {
  final tmp = File('${plaintext.path}$migrationTempSuffix');
  final backup = File('${plaintext.path}$plaintextBackupSuffix');
  await _deleteDatabaseFiles(tmp);

  try {
    final source = sqlite3.sqlite3.open(plaintext.path);
    late final Map<String, int> expectedCounts;
    try {
      // Fold committed WAL frames (including updates that do not change row
      // counts) into the main file before copying it. Refuse a busy source.
      final mode = source
          .select('PRAGMA journal_mode = DELETE;')
          .single
          .values
          .first;
      if (mode != 'delete') {
        throw StateError('Could not checkpoint the database for migration');
      }
      source.execute('BEGIN EXCLUSIVE');
      expectedCounts = tableRowCounts(source);
      await plaintext.copy(tmp.path);
    } finally {
      source.close();
    }

    final migrating = sqlite3.sqlite3.open(tmp.path);
    try {
      applyCipherPragmas(migrating);
      assertCipherAvailable(migrating);
      // hexrekey on a plaintext database encrypts it; requires non-WAL mode.
      migrating.execute('PRAGMA journal_mode = DELETE;');
      migrating.execute("PRAGMA hexrekey = '$hexKey';");
    } finally {
      migrating.close();
    }

    // Verify the encrypted copy before it replaces anything.
    verifyDatabaseKey(tmp, hexKey);
    final check = sqlite3.sqlite3.open(tmp.path);
    try {
      applyCipherPragmas(check);
      check.execute("PRAGMA hexkey = '$hexKey';");
      final actualCounts = tableRowCounts(check);
      if (!_mapsEqual(expectedCounts, actualCounts)) {
        throw const DatabaseNotEncryptedException(
          'migration row counts do not match the plaintext source',
        );
      }
    } finally {
      check.close();
    }
    if (isPlaintextDatabase(tmp)) {
      throw const DatabaseNotEncryptedException(
        'migration produced a plaintext file',
      );
    }

    await plaintext.rename(backup.path);
    await tmp.rename(plaintext.path);
    await backup.delete();
  } catch (_) {
    await _deleteDatabaseFiles(tmp);
    rethrow;
  }
}

/// Creates a fresh encrypted database file (used by tests and first-run
/// verification). Applies the cipher pragmas and key before any write so
/// the file is encrypted from the first page.
void createEncryptedDatabase(File file, String hexKey) {
  if (file.existsSync()) file.deleteSync();
  final db = sqlite3.sqlite3.open(file.path);
  try {
    applyCipherPragmas(db);
    assertCipherAvailable(db);
    db.execute("PRAGMA hexkey = '$hexKey';");
    db.execute('PRAGMA foreign_keys = ON;');
    // Force page 1 to be written while the key is active.
    db.execute('CREATE TABLE _sakhi_init (id INTEGER PRIMARY KEY);');
  } finally {
    db.close();
  }
}

/// Prepares the database file before drift opens it:
/// first run (no file) → nothing to do, drift creates it encrypted;
/// plaintext file → crash-safe migration; already encrypted → untouched.
/// Also repairs a crash between the migration renames and sweeps stale
/// temp files.
Future<void> prepareDatabaseFile(File dbFile, String hexKey) async {
  final tmp = File('${dbFile.path}$migrationTempSuffix');
  final backup = File('${dbFile.path}$plaintextBackupSuffix');

  // Crash landed between "original → backup" and "copy → original":
  // the backup IS the database; restore it and retry migration.
  if (!await dbFile.exists() && await backup.exists()) {
    await backup.rename(dbFile.path);
  }
  await _deleteDatabaseFiles(tmp);
  // A leftover backup with a healthy encrypted main file is safe to drop.
  if (await backup.exists() && await dbFile.exists()) {
    // Do not discard the original until the promoted database can actually
    // be read with this install's key, including after an interrupted launch.
    if (await dbFile.length() == 0) {
      throw const DatabaseKeyMismatchException('empty migration copy');
    }
    verifyDatabaseKey(dbFile, hexKey);
    await _deleteDatabaseFiles(backup);
  }

  if (!await dbFile.exists()) return; // first run
  if (isPlaintextDatabase(dbFile)) {
    await migratePlaintextToEncrypted(plaintext: dbFile, hexKey: hexKey);
  }
}

/// Opens the app database with SQLCipher (SQLite3MultipleCiphers, SQLCipher
/// v4-compatible) using the per-install key from secure storage.
///
/// Every connection applies the cipher pragmas BEFORE the key, then verifies:
/// wrong key → [DatabaseKeyMismatchException] (typed, for the key-loss
/// flow); missing cipher support or plaintext at rest →
/// [DatabaseNotEncryptedException] (fail closed, never silent plaintext).
/// The key value is never logged.
Future<DatabaseConnection> openEncryptedDatabase() async {
  final dir = await getApplicationDocumentsDirectory();
  if (await File(p.join(dir.path, _erasureMarkerName)).exists()) {
    throw const LocalErasurePendingException();
  }
  await prepareDeviceSecureStorage();
  final hexKey = databaseKeyToHex(await ensureDatabaseKey());
  final file = File(p.join(dir.path, databaseFileName));
  await prepareDatabaseFile(file, hexKey);

  return DatabaseConnection(
    NativeDatabase.createInBackground(
      file,
      setup: (db) {
        applyCipherPragmas(db);
        assertCipherAvailable(db);
        db.execute("PRAGMA hexkey = '$hexKey';");
        // SQLite does NOT enforce foreign keys unless asked — without this,
        // every onDelete: cascade / setNull in the schema is silently inert.
        db.execute('PRAGMA foreign_keys = ON;');

        _assertReadable(db);
      },
    ),
  );
}

/// SQLite can leave auxiliary files after an interrupted write or migration.
Iterable<File> _databaseFiles(File database) sync* {
  for (final suffix in const ['', '-wal', '-shm', '-journal']) {
    yield File('${database.path}$suffix');
  }
}

Future<void> _deleteDatabaseFiles(File database) async {
  for (final file in _databaseFiles(database)) {
    if (await file.exists()) await file.delete();
  }
}

Future<void> markLocalErasurePending() async {
  final dir = await getApplicationDocumentsDirectory();
  await File(p.join(dir.path, _erasureMarkerName))
      .writeAsString('1', flush: true);
}

/// Erase files owned by this install. The caller must first stop all writers.
/// The durable intent prevents startup from opening partially erased data if
/// the device shuts down or a storage operation fails midway through a reset.
Future<void> performStartFresh({
  Future<void> Function()? cancelReminders,
}) async {
  final dir = await getApplicationDocumentsDirectory();
  final marker = File(p.join(dir.path, _erasureMarkerName));
  await marker.writeAsString('1', flush: true);
  final files = [
    for (final suffix in const ['', migrationTempSuffix, plaintextBackupSuffix])
      ..._databaseFiles(File(p.join(dir.path, '$databaseFileName$suffix'))),
    File(p.join(dir.path, 'sakhi_profile_photo.jpg')),
    File(p.join(dir.path, 'sakhi_profile_photo.jpg.tmp')),
  ];
  for (final file in files) {
    if (await file.exists()) await file.delete();
  }
  await eraseTemporaryData();

  final prefs = await SharedPreferences.getInstance();
  if (!await prefs.clear()) throw StateError('Preferences could not be erased');
  await eraseDeviceSecureStorage();

  // Re-read persistent preferences, not just the cache updated by clear().
  await prefs.reload();
  if (prefs.getKeys().isNotEmpty) {
    throw StateError('Preferences could not be erased');
  }
  for (final file in files) {
    if (await file.exists()) throw StateError('A local data file remains');
  }
  // Local files and keys are already gone if the OS refuses cancellation.
  // Keep the durable intent until it has removed old lock-screen reminders.
  if (cancelReminders != null) await cancelReminders();
  await marker.delete();
}
