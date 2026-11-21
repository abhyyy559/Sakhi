import 'dart:async';

import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/database/database_provider.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/features/partner_mode/data/partner_key_store.dart';
import 'package:sakhi/features/partner_mode/data/partner_sync.dart';
import 'package:sakhi/features/partner_mode/data/repositories/partner_repository.dart';
import 'package:sakhi/features/partner_mode/domain/pairing_crypto.dart';
import 'package:sakhi/features/partner_mode/presentation/providers/partner_providers.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/quick_exit_button.dart';

/// Owner side: shows the pairing QR + manual code, runs the encrypted
/// handshake, and sends the first summary.
///
/// The code on this screen is single-use and expires in 5 minutes. Nothing
/// is transmitted until the partner connects AND the owner confirms the
/// matching confirmation codes aloud.
class PartnerPairingScreen extends ConsumerStatefulWidget {
  const PartnerPairingScreen({super.key, required this.connectionId});

  final int connectionId;

  @override
  ConsumerState<PartnerPairingScreen> createState() =>
      _PartnerPairingScreenState();
}

enum _Phase { starting, waiting, verifying, sending, done, error }

class _PartnerPairingScreenState extends ConsumerState<PartnerPairingScreen> {
  _Phase _phase = _Phase.starting;
  OwnerPairingSession? _session;
  String? _qrJson;
  String? _confirmationCode;
  SecretKey? _sharedKey;
  SimplePublicKey? _peerKey;
  String? _error;
  bool _resync = false;
  bool _started = false;
  late final PartnerKeyStore _keyStore;

  @override
  void initState() {
    super.initState();
    _keyStore = ref.read(partnerRepositoryProvider).keyStore;
    _begin();
  }

  @override
  void dispose() {
    // Quick exit (and any navigation that skips Cancel) must not leave the
    // ephemeral private key behind — the comment in _begin promises it lives
    // only for this session.
    unawaited(_keyStore.delete(PartnerKeyStore.pairingKey()));
    _session?.close();
    super.dispose();
  }

  PartnerKeyStore get _keys => _keyStore;

  Future<void> _begin() async {
    // Double-tapping "Sync now" must not start two sessions sharing one
    // ephemeral-key slot.
    if (_started) return;
    _started = true;
    try {
      final dao = ref.read(appDatabaseProvider).partnerDao;
      // Only a grant that is active RIGHT NOW can be paired. A revoked or
      // expired row may still exist for the audit trail, but must not start
      // a new session.
      final conn = await dao.getActiveConnection(widget.connectionId);
      if (conn == null || !mounted) {
        setState(() {
          _phase = _Phase.error;
          _error = 'This share no longer exists.';
        });
        return;
      }

      final repo = ref.read(partnerRepositoryProvider);
      final keys = _partnerKeys();
      OwnerPairingSession session;
      final stored = await keys.read(PartnerKeyStore.connectionKey(conn.id));
      if (stored != null) {
        // Re-sync: reuse the established key pair so the ceremony is short.
        _resync = true;
        final keyPair = await PairingCrypto.keyPairFromPrivateBytes(stored);
        session = await OwnerPairingSession.forSync(
          keyPair: keyPair,
          manualCode: PairingCrypto.newManualCode(),
          ownerDisplayName: conn.displayName,
        );
      } else {
        session = await OwnerPairingSession.start(
          ownerDisplayName: conn.displayName,
          manualCode: PairingCrypto.newManualCode(),
        );
        // Ephemeral key: lives only for this session. Moved to the
        // connection key on success, deleted on any other exit.
        await keys.write(
          PartnerKeyStore.pairingKey(),
          await PairingCrypto.privateKeyBytes(session.keyPair),
        );
      }
      _session = session;
      await dao.updateConnection(
        conn.id,
        PartnerConnectionsCompanion(
          connectionCode: Value(session.payload.manualCode),
        ),
      );
      final qr = await session.qrJson(conn.displayName);
      if (!mounted) return;
      setState(() {
        _qrJson = qr;
        _phase = _Phase.waiting;
      });
      await repo.recordPairing(conn.id, 'Pairing code generated.');
      _awaitPartner();
    } catch (e) {
      if (!mounted) return;
      // The grant row exists (we loaded it above) — the failure is auditable.
      await ref
          .read(partnerRepositoryProvider)
          .recordPairingFailure(widget.connectionId, 'Pairing failed: $e');
      setState(() {
        _phase = _Phase.error;
        _error = 'Could not start pairing: $e';
      });
    }
  }

