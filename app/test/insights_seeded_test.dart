import 'visual_harness.dart';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/database/database_provider.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/core/theme/app_theme.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/daily_log_repository.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/insights_screen.dart';

/// Seeded-data render test for Insights: four cycles with daily logs and
/// symptoms, so stats/history/flags/Echo all have real values to display.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadVisualFonts();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Insights renders seeded cycles with real numbers', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWith((ref) => db),
        nowProvider.overrideWithValue(DateTime(2026, 11, 24, 10)),
      ],
    );
    addTearDown(container.dispose);

    final cycles = container.read(cycleRepositoryProvider);
    final logs = container.read(dailyLogRepositoryProvider);
    final today = DateTime(2026, 11, 24);
    for (var c = 0; c < 4; c++) {
      final length = [26, 31, 28, 33][c];
      final start = today.subtract(Duration(days: 21 + (3 - c) * 29));
      final id = await cycles.addCycle(startDate: start);
      await cycles.endCycle(id, start.add(const Duration(days: 4)));
      for (var d = 0; d < length; d++) {
        if (d % 5 == 4) continue;
        final date = start.add(Duration(days: d));
        if (date.isAfter(today)) continue;
        final log = await logs.upsertLog(
          date,
          mood: 2 + (c + d) % 4,
          energy: 2 + (c + d) % 3,
          sleepHours: 5.5 + ((c + d) % 7) * 0.5,
          notes: null,
          clearNotes: true,
        );
        if (d < 5 && d % 2 == 0) {
          await logs.addSymptom(
            log.id,
            d == 0 ? 'Cramps' : 'Bloating',
            1 + (c % 3),
          );
        }
      }
    }

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildAppTheme(),
          debugShowCheckedModeBanner: false,
          home: const InsightsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Insights'), findsWidgets);
    // Four logged cycles: the average is a real number, not "Log 2+ periods".
    expect(find.text('Log 2+ periods'), findsNothing);
    expect(find.textContaining('days'), findsWidgets);
    // History stays collapsed on arrival. The teaser is one tap away.
    final list = find.byType(ListView).first;
    final history = find.text('History and symptoms');
    expect(find.text('Cycle Echo'), findsNothing);
    await tester.scrollUntilVisible(
      history,
      230,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(history);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Cycle Echo').first);
    await tester.pumpAndSettle();
    expect(find.text('Cycle Echo'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(history);
    await tester.pumpAndSettle();
    await tester.tap(history);
    await tester.pumpAndSettle();
    // Scroll back to the top for a stable golden.
    await tester.drag(list, const Offset(0, 4000));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/insights_seeded.png'),
    );
  });
}
