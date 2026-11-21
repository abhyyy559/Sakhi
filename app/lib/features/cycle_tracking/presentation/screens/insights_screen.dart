import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/database/database_provider.dart';
import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_math.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_stats.dart';
import 'package:sakhi/features/cycle_tracking/domain/doctor_report.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/sakhi_nav_bar.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/irregularity_cards.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/supplies_section.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/symptom_chip.dart';

/// Aggregated symptom counts across all daily logs.
///
/// Manual [FutureProvider] (not `@riverpod`) — build_runner is not being
/// re-run for this change; see the manual-provider note in
/// cycle_repository.dart for why drift-type codegen is avoided.
final symptomCountsProvider = FutureProvider<Map<String, int>>((ref) async {
  final dao = ref.watch(appDatabaseProvider).dailyLogDao;
  final symptoms = await dao.getAllSymptoms();
  final counts = <String, int>{};
  for (final s in symptoms) {
    counts[s.symptomType] = (counts[s.symptomType] ?? 0) + 1;
  }
  return counts;
});

/// Insights: cycle stats, cycle history, and symptom patterns.
///
/// Everything is derived live from [cyclesStreamProvider] and
/// [symptomCountsProvider] — no extra writes, no network.
class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cyclesAsync = ref.watch(cyclesStreamProvider);

    return Scaffold(
      backgroundColor: SakhiColors.background,
      appBar: AppBar(
        title: Text('Insights', style: sakhiSerif(size: 24)),
        backgroundColor: SakhiColors.background,
      ),
      body: cyclesAsync.when(
        data: (cycles) => _InsightsBody(cycles: cycles),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Could not load data: $e')),
      ),
      bottomNavigationBar: const SakhiNavBar(currentIndex: 3),
    );
  }
}

class _InsightsBody extends ConsumerWidget {
  const _InsightsBody({required this.cycles});

  final List<Cycle> cycles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (cycles.isEmpty) {
      return _EmptyInsights();
    }

    final sortedAsc = List<Cycle>.from(cycles)
      ..sort((a, b) => a.startDate.compareTo(b.startDate));
    final stats = CycleStats.from(sortedAsc);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Text(
          'Your patterns, at a glance',
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: SakhiColors.muted),
        ),
        const SizedBox(height: 16),
        // Irregular-cycle flags (or the keep-logging / adolescent note).
        // This is the ONLY surface flags appear on — never notifications,
        // the lock screen, widgets, or partner-mode auto-share.
        // (Spacing below the cards lives inside the section so an empty
        // section adds no gap.)
        IrregularitySection(
          periodStartsAsc: sortedAsc.map((c) => c.startDate).toList(),
        ),
        _StatsGrid(stats: stats),
        const SizedBox(height: 16),
        _HormoneStrip(cycles: sortedAsc),
        const SizedBox(height: 16),
        // Commerce deep-links: small, non-pushy, external-only.
        const SuppliesSection(),
        const SizedBox(height: 16),
        _CycleHistoryCard(cycles: sortedAsc),
        const SizedBox(height: 16),
        _SymptomPatternsCard(),
        const SizedBox(height: 16),
        _DoctorExportCard(cycles: sortedAsc),
      ],
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats});

  final CycleStats stats;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.35,
      children: [
        _StatCard(
          icon: Icons.refresh_rounded,
          label: 'Avg cycle',
          value: stats.avgCycle == null ? '—' : '${stats.avgCycle} days',
          detail: stats.cycleCount > 1 ? 'last 3 cycles' : 'log more periods',
        ),
        _StatCard(
          icon: Icons.water_drop_outlined,
          label: 'Avg period',
          value: stats.avgPeriod == null
              ? '—'
              : '${stats.avgPeriod!.toStringAsFixed(1)} days',
          detail: 'bleeding length',
        ),
        _StatCard(
          icon: Icons.unfold_more_rounded,
          label: 'Range',
          value: (stats.shortest == null || stats.longest == null)
              ? '—'
              : '${stats.shortest}–${stats.longest} days',
          detail: 'shortest · longest',
        ),
        _StatCard(
          icon: Icons.show_chart_rounded,
          label: 'Regularity',
          value: stats.regularityLabel,
          detail: stats.regularityDetail,
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
  });

  final IconData icon;
  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: sakhiCardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: SakhiColors.primaryTint,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 20, color: SakhiColors.primary),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: sakhiSerif(size: 19),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                '$label · $detail',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: SakhiColors.muted,
                  fontSize: 11,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Compact entry point to the phase hormone education views.
