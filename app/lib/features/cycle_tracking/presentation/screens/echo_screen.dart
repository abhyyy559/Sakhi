import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_echo.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/echo_providers.dart';

/// Cycle Echo — explainable patterns from the user's own logged days.
///
/// Nothing is inferred beyond the entries shown as evidence, and the screen
/// says so in plain language at the top and bottom.
class EchoScreen extends ConsumerWidget {
  const EchoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(echoReportProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? Colors.white : Redesign.ink;
    final muted = dark ? const Color(0xFFB0B0B0) : Redesign.muted;

    return Scaffold(
      backgroundColor: dark ? Colors.black : Redesign.paper,
      appBar: AppBar(
        title: const Text('Cycle Echo'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back',
          onPressed: () => context.pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
        children: [
          SakhiDisplay('Patterns from your own days.', size: 36, color: ink),
          const SizedBox(height: 12),
          Text(
            'Echo explains what is actually in your log. It does not '
            'diagnose, predict or test hormones — and Cycle Echo runs '
            'entirely on your phone.',
            style: TextStyle(fontSize: 15, color: muted, height: 1.5),
          ),
          const SizedBox(height: 24),
          if (!report.hasEnoughData)
            _EmptyState(summary: report.summary, ink: ink, muted: muted)
          else ...[
            Text(
              report.summary,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
            const SizedBox(height: 12),
            for (final insight in report.insights)
              _InsightCard(
                insight: insight,
                ink: ink,
                muted: muted,
                dark: dark,
              ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 24),
          Text(
            'Your entries are the only source. A pattern here is an '
            'observation about your log, not medical advice.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: muted, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.summary,
    required this.ink,
    required this.muted,
  });

  final String summary;
  final Color ink;
  final Color muted;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: Theme.of(context).cardTheme.color,
      borderRadius: BorderRadius.circular(Redesign.radius),
      border: Border.all(color: Redesign.hairline),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SakhiDisplay('Keep logging.', size: 30, color: ink),
        const SizedBox(height: 10),
        Text(
          summary,
          style: TextStyle(fontSize: 15, color: muted, height: 1.5),
        ),
        const SizedBox(height: 20),
        SakhiPrimaryButton(
          label: 'Log today',
          onPressed: () => context.go('/log'),
        ),
      ],
    ),
  );
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
    required this.insight,
    required this.ink,
    required this.muted,
    required this.dark,
  });

  final EchoInsight insight;
  final Color ink;
  final Color muted;
  final bool dark;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: dark ? const Color(0xFF101010) : Colors.white,
      borderRadius: BorderRadius.circular(Redesign.radius),
      border: Border.all(
        color: dark ? const Color(0xFF2A2A2A) : Redesign.hairline,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: insight.confidence == 'clear'
                    ? CyclePhase.follicular.tint
                    : CyclePhase.luteal.tint,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                insight.confidence,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: dark ? Colors.white : Redesign.ink,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          insight.title,
          style: TextStyle(
            fontFamily: 'Fraunces',
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          insight.body,
          style: TextStyle(fontSize: 14, color: muted, height: 1.5),
        ),
        const SizedBox(height: 14),
        SakhiLabel('your evidence'),
        const SizedBox(height: 6),
        for (final e in insight.evidence.take(5))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Icon(Icons.circle, size: 7, color: Redesign.rose),
                const SizedBox(width: 10),
                Text(
                  DateFormat.yMMMd().format(e.date),
                  style: TextStyle(fontSize: 13, color: ink),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    e.detail,
                    style: TextStyle(fontSize: 13, color: muted),
                  ),
                ),
              ],
            ),
          ),
        if (insight.evidence.length > 5)
          TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              showDragHandle: true,
              useSafeArea: true,
              builder: (context) => ListView.builder(
                itemCount: insight.evidence.length,
                itemBuilder: (context, index) {
                  final row = insight.evidence[index];
                  return ListTile(
                    title: Text(DateFormat.yMMMd().format(row.date)),
                    subtitle: Text(row.detail),
                  );
                },
              ),
            ),
            child: Text('View all ${insight.evidence.length} days'),
          ),
        const SizedBox(height: 12),
        Text(
          insight.suggestion,
          style: TextStyle(
            fontSize: 12,
            fontStyle: FontStyle.italic,
            color: muted,
          ),
        ),
      ],
    ),
  );
}
