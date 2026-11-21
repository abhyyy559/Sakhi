import 'package:flutter/material.dart';

/// Brand loading state: the app icon breathes gently while the encrypted
/// database opens. Static under reduced motion, never a bare spinner.
class SakhiLoadingLogo extends StatefulWidget {
  const SakhiLoadingLogo({super.key});

  @override
  State<SakhiLoadingLogo> createState() => _SakhiLoadingLogoState();
}

class _SakhiLoadingLogoState extends State<SakhiLoadingLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    final icon = Image.asset(
      'assets/brand/app_icon.png',
      width: 104,
      height: 104,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (reduce)
          icon
        else
          ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.04).animate(
              CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
            ),
            child: icon,
          ),
        const SizedBox(height: 24),
        const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      ],
    );
  }
}
