import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'package:sakhi/core/theme/app_theme.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/supplies_section.dart';

class _FakeUrlLauncher extends UrlLauncherPlatform
    with MockPlatformInterfaceMixin {
  String? launchedUrl;
  bool fail = false;
  LaunchOptions? launchOptions;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    if (fail) throw PlatformException(code: 'no_activity');
    launchedUrl = url;
    launchOptions = options;
    return true;
  }
}

Future<void> _pumpSection(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      debugShowCheckedModeBanner: false,
      home: const Scaffold(
        body: SingleChildScrollView(child: SuppliesSection()),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  group('SuppliesSection', () {
    testWidgets('renders title, all six categories, hints, and retailers', (
      tester,
    ) async {
      await _pumpSection(tester);

      expect(find.text('Need supplies?'), findsOneWidget);
      expect(find.text('Sanitary pads'), findsOneWidget);
      expect(find.text('Tampons'), findsOneWidget);
      expect(find.text('Menstrual cups'), findsOneWidget);
      expect(find.text('Period underwear'), findsOneWidget);
      expect(find.text('Heating pads'), findsOneWidget);
      expect(find.text('Pain relief'), findsOneWidget);
      expect(find.text('Washable and reusable'), findsOneWidget);
      expect(find.text('Flipkart'), findsNWidgets(6));
    });

    testWidgets('required privacy copy is present verbatim', (tester) async {
      await _pumpSection(tester);

      expect(find.text(kSuppliesPrivacyLine), findsOneWidget);
      expect(
        kSuppliesPrivacyLine,
        'Shop links open in your browser or the retailer\u2019s app. '
        'These links contain no cycle data or affiliate codes. We earn nothing from them.',
      );
    });

    testWidgets('tapping a row opens the URL in external mode', (tester) async {
      final fake = _FakeUrlLauncher();
      final previous = UrlLauncherPlatform.instance;
      UrlLauncherPlatform.instance = fake;
      addTearDown(() => UrlLauncherPlatform.instance = previous);

      await _pumpSection(tester);
      await tester.tap(find.text('Menstrual cups'));
      await tester.pump();

      expect(
        fake.launchedUrl,
        'https://www.flipkart.com/search?q=menstrual+cup',
      );
      expect(
        fake.launchOptions?.mode,
        PreferredLaunchMode.externalApplication,
        reason: 'links must never open in an in-app WebView',
      );
    });

    testWidgets('reports an unavailable external browser', (tester) async {
      final previous = UrlLauncherPlatform.instance;
      UrlLauncherPlatform.instance = _FakeUrlLauncher()..fail = true;
      addTearDown(() => UrlLauncherPlatform.instance = previous);
      await _pumpSection(tester);
      await tester.tap(find.text('Menstrual cups'));
      await tester.pump();
      expect(find.text('Couldn\u2019t open that link.'), findsOneWidget);
    });

    test('all shipped URLs are plain: no tracking params, no health data', () {
      // Tracking/decorating params that must never appear on Sakhi links.
      // The static `q` search term itself is the link target (a hand-curated
      // category page), not decoration — search pages are the approved shape.
      const trackingParams = {
        'tag',
        'affid',
        'ref',
        'fbclid',
        'gclid',
        'msclkid',
      };
      expect(kSuppliesLinks, hasLength(6));
      for (final link in kSuppliesLinks) {
        final uri = Uri.parse(link.url);
        expect(uri.scheme, 'https');
        expect(uri.host, 'www.flipkart.com');
        for (final key in uri.queryParameters.keys) {
          expect(
            trackingParams.contains(key) || key.startsWith('utm_'),
            isFalse,
            reason: '${link.label}: tracking param "$key"',
          );
        }
        // No per-user health data baked into the URL.
        expect(link.label.toLowerCase(), isNot(contains('cramp')));
        expect(link.label.toLowerCase(), isNot(contains('your')));
      }
    });
  });
}
