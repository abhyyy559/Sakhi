# Sakhi

Sakhi is an offline menstrual cycle tracker for Android and iOS, designed for India. It helps people log a period, notice changes and learn what a date estimate can and cannot tell them. Tracking works without an account.

**Release status.** The public download is an earlier Android arm64 beta. The redesigned app in this repository needs a new signed build and device verification. There is no public iOS release. Sakhi is a working name pending store and trademark review.

[View the mobile screens](docs/previews/mobile.webp) · [Preview the website](docs/previews/website.webp) · [Review feature coverage](docs/FEATURE_CHECKS.md)

## Try a journey

- **Track** a period or add the date later. Today shows the current cycle day, a planning range and the history behind the estimate.
- **Explore** the four phases, period pain and PCOS in Learn without creating a period entry.
- **Support** someone through an explicitly approved, read-only summary. Both people need to pair on a local network. The sender can stop future transfers.

Dates are estimates. They cannot establish whether ovulation occurred. Do not use them for contraception, diagnosis or treatment decisions.

## Start developing

Use Flutter 3.47.6, Java 17 and a configured Android SDK for the mobile project. An iOS build needs Xcode on macOS. Install Poppler for the optional PDF assertions.

```sh
git clone https://github.com/abhiramkudikala/Sakhi.git
cd Sakhi/app
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub --concurrency=2
flutter run
```

Use Node.js 22 or newer for the website. Run these commands from the repository root.

```sh
npm ci
npm test
npm run vercel-build
python3 -m http.server 8000 --directory public
```

Open [the local preview](http://localhost:8000). For browser regression tests, install Chromium with `npx playwright install chromium` or set `CHROME_PATH`, then run `npm run test:browser`.

## Find the right file

| Area | Directory | Start here |
| --- | --- | --- |
| Flutter app | `app/lib/` | `main.dart` and `core/routing/app_router.dart` |
| Tracking and forecasts | `app/lib/features/cycle_tracking/` | [How estimates work](docs/INSIGHTS_AND_ALGORITHM.md) |
| Learn, settings, partner, backup and wellness | `app/lib/features/` | [Feature map](docs/FEATURE_MODULES.md) |
| Widget and domain tests | `app/test/` | [Feature checks](docs/FEATURE_CHECKS.md) |
| Website | `web/` | `index.html`, `home.css`, `tour.js` and `sakhi-story.js` |
| Site build and tests | `tools/` | [Website setup](docs/VERCEL.md) |
| Packaged beta and archived film | `releases/` | [Release checklist](docs/RELEASE_CHECKLIST.md) |
| Design records and research | `docs/`, `research/` | [Design notes](docs/REDESIGN_NOTES.md) |

The deployed site is built from source. Its tour uses reviewed Flutter screenshots with synthetic data. Keep generated `public/` and `docs-html/` out of commits.

## Privacy

The app stores cycle records in an encrypted local database. Optional summary sharing, report export, encrypted backup files, read-only Android health imports and external reading or shopping links each have distinct boundaries. Read [the privacy model](docs/PRIVACY_ARCHITECTURE.md) and [partner protocol](docs/PARTNER_MODE.md) before changing these flows.

## Contributing

Read [the contribution guide](docs/CONTRIBUTING.md) and include the affected role, steps to reproduce, tests and any remaining device checks in your pull request. Use synthetic records. Keep personal health data and signing material out of issues and commits.

Sakhi is available under the [MIT license](LICENSE). Bundled Inter and Fraunces font files include their respective SIL Open Font License notices.
