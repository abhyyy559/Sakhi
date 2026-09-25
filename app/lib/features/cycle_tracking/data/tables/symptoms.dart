import 'package:drift/drift.dart';

import 'daily_logs.dart';

/// One row per (day, symptom). Severity is color-coded in the chip grid.
class Symptoms extends Table {
  @override
  String get tableName => 'symptoms';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get dailyLogId =>
      integer().references(DailyLogs, #id, onDelete: KeyAction.cascade)();
  // Canonical keys: cramps, headache, bloating, cravings, acne, backache,
  // nausea, breast_tenderness, fatigue, insomnia, discharge_change, spotting.
  // Free-form additions allowed; the UI groups unknown keys under "other".
  TextColumn get symptomType => text()();
  // 1 = mild … 4 = severe.
  IntColumn get severity => integer().withDefault(const Constant(1))();

  @override
  List<Set<Column>> get uniqueKeys => [
    {dailyLogId, symptomType},
  ];
}
