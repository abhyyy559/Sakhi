import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/notifications/reminder_providers.dart';
import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/daily_log_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_math.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/custom_symptoms.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/sakhi_nav_bar.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/symptom_chip.dart';
import 'package:sakhi/features/health_connect/presentation/widgets/health_connect_context_card.dart';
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
  bool _loading = true;
  bool _loadFailed = false;
  int _loadVersion = 0;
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

  @override
  void didUpdateWidget(LogPeriodScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!isSameDay(oldWidget.date, widget.date)) {
      _flowIntensity = null;
      _seedFromDatabase();
    }
  }

  Future<void> _seedFromDatabase() async {
    final version = ++_loadVersion;
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final entry = await ref
          .read(dailyLogRepositoryProvider)
          .readEntry(widget.date);
      if (!mounted || version != _loadVersion) return;
      setState(() {
        _mood = entry.log?.mood;
        _energy = entry.log?.energy;
        _sleepHours = entry.log?.sleepHours;
        _notesController.text = entry.log?.notes ?? '';
        _symptoms
          ..clear()
          ..addEntries(
            entry.symptoms.map((s) => MapEntry(s.symptomType, s.severity)),
          );
        _loading = false;
      });
    } catch (_) {
      if (!mounted || version != _loadVersion) return;
      setState(() {
        _loadFailed = true;
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    if (_saving || _loading || _loadFailed) return;
    final version = _loadVersion;
    setState(() => _saving = true);
    try {
      final repo = ref.read(dailyLogRepositoryProvider);
      final notes = _notesController.text.trim();
      // A dated check-in can be planned ahead; period starts cannot.
      final now = dateOnly(ref.read(nowProvider));
      final date = dateOnly(widget.date); // future days are loggable
      await repo.upsertLog(
        date,
        mood: _mood,
        energy: _energy,
        sleepHours: _sleepHours,
        notes: notes.isEmpty ? null : notes,
        symptoms: _symptoms,
      );

      if (!mounted || version != _loadVersion) return;
      // Checked in for today: today's log nudge has done its job.
      if (isSameDay(date, now)) {
        try {
          await ref
              .read(notificationServiceProvider)
              .cancelTodaysLogNudges(now);
        } catch (_) {}
      }

      if (!mounted || version != _loadVersion) return;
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
      // Saving stamps the page, then tears it off — our signature motion.
      await SakhiRewards.play(context, Reward.logSaved);
      if (!mounted) return;
      if (version == _loadVersion && context.canPop()) context.pop();
    } catch (_) {
      if (!mounted || version != _loadVersion) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Couldn't save this entry. Your edits are still here. Try again.",
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _logPeriodStart() async {
    try {
      // A period cannot start in the future. Never clamp silently: that used
      // to start a new cycle *today* when the user was viewing a future day,
      // resetting Home to "Day 1" behind their back.
      final now = dateOnly(ref.read(nowProvider));
      final date = dateOnly(widget.date);
      if (date.isAfter(now)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'A period can only start today or earlier. Future dates are '
              'for check-ins only.',
            ),
          ),
        );
        return;
      }

      // The repository rejects duplicates, future dates and starts within
      // ten days of an existing log with a user-safe message.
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
    } on CycleLogException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not log this period. Try again.')),
      );
    }
  }

  /// Removes the selected period log after an explicit confirmation, so a
  /// mistyped or duplicate start can be corrected without wiping the app.
  Future<void> _deletePeriod(Cycle cycle) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _paper(dialogContext),
        title: const Text('Delete this period log?'),
        content: Text(
          'Removes the period start on '
          '${DateFormat('MMM d, y').format(cycle.startDate)}. '
          'Your daily check-ins stay.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Delete',
              style: TextStyle(color: CyclePhase.menstrual.color),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(cycleRepositoryProvider).deleteCycle(cycle.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Text('Period log deleted.'),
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
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not delete this period. Try again.'),
        ),
      );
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
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not save the period end. Check the date and try again.',
          ),
        ),
      );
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

  /// Ask for a symptom name and add it to the user's own choices.
  Future<void> _showAddSymptomDialog() async {
    var label = '';
    var busy = false;
    String? error;
    final added = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          Future<void> save() async {
            if (busy) return;
            setDialogState(() => busy = true);
            try {
              final saved = await CustomSymptoms.add(label);
              if (!context.mounted) return;
              if (saved) {
                Navigator.of(context).pop(true);
              } else {
                setDialogState(() {
                  busy = false;
                  error =
                      'Enter a different symptom name (up to 30 characters).';
                });
              }
            } catch (_) {
              if (!context.mounted) return;
              setDialogState(() {
                busy = false;
                error = "Couldn't save this symptom. Try again.";
              });
            }
          }

          return AlertDialog(
            backgroundColor: _paper(context),
            title: Text(
              'Add your own symptom',
              style: TextStyle(color: _ink(context)),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Name it the way you would say it. It joins your log '
                  'choices and stays on this phone.',
                  style: TextStyle(fontSize: 13, color: _muted(context)),
                ),
                const SizedBox(height: 12),
                TextField(
                  autofocus: true,
                  maxLength: 30,
                  enabled: !busy,
                  decoration: InputDecoration(
                    labelText: 'Symptom name',
                    errorText: error,
                  ),
                  onChanged: (value) => label = value,
                  onSubmitted: (_) => save(),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Redesign.rose),
                onPressed: busy ? null : save,
                child: const Text('Add symptom'),
              ),
            ],
          );
        },
      ),
    );
    if (added == true && mounted) setState(() {});
  }

  /// Long-press on a custom chip: confirm removal from the choices. Days
  /// already logged keep the symptom; it just leaves future log screens.
  Future<void> _confirmRemoveCustom(String key, String label) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _paper(context),
        title: Text(
          'Remove \u201c$label\u201d?',
          style: TextStyle(color: _ink(context)),
        ),
        content: Text(
          'It disappears from your symptom choices. Days you already '
          'logged keep it.',
          style: TextStyle(fontSize: 13, color: _muted(context)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Redesign.roseDark),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await CustomSymptoms.remove(key);
        if (mounted) setState(() {});
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Couldn't remove this symptom. Try again."),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = dateOnly(ref.watch(nowProvider));
    if (_loading || _loadFailed) {
      return Scaffold(
        body: Center(
          child: _loading
              ? const CircularProgressIndicator()
              : TextButton(
                  onPressed: _seedFromDatabase,
                  child: const Text("Couldn't open this entry. Tap to retry."),
                ),
        ),
        bottomNavigationBar: const SakhiNavBar(currentIndex: 2),
      );
    }
    return AbsorbPointer(absorbing: _saving, child: _form(today));
  }

  Widget _form(DateTime today) {
    final context = this.context;
    return Scaffold(
      backgroundColor: _paper(context),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 132),
          children: [
            _DateHeader(date: widget.date),
            const SizedBox(height: 22),
            _PeriodSection(
              date: widget.date,
              flowIntensity: _flowIntensity,
              onFlowSelected: (v) => setState(() => _flowIntensity = v),
              onLogStart: _logPeriodStart,
              onEnd: _endPeriod,
              onDelete: _deletePeriod,
            ),
            const SizedBox(height: 8),
            _SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _SectionLabel('Mood'),
                      Text(
                        _mood == null
                            ? 'Not logged'
                            : _moodOptions[_mood! - 1].$3,
                        style: serifDisplay(22, color: _ink(context)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final (value, icon, label) in _moodOptions)
                        _MoodOption(
                          value: value,
                          icon: icon,
                          label: label,
                          selected: _mood == value,
                          onTap: () => setState(
                            () => _mood = _mood == value ? null : value,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            _SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _SectionLabel('Energy'),
                      Text(
                        _energy == null
                            ? 'Not logged'
                            : const [
                                '',
                                'Depleted',
                                'Low',
                                'Steady',
                                'High',
                                'Wired',
                              ][_energy!],
                        style: serifDisplay(22, color: _ink(context)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _EnergyBar(
                    value: _energy,
                    onChanged: (v) =>
                        setState(() => _energy = _energy == v ? null : v),
                  ),
                ],
              ),
            ),
            _SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _SectionLabel('Sleep'),
                      Text(
                        _sleepHours == null
                            ? 'Not logged'
                            : '${_sleepHours!.toStringAsFixed(1)} h',
                        style: serifDisplay(
                          _sleepHours == null ? 22 : 38,
                          color: _ink(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: Redesign.lavender,
                      inactiveTrackColor: Redesign.hairline,
                      thumbColor: Redesign.lavender,
                      overlayColor: Redesign.lavender.withValues(alpha: 0.14),
                      trackHeight: 6,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 12,
                      ),
                    ),
                    child: Slider(
                      value: _sleepHours ?? 7,
                      min: 0,
                      max: 24,
                      divisions: 48,
                      label: '${(_sleepHours ?? 7).toStringAsFixed(1)} h',
                      onChanged: (v) => setState(() => _sleepHours = v),
                    ),
                  ),
                  if (_sleepHours != null)
                    TextButton(
                      onPressed: () => setState(() => _sleepHours = null),
                      child: const Text('Clear sleep'),
                    ),
                ],
              ),
            ),
            // Imported Health Connect context for today only: steps, last
            // night's sleep, water, workouts — display-only, labeled by
            // source, never written into the log. Renders nothing when
            // there is no imported data.
            if (isSameDay(widget.date, today)) ...[
              const SizedBox(height: 8),
              HealthConnectContextCard(day: widget.date),
            ],
            _SoftCard(
              child: Consumer(
                builder: (context, ref, _) {
                  // Phase tint for the chips, derived from the day's phase when
                  // a cycle is known; falls back to blush rose.
                  final cycle = _displayCycleOn(
                    ref.watch(cyclesStreamProvider).value,
                    widget.date,
                  );
                  final accent = _phaseAccentFor(cycle, widget.date);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SectionLabel('Symptoms'),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final entry in canonicalSymptoms.entries)
                            _SymptomChip(
                              label: entry.value,
                              selected: _symptoms.containsKey(entry.key),
                              severity: _symptoms[entry.key] ?? 1,
                              accent: accent,
                              onTap: () => _toggleSymptom(entry.key),
                              onSeverityTap: _symptoms.containsKey(entry.key)
                                  ? (level) => setState(
                                      () => _symptoms[entry.key] = level,
                                    )
                                  : null,
                            ),
                          // The user's own symptoms, after the canonical
                          // twelve. Long-press removes a custom choice.
                          for (final custom in CustomSymptoms.items)
                            GestureDetector(
                              onLongPress: () =>
                                  _confirmRemoveCustom(custom.$1, custom.$2),
                              child: _SymptomChip(
                                label: custom.$2,
                                selected: _symptoms.containsKey(custom.$1),
                                severity: _symptoms[custom.$1] ?? 1,
                                accent: accent,
                                onTap: () => _toggleSymptom(custom.$1),
                                onSeverityTap: _symptoms.containsKey(custom.$1)
                                    ? (level) => setState(
                                        () => _symptoms[custom.$1] = level,
                                      )
                                    : null,
                              ),
                            ),
                          _AddSymptomChip(
                            accent: accent,
                            onTap: _showAddSymptomDialog,
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
            _SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionLabel('Notes'),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _notesController,
                    maxLines: 4,
                    minLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Anything else worth remembering…',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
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
        periodLengthDays: periodLengthForSpan(
          PeriodSpan(start: cycle.startDate, end: cycle.endDate),
        ),
      ).color;
    }
    return SakhiColors.primary;
  }
}

