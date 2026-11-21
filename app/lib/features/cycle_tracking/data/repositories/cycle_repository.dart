import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/daos/cycle_dao.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/utils/date_utils.dart';

part 'cycle_repository.g.dart';

/// Exposes the [CycleRepository]. Every write goes through drift's
/// stream queries, so `watch*` providers below re-emit automatically —
/// no manual invalidation needed.
@riverpod
CycleRepository cycleRepository(Ref ref) {
  return CycleRepository(ref.watch(appDatabaseProvider).cycleDao);
}

/// All cycles, newest first, as a live stream.
///
/// NOTE: Manual [StreamProvider] (not `@riverpod`) — riverpod_generator
/// 4.x cannot `toCode()` drift `DataClass` return types
/// (InvalidTypeException). The repository provider above still uses
/// codegen; only the drift-type streams are manual.
final cyclesStreamProvider = StreamProvider<List<Cycle>>((ref) {
  return ref.watch(appDatabaseProvider).cycleDao.watchAll();
});

/// The most recent cycle (null when nothing logged yet), as a live stream.
/// This is what the phase engine reads.
final latestCycleStreamProvider = StreamProvider<Cycle?>((ref) {
  return ref.watch(appDatabaseProvider).cycleDao.watchLatest();
});

class CycleRepository {
  CycleRepository(this._dao);

  final CycleDao _dao;

  Future<List<Cycle>> getCycles() => _dao.getAll();

  Stream<List<Cycle>> watchCycles() => _dao.watchAll();

  Future<Cycle?> getCycleById(int id) => _dao.getById(id);

  Stream<Cycle?> watchLatestCycle() => _dao.watchLatest();

  /// Logs a new period start. [startDate] is normalized to date-only.
  /// [flowIntensity]: 0 = spotting, 1 = light, 2 = medium, 3 = heavy.
  ///
  /// Throws [StateError] when a cycle with the same start date already
  /// exists (double-tap / re-entry guard — duplicates previously poisoned
  /// the average-length math into a zero divisor) or when [startDate] lies
  /// in the future.
  Future<int> addCycle({
    required DateTime startDate,
    int? flowIntensity,
    String? notes,
  }) async {
    final day = normalizeDate(startDate);
    if (day.isAfter(normalizeDate(DateTime.now()))) {
      throw StateError('Cannot log a period start in the future: $day.');
    }
    final existing = await _dao.getAll();
    if (existing.any((c) => isSameDay(c.startDate, day))) {
      throw StateError('A period starting on $day is already logged.');
    }
    return _dao.insert(
      CyclesCompanion.insert(
        startDate: day,
        flowIntensity: Value(flowIntensity),
        notes: Value(notes),
      ),
    );
  }

  /// Marks a cycle as ended. Throws [StateError] if the id is unknown or
  /// [endDate] precedes the cycle's start (which would corrupt bleed stats
  /// with negative period lengths).
  Future<void> endCycle(int id, DateTime endDate) async {
    final existing = await _dao.getById(id);
    if (existing == null) {
      throw StateError('Cannot end cycle $id: no such cycle.');
    }
    final end = normalizeDate(endDate);
    final today = normalizeDate(DateTime.now());
    if (end.isAfter(today)) {
      throw StateError('Cannot end cycle $id in the future ($end).');
    }
    if (end.isBefore(normalizeDate(existing.startDate))) {
      throw StateError(
        'Cannot end cycle $id on $end: before its start '
        '(${normalizeDate(existing.startDate)}).',
      );
    }
    await _dao.replace(
      existing
          .copyWith(endDate: Value(end), updatedAt: DateTime.now())
          .toCompanion(false),
    );
  }

  Future<void> deleteCycle(int id) => _dao.deleteById(id);
}
