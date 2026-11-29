# Deploy on Vercel (not deployed here)

Honest status. We have **not** deployed, created a Vercel account/project, or
set any domain. You will change the domain. No secrets are in repo; none should
be added in chat.

## What this repo ships

A **static, multi-page site** at repo root (not a single-page app, not a server):

- `index.html` (home; `landing.html` redirects here)
- `apk.html` — separate, conscious APK download page (limited access, version,
  SHA-256, features + next-version, not Play, not medical, responsive)
- `docs.html`, `architecture.html`, `research.html`, `changelog.html`
- `site.css`; `vercel.json`
- content also lives as Markdown in `docs/`, `research/`; APK at repo root
  `Sakhi-release-arm64.apk` (gitignored; **upload it as a static asset** on
  Vercel or link a GitHub Release; not committed)

**Platforms: Android + iOS app; the website itself is static HTML/CSS.**

## Deploy via Vercel CLI (human runs this; needs your Vercel login)

```sh
npm i -g vercel@latest        # or use npx vercel
vercel login                  # opens browser; you authenticate
cd <repo-root>
vercel                        # preview deploy
vercel --prod                 # production deploy
# re-deploy after rebuilding + uploading Sakhi-release-arm64.apk
```

- **No build step.** Static files served as-is. `cleanUrls` on.
- **No environment variables required** for a purely static site. Do not paste
  any secret into chat or commit `.env`. `docs/CLOUD_SETUP.md` lists what a
  future cloud mode would need (kept in Vercel env / secret manager).
- **Custom domain (you will change it):** `vercel domains add <your-domain>`
  (or Vercel dashboard → Domains), then set the registrar CNAME/A per Vercel
  instructions; add TLS (managed). No domain is hard-coded in the site, but
  fix any absolute links (e.g. GitHub) if you fork. Update `docs/CLOUD_SETUP.md`
  honesty if you later add a cloud backend.

## Version tracking

App version in `app/pubspec.yaml` (`0.1.0+1`); commit recorded on `apk.html`
(`5cfc369`); SHA-256 in `Sakhi-release-arm64.apk.sha256`, `apk.html`, home.
Mirror releases on GitHub + `changelog.html`. Rebuilding the app → re-upload
APK → redeploy → **update landing + download page together** (don't claim a
version you didn't build/test). Nothing claims Play/store approval.

## Not done / blocked

No Vercel account, no production deploy, no domain, no secrets provisioned, no
CI auto-deploy (see `docs/CLOUD_SETUP.md`, `.github/`). No server-side AI or
cloud backend is part of this static site. Partner mode is **not** part of the
site's claims and is not internet-enabled (see `docs/PARTNER_MODE.md`).
