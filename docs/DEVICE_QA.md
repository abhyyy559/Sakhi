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

## Still to confirm on device

- Biometric unlock and Health Connect need a phone with real hardware/provider;
  the emulator cannot validate those. Code paths are fixed and unit-tested.
- Two-phone partner transfer remains untested (needs two physical devices).
- Dark-mode appearance on device (goldens cover light; dark palette is code-reviewed).
