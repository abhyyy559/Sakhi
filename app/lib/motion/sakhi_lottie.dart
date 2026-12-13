import 'package:flutter/widgets.dart';
import 'package:lottie/lottie.dart';

/// Plays a Lottie file once. With reduce-motion on, it jumps to the end frame.
class SakhiLottie extends StatefulWidget {
  const SakhiLottie({
    super.key,
    required this.asset,
    this.size = 280,
    this.onDone,
  });
  final String asset;
  final double size;
  final VoidCallback? onDone;

  @override
  State<SakhiLottie> createState() => _SakhiLottieState();
}

class _SakhiLottieState extends State<SakhiLottie>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  bool _done = false;

  void _finish() {
    if (_done) return;
    _done = true;
    widget.onDone?.call();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return Lottie.asset(
      widget.asset,
      controller: _c,
      width: widget.size,
      height: widget.size,
      onLoaded: (composition) {
        _c.duration = composition.duration;
        if (reduce) {
          _c.value = 1;
          _finish();
        } else {
          _c.forward().whenComplete(_finish);
        }
      },
    );
  }
}
