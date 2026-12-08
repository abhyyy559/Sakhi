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
import 'package:sakhi/features/cycle_tracking/data/repositories/daily_log_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_math.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/reminder_schedule.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/home_providers.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/hormone_cycle_chart.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/sakhi_nav_bar.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/custom_symptoms.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/symptom_chip.dart';
import 'package:sakhi/features/settings/health_context.dart';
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
      backgroundColor: _paper(context),
      body: SafeArea(
        child: cyclesAsync.when(
          data: (cycles) {
            final sorted = List<Cycle>.from(cycles)
              ..sort((a, b) => a.startDate.compareTo(b.startDate));
            // Starts logged less than ten days apart are one bleeding episode.
            // Using every raw start reset the phase to "day 1" mid-period and
            // painted a ten-day menstrual smear (seen with a 6-day gap).
            final displayCycles = _displayCycles(sorted);
            final periodCycles = displayCycles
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

            final selectedDay = _selectedDate;
            final covering = _cycleForDay(displayCycles, selectedDay);
            CyclePhase? phase;
            int? dayNum;
            if (covering != null) {
              phase = phaseForDay(
                cycleStart: dateOnly(covering.startDate),
                date: selectedDay,
                periodLengthDays: periodLengthForSpan(
                  PeriodSpan(start: covering.startDate, end: covering.endDate),
                ),
              );
              dayNum = daysBetween(covering.startDate, selectedDay) + 1;
            }
            final avgLength = ref.watch(averageCycleLengthValueProvider);
            final pregnant = ref.watch(healthContextProvider).pregnant;
            final fertile = displayCycles.isEmpty || pregnant
                ? null
                : predictedFertileWindow(
                    periodStart: displayCycles.last.startDate,
                    cycleLength: avgLength,
                  );

            return ListView(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
              children: [
                _CalendarHero(
                  date: selectedDay,
                  phase: phase,
                  dayNum: dayNum,
                  cycleLength: avgLength,
                  fertileStart: fertile?.start,
                  fertileEnd: fertile?.end,
                ),
                const SizedBox(height: 22),
                Container(
                  decoration: _isDark(context)
                      ? Redesign.darkCard
                      : Redesign.card,
                  padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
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
                      const SizedBox(height: 10),
                      _WeekdayRow(labels: _weekdayLabels),
                      const SizedBox(height: 4),
                      _MonthGrid(
                        focusedMonth: _focusedMonth,
                        sortedCycles: displayCycles,
                        predictedStart: predicted,
                        selectedDate: _selectedDate,
                        today: today,
                        showPredictions: !pregnant,
                        onDayTap: _onDayTap,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _LegendRow(showPredictions: !pregnant),
                const SizedBox(height: 18),
                _DaySummary(
                  date: _selectedDate,
                  sortedCycles: displayCycles,
                  onLogTap: () =>
                      context.push('/log?date=${_queryDate(_selectedDate)}'),
                  isToday: isSameDay(_selectedDate, today),
                ),
                const SizedBox(height: 22),
                HormoneCycleChart(
                  day: dayNum,
                  phase: phase,
                  showRoles: false,
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Could not load cycles: $e')),
        ),
      ),
      bottomNavigationBar: const SakhiNavBar(currentIndex: 1),
    );
  }
}

/// One row per bleeding episode: a start less than [minPeriodStartGapDays]
/// after the previous kept start is the same period (or a mistyped date), so
/// it must not reset the phase to day 1 mid-period.
List<Cycle> _displayCycles(List<Cycle> sortedAsc) {
  final result = <Cycle>[];
  for (final cycle in sortedAsc) {
    if (result.isEmpty ||
        daysBetween(result.last.startDate, cycle.startDate) >=
            minPeriodStartGapDays) {
      result.add(cycle);
    }
  }
  return result;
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

/// Phase-tinted hero: giant day number, flower accent, day-of-cycle, and a
/// bold serif heading derived from the same prediction engines as reminders.
class _CalendarHero extends StatelessWidget {
  const _CalendarHero({
    required this.date,
    required this.phase,
    required this.dayNum,
    required this.cycleLength,
    required this.fertileStart,
    required this.fertileEnd,
  });

  final DateTime date;
  final CyclePhase? phase;
  final int? dayNum;
  final int cycleLength;
  final DateTime? fertileStart;
  final DateTime? fertileEnd;

  @override
  Widget build(BuildContext context) {
    if (phase == null) return const SizedBox.shrink();
    final accent = phase!.color;
    final fertileOpen =
        fertileStart != null &&
        fertileEnd != null &&
        !dateOnly(date).isBefore(dateOnly(fertileStart!)) &&
        !dateOnly(date).isAfter(dateOnly(fertileEnd!));

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _isDark(context) ? Redesign.nightCard : Redesign.mintSurface,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(48)),
      ),
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 26),
      child: Container(
        decoration: Redesign.phaseSurface(accent),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: SakhiDisplay(
                    '${date.day}',
                    size: 112,
                    color: _ink(context),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _PhaseFlower(color: accent),
                    const SizedBox(height: 10),
                    Text(
                      DateFormat('EEEE').format(date),
                      style: serifDisplay(24, color: _ink(context)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      phase!.displayName,
                      style: TextStyle(fontSize: 15, color: _muted(context)),
                    ),
                    if (dayNum case final day?)
                      Text(
                        day > cycleLength
                            ? 'Day $day · ${day - cycleLength} '
                                  'day${day - cycleLength == 1 ? '' : 's'} late'
                            : 'Day $day of $cycleLength',
                        style: TextStyle(fontSize: 14, color: _muted(context)),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              fertileOpen
                  ? 'Your fertile window is open.'
                  : _phaseHeading(phase!),
              style: serifDisplay(
                26,
                color: _ink(context),
              ).copyWith(height: 1.18),
            ),
            const SizedBox(height: 10),
            SakhiUpcomingRow(
              label: 'Fertile window',
              when: _relative(date, fertileStart, fertileEnd),
              color: CyclePhase.ovulatory.color,
            ),
            SakhiUpcomingRow(
              label: 'Next period',
              when: _relative(
                date,
                null,
                null,
                fallback: _nextPeriodWhen(date, cycleLength, dayNum),
              ),
              color: CyclePhase.menstrual.color,
              border: false,
            ),
          ],
        ),
      ),
    );
  }

  String _phaseHeading(CyclePhase p) {
    switch (p) {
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

  String _relative(
    DateTime from,
    DateTime? start,
    DateTime? end, {
    String? fallback,
  }) {
    if (start == null || end == null) return fallback ?? '—';
    final a = dateOnly(start);
    final b = dateOnly(end);
    final d = dateOnly(from);
    if (!d.isBefore(a) && !d.isAfter(b)) return 'now';
    final target = d.isBefore(a) ? a : b;
    final days = daysBetween(d, target).abs();
    return days == 0 ? 'now' : 'in $days day${days == 1 ? '' : 's'}';
  }

  /// Rough next-period countdown from the day-of-cycle and cycle length,
  /// used only when the predictor has no window for this date.
  String _nextPeriodWhen(DateTime from, int length, int? dayNum) {
    if (dayNum == null) return '—';
    final remaining = length - dayNum;
    if (remaining <= 0) return 'any day now';
    return 'in $remaining day${remaining == 1 ? '' : 's'}';
  }
}

/// Six-petal phase flower used as the calendar hero accent.
class _PhaseFlower extends StatelessWidget {
  const _PhaseFlower({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 58,
      height: 58,
      child: CustomPaint(painter: _FlowerPainter(color)),
    );
  }
}

class _FlowerPainter extends CustomPainter {
  _FlowerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width * 0.19;
    final orbit = size.width * 0.27;
    final petal = Paint()..color = color.withValues(alpha: 0.85);
    for (var i = 0; i < 6; i++) {
      final a = -math.pi / 2 + i * math.pi / 3;
      canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * orbit, r, petal);
    }
    canvas.drawCircle(c, r * 0.82, Paint()..color = Redesign.coral);
  }

  @override
  bool shouldRepaint(covariant _FlowerPainter old) => old.color != color;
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
        Semantics(
          button: true,
          label: 'Previous month',
          child: PopOnTap(
            onTap: onPrevious,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Redesign.hairline),
              ),
              child: Icon(
                Icons.chevron_left_rounded,
                size: 24,
                color: _muted(context),
              ),
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: Semantics(
              button: true,
              label: 'Today',
              child: PopOnTap(
                onTap: onToday,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    SakhiDisplay(
                      DateFormat('MMMM').format(focusedMonth),
                      size: 34,
                      color: _ink(context),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${focusedMonth.year}',
                      style: TextStyle(fontSize: 17, color: _muted(context)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Semantics(
          button: true,
          label: 'Next month',
          child: PopOnTap(
            onTap: onNext,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Redesign.hairline),
              ),
              child: Icon(
                Icons.chevron_right_rounded,
                size: 24,
                color: _muted(context),
              ),
            ),
          ),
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
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _muted(context),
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
    required this.showPredictions,
    required this.onDayTap,
  });

  final DateTime focusedMonth;
  final List<Cycle> sortedCycles;
  final DateTime predictedStart;
  final DateTime selectedDate;
  final DateTime today;
  final bool showPredictions;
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
            : phaseForDay(
                cycleStart: dateOnly(cycle.startDate),
                date: day,
                periodLengthDays: periodLengthForSpan(
                  PeriodSpan(start: cycle.startDate, end: cycle.endDate),
                ),
              );
        final isPeriodDay = phase == CyclePhase.menstrual;
        final isPredicted =
            showPredictions &&
            !day.isBefore(predictedStart) &&
            day.isBefore(predictedEnd) &&
            !isPeriodDay;
        final isToday = isSameDay(day, today);
        final isSelected = isSameDay(day, selectedDate);

        final bg = isSelected
            ? (_isDark(context) ? Redesign.nightCard : Colors.white)
            : isPeriodDay
            ? CyclePhase.menstrual.color
            : phase == null
            ? Colors.transparent
            : (_isDark(context) ? phase.darkTint : phase.tint);
        final textColor = isSelected || isPeriodDay
            ? _ink(context)
            : phase == null
            ? _muted(context).withValues(alpha: 0.6)
            : _ink(context);

        Widget cell = AnimatedContainer(
          duration: SakhiMotion.quick,
          margin: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: isSelected
                ? Border.all(color: _ink(context), width: 2)
                : null,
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
                    width: 14,
                    height: 3,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      color: Colors.white.withValues(alpha: 0.9),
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
          Radius.circular(size.width / 2),
        ),
      );
    const dash = 4.0;
    const gap = 3.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final length = math.min(dash, metric.length - distance);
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
  const _LegendRow({required this.showPredictions});

  final bool showPredictions;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 18,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        for (final phase in CyclePhase.values)
          _LegendItem(
            phase: phase,
            dotColor: phase.color,
            label: phase.displayName,
          ),
        if (showPredictions)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: CyclePhase.menstrual.color.withValues(alpha: 0.75),
                    width: 1.5,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Predicted',
                style: TextStyle(fontSize: 13, color: _muted(context)),
              ),
            ],
          ),
      ],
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
      child: PopOnTap(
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
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 13, color: _muted(context))),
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
    required this.isToday,
  });

  final DateTime date;
  final List<Cycle> sortedCycles;
  final VoidCallback onLogTap;
  final bool isToday;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cycle = _cycleForDay(sortedCycles, date);
    final phase = cycle == null
        ? null
        : phaseForDay(
            cycleStart: dateOnly(cycle.startDate),
            date: date,
            periodLengthDays: periodLengthForSpan(
              PeriodSpan(start: cycle.startDate, end: cycle.endDate),
            ),
          );
    final dayNum = cycle == null
        ? null
        : daysBetween(cycle.startDate, date) + 1;

    final logAsync = ref.watch(dailyLogStreamProvider(date));

    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Redesign.hairline)),
      ),
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  formatDay(date),
                  style: serifDisplay(24, color: _ink(context)),
                ),
              ),
              if (phase != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: phase.tint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    dayNum != null
                        ? 'Day $dayNum · ${phase.displayName}'
                        : phase.displayName,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: phase.color,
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
                  style: TextStyle(fontSize: 15, color: _muted(context)),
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
          const SizedBox(height: 20),
          SakhiPrimaryButton(
            label: isToday ? 'Log today' : 'Log this day',
            onPressed: onLogTap,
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
              color: _isDark(context) ? Redesign.nightCard : Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Redesign.hairline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: Redesign.rose),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _ink(context),
                  ),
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
    final symptomsAsync = ref.watch(symptomsStreamProvider(logId));
    return symptomsAsync.when(
      data: (symptoms) {
        if (symptoms.isEmpty) {
          return Text(
            'No symptoms logged.',
            style: TextStyle(fontSize: 15, color: _muted(context)),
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
                  color: Redesign.rose.withValues(
                    alpha: _isDark(context) ? 0.22 : 0.08,
                  ),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Redesign.rose.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  displaySymptomLabel(
                      s.symptomType,
                      customLabel: CustomSymptoms.labelFor(s.symptomType),
                    ),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _ink(context),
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
