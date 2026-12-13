// Build the directory Vercel serves. Only these public assets are shipped.
import { createHash } from 'node:crypto';
import { createReadStream } from 'node:fs';
import { cp, mkdir, readFile, rm, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { buildDocs, siteOrigin } from './build-docs.mjs';

const root = fileURLToPath(new URL('../', import.meta.url));
const web = join(root, 'web');
const releases = join(root, 'releases');
const apk = 'Sakhi-release-arm64.apk';

export async function buildPublic(out) {
  const manifest = await readFile(join(releases, apk + '.sha256'), 'utf8');
  const hash = createHash('sha256');
  for await (const chunk of createReadStream(join(releases, apk))) hash.update(chunk);
  const digest = hash.digest('hex');
  if (manifest.trim().toLowerCase() !== digest + '  ' + apk.toLowerCase()) {
    throw new Error('The arm64 APK does not match its SHA-256 manifest.');
  }

  // Limit cleanup to the known output directory. Test builds use a fresh
  // temporary directory and leave the local preview intact.
  if (out === join(root, 'public')) await rm(out, { recursive: true, force: true });
  await mkdir(out, { recursive: true });
  const [header, footer] = await Promise.all(['header', 'footer'].map(
    name => readFile(join(web, name + '.html'), 'utf8')
  ));
  for (const path of [
    'index.html', 'landing.html', 'apk.html', 'architecture.html', 'changelog.html',
    'robots.txt', 'sitemap.xml',
  ]) {
    const template = await readFile(join(web, path), 'utf8');
    await writeFile(join(out, path), template
      .replace('<!--site-header-->', path === 'index.html' ? header.replaceAll('index.html#', '#').replace('data-nav="solid"','data-nav="overlay"') : header)
      .replace('<!--site-footer-->', footer)
      .replaceAll('https://your-domain', siteOrigin()));
  }
  for (const path of [
    apk, apk + '.sha256',
  ]) {
    await cp(join(releases, path), join(out, path));
  }
  for (const path of [
    'site.css', 'nav.css', 'home.css', 'theme.js', 'tour.js',
    'sakhi-story.js', 'vendor/three.min.js',
    'assets/motion/design/app-icon-rounded.png', 'assets/motion/design/app-icon-1024.png',
  ]) {
    await cp(join(web, path), join(out, path), { recursive: true });
  }
  // Share the app's bundled artwork, open fonts and reviewed synthetic
  // screenshots. Never publish an entire app/ or test/ directory.
  await cp(join(root, 'app/assets/brand/sakhi.webp'), join(out, 'assets/sakhi.webp'));
  await cp(join(root, 'app/assets/fonts'), join(out, 'assets/fonts'), { recursive: true });
  const gallery = {
    home: 'home', log: 'log_period', partner: 'partner', learn: 'learn',
    calendar: 'calendar_seeded', insights: 'insights', echo: 'echo', settings: 'settings',
    hormones: 'hormones', welcome: 'onboarding',
  };
  await Promise.all(Object.entries(gallery).map(([name, fixture]) =>
    cp(join(root, 'app/test/screenshots', fixture + '.png'), join(out, 'assets/screens', name + '.png'))
  ));
  await buildDocs(join(out, 'docs-html'));
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const out = join(root, 'public');
  await buildPublic(out);
  console.log('Built public/ with a verified Android download.');
}
