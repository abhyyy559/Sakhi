import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/features/cycle_tracking/domain/irregularity_flags.dart';
import 'package:sakhi/features/cycle_tracking/domain/reminder_schedule.dart';

/// Builds ascending period starts from oldest-first [intervals], anchored
/// so the most recent start is [lastStart] (defaults to today).
List<DateTime> startsFromIntervals(List<int> intervals, {DateTime? lastStart}) {
  final anchor = DateTime(
    (lastStart ?? DateTime.now()).year,
    (lastStart ?? DateTime.now()).month,
    (lastStart ?? DateTime.now()).day,
  );
  final starts = <DateTime>[anchor];
  for (final len in intervals.reversed) {
    starts.add(starts.last.subtract(Duration(days: len)));
  }
  return starts.reversed.toList();
}

void main() {
  group('evaluateIrregularity', () {
    test('data gate: fewer than 6 cycles -> no flags, keep-logging hint', () {
      final eval = evaluateIrregularity(
        periodStartsAsc: startsFromIntervals([28, 28, 28, 28, 28]),
        ageRange: AgeRange.adult,
      );
      expect(eval.hasEnoughData, isFalse);
      expect(eval.completeCycles, 5);
      expect(eval.flags, isEmpty);
      expect(eval.adolescentNote, isFalse);
    });

    test('duplicate starts are dropped, not counted as short cycles', () {
      final base = startsFromIntervals([28, 28, 28, 28, 28, 28]);
      // Two accidental double-taps on "log period" must not produce 0-day
      // gaps that fire the frequent/variable clinical flags.
      final withDuplicates = <DateTime>[...base]
        ..insert(1, base.first)
        ..insert(4, base[2]);

      final eval = evaluateIrregularity(
        periodStartsAsc: withDuplicates,
        ageRange: AgeRange.adult,
      );
      expect(eval.hasEnoughData, isTrue);
      expect(eval.completeCycles, 6);
      expect(eval.flags, isEmpty);
    });

    test('a start inside the same bleeding episode is not a short cycle', () {
      final base = startsFromIntervals([28, 28, 28, 28, 28, 28]);
      // E.g. onboarding logged Oct 31 and a later entry landed on Nov 6.
      final withCloseStart = <DateTime>[
        ...base,
        base.last.add(const Duration(days: 6)),
      ]..sort();

      final eval = evaluateIrregularity(
        periodStartsAsc: withCloseStart,
        ageRange: AgeRange.adult,
      );
      expect(eval.hasEnoughData, isTrue);
      expect(eval.completeCycles, 6);
      expect(eval.flags, isEmpty);
    });

    test('data gate: exactly 6 cycles -> evaluation runs', () {
      final eval = evaluateIrregularity(
        periodStartsAsc: startsFromIntervals([28, 28, 28, 28, 28, 28]),
        ageRange: AgeRange.adult,
      );
      expect(eval.hasEnoughData, isTrue);
      expect(eval.completeCycles, 6);
      expect(eval.flags, isEmpty);
    });

    test('rule B boundary: range of exactly 9 days -> no flag', () {
      final eval = evaluateIrregularity(
        periodStartsAsc: startsFromIntervals([24, 24, 24, 24, 24, 33]),
        ageRange: AgeRange.adult,
      );
      expect(
        eval.flags.where((f) => f.kind == IrregularityFlagKind.highlyVariable),
        isEmpty,
      );
    });

    test('rule B boundary: range of 10 days -> highly variable flag', () {
      final eval = evaluateIrregularity(
        periodStartsAsc: startsFromIntervals([24, 24, 24, 24, 24, 34]),
        ageRange: AgeRange.adult,
      );
      final flags = eval.flags
          .where((f) => f.kind == IrregularityFlagKind.highlyVariable)
          .toList();
      expect(flags, hasLength(1));
      expect(flags.single.body, contains('ranged from 24 to 34 days'));
    });

    test('rule A boundary: 38-day cycles -> no flag; 39+ twice -> flag', () {
      final noFlag = evaluateIrregularity(
        periodStartsAsc: startsFromIntervals([38, 38, 28, 28, 28, 28]),
        ageRange: AgeRange.adult,
      );
      expect(
        noFlag.flags.where((f) => f.kind == IrregularityFlagKind.infrequent),
        isEmpty,
      );

      final flagged = evaluateIrregularity(
        periodStartsAsc: startsFromIntervals([39, 41, 28, 28, 28, 28]),
        ageRange: AgeRange.adult,
      );
      final flags = flagged.flags
          .where((f) => f.kind == IrregularityFlagKind.infrequent)
          .toList();
      expect(flags, hasLength(1));
      expect(flags.single.body, contains('longer than 38 days'));
      expect(flags.single.body, contains('longest was 41 days'));
    });

    test('rule A needs two long cycles, not one', () {
      final eval = evaluateIrregularity(
        periodStartsAsc: startsFromIntervals([45, 28, 28, 28, 28, 28]),
        ageRange: AgeRange.adult,
      );
      expect(
        eval.flags.where((f) => f.kind == IrregularityFlagKind.infrequent),
        isEmpty,
      );
    });

    test('rule D boundary: 24-day cycles -> no flag; 23 twice -> flag', () {
      final noFlag = evaluateIrregularity(
        periodStartsAsc: startsFromIntervals([24, 24, 28, 28, 28, 28]),
        ageRange: AgeRange.adult,
      );
      expect(
        noFlag.flags.where((f) => f.kind == IrregularityFlagKind.frequent),
        isEmpty,
      );

      final flagged = evaluateIrregularity(
        periodStartsAsc: startsFromIntervals([23, 22, 28, 28, 28, 28]),
        ageRange: AgeRange.adult,
      );
      final flags = flagged.flags
          .where((f) => f.kind == IrregularityFlagKind.frequent)
          .toList();
      expect(flags, hasLength(1));
      expect(flags.single.body, contains('shorter than 24 days'));
      expect(flags.single.body, contains('shortest was 22 days'));
    });

    test('rule C boundary: 90-day gap -> no flag; 91 -> long-gap flag', () {
      final now = DateTime.now();
      final noFlag = evaluateIrregularity(
        periodStartsAsc: startsFromIntervals([
          28,
          28,
          28,
          28,
          28,
          28,
        ], lastStart: now.subtract(const Duration(days: 90))),
        ageRange: AgeRange.adult,
        now: now,
      );
      expect(
        noFlag.flags.where((f) => f.kind == IrregularityFlagKind.longGap),
        isEmpty,
      );

      final flagged = evaluateIrregularity(
        periodStartsAsc: startsFromIntervals([
          28,
          28,
          28,
          28,
          28,
          28,
        ], lastStart: now.subtract(const Duration(days: 91))),
        ageRange: AgeRange.adult,
        now: now,
      );
      final flags = flagged.flags
          .where((f) => f.kind == IrregularityFlagKind.longGap)
          .toList();
      expect(flags, hasLength(1));
      // Benign causes are named before any medical suggestion.
      expect(flags.single.body, contains('pregnancy'));
      expect(flags.single.body, contains('A missed log is the most common'));
    });

    test('adolescent guard: under-18 gets the note, never flags', () {
      final eval = evaluateIrregularity(
        periodStartsAsc: startsFromIntervals([23, 45, 22, 44, 23, 46]),
        ageRange: AgeRange.under18,
      );
      expect(eval.hasEnoughData, isTrue);
      expect(eval.adolescentNote, isTrue);
      expect(eval.flags, isEmpty);
    });

    test('adolescent guard: undisclosed and unknown age also guarded', () {
      final wild = [23, 45, 22, 44, 23, 46];
      for (final age in [AgeRange.undisclosed, null]) {
        final eval = evaluateIrregularity(
          periodStartsAsc: startsFromIntervals(wild),
          ageRange: age,
        );
        expect(eval.adolescentNote, isTrue, reason: 'age=$age');
        expect(eval.flags, isEmpty, reason: 'age=$age');
      }
    });

    test('adult with wild data gets flags (guard off)', () {
      final eval = evaluateIrregularity(
        periodStartsAsc: startsFromIntervals([23, 45, 22, 44, 23, 46]),
        ageRange: AgeRange.adult,
      );
      expect(eval.adolescentNote, isFalse);
      expect(eval.flags, isNotEmpty);
    });

    test('multiple rules can fire together', () {
      final eval = evaluateIrregularity(
        periodStartsAsc: startsFromIntervals([23, 45, 23, 44, 28, 28]),
        ageRange: AgeRange.adult,
      );
      final kinds = eval.flags.map((f) => f.kind).toSet();
      expect(kinds, contains(IrregularityFlagKind.infrequent));
      expect(kinds, contains(IrregularityFlagKind.frequent));
      expect(kinds, contains(IrregularityFlagKind.highlyVariable));
    });

    test('copy safety: every flag is non-diagnosing and complete', () {
      final now = DateTime.now();
      final eval = evaluateIrregularity(
        periodStartsAsc: startsFromIntervals([
          23,
          45,
          23,
          44,
          28,
          28,
        ], lastStart: now.subtract(const Duration(days: 120))),
        ageRange: AgeRange.adult,
        now: now,
      );
      expect(eval.flags.length, 4); // A, B, D + long gap
      const banned = [
        'might have',
        'could be a manifestation',
        'signs of',
        'symptoms of',
        'risk score',
        'risk meter',
        '%',
      ];
      for (final flag in eval.flags) {
        for (final phrase in banned) {
          expect(flag.title, isNot(contains(phrase)), reason: flag.kind.name);
          expect(flag.body, isNot(contains(phrase)), reason: flag.kind.name);
        }
        // 'PCOS' appears exactly once: inside the allowed bridge sentence.
        expect('PCOS'.allMatches(flag.body).length, 1, reason: flag.kind.name);
        expect(flag.title, isNot(contains('PCOS')));
        // Mandatory closing lines.
        expect(
          flag.body,
          contains(
            "This isn't a diagnosis — it's just something we noticed in "
            'your logs. Nothing was uploaded or shared.',
          ),
        );
        expect(flag.body.toLowerCase(), contains('not medical advice'));
      }
    });
  });

  group('AgeRange storage round-trip', () {
    test('fromStorage/toStorage are inverses; unknown -> null', () {
      for (final range in AgeRange.values) {
        expect(AgeRange.fromStorage(range.toStorage()), range);
      }
      expect(AgeRange.fromStorage(null), isNull);
      expect(AgeRange.fromStorage('bogus'), isNull);
    });

    test('only adult allows flagging', () {
      expect(AgeRange.adult.flaggingAllowed, isTrue);
      expect(AgeRange.under18.flaggingAllowed, isFalse);
      expect(AgeRange.undisclosed.flaggingAllowed, isFalse);
    });
  });

  group('notification invariance: flags never leak into reminder copy', () {
    test('discreet reminders keep the exact neutral copy', () {
      final now = DateTime.now();
      final reminders = computeReminders(
        now: now,
        nextPeriodStart: now.add(const Duration(days: 3)),
        fertileWindowStart: now.add(const Duration(days: 10)),
        logNudgeDays: 2,
        discreet: true,
      );
      expect(reminders, isNotEmpty);
      for (final r in reminders) {
        expect(r.title, 'Sakhi');
        expect(r.body, 'A gentle reminder is waiting for you.');
      }
    });

    test('no flag text appears in any reminder (discreet or not)', () {
      final eval = evaluateIrregularity(
        periodStartsAsc: startsFromIntervals([23, 45, 23, 44, 28, 28]),
        ageRange: AgeRange.adult,
      );
      final flagTexts = [
        for (final f in eval.flags) ...[f.title, f.body],
      ];
      expect(flagTexts, isNotEmpty);

      final now = DateTime.now();
      for (final discreet in [true, false]) {
        final reminders = computeReminders(
          now: now,
          nextPeriodStart: now.add(const Duration(days: 3)),
          fertileWindowStart: now.add(const Duration(days: 10)),
          logNudgeDays: 2,
          discreet: discreet,
        );
        for (final r in reminders) {
          for (final text in flagTexts) {
            expect(r.title, isNot(contains(text)));
            expect(r.body, isNot(contains(text)));
          }
          // Belt and braces: health-signal keywords never in reminders.
          for (final keyword in ['irregular', 'PCOS', '38 days', '24 days']) {
            expect(r.title.toLowerCase(), isNot(contains(keyword)));
            expect(r.body.toLowerCase(), isNot(contains(keyword)));
          }
        }
      }
    });
  });
}
