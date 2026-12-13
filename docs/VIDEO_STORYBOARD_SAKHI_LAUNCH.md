# Sakhi SaaS launch video — storyboard proposal (for approval)

**Status: proposal only. No video has been rendered yet.** After you approve, I’ll produce it using the local **OpenMontage** installation (`openmontage` skill), reuse Sakhi’s real app assets/screens, add captions, verify durations/resolution/no-broken-frames, and hand back file paths. I can spend 2–3 hours per reference/output; here is everything I’d make and why.

## Hard product/honesty rules (cannot be relaxed)
- **Not medical.** No diagnosis, treatment, screening, guarantee, “accuracy”, “heals”, “safe for everyone”, or medical-device language.
- **Local-first.** No account, no cloud by default, no analytics, no ads; data stays on phone; **optional** partner sharing over local Wi-Fi is opt-in; not “zero data retention” claims.
- **Don’t copy reference claims.** The reference videos contain other products’ names, fictional metrics, fake testimonials, “scarily accurate”, “backed by”, fake revenue, fake users. **Do not reuse any of that for Sakhi.** No unverified metrics in the launch video.
- **Don’t claim store-ready / Google Play / iOS HealthKit / cloud sync / community / profile photo / widgets** unless separately verified. Android + iOS; own-site APK launch; partner local Wi-Fi only.
- **Fresh screenshots.** `assets/screens/echo.png` in this repo contains an older “Skip”/boot frame; current app has no intro Skip. Use rebuilt APK screenshots, not stale assets.
- **Dark + light.** Sakhi has true variable-swap dark mode; render at least one dark variant. Light mode is unchanged. Rose dot on the **i**, rounded icon.

