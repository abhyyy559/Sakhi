import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/health_connect_repository.dart';
import '../providers/health_connect_providers.dart';

/// Runs a Health Connect foreground reconcile on app launch and every
/// resume — the v1 replacement for background reads (which are best-effort
/// OS-scheduled and skipped per the launch plan).
///
/// Best-effort and silent: a reconcile never throws, never shows UI, and
/// never blocks the app. Placed inside MaterialApp's builder so it sits
/// above the router.
class HealthConnectForegroundSync extends ConsumerStatefulWidget {
  const HealthConnectForegroundSync({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<HealthConnectForegroundSync> createState() =>
      _HealthConnectForegroundSyncState();
}

class _HealthConnectForegroundSyncState
    extends ConsumerState<HealthConnectForegroundSync>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Launch counts as a foreground entry.
    _reconcile();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _reconcile();
  }

  Future<void> _reconcile() async {
    try {
      await ref.read(healthConnectRepositoryProvider).reconcile();
      // Fresh data for any visible context card.
      if (mounted) {
        ref.invalidate(healthConnectDayContextProvider(DateTime.now()));
      }
    } catch (_) {
      // Reconcile is total by contract; this is a second net for
      // provider-construction failures (e.g. prefs unavailable).
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
