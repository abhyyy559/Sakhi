import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/database/daos/health_connect_dao.dart';
import 'package:sakhi/core/database/database_provider.dart';

import '../health_connect_gateway.dart';

part 'health_connect_repository.g.dart';

/// How many days back a foreground reconcile pulls. Enough for "today +
/// last night" context; the OS default 30-day history is more than this,
/// so no `READ_HEALTH_DATA_HISTORY` permission is needed.
const healthConnectBackfillDays = 7;

/// The platform gateway. A manual provider (not @riverpod): the
/// riverpod_generator cannot emit the abstract [HealthConnectGateway]
/// return type. Overridden in tests with a fake.
final healthConnectGatewayProvider = Provider<HealthConnectGateway>(
  (ref) => HealthPluginGateway(),
);

/// Shared repository instance.
@riverpod
HealthConnectRepository healthConnectRepository(Ref ref) {
  return HealthConnectRepository(
    dao: ref.watch(appDatabaseProvider).healthConnectDao,
    gateway: ref.watch(healthConnectGatewayProvider),
    prefsFuture: SharedPreferences.getInstance(),
  );
}

/// Per-type outcome of one reconcile pass.
class HealthConnectTypeSync {
  const HealthConnectTypeSync({
    required this.type,
    required this.state,
    required this.importedCount,
    this.lastSyncAt,
  });

  final HealthConnectDataType type;
  final HealthConnectPermissionState state;
  final int importedCount;
  final DateTime? lastSyncAt;
}

/// Outcome of [HealthConnectRepository.reconcile].
class HealthConnectSyncReport {
  const HealthConnectSyncReport({
    required this.types,
    required this.skippedForUnavailable,
  });

  final List<HealthConnectTypeSync> types;
  final bool skippedForUnavailable;
}

/// One aggregated value for a day: total, unit, where it came from, and
/// whether it is fresh (imported while the type is currently granted).
class HealthConnectDayValue {
  const HealthConnectDayValue({
    required this.total,
    required this.unit,
    required this.sourceLabel,
    required this.isFresh,
  });

  final double total;
  final String unit;

  /// Human source label, e.g. 'Fit' or 'Fit + 1 other'. Every imported
  /// value shown in the UI carries one of these.
  final String sourceLabel;
  final bool isFresh;
}

/// One exercise session for a day.
class HealthConnectExerciseSession {
  const HealthConnectExerciseSession({
    required this.minutes,
    required this.sourceLabel,
    required this.startLocal,
    required this.isFresh,
  });

  final double minutes;
  final String sourceLabel;
  final DateTime startLocal;

  /// Whether the exercise type is currently granted (imported while
  /// granted). After revocation, sessions render with the stale
  /// "reconnect" label like every other type.
  final bool isFresh;
}

/// Display-only daily context from Health Connect. Manual entries always
/// win: this is never merged into cycle history, only shown alongside it.
class HealthConnectDayContext {
  const HealthConnectDayContext({
    this.steps,
    this.sleep,
    this.hydration,
    this.exercise = const [],
  });

  /// Today's step total.
  final HealthConnectDayValue? steps;

  /// Last night's sleep: sessions that ended on [day], summed.
  final HealthConnectDayValue? sleep;

  /// Today's hydration total.
  final HealthConnectDayValue? hydration;

  /// Today's exercise sessions.
  final List<HealthConnectExerciseSession> exercise;

  bool get isEmpty =>
      steps == null && sleep == null && hydration == null && exercise.isEmpty;
}

/// Read-only Health Connect import: reconcile, query, disconnect.
///
/// Conflict policy: imported data is display-only context labeled by
/// source. It never touches cycle tables, never overwrites manual
/// entries, and is never written back to the OS health store.
class HealthConnectRepository {
  HealthConnectRepository({
    required this._dao,
    required this._gateway,
    required this._prefsFuture,
  });

  final HealthConnectDao _dao;
  final HealthConnectGateway _gateway;
  final Future<SharedPreferences> _prefsFuture;

  static String _statusKey(HealthConnectDataType type) =>
      'health_connect.status.${type.name}';
  static String _syncKey(HealthConnectDataType type) =>
      'health_connect.last_sync.${type.name}';

  /// The persisted per-type state from the last reconcile.
  Future<HealthConnectPermissionState> persistedState(
    HealthConnectDataType type,
  ) async {
    final raw = (await _prefsFuture).getString(_statusKey(type));
    return HealthConnectPermissionState.values.asNameMap()[raw] ??
        HealthConnectPermissionState.unknown;
  }

  Future<DateTime?> lastSyncAt(HealthConnectDataType type) async {
    final raw = (await _prefsFuture).getString(_syncKey(type));
    return raw == null ? null : DateTime.tryParse(raw);
  }

  Future<void> _persist(
    HealthConnectDataType type,
    HealthConnectPermissionState state, {
    DateTime? syncedAt,
  }) async {
    final prefs = await _prefsFuture;
    await prefs.setString(_statusKey(type), state.name);
    if (syncedAt != null) {
      await prefs.setString(_syncKey(type), syncedAt.toIso8601String());
    }
  }

