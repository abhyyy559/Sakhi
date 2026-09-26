import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/hormone_curves.dart';
import 'package:sakhi/features/cycle_tracking/domain/phase_hormone_content.dart';

/// All user-facing hormone strings, for the banned-phrase scan.
List<String> _allHormoneStrings() {
  final strings = <String>[
    hormoneHonestyLine,
    hormoneTemplateCaveat,
    hormonePrivacyLine,
    hormoneNotMedicalAdvice,
    irregularHormoneBanner,
  ];
  for (final content in kPhaseHormoneContent.values) {
    strings.add(content.whatsHappening);
    for (final notice in content.notices) {
      strings.add(notice.text);
      strings.add(notice.grade.label);
    }
  }
  for (final hormone in HormoneId.values) {
    strings.add(hormone.displayName);
  }
  return strings;
}

void main() {
  group('hormone curve data sanity', () {
    test('has exactly the 10 textbook sample points', () {
      expect(kHormoneCurvePoints.map((p) => p.day).toList(), [
        1,
        4,
        7,
        10,
        12,
        13,
        14,
        17,
        21,
        28,
      ]);
    });

    test('all levels are integers in 0..100 (no false precision)', () {
      for (final p in kHormoneCurvePoints) {
        for (final v in [
          p.estrogen,
          p.progesterone,
          p.lh,
          p.fsh,
          p.testosterone,
        ]) {
          expect(v, inInclusiveRange(0, 100));
        }
      }
    });

    test('each hormone is normalized to its own peak (reaches 100)', () {
      for (final hormone in HormoneId.values) {
        final max = kHormoneCurvePoints
            .map((p) => hormone.levelOn(p.day))
            .reduce((a, b) => a > b ? a : b);
        expect(max, 100, reason: '${hormone.displayName} never peaks');
      }
    });

    test('estrogen peaks around day 12', () {
      expect(HormoneId.estrogen.levelOn(12), 100);
    });

    test('LH spikes at day 13', () {
      expect(HormoneId.lh.levelOn(13), 100);
      // And it is a spike: low on both sides.
      expect(HormoneId.lh.levelOn(12), lessThan(50));
      expect(HormoneId.lh.levelOn(17), lessThan(20));
    });

    test('progesterone dominates at day 21', () {
      expect(HormoneId.progesterone.levelOn(21), 100);
      // Near-zero before ovulation.
      expect(HormoneId.progesterone.levelOn(7), lessThan(15));
    });

    test('only testosterone is marked approximate', () {
      for (final hormone in HormoneId.values) {
        expect(
          hormone.isApproximate,
          hormone == HormoneId.testosterone,
          reason: hormone.displayName,
        );
      }
    });

    test('levelOn throws for unknown sample days', () {
      expect(() => HormoneId.estrogen.levelOn(2), throwsArgumentError);
    });
  });

  group('phase windows match the app phase model', () {
    test('windows are contiguous and cover days 1..28', () {
      expect(phaseDayWindow(CyclePhase.menstrual), (start: 1, end: 5));
      expect(phaseDayWindow(CyclePhase.follicular), (start: 6, end: 13));
      expect(phaseDayWindow(CyclePhase.ovulatory), (start: 14, end: 16));
      expect(phaseDayWindow(CyclePhase.luteal), (start: 17, end: 28));
    });

    test('sample days inside each window agree with phaseForDay', () {
      final now = DateTime(2026, 9, 26);
      final cycleStart = DateTime(2026, 9, 1); // day 1 = Sep 1
      for (final phase in CyclePhase.values) {
        final w = phaseDayWindow(phase);
        for (var day = w.start; day <= w.end; day++) {
          // phaseForDay maps day-of-cycle; spot-check window edges.
          expect(
            phaseForDay(
              cycleStart: cycleStart,
              date: cycleStart.add(Duration(days: day - 1)),
            ),
            phase,
            reason: 'day $day should be ${phase.displayName}',
          );
        }
      }
      expect(now.year, 2026); // keeps the DateTime import meaningful
    });
  });

  group('content completeness', () {
    test('all four phases have content with graded notices', () {
      expect(kPhaseHormoneContent.keys.toSet(), CyclePhase.values.toSet());
      for (final content in kPhaseHormoneContent.values) {
        expect(content.whatsHappening, isNotEmpty);
        expect(content.notices.length, inInclusiveRange(2, 5));
        for (final notice in content.notices) {
          expect(notice.text, isNotEmpty);
        }
      }
    });

    test('every evidence grade is used at least once', () {
      final used = <EvidenceGrade>{};
      for (final content in kPhaseHormoneContent.values) {
        for (final notice in content.notices) {
          used.add(notice.grade);
        }
      }
      expect(used, EvidenceGrade.values.toSet());
    });
  });

  group('copy safety', () {
    test('no banned phrases in any shipped hormone string', () {
      final violations = <String>[];
      for (final s in _allHormoneStrings()) {
        for (final banned in bannedHormonePhrases) {
          if (s.toLowerCase().contains(banned.toLowerCase())) {
            violations.add('"$banned" in: "$s"');
          }
        }
      }
      expect(violations, isEmpty, reason: violations.join('\n'));
    });

    test('no diagnosing language in shipped strings', () {
      const diagnosing = [
        'you have',
        'you might have',
        'you may have',
        'diagnos',
        'risk of',
        'risk score',
      ];
      for (final s in _allHormoneStrings()) {
        for (final phrase in diagnosing) {
          expect(
            s.toLowerCase().contains(phrase),
            isFalse,
            reason: '"$phrase" in: "$s"',
          );
        }
      }
    });

    test('honesty and not-medical-advice lines are present', () {
      expect(hormoneHonestyLine, contains('not your measured levels'));
      expect(hormoneHonestyLine, contains("doesn't test hormones"));
      expect(hormoneTemplateCaveat, contains('12%'));
      expect(
        hormoneNotMedicalAdvice.toLowerCase(),
        contains('not medical advice'),
      );
      expect(hormonePrivacyLine, contains('no personal data'));
    });
  });
}
