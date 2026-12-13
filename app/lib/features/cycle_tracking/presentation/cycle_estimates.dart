import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';

/// Relative dates refer to the window for the logged cycle. A past window
/// must not be presented as an upcoming prediction.
String fertileWindowWhen({
  required DateTime from,
  required DateTime start,
  required DateTime end,
}) {
  final untilStart = daysBetween(from, start);
  if (untilStart > 0) return 'in $untilStart day${untilStart == 1 ? '' : 's'}';
  final sinceEnd = daysBetween(end, from);
  if (sinceEnd > 0) return '$sinceEnd day${sinceEnd == 1 ? '' : 's'} ago';
  return 'now';
}

/// Check-in prompts deliberately avoid predicting how an individual feels.
String phaseCheckIn(CyclePhase phase) => switch (phase) {
  CyclePhase.menstrual => 'How is your flow today?',
  CyclePhase.follicular => 'How has your energy been?',
  CyclePhase.ovulatory => 'What have you noticed today?',
  CyclePhase.luteal => 'How are you feeling today?',
};
