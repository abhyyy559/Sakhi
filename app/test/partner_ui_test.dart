import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/theme/app_theme.dart';
import 'package:sakhi/features/partner_mode/data/repositories/partner_repository.dart';
import 'package:sakhi/features/partner_mode/domain/partner_summary.dart';
import 'package:sakhi/features/partner_mode/presentation/screens/partner_screen.dart';
import 'package:sakhi/features/partner_mode/presentation/screens/partner_setup_screen.dart';
import 'package:sakhi/features/partner_mode/presentation/screens/partner_view_screen.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/mirror_preview.dart';

/// Widget tests for consent-controlled partner mode:
/// consent gating, default expiry, revocation copy, quick exit,
/// and the read-only partner view.
void main() {
  Widget wrap(Widget child) {
    return ProviderScope(
      child: MaterialApp(theme: buildAppTheme(), home: child),
    );
  }

  Future<void> pumpSetup(WidgetTester tester) async {
    await tester.pumpWidget(wrap(const PartnerSetupScreen()));
    await tester.pumpAndSettle();
  }

  Future<void> tapContinue(WidgetTester tester) async {
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
  }

  group('consent flow', () {
    testWidgets('consent step shows safety copy and helpline 181', (
      tester,
    ) async {
      await pumpSetup(tester);

      expect(find.text('Your choice, fully'), findsOneWidget);
      expect(
        find.textContaining('Nothing is shared until you generate a pairing'),
        findsOneWidget,
      );
      expect(find.textContaining('India Women Helpline: 181'), findsOneWidget);
      expect(find.textContaining('What is NEVER shared'), findsOneWidget);
      // Still on consent: the scope step must not be visible yet.
      expect(find.text('Choose what they see'), findsNothing);
    });

    testWidgets('consent gates scope selection: Continue advances one step', (
      tester,
    ) async {
      await pumpSetup(tester);
      await tapContinue(tester);

      expect(find.text('Choose what they see'), findsOneWidget);
      expect(find.text('Your choice, fully'), findsNothing);
    });

    testWidgets('expiry defaults to 30 days', (tester) async {
      await pumpSetup(tester);
      await tapContinue(tester); // consent -> scope
      await tapContinue(tester); // scope -> expiry

      expect(find.text('For how long?'), findsOneWidget);
      final group = tester.widget<RadioGroup<ShareExpiry>>(
        find.byType(RadioGroup<ShareExpiry>),
      );
      expect(group.groupValue, ShareExpiry.thirtyDays);
    });

    testWidgets('review step shows a mirror preview before any code exists', (
      tester,
    ) async {
      await pumpSetup(tester);
      await tapContinue(tester); // consent -> scope
      await tapContinue(tester); // scope -> expiry
      await tapContinue(tester); // expiry -> name
      // Name step requires a name before review can generate a code.
      await tester.enterText(find.byType(TextField), 'Asha');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Review before you share'), findsOneWidget);
      expect(find.byType(MirrorPreview), findsOneWidget);
      // The final action generates the code — nothing shared before it.
      expect(find.text('Generate pairing code'), findsOneWidget);
    });
  });

  group('revocation copy', () {
    testWidgets('stop-sharing dialog carries the honest limitation copy', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showStopSharingDialog(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('Stop sharing?'), findsOneWidget);
      expect(
        find.text(
          "This stops future updates. Anything already shown can't be "
          'taken back.',
        ),
        findsOneWidget,
      );
      expect(find.text('Keep sharing'), findsOneWidget);
    });
  });

  group('quick exit', () {
    testWidgets('Quick exit leaves partner screens for /home', (tester) async {
      final router = GoRouter(
        initialLocation: '/partner',
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) =>
                const Scaffold(body: Text('home screen')),
          ),
          GoRoute(
            path: '/partner',
            builder: (context, state) => const PartnerSetupScreen(),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Your choice, fully'), findsOneWidget);

      await tester.tap(find.text('Quick exit'));
      await tester.pumpAndSettle();

      expect(find.text('home screen'), findsOneWidget);
      expect(find.text('Your choice, fully'), findsNothing);
    });
  });

  group('partner view (read-only)', () {
    ReceivedShare share({DateTime? endedAt, DateTime? grantExpiresAt}) {
      final input = PartnerSummaryInput.derive(
        latestPeriodStart: DateTime(2026, 9, 1),
        avgCycleLength: 28,
        currentPeriodDates: [
          DateTime(2026, 9, 1),
          DateTime(2026, 9, 2),
          DateTime(2026, 9, 3),
        ],
        now: DateTime(2026, 9, 20),
      );
      final summary = buildPartnerSummary(
        input: input,
        enabledFields: {PartnerFields.nextPeriodEta, PartnerFields.periodDates},
      );
      return ReceivedShare(
        id: 1,
        ownerDisplayName: 'Asha',
        ownerPublicKey: 'test-key',
        summaryJson: summary.toJson(),
        receivedAt: DateTime(2026, 9, 26),
        grantExpiresAt: grantExpiresAt,
        endedAt: endedAt,
      );
    }

    Future<void> pumpView(WidgetTester tester, ReceivedShare s) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            activeReceivedShareProvider.overrideWith((ref) => Stream.value(s)),
          ],
          child: MaterialApp(
            theme: buildAppTheme(),
            home: const PartnerViewScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the persistent consent banner', (tester) async {
      await pumpView(tester, share());

      expect(
        find.text('Shared by Asha. They can stop sharing anytime.'),
        findsOneWidget,
      );
    });

    testWidgets('renders only the consented fields, nothing raw', (
      tester,
    ) async {
      await pumpView(tester, share());

      expect(find.text('Next period estimate'), findsOneWidget);
      expect(find.text('Period dates'), findsOneWidget);
      expect(find.text('Fertile window'), findsNothing);
      // No raw data categories anywhere on the partner's screen.
      expect(find.textContaining('symptom', findRichText: true), findsNothing);
      expect(find.textContaining('Symptom', findRichText: true), findsNothing);
      expect(find.textContaining('mood', findRichText: true), findsNothing);
      expect(find.textContaining('note', findRichText: true), findsNothing);
    });

    testWidgets('has no export, share, or forward controls', (tester) async {
      await pumpView(tester, share());

      // No icon actions at all on this screen.
      expect(find.byType(IconButton), findsNothing);
      // No text action buttons offering export/share/forward.
      for (final label in ['Export', 'Share', 'Forward', 'Send']) {
        expect(find.widgetWithText(TextButton, label), findsNothing);
        expect(find.widgetWithText(ElevatedButton, label), findsNothing);
        expect(find.widgetWithText(FilledButton, label), findsNothing);
        expect(find.widgetWithText(OutlinedButton, label), findsNothing);
      }
      // The only tappable action in the app bar is the text quick-exit.
      expect(find.text('Quick exit'), findsOneWidget);
    });

    testWidgets(
      'a saved snapshot shows its receipt date and both update paths',
      (tester) async {
        final saved = share();
        await pumpView(tester, saved);
        final ctx = tester.element(find.byType(PartnerViewScreen));
        final date = MaterialLocalizations.of(ctx)
            .formatCompactDate(saved.receivedAt);
        expect(find.text('Read-only. Received $date.'), findsOneWidget);
        expect(find.text('Scan an update'), findsOneWidget);
        expect(find.text('Enter an update code manually'), findsOneWidget);
        expect(find.text('Remove saved share'), findsOneWidget);
      },
    );

    testWidgets('ended share shows the ended state, data stays visible', (
      tester,
    ) async {
      await pumpView(tester, share(endedAt: DateTime(2026, 9, 26, 10)));

      expect(find.textContaining('This share has ended'), findsOneWidget);
      // What was already shown stays visible.
      expect(find.text('Next period estimate'), findsOneWidget);
    });

    testWidgets('expired grant shows the expired state', (tester) async {
      await pumpView(tester, share(grantExpiresAt: DateTime(2026, 9, 1)));

      expect(find.textContaining('This share has expired'), findsOneWidget);
      expect(find.text('Next period estimate'), findsOneWidget);
    });
  });

  group('mirror preview', () {
    testWidgets('empty selection renders the empty state honestly', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(MirrorPreview(summary: PartnerSummary.empty())),
      );
      await tester.pumpAndSettle();

      expect(find.text('What they see'), findsOneWidget);
      expect(find.textContaining('Nothing selected'), findsOneWidget);
    });
  });
}
