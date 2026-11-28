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
import 'package:sakhi/core/theme/sakhi_redesign.dart';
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
import 'package:sakhi/motion/motion.dart';

/// Redesign foreground helpers (the artboards are light; keep dark legible).
bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color _ink(BuildContext context) =>
    _isDark(context) ? Colors.white : Redesign.ink;

Color _muted(BuildContext context) =>
    _isDark(context) ? const Color(0xFFB0B0B0) : Redesign.muted;

Color _paper(BuildContext context) =>
    _isDark(context) ? Colors.black : Redesign.paper;

BoxDecoration _card(BuildContext context) =>
    _isDark(context) ? Redesign.darkCard : Redesign.card;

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
      backgroundColor: _paper(context),
      body: SafeArea(
        child: cyclesAsync.when(
          data: (cycles) => _InsightsBody(cycles: cycles),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Could not load data: $e')),
        ),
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
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
      children: [
        SakhiDisplay('Insights', size: 44, color: _ink(context)),
        const SizedBox(height: 18),
        _AverageHero(stats: stats),
        const SizedBox(height: 20),
        const _EchoTeaser(),
        const SizedBox(height: 20),
        // Irregular-cycle flags (or the keep-logging / adolescent note).
        // This is the ONLY surface flags appear on — never notifications,
        // the lock screen, widgets, or partner-mode auto-share.
        // (Spacing below the cards lives inside the section so an empty
        // section adds no gap.)
        IrregularitySection(
          periodStartsAsc: sortedAsc.map((c) => c.startDate).toList(),
        ),
        _StatsGrid(stats: stats),
        const SizedBox(height: 20),
        _HormoneStrip(cycles: sortedAsc),
        const SizedBox(height: 20),
        // Commerce deep-links: small, non-pushy, external-only.
        const SuppliesSection(),
        const SizedBox(height: 20),
        _CycleHistoryCard(cycles: sortedAsc),
        const SizedBox(height: 20),
        _SymptomPatternsCard(),
        const SizedBox(height: 20),
        _DoctorExportCard(cycles: sortedAsc),
      ],
    );
  }
}

/// Oversized average-cycle number with the period/cycle/regularity summary.
class _AverageHero extends StatelessWidget {
  const _AverageHero({required this.stats});

