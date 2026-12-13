# Design and motion

The app and website share a warm paper surface, dark plum text, raspberry actions, four labelled phase colours and two local typefaces. Fraunces carries headlines and major values. Inter carries labels, controls and longer text. The bundled illustration in `app/assets/brand/sakhi.webp` is an original AI-generated editorial portrait made for this redesign.

## Mobile

- `core/branding/brand_intro.dart` draws the ring and dot in 950 ms. It finishes immediately with reduced motion. The review and release builds play the same animation. The first screen and intro no longer depend on MP4 decoding.
- The setup screen mounts one guarded step. The previous button and system Back move to the prior question. Required answers cannot be bypassed by a horizontal gesture. The date picker requires an explicit selection or a deliberate skip. After the local profile writes succeed, a brief confirmation shows the selected calendar, guide or supporter icon. Reduced motion goes straight to the destination.
- Today’s segmented dial gives each day an arc. A marker stops at the end of the estimate. The day and phase have an accessible text equivalent. The explanation sheet shows recent lengths and the retrospective error when available.
- The calendar marks estimated period days with a dashed outline. Future dates are unavailable for editing. A direct link to a future date offers a return to today.
- Tracker navigation includes Today, Calendar, Log, Insights, Learn and Partner. Explorers do not see Partner. Supporters get Partner and Settings. A separate role guard protects the routes.
- Learn contains four local guides and links to the existing hormone charts. A source opens only when tapped.

## Website

Edit page source in `web/`. Header and footer markup are shared at build time. `tour.js` uses real sample screens and supports autoplay, pause, replay, keyboard controls and a reduced-motion manual mode. `sakhi-story.js` drives the 3D phase lesson with a fallback for reduced motion or unavailable WebGL. The previous marketing video in `releases/` is archival and is excluded from the public build.

## Visual regression checks

Run `flutter test test/screenshots_test.dart test/insights_seeded_test.dart` from `app/`. Inspect any unexpected differences. When changing the intended design, update the reference fixtures after reviewing them. The website build reuses only named fixtures. Do not use anyone’s personal health data for screenshots.
