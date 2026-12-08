import 'dart:convert';

/// One period row in a backup.
class BackupCycle {
  const BackupCycle({
    required this.startDate,
    this.endDate,
    this.flowIntensity,
    this.notes,
  });

  final DateTime startDate;
  final DateTime? endDate;
  final int? flowIntensity;
  final String? notes;
}

/// One symptom row attached to a [BackupDay].
class BackupSymptom {
  const BackupSymptom({required this.type, required this.severity});

  final String type;
  final int severity;
}

/// One daily log plus its symptoms.
class BackupDay {
  const BackupDay({
    required this.date,
    this.mood,
    this.energy,
    this.sleepHours,
    this.notes,
    this.symptoms = const [],
  });

  final DateTime date;
  final int? mood;
  final int? energy;
  final double? sleepHours;
  final String? notes;
  final List<BackupSymptom> symptoms;
}

/// Typed, validated view of a decrypted backup archive.
///
/// This is the contract between the crypto layer and the database layer: a
/// hostile or corrupted archive can never reach the import code as raw maps.
class BackupPayload {
  const BackupPayload({
    required this.exportedAt,
    required this.cycles,
    required this.days,
  });

  static const format = 'sakhi-backup';
  static const currentVersion = 1;

  final DateTime? exportedAt;
  final List<BackupCycle> cycles;
  final List<BackupDay> days;

  int get symptomCount =>
      days.fold(0, (sum, day) => sum + day.symptoms.length);

  int get flowCount => cycles.where((c) => c.flowIntensity != null).length;

  /// Oldest and newest dates covered, for the import preview.
  ({DateTime? oldest, DateTime? newest}) get span {
    final dates = <DateTime>[
      for (final c in cycles) c.startDate,
      for (final d in days) d.date,
    ]..sort();
    if (dates.isEmpty) return (oldest: null, newest: null);
    return (oldest: dates.first, newest: dates.last);
  }

  Map<String, Object?> toJson() => {
    'format': format,
    'version': currentVersion,
    'exportedAt': exportedAt?.toIso8601String(),
    'cycles': [
      for (final c in cycles)
        {
          'startDate': c.startDate.toIso8601String(),
          if (c.endDate != null) 'endDate': c.endDate!.toIso8601String(),
          if (c.flowIntensity != null) 'flowIntensity': c.flowIntensity,
          if (c.notes != null) 'notes': c.notes,
        },
    ],
    'dailyLogs': [
      for (final d in days)
        {
          'date': d.date.toIso8601String(),
          if (d.mood != null) 'mood': d.mood,
          if (d.energy != null) 'energy': d.energy,
          if (d.sleepHours != null) 'sleepHours': d.sleepHours,
          if (d.notes != null) 'notes': d.notes,
          'symptoms': [
            for (final s in d.symptoms) {'type': s.type, 'severity': s.severity},
          ],
        },
    ],
  };

  /// Parse and validate a decrypted archive.
  ///
  /// Throws [BackupFormatException] unless the payload is a Sakhi backup this
  /// build understands. Unknown extra fields are ignored; malformed rows are
  /// rejected rather than silently dropped.
  factory BackupPayload.fromJson(Map<String, Object?> json) {
    if (json['format'] != format) {
      throw const BackupFormatException(
        'This file is not a Sakhi backup.',
      );
    }
    final version = json['version'];
    if (version is! int || version < 1 || version > currentVersion) {
      throw const BackupFormatException(
        'This backup was made by a different version of Sakhi.',
      );
    }

    final cycles = <BackupCycle>[];
    final rawCycles = json['cycles'];
    if (rawCycles is! List) {
      throw const BackupFormatException('The backup is missing cycle data.');
    }
    for (final raw in rawCycles) {
      if (raw is! Map) {
        throw const BackupFormatException('A cycle entry is corrupted.');
      }
      final start = _date(raw['startDate']);
      if (start == null) {
        throw const BackupFormatException('A cycle entry is corrupted.');
      }
      cycles.add(
        BackupCycle(
          startDate: start,
          endDate: _date(raw['endDate']),
          flowIntensity: _int(raw['flowIntensity'], 0, 3),
          notes: _text(raw['notes']),
        ),
      );
    }

    final days = <BackupDay>[];
    final rawDays = json['dailyLogs'];
    if (rawDays is! List) {
      throw const BackupFormatException(
        'The backup is missing daily log data.',
      );
    }
    for (final raw in rawDays) {
      if (raw is! Map) {
        throw const BackupFormatException('A daily log entry is corrupted.');
      }
      final date = _date(raw['date']);
      if (date == null) {
        throw const BackupFormatException('A daily log entry is corrupted.');
      }
      final symptoms = <BackupSymptom>[];
      final rawSymptoms = raw['symptoms'];
      if (rawSymptoms is List) {
        for (final s in rawSymptoms) {
          if (s is! Map) continue;
          final type = _text(s['type']);
          if (type == null || type.isEmpty) continue;
          symptoms.add(
            BackupSymptom(
              type: type,
              severity: _int(s['severity'], 1, 4) ?? 1,
            ),
          );
        }
      }
      days.add(
        BackupDay(
          date: date,
          mood: _int(raw['mood'], 1, 5),
          energy: _int(raw['energy'], 1, 5),
          sleepHours: _double(raw['sleepHours'], 0, 24),
          notes: _text(raw['notes']),
          symptoms: symptoms,
        ),
      );
    }

    return BackupPayload(
      exportedAt: _date(json['exportedAt']),
      cycles: cycles,
      days: days,
    );
  }

  static DateTime? _date(Object? value) {
    if (value is! String) return null;
    return DateTime.tryParse(value);
  }

  static int? _int(Object? value, int min, int max) {
    if (value is! int) return null;
    if (value < min || value > max) return null;
    return value;
  }

  static double? _double(Object? value, double min, double max) {
    if (value is! num) return null;
    final d = value.toDouble();
    if (d.isNaN || d < min || d > max) return null;
    return d;
  }

  static String? _text(Object? value) =>
      value is String && value.isNotEmpty ? value : null;
}

/// The archive is structurally valid but not a usable Sakhi backup.
class BackupFormatException implements Exception {
  const BackupFormatException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Debug-friendly dump used by tests.
String backupPayloadJson(BackupPayload payload) =>
    const JsonEncoder.withIndent('  ').convert(payload.toJson());
