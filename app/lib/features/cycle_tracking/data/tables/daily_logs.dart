import 'package:drift/drift.dart';

import 'cycles.dart';

/// One row per calendar day. [date] is date-only (midnight local).
class DailyLogs extends Table {
  @override
  String get tableName => 'daily_logs';

  IntColumn get id => integer().autoIncrement()();
  // One log per calendar day. Store as date-only (midnight local normalized).
  DateTimeColumn get date => dateTime().unique()();
  // NOTE (v1 schema review): reserved, currently never written. Which cycle
  // a log belongs to is derived at read time from dates; if cycle-scoped
  // queries ever need an index, wire this — otherwise drop before v1.
  IntColumn get cycleId => integer().nullable().references(
    Cycles,
    #id,
    onDelete: KeyAction.setNull,
  )();
  // 1–5 scales. Null = not logged.
  IntColumn get mood => integer().nullable()(); // 1 awful … 5 great
  IntColumn get energy => integer().nullable()(); // 1 drained … 5 wired
  RealColumn get sleepHours => real().nullable()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
