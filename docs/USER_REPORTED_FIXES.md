# Fixes from your device report

| You reported | Cause found | Fix |
|---|---|---|
| Prediction showed ~55 days | `averageCycleLength` accepted intervals up to 90 days and used a plain mean, so one bad/isolated cycle could push the estimate weeks out | Only plausible 20–45 day intervals are used, and a **median** of the last three replaces the mean; >21 days late now reads "Overdue — log a new period" instead of a precise-looking huge number |
| PIN confirm needed backspacing all digits | `_SetPinSheet` stored the first PIN but did not reset `PinPad` | The pad now clears itself the moment four digits are complete and asks for confirmation |
| Biometric unlock unreliable | Auto-prompt used `biometricOnly: true` only, which fails on reboot/no-enrollment devices | Cold-start/resume now tries biometrics and falls back to the device credential; the explicit "Use biometrics" button stays biometric-only |
| Health Connect not working | Permission sheet was requested one data type at a time | All four read permissions are now requested in one OS call |
| Dark mode was pink/warm and poorly aligned | Dark theme used plum/plum-tinted surfaces and warm greys (`#150A10`, `#C9A3B4`) | True black `#000000` surfaces, `#101010` cards, neutral white/grey text; phase colours remain the only accent; warm hard-coded greys in Home/Log/Calendar/Insights replaced with neutral ones |

## Verification

- `flutter test --no-pub` → **257 passed / 4 skipped / 0 failed**
- `flutter analyze --no-pub` → No issues found
- All 16 goldens regenerated after the dark-mode change.

## Health Connect (second pass)

The plugin's Android 14+ requirements were missing. Fixed:
- `MainActivity` now extends `FlutterFragmentActivity` (needed for
  `registerForActivityResult` permission requests).
- Declared `ACTIVITY_RECOGNITION` and requested it at runtime before steps.
- Added the `ACTION_SHOW_PERMISSIONS_RATIONALE` intent-filter and the
  `ViewPermissionUsageActivity` alias required by Health Connect.
- All four read permissions are requested in one OS call.

## Onboarding status bar (emulator pass)

Walking the real emulator found one visible defect: step 1 is a black
cinematic cover, but steps 2–5 are cream. The transparent `AppBar` made
Flutter infer a dark surface, so the clock and battery stayed white and
disappeared on the cream steps. The onboarding scaffold now sets the
status/navigation bar style from the current page, not the app theme.

## Calendar smear (emulator pass)

A device screenshot showed Nov 1–10 painted as menstrual, with only Nov 5
follicular. Cause: the QA seed had a start on Nov 6 while onboarding logged
Oct 31. Six days apart, both rows rendered as "day 1", so the calendar
restarted the five-day menstrual phase mid-period. Fixed in three places:

- **Display:** starts less than ten days apart collapse to the earliest one
  (`collapsePeriodStarts`). Calendar, Home, the Log header, Insights and the
  partner summary all use the collapsed start, so they agree on the cycle day.
- **Write:** `CycleRepository.addCycle` rejects a start within ten days of an
  existing one with a typed, user-safe `CycleLogException`; same-day
  duplicates and future dates use the same path.
- **Repair:** the Log screen now offers **Delete this period log**, with a
  confirmation dialog, so a mistyped or duplicate start can be removed without
  wiping daily check-ins.

Verified on the emulator against the exact dataset that produced the
screenshot: November renders Nov 1–4 menstrual, Nov 5–12 follicular,
Nov 13–15 ovulatory; day 30 reads "1 day late" instead of "Day 30 of 29", and
Home/Calendar/Log all report day 30.

## Honest limits on these fixes

- **Emulator-verified, not phone-verified.** Biometrics, Health Connect and
  the two-phone partner handshake still need real hardware; the emulator AVD
  has no Health Connect provider and no enrolled biometrics.
- PIN length is still 4 digits (changing to 6 needs a storage migration and is not part of this fix).
- Health Connect still requires a device with the Health Connect provider and granted permissions; the app shows an explicit "not available on this device" state when it is absent.
- Onboarding is intentionally a light "paper" flow after the dark cover; it
  does not switch to the black dark theme. The rest of the app does.
