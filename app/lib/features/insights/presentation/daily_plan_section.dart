import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/features/cycle_tracking/domain/daily_plan.dart';
import 'package:sakhi/features/insights/daily_plan_provider.dart';
import 'package:sakhi/features/insights/plan_feedback.dart';

/// "For you today" — the ranked daily plan.
///
/// This is the surface that turns logging into something useful: three
/// suggestions, each with its reason, and two explicit feedback buttons that
/// re-rank tomorrow's list. Read-only otherwise; no network.
class DailyPlanSection extends ConsumerWidget {
  const DailyPlanSection({super.key, this.compact = false});

  /// Compact renders only the top card (used on Home).
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(dailyPlanProvider);
    final feedback = ref.watch(planFeedbackProvider);
    final items = compact ? plan.items.take(1).toList() : plan.items;

    return Container(
      decoration: BoxDecoration(
        color: SakhiColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SakhiColors.border),
      ),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'FOR YOU TODAY',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.3,
                        color: SakhiColors.accentText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      plan.summary,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: SakhiColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'How this list is ranked',
                onPressed: () => _showWhy(context, ref, plan),
                icon: Icon(
                  Icons.info_outline_rounded,
                  size: 19,
                  color: SakhiColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Divider(height: 22, thickness: 1, color: SakhiColors.border),
            _PlanCard(
              candidate: items[i],
              saved: feedback.saved.containsKey(items[i].action.id),
              onSave: () => ref
                  .read(planFeedbackProvider.notifier)
                  .toggleSaved(items[i].action.id),
              onDismiss: () {
                ref
                    .read(planFeedbackProvider.notifier)
                    .dismiss(items[i].action.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Noted. It moves down the list; clear feedback anytime.',
                    ),
                  ),
                );
              },
            ),
          ],
          if (compact && plan.items.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '+${plan.items.length - 1} more on Insights',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: SakhiColors.muted,
                ),
              ),
            ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Future<void> _showWhy(
    BuildContext context,
    WidgetRef ref,
    DailyPlan plan,
  ) async {
    final feedback = ref.read(planFeedbackProvider);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('How this list is ranked'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              plan.basis,
              style: const TextStyle(fontSize: 13.5, height: 1.5),
            ),
            const SizedBox(height: 12),
            Text(
              'Signals learned so far: ${feedback.totalSignals}. '
              'Saving raises a suggestion; "Not for me" lowers it.',
              style: const TextStyle(fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 12),
            const Text(
              'This is a content-based ranker, not a medical model. It never '
              'predicts a condition and never calls a symptom a diagnosis.',
              style: TextStyle(fontSize: 12, height: 1.5),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await ref.read(planFeedbackProvider.notifier).clear();
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
            },
            child: const Text('Clear feedback'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.candidate,
    required this.saved,
    required this.onSave,
    required this.onDismiss,
  });

  final PlanCandidate candidate;
  final bool saved;
  final VoidCallback onSave;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final a = candidate.action;
    return Padding(
      key: ValueKey('plan_${a.id}'),
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: SakhiColors.primaryTint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  a.kind.label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                    color: SakhiColors.accentText,
                  ),
                ),
              ),
              const Spacer(),
              Semantics(
                label: saved ? 'Saved suggestion' : 'Save suggestion',
                child: InkWell(
                  onTap: onSave,
                  borderRadius: BorderRadius.circular(999),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(
                      saved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      size: 19,
                      color: saved
                          ? SakhiColors.accentText
                          : SakhiColors.muted,
                    ),
                  ),
                ),
              ),
              Semantics(
                label: 'Not for me',
                child: InkWell(
                  onTap: onDismiss,
                  borderRadius: BorderRadius.circular(999),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: SakhiColors.muted,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            a.title,
            style: TextStyle(
              fontFamily: 'Georgia',
              fontFamilyFallback: const ['serif'],
              fontSize: 18,
              height: 1.25,
              fontWeight: FontWeight.w600,
              color: SakhiColors.text,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            a.detail,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: SakhiColors.muted,
            ),
          ),
          const SizedBox(height: 7),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 12,
                color: SakhiColors.accentText,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Why: ${candidate.why}',
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                    color: SakhiColors.accentText,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
