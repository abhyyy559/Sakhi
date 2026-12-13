import 'package:flutter/material.dart';

import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/features/partner_mode/domain/partner_summary.dart';

/// "What they see": renders a [PartnerSummary] exactly as the partner's
/// phone shows it. The single most trust-building UI in the feature — the
/// owner can verify at any time that the shared view contains nothing
/// beyond the consented fields.
///
/// Also used by the golden screenshot test, so keep the layout stable.
class MirrorPreview extends StatelessWidget {
  const MirrorPreview({
    super.key,
    required this.summary,
    this.viewerName,
    this.received = false,
  });

  final PartnerSummary summary;
  final String? viewerName;
  final bool received;

  @override
  Widget build(BuildContext context) {
    final fields = Map<String, dynamic>.from(
      summary.fields['fields'] as Map? ?? {},
    );
    return Container(
      decoration: BoxDecoration(
        color: SakhiColors.card,
        borderRadius: BorderRadius.circular(Redesign.radius),
        border: Border.all(color: Redesign.hairline),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  color: Redesign.mintSurface,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.visibility_outlined,
                  size: 16,
                  color: Color(0xFF4F7A63),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  received
                      ? 'Shared summary'
                      : viewerName == null
                      ? 'What they see'
                      : 'What $viewerName sees',
                  style: TextStyle(
                    fontFamily: 'Fraunces',
                    fontFamilyFallback: ['serif'],
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
                    color: Redesign.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            received
                ? 'These are the fields included in the last update.'
                : 'Exactly this — nothing more, nothing less.',
            style: TextStyle(fontSize: 13, color: Redesign.muted),
          ),
          const SizedBox(height: 14),
          if (fields.isEmpty)
            _emptyState()
          else ...[
            for (final entry in fields.entries)
              _fieldRow(entry.key, entry.value),
          ],
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: Redesign.mintSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        received
            ? 'No fields were included in this update.'
            : 'Nothing selected — the partner would see an empty view.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 14,
          color: Redesign.muted,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }

  Widget _fieldRow(String field, dynamic value) {
    final info = PartnerFieldInfo.all[field];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Redesign.hairline)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  info?.title ?? field,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Redesign.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _humanize(field, value, received: received),
                  style: TextStyle(fontSize: 14, color: Redesign.muted),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.check_circle_outline,
            color: Color(0xFF4F7A63),
            size: 20,
          ),
        ],
      ),
    );
  }

  /// Plain-language rendering of each shared field — the same copy the
  /// partner's phone shows.
  static String _humanize(
    String field,
    dynamic value, {
    required bool received,
  }) {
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
        // A saved snapshot can be weeks old. Its date remains meaningful;
        // relative words such as 'tomorrow' belonged to the day it was sent.
        final when = !received && due is int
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
