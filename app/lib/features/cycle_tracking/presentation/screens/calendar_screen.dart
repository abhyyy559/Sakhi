import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/daily_log_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/sakhi_nav_bar.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/symptom_chip.dart';

/// Premium month calendar: every day tinted by its phase, period days marked,
/// predicted next period outlined (dashed).
///
/// Tap a day to select it (detail card below); tap the already-selected day
/// to open the log for it.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  static const _weekdayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  late DateTime _focusedMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = ref.read(nowProvider);
    _focusedMonth = DateTime(now.year, now.month);
    _selectedDate = dateOnly(now);
  }

  String _queryDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void _onDayTap(DateTime day) {
    if (isSameDay(day, _selectedDate)) {
      context.push('/log?date=${_queryDate(day)}');
    } else {
      setState(() => _selectedDate = day);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cyclesAsync = ref.watch(cyclesStreamProvider);
    final today = dateOnly(ref.watch(nowProvider));

    return Scaffold(
      backgroundColor: SakhiColors.background,
      appBar: AppBar(
        title: Text('Calendar', style: sakhiSerif(size: 24)),
        backgroundColor: SakhiColors.background,
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart_outlined),
            tooltip: 'Insights',
            onPressed: () => context.go('/insights'),
          ),
        ],
      ),
      body: cyclesAsync.when(
        data: (cycles) {
          final sorted = List<Cycle>.from(cycles)
            ..sort((a, b) => a.startDate.compareTo(b.startDate));
          final periodCycles = sorted
              .map(
                (c) => PeriodCycle(
                  startDate: dateOnly(c.startDate),
                  endDate: c.endDate == null ? null : dateOnly(c.endDate!),
                ),
              )
              .toList();
          final predicted = predictedNextPeriod(
            periodCycles,
            from: ref.watch(nowProvider),
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              children: [
                Container(
                  decoration: sakhiCardDecoration(),
                  padding: const EdgeInsets.fromLTRB(8, 12, 8, 16),
                  child: Column(
                    children: [
                      _MonthHeader(
                        focusedMonth: _focusedMonth,
                        onPrevious: () => setState(
                          () => _focusedMonth = DateTime(
                            _focusedMonth.year,
                            _focusedMonth.month - 1,
                          ),
                        ),
                        onNext: () => setState(
                          () => _focusedMonth = DateTime(
                            _focusedMonth.year,
                            _focusedMonth.month + 1,
                          ),
                        ),
                        onToday: () => setState(() {
                          final now = ref.read(nowProvider);
                          _focusedMonth = DateTime(now.year, now.month);
                          _selectedDate = dateOnly(now);
                        }),
                      ),
                      const SizedBox(height: 12),
                      _WeekdayRow(labels: _weekdayLabels),
                      const SizedBox(height: 6),
                      _MonthGrid(
                        focusedMonth: _focusedMonth,
                        sortedCycles: sorted,
                        predictedStart: predicted,
                        selectedDate: _selectedDate,
                        today: today,
                        onDayTap: _onDayTap,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const _LegendRow(),
                const SizedBox(height: 16),
                _DaySummary(
                  date: _selectedDate,
                  sortedCycles: sorted,
                  onLogTap: () =>
                      context.push('/log?date=${_queryDate(_selectedDate)}'),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Could not load cycles: $e')),
      ),
      bottomNavigationBar: const SakhiNavBar(currentIndex: 1),
    );
  }
}

/// Latest cycle (by start) whose start is on or before [day], or null.
Cycle? _cycleForDay(List<Cycle> sortedAsc, DateTime day) {
  Cycle? result;
  for (final c in sortedAsc) {
    if (!dateOnly(c.startDate).isAfter(day)) {
      result = c;
    } else {
      break;
    }
  }
  return result;
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({
    required this.focusedMonth,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final DateTime focusedMonth;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left_rounded, size: 28),
          color: SakhiColors.text,
          onPressed: onPrevious,
          tooltip: 'Previous month',
          style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
        ),
        GestureDetector(
          onTap: onToday,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(formatMonth(focusedMonth), style: sakhiSerif(size: 21)),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right_rounded, size: 28),
          color: SakhiColors.text,
          onPressed: onNext,
          tooltip: 'Next month',
          style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
        ),
      ],
    );
  }
}

class _WeekdayRow extends StatelessWidget {
  const _WeekdayRow({required this.labels});

  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final label in labels)
          Expanded(
            child: Center(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: SakhiColors.muted,
                  fontSize: 12,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.focusedMonth,
    required this.sortedCycles,
    required this.predictedStart,
    required this.selectedDate,
    required this.today,
    required this.onDayTap,
  });

  final DateTime focusedMonth;
  final List<Cycle> sortedCycles;
  final DateTime predictedStart;
  final DateTime selectedDate;
  final DateTime today;
  final ValueChanged<DateTime> onDayTap;

  @override
  Widget build(BuildContext context) {
    final firstOfMonth = DateTime(focusedMonth.year, focusedMonth.month);
    // Monday-first offset: DateTime.weekday is Mon=1 … Sun=7.
    final leadingBlanks = firstOfMonth.weekday - 1;
    final daysInMonth = DateTime(
      focusedMonth.year,
      focusedMonth.month + 1,
      0,
    ).day;
    final predictedEnd = predictedStart.add(const Duration(days: 5));

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
      ),
      itemCount: leadingBlanks + daysInMonth,
      itemBuilder: (context, index) {
        if (index < leadingBlanks) return const SizedBox.shrink();
        final dayNum = index - leadingBlanks + 1;
        final day = DateTime(focusedMonth.year, focusedMonth.month, dayNum);

        final cycle = _cycleForDay(sortedCycles, day);
        final phase = cycle == null
            ? null
            : phaseForDay(cycleStart: dateOnly(cycle.startDate), date: day);
        final isPeriodDay = phase == CyclePhase.menstrual;
        final isPredicted =
            !day.isBefore(predictedStart) &&
            day.isBefore(predictedEnd) &&
            !isPeriodDay;
        final isToday = isSameDay(day, today);
        final isSelected = isSameDay(day, selectedDate);

        final bg = isSelected
            ? SakhiColors.primary
            : phase == null
            ? Colors.transparent
            : phase.color.withValues(alpha: 0.16);
        final textColor = isSelected
            ? Colors.white
            : phase == null
            ? SakhiColors.muted.withValues(alpha: 0.6)
            : SakhiColors.text;

        Widget cell = AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border: isToday && !isSelected
                ? Border.all(color: SakhiColors.primary, width: 1.8)
                : null,
            boxShadow: isSelected ? const [SakhiShadows.softSm] : null,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                '$dayNum',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: textColor,
                  fontWeight: isToday || isSelected
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
              if (isPeriodDay && !isSelected)
                Positioned(
                  bottom: 6,
                  child: Container(
                    width: 16,
                    height: 4,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      color: CyclePhase.menstrual.color,
                    ),
                  ),
                ),
            ],
          ),
        );

        if (isPredicted) {
          cell = CustomPaint(
            foregroundPainter: _DashedOutlinePainter(
              color: CyclePhase.menstrual.color.withValues(alpha: 0.75),
            ),
            child: cell,
          );
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onDayTap(day),
          child: cell,
        );
      },
    );
  }
}

