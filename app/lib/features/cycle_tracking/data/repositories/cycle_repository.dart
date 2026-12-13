import 'package:drift/drift.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/daos/cycle_dao.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/utils/date_utils.dart';
import '../../domain/cycle_phase.dart';

part 'cycle_repository.g.dart';

/// A period-log write the user can fix by changing the date or deleting an
/// earlier log. [message] is safe to show directly in the UI.
class CycleLogException implements Exception {
  const CycleLogException(this.message);

  final String message;

  @override
  String toString() => message;
}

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
/// Write actions (end/delete) use this raw row.
final latestCycleStreamProvider = StreamProvider<Cycle?>((ref) {
  return ref.watch(appDatabaseProvider).cycleDao.watchLatest();
});

/// The latest cycle after collapsing duplicate starts.
///
/// Two starts less than [minPeriodStartGapDays] apart are one period; display
/// surfaces (Home, Calendar, Insights, partner summary) must use the earliest
/// start of that cluster or they disagree about the current cycle day.
final latestDisplayCycleProvider = StreamProvider<Cycle?>((ref) {
  final now = dateOnly(ref.watch(nowProvider));
  return ref.watch(appDatabaseProvider).cycleDao.watchAll().map((rows) {
    final cycles = rows.where((row) => !dateOnly(row.startDate).isAfter(now));
    if (cycles.isEmpty) return null;
    final sorted = List<Cycle>.from(cycles)
      ..sort((a, b) => a.startDate.compareTo(b.startDate));
    final latestStart = collapsePeriodStarts(sorted.map((c) => c.startDate))
        .last;
    return sorted.firstWhere((c) => isSameDay(c.startDate, latestStart));
  });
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
  /// Throws [CycleLogException], with a user-safe message, when a cycle with
  /// the same start date already exists (double-tap / re-entry guard —
  /// duplicates previously poisoned the average-length math into a zero
  /// divisor), when [startDate] lies in the future, or when it falls within
  /// [minPeriodStartGapDays] of an existing start (two "day 1" logs that
  /// close together render as a ten-day period).
  Future<int> addCycle({
    required DateTime startDate,
    int? flowIntensity,
    String? notes,
  }) => _dao.transaction(() async {
    final day = normalizeDate(startDate);
    if (day.isAfter(normalizeDate(DateTime.now()))) {
      throw const CycleLogException(
        "A period can't start in the future. Pick today or an earlier date.",
      );
    }
    final existing = await _dao.getAll();
    if (existing.any((c) => isSameDay(c.startDate, day))) {
      throw CycleLogException(
        'This period is already logged for ${DateFormat('MMM d').format(day)}.',
      );
    }
    for (final cycle in existing) {
      final other = normalizeDate(cycle.startDate);
      final signedGap = daysBetween(other, day);
      if (signedGap >= minPeriodStartGapDays &&
          cycle.endDate != null &&
          !day.isAfter(dateOnly(cycle.endDate!))) {
        throw const CycleLogException(
          'This date overlaps a logged period. Check the previous end date.',
        );
      }
      if (signedGap.abs() >= minPeriodStartGapDays) continue;
      final gap = signedGap.abs();
      final days = gap == 1 ? '1 day' : '$gap days';
      final side = signedGap > 0 ? 'before' : 'after';
      throw CycleLogException(
        'You already logged a period start on '
        '${DateFormat('MMM d').format(other)} — $days $side this date. '
        'Starts that close count as one period. Delete that log first if '
        'it is wrong.',
      );
    }
    return _dao.insert(
      CyclesCompanion.insert(
        startDate: day,
        flowIntensity: Value(flowIntensity),
        notes: Value(notes),
      ),
    );
  });

  /// Marks a cycle as ended. Throws [StateError] if the id is unknown or
  /// [endDate] precedes the cycle's start (which would corrupt bleed stats
  /// with negative period lengths).
  Future<void> endCycle(int id, DateTime endDate) => _dao.transaction(() async {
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
    if ((await _dao.getAll()).any(
      (row) =>
          row.startDate.isAfter(existing.startDate) &&
          !normalizeDate(row.startDate).isAfter(end),
    )) {
      throw const CycleLogException(
        'The end must be before the next period starts.',
      );
    }
    await _dao.replace(
      existing
          .copyWith(endDate: Value(end), updatedAt: DateTime.now())
          .toCompanion(false),
    );
  });

  Future<void> deleteCycle(int id) => _dao.deleteById(id);
}