## What I could use / found
- **Skills actually available:** `reverse-engineer-anything`, `openmontage`. **No `brag`, no `reanimate`, no `motion-graphics`, no `ytdlp` skill installed.** I used CLI **`python -m yt_dlp`** + **`ffmpeg/ffprobe`** + **Windows OCR** + **`faster-whisper`** directly.
- **Download + analysis evidence:** `yt-dlp` 2026.10.26 → mp4; `ffprobe`; extracted **every frame**; generated 1fps samples; `scdet` scene scores; `freezedetect`; `blackdetect`; OCR saved; **`faster-whisper` transcription**.
- **I cannot view images directly in this session** (model has no image input). My observations are **OCR + metadata + scene/motion stats + extracted frames**, not human-eye pixel judgement. Say what you want adjusted before I render.
- **Reference temp evidence** is in `C:\Users\home\AppData\Local\Temp\opencode\refvids\` (not committed). Each video has `frames/`, `sample1fps/`, `scdet.txt`, `scenes.txt`, `ocr.txt`, `audio.wav`.
- **Sakhi assets:** `app/assets/lottie`, `app/assets/sfx`, `app/assets/video`, `app/assets/screens`, `assets/motion`, `assets/screens`, `Sakhi-assets by claude/Sakhi-Everything`, `public/Sakhi-launch-film.mp4`, `assets/motion/design/app-icon-rounded.png`.

## Reference breakdown (observed; inference marked)
| Ref | Title / channel | Duration / tech | What’s on screen (OCR) | Hook / structure | Motion / cuts | Audio | Ending / CTA | Borrow for Sakhi | Do **not** copy |
|---|---|---|---|---|---|---|---|---|---|
| **SgmuplXU2iY** | “Best SaaS Product Launch Ad Video \| LangEase” / Zelios | 33.054s, 1920×1080, 30fps, 991 frames, audio | LangEase UI, library, audio/video/files, translation/dub/distribute, product name/URL | No hard-cut intro; starts inside UI; **no hard scene cuts >0.35**; continuous UI animation; final product + URL | `scdet` found **no hard cuts**; smooth UI motion; freeze/no-cut style | `faster-whisper` did **not** find clear VO; sounds music-like; no transcript retained | LangEase + langease.ai | Continuous UI reveal; calm app footage; end on product + website | LangEase branding; fake library content; any unverified claims |
| **MBoxjX_-hp8** | “SaaS Promo Video \| High-Impact Product Teaser” / Kris Zeljukina | 26.034s, 1920×1080, 25fps, 650 frames, audio | “Ready to launch something”, product/agency/story, “Show what matters”, “Boost your sales”, `$32,640`, “Convert faster”, testimonials, stats, “Backed by real results”, CTA | Fast kinetic teaser; short lines; metric flashes; social proof; CTA | scene changes ~1.84,2.8,5.88,7.84,10.88,18.84,21.24s; short ~1s cards; kinetic type; no clear transcript | No clear spoken VO found; music; on-screen text drives | “Let’s make it happen” + “Book a demo” | Fast 1s cards; strong hook; single accent color; reduced-motion fallback | `$32,640`, fake testimonials, fake revenue, agency claims, `565167K`, `237%`, `$143,235`, etc. |
| **wlzDkBG1G9U** | “ChatGPT - Codex \| AI SaaS Product Launch Video Ad” / Noflex Studio | 35.534s, 1920×1080, 30fps, 1065 frames, audio | Codex UI, “Meet Codex”, prompts, iOS app, fitness app, iPhone, image generation; **not** a Sakhi-style privacy claim | Real workflow: meet product → prompt → build → preview → edit → generate assets; no obvious hard cuts in `scdet`; many UI holds + zooms | scene changes ~9.63,12.07,13.4,15.27,19.8s; UI zooms; freeze holds; no hard cuts >threshold; `freezedetect` holds ~1.1–3.4s | No clear VO transcript found; music | (OCR didn’t capture clear CTA; don’t invent) | Real app screenshots; prompt→result flow; “privacy” not copied unless true | Other product names, GPT version, iPhone/iOS claims, fitness app, generated images, any “one-click” claim |
| **skbgLATU97k** | “AI SaaS Product Launch Video Ad \| Atlas” / Nishvisualz | 33.534s, 1920×1080, 30fps, 1005 frames, audio | “Planning a trip shouldn’t feel like work”, introducing **Atlas**, plan trip, AI, flights, stays, places, food, budget, CTA | Clear VO + kinetic text; product reveal; feature list; hero CTA; kinetic typography | scene changes ~6.67,13.83,17.0,21.17,23.5,25.5s; short freezes ~0.7/0.8s at ~5.57/30.93s; polished motion | **`faster-whisper` transcript present** (below); English VO + music | “Atlas. The smarter way to travel.” | Strong VO structure; one-feature-per-beat; honest feature list; final CTA | Fictional product name “Atlas”; travel claims; “best”/guarantee; booking/price claims |

### Reference 4 VO (observed, `faster-whisper`, `skbgLATU97k`, tiny/base tiny-quality)
```
[0.00-5.31] Planning a trip shouldn't feel like work, introducing.
[5.31-6.71] Atlas.
[6.71-9.11] Plan your entire trip with AI.
[9.11-11.11] Just tell Atlas where you're going,
[11.11-13.31] when you're traveling, and who's traveling.
[13.31-15.51] Then let Atlas handle the rest.
[15.51-17.11] It finds the best flights.
[17.11-19.61] Handpicks, the perfect stays.
[19.61-21.31] You'll actually love.
[21.31-23.61] Suggest the must visit places.
[23.61-25.51] Each one is worth the visit.
[25.51-27.31] And local food you can't miss.
[27.31-29.31] Keeps every expense within your budget.
[29.31-30.41] Atlas.
[30.41-32.41] The smarter way to travel.
```
*(“best”, “perfect”, “can't miss”, “worth” are **reference copy**, not claims to reuse for Sakhi.)*

### Reference OCR patterns worth learning (not claims to copy)
- `MBoxjX_-hp8`: kinetic short lines; one big proof stat; social proof; CTA. **Skip the fake proof.**
- `SgmuplXU2iY`: `Translate. Dub. Distribute.`; `All In One Platform`; final URL. **Use our real feature list.**
- `wlzDkBG1G9U`: real UI + prompt → result. **Use Sakhi real screens, no fake AI output.**
- `skbgLATU97k`: privacy-in-spirit hook; feature beats; “smarter way” style ending. **Use truthful private/local hook; no guarantee.**

---

# Sakhi launch video proposal

## Product promise (true in this repo)
**Sakhi** — private, on-device period tracker. “Your cycle. On your phone. Nobody else’s.” No account, no cloud by default, no analytics, no ads. On-device predictions are **typical-pattern, not medical**; future dates can be check-ins; period start today/past; no guarantee. Optional **Partner** = supporter connects + views only what tracker shares, local Wi-Fi, not internet. **Not Google Play; own-site APK; not store-ready.** Android + iOS app; live site `https://sakhii54.vercel.app`; `Sakhi-release-arm64.apk` on site; universal APK for QA; SHA-256 published. 

