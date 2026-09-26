import 'package:flutter/material.dart';

import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/features/partner_mode/domain/partner_summary.dart';

/// "What they see": renders a [PartnerSummary] exactly as the partner's
/// phone shows it. The single most trust-building UI in the feature — the
/// owner can verify at any time that the shared view contains nothing
/// beyond the consented fields.
///
/// Also used by the golden screenshot test, so keep the layout stable.
class MirrorPreview extends StatelessWidget {
  const MirrorPreview({super.key, required this.summary, this.viewerName});

  final PartnerSummary summary;
  final String? viewerName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fields = Map<String, dynamic>.from(
      summary.fields['fields'] as Map? ?? {},
    );
    return Container(
      decoration: sakhiCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.visibility_outlined, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  viewerName == null
                      ? 'What they see'
                      : 'What $viewerName sees',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Exactly this — nothing more, nothing less.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: SakhiColors.muted,
            ),
          ),
          const SizedBox(height: 16),
          if (fields.isEmpty)
            _emptyState(theme)
          else ...[
            for (final entry in fields.entries)
              _fieldRow(theme, entry.key, entry.value),
          ],
        ],
      ),
    );
  }

  Widget _emptyState(ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: SakhiColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'Nothing selected — the partner would see an empty view.',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: SakhiColors.muted,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }

  Widget _fieldRow(ThemeData theme, String field, dynamic value) {
    final info = PartnerFieldInfo.all[field];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SakhiColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SakhiColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  info?.title ?? field,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _humanize(field, value),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: SakhiColors.muted,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.check_circle_outline,
            color: theme.colorScheme.primary,
            size: 20,
          ),
        ],
      ),
    );
  }

  /// Plain-language rendering of each shared field — the same copy the
  /// partner's phone shows.
  static String _humanize(String field, dynamic value) {
    String date(String iso) {
      final parts = iso.split('-');
      const months = [
        '',
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      final m = int.tryParse(parts[1]) ?? 1;
      return '${parts[2].replaceFirst(RegExp('^0'), '')} '
          '${months[m.clamp(1, 12)]} ${parts[0]}';
    }

    switch (field) {
      case PartnerFields.nextPeriodEta:
        final map = Map<String, dynamic>.from(value as Map);
        final due = map['due_in_days'];
        final when = due is int
            ? due == 0
                  ? 'today'
                  : due == 1
                  ? 'tomorrow'
                  : due > 0
                  ? 'in $due days'
                  : '${-due} days ago'
            : '';
        return 'Expected ${date(map['date'] as String)}'
            '${when.isEmpty ? '' : ' ($when)'}';
      case PartnerFields.periodDates:
        final dates = (value as List).cast<String>();
        if (dates.isEmpty) return 'No period days yet';
        if (dates.length == 1) return date(dates.first);
        return '${date(dates.first)} – ${date(dates.last)} '
            '(${dates.length} days)';
      case PartnerFields.fertileWindow:
        final map = Map<String, dynamic>.from(value as Map);
        return '${date(map['start'] as String)} – ${date(map['end'] as String)}';
      case PartnerFields.ovulationDay:
        final map = Map<String, dynamic>.from(value as Map);
        return 'Around ${date(map['date'] as String)} (estimate)';
      case PartnerFields.pmsWindow:
        final map = Map<String, dynamic>.from(value as Map);
        return '${date(map['start'] as String)} – ${date(map['end'] as String)}';
      default:
        return value.toString();
    }
  }
}
