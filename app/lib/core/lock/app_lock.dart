import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:sakhi/core/database/device_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Decides whether returning from the background should re-lock the app.
///
/// Kept pure and top-level so the lifecycle edge cases are unit-testable.
///
/// The rule that matters: a system biometric/device-credential sheet sends
/// the app to `paused`/`resumed`. Those lifecycle events are *not* the user
/// leaving the app, so they must never count towards the lock timeout — with
/// `LockTimeout.immediately` (`0s`) they otherwise cause an unlock/relock loop.
bool shouldRelockAfterResume({
  required bool wasPaused,
  required Duration away,
  required LockTimeout timeout,
  required bool authPromptInProgress,
  required DateTime? authPromptFinishedAt,
  required DateTime? lastUnlockAt,
  required DateTime now,
  Duration authGrace = const Duration(milliseconds: 2000),
}) {
  // `inactive` alone (notification shade, permission dialog, auth sheet) is
  // not leaving the app.
  if (!wasPaused) return false;
  // Auth UI is on screen right now.
  if (authPromptInProgress) return false;
  // Android reports `resumed` after the plugin call returns; ignore the
  // resume that belongs to our own prompt, and the unlock that just happened.
  if (authPromptFinishedAt != null &&
      now.difference(authPromptFinishedAt) < authGrace) {
    return false;
  }
  if (lastUnlockAt != null && now.difference(lastUnlockAt) < authGrace) {
    return false;
  }
  // "Immediately" still means "after actually leaving", not after a
  // sub-second lifecycle blip. One second is the floor.
  if (timeout.seconds <= 0) {
    return away >= const Duration(seconds: 1);
  }
  return away >= Duration(seconds: timeout.seconds);
}

/// App lock + discreet-notification settings for Sakhi.
///
/// The PIN is never stored — only a random salt and the SHA-256 hash of
/// `salt:pin` live in secure storage. Everything else (toggles, timeout)
/// lives in SharedPreferences.
///
/// Honesty note: the app lock guards the UI against casual glances. The
/// database is separately encrypted at rest with SQLCipher-compatible
/// SQLite3MultipleCiphers (see core/database/encrypted_database.dart); this
/// controller stores only a salted PIN hash, not a database key.
class AppLockSettings {
  const AppLockSettings({
    required this.lockEnabled,
    required this.hasPin,
    required this.useBiometric,
    required this.discreetNotifications,
    required this.lockTimeout,
  });

  final bool lockEnabled;
  final bool hasPin;
  final bool useBiometric;
  final bool discreetNotifications;
  final LockTimeout lockTimeout;

  AppLockSettings copyWith({
    bool? lockEnabled,
    bool? hasPin,
    bool? useBiometric,
    bool? discreetNotifications,
    LockTimeout? lockTimeout,
  }) {
    return AppLockSettings(
      lockEnabled: lockEnabled ?? this.lockEnabled,
      hasPin: hasPin ?? this.hasPin,
      useBiometric: useBiometric ?? this.useBiometric,
      discreetNotifications:
          discreetNotifications ?? this.discreetNotifications,
      lockTimeout: lockTimeout ?? this.lockTimeout,
    );
  }
}

/// How long after the app goes to the background before it locks.
enum LockTimeout {
  immediately(0, 'Immediately'),
  oneMinute(60, 'After 1 minute'),
  fiveMinutes(300, 'After 5 minutes');

  const LockTimeout(this.seconds, this.label);

  final int seconds;
  final String label;

  static LockTimeout fromSeconds(int seconds) {
    return LockTimeout.values.firstWhere(
      (t) => t.seconds == seconds,
      orElse: () => LockTimeout.oneMinute,
    );
  }
}

/// Whether the app content is currently behind the lock screen.
///
/// Tri-state: `null` while the lock settings are still loading on cold
/// start. The gate renders an opaque veil for null — private content must
/// never flash before the lock state is known, and the state must never be
/// guessed (a wrong guess either leaks content or flashes a lock screen at
/// users who have no lock).
final lockedProvider = StateProvider<bool?>((ref) => null);

/// Non-secret marker mirrored from SharedPreferences when lock settings load.
///
/// If secure storage fails, [AppLockController] ends up in [AsyncError] and
/// cannot verify a PIN. The lock gate uses this marker to FAIL CLOSED: a
/// broken secure store must never turn into "show the app unlocked". Unknown
/// (null) is treated as configured, and the device-credential "Forgot PIN?"
/// path remains available to recover.
final lockConfiguredProvider = StateProvider<bool?>((ref) => null);

