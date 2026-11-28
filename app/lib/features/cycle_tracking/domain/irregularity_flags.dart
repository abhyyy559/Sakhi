import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_math.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';

/// Transparent, rule-based irregular-cycle flags (FIGO-aligned).
///
/// Pure Dart: no plugins, no UI, no network. The app is a ruler, not a
/// doctor — this evaluator only measures what the user's own logs show
/// (cycle lengths between logged period starts) and reports the observed
/// numbers. It never diagnoses, never scores risk, never mentions a
/// condition as something the user "might have".
///
/// Detection rules (conservative, from the research brief):
/// - Data gate: at least 6 complete cycles (period-to-period intervals).
///   Fewer is noise — a quiet "keep logging" hint is shown instead.
/// - Rule A (infrequent): >= 2 of the last 6 cycles longer than 38 days.
/// - Rule B (highly variable): range (longest - shortest) > 9 days across
///   the last 6 cycles (FIGO: variation > 9 days = irregular for adults).
/// - Rule C (long gap): > 90 days since the last logged period start.
/// - Rule D (frequent): >= 2 of the last 6 cycles shorter than 24 days.
/// - Adolescent guard: when [ageRange] is [AgeRange.under18] or unknown
///   ([AgeRange.undisclosed]/null), no flags are raised — irregularity is
///   often physiologic in the first years, and flagging risks overdiagnosis.
///   A neutral "keep tracking" note is returned instead.

/// Optional, user-declared age range. Stored on-device only (SharedPreferences)
/// and used solely to tune health insights — never leaves the phone.
enum AgeRange {
  under18,
  adult,
  undisclosed;

  /// Storage round-trip: null (absent key) and [undisclosed] both mean
  /// "not shared" and both engage the adolescent guard.
  static AgeRange? fromStorage(String? raw) => switch (raw) {
    'under18' => AgeRange.under18,
    'adult' => AgeRange.adult,
    'undisclosed' => AgeRange.undisclosed,
    _ => null,
  };

  String toStorage() => switch (this) {
    AgeRange.under18 => 'under18',
    AgeRange.adult => 'adult',
    AgeRange.undisclosed => 'undisclosed',
  };

  /// Flags are only ever evaluated for adults who shared their age range.
  bool get flaggingAllowed => this == AgeRange.adult;
}

/// One detected pattern. [title] and [body] are display-ready copy:
/// calm, plain, citing exact observed numbers, listing benign causes,
/// and always ending with the not-a-diagnosis + on-device + not-medical-
/// advice lines. Banned from this copy: "might have", "signs of",
/// "symptoms of a condition", risk scores/percentages, alarmist styling.
enum IrregularityFlagKind { infrequent, highlyVariable, longGap, frequent }

class IrregularityFlag {
  const IrregularityFlag({
    required this.kind,
    required this.title,
    required this.body,
  });

  final IrregularityFlagKind kind;
  final String title;
  final String body;
}

/// Result of [evaluateIrregularity].
class IrregularityEvaluation {
  const IrregularityEvaluation({
    required this.hasEnoughData,
    required this.completeCycles,
    required this.adolescentNote,
    required this.flags,
  });

  /// True when at least 6 complete cycles were observed.
  final bool hasEnoughData;

  /// Number of complete period-to-period intervals observed.
  final int completeCycles;

  /// True when the adolescent guard applied: no flags, show the neutral
  /// "cycles are often irregular in the first years" note instead.
  final bool adolescentNote;

  final List<IrregularityFlag> flags;
}

/// Quiet hint shown before the 6-cycle data gate is met. Never a flag.
const String keepLoggingHint =
    'Keep logging — patterns need at least 6 cycles before '
    'we can say anything useful about them.';

/// Neutral note shown instead of flags for under-18 / undisclosed ages.
const String adolescentIrregularityNote =
    'Cycles are often irregular in the first few years — '
    'keep tracking, and your patterns will get clearer over time.';

/// The one factual bridge sentence allowed by the research brief.
/// May appear at most once per flag body, never as a diagnosis.
const String _pcosBridgeSentence =
    'Persistent irregularity is one of the things doctors look at '
    'when checking for conditions like PCOS.';

/// Mandatory closing for every flag body.
const String _flagClosing =
    "This isn't a diagnosis — it's just something we noticed in your logs. "
    'Nothing was uploaded or shared. This is not medical advice.';

String _closingWithCauses(String causes) =>
    '$causes, and it\'s often nothing serious. But if it keeps up, it\'s '
    'worth mentioning to a doctor — bring your history '
    '(Insights → Doctor visit summary) and they\'ll know what to check. '
    '$_pcosBridgeSentence $_flagClosing';

