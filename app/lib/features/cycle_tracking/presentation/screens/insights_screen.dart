import 'dart:io';

import '../providers/home_providers.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/database/database_provider.dart';
import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_math.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_stats.dart';
import 'package:sakhi/features/cycle_tracking/domain/doctor_report.dart';
import 'package:sakhi/features/cycle_tracking/domain/imported_health.dart';
import 'package:sakhi/features/cycle_tracking/domain/insight_engine.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/age_range_provider.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/sakhi_nav_bar.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/irregularity_cards.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/supplies_section.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/custom_symptoms.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/symptom_chip.dart';
import 'package:sakhi/features/health_connect/presentation/providers/health_connect_providers.dart';
import 'package:sakhi/features/insights/presentation/daily_plan_section.dart';
import 'package:sakhi/features/settings/health_context.dart';
import 'package:sakhi/motion/motion.dart';

/// Redesign foreground helpers (the artboards are light; keep dark legible).
bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color _ink(BuildContext context) =>
    _isDark(context) ? Colors.white : Redesign.ink;

Color _muted(BuildContext context) =>
    _isDark(context) ? const Color(0xFFB0B0B0) : Redesign.muted;

Color _paper(BuildContext context) => Redesign.paper;

BoxDecoration _card(BuildContext context) =>
    _isDark(context) ? Redesign.darkCard : Redesign.card;

/// Live historical counts, excluding planned check-ins after today.
final symptomCountsProvider = StreamProvider<Map<String, int>>((ref) {
  return ref
      .watch(appDatabaseProvider)
      .dailyLogDao
      .watchSymptomCountsThrough(ref.watch(nowProvider));
});

/// Every daily check-in, used only to find the most recent one (for the
/// gentle "your log is waiting" card). Stays on-device.
final allDailyLogsProvider = StreamProvider<List<DailyLog>>((ref) {
  return ref.watch(appDatabaseProvider).dailyLogDao.watchAll();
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
          error: (_, _) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(cyclesStreamProvider),
              child: const Text('Could not load insights. Try again'),
            ),
          ),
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

    final sortedAsc = collapseCycleEpisodes(cycles, (c) => c.startDate);
    final now = ref.watch(nowProvider);
    final stats = CycleStats.from(sortedAsc);
    final counts =
        ref.watch(symptomCountsProvider).value ?? const <String, int>{};
    final logs = ref.watch(allDailyLogsProvider).value ?? const <DailyLog>[];
    DateTime? lastLog;
    for (final log in logs) {
      if (daysBetween(now, log.date) > 0) continue;
      if (lastLog == null || log.date.isAfter(lastLog)) lastLog = log.date;
    }
    final feed = buildInsightFeed(
      cycles: sortedAsc
          .map((c) => InsightCycle(start: c.startDate, end: c.endDate))
          .toList(),
      symptomCounts: counts,
      now: now,
      ageRange: ref.watch(ageRangeProvider).value,
      health: ref.watch(healthContextProvider),
      lastLogDate: lastLog,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
      children: [
        SakhiDisplay('Insights', size: 44, color: _ink(context)),
        const SizedBox(height: 18),

        if (feed.top != null) _InsightHero(insight: feed.top!),
        const SizedBox(height: 12),
        if (feed.insights.length > 1)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            key: const PageStorageKey('insights-more'),
            title: Text('More patterns (${feed.insights.length - 1})'),
            children: [
              for (final insight in feed.insights.skip(1))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _InsightCard(insight: insight),
                ),
            ],
          ),

        const SizedBox(height: 6),
        _StatsGrid(stats: stats),
        const SizedBox(height: 18),
        // Irregular-cycle flags (or the keep-logging / adolescent note).
        // This is the ONLY surface flags appear on — never notifications,
        // the lock screen, widgets, or partner-mode auto-share.
        // (Spacing below the cards lives inside the section so an empty
        // section adds no gap.)
        IrregularitySection(
          periodStartsAsc: sortedAsc.map((c) => c.startDate).toList(),
        ),
        _InsightGroup(
          icon: Icons.insert_chart_outlined,
          title: 'History and symptoms',
          children: [
            _CycleHistoryCard(cycles: sortedAsc),
            _SymptomPatternsCard(),
            const _EchoTeaser(),
          ],
        ),
        const _InsightGroup(
          icon: Icons.spa_outlined,
          title: 'Wellness and hormones',
          children: [
            DailyPlanSection(),
            _WellnessTeaser(),
            _ImportedHealthCard(),
            _HormoneStrip(),
          ],
        ),
        const _InsightGroup(
          icon: Icons.shopping_bag_outlined,
          title: 'Period essentials',
          children: [SuppliesSection()],
        ),
        const SizedBox(height: 20),
        _DoctorExportCard(cycles: sortedAsc),
        const SizedBox(height: 20),
        const _NotMedicalFooter(),
      ],
    );
  }
}

