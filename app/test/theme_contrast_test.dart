import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/core/lock/widgets/pin_pad.dart';
import 'package:sakhi/core/theme/app_theme.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/hormone_curves.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/hormone_cycle_chart.dart';

/// Regression tests for the dark-mode contrast bugs: text tokens used to be
/// hard-coded dark, so the PIN pad, display serif and section labels went
/// dark-on-dark. They must all follow [SakhiColors.brightness].
void main() {
  setUp(() => SakhiColors.brightness = Brightness.dark);
  tearDown(() => SakhiColors.brightness = Brightness.light);

  testWidgets('PIN digits are light in dark mode', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildDarkAppTheme(),
        home: Scaffold(
          backgroundColor: Colors.black,
          body: PinPad(onCompleted: (_) {}),
        ),
      ),
    );

    final one = tester.widget<Text>(find.text('1'));
    expect(one.style?.color, SakhiColors.text);
    expect(SakhiColors.text.computeLuminance(), greaterThan(0.5));
  });

  testWidgets('SakhiDisplay and SakhiLabel default to theme ink', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildDarkAppTheme(),
        home: const Scaffold(
          body: Column(
            children: [
              SakhiDisplay('Day 12'),
              SakhiLabel('Coming up'),
            ],
          ),
        ),
      ),
    );

    final display = tester.widget<Text>(find.text('Day 12'));
    expect(display.style?.color, SakhiColors.text);
    final label = tester.widget<Text>(find.text('COMING UP'));
    expect(label.style?.color, SakhiColors.muted);
  });

  testWidgets('hormone chart marks the day and names every hormone', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildDarkAppTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: HormoneCycleChart(
              day: 20,
              phase: CyclePhase.luteal,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Your hormones around day 20'), findsOneWidget);
    for (final hormone in HormoneId.values) {
      expect(find.text(hormone.displayName), findsWidgets);
    }
    expect(find.text('About irritability and anger'), findsOneWidget);
  });

  test('every hormone role line is present and non-diagnostic', () {
    for (final hormone in HormoneId.values) {
      expect(hormone.roleLine.trim(), isNotEmpty);
      expect(hormone.roleLine.toLowerCase(), isNot(contains('diagnos')));
      expect(hormone.roleLine.toLowerCase(), isNot(contains('cures')));
    }
  });
}
