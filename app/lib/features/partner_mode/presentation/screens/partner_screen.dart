import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/lock/app_lock.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/core/theme/theme_aware.dart';
import 'package:sakhi/features/cycle_tracking/domain/user_role.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/user_role_provider.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/sakhi_nav_bar.dart';
import 'package:sakhi/features/partner_mode/data/repositories/partner_repository.dart';
import 'package:sakhi/features/partner_mode/domain/partner_summary.dart';
import 'package:sakhi/features/partner_mode/presentation/providers/partner_providers.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/mirror_preview.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/quick_exit_button.dart';
import 'package:sakhi/motion/motion.dart';

Color get _roseTint => SakhiColors.primaryTint;
const _mintSoft = Color(0xFFE7F2EA);

TextStyle _serif(double size) => TextStyle(
  fontFamily: 'Fraunces',
  fontFamilyFallback: const ['serif'],
  fontSize: size,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.6,
  color: inkNow(),
);

Widget _softCard(Widget child, {EdgeInsetsGeometry? padding}) => Container(
  decoration: BoxDecoration(
    color: cardNow(),
    borderRadius: BorderRadius.circular(Redesign.radius),
    border: Border.all(color: lineNow()),
  ),
  child: Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(Redesign.radius),
    clipBehavior: Clip.antiAlias,
    child: padding == null ? child : Padding(padding: padding, child: child),
  ),
);

/// The one-tap revocation dialog. Extracted for widget tests: the copy
/// here is a safety promise and must stay exact.
Future<bool?> showStopSharingDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        backgroundColor: paperNow(),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Redesign.radius),
          side: BorderSide(color: lineNow()),
        ),
        title: Text('Stop sharing?', style: _serif(26)),
        content: Text(
          "This stops future updates. Anything already shown can't be "
          'taken back.',
          style: TextStyle(fontSize: 15, height: 1.5, color: mutedNow()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Keep sharing',
              style: TextStyle(color: inkNow(), fontWeight: FontWeight.w700),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Redesign.rose,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              textStyle: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: Text('Stop sharing'),
          ),
        ],
      );
    },
  );
}