/// Dashed rounded-rectangle outline, used for predicted period days.
class _DashedOutlinePainter extends CustomPainter {
  _DashedOutlinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          const Offset(2, 2) & Size(size.width - 4, size.height - 4),
          const Radius.circular(14),
        ),
      );
    const dash = 4.0;
    const gap = 3.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final length = min(dash, metric.length - distance);
        canvas.drawPath(metric.extractPath(distance, distance + length), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedOutlinePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _LegendRow extends StatelessWidget {
  const _LegendRow();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: sakhiCardDecoration(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Wrap(
        spacing: 14,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          for (final phase in CyclePhase.values)
            _LegendItem(
              phase: phase,
              dotColor: phase.color,
              label: phase.displayName,
            ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: CyclePhase.menstrual.color.withValues(alpha: 0.75),
                    width: 1.5,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Text(
                'Predicted',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: SakhiColors.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.phase,
    required this.dotColor,
    required this.label,
  });

  final CyclePhase phase;
  final Color dotColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    // Tapping a phase opens its hormone education card.
    return Semantics(
      button: true,
      label: 'Learn about ${phase.displayName} phase hormones',
      child: GestureDetector(
        onTap: () => context.push('/hormones?phase=${phase.name}'),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dotColor,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: SakhiColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Detail card for the selected day: phase, logged wellness + symptoms,
/// and a shortcut into the log screen.
class _DaySummary extends ConsumerWidget {
  const _DaySummary({
    required this.date,
    required this.sortedCycles,
    required this.onLogTap,
  });

  final DateTime date;
  final List<Cycle> sortedCycles;
  final VoidCallback onLogTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cycle = _cycleForDay(sortedCycles, date);
    final phase = cycle == null
        ? null
        : phaseForDay(cycleStart: dateOnly(cycle.startDate), date: date);
    final dayNum = cycle == null
        ? null
        : daysBetween(cycle.startDate, date) + 1;

    final logAsync = ref.watch(dailyLogStreamProvider(date));

    return Container(
      decoration: sakhiCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(formatDay(date), style: sakhiSerif(size: 19)),
              ),
              if (phase != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: phase.color.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: phase.color.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    dayNum != null
                        ? 'Day $dayNum · ${phase.displayName}'
                        : phase.displayName,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: SakhiColors.text,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          logAsync.when(
            data: (log) {
              if (log == null) {
                return Text(
                  'Nothing logged this day yet.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: SakhiColors.muted,
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _WellnessRow(log: log),
                  const SizedBox(height: 12),
                  _SymptomSummary(logId: log.id),
                ],
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onLogTap,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Log this day'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact mood / energy / sleep summary for a logged day.
class _WellnessRow extends StatelessWidget {
  const _WellnessRow({required this.log});

  final DailyLog log;

  @override
  Widget build(BuildContext context) {
    const moodLabels = ['', 'Very low', 'Low', 'Okay', 'Good', 'Radiant'];
    final items = <(IconData, String)>[];
    if (log.mood != null) {
      items.add((
        Icons.sentiment_satisfied_outlined,
        moodLabels[log.mood!.clamp(1, 5)],
      ));
    }
    if (log.energy != null) {
      items.add((Icons.bolt_outlined, 'Energy ${log.energy}/5'));
    }
    if (log.sleepHours != null) {
      items.add((
        Icons.bedtime_outlined,
        '${log.sleepHours!.toStringAsFixed(1)} hrs sleep',
      ));
    }
    if (items.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (icon, label) in items)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: SakhiColors.background,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: SakhiColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: SakhiColors.primary),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SymptomSummary extends ConsumerWidget {
  const _SymptomSummary({required this.logId});

  final int logId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final symptomsAsync = ref.watch(symptomsStreamProvider(logId));
    return symptomsAsync.when(
      data: (symptoms) {
        if (symptoms.isEmpty) {
          return Text(
            'No symptoms logged.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: SakhiColors.muted,
            ),
          );
        }
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in symptoms)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: SakhiColors.primaryTint,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: SakhiColors.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  canonicalSymptoms[s.symptomType] ?? s.symptomType,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: SakhiColors.text,
                  ),
                ),
              ),
          ],
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}
