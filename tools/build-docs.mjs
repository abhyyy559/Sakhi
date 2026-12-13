// Build a rendered, multi-page, sidebar docs app from Markdown.
// Layout: LEFT sidebar listing every document, RIGHT rendered preview.
// Not raw .md. Mermaid for architecture diagrams. SEO per page.
// Run: npm run build-docs  (local preview in docs-html/)

import { marked, Renderer } from 'marked';
import { readFile, writeFile, mkdir, readdir, copyFile } from 'node:fs/promises';
import { existsSync } from 'node:fs';
import { join, basename, dirname, relative } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = fileURLToPath(new URL('../', import.meta.url));
export function siteOrigin() {
  const host = process.env.VERCEL_PROJECT_PRODUCTION_URL || process.env.VERCEL_URL;
  const url = new URL(process.env.SITE_URL || (host ? 'https://' + host : 'http://localhost:8000'));
  if (!['https:', 'http:'].includes(url.protocol) || url.username || url.password) {
    throw new Error('SITE_URL must be an HTTP(S) origin.');
  }
  return url.origin;
}
const HOME = '/index.html';

async function walk(dir) {
  const entries = await readdir(dir, { withFileTypes: true });
  const files = [];
  for (const e of entries) {
    const p = join(dir, e.name);
    if (e.isDirectory() && e.name !== 'history') files.push(...(await walk(p)));
    else if (e.name.toLowerCase().endsWith('.md')) files.push(p);
  }
  return files;
}

