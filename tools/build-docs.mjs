// Build a rendered, multi-page, sidebar docs app from Markdown.
// Layout: LEFT sidebar listing every document, RIGHT rendered preview.
// Not raw .md. Mermaid for architecture diagrams. SEO per page.
// Run: npm run build-docs  (output docs-html/, committed for static hosting)

import { marked } from 'marked';
import { readFile, writeFile, mkdir, readdir, copyFile } from 'node:fs/promises';
import { existsSync } from 'node:fs';
import { join, basename, dirname, relative } from 'node:path';

const ROOT = process.cwd();
const OUT = join(ROOT, 'docs-html');
const SITE = (process.env.SITE_URL || 'https://your-domain').replace(/\/+$/, '');
const HOME = '/index.html';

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

function enableMermaid(html) {
  return html.replace(/<pre><code class="language-mermaid">([\s\S]*?)<\/code><\/pre>/g,
    (m, code) => `<pre class="mermaid">${code.replace(/&amp;/g, '&').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"')}</pre>`);
}

const CSS = `
.docs-app{display:grid;grid-template-columns:264px minmax(0,1fr);gap:clamp(20px,4vw,60px);
  max-width:1320px;margin:0 auto;padding:0 clamp(16px,3vw,36px);align-items:start}
.docs-sidebar{position:sticky;top:68px;height:calc(100vh - 68px);overflow-y:auto;
  scrollbar-width:thin;padding:30px 0 40px;font-size:13.5px;word-break:normal}
.docs-sidebar::-webkit-scrollbar{width:6px}
.docs-sidebar::-webkit-scrollbar-thumb{background:var(--line);border-radius:3px}
.docs-scrim{display:none}
.side-label{margin:0 0 12px;padding:0 10px;font-size:10px;font-weight:700;letter-spacing:.18em;
  text-transform:uppercase;color:var(--muted)}
.docs-sidebar .docnav{list-style:none}
.docs-sidebar .grp{margin:22px 0 6px;font-size:10px;font-weight:700;letter-spacing:.18em;
  text-transform:uppercase;color:var(--rose);padding:0 10px 6px}
.docs-sidebar .docnav>li:first-child.grp{margin-top:0}
.docs-sidebar a{display:block;text-decoration:none;color:var(--muted);padding:7px 10px;border-radius:9px;
  line-height:1.4;transition:background .16s,color .16s}
.docs-sidebar a:hover{background:var(--paper-2);color:var(--ink)}
.docs-sidebar a[aria-current="page"]{background:color-mix(in srgb,var(--rose) 10%,transparent);
  color:var(--ink);font-weight:600;box-shadow:inset 0 0 0 1px color-mix(in srgb,var(--rose) 20%,transparent)}
.docs-sidebar a[aria-current="page"]::before{content:"";display:inline-block;width:5px;height:5px;
  border-radius:50%;background:var(--rose);margin-right:7px;vertical-align:2px}
.doc{max-width:820px;min-width:0;padding:clamp(20px,3vw,34px) 0 100px}
.doc-topline{display:flex;align-items:center;justify-content:space-between;gap:14px;margin-bottom:22px;
  padding-bottom:14px;border-bottom:1px solid var(--line)}
.doc-crumb{font-size:11.5px;letter-spacing:.14em;text-transform:uppercase;color:var(--muted)}
.doc-crumb b{color:var(--ink);font-weight:600}
.docs-toggle{display:none;align-items:center;gap:8px;font:600 12.5px/1 var(--sans);cursor:pointer;
  color:var(--ink);background:var(--card);border:1px solid var(--line);border-radius:999px;
  padding:9px 14px;min-height:36px}
.docs-toggle:hover{border-color:var(--rose)}
.doc h1{font-size:clamp(2rem,4.2vw,3rem);line-height:1.02;margin:0 0 .55em;letter-spacing:-.03em}
.doc h2{margin-top:2em;font-size:clamp(1.45rem,2.6vw,2rem);line-height:1.08;
  padding-top:1.2em;border-top:1px solid var(--line)}
.doc h3{margin-top:1.7em;font-size:1.2rem;letter-spacing:-.02em}
.doc h4{margin-top:1.4em;font-size:1.02rem}
.doc p,.doc li{color:var(--muted);font-size:15.5px;line-height:1.68}
.doc p{margin-top:14px}
.doc ul,.doc ol{margin:14px 0 0 20px}
.doc li+li{margin-top:6px}
.doc a{color:var(--wine);text-decoration:none;border-bottom:1px solid color-mix(in srgb,var(--wine) 28%,transparent)}
.doc a:hover{border-bottom-color:currentColor;color:var(--ink)}
.doc strong{color:var(--ink)}
.doc table{border-collapse:collapse;width:100%;margin-top:18px;font-size:13.5px;display:block;overflow-x:auto}
.doc th,.doc td{border:1px solid var(--line);padding:9px 11px;text-align:left;vertical-align:top}
.doc th{background:var(--paper-2);color:var(--ink);font-weight:600;font-size:12px;
  letter-spacing:.06em;text-transform:uppercase}
.doc pre{background:var(--code-bg);color:var(--code-ink);border-radius:14px;padding:18px;
  overflow-x:auto;font-size:12.5px;line-height:1.6;margin-top:16px}
.doc code{font-family:ui-monospace,Menlo,Consolas,monospace;font-size:.9em}
.doc :not(pre)>code{background:var(--paper-2);padding:1px 5px;border-radius:6px;color:var(--ink)}
.doc blockquote{border-left:2px solid var(--rose);margin:18px 0;padding:2px 0 2px 18px;color:var(--muted)}
.doc blockquote p{margin-top:8px}
.doc hr{border:0;border-top:1px solid var(--line);margin:30px 0}
.doc img{border-radius:14px;margin:16px 0;border:1px solid var(--line);max-width:100%}
.doc .mermaid{background:var(--paper-2);border-radius:14px;padding:18px;margin-top:16px;
  text-align:center;overflow-x:auto}
.doc-note{margin-top:44px;padding:16px 18px;border:1px solid var(--line);border-radius:14px;
  background:var(--paper-2);font-size:12.5px;line-height:1.65;color:var(--muted)}
.doc-note b{color:var(--ink)}
@media (max-width:980px){
  .docs-app{grid-template-columns:1fr;gap:0}
  .docs-sidebar{display:none;position:fixed;top:68px;bottom:0;left:0;width:min(330px,88vw);z-index:70;
    height:auto;overflow-y:auto;padding:22px 16px 40px;background:var(--paper);
    border-right:1px solid var(--line);box-shadow:18px 0 50px rgba(20,10,16,.18)}
  .docs-app.sidebar-open .docs-sidebar{display:block}
  .docs-app.sidebar-open .docs-scrim{display:block;position:fixed;inset:68px 0 0;
    background:rgba(12,6,9,.42);z-index:69;backdrop-filter:blur(2px)}
  .docs-toggle{display:inline-flex}
  .doc{padding-top:26px;max-width:none}
}
@media (max-width:420px){
  .docs-sidebar{top:62px}
  .docs-app.sidebar-open .docs-scrim{inset:62px 0 0}
}
`;

