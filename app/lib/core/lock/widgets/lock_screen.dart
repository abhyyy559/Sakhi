import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sakhi/core/lock/app_lock.dart';
import 'package:sakhi/core/lock/widgets/pin_pad.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';

/// Full-screen lock shown when [lockedProvider] is true.
///
/// Deliberately discreet: no cycle imagery, no health words — just the
/// Sakhi wordmark. Supports PIN entry, one-tap biometric unlock (when
/// enabled), and a "forgot PIN" path that removes the lock without touching
/// logged data.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  bool _wrongPin = false;
  bool _biometricBusy = false;
  bool _autoTried = false;
  int _padKey = 0; // bump to reset the PinPad after a wrong entry

  @override
  void initState() {
    super.initState();
    // Auto-prompt biometrics once, on first show, when enabled.
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAutoBiometric());
  }

  Future<void> _maybeAutoBiometric() async {
    if (_autoTried || !mounted) return;
    _autoTried = true;
    final settings = ref.read(appLockProvider).value;
    if (settings == null || !settings.useBiometric) return;
    final available = await ref.read(biometricAvailableProvider.future);
    if (!mounted || !available) return;
    await _tryBiometric();
  }

  Future<void> _tryBiometric() async {
    if (_biometricBusy) return;
    setState(() => _biometricBusy = true);
    final ok = await ref
        .read(appLockProvider.notifier)
        .authenticateWithBiometrics();
    if (!mounted) return;
    setState(() => _biometricBusy = false);
    if (ok) _unlock();
  }

  void _unlock() {
    ref.read(lockedProvider.notifier).state = false;
  }

  Future<void> _onPin(String pin) async {
    final ok = await ref.read(appLockProvider.notifier).verifyPin(pin);
    if (!mounted) return;
    if (ok) {
      _unlock();
    } else {
      setState(() {
        _wrongPin = true;
        _padKey++;
      });
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) setState(() => _wrongPin = false);
      });
    }
  }

  Future<void> _forgotPin() async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove app lock?'),
        content: const Text(
          'This removes the PIN and turns the app lock off. '
          'Your logged data stays on this device — only the lock is removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep lock'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove lock'),
          ),
        ],
      ),
    );
    if (remove == true && mounted) {
      await ref.read(appLockProvider.notifier).clearLock();
      _unlock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = ref.watch(appLockProvider).value;
    // Only offer the biometric button when the setting is on AND the
    // device actually has usable biometrics — otherwise the tap would
    // silently do nothing.
    final biometricAvailable = ref.watch(biometricAvailableProvider).value;
    final showBiometric =
        (settings?.useBiometric ?? false) && (biometricAvailable ?? false);

    return Scaffold(
      backgroundColor: SakhiColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: SakhiColors.primaryTint,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    size: 40,
                    color: SakhiColors.primary,
                  ),
                ),
                const SizedBox(height: 20),
                Text('Sakhi', style: sakhiSerif(size: 34)),
                const SizedBox(height: 6),
                Text(
                  'Enter your PIN to continue',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: SakhiColors.muted,
                  ),
                ),
                const SizedBox(height: 28),
                PinPad(
                  key: ValueKey(_padKey),
                  onCompleted: _onPin,
                  showError: _wrongPin,
                  errorText: 'Wrong PIN — try again',
                ),
                const SizedBox(height: 8),
                if (showBiometric)
                  TextButton.icon(
                    onPressed: _biometricBusy ? null : _tryBiometric,
                    icon: _biometricBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.fingerprint_rounded),
                    label: const Text('Use biometrics'),
                  ),
                TextButton(
                  onPressed: _forgotPin,
                  child: Text(
                    'Forgot PIN?',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: SakhiColors.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
