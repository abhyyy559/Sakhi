import 'dart:convert';

import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';

import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/domain/reminder_schedule.dart';

/// What a partner is allowed to see, and — just as important — what they
/// can NEVER see.
///
/// This file is the enforcement point for the research brief's hard rule:
/// **derived summaries only**. Raw cycle logs, symptom logs, mood/energy/
/// pain entries, notes, sexual-activity data, and full history never leave
/// the device through partner sharing, under any scope. The type system
/// helps: [PartnerSummaryInput] carries only pre-derived values, so the
/// builder below cannot even *reach* the raw tables.

/// Canonical shareable fields. CLOSED set — anything not listed here can
/// never be serialized into a partner summary. If a new field is ever
/// needed, it must be added here deliberately, with a consent-screen label.
abstract final class PartnerFields {
  static const periodDates = 'period_dates';
  static const fertileWindow = 'fertile_window';
  static const ovulationDay = 'ovulation_day';
  static const pmsWindow = 'pms_window';
  static const nextPeriodEta = 'next_period_eta';

  static const List<String> all = [
    periodDates,
    fertileWindow,
    ovulationDay,
    pmsWindow,
    nextPeriodEta,
  ];

  /// Fields that must never appear in a summary, asserted in tests.
  /// (Defense in depth: the builder only writes whitelisted keys, but the
  /// test pins the forbidden vocabulary explicitly.)
  static const List<String> neverShared = [
    'symptoms',
    'symptom',
    'mood',
    'energy',
    'pain',
    'notes',
    'note',
    'sex',
    'sexual_activity',
    'logs',
    'history',
    'raw',
  ];
}

/// Scope presets from the consent screen.
enum PartnerScopePreset {
  /// Narrowest (default): next expected period date + due-in-N-days.
  periodTiming('period_timing', 'Period timing only'),

  /// Period dates + fertile window + ovulation prediction.
  cyclePhases('cycle_phases', 'Cycle phases'),

  /// Per-field toggles.
  custom('custom', 'Custom');

  const PartnerScopePreset(this.storageKey, this.label);

  final String storageKey;
  final String label;

  static PartnerScopePreset fromStorageKey(String key) {
    return PartnerScopePreset.values.firstWhere(
      (p) => p.storageKey == key,
      orElse: () => PartnerScopePreset.periodTiming,
    );
  }
}

/// Which fields each preset enables. Custom is resolved from the toggles.
Set<String> presetFields(PartnerScopePreset preset) {
  switch (preset) {
    case PartnerScopePreset.periodTiming:
      return {PartnerFields.nextPeriodEta};
    case PartnerScopePreset.cyclePhases:
      return {
        PartnerFields.periodDates,
        PartnerFields.fertileWindow,
        PartnerFields.ovulationDay,
        PartnerFields.nextPeriodEta,
      };
    case PartnerScopePreset.custom:
      return {};
  }
}

/// Plain-language consent copy per field: the consent screen shows exactly
/// these lines, so "what they'll see" is never vague.
abstract final class PartnerFieldInfo {
  static const Map<String, ({String title, String sees})> all = {
    PartnerFields.periodDates: (
      title: 'Period dates',
      sees: 'Which days of the current cycle are period days.',
    ),
    PartnerFields.fertileWindow: (
      title: 'Fertile window',
      sees: 'The estimated fertile window dates for this cycle.',
    ),
    PartnerFields.ovulationDay: (
      title: 'Ovulation day',
      sees: 'The estimated ovulation date for this cycle.',
    ),
    PartnerFields.pmsWindow: (
      title: 'PMS window',
      sees: 'The few days before the expected period, labelled as PMS days.',
    ),
    PartnerFields.nextPeriodEta: (
      title: 'Next period estimate',
      sees: 'The expected date of the next period, and how many days away.',
    ),
  };
}

/// Derived-only input to the summary builder.
///
/// Every value here is a *prediction or calendar fact*, never a log entry.
/// Callers compute these from cycle stats; the raw daily_logs/symptoms
/// tables are not referenced anywhere in this file.
class PartnerSummaryInput {
  PartnerSummaryInput({
    this.nextPeriodStart,
    this.dueInDays,
    this.periodDates = const [],
    this.fertileStart,
    this.fertileEnd,
    this.ovulationDay,
    this.pmsStart,
    this.pmsEnd,
    DateTime? generatedAt,
  }) : generatedAt = generatedAt ?? DateTime.now();

