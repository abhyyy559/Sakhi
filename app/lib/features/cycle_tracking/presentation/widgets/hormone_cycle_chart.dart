import 'package:flutter/material.dart';

import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/hormone_curves.dart';

/// One combined textbook hormone chart with the user's day marked.
///
/// This is the "dynamic" view: instead of five disconnected static curves,
/// all hormones share one 28-day axis, the current phase bands are shaded,
/// and a vertical marker + dot on every curve shows where [day] sits.
///
/// The data is the same bundled textbook table as [HormoneMiniCurves] �?"
/// typical relative shapes, not measured levels. [day] is only used to place
/// the marker; it never rewrites the curves.
class HormoneCycleChart extends StatelessWidget {
  const HormoneCycleChart({
    super.key,
    this.day,
    this.phase,
    this.showRoles = true,
  });

  /// 1-based cycle day, or null when no cycle is logged.
  final int? day;

  /// Phase to shade; when null every band is drawn softly.
  final CyclePhase? phase;

  /// Show the "what each hormone does" cards below the chart.
  final bool showRoles;

  static const int cycleLength = 28;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final markerDay = day?.clamp(1, cycleLength);
    final phaseColors = {
      for (final p in CyclePhase.values) p: p.color,
    };
    final ink = SakhiColors.text;
    final muted = SakhiColors.muted;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                markerDay == null
                    ? 'Typical hormone pattern'
                    : 'Your hormones around day $markerDay',
                style: sakhiSerif(size: 20, color: ink),
              ),
            ),
            if (markerDay != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: (phase ?? CyclePhase.follicular).color.withValues(
                    alpha: 0.16,
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Day $markerDay',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Relative level across a typical 28-day cycle. Not your measured '
          'levels �?" Sakhi does not test hormones.',
          style: theme.textTheme.bodySmall?.copyWith(color: muted),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.fromLTRB(8, 14, 8, 6),
          decoration: BoxDecoration(
            color: SakhiColors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: SakhiColors.border),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 178,
                width: double.infinity,
                child: CustomPaint(
                  painter: _HormoneChartPainter(
                    markerDay: markerDay,
                    highlightPhase: phase,
                    phaseColors: phaseColors,
                    ink: ink,
                    muted: muted,
                    grid: SakhiColors.border,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              _Legend(phaseColors: phaseColors, muted: muted),
            ],
          ),
        ),
        if (showRoles) ...[
          const SizedBox(height: 16),
          for (final hormone in HormoneId.values) ...[
            _HormoneRoleCard(hormone: hormone),
            if (hormone != HormoneId.values.last) const SizedBox(height: 10),
          ],
          const SizedBox(height: 12),
          _AngerCallout(),
        ],
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.phaseColors, required this.muted});

  final Map<CyclePhase, Color> phaseColors;
  final Color muted;

  static const _colors = <HormoneId, Color>{
    HormoneId.estrogen: Color(0xFF2E8B57),
    HormoneId.progesterone: Color(0xFF9B8EC4),
    HormoneId.lh: Color(0xFFD97706),
    HormoneId.fsh: Color(0xFF3B82F6),
    HormoneId.testosterone: Color(0xFFB54A5E),
  };

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        for (final entry in _colors.entries)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 3,
                decoration: BoxDecoration(
                  color: entry.value,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                entry.key.displayName,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: SakhiColors.text,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _HormoneRoleCard extends StatelessWidget {
  const _HormoneRoleCard({required this.hormone});

  final HormoneId hormone;

  static const _colors = <HormoneId, Color>{
    HormoneId.estrogen: Color(0xFF2E8B57),
    HormoneId.progesterone: Color(0xFF9B8EC4),
    HormoneId.lh: Color(0xFFD97706),
    HormoneId.fsh: Color(0xFF3B82F6),
    HormoneId.testosterone: Color(0xFFB54A5E),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _colors[hormone]!;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: SakhiColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SakhiColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 4,
            height: 40,
            margin: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      hormone.displayName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: SakhiColors.text,
                      ),
                    ),
                    if (hormone.isApproximate) ...[
                      const SizedBox(width: 6),
                      Text(
                        'approximate',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: SakhiColors.muted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  hormone.roleLine,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: SakhiColors.muted,
                    height: 1.45,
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

class _AngerCallout extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SakhiColors.primaryTint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'About irritability and anger',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: SakhiColors.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'No single hormone switches on anger. Irritability is commonly '
            'reported in the late luteal phase, when estrogen and progesterone '
            'fall �?" but sleep, stress, pain and life load matter just as much. '
            'If mood changes are severe or affect daily life, talk to a '
            'clinician.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: SakhiColors.muted,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _HormoneChartPainter extends CustomPainter {
  _HormoneChartPainter({
    required this.markerDay,
    required this.highlightPhase,
    required this.phaseColors,
    required this.ink,
    required this.muted,
    required this.grid,
  });

  final int? markerDay;
  final CyclePhase? highlightPhase;
  final Map<CyclePhase, Color> phaseColors;
  final Color ink;
  final Color muted;
  final Color grid;

  static const _lineColors = <HormoneId, Color>{
    HormoneId.estrogen: Color(0xFF2E8B57),
    HormoneId.progesterone: Color(0xFF9B8EC4),
    HormoneId.lh: Color(0xFFD97706),
    HormoneId.fsh: Color(0xFF3B82F6),
    HormoneId.testosterone: Color(0xFFB54A5E),
  };

  static const _phaseSpans = <CyclePhase, (int, int)>{
    CyclePhase.menstrual: (1, 5),
    CyclePhase.follicular: (6, 13),
    CyclePhase.ovulatory: (14, 16),
    CyclePhase.luteal: (17, 28),
  };

  @override
  void paint(Canvas canvas, Size size) {
    const left = 6.0;
    const right = 30.0;
    const top = 8.0;
    const bottom = 18.0;
    final plot = Rect.fromLTRB(
      left,
      top,
      size.width - right,
      size.height - bottom,
    );

    double xFor(int day) =>
        plot.left + ((day - 1) / 27.0).clamp(0.0, 1.0) * plot.width;
    double yFor(int level) =>
        plot.bottom - (level / 100.0).clamp(0.0, 1.0) * plot.height;

    // Phase bands.
    for (final entry in _phaseSpans.entries) {
      final (start, end) = entry.value;
      final highlighted = highlightPhase == entry.key;
      final rect = Rect.fromLTRB(
        xFor(start),
        plot.top,
        xFor(end),
        plot.bottom,
      );
      canvas.drawRect(
        rect,
        Paint()
          ..color = phaseColors[entry.key]!.withValues(
            alpha: highlighted ? 0.20 : 0.06,
          ),
      );
      final label = entry.key.displayName;
      final painter = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontSize: 8.5,
            fontWeight: highlighted ? FontWeight.w800 : FontWeight.w500,
            color: muted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(
          (rect.left + rect.right) / 2 - painter.width / 2,
          size.height - 13,
        ),
      );
    }

    // Baseline.
    canvas.drawLine(
      Offset(plot.left, plot.bottom),
      Offset(plot.right, plot.bottom),
      Paint()
        ..color = grid
        ..strokeWidth = 1,
    );

    // Curves.
    for (final entry in _lineColors.entries) {
      final hormone = entry.key;
      final points = kHormoneCurvePoints
          .map((p) => Offset(xFor(p.day), yFor(hormone.levelOn(p.day))))
          .toList();
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        final prev = points[i - 1];
        final cur = points[i];
        final midX = (prev.dx + cur.dx) / 2;
        path.cubicTo(midX, prev.dy, midX, cur.dy, cur.dx, cur.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..color = entry.value,
      );
    }

    // Marker.
    final day = markerDay;
    if (day == null) return;
    final x = xFor(day);
    canvas.drawLine(
      Offset(x, plot.top),
      Offset(x, plot.bottom),
      Paint()
        ..color = ink.withValues(alpha: 0.55)
        ..strokeWidth = 1.2,
    );
    for (final entry in _lineColors.entries) {
      final y = yFor(_interpolatedLevel(entry.key, day));
      canvas.drawCircle(
        Offset(x, y),
        4.6,
        Paint()..color = SakhiColors.card,
      );
      canvas.drawCircle(Offset(x, y), 3.1, Paint()..color = entry.value);
    }
    canvas.drawCircle(
      Offset(x, plot.top),
      3,
      Paint()..color = ink,
    );
  }

  int _interpolatedLevel(HormoneId hormone, int day) {
    final points = kHormoneCurvePoints;
    if (day <= points.first.day) return hormone.levelOn(points.first.day);
    if (day >= points.last.day) return hormone.levelOn(points.last.day);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      if (day <= b.day) {
        final t = (day - a.day) / (b.day - a.day);
        return (hormone.levelOn(a.day) +
                (hormone.levelOn(b.day) - hormone.levelOn(a.day)) * t)
            .round();
      }
    }
    return hormone.levelOn(points.last.day);
  }

  @override
  bool shouldRepaint(_HormoneChartPainter old) =>
      old.markerDay != markerDay ||
      old.highlightPhase != highlightPhase ||
      old.ink != ink ||
      old.grid != grid;
}
