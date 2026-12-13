import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import 'package:sakhi/core/database/local_data_reset.dart';
import 'package:sakhi/core/lock/app_lock.dart';
import 'package:sakhi/core/lock/secure_window.dart';
import 'package:sakhi/core/notifications/reminder_prefs.dart';
import 'package:sakhi/core/notifications/reminder_providers.dart';
import 'package:sakhi/core/lock/widgets/pin_pad.dart';
import 'package:sakhi/core/theme/app_theme_controller.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/features/backup/presentation/backup_section.dart';
import 'package:sakhi/features/cycle_tracking/domain/reminder_schedule.dart';
import 'package:sakhi/features/cycle_tracking/domain/user_role.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/user_role_provider.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/sakhi_nav_bar.dart';
import 'package:sakhi/features/settings/user_profile.dart';
import 'package:sakhi/motion/motion.dart';

bool _isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
Color _inkOf(BuildContext c) => _isDark(c) ? Colors.white : Redesign.ink;
Color _mutedOf(BuildContext c) =>
    _isDark(c) ? const Color(0xFFB0B0B0) : Redesign.muted;
Color _paperOf(BuildContext c) => _isDark(c) ? Colors.black : Redesign.paper;
Color _cardOf(BuildContext c) => _isDark(c) ? Redesign.nightCard : Colors.white;
TextStyle _serif(double size, {Color? color}) => TextStyle(
  fontFamily: 'Fraunces',
  fontFamilyFallback: const ['serif'],
  fontSize: size,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.5,
  color: color,
);

