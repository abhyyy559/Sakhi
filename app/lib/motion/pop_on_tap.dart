import 'package:flutter/material.dart';

import 'feedback.dart';
import 'motion_tokens.dart';

/// Press feedback for chips, moods and buttons: a small scale and a light haptic.
class PopOnTap extends StatefulWidget {
  const PopOnTap({super.key, required this.child, required this.onTap});
  final Widget child;
  final VoidCallback onTap;

  @override
  State<PopOnTap> createState() => _PopOnTapState();
}

class _PopOnTapState extends State<PopOnTap> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: () {
          SakhiFeedback.light();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: !reduce && _down ? 0.96 : 1,
          duration: reduce ? Duration.zero : SakhiMotion.quick,
          curve: SakhiMotion.signature,
          child: widget.child,
        ),
      ),
    );
  }
}