  /// Foreground reconciliation: for every granted type, pull the backfill
  /// window and upsert (dedup via the table's unique key). Ungranted types
  /// are skipped without querying — Android throws on those. Never throws:
  /// any failure degrades to "no new data", never a crash or a block.
  Future<HealthConnectSyncReport> reconcile({DateTime? now}) async {
    final at = now ?? DateTime.now();
    try {
      if (!await _gateway.isAvailable()) {
        return const HealthConnectSyncReport(
          types: [],
          skippedForUnavailable: true,
        );
      }
      final start = at.subtract(
        const Duration(days: healthConnectBackfillDays),
      );
      final results = <HealthConnectTypeSync>[];
      for (final type in HealthConnectDataType.values) {
        HealthConnectPermissionState state;
        int imported = 0;
        try {
          state = await _gateway.permissionState(type);
          if (state == HealthConnectPermissionState.granted) {
            final records = await _gateway.readRecords(
              type: type,
              start: start,
              end: at,
            );
            imported = await _dao.upsertAll([
              for (final r in records)
                HealthConnectRecordsCompanion.insert(
                  dataType: r.dataType.name,
                  startTimeUtcMs: r.startUtc.millisecondsSinceEpoch,
                  endTimeUtcMs: r.endUtc.millisecondsSinceEpoch,
                  value: r.value,
                  unit: r.unit,
                  sourcePackage: r.sourcePackage,
                  sourceAppName: Value(r.sourceAppName),
                ),
            ]);
          }
        } catch (_) {
          // Per-type isolation: one failing type (revoked mid-read,
          // provider hiccup) must not abort the other three.
          state = HealthConnectPermissionState.unknown;
        }
        final syncedAt = state == HealthConnectPermissionState.granted
            ? at
            : null;
        await _persist(type, state, syncedAt: syncedAt);
        results.add(
          HealthConnectTypeSync(
            type: type,
            state: state,
            importedCount: imported,
            lastSyncAt: syncedAt ?? await lastSyncAt(type),
          ),
        );
      }
      return HealthConnectSyncReport(
        types: results,
        skippedForUnavailable: false,
      );
    } catch (_) {
      return const HealthConnectSyncReport(
        types: [],
        skippedForUnavailable: true,
      );
    }
  }

  /// Ask the OS for one data type. Returns true only if the OS reports it
  /// granted afterwards. On success, runs a reconcile so the new data
  /// appears immediately.
  Future<bool> connectType(HealthConnectDataType type) async {
    final granted = await _gateway.requestPermission(type);
    if (granted) {
      await reconcile();
    } else {
      await _persist(type, await _gateway.permissionState(type));
    }
    return granted;
  }

  /// Disconnect: drops every imported row and resets per-type state.
  /// The OS-side grant is left alone — the user revokes that in the
  /// Health Connect system UI; here we just forget what we imported.
  Future<void> disconnect() async {
    await _dao.clearAll();
    final prefs = await _prefsFuture;
    for (final type in HealthConnectDataType.values) {
      await prefs.remove(_statusKey(type));
      await prefs.remove(_syncKey(type));
    }
  }

  /// Whether [day]'s data for [type] may be presented as fresh: the type
  /// is currently granted AND synced today. Revocation therefore flips
  /// previously imported numbers to stale instead of showing them as
  /// current — never stale data presented as fresh.
  Future<bool> isFresh(HealthConnectDataType type, DateTime day) async {
    if (await persistedState(type) != HealthConnectPermissionState.granted) {
      return false;
    }
    final synced = await lastSyncAt(type);
    if (synced == null) return false;
    return synced.year == day.year &&
        synced.month == day.month &&
        synced.day == day.day;
  }

  String _sourceLabel(Iterable<HealthConnectRecord> rows) {
    final names = {
      for (final r in rows)
        r.sourceAppName.isNotEmpty ? r.sourceAppName : r.sourcePackage,
    };
    if (names.isEmpty) return 'Health Connect';
    final first = names.first;
    return names.length == 1 ? first : '$first + ${names.length - 1} other';
  }

  Future<HealthConnectDayValue?> _sumValue(
    List<HealthConnectRecord> rows,
    HealthConnectDataType type,
    DateTime day,
  ) async {
    if (rows.isEmpty) return null;
    final total = rows.fold<double>(0, (sum, r) => sum + r.value);
    return HealthConnectDayValue(
      total: total,
      unit: rows.first.unit,
      sourceLabel: _sourceLabel(rows),
      isFresh: await isFresh(type, day),
    );
  }

  /// Display-only context for [day] (local calendar day).
  Future<HealthConnectDayContext> dayContext(DateTime day) async {
    final stepsRows = await _dao.recordsForDay(
      HealthConnectDataType.steps.name,
      day,
    );
    final hydrationRows = await _dao.recordsForDay(
      HealthConnectDataType.hydration.name,
      day,
    );
    // Sleep: sessions that ENDED on this day = "last night".
    final sleepRows =
        (await _dao.recordsForDay(HealthConnectDataType.sleep.name, day)).where(
          (r) {
            final endLocal = DateTime.fromMillisecondsSinceEpoch(
              r.endTimeUtcMs,
              isUtc: true,
            ).toLocal();
            return endLocal.year == day.year &&
                endLocal.month == day.month &&
                endLocal.day == day.day;
          },
        ).toList();
    final exerciseRows = await _dao.recordsForDay(
      HealthConnectDataType.exercise.name,
      day,
    );

    final exerciseFresh = await isFresh(HealthConnectDataType.exercise, day);

    return HealthConnectDayContext(
      steps: await _sumValue(stepsRows, HealthConnectDataType.steps, day),
      sleep: await _sumValue(sleepRows, HealthConnectDataType.sleep, day),
      hydration: await _sumValue(
        hydrationRows,
        HealthConnectDataType.hydration,
        day,
      ),
      exercise: [
        for (final r in exerciseRows)
          HealthConnectExerciseSession(
            minutes: r.value,
            sourceLabel: _sourceLabel([r]),
            startLocal: DateTime.fromMillisecondsSinceEpoch(
              r.startTimeUtcMs,
              isUtc: true,
            ).toLocal(),
            isFresh: exerciseFresh,
          ),
      ],
    );
  }
}
