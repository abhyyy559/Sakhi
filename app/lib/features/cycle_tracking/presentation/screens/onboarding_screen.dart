import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:sakhi/core/branding/brand_intro.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/core/notifications/reminder_providers.dart';
import 'package:sakhi/core/routing/app_router.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/irregularity_flags.dart';
import 'package:sakhi/features/cycle_tracking/domain/user_role.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/age_range_provider.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/user_role_provider.dart';
import 'package:sakhi/features/partner_mode/presentation/providers/partner_providers.dart';
import 'package:sakhi/features/health_connect/data/health_connect_gateway.dart';
import 'package:sakhi/features/health_connect/data/repositories/health_connect_repository.dart';
import 'package:sakhi/motion/motion.dart';

part 'onboarding/permissions.dart';
part 'onboarding/questions.dart';
part 'onboarding/role_reveal.dart';

Color get _roseTint => SakhiColors.primaryTint;

TextStyle _display(double size, {Color? color}) => TextStyle(
  fontFamily: 'Fraunces',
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
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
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

    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: textColor,
        disabledBackgroundColor: color.withValues(alpha: 0.35),
        disabledForegroundColor: SakhiColors.text.withValues(alpha: 0.65),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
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

/// A single, guarded step is mounted at a time. There is no horizontal
/// scrollable or off-screen action to bypass a required choice.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  late final _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _ready = false;

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  int _page = 0;
  bool _saving = false;
  DateTime? _lastPeriodStart;
  AgeRange? _ageRange;
  UserRole? _role;
  GenderIdentity? _identity;
  String? _problem;

  void _move(int from, int to) {
    if (_saving || _page != from || !mounted) return;
    if (to > from &&
        ((from == 1 && _role == null) || (from == 2 && _identity == null))) {
      return;
    }
    setState(() {
      _page = to;
      _problem = null;
    });
  }

  Future<void> _pick() async {
    final now = dateOnly(ref.read(nowProvider));
    final picked = await showDatePicker(
      context: context,
      initialDate: _lastPeriodStart ?? now,
      firstDate: DateTime(now.year, now.month, now.day - 90),
      lastDate: now,
    );
    if (mounted && picked != null) setState(() => _lastPeriodStart = picked);
  }

  Future<void> _finish({bool saveCycle = false}) async {
    final role = _role;
    final start = _lastPeriodStart;
    if (_saving || _page != 5 || role == null || _identity == null) return;
    if (saveCycle && (role != UserRole.tracker || start == null)) return;
    setState(() {
      _saving = true;
      _problem = null;
    });
    try {
      final roles = ref.read(userRoleStateProvider.notifier);
      final completion = ref.read(onboardingStateProvider.notifier);
      if (saveCycle) {
        final repository = ref.read(cycleRepositoryProvider);
        // Retrying after a preference write failed must be idempotent.
        final existing = await repository.getCycles();
        if (!existing.any((row) => isSameDay(row.startDate, start!))) {
          await repository.addCycle(startDate: start!);
        }
      }
      if (role == UserRole.tracker) await saveAgeRange(_ageRange);
      await roles.setRole(role);
      await roles.saveIdentity(_identity);
      if (!mounted) return;
      ref.invalidate(ageRangeProvider);
      if (!MediaQuery.disableAnimationsOf(context)) {
        setState(() => _ready = true);
        await _reveal.forward(from: 0).orCancel;
        if (!mounted) return;
      }
      // The router observes completion and chooses the role's landing page.
      await completion.complete();
    } on TickerCanceled {
      // The enclosing session was closed before navigation.
      return;
    } on CycleLogException catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _ready = false;
          _problem = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _ready = false;
          _problem = 'Setup could not finish. Please try again.';
        });
      }
    }
  }

  Widget _step(int index) {
    void advance() => _move(index, index + 1);
    return switch (index) {
      0 => _WelcomePage(onNext: advance),
      1 => _RolePage(
        selected: _role,
        onChanged: (r) => setState(() => _role = r),
        onNext: advance,
      ),
      2 => _IdentityPage(
        selected: _identity,
        onChanged: (v) => setState(() => _identity = v),
        onNext: advance,
      ),
      3 => _PrivacyPage(onNext: advance),
      4 => _PermissionsPage(
        onNext: advance,
        tracking: _role == UserRole.tracker,
      ),
      _ when _role == UserRole.supporter => _SupporterDonePage(
        saving: _saving,
        onStart: _finish,
      ),
      _ when _role == UserRole.explorer => _pageShell(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Spacer(),
            const _Portrait(),
            const SizedBox(height: 24),
            const SakhiDisplay('Start with a little curiosity.', size: 34),
            const SizedBox(height: 12),
            const Text(
              'Explore the phase guides at your own pace. No period dates needed.',
            ),
            const Spacer(),
            _actionArea(_primaryButton('Start exploring', _finish)),
          ],
        ),
      ),
      _ => _DatePage(
        selected: _lastPeriodStart,
        saving: _saving,
        ageRange: _ageRange,
        onAgeRangeChanged: (v) => setState(() => _ageRange = v),
        onPickDate: _pick,
        onSkip: _finish,
        onStart: () => _finish(saveCycle: true),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final current = _page;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return PopScope(
      canPop: current == 0 && !_saving,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && current > 0) _move(current, current - 1);
      },
      child: Scaffold(
        backgroundColor: current == 0 ? const Color(0xff150c12) : null,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                children: [
                  if (current > 0 && !_saving)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 24, 0),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: 'Previous step',
                            onPressed: () => _move(current, current - 1),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: LinearProgressIndicator(
                              value: current / 5,
                              minHeight: 5,
                              borderRadius: BorderRadius.circular(8),
                              semanticsLabel: 'Setup progress',
                              backgroundColor: Redesign.hairline,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Text(
                            '$current / 5',
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                        ],
                      ),
                    ),
                  if (_problem != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          _problem!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: _ready
                        ? _RoleReveal(role: _role!, animation: _reveal)
                        : _saving
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (!reduce) const CircularProgressIndicator(),
                                const SizedBox(height: 18),
                                const Text(
                                  'Saving your choices on this phone…',
                                ),
                              ],
                            ),
                          )
                        : TweenAnimationBuilder<double>(
                            key: ValueKey(current),
                            tween: Tween(begin: reduce ? 1.0 : 0.0, end: 1),
                            duration: reduce
                                ? Duration.zero
                                : const Duration(milliseconds: 280),
                            curve: Curves.easeOutCubic,
                            child: _step(current),
                            builder: (_, t, child) => Opacity(
                              opacity: t,
                              child: Transform.translate(
                                offset: Offset(0, 12 * (1 - t)),
                                child: child,
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Portrait extends StatelessWidget {
  const _Portrait();
  @override
  Widget build(BuildContext context) => Center(
    child: Image.asset(
      'assets/brand/sakhi.webp',
      height: (MediaQuery.sizeOf(context).height * .36).clamp(166, 324),
      excludeFromSemantics: true,
    ),
  );
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.onNext});
  final VoidCallback onNext;
  static const _cream = Color(0xfffff5e9);

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final width = MediaQuery.sizeOf(context).width;
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          const Center(child: SakhiDisplay('Sakhi', size: 28, color: _cream)),
          const Spacer(flex: 3),
          const SizedBox(height: 24),
          Center(
            child: TweenAnimationBuilder<double>(
              duration: reduced
                  ? Duration.zero
                  : const Duration(milliseconds: 1100),
              tween: Tween(begin: reduced ? 1 : 0, end: 1),
              curve: Curves.easeOutCubic,
              child: SizedBox.square(
                dimension: (width * .72).clamp(176, 284),
                child: const _WelcomeOrb(),
              ),
              builder: (_, t, child) => Transform.rotate(
                angle: (t - 1) * .52,
                child: Transform.scale(scale: .87 + t * .13, child: child),
              ),
            ),
          ),
          const SizedBox(height: 28),
          const Spacer(flex: 2),
          Text.rich(
            const TextSpan(
              text: 'Your cycle,\n',
              children: [
                TextSpan(
                  text: 'understood.',
                  style: TextStyle(
                    fontStyle: FontStyle.italic,
                    color: Color(0xfff6bdca),
                  ),
                ),
              ],
            ),
            style: serifDisplay(
              (width * .124).clamp(34, 54),
              color: _cream,
            ).copyWith(height: 1.04),
          ),
          const SizedBox(height: 16),
          const Text(
            'Track privately without an account.',
            style: TextStyle(
              color: Color(0xffdbcbd0),
              fontSize: 16,
              height: 1.45,
            ),
          ),
          const Spacer(flex: 2),
          const SizedBox(height: 28),
          _primaryButton(
            'Get started',
            onNext,
            color: _cream,
            textColor: const Color(0xff28131d),
          ),
        ],
      ),
    );
  }
}

/// The original four phase colours, blended inside a single orbit.
class _WelcomeOrb extends StatelessWidget {
  const _WelcomeOrb();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0x55f0dcdb)),
              ),
            ),
          ),
          FractionallySizedBox(
            widthFactor: .86,
            heightFactor: .86,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(
                  transform: GradientRotation(-2.35),
                  colors: [
                    Color(0xffe58c9f),
                    Color(0xff8cd6ad),
                    Color(0xffeaa77a),
                    Color(0xffa194d0),
                    Color(0xffe58c9f),
                  ],
                ),
                boxShadow: [
                  BoxShadow(color: Color(0x40c64a72), blurRadius: 48),
                ],
              ),
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: Alignment(-.22, -.22),
                    radius: .64,
                    colors: [
                      Color(0xfffce5dc),
                      Color(0x6cffe0ec),
                      Color(0x00ffbbdf),
                      Color(0x88311131),
                    ],
                    stops: [0, .46, .72, 1],
                  ),
                ),
              ),
            ),
          ),
          const Align(
            alignment: Alignment(.752, -.752),
            child: CircleAvatar(radius: 8, backgroundColor: Color(0xffeb698a)),
          ),
        ],
      ),
    );
  }
}
