import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/theme/app_theme.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/hormone_curves.dart';
import 'package:sakhi/features/cycle_tracking/domain/irregularity_flags.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/age_range_provider.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/phase_hormone_screen.dart';

/// Seven period starts (six intervals): two over 38 days -> the
/// infrequent + highly-variable flags are active for an adult.
List<Cycle> _flaggedCycles() {
  final today = DateTime.now();
  final latest = DateTime(
    today.year,
    today.month,
    today.day,
  ).subtract(const Duration(days: 20)); // day 21 -> luteal
  const gaps = [28, 28, 45, 28, 28, 42];
  var start = latest;
  final starts = <DateTime>[start];
  for (final gap in gaps.reversed) {
    start = start.subtract(Duration(days: gap));
    starts.add(start);
  }
  var id = 0;
  return [
    for (final s in starts.reversed)
      Cycle(
        id: id++,
        startDate: s,
        endDate: s.add(const Duration(days: 4)),
        createdAt: s,
        updatedAt: s,
      ),
  ];
}

Future<void> _pumpScreen(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        cyclesStreamProvider.overrideWith(
          (ref) => Stream.value(_flaggedCycles()),
        ),
        ageRangeProvider.overrideWith((ref) async => AgeRange.adult),
      ],
      child: MaterialApp(
        theme: buildAppTheme(),
        debugShowCheckedModeBanner: false,
        home: const PhaseHormoneScreen(),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  group('PhaseHormoneScreen', () {
    testWidgets('adopts current phase from cycle data, not menstrual default', (
      tester,
    ) async {
      await _pumpScreen(tester);

      // Latest start was 20 days ago -> day 21 -> luteal, even though the
      // stream had not emitted on first build (cold navigation).
      expect(find.text('Luteal phase'), findsOneWidget);
    });

    testWidgets(
      'banner dismissal survives phase switches but returns on next visit',
      (tester) async {
        await _pumpScreen(tester);
        expect(find.text(irregularHormoneBanner), findsOneWidget);

        // Dismiss for this visit.
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pump();
        expect(find.text(irregularHormoneBanner), findsNothing);

        // Switch phase: the caveat must NOT come back within the same visit.
        await tester.tap(find.text('Follicular'));
        await tester.pump();
        expect(find.text('Follicular phase'), findsOneWidget);
        expect(find.text(irregularHormoneBanner), findsNothing);

        // A fresh visit (screen unmounted and remounted, as on a real
        // re-navigation) brings the caveat back.
        await tester.pumpWidget(const SizedBox());
        await _pumpScreen(tester);
        expect(find.text(irregularHormoneBanner), findsOneWidget);
      },
    );

    testWidgets('deep-link phase is honored over stream adoption', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            cyclesStreamProvider.overrideWith(
              (ref) => Stream.value(_flaggedCycles()),
            ),
            ageRangeProvider.overrideWith((ref) async => AgeRange.adult),
          ],
          child: MaterialApp(
            theme: buildAppTheme(),
            debugShowCheckedModeBanner: false,
            // Cycle data says luteal, but the deep link wins and stays.
            home: const PhaseHormoneScreen(initialPhase: CyclePhase.menstrual),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Menstrual phase'), findsOneWidget);
    });
  });
}