## Core features to show (all real; don’t overclaim)
1. **Onboarding**: no Skip; single startup logo animation; role + (non-routing) identity + privacy + reminders + last period start + optional age range. *(Currently 5 pages; role/gender logic still being polished — don’t claim final.)*
2. **Home**: cycle day (today Nov 30 + Nov 20 start → **Day 11**); phase; fertile window; next period estimate; “typical pattern, not measured”; no medical advice.
3. **Calendar**: month view; selected day; phase; log; **future day = check-in only**; no period start in future; dynamic **HormoneCycleChart** (typical 28-day hormone pattern, not measured; estrogen/progesterone/LH/FSH/testosterone; role lines; irritability multifactorial; not diagnosis).
4. **Log**: mood, energy, sleep, symptoms, notes; **future dates loggable**; flow/period start separate; no silent cycle reset.
5. **Insights**: deterministic local insights with evidence + confidence; honest not-medical; **no unverified metrics**; PDF export `sakhi-cycle-summary-YYYYMMDD.pdf` (works in code; *not re-verified in video pass*); Cycle Echo; supplies. 
6. **Health Connect** (Android): read-only steps/sleep/hydration/exercise; **context only**; never changes cycle/insights; nothing written back/uploaded; disconnect deletes; **not medical**.
7. **Partner**: supporter connects + views only; tracker grants sharing; local Wi-Fi; not synced unless synced; **no raw logs/symptoms shared**; “Stop sharing”; “Quick exit”. 
8. **Privacy/lock**: on-device encrypted DB; app lock; PIN; biometric explicit tap only; no auto-biometric; discreet notifications; no analytics; no ads.
9. **Appearance**: light + true dark; system/light/dark; readable contrast; rounded icon; `Sakhı` wordmark with rose dot on i.
10. **Not medical / transparency**: local mode default; no diagnosis; no guarantee; sources honest; no community/cloud yet.

## Visual direction
- **Tone**: calm, intimate, private, precise, warm; not hype, not “miracle”, not medical.
- **Color**: warm light `#FDF7F4` + dark `#151310`; surfaces `#FFFFFF`/`#1E1B17`; ink `#241318`/`#F5F1EB`; muted `#6E5660`/`#BBB2A8`; rose `#BE185D` / `#C97B84`; accent-on-dark `#E9A7B3`; phase colors (menstrual rose, follicular green, ovulatory peach, luteal lavender); **no invisible text / no white cards in dark**; contrast ≥ AA target.
- **Type**: `Fraunces` display + `Inter` body (website); app Georgia serif + system sans; no unlicensed fonts; **`Sakhı`** wordmark with rose dot on i.
- **Icon**: rounded squircle `app-icon-rounded.png`; no sharp edges; app launcher adaptive icon.
- **Motion**: slow, subtle, eased; **not medical urgency**; no fast flashing; reduced-motion variant; captions always; no motion-only meaning.
- **Safe areas**: phone frames padded; text never clipped; wordmark not overlapping nav.

## Master storyboard — 60-second “Sakhi, privately.” (proposed)
*Render 16:9 1920×1080 + 9:16 1080×1920 + 1:1 variants; captions; no audio dependency. A 30s cut can drop scenes 4/8/9.*

