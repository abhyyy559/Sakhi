import 'package:flutter/material.dart';

import 'package:sakhi/core/theme/sakhi_design.dart';

/// Canonical symptom keys → display labels. Keys match the `symptomType`
/// column values in the `symptoms` Drift table.
const Map<String, String> canonicalSymptoms = {
  'cramps': 'Cramps',
  'headache': 'Headache',
  'bloating': 'Bloating',
  'cravings': 'Cravings',
  'acne': 'Acne',
  'backache': 'Backache',
  'nausea': 'Nausea',
  'breast_tenderness': 'Breast tenderness',
  'fatigue': 'Fatigue',
  'insomnia': 'Insomnia',
  'discharge_change': 'Discharge change',
  'spotting': 'Spotting',
};

/// Storage key for a user-entered symptom label (\"Lower back ache\" →
/// \"lower_back_ache\"). Lowercase alphanumerics joined by single underscores,
/// capped at 24 chars. Returns '' when nothing usable remains.
String symptomKeyFromLabel(String label) {
  final slug = label
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  if (slug.length <= 24) return slug;
  return slug.substring(0, 24).replaceAll(RegExp(r'_+$'), '');
}

/// Human label reconstructed from a slug key (\"back_ache\" → \"Back ache\").
/// Used when the user's own label is unavailable (e.g. a restored backup on a
/// fresh install, or a custom symptom later removed from the choices).
String symptomLabelFromKey(String key) {
  final words = key.split('_').where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return key;
  words[0] = words[0][0].toUpperCase() + words[0].substring(1);
  return words.join(' ');
}

/// The label to show for any symptom [key]: canonical label first, then the
/// user's custom label, then a reconstructed label from the key itself.
String displaySymptomLabel(String key, {String? customLabel}) =>
    canonicalSymptoms[key] ??
    (customLabel != null && customLabel.isNotEmpty
        ? customLabel
        : symptomLabelFromKey(key));

/// A selectable symptom chip with a 1–4 severity dot row.
///
/// - Tap the chip body → [onTap] (toggle selection).
/// - Tap an individual dot → [onSeverityTap] with the chosen severity.
///   When [onSeverityTap] is null the dots are display-only.
///
/// Soft-UI styling: white card with a soft shadow when idle,
/// phase-tinted when selected.
class SymptomChip extends StatelessWidget {
  const SymptomChip({
    super.key,
    required this.label,
    required this.selected,
    this.severity = 1,
    required this.accent,
    required this.onTap,
    this.onSeverityTap,
  }) : assert(severity >= 1 && severity <= 4);

  final String label;
  final bool selected;

  /// 1 = mild … 4 = severe. Only meaningful when [selected].
  final int severity;

  /// Phase color used for the selected tint.
  final Color accent;
  final VoidCallback onTap;
  final ValueChanged<int>? onSeverityTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = selected ? accent.withValues(alpha: 0.14) : SakhiColors.card;
    final border = selected
        ? accent
        : SakhiColors.border.withValues(alpha: 0.9);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border, width: selected ? 1.5 : 1),
            boxShadow: selected
                ? const [SakhiShadows.softSm]
                : const [
                    BoxShadow(
                      color: Color(0x0A0F172A),
                      blurRadius: 10,
                      offset: Offset(0, 2),
                    ),
                  ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? SakhiColors.text : SakhiColors.muted,
                ),
                textAlign: TextAlign.center,
              ),
              if (selected) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(4, (i) {
                    final level = i + 1;
                    final filled = level <= severity;
                    final dot = AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: filled ? 11 : 9,
                      height: filled ? 11 : 9,
                      margin: const EdgeInsets.symmetric(horizontal: 3.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled ? accent : SakhiColors.border,
                        boxShadow: filled
                            ? [
                                BoxShadow(
                                  color: accent.withValues(alpha: 0.35),
                                  blurRadius: 6,
                                ),
                              ]
                            : null,
                      ),
                    );
                    if (onSeverityTap == null) return dot;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSeverityTap!(level),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 6,
                        ),
                        child: dot,
                      ),
                    );
                  }),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
