import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sakhi/core/database/device_secure_storage.dart';

/// X25519 private-key storage for partner pairing.
///
/// Keys live in the OS keychain/keystore via flutter_secure_storage — never
/// in the database, never in SharedPreferences. Revocation deletes the key,
/// which is what makes "stop sharing" immediate and local: without the
/// private key no further sync session can be established.
///
/// Key naming:
/// - `sakhi_pairing_privkey` — owner's ephemeral key for the live pairing
///   session (deleted when the session ends, one way or another).
/// - `sakhi_partner_privkey_<connectionId>` — owner's key for an
///   established connection (re-syncs reuse it).
/// - `sakhi_incoming_pairing_privkey` — partner-side ephemeral key.
/// - `sakhi_incoming_privkey_<shareId>` — partner-side key for re-syncs.
abstract class PartnerKeyStore {
  Future<void> write(String key, List<int> privateKeyBytes);
  Future<List<int>?> read(String key);
  Future<void> delete(String key);

  static String pairingKey() => 'sakhi_pairing_privkey';
  static String connectionKey(int connectionId) =>
      'sakhi_partner_privkey_$connectionId';
  static String incomingPairingKey() => 'sakhi_incoming_pairing_privkey';
  static String incomingKey(int shareId) => 'sakhi_incoming_privkey_$shareId';
}

/// Production implementation backed by the OS secure storage.
///
/// Private keys are base64url-encoded for storage; the raw bytes never hit
/// a log. A fixed prefix namespaces every entry.
class SecurePartnerKeyStore implements PartnerKeyStore {
  SecurePartnerKeyStore([FlutterSecureStorage? storage])
    : _storage = storage ?? deviceSecureStorage;

  final FlutterSecureStorage _storage;

  @override
  Future<void> write(String key, List<int> privateKeyBytes) => _storage.write(
    key: key,
    value: base64Url.encode(privateKeyBytes).replaceAll('=', ''),
  );

  @override
  Future<List<int>?> read(String key) async {
    final raw = await _storage.read(key: key);
    return raw == null ? null : base64Url.decode(base64Url.normalize(raw));
  }

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// In-memory fake for unit tests. Behaves like the real store minus the
/// OS keychain; lets tests assert revocation actually deletes keys.
class InMemoryPartnerKeyStore implements PartnerKeyStore {
  final Map<String, List<int>> _keys = {};

  @override
  Future<void> write(String key, List<int> privateKeyBytes) async {
    _keys[key] = List.of(privateKeyBytes);
  }

  @override
  Future<List<int>?> read(String key) async => _keys[key];

  @override
  Future<void> delete(String key) async {
    _keys.remove(key);
  }

  bool contains(String key) => _keys.containsKey(key);
}
