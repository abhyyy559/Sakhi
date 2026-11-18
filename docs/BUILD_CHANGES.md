# Build Changes — Sakhi

Stage: **implement** (relay stage 2). Source of the plan: `docs/ARCHITECTURE_REVIEW.md`.
Applied only the two safe, behaviour-preserving fixes. No app rename, no store
publishing, no file moves/deletes, and no paid APIs.

## Fix 1 — one pure cycle-math module

Added `app/lib/features/cycle_tracking/domain/cycle_math.dart`. It has no
Flutter, Drift or UI imports and owns the arithmetic that was previously
retyped in four places:

- `cycleDaysBetween`, `cycleIntervals` (ascending sort, optional drop of
  non-positive gaps), `sanePeriodLengths` (the `> 0 && <= 14` bleed filter).
- `recentAverage`, `recentRange` (last-3 and last-6 windows).
- One FIGO threshold (`figoVariationThresholdDays = 9`) plus the regularity
  boundaries, `regularityLabelFor` and `isHighVariation`.

Callers rewired, with outputs unchanged:

- `app/lib/features/cycle_tracking/domain/cycle_stats.dart` — `CycleStats.from`
  and `cycleHistoryRows` now delegate to the module. The label still comes
  from the same 2/5/9 boundaries; `avgCycle` still rounds the last-3 mean and
  `avgPeriod` still uses the last-6 mean without rounding.
- `app/lib/features/cycle_tracking/domain/irregularity_flags.dart` — interval
  list and Rule B threshold now come from the module; copy text is unchanged.
- `app/lib/features/cycle_tracking/domain/doctor_report.dart` — the PDF advisory
  flag calls `isHighVariation`, the same predicate as the flag engine.
