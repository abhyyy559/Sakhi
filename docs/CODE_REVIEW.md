# Code Review — Sakhi final sign-off

Role: **Code Reviewer**. Scope: read-only review of the changed source,
`docs/BUILD_CHANGES.md` and `docs/TEST_PLAN.md`, with cross-checks against
`docs/ARCHITECTURE_REVIEW.md`, `docs/RESUME_NOTES.md`, `docs/ARCHITECTURE.md`
and `README.md`. No application code was edited, no file moved or deleted, no
golden regenerated and nothing committed by this review.

Paths in this document are exact. The project lives at
`C:/Users/home/projects/01-resume-ready/saakhi`, a Windows junction to
`C:/Users/home/OneDrive/Documents/projects/saakhi` (same files). Flutter is at
`C:/src/flutter/bin/flutter`.

## Verification basis (inherited, not re-run here)

The parent stage verified `flutter analyze --no-pub` clean (No issues found!)
and the full suite green at **233 passed / 0 failed, exit 0** from `app/`
(Flutter 3.47.6 stable, revision `5fc3468`). My own work here is inspection of
diffs and docs; I did not re-run the suite. Where I say "verified" below, I mean
I confirmed it from the actual diff and the added tests.

## Verified fixes (all five confirmed real, correct and behaviour-preserving)

1. **Pure cycle-math module** — `app/lib/features/cycle_tracking/domain/cycle_math.dart`
   (new). No Flutter/Drift/UI imports; owns interval and period-length math,
   the `> 0 && <= 14` bleed filter, the last-3 / last-6 windows and one FIGO
   threshold (`figoVariationThresholdDays = 9`). Callers
   `cycle_stats.dart`, `irregularity_flags.dart`, `doctor_report.dart`,
   `cycle_phase.dart` and `presentation/screens/home_screen.dart` now delegate
   instead of recomputing. The Home stddev wording is intentionally left alone
   (a display choice, not the FIGO label) — correct call. `home_providers.dart`
   needed no edit. Verified by `app/test/cycle_math_test.dart` (7 tests).

2. **Injectable partner-transport seam** — `app/lib/features/partner_mode/data/partner_transport.dart`
   (new) plus `app/lib/features/partner_mode/data/partner_sync.dart`. Frame
   bytes are unchanged (1-byte type + 4-byte big-endian length + payload);
   partial frames, pre-FIN frames, the 1 MiB guard and the truncated-frame
   `SocketException` are preserved by `PartnerFrameDecoder`. `PartnerSync`
   keeps its static façade (`startHost`, `localIpv4`, `sendFrame`, `readFrame`,
   `dropReader`, `closeSocket`); `_SocketReader` became the production adapter
   `SocketFrameTransport`, the `Expando` now holds `PartnerFrameTransport`, and
   `registerTransport` is the injection point. Verified by
   `app/test/partner_transport_test.dart` (8 tests), no sockets used.

3. **Pairing-crypto validation** — `app/lib/features/partner_mode/domain/pairing_crypto.dart`.
   `fromQrJson` now rejects non-object JSON, wrong field types, ports outside
   1..65535, empty hosts and malformed manual codes with `FormatException`
   instead of leaking `_TypeError` / accepting bad input; bad base64 is
   normalised. `unpackBox` rejects frames shorter than nonce(12)+mac(16) with
   `FormatException` instead of `RangeError`, keeping the 28-byte empty-
   plaintext case valid. Version, key-length and expiry checks unchanged.
   Verified by the `loop-back validation regressions` group in
   `app/test/pairing_crypto_test.dart` (4 tests).

4. **PIN-pad stale-timer fix** — `app/lib/core/lock/widgets/pin_pad.dart`.
   The 120 ms completion is now a cancellable `Timer`; `_backspace()` cancels
   and clears it, and `dispose()` cancels it, so a backed-out four-digit capture
   can no longer fire `onCompleted('1234')`. Verified by
   `app/test/pin_pad_test.dart` (2 `testWidgets`).

5. **Pending-timer golden fix** — `app/lib/core/database/app_database.dart`.
   A raw `QueryExecutor` is wrapped in
   `DatabaseConnection(executor, closeStreamsSynchronously: true)`, removing
   drift's teardown `Timer.run` that tripped four screenshot goldens. An
   already-supplied `DatabaseConnection` (the production encrypted path in
   `core/database/database_provider.dart`) is forwarded untouched, so
   production behaviour is unchanged. This resolved the last four code-related
   red tests without weakening an assertion.

## Ranked findings

Severity is ranked by risk to the final sign-off. Findings 1–2 are technical
residual risks; 3–6 are claim mismatches that constrain what may be said about
the project; 7–9 are informational.

1. **[MEDIUM] Residual cold-start test flake, not eliminated.**
   `docs/TEST_PLAN.md` records one failure of
   `app/test/lockout_persistence_test.dart` (`lockout persists across an app
   kill`) on the first of seven full runs; it passed 4/4 in isolation and in the
   six later runs, with no file changed between runs. Honest classification is
   an intermittent cold-start flake, not a regression, and it did not recur —
   but it is still an unfixed source of nondeterminism. Before treating green as
   "reliably green," re-run the suite cold once more and, if it recurs, inspect
   the persistence timing in `app/lib/core/lock/` rather than the test.

