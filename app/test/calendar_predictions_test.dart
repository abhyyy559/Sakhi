import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/forecast_panel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/database/database_provider.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/insight_engine.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/calendar_screen.dart';
import 'package:sakhi/features/settings/health_context.dart';

class _TestHealth extends HealthContextNotifier {
  _TestHealth(this.value);
  final HealthContext value;

  @override
  HealthContext build() => value;
}

void main() {
  final start = DateTime(2026, 8, 1);
  final cycle = Cycle(
    id: 1,
    startDate: start,
    createdAt: start,
    updatedAt: start,
  );

  Future<void> showCalendar(
    WidgetTester tester,
    List<Cycle> cycles, {
    bool pregnant = false,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWith((ref) {
            final db = AppDatabase(NativeDatabase.memory());
            ref.onDispose(db.close);
            return db;
          }),
          cyclesStreamProvider.overrideWith((ref) => Stream.value(cycles)),
          nowProvider.overrideWithValue(DateTime(2026, 8, 29)),
          healthContextProvider.overrideWith(
            () => _TestHealth(HealthContext(pregnant: pregnant)),
          ),
        ],
        child: const MaterialApp(home: CalendarScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the due date agrees with the 28-day prediction', (tester) async {
    await showCalendar(tester, [cycle]);
    await tester.scrollUntilVisible(
      find.byType(ForecastPanel),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.descendant(
        of: find.byType(ForecastPanel),
        matching: find.text('Today'),
      ),
      findsOneWidget,
    );
    expect(find.text('Passed'), findsOneWidget);
  });

  testWidgets('pregnancy mode suppresses period and fertile forecasts', (
    tester,
  ) async {
    await showCalendar(tester, [cycle], pregnant: true);
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(find.byType(ForecastPanel), findsNothing);
    expect(find.text('Est. fertile window'), findsNothing);
    expect(find.text('Predicted'), findsNothing);
  });

  testWidgets('empty history has no predicted days', (tester) async {
    await showCalendar(tester, []);
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(find.byType(ForecastPanel), findsNothing);
    expect(find.text('Predicted'), findsNothing);
  });
}
