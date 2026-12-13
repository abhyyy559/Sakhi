import 'dart:io';

import '../widgets/day_dial.dart';
import '../widgets/forecast_panel.dart';
import '../widgets/load_failure.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/core/utils/clock.dart';

import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_stats.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';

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

Color _paper(BuildContext context) => Redesign.paper;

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
          error: (_, _) => LoadFailure(
            retry: () => ref.invalidate(latestDisplayCycleProvider),
          ),
          data: (cycle) =>
              cycle == null ? const _EmptyHome() : const _CycleHome(),
        ),
      ),
      bottomNavigationBar: const SakhiNavBar(currentIndex: 0),
    );
  }
}

class _EmptyHome extends ConsumerWidget {
  const _EmptyHome();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final explorer =
        ref.watch(userRoleStateProvider).value == UserRole.explorer;
    final paused = ref.watch(healthContextProvider).pregnant;
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
      children: [
        const _GreetingHeader(phase: CyclePhase.menstrual),
        const SizedBox(height: 24),
        Image.asset(
          'assets/brand/sakhi.webp',
          height: 225,
          excludeFromSemantics: true,
        ),
        const SizedBox(height: 24),
        Text(
          explorer
              ? 'Meet the four phases.'
              : paused
              ? 'Your daily check-in.'
              : 'Your rhythm starts here.',
          style: serifDisplay(32),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          explorer
              ? 'Browse short guides and follow how a typical cycle changes. No dates needed.'
              : paused
              ? 'Cycle estimates are paused. You can still record how you feel.'
              : 'Add the first day of a period to see an initial estimate. Each new start adds to your history.',
          style: Theme.of(context).textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 26),
        SakhiPrimaryButton(
          label: explorer
              ? 'Open phase guides'
              : paused
              ? 'Log today'
              : 'Log your first period',
          onPressed: () => context.go(explorer ? '/learn' : '/log'),
        ),
        if (!explorer)
          TextButton(
            onPressed: () => context.go('/learn'),
            child: const Text('Explore the phase guides'),
          ),
        TextButton(
          onPressed: () => context.push('/wellness'),
          child: const Text('Wellness and pregnancy mode'),
        ),
      ],
    );
  }
}

class _CycleHome extends ConsumerWidget {
  const _CycleHome();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final forecast = ref.watch(forecastProvider);
    final day = ref.watch(currentCycleDayProvider);
    final phase = ref.watch(currentPhaseProvider);
    final now = ref.watch(nowProvider);
    final health = ref.watch(healthContextProvider);
    final explorer =
        ref.watch(userRoleStateProvider).value == UserRole.explorer;
    final rows = ref.watch(cyclesStreamProvider);
    if (rows.hasError) {
      return LoadFailure(retry: () => ref.invalidate(cyclesStreamProvider));
    }
    final cycles = List<Cycle>.of(rows.value ?? [])
      ..sort((a, b) => a.startDate.compareTo(b.startDate));
    final stats = CycleStats.from(cycles);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
      children: [
        _GreetingHeader(phase: phase ?? CyclePhase.menstrual),
        const SizedBox(height: 18),
        if (health.pregnant) ...[
          const SakhiDisplay('Pregnancy mode is on', size: 28),
          const SizedBox(height: 12),
          const Text(
            'Period and fertile-window estimates are paused. Your previous logs are still available.',
          ),
          TextButton(
            onPressed: () => context.push('/wellness'),
            child: const Text('Manage pregnancy mode'),
          ),
        ] else if (forecast != null && day != null && phase != null) ...[
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: RadialGradient(
                radius: .82,
                colors: [
                  SakhiColors.card,
                  Color.alphaBlend(
                    phase.color.withValues(alpha: .21),
                    SakhiColors.background,
                  ),
                ],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
              child: Column(
                children: [
                  DayDial(day: day, forecast: forecast, phase: phase),
                  TextButton.icon(
                    onPressed: () => context.go('/learn?phase=${phase.name}'),
                    icon: const Icon(Icons.auto_stories_outlined, size: 18),
                    label: Text(
                      day > forecast.length
                          ? 'Learn how phases work'
                          : 'About this estimated phase',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          ForecastPanel(forecast: forecast, now: now),
        ] else
          const LinearProgressIndicator(),
        if (!explorer) ...[
          const SizedBox(height: 16),
          SakhiPrimaryButton(
            label: 'Log today',
            onPressed: () => context.go('/log'),
          ),
          const SizedBox(height: 22),
          const DailyPlanSection(compact: true),
        ],
        const SizedBox(height: 18),
        _StatsStrip(stats: stats),
        const SizedBox(height: 12),
        TextButton.icon(
          icon: const Icon(Icons.spa_outlined),
          onPressed: () => context.push('/wellness'),
          label: const Text('Open wellness'),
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
                size: 31,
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
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isDark(context)
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.white.withValues(alpha: 0.72),
                border: Border.all(color: phase.color.withValues(alpha: 0.45)),
              ),
              child:
                  profile.photoPath.isNotEmpty &&
                      File(profile.photoPath).existsSync()
                  ? ClipOval(
                      child: Image.file(
                        File(profile.photoPath),
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.person_outline_rounded,
                          size: 22,
                          color: SakhiColors.accentText,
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
                        color: SakhiColors.accentText,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Restrained stats row: avg cycle · avg period · regularity.
class _StatsStrip extends StatelessWidget {
  const _StatsStrip({required this.stats});

  final CycleStats stats;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 20),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Redesign.hairline)),
      ),
      child: Row(
        children: [
          _StatItem(
            value: stats.avgCycle?.toString() ?? '–',
            unit: stats.avgCycle == null ? '' : 'days',
            label: 'AVG CYCLE',
          ),
          _verticalDivider(),
          _StatItem(
            value: stats.avgPeriod?.toStringAsFixed(1) ?? '–',
            unit: stats.avgPeriod == null ? '' : 'days',
            label: 'AVG PERIOD',
          ),
          _verticalDivider(),
          _StatItem(
            value: stats.cycleCount >= 3 ? stats.regularityLabel : '–',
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
