import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/features/widgets/domain/widget_snapshot.dart';

void main() {
  final now = DateTime(2026, 11, 30, 9);

  group('buildWidgetSnapshot', () {
    test('discreet by default reveals no health detail', () {
      final s = buildWidgetSnapshot(
        now: now,
        phase: 'Menstrual',
        cycleDay: 3,
        nextPeriodInDays: 2,
      );
      expect(s.discreet, isTrue);
      expect(s.headline, 'Sakhi');
      expect(s.phaseLabel, '');
      expect(s.cycleDay, isNull);
      expect(s.nextPeriodLabel, '');
      // never any health text leaking
      final text = '${s.headline} ${s.subline} ${s.nextPeriodLabel}'
          .toLowerCase();
      expect(text, isNot(contains('menstrual')));
      expect(text, isNot(contains('period')));
      expect(text, isNot(contains('day')));
    });

    test('not-medical is always on', () {
      expect(buildWidgetSnapshot(now: now).notMedical, isTrue);
      expect(buildWidgetSnapshot(now: now, discreet: false).notMedical, isTrue);
    });

    test('non-discreet shows phase + day + honest next-period estimate', () {
      final s = buildWidgetSnapshot(
        now: now,
        discreet: false,
        phase: 'Follicular',
        cycleDay: 8,
        nextPeriodInDays: 12,
      );
      expect(s.headline, 'Follicular · Day 8');
      expect(s.phaseLabel, 'Follicular');
      expect(s.cycleDay, 8);
      expect(s.nextPeriodLabel, 'Next period in 12 days');
      expect(s.subline.toLowerCase(), contains('not medical advice'));
    });

    test('singular day', () {
      final s = buildWidgetSnapshot(
        now: now,
        discreet: false,
        nextPeriodInDays: 1,
      );
      expect(s.nextPeriodLabel, 'Next period in 1 day');
    });

    test('pregnancy pauses predictions, never claims otherwise', () {
      final s = buildWidgetSnapshot(
        now: now,
        discreet: false,
        pregnant: true,
        cycleDay: 14,
        phase: 'Ovulatory',
        nextPeriodInDays: 4,
      );
      expect(s.nextPeriodLabel, 'Predictions paused');
      expect(s.cycleDay, isNull);
      expect(s.phaseLabel, isEmpty);
      expect(s.subline, contains('Pregnancy mode'));
      expect(s.subline, contains('not medical advice'));
      expect(s.nextPeriodLabel.toLowerCase(), isNot(contains('period in')));
    });

    test('unknown phase/day degrade honestly, no invented values', () {
      final s = buildWidgetSnapshot(now: now, discreet: false);
      expect(s.headline, 'Sakhi');
      expect(s.phaseLabel, '');
      expect(s.cycleDay, isNull);
      expect(s.nextPeriodLabel, '');
    });

    test('never claims measured hormones or diagnosis', () {
      final s = buildWidgetSnapshot(now: now, discreet: false, phase: 'Luteal');
      final text = '${s.headline} ${s.subline} ${s.nextPeriodLabel}'
          .toLowerCase();
      expect(text, isNot(contains('diagnos')));
      expect(text, isNot(contains('measured')));
      expect(text, isNot(contains('guarantee')));
    });
  });
}
