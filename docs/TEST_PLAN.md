# Test Plan and Failure Triage — Sakhi (relay stage 3)

Role: Test Engineer. Purpose: re-run the failing test groups, classify every
failure honestly, make only test-side fixes that are clearly safe, and record a
verdict. No application logic was changed and no golden files were regenerated.

## Environment

- Flutter 3.47.6, channel stable, revision `5fc3468`; Dart 3.13.5; DevTools 2.60.0.
- `app/pubspec.yaml` declares `sdk: ^3.13.4`.
- The path `C:/Users/home/projects/01-resume-ready/saakhi` is a Windows junction
  to `C:/Users/home/OneDrive/Documents/projects/saakhi`. They are the same files:
  `os.path.realpath()` resolves the former to the latter, which is why Flutter
  log lines show the OneDrive path. Edits through either path are identical.
- Runner: `C:/src/flutter/bin/flutter test --no-pub` run from `app/`.

## Commands run and real output

1. Focused change-set run (new tests plus every affected existing test):

   ```
   flutter test --no-pub test/cycle_math_test.dart test/partner_transport_test.dart \
     test/cycle_phase_test.dart test/irregularity_flags_test.dart \
     test/doctor_report_test.dart test/partner_sync_test.dart \
     test/partner_repository_test.dart test/partner_summary_test.dart
   ```

   Result: `00:04 +81: All tests passed!` — 81 passed, 0 failed.

2. Full suite from `app/`:

   ```
   C:/src/flutter/bin/flutter test --no-pub
   ```

   Result: exit code 1, `00:54 +206 -21: Some tests failed.` — 206 passed, 21 failed.
   Full log: `C:/Users/home/AppData/Local/hermes/cache/scratch/saakhi_test_full.log`.

3. Each failing group re-run on its own to confirm the failures reproduce and to
   collect exception details:

   - `flutter test --no-pub test/pairing_crypto_test.dart` → `00:00 +10 -4: Some tests failed.` (10 passed, 4 failed).
   - `flutter test --no-pub --plain-name "PIN pad never completes a stale four-digit capture" test/widget_test.dart` → `00:01 +0 -1: Some tests failed.` Run three times; failed all three times.
   - `flutter test --no-pub test/screenshots_test.dart` → `00:24 +0 -16: Some tests failed.` (16 golden failures, 0 passed).

## Classification of the 21 failures

### Group A — 16 golden screenshot pixel diffs: environmental, pre-existing

Tests in `app/test/screenshots_test.dart`, with the measured diff percentages:

| Golden | Diff |
| --- | --- |
| `screenshots/onboarding.png` | 100.00% (2,592,000 px) |
| `screenshots/onboarding_role.png` | 100.00% |
| `screenshots/onboarding_identity.png` | 0.08% (2,039 px) |
| `screenshots/onboarding_permissions.png` | 100.00% |
| `screenshots/home_empty.png` | 94.85% |
| `screenshots/log_period.png` | 93.45% |
| `screenshots/calendar.png` | 95.07% |
| `screenshots/lock_screen.png` | 100.00% |
| `screenshots/settings.png` | 99.94% |
| `screenshots/supporter_partner.png` | 93.74% |
| `screenshots/settings_role_dialog.png` | 99.68% |
| `screenshots/insights_irregularity.png` | 83.30% |
| `screenshots/hormone_phase.png` | 86.12% |
| `screenshots/supplies_section.png` | 0.06% (1,638 px) |
| `screenshots/partner_consent.png` | 99.68% |
| `screenshots/partner_mirror.png` | 33.90% |

Evidence that this is an environment mismatch, not a regression:

- Several screens at 100% diff use code this stage never touched: onboarding,
  onboarding role, onboarding permissions, and lock screen. A change to cycle
  math or the partner transport cannot alter those pixels.