function sidebar(nav, currentOutRel) {
  const groups = {};
  for (const n of nav) (groups[n.group] ||= []).push(n);
  let html = `<aside class="docs-sidebar" id="docs-sidebar" aria-label="Documents">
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

const NAV = `<header class="nav" id="nav" data-nav="solid">
  <div class="nav-inner">
    <a class="nav-brand" href="/index.html" aria-label="Sakhi home">
      <img class="nav-mark" src="/assets/motion/design/app-icon-rounded.png" alt="" width="28" height="28" />
      <span class="nav-word">Sakh<span class="logo-i">ı</span></span>
    </a>
    <nav class="nav-menu" id="nav-menu" aria-label="Main">
      <ul class="nav-list">
        <li><a href="/index.html#body">The body</a></li>
        <li><a href="/index.html#app">The app</a></li>
        <li><a href="/index.html#privacy">Privacy</a></li>
        <li><a href="/docs-html/README.html" aria-current="page">Docs</a></li>
      </ul>
      <div class="nav-sheet-foot">
        <a class="nav-sheet-cta" href="/apk.html">Get the Android beta
          <svg viewBox="0 0 16 16" fill="none" aria-hidden="true"><path d="M8 2v8m0 0 3-3m-3 3L5 7M3 13h10" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg>
        </a>
        <p class="nav-sheet-note">On-device by default. No account, no analytics, no ads. Not medical.</p>
      </div>
    </nav>
    <div class="nav-actions">
      <a class="nav-cta" href="/apk.html">
        <span class="nav-cta-long">Get the beta</span><span class="nav-cta-short">Beta</span>
        <svg viewBox="0 0 16 16" fill="none" aria-hidden="true"><path d="M8 2v8m0 0 3-3m-3 3L5 7M3 13h10" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg>
      </a>
      <button class="nav-icon" type="button" data-theme-toggle data-theme-variant="circle" data-theme-duration="560" aria-label="Switch to dark theme" aria-pressed="false">
        <svg class="i-sun" viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="4.2"/><path d="M12 2.2v2.4M12 19.4v2.4M2.2 12h2.4M19.4 12h2.4M5.1 5.1l1.7 1.7M17.2 17.2l1.7 1.7M18.9 5.1l-1.7 1.7M6.8 17.2l-1.7 1.7"/></svg>
        <svg class="i-moon" viewBox="0 0 24 24" aria-hidden="true"><path d="M20.4 14.6A8.6 8.6 0 0 1 9.4 3.6a8.6 8.6 0 1 0 11 11Z"/></svg>
      </button>
      <button class="nav-icon nav-burger" type="button" data-menu-toggle aria-controls="nav-menu" aria-expanded="false" aria-label="Open menu">
        <span class="burger" aria-hidden="true"><i></i><i></i></span>
      </button>
    </div>
  </div>
  <span class="nav-progress" aria-hidden="true"></span>
</header>`;

const FOOT = `<footer class="site-foot">
  <div class="wrap">
    <div class="site-foot-top">
      <div class="site-foot-brand">
        <a class="site-foot-word" href="/index.html">Sakh<span class="logo-i">ı</span></a>
        <p>Private cycle tracking for Android. A working title, a public beta, and never a medical device.</p>
      </div>
      <nav class="site-foot-links" aria-label="Footer">
        <div><b>Product</b><a href="/index.html#body">The body</a><a href="/index.html#app">The app</a><a href="/apk.html">Download</a></div>
        <div><b>Read</b><a href="/docs-html/README.html">Docs</a><a href="/changelog.html">Changelog</a><a href="/architecture.html">Architecture</a></div>
        <div><b>Elsewhere</b><a href="https://github.com/abhyyy559/Sakhi" target="_blank" rel="noopener">GitHub</a><a href="/index.html#privacy">Privacy</a></div>
      </nav>
    </div>
    <div class="site-foot-legal">
      <span>© 2026 Sakhi · MIT licensed</span>
      <span>Not medical. No diagnosis, no guarantee. Android + iOS.</span>
    </div>
  </div>
</footer>`;

function page({ title, body, canonical, description, nav, currentOutRel }) {
  const desc = (description || 'Sakhi documentation').replace(/"/g, '&quot;').slice(0, 160);
  const jsonLd = JSON.stringify({ '@context': 'https://schema.org', '@type': 'TechArticle', headline: title, description: desc, isPartOf: { '@type': 'WebSite', name: 'Sakhi', url: SITE } });
  const crumb = title.length > 46 ? title.slice(0, 45).trimEnd() + '…' : title;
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
<link rel="preconnect" href="https://fonts.googleapis.com" /><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
<link href="https://fonts.googleapis.com/css2?family=Fraunces:ital,opsz,wght@0,9..144,300..700;1,9..144,300..700&family=Instrument+Sans:wght@400;500;600&display=swap" rel="stylesheet" />
<link rel="stylesheet" href="/nav.css?v=1" /><link rel="stylesheet" href="/site.css?v=3" /><style>${CSS}</style>
<script src="/theme.js?v=3" defer></script>
<script type="application/ld+json">${jsonLd}</script>
</head><body>
<a class="skip" href="#main">Skip to content</a>
${NAV}
<main id="main">
  <div class="docs-app">
    ${sidebar(nav, currentOutRel)}
    <div class="docs-scrim" data-docs-scrim aria-hidden="true"></div>
    <article class="doc">
      <div class="doc-topline">
        <span class="doc-crumb">Docs / <b>${escapeHtml(crumb)}</b></span>
        <button class="docs-toggle" type="button" data-docs-toggle aria-label="Open documents menu" aria-expanded="false" aria-controls="docs-sidebar">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" aria-hidden="true"><path d="M4 6h16M4 12h16M4 18h10" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"/></svg>
          Contents
        </button>
      </div>
      ${body}
      <div class="doc-note"><b>Not medical.</b> Sakhi is not a medical device; no diagnosis, treatment, screening, or guarantee. Research and docs are sourced and honest, not proof of efficacy. Local-first; no cloud by default. <a href="/docs-html/README.html">All docs</a> · <a href="https://github.com/abhyyy559/Sakhi" target="_blank" rel="noopener">Source</a></div>
    </article>
  </div>
</main>
${FOOT}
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

async function main() {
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
    const body = enableMermaid(marked.parse(rewriteLinks(md), { async: false }));
    const destDir = join(OUT, dirname(s.outRel));
    await mkdir(destDir, { recursive: true });
    const canonical = `${SITE}/docs-html/${s.outRel}.html`;
    await writeFile(join(OUT, `${s.outRel}.html`), page({ title: s.title, body, canonical, description: excerpt(md), nav, currentOutRel: s.outRel }));
    sitemap.push(canonical);
  }

  // stylesheet + shared assets
  if (existsSync(join(ROOT, 'site.css'))) await copyFile(join(ROOT, 'site.css'), join(OUT, 'site.css'));
  await copyAssets(join(ROOT, 'research'), join(OUT, 'research'));
  await writeFile(join(OUT, 'sitemap.xml'),
    `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${sitemap.sort().map((u) => `  <url><loc>${u}</loc></url>`).join('\n')}\n</urlset>\n`);

  console.log(`docs-html built: ${sitemap.length} pages (sidebar docs app)`);
}

main().catch((e) => { console.error(e); process.exit(1); });
