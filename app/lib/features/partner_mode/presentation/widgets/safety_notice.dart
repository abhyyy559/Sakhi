import 'package:flutter/material.dart';

import 'package:sakhi/core/theme/sakhi_design.dart';

/// The safety block shown on the partner setup screen: plain-language
/// explanation, the hard limits, and the helpline. Not a lecture — a
/// lifeline. Framing is always "someone you trust", never "your husband".
class SafetyNotice extends StatelessWidget {
  const SafetyNotice({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: sakhiCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.shield_outlined, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Your safety comes first',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _line(
            context,
            'Sharing is off until you turn it on. Nothing is shared '
            'until you generate a pairing code.',
          ),
          _line(
            context,
            'Only summaries leave this phone — never your logs, symptoms, '
            'moods, or notes.',
          ),
          _line(
            context,
            'Sharing ends automatically after the time you pick. '
            'You can stop it anytime with one tap.',
          ),
          if (!compact)
            _line(
              context,
              'Stopping blocks future updates. Anything already shown '
              "can't be taken back.",
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.call_outlined,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Need support? India Women Helpline: 181 '
                    '(24x7, free).',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (!compact) ...[
            const SizedBox(height: 8),
            Text(
              'If someone is pressuring you about this screen, you can '
              'leave right now — use Quick exit above. Nothing is shared '
              'until you choose.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: SakhiColors.muted,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _line(BuildContext context, String text) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '•  ',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
