import 'package:flutter/services.dart';

/// Toggles FLAG_SECURE on the Android activity window: blocks screenshots
/// and screen recordings of the app, and hides its content in the
/// recent-apps switcher, while a sensitive screen (lock screen, PIN entry)
/// is visible.
///
/// Best effort and Android-only: on other platforms (or a build without
/// the native channel) this is a silent no-op. It must never break the
/// lock flow, so every failure path is swallowed here.
class SecureWindow {
  SecureWindow._();

  static const _channel = MethodChannel('sakhi.app/secure_window');

  static Future<void> setSecure(bool secure) async {
    try {
      await _channel.invokeMethod('setSecure', {'secure': secure});
    } catch (_) {
      // Best effort only — a missing/failed channel must not break locking.
    }
  }
}