2. **[MEDIUM] Golden fixtures were regenerated on this machine, coupling them
   to Flutter 3.47.6's rasterisation.** `git status` shows all 16 PNGs under
   `app/test/screenshots/` modified. `docs/TEST_PLAN.md` Group A explicitly
   declined to regenerate goldens and recommended pinning the Flutter version
   used to bake them; that pin was not done. Regenerating here makes CI or a
   teammate on a different Flutter/font/colour stack liable to see the same
   16 pixel diffs again. Also note the wording tension: `docs/TEST_PLAN.md`'s
   stage-3 sign-off says "no golden was regenerated by this engineer," which is
   true of that role but not of the overall final state. Say plainly that the
   goldens now match this machine, and pin the toolchain or make golden tests
   rasterisation-independent before relying on them as portability evidence.

3. **[DOC-BLOCKING] "Rename before store" is outstanding.** `docs/RESUME_NOTES.md`
   and `README.md` state "Sakhi" is a working title that collides with an
   existing App Store menstrual-health app (Galgotias University) and several
   GitHub projects. No trademark/store search, rename or store listing has been
   done, and identifiers already disagree (`app/` folder name, pubspec
   `name: sakhi`, remote `abhyyy559/Sakhi`). `docs/BUILD_CHANGES.md` confirms
   "no app rename, no store publishing." Do not present this as a released or
   store-named product.

4. **[LOW] `mcp_bridge` is a stub, not a working bridge.**
   `app/lib/features/mcp_bridge/` provides only interface/table definitions and
   the `mcp_actions` Drift table (see `docs/ARCHITECTURE_REVIEW.md`). There is no
   runtime bridge. Any claim of MCP integration or agent control is a mismatch;
   describe it as a schema/interface placeholder only.

5. **[LOW] Local-only / no-sync is the truth; avoid "sync" overstatement.**
   There is no account, cloud backup, analytics or cross-device sync
   (`docs/RESUME_NOTES.md`, `docs/ARCHITECTURE.md`). Partner mode is
   opportunistic same-Wi-Fi LAN transfer with manual re-share — not continuous
   or remote sync (`docs/research-partner-mode.md`). "Partner sharing over local
   Wi-Fi" is accurate; "syncs your data" is not.

6. **[LOW] Health copy must stay non-diagnostic.** Irregular-cycle flags are
   insights only, require at least 6 complete logged cycles, skip
   adolescents/undisclosed age, and never diagnose or score risk; hormone views
   show typical patterns, not measured hormone levels (`docs/RESUME_NOTES.md`,
   `docs/research-pcos-flags.md`). Keep the banned-phrase scan passing. The code
   change in `doctor_report.dart` uses the shared `isHighVariation` predicate,
   so the flag and the PDF advisory fire together — this strengthens, not
   weakens, the non-diagnostic story.

7. **[INFO] Migration split deliberately skipped.** `docs/BUILD_CHANGES.md`
   records that the per-version `onUpgrade` step functions (architecture
   improvement #3) were not attempted because `AppDatabase.onUpgrade` touches
   nine tables plus SQLCipher migration and this stage was restricted to
   behaviour-preserving changes. It remains an accepted, pre-existing risk —
   not a new defect.

8. **[INFO] Superseded intermediate test numbers in the docs are clearly
   labelled.** `docs/BUILD_CHANGES.md` quotes 206/21, then 217/16, then 233/0;
   `docs/TEST_PLAN.md` keeps the 206/21 triage and supersedes it with a FINAL
   VERIFICATION block at 233/0. Each stage is dated and marked, so this is not
   misleading, but a reader should cite the 233/0 final block.

9. **[INFO, DO NOT COMMIT] Untracked failure images.** `app/test/failures/`
   contains generated golden diff PNGs (`*_masterImage.png`,
   `*_testImage.png`, `*_isolatedDiff.png`, `*_maskedDiff.png`, etc.) from the
   earlier golden failures. They are untracked build debris. Leave them out of
   any commit.

## No new code defects found

The diff is limited to the five fixes above plus regenerated goldens. I found no
new correctness defect in the changed source: the extracted math is identical
to the old formulas, the transport preserves the wire format and close
semantics, and the validation/timer fixes are targeted. The only real residual
technical risks are findings 1 and 2.

## Readiness decision

**PASS WITH CONDITIONS for code sign-off; NOT ready for store/release.**

The code is in good shape to hand on: 233/233 tests green, analyze clean, all
five fixes verified, no regression, and no new defect. Conditions before this
can be called a finished, shippable release:

- Re-run the cold suite once (finding 1) and investigate only if the flake
  recurs.
- Pin the Flutter version used for goldens or make golden tests
  rasterisation-independent, and say openly that the fixtures were regenerated
  on this machine (finding 2).
- Keep the rename/trademark decision, `mcp_bridge` stub, local-only/no-sync and
  non-diagnostic health limits exactly as documented in
  `docs/RESUME_NOTES.md` / `README.md` in any public claim (findings 3–6).
- Do not commit `app/test/failures/` (finding 9).

Documenter may proceed provided it does not claim a published/renamed app, a
working MCP bridge, cross-device sync, or diagnostic capability.
