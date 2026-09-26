import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:sakhi/core/theme/sakhi_design.dart';

/// A single hand-curated commerce deep-link.
///
/// Rules for every entry (from docs/research-commerce-pairing.md):
/// - plain HTTPS URL, no tracking params, no shorteners, no redirects;
/// - never derived from health data — static category pages only;
/// - no prices shown, no implied partnership or medical endorsement.
class SuppliesLink {
  const SuppliesLink({
    required this.label,
    required this.retailer,
    required this.url,
    required this.icon,
  });

  /// Category name, e.g. 'Sanitary pads'.
  final String label;

  /// Retailer display name (text only — never presented as an endorsement).
  final String retailer;

  /// Plain, undecorated product/category URL (parsed at open time).
  final String url;

  final IconData icon;
}

/// Hand-picked Indian retail category pages.
///
/// All five URLs returned HTTP 200 when verified on 2026-09-26. Amazon.in
/// blocks automated checks from sandboxes (anti-bot 503s), so only Flipkart
/// links ship — a verified-200 link beats an unverifiable one.
const List<SuppliesLink> kSuppliesLinks = [
  SuppliesLink(
    label: 'Sanitary pads',
    retailer: 'Flipkart',
    url: 'https://www.flipkart.com/search?q=sanitary+pads',
    icon: Icons.shopping_bag_outlined,
  ),
  SuppliesLink(
    label: 'Tampons',
    retailer: 'Flipkart',
    url: 'https://www.flipkart.com/search?q=tampons',
    icon: Icons.shopping_bag_outlined,
  ),
  SuppliesLink(
    label: 'Menstrual cups',
    retailer: 'Flipkart',
    url: 'https://www.flipkart.com/search?q=menstrual+cup',
    icon: Icons.shopping_bag_outlined,
  ),
  SuppliesLink(
    label: 'Heating pads',
    retailer: 'Flipkart',
    url: 'https://www.flipkart.com/search?q=heating+pad',
    icon: Icons.heat_pump_outlined,
  ),
  SuppliesLink(
    label: 'Pain relief',
    retailer: 'Flipkart',
    url: 'https://www.flipkart.com/search?q=pain+relief',
    icon: Icons.medication_outlined,
  ),
];

/// Required honesty copy, shown verbatim next to the links.
const String kSuppliesPrivacyLine =
    'Shop links open in your browser or the retailer\u2019s app. '
    'Nothing about your cycle ever leaves Sakhi \u2014 these are plain links, '
    'we earn nothing from them.';

/// Opens [link] in the external browser / retailer app.
///
/// Always [LaunchMode.externalApplication]: Sakhi never renders a shop inside
/// a WebView and never touches checkout, carts, payments, or addresses.
Future<bool> openSuppliesLink(SuppliesLink link) {
  return launchUrl(Uri.parse(link.url), mode: LaunchMode.externalApplication);
}

/// Small, non-pushy "Need supplies?" card for the Insights screen.
///
/// Fires links only on explicit user tap; shows no prices, no product
/// images, and no endorsement — just category names, retailer names, and
/// the required privacy line.
class SuppliesSection extends StatelessWidget {
  const SuppliesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Transparent Material so the InkWell rows always have a Material
    // ancestor, wherever this card is placed.
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(sakhiCardRadius),
      child: Container(
        decoration: sakhiCardDecoration(),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: SakhiColors.primaryTint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.shopping_basket_outlined,
                    size: 20,
                    color: SakhiColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Text('Need supplies?', style: sakhiSerif(size: 18)),
              ],
            ),
            const SizedBox(height: 6),
            for (final link in kSuppliesLinks) _SuppliesRow(link: link),
            const SizedBox(height: 10),
            Text(
              kSuppliesPrivacyLine,
              style: theme.textTheme.bodySmall?.copyWith(
                color: SakhiColors.muted,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuppliesRow extends StatelessWidget {
  const _SuppliesRow({required this.link});

  final SuppliesLink link;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: '${link.label} on ${link.retailer}. Opens in your browser.',
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final opened = await openSuppliesLink(link);
          if (!opened && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Couldn\u2019t open that link.')),
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              Icon(link.icon, size: 20, color: SakhiColors.muted),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      link.label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: SakhiColors.text,
                      ),
                    ),
                    Text(
                      link.retailer,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: SakhiColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.open_in_new_rounded,
                size: 18,
                color: SakhiColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
