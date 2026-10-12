import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sakhi/core/theme/sakhi_design.dart';

import '../../data/health_connect_gateway.dart';
import '../../data/repositories/health_connect_repository.dart';

/// Health Connect management screen (Settings → Health Connect).
///
/// Per-type opt-in: steps, sleep, hydration, exercise. Read-only — Sakhi
/// imports these as display-only context for the daily log; manual entries
/// stay the source of truth and nothing is ever written back to the OS
/// health store. Imported data stays on this device, inside the encrypted
/// database.
class HealthConnectScreen extends ConsumerStatefulWidget {
  const HealthConnectScreen({super.key});

  @override
  ConsumerState<HealthConnectScreen> createState() =>
      _HealthConnectScreenState();
}

class _HealthConnectScreenState extends ConsumerState<HealthConnectScreen> {
  bool? _available;
  Map<HealthConnectDataType, HealthConnectPermissionState>? _states;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  HealthConnectRepository get _repo =>
      ref.read(healthConnectRepositoryProvider);

  Future<void> _refresh() async {
    try {
      final gateway = ref.read(healthConnectGatewayProvider);
      final available = await gateway.isAvailable();
      final states = <HealthConnectDataType, HealthConnectPermissionState>{};
      for (final type in HealthConnectDataType.values) {
        states[type] = available
            ? await _repo.persistedState(type)
            : HealthConnectPermissionState.unavailable;
      }
      if (mounted) {
        setState(() {
          _available = available;
          _states = states;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not check Health Connect status.');
      }
    }
  }

  Future<void> _connect(HealthConnectDataType type) async {
    setState(() => _busy = true);
    try {
      final granted = await _repo.connectType(type);
      if (mounted && !granted) {
        setState(
          () => _error =
              'Permission not granted. You can enable it any time from '
              'the system Health Connect settings.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
      await _refresh();
    }
  }

  Future<void> _disconnect() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Disconnect Health Connect?'),
        content: const Text(
          'Sakhi will delete every imported steps, sleep, hydration and '
          'exercise record from this device. Your manual logs are untouched.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await _repo.disconnect();
    } finally {
      if (mounted) setState(() => _busy = false);
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: SakhiColors.background,
      appBar: AppBar(
        title: Text('Health Connect', style: sakhiSerif(size: 24)),
        backgroundColor: SakhiColors.background,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Container(
            decoration: sakhiCardDecoration(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Read-only activity context', style: sakhiSerif(size: 18)),
                const SizedBox(height: 8),
                Text(
                  'Optionally import steps, sleep, hydration and exercise '
                  'from Health Connect as context next to your daily log. '
                  'Your manual entries always win — imports are shown '
                  'labeled by source and never change your cycle data. '
                  'Everything stays on this phone.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: SakhiColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          if (_available == false)
            Container(
              decoration: sakhiCardDecoration(),
              padding: const EdgeInsets.all(20),
              child: Text(
                'Health Connect is not available on this device. '
                'Install or update it from the Play Store to use this.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: SakhiColors.muted,
                ),
              ),
            )
          else
            Container(
              decoration: sakhiCardDecoration(),
              clipBehavior: Clip.antiAlias,
              child: Material(
                color: Colors.transparent,
                child: Column(
                  children: [
                    for (
                      var i = 0;
                      i < HealthConnectDataType.values.length;
                      i++
                    ) ...[
                      if (i > 0)
                        const Divider(height: 1, indent: 16, endIndent: 16),
                      _TypeRow(
                        type: HealthConnectDataType.values[i],
                        state:
                            _states?[HealthConnectDataType.values[i]] ??
                            HealthConnectPermissionState.unknown,
                        busy: _busy,
                        onConnect: () =>
                            _connect(HealthConnectDataType.values[i]),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          if ((_states?.values.any(
                (s) => s == HealthConnectPermissionState.granted,
              ) ??
              false))
            OutlinedButton.icon(
              onPressed: _busy ? null : _disconnect,
              icon: const Icon(Icons.link_off_rounded),
              label: const Text('Disconnect and delete imported data'),
            ),
        ],
      ),
    );
  }
}

class _TypeRow extends StatelessWidget {
  const _TypeRow({
    required this.type,
    required this.state,
    required this.busy,
    required this.onConnect,
  });

  final HealthConnectDataType type;
  final HealthConnectPermissionState state;
  final bool busy;
  final VoidCallback onConnect;

  (IconData, String, String) get _meta => switch (type) {
    HealthConnectDataType.steps => (
      Icons.directions_walk_rounded,
      'Steps',
      'Daily total as activity context',
    ),
    HealthConnectDataType.sleep => (
      Icons.bedtime_rounded,
      'Sleep',
      'Last night next to your log',
    ),
    HealthConnectDataType.hydration => (
      Icons.water_drop_rounded,
      'Hydration',
      'Daily water total in liters',
    ),
    HealthConnectDataType.exercise => (
      Icons.fitness_center_rounded,
      'Exercise',
      'Workouts as activity correlation',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, title, subtitle) = _meta;
    final granted = state == HealthConnectPermissionState.granted;
    return ListTile(
      leading: Icon(icon, color: SakhiColors.primary),
      title: Text(title),
      subtitle: Text(
        granted
            ? 'Connected — importing as context'
            : state == HealthConnectPermissionState.denied
            ? 'Not connected — enable any time'
            : subtitle,
        style: theme.textTheme.bodySmall?.copyWith(color: SakhiColors.muted),
      ),
      trailing: granted
          ? const Icon(Icons.check_circle_rounded, color: Colors.green)
          : FilledButton.tonal(
              onPressed: busy ? null : onConnect,
              child: const Text('Connect'),
            ),
    );
  }
}