  final CycleStats stats;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (stats.avgCycle == null)
          SakhiDisplay('Log 2+ periods', size: 34, color: _ink(context))
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              SakhiDisplay('${stats.avgCycle}', size: 96, color: _ink(context)),
              const SizedBox(width: 10),
              Text('days', style: serifDisplay(30, color: _ink(context))),
            ],
          ),
        const SizedBox(height: 2),
        Text(
          'Your average cycle',
          style: TextStyle(fontSize: 16, color: _muted(context)),
        ),
      ],
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats});

  final CycleStats stats;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Redesign.hairline),
          bottom: BorderSide(color: Redesign.hairline),
        ),
      ),
      // Two columns stay readable on a phone: four squeezed cards truncated
      // "Not enough data" into "Not en..." on a real device.
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 12,
        childAspectRatio: 1.9,
        children: [
          _StatCard(
            icon: Icons.refresh_rounded,
            label: 'Avg cycle',
            value: stats.avgCycle == null
                ? 'not enough data'
                : '${stats.avgCycle} days',
            detail: stats.cycleCount > 1 ? 'last 3 cycles' : 'log more periods',
          ),
          _StatCard(
            icon: Icons.water_drop_outlined,
            label: 'Avg period',
            value: stats.avgPeriod == null
                ? 'not enough data'
                : '${stats.avgPeriod!.toStringAsFixed(1)} days',
            detail: 'bleeding length',
          ),
          _StatCard(
            icon: Icons.unfold_more_rounded,
            label: 'Range',
            value: (stats.shortest == null || stats.longest == null)
                ? 'not enough data'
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
      ),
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Redesign.rose),
          const SizedBox(height: 6),
          Text(
            value,
            style: serifDisplay(18, color: _ink(context)),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: _muted(context)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            detail,
            style: TextStyle(fontSize: 11, color: _muted(context)),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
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
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final phase = phaseForDay(
      // Collapse duplicate starts so this card cannot name a phase that
      // contradicts Home and Calendar.
      cycleStart: dateOnly(
        collapsePeriodStarts(cycles.map((c) => c.startDate)).last,
      ),
      date: today,
    );

    return Semantics(
      button: true,
      label: 'Hormones across a typical cycle. Learn how hormones typically shift.',
      child: PopOnTap(
        onTap: () => context.push('/hormones?phase=${phase.name}'),
        child: Container(
          decoration: _card(context),
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: phase.tint,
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
                      style: serifDisplay(19, color: _ink(context)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'How estrogen, progesterone, LH, FSH and testosterone '
                      'typically shift — and what that can feel like.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: _muted(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded, color: Redesign.rose),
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
    final recent = cycles.reversed.take(6).toList();

    return Container(
      decoration: _card(context),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Cycle history',
                style: serifDisplay(21, color: _ink(context)),
              ),
              Text(
                '${cycles.length} logged',
                style: TextStyle(fontSize: 12, color: _muted(context)),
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
              const Divider(height: 1, color: Redesign.hairline, indent: 0),
          ],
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

    final fraction = cycleLength == null || cycleLength <= 0
        ? 0.0
        : (periodDays ?? 0) / cycleLength;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: CyclePhase.menstrual.color,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  formatDay(start),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: _ink(context),
                  ),
                ),
              ),
              Text(
                cycleLength == null ? '—' : '$cycleLength',
                style: serifDisplay(19, color: _ink(context)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Container(
              height: 8,
              color: Redesign.hairline.withValues(alpha: 0.6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: fraction.clamp(0.0, 1.0),
                  child: Container(color: CyclePhase.menstrual.color),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(detail, style: TextStyle(fontSize: 11, color: _muted(context))),
        ],
      ),
    );
  }
}

/// Most-logged symptoms with counts and relative bars.
class _SymptomPatternsCard extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final countsAsync = ref.watch(symptomCountsProvider);

    return Container(
      decoration: _card(context),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Most logged symptoms',
            style: serifDisplay(21, color: _ink(context)),
          ),
          const SizedBox(height: 14),
          countsAsync.when(
            data: (counts) {
              if (counts.isEmpty) {
                return Text(
                  'No symptoms logged yet — they will show up here as patterns emerge.',
                  style: TextStyle(fontSize: 14, color: _muted(context)),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: TextStyle(fontSize: 14, color: _ink(context)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Container(
                height: 10,
                color: Redesign.hairline.withValues(alpha: 0.6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: fraction.clamp(0.0, 1.0),
                    child: Container(color: Redesign.lavender),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 40,
            child: Text(
              '×$count',
              textAlign: TextAlign.right,
              style: serifDisplay(16, color: _ink(context)),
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
    return SafeArea(
      child: Center(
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
                  color: Redesign.mintSurface,
                  border: Border.all(
                    color: CyclePhase.follicular.color.withValues(alpha: 0.35),
                  ),
                ),
                child: const Icon(
                  Icons.bar_chart_rounded,
                  size: 44,
                  color: Redesign.rose,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Insights unlock as you log',
                style: serifDisplay(26, color: _ink(context)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Log a couple of periods and daily check-ins, and Sakhi will start surfacing your cycle stats and symptom patterns here.',
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: _muted(context),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SakhiPrimaryButton(
                label: 'Log today',
                onPressed: () => context.go('/log'),
              ),
            ],
          ),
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
    return Container(
      decoration: _card(context),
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
                  shape: BoxShape.circle,
                  color: Redesign.rose.withValues(alpha: 0.10),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.picture_as_pdf_outlined,
                  color: Redesign.rose,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Doctor visit summary',
                      style: serifDisplay(20, color: _ink(context)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'A one-page PDF of your cycle history — generated '
                      'on your phone, ready to share with your doctor.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: _muted(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Redesign.rose,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: _busy ? null : _export,
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Generate PDF'),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Free forever. The PDF is made on your phone; once you share '
            'it, you control where it goes.',
            style: TextStyle(fontSize: 11, height: 1.4, color: _muted(context)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Entry point to Cycle Echo — the on-device explainable pattern engine.
class _EchoTeaser extends StatelessWidget {
  const _EchoTeaser();

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.go('/echo'),
        borderRadius: BorderRadius.circular(Redesign.radius),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF101010) : Colors.white,
            borderRadius: BorderRadius.circular(Redesign.radius),
            border: Border.all(
              color: dark ? const Color(0xFF2A2A2A) : Redesign.hairline,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cycle Echo',
                      style: TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: _ink(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Patterns from your own logged days — with the exact '
                      'entries behind every observation.',
                      style: TextStyle(fontSize: 13, color: _muted(context)),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
