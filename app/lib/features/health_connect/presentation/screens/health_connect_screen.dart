import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/utils/clock.dart';

import '../../data/health_connect_gateway.dart';
import '../../data/repositories/health_connect_repository.dart';
import '../providers/health_connect_providers.dart';

/// Health Connect: an actual activity dashboard plus per-type permissions.
///
/// Read-only. Sakhi imports steps, sleep, hydration and exercise as context
/// for the daily log; it never writes back and never changes cycle data.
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
  bool _canDisconnect = false;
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
      final repo = _repo;
      final available = await gateway.isAvailable();
      final states = <HealthConnectDataType, HealthConnectPermissionState>{};
      final canDisconnect = await repo.hasImportDataOrConsent;
      for (final type in HealthConnectDataType.values) {
        states[type] = available
            ? await repo.persistedState(type)
            : HealthConnectPermissionState.unavailable;
      }
      if (mounted) {
        setState(() {
          _available = available;
          _states = states;
          _canDisconnect = canDisconnect;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not check Health Connect status.');
      }
    }
  }

  Future<void> _connect(HealthConnectDataType type) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final granted = await _repo.connectType(type);
      if (!mounted) return;
      if (granted) {
        ref.invalidate(healthConnectDayContextProvider);
      } else if (mounted) {
        setState(
          () => _error =
              'Permission not granted. You can enable it any time from '
              'the system Health Connect settings.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not import right now. Try again.');
      }
    } finally {
      if (mounted) {
        await _refresh();
        if (mounted) setState(() => _busy = false);
      }
    }
  }

  Future<void> _syncNow() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final report = await _repo.reconcile();
      if (!mounted) return;
      ref.invalidate(healthConnectDayContextProvider);
      final imported = report.types.fold<int>(
        0,
        (sum, t) => sum + t.importedCount,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              report.skippedForUnavailable
                  ? 'Health Connect is unavailable. Try again when it is available.'
                  : report.types.any(
                      (t) => t.state == HealthConnectPermissionState.unknown,
                    )
                  ? 'Some data could not be refreshed. Try again.'
                  : !report.types.any(
                      (t) => t.state == HealthConnectPermissionState.granted,
                    )
                  ? 'Connect a data type below to import it.'
                  : imported == 0
                  ? 'Nothing new to import for the last 7 days. '
                        'Check that the source app is writing to Health Connect.'
                  : 'Imported $imported record${imported == 1 ? '' : 's'}.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Import failed. Health Connect may be busy.');
      }
    } finally {
      if (mounted) {
        await _refresh();
        if (mounted) setState(() => _busy = false);
      }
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
      if (!mounted) return;
      ref.invalidate(healthConnectDayContextProvider);
      setState(() => _error = null);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not finish deleting imported data. Try again.',
        );
      }
    } finally {
      if (mounted) {
        await _refresh();
        if (mounted) setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = ref.watch(nowProvider);
    final today = DateTime(now.year, now.month, now.day);
    final todayCtx = ref.watch(healthConnectDayContextProvider(today)).value;
    return Scaffold(
      backgroundColor: SakhiColors.background,
      appBar: AppBar(
        title: Text('Health Connect', style: sakhiSerif(size: 24)),
        backgroundColor: SakhiColors.background,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          // ---- Today, as a real activity dashboard -------------------------
          Container(
            decoration: sakhiCardDecoration(),
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Today at a glance',
                        style: sakhiSerif(size: 20),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _busy || _available != true ? null : _syncNow,
                      icon: _busy
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.sync_rounded, size: 16),
                      label: const Text('Sync now'),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                _ActivityGrid(context: todayCtx),
                const SizedBox(height: 10),
                Text(
                  todayCtx == null || todayCtx.isEmpty
                      ? 'Nothing imported for today yet. Tap Sync now. If it '
                            'stays empty: check the type is connected below, '
                            'and that the source app (Fit, Samsung Health, '
                            'etc.) actually writes it to Health Connect.'
                      : 'Source labels come from Android Health Connect. '
                            'Imported data is display-only: it never changes '
                            'cycle day, phase, predictions or insight scores.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: SakhiColors.muted,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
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
                        Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: SakhiColors.border,
                        ),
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
          // ---- 7-day steps, like an activity app ---------------------------
          if (_canDisconnect) ...[
            _WeekStepsCard(today: today),
            const SizedBox(height: 14),
          ],
          // ---- Read-only explanation --------------------------------------
          Container(
            decoration: sakhiCardDecoration(),
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('What Sakhi does with it', style: sakhiSerif(size: 16)),
                const SizedBox(height: 6),
                for (final line in const [
                  'Reads daily totals for the types you enable — nothing else.',
                  'Shows them as context beside your daily log and Insights.',
                  'Never changes cycle day, phase, fertile window, next-period '
                      'date or any insight score: those use only what you log.',
                  'Never writes back to Health Connect, never uploads, never '
                      'diagnoses.',
                  'Disconnect deletes the imported rows from this phone.',
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '—  ',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: SakhiColors.muted,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            line,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: SakhiColors.muted,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_canDisconnect)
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

class _ActivityGrid extends StatelessWidget {
  const _ActivityGrid({required this.context});

  final HealthConnectDayContext? context;

  @override
  Widget build(BuildContext buildContext) {
    final c = context;
    final steps = c?.steps?.total;
    final sleep = c?.sleep?.total;
    final water = c?.hydration?.total;
    final exercise = c == null || c.exercise.isEmpty
        ? null
        : c.exercise.fold<double>(0, (sum, s) => sum + s.minutes);

    return LayoutBuilder(
      builder: (context, constraints) {
        final twoUp = constraints.maxWidth > 320;
        final width = twoUp
            ? (constraints.maxWidth - 10) / 2
            : constraints.maxWidth;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SizedBox(
              width: width,
              child: _ActivityTile(
                icon: Icons.directions_walk_rounded,
                label: 'Steps',
                value: steps == null
                    ? '—'
                    : steps >= 1000
                    ? '${(steps / 1000).toStringAsFixed(1)}k'
                    : '${steps.round()}',
                unit: c?.steps == null
                    ? 'no data today'
                    : 'steps · ${c!.steps!.sourceLabel}${c.steps!.isFresh ? '' : ' (cached)'}',
              ),
            ),
            SizedBox(
              width: width,
              child: _ActivityTile(
                icon: Icons.bedtime_rounded,
                label: 'Sleep',
                value: sleep == null ? '—' : _hours(sleep),
                unit: c?.sleep == null
                    ? 'no data last night'
                    : 'last night · ${c!.sleep!.sourceLabel}${c.sleep!.isFresh ? '' : ' (cached)'}',
              ),
            ),
            SizedBox(
              width: width,
              child: _ActivityTile(
                icon: Icons.water_drop_rounded,
                label: 'Water',
                value: water == null ? '—' : water.toStringAsFixed(1),
                unit: c?.hydration == null
                    ? 'no data today'
                    : 'litres · ${c!.hydration!.sourceLabel}${c.hydration!.isFresh ? '' : ' (cached)'}',
              ),
            ),
            SizedBox(
              width: width,
              child: _ActivityTile(
                icon: Icons.fitness_center_rounded,
                label: 'Exercise',
                value: exercise == null ? '—' : '${exercise.round()}',
                unit: c == null || c.exercise.isEmpty
                    ? 'no workouts today'
                    : 'minutes · ${c.exercise.map((e) => e.sourceLabel).toSet().join(', ')}${c.exercise.any((e) => !e.isFresh) ? ' (cached)' : ''}',
              ),
            ),
          ],
        );
      },
    );
  }

  static String _hours(double h) {
    final whole = h.floor();
    final minutes = ((h - whole) * 60).round();
    if (whole == 0) return '${minutes}m';
    return minutes == 0 ? '${whole}h' : '${whole}h ${minutes}m';
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
  });

  final IconData icon;
  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
      decoration: BoxDecoration(
        color: SakhiColors.primaryTint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: SakhiColors.accentText),
              const SizedBox(width: 6),
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                  color: SakhiColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Fraunces',
              fontFamilyFallback: const ['serif'],
              fontSize: 26,
              height: 1,
              fontWeight: FontWeight.w600,
              color: SakhiColors.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(unit, style: TextStyle(fontSize: 11, color: SakhiColors.muted)),
        ],
      ),
    );
  }
}