Widget _card(BuildContext context, List<Widget> children) => Container(
  decoration: BoxDecoration(
    color: _cardOf(context),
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

/// One per-kind reminder switch. Persists on-device and re-schedules the
/// local notifications immediately by invalidating the reminder provider.
Widget _reminderTile(
  WidgetRef ref,
  ReminderKind kind,
  String title,
  String subtitle,
) => ValueListenableBuilder<bool>(
  valueListenable: ReminderPrefs.notifier(kind),
  builder: (context, on, _) => SwitchListTile(
    title: Text(title),
    subtitle: Text(subtitle),
    value: on,
    activeThumbColor: Redesign.rose,
    activeTrackColor: Redesign.rose.withValues(alpha: 0.45),
    inactiveThumbColor: Colors.white,
    inactiveTrackColor: Redesign.hairline,
    onChanged: (v) async {
      await ReminderPrefs.set(kind, v);
      ref.invalidate(cycleRemindersProvider);
    },
  ),
);

Widget _caption(String text) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
  child: Text(
    text,
    style: TextStyle(fontSize: 13, height: 1.5, color: Redesign.muted),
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
      backgroundColor: _paperOf(context),
      appBar: AppBar(
        title: Text('Settings', style: _serif(24)),
        backgroundColor: Colors.transparent,
        leading: IconButton(
          tooltip: 'Back',
          icon: Icon(Icons.arrow_back_rounded),
          onPressed: () =>
              context.go(role == UserRole.supporter ? '/partner' : '/home'),
        ),
      ),
      body: lockAsync.when(
        data: (settings) => _SettingsBody(settings: settings),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Could not load your privacy settings.'),
              TextButton(
                onPressed: () => ref.invalidate(appLockProvider),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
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
        backgroundColor: _paperOf(context),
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
          content: 'Anyone who opens Sakhi on this phone will be able to see your logs.',
          cancelLabel: 'Keep lock',
          confirmLabel: 'Turn off',
        ),
      );
      if (confirm == true) {
        await ref.read(appLockProvider.notifier).clearLock();
      }
    }
  }

  /// Local-only profile editor: a display label, an emoji/letter avatar and a
  /// colour. There is no account and no upload — the sheet says so plainly.
  Future<void> _editProfile(BuildContext context, WidgetRef ref) async {
    final profile = ref.read(userProfileProvider);
    var name = profile.displayName;
    var emoji = profile.avatarEmoji;
    var colorIndex = profile.avatarColorIndex;
    var hasPhoto = profile.photoPath.isNotEmpty;
    Uint8List? draftPhoto;
    var busy = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SakhiColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheet) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                24,
                20,
                24,
                MediaQuery.viewInsetsOf(sheetContext).bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your profile', style: _serif(24)),
                  const SizedBox(height: 4),
                  Text(
                    'The name and avatar you choose are stored on this phone.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      color: _mutedOf(context),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    initialValue: name,
                    onChanged: (value) => name = value,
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
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.photo_outlined, size: 18),
                        label: Text(hasPhoto ? 'Change photo' : 'Add photo'),
                        onPressed: busy
                            ? null
                            : () async {
                                setSheet(() => busy = true);
                                try {
                                  final picked = await ImagePicker().pickImage(
                                    source: ImageSource.gallery,
                                    maxWidth: 1024,
                                    maxHeight: 1024,
                                    imageQuality: 85,
                                    requestFullMetadata: false,
                                  );
                                  if (picked == null) return;
                                  if (!sheetContext.mounted) return;
                                  // Ask first; don't silently force a shape.
                                  final style = await showDialog<CropStyle>(
                                    context: sheetContext,
                                    builder: (dialogContext) => SimpleDialog(
                                      title: const Text('Crop shape'),
                                      children: [
                                        SimpleDialogOption(
                                          onPressed: () =>
                                              Navigator.of(dialogContext)
                                                  .pop(CropStyle.circle),
                                          child: const Text('Circle'),
                                        ),
                                        SimpleDialogOption(
                                          onPressed: () =>
                                              Navigator.of(dialogContext)
                                                  .pop(CropStyle.rectangle),
                                          child: const Text('Square'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (style == null) return;
                                  final cropped = await ImageCropper()
                                      .cropImage(
                                        sourcePath: picked.path,
                                        maxWidth: 1024,
                                        maxHeight: 1024,
                                        aspectRatio: const CropAspectRatio(
                                          ratioX: 1,
                                          ratioY: 1,
                                        ),
                                        compressFormat: ImageCompressFormat.jpg,
                                        compressQuality: 85,
                                        uiSettings: [
                                          AndroidUiSettings(
                                            toolbarTitle: 'Crop profile photo',
                                            cropStyle: style,
                                            lockAspectRatio: true,
                                          ),
                                          IOSUiSettings(
                                            title: 'Crop profile photo',
                                            cropStyle: style,
                                            aspectRatioLockEnabled: true,
                                            resetAspectRatioEnabled: false,
                                          ),
                                        ],
                                      );
                                  if (cropped == null) return;
                                  try {
                                    final bytes = await cropped.readAsBytes();
                                    if (sheetContext.mounted) {
                                      setSheet(() {
                                        draftPhoto = bytes;
                                        hasPhoto = true;
                                      });
                                    }
                                  } finally {
                                    // image_cropper returns its own temporary copy.
                                    // Never delete the gallery picker source.
                                    if (cropped.path != picked.path) {
                                      final temporary = File(cropped.path);
                                      if (await temporary.exists()) {
                                        await temporary.delete();
                                      }
                                    }
                                  }
                                } catch (_) {
                                  if (sheetContext.mounted) {
                                    ScaffoldMessenger.of(sheetContext)
                                        .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              "Couldn't add that photo — it stays on "
                                              'this phone only.',
                                            ),
                                          ),
                                        );
                                  }
                                } finally {
                                  if (sheetContext.mounted) {
                                    setSheet(() => busy = false);
                                  }
                                }
                              },
                      ),
                      if (hasPhoto)
                        OutlinedButton.icon(
                          icon: const Icon(Icons.hide_image_outlined, size: 18),
                          label: const Text('Remove photo'),
                          onPressed: busy
                              ? null
                              : () => setSheet(() {
                                  hasPhoto = false;
                                  draftPhoto = null;
                                }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Avatar',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _inkOf(context),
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
                          selected: !hasPhoto && emoji == choice,
                          onSelected: busy
                              ? null
                              : (_) => setSheet(() {
                                  emoji = choice;
                                  hasPhoto = false;
                                  draftPhoto = null;
                                }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Colour',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _inkOf(context),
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
                          onPressed: busy
                              ? null
                              : () async {
                                  setSheet(() => busy = true);
                                  try {
                                    await ref
                                        .read(userProfileProvider.notifier)
                                        .clear();
                                    if (sheetContext.mounted) {
                                      Navigator.of(sheetContext).pop();
                                    }
                                  } catch (_) {
                                    if (sheetContext.mounted) {
                                      setSheet(() => busy = false);
                                      ScaffoldMessenger.of(sheetContext)
                                          .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Could not reset your profile. Try again.',
                                              ),
                                            ),
                                          );
                                    }
                                  }
                                },
                          child: Text('Reset'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: busy
                              ? null
                              : () async {
                                  setSheet(() => busy = true);
                                  try {
                                    final notifier = ref.read(
                                      userProfileProvider.notifier,
                                    );
                                    if (draftPhoto != null ||
                                        hasPhoto !=
                                            profile.photoPath.isNotEmpty) {
                                      await notifier.replacePhoto(draftPhoto);
                                    }
                                    await notifier.setDisplayName(name);
                                    await notifier.setAvatarEmoji(emoji);
                                    await notifier.setAvatarColorIndex(
                                      colorIndex,
                                    );
                                    if (sheetContext.mounted) {
                                      Navigator.of(sheetContext).pop();
                                    }
                                  } catch (_) {
                                    if (sheetContext.mounted) {
                                      setSheet(() => busy = false);
                                      ScaffoldMessenger.of(sheetContext)
                                          .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Could not save your profile. Try again.',
                                              ),
                                            ),
                                          );
                                    }
                                  }
                                },
                          child: Text('Save'),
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
        _card(context, [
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
                              UserProfile.avatarColors[profile
                                  .avatarColorIndex],
                            ).withValues(alpha: 0.22),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          clipBehavior: Clip.antiAlias,
                          child:
                              profile.photoPath.isNotEmpty &&
                                  File(profile.photoPath).existsSync()
                              ? ClipOval(
                                  child: Image.file(
                                    File(profile.photoPath),
                                    width: 56,
                                    height: 56,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Text(
                                      profile.avatarLetter,
                                      style: _serif(30, color: Redesign.rose),
                                    ),
                                  ),
                                )
                              : profile.avatarEmoji.isNotEmpty
                              ? Text(
                                  profile.avatarEmoji,
                                  style: TextStyle(fontSize: 28),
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
                                  Icon(
                                    Icons.edit_outlined,
                                    size: 15,
                                    color: _mutedOf(context),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Edit your local profile',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: _mutedOf(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ]),
        _sectionTitle('Privacy'),
        _card(context, [
          ValueListenableBuilder<bool>(
            valueListenable: SakhiFeedback.soundOnNotifier,
            builder: (context, soundOn, _) => SwitchListTile(
              title: Text('Sound effects'),
              subtitle: Text('Play a sound when you interact with the app.'),
              value: soundOn,
              activeThumbColor: Redesign.rose,
              activeTrackColor: Redesign.rose.withValues(alpha: 0.45),
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: Redesign.hairline,
              onChanged: (on) => SakhiFeedback.setSoundOn(on),
            ),
          ),
          Divider(height: 1, color: Redesign.hairline),
          SwitchListTile(
            title: Text('App lock'),
            subtitle: Text('Require a PIN to open Sakhi'),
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
              title: Text('Change PIN'),
              trailing: Icon(Icons.chevron_right_rounded),
              onTap: () async {
                final pin = await showModalBottomSheet<String>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: _paperOf(context),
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
                title: Text('Unlock with biometrics'),
                subtitle: Text('Fingerprint or face, instead of PIN'),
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
              title: Text('Lock when'),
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
            title: Text('Discreet notifications'),
            subtitle: Text(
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
          _sectionTitle('Reminders'),
          _card(context, [
            _reminderTile(
              ref,
              ReminderKind.period,
              'Period coming up',
              'Two days before your expected period.',
            ),
            _divider(),
            _reminderTile(
              ref,
              ReminderKind.fertile,
              'Fertile window',
              'The day before your estimated fertile window.',
            ),
            _divider(),
            _reminderTile(
              ref,
              ReminderKind.pms,
              'PMS check-in',
              'A comfort nudge three days before your period.',
            ),
            _divider(),
            _reminderTile(
              ref,
              ReminderKind.logNudge,
              'Daily log nudge',
              'A gentle evening reminder to check in.',
            ),
          ]),
          _caption(
            'Local reminders only — they are scheduled on this phone, never '
            'sent from a server. Turn off any kind you do not want.',
          ),
          _sectionTitle('Backup'),
          const BackupSection(),
          _caption(
            'The file is encrypted with your passphrase before it leaves the '
            'app. Sakhi cannot read it and cannot recover a forgotten '
            'passphrase. Partner keys are never included.',
          ),
        ],
        _sectionTitle('Appearance'),
        _card(context, [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Theme',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: SakhiColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Light mode stays warm. Dark mode uses the same tokens '
                  'with inverted surfaces and lighter text.',
                  style: TextStyle(fontSize: 12, color: SakhiColors.muted),
                ),
                const SizedBox(height: 12),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('System'),
                      icon: Icon(Icons.brightness_auto_outlined),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text('Light'),
                      icon: Icon(Icons.light_mode_outlined),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text('Dark'),
                      icon: Icon(Icons.dark_mode_outlined),
                    ),
                  ],
                  selected: {appThemeController.mode},
                  onSelectionChanged: (selection) =>
                      appThemeController.set(selection.first),
                ),
              ],
            ),
          ),
        ]),
        _sectionTitle('Your role'),
        _card(context, [
          ListTile(
            leading: Icon(Icons.person_outline_rounded, color: Redesign.rose),
            title: Text(role.label),
            subtitle: Text(role.description),
            trailing: Icon(Icons.chevron_right_rounded),
            onTap: () async {
              final picked = await showDialog<UserRole>(
                context: context,
                builder: (context) => _RolePickerDialog(current: role),
              );
              if (picked != null && picked != role && context.mounted) {
                await ref.read(userRoleStateProvider.notifier).setRole(picked);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Role switched to ${picked.label}')),
                  );
                }
              }
            },
          ),
        ]),
        _caption(
          'Tracker: log your own cycle. '
          'Supporter: see shared cycle summaries from someone you trust. '
          'Explorer: use a simpler tracker without partner prompts.',
        ),
        if (role != UserRole.supporter) ...[
          _sectionTitle('Connected data'),
          _card(context, [
            ListTile(
              leading: Icon(
                Icons.health_and_safety_outlined,
                color: Redesign.rose,
              ),
              title: Text('Health Connect'),
              subtitle: Text(
                'Optional: steps, sleep, water and workouts as context',
              ),
              trailing: Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/settings/health-connect'),
            ),
          ]),
          _caption(
            'Read-only. Imports are labeled by source and never change '
            'your manual logs.',
          ),
        ],
        _sectionTitle('Local data'),
        _card(context, [
          ListTile(
            leading: const Icon(Icons.delete_outline_rounded),
            title: const Text('Erase data on this device'),
            onTap: () async {
              final erase = await showDialog<bool>(
                context: context,
                builder: (dialog) => _confirmDialog(
                  dialog,
                  title: 'Erase all local data?',
                  content: 'This removes your logs, settings, profile, PIN and partner keys from this device. Files you exported and copies you shared are separate. This cannot be undone.',
                  cancelLabel: 'Keep my data',
                  confirmLabel: 'Erase local data',
                ),
              );
              if (erase == true && context.mounted) {
                await LocalDataReset.erase(context);
              }
            },
          ),
        ]),
        _sectionTitle('About Sakhi'),
        _card(context, [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Private by design', style: _serif(20)),
                const SizedBox(height: 10),
                for (final line in const [
                  'No account · no cloud sync · no analytics',
                  'You choose whether to share a partner summary, export a PDF or save a backup',
                  'No ads · no paid features · open source',
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: Redesign.rose,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            line,
                            style: TextStyle(
                              fontSize: 14,
                              color: _mutedOf(context),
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
    backgroundColor: _paperOf(context),
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Redesign.radius),
      side: BorderSide(color: Redesign.hairline),
    ),
    title: Text(title, style: _serif(22)),
    content: Text(
      content,
      style: TextStyle(fontSize: 15, height: 1.5, color: Redesign.muted),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(false),
        child: Text(cancelLabel, style: TextStyle(color: Redesign.muted)),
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
              style: TextStyle(fontSize: 14, color: Redesign.muted),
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

/// Role picker: tracker / supporter / explorer. Switching changes which
/// screens Sakhi shows; nothing is deleted and nothing leaves the device.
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
      backgroundColor: _cardOf(context),
      surfaceTintColor: Colors.transparent,
      title: Text('Switch role', style: _serif(22)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final role in UserRole.values)
              ListTile(
                title: Text(role.label),
                subtitle: Text(role.description),
                trailing: Icon(
                  _picked == role
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: _picked == role ? Redesign.rose : _mutedOf(context),
                ),
                onTap: () => setState(() => _picked = role),
              ),
            const SizedBox(height: 6),
            Text(
              'Switching hides your tracking screens in supporter mode. '
              'You can switch back to see your logs again.',
              style: TextStyle(fontSize: 12, color: _mutedOf(context)),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_picked),
          child: const Text('Continue'),
        ),
      ],
    );
  }
}
