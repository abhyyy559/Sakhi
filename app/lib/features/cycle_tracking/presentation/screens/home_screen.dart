import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_math.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/reminder_schedule.dart';
import 'package:sakhi/features/cycle_tracking/domain/user_role.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/user_role_provider.dart';
import 'package:sakhi/features/settings/user_profile.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/home_providers.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/sakhi_nav_bar.dart';
import 'package:sakhi/features/insights/presentation/daily_plan_section.dart';
import 'package:sakhi/features/settings/health_context.dart';
import 'package:sakhi/motion/motion.dart';

/// Redesign helpers — the artboards are light, but the app also has a dark
/// theme, so every surface keeps a legible foreground in both.
bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color _ink(BuildContext context) =>
    _isDark(context) ? Colors.white : Redesign.ink;

Color _muted(BuildContext context) =>
    _isDark(context) ? const Color(0xFFB0B0B0) : Redesign.muted;

Color _paper(BuildContext context) =>
    _isDark(context) ? Colors.black : Redesign.paper;

/// Home dashboard: greeting, cycle-day hero ring, prediction list,
/// quick-log action, and cycle stats. Empty state when nothing logged yet.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latestAsync = ref.watch(latestDisplayCycleProvider);

    return Scaffold(
      backgroundColor: _paper(context),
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
        child: Text(
          'Something went wrong loading your cycles.\n$error',
          textAlign: TextAlign.center,
          style: TextStyle(color: _ink(context)),
        ),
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      children: [
        SakhiDisplay(
          _greeting(now, ref.watch(userProfileProvider).displayName),
          size: 40,
          color: _ink(context),
        ),
        const SizedBox(height: 4),
        Text(
          DateFormat('EEEE, d MMMM').format(now),
          style: TextStyle(fontSize: 15, color: _muted(context)),
        ),
        const SizedBox(height: 56),
        Center(
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Redesign.mintSurface,
              border: Border.all(
                color: CyclePhase.follicular.color.withValues(alpha: 0.35),
              ),
            ),
            child: const Icon(
              Icons.water_drop_outlined,
              size: 52,
              color: Redesign.rose,
            ),
          ),
        ),
        const SizedBox(height: 32),
        Text(
          'Your rhythm starts here.',
          textAlign: TextAlign.center,
          style: serifDisplay(32, color: _ink(context)),
        ),
        const SizedBox(height: 12),
        Text(
          'Log your first period and Sakhi will begin learning '
          'your unique cycle — predictions get sharper with every month.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, height: 1.5, color: _muted(context)),
        ),
        const SizedBox(height: 36),
        SakhiPrimaryButton(
          label: 'Log your first period',
          onPressed: () => context.go('/log'),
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
    // nudge is hidden. Supporters never reach this screen (router).
    final minimalHome =
        (ref.watch(userRoleStateProvider).value ?? UserRole.tracker) ==
        UserRole.explorer;

    final now = ref.watch(nowProvider);
    final pregnant = ref.watch(healthContextProvider).pregnant;
    final fertile = predictedFertileWindow(
      periodStart: cycle.startDate,
      cycleLength: avgLength,
    );
    final fertileOpen =
        !pregnant && _inWindow(dateOnly(now), fertile.start, fertile.end);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // Phase-tinted canvas with the soft curved bottom edge.
        Container(
          decoration: Redesign.phaseSurface(phase.color),
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _GreetingHeader(phase: phase),
              const SizedBox(height: 22),
              _HeroRing(day: day, total: avgLength, phase: phase),
              const SizedBox(height: 26),
              Text(
                pregnant
                    ? 'Pregnancy mode is on'
                    : fertileOpen
                    ? 'Fertile window is open'
                    : _phaseInsight(phase),
                textAlign: TextAlign.center,
                style: serifDisplay(
                  26,
                  color: _ink(context),
                ).copyWith(height: 1.18),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Coming up',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _ink(context),
                ),
              ),
              const SizedBox(height: 4),
              if (pregnant)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _isDark(context)
                        ? Redesign.nightCard
                        : Colors.white.withValues(alpha: 0.62),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    'Period and fertile-window predictions are paused while '
                    'pregnancy mode is on. You can turn it off in Move with '
                    'your cycle.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: _muted(context),
                    ),
                  ),
                )
              else ...[
                PopOnTap(
                  onTap: () => context.go('/calendar'),
                  child: SakhiUpcomingRow(
                    label: 'Fertile window',
                    when: _fertileWhen(fertile.start, fertile.end, now),
                    color: CyclePhase.ovulatory.color,
                  ),
                ),
                PopOnTap(
                  onTap: () => context.go('/calendar'),
                  child: SakhiUpcomingRow(
                    label: 'Next period',
                    when: _periodTitle(nextEta, now),
                    color: CyclePhase.menstrual.color,
                    border: false,
                  ),
                ),
              ],
              if (!minimalHome) ...[
                const SizedBox(height: 22),
                const DailyPlanSection(compact: true),
                const SizedBox(height: 22),
                SakhiPrimaryButton(
                  label: 'Log today',
                  onPressed: () => context.go('/log'),
                ),
              ],
              const SizedBox(height: 24),
              _StatsStrip(stats: stats, avgLength: avgLength),
            ],
          ),
        ),
      ],
    );
  }
}