Cycle? _displayCycleOn(List<Cycle>? cycles, DateTime day) =>
    collapseCycleEpisodes(
      cycles?.where((c) => daysBetween(c.startDate, day) >= 0) ??
          const <Cycle>[],
      (c) => c.startDate,
    ).lastOrNull;

/// Serif "Log" title + date pill + preserved phase context and calendar link.
class _DateHeader extends ConsumerWidget {
  const _DateHeader({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cycle = _displayCycleOn(ref.watch(cyclesStreamProvider).value, date);
    final today = dateOnly(ref.watch(nowProvider));
    CyclePhase? phase;
    int? dayNum;
    if (cycle != null && !dateOnly(date).isBefore(dateOnly(cycle.startDate))) {
      dayNum = daysBetween(cycle.startDate, date) + 1;
      phase = phaseForDay(
        cycleStart: dateOnly(cycle.startDate),
        date: dateOnly(date),
        periodLengthDays: periodLengthForSpan(
          PeriodSpan(start: cycle.startDate, end: cycle.endDate),
        ),
      );
    }

    final pillLabel = isSameDay(date, today)
        ? 'Today, ${DateFormat('d MMM').format(date)}'
        : DateFormat('EEE, d MMM').format(date);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: SakhiDisplay('Log', size: 44, color: _ink(context))),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SakhiDatePill(label: pillLabel),
                const SizedBox(width: 6),
                Semantics(
                  button: true,
                  child: PopOnTap(
                    onTap: () => context.go('/calendar'),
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
                        Icons.calendar_month_outlined,
                        size: 20,
                        color: phase?.color ?? Redesign.rose,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (phase != null)
              Text(
                'Day $dayNum · ${phase.displayName} phase',
                style: TextStyle(fontSize: 13, color: _muted(context)),
              )
            else
              Text(
                'No cycle data for this day yet',
                style: TextStyle(fontSize: 13, color: _muted(context)),
              ),
          ],
        ),
      ],
    );
  }
}

