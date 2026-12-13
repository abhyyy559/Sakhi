import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:sakhi/core/branding/welcome_film.dart';
import 'package:sakhi/core/notifications/reminder_providers.dart';
import 'package:sakhi/core/routing/app_router.dart';
import 'package:sakhi/core/theme/app_theme.dart';
import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/irregularity_flags.dart';
import 'package:sakhi/features/cycle_tracking/domain/user_role.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/age_range_provider.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/user_role_provider.dart';
import 'package:sakhi/features/health_connect/presentation/providers/health_connect_providers.dart';
import 'package:sakhi/features/health_connect/data/repositories/health_connect_repository.dart';
import 'package:sakhi/motion/motion.dart';

Color get _roseTint => SakhiColors.primaryTint;
const _softBeige = Color(0xFFF4E9E2);
const _progressIdle = Color(0xFFE7D9D2);

TextStyle _display(double size, {Color? color}) => TextStyle(
  fontFamily: 'Georgia',
  fontFamilyFallback: const ['serif'],
  fontSize: size,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.9,
  height: 1.12,
  color: color ?? SakhiColors.text,
);

TextStyle _bodyText(ThemeData theme) =>
    theme.textTheme.bodyLarge?.copyWith(
      color: Redesign.muted,
      fontSize: 16,
      height: 1.5,
    ) ??
    TextStyle(fontSize: 16, color: Redesign.muted, height: 1.5);

/// Scroll-safe page shell used by every onboarding step.
///
/// The page's own Column is the direct child of [IntrinsicHeight] (no extra
/// flex wrapper): during intrinsic measurement a Column with [Spacer]s must
/// not be laid out with unbounded height.
Widget _pageShell(Widget child) => LayoutBuilder(
  builder: (context, constraints) => SingleChildScrollView(
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: constraints.maxHeight),
      child: IntrinsicHeight(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 28, 28, 20),
          child: child,
        ),
      ),
    ),
  ),
);

Widget _actionArea(Widget child) => Padding(
  padding: const EdgeInsets.only(top: 20),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Divider(height: 1, color: Redesign.hairline),
      const SizedBox(height: 20),
      child,
    ],
  ),
);

Widget _primaryButton(
  String label,
  VoidCallback? onPressed, {
  bool loading = false,
  Color color = Redesign.rose,
  Color textColor = Colors.white,
}) {
  return SizedBox(
    width: double.infinity,
    height: 56,
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: textColor,
        disabledBackgroundColor: color.withValues(alpha: 0.35),
        disabledForegroundColor: SakhiColors.text.withValues(alpha: 0.65),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        elevation: 0,
      ),
      onPressed: onPressed,
      child: loading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.white,
              ),
            )
          : Text(label),
    ),
  );
}

Widget _secondaryButton(String label, VoidCallback onPressed) => TextButton(
  onPressed: onPressed,
  child: Text(
    label,
    style: TextStyle(
      color: SakhiColors.accentText,
      fontSize: 15,
      fontWeight: FontWeight.w700,
    ),
  ),
);

