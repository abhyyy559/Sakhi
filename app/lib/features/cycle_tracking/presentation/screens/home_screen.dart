import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/theme/app_theme.dart';
import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_math.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/reminder_schedule.dart';
import 'package:sakhi/features/cycle_tracking/domain/user_role.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/user_role_provider.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/home_providers.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/cycle_ring.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/sakhi_nav_bar.dart';

/// Home dashboard: greeting, cycle-day hero ring, prediction pills,
/// quick-log card, and cycle stats. Empty state when nothing logged yet.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latestAsync = ref.watch(latestCycleStreamProvider);

    return Scaffold(
      body: SafeArea(
        child: latestAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _HomeError(error: error),
          data: (cycle) =>
              cycle == null ? const _EmptyHome() : _CycleHome(cycle: cycle),
        ),
      ),
      bottomNavigationBar: const SakhiNavBar(currentIndex: 0),
    );
  }
}

class _HomeError extends StatelessWidget {
  const _HomeError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text('Something went wrong loading your cycles.\n$error'),
      ),
    );
  }
}

/// Shown when no period has been logged yet.
class _EmptyHome extends ConsumerWidget {
  const _EmptyHome();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      children: [
        Text(
          _greeting(now),
          style: serifHeadline(28, color: theme.colorScheme.onSurface),
        ),
        const SizedBox(height: 6),
        Text(
          DateFormat('EEEE, d MMMM').format(now),
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 48),
        Center(
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: sakhiBlushRose.withValues(alpha: 0.10),
              boxShadow: [
                BoxShadow(
                  color: sakhiBlushRose.withValues(alpha: 0.18),
                  blurRadius: 40,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: const Icon(
              Icons.water_drop_outlined,
              size: 52,
              color: sakhiBlushRose,
            ),
          ),
        ),
        const SizedBox(height: 36),
        Text(
          'Your rhythm starts here.',
          textAlign: TextAlign.center,
          style: serifDisplay(32, color: theme.colorScheme.onSurface),
        ),
        const SizedBox(height: 12),
        Text(
          'Log your first period and Sakhi will begin learning '
          'your unique cycle — predictions get sharper with every month.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 40),
        FilledButton.icon(
          onPressed: () => context.go('/log'),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Log your first period'),
        ),
      ],
    );
  }
}

class _CycleHome extends ConsumerWidget {
  const _CycleHome({required this.cycle});

  final Cycle cycle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(currentCycleDayProvider);
    final phase = ref.watch(currentPhaseProvider);
    final nextEta = ref.watch(nextPeriodEtaProvider);
    final avgLength = ref.watch(averageCycleLengthValueProvider);
    final cycles = ref.watch(cyclesStreamProvider).value ?? const <Cycle>[];

    if (day == null || phase == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final stats = _CycleStats.from(cycles);
    // Explorer role ("just looking around"): minimal home — the quick-log
    // nudge card is hidden. Supporters never reach this screen (router).
    final minimalHome =
        (ref.watch(userRoleStateProvider).value ?? UserRole.tracker) ==
        UserRole.explorer;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        _GreetingHeader(phase: phase),
        const SizedBox(height: 20),
        _HeroCard(day: day, avgLength: avgLength, phase: phase),
        const SizedBox(height: 16),
        _PredictionPills(
          eta: nextEta,
          cycleStart: cycle.startDate,
          cycleLength: avgLength,
        ),
        if (!minimalHome) ...[
          const SizedBox(height: 16),
          const _QuickLogCard(),
        ],
        const SizedBox(height: 16),
        _StatsStrip(stats: stats, avgLength: avgLength),
      ],
    );
  }
}

String _greeting(DateTime now) {
  final hour = now.hour;
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}

/// Greeting + date + current phase pill.
class _GreetingHeader extends ConsumerWidget {
  const _GreetingHeader({required this.phase});

