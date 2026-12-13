import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/database/database_provider.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_math.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_echo.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/custom_symptoms.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/symptom_chip.dart';

/// Manual providers (no codegen): all data is already local and streaming.
final echoDailyLogsProvider = StreamProvider<List<DailyLog>>((ref) {
  return ref.watch(appDatabaseProvider).dailyLogDao.watchAll();
});

final echoSymptomsProvider = StreamProvider<List<Symptom>>((ref) {
  return ref.watch(appDatabaseProvider).dailyLogDao.watchAllSymptoms();
});

/// The complete, explainable Echo report. Recomputes whenever any log or
/// period changes. No network, no provider-of-record writes.
final echoReportProvider = Provider<EchoReport>((ref) {
  final cycles = ref.watch(cyclesStreamProvider).value ?? const <Cycle>[];
  final logs = ref.watch(echoDailyLogsProvider).value ?? const <DailyLog>[];
  final symptoms = ref.watch(echoSymptomsProvider).value ?? const <Symptom>[];
  final now = ref.watch(nowProvider);

  final namesByLog = <int, List<String>>{};
  for (final s in symptoms) {
    namesByLog
        .putIfAbsent(s.dailyLogId, () => <String>[])
        .add(
          displaySymptomLabel(
            s.symptomType,
            customLabel: CustomSymptoms.labelFor(s.symptomType),
          ),
        );
  }
  final echoLogs = <EchoLog>[
    for (final l in logs)
      EchoLog(
        date: l.date,
        mood: l.mood,
        energy: l.energy,
        sleepHours: l.sleepHours,
        symptoms: namesByLog[l.id] ?? const <String>[],
      ),
  ];

  return buildEchoReport(
    periodStarts: cycles.map((c) => c.startDate).toList(),
    periodLengthByStart: {
      for (final cycle in cycles)
        dateOnly(cycle.startDate): ?periodLengthForSpan(
          PeriodSpan(start: cycle.startDate, end: cycle.endDate),
        ),
    },
    logs: echoLogs,
    now: now,
  );
});
