import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Haptics and sound. Sound is off by default; let the user turn it on in Settings.
class SakhiFeedback {
  static bool soundOn = false;
  static final AudioPlayer _player = AudioPlayer();

  static Future<void> light() => HapticFeedback.lightImpact();

  /// name: tick, tap, pop, drop, tear, thud, ding, chime, bloom, lock-click
  static Future<void> sfx(String name) async {
    if (!soundOn) return;
    await _player.play(AssetSource('sfx/sakhi-$name.wav'));
  }
}
