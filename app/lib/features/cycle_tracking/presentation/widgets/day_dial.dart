import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/utils/date_utils.dart';

import '../../domain/forecast.dart';
import '../../domain/cycle_phase.dart';

/// Each arc represents one calendar day. The marker stops on the last
/// estimated day instead of winding around again after a missed start.
class DayDial extends StatelessWidget {
  const DayDial({
    super.key,
    required this.day,
    required this.forecast,
    required this.phase,
  });
  final int day;
  final CycleForecast forecast;
  final CyclePhase phase;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final past = day > forecast.length;
    final caption = past ? 'Past estimate' : '${phase.displayName} phase';
    return Semantics(
      label: 'Cycle day $day. $caption. Estimated timing.',
      child: ExcludeSemantics(
        child: Center(
          child: SizedBox.square(
            dimension: math.min(256, MediaQuery.sizeOf(context).width - 74),
            child: TweenAnimationBuilder<double>(
              duration: reduce
                  ? Duration.zero
                  : const Duration(milliseconds: 720),
              tween: Tween(begin: reduce ? 1 : 0, end: 1),
              curve: Curves.easeOutCubic,
              builder: (_, t, child) => CustomPaint(
                painter: _DayPainter(
                  forecast,
                  day,
                  t,
                  SakhiColors.card,
                  SakhiColors.text,
                ),
                child: child,
              ),
              child: FractionallySizedBox(
                widthFactor: .69,
                heightFactor: .65,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: MediaQuery.withNoTextScaling(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'CYCLE DAY',
                          style: TextStyle(
                            letterSpacing: 2,
                            fontSize: 12,
                            color: SakhiColors.muted,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '$day',
                          style: serifDisplay(
                            82,
                            color: SakhiColors.text,
                          ).copyWith(height: 1.08, letterSpacing: -3),
                        ),
                        Text(
                          caption,
                          style: TextStyle(
                            fontSize: 16,
                            color: SakhiColors.text,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DayPainter extends CustomPainter {
  _DayPainter(this.f, this.day, this.t, this.paper, this.ink);
  final CycleForecast f;
  final int day;
  final double t;
  final Color paper, ink;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 13;
    final step = 2 * math.pi / f.length;
    const start = -math.pi / 2;
    final pos = (day - 1).clamp(0, f.length - 1) * t;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * .108;
    for (int i = 0; i < f.length; i++) {
      final phase = phaseForDay(
        cycleStart: f.start,
        date: calendarOffset(f.start, i),
        periodLengthDays: f.bleedDays,
        cycleLength: f.length,
      );
      arc.color = phase.color.withValues(alpha: i <= pos ? 1 : .46);
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        start + (i - .43) * step,
        step * .86,
        false,
        arc,
      );
      canvas.drawCircle(
        c + Offset.fromDirection(start + i * step, r * .85),
        1.2,
        Paint()..color = ink.withValues(alpha: .22),
      );
    }
    final marker = c + Offset.fromDirection(start + pos * step, r);
    canvas.drawCircle(marker, 11, Paint()..color = paper);
    canvas.drawCircle(marker, 8, Paint()..color = ink);
    canvas.drawCircle(marker, 3, Paint()..color = paper);
  }

  @override
  bool shouldRepaint(_DayPainter old) =>
      old.f != f ||
      old.day != day ||
      old.t != t ||
      old.ink != ink ||
      old.paper != paper;
}