String _greeting(DateTime now, String name) {
  final hour = now.hour;
  final base = hour < 12
      ? 'Good morning'
      : hour < 17
      ? 'Good afternoon'
      : 'Good evening';
  final who = name.trim();
  return who.isEmpty ? base : '$base, $who';
}

/// Greeting + date + round avatar on the phase canvas.
class _GreetingHeader extends ConsumerWidget {
  const _GreetingHeader({required this.phase});

  final CyclePhase phase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    final profile = ref.watch(userProfileProvider);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SakhiDisplay(
                _greeting(now, profile.displayName),
                size: 40,
                color: _ink(context),
              ),
              const SizedBox(height: 4),
              Text(
                DateFormat('EEEE d MMMM').format(now),
                style: TextStyle(fontSize: 15, color: _muted(context)),
              ),
            ],
          ),
        ),
        PopOnTap(
          onTap: () => context.go('/settings'),
          child: Semantics(
            button: true,
            label: 'Profile settings',
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isDark(context)
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.white.withValues(alpha: 0.72),
                border: Border.all(color: phase.color.withValues(alpha: 0.45)),
              ),
              child: profile.photoPath.isNotEmpty &&
                      File(profile.photoPath).existsSync()
                  ? ClipOval(
                      child: Image.file(
                        File(profile.photoPath),
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.person_outline_rounded,
                          size: 22,
                          color: phase.color,
                        ),
                      ),
                    )
                  : profile.avatarEmoji.isNotEmpty
                  ? Text(
                      profile.avatarEmoji,
                      style: const TextStyle(fontSize: 20),
                    )
                  : Text(
                      profile.avatarLetter,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: phase.color,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The animated cycle arc with the giant serif day number inside it.
class _HeroRing extends StatelessWidget {
  const _HeroRing({
    required this.day,
    required this.total,
    required this.phase,
  });

  final int day;
  final int total;
  final CyclePhase phase;

  @override
  Widget build(BuildContext context) {
    final stroke = 18.0;
    final halo = Color.lerp(_paper(context), phase.color, 0.16)!;
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          CycleRing(
            day: day,
            total: total,
            color: phase.color,
            trackColor: _isDark(context) ? phase.darkTint : phase.tint,
            dotColor: Redesign.rose,
            haloColor: halo,
            size: 296,
            stroke: stroke,
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Cycle day',
                style: TextStyle(fontSize: 15, color: _muted(context)),
              ),
              SakhiDisplay('$day', size: 104, color: _ink(context)),
              Text(
                '${phase.displayName} phase',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _ink(context),
                ),
              ),
            ],
          ),
        ],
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

bool _inWindow(DateTime day, DateTime start, DateTime end) =>
    !day.isBefore(dateOnly(start)) && !day.isAfter(dateOnly(end));

/// Relative label for the fertile window row, from the same engine that
/// drives reminders ([predictedFertileWindow]).
String _fertileWhen(DateTime start, DateTime end, DateTime now) {
  final today = dateOnly(now);
  if (_inWindow(today, start, end)) return 'now';
  final target = today.isBefore(dateOnly(start))
      ? dateOnly(start)
      : dateOnly(end);
  final d = daysBetween(today, target).abs();
  return d == 0 ? 'now' : 'in $d day${d == 1 ? '' : 's'}';
}

String _periodTitle(DateTime? eta, DateTime now) {
  if (eta == null) return 'Next period';
  final diff = daysBetween(dateOnly(now), eta);
  if (diff == 0) return 'Due today';
  if (diff > 0) return 'In $diff day${diff == 1 ? '' : 's'}';
  final late = -diff;
  // A very old last log is stale data, not a precise "55 days late" signal.
  if (late > 21) return 'Overdue — log a new period';
  return '$late day${late == 1 ? '' : 's'} late';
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
      collapsePeriodStarts(cycles.map((c) => c.startDate)),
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

/// Restrained stats row: avg cycle · avg period · regularity.
class _StatsStrip extends StatelessWidget {
  const _StatsStrip({required this.stats, required this.avgLength});

  final _CycleStats stats;
  final int avgLength;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 20),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Redesign.hairline)),
      ),
      child: Row(
        children: [
          _StatItem(value: '$avgLength', unit: 'days', label: 'AVG CYCLE'),
          _verticalDivider(),
          _StatItem(
            value: stats.avgPeriod?.toString() ?? '–',
            unit: stats.avgPeriod == null ? '' : 'days',
            label: 'AVG PERIOD',
          ),
          _verticalDivider(),
          _StatItem(
            value: stats.regularity ?? '–',
            unit: '',
            label: 'REGULARITY',
            small: true,
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(width: 1, height: 40, color: Redesign.hairline);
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
                      ? serifHeadline(18, color: _ink(context))
                      : serifDisplay(28, color: _ink(context)),
                ),
                if (unit.isNotEmpty)
                  TextSpan(
                    text: ' $unit',
                    style: TextStyle(fontSize: 12, color: _muted(context)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SakhiLabel(label),
        ],
      ),
    );
  }
}
