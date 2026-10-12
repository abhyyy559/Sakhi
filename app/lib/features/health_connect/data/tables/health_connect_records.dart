import 'package:drift/drift.dart';

/// Imported Health Connect records (Android). READ-ONLY cache of the four
/// locked data types: steps, sleep, hydration, exercise.
///
/// Each row is display-only context — manual entries stay the source of
/// truth and nothing here is ever merged into cycle history or written
/// back to the OS health store. Rows carry their source package/app name
/// so the UI can label every value ("from Health Connect" / source app).
///
/// Dedup: the unique key on (data_type, source_package, start_time, end_time)
/// makes re-imports idempotent — the same record from the same app can
/// never be stored twice. Times are normalized to UTC millis on import.
class HealthConnectRecords extends Table {
  @override
  String get tableName => 'health_connect_records';

  IntColumn get id => integer().autoIncrement()();

  /// One of: 'steps', 'sleep', 'hydration', 'exercise'.
  TextColumn get dataType => text()();

  /// UTC epoch millis. Normalized on import (timezone normalization).
  IntColumn get startTimeUtcMs => integer()();
  IntColumn get endTimeUtcMs => integer()();

  /// Steps: count. Sleep: hours. Hydration: liters. Exercise: minutes.
  RealColumn get value => real()();
  TextColumn get unit => text()();

  /// Health Connect source, e.g. 'com.google.android.apps.fitness'.
  /// Part of the dedup key: the same workout recorded by two apps is two
  /// rows, each labeled — never silently merged.
  TextColumn get sourcePackage => text()();
  TextColumn get sourceAppName => text().withDefault(const Constant(''))();

  DateTimeColumn get importedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
    {dataType, sourcePackage, startTimeUtcMs, endTimeUtcMs},
  ];
}
