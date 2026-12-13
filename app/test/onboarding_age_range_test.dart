import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/core/theme/app_theme.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/onboarding_screen.dart';

/// The optional age-range question lives on the last onboarding page.
/// It must render, be selectable/deselectable, and never block onboarding.
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpOnboarding(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildAppTheme(),
          debugShowCheckedModeBanner: false,
          home: const OnboardingScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> goToLastPage(WidgetTester tester) async {
    // welcome -> role -> identity -> privacy -> permissions -> date
    // (+ age question).
    for (var i = 0; i < 5; i++) {
      await tester.drag(find.byType(PageView), const Offset(-540, 0));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('age-range question renders on the last onboarding page', (
    tester,
  ) async {
    await pumpOnboarding(tester);
    await goToLastPage(tester);

    expect(find.text('How old are you? (optional)'), findsOneWidget);
    expect(
      find.text('Only used to tune health insights on this device.'),
      findsOneWidget,
    );
    expect(find.text('Under 18'), findsOneWidget);
    expect(find.text('18 or older'), findsOneWidget);
    expect(find.text('Prefer not to say'), findsOneWidget);
    // The primary action is still starting tracking.
    expect(find.text('Begin tracking'), findsOneWidget);
  });

  testWidgets('a first period needs an explicit date and can be skipped', (
    tester,
  ) async {
    await pumpOnboarding(tester);
    await goToLastPage(tester);
    expect(find.text('Choose a date'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Begin tracking'),
          )
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Skip for now'))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('age-range chips toggle selection', (tester) async {
    await pumpOnboarding(tester);
    await goToLastPage(tester);

    ChoiceChip chip(String label) =>
        tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label));
    expect(chip('18 or older').selected, isFalse);

    await tester.tap(find.text('18 or older'));
    await tester.pump();
    expect(chip('18 or older').selected, isTrue);

    // Tapping again clears the answer (skipping stays the default).
    await tester.tap(find.text('18 or older'));
    await tester.pump();
    expect(chip('18 or older').selected, isFalse);

    // Switching options moves the selection.
    await tester.tap(find.text('Under 18'));
    await tester.pump();
    expect(chip('Under 18').selected, isTrue);
    expect(chip('18 or older').selected, isFalse);
  });
}
