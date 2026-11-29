import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:sakhi/core/lock/app_lock.dart';
import 'package:sakhi/core/lock/secure_window.dart';
import 'package:sakhi/core/lock/widgets/pin_pad.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/features/cycle_tracking/domain/user_role.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/user_role_provider.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/sakhi_nav_bar.dart';
import 'package:sakhi/features/settings/user_profile.dart';
import 'package:sakhi/motion/motion.dart';

TextStyle _serif(double size, {Color color = Redesign.ink}) => TextStyle(
  fontFamily: 'Georgia',
  fontFamilyFallback: const ['serif'],
  fontSize: size,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.5,
  color: color,
);

Widget _card(List<Widget> children) => Container(
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(Redesign.radius),
    border: Border.all(color: Redesign.hairline),
  ),
  clipBehavior: Clip.antiAlias,
  child: Material(
    color: Colors.transparent,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  ),
);

Widget _divider() => const Divider(height: 1, indent: 20, endIndent: 20);

Widget _sectionTitle(String text) => Padding(
  padding: const EdgeInsets.fromLTRB(4, 16, 4, 10),
  child: Text(text, style: _serif(22)),
);

Widget _caption(String text) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
  child: Text(
    text,
    style: const TextStyle(fontSize: 13, height: 1.5, color: Redesign.muted),
  ),
);

/// Settings: privacy controls (app lock, discreet notifications), app role,
/// and about.
///
/// The `/settings` route previously rendered a placeholder; this is the real
/// screen. Everything here is on-device — there is no account to manage.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lockAsync = ref.watch(appLockProvider);
    final role = ref.watch(userRoleStateProvider).value ?? UserRole.tracker;

    return Scaffold(
      backgroundColor: Redesign.paper,
      appBar: AppBar(
        title: Text('Settings', style: _serif(24)),
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () =>
              context.go(role == UserRole.supporter ? '/partner' : '/home'),
        ),
      ),
      body: lockAsync.when(
        data: (settings) => _SettingsBody(settings: settings),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Could not load settings: $e')),
      ),
      // Supporters get the two-tab bar (Partner · Settings) with Settings
      // selected. For everyone else Settings stays outside the tab
      // structure and the app bar back button returns to Home.
      bottomNavigationBar: role == UserRole.supporter
          ? const SakhiNavBar(currentIndex: 1)
          : null,
    );
  }
}

class _SettingsBody extends ConsumerWidget {
  const _SettingsBody({required this.settings});

  final AppLockSettings settings;