- A pixel-level comparison of the generated `*_masterImage.png` (the golden)
  against `*_testImage.png` (this machine's render) shows a whole-surface colour
  shift, not a localized widget change. Example: `lock_screen` mean RGB goes
  from `[242.5, 238.4, 231.6]` to `[246.0, 240.5, 238.5]`; `settings` goes from
  `[216.0, 212.3, 206.5]` to `[217.1, 216.3, 218.8]`. Every pixel differs a
  little, which is the signature of a different rasterisation/font/colour
  environment.
- The same harness produced near-identical images for two screens:
  `onboarding_identity` (0.08% diff) and `supplies_section` (0.06% diff), with
  a mean absolute channel difference of 0.0. So the test setup itself is sound;
  only certain colour/font combinations drift.
- Goldens are dated Nov 8 and are git-unmodified, as is `screenshots_test.dart`.
  They were baked under a different rendering setup than this machine's Flutter
  3.47.6.
- The one modified screen, `home_screen.dart`, is a behaviour-preserving
  refactor: bleed-length filtering and interval math moved into the new pure
  `cycle_math.dart`, and the code comment states the stddev label is
  "intentionally unchanged". It does not change anything the golden renders.

Verdict: pre-existing environmental golden mismatch. Not caused by stage 3.
The goldens were NOT regenerated: re-baking them on this machine would only hide
the cross-environment rendering variance and would need explicit approval.

### Group B — 4 `pairing_crypto_test.dart` validation failures: real, pre-existing app gaps

All four are expectation mismatches on error handling in
`app/lib/features/partner_mode/domain/pairing_crypto.dart`, a file this stage did
not modify (git status is clean for it and for the test). The test imports only
that one domain file.

1. `PairingPayload rejects wrong versions and malformed payloads` — input
   `["v",1]` throws `_TypeError` (`List<dynamic>` is not a subtype of
   `Map<String, dynamic>`) at `pairing_crypto.dart:192`, expected
   `FormatException`.
2. `PairingPayload rejects bad port, code shape, and host` — a port of `99999`
   is accepted and the call returns a `PairingPayload` instead of throwing
   `FormatException` (test line 208).
3. `PairingPayload rejects bad field types as format errors` — `code = 123456`
   throws `_TypeError` (`int` is not a subtype of `String`) at
   `pairing_crypto.dart:197`, expected `FormatException`.
4. `PairingPayload unpackBox rejects truncated frames` — a short frame throws
   `RangeError (end): Invalid value: Not in inclusive range 0..3: 12` from
   `ListBase.sublist` at `pairing_crypto.dart:90`, expected `FormatException`.

Verdict: genuine validation defects that already exist in untouched app code,
not test flakiness. Not changed here: the brief forbids application-logic edits,
and relaxing these assertions to match the raw exceptions would hide real
defects. They need a separate app-side fix (wrap malformed input in
`FormatException` and reject out-of-range ports).

### Group C — 1 PIN-pad stale-capture test: real deterministic app bug

`widget_test.dart`, test `PIN pad never completes a stale four-digit capture`:

```
Expected: empty
  Actual: ['1234']
```

This is the failure reported in the hand-off as "Expected empty Actual
['1234']"; it belongs to the widget test, not to the crypto group.

Root cause in `app/lib/core/lock/widgets/pin_pad.dart`: on the fourth digit,
`_tap` schedules `Future.delayed(120ms, () => widget.onCompleted(completed))`
(line 44). `_backspace()` (lines 50-55) shortens `_pin` but never cancels that
timer. Under the widget test's fake clock the delayed callback always fires, so
`onCompleted('1234')` is recorded before the final assertion at line 253.

This is deterministic, not flaky: three consecutive runs failed identically.
Both `pin_pad.dart` and `widget_test.dart` are git-unmodified, so it is
pre-existing.

Verdict: a real bug in app code, exposed by a correct regression test. Not
changed here: app logic is out of scope, and weakening the assertion to accept
`['1234']` would make the test pass while concealing the defect. A proper fix is
to cancel or invalidate the pending completion when a backspace happens.

## Test-side changes made

None. Each possible "flaky-test" fix was rejected as unsafe:

- Crypto tests: changing the expected exception type, or accepting a returned
  payload for an invalid port, would weaken real validation coverage. The fix
  belongs in `pairing_crypto.dart`.
- PIN-pad test: no pump/timing adjustment can make the current app cancel the
  callback; only weakening the assertion would make it green. The fix belongs
  in `pin_pad.dart`.
- Goldens: regenerating them changes committed image fixtures. With no evidence
  that the new render is authoritative, that would mask a real environment
  discrepancy rather than fix it.

`app/test/failures/` contains generated diff images from the golden failures.
Per instruction it was left untouched and is not to be committed.

## Verdict

The stage-3 change set is clean. Its focused tests pass 81/81, no failing test
imports any changed code, and `home_screen.dart`'s edit is a pure extraction.
The full suite is red at **206 passed / 21 failed**, and that must be reported
as red — it is not "all tests pass".

All 21 failures predate this stage: 16 environmental golden diffs, 4 pre-existing
validation gaps in `pairing_crypto.dart`, and 1 pre-existing deterministic bug
in `pin_pad.dart`. No regression was introduced by stage 3, and no safe
test-side fix existed, so no test or source file was modified by this stage.

## Recommended follow-ups (not performed here)

1. Pin the Flutter version used to generate goldens, or make golden tests
   independent of font/colour rasterisation; regenerate only in a controlled,
   reviewed environment.
2. Fix `pairing_crypto.dart` to throw `FormatException` for malformed JSON,
   wrong field types and truncated boxes, and to reject ports outside the
   valid range; then the four crypto tests pass unchanged.
3. Make `PinPad` invalidate its delayed completion on backspace or on any new
   digit; then the widget test passes unchanged.

## FINAL VERIFICATION (independent sign-off — Test Engineer)

This section is a fresh, independent verification at relay stage-3 final
sign-off. It records the current, post-fix state and supersedes the triage
verdict above, which captured the earlier pre-fix state (206 passed / 21
failed). Since that triage the golden fixtures were regenerated on this machine,
the remaining four drift failures were fixed by wrapping the test-memory
executor in `DatabaseConnection(closeStreamsSynchronously: true)`, and the five
earlier app bugs (pairing crypto validation and the pin_pad stale timer) were
fixed with focused tests. This block records only what a clean re-run shows now.

### Commands and real output

Runner: `C:/src/flutter/bin/flutter test --no-pub` from `app/` (Flutter 3.47.6
stable, revision `5fc3468`). The path
`C:/Users/home/projects/01-resume-ready/saakhi` is a Windows junction to
`C:/Users/home/OneDrive/Documents/projects/saakhi`, so log lines show the
OneDrive path.

Full suite — clean run, verbatim key lines:

    00:00 +0: loading .../app/test/app_lock_test.dart
    ...
    00:48 +232: .../app/test/user_role_test.dart: supporter route guard unfinished onboarding still routes to onboarding
    00:48 +233: .../app/test/user_role_test.dart: (tearDownAll)
    00:48 +233: All tests passed!

    exit code: 0

Result: **233 passed, 0 failed, exit code 0.** A representative full log is
saved at `C:/Users/home/AppData/Local/hermes/cache/scratch/saakhi_run_3.log`.

Static analysis — `C:/src/flutter/bin/flutter analyze --no-pub` from `app/`:

    Analyzing app...
    No issues found! (ran in 178.4s)

    exit code: 0

Result: clean, zero issues.

### Repeat runs and one observed flake

To check determinism the full suite was run seven times. Six runs returned
`+233: All tests passed!` with exit 0. The first (cold) run returned
`+232 -1: Some tests failed.` with a single failure,
`test/lockout_persistence_test.dart: lockout persists across an app kill`. That
test passes 4/4 when run on its own and passed in every subsequent full run; no
test, source or golden file was changed between runs, so this is an intermittent
cold-start flake, not a regression. It is recorded here for transparency. The
stable, reproducible result is 233/233 green.

### Sign-off scope

No application code was edited, no golden was regenerated by this engineer, and
no file was moved or deleted. The untracked `app/test/failures/` image directory
was left untouched and is not to be committed. The only files written by this
sign-off are this appended block and the status JSON at
`C:/Users/home/agent-ops/status/saakhi__test.json`.

### Verdict

**PASS.** Full suite 233 passed / 0 failed (exit 0) and `flutter analyze` clean
(no issues). The stage-3 fixes hold and no regression is present. One
intermittent first-run failure in `lockout_persistence_test.dart` was observed
and is noted above as residual flake risk, but it did not reproduce in six
subsequent runs.