| # | Time | Visual / motion graphics | On-screen text (draft) | VO (draft, honest) | Assets | Sound / transition | Source ref |
|---|---|---|---|---|---|---|---|
| 1 | 0:00–0:03 | Black/soft cream; **single one-shot Sakhi logo ring animation**; rounded icon; wordmark `Sakhı` with rose dot on i; no Skip; no second loader | **Sakhi** | “Your cycle. On your phone. Nobody else’s.” | `SakhiLoadingLogo`, `sakhi-logo-reveal`, `app-icon-rounded.png`, `sakhi-all-set` | one `sakhi-bloom`/`chime`; fade | `wlzDkBG1G9U` calm reveal; our brand |
| 2 | 0:03–0:07 | Hero kinetic line; no cloud; no account; no analytics; no ads | **Private by design.** No account. No cloud by default. No analytics. No ads. | “A private cycle companion. Local mode is the default.” | website hero; privacy band | `sakhi-privacy-lock` Lottie; `sakhi-lock-click` | `skbgLATU97k` hook + `MBoxjX_-hp8` kinetic; **not “zero retention”** |
| 3 | 0:07–0:12 | Real **Home** screen; cycle ring animates to **Day 11**; phase; fertile; next-period; cream/dark variants | **Day 11. Follicular.** Typical pattern, not measured. | “See your day, phase, fertile window and next-period estimate — not a medical result.” | `assets/screens/home.png` (rebuild fresh) | `sakhi-tick`; slide in | `SgmuplXU2iY` real UI; `wlzDkBG1G9U` app reveal |
| 4 | 0:12–0:18 | Real **Calendar**; selected day; phase; future-day check-in note; **HormoneCycleChart** reveal; curves + day marker + role cards; irritability callout | **Your cycle. Your hormones.** Typical pattern, not measured. No hormone test. | “Calendar keeps your day, log and a textbook-style hormone view. Future days are check-ins, not period starts.” | `calendar`, `hormones`, `HormoneCycleChart`, phase Lottie | `sakhi-ink-bloom`; `sakhi-tick` | `wlzDkBG1G9U` UI zoom; `MBoxjX_-hp8` feature beat; **honest copy** |
| 5 | 0:18–0:24 | Real **Log**; select mood/sleep/symptoms/notes; save; reward `sakhi-log-saved`; **no fake data**; **no cycle reset** | **Log gently.** Save mood, symptoms, sleep, notes. Future days can be logged. | “Log what you notice. Future-dated check-ins stay check-ins. No cloud, no ads.” | `log.png`, `sakhi-log-saved`, `sakhi-tear`, `sakhi-tap` | `sakhi-thud`; stamp/page-tear | `MBoxjX_-hp8` “show what matters”; `wlzDkBG1G9U` workflow; **not clinical** |
| 6 | 0:24–0:30 | Real **Insights**; deterministic local insights; evidence + confidence + not-medical; hormone note; Cycle Echo; no unverified metrics | **Your patterns. Your evidence.** Not a diagnosis. | “Insights are computed on-device from what you log. No medical claims, no made-up numbers.” | `insights.png`, `echo.png`, hormone chart | `sakhi-ding`; reveal | `skbgLATU97k` feature list; `MBoxjX_-hp8` no fake stats |
| 7 | 0:30–0:35 | **Privacy recall** + optional **Health Connect** transparency; read-only context; nothing written back/uploaded; disconnect deletes | **Still on your phone.** Health Connect is read-only context. Disconnect deletes imports. | “Nothing is sold. Nothing is uploaded by default. Health Connect, if you opt in, is read-only context.” | privacy band; Health Connect; `sakhi-privacy-lock` | `sakhi-lock-click` | `skbgLATU97k` truthful; `SgmuplXU2iY` no cloud |
| 8 | 0:35–0:41 | Real **Partner**; sharing off; tracker grants; supporter connects+views; local Wi-Fi; stop sharing; not synced until synced; no raw logs | **Partner sharing is opt-in.** Supporter sees only what you share. Stop anytime. | “Optional partner mode isn’t internet sharing. A supporter connects and views only what you choose, on your Wi-Fi.” | `partner.png`, mirror preview, `sakhi-bell-ring` | `sakhi-pop`; `sakhi-lock-click` | `wlzDkBG1G9U` UI; **not medical; no cloud** |
| 9 | 0:41–0:46 | Real **Settings**; appearance System/Light/Dark; role Switch; app lock; discreet; not medical; version | **You stay in control.** Light + dark. Switch role. Lock. Discreet. | “Choose your theme, role, app lock and discreet notifications.” | `settings.png`, `SakhiPrimaryButton`, phase colors | `sakhi-tick`; `sakhi-bloom` | our app; `MBoxjX_-hp8` clean UI |
| 10 | 0:46–0:52 | **Honest footer**: not medical; local; not store-ready; no guarantee; source; website; APK | **Not medical. No diagnosis. No guarantee.** Local by default. Not Google Play. | “Sakhi is not a medical device. It’s a private tracker, not a substitute for professional care.” | CLAIM_AUDIT; not-medical footer; honesty pills | silence; `sakhi-drop` | **honesty first** |
| 11 | 0:52–0:58 | CTA; website + APK + SHA; single CTA; reduced-motion; captions | **Try Sakhi.** https://sakhii54.vercel.app · APK + SHA-256 · Not medical. | “Try Sakhi on your phone. Everything stays local by default.” | `SakhiPrimaryButton`, `Sakhi-release-arm64.apk`, `.sha256`, `public/apk.html` | `sakhi-chime`; `sakhi-bloom` | `skbgLATU97k` ending; `MBoxjX_-hp8` CTA; **no store claim** |
| 12 | 0:58–1:00 | end card hold; logo; no text spam; caption off not required | **Sakhi · private by default · not medical** | (silence) | `sakhi-splash`, rounded icon | silence | `SgmuplXU2iY` final hold |

