import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sakhi/core/database/device_secure_storage.dart';

import 'package:sakhi/core/branding/sakhi_wordmark.dart';
import 'package:sakhi/core/lock/app_lock.dart';
import 'package:sakhi/core/lock/secure_window.dart';
import 'package:sakhi/core/lock/widgets/pin_pad.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/core/theme/theme_aware.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/motion/motion.dart';

/// Full-screen lock shown when [lockedProvider] is true.
///
/// Deliberately discreet: no cycle imagery, no health words — just the
/// Sakhi wordmark. Supports PIN entry (with brute-force lockout), one-tap
/// biometric unlock (when enabled), and a "forgot PIN" path that first
/// requires the device credential and then removes the lock without
/// touching logged data.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  bool _wrongPin = false;
  bool _biometricBusy = false;
  int _padKey = 0; // bump to reset the PinPad after a wrong entry

  // Brute-force throttling: after 5 wrong PINs the pad locks out, doubling
  // each further failure (30s → 60s → …) up to 5 minutes. The counter
  // resets on a correct PIN or a successful biometric unlock.
  //
  // SEC-04: the counter and lockout deadline are persisted in secure
  // storage, so killing the app no longer resets them — otherwise an
  // attacker could brute-force the PIN 5 attempts at a time, forever.
  // A reinstall still clears them (fresh keychain), which is acceptable:
  // a reinstall also wipes the PIN hash itself.
  static const _maxAttemptsBeforeLockout = 5;
  static const _maxLockoutSeconds = 300;
  static const _kAttemptsKey = AppLockController.failedAttemptsKey;
  static const _kLockoutUntilKey = AppLockController.lockoutUntilKey;
  final _secureStorage = deviceSecureStorage;
  bool _lockoutLoaded = false;
  bool _lockoutReadFailed = false;
  bool _checkingPin = false;
  int _failedAttempts = 0;
  DateTime? _lockoutUntil;
  Timer? _lockoutTicker;

  DateTime get _now => ref.read(lockClockProvider)();

  bool get _isLockedOut =>
      _lockoutUntil != null && _now.isBefore(_lockoutUntil!);

  int get _lockoutRemainingSeconds {
    final until = _lockoutUntil;
    if (until == null) return 0;
    return max(0, until.difference(_now).inSeconds + 1);
  }

  @override
  void dispose() {
    _lockoutTicker?.cancel();
    // Lock screen is going away (unlocked or dismissed): screenshots are
    // allowed again.
    SecureWindow.setSecure(false);
    super.dispose();
  }

  void _startLockoutTicker() {
    _lockoutTicker?.cancel();
    _lockoutTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (!_isLockedOut) {
        _lockoutTicker?.cancel();
        _lockoutTicker = null;
      }
      setState(() {});
    });
  }

  @override
  void initState() {
    super.initState();
    // Block screenshots while the PIN pad is visible.
    SecureWindow.setSecure(true);
    // Restore brute-force state: a lockout in progress when the app was
    // killed must still be enforced.
    _loadPersistedLockout();
    // No automatic biometric prompt on first show; biometrics are explicit tap.
  }

  /// Reads the persisted brute-force counters. If a lockout was in force
  /// when the app died, it resumes here instead of resetting.
  Future<void> _loadPersistedLockout() async {
    try {
      final attempts = await _secureStorage.read(key: _kAttemptsKey);
      final untilMs = await _secureStorage.read(key: _kLockoutUntilKey);
      if (!mounted) return;
      setState(() {
        _lockoutLoaded = true;
        _lockoutReadFailed = false;
        _failedAttempts = int.tryParse(attempts ?? '') ?? 0;
        final ms = int.tryParse(untilMs ?? '');
        _lockoutUntil = ms == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(ms);
      });
      if (_isLockedOut) _startLockoutTicker();
    } catch (_) {
      if (mounted) setState(() => _lockoutReadFailed = true);
    }
  }

  /// Persists the current brute-force counters so they survive an app kill.
  Future<void> _persistLockout() async {
    try {
      await _secureStorage.write(key: _kAttemptsKey, value: '$_failedAttempts');
      final until = _lockoutUntil;
      if (until == null) {
        await _secureStorage.delete(key: _kLockoutUntilKey);
      } else {
        await _secureStorage.write(
          key: _kLockoutUntilKey,
          value: '${until.millisecondsSinceEpoch}',
        );
      }
    } catch (_) {
      // Best effort: in-memory throttling still applies for this session.
    }
  }

  /// Clears brute-force state, in memory and in storage. Called on every
  /// successful authentication and when the lock is removed.
  Future<void> _clearPersistedLockout() async {
    _failedAttempts = 0;
    _lockoutUntil = null;
    _lockoutTicker?.cancel();
    _lockoutTicker = null;
    try {
      await _secureStorage.delete(key: _kAttemptsKey);
      await _secureStorage.delete(key: _kLockoutUntilKey);
    } catch (_) {
      // Best effort.
    }
  }

  Future<void> _tryBiometric({bool allowDeviceCredential = false}) async {
    if (_biometricBusy) return;
    setState(() => _biometricBusy = true);
    final notifier = ref.read(appLockProvider.notifier);
    notifier.setBiometricInProgress(true);
    var ok = false;
    try {
      ok = allowDeviceCredential
          ? await notifier.authenticateForUnlock()
          : await notifier.authenticateWithBiometrics();
    } catch (_) {
      ok = false;
    } finally {
      notifier.setBiometricInProgress(false);
    }
    if (!mounted) return;
    setState(() => _biometricBusy = false);
    if (ok) {
      // A successful biometric auth resets brute-force state, same as a
      // correct PIN.
      await _clearPersistedLockout();
      if (!mounted) return;
      _unlock();
    }
  }

  void _unlock() {
    // Record the unlock so a lifecycle `resumed` delivered right after a
    // biometric/PIN unlock cannot immediately re-lock the app.
    ref.read(appLockProvider.notifier).markUnlocked();
    ref.read(lockedProvider.notifier).state = false;
  }

  Future<void> _onPin(String pin) async {
    if (!_lockoutLoaded || _isLockedOut || _checkingPin || _biometricBusy) {
      return;
    }
    setState(() => _checkingPin = true);
    final ok = await ref.read(appLockProvider.notifier).verifyPin(pin);
    if (!mounted) return;
    if (ok) {
      await _clearPersistedLockout();
      if (!mounted) return;
      _unlock();
    } else {
      _failedAttempts++;
      if (_failedAttempts >= _maxAttemptsBeforeLockout) {
        final seconds = min(
          30 * (1 << min(4, _failedAttempts - _maxAttemptsBeforeLockout)),
          _maxLockoutSeconds,
        );
        _lockoutUntil = _now.add(Duration(seconds: seconds));
        _startLockoutTicker();
      }
      // Persist before updating the UI: a kill between the failed attempt
      // and the write must not lose the counter.
      await _persistLockout();
      if (!mounted) return;
      setState(() {
        _checkingPin = false;
        _wrongPin = true;
        _padKey++;
      });
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) setState(() => _wrongPin = false);
      });
    }
  }

  Future<void> _forgotPin() async {
    // "Forgot PIN?" must not be a two-tap bypass: require the device
    // credential (biometric or device PIN) first. The app PIN itself can't
    // be the gate — it's exactly what the user forgot.
    final authed = await ref
        .read(appLockProvider.notifier)
        .authenticateWithDeviceCredential();
    if (!mounted || !authed) return;
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove app lock?'),
        content: Text(
          'This removes the PIN and turns the app lock off. '
          'Your logged data stays on this device — only the lock is removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Keep lock'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Remove lock'),
          ),
        ],
      ),
    );
    if (remove == true && mounted) {
      try {
        await ref.read(appLockProvider.notifier).clearLock();
      } catch (_) {
        // Degraded secure storage must not trap the owner behind the lock
        // after a successful device-credential check. clearLock is best
        // effort; unlocking is the recovery path we promised.
      }
      // The lock (and its PIN hash) is gone: brute-force state goes with it.
      await _clearPersistedLockout();
      if (!mounted) return;
      _unlock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lockAsync = ref.watch(appLockProvider);
    final settings = lockAsync.value;
    // If secure storage failed, PIN verification cannot work. Say so plainly
    // and point at the device-credential recovery instead of silently
    // rejecting every PIN with the generic "wrong PIN" message.
    final storageUnavailable = lockAsync.hasError;
    // Only offer the biometric button when the setting is on AND the
    // device actually has usable biometrics — otherwise the tap would
    // silently do nothing.
    final biometricAvailable = ref.watch(biometricAvailableProvider).value;
    final showBiometric =
        (settings?.useBiometric ?? false) && (biometricAvailable ?? false);

    return Scaffold(
      backgroundColor: paperOf(context),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const _LockMark(),
                const SizedBox(height: 14),
                const SakhiWordmark(size: 40),
                const SizedBox(height: 8),
                Text(
                  'Enter your PIN',
                  style: TextStyle(
                    fontFamily: 'Fraunces',
                    fontFamilyFallback: const ['serif'],
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    color: inkOf(context),
                  ),
                ),
                const SizedBox(height: 30),
                if (_isLockedOut)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Too many wrong PINs — try again in '
                      '${_lockoutRemainingSeconds}s',
                      style: TextStyle(fontSize: 14, color: Redesign.roseDark),
                      textAlign: TextAlign.center,
                    ),
                  ),
                if (storageUnavailable)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Secure storage is unavailable. Use "Forgot PIN?" to '
                      'remove the lock with your device credential.',
                      style: TextStyle(fontSize: 13, color: Redesign.roseDark),
                      textAlign: TextAlign.center,
                    ),
                  ),
                if (_lockoutReadFailed)
                  TextButton(
                    onPressed: _loadPersistedLockout,
                    child: const Text('Retry secure storage'),
                  ),
                PinPad(
                  key: ValueKey(_padKey),
                  onCompleted: _onPin,
                  showError: _wrongPin,
                  errorText: 'Wrong PIN — try again',
                  enabled:
                      _lockoutLoaded &&
                      !_isLockedOut &&
                      !_checkingPin &&
                      !_biometricBusy &&
                      !storageUnavailable,
                ),
                const SizedBox(height: 12),
                if (showBiometric)
                  PopOnTap(
                    onTap: _biometricBusy ? () {} : _tryBiometric,
                    child: _lockLink(
                      busy: _biometricBusy,
                      icon: Icons.fingerprint_rounded,
                      label: 'Use biometrics',
                    ),
                  ),
                PopOnTap(
                  onTap: _forgotPin,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                    child: Text(
                      'Forgot PIN?',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Redesign.rose,
                      ),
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

  Widget _lockLink({
    required bool busy,
    IconData? icon,
    required String label,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy)
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else if (icon != null)
            Icon(icon, size: 18, color: mutedOf(context)),
          if (icon != null) const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: mutedOf(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// Quiet ring-and-dot mark — the only "imagery" on the lock screen.
class _LockMark extends StatelessWidget {
  const _LockMark();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: inkOf(context), width: 2),
            ),
          ),
          const Positioned(
            top: 2,
            right: 6,
            child: SizedBox(
              width: 11,
              height: 11,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Redesign.rose,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
