# Sakhi launch film

Professional SaaS-style product film, ~53s, 1920x1080 @ 30fps, **Remotion 4** (frame-accurate React) + **FFmpeg**.

> The requested **"brag" skill is not installed** in this environment (not in the
> skill list, not under `global-skills`, no matching tool). This film was built
> directly. Nothing here claims "brag" was used.

## Narrative structure (user-requested arc)
1. **Problem statement** — women's health is tracked too little, understood too late; what we're looking for
2. **Real numbers (sourced)** — see below
3. **Solution** — better tracking → better understanding → you in control
4. **Proposed solution** — we propose Sakhi (public-beta, on-device, private)
5. **Our project** — feature walkthrough on **3D** screens
6. Daily log · Calendar phases · Insights · **Cycle Echo** (differentiator) · Privacy · Partner mode
7. **End card**

## Motion / production
- Real **3D phone** (`Phone3D`): CSS `perspective` + `preserve-3d` + 3D box faces (front/back/side/bottom), slow **orbit**, gentle **float**, contact shadow, **in-screen sheen sweep**, scan line, **tap ripple**, parallax.
- Kinetic typography (per-word spring + blur + rise, masked reveals, accent), **count-up** stats, drawn sparkline, drawn shield, concentric echo rings + radar sweep, staggered reveals, premium easing, slow camera push.
- Crossfades (`@remotion/transitions` `fade`), **film grain** + **vignette**.
- Real app screenshots (`app/test/screenshots/*`, emulator-seeded shots) + `app-icon-1024.png`. App palette; **true-black**.
- **Sound:** custom-synthesized **whoosh / riser / impact / pop / sparkle / chime / lock / click** (`sfxgen.mjs`, pure Node PCM) + richer ambient tech bed, aligned to every scene cut & stat reveal (`audio.mjs`). No stock SFX/music. (Can't verify by ear here; verified non-silent + no clipping.)

## Real, sourced statistics (shown on screen + sources)
Women's-health general stats in the problem framing — **not a claim about Sakhi**:
- **Dysmenorrhea ~71%** pooled worldwide (meta-analysis 336 studies/70 countries); many never seek treatment; seen as "normal" — IARC NICE + *Pain* 2025.
- **Breast cancer, women, 2022:** ~**2.3M** new cases (most common cancer in women); ~**666K** deaths; **leading cause of cancer death in women** — IARC GLOBOCAN 2022 / WHO.
- **1 in 20** women diagnosed in a lifetime — IARC Feb 2025.
- **Inequity:** lower-HDI **33.8%** of deaths vs **20.2%** of cases; gaps in access to info & care — IARC.
- **Period poverty:** ~**500M** of ~**800M** people who menstruate; **1 in 3** miss work/school/events.

## Honesty (hard lines kept)
No "zero data retention". No medical/diagnosis/guarantee language. No "store-ready". **Public beta · sideload APK · not medical advice · not a diagnostic tool · not a store release.** Sakhi can't prevent/diagnose/treat disease; it can close the data gap with honest, private on-device tracking. Sakhi-specific claims match `docs/CLAIM_AUDIT.md`.

## Build
```powershell
pwsh .\video\build.ps1
```
Output `Sakhi-launch-film.mp4`. `node_modules` = junction to local OpenMontage `remotion-composer/node_modules`.