/// First-launch flow: welcome → role → identity → privacy → permissions →
/// last period date (or a supporter welcome page instead of the date page).
///
/// The role question ("What brings you to Sakhi?") routes the app: full
/// tracker, read-only supporter mode, or explorer. The identity question
/// ("How do you identify?") is stored on-device only and never routes.
///
/// Trackers and explorers may opt into local reminders and, on supported
/// Android devices, activity imports. Supporters skip those tracker prompts.
///
/// Completing (or skipping) marks onboarding done via
/// [onboardingStateProvider] and routes to /home (or /partner for
/// supporters).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _page = 0;
  DateTime? _lastPeriodStart;
  bool _saving = false;

  /// Optional age range, answered on the last page. Stored on-device only
  /// and used solely to tune health insights (adolescent guard).
  AgeRange? _ageRange;

  /// Role ("What brings you to Sakhi?") — routes the app. Null until
  /// answered; treated as [UserRole.tracker] on finish.
  UserRole? _role;

  /// Identity ("How do you identify?") — stored on-device only as a
  /// demographic field. Never used for routing.
  GenderIdentity? _identity;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _finish({required bool saveCycle}) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      // Supporters never create cycles: they have no date page.
      final role = _role ?? UserRole.tracker;
      final start = _lastPeriodStart;
      if (saveCycle && start != null && role != UserRole.supporter) {
        final repository = ref.read(cycleRepositoryProvider);
        try {
          await repository.addCycle(startDate: start);
        } on CycleLogException {
          // A retry after a preference-write failure can encounter the
          // exact first period it already saved. A different date conflict
          // must be surfaced instead of silently losing the chosen date.
          final cycles = await repository.getCycles();
          if (!cycles.any((cycle) => isSameDay(cycle.startDate, start))) {
            rethrow;
          }
        }
      }
      await saveAgeRange(_ageRange);
      if (!mounted) return;
      ref.invalidate(ageRangeProvider);
      final roleState = ref.read(userRoleStateProvider.notifier);
      await roleState.setRole(role);
      await roleState.saveIdentity(_identity);
      if (!mounted) return;
      // Completing the flag releases the router's original deep link.
      // A second context.go here would replace it with the default home.
      await ref.read(onboardingStateProvider.notifier).complete();
    } catch (error) {
      if (mounted) {
        final message = error is CycleLogException
            ? error.message
            : 'Could not finish setup. Your choices are still here. Try again.';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _nextPage() {
    // One signature motion per step: the page tears, then the next page rises.
    unawaited(
      SakhiRewards.play(
        context,
        Reward.pageTear,
        midpointMs: 180,
        onMidpoint: () {
          if (!mounted || !_pageController.hasClients) return;
          if (MediaQuery.disableAnimationsOf(context)) {
            _pageController.jumpToPage(_page + 1);
          } else {
            _pageController.nextPage(
              duration: SakhiMotion.page,
              curve: SakhiMotion.signature,
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = _page == 0;
    final steps = _role == UserRole.supporter ? 4 : 5;
    // Page 0 is a cinematic black cover even in light mode, so the status bar
    // must follow the *page*, not the app theme. A transparent AppBar would
    // otherwise infer a dark surface and leave white icons on the cream steps.
    final darkSurface = dark || Theme.of(context).brightness == Brightness.dark;
    final overlay = darkSurface
        ? const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
            systemNavigationBarColor: Redesign.night,
            systemNavigationBarIconBrightness: Brightness.light,
          )
        : SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
            systemNavigationBarColor: Redesign.paper,
            systemNavigationBarIconBrightness: Brightness.dark,
          );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: Scaffold(
        backgroundColor: dark ? Redesign.night : Redesign.paper,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          systemOverlayStyle: overlay,
          foregroundColor: dark ? Colors.white : Redesign.ink,
        ),
        body: SafeArea(
          child: Column(
            children: [
              // Always occupy the same space: inserting/removing a row above a
              // PageView mid-gesture changes its height and eats a drag.
              Visibility(
                visible: _page > 0,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 24, 0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_rounded),
                        tooltip: 'Previous step',
                        color: Redesign.ink,
                        onPressed: () => _pageController.previousPage(
                          duration: SakhiMotion.page,
                          curve: SakhiMotion.signature,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: (_page / steps).clamp(0.0, 1.0),
                          minHeight: 5,
                          backgroundColor: Redesign.hairline,
                          color: Redesign.rose,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Step $_page of $steps',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Redesign.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    _WelcomePage(onNext: _nextPage),
                    _RolePage(
                      selected: _role,
                      onChanged: (r) => setState(() => _role = r),
                      onNext: _nextPage,
                    ),
                    _IdentityPage(
                      selected: _identity,
                      onChanged: (v) => setState(() => _identity = v),
                      onNext: _nextPage,
                    ),
                    _PrivacyPage(onNext: _nextPage),
                    if (_role != UserRole.supporter)
                      _PermissionsPage(onNext: _nextPage),
                    // Supporters never see cycle creation: their last page
                    // is a welcome screen, not the date picker.
                    if (_role == UserRole.supporter)
                      _SupporterDonePage(
                        saving: _saving,
                        onStart: () => _finish(saveCycle: false),
                      )
                    else
                      _DatePage(
                        selected: _lastPeriodStart,
                        saving: _saving,
                        ageRange: _ageRange,
                        onAgeRangeChanged: (v) => setState(() => _ageRange = v),
                        onPickDate: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _lastPeriodStart ?? today(),
                            firstDate: today().subtract(
                              const Duration(days: 90),
                            ),
                            lastDate: today(),
                            builder: (context, child) {
                              // The date picker used to force ColorScheme.light,
                              // leaving a white calendar floating in dark mode.
                              final scheme = Theme.of(context).colorScheme;
                              return Theme(
                                data: Theme.of(context).copyWith(
                                  colorScheme: scheme.copyWith(
                                    brightness: SakhiColors.brightness,
                                    primary: sakhiBlushRose,
                                    onPrimary: Colors.white,
                                    onSurface: SakhiColors.text,
                                    surface: SakhiColors.card,
                                  ),
                                  dialogTheme: DialogThemeData(
                                    backgroundColor: SakhiColors.card,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.all(
                                        Radius.circular(28),
                                      ),
                                    ),
                                  ),
                                ),
                                child: child!,
                              );
                            },
                          );
                          if (picked != null && mounted) {
                            setState(() => _lastPeriodStart = dateOnly(picked));
                          }
                        },
                        onStart: () => _finish(saveCycle: true),
                        onSkip: () => _finish(saveCycle: false),
                      ),
                  ],
                ),
              ),
              if (!dark) ...[
                _ProgressBars(count: steps + 1, active: _page),
                const SizedBox(height: 20),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Soft four-colour orb with a hairline orbit and a rose marker, echoing the
/// welcome artboard. Static on purpose: it is calm and honours reduce-motion.
class _WelcomeOrb extends StatelessWidget {
  const _WelcomeOrb();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 292,
      height: 292,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 258,
            height: 258,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.18),
                width: 1.2,
              ),
            ),
          ),
          ClipOval(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
              child: SizedBox(
                width: 228,
                height: 228,
                child: Stack(
                  children: [
                    Positioned.fill(child: Container(color: Redesign.night)),
                    Positioned(
                      top: -18,
                      left: -18,
                      child: _orbBlob(CyclePhase.menstrual.color),
                    ),
                    Positioned(
                      top: -18,
                      right: -18,
                      child: _orbBlob(CyclePhase.follicular.color),
                    ),
                    Positioned(
                      bottom: -18,
                      right: -18,
                      child: _orbBlob(CyclePhase.ovulatory.color),
                    ),
                    Positioned(
                      bottom: -18,
                      left: -18,
                      child: _orbBlob(CyclePhase.luteal.color),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Positioned(
            top: 16,
            right: 32,
            child: SizedBox(
              width: 14,
              height: 14,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Redesign.rose,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _orbBlob(Color color) => Container(
    width: 150,
    height: 150,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color.withValues(alpha: 0.85),
    ),
  );
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.onNext});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(flex: 3),
          const Center(child: WelcomeFilm(fallback: _WelcomeOrb())),
          const Spacer(flex: 2),
          SakhiDisplay(
            'Your cycle,\nunderstood.',
            size: 44,
            color: Colors.white,
          ),
          const SizedBox(height: 18),
          Text(
            'Track without an account, cloud sync or analytics. '
            'You choose what to export or share.',
            style: _bodyText(Theme.of(context))
                .copyWith(color: const Color(0xFFB9B1AB), fontSize: 17),
          ),
          const Spacer(flex: 2),
          _actionArea(
            _primaryButton(
              'Get started',
              onNext,
              color: const Color(0xFFFDF7F4),
              textColor: const Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }
}

/// Q1: "What brings you to Sakhi?" — this answer routes the app.
///
/// - Tracking my own cycle → full tracker
/// - Supporting someone I trust → read-only supporter mode
/// - Just looking around → full tracker, no partner prompts, minimal home
///
/// The choice is stored as [UserRole] and can be changed later in Settings.
class _RolePage extends StatelessWidget {
  const _RolePage({
    required this.selected,
    required this.onChanged,
    required this.onNext,
  });

  final UserRole? selected;
  final ValueChanged<UserRole> onChanged;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SakhiDisplay('What brings you\nto Sakhi?', size: 36),
          const SizedBox(height: 10),
          Text(
            'You can change this later in Settings (Switch role).',
            style: _bodyText(Theme.of(context)),
          ),
          const SizedBox(height: 28),
          for (final role in UserRole.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ChoiceCard(
                title: role.label,
                text: role.description,
                selected: selected == role,
                onTap: () => onChanged(role),
              ),
            ),
          const Spacer(),
          _actionArea(
            _primaryButton('Continue', selected == null ? null : onNext),
          ),
        ],
      ),
    );
  }
}

/// Q2: "How do you identify?" — stored on-device only as a demographic
/// field. It never routes and never changes the app's shape.
class _IdentityPage extends StatelessWidget {
  const _IdentityPage({
    required this.selected,
    required this.onChanged,
    required this.onNext,
  });

  final GenderIdentity? selected;
  final ValueChanged<GenderIdentity?> onChanged;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SakhiDisplay('How do you\nidentify?', size: 36),
          const SizedBox(height: 10),
          Text(
            'Stored on this phone only.\n'
            'It never changes what Sakhi shows you.',
            style: _bodyText(Theme.of(context)),
          ),
          const SizedBox(height: 28),
          Wrap(
            alignment: WrapAlignment.start,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final value in GenderIdentity.values)
                ChoiceChip(
                  label: Text(value.label),
                  selected: selected == value,
                  showCheckmark: false,
                  shape: const StadiumBorder(),
                  side: BorderSide(
                    color: selected == value
                        ? Redesign.rose
                        : Redesign.hairline,
                    width: selected == value ? 1.5 : 1,
                  ),
                  backgroundColor: SakhiColors.card,
                  selectedColor: _roseTint,
                  labelStyle: TextStyle(
                    color: selected == value ? Redesign.roseDark : Redesign.ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                  onSelected: (on) => onChanged(on ? value : null),
                ),
            ],
          ),
          const Spacer(),
          _actionArea(
            // Optional, never blocking: gender is not used to route or change
            // anything (see user_role.dart — "Routing is driven by this role
            // — never by GenderIdentity"), and tracking your own cycle does
            // not imply a gender. Default "Prefer not to say" is fine.
            _primaryButton('Continue', onNext),
          ),
        ],
      ),
    );
  }
}