/// Seven-day steps, with today highlighted. Bars are scaled to the week's
/// maximum so a low-movement week still reads as a shape, not a flat line.
class _WeekStepsCard extends ConsumerWidget {
  const _WeekStepsCard({required this.today});

  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = [
      for (var i = 6; i >= 0; i--)
        DateTime(today.year, today.month, today.day - i),
    ];
    final values = <double?>[
      for (final d in days)
        ref.watch(healthConnectDayContextProvider(d)).value?.steps?.total,
    ];
    final max = values.whereType<double>().fold<double>(0, math.max);
    final theme = Theme.of(context);

    return Container(
      decoration: sakhiCardDecoration(),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Steps · last 7 days', style: sakhiSerif(size: 16)),
          const SizedBox(height: 12),
          SizedBox(
            height: 96,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < days.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: values[i] == null || max == 0
                                  ? 0.04
                                  : (values[i]! / max).clamp(0.04, 1.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: i == days.length - 1
                                      ? SakhiColors.accentText
                                      : SakhiColors.primaryTint,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _weekday(days[i]),
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: i == days.length - 1
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: SakhiColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            max == 0
                ? 'No step records in the last seven days.'
                : 'Today: ${values.last == null ? '—' : '${values.last!.round()} steps'}. '
                      'Bars are your imported totals, not a goal.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: SakhiColors.muted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  static String _weekday(DateTime d) =>
      const ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'][d.weekday - 1];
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
      'Daily water total in litres',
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
      leading: Icon(icon, color: SakhiColors.accentText),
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
          ? Icon(
              Icons.check_circle_rounded,
              color: theme.brightness == Brightness.dark
                  ? const Color(0xFF7BC9A6)
                  : const Color(0xFF2E7D32),
            )
          : FilledButton.tonal(
              onPressed: busy ? null : onConnect,
              child: const Text('Connect'),
            ),
    );
  }
}
