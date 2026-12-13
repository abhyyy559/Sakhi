import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:sakhi/core/branding/sakhi_wordmark.dart';

/// The single Sakhi startup loading animation.
///
/// The app icon breathes gently and the CIRCLE in the logo draws itself as a
/// ring. No second spinner, no bare progress indicator. Static under reduced
/// motion. Brand assets only; nothing is network-loaded.
class SakhiLoadingLogo extends StatefulWidget {
  const SakhiLoadingLogo({super.key});

  @override
  State<SakhiLoadingLogo> createState() => _SakhiLoadingLogoState();
}

class _SakhiLoadingLogoState extends State<SakhiLoadingLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ringColor = dark ? Colors.white : const Color(0xFFBE185D);
    final icon = Image.asset(
      'assets/brand/app_icon.png',
      width: 104,
      height: 104,
    );

    final ring = AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => CustomPaint(
        size: const Size(132, 132),
        painter: _LogoRingPainter(
          color: ringColor,
          progress: reduce ? 0.55 : _controller.value,
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            ring,
            if (reduce)
              icon
            else
              ScaleTransition(
                scale: Tween<double>(begin: 0.94, end: 1.04).animate(
                  CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
                ),
                child: icon,
              ),
          ],
        ),
        const SizedBox(height: 12),
        SakhiWordmark(size: 22, color: ringColor),
      ],
    );
  }
}

/// Draws a soft arc that travels around the logo circle — one animation only.
class _LogoRingPainter extends CustomPainter {
  const _LogoRingPainter({required this.color, required this.progress});

  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final bg = Paint()
      ..color = color.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(center, radius, bg);
    final fg = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    // A third-of-circle arc that rotates with progress.
    canvas.drawArc(rect, progress * math.pi * 2, math.pi * 0.66, false, fg);
  }

  @override
  bool shouldRepaint(covariant _LogoRingPainter old) =>
      old.progress != progress || old.color != color;
}