///
/// Static bundled content — tapping opens the full phase card for the
/// user's current phase. Free, on-device, no personal data involved.
class _HormoneStrip extends StatelessWidget {
  const _HormoneStrip({required this.cycles});

  /// Ascending by start date; non-empty (only rendered with data).
  final List<Cycle> cycles;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final phase = phaseForDay(
      cycleStart: dateOnly(cycles.last.startDate),
      date: today,
    );

    return GestureDetector(
      onTap: () => context.push('/hormones?phase=${phase.name}'),
      child: Semantics(
        button: true,
        label: 'Hormones across a typical cycle. Learn how hormones typically shift.',
        child: Container(
          decoration: sakhiCardDecoration(),
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: phase.tint,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.show_chart_rounded,
                  size: 22,
                  color: phase.color,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hormones across a typical cycle',
                      style: sakhiSerif(size: 18),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'How estrogen, progesterone, LH, FSH and testosterone '
                      'typically shift — and what that can feel like.',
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
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: phase.color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  phase.displayName,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: SakhiColors.text,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right_rounded, color: SakhiColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Last 6 cycles: start date, cycle length, period length.
class _CycleHistoryCard extends StatelessWidget {
  const _CycleHistoryCard({required this.cycles});

  /// Ascending by start date.
  final List<Cycle> cycles;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final recent = cycles.reversed.take(6).toList();

    return Container(
      decoration: sakhiCardDecoration(),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Cycle history', style: sakhiSerif(size: 19)),
              Text(
                '${cycles.length} logged',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: SakhiColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < recent.length; i++) ...[
            _CycleRow(
              cycle: recent[i],
              // Cycle length = days from this start to the next (newer) start.
              nextStart: i == 0 ? null : dateOnly(recent[i - 1].startDate),
              isLatest: i == 0,
            ),
            if (i < recent.length - 1)
              const Divider(height: 1, color: SakhiColors.border, indent: 52),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _CycleRow extends StatelessWidget {
  const _CycleRow({
    required this.cycle,
    required this.nextStart,
    required this.isLatest,
  });

  final Cycle cycle;
  final DateTime? nextStart;
  final bool isLatest;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final start = dateOnly(cycle.startDate);
    final next = nextStart;
    // Use the same sane-value filters as the doctor PDF and CycleStats so
    // Insights can't show "200-day period" / "0-day cycle" where those show —.
    final gap = next == null ? null : daysBetween(start, next);
    final cycleLength = (gap != null && gap > 0) ? gap : null;
    final periodDays = sanePeriodLengths([
      PeriodSpan(start: start, end: cycle.endDate),
    ]).firstOrNull;

    final detail = [
      if (cycleLength != null) '$cycleLength-day cycle',
      if (periodDays != null)
        '$periodDays-day period'
      else if (isLatest)
        'ongoing'
      else
        'period length unknown',
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: CyclePhase.menstrual.color.withValues(
                alpha: isLatest ? 0.22 : 0.12,
              ),
              border: isLatest
                  ? Border.all(color: CyclePhase.menstrual.color, width: 1.5)
                  : null,
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.water_drop_rounded,
              size: 18,
              color: CyclePhase.menstrual.color,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      formatDay(start),
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (isLatest) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: SakhiColors.primaryTint,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'latest',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: SakhiColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: SakhiColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Most-logged symptoms with counts and relative bars.
class _SymptomPatternsCard extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final countsAsync = ref.watch(symptomCountsProvider);

    return Container(
      decoration: sakhiCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Symptom patterns', style: sakhiSerif(size: 19)),
          const SizedBox(height: 4),
          Text(
            'What you log most often',
            style: theme.textTheme.bodySmall?.copyWith(
              color: SakhiColors.muted,
            ),
          ),
          const SizedBox(height: 16),
          countsAsync.when(
            data: (counts) {
              if (counts.isEmpty) {
                return Text(
                  'No symptoms logged yet — they will show up here as patterns emerge.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: SakhiColors.muted,
                  ),
                );
              }
              final sorted = counts.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value));
              final top = sorted.take(6).toList();
              final max = top.first.value;
              return Column(
                children: [
                  for (final entry in top)
                    _SymptomBar(
                      label: canonicalSymptoms[entry.key] ?? entry.key,
                      count: entry.value,
                      fraction: max == 0 ? 0 : entry.value / max,
                    ),
                ],
              );
            },
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (e, _) => Text('Could not load symptoms: $e'),
          ),
        ],
      ),
    );
  }
}

class _SymptomBar extends StatelessWidget {
  const _SymptomBar({
    required this.label,
    required this.count,
    required this.fraction,
  });

  final String label;
  final int count;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: SakhiColors.primaryTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '×$count',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: SakhiColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: fraction.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: SakhiColors.border,
              valueColor: const AlwaysStoppedAnimation<Color>(
                SakhiColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyInsights extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: SakhiColors.primaryTint,
              ),
              child: const Icon(
                Icons.bar_chart_rounded,
                size: 44,
                color: SakhiColors.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Insights unlock as you log',
              style: sakhiSerif(size: 24),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Log a couple of periods and daily check-ins, and Sakhi will start surfacing your cycle stats and symptom patterns here.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: SakhiColors.muted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => context.go('/log'),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Log today'),
            ),
          ],
        ),
      ),
    );
  }
}

