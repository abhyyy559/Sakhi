import 'package:flutter/material.dart';

import 'package:sakhi/core/theme/sakhi_design.dart';

/// Card-styled wrapper for ListTile-family widgets (ListTile,
/// RadioListTile, SwitchListTile).
///
/// A ListTile paints its background and ink splashes on the nearest
/// Material ancestor, so wrapping one in a decorated Container hides those
/// effects (and trips a Flutter debug assertion). This renders the same
/// Sakhi card look through Material itself instead.
class CardTile extends StatelessWidget {
  const CardTile({super.key, this.margin, required this.child});

  final EdgeInsetsGeometry? margin;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin ?? const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(sakhiCardRadius),
        boxShadow: const [SakhiShadows.soft],
      ),
      child: Material(
        color: SakhiColors.card,
        borderRadius: BorderRadius.circular(sakhiCardRadius),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: SakhiColors.border, width: 1),
            borderRadius: BorderRadius.circular(sakhiCardRadius),
          ),
          child: child,
        ),
      ),
    );
  }
}