/// Whether this device can do biometric auth (best-effort: false in tests
/// and on devices without the hardware).
final biometricAvailableProvider = FutureProvider<bool>((ref) async {
  try {
    final auth = LocalAuthentication();
    return await auth.canCheckBiometrics || await auth.isDeviceSupported();
  } catch (_) {
    return false;
  }
});

/// Owns the app-lock settings. Manual [NotifierProvider] (no codegen) —
/// the state is a plain [AsyncValue] loaded from device storage.
final appLockProvider =
    NotifierProvider<AppLockController, AsyncValue<AppLockSettings>>(
      AppLockController.new,
    );

class AppLockController extends Notifier<AsyncValue<AppLockSettings>> {
  static const _saltKey = 'sakhi_pin_salt';
  static const _hashKey = 'sakhi_pin_hash';
  static const _lockEnabledKey = 'sakhi_lock_enabled';
  static const _lockConfiguredKey = 'sakhi_lock_configured_v1';
  static const _biometricKey = 'sakhi_lock_biometric';
  static const _discreetKey = 'sakhi_discreet_notifications';
  static const _timeoutKey = 'sakhi_lock_timeout_secs';

  /// Brute-force state is owned by LockScreen but reset here too: changing
  /// or removing the PIN must not leave a stale lockout behind.
  static const failedAttemptsKey = 'sakhi_lock_failed_attempts';
  static const lockoutUntilKey = 'sakhi_lock_lockout_until_ms';

  static const int pinLength = 4;

  final _storage = deviceSecureStorage;

  /// True while a biometric/device-credential prompt is open. AppLockGate
  /// must not re-lock on resumed triggered by the system auth UI.
  bool biometricInProgress = false;

  /// When the last auth prompt finished (success, cancel or error).
  ///
  /// Android delivers the lifecycle `resumed` callback *after*
  /// `LocalAuthentication.authenticate` returns, so the in-progress flag is
  /// already false by then. Without this grace window, `LockTimeout.immediately`
  /// (`0s`) would re-lock on the resume caused by the fingerprint sheet —
  /// an infinite unlock → relock loop.
  DateTime? lastAuthPromptFinishedAt;

  /// When the app last unlocked successfully (PIN, biometric or recovery).
  DateTime? lastUnlockAt;

  void markUnlocked() {
    lastUnlockAt = DateTime.now();
  }