/// Tappable option card with a selected state, in the privacy-row idiom.
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.title,
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PopOnTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: selected ? _roseTint : SakhiColors.card,
          borderRadius: BorderRadius.circular(Redesign.radius),
          border: Border.all(
            color: selected ? Redesign.rose : Redesign.hairline,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Redesign.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    text,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: Redesign.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? Redesign.rose : Redesign.hairline,
                  width: 1.5,
                ),
              ),
              child: selected
                  ? const Padding(
                      padding: EdgeInsets.all(4),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Redesign.rose,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// Final onboarding page for supporters: no date picker, no cycle
/// creation — just a welcome into read-only mode.
class _SupporterDonePage extends StatelessWidget {
  const _SupporterDonePage({required this.saving, required this.onStart});

  final bool saving;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(flex: 2),
          const Center(child: _OverlappingCircles()),
          const SizedBox(height: 40),
          SakhiDisplay('Ready when\nthey are.', size: 38),
          const SizedBox(height: 14),
          Text(
            'When they share their cycle with you, it appears in the '
            'Partner tab. Nothing is shared until they choose.',
            textAlign: TextAlign.center,
            style: _bodyText(Theme.of(context)),
          ),
          const Spacer(flex: 2),
          _actionArea(
            _primaryButton(
              'Get started',
              saving ? null : onStart,
              loading: saving,
            ),
          ),
        ],
      ),
    );
  }
}

