# Redesign + motion notes (beta)

## What shipped

- **25-artboard design language** applied to every major surface: Welcome and
  onboarding steps, Home (menstrual/follicular/luteal), Log, Calendar,
  Insights, Lock, Settings, Partner dashboard/consent/scope/pairing/view,
  Supporter views.
- One shared visual system: `app/lib/core/theme/sakhi_redesign.dart` —
  `Redesign` tokens, `SakhiDisplay`, `SakhiLabel`, `SakhiPrimaryButton`,
  `SakhiDatePill`, `SakhiUpcomingRow`, `phaseSurface()`.
- All business logic, providers, encryption, consent gates and health-copy
  rules were left intact. This was a presentation-layer rebuild, verified by
  the same 240-test suite.

## Motion system

`app/lib/motion/` (ported from the supplied kit and fixed for this Flutter
version):
- `motion_tokens.dart` — quick 150 ms, standard 400 ms, slow 700 ms, page
  500 ms, signature curve `cubic-bezier(0.4, 0, 0.2, 1)`. No bounce.
- `cycle_ring.dart` — animated Home ring with the phase dot; jumps straight to
  the final value under reduce-motion.
- `pop_on_tap.dart` — press-scale + light haptic for chips and buttons.
- `sakhi_lottie.dart` — Lottie player that jumps to the end frame when the OS
  requests reduced motion.
- `feedback.dart` — light haptics; SFX **off by default**, enabled only if the
  user turns sound on.
- `rewards.dart` — onboarding step rewards, page tear, log-save stamp, bell,
  privacy lock and the four-phase "all set" ring. Overlay rewards run in
  **release builds only** so widget/golden tests stay deterministic.

Signature motion: the **tear-off page** — one per screen change, never stacked.

## Assets

- `app/assets/lottie/` — 10 Lottie JSON animations (no embedded text, so
  device fonts can't break them).
- `app/assets/sfx/` — 10 WAV effects. Off by default.
- `app/assets/video/` — the seasons film, used as the onboarding hero film
  reference and in the launch video.

No remote fonts, no network calls, no analytics were added.

## Brand launch layer

- The supplied `app-icon-1024.png` is now the Android launcher icon at every
  mipmap density, and the in-app loading mark (`assets/brand/app_icon.png`).
- `BootstrapSplash` shows the breathing icon + progress indicator instead of
  a bare spinner.
- The supplied vertical splash films play once at startup in release builds:
  light artboard in light mode, dark artboard in dark mode. They are skippable,
  muted, and bypassed under reduced motion. Debug/test builds skip the film so
  automation stays deterministic.
- Onboarding now has a visible step progress bar and a Back control on every
  step after Welcome. The supplied seasons film plays muted and skippable on
  the Welcome page in release builds; debug/tests keep the static orb so
  automation stays deterministic.

## Honesty notes

- The supplied "still to build" clips (mood faces, flow droplet, moon slider,
  calendar morph, pairing rings, hormone curve draw) are **not** shipped as raw
  video players. Only the onboarding film uses video; everything else uses
  Flutter/Lottie primitives. Do not claim those video effects are in the app.
- The launch video `Sakhi-beta-launch.mp4` is a motion teaser built from the
  supplied design artboards + supplied clips — it is **not** a screen recording
  of the beta.
- Sound is opt-in, reduce-motion is respected, and nothing blocks the user.
- See `docs/CLAIM_AUDIT.md` before writing any launch copy.
