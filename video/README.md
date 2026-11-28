# Sakhi launch film

SaaS-style product film, ~40s, 1920x1080 @ 30fps, generated with **Remotion** (frame-accurate React) + **FFmpeg**.

> The requested **"brag" skill is not installed** in this environment (not in the
> skill list, not under `global-skills`, no matching tool). This film was built
> directly instead. Nothing here claims "brag" was used.

## What it is
`src/SakhiFilm.tsx` — 10 scenes crossfaded with `@remotion/transitions` `fade`:

1. Cold open — "Every cycle has a rhythm." + expanding ring + ambient particles
2. Problem — "Most apps count days" (struck) vs "What changes is your pattern." + chart morph
3. Reveal — app name + 3D phone, slow camera push, real **Home** screenshot
4. Log in seconds — real **Log** screenshot + kinetic chips
5. Calendar — real **Calendar** screenshot + self-drawn phase grid + sweep
6. Insights — stat cards with count-up + drawn sparkline
7. **Cycle Echo** (the differentiator) — concentric echo rings + evidence lines
8. Privacy — shield draw + "On your device." + honest, on-device claims
9. Partner mode — two phones + pairing link + consent copy
10. End card — icon + "Sakhi · Public beta" + "Sideload the beta APK. No account. No cloud." + "Not medical advice"

## Honesty
No "zero data retention". No medical/diagnosis/guarantee language. No "store-ready"
framing — **public beta, sideload APK**. Claims match `docs/CLAIM_AUDIT.md`
(encrypted on-device DB, no account/cloud/ads, optional PIN + biometrics, no
analytics on health data, partner shares derived summary only, revocable).

## Assets
Real screenshots from `app/test/screenshots/*` + `assets/motion/design/app-icon-1024.png`.
Audio: synthesized ambient bed + the app's own `app/assets/sfx/sakhi-*.wav` on scene cuts.

## Build
```powershell
pwsh .\video\build.ps1
```
Output: `Sakhi-launch-film.mp4` at repo root.

## Reuses
Remotion + bundled Chromium + FFmpeg. `node_modules` is a junction to the local
OpenMontage `remotion-composer/node_modules` (no reinstall).
