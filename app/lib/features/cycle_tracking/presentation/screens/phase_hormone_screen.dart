import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_math.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/hormone_curves.dart';
import 'package:sakhi/features/cycle_tracking/domain/irregularity_flags.dart';
import 'package:sakhi/features/cycle_tracking/domain/phase_hormone_content.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/age_range_provider.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/hormone_cycle_chart.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/hormone_mini_curves.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/sakhi_nav_bar.dart';

/// Routed screen: phase hormone education.
///
/// Wires local cycle data only to (a) pick the current phase for the
/// selector default and (b) decide whether the irregularity banner shows.
/// The content itself is static and bundled — it reads zero personal data.
class PhaseHormoneScreen extends ConsumerStatefulWidget {
  const PhaseHormoneScreen({this.initialPhase, super.key});

  /// Phase to show first; defaults to the user's current phase (or
  /// menstrual when no cycles are logged).
  final CyclePhase? initialPhase;

  @override
  ConsumerState<PhaseHormoneScreen> createState() => _PhaseHormoneScreenState();
}

class _PhaseHormoneScreenState extends ConsumerState<PhaseHormoneScreen> {
  late CyclePhase _phase;

  /// Once true, the phase only changes via the user's own selector taps.
  /// Guards both the initial stream adoption and the deep-link default.
  bool _phaseLocked = false;

  @override
  void initState() {
    super.initState();
    _phase = widget.initialPhase ?? CyclePhase.menstrual;
    _phaseLocked = widget.initialPhase != null;
  }

  /// Adopts the user's actual current phase as soon as cycle data arrives.
  ///
  /// The stream may not have emitted on first build (cold navigation), so a
  /// one-shot read in initState would silently stick to the menstrual
  /// default. Listening keeps working until the phase is locked — either by
  /// this adoption or by an explicit user tap.
  ///
  /// Called from build() on purpose: this Riverpod version asserts
  /// `debugDoingBuild` inside `ref.listen`, and the element closes the
  /// previous subscription on every rebuild, so re-registering here never
  /// stacks duplicates.
  void _listenForCurrentPhase() {
    if (_phaseLocked) return;
    ref.listen(cyclesStreamProvider, (previous, next) {
      if (_phaseLocked) return;
      next.maybeWhen(
        data: (cycles) {
          if (cycles.isEmpty) return;
          final sorted = List.of(cycles)
            ..sort((a, b) => a.startDate.compareTo(b.startDate));
          final start = collapsePeriodStarts(sorted.map((c) => c.startDate))
              .last;
          final latest = sorted.last;
          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);
          setState(() {
            _phase = phaseForDay(
              cycleStart: start,
              date: today,
              periodLengthDays: periodLengthForSpan(
                PeriodSpan(start: latest.startDate, end: latest.endDate),
              ),
            );
            _phaseLocked = true;
          });
        },
        orElse: () {},
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    // ref.listen must be called during build (Riverpod asserts
    // debugDoingBuild); the element closes the previous subscription on
    // every rebuild, so this never stacks duplicates.
    _listenForCurrentPhase();
    final cyclesAsync = ref.watch(cyclesStreamProvider);
    final ageAsync = ref.watch(ageRangeProvider);

    final today = dateOnly(ref.watch(nowProvider));
    int? todayCycleDay;
    final logged = cyclesAsync.value;
    if (logged != null && logged.isNotEmpty) {
      final starts = logged
          .map((c) => dateOnly(c.startDate))
          .where((d) => !d.isAfter(today))
          .toList()
        ..sort();
      if (starts.isNotEmpty) {
        todayCycleDay = daysBetween(starts.last, today) + 1;
      }
    }

    final hasActiveFlag = cyclesAsync.maybeWhen(
      data: (cycles) {
        final starts = List.of(cycles)
          ..sort((a, b) => a.startDate.compareTo(b.startDate));
        final evaluation = evaluateIrregularity(
          periodStartsAsc: starts.map((c) => c.startDate).toList(),
          ageRange: ageAsync.maybeWhen(data: (a) => a, orElse: () => null),
        );
        return evaluation.flags.isNotEmpty;
      },
      orElse: () => false,
    );

    return Scaffold(
      backgroundColor: SakhiColors.background,
      appBar: AppBar(
        title: Text('Hormones by phase', style: sakhiSerif(size: 24)),
        backgroundColor: SakhiColors.background,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          _PhaseSelector(
            selected: _phase,
            onSelect: (p) => setState(() {
              _phase = p;
              _phaseLocked = true;
            }),
          ),
          const SizedBox(height: 16),
          // No ValueKey here on purpose: the card's State (including the
          // per-session banner dismissal) must survive phase switches
          // within this visit. The caveat returns on the next visit, when
          // this State is disposed.
          PhaseHormoneCard(
            phase: _phase,
            hasActiveIrregularityFlag: hasActiveFlag,
            onSeeFlags: () => context.go('/insights'),
          ),
          const SizedBox(height: 22),
          HormoneCycleChart(day: todayCycleDay, phase: _phase),
        ],
      ),
      bottomNavigationBar: const SakhiNavBar(currentIndex: 3),
    );
  }
}

class _PhaseSelector extends StatelessWidget {
  const _PhaseSelector({required this.selected, required this.onSelect});

