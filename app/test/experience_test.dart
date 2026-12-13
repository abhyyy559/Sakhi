import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/core/branding/brand_intro.dart';
import 'package:sakhi/features/cycle_tracking/presentation/cycle_estimates.dart';

void main() {
  test('fertile-window labels distinguish dates before, inside and after', () {
    String label(int day) => fertileWindowWhen(
      from: DateTime(2026, 5, day, 18),
      start: DateTime(2026, 5, 10),
      end: DateTime(2026, 5, 15),
    );
    expect(label(8), 'in 2 days');
    expect(label(9), 'in 1 day');
    expect(label(10), 'now');
    expect(label(15), 'now');
    expect(label(16), '1 day ago');
    expect(label(18), '3 days ago');
  });

  testWidgets('the animated launch reaches the dashboard callback once', (
    tester,
  ) async {
    var completed = 0;
    await tester.pumpWidget(
      MaterialApp(home: BrandIntro(onDone: () => completed++)),
    );
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(BrandMark), findsOneWidget);
    expect(completed, 0);
    await tester.pumpAndSettle();
    expect(completed, 1);
    await tester.pump(const Duration(seconds: 2));
    expect(completed, 1);
  });

  testWidgets(
    'the reduced-motion launch exits once without initializing a decoder',
    (tester) async {
      var completed = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: BrandIntro(onDone: () => completed++),
          ),
        ),
      );
      expect(completed, 1);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(completed, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
