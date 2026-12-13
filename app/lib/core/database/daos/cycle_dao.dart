import 'package:drift/drift.dart';

import '../app_database.dart';

/// Data access for [Cycles]. Plain Dart — no extra drift codegen needed.
class CycleDao {
  CycleDao(this._db);

  final AppDatabase _db;

  /// Keep the validation read and its write in one serialized transaction.
  Future<T> atomic<T>(Future<T> Function() operation) =>
      _db.transaction(operation);

  /// All cycles, newest first.
  Future<List<Cycle>> getAll() {
    return (_db.select(_db.cycles)..orderBy([
          (c) => OrderingTerm(expression: c.startDate, mode: OrderingMode.desc),
        ]))
        .get();
  }

  /// All cycles, newest first, as a live stream.
  Stream<List<Cycle>> watchAll() {
    return (_db.select(_db.cycles)..orderBy([
          (c) => OrderingTerm(expression: c.startDate, mode: OrderingMode.desc),
        ]))
        .watch();
  }

  Future<Cycle?> getById(int id) {
    return (_db.select(
      _db.cycles,
    )..where((c) => c.id.equals(id))).getSingleOrNull();
  }

  /// The most recent cycle by start date, or null if none logged.
  Future<Cycle?> getLatest() {
    return (_db.select(_db.cycles)
          ..orderBy([
            (c) =>
                OrderingTerm(expression: c.startDate, mode: OrderingMode.desc),
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Live stream of the most recent cycle (null when no cycles exist).
  Stream<Cycle?> watchLatest() {
    return (_db.select(_db.cycles)
          ..orderBy([
            (c) =>
                OrderingTerm(expression: c.startDate, mode: OrderingMode.desc),
          ])
          ..limit(1))
        .watchSingleOrNull();
  }

  Future<int> insert(CyclesCompanion entry) =>
      _db.into(_db.cycles).insert(entry);

  Future<bool> replace(CyclesCompanion entry) =>
      _db.update(_db.cycles).replace(entry);

  Future<int> deleteById(int id) {
    return (_db.delete(_db.cycles)..where((c) => c.id.equals(id))).go();
  }
}