class _OverlappingCircles extends StatelessWidget {
  const _OverlappingCircles();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      height: 110,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 12,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Redesign.ink, width: 2),
              ),
            ),
          ),
          Positioned(
            right: 12,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Redesign.rose, width: 2),
              ),
            ),
          ),
          const Positioned(
            top: 0,
            child: SizedBox(
              width: 14,
              height: 14,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Redesign.rose,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivacyPage extends StatelessWidget {
  const _PrivacyPage({required this.onNext});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SakhiDisplay('Private by design.', size: 38),
          const SizedBox(height: 10),
          Text(
            'Sakhi works without an account and without a cloud.',
            style: _bodyText(Theme.of(context)),
          ),
          const SizedBox(height: 24),
          const _PrivacyRow(
            icon: Icons.person_off_outlined,
            title: 'No account',
            text: 'Use the tracker without signing in or giving us your name.',
          ),
          const _PrivacyRow(
            icon: Icons.cloud_off_outlined,
            title: 'No cloud',
            text:
                'Logs stay on your phone unless you choose to export or share.',
          ),
          const _PrivacyRow(
            icon: Icons.visibility_off_outlined,
            title: 'No analytics',
            text: "We can't see what you log. Neither can advertisers.",
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _softBeige,
              borderRadius: BorderRadius.circular(Redesign.radius),
            ),
            child: Text(
              'Your cycle data is encrypted at rest on this device. '
              'Your phone\u2019s lock screen adds another layer of privacy.',
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                // Card is always light (_softBeige): keep dark text in both
                // themes, or dark-mode muted grey washes out on cream.
                color: const Color(0xFF475569),
              ),
            ),
          ),
          const Spacer(),
          _actionArea(_primaryButton('I love that — continue', onNext)),
        ],
      ),
    );
  }
}

