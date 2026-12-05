import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sakhi/core/theme/sakhi_design.dart';

import '../providers/health_connect_providers.dart';

/// Display-only Health Connect context on the daily log screen.
///
/// Shows today's imported steps, last night's sleep, today's hydration
/// and exercise — each labeled with its source ("from Fit"). Renders
/// nothing when there is no imported data. Manual entries always win:
/// this card never writes to the log, it only sits beside it.
///
/// Stale data (permission revoked after import) is shown with a
/// "reconnect" hint instead of being presented as fresh.
class HealthConnectContextCard extends ConsumerWidget {
  const HealthConnectContextCard({required this.day, super.key});

  /// Local calendar day the log screen is showing.
  final DateTime day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final contextAsync = ref.watch(healthConnectDayContextProvider(day));

    return contextAsync.when(
      data: (ctx) {
        if (ctx.isEmpty) return const SizedBox.shrink();
        return Container(
          decoration: sakhiCardDecoration(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.health_and_safety_outlined,
                    size: 18,
                    color: SakhiColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'From Health Connect',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Context only — your manual log stays the source of truth.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: SakhiColors.muted,
                ),
              ),
              const SizedBox(height: 12),
              if (ctx.steps != null)
                _ValueRow(
                  icon: Icons.directions_walk_rounded,
                  label: 'Steps today',
                  display: _formatCount(ctx.steps!.total),
                  source: ctx.steps!.sourceLabel,
                  fresh: ctx.steps!.isFresh,
                ),
              if (ctx.sleep != null)
                _ValueRow(
                  icon: Icons.bedtime_rounded,
                  label: 'Sleep last night',
                  display: '${ctx.sleep!.total.toStringAsFixed(1)} h',
                  source: ctx.sleep!.sourceLabel,
                  fresh: ctx.sleep!.isFresh,
                ),
              if (ctx.hydration != null)
                _ValueRow(
                  icon: Icons.water_drop_rounded,
                  label: 'Water today',
                  display: '${ctx.hydration!.total.toStringAsFixed(1)} L',
                  source: ctx.hydration!.sourceLabel,
                  fresh: ctx.hydration!.isFresh,
                ),
              for (final session in ctx.exercise)
                _ValueRow(
                  icon: Icons.fitness_center_rounded,
                  label: 'Workout',
                  display: '${session.minutes.toStringAsFixed(0)} min',
                  source: session.sourceLabel,
                  fresh: session.isFresh,
                ),
              const SizedBox(height: 10),
              Text(
                'What this means: imported activity is display-only context. '
                'Steps/water/sleep/workouts do NOT change your cycle day, '
                'phase, predictions or irregularity checks; your manual logs '
                'stay the source of truth. Sakhi does not itself record a '
                'step counter or sleep; read-only Android Health Connect. '
                'No rest-watch yet. Not medical.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: SakhiColors.muted,
                  height: 1.4,
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }

  static String _formatCount(double total) {
    final n = total.round();
    if (n >= 1000) {
      return '${(n / 1000).toStringAsFixed(1)}k';
    }
    return '$n';
  }
}

class _ValueRow extends StatelessWidget {
  const _ValueRow({
    required this.icon,
    required this.label,
    required this.display,
    required this.source,
    required this.fresh,
  });

  final IconData icon;
  final String label;
  final String display;
  final String source;
  final bool fresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: SakhiColors.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.bodyMedium),
                Text(
                  fresh ? 'from $source' : 'from $source · reconnect',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: SakhiColors.muted,
                  ),
                ),
              ],
            ),
          ),
          Text(
            display,
            style: sakhiSerif(size: 20, color: SakhiColors.primary),
          ),
        ],
      ),
    );
  }
}
