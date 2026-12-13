# Earlier beta review and release checklist

The evidence below records the earlier review branch. See the [current feature checks](FEATURE_CHECKS.md) for the redesigned app and site.

**13 December 2026 · Hold production distribution.** Initial baseline
`3498fc4`, including the later homepage revision `e72eb01` from `main`. Changes are in [pull request 1](https://github.com/abhiramkudikala/Sakhi/pull/1).
See the [current build checks](https://github.com/abhiramkudikala/Sakhi/pull/1/checks)
for the exact revision under review.

The public download is still the earlier Android 0.1.0+1 binary. Its checksum
matches the file in the repository. A matching checksum does not mean that
the binary contains this review's fixes. Do not advertise them as available
in that download.

## Scope and evidence

The baseline is the [product guide](PRODUCT_EXPLAINER.md), [privacy model](PRIVACY_ARCHITECTURE.md)
and [roadmap](ROADMAP.md). Six focused reviews covered the Flutter experience,
tracking logic, storage and lock, partner sharing, integrations, and release
configuration. Integration testing also covered backup restore, the public
website and the launch-film build tools. The [feature map](FEATURE_MODULES.md)
connects each journey to implementation files and tests.

The reviewed tree includes 118 authored Dart source files, 12 generated files
and 48 test files. Static checks covered the Dart tree. Code generation and
builds checked generated outputs. The review does not certify every line of
third-party code, binary asset, historical document or runtime path.

## Findings and repairs

| Priority | Finding and impact | Change and evidence |
|---|---|---|
| High | A malformed restore or partial write could leave tracking history incomplete. | Validate calendar dates, duplicates and values before replacing history. Reject empty replacements, export a consistent database snapshot and roll back a failed write. Database tests force a mid-restore failure. |
| High | Recovery and interrupted deletion could leave old files, keys, reminders or in-memory data behind. | Keep encrypted migration recovery files until verification, require confirmation, persist a pending erasure marker, dispose the session and retry incomplete cleanup. Test lock, migration and recovery paths. Device storage still needs upgrade QA. |
| High | The supporter could reach a dead end. A stale or expired grant could affect later transfers. | Implement receiving and updating, pin the paired device key and recheck consent and expiry at send time. Test transport, consent, roles and summary contents. Previously received copies remain on the other phone. |
| High | Disconnecting Health Connect could allow an in-flight or later import to repopulate the cache. | Serialize imports and disconnect, persist the app's choices and only query enabled, granted data types. Tests cover reconnect, revocation and a racing import. |
| High | Onboarding, duplicate saves and stale calendar state could create or display incorrect observations. | Allow an empty first history, protect concurrent saves, update daily logs and symptoms together, and refresh date-dependent screens. Exercise future check-ins, pregnancy suppression and sparse histories. |
| High | The iOS simulator failed dependency resolution because the document and photo pickers required incompatible crop libraries. | Use Flutter's document selector for backup files and remove the previous picker-specific Android Gradle workaround. Tests cover cancellation and the restore passphrase prompt. Check the current iOS build linked above. |
| Medium | Requested reminders could diverge from the OS queue. PDF attachments could race or fail on tablets. | Reconcile scheduled entries, restore Android receivers and keep unique temporary attachments alive for the receiving app. Verify PDF text, preferences and scheduling using local tests. |
| Medium | Wrong-role navigation, a stalled welcome film and inaccessible settings could trap a new user. | Bound startup playback, keep requested routes, protect supporter navigation, restore settings from an empty home and check light, dark and reduced-motion states. |
| Medium | The published directory lacked the APK and included broken links and unusable gallery captures. | Build the site from source, require a matching APK digest, check local links and anchors, and replace eight gallery images with Flutter renders using sample records. |
| Medium | Release and media builds depended on workstation paths or implicit dependencies. | Require signing credentials for release, isolate signing from pull requests, pin the video dependency tree, check TypeScript and run build checks on pull requests. |

## Verification record

| Check | Evidence |
|---|---|
| Flutter 3.47.6 and locked packages | Dependency resolution, Riverpod and Drift generation, formatting and analysis completed. |
| Automated app suite | 403 passed, zero skipped, including two new picker tests. Includes screenshot comparisons, SQLite transactions, backup encryption, permission state, routing and PDF assertions with `pdftotext` available. |
| Android and iOS | Native compilation runs separately in GitHub Actions. Check both jobs on the latest revision. An Android debug APK and an unsigned iOS simulator build cannot establish signed-device behavior. |
| Website | The production build rendered 40 documentation pages and five site pages. Local link, fragment and APK checksum tests passed. |
| Browser | Chromium at 390 × 844 with reduced motion and 1280 × 850 with WebGL. Checked navigation, theme, cycle controls, docs and the actual downloaded file's digest. No page exceptions were observed. |
| Gallery | Flutter widget renders at 360 × 800 logical pixels with synthetic records and substitute local fonts. Device typography and platform UI may differ. |
| Film project | Clean install, TypeScript, audio script syntax, bundling, composition registration and a temporary FFmpeg mix checked. The existing video was retained. Its editorial claims and a full rerender are outside this technical check. |

## Required before release

Use synthetic records and record the device, OS, build, steps, outcome and
any failed assertion. The historical [emulator notes](DEVICE_QA.md) apply to
an older build.

- [ ] Install the previous signed APK, create history and a lock, then upgrade
  with the same signing identity. Verify encrypted history, profile photo,
  custom labels, biometric cancellation, failed PIN recovery and restart
  during a confirmed reset. Confirm the reset leaves no previous reminders.
- [ ] Pair two phones using QR and manual entry. Compare confirmation codes,
  decline a connection, reshare fewer fields, interrupt an update, expire and
  revoke a grant. Legacy devices without saved keys must pair again. A
  private IPv4 address alone does not prove a shared Wi-Fi subnet.
- [ ] Import one Health Connect category, revoke it, disconnect during an
  import and reopen. Confirm no cache returns until reconnecting.
- [ ] Check delivery after reboot, overnight idle, daylight-saving and time-zone
  changes. Older rows store local midnight as an instant without the original
  time zone. Travel can shift the displayed day. Preserve original records
  until a migration is tested against real historical fixtures.
- [ ] Export and restore on separate devices. Verify the passphrase, date span,
  merge, replace, cancellation and a corrupt file. Confirm the intended
  exclusions of device settings, custom label preferences, imported health
  records and partner keys. Check PDF delivery on Android and iPad.
- [ ] Test VoiceOver, TalkBack, large text, reduced motion, cold start on a
  low-memory device and real iOS permissions. Verify OS backup exclusion,
  packaged permissions and third-party SDK traffic on the signed builds.
- [ ] Review health wording and forecasts with a qualified reviewer. Technical
  tests do not establish clinical accuracy or suitability for contraception.
- [ ] Resolve the working name, store identity, signing and privacy disclosures.
  Increment the version, build signed artifacts, verify their signatures and
  upgrade path, then update the download, digest and release notes together.

## Reproduce

Use the pinned Flutter SDK and install Poppler for the PDF checks. Run from
the repository root. The last command needs an Android SDK and Java 17.

```sh
npm ci --ignore-scripts
npm test
npm run vercel-build
(cd video && npm ci --ignore-scripts && npm run check)
cd app
flutter pub get --enforce-lockfile
dart run build_runner build
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub --concurrency=2
flutter build apk --debug --target-platform android-arm64 --no-pub
```

Community, cloud sync, HealthKit, a live MCP bridge and native home-screen
widgets remain outside the shipped offline feature set. No account or server
was added during this review.
