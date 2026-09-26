import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/core/theme/app_theme.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/hormone_curves.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/phase_hormone_screen.dart';

Future<void> _pumpCard(
  WidgetTester tester, {
  required CyclePhase phase,
  required bool hasActiveIrregularityFlag,
  required VoidCallback onSeeFlags,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SingleChildScrollView(
          child: PhaseHormoneCard(
            phase: phase,
            hasActiveIrregularityFlag: hasActiveIrregularityFlag,
            onSeeFlags: onSeeFlags,
          ),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  group('PhaseHormoneCard', () {
    testWidgets('honesty header, privacy line and footer are always shown', (
      tester,
    ) async {
      await _pumpCard(
        tester,
        phase: CyclePhase.follicular,
        hasActiveIrregularityFlag: false,
        onSeeFlags: () {},
      );

      expect(find.text(hormoneHonestyLine), findsOneWidget);
      expect(find.text(hormoneTemplateCaveat), findsOneWidget);
      expect(find.text(hormonePrivacyLine), findsOneWidget);
      expect(find.text(hormoneNotMedicalAdvice), findsOneWidget);
      // No irregularity banner without an active flag.
      expect(find.text(irregularHormoneBanner), findsNothing);
    });

    testWidgets('irregularity banner appears when a flag is active', (
      tester,
    ) async {
      await _pumpCard(
        tester,
        phase: CyclePhase.luteal,
        hasActiveIrregularityFlag: true,
        onSeeFlags: () {},
      );

      expect(find.text(irregularHormoneBanner), findsOneWidget);
      expect(find.text('See your flags'), findsOneWidget);
    });

    testWidgets('banner dismisses per-session and link fires onSeeFlags', (
      tester,
    ) async {
      var tapped = false;
      await _pumpCard(
        tester,
        phase: CyclePhase.luteal,
        hasActiveIrregularityFlag: true,
        onSeeFlags: () => tapped = true,
      );

      await tester.tap(find.text('See your flags'));
      expect(tapped, isTrue);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump();
      expect(find.text(irregularHormoneBanner), findsNothing);
    });

    testWidgets('evidence grades are shown on every notice', (tester) async {
      await _pumpCard(
        tester,
        phase: CyclePhase.luteal,
        hasActiveIrregularityFlag: false,
        onSeeFlags: () {},
      );

      expect(find.text('Well established'), findsWidgets);
      expect(find.text('Commonly reported'), findsWidgets);
      expect(find.text('Still being studied'), findsOneWidget);
    });

    testWidgets('mini-curves render for all five hormones', (tester) async {
      await _pumpCard(
        tester,
        phase: CyclePhase.menstrual,
        hasActiveIrregularityFlag: false,
        onSeeFlags: () {},
      );

      for (final name in [
        'Estrogen',
        'Progesterone',
        'LH',
        'FSH',
        'Testosterone',
      ]) {
        expect(find.text(name), findsOneWidget);
      }
      expect(find.text('approximate'), findsOneWidget);
      expect(find.textContaining('Relative level'), findsWidgets);
    });
  });
}
