/* Sakhi site theme: light by default (unchanged), dark via variables. */
(function () {
  var KEY = 'sakhi-theme';
  var root = document.documentElement;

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
    try {
      if (window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches) return 'dark';
    } catch (e) {}
    return 'light';
  }

  function reflect(theme) {
    root.setAttribute('data-theme', theme);
    document.querySelectorAll('[data-theme-toggle]').forEach(function (btn) {
      btn.setAttribute('aria-pressed', String(theme === 'dark'));
      var label = btn.querySelector('.theme-label');
      if (label) label.textContent = theme === 'dark' ? 'Light' : 'Dark';
    });
  }

  function set(theme) {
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
  }

  reflect(preferred());

  window.SakhiTheme = {
    get: function () { return root.getAttribute('data-theme') || 'light'; },
    set: set,
    toggle: function () { set(root.getAttribute('data-theme') === 'dark' ? 'light' : 'dark'); }
  };

  function bind() {
    document.querySelectorAll('.nav-cta').forEach(function (a) {
      if (/\/apk(?:\.html)?$/.test(location.pathname)) a.setAttribute('aria-current', 'page');
    });
    reflect(preferred());
    document.querySelectorAll('[data-theme-toggle]').forEach(function (btn) {
      if (btn.dataset.bound) return;
      btn.dataset.bound = '1';
      btn.addEventListener('click', function () { window.SakhiTheme.toggle(); });
    });
    document.querySelectorAll('[data-menu-toggle]').forEach(function (btn) {
      if (btn.dataset.bound) return;
      btn.dataset.bound = '1';
      btn.addEventListener('click', function () {
        closeDocs();
        var nav = btn.closest('.nav');
        var open = nav.classList.toggle('is-open');
        btn.setAttribute('aria-expanded', String(open));
      });
    });
    document.querySelectorAll('[data-docs-toggle]').forEach(function (btn) {
      if (btn.dataset.bound) return;
      btn.dataset.bound = '1';
      btn.addEventListener('click', function () {
        closeMenu();
        var app = document.querySelector('.docs-app');
        var open = app.classList.toggle('sidebar-open');
        btn.setAttribute('aria-expanded', String(open));
      });
    });
    function closeMenu() {
      document.querySelectorAll('.nav.is-open').forEach(function (nav) {
        nav.classList.remove('is-open');
        nav.querySelector('[data-menu-toggle]').setAttribute('aria-expanded', 'false');
      });
    }
    document.querySelectorAll('.nav-links a').forEach(function (a) {
      a.addEventListener('click', closeMenu);
    });
    function closeDocs() {
      var app = document.querySelector('.docs-app');
      if (app) app.classList.remove('sidebar-open');
      document.querySelectorAll('[data-docs-toggle]').forEach(function (btn) {
        btn.setAttribute('aria-expanded', 'false');
      });
    }
    document.querySelectorAll('[data-docs-scrim]').forEach(function (scrim) {
      if (scrim.dataset.bound) return;
      scrim.dataset.bound = '1';
      scrim.addEventListener('click', closeDocs);
    });
    if (!window.__sakhiDocsKeys) {
      window.__sakhiDocsKeys = '1';
      document.addEventListener('keydown', function (e) {
        if (e.key === 'Escape') {
          closeMenu();
          closeDocs();
        }
      });
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', bind);
  } else {
    bind();
  }
})();
