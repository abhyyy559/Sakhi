import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'motion_tokens.dart';

/// The Home ring. The arc fills to today, then the dot sits at the end.
class CycleRing extends StatelessWidget {
  const CycleRing({
    super.key,
    required this.day,
    required this.total,
    required this.color,
    required this.trackColor,
    required this.dotColor,
    required this.haloColor,
    this.size = 280,
    this.stroke = 18,
  });

  final int day, total;
  final Color color, trackColor, dotColor, haloColor;
  final double size, stroke;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    final end = total <= 0 ? 0.0 : (day / total).clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduce ? end : 0, end: end),
      duration: reduce ? Duration.zero : SakhiMotion.slow * 1.3,
      curve: SakhiMotion.signature,
      builder: (_, v, _) => CustomPaint(
        size: Size.square(size),
        painter: _RingPainter(
          v,
          color,
          trackColor,
          dotColor,
          haloColor,
          stroke,
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(
    this.v,
    this.color,
    this.track,
    this.dot,
    this.halo,
    this.stroke,
  );
  final double v, stroke;
  final Color color, track, dot, halo;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = (size.width - stroke) / 2;
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(c, r, base..color = track);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * v,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    final a = -math.pi / 2 + 2 * math.pi * v;
    final p = c + Offset(math.cos(a), math.sin(a)) * r;
    canvas.drawCircle(p, stroke * 0.9, Paint()..color = halo);
    canvas.drawCircle(p, stroke * 0.55, Paint()..color = dot);
  }

  @override
  bool shouldRepaint(_RingPainter o) =>
      o.v != v ||
      o.color != color ||
      o.track != track ||
      o.dot != dot ||
      o.halo != halo ||
      o.stroke != stroke;
}
