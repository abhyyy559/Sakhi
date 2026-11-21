import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/notifications/reminder_providers.dart';
import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/daily_log_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/sakhi_nav_bar.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/symptom_chip.dart';
import 'package:sakhi/features/health_connect/presentation/widgets/health_connect_context_card.dart';

/// Premium daily log screen: period flow, mood, energy, sleep, symptoms, notes.
///
/// [date] is date-normalized by the router. Form state is local; the single
/// Save action persists the daily log and syncs the symptom set. Drift stream
/// queries re-emit, so every other screen updates without manual invalidation.
class LogPeriodScreen extends ConsumerStatefulWidget {
  const LogPeriodScreen({super.key, required this.date});

  /// The day being logged (date-only).
  final DateTime date;

  @override
  ConsumerState<LogPeriodScreen> createState() => _LogPeriodScreenState();
}

class _LogPeriodScreenState extends ConsumerState<LogPeriodScreen> {
  static const _moodOptions = [
    (1, Icons.sentiment_very_dissatisfied_outlined, 'Very low'),
    (2, Icons.sentiment_dissatisfied_outlined, 'Low'),
    (3, Icons.sentiment_neutral_outlined, 'Okay'),
    (4, Icons.sentiment_satisfied_outlined, 'Good'),
    (5, Icons.sentiment_very_satisfied_outlined, 'Radiant'),
  ];

  bool _saving = false;
  int? _mood;
  int? _energy;
  double? _sleepHours;
  int? _flowIntensity;

