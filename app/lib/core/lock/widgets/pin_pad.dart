import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:sakhi/core/lock/app_lock.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';

/// Dumb 4-digit PIN pad: dots + numeric keypad. Calls [onCompleted] with the
/// full PIN once [AppLockController.pinLength] digits are entered.
///
/// Pure UI — no storage or auth logic here, so the lock screen and the
/// PIN-setup sheet share it.
class PinPad extends StatefulWidget {
  const PinPad({
    super.key,
    required this.onCompleted,
    this.showError = false,
    this.errorText,
    this.enabled = true,
  });

  final ValueChanged<String> onCompleted;
  final bool showError;
  final String? errorText;

  /// When false (e.g. during a brute-force lockout) taps are ignored and
  /// the pad renders dimmed.
  final bool enabled;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _pin = '';

  // Pending completion for a full four-digit capture. It must be cancelled
  // whenever the capture is invalidated (backspace) or the pad is disposed,
  // otherwise a stale callback still calls onCompleted with an old PIN.
  Timer? _completionTimer;

  void _tap(String digit) {
    if (!widget.enabled) return;
    if (_pin.length >= AppLockController.pinLength) return;
    HapticFeedback.lightImpact();
    setState(() => _pin += digit);
    if (_pin.length == AppLockController.pinLength) {
      final completed = _pin;
      // Small beat so the fourth dot visibly fills before verification.
      _completionTimer?.cancel();
      _completionTimer = Timer(const Duration(milliseconds: 120), () {
        if (mounted) widget.onCompleted(completed);
      });
    }
  }

  void _backspace() {
    if (!widget.enabled) return;
    if (_pin.isEmpty) return;
    HapticFeedback.lightImpact();
    // The digit being removed may have completed the PIN; drop its pending
    // callback so it cannot fire against the shortened capture.
    _completionTimer?.cancel();
    _completionTimer = null;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  void dispose() {
    _completionTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Opacity(
      opacity: widget.enabled ? 1.0 : 0.4,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(AppLockController.pinLength, (i) {
              final filled = i < _pin.length;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 18,
                height: 18,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: filled ? SakhiColors.primary : Colors.transparent,
                  border: Border.all(
                    color: widget.showError
                        ? theme.colorScheme.error
                        : filled
                        ? SakhiColors.primary
                        : SakhiColors.border,
                    width: 1.5,
                  ),
                ),
              );
            }),
          ),
          if (widget.showError && widget.errorText != null) ...[
            const SizedBox(height: 12),
            Text(
              widget.errorText!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 28),
          _KeypadRow(labels: const ['1', '2', '3'], onTap: _tap),
          _KeypadRow(labels: const ['4', '5', '6'], onTap: _tap),
          _KeypadRow(labels: const ['7', '8', '9'], onTap: _tap),
          _KeypadRow(
            labels: const ['', '0', '⌫'],
            onTap: (label) {
              if (label == '⌫') {
                _backspace();
              } else if (label.isNotEmpty) {
                _tap(label);
              }
            },
            isAction: (label) => label == '⌫',
          ),
        ],
      ),
    );
  }
}

class _KeypadRow extends StatelessWidget {
  const _KeypadRow({required this.labels, required this.onTap, this.isAction});

  final List<String> labels;
  final ValueChanged<String> onTap;
  final bool Function(String)? isAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: labels.map((label) {
        final action = isAction?.call(label) ?? false;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: InkWell(
            onTap: label.isEmpty ? null : () => onTap(label),
            borderRadius: BorderRadius.circular(40),
            child: Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: label.isEmpty ? Colors.transparent : SakhiColors.card,
                border: label.isEmpty
                    ? null
                    : Border.all(color: SakhiColors.border),
              ),
              child: action
                  ? const Icon(
                      Icons.backspace_outlined,
                      color: SakhiColors.muted,
                    )
                  : Text(label, style: sakhiSerif(size: 26)),
            ),
          ),
        );
      }).toList(),
    );
  }
}