  final DateTime? nextPeriodStart;
  final int? dueInDays;

  /// Period days of the CURRENT cycle only. Never history.
  final List<DateTime> periodDates;
  final DateTime? fertileStart;
  final DateTime? fertileEnd;
  final DateTime? ovulationDay;
  final DateTime? pmsStart;
  final DateTime? pmsEnd;
  final DateTime generatedAt;

  /// Derives shareable values from cycle predictions. All inputs are
  /// aggregates — no raw logs cross this boundary.
  ///
  /// [predictedNext] should be the owner's own next-period prediction
  /// ([predictedNextPeriod]) so the partner never sees a date that
  /// contradicts the owner's Home screen. When omitted, falls back to
  /// `latestPeriodStart + avgCycleLength` (kept for tests / simple callers).
  static PartnerSummaryInput derive({
    required DateTime? latestPeriodStart,
    required int avgCycleLength,
    required List<DateTime> currentPeriodDates,
    DateTime? predictedNext,
    bool predictionsPaused = false,
    DateTime? now,
  }) {
    final today = dateOnly(now ?? DateTime.now());
    if (latestPeriodStart == null ||
        predictionsPaused ||
        dateOnly(latestPeriodStart).isAfter(today)) {
      return PartnerSummaryInput(generatedAt: today);
    }
    final start = dateOnly(latestPeriodStart);
    final next = predictedNext != null
        ? dateOnly(predictedNext)
        : calendarOffset(start, avgCycleLength.clamp(1, 90));
    final fertile = predictedFertileWindow(
      periodStart: start,
      cycleLength: avgCycleLength,
    );
    final ovulation = calendarOffset(start, ovulationOffset(avgCycleLength));
    return PartnerSummaryInput(
      nextPeriodStart: next,
      dueInDays: daysBetween(today, next),
      // Current cycle only: drop anything older than the latest start.
      periodDates: currentPeriodDates
          .map(dateOnly)
          .where((d) => !d.isBefore(start))
          .take(10)
          .toList(),
      fertileStart: dateOnly(fertile.start),
      fertileEnd: dateOnly(fertile.end),
      ovulationDay: dateOnly(ovulation),
      pmsStart: calendarOffset(next, -5),
      pmsEnd: calendarOffset(next, -1),
      generatedAt: today,
    );
  }
}

/// The partner-visible summary: a whitelist-built map.
///
/// Keys are ALWAYS a subset of [PartnerFields.all]. Serialization writes
/// only known keys; deserialization rejects unknown keys. There is no code
/// path that can smuggle a raw field through.
class PartnerSummary {
  PartnerSummary._(this.fields);

  final Map<String, dynamic> fields;

  /// Mirror of the grant expiry (metadata, not a shared field). Lets the
  /// partner's screen say when sharing ends. Null = until revoked.
  DateTime? get expiresAt {
    final raw = fields['expires_at'];
    if (raw is! String) return null;
    return DateTime.tryParse(raw);
  }

  /// Copy with grant-expiry metadata attached.
  PartnerSummary withExpiry(DateTime? expiresAt) {
    final copy = Map<String, dynamic>.from(fields);
    copy['expires_at'] = expiresAt?.toUtc().toIso8601String();
    return PartnerSummary._(copy);
  }

  String toJson() => jsonEncode({
    'v': 1,
    'generated_at': fields['generated_at'],
    'expires_at': fields['expires_at'],
    'fields': fields['fields'],
  });

