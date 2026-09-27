import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Secure-storage key for the per-install 256-bit database encryption key.
const databaseKeyStorageKey = 'sakhi_db_key_v1';

/// Reads the per-install 256-bit database key from secure storage
/// (iOS Keychain / Android Keystore), generating and persisting it on first
/// launch.
///
/// The key is generated and stored NOW — before SQLCipher lands — so the
/// SQLCipher swap is a pure mechanical change later: SQLCipher reads this
/// same key via `PRAGMA key = "x'<hex>'"`.
///
/// If the key is ever lost (keychain cleared), the database is unrecoverable
/// by design. Surface a "start fresh" flow, never a key-recovery flow.
Future<String> ensureDatabaseKey() async {
  const storage = FlutterSecureStorage();
  var encoded = await storage.read(key: databaseKeyStorageKey);
  if (encoded == null) {
    final bytes = List<int>.generate(32, (_) => Random.secure().nextInt(256));
    encoded = base64Encode(bytes);
    await storage.write(key: databaseKeyStorageKey, value: encoded);
  }
  return encoded;
}

/// Raw hex form of the database key, for `PRAGMA key = "x'<hex>'"`.
String databaseKeyToHex(String base64Key) {
  return base64Decode(base64Key)
      .map((b) => b.toRadixString(16).padLeft(2, '0'))
      .join();
}

/// Opens the app database.
///
/// >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
/// TODO(SQLCipher) — MUST HAPPEN BEFORE ANY STORE SUBMISSION:
/// Replace the stock `NativeDatabase` below with `sqlcipher_flutter_libs`.
/// The key plumbing is already in place — the swap looks like this:
///
/// ```dart
/// final hex = databaseKeyToHex(await ensureDatabaseKey());
/// return DatabaseConnection(
///   NativeDatabase.createInBackground(
///     file,
///     setup: (db) {
///       // Requires a SQLCipher-enabled sqlite3.
///       db.execute("PRAGMA key = \"x'$hex'\";");
///       // Fails fast if the key is wrong — do not swallow this.
///       db.execute('SELECT count(*) FROM sqlite_master;');
///     },
///   ),
/// );
/// ```
///
/// Notes:
/// - `sqlcipher_flutter_libs` must replace the stock sqlite3 on BOTH
///   platforms. On iOS this means the SQLCipher pod — verify with a
///   RELEASE-mode smoke test; debug builds can silently fall back.
/// - No network code in this layer. Zero. No analytics.
/// >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
/// Deletes the local database file, if it exists.
///
/// Used by the start-fresh recovery path. The data simply ceases to exist
/// on this device — nothing is uploaded or synced anywhere.
Future<void> deleteAppDatabase() async {
  final dir = await getApplicationDocumentsDirectory();
  final file = File(p.join(dir.path, 'sakhi.sqlite'));
  if (await file.exists()) {
    await file.delete();
  }
}

Future<DatabaseConnection> openEncryptedDatabase() async {
  // Generate/persist the key now so installs created before the SQLCipher
  // swap already have a key ready when it lands.
  await ensureDatabaseKey();

  final dir = await getApplicationDocumentsDirectory();
  final file = File(p.join(dir.path, 'sakhi.sqlite'));

  // MVP preview: stock sqlite. See TODO(SQLCipher) above.
  return DatabaseConnection(
    NativeDatabase.createInBackground(
      file,
      // SQLite does NOT enforce foreign keys unless asked — without this,
      // every onDelete: cascade / setNull in the schema is silently inert
      // and invalid FK references insert without error. Keep this inside the
      // SQLCipher TODO block when the swap lands so it doesn't regress.
      setup: (db) => db.execute('PRAGMA foreign_keys = ON;'),
    ),
  );
}