  PartnerKeyStore _partnerKeys() => _keys;

  Future<void> _awaitPartner() async {
    final session = _session;
    if (session == null) return;
    try {
      final peerKey = await session.awaitPartnerHello();
      final ownPub = await PairingCrypto.publicKeyBytes(session.keyPair);
      final code = PairingCrypto.confirmationCode(ownPub, peerKey.bytes);
      final key = await PairingCrypto.sharedSecret(
        ownKeyPair: session.keyPair,
        peerPublicKey: peerKey,
      );
      if (!mounted) return;
      setState(() {
        _peerKey = peerKey;
        _confirmationCode = code;
        _sharedKey = key;
        _phase = _Phase.verifying;
      });
    } on PairingExpiredException {
      if (!mounted) return;
      await ref
          .read(partnerRepositoryProvider)
          .recordPairingFailure(
            widget.connectionId,
            'Pairing code expired before the partner connected.',
          );
      setState(() {
        _phase = _Phase.error;
        _error = 'The code expired. Go back and generate a fresh one.';
      });
    } catch (e) {
      if (!mounted) return;
      await ref
          .read(partnerRepositoryProvider)
          .recordPairingFailure(widget.connectionId, 'Pairing failed: $e');
      setState(() {
        _phase = _Phase.error;
        _error = 'Pairing failed: $e';
      });
    }
  }

  /// The owner confirmed the codes match aloud: send the encrypted summary.
  Future<void> _codesMatch() async {
    final session = _session;
    final key = _sharedKey;
    if (session == null || key == null) return;
    setState(() => _phase = _Phase.sending);
    try {
      // Re-check consent at the send boundary. The grant can be revoked or
      // expire while the QR is on screen; a stale in-memory session/key must
      // not be able to push health data after consent ended.
      final dao = ref.read(appDatabaseProvider).partnerDao;
      final live = await dao.getActiveConnection(widget.connectionId);
      if (live == null || !mounted) {
        await _consentEnded();
        return;
      }
      final repo = ref.read(partnerRepositoryProvider);
      final summary = (await ref.read(
        livePartnerSummaryProvider(widget.connectionId).future,
      )).withExpiry(live.expiresAt);
      // Audit the attempt BEFORE the bytes leave: a crash mid-send must
      // still leave evidence the partner may have received data.
      await repo.recordSummarySending(widget.connectionId);
      await session.sendSummary(key, summary);
      final keys = _partnerKeys();
      if (!_resync) {
        // Promote THIS session's in-memory key, not whatever happens to be
        // in the shared ephemeral slot — a second pairing screen could have
        // overwritten it.
        await keys.write(
          PartnerKeyStore.connectionKey(widget.connectionId),
          await PairingCrypto.privateKeyBytes(session.keyPair),
        );
        await keys.delete(PartnerKeyStore.pairingKey());
      }
      await dao.updateConnection(
        widget.connectionId,
        PartnerConnectionsCompanion(
          peerPublicKey: Value(PairingCrypto.b64UrlEncode(_peerKey!.bytes)),
          lastSyncedAt: Value(DateTime.now()),
        ),
      );
      await repo.recordSync(widget.connectionId, summary.toJson());
      if (!mounted) return;
      setState(() => _phase = _Phase.done);
    } catch (e) {
      if (!mounted) return;
      await ref
          .read(partnerRepositoryProvider)
          .recordPairingFailure(widget.connectionId, 'Summary send failed: $e');
      setState(() {
        _phase = _Phase.error;
        _error = 'Could not send the summary: $e';
      });
    }
  }

  /// The grant was revoked/expired while a session was open: close the
  /// socket, forget the in-memory key and refuse to send. Revocation also
  /// deletes the stored key; this closes the remaining in-memory gap so
  /// "one-tap revoke" really is immediate.
  Future<void> _consentEnded() async {
    final session = _session;
    _session = null;
    _sharedKey = null;
    await session?.close();
    if (!mounted) return;
    setState(() {
      _phase = _Phase.error;
      _error = 'Sharing was stopped or expired. Nothing was sent.';
    });
  }

