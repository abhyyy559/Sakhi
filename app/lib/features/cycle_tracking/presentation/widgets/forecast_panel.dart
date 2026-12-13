import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/core/utils/date_utils.dart';

import '../../domain/cycle_phase.dart';
import '../../domain/forecast.dart';
import '../../domain/reminder_schedule.dart';

String forecastDistance(DateTime now, DateTime due) {
  final n = daysBetween(now, due);
  if (n == 0) return 'Today';
  if (n < -21) return 'Check your dates';
  final days = '${n.abs()} day${n.abs() == 1 ? '' : 's'}';
  return n > 0 ? 'In $days' : '$days past estimate';
}

String windowDistance(DateTime now, DateTime start, DateTime end) {
  if (daysBetween(now, end) < 0) return 'Passed';
  if (daysBetween(now, start) <= 0) return 'Around now';
  return forecastDistance(now, start);
}

String forecastRange(CycleForecast f) {
  final crossesYear = f.earliest.year != f.latest.year;
  final a = DateFormat(
    crossesYear
        ? 'd MMM y'
        : f.earliest.month == f.latest.month
        ? 'd'
        : 'd MMM',
  );
  final b = DateFormat(crossesYear ? 'd MMM y' : 'd MMM');
  return '${a.format(f.earliest)} – ${b.format(f.latest)}';
}

class ForecastPanel extends StatelessWidget {
  const ForecastPanel({
    super.key,
    required this.forecast,
    required this.now,
    this.inCalendar = false,
  });
  final CycleForecast forecast;
  final DateTime now;
  final bool inCalendar;

  @override
  Widget build(BuildContext context) {
    final f = forecast;
    final window = predictedFertileWindow(
      periodStart: f.start,
      cycleLength: f.length,
    );
    final stale = daysBetween(f.expected, now) > 21;
    final title = switch (f.evidence) {
      ForecastEvidence.learning => 'Still learning',
      ForecastEvidence.variable => 'Timing varies',
      ForecastEvidence.consistent => 'Steady history',
    };
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 10,
            runSpacing: 6,
            children: [
              const SakhiLabel('Next period'),
              Text(
                forecastDistance(now, f.expected),
                style: TextStyle(
                  color: SakhiColors.accentText,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            stale ? 'Update your last start' : forecastRange(f),
            style: serifDisplay(27),
          ),
          if (!stale) ...[
            const SizedBox(height: 6),
            Text(
              '$title · Estimate around ${DateFormat('d MMM').format(f.expected)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Divider(color: Redesign.hairline),
            SakhiUpcomingRow(
              label: 'Est. fertile window',
              when: windowDistance(now, window.start, window.end),
              color: CyclePhase.ovulatory.color,
              border: false,
            ),
          ],
        ],
      ),
    );
    return Container(
      decoration: Redesign.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (inCalendar)
            content
          else
            InkWell(
              onTap: () => context.go('/calendar'),
              borderRadius: BorderRadius.circular(20),
              child: content,
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Divider(color: Redesign.hairline),
          ),
          TextButton.icon(
            icon: const Icon(Icons.insights_rounded, size: 19),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              showDragHandle: true,
              builder: (_) => _Evidence(f),
            ),
            label: const Text(
              'How this estimate works',
              textAlign: TextAlign.center,
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Text(
              'Dates can shift. Never use this for contraception.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _Evidence extends StatelessWidget {
  const _Evidence(this.f);
  final CycleForecast f;
  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('d MMM y');
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const SakhiDisplay('Behind your estimate', size: 30),
            const SizedBox(height: 12),
            Text('Last start · ${fmt.format(f.start)}'),
            Text(
              'Estimated next start · ${fmt.format(f.expected)}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            if (f.samples.isEmpty)
              const Text(
                'We have too few usable dates. The starting estimate uses a 28-day cycle.',
              )
            else ...[
              const SakhiLabel('Recent cycle lengths in days'),
              const SizedBox(height: 8),
              for (final days in f.samples)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Expanded(
                        child: LinearProgressIndicator(
                          value: days / 45,
                          minHeight: 9,
                          borderRadius: BorderRadius.circular(8),
                          semanticsLabel: 'Cycle length',
                          semanticsValue: '$days days',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text('$days'),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                'The middle length of up to three recent usable cycles gives ${f.length} days. For two cycles we average and round down.',
              ),
            ],
            if (f.excluded > 0)
              Text(
                'Recent gaps outside 20–45 days skipped by the model: ${f.excluded}. Your history keeps these dates.',
              ),
            if (f.meanError case final error?) ...[
              const SizedBox(height: 12),
              Text(
                'Looking back, estimates differed by ${error.toStringAsFixed(1)} days on average. Each check used only earlier starts. We compare at most six usable gaps and skip the first default guess.',
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'Allow about ${f.halfWidth} days either side for planning. The range takes account of variation, limited logs and past error. Your period can fall outside it.',
            ),
            const SizedBox(height: 12),
            const Text(
              'Calendar dates cannot confirm ovulation. Do not use them to avoid pregnancy.',
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}