  /// Selected symptoms: type → severity (1–4).
  final Map<String, int> _symptoms = {};
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController();
    _seedFromDatabase();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  /// One-time read of any existing log for [widget.date] to pre-fill the form.
  Future<void> _seedFromDatabase() async {
    final repo = ref.read(dailyLogRepositoryProvider);
    final log = await repo.getLogForDate(widget.date);
    if (!mounted) return;
    setState(() {
      _mood = log?.mood;
      _energy = log?.energy;
      _sleepHours = log?.sleepHours;
      _notesController.text = log?.notes ?? '';
    });
    if (log != null) {
      final symptoms = await repo.getSymptomsForLog(log.id);
      if (!mounted) return;
      setState(() {
        for (final s in symptoms) {
          _symptoms[s.symptomType] = s.severity;
        }
      });
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final repo = ref.read(dailyLogRepositoryProvider);
      final notes = _notesController.text.trim();
      // A future date can arrive via /log?date=…; a check-in is never future.
      final now = dateOnly(ref.read(nowProvider));
      final date = widget.date.isAfter(now) ? now : dateOnly(widget.date);
      final log = await repo.upsertLog(
        date,
        mood: _mood,
        energy: _energy,
        sleepHours: _sleepHours,
        notes: notes.isEmpty ? null : notes,
        clearNotes: notes.isEmpty,
      );

      // Sync the symptom set: remove deselected, add/update selected.
      final existing = await repo.getSymptomsForLog(log.id);
      final existingMap = {for (final s in existing) s.symptomType: s.severity};
      for (final type in existingMap.keys) {
        if (!_symptoms.containsKey(type)) {
          await repo.removeSymptom(log.id, type);
        }
      }
      for (final entry in _symptoms.entries) {
        if (existingMap[entry.key] != entry.value) {
          await repo.addSymptom(log.id, entry.key, entry.value);
        }
      }

      // Checked in for today: today's log nudge has done its job.
      if (isSameDay(date, now)) {
        try {
          await ref
              .read(notificationServiceProvider)
              .cancelTodaysLogNudges(now);
        } catch (_) {}
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Text('Log saved'),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: SakhiColors.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      if (context.canPop()) context.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _logPeriodStart() async {
    try {
      // The log screen is reachable with a future date (e.g. /log?date=…);
      // a period can never start in the future — clamp to today.
      final now = dateOnly(ref.read(nowProvider));
      final date = widget.date.isAfter(now) ? now : widget.date;
      final normalized = dateOnly(date);

      // Guard against duplicate rows for the same start date.
      final existing = await ref.read(cycleRepositoryProvider).getCycles();
      if (existing.any((c) => dateOnly(c.startDate) == normalized)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This period is already logged.'),
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }

      await ref
          .read(cycleRepositoryProvider)
          .addCycle(startDate: date, flowIntensity: _flowIntensity);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Text('Period logged. Take care of yourself.'),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: SakhiColors.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not log period: $e')));
    }
  }

  Future<void> _endPeriod(Cycle cycle) async {
    try {
      final now = dateOnly(ref.read(nowProvider));
      final end = widget.date.isAfter(now) ? now : dateOnly(widget.date);
      await ref.read(cycleRepositoryProvider).endCycle(cycle.id, end);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Text('Period ended and logged.'),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: SakhiColors.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not end period: $e')));
    }
  }

  void _toggleSymptom(String type) {
    setState(() {
      if (_symptoms.containsKey(type)) {
        _symptoms.remove(type);
      } else {
        _symptoms[type] = 1; // default: mild
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final today = dateOnly(ref.watch(nowProvider));
    return Scaffold(
      backgroundColor: SakhiColors.background,
      appBar: AppBar(
        title: Text('Daily log', style: sakhiSerif(size: 24)),
        backgroundColor: SakhiColors.background,
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_outlined),
            tooltip: 'Calendar',
            onPressed: () => context.go('/calendar'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
        children: [
          _DateHeader(date: widget.date),
          const SizedBox(height: 16),
          _SoftCard(
            child: _PeriodSection(
              date: widget.date,
              flowIntensity: _flowIntensity,
              onFlowSelected: (v) => setState(() => _flowIntensity = v),
              onLogStart: _logPeriodStart,
              onEnd: _endPeriod,
            ),
          ),
          const SizedBox(height: 16),
          _SoftCard(
            title: 'How do you feel?',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionLabel('Mood'),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final (value, icon, label) in _moodOptions)
                      _MoodOption(
                        icon: icon,
                        label: label,
                        selected: _mood == value,
                        onTap: () => setState(
                          () => _mood = _mood == value ? null : value,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _SectionLabel('Energy'),
                    Text(
                      'Drained · Wired',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: SakhiColors.muted),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _EnergyBar(
                  value: _energy,
                  onChanged: (v) =>
                      setState(() => _energy = _energy == v ? null : v),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _SectionLabel('Sleep'),
                    Text(
                      _sleepHours == null
                          ? 'Not logged'
                          : '${_sleepHours!.toStringAsFixed(1)} hrs',
                      style: sakhiSerif(size: 20, color: SakhiColors.primary),
                    ),
                  ],
                ),
                Slider(
                  value: _sleepHours ?? 7,
                  min: 0,
                  max: 12,
                  divisions: 24,
                  label: '${(_sleepHours ?? 7).toStringAsFixed(1)} hrs',
                  onChanged: (v) => setState(() => _sleepHours = v),
                ),
              ],
            ),
          ),
          // Imported Health Connect context for today only: steps, last
          // night's sleep, water, workouts — display-only, labeled by
          // source, never written into the log. Renders nothing when
          // there is no imported data.
          if (isSameDay(widget.date, today)) ...[
            const SizedBox(height: 16),
            HealthConnectContextCard(day: widget.date),
          ],
          const SizedBox(height: 16),
          _SoftCard(
            title: 'Symptoms',
            subtitle: 'Tap to select · tap dots for intensity',
            child: Consumer(
              builder: (context, ref, _) {
                // Phase tint for the chips, derived from the day's phase when
                // a cycle is known; falls back to blush rose.
                final cycle = ref.watch(latestCycleStreamProvider).value;
                final accent = _phaseAccentFor(cycle, widget.date);
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final entry in canonicalSymptoms.entries)
                      SymptomChip(
                        label: entry.value,
                        selected: _symptoms.containsKey(entry.key),
                        severity: _symptoms[entry.key] ?? 1,
                        accent: accent,
                        onTap: () => _toggleSymptom(entry.key),
                        onSeverityTap: _symptoms.containsKey(entry.key)
                            ? (level) =>
                                  setState(() => _symptoms[entry.key] = level)
                            : null,
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          _SoftCard(
            title: 'Notes',
            child: TextField(
              controller: _notesController,
              maxLines: 4,
              minLines: 3,
              decoration: const InputDecoration(
                hintText: 'Anything else worth remembering…',
              ),
            ),
          ),
        ],
      ),
      bottomSheet: _SaveBar(saving: _saving, onSave: _save),
      bottomNavigationBar: const SakhiNavBar(currentIndex: 2),
    );
  }

  /// Phase color for [date] when a cycle covers it, else blush rose.
  Color _phaseAccentFor(Cycle? cycle, DateTime date) {
    if (cycle != null && !dateOnly(date).isBefore(dateOnly(cycle.startDate))) {
      return phaseForDay(
        cycleStart: dateOnly(cycle.startDate),
        date: dateOnly(date),
      ).color;
    }
    return SakhiColors.primary;
  }
}

/// Elegant date header: serif day + phase pill.
class _DateHeader extends ConsumerWidget {
  const _DateHeader({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cycle = ref.watch(latestCycleStreamProvider).value;
    CyclePhase? phase;
    int? dayNum;
    if (cycle != null && !dateOnly(date).isBefore(dateOnly(cycle.startDate))) {
      dayNum = daysBetween(cycle.startDate, date) + 1;
      phase = phaseForDay(
        cycleStart: dateOnly(cycle.startDate),
        date: dateOnly(date),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          DateFormat('EEEE, MMMM d').format(date),
          style: sakhiSerif(size: 28),
        ),
        const SizedBox(height: 8),
        if (phase != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: phase.color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: phase.color.withValues(alpha: 0.45)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: phase.color,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Day $dayNum · ${phase.displayName} phase',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          )
        else
          Text(
            'No cycle data for this day yet',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: SakhiColors.muted),
          ),
      ],
    );
  }
}

/// White soft-UI card with an optional title.
class _SoftCard extends StatelessWidget {
  const _SoftCard({this.title, this.subtitle, required this.child});

  final String? title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: sakhiCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(title!, style: sakhiSerif(size: 19)),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: SakhiColors.muted,
                ),
              ),
            ],
            const SizedBox(height: 16),
          ],
          child,
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.labelLarge
          ?.copyWith(fontWeight: FontWeight.w600, color: SakhiColors.text),
    );
  }
}

/// Period start/end controls driven by the latest cycle's state.
class _PeriodSection extends ConsumerWidget {
  const _PeriodSection({
    required this.date,
    required this.flowIntensity,
    required this.onFlowSelected,
    required this.onLogStart,
    required this.onEnd,
  });