  final CyclePhase selected;
  final ValueChanged<CyclePhase> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final phase in CyclePhase.values)
          ChoiceChip(
            label: Text(phase.displayName),
            selected: selected == phase,
            onSelected: (_) => onSelect(phase),
            selectedColor: phase.color.withValues(alpha: 0.25),
            labelStyle: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: selected == phase ? SakhiColors.text : SakhiColors.muted,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: selected == phase ? phase.color : SakhiColors.border,
              ),
            ),
            showCheckmark: false,
          ),
      ],
    );
  }
}

/// The education card for one phase: header, mini-curves, what's happening,
/// graded "what you might notice", privacy + not-medical-advice footer.
///
/// Pure widget (no providers) so it can be golden-tested. [onSeeFlags] fires
/// when the irregularity banner's link is tapped.
class PhaseHormoneCard extends StatefulWidget {
  const PhaseHormoneCard({
    required this.phase,
    required this.hasActiveIrregularityFlag,
    required this.onSeeFlags,
    super.key,
  });

  final CyclePhase phase;
  final bool hasActiveIrregularityFlag;
  final VoidCallback onSeeFlags;

  @override
  State<PhaseHormoneCard> createState() => _PhaseHormoneCardState();
}

class _PhaseHormoneCardState extends State<PhaseHormoneCard> {
  /// Per-session dismissal only — never persisted. The caveat is
  /// load-bearing honesty, so it returns on the next visit.
  bool _bannerDismissed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = kPhaseHormoneContent[widget.phase]!;
    final showBanner = widget.hasActiveIrregularityFlag && !_bannerDismissed;

    return Container(
      decoration: sakhiCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: phase name + typical day range.
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.phase.color,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${widget.phase.displayName} phase',
                  style: sakhiSerif(size: 22),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Typically ${phaseDayRangeLabel(widget.phase).toLowerCase()} '
            'of a 28-day cycle',
            style: theme.textTheme.bodySmall?.copyWith(
              color: SakhiColors.muted,
            ),
          ),
          const SizedBox(height: 12),
          // Honesty header — on every hormone view.
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: widget.phase.tint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hormoneHonestyLine,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hormoneTemplateCaveat,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: SakhiColors.muted,
                  ),
                ),
              ],
            ),
          ),
          if (showBanner) ...[
            const SizedBox(height: 12),
            _IrregularityBanner(
              onDismiss: () => setState(() => _bannerDismissed = true),
              onSeeFlags: widget.onSeeFlags,
            ),
          ],
          const SizedBox(height: 20),
          Text('Typical hormone pattern', style: sakhiSerif(size: 18)),
          const SizedBox(height: 12),
          HormoneMiniCurves(highlightPhase: widget.phase),
          const SizedBox(height: 20),
          Text("What's happening", style: sakhiSerif(size: 18)),
          const SizedBox(height: 8),
          Text(content.whatsHappening, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 20),
          Text('What you might notice', style: sakhiSerif(size: 18)),
          const SizedBox(height: 4),
          Text(
            'Everyone is different — these are common patterns, not predictions.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: SakhiColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          for (final notice in content.notices) ...[
            _NoticeRow(notice: notice),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 8),
          Divider(color: SakhiColors.border),
          const SizedBox(height: 8),
          Text(
            hormonePrivacyLine,
            style: theme.textTheme.bodySmall?.copyWith(
              color: SakhiColors.muted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hormoneNotMedicalAdvice,
            style: theme.textTheme.bodySmall?.copyWith(
              color: SakhiColors.muted,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

class _IrregularityBanner extends StatelessWidget {
  const _IrregularityBanner({
    required this.onDismiss,
    required this.onSeeFlags,
  });

  final VoidCallback onDismiss;
  final VoidCallback onSeeFlags;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8C872)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 20,
            color: Color(0xFF8A6D1B),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(irregularHormoneBanner, style: theme.textTheme.bodySmall),
                const SizedBox(height: 6),
                Semantics(
                  button: true,
                  label: 'See your flags',
                  child: GestureDetector(
                    onTap: onSeeFlags,
                    child: Text(
                      'See your flags',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: SakhiColors.primary,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            tooltip: 'Dismiss',
            icon: const Icon(Icons.close_rounded, size: 18),
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({required this.notice});

  final HormoneNotice notice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 7),
          child: Icon(Icons.circle, size: 6, color: SakhiColors.muted),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(notice.text, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 4),
              _GradeChip(grade: notice.grade),
            ],
          ),
        ),
      ],
    );
  }
}

class _GradeChip extends StatelessWidget {
  const _GradeChip({required this.grade});

  final EvidenceGrade grade;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (bg, fg) = switch (grade) {
      EvidenceGrade.wellEstablished => (
        const Color(0xFFE3F3EA),
        const Color(0xFF1F7A4D),
      ),
      EvidenceGrade.commonlyReported => (
        const Color(0xFFEEF2F6),
        const Color(0xFF475569),
      ),
      EvidenceGrade.stillBeingStudied => (
        const Color(0xFFFFF3E0),
        const Color(0xFF9A6B1A),
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        grade.label,
        style: theme.textTheme.bodySmall?.copyWith(
          color: fg,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
