import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/forecast.dart';
import 'package:sakhi/features/cycle_tracking/domain/reminder_schedule.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/daily_log_repository.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/forecast_panel.dart';
import 'package:sakhi/features/partner_mode/domain/partner_summary.dart';

void main() {
  final anchor = DateTime(2024, 2, 29);
  List<PeriodCycle> series(List<int> gaps) {
    final rows = [PeriodCycle(startDate: anchor)];
    for (final gap in gaps) {
      rows.add(
        PeriodCycle(startDate: calendarOffset(rows.last.startDate, gap)),
      );
    }
    return rows;
  }

  test('no data, future-only histories and early estimates are distinct', () {
    expect(CycleForecast.from([], anchor), isNull);
    expect(CycleForecast.from(series([]), calendarOffset(anchor, -1)), isNull);
    final f = CycleForecast.from(series([35, 36]), anchor)!;
    expect(f.evidence, ForecastEvidence.learning);
    expect(f.expected, DateTime(2024, 3, 28));
    expect(f.meanError, isNull);
    expect(f.samples, isEmpty);
    expect(predictedNextPeriod(series([35, 36]), from: anchor), f.expected);
    expect(predictedNextPeriod([], from: anchor, fallback: -1), f.expected);
  });

  test(
    'all forecast lengths use the same model for every phase and window',
    () {
      for (var length = 20; length <= 45; length++) {
        final rows = series(List.filled(6, length));
        final start = rows.last.startDate;
        final f = CycleForecast.from(rows, start)!;
        expect(f.length, length);
        expect(f.meanError, 0);
        expect(f.evidence, ForecastEvidence.consistent);
        expect(daysBetween(start, f.expected), length);
        final window = predictedFertileWindow(
          periodStart: start,
          cycleLength: length,
        );
        final phases = <CyclePhase>{};
        for (int d = 0; d < length; d++) {
          final day = calendarOffset(start, d);
          final phase = phaseForDay(
            cycleStart: start,
            date: day,
            cycleLength: length,
            periodLengthDays: 3,
          );
          phases.add(phase);
          if (phase == CyclePhase.ovulatory) {
            expect(
              !day.isBefore(window.start) && !day.isAfter(window.end),
              isTrue,
            );
          }
          if (d == length - 14) expect(phase, CyclePhase.ovulatory);
        }
        expect(phases, containsAll(CyclePhase.values));
        expect(windowDistance(f.expected, window.start, window.end), 'Passed');
        expect(forecastDistance(f.expected, f.expected), 'Today');
        expect(
          forecastDistance(calendarOffset(f.expected, -1), f.expected),
          'In 1 day',
        );
      }
    },
  );

  test(
    'bands widen with variation and omitted gaps, median resists outliers',
    () {
      final fixed = CycleForecast.from(
        series([28, 28, 28, 28]),
        DateTime(2026),
      )!;
      final variable = CycleForecast.from(
        series([28, 35, 28, 55, 28]),
        DateTime(2026),
      )!;
      expect(variable.excluded, 1);
      expect(variable.evidence, ForecastEvidence.variable);
      expect(variable.length, 28);
      expect(variable.halfWidth, greaterThan(fixed.halfWidth));
      expect(variable.meanError, closeTo((7 + 3 + 0) / 3, .01));
    },
  );

  test(
    '1,000 shuffled, noisy histories are stable and never use future starts',
    () {
      final random = Random(731);
      for (int i = 0; i < 1000; i++) {
        final rows = series(List.generate(14, (_) => random.nextInt(70)));
        final now = rows.last.startDate;
        final expected = CycleForecast.from(rows, now)!;
        final noisy = [
          ...rows,
          ...rows,
          PeriodCycle(startDate: calendarOffset(now, 35)),
        ]..shuffle(random);
        final f = CycleForecast.from(noisy, now)!;
        expect(f.expected, expected.expected);
        expect(f.length, inInclusiveRange(20, 45));
        expect(f.earliest.isAfter(f.start), isTrue);
        expect(f.latest.isAfter(f.expected), isTrue);
        expect(f.samples.length, lessThanOrEqualTo(6));
        expect(f.expected, predictedNextPeriod(noisy, from: now));
      }
    },
  );

  test(
    'pregnancy pause cannot synthesize predictions in a derived summary',
    () {
      final input = PartnerSummaryInput.derive(
        latestPeriodStart: anchor,
        avgCycleLength: 28,
        currentPeriodDates: [anchor],
        now: anchor,
        predictionsPaused: true,
      );
      expect(input.nextPeriodStart, isNull);
      expect(input.fertileStart, isNull);
      expect(input.ovulationDay, isNull);
      expect(input.pmsStart, isNull);
    },
  );

  test('concurrent starts are serialized and spans cannot overlap', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = CycleRepository(db.cycleDao);
    Future<bool> insert() async {
      try {
        await repo.addCycle(startDate: anchor);
        return true;
      } on CycleLogException {
        return false;
      }
    }

    expect(
      (await Future.wait([insert(), insert()])).where((v) => v),
      hasLength(1),
    );
    final first = (await repo.getCycles()).single;
    await repo.addCycle(startDate: calendarOffset(anchor, 30));
    await expectLater(
      repo.endCycle(first.id, calendarOffset(anchor, 30)),
      throwsA(isA<CycleLogException>()),
    );
    expect((await repo.getCycleById(first.id))!.endDate, isNull);
  });

  test(
    'a check-in rolls back on invalid severity and refuses future entries',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DailyLogRepository(db.dailyLogDao, clock: () => anchor);
      await repo.saveCheckIn(
        anchor,
        mood: 2,
        sleepHours: 8,
        symptoms: {'cramps': 3},
      );
      await expectLater(
        repo.saveCheckIn(anchor, mood: 5, symptoms: {'fatigue': 7}),
        throwsArgumentError,
      );
      final log = (await repo.getLogForDate(anchor))!;
      expect(log.mood, 2);
      expect(
        (await repo.getSymptomsForLog(log.id)).single.symptomType,
        'cramps',
      );
      await expectLater(
        repo.upsertLog(calendarOffset(anchor, 1)),
        throwsArgumentError,
      );
      await expectLater(
        repo.ensureLogForDate(calendarOffset(anchor, 1)),
        throwsArgumentError,
      );
      await repo.saveCheckIn(anchor, symptoms: {});
      expect((await repo.getLogForDate(anchor))!.sleepHours, isNull);
      expect(await repo.getSymptomsForLog(log.id), isEmpty);
    },
  );
}