  Future<void> _cancel() async {
    await _partnerKeys().delete(PartnerKeyStore.pairingKey());
    await _session?.close();
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    // Watch the live consent grant: a revoke/expiry from the Partner screen
    // must kill an in-flight pairing session, not just block future ones.
    ref.listen<AsyncValue<PartnerConnection?>>(
      activeConnectionProvider,
      (previous, next) {
        if (previous == null || next.isLoading || _session == null) return;
        final conn = next.value;
        if (conn == null || conn.id != widget.connectionId) {
          unawaited(_consentEnded());
        }
      },
    );
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: SakhiColors.background,
      appBar: AppBar(
        title: const Text('Pair a device'),
        backgroundColor: Colors.transparent,
        actions: const [QuickExitButton()],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: _body(theme),
        ),
      ),
    );
  }

  Widget _body(ThemeData theme) {
    switch (_phase) {
      case _Phase.starting:
        return _status(theme, 'Preparing a secure code…', true);
      case _Phase.waiting:
        return _waiting(theme);
      case _Phase.verifying:
        return _verifying(theme);
      case _Phase.sending:
        return _status(theme, 'Sending the encrypted summary…', true);
      case _Phase.done:
        return _done(theme);
      case _Phase.error:
        return _errorBody(theme);
    }
  }

  Widget _status(ThemeData theme, String text, bool spinner) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 64),
        child: Column(
          children: [
            if (spinner) const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(text, style: theme.textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }

  Widget _waiting(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _resync ? 'Sync an update' : 'Let them scan this',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'On their phone: open Sakhi → Partner → "View a shared cycle" → '
          'scan. You both need to be on the same Wi-Fi.',
          style: theme.textTheme.bodyMedium?.copyWith(color: SakhiColors.muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        Center(
          child: Container(
            decoration: sakhiCardDecoration(),
            padding: const EdgeInsets.all(20),
            child: _qrJson == null
                ? const SizedBox(
                    width: 200,
                    height: 200,
                    child: Center(child: CircularProgressIndicator()),
                  )
                : QrImageView(
                    data: _qrJson!,
                    version: QrVersions.auto,
                    size: 220,
                  ),
          ),
        ),
        const SizedBox(height: 20),
        Container(
          decoration: sakhiCardDecoration(),
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(
                'No camera? They can enter this code:',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: SakhiColors.muted,
                ),
              ),
              const SizedBox(height: 8),
              SelectableText(
                _session?.payload.manualCode ?? '…',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 6,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'They also need the connection details — ask them to tap '
                '"Enter code manually" and type these:',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: SakhiColors.muted,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              SelectableText(
                'Address: ${_session?.payload.host}\n'
                'Port: ${_session?.payload.port}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'This code expires in 5 minutes and works once. '
          'It is shown here only — never sent by message or email.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: SakhiColors.muted,
            fontStyle: FontStyle.italic,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        Center(
          child: Column(
            children: [
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(height: 8),
              Text(
                'Waiting for them to connect…',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        TextButton(onPressed: _cancel, child: const Text('Cancel')),
      ],
    );
  }

  Widget _verifying(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Check the code together',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Ask them to read the code on their screen aloud. '
          'Only continue if it matches exactly — this proves you are '
          'connected to each other, not someone else on the network.',
          style: theme.textTheme.bodyMedium?.copyWith(color: SakhiColors.muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        Container(
          decoration: sakhiCardDecoration(),
          padding: const EdgeInsets.symmetric(vertical: 28),
          child: Text(
            _confirmationCode ?? '…',
            style: theme.textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 4,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _codesMatch,
          child: const Text('The codes match — send'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _cancel,
          child: const Text("They don't match — stop"),
        ),
      ],
    );
  }

  Widget _done(ThemeData theme) {
    return Column(
      children: [
        const SizedBox(height: 40),
        Icon(
          Icons.check_circle_outline,
          size: 72,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: 16),
        Text(
          'Shared',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'They can now see exactly what you approved — nothing more. '
          'You can stop sharing anytime from the Partner tab.',
          style: theme.textTheme.bodyMedium?.copyWith(color: SakhiColors.muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => context.go('/partner'),
          child: const Text('Done'),
        ),
      ],
    );
  }

  Widget _errorBody(ThemeData theme) {
    return Column(
      children: [
        const SizedBox(height: 40),
        Icon(Icons.error_outline, size: 72, color: theme.colorScheme.error),
        const SizedBox(height: 16),
        Text(
          _error ?? 'Something went wrong.',
          style: theme.textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => context.pop(),
          child: const Text('Go back'),
        ),
      ],
    );
  }
}
