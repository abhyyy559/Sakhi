/// Pure-Dart, read-only summary of externally imported health data.
///
/// Honest scope (see docs/HEALTH_DATA.md):
/// - **Only four types**, read-only, opt-in: steps (count), sleep (hours),
///   hydration (water liters), exercise (minutes).
/// - **Not** calories burned, heart rate, weight, temperature, distance,
///   nutrition, or "everything." Sakhi does not invent values.
/// - **Not medical.** Context only; no diagnosis; no guarantee; not used to
///   alter cycle predictions.
/// - **iOS HealthKit is not implemented;** this currently reflects Android
///   Health Connect imports already on-device.
/// No Flutter, no plugin, no network. Unit-tested.
library;

class ImportedHealthSummary {
  const ImportedHealthSummary({
    this.steps,
    this.sleepHours,
    this.hydrationLiters,
    this.exerciseMinutes,
    this.sourceLabel,
  });

  final int? steps;
  final double? sleepHours;
  final double? hydrationLiters;
  final double? exerciseMinutes;

  /// Human source label (e.g. app name); not an identity. Null if unknown.
  final String? sourceLabel;

  bool get isEmpty =>
      steps == null &&
      sleepHours == null &&
      hydrationLiters == null &&
      exerciseMinutes == null;

  static const notMedical =
      'Read-only. Not medical advice. Only steps, sleep, water, exercise.';
}

String _n(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

/// Renders a compact, honest list of present fields. Empty -> [].
List<String> importedHealthLines(ImportedHealthSummary s) {
  final out = <String>[];
  if (s.steps != null) out.add('Steps: ${s.steps}');
  if (s.sleepHours != null) out.add('Sleep: ${_n(s.sleepHours!)} h');
  if (s.hydrationLiters != null) out.add('Water: ${_n(s.hydrationLiters!)} L');
  if (s.exerciseMinutes != null) {
    out.add('Exercise: ${_n(s.exerciseMinutes!)} min');
  }
  return out;
}