  Future<void> _toggleLock(BuildContext context, WidgetRef ref, bool on) async {
    if (on) {
      final pin = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Redesign.paper,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (context) => const _SetPinSheet(),
      );
      if (pin != null && context.mounted) {
        await ref.read(appLockProvider.notifier).enableWithPin(pin);
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('App lock is on')));
        }
      }
    } else {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => _confirmDialog(
          context,
          title: 'Turn off app lock?',
          content:
              'Anyone who opens Sakhi on this phone will see your data. '
              'Your logs stay on the device either way.',
          cancelLabel: 'Keep lock',
          confirmLabel: 'Turn off',
        ),
      );
      if (confirm == true) {
        await ref.read(appLockProvider.notifier).clearLock();
      }
    }
  }

  /// Role switching: pick a new role, then confirm with the safety copy.
  /// The router's role gate keeps the user on a valid screen afterwards
  /// (e.g. Settings stays visible for the new supporter role).
  Future<void> _switchRole(
    BuildContext context,
    WidgetRef ref,
    UserRole current,
  ) async {
    final picked = await showDialog<UserRole>(
      context: context,
      builder: (context) => _RolePickerDialog(current: current),
    );
    if (picked == null || picked == current || !context.mounted) return;

    final (title, content) = switch ((current, picked)) {
      (_, UserRole.supporter) => (
        'Switch to supporter mode?',
        // Spec copy, verbatim.
        'Switching to supporter mode hides your tracking data. '
            'Your logs stay on this phone.',
      ),
      (UserRole.supporter, _) => (
        'Leave supporter mode?',
        'Switching back to tracker restores your tracking screens. '
            'Everything stays on this phone.',
      ),
      _ => ('Switch role?', 'Your logs stay on this phone either way.'),
    };
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => _confirmDialog(
        context,
        title: title,
        content: content,
        cancelLabel: 'Cancel',
        confirmLabel: 'Switch',
      ),
    );
    if (confirm == true) {
      await ref.read(userRoleStateProvider.notifier).setRole(picked);
      // A new tracker/explorer must not be left on the supporter Settings
      // screen (no tab bar there): take them straight to their new home.
      if (context.mounted && picked != UserRole.supporter) {
        context.go('/home');
      }
    }
  }

  /// Local-only profile editor: a display label, an emoji/letter avatar and a
  /// colour. There is no account and no upload — the sheet says so plainly.
  Future<void> _editProfile(BuildContext context, WidgetRef ref) async {
    final profile = ref.read(userProfileProvider);
    final controller = TextEditingController(text: profile.displayName);
    var emoji = profile.avatarEmoji;
    var colorIndex = profile.avatarColorIndex;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheet) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                20,
                24,
                MediaQuery.of(sheetContext).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your profile', style: _serif(24)),
                  const SizedBox(height: 4),
                  const Text(
                    'A local label and avatar. Nothing is uploaded, and there '
                    'is no account.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      color: Redesign.muted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    maxLength: 24,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: 'Display name',
                      hintText: 'Optional',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Avatar',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Redesign.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final choice in const [
                        '',
                        '🌙',
                        '🌸',
                        '🌿',
                        '✨',
                        '🫶',
                        '☀️',
                        '🐚',
                      ])
                        ChoiceChip(
                          label: Text(choice.isEmpty ? 'Letter' : choice),
                          selected: emoji == choice,
                          onSelected: (_) => setSheet(() => emoji = choice),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Colour',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Redesign.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (var i = 0; i < UserProfile.avatarColors.length; i++)
                        GestureDetector(
                          onTap: () => setSheet(() => colorIndex = i),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(UserProfile.avatarColors[i]),
                              border: Border.all(
                                color: colorIndex == i
                                    ? Redesign.ink
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            await ref
                                .read(userProfileProvider.notifier)
                                .clear();
                            if (sheetContext.mounted) {
                              Navigator.of(sheetContext).pop();
                            }
                          },
                          child: const Text('Reset'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () async {
                            final notifier = ref.read(
                              userProfileProvider.notifier,
                            );
                            await notifier.setDisplayName(controller.text);
                            await notifier.setAvatarEmoji(emoji);
                            await notifier.setAvatarColorIndex(colorIndex);
                            if (sheetContext.mounted) {
                              Navigator.of(sheetContext).pop();
                            }
                          },
                          child: const Text('Save'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final biometricAvailable =
        ref.watch(biometricAvailableProvider).value ?? false;
    final role = ref.watch(userRoleStateProvider).value ?? UserRole.tracker;
    final profile = ref.watch(userProfileProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
      children: [
        // Local profile header — no account, so no invented identity.
        _card([
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: PopOnTap(
                    onTap: () => _editProfile(context, ref),
                    child: Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: Color(
                              UserProfile.avatarColors[profile.avatarColorIndex],
                            ).withValues(alpha: 0.22),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: profile.avatarEmoji.isNotEmpty
                              ? Text(
                                  profile.avatarEmoji,
                                  style: const TextStyle(fontSize: 28),
                                )
                              : Text(
                                  profile.avatarLetter,
                                  style: _serif(30, color: Redesign.rose),
                                ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      profile.displayName.isEmpty
                                          ? 'Sakhi'
                                          : profile.displayName,
                                      style: _serif(26),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.edit_outlined,
                                    size: 15,
                                    color: Redesign.muted,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Your logs stay on this phone',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Redesign.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                PopOnTap(
                  onTap: () => _switchRole(context, ref, role),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Redesign.hairline),
                    ),
                    child: const Text(
                      'Switch role',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Redesign.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ]),
        _sectionTitle('Privacy'),
        _card([
          ValueListenableBuilder<bool>(
            valueListenable: SakhiFeedback.soundOnNotifier,
            builder: (context, soundOn, _) => SwitchListTile(
              title: const Text('Sound effects'),
              subtitle: const Text('Optional on-device SFX. Off by default; nothing is uploaded.'),
              value: soundOn,
              activeThumbColor: Redesign.rose,
              activeTrackColor: Redesign.rose.withValues(alpha: 0.45),
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: Redesign.hairline,
              onChanged: (on) => SakhiFeedback.setSoundOn(on),
            ),
          ),
          const Divider(height: 1, color: Redesign.hairline),
          SwitchListTile(
            title: const Text('App lock'),
            subtitle: const Text('Require a PIN to open Sakhi'),
            value: settings.lockEnabled,
            activeThumbColor: Redesign.rose,
            activeTrackColor: Redesign.rose.withValues(alpha: 0.45),
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: Redesign.hairline,
            onChanged: (on) => _toggleLock(context, ref, on),
          ),
          if (settings.lockEnabled) ...[
            _divider(),
            ListTile(
              title: const Text('Change PIN'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () async {
                final pin = await showModalBottomSheet<String>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Redesign.paper,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  builder: (context) =>
                      const _SetPinSheet(title: 'Choose a new PIN'),
                );
                if (pin != null) {
                  await ref.read(appLockProvider.notifier).enableWithPin(pin);
                }
              },
            ),
            if (biometricAvailable) ...[
              _divider(),
              SwitchListTile(
                title: const Text('Unlock with biometrics'),
                subtitle: const Text('Fingerprint or face, instead of PIN'),
                value: settings.useBiometric,
                activeThumbColor: Redesign.rose,
                activeTrackColor: Redesign.rose.withValues(alpha: 0.45),
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: Redesign.hairline,
                onChanged: (v) =>
                    ref.read(appLockProvider.notifier).setUseBiometric(v),
              ),
            ],
            _divider(),
            ListTile(
              title: const Text('Lock when'),
              trailing: DropdownButton<LockTimeout>(
                value: settings.lockTimeout,
                underline: const SizedBox.shrink(),
                items: LockTimeout.values
                    .map(
                      (t) => DropdownMenuItem(value: t, child: Text(t.label)),
                    )
                    .toList(),
                onChanged: (t) {
                  if (t != null) {
                    ref.read(appLockProvider.notifier).setLockTimeout(t);
                  }
                },
              ),
            ),
          ],
          _divider(),
          SwitchListTile(
            title: const Text('Discreet notifications'),
            subtitle: const Text(
              'Hide cycle details in notification previews — '
              'they only say a gentle reminder is waiting.',
            ),
            value: settings.discreetNotifications,
            activeThumbColor: Redesign.rose,
            activeTrackColor: Redesign.rose.withValues(alpha: 0.45),
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: Redesign.hairline,
            onChanged: (v) =>
                ref.read(appLockProvider.notifier).setDiscreetNotifications(v),
          ),
        ]),
        _caption(
          'App lock keeps casual glances out of Sakhi. Your cycle data is '
          'encrypted at rest on this device, and your phone\u2019s lock screen '
          'adds another layer of privacy.',
        ),
        if (role != UserRole.supporter) ...[
          _sectionTitle('Connected data'),
          _card([
            ListTile(
              leading: const Icon(
                Icons.health_and_safety_outlined,
                color: Redesign.rose,
              ),
              title: const Text('Health Connect'),
              subtitle: const Text(
                'Optional: steps, sleep, water and workouts as context',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/settings/health-connect'),
            ),
          ]),
          _caption(
            'Read-only. Imports are labeled by source and never change '
            'your manual logs.',
          ),
        ],
        _sectionTitle('Your role'),
        _card([
          ListTile(
            title: const Text('App role'),
            subtitle: Text(role.label),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _switchRole(context, ref, role),
          ),
        ]),
        _caption(
          'Your role shapes what Sakhi shows you. Supporter mode is '
          'read-only: it hides your tracking screens.',
        ),
        _sectionTitle('About Sakhi'),
        _card([
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Private by design', style: _serif(20)),
                const SizedBox(height: 10),
                for (final line in const [
                  'No account · no cloud · no analytics',
                  'Stays on this phone unless you choose partner sharing',
                  'No ads · no paid features · open source',
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: Redesign.rose,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            line,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Redesign.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ]),
      ],
    );
  }
}

/// Shared confirmation-dialog shell — serif title, calm cream surface.
Widget _confirmDialog(
  BuildContext context, {
  required String title,
  required String content,
  required String cancelLabel,
  required String confirmLabel,
}) {
  return AlertDialog(
    backgroundColor: Redesign.paper,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Redesign.radius),
      side: const BorderSide(color: Redesign.hairline),
    ),
    title: Text(title, style: _serif(22)),
    content: Text(
      content,
      style: const TextStyle(fontSize: 15, height: 1.5, color: Redesign.muted),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(false),
        child: Text(cancelLabel, style: const TextStyle(color: Redesign.muted)),
      ),
      FilledButton(
        onPressed: () => Navigator.of(context).pop(true),
        style: FilledButton.styleFrom(
          backgroundColor: Redesign.rose,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        child: Text(confirmLabel),
      ),
    ],
  );
}

/// Role picker: the three roles with their one-line descriptions.
/// Returns the picked role, or null on cancel.
class _RolePickerDialog extends StatefulWidget {
  const _RolePickerDialog({required this.current});

  final UserRole current;

  @override
  State<_RolePickerDialog> createState() => _RolePickerDialogState();
}

class _RolePickerDialogState extends State<_RolePickerDialog> {
  late UserRole _picked = widget.current;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Redesign.paper,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Redesign.radius),
        side: const BorderSide(color: Redesign.hairline),
      ),
      title: Text('Choose your role', style: _serif(22)),
      content: RadioGroup<UserRole>(
        groupValue: _picked,
        onChanged: (v) {
          if (v != null) setState(() => _picked = v);
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final role in UserRole.values)
              RadioListTile<UserRole>(
                title: Text(role.label),
                subtitle: Text(role.description),
                value: role,
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel', style: TextStyle(color: Redesign.muted)),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_picked),
          style: FilledButton.styleFrom(
            backgroundColor: Redesign.rose,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          child: const Text('Continue'),
        ),
      ],
    );
  }
}

/// Bottom sheet: choose a 4-digit PIN, then confirm it.
class _SetPinSheet extends StatefulWidget {
  const _SetPinSheet({this.title = 'Choose a 4-digit PIN'});

  final String title;

  @override
  State<_SetPinSheet> createState() => _SetPinSheetState();
}

class _SetPinSheetState extends State<_SetPinSheet> {
  String? _first;
  bool _mismatch = false;
  int _padKey = 0;

  @override
  void initState() {
    super.initState();
    // The PIN is typed here: block screenshots while this sheet is open.
    SecureWindow.setSecure(true);
  }

  @override
  void dispose() {
    SecureWindow.setSecure(false);
    super.dispose();
  }

  void _onCompleted(String pin) {
    if (_first == null) {
      // Reset the pad immediately: the first PIN is complete, so the user
      // must not backspace four digits before confirming.
      setState(() {
        _first = pin;
        _padKey++;
      });
    } else if (_first == pin) {
      Navigator.of(context).pop(pin);
    } else {
      setState(() {
        _mismatch = true;
        _first = null;
        _padKey++;
      });
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) setState(() => _mismatch = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          32,
          12,
          32,
          MediaQuery.of(context).viewInsets.bottom + 32,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Redesign.hairline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(widget.title, style: _serif(24)),
            const SizedBox(height: 8),
            Text(
              _first == null
                  ? 'You\u2019ll enter this every time you open Sakhi.'
                  : 'Enter it once more to confirm.',
              style: const TextStyle(fontSize: 14, color: Redesign.muted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            PinPad(
              key: ValueKey(_padKey),
              onCompleted: _onCompleted,
              showError: _mismatch,
              errorText: 'PINs didn\u2019t match — try again',
            ),
          ],
        ),
      ),
    );
  }
}
