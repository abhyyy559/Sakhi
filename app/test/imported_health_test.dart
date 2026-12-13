import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/features/cycle_tracking/domain/imported_health.dart';

void main() {
  test('empty when nothing imported', () {
    const s = ImportedHealthSummary();
    expect(s.isEmpty, isTrue);
    expect(importedHealthLines(s), isEmpty);
  });

  test('only present fields render; nothing invented', () {
    const s = ImportedHealthSummary(steps: 8000, sleepHours: 7.5);
    final lines = importedHealthLines(s);
    expect(lines, contains('Steps: 8000'));
    expect(lines, contains('Sleep: 7.5 h'));
    expect(lines.join(' ').toLowerCase(), isNot(contains('calor')));
    expect(lines.join(' ').toLowerCase(), isNot(contains('heart')));
  });

  test('water is liters from source; exercise minutes', () {
    const s = ImportedHealthSummary(hydrationLiters: 1.5, exerciseMinutes: 30);
    expect(importedHealthLines(s), contains('Water: 1.5 L'));
    expect(importedHealthLines(s), contains('Exercise: 30 min'));
  });

  test('not medical label', () {
    expect(
      ImportedHealthSummary.notMedical.toLowerCase(),
      contains('not medical'),
    );
    expect(
      ImportedHealthSummary.notMedical.toLowerCase(),
      isNot(contains('diagnos')),
    );
  });
}
