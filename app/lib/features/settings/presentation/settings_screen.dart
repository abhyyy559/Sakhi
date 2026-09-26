import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:sakhi/core/lock/app_lock.dart';
import 'package:sakhi/core/lock/widgets/pin_pad.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';

/// Settings: privacy controls (app lock, discreet notifications) and about.
///
/// The `/settings` route previously rendered a placeholder; this is the real
/// screen. Everything here is on-device — there is no account to manage.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lockAsync = ref.watch(appLockProvider);

    return Scaffold(
      backgroundColor: SakhiColors.background,
      appBar: AppBar(
        title: Text('Settings', style: sakhiSerif(size: 24)),
        backgroundColor: SakhiColors.background,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.go('/home'),
        ),
      ),
      body: lockAsync.when(
        data: (settings) => _SettingsBody(settings: settings),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Could not load settings: $e')),
      ),
      // No bottom nav bar: none of the five tabs is active on Settings,
      // and the app bar back button returns to Home.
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
        backgroundColor: SakhiColors.background,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
        builder: (context) => AlertDialog(
          title: const Text('Turn off app lock?'),
          content: const Text(
            'Anyone who opens Sakhi on this phone will see your data. '
            'Your logs stay on the device either way.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Keep lock'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Turn off'),
            ),
          ],
        ),
      );
      if (confirm == true) {
        await ref.read(appLockProvider.notifier).clearLock();
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final biometricAvailable =
        ref.watch(biometricAvailableProvider).value ?? false;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        _SectionTitle('Privacy'),
        // Material inside the decorated card: ListTiles paint ink splashes
        // on the nearest Material ancestor — without this the card's
        // DecoratedBox would hide them (and Flutter asserts in debug).
        Container(
          decoration: sakhiCardDecoration(),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('App lock'),
                  subtitle: const Text('Require a PIN to open Sakhi'),
                  value: settings.lockEnabled,
                  onChanged: (on) => _toggleLock(context, ref, on),
                ),
                if (settings.lockEnabled) ...[
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    title: const Text('Change PIN'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      final pin = await showModalBottomSheet<String>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: SakhiColors.background,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(24),
                          ),
                        ),
                        builder: (context) =>
                            const _SetPinSheet(title: 'Choose a new PIN'),
                      );
                      if (pin != null) {
                        await ref
                            .read(appLockProvider.notifier)
                            .enableWithPin(pin);
                      }
                    },
                  ),
                  if (biometricAvailable) ...[
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    SwitchListTile(
                      title: const Text('Unlock with biometrics'),
                      subtitle: const Text(
                        'Fingerprint or face, instead of PIN',
                      ),
                      value: settings.useBiometric,
                      onChanged: (v) =>
                          ref.read(appLockProvider.notifier).setUseBiometric(v),
                    ),
                  ],
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    title: const Text('Lock when'),
                    trailing: DropdownButton<LockTimeout>(
                      value: settings.lockTimeout,
                      underline: const SizedBox.shrink(),
                      items: LockTimeout.values
                          .map(
                            (t) => DropdownMenuItem(
                              value: t,
                              child: Text(t.label),
                            ),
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
                const Divider(height: 1, indent: 16, endIndent: 16),
                SwitchListTile(
                  title: const Text('Discreet notifications'),
                  subtitle: const Text(
                    'Hide cycle details in notification previews — '
                    'they only say a gentle reminder is waiting.',
                  ),
                  value: settings.discreetNotifications,
                  onChanged: (v) => ref
                      .read(appLockProvider.notifier)
                      .setDiscreetNotifications(v),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'App lock keeps casual glances out of Sakhi. Full database '
            'encryption is on the roadmap — until then, your phone\u2019s lock '
            'screen is the main protection for data at rest.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: SakhiColors.muted,
            ),
          ),
        ),
        const SizedBox(height: 24),
        _SectionTitle('About Sakhi'),
        Container(
          decoration: sakhiCardDecoration(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Private by design', style: sakhiSerif(size: 18)),
              const SizedBox(height: 8),
              for (final line in const [
                'No account · no cloud · no analytics',
                'Your data never leaves this phone',
                'No ads · no paid features · open source',
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: SakhiColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          line,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: SakhiColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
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

  void _onCompleted(String pin) {
    if (_first == null) {
      setState(() => _first = pin);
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
    final theme = Theme.of(context);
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
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: SakhiColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(widget.title, style: sakhiSerif(size: 22)),
            const SizedBox(height: 6),
            Text(
              _first == null
                  ? 'You\u2019ll enter this every time you open Sakhi.'
                  : 'Enter it once more to confirm.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SakhiColors.muted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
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
