// Build a rendered, multi-page static docs site from Markdown.
// Not raw .md links: every Markdown file becomes a real HTML page in a shared
// template, with rewritten .md->.html links, title, meta, canonical, a nav,
// honest not-medical footer, and Mermaid support for architecture diagrams.
// Run: npm run build-docs   (output: docs-html/, committed for static hosting)

import { marked } from 'marked';
import { readFile, writeFile, mkdir, readdir, copyFile } from 'node:fs/promises';
import { existsSync } from 'node:fs';
import { join, basename, dirname, relative, extname } from 'node:path';

const ROOT = process.cwd();
const OUT = join(ROOT, 'docs-html');
const BASE = (process.env.DOCS_BASE || '').replace(/\/+$/, ''); // e.g. https://your-domain
const SITE = (process.env.SITE_URL || 'https://your-domain').replace(/\/+$/, '');

const SOURCES = [
  { dir: 'docs', out: 'docs' },
  { dir: 'research', out: 'research' },
  { file: 'README.md', out: '', name: 'README' },
];

async function walk(dir) {
  const entries = await readdir(dir, { withFileTypes: true });
  const files = [];
  for (const e of entries) {
    const p = join(dir, e.name);
    if (e.isDirectory()) files.push(...(await walk(p)));
    else if (e.name.toLowerCase().endsWith('.md')) files.push(p);
  }
  return files;
}

function slugify(p) {
  return p.replace(/\\/g, '/').replace(/\.md$/i, '');
}

