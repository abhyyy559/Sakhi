import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/features/cycle_tracking/domain/irregularity_flags.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/age_range_provider.dart';

/// Dismissed flag kinds, persisted on-device so a dismissed card stays
/// dismissed across launches. A flag kind the user never dismissed still
/// surfaces — including kinds that trigger later from new data.
const _dismissedPrefsKey = 'sakhi_irregularity_dismissed';

Future<Set<IrregularityFlagKind>> loadDismissedFlagKinds() async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getStringList(_dismissedPrefsKey) ?? const <String>[];
  return {
    for (final name in raw) ...[
      for (final kind in IrregularityFlagKind.values)
        if (kind.name == name) kind,
    ],
  };
}

Future<void> dismissFlagKind(IrregularityFlagKind kind) async {
  final prefs = await SharedPreferences.getInstance();
  final current = await loadDismissedFlagKinds();
  await prefs.setStringList(_dismissedPrefsKey, [
    ...current.map((k) => k.name),
    kind.name,
  ]);
}

/// Wires [evaluateIrregularity] into the Insights screen.
///
/// Renders, in order of precedence:
/// 1. a quiet "keep logging" hint when fewer than 6 cycles are logged,
/// 2. a neutral adolescent note when the age guard applies,
/// 3. one dismissible, neutrally-styled card per active flag.
///
/// Flags appear ONLY here — never in notifications, on the lock screen,
/// in widgets, or in partner-mode auto-share.
class IrregularitySection extends ConsumerStatefulWidget {
  const IrregularitySection({required this.periodStartsAsc, super.key});

  /// Period starts ascending by date; intervals are derived inside.
  final List<DateTime> periodStartsAsc;

  @override
  ConsumerState<IrregularitySection> createState() =>
      _IrregularitySectionState();
}

class _IrregularitySectionState extends ConsumerState<IrregularitySection> {
  Set<IrregularityFlagKind> _dismissed = {};

  @override
  void initState() {
    super.initState();
    loadDismissedFlagKinds().then((dismissed) {
      if (mounted) setState(() => _dismissed = dismissed);
    });
  }

  void _dismiss(IrregularityFlagKind kind) {
    setState(() => _dismissed = {..._dismissed, kind});
    dismissFlagKind(kind);
  }

  @override
  Widget build(BuildContext context) {
    final ageAsync = ref.watch(ageRangeProvider);
    return ageAsync.when(
      data: (ageRange) {
        final evaluation = evaluateIrregularity(
          periodStartsAsc: widget.periodStartsAsc,
          ageRange: ageRange,
          now: ref.watch(nowProvider),
        );
        if (!evaluation.hasEnoughData) {
          return const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: _QuietHintCard(),
          );
        }
        if (evaluation.adolescentNote) {
          return const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: _AdolescentNoteCard(),
          );
        }
        final visible = evaluation.flags
            .where((f) => !_dismissed.contains(f.kind))
            .toList();
        if (visible.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Column(
            children: [
              for (final flag in visible) ...[
                IrregularityFlagCard(
                  flag: flag,
                  onDismiss: () => _dismiss(flag.kind),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}

/// Presentational flag cards for an already-computed [evaluation].
/// Used by the golden screenshot test; the live screen uses
/// [IrregularitySection] instead.
class IrregularityCards extends StatelessWidget {
  const IrregularityCards({
    required this.evaluation,
    required this.onDismiss,
    super.key,
  });

  final IrregularityEvaluation evaluation;
  final ValueChanged<IrregularityFlagKind> onDismiss;

  @override
  Widget build(BuildContext context) {
    if (!evaluation.hasEnoughData) return const _QuietHintCard();
    if (evaluation.adolescentNote) return const _AdolescentNoteCard();
    if (evaluation.flags.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        for (final flag in evaluation.flags) ...[
          IrregularityFlagCard(
            flag: flag,
            onDismiss: () => onDismiss(flag.kind),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

/// One dismissible flag card. Deliberately neutral: soft card chrome,
/// muted body text, no red, no badges, no counts, no "act now" language.
class IrregularityFlagCard extends StatelessWidget {
  const IrregularityFlagCard({
    required this.flag,
    required this.onDismiss,
    super.key,
  });

  final IrregularityFlag flag;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: sakhiCardDecoration(),
      padding: const EdgeInsets.fromLTRB(20, 16, 8, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: SakhiColors.primaryTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.insights_outlined,
                  size: 20,
                  color: SakhiColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(flag.title, style: sakhiSerif(size: 17)),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 20),
                color: SakhiColors.muted,
                tooltip: 'Dismiss',
                onPressed: onDismiss,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Text(
              flag.body,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SakhiColors.muted,
                height: 1.55,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuietHintCard extends StatelessWidget {
  const _QuietHintCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: sakhiCardDecoration(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          const Icon(Icons.spa_outlined, size: 20, color: SakhiColors.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              keepLoggingHint,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SakhiColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdolescentNoteCard extends StatelessWidget {
  const _AdolescentNoteCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: sakhiCardDecoration(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          const Icon(Icons.spa_outlined, size: 20, color: SakhiColors.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              adolescentIrregularityNote,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SakhiColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