/// One-tap doctor-visit summary: builds the PDF on-device and opens the
/// system share sheet. Free forever — competitors paywall this.
class _DoctorExportCard extends ConsumerStatefulWidget {
  const _DoctorExportCard({required this.cycles});

  /// Ascending by start date.
  final List<Cycle> cycles;

  @override
  ConsumerState<_DoctorExportCard> createState() => _DoctorExportCardState();
}

class _DoctorExportCardState extends ConsumerState<_DoctorExportCard> {
  bool _busy = false;

  Future<void> _export() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final counts = await ref.read(symptomCountsProvider.future);
      final sortedCounts = Map.fromEntries(
        (counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
            .map((e) => MapEntry(canonicalSymptoms[e.key] ?? e.key, e.value)),
      );
      final sortedAsc = widget.cycles;
      final data = DoctorReportData(
        generatedAt: DateTime.now(),
        stats: CycleStats.from(sortedAsc),
        history: cycleHistoryRows(sortedAsc),
        symptomCounts: sortedCounts,
      );
      final bytes = await buildDoctorReportPdf(data);

      final dir = await getTemporaryDirectory();
      final name =
          'sakhi-cycle-summary-${DateFormat('yyyyMMdd').format(DateTime.now())}.pdf';
      final file = File('${dir.path}/$name');
      await file.writeAsBytes(bytes, flush: true);

      // NOTE: the PDF is intentionally NOT deleted here. `share()` resolves
      // when the chooser is launched, not when the receiving app finishes
      // reading the FileProvider URI — deleting now would race the receiver
      // and could deliver a missing/corrupt attachment. Stale reports are
      // swept at the next app launch instead (see sweepStaleDoctorReportPdfs).
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], subject: 'Sakhi cycle summary'),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Couldn't generate the PDF — please try again."),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: sakhiCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: SakhiColors.primaryTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.picture_as_pdf_outlined,
                  color: SakhiColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Doctor visit summary', style: sakhiSerif(size: 19)),
                    const SizedBox(height: 2),
                    Text(
                      'A one-page PDF of your cycle history — generated '
                      'on your phone, ready to share with your doctor.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: SakhiColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _busy ? null : _export,
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.share_outlined),
              label: Text(_busy ? 'Generating…' : 'Generate PDF'),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Free forever. Nothing is uploaded — the PDF never leaves '
            'your phone except through the share you choose.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: SakhiColors.muted,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