// Rewrite relative .md links to .html; leave external/anchor links alone.
function rewriteLinks(md) {
  return md.replace(/\]\(([^)\s]+?)(\s+"[^"]*")?\)/g, (m, target, title) => {
    if (/^(https?:|mailto:|#|tel:)/i.test(target)) return m;
    if (!/\.md(#.*)?$/i.test(target)) return m;
    const [path, hash = ''] = target.split('#');
    return `](${path.replace(/\.md$/i, '.html')}${hash ? '#' + hash : ''}${title || ''})`;
  });
}

function titleOf(md, fallback) {
  const m = md.match(/^\s*#\s+(.+?)\s*$/m);
  return (m ? m[1] : fallback).replace(/[*_`]/g, '').trim();
}

function excerpt(md) {
  const text = md
    .replace(/```[\s\S]*?```/g, ' ')
    .replace(/^\s*#.*$/gm, ' ')
    .replace(/[#>*_`\[\]()!|-]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
  return text.slice(0, 158);
}

function page({ title, body, canonical, description, crumb, up }) {
  const root = up + '../'; // from docs-html/<sub> back to repo root
  const desc = (description || 'Sakhi documentation').replace(/"/g, '&quot;').slice(0, 160);
  const jsonLd = JSON.stringify({
    '@context': 'https://schema.org',
    '@type': 'TechArticle',
    headline: title,
    description: desc,
    isPartOf: { '@type': 'WebSite', name: 'Sakhi', url: SITE },
    publisher: { '@type': 'Organization', name: 'Sakhi (working title)' },
  });
  return `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8" />
<meta name="viewport" content="width=device-width, initial-scale=1.0" />
<title>${escapeHtml(title)} · Sakhi docs</title>
<meta name="description" content="${escapeHtml(desc)}" />
<link rel="canonical" href="${canonical}" />
<meta property="og:title" content="${escapeHtml(title)} · Sakhi docs" />
<meta property="og:description" content="${escapeHtml(desc)}" />
<meta property="og:type" content="article" />
<meta property="og:url" content="${canonical}" />
<meta name="twitter:card" content="summary" />
<meta name="robots" content="index,follow" />
<link rel="stylesheet" href="${up}site.css" />
<script type="application/ld+json">${jsonLd}</script>
<style>
.doc{max-width:760px;margin:0 auto;padding:clamp(24px,5vw,56px) clamp(18px,4vw,28px) 80px}
.doc h1{font-size:clamp(30px,4.5vw,44px);margin:.2em 0 .5em}
.doc h2{margin-top:1.8em;font-size:clamp(22px,3vw,30px)}
.doc h3{margin-top:1.4em}
.doc p,.doc li{color:var(--muted);font-size:16px}
.doc a{color:var(--wine);text-decoration:none;border-bottom:1px solid var(--line)}
.doc a:hover{color:var(--ink)}
.doc table{border-collapse:collapse;width:100%;margin-top:16px;font-size:13.5px;display:block;overflow-x:auto}
.doc th,.doc td{border:1px solid var(--line);padding:8px 10px;text-align:left;vertical-align:top}
.doc th{background:var(--paper-2);color:var(--ink)}
.doc pre{background:#1a0f14;color:#f6e9ee;border-radius:12px;padding:16px;overflow-x:auto;font-size:13px;margin-top:14px}
.doc code{font-family:ui-monospace,Menlo,Consolas,monospace;font-size:.9em}
.doc :not(pre)>code{background:var(--paper-2);padding:1px 5px;border-radius:6px;color:var(--ink)}
.doc blockquote{border-left:3px solid var(--rose);margin:14px 0;padding:4px 14px;color:var(--muted)}
.doc hr{border:0;border-top:1px solid var(--line);margin:26px 0}
.doc img{border-radius:12px;margin:14px 0;border:1px solid var(--line)}
.doc .mermaid{background:var(--paper-2);border-radius:12px;padding:16px;margin-top:14px;text-align:center}
.doc-crumb{font-size:12px;color:var(--muted);margin-bottom:8px}
.doc-note{margin-top:36px;padding:14px 16px;border:1px solid var(--line);border-radius:12px;background:var(--paper-2);font-size:12.5px;color:var(--muted)}
</style>
</head>
<body>
<a class="skip" href="#main">Skip to content</a>
<header class="nav"><a class="logo" href="${up}index.html">sakhi</a><nav aria-label="Main"><ul class="nav-links">
<li><a href="${up}index.html">Home</a></li><li><a href="${up}apk.html">Get the beta</a></li><li><a href="${up}docs.html">Docs</a></li><li><a href="${up}research.html">Research</a></li></ul></nav></header>
<main id="main">
<p class="doc-crumb" style="max-width:760px;margin:0 auto;padding:18px clamp(18px,4vw,28px) 0"><a href="${up}docs.html">Docs</a>${crumb ? ' / ' + escapeHtml(crumb) : ''}</p>
<article class="doc">
${body}
<div class="doc-note"><b>Not medical.</b> Sakhi is not a medical device; no diagnosis, treatment, screening, or guarantee. Research and docs are sourced, honest, and not proof of efficacy. Local-first; no cloud by default. <a href="${up}docs.html">All docs</a> · <a href="https://github.com/abhyyy559/Sakhi" target="_blank" rel="noopener">Source</a></div>
</article>
</main>
<footer class="wrap"><span>Sakhi · working title · MIT · Android + iOS</span><span><a href="${up}index.html">Home</a> · <a href="${up}docs.html">Docs</a> · <a href="${up}research.html">Research</a></span></footer>
<script src="https://cdn.jsdelivr.net/npm/mermaid@10/dist/mermaid.min.js"></script>
<script>try{mermaid.initialize({startOnLoad:true,theme:'neutral',securityLevel:'strict'});}catch(e){}</script>
</body>
</html>`;
}

function escapeHtml(s) {
  return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
}

// Mermaid blocks: marked outputs <pre><code class="language-mermaid">...
function enableMermaid(html) {
  return html.replace(/<pre><code class="language-mermaid">([\s\S]*?)<\/code><\/pre>/g,
    (m, code) => `<pre class="mermaid">${code.replace(/&amp;/g, '&').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"')}</pre>`);
}

const sitemap = [];

async function emit(mdPath, outRel, up) {
  let md = await readFile(mdPath, 'utf8');
  // strip a leading HTML comment if present
  md = md.replace(/^\s*<!--[\s\S]*?-->\s*/, '');
  const title = titleOf(md, basename(mdPath, '.md'));
  const html = enableMermaid(marked.parse(rewriteLinks(md), { async: false }));
  const destDir = join(OUT, dirname(outRel));
  await mkdir(destDir, { recursive: true });
  const outFile = join(OUT, outRel + '.html');
  const canonical = `${SITE}/docs-html/${outRel.replace(/\\/g, '/')}.html`;
  await writeFile(outFile, page({
    title,
    body: html,
    canonical,
    description: excerpt(md),
    crumb: title,
    up,
  }));
  sitemap.push(canonical);
}

async function copyAssets(srcDir, outDir) {
  if (!existsSync(srcDir)) return;
  const entries = await readdir(srcDir, { withFileTypes: true });
  await mkdir(outDir, { recursive: true });
  for (const e of entries) {
    const s = join(srcDir, e.name);
    const d = join(outDir, e.name);
    if (e.isDirectory()) await copyAssets(s, d);
    else if (!e.name.toLowerCase().endsWith('.md')) await copyFile(s, d);
  }
}

// shared stylesheet into output root
async function main() {
  await mkdir(OUT, { recursive: true });
  if (existsSync(join(ROOT, 'site.css'))) await copyFile(join(ROOT, 'site.css'), join(OUT, 'site.css'));

  for (const src of SOURCES) {
    if (src.file) {
      const mdPath = join(ROOT, src.file);
      if (existsSync(mdPath)) await emit(mdPath, join(src.out, src.name), '../'.repeat(1));
      continue;
    }
    const dir = join(ROOT, src.dir);
    if (!existsSync(dir)) continue;
    const files = await walk(dir);
    for (const f of files) {
      const rel = relative(dir, f);
      const outRel = join(src.out, slugify(rel));
      const depth = outRel.split(/[\\/]/).length; // segments
      const up = '../'.repeat(depth);
      await emit(f, outRel, up);
    }
    await copyAssets(dir, join(OUT, src.out));
  }

  // sitemap
  const urls = sitemap.sort().map((u) => `  <url><loc>${u}</loc></url>`).join('\n');
  await writeFile(join(OUT, 'sitemap.xml'),
    `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${urls}\n</urlset>\n`);
  console.log(`docs-html built: ${sitemap.length} pages`);
}

main().catch((e) => { console.error(e); process.exit(1); });
