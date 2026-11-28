# Device QA (Android emulator)

## Setup

- Android SDK: `C:\Android\Sdk` (the earlier `AppData\Local\Android\Sdk` path was wrong).
- `adb`: `C:\Android\Sdk\platform-tools\adb.exe`
- AVDs: `sakhi`, `Pixel_8_Pro` (Android 36, x86_64).
- Start: `emulator.exe -avd sakhi -no-boot-anim -no-snapshot-load -gpu swiftshader_indirect`
- The **delivery APK is arm64**; the emulator is x86_64, so emulator QA uses a
  separate `flutter build apk --release --target-platform android-x64` build.
  An arm64 APK on this emulator crashes with `UnsatisfiedLinkError ... libflutter.so
  is for EM_AARCH64 instead of EM_X86_64` — that is an ABI mismatch of the test
  harness, **not** an app defect.

## Findings from the first real run

| Screen | Finding | Fix |
|---|---|---|
| Startup | Light splash film + icon rendered correctly; no crash | — |
| Home | Rendered correctly with the redesigned ring and phase surface | — |
| Log | Rendered correctly | — |
| Calendar | Rendered correctly | — |
| Partner | Rendered correctly | — |
| Insights | With only one logged period, the hero showed a giant en-dash (black bar) and the 4-card stat row truncated "Not enough data" to "Not en..." | Hero now reads "Log 2+ periods"; stats grid is 2 columns with full labels |
| All screens | Status-bar icons were white on cream surfaces, so clock/battery were invisible | `AnnotatedRegion<SystemUiOverlayStyle>` follows surface brightness |

## Verification method

- `adb shell monkey -p com.sakhi.app.sakhi -c android.intent.category.LAUNCHER 1`
- `adb shell screencap -p /sdcard/x.png` then `adb pull /sdcard/x.png`
- `adb logcat -d -t 500` checked for `FATAL EXCEPTION` / `AndroidRuntime`

## Confirmed after the fixes

- Insights hero now reads "Log 2+ periods" instead of a giant dash.
- Stat cards use a 2-column grid; no truncated "Not en..." labels.
- Status-bar icons are dark on cream and visible.
- No `FATAL EXCEPTION` in logcat during the navigation pass.
- Caveat: Android SystemUI on the emulator hung once with its own
  "System UI isn't responding" dialog; dismissing with "Wait" restored the
  session. That is an emulator/SystemUI issue, not app code.

## Duplicate period starts (calendar smear)

The second seeded run logged Oct 31 during onboarding while the QA seed had a
start on Nov 6. Six days apart, both rendered as day 1, so Nov 1–10 appeared
menstrual with a one-day follicular gap. Fixed by collapsing starts less than
ten days apart for display and rejecting such writes. Verified by installing
the clean x64 build over the same database:

- November: Nov 1–4 menstrual, Nov 5–12 follicular, Nov 13–15 ovulatory.
- Home, Calendar and Log all report cycle day 30; Calendar reads "1 day late"
  instead of "Day 30 of 29".
- The Log screen shows **Delete this period log**; the confirmation dialog
  names the Nov 6 row and states that daily check-ins stay.

## Health Connect on the emulator

`pm list packages` shows **no** `com.google.android.apps.healthdata` on this
AVD, so the app correctly reports Health Connect as unavailable. This is an
emulator limitation. The Android-side setup bugs found in code review
(`FlutterActivity` instead of `FlutterFragmentActivity`, missing
`ACTIVITY_RECOGNITION`, missing rationale intent/alias) were fixed; real
validation still needs a phone with Health Connect installed.

## Seeded-data Insights test

The emulator connection was too unstable for a long tap-driven seeded run, so
seeded Insights is verified deterministically with `test/insights_seeded_test.dart`:
a real in-memory Drift DB gets four cycles plus ~90 daily logs and symptoms,
the real `InsightsScreen` renders, and a golden is written to
`app/test/screenshots/insights_seeded.png`. It caught and fixed a 2.9 px
overflow in the stat cards (the stat grid now uses a 1.9 aspect ratio).

## Still to confirm on device

- Biometric unlock and Health Connect need a phone with real hardware/provider;
  the emulator cannot validate those. Code paths are fixed and unit-tested.
- Two-phone partner transfer remains untested (needs two physical devices).
- Dark-mode appearance on device (goldens cover light; dark palette is code-reviewed).
