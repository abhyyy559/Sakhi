import 'package:flutter/material.dart';

import 'package:sakhi/core/theme/sakhi_design.dart';

/// The Sakhi wordmark: a soft serif with the dot of the i in brand rose.
/// The dot follows [SakhiColors.accentText] so it stays legible in dark mode.
class SakhiWordmark extends StatelessWidget {
  const SakhiWordmark({super.key, required this.size, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: 'Fraunces',
      fontFamilyFallback: const ['serif'],
      fontSize: size,
      fontWeight: FontWeight.w600,
      letterSpacing: -size * 0.045,
      color: color ?? SakhiColors.text,
    );
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(text: 'Sakh', style: style),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Text('ı', style: style),
                Positioned(
                  left: 0,
                  right: 0,
                  top: -size * 0.06,
                  child: Center(
                    child: Container(
                      width: size * 0.13,
                      height: size * 0.13,
                      decoration: BoxDecoration(
                        color: SakhiColors.accentText,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