  @override
  AsyncValue<AppLockSettings> build() {
    _load();
    return const AsyncLoading();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Publish the non-secret marker BEFORE touching secure storage. If the
      // store throws, the gate still knows whether a lock was configured.
      final configured =
          (prefs.getBool(_lockEnabledKey) ?? false) ||
          (prefs.getBool(_lockConfiguredKey) ?? false);
      if (!ref.mounted) return;
      ref.read(lockConfiguredProvider.notifier).state = configured;
      final salt = await _storage.read(key: _saltKey);
      final hash = await _storage.read(key: _hashKey);
      if (!ref.mounted) return;
      if (configured && (salt == null || hash == null)) {
        throw StateError('Configured lock credentials are unavailable');
      }
      state = AsyncData(
        AppLockSettings(
          lockEnabled: configured,
          hasPin: salt != null && hash != null,
          useBiometric: prefs.getBool(_biometricKey) ?? false,
          // Discreet notifications default ON: a lock-screen preview should
          // never reveal cycle details unless the user opts into it.
          discreetNotifications: prefs.getBool(_discreetKey) ?? true,
          lockTimeout: LockTimeout.fromSeconds(
            prefs.getInt(_timeoutKey) ?? LockTimeout.oneMinute.seconds,
          ),
        ),
      );
    } catch (e, st) {
      if (ref.mounted) state = AsyncError(e, st);
    }
  }

  AppLockSettings? get _settings => state.value;

  static String _hashPin(String salt, String pin) {
    return sha256.convert(utf8.encode('$salt:$pin')).toString();
  }

  static String _newSalt() {
    final bytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    return base64Url.encode(bytes);
  }

  static bool isValidPin(String pin) {
    return pin.length == pinLength &&
        pin.codeUnits.every((c) => c >= 48 && c <= 57);
  }

  /// Sets a new PIN and turns the app lock on.
  Future<void> enableWithPin(String pin) async {
    if (!isValidPin(pin)) throw ArgumentError('Use four decimal digits');
    final salt = _newSalt();
    await _storage.write(key: _saltKey, value: salt);
    await _storage.write(key: _hashKey, value: _hashPin(salt, pin));
    await _resetBruteForceState();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_lockEnabledKey, true);
    await prefs.setBool(_lockConfiguredKey, true);
    ref.read(lockConfiguredProvider.notifier).state = true;
    state = AsyncData(
      (_settings ??
              const AppLockSettings(
                lockEnabled: false,
                hasPin: false,
                useBiometric: false,
                discreetNotifications: true,
                lockTimeout: LockTimeout.oneMinute,
              ))
          .copyWith(lockEnabled: true, hasPin: true),
    );
  }

  /// Checks a PIN against the stored hash. Never throws on bad input.
  Future<bool> verifyPin(String pin) async {
    try {
      final salt = await _storage.read(key: _saltKey);
      final hash = await _storage.read(key: _hashKey);
      if (salt == null || hash == null) return false;
      return _hashPin(salt, pin) == hash;
    } catch (_) {
      return false;
    }
  }

  /// Removes the PIN and turns the lock (and biometric unlock) off.
  /// Logged cycle data stays on the device — only the lock is removed.
  Future<void> clearLock() async {
    // Best effort: if the keystore itself is degraded (the case that caused
    // the fail-closed state), deletion can fail too. The lock is off in
    // memory/prefs regardless, so recovery must not be blocked by storage.
    try {
      await _storage.delete(key: _saltKey);
      await _storage.delete(key: _hashKey);
      await _resetBruteForceState();
    } catch (_) {
      // Storage may be unavailable; the in-memory state still unlocks.
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_lockEnabledKey, false);
    await prefs.setBool(_lockConfiguredKey, false);
    await prefs.setBool(_biometricKey, false);
    ref.read(lockConfiguredProvider.notifier).state = false;
    state = AsyncData(
      (_settings ??
              const AppLockSettings(
                lockEnabled: false,
                hasPin: false,
                useBiometric: false,
                discreetNotifications: true,
                lockTimeout: LockTimeout.oneMinute,
              ))
          .copyWith(lockEnabled: false, hasPin: false, useBiometric: false),
    );
  }

  Future<void> _resetBruteForceState() async {
    try {
      await _storage.delete(key: failedAttemptsKey);
      await _storage.delete(key: lockoutUntilKey);
    } catch (_) {
      // Best effort; same degraded-storage case as clearLock.
    }
  }

  Future<void> setUseBiometric(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_biometricKey, value);
    final s = _settings;
    if (s != null) state = AsyncData(s.copyWith(useBiometric: value));
  }

  Future<void> setDiscreetNotifications(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_discreetKey, value);
    final s = _settings;
    if (s != null) state = AsyncData(s.copyWith(discreetNotifications: value));
  }

  Future<void> setLockTimeout(LockTimeout timeout) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_timeoutKey, timeout.seconds);
    final s = _settings;
    if (s != null) state = AsyncData(s.copyWith(lockTimeout: timeout));
  }

  void setBiometricInProgress(bool value) {
    biometricInProgress = value;
    if (!value) lastAuthPromptFinishedAt = DateTime.now();
  }

  /// One-shot biometric unlock attempt. Returns false (never throws) when
  /// biometrics are unavailable, not enrolled, or the user cancels.
  Future<bool> authenticateWithBiometrics() async {
    try {
      return await LocalAuthentication().authenticate(
        localizedReason: 'Unlock Sakhi',
        biometricOnly: true,
      );
    } catch (_) {
      return false;
    }
  }

  /// Unlock prompt used on cold start / resume. Tries biometrics first but
  /// allows the device credential as a fallback: on devices where
  /// biometric-only auth fails (no enrollment, locked-out biometrics, a
  /// just-rebooted phone) the user can still get in with their phone PIN.
  /// The explicit "Use biometrics" button stays biometric-only.
  Future<bool> authenticateForUnlock() async {
    try {
      return await LocalAuthentication().authenticate(
        localizedReason: 'Unlock Sakhi',
        biometricOnly: false,
      );
    } catch (_) {
      return false;
    }
  }

  /// Device-credential gate for destructive lock actions (the "forgot PIN"
  /// path). Accepts biometrics OR the device PIN/pattern/password — never
  /// the app PIN, which is exactly what the user forgot. Returns false
  /// (never throws) when unavailable, declined, or dismissed.
  ///
  /// Without this, "Forgot PIN?" would be a two-tap lock bypass for anyone
  /// holding the unlocked phone.
  Future<bool> authenticateWithDeviceCredential() async {
    try {
      return await LocalAuthentication().authenticate(
        localizedReason: 'Confirm it\u2019s you to remove the app lock',
        biometricOnly: false,
      );
    } catch (_) {
      return false;
    }
  }
}
