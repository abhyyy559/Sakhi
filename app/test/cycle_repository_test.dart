import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';

/// Regression tests for the period-start guard and the delete escape hatch.
///
/// Logging two starts six days apart (onboarding + a later edit, or a
/// mistyped date) used to paint a ten-day menstrual smear on the calendar.
/// The repository now rejects such writes with a user-safe message.
void main() {
  late AppDatabase db;
  late CycleRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = CycleRepository(db.cycleDao);
    addTearDown(db.close);
  });

  DateTime daysAgo(int days) =>
      normalizeDate(DateTime.now().subtract(Duration(days: days)));

  test('rejects a second start within ten days', () async {
    await repo.addCycle(startDate: daysAgo(30));

    await expectLater(
      () => repo.addCycle(startDate: daysAgo(24)),
      throwsA(
        isA<CycleLogException>().having(
          (e) => e.message,
          'message',
          allOf(contains('one period'), contains('Delete that log')),
        ),
      ),
    );
    expect((await repo.getCycles()).length, 1);
  });

  test('rejects an earlier start inside the same window', () async {
    await repo.addCycle(startDate: daysAgo(20));

    // Two days earlier is the same bleeding episode; accepting it would move
    // the phase backwards mid-period.
    await expectLater(
      () => repo.addCycle(startDate: daysAgo(22)),
      throwsA(isA<CycleLogException>()),
    );
    expect((await repo.getCycles()).length, 1);
  });

  test(
    'simultaneous starts within the same episode commit only once',
    () async {
      final accepted = await Future.wait([
        for (final n in [30, 29])
          repo
              .addCycle(startDate: daysAgo(n))
              .then(
                (_) => true,
                onError: (Object error) {
                  expect(error, isA<CycleLogException>());
                  return false;
                },
              ),
      ]);
      expect(accepted.where((saved) => saved), hasLength(1));
      expect(await repo.getCycles(), hasLength(1));
    },
  );

  test('accepts starts ten or more days apart', () async {
    await repo.addCycle(startDate: daysAgo(41));
    await repo.addCycle(startDate: daysAgo(30));

    expect((await repo.getCycles()).length, 2);
  });

  test('rejects a duplicate start on the same day', () async {
    await repo.addCycle(startDate: daysAgo(10));

    await expectLater(
      () => repo.addCycle(startDate: daysAgo(10)),
      throwsA(isA<CycleLogException>()),
    );
    expect((await repo.getCycles()).length, 1);
  });

  test('deleteCycle removes only the requested log', () async {
    final first = await repo.addCycle(startDate: daysAgo(41));
    await repo.addCycle(startDate: daysAgo(13));

    await repo.deleteCycle(first);

    final remaining = await repo.getCycles();
    expect(remaining, hasLength(1));
    expect(remaining.single.startDate, daysAgo(13));
  });
}
