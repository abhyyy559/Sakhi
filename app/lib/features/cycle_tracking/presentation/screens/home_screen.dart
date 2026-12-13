import 'dart:io';

import '../widgets/day_dial.dart';
import '../widgets/forecast_panel.dart';
import '../widgets/load_failure.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/core/utils/clock.dart';

import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';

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
        const SizedBox(height: 32),
        Center(
          child: CircleAvatar(
            radius: 50,
            backgroundColor: SakhiColors.primaryTint,
            child: Icon(
              explorer
                  ? Icons.menu_book_outlined
                  : Icons.calendar_month_rounded,
              size: 42,
              color: SakhiColors.accentText,
            ),
          ),
        ),
        const SizedBox(height: 26),
        Text(
          explorer
              ? 'Explore your cycle'
              : paused
              ? 'Daily check-in'
              : 'When did your last period start?',
          style: serifDisplay(34),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          explorer
              ? 'No dates needed.'
              : paused
              ? 'Cycle estimates are paused.'
              : 'One start date gives you a first estimate.',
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

        TextButton(
          onPressed: () => context.push('/wellness'),
          child: const Text('Wellness'),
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
    final tint = phase?.color ?? SakhiColors.border;
    return ListView(
      padding: const EdgeInsets.only(bottom: 30),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
          decoration: Redesign.phaseSurface(tint),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _GreetingHeader(phase: phase ?? CyclePhase.menstrual),
              const SizedBox(height: 20),
              if (health.pregnant) ...[
                const SakhiDisplay('Pregnancy mode is on', size: 28),
                const SizedBox(height: 10),
                const Text('Cycle estimates are paused.'),
                TextButton(
                  onPressed: () => context.push('/wellness'),
                  child: const Text('Manage pregnancy mode'),
                ),
              ] else if (forecast != null && day != null && phase != null)
                Center(
                  child: Tooltip(
                    message: 'Open phase guide',
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => context.go('/learn?phase=${phase.name}'),
                      child: DayDial(
                        day: day,
                        forecast: forecast,
                        phase: phase,
                      ),
                    ),
                  ),
                )
              else
                const LinearProgressIndicator(),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (forecast != null && !health.pregnant) ...[
                ForecastPanel(forecast: forecast, now: now),
                const SizedBox(height: 18),
              ],
              if (!explorer)
                SakhiPrimaryButton(
                  label: 'Log today',
                  onPressed: () => context.go('/log'),
                ),
              const SizedBox(height: 16),
              if (!explorer)
                ExpansionTile(
                  key: const PageStorageKey('daily-plan'),
                  tilePadding: EdgeInsets.zero,
                  leading: const Icon(Icons.spa_outlined),
                  title: const Text('Daily wellness'),
                  children: [
                    const DailyPlanSection(compact: true),
                    TextButton(
                      onPressed: () => context.push('/wellness'),
                      child: const Text('All wellness tools'),
                    ),
                  ],
                )
              else
                TextButton.icon(
                  icon: const Icon(Icons.self_improvement_outlined),
                  onPressed: () => context.push('/wellness'),
                  label: const Text('Wellness'),
                ),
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
              Text(
                _greeting(now, profile.displayName),
                style: serifDisplay(
                  32,
                  color: _ink(context),
                ).copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                DateFormat('EEEE d MMMM').format(now),
                style: TextStyle(fontSize: 15, color: _muted(context)),
              ),
            ],
          ),
        ),
        if (ref.watch(userRoleStateProvider).value != UserRole.explorer)
          IconButton(
            tooltip: 'Learn',
            icon: const Icon(Icons.menu_book_outlined, size: 23),
            onPressed: () => context.go('/learn'),
          ),
        const SizedBox(width: 4),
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
                  : profile.displayName.trim().isEmpty
                  ? Icon(
                      Icons.person_outline_rounded,
                      size: 23,
                      color: _ink(context),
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
