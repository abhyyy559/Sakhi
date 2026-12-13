import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/features/partner_mode/data/partner_sync.dart';
import 'package:sakhi/features/partner_mode/data/partner_key_store.dart';
import 'package:sakhi/features/partner_mode/data/repositories/partner_repository.dart';
import 'package:sakhi/features/partner_mode/domain/pairing_crypto.dart';
import 'package:sakhi/features/partner_mode/presentation/screens/partner_view_screen.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/quick_exit_button.dart';
import 'package:sakhi/motion/motion.dart';

const _roseTint = Color(0xFFFBE7EA);
const _mintSoft = Color(0xFFE7F2EA);

TextStyle _serif(double size) => TextStyle(
  fontFamily: 'Fraunces',
  fontFamilyFallback: const ['serif'],
  fontSize: size,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.5,
  color: Redesign.ink,
);

Widget _softCard(Widget child, {EdgeInsetsGeometry? padding}) => Container(
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(Redesign.radius),
    border: Border.all(color: Redesign.hairline),
  ),
  child: Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(Redesign.radius),
    clipBehavior: Clip.antiAlias,
    child: padding == null ? child : Padding(padding: padding, child: child),
  ),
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

Widget _closeButton(VoidCallback onTap) => PopOnTap(
  onTap: onTap,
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
);

/// Partner entry: when a share exists this renders the shared view;
/// otherwise it offers QR scan or manual code entry.
///
/// The camera starts only when the user taps "Scan" — never before.
class PartnerScanScreen extends ConsumerWidget {
  const PartnerScanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final share = ref.watch(activeReceivedShareProvider).value;
    if (share != null) return const PartnerViewScreen();
    return Scaffold(
      backgroundColor: Redesign.paper,
      appBar: AppBar(
        title: Text('View a shared cycle', style: _serif(20)),
        backgroundColor: Colors.transparent,
        leading: _closeButton(() => context.pop()),
        actions: const [QuickExitButton()],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Shared with you', style: _serif(36)),
              const SizedBox(height: 10),
              Text(
                'Someone shared their cycle with you. To see it, connect '
                'to their phone — you both need to be on the same Wi-Fi, '
                'and they need to have their pairing screen open.',
                style: TextStyle(
                  fontSize: 16,
                  height: 1.5,
                  color: Redesign.muted,
                ),
              ),
              const SizedBox(height: 24),
              _option(
                icon: Icons.qr_code_scanner_outlined,
                title: 'Scan their code',
                body: 'Point your camera at the code on their screen.',
                onTap: () => context.push('/partner/view/scan'),
              ),
              _option(
                icon: Icons.keyboard_outlined,
                title: 'Enter code manually',
                body:
                    'Type the 6-character code plus the connection details '
                    'they read out.',
                onTap: () => context.push('/partner/view/manual'),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _mintSoft,
                  borderRadius: BorderRadius.circular(Redesign.radius),
                ),
                child: Text(
                  'You will only ever see the summaries they approved. '
                  'They can stop sharing anytime.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: Redesign.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _option({
    required IconData icon,
    required String title,
    required String body,
    required VoidCallback onTap,
  }) {
    return _softCard(
      ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: _roseTint,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Redesign.rose, size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        subtitle: Text(body),
        trailing: Icon(Icons.chevron_right, color: Redesign.muted),
        onTap: onTap,
      ),
    );
  }
}

// -- QR scanner ---------------------------------------------------------------

/// Full-screen scanner. Opening this view is the user-initiated gesture
/// that starts the camera — it never runs anywhere else in the app.
class PartnerQrScanView extends ConsumerStatefulWidget {
  const PartnerQrScanView({super.key});

  @override
  ConsumerState<PartnerQrScanView> createState() => _PartnerQrScanViewState();
}

