import 'dart:math' as math;

import '../widgets/forecast_panel.dart';
import '../widgets/load_failure.dart';
import '../../domain/forecast.dart';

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

import 'package:sakhi/features/cycle_tracking/presentation/providers/home_providers.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/hormone_cycle_chart.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/sakhi_nav_bar.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/custom_symptoms.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/symptom_chip.dart';

import 'package:sakhi/motion/motion.dart';

/// Redesign foreground helpers (the artboards are light; keep dark legible).
bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color _ink(BuildContext context) =>
    _isDark(context) ? Colors.white : Redesign.ink;

Color _muted(BuildContext context) =>
    _isDark(context) ? const Color(0xFFB0B0B0) : Redesign.muted;

Color _paper(BuildContext context) => Redesign.paper;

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
    if (day.isAfter(dateOnly(ref.read(nowProvider)))) return;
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
            final sorted =
                cycles
                    .where((c) => !dateOnly(c.startDate).isAfter(today))
                    .toList()
                  ..sort((a, b) => a.startDate.compareTo(b.startDate));
            // Starts logged less than ten days apart are one bleeding episode.
            // Using every raw start reset the phase to "day 1" mid-period and
            // painted a ten-day menstrual smear (seen with a 6-day gap).
            final displayCycles = _displayCycles(sorted);
            final forecast = ref.watch(forecastProvider);
            final selectedDay = _selectedDate;
            final covering = _cycleForDay(displayCycles, selectedDay);
            final phase = _phase(covering, selectedDay, forecast);
            final dayNum = covering == null
                ? null
                : daysBetween(covering.startDate, selectedDay) + 1;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
              children: [
                Row(
                  children: [
                    const Expanded(child: SakhiDisplay('Calendar', size: 34)),
                    IconButton(
                      tooltip: 'Open insights',
                      onPressed: () => context.go('/insights'),
                      icon: const Icon(Icons.insights_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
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
                        forecast: forecast,
                        selectedDate: _selectedDate,
                        today: today,

                        onDayTap: _onDayTap,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _LegendRow(showPredictions: forecast != null),
                const SizedBox(height: 18),
                _DaySummary(
                  date: _selectedDate,
                  sortedCycles: displayCycles,
                  onLogTap: () =>
                      context.push('/log?date=${_queryDate(_selectedDate)}'),
                  isToday: isSameDay(_selectedDate, today),
                ),
                const SizedBox(height: 22),
                if (forecast != null) ...[
                  ForecastPanel(
                    forecast: forecast,
                    now: today,
                    inCalendar: true,
                  ),
                  const SizedBox(height: 20),
                ],
                if (phase != null)
                  ExpansionTile(
                    key: PageStorageKey('hormones-${_queryDate(selectedDay)}'),
                    title: const Text('Hormone chart'),
                    children: [
                      HormoneCycleChart(
                        day: dayNum,
                        phase: phase,
                        showRoles: false,
                      ),
                    ],
                  ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) =>
              LoadFailure(retry: () => ref.invalidate(cyclesStreamProvider)),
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

CyclePhase? _phase(Cycle? cycle, DateTime day, CycleForecast? forecast) {
  if (cycle == null) return null;
  final logged = periodLengthForSpan(
    PeriodSpan(start: cycle.startDate, end: cycle.endDate),
  );
  if (forecast == null || day.isAfter(forecast.expected)) {
    return daysBetween(cycle.startDate, day) < (logged ?? 1)
        ? CyclePhase.menstrual
        : null;
  }
  return phaseForDay(
    cycleStart: cycle.startDate,
    date: day,
    periodLengthDays: logged ?? forecast.bleedDays,
    cycleLength: forecast.length,
  );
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
              width: 48,
              height: 48,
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
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Center(
                    child: Text(
                      DateFormat('MMMM y').format(focusedMonth),
                      textAlign: TextAlign.center,
                      style: serifDisplay(24),
                    ),
                  ),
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
              width: 48,
              height: 48,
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
    required this.forecast,
    required this.selectedDate,
    required this.today,

    required this.onDayTap,
  });

  final DateTime focusedMonth;
  final List<Cycle> sortedCycles;
  final CycleForecast? forecast;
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
    final predictedStart = forecast?.expected;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisExtent: 48,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
      ),
      itemCount: leadingBlanks + daysInMonth,
      itemBuilder: (context, index) {
        if (index < leadingBlanks) return const SizedBox.shrink();
        final dayNum = index - leadingBlanks + 1;
        final day = DateTime(focusedMonth.year, focusedMonth.month, dayNum);

        final cycle = _cycleForDay(sortedCycles, day);
        final future = day.isAfter(today);
        final phase = future ? null : _phase(cycle, day, forecast);
        final isPeriodDay = phase == CyclePhase.menstrual;
        final isPredicted =
            predictedStart != null &&
            !day.isBefore(today) &&
            !day.isBefore(predictedStart) &&
            daysBetween(predictedStart, day) < forecast!.bleedDays &&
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
        final textColor = isPeriodDay && !isSelected
            ? const Color(0xFF301F29)
            : isSelected
            ? _ink(context)
            : phase == null
            ? _muted(context)
            : _ink(context);

        Widget cell = AnimatedContainer(
          duration: SakhiMotion.quick,
          margin: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: isSelected || isToday
                ? Border.all(
                    color: isSelected ? _ink(context) : SakhiColors.accentText,
                    width: isSelected ? 2 : 1,
                  )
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

        return Semantics(
          button: !future,
          enabled: !future,
          selected: isSelected,
          label: '${formatFullDate(day)}${isPredicted ? ', predicted' : ''}',
          onTap: future ? null : () => onDayTap(day),
          child: ExcludeSemantics(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: future ? null : () => onDayTap(day),
              child: Opacity(
                opacity: future && !isPredicted ? .56 : 1,
                child: cell,
              ),
            ),
          ),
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
    final phase = _phase(cycle, date, ref.watch(forecastProvider));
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
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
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
                        color: const Color(0xFF301F29),
                      ),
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
                  'No entry yet.',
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
