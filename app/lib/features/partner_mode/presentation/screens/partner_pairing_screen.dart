import 'dart:async';

import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/database/database_provider.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/features/partner_mode/data/partner_key_store.dart';
import 'package:sakhi/features/partner_mode/data/partner_sync.dart';
import 'package:sakhi/features/partner_mode/data/repositories/partner_repository.dart';
import 'package:sakhi/features/partner_mode/domain/pairing_crypto.dart';
import 'package:sakhi/features/partner_mode/presentation/providers/partner_providers.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/quick_exit_button.dart';
import 'package:sakhi/motion/motion.dart';

const _softBeige = Color(0xFFF4E9E2);
const _roseTintSoft = Color(0xFFFBE7EA);

TextStyle _serif(double size) => TextStyle(
  fontFamily: 'Fraunces',
  fontFamilyFallback: const ['serif'],
  fontSize: size,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.5,
  color: Redesign.ink,
);

Widget _softCard(
  Widget child, {
  EdgeInsetsGeometry padding = const EdgeInsets.all(20),
}) => Container(
  padding: padding,
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(Redesign.radius),
    border: Border.all(color: Redesign.hairline),
  ),
  child: child,
);

Widget _pillButton(String label, VoidCallback? onPressed) => SizedBox(
  width: double.infinity,
  height: 56,
  child: FilledButton(
    style: FilledButton.styleFrom(
      backgroundColor: Redesign.rose,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      textStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
      elevation: 0,
    ),
    onPressed: onPressed,
    child: Text(label),
  ),
);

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
          .recordPairingFailure(
            widget.connectionId,
            'Pairing failed. Please try again.',
          );
      setState(() {
        _phase = _Phase.error;
        _error = 'Could not start pairing. Please try again.';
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
          .recordPairingFailure(
            widget.connectionId,
            'Pairing failed. Please try again.',
          );
      setState(() {
        _phase = _Phase.error;
        _error = 'Pairing failed. Please try again.';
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
          .recordPairingFailure(
            widget.connectionId,
            'Summary send failed. Please try again.',
          );
      setState(() {
        _phase = _Phase.error;
        _error = 'Could not send the summary. Please try again.';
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
    ref.listen<AsyncValue<PartnerConnection?>>(activeConnectionProvider, (
      previous,
      next,
    ) {
      if (previous == null || next.isLoading || _session == null) return;
      final conn = next.value;
      if (conn == null || conn.id != widget.connectionId) {
        unawaited(_consentEnded());
      }
    });
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Redesign.paper,
      appBar: AppBar(
        title: Text('Pair a device', style: _serif(20)),
        backgroundColor: Colors.transparent,
        leading: PopOnTap(
          onTap: _cancel,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Redesign.hairline),
              ),
              child: Icon(Icons.close, size: 18, color: Redesign.ink),
            ),
          ),
        ),
        actions: const [QuickExitButton()],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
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
        padding: const EdgeInsets.symmetric(vertical: 96),
        child: Column(
          children: [
            if (spinner)
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Redesign.rose,
                ),
              ),
            const SizedBox(height: 20),
            Text(text, style: _serif(22), textAlign: TextAlign.center),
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
          style: _serif(32),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Text(
          'On their phone: open Sakhi → Partner → "View a shared cycle" → '
          'scan. You both need to be on the same Wi-Fi.',
          style: TextStyle(fontSize: 15, height: 1.5, color: Redesign.muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 22),
        Center(
          child: _softCard(
            _qrJson == null
                ? const SizedBox(
                    width: 200,
                    height: 200,
                    child: Center(
                      child: CircularProgressIndicator(color: Redesign.rose),
                    ),
                  )
                : QrImageView(
                    data: _qrJson!,
                    version: QrVersions.auto,
                    size: 220,
                  ),
          ),
        ),
        const SizedBox(height: 20),
        _softCard(
          Column(
            children: [
              Text(
                'No camera? They can enter this code:',
                style: TextStyle(fontSize: 14, color: Redesign.muted),
              ),
              const SizedBox(height: 10),
              SelectableText(
                _session?.payload.manualCode ?? '…',
                style: TextStyle(
                  fontFamily: 'Fraunces',
                  fontFamilyFallback: ['serif'],
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 6,
                  color: Redesign.ink,
                ),
              ),
              const SizedBox(height: 10),
              Divider(height: 1, color: Redesign.hairline),
              const SizedBox(height: 10),
              Text(
                'They also need the connection details — ask them to tap '
                '"Enter code manually" and type these:',
                style: TextStyle(fontSize: 13, color: Redesign.muted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              SelectableText(
                'Address: ${_session?.payload.host}\n'
                'Port: ${_session?.payload.port}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                  color: Redesign.ink,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'This code expires in 5 minutes and works once. '
          'It is shown here only — never sent by message or email.',
          style: TextStyle(
            fontSize: 13,
            color: Redesign.muted,
            fontStyle: FontStyle.italic,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        Center(
          child: Column(
            children: [
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Redesign.rose,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Waiting for them to connect…',
                style: TextStyle(fontSize: 14, color: Redesign.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: PopOnTap(
            onTap: _cancel,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 10, horizontal: 20),
              child: Text(
                'Cancel',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Redesign.rose,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _verifying(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Do the codes match?',
          style: _serif(32),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Text(
          'Check that this phone and theirs show the same code. '
          'Ask them to read the code on their screen aloud — only continue '
          'if it matches exactly.',
          style: TextStyle(fontSize: 15, height: 1.5, color: Redesign.muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
          decoration: BoxDecoration(
            color: _softBeige,
            borderRadius: BorderRadius.circular(Redesign.radius),
          ),
          child: Column(
            children: [
              Text(
                'On this phone',
                style: TextStyle(fontSize: 13, color: Redesign.muted),
              ),
              const SizedBox(height: 8),
              Text(
                _confirmationCode ?? '…',
                style: TextStyle(
                  fontFamily: 'Fraunces',
                  fontFamilyFallback: ['serif'],
                  fontSize: 46,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 6,
                  color: Redesign.ink,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Nothing is sent until you confirm they match.',
          style: TextStyle(fontSize: 13, color: Redesign.muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 26),
        _pillButton('The codes match — send', _codesMatch),
        const SizedBox(height: 10),
        SizedBox(
          height: 52,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _roseTintSoft,
              foregroundColor: Redesign.roseDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              textStyle: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
              elevation: 0,
            ),
            onPressed: _cancel,
            child: const Text("They don't match — stop"),
          ),
        ),
      ],
    );
  }

  Widget _done(ThemeData theme) {
    return Column(
      children: [
        const SizedBox(height: 56),
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(
            color: Redesign.mintSurface,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 36,
            color: Color(0xFF4F7A63),
          ),
        ),
        const SizedBox(height: 20),
        Text('Shared', style: _serif(32)),
        const SizedBox(height: 10),
        Text(
          'They can now see exactly what you approved — nothing more. '
          'You can stop sharing anytime from the Partner tab.',
          style: TextStyle(fontSize: 15, height: 1.5, color: Redesign.muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),
        _pillButton('Done', () => context.go('/partner')),
      ],
    );
  }

  Widget _errorBody(ThemeData theme) {
    return Column(
      children: [
        const SizedBox(height: 56),
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(
            color: _roseTintSoft,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.close_rounded,
            size: 34,
            color: Redesign.rose,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          _error ?? 'Something went wrong.',
          style: TextStyle(fontSize: 16, height: 1.5, color: Redesign.ink),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),
        _pillButton('Go back', () => context.pop()),
      ],
    );
  }
}
