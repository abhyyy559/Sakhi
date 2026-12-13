# Static site and Android beta download

The files under `web/`, Markdown, bundled app fonts, approved screenshot fixtures and existing arm64 APK
are the inputs. Vercel runs `npm run vercel-build` and serves `public/`.
The build renders the documentation and verifies the APK against
`Sakhi-release-arm64.apk.sha256` before copying the download. The
downloaded APK is a previously built binary. Merging source changes does
not replace it.

## Preview locally

Use Node.js 22 or later from the repository root.

```sh
npm ci
npm test
npm run vercel-build
python3 -m http.server 8000 --directory public
```

Open `http://localhost:8000`. The download page links both the APK and its
checksum. The site test builds into a temporary directory and checks the
links in the public pages and rendered documentation. Use `npm run test:browser` after installing Chromium with `npx playwright install chromium` or setting `CHROME_PATH`.

## Vercel settings

Use the repository root as the project directory and the settings in
`vercel.json`. For a custom canonical origin, set `SITE_URL` to the full
HTTPS origin. Otherwise the builder uses the Vercel production hostname,
the preview hostname, or localhost for local builds.

## Publishing another Android build

Build and verify a signed APK, update the APK and checksum in `releases/` together,
and update the version and release notes on the download page. The public
build fails if the APK is missing or the checksum differs. The static site
needs no access to signing keys or any user's health data.
