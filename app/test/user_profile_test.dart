import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/features/settings/user_profile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('defaults: no invented name, letter avatar, local only', () {
    const p = UserProfile();
    expect(p.displayName, '');
    expect(p.avatarEmoji, '');
    expect(p.avatarColorIndex, 0);
    expect(p.avatarLetter, 'S'); // app initial when nothing set
  });

  test('avatarLetter uses first letter of a set name', () {
    expect(const UserProfile(displayName: 'aisha').avatarLetter, 'A');
    expect(const UserProfile(displayName: '  Zed').avatarLetter, 'Z');
  });

  test('set + persist display name / emoji / color via SharedPreferences', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final n = container.read(userProfileProvider.notifier);
    await n.setDisplayName('  Aisha  ');
    await n.setAvatarEmoji('🌸');
    await n.setAvatarColorIndex(99); // clamped

    final s = container.read(userProfileProvider);
    expect(s.displayName, 'Aisha'); // trimmed
    expect(s.avatarEmoji, '🌸');
    expect(s.avatarColorIndex, UserProfile.avatarColors.length - 1);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('sakhi_profile_name'), 'Aisha');
    expect(prefs.getString('sakhi_profile_emoji'), '🌸');
    expect(prefs.getInt('sakhi_profile_color'), UserProfile.avatarColors.length - 1);
  });

  test('clear removes everything', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final n = container.read(userProfileProvider.notifier);
    await n.setDisplayName('X');
    await n.setAvatarEmoji('⭐');
    await n.clear();
    expect(container.read(userProfileProvider), const UserProfile());
  });
}
