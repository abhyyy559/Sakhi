import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:sakhi/core/notifications/reminder_providers.dart';
import 'package:sakhi/core/routing/app_router.dart';
import 'package:sakhi/core/theme/app_theme.dart';
import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/irregularity_flags.dart';
import 'package:sakhi/features/cycle_tracking/domain/user_role.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/age_range_provider.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/user_role_provider.dart';
import 'package:sakhi/features/partner_mode/presentation/providers/partner_providers.dart';
import 'package:sakhi/features/health_connect/data/health_connect_gateway.dart';
import 'package:sakhi/features/health_connect/data/repositories/health_connect_repository.dart';

/// First-launch flow: welcome → role → identity → privacy → permissions →
/// last period date (or a supporter welcome page instead of the date page).
///
/// The role question ("What brings you to Sakhi?") routes the app: full
/// tracker, read-only supporter mode, or explorer. The identity question
/// ("How do you identify?") is stored on-device only and never routes.
///
/// The permissions page asks for the one runtime permission Sakhi needs
/// (notifications, for cycle reminders). Location, camera, contacts and
/// storage are never requested — nothing in the app needs them.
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
  DateTime _lastPeriodStart = today();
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
      if (saveCycle && role != UserRole.supporter) {
        await ref
            .read(cycleRepositoryProvider)
            .addCycle(startDate: _lastPeriodStart);
      }
      await saveAgeRange(_ageRange);
      final roleState = ref.read(userRoleStateProvider.notifier);
      await roleState.setRole(role);
      await roleState.saveIdentity(_identity);
      // Awaited: the router redirect listens to this state, and navigating
      // before the flag commits makes the redirect bounce back to
      // onboarding for a frame.
      await ref.read(onboardingStateProvider.notifier).complete();
      if (mounted) {
        context.go(role == UserRole.supporter ? '/partner' : '/home');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _nextPage() {
    _pageController.nextPage(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        actions: [
          TextButton(
            onPressed: () => _finish(saveCycle: false),
            child: const Text('Skip'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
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
                          initialDate: _lastPeriodStart,
                          firstDate: today().subtract(const Duration(days: 90)),
                          lastDate: today(),
                          builder: (context, child) {
                            return Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.light(
                                  primary: sakhiBlushRose,
                                  onPrimary: Colors.white,
                                  onSurface: SakhiColors.text,
                                ),
                                dialogTheme: const DialogThemeData(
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
                        if (picked != null) {
                          setState(() => _lastPeriodStart = dateOnly(picked));
                        }
                      },
                      onStart: () => _finish(saveCycle: true),
                    ),
                ],
              ),
            ),
            _Dots(count: 6, active: _page),
            const SizedBox(height: 24),
            Padding(
              padding: EdgeInsets.only(
                bottom: math.max(8.0, MediaQuery.of(context).padding.bottom),
              ),
              child: Text(
                'Sakhi · your cycle companion',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Slow-rotating, gently pulsing orb blending all four phase colors.
class _PhaseOrb extends StatefulWidget {
  const _PhaseOrb();

  @override
  State<_PhaseOrb> createState() => _PhaseOrbState();
}

class _PhaseOrbState extends State<_PhaseOrb> with TickerProviderStateMixin {
  static const _size = 230.0;

  late final AnimationController _spin;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    )..repeat();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _spin.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = [
      CyclePhase.menstrual.color,
      CyclePhase.follicular.color,
      CyclePhase.ovulatory.color,
      CyclePhase.luteal.color,
    ];
    return AnimatedBuilder(
      animation: Listenable.merge([_spin, _pulse]),
      builder: (context, _) {
        final scale = 1.0 + 0.05 * Curves.easeInOut.transform(_pulse.value);
        return Transform.scale(
          scale: scale,
          child: Container(
            width: _size,
            height: _size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: CyclePhase.menstrual.color.withValues(alpha: 0.35),
                  blurRadius: 56,
                  spreadRadius: 6,
                ),
                BoxShadow(
                  color: CyclePhase.luteal.color.withValues(alpha: 0.22),
                  blurRadius: 80,
                  spreadRadius: 10,
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Transform.rotate(
                  angle: _spin.value * 2 * math.pi,
                  child: Container(
                    width: _size,
                    height: _size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: SweepGradient(
                        colors: [...colors, colors.first],
                      ),
                    ),
                  ),
                ),
                Container(
                  width: _size * 0.66,
                  height: _size * 0.66,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Theme.of(context).scaffoldBackgroundColor,
                    boxShadow: const [sakhiSoftShadow],
                  ),
                  child: const Icon(
                    Icons.favorite_rounded,
                    size: 56,
                    color: sakhiBlushRose,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Soft ambient background blobs in phase colors.
class _AmbientBackground extends StatelessWidget {
  const _AmbientBackground();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: -70,
          right: -70,
          child: _BlurBlob(
            size: 220,
            color: CyclePhase.menstrual.color.withValues(alpha: 0.16),
          ),
        ),
        Positioned(
          bottom: 60,
          left: -80,
          child: _BlurBlob(
            size: 240,
            color: CyclePhase.luteal.color.withValues(alpha: 0.14),
          ),
        ),
        Positioned(
          top: 200,
          left: -60,
          child: _BlurBlob(
            size: 160,
            color: CyclePhase.follicular.color.withValues(alpha: 0.12),
          ),
        ),
      ],
    );
  }
}

class _BlurBlob extends StatelessWidget {
  const _BlurBlob({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [BoxShadow(color: color, blurRadius: 90, spreadRadius: 20)],
      ),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.onNext});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      children: [
        const _AmbientBackground(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 36),
          child: Column(
            children: [
              const Spacer(flex: 2),
              const _PhaseOrb(),
              const SizedBox(height: 48),
              Text(
                'Your cycle,\nbeautifully understood.',
                textAlign: TextAlign.center,
                style: serifDisplay(36, color: theme.colorScheme.onSurface),
              ),
              const SizedBox(height: 16),
              Text(
                'Sakhi learns your rhythm and turns it into calm, '
                'clear insight — designed around you.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(flex: 3),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onNext,
                  child: const Text('Get started'),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ],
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
    final theme = Theme.of(context);
    const icons = {
      UserRole.tracker: Icons.water_drop_outlined,
      UserRole.supporter: Icons.favorite_outline,
      UserRole.explorer: Icons.explore_outlined,
    };
    return Stack(
      children: [
        const _AmbientBackground(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Text(
                'What brings you\nto Sakhi?',
                textAlign: TextAlign.center,
                style: serifDisplay(32, color: theme.colorScheme.onSurface),
              ),
              const SizedBox(height: 12),
              Text(
                'This shapes what Sakhi shows you.\n'
                'You can change it later in Settings.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 32),
              for (final role in UserRole.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _ChoiceCard(
                    icon: icons[role]!,
                    title: role.label,
                    text: role.description,
                    selected: selected == role,
                    onTap: () => onChanged(role),
                  ),
                ),
              const Spacer(),
              FilledButton(
                onPressed: selected == null ? null : onNext,
                child: const Text('Continue'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ],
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
    final theme = Theme.of(context);
    return Stack(
      children: [
        const _AmbientBackground(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Text(
                'How do you\nidentify?',
                textAlign: TextAlign.center,
                style: serifDisplay(32, color: theme.colorScheme.onSurface),
              ),
              const SizedBox(height: 12),
              Text(
                'Stored on this phone only.\n'
                'It never changes what Sakhi shows you.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 32),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final value in GenderIdentity.values)
                    ChoiceChip(
                      label: Text(value.label),
                      selected: selected == value,
                      onSelected: (on) => onChanged(on ? value : null),
                    ),
                ],
              ),
              const Spacer(),
              FilledButton(
                onPressed: selected == null ? null : onNext,
                child: const Text('Continue'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tappable option card with a selected state, in the _PrivacyRow idiom.
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.icon,
    required this.title,
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(sakhiCardRadius),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          // Theme-aware: hard white cards are unreadable in dark mode
          // (near-white text on white).
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(sakhiCardRadius),
          border: Border.all(
            color: selected ? sakhiBlushRose : theme.colorScheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
          boxShadow: const [sakhiSoftShadow],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: sakhiBlushRose.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: sakhiBlushRose),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    text,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              const Icon(Icons.check_circle_rounded, color: sakhiBlushRose),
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
    final theme = Theme.of(context);
    return Stack(
      children: [
        const _AmbientBackground(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: sakhiBlushRose.withValues(alpha: 0.12),
                  boxShadow: const [sakhiSoftShadow],
                ),
                child: const Icon(
                  Icons.favorite_rounded,
                  size: 40,
                  color: sakhiBlushRose,
                ),
              ),
              const SizedBox(height: 32),
              Text(
                'Ready when\nthey are.',
                textAlign: TextAlign.center,
                style: serifDisplay(32, color: theme.colorScheme.onSurface),
              ),
              const SizedBox(height: 12),
              Text(
                'You\u2019ll see only the summaries they choose to share — '
                'nothing more. They can stop sharing anytime.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              FilledButton(
                onPressed: saving ? null : onStart,
                child: saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Get started'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ],
    );
  }
}

class _PrivacyPage extends StatelessWidget {
  const _PrivacyPage({required this.onNext});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      children: [
        const _AmbientBackground(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: CyclePhase.follicular.color.withValues(alpha: 0.16),
                  boxShadow: const [sakhiSoftShadow],
                ),
                child: Icon(
                  Icons.lock_rounded,
                  size: 40,
                  color: CyclePhase.follicular.color,
                ),
              ),
              const SizedBox(height: 32),
              Text(
                'Private by design.',
                textAlign: TextAlign.center,
                style: serifDisplay(34, color: theme.colorScheme.onSurface),
              ),
              const SizedBox(height: 12),
              Text(
                'Sakhi works without an account and without a cloud.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 36),
              const _PrivacyRow(
                icon: Icons.person_off_outlined,
                title: 'No account',
                text: 'Nothing ties your logs to an identity.',
              ),
              const SizedBox(height: 14),
              const _PrivacyRow(
                icon: Icons.cloud_off_outlined,
                title: 'No cloud',
                text: 'Your data stays in this app, on this device.',
              ),
              const SizedBox(height: 14),
              const _PrivacyRow(
                icon: Icons.visibility_off_outlined,
                title: 'No analytics',
                text: "We can't see what you log. Neither can advertisers.",
              ),
              const SizedBox(height: 28),
              Text(
                'Your cycle data is encrypted at rest on this device. '
                'Your phone\u2019s lock screen adds another layer of privacy.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              const Spacer(),
              FilledButton(
                onPressed: onNext,
                child: const Text('I love that — continue'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ],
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
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        // Theme-aware (see _ChoiceCard): hard white is unreadable in dark.
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(sakhiCardRadius),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: const [sakhiSoftShadow],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: sakhiBlushRose.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: sakhiBlushRose),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(text, style: theme.textTheme.bodyMedium),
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

class _PermissionsPageState extends ConsumerState<_PermissionsPage> {
  PermissionStatus? _status;
  bool _requesting = false;

  @override
  void initState() {
    super.initState();
    _refreshStatus();
  }

  /// Wrapped in try/catch: in widget tests there is no platform
  /// implementation, and the page must still render its initial state.
  Future<void> _refreshStatus() async {
    try {
      final status = await Permission.notification.status;
      if (mounted) setState(() => _status = status);
    } catch (_) {
      // Leave _status null → shows the initial "enable" state.
    }
  }

  Future<void> _request() async {
    setState(() => _requesting = true);
    try {
      final status = await Permission.notification.request();
      if (!mounted) return;
      setState(() => _status = status);
      if (status.isGranted) {
        // Permission just granted: schedule reminders immediately from
        // whatever cycle data exists (the sync provider keeps them fresh
        // afterwards). Never blocks onboarding on failure.
        try {
          final service = ref.read(notificationServiceProvider);
          await service.init();
          await service.refreshReminders([
            ...ref.read(cycleRemindersProvider),
            ...ref.read(partnerExpiryRemindersProvider),
          ]);
        } catch (_) {}
        // Brief confirmation beat, then continue to the date page.
        await Future.delayed(const Duration(milliseconds: 900));
        if (mounted) widget.onNext();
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
    final denied = _status != null && !granted && !permanentlyDenied;

    return Stack(
      children: [
        const _AmbientBackground(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: granted
                      ? CyclePhase.follicular.color.withValues(alpha: 0.16)
                      : sakhiBlushRose.withValues(alpha: 0.12),
                  boxShadow: const [sakhiSoftShadow],
                ),
                child: Icon(
                  granted
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_outlined,
                  size: 40,
                  color: granted ? CyclePhase.follicular.color : sakhiBlushRose,
                ),
              ),
              const SizedBox(height: 32),
              Text(
                granted
                    ? 'You\u2019re all set.'
                    : 'Gentle reminders,\nonly with your okay.',
                textAlign: TextAlign.center,
                style: serifDisplay(34, color: theme.colorScheme.onSurface),
              ),
              const SizedBox(height: 12),
              Text(
                granted
                    ? 'Sakhi will nudge you at the right moments — '
                          'everything still stays on this device.'
                    : 'Sakhi can nudge you at the right moments. '
                          'Everything is computed on your device — a reminder '
                          'never sends your health data anywhere.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 36),
              const _PrivacyRow(
                icon: Icons.event_rounded,
                title: 'Period due soon',
                text: 'A quiet heads-up a day or two before it starts.',
              ),
              const SizedBox(height: 14),
              const _PrivacyRow(
                icon: Icons.favorite_rounded,
                title: 'Fertile window',
                text: 'Know your most fertile days ahead of time.',
              ),
              const SizedBox(height: 14),
              const _PrivacyRow(
                icon: Icons.edit_note_rounded,
                title: 'Log nudges',
                text: 'A soft prompt if you forget to log for a few days.',
              ),
              const SizedBox(height: 28),
              if (denied)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'No problem — reminders stay off. '
                    'You can turn them on later from your phone\u2019s Settings.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              if (permanentlyDenied)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Notifications are turned off for Sakhi in your phone\u2019s '
                    'Settings. Flip them on there if you change your mind.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              const Spacer(),
              if (granted)
                FilledButton(
                  onPressed: widget.onNext,
                  child: const Text('Continue'),
                )
              else if (permanentlyDenied)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      onPressed: () => openAppSettings(),
                      child: const Text('Open Settings'),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: widget.onNext,
                      child: const Text('Continue without reminders'),
                    ),
                  ],
                )
              else if (denied)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      onPressed: _requesting ? null : _request,
                      child: _requesting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Try again'),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: widget.onNext,
                      child: const Text('Continue'),
                    ),
                  ],
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      onPressed: _requesting ? null : _request,
                      child: _requesting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Enable notifications'),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: widget.onNext,
                      child: const Text('Not now'),
                    ),
                  ],
                ),
              const _HealthConnectOptIn(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ],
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
      var anyGranted = false;
      // Per-type asks: the user can grant some and skip others — partial
      // grants are normal and fully supported.
      for (final type in HealthConnectDataType.values) {
        if (await repo.connectType(type)) anyGranted = true;
        if (!mounted) return;
      }
      if (mounted) setState(() => _connected = anyGranted);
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
              style: theme.textTheme.bodySmall?.copyWith(
                color: SakhiColors.muted,
              ),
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
      label: const Text('Connect activity data (optional)'),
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
  });

  final DateTime selected;
  final bool saving;
  final AgeRange? ageRange;
  final ValueChanged<AgeRange?> onAgeRangeChanged;
  final VoidCallback onPickDate;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      children: [
        const _AmbientBackground(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 36),
          // Scroll-safe: at phone test size the content fits and the
          // spacers distribute it; on short screens it scrolls instead of
          // overflowing once the age-range block is added.
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Spacer(),
                      Text(
                        'When did your\nlast period start?',
                        textAlign: TextAlign.center,
                        style: serifDisplay(
                          32,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'This calibrates your predictions.\nYou can adjust it later.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 32),
                      InkWell(
                        onTap: onPickDate,
                        borderRadius: BorderRadius.circular(28),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 28,
                            horizontal: 24,
                          ),
                          decoration: BoxDecoration(
                            // Theme-aware (see _ChoiceCard): hard white is
                            // unreadable in dark mode.
                            color: theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant,
                            ),
                            boxShadow: const [sakhiSoftShadow],
                          ),
                          child: Column(
                            children: [
                              Text(
                                DateFormat('EEEE').format(selected),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: sakhiBlushRose,
                                  letterSpacing: 1.4,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                DateFormat('d').format(selected),
                                style: serifDisplay(
                                  72,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              Text(
                                DateFormat('MMMM yyyy').format(selected),
                                style: serifHeadline(
                                  20,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.calendar_today_outlined,
                                    size: 16,
                                    color: sakhiBlushRose,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Tap to change',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: sakhiBlushRose,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      _AgeRangeCard(
                        selected: ageRange,
                        onChanged: onAgeRangeChanged,
                      ),
                      const Spacer(),
                      FilledButton(
                        onPressed: saving ? null : onStart,
                        child: saving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Begin tracking'),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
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
    final theme = Theme.of(context);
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
          textAlign: TextAlign.center,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Only used to tune health insights on this device.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (value, label) in options)
              ChoiceChip(
                label: Text(label),
                selected: selected == value,
                onSelected: (on) => onChanged(on ? value : null),
              ),
          ],
        ),
      ],
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.active});

  final int count;
  final int active;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final isActive = i == active;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 28 : 8,
          height: 8,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: isActive
                ? sakhiBlushRose
                : sakhiBlushRose.withValues(alpha: 0.22),
          ),
        );
      }),
    );
  }
}