class _PrivacyRow extends StatelessWidget {
  const _PrivacyRow({
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Redesign.hairline)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: _roseTint, shape: BoxShape.circle),
            child: Icon(icon, color: Redesign.rose, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Redesign.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: Redesign.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The one runtime permission Sakhi asks for: notifications.
///
/// Used only for on-device cycle reminders (period due soon, fertile
/// window, gentle log nudges). Everything is computed locally — a
/// notification never carries health data anywhere.
///
/// States handled: already granted, granted on request (auto-continues),
/// denied but askable again, and permanently denied (deep-links to the
/// system Settings page). "Not now" always skips without nagging.
class _PermissionsPage extends ConsumerStatefulWidget {
  const _PermissionsPage({required this.onNext});

  final VoidCallback onNext;

  @override
  ConsumerState<_PermissionsPage> createState() => _PermissionsPageState();
}

class _PermissionsPageState extends ConsumerState<_PermissionsPage>
    with WidgetsBindingObserver {
  PermissionStatus? _status;
  bool _requesting = false;
  bool _asked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_requesting && state == AppLifecycleState.resumed) _refreshStatus();
  }

  /// Wrapped in try/catch: in widget tests there is no platform
  /// implementation, and the page must still render its initial state.
  Future<void> _refreshStatus() async {
    try {
      final status = await ref
          .read(notificationServiceProvider)
          .permissionStatus();
      if (mounted) setState(() => _status = status);
    } catch (_) {
      // Leave _status null → shows the initial "enable" state.
    }
  }

