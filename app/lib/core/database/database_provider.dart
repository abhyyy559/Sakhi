import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'app_database.dart';
import 'encrypted_database.dart';

part 'database_provider.g.dart';

/// The app database, opened lazily and kept alive for the app's lifetime.
///
/// The underlying file opens on first query via [openEncryptedDatabase]
/// (see `encrypted_database.dart`) — the provider itself is synchronous.
/// Closed when the provider is disposed (app shutdown).
@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) {
  final db = AppDatabase(DatabaseConnection.delayed(openEncryptedDatabase()));
  ref.onDispose(() => db.close().ignore());
  return db;
}