/// Owner dashboard: who you're sharing with, what's shared, when it ends,
/// what they see, and the audit log. One-tap revocation.
class PartnerScreen extends ConsumerWidget {
  const PartnerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Enforce expiry every time the area is opened.
    ref.watch(partnerExpirySweepProvider);
    final connection = ref.watch(activeConnectionProvider).value;
    // Don't guess the role while it's loading: the tab count differs per
    // role, and swapping the tab list under an already-built NavigationBar
    // glitches its selection indicator. The bar inserts fresh once known.
    final role = ref.watch(userRoleStateProvider).value;
    final expired =
        role != null && role != UserRole.supporter && connection == null
        ? ref.watch(expiredConnectionProvider).value
        : null;
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: paperNow(),
      appBar: AppBar(
        title: Text('Partner', style: _serif(20)),
        backgroundColor: Colors.transparent,
        actions: const [QuickExitButton()],
      ),
      body: SafeArea(
        child: role == UserRole.supporter
            ? _supporterLanding(context, ref)
            : connection != null
            ? _dashboard(context, theme, ref, connection)
            : expired != null
            ? _expired(context, ref, expired)
            : _landing(context, theme, ref),
      ),
      // Every role gets the tab bar: supporters see Partner · Settings;
      // trackers see the full five-tab bar with Partner selected, so the
      // Partner tab is never a dead end (go_router replaces the stack, so
      // without this the system back button would exit the app).
      bottomNavigationBar: role == null
          ? null
          : SakhiNavBar(currentIndex: role == UserRole.supporter ? 0 : 5),
    );
  }

  /// Supporter/partner landing: connect + view shared. NOT sharing controls.
  Widget _supporterLanding(BuildContext context, WidgetRef ref) {
    final outgoing = ref.watch(activeConnectionProvider).value;
    if (outgoing != null) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Outgoing share', style: _serif(30)),
          const SizedBox(height: 12),
          const Text(
            'You set up an outgoing share before switching roles. Stop it here to receive someone else’s summary.',
          ),
          TextButton(
            onPressed: () => _revokeDialog(context, ref, outgoing.id),
            child: const Text('Stop sharing'),
          ),
        ],
      );
    }
    final share = ref.watch(activeReceivedShareProvider).value;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Partner', style: _serif(38)),
          const SizedBox(height: 6),
          Text(
            'See what someone shares with you.',
            style: TextStyle(fontSize: 16, color: mutedNow()),
          ),
          const SizedBox(height: 20),
          const Center(child: _PairIllustration()),
          const SizedBox(height: 20),
          Text(
            share == null
                ? 'Not connected yet.'
                : 'Shared by ${share.ownerDisplayName}',
            textAlign: TextAlign.center,
            style: _serif(28),
          ),
          const SizedBox(height: 10),
          Text(
            share == null
                ? 'Connect to someone who is tracking. They choose what to share; '
                      'you only see what they approve. You do not need to share '
                      'anything yourself.'
                : 'Open the saved summary, or connect to their phone to receive an update.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, height: 1.5, color: mutedNow()),
          ),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Redesign.rose,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            onPressed: () => context.push('/partner/view'),
            child: Text(
              share == null ? 'Connect to someone' : 'View shared cycle',
            ),
          ),
        ],
      ),
    );
  }
  // -- No active share ------------------------------------------------------

  Widget _landing(BuildContext context, ThemeData theme, WidgetRef ref) {
    final lockOn = ref.watch(appLockProvider).value?.lockEnabled ?? false;
    if (ref.watch(activeReceivedShareProvider).value != null) {
      return _supporterLanding(context, ref);
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Partner', style: _serif(38)),
          const SizedBox(height: 6),
          Text(
            'Who can see your cycle.',
            style: TextStyle(fontSize: 16, color: mutedNow()),
          ),
          const SizedBox(height: 20),
          const Center(child: _PairIllustration()),
          const SizedBox(height: 20),
          Text(
            'Nobody sees your cycle.',
            textAlign: TextAlign.center,
            style: _serif(30),
          ),
          const SizedBox(height: 10),
          Text(
            'Share with someone you trust',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Redesign.rose,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Sharing is off. When you turn it on, one person you choose '
            'can see parts of your cycle — only the summaries you approve, '
            'only for as long as you allow.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, height: 1.5, color: mutedNow()),
          ),
          const SizedBox(height: 24),
          _softCard(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _landingLine(
                  theme,
                  'They never see your logs, symptoms, '
                  'moods, or notes.',
                ),
                _landingLine(
                  theme,
                  'You approve the exact fields first — '
                  'and see a preview of what they get.',
                ),
                _landingLine(
                  theme,
                  'Sharing ends automatically after '
                  'the time you pick.',
                ),
                _landingLine(theme, 'You can stop it anytime with one tap.'),
              ],
            ),
            padding: const EdgeInsets.all(20),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _mintSoft,
              borderRadius: BorderRadius.circular(Redesign.radius),
            ),
            child: Row(
              children: [
                Icon(Icons.wifi_outlined, size: 20, color: Color(0xFF4F7A63)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Choose when to send an update while both phones are on the same Wi-Fi.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: inkNow(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 54,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SakhiColors.accentText,
                      side: BorderSide(color: lineNow()),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                      textStyle: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () => context.push('/partner/view'),
                    child: Text('View a shared cycle'),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 54,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Redesign.rose,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                      textStyle: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () => context.push('/partner/setup'),
                    child: Text('Start sharing'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Need support? India Women Helpline: 181 (24x7, free).',
            style: TextStyle(fontSize: 12, color: mutedNow()),
            textAlign: TextAlign.center,
          ),
          if (!lockOn) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _roseTint,
                borderRadius: BorderRadius.circular(Redesign.radius),
              ),
              child: Row(
                children: [
                  Icon(Icons.lock_outline, size: 20, color: Redesign.rose),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Tip: turn on App lock in Settings → Privacy so these '
                      'screens stay private on this phone.',
                      style: TextStyle(fontSize: 13, color: inkNow()),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _landingLine(ThemeData theme, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_outline, size: 18, color: Color(0xFF4F7A63)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 14, height: 1.45, color: inkNow()),
            ),
          ),
        ],
      ),
    );
  }

  // -- Active share dashboard ------------------------------------------------

  Widget _dashboard(
    BuildContext context,
    ThemeData theme,
    WidgetRef ref,
    PartnerConnection connection,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _connectionCard(context, theme, ref, connection),
          const SizedBox(height: 16),
          _mirrorCard(context, theme, ref, connection),
          const SizedBox(height: 16),
          _auditCard(context, theme, ref, connection.id),
        ],
      ),
    );
  }

  Widget _connectionCard(
    BuildContext context,
    ThemeData theme,
    WidgetRef ref,
    PartnerConnection connection,
  ) {
    final scopeLabel = (connection.scopePreset) == 'period_timing'
        ? 'Period timing'
        : (connection.scopePreset) == 'cycle_phases'
        ? 'Cycle phases'
        : 'Custom';
    return _softCard(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _roseTint,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  connection.displayName.isEmpty
                      ? '?'
                      : connection.displayName[0].toUpperCase(),
                  style: _serif(24).copyWith(color: Redesign.rose),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sharing as ${connection.displayName}',
                      style: _serif(18),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$scopeLabel · ${expiryCountdown(connection.expiresAt)}',
                      style: TextStyle(fontSize: 13, color: mutedNow()),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _mintSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 8, color: Color(0xFF4F7A63)),
                    SizedBox(width: 6),
                    Text(
                      'Active',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF4F7A63),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _smallPill(
                'Sync now',
                SakhiColors.primary,
                Colors.white,
                () => context.push('/partner/pair', extra: connection.id),
              ),
              _smallPill(
                'Change fields',
                SakhiColors.card,
                SakhiColors.text,
                () => _editFields(context, ref, connection.id),
              ),
              _smallPill(
                'Change expiry',
                SakhiColors.card,
                SakhiColors.text,
                () => _renewSheet(context, ref, connection.id),
              ),
              _smallPill(
                'Stop sharing',
                SakhiColors.card,
                SakhiColors.accentText,
                () => _revokeDialog(context, ref, connection.id),
              ),
            ],
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
    );
  }

  Widget _smallPill(String label, Color bg, Color fg, VoidCallback onTap) =>
      PopOnTap(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: bg == SakhiColors.card
                ? Border.all(color: SakhiColors.border)
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ),
      );

  Widget _mirrorCard(
    BuildContext context,
    ThemeData theme,
    WidgetRef ref,
    PartnerConnection connection,
  ) {
    final summary = ref.watch(livePartnerSummaryProvider(connection.id)).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (summary != null)
          MirrorPreview(summary: summary)
        else
          _softCard(
            const SizedBox(
              height: 120,
              child: Center(
                child: CircularProgressIndicator(color: Redesign.rose),
              ),
            ),
          ),
        const SizedBox(height: 10),
        Text(() {
          final last = connection.lastSyncedAt;
          return last == null
              ? 'Not synced yet.'
              : 'Last synced ${_relative(last)}.';
        }(), style: TextStyle(fontSize: 12, color: mutedNow())),
      ],
    );
  }

  Widget _auditCard(
    BuildContext context,
    ThemeData theme,
    WidgetRef ref,
    int connectionId,
  ) {
    final events = ref.watch(partnerAuditLogProvider(connectionId)).value ?? [];
    return _softCard(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Activity', style: _serif(20)),
          const SizedBox(height: 10),
          if (events.isEmpty)
            Text(
              'No activity yet.',
              style: TextStyle(fontSize: 14, color: mutedNow()),
            )
          else
            for (final e in events)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(_auditIcon(e.eventType), size: 18, color: mutedNow()),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.detail,
                            style: TextStyle(fontSize: 14, color: inkNow()),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _relative(e.createdAt),
                            style: TextStyle(fontSize: 12, color: mutedNow()),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
      padding: const EdgeInsets.all(20),
    );
  }

  IconData _auditIcon(String type) {
    switch (type) {
      case 'created':
        return Icons.person_add_outlined;
      case 'sync':
        return Icons.sync_outlined;
      case 'scope_changed':
        return Icons.tune_outlined;
      case 'renewed':
        return Icons.schedule_outlined;
      case 'revoked':
        return Icons.block_outlined;
      case 'expired':
        return Icons.timer_off_outlined;
      default:
        return Icons.circle_outlined;
    }
  }

  String _relative(DateTime at) {
    final diff = DateTime.now().difference(at);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes} min ago';
    if (diff.inDays < 1) return '${diff.inHours} h ago';
    if (diff.inDays < 30) return '${diff.inDays} d ago';
    return '${at.day}/${at.month}/${at.year}';
  }

  Widget _expired(
    BuildContext context,
    WidgetRef ref,
    PartnerConnection grant,
  ) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Sharing has expired', style: _serif(30)),
        const SizedBox(height: 12),
        Text(
          'Future updates are paused. Review the shared fields before renewing.',
        ),
        ref
            .watch(scopesStreamProvider(grant.id))
            .when(
              data: (scopes) => Text(
                [
                  for (final s in scopes)
                    if (s.isEnabled) PartnerFieldInfo.all[s.fieldName]?.title,
                ].nonNulls.join(', '),
              ),
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => const Text('Could not load shared fields.'),
            ),
        FilledButton(
          onPressed: () => _renewSheet(context, ref, grant.id),
          child: const Text('Renew sharing'),
        ),
        TextButton(
          onPressed: () => _revokeDialog(context, ref, grant.id),
          child: const Text('Stop sharing'),
        ),
      ],
    );
  }

  Future<void> _editFields(BuildContext context, WidgetRef ref, int id) async {
    final repo = ref.read(partnerRepositoryProvider);
    try {
      final selection = await repo.enabledFields(id);
      if (!context.mounted) return;
      final save = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => SafeArea(
          child: StatefulBuilder(
            builder: (ctx, update) => SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Choose what they see', style: _serif(24)),
                  for (final field in PartnerFields.all)
                    CheckboxListTile(
                      title: Text(PartnerFieldInfo.all[field]!.title),
                      value: selection.contains(field),
                      onChanged: (enabled) {
                        update(() {
                          if (enabled == true) {
                            selection.add(field);
                          } else {
                            selection.remove(field);
                          }
                        });
                      },
                    ),
                  const Text('Changes apply to the next summary you send.'),
                  FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: const Text('Save fields'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      if (save == true && context.mounted) {
        await repo.setCustomFields(id, selection);
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not update shared fields. Try again.'),
          ),
        );
      }
    }
  }

  // -- Revoke ----------------------------------------------------------------

  Future<void> _revokeDialog(
    BuildContext context,
    WidgetRef ref,
    int id,
  ) async {
    final confirmed = await showStopSharingDialog(context);
    if (confirmed == true && context.mounted) {
      try {
        await ref.read(partnerRepositoryProvider).revokeConnection(id);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not finish stopping the share. Try again.'),
            ),
          );
        }
        return;
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Sharing stopped.')));
      }
    }
  }

  // -- Renew -----------------------------------------------------------------

  Future<void> _renewSheet(
    BuildContext context,
    WidgetRef ref,
    int connectionId,
  ) async {
    final picked = await showModalBottomSheet<ShareExpiry>(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Container(
            decoration: BoxDecoration(
              color: Redesign.paper,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(Redesign.radius),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Text(
                    'Sharing ends automatically — renewing just sets a new '
                    'end date. Nothing renews itself.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: mutedNow(),
                    ),
                  ),
                ),
                for (final expiry in ShareExpiry.values)
                  ListTile(
                    title: Text(expiry.label),
                    onTap: () => Navigator.of(ctx).pop(expiry),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
    if (picked != null && context.mounted) {
      try {
        await ref
            .read(partnerRepositoryProvider)
            .renew(connectionId, picked.expiresAtFrom(DateTime.now()));
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'This share could not be renewed. Check its status and try again.',
              ),
            ),
          );
        }
        return;
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sharing renewed: ${picked.label}.')),
        );
      }
    }
  }
}

/// Two quiet dashed circles with a rose marker — the "nobody sees your
/// cycle" illustration. Pure paint, no imagery or tracker chrome.
class _PairIllustration extends StatelessWidget {
  const _PairIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      height: 104,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 8,
            child: CustomPaint(
              size: const Size(96, 96),
              painter: _DashedCirclePainter(const Color(0xFFC9BDB4)),
            ),
          ),
          Positioned(
            right: 8,
            child: CustomPaint(
              size: const Size(96, 96),
              painter: _DashedCirclePainter(const Color(0xFFC9BDB4)),
            ),
          ),
          const Positioned(
            top: 0,
            child: SizedBox(
              width: 14,
              height: 14,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Redesign.rose,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width / 2 - 2;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    const segments = 30;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: radius,
    );
    for (var i = 0; i < segments; i++) {
      final start = (i / segments) * 2 * math.pi;
      final sweep = (0.55 / segments) * 2 * math.pi;
      canvas.drawArc(rect, start, sweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCirclePainter oldDelegate) =>
      oldDelegate.color != color;
}
