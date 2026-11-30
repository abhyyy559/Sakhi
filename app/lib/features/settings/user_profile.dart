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
  }) =>
      UserProfile(
        displayName: displayName ?? this.displayName,
        avatarEmoji: avatarEmoji ?? this.avatarEmoji,
        avatarColorIndex: avatarColorIndex ?? this.avatarColorIndex,
        photoPath: photoPath ?? this.photoPath,
      );

  /// Letter shown when no emoji + no name: first letter of name, else app initial.
  String get avatarLetter {
    final n = displayName.trim();
    if (n.isEmpty) return 'S';
    return n.isNotEmpty ? String.fromCharCode(n.runes.first).toUpperCase() : 'S';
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

  @override
  UserProfile build() {
    _load();
    return const UserProfile();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = UserProfile(
      displayName: prefs.getString(_nameKey) ?? '',
      avatarEmoji: prefs.getString(_emojiKey) ?? '',
      avatarColorIndex: prefs.getInt(_colorKey) ?? 0,
      photoPath: prefs.getString(_photoKey) ?? '',
    );
  }

  Future<void> setDisplayName(String value) async {
    final v = value.trim();
    state = state.copyWith(displayName: v);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey, v);
  }

  Future<void> setAvatarEmoji(String value) async {
    state = state.copyWith(avatarEmoji: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_emojiKey, value);
  }

  Future<void> setAvatarColorIndex(int value) async {
    final i = value.clamp(0, UserProfile.avatarColors.length - 1);
    state = state.copyWith(avatarColorIndex: i);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_colorKey, i);
  }

  Future<void> setPhotoPath(String value) async {
    state = state.copyWith(photoPath: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_photoKey, value);
  }

  Future<void> clear() async {
    state = const UserProfile();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_nameKey);
    await prefs.remove(_emojiKey);
    await prefs.remove(_colorKey);
    await prefs.remove(_photoKey);
  }
}

final userProfileProvider =
    NotifierProvider<UserProfileNotifier, UserProfile>(UserProfileNotifier.new);
