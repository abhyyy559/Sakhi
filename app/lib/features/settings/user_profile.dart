import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/painting.dart' show FileImage;
import 'package:path_provider/path_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// On-device-only profile. NOTHING here is sent anywhere; no account.
///
/// The app has no server and no analytics. A display name is a **local label
/// you choose** — it is never used to identify you, never uploaded, never
/// invented (empty = just shows the app name). The avatar is a local emoji +
/// color, or an optional **local photo** (`photoPath`, app documents dir);
/// nothing leaves the device and nothing is used to identify you.
class UserProfile {
  const UserProfile({
    this.displayName = '',
    this.avatarEmoji = '',
    this.avatarColorIndex = 0,
    this.photoPath = '',
  });

  /// Local display name. Empty = not set. Never sent anywhere.
  final String displayName;

  /// Optional local emoji shown instead of the first letter. Empty = letter.
  final String avatarEmoji;

  /// Index into [UserProfile.avatarColors]. Local only.
  final int avatarColorIndex;

  /// Optional local photo path (app documents dir). Never uploaded; not a
  /// profile identity. Empty = emoji/letter avatar.
  final String photoPath;

  UserProfile copyWith({
    String? displayName,
    String? avatarEmoji,
    int? avatarColorIndex,
    String? photoPath,
  }) => UserProfile(
    displayName: displayName ?? this.displayName,
    avatarEmoji: avatarEmoji ?? this.avatarEmoji,
    avatarColorIndex: avatarColorIndex ?? this.avatarColorIndex,
    photoPath: photoPath ?? this.photoPath,
  );

  /// Letter shown when no emoji + no name: first letter of name, else app initial.
  String get avatarLetter {
    final n = displayName.trim();
    if (n.isEmpty) return 'S';
    return String.fromCharCode(n.runes.first).toUpperCase();
  }

  static const avatarColors = <int>[
    0xFFC56A5C, // rose deep
    0xFFE89A8E, // rose
    0xFF4E9C84, // sage
    0xFFB7A6E0, // lavender
    0xFFE6C07A, // gold
    0xFF6B7280, // neutral
  ];
}

class UserProfileNotifier extends Notifier<UserProfile> {
  static const _nameKey = 'sakhi_profile_name';
  static const _emojiKey = 'sakhi_profile_emoji';
  static const _colorKey = 'sakhi_profile_color';
  static const _photoKey = 'sakhi_profile_photo';

  late Future<void> _ready;

  @override
  UserProfile build() {
    _ready = _load();
    _ready.ignore();
    return const UserProfile();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!ref.mounted) return;
    state = UserProfile(
      displayName: prefs.getString(_nameKey) ?? '',
      avatarEmoji: prefs.getString(_emojiKey) ?? '',
      avatarColorIndex: (prefs.getInt(_colorKey) ?? 0).clamp(
        0,
        UserProfile.avatarColors.length - 1,
      ),
      photoPath: prefs.getString(_photoKey) ?? '',
    );
  }

  Future<void> setDisplayName(String value) async {
    await _ready;
    final v = value.trim();
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_nameKey, v)) {
      throw StateError('Profile write failed');
    }
    if (ref.mounted) state = state.copyWith(displayName: v);
  }

  Future<void> setAvatarEmoji(String value) async {
    await _ready;
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_emojiKey, value)) {
      throw StateError('Profile write failed');
    }
    if (ref.mounted) state = state.copyWith(avatarEmoji: value);
  }

  Future<void> setAvatarColorIndex(int value) async {
    await _ready;
    final i = value.clamp(0, UserProfile.avatarColors.length - 1);
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setInt(_colorKey, i)) {
      throw StateError('Profile write failed');
    }
    if (ref.mounted) state = state.copyWith(avatarColorIndex: i);
  }

  /// Only touch the app-owned JPEG, never a path supplied by a picker or
  /// stored in a preference. Rename after writing so a partial replacement
  /// cannot damage a previously saved photo.
  Future<void> replacePhoto(Uint8List? bytes) async {
    await _ready;
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/sakhi_profile_photo.jpg');
    final pending = File('${file.path}.tmp');
    final prefs = await SharedPreferences.getInstance();
    if (bytes == null) {
      if (await file.exists()) await file.delete();
      if (await pending.exists()) await pending.delete();
      await prefs.remove(_photoKey);
    } else {
      try {
        await pending.writeAsBytes(bytes, flush: true);
        await pending.rename(file.path);
      } finally {
        if (await pending.exists()) await pending.delete();
      }
      await prefs.setString(_photoKey, file.path);
    }
    await FileImage(file).evict();
    if (ref.mounted) {
      state = state.copyWith(photoPath: bytes == null ? '' : file.path);
    }
  }

  Future<void> clear() async {
    await _ready;
    if (state.photoPath.isNotEmpty) await replacePhoto(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_nameKey);
    await prefs.remove(_emojiKey);
    await prefs.remove(_colorKey);
    await prefs.remove(_photoKey);
    if (ref.mounted) state = const UserProfile();
  }
}

final userProfileProvider = NotifierProvider<UserProfileNotifier, UserProfile>(
  UserProfileNotifier.new,
);
