import 'package:flutter/material.dart';

import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/hormone_curves.dart';

/// Per-hormone mini-curves of the textbook hormone table.
///
/// Small multiples — one curve per hormone, each normalized to its own peak
/// and labeled "relative level", so units can never be misread as absolute.
/// The [highlightPhase] window is shaded; curves use the phase color for
/// visual continuity with Sakhi's phase-aware theming.
///
/// Pure CustomPainter, no chart dependency: the data is static.
class HormoneMiniCurves extends StatelessWidget {
  const HormoneMiniCurves({required this.highlightPhase, super.key});

  final CyclePhase highlightPhase;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final hormone in HormoneId.values) ...[
          _HormoneMiniCurve(hormone: hormone, highlightPhase: highlightPhase),
          if (hormone != HormoneId.values.last) const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class _HormoneMiniCurve extends StatelessWidget {
  const _HormoneMiniCurve({
    required this.hormone,
    required this.highlightPhase,
  });

  final HormoneId hormone;
  final CyclePhase highlightPhase;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final peakDay = _peakDay(hormone);
    final approximationNote = hormone.isApproximate
        ? 'Approximate pattern. '
        : '';
    return Semantics(
      label:
          '$approximationNote${hormone.displayName} relative level across a '
          'typical 28-day cycle, peaking around day $peakDay',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                hormone.displayName,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (hormone.isApproximate) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: SakhiColors.primaryTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'approximate',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: SakhiColors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 64,
            width: double.infinity,
            child: CustomPaint(
              painter: _HormoneCurvePainter(
                hormone: hormone,
                highlightPhase: highlightPhase,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Relative level · peaks around day $peakDay',
            style: theme.textTheme.bodySmall?.copyWith(
              color: SakhiColors.muted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

/// Cycle day where [hormone] reaches its textbook maximum.
int _peakDay(HormoneId hormone) {
  var bestDay = kHormoneCurvePoints.first.day;
  var bestValue = -1;
  for (final p in kHormoneCurvePoints) {
    final v = hormone.levelOn(p.day);
    if (v > bestValue) {
      bestValue = v;
      bestDay = p.day;
    }
  }
  return bestDay;
}

class _HormoneCurvePainter extends CustomPainter {
  _HormoneCurvePainter({required this.hormone, required this.highlightPhase});

  final HormoneId hormone;
  final CyclePhase highlightPhase;

  static const _minDay = 1;
  static const _maxDay = 28;

  double _x(double day, double width) =>
      (day - _minDay) / (_maxDay - _minDay) * width;

  double _y(int value, double height) {
    const pad = 6.0;
    return height - pad - (value / 100) * (height - pad * 2);
  }

  /// Catmull-Rom spline through [points], drawn as cubic beziers.
  Path _smoothPath(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i == 0 ? 0 : i - 1];
      final p1 = points[i];
      final p2 = points[i + 1];
      final p3 = points[i + 2 >= points.length ? points.length - 1 : i + 2];
      final c1 = Offset(
        p1.dx + (p2.dx - p0.dx) / 6,
        p1.dy + (p2.dy - p0.dy) / 6,
      );
      final c2 = Offset(
        p2.dx - (p3.dx - p1.dx) / 6,
        p2.dy - (p3.dy - p1.dy) / 6,
      );
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = phaseDayWindow(highlightPhase);

    // Shaded current-phase window.
    final windowRect = Rect.fromLTRB(
      _x(w.start.toDouble(), size.width),
      0,
      _x(w.end.toDouble(), size.width),
      size.height,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(windowRect, const Radius.circular(8)),
      Paint()..color = highlightPhase.color.withValues(alpha: 0.14),
    );

    // Faint midline for reading the curve.
    canvas.drawLine(
      Offset(0, _y(50, size.height)),
      Offset(size.width, _y(50, size.height)),
      Paint()
        ..color = SakhiColors.border
        ..strokeWidth = 1,
    );

    // The curve.
    final points = [
      for (final p in kHormoneCurvePoints)
        Offset(
          _x(p.day.toDouble(), size.width),
          _y(hormone.levelOn(p.day), size.height),
        ),
    ];
    final path = _smoothPath(points);
    canvas.drawPath(
      path,
      Paint()
        ..color = highlightPhase.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );

    // Peak marker.
    final peakDay = _peakDay(hormone);
    final peakPoint = Offset(
      _x(peakDay.toDouble(), size.width),
      _y(hormone.levelOn(peakDay), size.height),
    );
    canvas.drawCircle(peakPoint, 4, Paint()..color = highlightPhase.color);
    canvas.drawCircle(
      peakPoint,
      4,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _HormoneCurvePainter old) =>
      old.hormone != hormone || old.highlightPhase != highlightPhase;
}
