part of '../onboarding_screen.dart';

class _PermissionsPage extends ConsumerStatefulWidget {
  const _PermissionsPage({required this.onNext, required this.tracking});
  final bool tracking;

  final VoidCallback onNext;

  @override
  ConsumerState<_PermissionsPage> createState() => _PermissionsPageState();
}

class _PermissionsPageState extends ConsumerState<_PermissionsPage>
    with WidgetsBindingObserver {
  bool _attempted = false;
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_requesting) _refreshStatus();
  }

  PermissionStatus? _status;
  bool _requesting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
    setState(() {
      _requesting = true;
      _attempted = true;
    });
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
    final denied =
        _attempted && _status != null && !granted && !permanentlyDenied;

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
                ? 'Sakhi will nudge you at the right moments — '
                      'everything still stays on this device.'
                : permanentlyDenied
                ? 'Turn them on for Sakhi in your phone\u2019s '
                      'Settings. You can carry on without them.'
                : !widget.tracking
                ? 'Reminders are optional. You can always change your mind in Settings.'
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
                if (widget.tracking) const _HealthConnectOptIn(),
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
      label: const Text('Connect activity data (optional)'),
    );
  }
}
