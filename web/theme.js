/* ============================================================
   Sakhi site — theme + navigation, shared by every page.

   Theme switching uses the View Transitions API with a
   clip-path reveal that grows from the toggle button. Shapes:
   circle (default), square, triangle, diamond, hexagon,
   rectangle, star. No framework, no dependency.

   Falls back to an instant token swap when the API is missing
   or the visitor prefers reduced motion. Every page links this
   file, so the nav behaves identically everywhere.
   ============================================================ */
(function () {
  'use strict';

  var KEY = 'sakhi-theme';
  var root = document.documentElement;
  var reduceQuery = window.matchMedia
    ? window.matchMedia('(prefers-reduced-motion: reduce)')
    : { matches: false };

  /* ---------- theme state ---------- */

  function preferred() {
    // ?theme=dark|light — shareable and lets screenshots/tests force a theme.
    try {
      var q = new URLSearchParams(location.search).get('theme');
      if (q === 'light' || q === 'dark') return q;
    } catch (e) {}
    try {
      var saved = localStorage.getItem(KEY);
      if (saved === 'light' || saved === 'dark') return saved;
    } catch (e) {}
    if (root.dataset.initialTheme === 'dark') return 'dark';
    try {
      if (window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches) return 'dark';
    } catch (e) {}
    return 'light';
  }

  function reflect(theme) {
    root.setAttribute('data-theme', theme);
    root.style.colorScheme = theme;
    var toggles = document.querySelectorAll('[data-theme-toggle]');
    for (var i = 0; i < toggles.length; i++) {
      var btn = toggles[i];
      btn.setAttribute('aria-pressed', String(theme === 'dark'));
      btn.setAttribute('aria-label', theme === 'dark' ? 'Switch to light theme' : 'Switch to dark theme');
      btn.title = theme === 'dark' ? 'Switch to light theme' : 'Switch to dark theme';
      var label = btn.querySelector('.theme-label');
      if (label) label.textContent = theme === 'dark' ? 'Light' : 'Dark';
    }
  }

  function apply(theme) {
    try { localStorage.setItem(KEY, theme); } catch (e) {}
    // Drop a forcing ?theme= param so the next reload keeps the user's choice.
    try {
      var url = new URL(location.href);
      if (url.searchParams.has('theme')) {
        url.searchParams.delete('theme');
        history.replaceState(null, '', url.pathname + url.search + url.hash);
      }
    } catch (e) {}
    reflect(theme);
    try {
      root.dispatchEvent(new CustomEvent('sakhi:theme', { detail: { theme: theme } }));
    } catch (e) {}
  }

  function current() { return root.getAttribute('data-theme') || 'light'; }

  /* ---------- clip-path geometry (ported from the MagicUI
     animated-theme-toggler by Nazam Kalsi) ---------- */

  function polygonCollapsed(point, vertexCount) {
    var pairs = [];
    for (var i = 0; i < vertexCount; i++) pairs.push(point);
    return 'polygon(' + pairs.join(', ') + ')';
  }

  function getClipPaths(variant, cx, cy, maxRadius, vw, vh) {
    // Percentages resolve against the snapshot reference box, which is why
    // absolute pixels are avoided (they misplace the clip at fractional DPR).
    function toX(x) { return (x / vw) * 100 + '%'; }
    function toY(y) { return (y / vh) * 100 + '%'; }
    function point(x, y) { return toX(x) + ' ' + toY(y); }
    function toRadius(r) {
      return (r / (Math.hypot(vw, vh) / Math.SQRT2)) * 100 + '%';
    }

    switch (variant) {
      case 'square': {
        var sh = Math.max(cx, vw - cx, cy, vh - cy) * 1.05;
        var sq = [
          point(cx - sh, cy - sh), point(cx + sh, cy - sh),
          point(cx + sh, cy + sh), point(cx - sh, cy + sh)
        ].join(', ');
        return [polygonCollapsed(point(cx, cy), 4), 'polygon(' + sq + ')'];
      }
      case 'triangle': {
        var scale = maxRadius * 2.2;
        var dx = (Math.sqrt(3) / 2) * scale;
        var tri = [
          point(cx, cy - scale),
          point(cx + dx, cy + 0.5 * scale),
          point(cx - dx, cy + 0.5 * scale)
        ].join(', ');
        return [polygonCollapsed(point(cx, cy), 3), 'polygon(' + tri + ')'];
      }
      case 'diamond': {
        var R = maxRadius * Math.SQRT2;
        var dia = [
          point(cx, cy - R), point(cx + R, cy),
          point(cx, cy + R), point(cx - R, cy)
        ].join(', ');
        return [polygonCollapsed(point(cx, cy), 4), 'polygon(' + dia + ')'];
      }
      case 'hexagon': {
        var hr = maxRadius * Math.SQRT2;
        var verts = [];
        for (var i = 0; i < 6; i++) {
          var a = -Math.PI / 2 + (i * Math.PI) / 3;
          verts.push(point(cx + hr * Math.cos(a), cy + hr * Math.sin(a)));
        }
        return [polygonCollapsed(point(cx, cy), 6), 'polygon(' + verts.join(', ') + ')'];
      }
      case 'rectangle': {
        var hw = Math.max(cx, vw - cx);
        var hh = Math.max(cy, vh - cy);
        var rect = [
          point(cx - hw, cy - hh), point(cx + hw, cy - hh),
          point(cx + hw, cy + hh), point(cx - hw, cy + hh)
        ].join(', ');
        return [polygonCollapsed(point(cx, cy), 4), 'polygon(' + rect + ')'];
      }
      case 'star': {
        var sr = maxRadius * Math.SQRT2 * 1.03;
        var innerRatio = 0.42;
        function starPolygon(radius) {
          var pts = [];
          for (var j = 0; j < 5; j++) {
            var outerA = -Math.PI / 2 + (j * 2 * Math.PI) / 5;
            pts.push(point(cx + radius * Math.cos(outerA), cy + radius * Math.sin(outerA)));
            var innerA = outerA + Math.PI / 5;
            pts.push(point(cx + radius * innerRatio * Math.cos(innerA), cy + radius * innerRatio * Math.sin(innerA)));
          }
          return 'polygon(' + pts.join(', ') + ')';
        }
        return [starPolygon(Math.max(2, sr * 0.025)), starPolygon(sr)];
      }
      case 'circle':
      default:
        return [
          'circle(0% at ' + point(cx, cy) + ')',
          'circle(' + toRadius(maxRadius) + ' at ' + point(cx, cy) + ')'
        ];
    }
  }

  /* ---------- the toggle ---------- */

  var busy = false;
  var activeAnim = null;

  function cleanupTransition() {
    busy = false;
    delete root.dataset.themeVt;
    root.style.removeProperty('--theme-vt-duration');
    root.style.removeProperty('--theme-vt-from');
    root.style.removeProperty('--theme-vt-ease');
    if (activeAnim) {
      try { activeAnim.cancel(); } catch (e) {}
      activeAnim = null;
    }
  }

  function toggle(button) {
    if (busy || root.dataset.themeVt === 'active') return;

    var next = current() === 'dark' ? 'light' : 'dark';

    if (!document.startViewTransition || reduceQuery.matches) {
      apply(next);
      return;
    }

    var vw = window.innerWidth;
    var vh = window.innerHeight;
    var fromCenter = !!button && button.dataset.themeFromCenter === 'true';
    var x, y;

    if (fromCenter || !button) {
      x = vw / 2;
      y = vh / 2;
    } else {
      var r = button.getBoundingClientRect();
      x = r.left + r.width / 2;
      y = r.top + r.height / 2;
    }

    var maxRadius = Math.hypot(Math.max(x, vw - x), Math.max(y, vh - y));
    var variant = (button && button.dataset.themeVariant) || 'circle';
    var duration = parseInt(button && button.dataset.themeDuration, 10) || 560;
    var ease = 'cubic-bezier(.22,1,.36,1)';
    var paths = getClipPaths(variant, x, y, maxRadius, vw, vh);

    root.dataset.themeVt = 'active';
    root.style.setProperty('--theme-vt-duration', duration + 'ms');
    root.style.setProperty('--theme-vt-ease', ease);
    // Pin the collapsed shape so no engine paints the new theme unclipped
    // between the snapshot and the first animation frame.
    root.style.setProperty('--theme-vt-from', paths[0]);

    busy = true;

    var transition;
    try {
      transition = document.startViewTransition(function () { apply(next); });
    } catch (e) {
      cleanupTransition();
      apply(next);
      return;
    }

    if (transition && transition.finished && typeof transition.finished.finally === 'function') {
      transition.finished.finally(cleanupTransition).catch(function () {});
    } else {
      cleanupTransition();
    }

    if (transition && transition.ready && typeof transition.ready.then === 'function') {
      transition.ready.then(function () {
        activeAnim = root.animate(
          { clipPath: paths },
          {
            duration: duration,
            easing: variant === 'star' ? 'linear' : ease,
            fill: 'forwards',
            pseudoElement: '::view-transition-new(root)'
          }
        );
      }).catch(function () {});
    }
  }

  reflect(preferred());

  window.SakhiTheme = {
    get: current,
    set: apply,
    toggle: function () { toggle(null); },
    /** Animate a change from a specific element, MagicUI-style. */
    toggleFrom: function (el, opts) {
      toggle(el);
      if (opts && opts.variant) root.dataset.themeVariant = opts.variant;
    }
  };

  /* ---------- nav: sheet, docs drawer, scroll state ---------- */

  function setMenu(nav, open) {
    if (!nav) return;
    nav.classList.toggle('is-open', open);
    root.classList.toggle('nav-open', open);
    var btn = nav.querySelector('[data-menu-toggle]');
    if (btn) {
      btn.setAttribute('aria-expanded', String(open));
      btn.setAttribute('aria-label', open ? 'Close menu' : 'Open menu');
    }
  }

  function closeDocs() {
    var app = document.querySelector('.docs-app');
    if (app) app.classList.remove('sidebar-open');
    var toggles = document.querySelectorAll('[data-docs-toggle]');
    for (var i = 0; i < toggles.length; i++) toggles[i].setAttribute('aria-expanded', 'false');
  }

  function bind() {
    if (/\/apk(?:\.html)?$/.test(location.pathname)) {
      document.querySelectorAll('.nav-cta,.nav-sheet-cta').forEach(function (link) {
        link.setAttribute('aria-current', 'page');
      });
    }
    reflect(current());

    var toggles = document.querySelectorAll('[data-theme-toggle]');
    for (var i = 0; i < toggles.length; i++) {
      (function (btn) {
        if (btn.dataset.bound) return;
        btn.dataset.bound = '1';
        btn.addEventListener('click', function () { toggle(btn); });
      })(toggles[i]);
    }

    var burgers = document.querySelectorAll('[data-menu-toggle]');
    for (var m = 0; m < burgers.length; m++) {
      (function (btn) {
        if (btn.dataset.bound) return;
        btn.dataset.bound = '1';
        btn.addEventListener('click', function () {
          var nav = btn.closest('.nav');
          setMenu(nav, !nav.classList.contains('is-open'));
        });
      })(burgers[m]);
    }

    var docsToggles = document.querySelectorAll('[data-docs-toggle]');
    for (var d = 0; d < docsToggles.length; d++) {
      (function (btn) {
        if (btn.dataset.bound) return;
        btn.dataset.bound = '1';
        btn.addEventListener('click', function () {
          var app = document.querySelector('.docs-app');
          if (!app) return;
          var open = app.classList.toggle('sidebar-open');
          btn.setAttribute('aria-expanded', String(open));
        });
      })(docsToggles[d]);
    }

    var scrims = document.querySelectorAll('[data-docs-scrim]');
    for (var s = 0; s < scrims.length; s++) {
      if (scrims[s].dataset.bound) continue;
      scrims[s].dataset.bound = '1';
      scrims[s].addEventListener('click', closeDocs);
    }

    // Choosing a link closes the sheet, wherever it points.
    var navs = document.querySelectorAll('.nav');
    for (var n = 0; n < navs.length; n++) {
      (function (nav) {
        nav.addEventListener('click', function (e) {
          if (e.target.closest('.nav-menu a')) setMenu(nav, false);
        });
      })(navs[n]);
    }

    if (!window.__sakhiKeys) {
      window.__sakhiKeys = '1';
      document.addEventListener('keydown', function (e) {
        if (e.key !== 'Escape') return;
        closeDocs();
        var openNav = document.querySelector('.nav.is-open');
        if (openNav) {
          setMenu(openNav, false);
          var b = openNav.querySelector('[data-menu-toggle]');
          if (b) b.focus();
        }
      });
    }

    window.addEventListener('resize', function () {
      if (window.innerWidth > 959) {
        var navsOpen = document.querySelectorAll('.nav.is-open');
        for (var k = 0; k < navsOpen.length; k++) setMenu(navsOpen[k], false);
      }
    }, { passive: true });

    // scroll state: overlay nav turns solid, and a hairline progress bar
    var header = document.querySelector('.nav');
    if (header) {
      var ticking = false;
      function onScroll() {
        var y = window.scrollY || root.scrollTop || 0;
        if (header.dataset.nav === 'overlay') header.classList.toggle('is-stuck', y > 24);
        var max = root.scrollHeight - window.innerHeight;
        var p = max > 0 ? Math.min(1, Math.max(0, y / max)) : 0;
        header.style.setProperty('--nv-p', p.toFixed(4));
        ticking = false;
      }
      window.addEventListener('scroll', function () {
        if (!ticking) { ticking = true; requestAnimationFrame(onScroll); }
      }, { passive: true });
      onScroll();
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', bind);
  } else {
    bind();
  }
})();