  Future<void> _request() async {
    setState(() {
      _asked = true;
      _requesting = true;
    });
    try {
      final status = await ref
          .read(notificationServiceProvider)
          .requestPermission();
      if (!mounted) return;
      setState(() => _status = status);
      if (status.isGranted) {
        ref.invalidate(notificationSyncProvider);
        widget.onNext();
      }
    } catch (_) {
      // Stay on the initial state; the user can skip or try again.
    } finally {
      if (mounted) setState(() => _requesting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final granted = _status?.isGranted ?? false;
    final permanentlyDenied = _status?.isPermanentlyDenied ?? false;
    final denied = _asked && _status != null && !granted && !permanentlyDenied;

    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: _ReminderTarget(blocked: permanentlyDenied, on: granted),
          ),
          const SizedBox(height: 28),
          Text(
            granted
                ? 'You\u2019re all set.'
                : permanentlyDenied
                ? 'Reminders are blocked'
                : 'Quiet, helpful reminders',
            textAlign: TextAlign.center,
            style: _display(34),
          ),
          const SizedBox(height: 12),
          Text(
            granted
                ? 'Sakhi schedules these reminders on your phone.'
                : permanentlyDenied
                ? 'Turn them on for Sakhi in your phone\u2019s '
                      'Settings. You can carry on without them.'
                : 'A gentle heads-up before your period and fertile '
                      'window. You can make them discreet at any time.',
            textAlign: TextAlign.center,
            style: _bodyText(theme),
          ),
          const Spacer(),
          if (denied)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'No problem — reminders stay off. '
                'You can turn them on later from your phone\u2019s Settings.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Redesign.muted,
                ),
              ),
            ),
          if (permanentlyDenied)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Notifications are turned off for Sakhi in your phone\u2019s '
                'Settings. Flip them on there if you change your mind.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Redesign.muted,
                ),
              ),
            ),
          _actionArea(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (granted)
                  _primaryButton('Continue', widget.onNext)
                else if (permanentlyDenied) ...[
                  _primaryButton('Open Settings', openAppSettings),
                  const SizedBox(height: 10),
                  _secondaryButton('Continue without reminders', widget.onNext),
                ] else if (denied) ...[
                  _primaryButton(
                    _requesting ? 'Trying…' : 'Try again',
                    _requesting ? null : _request,
                    loading: _requesting,
                  ),
                  const SizedBox(height: 10),
                  _secondaryButton('Continue', widget.onNext),
                ] else ...[
                  _primaryButton(
                    _requesting ? 'Turning on…' : 'Turn on reminders',
                    _requesting ? null : _request,
                    loading: _requesting,
                  ),
                  const SizedBox(height: 10),
                  _secondaryButton('Not now', widget.onNext),
                ],
                const SizedBox(height: 10),
                const _HealthConnectOptIn(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReminderTarget extends StatelessWidget {
  const _ReminderTarget({required this.blocked, required this.on});

  final bool blocked;
  final bool on;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final size in <double>[220, 166, 112])
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Redesign.hairline),
              ),
            ),
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: blocked
                  ? const Color(0xFFE4DDD5)
                  : _roseTint.withValues(alpha: 0.8),
            ),
          ),
          Positioned(
            top: 38,
            right: 52,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: blocked
                    ? const Color(0xFF8E837C)
                    : (on
                          ? Redesign.rose
                          : Redesign.rose.withValues(alpha: 0.7)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Optional Health Connect opt-in on the permissions page.
///
/// Never blocks onboarding: it only offers the connection, and whatever
/// the user chooses (connect, deny, dismiss), the main notification flow
/// below is untouched. Renders nothing when Health Connect is unavailable
/// on the device or when the check itself fails (e.g. widget tests).
class _HealthConnectOptIn extends ConsumerStatefulWidget {
  const _HealthConnectOptIn();

  @override
  ConsumerState<_HealthConnectOptIn> createState() =>
      _HealthConnectOptInState();
}

class _HealthConnectOptInState extends ConsumerState<_HealthConnectOptIn> {
  bool? _available;
  bool _requesting = false;
  bool _connected = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    try {
      final available = await ref
          .read(healthConnectGatewayProvider)
          .isAvailable();
      if (mounted) setState(() => _available = available);
    } catch (_) {
      // Leave _available null → renders nothing.
    }
  }

  Future<void> _connect() async {
    setState(() => _requesting = true);
    try {
      final repo = ref.read(healthConnectRepositoryProvider);
      final anyGranted = await repo.connectAll();
      if (!mounted) return;
      ref.invalidate(healthConnectDayContextProvider);
      setState(() => _connected = anyGranted);
    } catch (_) {
      // Stay on the initial state; Settings offers this again later.
    } finally {
      if (mounted) setState(() => _requesting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_available != true) return const SizedBox.shrink();
    final theme = Theme.of(context);
    if (_connected) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.check_circle_rounded,
              size: 16,
              color: Colors.green,
            ),
            const SizedBox(width: 6),
            Text(
              'Activity data connected',
              style: theme.textTheme.bodySmall?.copyWith(color: Redesign.muted),
            ),
          ],
        ),
      );
    }
    return TextButton.icon(
      onPressed: _requesting ? null : _connect,
      icon: _requesting
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.health_and_safety_outlined, size: 18),
      label: const Text('Connect steps, sleep, water and workouts (optional)'),
    );
  }
}