  final CyclePhase phase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _greeting(now),
                  style: serifHeadline(28, color: theme.colorScheme.onSurface),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('EEEE, d MMMM').format(now),
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: phase.color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: phase.color.withValues(alpha: 0.35)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: phase.color,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  phase.displayName,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: phase.color,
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

/// Hero: gradient cycle ring + poetic phase insight.
class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.day,
    required this.avgLength,
    required this.phase,
  });

  final int day;
  final int avgLength;
  final CyclePhase phase;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
        child: Column(
          children: [
            CycleRing(
              day: day,
              cycleLength: avgLength,
              phase: phase,
              size: 248,
            ),
            const SizedBox(height: 24),
            Text(
              _phaseInsight(phase),
              textAlign: TextAlign.center,
              style: serifHeadline(19, color: theme.colorScheme.onSurface),
            ),
            const SizedBox(height: 8),
            Text(
              _phaseSubtext(phase, day, avgLength),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

String _phaseInsight(CyclePhase phase) {
  switch (phase) {
    case CyclePhase.menstrual:
      return 'Rest is productive — your body is renewing itself.';
    case CyclePhase.follicular:
      return 'Energy is rising — a good week for new beginnings.';
    case CyclePhase.ovulatory:
      return 'You\u2019re at your peak — confidence comes easy today.';
    case CyclePhase.luteal:
      return 'Slow down gently — your body is preparing to reset.';
  }
}

String _phaseSubtext(CyclePhase phase, int day, int avgLength) {
  switch (phase) {
    case CyclePhase.menstrual:
      return 'Day $day of bleeding · be kind to yourself';
    case CyclePhase.follicular:
    case CyclePhase.ovulatory:
    case CyclePhase.luteal:
      final remaining = avgLength - day;
      if (remaining > 0) {
        return 'Day $day of ~$avgLength · $remaining days to go';
      }
      return 'Day $day · your period may arrive any day now';
  }
}

/// Two tappable prediction pills: next period + fertile window.
class _PredictionPills extends ConsumerWidget {
  const _PredictionPills({
    required this.eta,
    required this.cycleStart,
    required this.cycleLength,
  });

  final DateTime? eta;
  final DateTime cycleStart;
  final int cycleLength;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    return Row(
      children: [
        Expanded(
          child: _PillCard(
            icon: Icons.water_drop_rounded,
            color: CyclePhase.menstrual.color,
            title: _periodTitle(eta, now),
            subtitle: _periodSubtitle(eta),
            onTap: () => context.go('/calendar'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _PillCard(
            icon: Icons.spa_outlined,
            color: CyclePhase.ovulatory.color,
            title: 'Fertile window',
            subtitle: _fertileSubtitle(cycleStart, cycleLength, now),
            onTap: () => context.go('/calendar'),
          ),
        ),
      ],
    );
  }
}

String _periodTitle(DateTime? eta, DateTime now) {
  if (eta == null) return 'Next period';
  final diff = daysBetween(dateOnly(now), eta);
  if (diff == 0) return 'Due today';
  if (diff > 0) return 'In $diff day${diff == 1 ? '' : 's'}';
  final late = -diff;
  return '$late day${late == 1 ? '' : 's'} late';
}

String _periodSubtitle(DateTime? eta) {
  if (eta == null) return 'Log more cycles';
  return DateFormat('EEE, MMM d').format(eta);
}

/// Fertile window from the same engine that drives reminders
/// ([predictedFertileWindow]) — the Home card and the reminder schedule can
/// never disagree again. (The phase model's fixed day-14–16 ovulatory band is
/// a separate documented simplification.)
String _fertileSubtitle(DateTime cycleStart, int cycleLength, DateTime now) {
  final window = predictedFertileWindow(
    periodStart: cycleStart,
    cycleLength: cycleLength,
  );
  final start = dateOnly(window.start);
  final end = dateOnly(window.end);
  final today = dateOnly(now);
  final range =
      '${DateFormat('MMM d').format(start)}–${DateFormat('MMM d').format(end)}';
  if (!today.isBefore(start) && !today.isAfter(end)) return '$range · now';
  if (today.isBefore(start)) {
    final d = daysBetween(today, start);
    return '$range · in $d day${d == 1 ? '' : 's'}';
  }
  return '$range · passed';
}

class _PillCard extends StatelessWidget {
  const _PillCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(sakhiCardRadius),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: serifHeadline(17, color: theme.colorScheme.onSurface),
              ),
              const SizedBox(height: 2),
              Text(subtitle, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// "How are you today?" quick-log entry point.
class _QuickLogCard extends StatelessWidget {
  const _QuickLogCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: () => context.go('/log'),
        borderRadius: BorderRadius.circular(sakhiCardRadius),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      SakhiColors.primary,
                      SakhiColors.primary.withValues(alpha: 0.65),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: sakhiBlushRose.withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.edit_note_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How are you today?',
                      style: serifHeadline(
                        17,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Log mood, symptoms & notes',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: sakhiBlushRose.withValues(alpha: 0.10),
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  color: sakhiBlushRose,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Aggregate stats computed from the logged cycles.
class _CycleStats {
  const _CycleStats({this.avgPeriod, this.regularity});

  final int? avgPeriod;
  final String? regularity;

  static _CycleStats from(List<Cycle> cycles) {
    if (cycles.isEmpty) return const _CycleStats();

    // Average bleed length from cycles with a logged end date. The sanity
    // filter now lives in cycle_math, shared with CycleStats.
    final bleeds = sanePeriodLengths(
      cycles.map((c) => PeriodSpan(start: c.startDate, end: c.endDate)),
    );
    final avgPeriod = bleeds.isEmpty
        ? null
        : (bleeds.reduce((a, b) => a + b) / bleeds.length).round();

    // Regularity from the spread of recent intervals. The interval math is
    // shared with CycleStats / the flag engine; the stddev-based label here
    // is intentionally unchanged (Home has its own display wording).
    // Same cleaned gaps as Insights, flags and the doctor PDF: a duplicate
    // start must not inflate this surface's regularity label.
    final intervals = cycleIntervals(
      cycles.map((c) => c.startDate),
      dropNonPositive: true,
    );
    String? regularity;
    if (intervals.length >= 2) {
      final mean = intervals.reduce((a, b) => a + b) / intervals.length;
      final variance =
          intervals.map((d) => math.pow(d - mean, 2)).reduce((a, b) => a + b) /
          intervals.length;
      final sd = math.sqrt(variance);
      regularity = sd <= 3
          ? 'Regular'
          : sd <= 7
          ? 'Fairly regular'
          : 'Irregular';
    }

    return _CycleStats(avgPeriod: avgPeriod, regularity: regularity);
  }
}

/// Stats strip: avg cycle · avg period · regularity.
class _StatsStrip extends StatelessWidget {
  const _StatsStrip({required this.stats, required this.avgLength});

  final _CycleStats stats;
  final int avgLength;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
        child: Row(
          children: [
            _StatItem(value: '$avgLength', unit: 'days', label: 'AVG CYCLE'),
            _verticalDivider(theme),
            _StatItem(
              value: stats.avgPeriod?.toString() ?? '–',
              unit: stats.avgPeriod == null ? '' : 'days',
              label: 'AVG PERIOD',
            ),
            _verticalDivider(theme),
            _StatItem(
              value: stats.regularity ?? '–',
              unit: '',
              label: 'REGULARITY',
              small: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _verticalDivider(ThemeData theme) {
    return Container(
      width: 1,
      height: 44,
      color: theme.colorScheme.outlineVariant,
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.value,
    required this.unit,
    required this.label,
    this.small = false,
  });

  final String value;
  final String unit;
  final String label;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: small
                      ? serifHeadline(17, color: theme.colorScheme.onSurface)
                      : serifDisplay(26, color: theme.colorScheme.onSurface),
                ),
                if (unit.isNotEmpty)
                  TextSpan(text: ' $unit', style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(label, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}
