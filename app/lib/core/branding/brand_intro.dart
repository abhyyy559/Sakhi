import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/phase_colors.dart';
import '../../features/cycle_tracking/domain/cycle_phase.dart';

/// Four coloured arcs resolve into the open ring and dot of the app icon.
/// No decoder, network, asset initialization or fake progress timer.
class BrandIntro extends StatefulWidget {
  const BrandIntro({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<BrandIntro> createState() => _BrandIntroState();
}

class _BrandIntroState extends State<BrandIntro> {
  bool _done = false;
  void _finish() {
    if (mounted && !_done) {
      _done = true;
      widget.onDone();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
      return const Scaffold();
    }
    return Scaffold(
      body: Center(
        child: Semantics(
          label: 'Sakhi',
          child: TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 950),
            tween: Tween(begin: 0, end: 1),
            curve: Curves.easeOutCubic,
            onEnd: _finish,
            builder: (context, progress, _) => BrandMark(progress: progress),
          ),
        ),
      ),
    );
  }
}

/// A single motif shared by the launch and role confirmation transitions.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, required this.progress});
  final double progress;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(110),
    painter: _Orbit(
      progress,
      Theme.of(context).colorScheme.onSurface,
      Theme.of(context).scaffoldBackgroundColor,
    ),
  );
}

class _Orbit extends CustomPainter {
  const _Orbit(this.progress, this.ink, this.paper);
  final double progress;
  final Color ink, paper;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.width * .42;
    final bounds = Rect.fromCircle(center: centre, radius: radius);
    const start = -math.pi / 4;
    final sweep = math.pi * 2 * progress;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7;
    for (final phase in CyclePhase.values) {
      paint.color = Color.lerp(phase.color, ink, progress * progress)!;
      canvas.drawArc(
        bounds,
        start + phase.index * math.pi / 2,
        sweep / 4,
        false,
        paint,
      );
    }
    final dot = centre + Offset.fromDirection(start + sweep, radius);
    canvas.drawCircle(dot, 14, Paint()..color = paper);
    canvas.drawCircle(dot, 11, Paint()..color = const Color(0xFFBE185D));
  }

  @override
  bool shouldRepaint(_Orbit old) =>
      old.progress != progress || old.ink != ink || old.paper != paper;
}
