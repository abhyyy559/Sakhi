# Feature checks for the redesign

This ledger separates evidence from software tests and the remaining checks on physical devices. All sample dates and records are synthetic. The [source map](FEATURE_MODULES.md) lists test filenames for each feature.

| Area | Automated or inspectable evidence | Remaining verification |
| --- | --- | --- |
| Entry and setup | Logo completion, dark theme, required choices, swipe and repeated tap attempts, Back, explicit date or skip, tracker, supporter and explorer paths | Cold start, OS permissions and return from Settings on both platforms |
| Today and calendar | Empty and seeded fixtures, day count, due date, estimated range, past windows, navigation, midnight and resume | Real timezone changes with pre-existing logs |
| Periods and daily journal | Duplicate writes, overlap, future-date rejection, mood, energy, cleared sleep, notes, symptoms, severity and transaction rollback | Real keyboard, interrupted edits and small devices |
| Forecast | Every length from 20 to 45, all four phases, leap day, variable gaps, excluded intervals, past estimates and 1,000 seeded histories | Prospective validation with appropriately consented data |
| Insights, Echo and hormones | Age and history gates, evidence counts, sparse data, hormone curves, phase selection and source links | Clinical language review and accessibility |
| Learn and wellness | Four guides, PCOS and pain material, daily ranking, feedback, pregnancy filter and movement tests | Screen reader, exercise guidance review and external browser handoff |
| Essentials | External HTTPS destinations and launcher mode | Retailer availability on Indian devices |
| Partner | Role restrictions, consent navigation with double taps and large type, manual and QR payloads, consent scopes, expiry, encrypted transport tests, quick exit, preview, revoke and pregnancy suppression | Two physical phones on the same Wi-Fi, scanner and revocation after disconnect |
| Settings and lock | Profile, secure preferences, role change, PIN retry and lockout, biometric lifecycle, recovery and erasure | Device biometrics, OS backup exclusion and upgrade from the signed beta |
| Reminders | Date calculations, privacy copy, cancellation and schedule reconciliation | Real delivery after reboot, idle and notification permission changes |
| Health integration | Read-only Android import, selected categories, deduplication and disconnect races | Live Android Health Connect account and permission matrix |
| Backup and export | Encrypted archive, corrupt input, merge and replace rollback, file selection, PDF content | Restore on a second phone, receiving apps and iPad share sheet |
| Website | Generated pages, local links, anchors, APK digest, theme, mobile menu, guide, tour, keyboard and reduced motion | Deployment-specific routing and real mobile Safari |
| Distribution | CI configuration for an Android review build and iOS simulator build | Passing native jobs, signed install and update, device QA and store review |

## Forecast stress tests

The rolling tests in `app/test/prediction_accuracy_test.dart` use fabricated histories and only the dates available at each step. They illustrate failure cases. They cannot estimate performance for people who use Sakhi.

| Synthetic history | Mean absolute error | Largest miss |
| --- | --- | --- |
| Fixed 24, 28 or 35 days, after the first measured interval | 0 days | 0 days |
| Alternating 27 and 29 days | 1.8 days | 2 days |
| Variable intervals from 26 to 33 days in the test fixture | 2.75 days | 5 days |

The separate 1,000-history test checks stable results with duplicate, shuffled and future records. It does not measure clinical accuracy. See [how the estimate works](INSIGHTS_AND_ALGORITHM.md) for the excluded intervals and how the displayed range changes.

## Unavailable in this build

The tracker does not include an account service, cloud AI, a public moderated community, iOS HealthKit sync, integrated checkout or a platform home-screen widget. A public community would need a separate identity and moderation service, reporting and blocking, and explicit choices about what leaves the device. The product must keep personal tracking usable offline.

## Reproduction

From the root, run `npm ci`, `npm test` and `npm run test:browser` with Chromium installed. In `app/`, use `flutter pub get --enforce-lockfile`, `dart run build_runner build`, `flutter analyze --no-pub` and `flutter test --no-pub --concurrency=2`. Install Poppler to include PDF extraction. See the [release checklist](RELEASE_CHECKLIST.md) for on-device work.
