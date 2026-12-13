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

  int get symptomCount => days.fold(0, (sum, day) => sum + day.symptoms.length);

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
            for (final s in d.symptoms)
              {'type': s.type, 'severity': s.severity},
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
      throw const BackupFormatException('This file is not a Sakhi backup.');
    }
    final version = json['version'];
    if (version is! int || version < 1 || version > currentVersion) {
      throw const BackupFormatException(
        'This backup was made by a different version of Sakhi.',
      );
    }

    final cycles = <BackupCycle>[];
    final starts = <DateTime>{};
    final rawCycles = json['cycles'];
    if (rawCycles is! List) {
      throw const BackupFormatException('The backup is missing cycle data.');
    }
    for (final raw in rawCycles) {
      if (raw is! Map) {
        throw const BackupFormatException('A cycle entry is corrupted.');
      }
      final start = _calendarDate(raw['startDate']);
      final end = _calendarDate(raw['endDate']);
      if (start == null || (end != null && end.isBefore(start))) {
        throw const BackupFormatException('A cycle entry is corrupted.');
      }
      if (!starts.add(start)) {
        throw const BackupFormatException('A period is listed twice.');
      }
      cycles.add(
        BackupCycle(
          startDate: start,
          endDate: end,
          flowIntensity: _int(raw['flowIntensity'], 0, 3),
          notes: _text(raw['notes']),
        ),
      );
    }

    final days = <BackupDay>[];
    final logDates = <DateTime>{};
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
      final date = _calendarDate(raw['date']);
      if (date == null) {
        throw const BackupFormatException('A daily log entry is corrupted.');
      }
      if (!logDates.add(date)) {
        throw const BackupFormatException('A daily log is listed twice.');
      }
      final symptoms = <BackupSymptom>[];
      final symptomTypes = <String>{};
      final rawSymptoms = raw['symptoms'];
      if (rawSymptoms != null && rawSymptoms is! List) {
        throw const BackupFormatException('A symptom list is corrupted.');
      }
      if (rawSymptoms is List) {
        for (final s in rawSymptoms) {
          if (s is! Map) {
            throw const BackupFormatException('A symptom entry is corrupted.');
          }
          final type = _text(s['type']);
          if (type == null || type.trim().isEmpty) {
            throw const BackupFormatException('A symptom name is missing.');
          }
          if (!symptomTypes.add(type)) {
            throw const BackupFormatException(
              'A symptom is repeated on one day.',
            );
          }
          symptoms.add(
            BackupSymptom(type: type, severity: _int(s['severity'], 1, 4) ?? 1),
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
      exportedAt: DateTime.tryParse(_text(json['exportedAt']) ?? ''),
      cycles: cycles,
      days: days,
    );
  }

  // A day in a backup is a civil date. Preserve its printed day across
  // timezones, and reject rollover dates before a replace can erase history.
  static DateTime? _calendarDate(Object? value) {
    if (value == null) return null;
    if (value is! String || DateTime.tryParse(value) == null) {
      throw const BackupFormatException('A backup date is invalid.');
    }
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})(?:$|[Tt ])')
        .firstMatch(value);
    if (match == null) {
      throw const BackupFormatException('A backup date is invalid.');
    }
    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      throw const BackupFormatException('A backup date is invalid.');
    }
    return date;
  }

  static int? _int(Object? value, int min, int max) {
    if (value == null) return null;
    if (value is! int || value < min || value > max) {
      throw const BackupFormatException('A logged rating is invalid.');
    }
    return value;
  }

  static double? _double(Object? value, double min, double max) {
    if (value == null) return null;
    if (value is! num || !value.isFinite || value < min || value > max) {
      throw const BackupFormatException('A logged measurement is invalid.');
    }
    return value.toDouble();
  }

  static String? _text(Object? value) {
    if (value == null || value is String) return value as String?;
    throw const BackupFormatException('A text entry is corrupted.');
  }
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
