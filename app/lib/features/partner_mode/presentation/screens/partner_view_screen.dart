import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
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
    return Scaffold(
      backgroundColor: Redesign.paper,
      appBar: AppBar(
        title: const TextStyleAwareTitle(),
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        actions: const [QuickExitButton()],
      ),
      body: SafeArea(
        child: share == null
            ? Center(
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: Text(
                    'Nothing shared with you right now.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Redesign.muted),
                  ),
                ),
              )
            : _shareBody(context, ref, share),
      ),
    );
  }

  Future<void> _forget(BuildContext context, WidgetRef ref, int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove this share?'),
        content: const Text(
          'This removes the saved summary and pairing key from this phone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(partnerRepositoryProvider).forgetReceivedShare(id);
      if (context.mounted) context.go('/partner');
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not remove this share. Try again.'),
          ),
        );
      }
    }
  }

  Widget _shareBody(BuildContext context, WidgetRef ref, ReceivedShare share) {
    // A stored share can be corrupt or hand-edited. Never let a parse error
    // crash the read-only partner view — show the empty state instead.
    PartnerSummary summary;
    try {
      summary = PartnerSummary.fromJson(share.summaryJson);
    } catch (_) {
      summary = PartnerSummary.empty();
    }
    final ended = share.endedAt != null;
    final expiry = share.grantExpiresAt;
    final expired =
        expiry != null && ref.watch(receivedGrantExpiredProvider(expiry));
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 4),
          Text(
            'Shared with you',
            style: TextStyle(
              fontFamily: 'Fraunces',
              fontFamilyFallback: ['serif'],
              fontSize: 38,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.8,
              color: Redesign.ink,
            ),
          ),
          const SizedBox(height: 20),
          // Persistent consent banner — a quiet, non-interactive card.
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFBE7EA),
              borderRadius: BorderRadius.circular(Redesign.radius),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.favorite_border,
                  color: Redesign.rose,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Shared by ${share.ownerDisplayName}. They can stop '
                    'sharing anytime.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                      color: Redesign.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (ended || expired) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF4E9E2),
                borderRadius: BorderRadius.circular(Redesign.radius),
              ),
              child: Text(
                ended
                    ? 'This share has ended. What was already shown stays '
                          'visible, but no new updates will arrive.'
                    : 'This share has expired. What was already shown stays '
                          'visible, but no new updates will arrive.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                  color: Redesign.ink,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          MirrorPreview(summary: summary, received: true),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: BoxDecoration(
              color: Redesign.mintSurface,
              borderRadius: BorderRadius.circular(Redesign.radius),
            ),
            child: Text(
              'Read-only. Received ${MaterialLocalizations.of(context).formatCompactDate(share.receivedAt.toLocal())}.',
              style: const TextStyle(fontSize: 13, color: Color(0xFF4F7A63)),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => context.push('/partner/view/scan'),
            child: const Text('Scan an update'),
          ),
          TextButton(
            onPressed: () => context.push('/partner/view/manual'),
            child: const Text('Enter an update code manually'),
          ),
          TextButton(
            onPressed: () => _forget(context, ref, share.id),
            child: const Text('Remove saved share'),
          ),
          const SizedBox(height: 14),
          Text(
            'This is a summary — the details stay on their phone. '
            'Please treat it gently.',
            style: TextStyle(
              fontSize: 13,
              color: Redesign.muted,
              fontStyle: FontStyle.italic,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Serif app-bar title kept intentionally plain — the screen has no
/// tracker chrome, only the shared summary and Quick exit.
class TextStyleAwareTitle extends StatelessWidget {
  const TextStyleAwareTitle({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      'Shared cycle',
      style: TextStyle(
        fontFamily: 'Fraunces',
        fontFamilyFallback: ['serif'],
        fontSize: 19,
        fontWeight: FontWeight.w600,
        color: Redesign.ink,
      ),
    );
  }
}