/// Airy section: hairline separators instead of boxed cards.
class _SoftCard extends StatelessWidget {
  const _SoftCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Redesign.hairline)),
      ),
      child: child,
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
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: _muted(context),
      ),
    );
  }
}

/// Period controls for the cycle covering the selected calendar day.
class _PeriodSection extends ConsumerWidget {
  const _PeriodSection({
    required this.date,
    required this.flowIntensity,
    required this.onFlowSelected,
    required this.onLogStart,
    required this.onEnd,
    required this.onDelete,
  });

  final DateTime date;
  final int? flowIntensity;
  final ValueChanged<int?> onFlowSelected;
  final VoidCallback onLogStart;
  final Future<void> Function(Cycle cycle) onEnd;
  final Future<void> Function(Cycle cycle) onDelete;

  static const _flows = [
    ('Spotting', 0.25),
    ('Light', 0.5),
    ('Medium', 0.75),
    ('Heavy', 1.0),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = dateOnly(ref.watch(nowProvider));
    // Future days are for check-ins only. Offering "Log period start" here
    // would either be rejected or (worse, as it used to) silently start a
    // cycle today and reset Home to Day 1.
    if (dateOnly(date).isAfter(today)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.event_available_rounded,
                size: 18,
                color: Redesign.rose,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Future date — check-in only',
                  style: TextStyle(fontSize: 15, color: _ink(context)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'You can log mood, symptoms and notes for this day. A period can '
            'only start today or earlier, so start/end controls stay hidden '
            'here. Today is ${DateFormat('MMM d').format(today)}.',
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: _muted(context),
            ),
          ),
        ],
      );
    }

    final cyclesAsync = ref.watch(cyclesStreamProvider);
    return cyclesAsync.when(
      data: (cycles) {
        // Raw starts remain individually correctable, including legacy
        // duplicates hidden by the phase display. Never edit a later period
        // from a historical day.
        final cycle = cycles
            .where((c) => !dateOnly(c.startDate).isAfter(dateOnly(date)))
            .firstOrNull;
        final active = cycle != null && cycle.endDate == null;
        if (active) {
          final canStartAnother =
              daysBetween(cycle.startDate, date) >= minPeriodStartGapDays;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Redesign.rose,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'In progress since ${DateFormat('MMM d').format(cycle.startDate)}',
                      style: TextStyle(fontSize: 15, color: _ink(context)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Redesign.rose,
                    side: BorderSide(color: Redesign.hairline),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  onPressed: () => onEnd(cycle),
                  child: const Text('End period'),
                ),
              ),
              if (canStartAnother)
                TextButton(
                  onPressed: onLogStart,
                  child: const Text('Log period start'),
                ),
              if (isSameDay(date, cycle.startDate))
                Align(
                  alignment: Alignment.centerLeft,
                  child: _DeletePeriodButton(onPressed: () => onDelete(cycle)),
                ),
            ],
          );
        }
        final endedCycle = cycle != null && isSameDay(cycle.startDate, date)
            ? cycle
            : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isSameDay(date, today)
                  ? 'Did your period start today?'
                  : 'Did your period start on '
                        '${DateFormat('MMM d').format(date)}?',
              style: TextStyle(fontSize: 15, color: _muted(context)),
            ),
            const SizedBox(height: 18),
            _SectionLabel('Flow'),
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
            SakhiPrimaryButton(
              label: 'Log period start',
              color: CyclePhase.menstrual.color,
              onPressed: onLogStart,
            ),
            if (endedCycle != null)
              Align(
                alignment: Alignment.centerLeft,
                child: _DeletePeriodButton(
                  onPressed: () => onDelete(endedCycle),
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
      error: (_, _) => Center(
        child: TextButton(
          onPressed: () => ref.invalidate(cyclesStreamProvider),
          child: const Text('Could not load periods. Try again'),
        ),
      ),
    );
  }
}

