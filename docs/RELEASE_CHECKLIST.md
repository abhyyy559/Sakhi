# Sakhi — Release checklist

## Verification performed (2026-11-18)

- Full Flutter suite: **246 passed / 4 skipped / 0 failed**, verified 2026-11-21 after the bug-fix pass (four `pdftotext`-dependent PDF tests skip in this environment).
- `flutter analyze --no-pub`: **No issues found**.
- Golden screenshots were regenerated after freezing the clock, then again after corrected privacy copy changed the onboarding/settings screens (2026-11-21). No golden assertions were weakened; CI now pins the same Flutter 3.47.6 used to bake them.
- Generated failure images under `app/test/failures/` are ignored via `.gitignore` and were not committed.
- Secret scan: no `.env`, keystore, or secret file in the change set.
- Documentation keeps the honest limits: rename/trademark still blocks store release, `mcp_bridge` is a schema/interface stub only, data is local-only with opportunistic same-Wi-Fi partner transfer (no cloud sync), health flags are insights needing 6+ cycles and are non-diagnostic, hormone views show typical patterns rather than measured levels.

## Release decision

Code and tests are release-ready for the repository. **Not store-ready** until the app rename/trademark collision is resolved. Do not make diagnostic or cross-device-sync claims in listings.

## Git

- Local commit created before push.
- Remote changes pulled and merged before push.
- Pushed to `origin/main`.
- Final pull confirmed the branch is up to date.