class _DatePage extends StatelessWidget {
  const _DatePage({
    required this.selected,
    required this.saving,
    required this.ageRange,
    required this.onAgeRangeChanged,
    required this.onPickDate,
    required this.onStart,
    required this.onSkip,
  });

  final DateTime? selected;
  final bool saving;
  final AgeRange? ageRange;
  final ValueChanged<AgeRange?> onAgeRangeChanged;
  final VoidCallback onPickDate;
  final VoidCallback onStart;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SakhiDisplay('When did your\nlast period start?', size: 34),
          const SizedBox(height: 10),
          Text(
            'This calibrates your predictions.\nYou can adjust it later.',
            style: _bodyText(Theme.of(context)),
          ),
          const SizedBox(height: 24),
          PopOnTap(
            onTap: onPickDate,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
              decoration: BoxDecoration(
                color: SakhiColors.card,
                borderRadius: BorderRadius.circular(Redesign.radius),
                border: Border.all(color: Redesign.rose, width: 1.5),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Start date',
                          style: TextStyle(fontSize: 13, color: Redesign.muted),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          selected == null
                              ? 'Choose a date'
                              : DateFormat('EEE, d MMMM').format(selected!),
                          style: _display(26),
                        ),
                      ],
                    ),
                  ),
                  const Text(
                    'Change',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Redesign.rose,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          _AgeRangeCard(selected: ageRange, onChanged: onAgeRangeChanged),
          const Spacer(),
          _actionArea(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _primaryButton(
                  'Begin tracking',
                  saving || selected == null ? null : onStart,
                  loading: saving,
                ),
                TextButton(
                  onPressed: saving ? null : onSkip,
                  child: const Text('Skip for now'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Optional age-range question. Stored on-device only; used solely to tune
/// health insights (e.g. the adolescent guard for irregular-cycle flags).
/// Skipping is the default — the user can answer, change, or clear it.
class _AgeRangeCard extends StatelessWidget {
  const _AgeRangeCard({required this.selected, required this.onChanged});

  final AgeRange? selected;
  final ValueChanged<AgeRange?> onChanged;

  @override
  Widget build(BuildContext context) {
    const options = [
      (AgeRange.under18, 'Under 18'),
      (AgeRange.adult, '18 or older'),
      (AgeRange.undisclosed, 'Prefer not to say'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'How old are you? (optional)',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w700, color: Redesign.ink),
        ),
        const SizedBox(height: 4),
        Text(
          'Only used to tune health insights on this device.',
          style: TextStyle(fontSize: 13, color: Redesign.muted),
        ),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.start,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (value, label) in options)
              ChoiceChip(
                label: Text(label),
                selected: selected == value,
                showCheckmark: false,
                shape: const StadiumBorder(),
                side: BorderSide(
                  color: selected == value ? Redesign.rose : Redesign.hairline,
                  width: selected == value ? 1.5 : 1,
                ),
                backgroundColor: SakhiColors.card,
                selectedColor: _roseTint,
                labelStyle: TextStyle(
                  color: selected == value ? Redesign.roseDark : Redesign.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
                onSelected: (on) => onChanged(on ? value : null),
              ),
          ],
        ),
      ],
    );
  }
}

class _ProgressBars extends StatelessWidget {
  const _ProgressBars({required this.count, required this.active});

  final int count;
  final int active;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Row(
        children: List.generate(count, (i) {
          final filled = i <= active;
          return Expanded(
            child: AnimatedContainer(
              duration: reduceMotion ? Duration.zero : SakhiMotion.standard,
              curve: SakhiMotion.signature,
              margin: EdgeInsets.only(right: i == count - 1 ? 0 : 6),
              height: 5,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                color: filled ? Redesign.rose : _progressIdle,
              ),
            ),
          );
        }),
      ),
    );
  }
}