/// Quiet destructive action for the selected period start, not the day's
/// check-in. Styled as a link so it never competes with "Log period start".
class _DeletePeriodButton extends StatelessWidget {
  const _DeletePeriodButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.delete_outline_rounded, size: 18),
      label: const Text('Delete this period log'),
      style: TextButton.styleFrom(
        foregroundColor: _muted(context),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      ),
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
    final rose = Redesign.rose;
    return PopOnTap(
      onTap: onTap,
      child: AnimatedContainer(
        duration: SakhiMotion.quick,
        constraints: const BoxConstraints(minHeight: 100),
        decoration: BoxDecoration(
          color: selected ? rose.withValues(alpha: 0.08) : _paper(context),
          borderRadius: BorderRadius.circular(Redesign.radius),
          border: Border.all(
            color: selected ? rose : Redesign.hairline,
            width: selected ? 1.6 : 1,
          ),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 32,
              height: 42,
              child: CustomPaint(
                painter: _DropletPainter(
                  fill: fill,
                  color: selected ? rose : _muted(context),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? _ink(context) : _muted(context),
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

/// Mood selector: five ring-progress chips (0…100% by value), tappable.
class _MoodOption extends StatelessWidget {
  const _MoodOption({
    required this.value,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final int value;
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$label mood',
      child: PopOnTap(
        onTap: onTap,
        child: SizedBox(
          width: 58,
          height: 62,
          child: CustomPaint(
            painter: _MoodRingPainter(
              fraction: value / 5,
              color: Redesign.rose,
              track: Redesign.hairline,
              selected: selected,
              outline: _ink(context),
            ),
            child: Center(
              child: AnimatedOpacity(
                duration: SakhiMotion.quick,
                opacity: selected ? 1 : 0.55,
                child: Icon(icon, size: 22, color: Redesign.rose),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Circular progress track + arc, with an outer ring on the selected chip.
class _MoodRingPainter extends CustomPainter {
  _MoodRingPainter({
    required this.fraction,
    required this.color,
    required this.track,
    required this.selected,
    required this.outline,
  });

  final double fraction;
  final Color color, track, outline;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = math.min(size.width, size.height) / 2 - (selected ? 5 : 3);
    if (selected) {
      canvas.drawCircle(
        c,
        r + 4,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..color = outline,
      );
    }
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    canvas.drawCircle(c, r, base..color = track);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * fraction.clamp(0.0, 1.0),
      false,
      base
        ..color = color
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _MoodRingPainter old) =>
      old.fraction != fraction ||
      old.color != color ||
      old.selected != selected ||
      old.outline != outline;
}

/// 5 rounded bars: tap a bar to set the level.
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
            child: PopOnTap(
              onTap: () => onChanged(v),
              child: Semantics(
                button: true,
                selected: value == v,
                label: 'Energy level $v of 5',
                child: AnimatedContainer(
                  duration: SakhiMotion.quick,
                  height: 26,
                  decoration: BoxDecoration(
                    color: (value ?? 0) >= v
                        ? Redesign.coral
                        : (value == v
                              ? Redesign.coral.withValues(alpha: 0.18)
                              : Redesign.hairline.withValues(alpha: 0.55)),
                    borderRadius: BorderRadius.circular(13),
                    border: value == v
                        ? Border.all(color: _ink(context), width: 1.8)
                        : null,
                  ),
                ),
              ),
            ),
          ),
          if (v < 5) const SizedBox(width: 10),
        ],
      ],
    );
  }
}

/// Idle-style pill that opens the "add your own symptom" dialog.
class _AddSymptomChip extends StatelessWidget {
  const _AddSymptomChip({required this.accent, required this.onTap});

  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add your own symptom',
      child: PopOnTap(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: _isDark(context) ? Redesign.nightCard : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Redesign.hairline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: 16, color: accent),
              const SizedBox(width: 6),
              Text(
                'Add your own',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: _muted(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Outlined symptom chip with small severity dots — same tap contract as
/// [SymptomChip]: body toggles, individual dots set intensity.
class _SymptomChip extends StatelessWidget {
  const _SymptomChip({
    required this.label,
    required this.selected,
    required this.severity,
    required this.accent,
    required this.onTap,
    this.onSeverityTap,
  }) : assert(severity >= 1 && severity <= 4);

  final String label;
  final bool selected;
  final int severity;
  final Color accent;
  final VoidCallback onTap;
  final ValueChanged<int>? onSeverityTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: selected ? '$label, severity $severity' : label,
      child: PopOnTap(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: _isDark(context) ? 0.18 : 0.08)
                : (_isDark(context) ? Redesign.nightCard : Colors.white),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? accent : Redesign.hairline,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: _ink(context),
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(4, (i) {
                    final level = i + 1;
                    final filled = level <= severity;
                    final dot = AnimatedContainer(
                      duration: SakhiMotion.quick,
                      width: filled ? 8 : 7,
                      height: filled ? 8 : 7,
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled
                            ? accent
                            : Redesign.hairline.withValues(alpha: 0.9),
                      ),
                    );
                    if (onSeverityTap == null) return dot;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSeverityTap!(level),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: dot,
                      ),
                    );
                  }),
                ),
              ],
            ],
          ),
        ),
      ),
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
        color: _paper(context),
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 14),
        child: SizedBox(
          width: double.infinity,
          height: 58,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Redesign.rose,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              textStyle: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
            ),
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
                : const Text('Save entry'),
          ),
        ),
      ),
    );
  }
}
