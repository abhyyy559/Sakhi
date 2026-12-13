import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';

import '../../domain/forecast.dart';
import '../../domain/cycle_phase.dart';

/// The whole ring takes the current phase colour. The marker stops on
/// the last estimated day so a late cycle never looks like a new start.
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
            dimension: math.min(
              282,
              math.min(
                MediaQuery.sizeOf(context).width - 68,
                MediaQuery.sizeOf(context).height * .35,
              ),
            ),
            child: TweenAnimationBuilder<double>(
              duration: reduce
                  ? Duration.zero
                  : const Duration(milliseconds: 720),
              tween: Tween(begin: reduce ? 1 : 0, end: 1),
              curve: Curves.easeOutCubic,
              builder: (_, t, child) => CustomPaint(
                painter: _DayPainter(
                  forecast.length,
                  day,
                  t,
                  SakhiColors.card,
                  past ? SakhiColors.muted : phase.color,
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
                          'Cycle day',
                          style: TextStyle(
                            fontSize: 15,
                            color: SakhiColors.muted,
                          ),
                        ),
                        Text(
                          '$day',
                          style: serifDisplay(94, color: SakhiColors.text)
                              .copyWith(
                                height: 1.05,
                                letterSpacing: -4,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              caption,
                              style: TextStyle(
                                fontSize: 16,
                                color: SakhiColors.text,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 3),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: SakhiColors.text,
                            ),
                          ],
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
  const _DayPainter(this.length, this.day, this.t, this.paper, this.tint);
  final int length, day;
  final double t;
  final Color paper, tint;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.width / 2 - 14;
    final pos = (day - 1).clamp(0, length - 1);
    final angle = -math.pi / 2 + math.pi * 2 * (pos / length) * t;
    final marker = center + Offset.fromDirection(angle, r);
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .115
        ..color = tint,
    );
    canvas.drawCircle(marker, 12, Paint()..color = paper);
    canvas.drawCircle(marker, 8.8, Paint()..color = const Color(0xFFC34460));
  }

  @override
  bool shouldRepaint(_DayPainter old) =>
      old.length != length ||
      old.day != day ||
      old.t != t ||
      old.tint != tint ||
      old.paper != paper;
}