class _InsightGroup extends StatelessWidget {
  const _InsightGroup({
    required this.icon,
    required this.title,
    required this.children,
  });
  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    key: PageStorageKey('insights-$title'),
    tilePadding: EdgeInsets.zero,
    leading: Icon(icon),
    title: Text(title),
    children: [
      for (final child in children)
        Padding(padding: const EdgeInsets.only(bottom: 14), child: child),
    ],
  );
}

/// The top-ranked card, given more room and an explicit evidence line.
class _InsightHero extends StatelessWidget {
  const _InsightHero({required this.insight});

  final Insight insight;

  @override
  Widget build(BuildContext context) {
    final route = insight.actionRoute;
    final card = Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _isDark(context)
              ? [const Color(0xFF241417), const Color(0xFF160D0F)]
              : [const Color(0xFFF8E7E4), const Color(0xFFFDF4F1)],
        ),
        border: Border.all(color: Redesign.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _categoryIcon(insight.category),
                size: 16,
                color: Redesign.rose,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _categoryLabel(insight.category).toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w800,
                    color: _muted(context),
                  ),
                ),
              ),
              _ConfidenceChip(confidence: insight.confidence),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            insight.title,
            style: serifDisplay(
              27,
              color: _ink(context),
            ).copyWith(height: 1.12),
          ),
          const SizedBox(height: 10),
          Text(
            insight.body,
            style: TextStyle(
              fontSize: 14,
              height: 1.55,
              color: _muted(context),
            ),
          ),
          const SizedBox(height: 14),
          _EvidenceLine(text: insight.evidence),
          if (route != null && insight.actionLabel != null) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  insight.actionLabel!,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Redesign.rose,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: Redesign.rose,
                ),
              ],
            ),
          ],
        ],
      ),
    );
    if (route == null) return card;
    return PopOnTap(onTap: () => context.push(route), child: card);
  }
}

/// A compact ranked card for insights 2..6.
class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.insight});

  final Insight insight;

  @override
  Widget build(BuildContext context) {
    final route = insight.actionRoute;
    final card = Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(context),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Redesign.rose.withValues(alpha: 0.10),
            ),
            alignment: Alignment.center,
            child: Icon(
              _categoryIcon(insight.category),
              size: 18,
              color: Redesign.rose,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        insight.title,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.3,
                          fontWeight: FontWeight.w700,
                          color: _ink(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _ConfidenceChip(confidence: insight.confidence),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  insight.body,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: _muted(context),
                  ),
                ),
                const SizedBox(height: 8),
                _EvidenceLine(text: insight.evidence),
              ],
            ),
          ),
        ],
      ),
    );
    if (route == null) return card;
    return PopOnTap(onTap: () => context.push(route), child: card);
  }
}

class _EvidenceLine extends StatelessWidget {
  const _EvidenceLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.verified_outlined,
          size: 13,
          color: Redesign.rose.withValues(alpha: 0.8),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 11, height: 1.4, color: _muted(context)),
          ),
        ),
      ],
    );
  }
}

class _ConfidenceChip extends StatelessWidget {
  const _ConfidenceChip({required this.confidence});

  final InsightConfidence confidence;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Redesign.rose.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        confidence.label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: Redesign.rose,
        ),
      ),
    );
  }
}

IconData _categoryIcon(InsightCategory category) => switch (category) {
  InsightCategory.safety => Icons.shield_outlined,
  InsightCategory.context => Icons.info_outline_rounded,
  InsightCategory.cycle => Icons.autorenew_rounded,
  InsightCategory.symptom => Icons.spa_outlined,
  InsightCategory.phase => Icons.brightness_2_outlined,
  InsightCategory.logging => Icons.edit_note_rounded,
};

String _categoryLabel(InsightCategory category) => switch (category) {
  InsightCategory.safety => 'Worth a look',
  InsightCategory.context => 'Your context',
  InsightCategory.cycle => 'Cycle pattern',
  InsightCategory.symptom => 'Symptom pattern',
  InsightCategory.phase => 'Today',
  InsightCategory.logging => 'Check-in',
};

