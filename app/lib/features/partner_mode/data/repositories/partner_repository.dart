import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/daos/partner_dao.dart';
import '../../../../core/database/database_provider.dart';

part 'partner_repository.g.dart';

@riverpod
PartnerRepository partnerRepository(Ref ref) {
  return PartnerRepository(ref.watch(appDatabaseProvider).partnerDao);
}

/// Active (non-revoked) partner connections, newest first, live.
///
/// Manual [StreamProvider] — see note in cycle_repository.dart about
/// riverpod_generator 4.x vs drift DataClass types.
final activeConnectionsStreamProvider = StreamProvider<List<PartnerConnection>>(
  (ref) {
    return ref.watch(appDatabaseProvider).partnerDao.watchActive();
  },
);

/// Consent scopes for one connection, live. All rows default to disabled.
final scopesStreamProvider = StreamProvider.family<List<SharedScope>, int>((
  ref,
  connectionId,
) {
  return ref.watch(appDatabaseProvider).partnerDao.watchScopes(connectionId);
});

class PartnerRepository {
  PartnerRepository(this._dao);

  final PartnerDao _dao;

  Stream<List<PartnerConnection>> watchConnections() => _dao.watchActive();

  /// Creates a pairing and seeds every canonical consent scope —
  /// ALL DISABLED. The user opts in per field. Returns the new id.
  ///
  /// [connectionCode] is the 6-digit rendezvous token, NOT the transport
  /// (see CLAUDE.md "Partner pairing").
  Future<int> createConnection({
    required String partnerDeviceId,
    required String connectionCode,
  }) async {
    final id = await _dao.createConnection(
      PartnerConnectionsCompanion.insert(
        partnerDeviceId: partnerDeviceId,
        connectionCode: connectionCode,
      ),
    );
    await _dao.seedScopes(id);
    return id;
  }

  /// Revocation is immediate and local: the row is stamped, scopes cascade.
  Future<void> revokeConnection(int id) => _dao.revoke(id, DateTime.now());

  Future<List<SharedScope>> getScopes(int connectionId) =>
      _dao.getScopes(connectionId);

  Stream<List<SharedScope>> watchScopes(int connectionId) =>
      _dao.watchScopes(connectionId);

  /// Idempotent — never overwrites an existing user choice.
  Future<void> seedScopes(int connectionId) => _dao.seedScopes(connectionId);

  Future<void> setScope(int connectionId, String fieldName, bool enabled) =>
      _dao.setScope(connectionId, fieldName, enabled);

  /// True when [fieldName] is explicitly enabled for this connection.
  /// Unknown connections/fields are treated as NOT shared.
  Future<bool> isFieldEnabled(int connectionId, String fieldName) async {
    final scopes = await _dao.getScopes(connectionId);
    for (final scope in scopes) {
      if (scope.fieldName == fieldName) return scope.isEnabled;
    }
    return false;
  }
}
