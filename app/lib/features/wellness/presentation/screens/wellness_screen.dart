import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/insight_engine.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/home_providers.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/sakhi_nav_bar.dart';
import 'package:sakhi/features/settings/health_context.dart';
import 'package:sakhi/features/wellness/domain/movement_catalog.dart';
import 'package:sakhi/motion/motion.dart';

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color _ink(BuildContext context) =>
    _isDark(context) ? Colors.white : Redesign.ink;

Color _muted(BuildContext context) =>
    _isDark(context) ? const Color(0xFFB0B0B0) : Redesign.muted;

/// Movement suggestions with a conservative pregnancy filter.
///
/// Static catalogue + the user's current phase. No network, no account, no
/// medical claims. Pregnancy mode only narrows the list; it never pretends
/// to prescribe exercise.
class WellnessScreen extends ConsumerWidget {
  const WellnessScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final health = ref.watch(healthContextProvider);
    final phase = health.pregnant ? null : ref.watch(currentPhaseProvider);
    final movements = recommendMovements(phase: phase, health: health);

    Future<void> save(Future<void> Function() update) async {
      try {
        await update();
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not save this setting. Try again.'),
            ),
          );
        }
      }
    }

    return Scaffold(
      backgroundColor: _isDark(context) ? Colors.black : Redesign.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
          children: [
            Row(
              children: [
                Semantics(
                  label: 'Back',
                  child: PopOnTap(
                    onTap: () => context.canPop()
                        ? context.pop()
                        : context.go('/insights'),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isDark(context)
                            ? Redesign.nightCard
                            : Colors.white,
                        border: Border.all(color: Redesign.hairline),
                      ),
                      child: Icon(
                        Icons.arrow_back_rounded,
                        size: 20,
                        color: _ink(context),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SakhiDisplay(
              'Move with\nyour cycle',
              size: 40,
              color: _ink(context),
            ),
            const SizedBox(height: 8),
            Text(
              'General movement ideas, ordered for your current phase. '
              'Not medical advice, and never a prescription.',
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: _muted(context),
              ),
            ),
            const SizedBox(height: 20),
            _ContextCard(
              health: health,
              onPregnant: (v) => save(
                () => ref.read(healthContextProvider.notifier).setPregnant(v),
              ),
              onCondition: (label) => save(
                () => ref
                    .read(healthContextProvider.notifier)
                    .toggleCondition(label),
              ),
            ),
            if (health.pregnant) ...[
              const SizedBox(height: 16),
              _Banner(
                icon: Icons.favorite_outline_rounded,
                title: 'Pregnancy mode is on',
                body:
                    'Only movements marked pregnancy-friendly are shown. '
                    'Ask your clinician before starting anything new — every '
                    'pregnancy is different.',
              ),
            ],
            if (health.conditions.isNotEmpty) ...[
              const SizedBox(height: 16),
              _Banner(
                icon: Icons.info_outline_rounded,
                title: 'Sakhi cannot tailor exercise to a condition',
                body:
                    'Your condition is context, not a diagnosis. This list is '
                    'general information; a clinician or physiotherapist can '
                    'adapt it to you.',
              ),
            ],
            const SizedBox(height: 24),
            Text(
              phase == null
                  ? 'Gentle ideas to start with'
                  : 'Suggested for your ${phase.displayName.toLowerCase()} phase',
              style: serifDisplay(22, color: _ink(context)),
            ),
            const SizedBox(height: 4),
            Text(
              health.pregnant
                  ? 'Choose what feels comfortable for you today.'
                  : phase == null
                  ? 'Log a period to tune these to your cycle.'
                  : 'Phase suggestions are a default, not a rule — choose what '
                        'feels right today.',
              style: TextStyle(fontSize: 12, color: _muted(context)),
            ),
            const SizedBox(height: 12),
            for (final movement in movements) ...[
              _MovementCard(movement: movement),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _isDark(context)
                    ? Redesign.nightCard
                    : Redesign.mintSurface,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                'Stop if something hurts, and talk to a clinician about pain, '
                'bleeding, dizziness, or any symptom that worries you. Sakhi '
                'is not a medical device and does not diagnose anything.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: _muted(context),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const SakhiNavBar(currentIndex: 3),
    );
  }
}

class _ContextCard extends StatelessWidget {
  const _ContextCard({
    required this.health,
    required this.onPregnant,
    required this.onCondition,
  });

  final HealthContext health;
  final ValueChanged<bool> onPregnant;
  final ValueChanged<String> onCondition;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
      decoration: BoxDecoration(
        color: _isDark(context) ? Redesign.nightCard : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Redesign.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: health.pregnant,
            onChanged: onPregnant,
            title: Text(
              'Pregnancy mode',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: _ink(context),
              ),
            ),
            subtitle: Text(
              'Pauses period and fertile-window predictions.',
              style: TextStyle(fontSize: 12, color: _muted(context)),
            ),
          ),
          Divider(height: 1, color: Redesign.hairline),
          const SizedBox(height: 12),
          Text(
            'Anything you want Sakhi to keep in mind?',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _ink(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Optional. On-device only. Sakhi never diagnoses or interprets a '
            'condition.',
            style: TextStyle(fontSize: 11, height: 1.4, color: _muted(context)),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final label in knownConditions)
                FilterChip(
                  label: Text(label, style: const TextStyle(fontSize: 12)),
                  selected: health.conditions.contains(label),
                  onSelected: (_) => onCondition(label),
                  selectedColor: Redesign.rose.withValues(alpha: 0.16),
                  checkmarkColor: Redesign.rose,
                  side: BorderSide(color: Redesign.hairline),
                  backgroundColor: _isDark(context)
                      ? Colors.white.withValues(alpha: 0.04)
                      : Colors.white,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Redesign.rose.withValues(alpha: _isDark(context) ? 0.14 : 0.07),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Redesign.rose),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _ink(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    color: _muted(context),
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

class _MovementCard extends StatelessWidget {
  const _MovementCard({required this.movement});

  final Movement movement;

  @override
  Widget build(BuildContext context) {
    final intensityColor = switch (movement.intensity) {
      MovementIntensity.gentle => Redesign.coral,
      MovementIntensity.moderate => Redesign.rose,
      MovementIntensity.strong => Redesign.lavender,
    };
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _isDark(context) ? Redesign.nightCard : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Redesign.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  movement.name,
                  style: serifDisplay(19, color: _ink(context)),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: intensityColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${movement.intensity.label} · ${movement.minutes} min',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: intensityColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            movement.description,
            style: TextStyle(fontSize: 13, height: 1.5, color: _muted(context)),
          ),
        ],
      ),
    );
  }
}
