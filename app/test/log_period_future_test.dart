import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/database/database_provider.dart';
import 'package:sakhi/core/theme/app_theme.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/log_period_screen.dart';

/// Regression tests for the "Day 1 instead of 11" report.
///
/// The old Log screen clamped a future selected date to *today* and then
/// started a new cycle at today's date. Merely viewing a future day and
/// tapping "Log period start" therefore reset Home to Day 1 behind the
/// user's back. Future dates cannot create entries.
void main() {
  final now = DateTime(2026, 11, 30, 9, 0);
  final lastStart = DateTime(2026, 11, 20);
  final lastEnd = DateTime(2026, 11, 24);

  final cycle = Cycle(
    id: 1,
    startDate: lastStart,
    endDate: lastEnd,
    createdAt: lastStart,
    updatedAt: lastStart,
  );

  Future<void> pumpLog(
    WidgetTester tester,
    DateTime date, {
    List<Cycle>? cycles,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWith((ref) {
            final db = AppDatabase(NativeDatabase.memory());
            ref.onDispose(db.close);
            return db;
          }),
          nowProvider.overrideWithValue(now),
          cyclesStreamProvider.overrideWith(
            (ref) => Stream.value(cycles ?? [cycle]),
          ),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          debugShowCheckedModeBanner: false,
          home: LogPeriodScreen(date: date),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('future date blocks check-ins and period actions', (
    tester,
  ) async {
    await pumpLog(tester, DateTime(2026, 12, 17));

    expect(find.text('Not yet'), findsOneWidget);
    expect(find.text('Back to today'), findsOneWidget);
    expect(find.text('Log period start'), findsNothing);
    expect(find.text('End period'), findsNothing);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('past date offers a period start with a dated question', (
    tester,
  ) async {
    await pumpLog(tester, DateTime(2026, 11, 27));

    expect(find.text('Log period start'), findsOneWidget);
    expect(find.text('Did your period start on Nov 27?'), findsOneWidget);
    expect(find.text('Not yet'), findsNothing);
  });

  testWidgets('an earlier date never edits or deletes the latest period', (
    tester,
  ) async {
    final older = Cycle(
      id: 2,
      startDate: DateTime(2026, 10, 20),
      createdAt: lastStart,
      updatedAt: lastStart,
    );
    await pumpLog(tester, DateTime(2026, 10, 21), cycles: [cycle, older]);
    expect(find.text('In progress since Oct 20'), findsOneWidget);
    expect(find.text('End period'), findsOneWidget);
    expect(find.text('Delete this period log'), findsNothing);
    expect(find.textContaining('Day 2 · Menstrual'), findsOneWidget);
  });
}
