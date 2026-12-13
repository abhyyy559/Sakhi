import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/insight_engine.dart';
import 'package:sakhi/features/wellness/domain/movement_catalog.dart';

void main() {
  group('recommendMovements', () {
    test('never returns more than the limit', () {
      final result = recommendMovements(limit: 3);
      expect(result.length, 3);
    });

    test('pregnancy mode keeps only pregnancy-safe movements', () {
      final result = recommendMovements(
        health: const HealthContext(pregnant: true),
        limit: 100,
      );
      expect(result, isNotEmpty);
      expect(result.every((m) => m.pregnancySafe), isTrue);
      expect(result.every((m) => !m.pregnancyOnly || m.pregnancySafe), isTrue);
    });

    test('pregnancy-only movements are hidden when not pregnant', () {
      final result = recommendMovements(limit: 100);
      expect(result.any((m) => m.pregnancyOnly), isFalse);
    });

    test('menstrual phase surfaces gentle options first', () {
      final result = recommendMovements(phase: CyclePhase.menstrual);
      expect(result.first.intensity, MovementIntensity.gentle);
    });

    test('ovulatory phase includes a stronger option in the top set', () {
      final result = recommendMovements(phase: CyclePhase.ovulatory, limit: 4);
      expect(
        result.any((m) => m.intensity == MovementIntensity.strong),
        isTrue,
      );
    });

    test(
      'a self-reported condition does not silently filter the catalogue',
      () {
        final without = recommendMovements(limit: 100);
        final withCondition = recommendMovements(
          health: const HealthContext(conditions: {'PCOS'}),
          limit: 100,
        );
        expect(withCondition.map((m) => m.id), without.map((m) => m.id));
      },
    );

    test('every catalogue entry has a non-empty description', () {
      for (final movement in movementCatalog) {
        expect(movement.description.trim(), isNotEmpty, reason: movement.id);
        expect(movement.minutes, greaterThan(0), reason: movement.id);
      }
    });
  });
}