  /// Parses a received summary, dropping/rejecting anything outside the
  /// whitelist — a malicious or buggy sender cannot widen the schema.
  ///
  /// Payloads whose `'v'` is not 1 are rejected outright: a future v2
  /// sender's fields must never be silently misparsed as v1.
  factory PartnerSummary.fromJson(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('Partner summary must be a JSON object.');
    }
    final map = Map<String, dynamic>.from(decoded);
    if (map['v'] != 1) {
      throw FormatException(
        'Unsupported partner summary version: ${map['v']} (expected 1).',
      );
    }
    final fields = map['fields'];
    if (fields is! Map) {
      throw const FormatException('Partner summary fields must be an object.');
    }
    // Validate nested keys and dates too. Only canonical calendar dates
    // may reach the renderer or be persisted in a received snapshot.
    final inner = <String, dynamic>{
      for (final entry in fields.entries)
        if (entry.key is String && _isValidFieldValue(entry.key, entry.value))
          entry.key as String: entry.value,
    };
    final expiry = _timestamp(map['expires_at']);
    if (map['expires_at'] != null && expiry == null) {
      throw const FormatException('Invalid partner grant expiry.');
    }
    return PartnerSummary._({
      'generated_at': _timestamp(map['generated_at']),
      'expires_at': expiry,
      'fields': inner,
    });
  }

  static String? _timestamp(Object? value) =>
      value is String ? DateTime.tryParse(value)?.toIso8601String() : null;

  static final _calendarDate = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  static bool _isDate(Object? value) {
    if (value is! String || !_calendarDate.hasMatch(value)) return false;
    final date = DateTime.tryParse(value);
    return date != null && date.toIso8601String().startsWith('${value}T');
  }

  /// Shape check for a whitelisted field. Mirrors exactly what
  /// [buildPartnerSummary] writes; anything else is corrupt or hostile input.
  static bool _isValidFieldValue(String key, Object? value) {
    switch (key) {
      case PartnerFields.nextPeriodEta:
        return value is Map &&
            value.length == 2 &&
            _isDate(value['date']) &&
            value['due_in_days'] is int;
      case PartnerFields.periodDates:
        return value is List && value.length <= 10 && value.every(_isDate);
      case PartnerFields.fertileWindow:
      case PartnerFields.pmsWindow:
        return value is Map &&
            value.length == 2 &&
            _isDate(value['start']) &&
            _isDate(value['end']);
      case PartnerFields.ovulationDay:
        return value is Map && value.length == 1 && _isDate(value['date']);
      default:
        return false;
    }
  }

  /// Empty summary (e.g. partner view before the first sync).
  factory PartnerSummary.empty() =>
      PartnerSummary._({'generated_at': null, 'fields': <String, dynamic>{}});
}

/// Builds the exact payload the partner will see.
///
/// [enabledFields] is the owner's consent state. A field is included only
/// when it is BOTH enabled AND has a value — the partner can never infer
/// which disabled fields exist, because the key is simply absent.
PartnerSummary buildPartnerSummary({
  required PartnerSummaryInput input,
  required Set<String> enabledFields,
}) {
  String iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  final fields = <String, dynamic>{};

  bool on(String f) => enabledFields.contains(f);

  if (on(PartnerFields.nextPeriodEta) && input.nextPeriodStart != null) {
    fields[PartnerFields.nextPeriodEta] = {
      'date': iso(input.nextPeriodStart!),
      'due_in_days': input.dueInDays,
    };
  }
  if (on(PartnerFields.periodDates) && input.periodDates.isNotEmpty) {
    fields[PartnerFields.periodDates] = [
      for (final d in input.periodDates) iso(d),
    ];
  }
  if (on(PartnerFields.fertileWindow) &&
      input.fertileStart != null &&
      input.fertileEnd != null) {
    fields[PartnerFields.fertileWindow] = {
      'start': iso(input.fertileStart!),
      'end': iso(input.fertileEnd!),
    };
  }
  if (on(PartnerFields.ovulationDay) && input.ovulationDay != null) {
    fields[PartnerFields.ovulationDay] = {'date': iso(input.ovulationDay!)};
  }
  if (on(PartnerFields.pmsWindow) &&
      input.pmsStart != null &&
      input.pmsEnd != null) {
    fields[PartnerFields.pmsWindow] = {
      'start': iso(input.pmsStart!),
      'end': iso(input.pmsEnd!),
    };
  }

  // Belt and braces: strip anything that is not a canonical field, even
  // though only canonical keys are ever written above.
  fields.removeWhere((k, _) => !PartnerFields.all.contains(k));

  return PartnerSummary._({
    'generated_at': input.generatedAt.toIso8601String(),
    'expires_at': null,
    'fields': fields,
  });
}