  final DateTime date;
  final int? flowIntensity;
  final ValueChanged<int?> onFlowSelected;
  final VoidCallback onLogStart;
  final Future<void> Function(Cycle cycle) onEnd;

  static const _flows = [
    ('Spotting', 0.25),
    ('Light', 0.5),
    ('Medium', 0.75),
    ('Heavy', 1.0),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cycleAsync = ref.watch(latestCycleStreamProvider);
    return cycleAsync.when(
      data: (cycle) {
        final active = cycle != null && cycle.endDate == null;
        if (active) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Period', style: sakhiSerif(size: 19)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: CyclePhase.menstrual.color,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'In progress since ${DateFormat('MMM d').format(cycle.startDate)}',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => onEnd(cycle),
                  child: const Text('End period'),
                ),
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Period', style: sakhiSerif(size: 19)),
            const SizedBox(height: 4),
            Text(
              'Did your period start today?',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SakhiColors.muted,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Flow',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (var i = 0; i < _flows.length; i++) ...[
                  Expanded(
                    child: _FlowCard(
                      label: _flows[i].$1,
                      fill: _flows[i].$2,
                      selected: flowIntensity == i,
                      onTap: () =>
                          onFlowSelected(flowIntensity == i ? null : i),
                    ),
                  ),
                  if (i < _flows.length - 1) const SizedBox(width: 10),
                ],
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onLogStart,
                icon: const Icon(Icons.water_drop_outlined, size: 20),
                label: const Text('Log period start'),
              ),
            ),
          ],
        );
      },
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (e, _) => Text('Could not load cycles: $e'),
    );
  }
}

