import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/user_role.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/user_role_provider.dart';
import 'package:sakhi/features/cycle_tracking/domain/phase_hormone_content.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/home_providers.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/sakhi_nav_bar.dart';
import 'package:url_launcher/url_launcher.dart';

const _guides = {
  CyclePhase.menstrual: (
    title: 'When bleeding begins',
    body: 'Day one is the first day of a period. The lining of the uterus leaves the body as blood and tissue.',
    idea: 'Note the first and last days of bleeding. A note about how cramps affect your day can be useful later.',
    icon: Icons.water_drop_outlined,
  ),
  CyclePhase.follicular: (
    title: 'A new follicle grows',
    body: 'This stage starts on the first day of a period and overlaps with bleeding. After bleeding, the lining of the uterus builds up again.',
    idea: 'Check in with your energy. You can compare days without assuming how you should feel.',
    icon: Icons.spa_outlined,
  ),
  CyclePhase.ovulatory: (
    title: 'An egg is released',
    body: 'An ovary may release an egg. The timing varies, even when periods are fairly regular. A calendar cannot confirm ovulation.',
    idea: 'Treat the coloured days as a guide to the model. Never use them for contraception.',
    icon: Icons.wb_sunny_outlined,
  ),
  CyclePhase.luteal: (
    title: 'After ovulation',
    body: 'The uterine lining is maintained after an egg is released. If there is no pregnancy, hormone levels fall before the next period.',
    idea: 'If there are changes in your sleep or mood, record when they happen and how long they last.',
    icon: Icons.nights_stay_outlined,
  ),
};

/// All reading material is bundled. Only a deliberate source tap opens a browser.
class LearnScreen extends ConsumerStatefulWidget {
  const LearnScreen({super.key, this.initialPhase});
  final CyclePhase? initialPhase;

  @override
  ConsumerState<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends ConsumerState<LearnScreen> {
  CyclePhase? _choice;

  @override
  void didUpdateWidget(LearnScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialPhase != null &&
        widget.initialPhase != oldWidget.initialPhase) {
      _choice = widget.initialPhase;
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(currentPhaseProvider);
    final explorer =
        ref.watch(userRoleStateProvider).value == UserRole.explorer;
    final phase =
        _choice ?? widget.initialPhase ?? current ?? CyclePhase.menstrual;
    final guide = _guides[phase]!;
    final content = kPhaseHormoneContent[phase]!;
    return PopScope(
      canPop: explorer,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !explorer) context.go('/home');
      },
      child: Scaffold(
        bottomNavigationBar: explorer
            ? const SakhiNavBar(currentIndex: 4)
            : null,
        appBar: explorer
            ? null
            : AppBar(
                leading: IconButton(
                  tooltip: 'Back to Today',
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/home');
                    }
                  },
                ),
                title: const SakhiDisplay('Learn', size: 30),
              ),
        body: SafeArea(
          child: ListView(
            key: const PageStorageKey('guides'),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 36),
            children: [
              if (explorer) ...[
                const SakhiDisplay('Learn', size: 38),
                const SizedBox(height: 20),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final p in CyclePhase.values)
                    ChoiceChip(
                      avatar: CircleAvatar(backgroundColor: p.color, radius: 6),
                      showCheckmark: false,
                      selected: p == phase,
                      label: Text(p.displayName),
                      selectedColor: Color.alphaBlend(
                        p.color.withValues(alpha: .32),
                        SakhiColors.card,
                      ),
                      labelStyle: TextStyle(
                        fontFamily: 'Inter',
                        color: SakhiColors.text,
                        fontWeight: p == phase
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                      side: BorderSide(
                        color: p == phase ? p.color : Redesign.hairline,
                      ),
                      onSelected: (_) => setState(() => _choice = p),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 260),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Color.alphaBlend(
                    phase.color.withValues(alpha: .18),
                    SakhiColors.card,
                  ),
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: SakhiLabel(
                            phase == current
                                ? 'Your estimated phase'
                                : 'Phase guide',
                          ),
                        ),
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: phase.color,
                          foregroundColor: const Color(0xff301f29),
                          child: Icon(guide.icon, size: 27),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: SakhiDisplay(guide.title, size: 28),
                    ),
                    const SizedBox(height: 10),
                    Text(guide.body),
                    const SizedBox(height: 12),
                    _More('Hormone changes', content.whatsHappening, phase),
                    _More(
                      'What you might notice',
                      content.notices
                          .firstWhere(
                            (n) => n.grade == EvidenceGrade.commonlyReported,
                            orElse: () => content.notices.first,
                          )
                          .text,
                      phase,
                    ),
                    _More('Try this', guide.idea, phase),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.show_chart),
                      label: const Text('Explore hormone curves'),
                      onPressed: () =>
                          context.push('/hormones?phase=${phase.name}'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const SakhiDisplay('Common questions', size: 26),
              const _Reading(
                title: 'What is PCOS?',
                text: 'Polycystic ovary syndrome is a hormonal condition. Irregular periods and acne can have many causes. Your log can help a clinician understand changes, but an app cannot diagnose PCOS.',
                source: 'WHO',
                url: 'https://www.who.int/news-room/fact-sheets/detail/polycystic-ovary-syndrome',
              ),
              const _Reading(
                title: 'When should I ask about period pain?',
                text: 'Dysmenorrhea means pain during a period. If pain stops you doing everyday activities, talk with a clinician. Seek urgent medical help if pain is severe or worse than usual and pain relief has not helped.',
                source: 'NHS',
                url: 'https://www.nhs.uk/symptoms/period-pain/',
              ),
              const _Reading(
                title: 'Does every cycle last 28 days?',
                text: 'No. Cycle length varies. The charts use a 28-day example to explain a typical sequence. Your own records can follow a different rhythm.',
                source: 'NHS',
                url: 'https://www.nhs.uk/conditions/periods/fertility-in-the-menstrual-cycle/',
              ),
              const SizedBox(height: 16),
              const Text(
                'These are examples. If symptoms disrupt daily life or bleeding changes, speak to a clinician.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _More extends StatelessWidget {
  const _More(this.title, this.body, this.phase);
  final String title, body;
  final CyclePhase phase;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: ExpansionTile(
      key: PageStorageKey('guide-${phase.name}-$title'),
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 12),
      title: Text(title),
      expandedAlignment: Alignment.centerLeft,
      children: [Text(body)],
    ),
  );
}

class _Reading extends StatelessWidget {
  const _Reading({
    required this.title,
    required this.text,
    required this.url,
    required this.source,
  });
  final String title, text, url, source;
  @override
  Widget build(BuildContext context) => ExpansionTile(
    key: PageStorageKey("reading-$url"),
    title: Text(title),
    tilePadding: EdgeInsets.zero,
    expandedCrossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(text),
      TextButton.icon(
        label: Text('Read on $source · opens browser'),
        icon: const Icon(Icons.open_in_new, size: 16),
        onPressed: () async {
          try {
            if (await launchUrl(
              Uri.parse(url),
              mode: LaunchMode.externalApplication,
            )) {
              return;
            }
          } catch (_) {
            /* The guide is still available offline. */
          }
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Could not open the browser.')),
            );
          }
        },
      ),
    ],
  );
}
