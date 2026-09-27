import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/lock/app_lock.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/features/cycle_tracking/domain/user_role.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/user_role_provider.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/sakhi_nav_bar.dart';
import 'package:sakhi/features/partner_mode/data/repositories/partner_repository.dart';
import 'package:sakhi/features/partner_mode/presentation/providers/partner_providers.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/mirror_preview.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/quick_exit_button.dart';

/// The one-tap revocation dialog. Extracted for widget tests: the copy
/// here is a safety promise and must stay exact.
Future<bool?> showStopSharingDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      return AlertDialog(
        title: const Text('Stop sharing?'),
        content: Text(
          "This stops future updates. Anything already shown can't be "
          'taken back.',
          style: theme.textTheme.bodyLarge,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep sharing'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
            ),
            child: const Text('Stop sharing'),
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
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: SakhiColors.background,
      appBar: AppBar(
        title: const Text('Partner'),
        backgroundColor: Colors.transparent,
        actions: const [QuickExitButton()],
      ),
      body: SafeArea(
        child: connection == null
            ? _landing(context, theme, ref)
            : _dashboard(context, theme, ref, connection),
      ),
      // Every role gets the tab bar: supporters see Partner · Settings;
      // trackers see the full five-tab bar with Partner selected, so the
      // Partner tab is never a dead end (go_router replaces the stack, so
      // without this the system back button would exit the app).
      bottomNavigationBar: role == null
          ? null
          : SakhiNavBar(currentIndex: role == UserRole.supporter ? 0 : 4),
    );
  }

  // -- No active share ------------------------------------------------------

  Widget _landing(BuildContext context, ThemeData theme, WidgetRef ref) {
    final lockOn = ref.watch(appLockProvider).value?.lockEnabled ?? false;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Share with someone you trust',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Sharing is off. When you turn it on, one person you choose '
            'can see parts of your cycle — only the summaries you approve, '
            'only for as long as you allow.',
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 20),
          Container(
            decoration: sakhiCardDecoration(),
            padding: const EdgeInsets.all(20),
            child: Column(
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
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.wifi_outlined,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Your partner only sees updates when you\'re together '
                    '— or when you choose.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => context.push('/partner/view'),
                  child: const Text('View a shared cycle'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => context.push('/partner/setup'),
                  child: const Text('Start sharing'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              'Need support? India Women Helpline: 181 (24x7, free).',
              style: theme.textTheme.bodySmall?.copyWith(
                color: SakhiColors.muted,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          if (!lockOn) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.lock_outline,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Tip: turn on App lock in Settings → Privacy so these '
                      'screens stay private on this phone.',
                      style: theme.textTheme.bodySmall,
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
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check, size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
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
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
    return Container(
      decoration: sakhiCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: theme.colorScheme.primary.withValues(
                  alpha: 0.12,
                ),
                child: Icon(
                  Icons.person_outline,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sharing with ${connection.displayName}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '$scopeLabel · ${expiryCountdown(connection.expiresAt)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: SakhiColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Active',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonal(
                onPressed: () =>
                    context.push('/partner/pair?connectionId=${connection.id}'),
                child: const Text('Sync now'),
              ),
              OutlinedButton(
                onPressed: () => _renewSheet(context, ref, connection.id),
                child: const Text('Change expiry'),
              ),
              OutlinedButton(
                onPressed: () => _revokeDialog(context, ref),
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                ),
                child: const Text('Stop sharing'),
              ),
            ],
          ),
        ],
      ),
    );
  }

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
          MirrorPreview(summary: summary, viewerName: connection.displayName)
        else
          Container(
            decoration: sakhiCardDecoration(),
            padding: const EdgeInsets.all(20),
            child: const Center(child: CircularProgressIndicator()),
          ),
        const SizedBox(height: 8),
        Text(
          () {
            final last = connection.lastSyncedAt;
            return last == null
                ? 'Not synced yet.'
                : 'Last synced ${_relative(last)}.';
          }(),
          style: theme.textTheme.bodySmall?.copyWith(color: SakhiColors.muted),
        ),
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
    return Container(
      decoration: sakhiCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Activity',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          if (events.isEmpty)
            Text(
              'No activity yet.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SakhiColors.muted,
              ),
            )
          else
            for (final e in events)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _auditIcon(e.eventType),
                      size: 18,
                      color: SakhiColors.muted,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.detail, style: theme.textTheme.bodyMedium),
                          Text(
                            _relative(e.createdAt),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: SakhiColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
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

  // -- Revoke ----------------------------------------------------------------

  Future<void> _revokeDialog(BuildContext context, WidgetRef ref) async {
    final confirmed = await showStopSharingDialog(context);
    if (confirmed == true && context.mounted) {
      await ref.read(partnerRepositoryProvider).revokeCurrent();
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
        final theme = Theme.of(ctx);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Text(
                  'Sharing ends automatically — renewing just sets a new '
                  'end date. Nothing renews itself.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: SakhiColors.muted,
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
        );
      },
    );
    if (picked != null && context.mounted) {
      await ref
          .read(partnerRepositoryProvider)
          .renewCurrent(newExpiry: picked.expiresAtFrom(DateTime.now()));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sharing renewed: ${picked.label}.')),
        );
      }
    }
  }
}
