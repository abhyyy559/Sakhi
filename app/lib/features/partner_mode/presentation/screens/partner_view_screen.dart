import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/features/partner_mode/data/repositories/partner_repository.dart';
import 'package:sakhi/features/partner_mode/domain/partner_summary.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/mirror_preview.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/quick_exit_button.dart';

/// The partner's read-only view of a shared cycle.
///
/// Deliberately no share, export, screenshot-helper, or forward controls.
/// The consent banner is persistent: "Shared by [name]. They can stop
/// sharing anytime."
class PartnerViewScreen extends ConsumerWidget {
  const PartnerViewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final share = ref.watch(activeReceivedShareProvider).value;
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: SakhiColors.background,
      appBar: AppBar(
        title: const Text('Shared cycle'),
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        actions: const [QuickExitButton()],
      ),
      body: SafeArea(
        child: share == null
            ? Center(
                child: Text(
                  'Nothing shared with you right now.',
                  style: theme.textTheme.bodyLarge,
                ),
              )
            : _shareBody(context, theme, ref, share),
      ),
    );
  }

  Widget _shareBody(
    BuildContext context,
    ThemeData theme,
    WidgetRef ref,
    ReceivedShare share,
  ) {
    // A stored share can be corrupt or hand-edited. Never let a parse error
    // crash the read-only partner view — show the empty state instead.
    PartnerSummary summary;
    try {
      summary = PartnerSummary.fromJson(share.summaryJson);
    } catch (_) {
      summary = PartnerSummary.empty();
    }
    final ended = share.endedAt != null;
    final expired =
        share.grantExpiresAt != null &&
        share.grantExpiresAt!.isBefore(DateTime.now());
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Persistent consent banner.
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.favorite_border, color: theme.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Shared by ${share.ownerDisplayName}. They can stop '
                    'sharing anytime.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (ended || expired) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                ended
                    ? 'This share has ended. What was already shown stays '
                          'visible, but no new updates will arrive.'
                    : 'This share has expired. What was already shown stays '
                          'visible, but no new updates will arrive.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          MirrorPreview(summary: summary),
          const SizedBox(height: 16),
          Text(
            'This is a summary — the details stay on their phone. '
            'Please treat it gently.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: SakhiColors.muted,
              fontStyle: FontStyle.italic,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
