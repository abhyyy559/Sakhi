import 'package:flutter/animation.dart';

/// Sakhi motion identity: Premium. Slow, warm, no bounce.
class SakhiMotion {
  static const Duration quick = Duration(milliseconds: 150);
  static const Duration standard = Duration(milliseconds: 400);
  static const Duration slow = Duration(milliseconds: 700);
  static const Duration page = Duration(milliseconds: 500);

  /// Signature easing, used for about 80% of motion.
  static const Curve signature = Cubic(0.4, 0, 0.2, 1);
}
