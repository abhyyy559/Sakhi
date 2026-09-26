import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Quick exit: instantly leaves any partner screen for the innocuous home
/// screen. Standard pattern on intimate-partner-violence resource sites —
/// if someone is looking over your shoulder, one tap gets you out.
///
/// Placed in the AppBar of every partner screen. No confirmation, no
/// animation delay, no trace in the UI beyond normal navigation.
class QuickExitButton extends StatelessWidget {
  const QuickExitButton({super.key});

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: () => context.go('/home'),
      icon: const Icon(Icons.exit_to_app, size: 18),
      label: const Text('Quick exit'),
      style: TextButton.styleFrom(
        foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}
