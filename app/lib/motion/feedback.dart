import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Haptics and sound.
///
/// Sound uses three bundled wavs only (save chime, tap pop, reminder ring).
/// **Off by default.** User choice persisted on-device; nothing is uploaded.
class SakhiFeedback {
  static const _prefsKey = 'sakhi_sound_on';

  /// Whether SFX are enabled. Persisted; off unless the user turns it on.
  static bool soundOn = false;

  /// Listenable mirror of [soundOn] for UI rebuilds.
  static final ValueNotifier<bool> soundOnNotifier = ValueNotifier<bool>(false);

  static final AudioPlayer _player = AudioPlayer();

  /// Load persisted choice. Call once at app start.
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      soundOn = prefs.getBool(_prefsKey) ?? false;
      soundOnNotifier.value = soundOn;
    } catch (_) {
      soundOn = false;
    }
  }

  /// Enable/disable SFX and persist. On-device only.
  static Future<void> setSoundOn(bool value) async {
    soundOn = value;
    soundOnNotifier.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsKey, value);
    } catch (_) {
      /* ignore */
    }
  }

  static Future<void> light() => HapticFeedback.lightImpact();

  /// name: pop, ding, chime — the only three sounds shipped.
  ///
  /// No-op when [soundOn] is false. Honest: can't guarantee audio output;
  /// nothing leaves the device.
  static Future<void> sfx(String name) async {
    if (!soundOn) return;
    try {
      await _player.play(AssetSource('sfx/sakhi-$name.wav'));
    } catch (_) {
      /* audio unavailable on this device; don't crash */
    }
  }
}