const slugify = (p) => p.replace(/\\/g, '/').replace(/\.md$/i, '');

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
  return md.replace(/```[\s\S]*?```/g, ' ').replace(/^\s*#.*$/gm, ' ')
    .replace(/[#>*_`\[\]()!|-]/g, ' ').replace(/\s+/g, ' ').trim().slice(0, 158);
}

function escapeHtml(s) {
  return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
}

// Keep the same heading fragment identifiers as the Markdown source on GitHub.
function renderMarkdown(md) {
  const counts = new Map();
  const renderer = new Renderer();
  renderer.heading = (text, level, raw) => {
    const base = raw.trim().toLowerCase().replace(/[^\p{L}\p{N} _-]/gu, '').replace(/ /g, '-');
    const count = counts.get(base) || 0;
    counts.set(base, count + 1);
    const id = count === 0 ? base : base + '-' + count;
    return `<h${level} id="${escapeHtml(id)}">${text}</h${level}>\n`;
  };
  return enableMermaid(marked.parse(rewriteLinks(md), { renderer }));
}

function enableMermaid(html) {
  return html.replace(/<pre><code class="language-mermaid">([\s\S]*?)<\/code><\/pre>/g,
    (m, code) => `<pre class="mermaid">${code}</pre>`);
}

const CSS = `
.docs-app{display:grid;grid-template-columns:250px minmax(0,1fr);max-width:1280px;margin:0 auto;align-items:start}
.docs-sidebar{position:sticky;top:64px;height:calc(100vh - 64px);overflow-y:auto;scrollbar-width:thin;border-right:1px solid var(--line);background:var(--paper-2);padding:20px 10px 28px;font-size:13.5px;word-break:normal}
.docs-sidebar::-webkit-scrollbar{width:6px}
.docs-sidebar::-webkit-scrollbar-thumb{background:var(--line);border-radius:3px}
.docs-scrim{display:none}
.docs-sidebar a{white-space:normal}
.docs-sidebar .brand{display:flex;align-items:center;gap:9px;font-family:var(--serif);font-weight:600;font-size:19px;text-decoration:none;margin-bottom:14px}
.docs-sidebar .brand img{width:26px;height:26px;border-radius:7px}
.docs-sidebar .docnav{list-style:none}
.side-label{margin:0 0 10px;padding:0 8px;font-size:10.5px;font-weight:700;letter-spacing:.14em;
  text-transform:uppercase;color:var(--wine)}
.docs-sidebar .grp{margin-top:14px;font-size:10.5px;font-weight:700;letter-spacing:.14em;text-transform:uppercase;color:var(--wine);padding:0 8px 6px}
.docs-sidebar a{display:block;text-decoration:none;color:var(--muted);padding:5px 8px;border-radius:8px;line-height:1.35}
.docs-sidebar a:hover{background:var(--paper);color:var(--ink)}
.docs-sidebar a[aria-current="page"]{background:var(--paper);color:var(--ink);font-weight:600;box-shadow:inset 2px 0 0 var(--rose)}
.doc{max-width:880px;margin:0;padding:36px clamp(20px,4vw,44px) 80px;min-width:0}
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
.doc img{border-radius:12px;margin:14px 0;border:1px solid var(--line);max-width:100%}
.doc .mermaid{background:var(--paper-2);border-radius:12px;padding:16px;margin-top:14px;text-align:center;overflow-x:auto}
.doc-note{margin-top:36px;padding:14px 16px;border:1px solid var(--line);border-radius:12px;background:var(--paper-2);font-size:12.5px;color:var(--muted)}
.nav .logo{display:inline-flex;align-items:center;gap:9px;white-space:nowrap}
.nav .logo img{display:block;margin:0;border-radius:10px;flex:none}
@media (max-width:860px){
  .docs-app{grid-template-columns:1fr}
  .docs-sidebar{display:none;position:fixed;top:64px;bottom:0;left:0;width:min(320px,86vw);z-index:40;height:auto;
    overflow-y:auto;border-right:1px solid var(--line);box-shadow:12px 0 40px rgba(0,0,0,.18)}
  .docs-app.sidebar-open .docs-sidebar{display:block}
  .docs-app.sidebar-open .docs-scrim{display:block;position:fixed;inset:64px 0 0;background:rgba(0,0,0,.35);z-index:39}
  .doc{padding-top:24px}
}
`;

function sidebar(nav, currentOutRel) {
  const groups = {};
  for (const n of nav) (groups[n.group] ||= []).push(n);
  let html = `<aside class="docs-sidebar" aria-label="Documents">
    <nav><ul class="docnav">`;
  for (const [grp, items] of Object.entries(groups)) {
    html += `<li class="grp">${escapeHtml(grp)}</li>`;
    for (const n of items.sort((a, b) => a.label.localeCompare(b.label))) {
      const cur = n.outRel === currentOutRel ? ' aria-current="page"' : '';
      html += `<li><a href="${n.href}"${cur}>${escapeHtml(n.label)}</a></li>`;
    }
  }
  html += `</ul></nav></aside>`;
  return html;
}

function page({ title, body, canonical, description, nav, currentOutRel }) {
  const desc = (description || 'Sakhi documentation').slice(0, 160);
  const jsonLd = JSON.stringify({ '@context': 'https://schema.org', '@type': 'TechArticle', headline: title, description: desc, isPartOf: { '@type': 'WebSite', name: 'Sakhi', url: siteOrigin() } }).replaceAll('<', '\\u003c');
  return `<!DOCTYPE html>
<html lang="en"><head>
<script>try{var t=localStorage.getItem('sakhi-theme')||(matchMedia('(prefers-color-scheme: dark)').matches?'dark':'light');document.documentElement.setAttribute('data-theme',t)}catch(e){}</script>
<meta charset="UTF-8" /><meta name="viewport" content="width=device-width, initial-scale=1.0" />
<title>${escapeHtml(title)} · Sakhi docs</title>
<meta name="description" content="${escapeHtml(desc)}" />
<link rel="canonical" href="${canonical}" />
<meta property="og:title" content="${escapeHtml(title)} · Sakhi docs" /><meta property="og:description" content="${escapeHtml(desc)}" /><meta property="og:type" content="article" /><meta property="og:url" content="${canonical}" />
<meta name="twitter:card" content="summary" /><meta name="robots" content="index,follow" />
<link rel="icon" href="/assets/motion/design/app-icon-rounded.png" />
<link rel="stylesheet" href="/site.css?v=4" /><style>${CSS}</style>
<script src="/theme.js?v=2"></script>
<script type="application/ld+json">${jsonLd}</script>
</head><body>
<a class="skip" href="#main">Skip to content</a>
<header class="nav"><button class="docs-toggle" type="button" data-docs-toggle aria-label="Open documents menu" aria-expanded="false">☰ Docs</button><a class="logo" href="${HOME}"><img src="/assets/motion/design/app-icon-rounded.png" alt="Sakhi" width="28" height="28" style="vertical-align:middle;margin-right:8px;border-radius:10px" /><span aria-label="Sakhi">Sakh<span class="logo-i">ı</span></span></a><nav aria-label="Main"><ul class="nav-links"><li><a href="${HOME}">Home</a></li><li><a href="/index.html#cycle">The cycle</a></li><li><a href="/docs-html/README.html" aria-current="page">Docs</a></li></ul></nav><span class="nav-actions"><a class="nav-cta" href="/apk.html">Get the beta</a><button class="theme-toggle" type="button" data-theme-toggle aria-label="Toggle dark mode" aria-pressed="false"><svg class="sun" viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="4"/><path d="M12 2v2m0 16v2M2 12h2m16 0h2M4.9 4.9l1.4 1.4m11.4 11.4 1.4 1.4M19.1 4.9l-1.4 1.4M6.3 17.7l-1.4 1.4"/></svg><svg class="moon" viewBox="0 0 24 24" aria-hidden="true"><path d="M20 14.5A8.5 8.5 0 0 1 9.5 4a8.5 8.5 0 1 0 10.5 10.5Z"/></svg><span class="theme-label">Dark</span></button><button class="menu-toggle" type="button" data-menu-toggle aria-label="Open menu" aria-expanded="false">☰ Menu</button></span></header>
<div class="docs-app" id="main">
${sidebar(nav, currentOutRel)}
<div class="docs-scrim" data-docs-scrim aria-hidden="true"></div>
<article class="doc">
${body}
<div class="doc-note"><b>Not medical.</b> Sakhi is not a medical device; no diagnosis, treatment, screening, or guarantee. Research and docs are sourced and honest, not proof of efficacy. Local-first; no cloud by default. <a href="/docs-html/README.html">All docs</a> · <a href="https://github.com/abhiramkudikala/Sakhi" target="_blank" rel="noopener">Source</a></div>
</article></div>
<footer class="wrap"><span>Sakhi · working title · MIT · Android + iOS</span><span><a href="${HOME}">Home</a> · <a href="/docs-html/README.html">Docs</a></span></footer>
<script src="https://cdn.jsdelivr.net/npm/mermaid@10/dist/mermaid.min.js"></script><script>try{mermaid.initialize({startOnLoad:true,theme:'neutral',securityLevel:'strict'});}catch(e){}</script>
</body></html>`;
}

async function copyAssets(srcDir, outDir) {
  if (!existsSync(srcDir)) return;
  await mkdir(outDir, { recursive: true });
  for (const e of await readdir(srcDir, { withFileTypes: true })) {
    const s = join(srcDir, e.name); const d = join(outDir, e.name);
    if (e.isDirectory()) await copyAssets(s, d);
    else if (!e.name.toLowerCase().endsWith('.md')) await copyFile(s, d);
  }
}

export async function buildDocs(OUT) {
  await mkdir(OUT, { recursive: true });

  // Pass 1: collect sources + titles.
  const sources = [];
  // README at root
  if (existsSync(join(ROOT, 'README.md'))) {
    const md = await readFile(join(ROOT, 'README.md'), 'utf8');
    sources.push({ mdPath: join(ROOT, 'README.md'), outRel: 'README', group: 'Project', title: titleOf(md, 'README') });
  }
  for (const { dir, out, group } of [
    { dir: 'docs', out: 'docs', group: 'Docs' },
    { dir: 'research', out: 'research', group: 'Research' },
  ]) {
    const base = join(ROOT, dir);
    if (!existsSync(base)) continue;
    for (const f of await walk(base)) {
      const rel = relative(base, f);
      const outRel = `${out}/${slugify(rel)}`.replace(/\\/g, '/');
      const md = await readFile(f, 'utf8');
      sources.push({ mdPath: f, outRel, group, title: titleOf(md, basename(f, '.md')) });
    }
  }

  // Sidebar labels: drop the repeated "— Sakhi (working title)" tail and cap
  // length so entries stay on one or two tidy lines instead of wrapping.
  const navLabel = (t) => {
    const s = (t || '').replace(/\s*—\s*Sakhi.*$/, '').trim();
    return s.length > 44 ? s.slice(0, 43).trimEnd() + '…' : s;
  };
  const nav = sources.map((s) => ({ label: navLabel(s.title) || s.outRel, href: `/docs-html/${s.outRel}.html`, group: s.group, outRel: s.outRel }));

  // Pass 2: render.
  const sitemap = [];
  for (const s of sources) {
    let md = await readFile(s.mdPath, 'utf8');
    md = md.replace(/^\s*<!--[\s\S]*?-->\s*/, '');
    const body = renderMarkdown(md);
    const destDir = join(OUT, dirname(s.outRel));
    await mkdir(destDir, { recursive: true });
    const canonical = `${siteOrigin()}/docs-html/${s.outRel}.html`;
    await writeFile(join(OUT, `${s.outRel}.html`), page({ title: s.title, body, canonical, description: excerpt(md), nav, currentOutRel: s.outRel }));
    sitemap.push(canonical);
  }

  // stylesheet + shared assets
  if (existsSync(join(ROOT, 'web/site.css'))) await copyFile(join(ROOT, 'web/site.css'), join(OUT, 'site.css'));
  await copyAssets(join(ROOT, 'research'), join(OUT, 'research'));
  await copyAssets(join(ROOT, 'docs/previews'), join(OUT, 'docs/previews'));
  await copyFile(join(ROOT, 'LICENSE'), join(OUT, 'LICENSE'));
  await writeFile(join(OUT, 'sitemap.xml'),
    `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${sitemap.sort().map((u) => `  <url><loc>${u}</loc></url>`).join('\n')}\n</urlset>\n`);

  console.log(`docs-html built: ${sitemap.length} pages (sidebar docs app)`);
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  await buildDocs(join(ROOT, 'docs-html'));
}