/// Read-only summary of externally imported health context (Android Health
/// Connect today): ONLY steps, sleep, hydration, exercise. Nothing invented;
/// not medical; not used to alter predictions. Hidden when nothing is
/// imported. iOS HealthKit is not implemented.
class _ImportedHealthCard extends ConsumerWidget {
  const _ImportedHealthCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    final today = DateTime(now.year, now.month, now.day);
    final async = ref.watch(healthConnectDayContextProvider(today));
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (ctx) {
        final s = ImportedHealthSummary(
          steps: ctx.steps?.total.round(),
          sleepHours: ctx.sleep?.total,
          hydrationLiters: ctx.hydration?.total,
          exerciseMinutes: ctx.exercise.isEmpty
              ? null
              : ctx.exercise.fold<double>(0, (a, e) => a + e.minutes),
        );
        if (s.isEmpty) return const SizedBox.shrink();
        final lines = importedHealthLines(s);
        String source(String label, bool fresh) =>
            fresh ? label : '$label (cached)';
        final sources = [
          if (ctx.steps case final value?)
            'Steps: ${source(value.sourceLabel, value.isFresh)}',
          if (ctx.sleep case final value?)
            'Sleep: ${source(value.sourceLabel, value.isFresh)}',
          if (ctx.hydration case final value?)
            'Water: ${source(value.sourceLabel, value.isFresh)}',
          if (ctx.exercise.isNotEmpty)
            'Exercise: ${ctx.exercise.map((e) => source(e.sourceLabel, e.isFresh)).toSet().join(', ')}',
        ];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: _card(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.sync_alt_rounded,
                    size: 18,
                    color: Redesign.rose,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Imported (read-only)',
                    style: serifDisplay(18, color: _ink(context)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final l in lines)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Redesign.rose.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        l,
                        style: TextStyle(fontSize: 12, color: _ink(context)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${ImportedHealthSummary.notMedical}\n${sources.join(' · ')}',
                style: TextStyle(
                  fontSize: 11,
                  height: 1.4,
                  color: _muted(context),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'How Sakhi uses this: activity context only, shown next to '
                'your log. It never changes your cycle day, phase, fertile '
                'window, next-period date or any insight score — those use '
                'only the periods and symptoms you log. Nothing is written '
                'back to Health Connect or uploaded.',
                style: TextStyle(
                  fontSize: 11,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                  color: _ink(context),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Entry point to the pregnancy-aware movement library.
class _WellnessTeaser extends StatelessWidget {
  const _WellnessTeaser();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label:
          'Move with your cycle. General movement ideas, not medical advice.',
      child: PopOnTap(
        onTap: () => context.push('/wellness'),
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
                  color: Redesign.mintSurface,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.directions_walk_rounded,
                  size: 22,
                  color: Redesign.rose,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Move with your cycle',
                      style: serifDisplay(19, color: _ink(context)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Gentle movement ideas ordered for your phase, with a '
                      'pregnancy-aware filter. General information — never a '
                      'prescription.',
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

class _NotMedicalFooter extends StatelessWidget {
  const _NotMedicalFooter();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isDark(context)
            ? Colors.white.withValues(alpha: 0.04)
            : Colors.white.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Redesign.hairline),
      ),
      child: Text(
        'Sakhi shows patterns in your logs. It is not a medical device and '
        'does not diagnose, treat, or guarantee anything. Hormones are shown '
        'as typical patterns, never as measurements. If something worries '
        'you, talk to a clinician.',
        style: TextStyle(fontSize: 11, height: 1.5, color: _muted(context)),
      ),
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
class _HormoneStrip extends ConsumerWidget {
  const _HormoneStrip();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phase = ref.watch(currentPhaseProvider) ?? CyclePhase.menstrual;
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
              Divider(height: 1, color: Redesign.hairline, indent: 0),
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
                      label: displaySymptomLabel(
                        entry.key,
                        customLabel: CustomSymptoms.labelFor(entry.key),
                      ),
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
            error: (_, _) => Center(
              child: TextButton(
                onPressed: () => ref.invalidate(symptomCountsProvider),
                child: const Text('Could not load symptoms. Try again'),
              ),
            ),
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
            .map(
              (e) => MapEntry(
                displaySymptomLabel(
                  e.key,
                  customLabel: CustomSymptoms.labelFor(e.key),
                ),
                e.value,
              ),
            ),
      );
      final sortedAsc = widget.cycles;
      final data = DoctorReportData(
        generatedAt: DateTime.now(),
        stats: CycleStats.from(sortedAsc),
        history: cycleHistoryRows(sortedAsc),
        symptomCounts: sortedCounts,
      );
      final bytes = await buildDoctorReportPdf(data);
      if (!mounted) return;

      final dir = await getTemporaryDirectory();
      final name =
          'sakhi-cycle-summary-${data.generatedAt.microsecondsSinceEpoch}.pdf';
      final file = File('${dir.path}/$name');
      await file.writeAsBytes(bytes, flush: true);

      // NOTE: the PDF is intentionally NOT deleted here. `share()` resolves
      // when the chooser is launched, not when the receiving app finishes
      // reading the FileProvider URI — deleting now would race the receiver
      // and could deliver a missing/corrupt attachment. Stale reports are
      // swept at the next app launch instead (see sweepStaleDoctorReportPdfs).
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'Sakhi cycle summary',
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
        ),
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
                      'A PDF of your logged cycle history — generated '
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
                  fontFamily: 'Inter',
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
                        fontFamily: 'Fraunces',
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
