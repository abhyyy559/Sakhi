import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/features/cycle_tracking/domain/insight_engine.dart';
import 'package:sakhi/features/cycle_tracking/domain/irregularity_flags.dart';

/// Builds [count] periods starting every [gap] days, each bleeding for
/// [bleedDays] days (inclusive).
List<InsightCycle> _cycles({
  required DateTime firstStart,
  int count = 3,
  int gap = 28,
  int bleedDays = 5,
}) {
  return [
    for (var i = 0; i < count; i++)
      InsightCycle(
        start: firstStart.add(Duration(days: gap * i)),
        end: firstStart.add(Duration(days: gap * i + bleedDays - 1)),
      ),
  ];
}

void main() {
  final now = DateTime(2026, 6, 1);

  group('insight ranking', () {
    test('score is relevance × novelty × confidence × recency', () {
      const insight = Insight(
        id: 'x',
        category: InsightCategory.cycle,
        title: 't',
        body: 'b',
        evidence: 'e',
        confidence: InsightConfidence.clear,
        relevance: 0.5,
        novelty: 0.5,
        ageDays: 0,
        priority: 0,
      );
      expect(insight.score, closeTo(0.5 * 0.5 * 0.9, 1e-9));
      expect(insight.recencyWeight, 1.0);
    });

    test('recency decays with age and never drops below 0.2', () {
      const fresh = Insight(
        id: 'a',
        category: InsightCategory.cycle,
        title: 't',
        body: 'b',
        evidence: 'e',
        confidence: InsightConfidence.clear,
        relevance: 1,
        novelty: 1,
        ageDays: 0,
        priority: 0,
      );
      const old = Insight(
        id: 'b',
        category: InsightCategory.cycle,
        title: 't',
        body: 'b',
        evidence: 'e',
        confidence: InsightConfidence.clear,
        relevance: 1,
        novelty: 1,
        ageDays: 900,
        priority: 0,
      );
      expect(fresh.score, greaterThan(old.score));
      expect(old.recencyWeight, 0.2);
    });

    test('feed is sorted by score and capped at six cards', () {
      final feed = buildInsightFeed(
        cycles: _cycles(
          firstStart: DateTime(2025, 1, 1),
          count: 8,
          gap: 30,
          bleedDays: 5,
        ),
        symptomCounts: const {'Cramps': 7, 'Headache': 4, 'Bloating': 3},
        now: now,
        ageRange: AgeRange.adult,
        lastLogDate: now,
      );
      expect(feed.insights.length, lessThanOrEqualTo(6));
      for (var i = 1; i < feed.insights.length; i++) {
        expect(
          feed.insights[i - 1].score,
          greaterThanOrEqualTo(feed.insights[i].score),
        );
      }
    });

    test('at most two cards share a category', () {
      final feed = buildInsightFeed(
        cycles: _cycles(
          firstStart: DateTime(2025, 1, 1),
          count: 8,
          gap: 30,
          bleedDays: 5,
        ),
        symptomCounts: const {'Cramps': 7},
        now: now,
        ageRange: AgeRange.adult,
        lastLogDate: now,
      );
      final counts = <InsightCategory, int>{};
      for (final insight in feed.insights) {
        counts[insight.category] = (counts[insight.category] ?? 0) + 1;
      }
      expect(counts.values.every((n) => n <= 2), isTrue);
    });
  });

  group('honest copy', () {
    test('every insight is labelled as not medical advice or general info', () {
      final feed = buildInsightFeed(
        cycles: _cycles(
          firstStart: DateTime(2025, 1, 1),
          count: 4,
          gap: 29,
          bleedDays: 2,
        ),
        symptomCounts: const {'Cramps': 5},
        now: now,
        ageRange: AgeRange.adult,
        lastLogDate: now,
      );
      expect(feed.insights, isNotEmpty);
      for (final insight in feed.insights) {
        final text = '${insight.title} ${insight.body}'.toLowerCase();
        expect(
          text.contains('not medical advice') ||
              text.contains('general information') ||
              text.contains('not a diagnosis') ||
              text.contains('not medical'),
          isTrue,
          reason: 'Missing honesty footer on ${insight.id}: ${insight.body}',
        );
      }
    });

    test('no insight claims to measure hormones', () {
      final feed = buildInsightFeed(
        cycles: _cycles(
          firstStart: DateTime(2025, 1, 1),
          count: 4,
          gap: 29,
          bleedDays: 2,
        ),
        symptomCounts: const {},
        now: now,
        ageRange: AgeRange.adult,
        lastLogDate: now,
      );
      for (final insight in feed.insights) {
        expect(
          insight.body.toLowerCase(),
          isNot(contains('we measured')),
          reason: insight.id,
        );
      }
    });
  });

  group('period length', () {
    test(
      'a 2-day logged bleed produces a short-bleed card, not a long one',
      () {
        final feed = buildInsightFeed(
          cycles: _cycles(
            firstStart: DateTime(2025, 1, 1),
            count: 4,
            gap: 28,
            bleedDays: 2,
          ),
          symptomCounts: const {},
          now: now,
          ageRange: AgeRange.adult,
          lastLogDate: now,
        );
        final ids = feed.insights.map((i) => i.id).toList();
        expect(ids, contains('short_bleed'));
        expect(ids, isNot(contains('long_bleed')));
      },
    );

    test('a 9-day logged bleed produces a long-bleed card', () {
      final feed = buildInsightFeed(
        cycles: _cycles(
          firstStart: DateTime(2025, 1, 1),
          count: 4,
          gap: 28,
          bleedDays: 9,
        ),
        symptomCounts: const {},
        now: now,
        ageRange: AgeRange.adult,
        lastLogDate: now,
      );
      final ids = feed.insights.map((i) => i.id).toList();
      expect(ids, contains('long_bleed'));
      expect(ids, isNot(contains('short_bleed')));
    });
  });

  group('age and flags', () {
    test('under 18 gets the adolescent note, never FIGO flags', () {
      final feed = buildInsightFeed(
        cycles: _cycles(
          firstStart: DateTime(2025, 1, 1),
          count: 8,
          gap: 45,
          bleedDays: 5,
        ),
        symptomCounts: const {},
        now: now,
        ageRange: AgeRange.under18,
        lastLogDate: now,
      );
      final ids = feed.insights.map((i) => i.id).toList();
      expect(ids, contains('adolescent_rhythm'));
      expect(ids.where((id) => id.startsWith('flag_')), isEmpty);
    });

    test('adults with 2 of 6 cycles over 38 days get the infrequent flag', () {
      final feed = buildInsightFeed(
        cycles: _cycles(
          firstStart: DateTime(2025, 1, 1),
          count: 8,
          gap: 45,
          bleedDays: 5,
        ),
        symptomCounts: const {},
        now: now,
        ageRange: AgeRange.adult,
        lastLogDate: now,
      );
      final ids = feed.insights.map((i) => i.id).toList();
      expect(ids, contains('flag_infrequent'));
      expect(ids, isNot(contains('adolescent_rhythm')));
    });
  });

  group('context', () {
    test('pregnancy mode ranks first and pauses the framing', () {
      final feed = buildInsightFeed(
        cycles: _cycles(
          firstStart: DateTime(2025, 1, 1),
          count: 4,
          gap: 28,
          bleedDays: 5,
        ),
        symptomCounts: const {'Cramps': 6},
        now: now,
        ageRange: AgeRange.adult,
        health: const HealthContext(pregnant: true),
        lastLogDate: now,
      );
      expect(feed.insights.first.id, 'pregnancy_mode');
      expect(feed.insights.first.body, contains('paused'));
    });

    test('self-reported conditions are context, never interpreted', () {
      final feed = buildInsightFeed(
        cycles: _cycles(
          firstStart: DateTime(2025, 1, 1),
          count: 4,
          gap: 28,
          bleedDays: 5,
        ),
        symptomCounts: const {},
        now: now,
        ageRange: AgeRange.adult,
        health: const HealthContext(conditions: {'PCOS'}),
        lastLogDate: now,
      );
      final condition = feed.insights.firstWhere(
        (i) => i.id == 'condition_context',
      );
      expect(condition.body, contains('does not interpret'));
      expect(condition.body, contains('PCOS'));
    });

    test('an empty log still gets a gentle first-check-in card', () {
      final feed = buildInsightFeed(
        cycles: const [],
        symptomCounts: const {},
        now: now,
      );
      expect(feed.insights.map((i) => i.id), contains('first_log'));
    });

    test('a 3+ day gap gets a no-pressure nudge, not streak shaming', () {
      final feed = buildInsightFeed(
        cycles: _cycles(
          firstStart: DateTime(2025, 1, 1),
          count: 4,
          gap: 28,
          bleedDays: 5,
        ),
        symptomCounts: const {},
        now: now,
        lastLogDate: now.subtract(const Duration(days: 5)),
      );
      final nudge = feed.insights.firstWhere((i) => i.id == 'log_gap');
      expect(nudge.title, contains('no pressure'));
      expect(nudge.body.toLowerCase(), isNot(contains('streak')));
    });
  });
}