## Shorter cuts (derived from master; not separate storyboards yet)
- **15s social:** 1 hook + 1 real Home + 1 Log + 1 Privacy + 1 CTA. No fake metrics. 9:16 + captions.
- **30s launch teaser:** master scenes 1,2,3,4/5,7,8,11 (+ honesty line). 16:9 + 9:16 + captions.
- **60s launch explainer:** master 60s. 
- **Website hero/embed shorter:** 8s loop (logo + one feature + no-cloud). No sound. 
- **Vertical/social + square + dark variants.**
- **Silent + captioned + reduced-motion** versions.

## Motion-design spec (to match references but stay honest)
- **Timing:** 24–30fps final; 60fps source where possible; 1s kinetic cards; ~0.25s `ease-out` for in; ~0.35s cross-dissolve/slide; hold ~1.2s per key claim; ~0.8s final hold; **no flashing >3Hz**; reduced-motion variant.
- **Kinetic typography:** per-word/line reveal; rose underline; **no overwhelming all-caps**; captions synced; no claims added in captions; safe area; `Sakhı` wordmark not clipped.
- **UI motion:** phone frame slide-in; cycle ring sweep; `sakhi-page-tear`; `sakhi-log-saved`; `sakhi-privacy-lock`; `sakhi-all-set`; phase Lottie; **no fake data**; real UI states (loading/empty/error honest).
- **Camera/3D:** subtle tilt + push-in (like refs); no aggressive; no stock people; no medical imagery implying diagnosis; no real user data.
- **Transitions:** short cross-dissolve; `sakhi-ink-bloom`; `sakhi-tear`; match hard-cut energy of `MBoxjX_-hp8` but **slower for Sakhi**; no VHS/glitch/adult/medical.
- **Sound:** optional; bundled `app/assets/sfx` (`tap`,`tick`,`pop`,`drop`,`tear`,`thud`,`ding`,`chime`,`bloom`,`lock-click`); `sakhi-*.wav`; **no copyrighted reference audio**; music licensed/cleared; captions; no audio-only info; silent variant.
- **Accessibility:** captions; readable contrast; reduced motion; `alt`; no epilepsy triggers; no reliance on color; safe title area.

