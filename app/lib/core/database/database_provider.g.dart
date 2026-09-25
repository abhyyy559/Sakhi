// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app database, opened lazily and kept alive for the app's lifetime.
///
/// The underlying file opens on first query via [openEncryptedDatabase]
/// (see `encrypted_database.dart`) — the provider itself is synchronous.
/// Closed when the provider is disposed (app shutdown).

@ProviderFor(appDatabase)
final appDatabaseProvider = AppDatabaseProvider._();

/// The app database, opened lazily and kept alive for the app's lifetime.
///
/// The underlying file opens on first query via [openEncryptedDatabase]
/// (see `encrypted_database.dart`) — the provider itself is synchronous.
/// Closed when the provider is disposed (app shutdown).

final class AppDatabaseProvider
    extends $FunctionalProvider<AppDatabase, AppDatabase, AppDatabase>
    with $Provider<AppDatabase> {
  /// The app database, opened lazily and kept alive for the app's lifetime.
  ///
  /// The underlying file opens on first query via [openEncryptedDatabase]
  /// (see `encrypted_database.dart`) — the provider itself is synchronous.
  /// Closed when the provider is disposed (app shutdown).
  AppDatabaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appDatabaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appDatabaseHash();

  @$internal
  @override
  $ProviderElement<AppDatabase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppDatabase create(Ref ref) {
    return appDatabase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppDatabase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppDatabase>(value),
    );
  }
}

String _$appDatabaseHash() => r'46794ef4012e827e4b07cfa3b25856c0d78c2022';
