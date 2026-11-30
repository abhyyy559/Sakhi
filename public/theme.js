/* Sakhi site theme: light by default (unchanged), dark via variables. */
(function () {
  var KEY = 'sakhi-theme';
  var root = document.documentElement;

  function preferred() {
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
    reflect(theme);
  }

  reflect(preferred());

  window.SakhiTheme = {
    get: function () { return root.getAttribute('data-theme') || 'light'; },
    set: set,
    toggle: function () { set(root.getAttribute('data-theme') === 'dark' ? 'light' : 'dark'); }
  };

  function bind() {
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
        var nav = btn.closest('.nav');
        var open = nav.classList.toggle('is-open');
        btn.setAttribute('aria-expanded', String(open));
      });
    });
    document.querySelectorAll('[data-docs-toggle]').forEach(function (btn) {
      if (btn.dataset.bound) return;
      btn.dataset.bound = '1';
      btn.addEventListener('click', function () {
        var app = document.querySelector('.docs-app');
        var open = app.classList.toggle('sidebar-open');
        btn.setAttribute('aria-expanded', String(open));
      });
    });
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', bind);
  } else {
    bind();
  }
})();