class _PartnerQrScanViewState extends ConsumerState<PartnerQrScanView> {
  final _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw == null) return;
    PairingPayload payload;
    try {
      payload = PairingPayload.fromQrJson(raw);
    } on PairingExpiredException {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('That code has expired. Ask for a fresh one.'),
        ),
      );
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('That code is not a Sakhi pairing code.'),
          ),
        );
      }
      return;
    }
    _handled = true;
    context.pushReplacement(
      '/partner/view/join',
      extra: (
        host: payload.host,
        port: payload.port,
        code: payload.manualCode,
        expectedOwnerKey: PairingCrypto.b64UrlEncode(payload.ownerPublicKey),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Scan the code'),
        backgroundColor: Colors.transparent,
        actions: const [QuickExitButton()],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (ctx, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'Camera unavailable (${error.errorCode}). You can enter '
                  'the code manually instead.',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          // Viewfinder frame.
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                border: Border.all(color: theme.colorScheme.primary, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 48,
            child: Text(
              'Hold the code inside the frame',
              style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

// -- Manual entry --------------------------------------------------------------

class PartnerManualEntryView extends ConsumerStatefulWidget {
  const PartnerManualEntryView({super.key});

  @override
  ConsumerState<PartnerManualEntryView> createState() =>
      _PartnerManualEntryViewState();
}

class _PartnerManualEntryViewState
    extends ConsumerState<PartnerManualEntryView> {
  final _code = TextEditingController();
  final _host = TextEditingController();
  final _port = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _host.dispose();
    _port.dispose();
    super.dispose();
  }

  void _submit() {
    final code = _code.text.trim().toUpperCase();
    final host = _host.text.trim();
    final port = int.tryParse(_port.text.trim());
    if (code.length != 6 ||
        !code.split('').every(PairingCrypto.codeAlphabet.contains)) {
      setState(
        () => _error = 'The code has 6 letters or numbers. Check it and retry.',
      );
      return;
    }
    if (host.isEmpty || port == null || port <= 0 || port > 65535) {
      setState(
        () => _error = 'Check the address and port they read out to you.',
      );
      return;
    }
    context.pushReplacement(
      '/partner/view/join',
      extra: (host: host, port: port, code: code, expectedOwnerKey: null),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Redesign.paper,
      appBar: AppBar(
        title: Text('Enter code manually', style: _serif(20)),
        backgroundColor: Colors.transparent,
        leading: _closeButton(() => context.pop()),
        actions: const [QuickExitButton()],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Enter the details', style: _serif(34)),
              const SizedBox(height: 10),
              Text(
                'Ask them to read out the details from the "No camera?" '
                'card on their pairing screen.',
                style: TextStyle(
                  fontSize: 16,
                  height: 1.5,
                  color: Redesign.muted,
                ),
              ),
              const SizedBox(height: 24),
              _field(_code, 'Pairing code', 'ABCDEF', caps: true),
              _field(_host, 'Address', '192.168.1.5'),
              _field(_port, 'Port', '54321', number: true),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Redesign.roseDark,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              _pillButton('Connect', _submit),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    String hint, {
    bool caps = false,
    bool number = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Redesign.muted,
            ),
          ),
          const SizedBox(height: 8),
          _softCard(
            TextField(
              controller: controller,
              textCapitalization: caps
                  ? TextCapitalization.characters
                  : TextCapitalization.none,
              keyboardType: number ? TextInputType.number : TextInputType.text,
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: hint,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          ),
        ],
      ),
    );
  }
}

// -- Join / verify / receive ----------------------------------------------------

/// Only a successful scan or a confirmed manual entry initiates a handshake.
/// A deep link or restored route has no in-memory pairing details.
typedef PartnerJoinDetails = ({
  String host,
  int port,
  String code,
  String? expectedOwnerKey,
});

enum _JoinPhase { connecting, verifying, receiving, error }

class PartnerJoinScreen extends ConsumerStatefulWidget {
  const PartnerJoinScreen({
    super.key,
    required this.host,
    required this.port,
    required this.code,
    this.expectedOwnerKey,
  });

  final String host;
  final int port;
  final String code;
  final String? expectedOwnerKey;

  @override
  ConsumerState<PartnerJoinScreen> createState() => _PartnerJoinScreenState();
}

class _PartnerJoinScreenState extends ConsumerState<PartnerJoinScreen> {
  _JoinPhase _phase = _JoinPhase.connecting;
  PartnerJoinSession? _session;
  String? _confirmationCode;
  int? _previousShareId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _connect();
  }

  @override
  void dispose() {
    _session?.close();
    super.dispose();
  }

  Future<void> _connect() async {
    try {
      final repo = ref.read(partnerRepositoryProvider);
      final existing = await repo.receivedShare();
      if (!mounted) return;
      _previousShareId = existing?.id;
      final previousKey = existing == null
          ? await repo.pendingIncomingKey(widget.expectedOwnerKey)
          : await repo.keyStore.read(PartnerKeyStore.incomingKey(existing.id));
      if (existing != null && previousKey == null) {
        throw StateError(
          'This share needs a new pairing. Remove the saved share here and ask the owner to stop sharing and pair again.',
        );
      }
      if (existing != null &&
          widget.expectedOwnerKey != null &&
          widget.expectedOwnerKey != existing.ownerPublicKey) {
        throw StateError(
          'This code belongs to another owner. Remove the saved share before connecting to someone else.',
        );
      }
      if (!mounted) return;
      final session = await PartnerJoinSession.connect(
        expectedOwnerKey: existing?.ownerPublicKey ?? widget.expectedOwnerKey,
        existingKeyPair: previousKey == null
            ? null
            : await PairingCrypto.keyPairFromPrivateBytes(previousKey),
        host: widget.host,
        port: widget.port,
        code: widget.code,
      );
      if (!mounted) {
        await session.close();
        return;
      }
      _session = session;
      final ownPub = await PairingCrypto.publicKeyBytes(session.keyPair);
      if (existing == null) {
        await repo.rememberIncomingPair(
          session.ownerPublicKey.bytes,
          await PairingCrypto.privateKeyBytes(session.keyPair),
        );
      }
      final code = PairingCrypto.confirmationCode(
        ownPub,
        session.ownerPublicKey.bytes,
      );
      if (!mounted) return;
      setState(() {
        _confirmationCode = code;
        _phase = _JoinPhase.verifying;
      });
    } on SocketException {
      _fail(
        'Could not reach their phone. Check you are on the same Wi-Fi '
        'and their pairing screen is open.',
      );
    } catch (e) {
      _fail(
        e is StateError
            ? e.message
            : 'Could not connect. Check the pairing code and try again.',
      );
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _phase = _JoinPhase.error;
      _error = message;
    });
  }

  /// The partner confirmed the codes match aloud: receive + decrypt.
  Future<void> _codesMatch() async {
    final session = _session;
    if (session == null || _phase != _JoinPhase.verifying) return;
    setState(() => _phase = _JoinPhase.receiving);
    try {
      final key = await PairingCrypto.sharedSecret(
        ownKeyPair: session.keyPair,
        peerPublicKey: session.ownerPublicKey,
      );
      if (!mounted) return;
      final repo = ref.read(partnerRepositoryProvider);
      await session.awaitSummary(
        key,
        save: (summary, ownerName) async {
          if (!mounted) throw StateError('Pairing was closed.');
          await repo.saveReceivedShare(
            ownerDisplayName: ownerName.isEmpty
                ? 'Someone you trust'
                : ownerName,
            ownerPublicKey: PairingCrypto.b64UrlEncode(
              session.ownerPublicKey.bytes,
            ),
            summaryJson: summary.toJson(),
            grantExpiresAt: summary.expiresAt,
            previousShareId: _previousShareId,
            privateKey: await PairingCrypto.privateKeyBytes(session.keyPair),
          );
        },
      );
      await session.close();
      _session = null;
      if (!mounted) return;
      context.go('/partner/view');
    } catch (e) {
      await session.close();
      _session = null;
      _fail(
        e is StateError
            ? e.message
            : 'Could not receive the summary. Ask your partner to share again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Redesign.paper,
      appBar: AppBar(
        title: Text('Connect', style: _serif(20)),
        backgroundColor: Colors.transparent,
        leading: _closeButton(() => context.pop()),
        actions: const [QuickExitButton()],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: _body(),
        ),
      ),
    );
  }

  Widget _body() {
    switch (_phase) {
      case _JoinPhase.connecting:
        return _center(
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: Redesign.rose,
            ),
          ),
          'Connecting to their phone…',
        );
      case _JoinPhase.receiving:
        return _center(
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: Redesign.rose,
            ),
          ),
          'Receiving the encrypted summary…',
        );
      case _JoinPhase.verifying:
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
              'Check that this phone and theirs show the same code. Ask '
              'them to read it aloud — only continue if it matches exactly.',
              style: TextStyle(
                fontSize: 15,
                height: 1.5,
                color: Redesign.muted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
              decoration: BoxDecoration(
                color: _roseTint,
                borderRadius: BorderRadius.circular(Redesign.radius),
              ),
              child: Text(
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
            ),
            const SizedBox(height: 26),
            _pillButton('The codes match — continue', _codesMatch),
            const SizedBox(height: 10),
            SizedBox(
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFBE7EA),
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
                onPressed: () => context.pop(),
                child: const Text("They don't match — stop"),
              ),
            ),
          ],
        );
      case _JoinPhase.error:
        return _center(
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: Color(0xFFFBE7EA),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.close_rounded,
              size: 34,
              color: Redesign.rose,
            ),
          ),
          _error ?? 'Something went wrong.',
          action: _pillButton('Go back', () => context.pop()),
        );
    }
  }

  Widget _center(Widget top, String text, {Widget? action}) {
    return Column(
      children: [
        const SizedBox(height: 72),
        top,
        const SizedBox(height: 20),
        Text(
          text,
          style: TextStyle(fontSize: 16, height: 1.5, color: Redesign.ink),
          textAlign: TextAlign.center,
        ),
        if (action != null) ...[const SizedBox(height: 28), action],
      ],
    );
  }
}