## Script / VO (draft; needs your approval + no unverified claims)
```
0:00  Sakhi. Your cycle. On your phone. Nobody else’s.
0:03  Private by design. No account. No cloud by default. No analytics. No ads.
0:07  See your day, phase, fertile window and next-period estimate — typical pattern, not medical.
0:12  Calendar keeps your day, your log, and a textbook-style hormone view. Future days are check-ins, not period starts.
0:18  Log mood, symptoms, sleep, notes. Future-dated check-ins stay check-ins.
0:24  Insights are computed on-device from what you log. No diagnosis. No made-up numbers.
0:30  Nothing is sold. Nothing is uploaded by default. Health Connect, if you opt in, is read-only context. Disconnect deletes imports.
0:35  Optional partner mode isn’t internet sharing. A supporter connects and views only what you choose, on your Wi-Fi. Stop anytime.
0:41  Choose light or dark. Switch role. App lock. Discreet notifications.
0:46  Sakhi is not a medical device. No diagnosis. No guarantee. Local by default. Not Google Play.
0:52  Try Sakhi. https://sakhii54.vercel.app. APK + SHA-256. Not medical.
```
*No speech in reference `MBoxjX_-hp8` / `wlzDkBG1G9U` was reliably transcribed; VO above is **new Sakhi copy**, not copied.*

## Asset checklist (real)
- `app/lib/core/branding/sakhi_wordmark.dart`, `app/lib/core/branding/loading_logo.dart`, `assets/motion/design/app-icon-rounded.png`, `app/android/app/src/main/res/mipmap-*`, `app/assets/video`, `public/Sakhi-launch-film.mp4`, `assets/motion/sakhi-logo-reveal-*`, `assets/motion/png-sequence-*`.
- `app/assets/lottie/*`, `app/assets/sfx/*`, `app/assets/screens/*`, `assets/screens/*`, `Sakhi-assets by claude/Sakhi-Everything/1-designs`, `.../2-motion`, `.../3-sfx`, `.../4-flutter-code`.
- **Rebuild fresh screenshots** from current app (don’t use stale `echo.png` with Skip). 
- **Not-medical / privacy copy** from `docs/CLAIM_AUDIT.md`, `docs/PRIVACY_ARCHITECTURE.md`, `docs/FEATURE_MODULES.md`, app `_NotMedicalFooter`.
- Website `https://sakhii54.vercel.app`, `/apk`, `Sakhi-release-arm64.apk`, `.sha256`, source `https://github.com/abhiramkudikala/Sakhi`. **`GitHub releases` link on `/apk` — verify before using.**

## What I’d do after your approval (then 2–3 hours)
1. Confirm choices: **60s master vs 30s vs 15s**, **VO vs silent**, **light vs dark**, **use my VO script vs yours**, **which features to cut**, **music style**, **any extra references**. 
2. Use **`openmontage`** (local) + `reverse-engineer-anything` evidence + real Sakhi assets; render `openmontage` output; **not `brag`** (not installed).
3. Render **16:9 + 9:16 (+1:1)**, **captions/subtitles**, **dark + light**, **silent + sound + reduced-motion**. 
4. Verify: duration, fps, resolution, no broken frames (`ffmpeg`/`ffprobe` + `freezedetect`/`blackdetect` + frame-diff + OCR), no clipped text, no stale Skip asset, no unverified claims, no other product branding, honest not-medical line, correct SHA/URL, file size. 
5. Deliver files + **storyboard + motion spec + asset list + verification notes**; **not claim I watched pixels if I can’t view images**; mark anything unverified.

## Approval questions (pick)
1. **Length/output?** `60s master` (Recommended) vs `30s teaser` vs `15s social` vs all three.
2. **VO?** my honest draft vs silent/captioned vs your script.
3. **Theme?** light + dark variant (Recommended) vs one.
4. **CTA?** website + APK vs website only; correct `GitHub releases` handling.
5. **Anything to cut?** e.g. Health Connect, Partner, hormones, PDF export, insights.
6. **Reference emphasis?** kinetic type (`MBoxjX_-hp8`), continuous UI (`SgmuplXU2iY`), real workflow (`wlzDkBG1G9U`), VO structure (`skbgLATU97k`).