/// Evaluates irregular-cycle rules over logged period starts.
///
/// [periodStartsAsc] should be ascending by start date; it is sorted
/// defensively anyway so a future caller passing unsorted input can't
/// silently produce garbage flags. Duplicate/out-of-order starts are
/// discarded as non-positive gaps before any rule runs — otherwise a
/// zero-day interval would falsely satisfy the "< 24 days" frequent rule
/// and inflate the variation range.
/// [ageRange] of null/[AgeRange.undisclosed]/[AgeRange.under18] engages
/// the adolescent guard: no flags, [IrregularityEvaluation.adolescentNote]
/// is true. Pass [now] in tests to control the long-gap rule.
IrregularityEvaluation evaluateIrregularity({
  required List<DateTime> periodStartsAsc,
  AgeRange? ageRange,
  DateTime? now,
}) {
  // Collapse starts inside one bleeding episode (e.g. onboarding Oct 31 +
  // a later Nov 6 entry) before thresholds; otherwise a 6-day "cycle"
  // falsely satisfies the frequent-cycle rule and inflates the range.
  final starts = collapsePeriodStarts(periodStartsAsc);
  // Interval math is shared with CycleStats / the doctor PDF so the FIGO
  // thresholds and the day count cannot drift between surfaces.
  // Reject duplicate/out-of-order starts before thresholds: a 0-day gap
  // would otherwise count as a "short" cycle and wreck the min/max range.
  final intervals = cycleIntervals(starts, dropNonPositive: true);

  if (intervals.length < 6) {
    return IrregularityEvaluation(
      hasEnoughData: false,
      completeCycles: intervals.length,
      adolescentNote: false,
      flags: const [],
    );
  }

  if (ageRange == null || !ageRange.flaggingAllowed) {
    return IrregularityEvaluation(
      hasEnoughData: true,
      completeCycles: intervals.length,
      adolescentNote: true,
      flags: const [],
    );
  }

  final last6 = intervals.sublist(intervals.length - 6);
  final shortest = last6.reduce((a, b) => a < b ? a : b);
  final longest = last6.reduce((a, b) => a > b ? a : b);
  final flags = <IrregularityFlag>[];

  final longCount = last6.where((d) => d > 38).length;
  if (longCount >= 2) {
    flags.add(
      IrregularityFlag(
        kind: IrregularityFlagKind.infrequent,
        title: 'Your periods have been coming less often than usual',
        body:
            'At least 2 of your last 6 cycles were longer than 38 days '
            '(your longest was $longest days). ${_closingWithCauses('Stress, illness, weight changes, new contraception, '
            'or breastfeeding can all do this')}',
      ),
    );
  }

  // Same FIGO threshold as the doctor PDF and the regularity label.
  if (isHighVariation(longest - shortest)) {
    flags.add(
      IrregularityFlag(
        kind: IrregularityFlagKind.highlyVariable,
        title: 'Your cycles have been quite variable lately',
        body:
            'Your last 6 cycles ranged from $shortest to $longest days — '
            'more variation than the usual 9 days or less. ${_closingWithCauses('Stress, illness, weight changes, new contraception, '
            'or breastfeeding can all do this')}',
      ),
    );
  }

  final shortCount = last6.where((d) => d < 24).length;
  if (shortCount >= 2) {
    flags.add(
      IrregularityFlag(
        kind: IrregularityFlagKind.frequent,
        title: 'Your periods have been coming more often than usual',
        body:
            'At least 2 of your last 6 cycles were shorter than 24 days '
            '(your shortest was $shortest days). ${_closingWithCauses('Stress, illness, weight changes, new contraception, '
            'or a naturally shorter rhythm can all do this')}',
      ),
    );
  }

  final reference = dateOnly(now ?? DateTime.now());
  final daysSinceLast = daysBetween(starts.last, reference);
  if (daysSinceLast > 90) {
    flags.add(
      IrregularityFlag(
        kind: IrregularityFlagKind.longGap,
        title: "It's been a while since your last logged period",
        body:
            "It's been $daysSinceLast days since the period you logged on "
            '${formatDay(starts.last)}. A missed log is the most common '
            'reason — but pregnancy, breastfeeding, a contraception change, '
            'or major stress can also pause periods. If you did have a '
            'period, logging it keeps your history accurate. If not, and '
            "this feels unusual for you, it's worth mentioning to a doctor. "
            '$_pcosBridgeSentence $_flagClosing',
      ),
    );
  }

  return IrregularityEvaluation(
    hasEnoughData: true,
    completeCycles: intervals.length,
    adolescentNote: false,
    flags: flags,
  );
}
