import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/features/partner_mode/data/partner_sync.dart';
import 'package:sakhi/features/partner_mode/data/repositories/partner_repository.dart';
import 'package:sakhi/features/partner_mode/domain/pairing_crypto.dart';
import 'package:sakhi/features/partner_mode/presentation/screens/partner_view_screen.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/card_tile.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/quick_exit_button.dart';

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
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: SakhiColors.background,
      appBar: AppBar(
        title: const Text('View a shared cycle'),
        backgroundColor: Colors.transparent,
        actions: const [QuickExitButton()],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Someone shared their cycle with you',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'To see it, connect to their phone. You both need to be '
                'on the same Wi-Fi, and they need to have their pairing '
                'screen open.',
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 20),
              _option(
                theme,
                icon: Icons.qr_code_scanner_outlined,
                title: 'Scan their code',
                body: 'Point your camera at the code on their screen.',
                onTap: () => context.push('/partner/view/scan'),
              ),
              _option(
                theme,
                icon: Icons.keyboard_outlined,
                title: 'Enter code manually',
                body:
                    'Type the 6-letter code plus the connection details '
                    'they read out.',
                onTap: () => context.push('/partner/view/manual'),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'You will only ever see the summaries they approved. '
                  'They can stop sharing anytime.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _option(
    ThemeData theme, {
    required IconData icon,
    required String title,
    required String body,
    required VoidCallback onTap,
  }) {
    return CardTile(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: theme.colorScheme.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(body),
        trailing: const Icon(Icons.chevron_right),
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
    if (payload.isExpired) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('That code has expired — ask for a fresh one.'),
          ),
        );
      }
      return;
    }
    _handled = true;
    context.pushReplacement(
      '/partner/view/join'
      '?host=${Uri.encodeComponent(payload.host)}'
      '&port=${payload.port}'
      '&code=${Uri.encodeComponent(payload.manualCode)}',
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
      setState(() => _error = 'The code is 6 letters — check it and retry.');
      return;
    }
    if (host.isEmpty || port == null || port <= 0 || port > 65535) {
      setState(
        () => _error = 'Check the address and port they read out to you.',
      );
      return;
    }
    context.pushReplacement(
      '/partner/view/join'
      '?host=${Uri.encodeComponent(host)}'
      '&port=$port'
      '&code=${Uri.encodeComponent(code)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: SakhiColors.background,
      appBar: AppBar(
        title: const Text('Enter code manually'),
        backgroundColor: Colors.transparent,
        actions: const [QuickExitButton()],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ask them to read out the details from the "No camera?" '
                'card on their pairing screen.',
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 20),
              _field(theme, _code, 'Pairing code', 'ABCDEF', caps: true),
              _field(theme, _host, 'Address', '192.168.1.5'),
              _field(theme, _port, 'Port', '54321', number: true),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _submit,
                  child: const Text('Connect'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    ThemeData theme,
    TextEditingController controller,
    String label,
    String hint, {
    bool caps = false,
    bool number = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          Container(
            decoration: sakhiCardDecoration(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: TextField(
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
          ),
        ],
      ),
    );
  }
}

// -- Join / verify / receive ----------------------------------------------------

enum _JoinPhase { connecting, verifying, receiving, error }

class PartnerJoinScreen extends ConsumerStatefulWidget {
  const PartnerJoinScreen({
    super.key,
    required this.host,
    required this.port,
    required this.code,
  });

  final String host;
  final int port;
  final String code;

  @override
  ConsumerState<PartnerJoinScreen> createState() => _PartnerJoinScreenState();
}

class _PartnerJoinScreenState extends ConsumerState<PartnerJoinScreen> {
  _JoinPhase _phase = _JoinPhase.connecting;
  PartnerJoinSession? _session;
  String? _confirmationCode;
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
      final session = await PartnerJoinSession.connect(
        host: widget.host,
        port: widget.port,
        code: widget.code,
      );
      final ownPub = await PairingCrypto.publicKeyBytes(session.keyPair);
      final code = PairingCrypto.confirmationCode(
        ownPub,
        session.ownerPublicKey.bytes,
      );
      if (!mounted) return;
      setState(() {
        _session = session;
        _confirmationCode = code;
        _phase = _JoinPhase.verifying;
      });
    } on SocketException {
      _fail(
        'Could not reach their phone. Check you are on the same Wi-Fi '
        'and their pairing screen is open.',
      );
    } catch (e) {
      _fail('Pairing was rejected: $e');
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
    if (session == null) return;
    setState(() => _phase = _JoinPhase.receiving);
    try {
      final key = await PairingCrypto.sharedSecret(
        ownKeyPair: session.keyPair,
        peerPublicKey: session.ownerPublicKey,
      );
      final summary = await session.awaitSummary(key);
      final name = session.ownerDisplayName.isEmpty
          ? 'Someone you trust'
          : session.ownerDisplayName;
      await ref
          .read(partnerRepositoryProvider)
          .saveReceivedShare(
            ownerDisplayName: name,
            ownerPublicKey: PairingCrypto.b64UrlEncode(
              session.ownerPublicKey.bytes,
            ),
            summaryJson: summary.toJson(),
            grantExpiresAt: summary.expiresAt,
          );
      await session.close();
      _session = null;
      if (!mounted) return;
      context.go('/partner/view');
    } catch (e) {
      _fail('Could not receive the summary: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: SakhiColors.background,
      appBar: AppBar(
        title: const Text('Connect'),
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
      case _JoinPhase.connecting:
        return _center(
          theme,
          const CircularProgressIndicator(),
          'Connecting to their phone…',
        );
      case _JoinPhase.receiving:
        return _center(
          theme,
          const CircularProgressIndicator(),
          'Receiving the encrypted summary…',
        );
      case _JoinPhase.verifying:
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
              'Ask them to read the code on their screen aloud. Only '
              'continue if it matches exactly — this proves you are '
              'connected to each other, not someone else on the network.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SakhiColors.muted,
              ),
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
              child: const Text('The codes match — continue'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.pop(),
              child: const Text("They don't match — stop"),
            ),
          ],
        );
      case _JoinPhase.error:
        return _center(
          theme,
          Icon(Icons.error_outline, size: 64, color: theme.colorScheme.error),
          _error ?? 'Something went wrong.',
          action: FilledButton(
            onPressed: () => context.pop(),
            child: const Text('Go back'),
          ),
        );
    }
  }

  Widget _center(ThemeData theme, Widget top, String text, {Widget? action}) {
    return Column(
      children: [
        const SizedBox(height: 64),
        top,
        const SizedBox(height: 16),
        Text(
          text,
          style: theme.textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
        if (action != null) ...[const SizedBox(height: 24), action],
      ],
    );
  }
}
