import assert from 'node:assert/strict';
import { mkdtemp, readFile, readdir, rm, stat } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { buildPublic } from './build-public.mjs';

test('the published site contains the beta package and every linked local file', async (t) => {
  const dest = await mkdtemp(join(tmpdir(), 'sakhi-public-'));
  t.after(() => rm(dest, { recursive: true, force: true }));
  await buildPublic(dest);
  const all = new Set((await readdir(dest, { recursive: true })).map(p => p.replaceAll('\\', '/')));
  const pages = [...all].filter(path => path.endsWith('.html'));
  assert.ok(pages.includes('docs-html/README.html'));
  assert.ok((await stat(join(dest, 'Sakhi-release-arm64.apk'))).size > 0);
  const sources = new Map(await Promise.all(pages.map(async path => [
    path, await readFile(join(dest, path), 'utf8'),
  ])));
  for (const [path, html] of sources) {
    const tags = html.replace(/<script\b[^>]*>[\s\S]*?<\/script>/gi, tag => tag.split('>')[0] + '>');
    for (const match of tags.matchAll(/\b(?:href|src|poster)="([^"]+)"/g)) {
      const link = new URL(match[1], 'https://site.invalid/' + path);
      if (link.origin !== 'https://site.invalid') continue;
      const target = decodeURIComponent(link.pathname.slice(1)) || 'index.html';
      assert.ok(all.has(target), path + ' links to missing ' + target);
      if (link.hash && sources.has(target)) {
        const id = decodeURIComponent(link.hash.slice(1));
        assert.ok(sources.get(target).includes('id="' + id + '"'),
          path + ' links to missing section ' + target + link.hash);
      }
    }
  }
  const download = await readFile(join(dest, 'apk.html'), 'utf8');
  assert.match(download, /href="Sakhi-release-arm64\.apk"/);
  assert.match(download, /href="Sakhi-release-arm64\.apk\.sha256"/);
  const home = await readFile(join(dest, 'index.html'), 'utf8');
  const sitemap = await readFile(join(dest, 'sitemap.xml'), 'utf8');
  assert.doesNotMatch(home + sitemap, /https:\/\/your-domain/);
});
