import 'dart:io';

import 'package:health/health.dart';
import 'package:permission_handler/permission_handler.dart';

/// The four Health Connect data types Sakhi reads. Locked scope: nothing
/// else is ever requested, and the reads are strictly one-way — manual
/// entries stay the source of truth, imported data is display-only context.
enum HealthConnectDataType { steps, sleep, hydration, exercise }

/// Per-type permission state, as observed from the OS.
enum HealthConnectPermissionState {
  /// Not checked yet (or the check itself failed).
  unknown,

  /// The OS reports this type as granted — queries are safe.
  granted,

  /// Denied, or revoked after having been granted. Queries for this type
  /// must be skipped: on Android, querying an ungranted Health Connect
  /// type throws.
  denied,

  /// Health Connect is not available on this device (no Play Store
  /// provider / pre-Android-14 without the app, or non-Android platform).
  unavailable,
}

/// One imported record, already normalized: UTC timestamps, canonical
/// value/unit per type, and the Health Connect source for labeling and
/// dedup. Pure Dart — no dependency on the `health` plugin's types, so the
/// repository and tests never touch platform channels.
class ImportedHealthRecord {
  const ImportedHealthRecord({
    required this.dataType,
    required this.startUtc,
    required this.endUtc,
    required this.value,
    required this.unit,
    required this.sourcePackage,
    required this.sourceAppName,
  });

  final HealthConnectDataType dataType;

  /// Normalized to UTC on import (timezone normalization for dedup).
  final DateTime startUtc;
  final DateTime endUtc;

  /// Steps: count. Sleep: hours. Hydration: liters. Exercise: minutes.
  final double value;
  final String unit;

  /// Health Connect source, e.g. 'com.google.android.apps.fitness'.
  final String sourcePackage;
  final String sourceAppName;
}

/// Thin seam between Sakhi and the `health` plugin. Every method is
/// total: platform failures (no Health Connect, revoked mid-call, channel
/// errors) surface as benign values, never exceptions, so a hostile OS
/// state can never crash or block the app. Tests implement this interface
/// directly — no MethodChannel mocking required.
abstract class HealthConnectGateway {
  /// Whether Health Connect is usable on this device right now.
  Future<bool> isAvailable();

  /// The OS-reported permission state for one data type. Never throws.
  Future<HealthConnectPermissionState> permissionState(
    HealthConnectDataType type,
  );

  /// Shows the OS permission sheet for one data type. Returns true only if
  /// the OS reports the type granted afterwards. Never throws, never
  /// blocks: a dismissal is just `false`.
  Future<bool> requestPermission(HealthConnectDataType type);

  /// Reads [type] in [start, end). Returns [] on any failure — including
  /// ungranted types and revoked-mid-read. Times are normalized to UTC.
  Future<List<ImportedHealthRecord>> readRecords({
    required HealthConnectDataType type,
    required DateTime start,
    required DateTime end,
  });
}

/// Production gateway backed by the `health` plugin (Health Connect on
/// Android). READ access only — the plugin is never asked for write
/// permissions and no write API is ever called.
class HealthPluginGateway implements HealthConnectGateway {
  HealthPluginGateway([Health? health]) : _health = health ?? Health();

  final Health _health;

  static HealthDataType _map(HealthConnectDataType type) => switch (type) {
    HealthConnectDataType.steps => HealthDataType.STEPS,
    HealthConnectDataType.sleep => HealthDataType.SLEEP_SESSION,
    HealthConnectDataType.hydration => HealthDataType.WATER,
    HealthConnectDataType.exercise => HealthDataType.WORKOUT,
  };

  /// Canonical (value, unit) per type from a raw data point.
  static (double, String)? _canonicalize(
    HealthConnectDataType type,
    HealthDataPoint point,
  ) {
    num? numeric;
    final v = point.value;
    if (v is NumericHealthValue) numeric = v.numericValue;
    switch (type) {
      case HealthConnectDataType.steps:
        // Steps arrive as a plain count.
        final n = numeric;
        if (n == null || n <= 0) return null;
        return (n.toDouble(), 'count');
      case HealthConnectDataType.sleep:
        // A sleep session's value is its span; ignore zero-length sessions.
        final hours = point.dateTo.difference(point.dateFrom).inMinutes / 60.0;
        if (hours <= 0) return null;
        return (hours, 'h');
      case HealthConnectDataType.hydration:
        // Requested in liters via preferredUnits below.
        final n = numeric;
        if (n == null || n <= 0) return null;
        return (n.toDouble(), 'L');
      case HealthConnectDataType.exercise:
        // A workout's value is its span, in minutes.
        final minutes = point.dateTo
            .difference(point.dateFrom)
            .inMinutes
            .toDouble();
        if (minutes <= 0) return null;
        return (minutes, 'min');
    }
  }

  @override
  Future<bool> isAvailable() async {
    try {
      if (!Platform.isAndroid) return false;
      return await _health.getHealthConnectSdkStatus() ==
          HealthConnectSdkStatus.sdkAvailable;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<HealthConnectPermissionState> permissionState(
    HealthConnectDataType type,
  ) async {
    try {
      if (!await isAvailable()) {
        return HealthConnectPermissionState.unavailable;
      }
      final granted = await _health.hasPermissions([_map(type)]);
      return granted == true
          ? HealthConnectPermissionState.granted
          : HealthConnectPermissionState.denied;
    } catch (_) {
      return HealthConnectPermissionState.unknown;
    }
  }

  @override
  Future<bool> requestPermission(HealthConnectDataType type) async {
    try {
      if (!await isAvailable()) return false;
      // Android requires Activity Recognition for fitness data (steps);
      // without it Health Connect silently denies the steps type.
      if (type == HealthConnectDataType.steps) {
        final state = await Permission.activityRecognition.request();
        if (!state.isGranted) return false;
      }
      // Health Connect's OS sheet must be granted for all four types in one
      // request. Asking one at a time is a common cause of "nothing happens"
      // or a sheet that reappears without granting anything.
      await _health.requestAuthorization(
        HealthConnectDataType.values.map(_map).toList(),
      );
      return await permissionState(type) ==
          HealthConnectPermissionState.granted;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<ImportedHealthRecord>> readRecords({
    required HealthConnectDataType type,
    required DateTime start,
    required DateTime end,
  }) async {
    try {
      if (!await isAvailable()) return const [];
      if (await permissionState(type) != HealthConnectPermissionState.granted) {
        // Gating every query: Android throws on ungranted types.
        return const [];
      }
      final points = await _health.getHealthDataFromTypes(
        types: [_map(type)],
        startTime: start,
        endTime: end,
        preferredUnits: {HealthDataType.WATER: HealthDataUnit.LITER},
      );
      final records = <ImportedHealthRecord>[];
      for (final point in points) {
        final canonical = _canonicalize(type, point);
        if (canonical == null) continue;
        records.add(
          ImportedHealthRecord(
            dataType: type,
            startUtc: point.dateFrom.toUtc(),
            endUtc: point.dateTo.toUtc(),
            value: canonical.$1,
            unit: canonical.$2,
            sourcePackage: point.sourceId,
            sourceAppName: point.sourceName,
          ),
        );
      }
      return records;
    } catch (_) {
      // Revoked mid-read, provider update race, channel failure — the
      // repository treats [] as "nothing new", never as an error.
      return const [];
    }
  }
}
