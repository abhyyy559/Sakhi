# Design and motion

The website and welcome screen open in deep plum. The tracker uses a soft background tinted by phase. Headings use Fraunces, controls and body text use Inter. The home screen keeps the current day, next estimate and logging action together. Secondary explanations open on demand.

## Mobile

- `core/branding/brand_intro.dart` draws the ring and dot in 950 ms. It finishes immediately with reduced motion. The review and release builds play the same animation. The first screen and intro no longer depend on MP4 decoding.
- The setup screen mounts one guarded step. The previous button and system Back move to the prior question. Required answers cannot be bypassed by a horizontal gesture. The date picker requires an explicit selection or a deliberate skip. After the local profile writes succeed, a brief confirmation shows the selected calendar, guide or supporter icon. Reduced motion goes straight to the destination.
- Today shows a single phase-coloured ring. Tap the ring to open the phase guide. Its marker stops at the end of the estimate. The information button by Estimates opens recent lengths, the range and historical errors. Average lengths and regularity live in Insights.
- The calendar marks estimated period days with a dashed outline. Future dates are unavailable for editing. A direct link to a future date offers a return to today.
- Trackers see Today, Calendar, Log, Insights and Partner. The book button on Today opens Learn. Explorers get Learn in the fifth spot. Supporters get Partner and Settings. A separate role guard protects the routes.
- Learn contains four local guides and links to the existing hormone charts. A source opens only when tapped.

## Website

The homepage pairs the app download with a single 3D cycle example. The information button opens the hormone illustrations, and answers stay collapsed until selected.

- `web/header.html`, `web/nav.css` and `web/theme.js` provide navigation for both the site and generated documentation.
- `web/sakhi-story.js` animates the model once, with phase and day controls. The static illustration keeps those controls for reduced motion and browsers without WebGL.
- `web/tour.js` uses real Flutter fixtures and supports pause, replay and keyboard controls. Reduced motion starts the tour paused. The earlier film in `releases/` stays out of the public build.

## Visual regression checks

Run `flutter test test/screenshots_test.dart test/insights_seeded_test.dart` from `app/`. Inspect any unexpected differences. When changing the intended design, update the reference fixtures after reviewing them. The website build reuses only named fixtures. Do not use anyone’s personal health data for screenshots.
