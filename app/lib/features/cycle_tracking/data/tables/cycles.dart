import 'package:drift/drift.dart';

/// A menstrual cycle: one row per recorded period.
/// Null [endDate] = cycle still ongoing (no end logged yet).
class Cycles extends Table {
  // Pinned: drift's default would also snake_case this, but the index SQL in
  // docs/drift-schema.md must never silently drift out of sync.
  @override
  String get tableName => 'cycles';

  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get startDate => dateTime()();
  // Null = cycle still ongoing (no end logged yet).
  DateTimeColumn get endDate => dateTime().nullable()();
  // 0 = spotting, 1 = light, 2 = medium, 3 = heavy. Null = not logged.
  IntColumn get flowIntensity => integer().nullable()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