/// Selectable flow-intensity card with a droplet at the matching fill level.
class _FlowCard extends StatelessWidget {
  const _FlowCard({
    required this.label,
    required this.fill,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final double fill;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final rose = CyclePhase.menstrual.color;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        constraints: const BoxConstraints(minHeight: 104),
        decoration: BoxDecoration(
          color: selected
              ? rose.withValues(alpha: 0.12)
              : SakhiColors.background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? rose : SakhiColors.border,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: selected ? const [SakhiShadows.softSm] : null,
        ),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 34,
              height: 44,
              child: CustomPaint(
                painter: _DropletPainter(
                  fill: fill,
                  color: selected ? rose : SakhiColors.muted,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? SakhiColors.text : SakhiColors.muted,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Teardrop outline with a bottom-up fill at [fill] (0–1).
class _DropletPainter extends CustomPainter {
  _DropletPainter({required this.fill, required this.color});

  final double fill;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.60;
    final r = size.width * 0.34;

    final path = Path()
      ..moveTo(cx, size.height * 0.04)
      ..quadraticBezierTo(cx + r * 1.2, cy - r * 0.35, cx + r, cy + r * 0.3)
      ..quadraticBezierTo(cx + r * 0.95, cy + r * 1.25, cx, cy + r * 1.15)
      ..quadraticBezierTo(cx - r * 0.95, cy + r * 1.25, cx - r, cy + r * 0.3)
      ..quadraticBezierTo(cx - r * 1.2, cy - r * 0.35, cx, size.height * 0.04)
      ..close();

    // Fill from the bottom.
    final fillHeight = size.height * fill.clamp(0.0, 1.0);
    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(0, size.height - fillHeight, size.width, fillHeight),
    );
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.85));
    canvas.restore();

    // Outline on top.
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 1.8
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _DropletPainter old) =>
      old.fill != fill || old.color != color;
}

/// Mood selector: icon face + word label, 44px+ touch target.
class _MoodOption extends StatelessWidget {
  const _MoodOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 60,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected
                    ? SakhiColors.primaryTint
                    : SakhiColors.background,
                border: Border.all(
                  color: selected ? SakhiColors.primary : SakhiColors.border,
                  width: selected ? 1.5 : 1,
                ),
                boxShadow: selected ? const [SakhiShadows.softSm] : null,
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: 26,
                color: selected ? SakhiColors.primary : SakhiColors.muted,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? SakhiColors.text : SakhiColors.muted,
                fontSize: 11,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
  }
}

/// 5-segment energy bar: tap a segment to set the level.
class _EnergyBar extends StatelessWidget {
  const _EnergyBar({required this.value, required this.onChanged});

  final int? value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var v = 1; v <= 5; v++) ...[
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(v),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 44,
                alignment: Alignment.center,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 14,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(7),
                    color: (value ?? 0) >= v
                        ? SakhiColors.primary
                        : SakhiColors.border,
                    boxShadow: (value ?? 0) >= v
                        ? [
                            BoxShadow(
                              color: SakhiColors.primary.withValues(alpha: 0.3),
                              blurRadius: 8,
                            ),
                          ]
                        : null,
                  ),
                ),
              ),
            ),
          ),
          if (v < 5) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

/// Sticky bottom save bar rendered above the nav bar.
class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.saving, required this.onSave});

  final bool saving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        color: SakhiColors.background,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: FilledButton(
            onPressed: saving ? null : onSave,
            child: saving
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Save log'),
          ),
        ),
      ),
    );
  }
}