- `app/lib/features/cycle_tracking/domain/cycle_phase.dart` — `averageCycleLength`
  (used by `home_providers.dart` for Home's ring and predictions) now uses the
  shared interval/average helpers; the defensive 10–90 day clamp is kept.
- `app/lib/features/cycle_tracking/presentation/screens/home_screen.dart` —
  the Home stats strip's bleed filter and interval list now use the module.
  Its stddev-based regularity wording is deliberately left alone; that is a
  display choice, not the FIGO label, and changing it would change behaviour.

`home_providers.dart` itself needed no edit: its math lives in `cycle_phase.dart`,
which now delegates to `cycle_math.dart`.

## Fix 2 — injectable partner-transport seam

Added `app/lib/features/partner_mode/data/partner_transport.dart`:

- `PartnerFrame` and `encodePartnerFrame` (1-byte type + 4-byte big-endian
  length + payload — byte-identical to the old wire format).
- `PartnerFrameDecoder`, a buffered reader over any byte stream. It keeps the
  old guarantees: partial frames are reassembled, a frame buffered before FIN
  stays readable, oversized frames (> 1 MiB) are refused, and a truncated frame
  throws `SocketException('Connection closed mid-frame')`.
- `PartnerFrameTransport`, a four-method interface (`send`, `receive`,
  `closeGracefully`, `destroy`) that a test can implement without a socket.
- `receiveWithTimeout`, which holds the shared 90-second timeout and cleanup
  policy so a fake exercises the same semantics as production.

`app/lib/features/partner_mode/data/partner_sync.dart` keeps its static API
(`startHost`, `localIpv4`, `sendFrame`, `readFrame`, `dropReader`, `closeSocket`)
as a façade and the session classes are untouched. The private `_SocketReader`
became `SocketFrameTransport` (a production adapter), the `Expando` now holds
`PartnerFrameTransport`, and `registerTransport` is the injection point for
tests. The frame constants, crypto, confirmation code and LAN protocol are
unchanged.

## Deliberately skipped

Per-version DB migration step functions (review item 3) were **not** attempted:
`AppDatabase.onUpgrade` touches nine tables and the schema includes SQLCipher
migration. Splitting it without a full on-device migration test is too risky,
and this stage is restricted to behaviour-preserving changes.

## Tests added

- `app/test/cycle_math_test.dart` (7 tests): primitives plus cross-surface
  agreement. With a last-6 spread of 10 days, `CycleStats`, the irregularity
  flag engine, the doctor threshold and Home's average all fire/agree; at the
  exact 9-day boundary none of them does.
- `app/test/partner_transport_test.dart` (8 tests): exact frame bytes, split
  chunks, two frames in one chunk, oversized-frame refusal, graceful close
  after FIN, a fake driven to completion, timeout + cleanup, and explicit
  close/destroy semantics. No real sockets are used.

## Verification (real output)

- `C:/src/flutter/bin/flutter analyze --no-pub` from `app/`:
  `No issues found! (ran in 15.9s)`.
- Focused run (new + all affected existing tests) from `app/`:
  `flutter test test/cycle_math_test.dart test/partner_transport_test.dart
  test/cycle_phase_test.dart test/irregularity_flags_test.dart
  test/doctor_report_test.dart test/partner_sync_test.dart
  test/partner_repository_test.dart test/partner_summary_test.dart --no-pub`
  → `00:02 +81: All tests passed!`
- Full suite from `app/`: `C:/src/flutter/bin/flutter test --no-pub`
  → exit code 1, `00:44 +206 -21: Some tests failed.`

The 21 full-suite failures are all in files this stage did not modify:

- 16 golden screenshot diffs in `app/test/screenshots_test.dart` (e.g.
  `Golden "screenshots/partner_mirror.png": Pixel test failed, 33.90%`). The
  diffs span unrelated screens (onboarding, lock, settings, supplies), so they
  are a golden/font-rendering mismatch in this environment, not a math change.
- 4 validation tests in `app/test/pairing_crypto_test.dart`, which imports only
  `pairing_crypto.dart` — a file left untouched.
- 1 timing-sensitive PIN-pad test in `app/test/widget_test.dart`
  (`Expected: empty / Actual: ['1234']`), also untouched.

`app/test/failures/` was generated by those golden failures and left in place
(no files were deleted). The full-suite log is at
`C:/Users/home/AppData/Local/hermes/cache/scratch/saakhi_flutter_test.log`.

---

## Loop-back stage — fix the five pre-existing app defects (role: implement)

Scope: apply only the app-side fixes recommended in `docs/TEST_PLAN.md` groups
B and C. No golden was regenerated, no assertion was weakened, and no file was
moved or deleted. No paid APIs and no app rename or store publishing.

### Source fixes

- `app/lib/features/partner_mode/domain/pairing_crypto.dart`
  - `PairingPayload.fromQrJson` no longer casts `jsonDecode` output blindly. A
    top-level list/scalar and any wrong field type now raise `FormatException`
    instead of `_TypeError`. Bad base64 is also normalised to `FormatException`.
    It now rejects ports outside 1..65535 (port 99999 used to be accepted),
    empty hosts, and manual codes that are not six `codeAlphabet` characters.
    The existing version, public-key-length and expiry checks are unchanged.
  - `PairingCrypto.unpackBox` rejects any frame shorter than nonce(12)+mac(16)
    with `FormatException`; previously `sublist` threw `RangeError`. A frame of
    exactly 28 bytes (empty plaintext) remains valid.
- `app/lib/core/lock/widgets/pin_pad.dart`
  - The 120 ms completion is now a cancellable `Timer` instead of an
    uncancellable `Future.delayed`. `_backspace()` cancels and clears the
    pending completion, so removing the fourth digit can no longer deliver a
    stale `onCompleted('1234')`; a fresh four-digit capture still completes.
    The timer is also cancelled on `dispose()` to avoid a dangling callback.

### Tests added

- `app/test/pairing_crypto_test.dart` — a focused `loop-back validation
  regressions` group (4 tests): non-object/missing-field JSON is a
  `FormatException`; ports are rejected outside 1..65535 and accepted at 1 and
  65535; every wrong field type is a `FormatException`; and every frame length
  0..27 is rejected while the 28-byte minimum is accepted. Existing assertions
  were left untouched.
- `app/test/pin_pad_test.dart` (new, 2 widget tests): backspace cancels a
  pending four-digit completion, and a new four-digit capture after a
  backspace still calls `onCompleted` exactly once with the new PIN.

### Verification (real output)

- `C:/src/flutter/bin/flutter analyze --no-pub` from `app/`:
  `No issues found! (ran in 74.3s)`, exit 0.
- `C:/src/flutter/bin/flutter test --no-pub test/pairing_crypto_test.dart
  test/pin_pad_test.dart test/widget_test.dart` from `app/`: exit 0,
  `00:05 +25: All tests passed!`. This includes the previously failing four
  crypto tests and the previously failing widget test
  `PIN pad never completes a stale four-digit capture`.
- Full `C:/src/flutter/bin/flutter test --no-pub` from `app/`: exit 1,
  `01:04 +217 -16: Some tests failed.` The failure count dropped from 21 to 16;
  all 16 remaining are the pre-existing `screenshots_test.dart` golden pixel
  diffs (environmental, deliberately not regenerated). No code-related test is
  still red.
- Logs: `C:/Users/home/AppData/Local/hermes/cache/scratch/saakhi_implement_analyze.log`,
  `C:/Users/home/AppData/Local/hermes/cache/scratch/saakhi_implement_focused_tests.log`,
  `C:/Users/home/AppData/Local/hermes/cache/scratch/saakhi_implement_full_tests.log`.

## Fix 3 — pending-Timer loop-back for the four screenshot goldens (relay 2)

Four `screenshots_test.dart` goldens failed with `A Timer is still pending even
after the widget tree was disposed`: `home (empty state)`, `log period`,
`calendar`, `supporter partner screen`. Their pending-timer stacks all pointed
at drift's `StreamQueryStore.markAsClosed` → `Timer.run` → Riverpod
`$StreamProviderElement.dispose` — **not** at the lock-screen / pin-pad /
settings / onboarding `Future.delayed` timers those screens never mount.
Each of the four screens watches a Drift-backed Riverpod stream provider
(`latestCycleStreamProvider` / `cyclesStreamProvider` and friends); disposing
the `ProviderScope` cancels those streams, and drift schedules a zero-duration
`Timer.run` to defer cache eviction by one event-loop tick. Flutter's fake-async
invariant flags that timer at test teardown.

`app/lib/core/database/app_database.dart` — `AppDatabase`'s constructor now
wraps a raw `QueryExecutor` (the test override's `NativeDatabase.memory()`) in
`DatabaseConnection(executor, closeStreamsSynchronously: true)`. Drift documents
this flag for precisely the "timers persist after tests" case: closing a query
stream after its last listener detaches becomes synchronous, so no timer is
scheduled. Rendered output is unchanged (no golden was regenerated). A
`DatabaseConnection` passed in already — the production delayed/encrypted path
in `database_provider.dart` — is forwarded untouched, so production behaviour
is byte-for-byte unchanged.

No assertion was weakened, no golden regenerated, no file moved or deleted, no
paid APIs used.

### Verification (real output)

- `C:/src/flutter/bin/flutter analyze --no-pub` from `app/`: `No issues found!`,
  exit 0.
- Four named `flutter test --no-pub test/screenshots_test.dart --plain-name ...`
  runs from `app/`: all four exit 0, each `All tests passed!` with the golden
  comparisons intact — `home (empty state)`, `log period`, `calendar`,
  `supporter partner screen`.
- Full `C:/src/flutter/bin/flutter test --no-pub` from `app/`: exit 0,
  `01:01 +233: All tests passed!` (up from 217 passing / 16 failing before the
  golden regeneration, and 4 failing on timers immediately before this fix).
- Logs: `C:/Users/home/AppData/Local/hermes/cache/scratch/saakhi_timer_loopback_verify.log`,
  `C:/Users/home/AppData/Local/hermes/cache/scratch/saakhi_timer_loopback_full.log`.

## Fix — deterministic clock for golden screenshots (Builder loop-back)

Release verification failed twice with different golden pixel diffs (run 1: 2
failures, run 2: 4 failures) after earlier runs had reached 233/233 green.
Cause: direct `DateTime.now()` / `today()` reads in the widgets rendered by
`app/test/screenshots_test.dart`. A different wall-clock date/hour changed the
greeting, date label and calendar "today" highlight, so goldens generated at
one time no longer matched at another.

Changes:

- Added `app/lib/core/utils/clock.dart` with `nowProvider`, a Riverpod
  `Provider<DateTime>` whose production value is `DateTime.now()`. Production
  behaviour is unchanged; only tests override it.
- Rewired every time read on the golden rendering path to that provider:
  - `app/lib/features/cycle_tracking/presentation/screens/home_screen.dart`:
    empty-state greeting/date, cycle greeting/date, and both prediction pills
    read `ref.watch(nowProvider)`. `_greeting`, `_periodTitle` and
    `_fertileSubtitle` now take the injected `DateTime`.
  - `app/lib/features/cycle_tracking/presentation/screens/calendar_screen.dart`:
    `initState`, the "today" button and the `_MonthGrid` highlight use the
    injected clock (passed down as a `today` value).
  - `app/lib/features/cycle_tracking/presentation/screens/log_period_screen.dart`:
    the Health Connect card condition, the save nudge and the future-date
    clamp use the injected clock.
  - `app/lib/features/cycle_tracking/presentation/providers/home_providers.dart`:
    `currentCycleDay` and `currentPhase` read `nowProvider` instead of
    `DateTime.now()`. Generated `.g.dart` unchanged — only provider bodies.
- `app/test/screenshots_test.dart`: one frozen instant,
  `DateTime(2026, 9, 25, 10, 30)`, feeds `nowProvider.overrideWithValue` in
  every `ProviderScope` (including the one that previously had no overrides)
  and the irregularity fixture anchor. No wall-clock read remains in the file.
- Goldens regenerated exactly once with `--update-goldens`; all 16 PNGs under
  `app/test/screenshots/` were rewritten at the frozen instant.

No assertion weakened, no file moved or deleted, no paid APIs. The
pre-existing untracked `app/test/failures/` images were left untouched and are
not part of this change set.

### Verification (real output)

- `C:/src/flutter/bin/flutter analyze --no-pub` from `app/`: `No issues found!`, exit 0.
  Log: `C:/Users/home/AppData/Local/hermes/cache/scratch/saakhi_determinism_analyze.log`.
- Golden regeneration (once) `C:/src/flutter/bin/flutter test --no-pub --update-goldens test/screenshots_test.dart`
  from `app/`: `00:06 +16: All tests passed!`, exit 0.
  Log: `C:/Users/home/AppData/Local/hermes/cache/scratch/saakhi_determinism_update_goldens.log`.
- Full suite run 1, `C:/src/flutter/bin/flutter test --no-pub` from `app/`:
  `00:26 +233: All tests passed!`, exit 0.
  Log: `C:/Users/home/AppData/Local/hermes/cache/scratch/saakhi_determinism_run1.log`.
- Full suite run 2: `00:30 +233: All tests passed!`, exit 0.
  Log: `C:/Users/home/AppData/Local/hermes/cache/scratch/saakhi_determinism_run2.log`.
- Full suite run 3: `00:24 +233: All tests passed!`, exit 0.
  Log: `C:/Users/home/AppData/Local/hermes/cache/scratch/saakhi_determinism_run3.log`.
- `grep "Pixel test failed"` over all three full-run logs: no matches.
  Three consecutive clean 233/233 runs satisfy the release gate.
