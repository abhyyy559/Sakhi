// Rebuild the clean static output directory `public/` for Vercel.
// public/ contains ONLY website-safe assets + rendered docs + APK + sha.
import { readFile, writeFile, mkdir, readdir, copyFile, rm } from 'node:fs/promises';
import { existsSync } from 'node:fs';
import { join } from 'node:path';
import { execFileSync } from 'node:child_process';

const ROOT = process.cwd();
const OUT = join(ROOT, 'public');

async function copyRecursive(src, dest) {
  if (!existsSync(src)) return;
  await mkdir(dest, { recursive: true });
  for (const e of await readdir(src, { withFileTypes: true })) {
    const s = join(src, e.name); const d = join(dest, e.name);
    if (e.isDirectory()) await copyRecursive(s, d);
    else await copyFile(s, d);
  }
}

async function main() {
  // 1) render docs
  execFileSync(process.execPath, [join(ROOT, 'tools/build-docs.mjs')], { stdio: 'inherit' });

  await rm(OUT, { recursive: true, force: true });
  await mkdir(OUT, { recursive: true });

  const rootFiles = ['index.html','landing.html','apk.html','docs.html','architecture.html','research.html','changelog.html','site.css','theme.js','sakhi-story.js','robots.txt','sitemap.xml','Sakhi-launch-film.mp4','Sakhi-release-arm64.apk','Sakhi-release-arm64.apk.sha256'];
  for (const f of rootFiles) { if (existsSync(join(ROOT, f))) await copyFile(join(ROOT, f), join(OUT, f)); }

  await mkdir(join(OUT, 'assets/motion/design'), { recursive: true });
  await mkdir(join(OUT, 'assets/motion'), { recursive: true });
  await mkdir(join(OUT, 'vendor'), { recursive: true });

  const appIcon = join(ROOT, 'assets/motion/design/app-icon-1024.png');
  const endFrame = join(ROOT, 'assets/motion/end-frame-light.png');
  if (existsSync(appIcon)) await copyFile(appIcon, join(OUT, 'assets/motion/design/app-icon-1024.png'));
const roundedIcon = join(ROOT, 'assets/motion/design/app-icon-rounded.png');
if (existsSync(roundedIcon)) await copyFile(roundedIcon, join(OUT, 'assets/motion/design/app-icon-rounded.png'));
  if (existsSync(endFrame)) await copyFile(endFrame, join(OUT, 'assets/motion/end-frame-light.png'));
  await copyRecursive(join(ROOT, 'assets/screens'), join(OUT, 'assets/screens'));
  await copyRecursive(join(ROOT, 'docs-html'), join(OUT, 'docs-html'));
  for (const v of ['gsap.min.js','ScrollTrigger.min.js','three.min.js']) {
    const s = join(ROOT, 'vendor', v); if (existsSync(s)) await copyFile(s, join(OUT, 'vendor', v));
  }

  console.log('public/ rebuilt');
}

main().catch((e) => { console.error(e); process.exit(1); });
