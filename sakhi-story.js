/* Sakhi — "a typical menstrual cycle, in 3D".
 *
 * A small, self-contained Three.js model of a typical 28-day menstrual
 * cycle: four proportional phase arcs (menstrual, follicular, ovulation,
 * luteal), a day marker travelling the ring, estrogen and progesterone
 * curves riding outside it, a follicle that grows, releases an egg at
 * ovulation, then becomes the corpus luteum, and a uterine lining disc
 * that sheds, rebuilds, and thins again. Four phase buttons drive it; it
 * also advances once while visible, then stops.
 *
 * Education, not measurement: a typical pattern, honestly labelled. Real
 * cycles vary. No network, no analytics, no external assets. Falls back
 * to a static SVG when WebGL is missing or the user prefers reduced motion.
 */
(function () {
  var canvas = document.getElementById('story3d');
  if (!canvas) return;

  var reduce = window.matchMedia('(prefers-reduced-motion: reduce)');
  var THREE = window.THREE;
  var steps = Array.prototype.slice.call(
    document.querySelectorAll('[data-story-step]')
  );

  function fallback() {
    var stage = canvas.parentElement;
    if (stage) stage.classList.add('story-static');
  }

  if (!THREE || reduce.matches) {
    fallback();
    return;
  }

  var renderer;
  try {
    renderer = new THREE.WebGLRenderer({
      canvas: canvas,
      alpha: true,
      antialias: true,
      powerPreference: 'high-performance'
    });
  } catch (e) {
    fallback();
    return;
  }
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 1.6));

  var scene = new THREE.Scene();
  var camera = new THREE.PerspectiveCamera(38, 1, 0.1, 100);
  camera.position.set(0, 0.55, 9);

  var root = new THREE.Group();
  root.rotation.x = -0.52;
  scene.add(root);

  var palette = {};
  function readTokens() {
    var cs = getComputedStyle(document.documentElement);
    function v(name, fb) {
      var x = (cs.getPropertyValue(name) || '').trim();
      return x || fb;
    }
    palette = {
      menstrual: v('--menstrual', '#C97B84'),
      follicular: v('--follicular', '#7BC9A6'),
      ovulatory: v('--ovulatory', '#E8A87C'),
      luteal: v('--luteal', '#9B8EC4'),
      onSolid: v('--on-solid', '#FDF7F4'),
      faint: v('--on-solid-faint', '#C9A2B1')
    };
  }
  readTokens();

  // ---- cycle model -------------------------------------------------------
  var R = 2.2;
  var PHASES = [
    { key: 'menstrual', label: 'Menstrual', days: 'days 1–5', start: 1, len: 5, mid: 3 },
    { key: 'follicular', label: 'Follicular', days: 'days 6–13', start: 6, len: 8, mid: 9.5 },
    { key: 'ovulatory', label: 'Ovulation', days: 'around day 14', start: 14, len: 2, mid: 14.5 },
    { key: 'luteal', label: 'Luteal', days: 'days 16–28', start: 16, len: 13, mid: 22 }
  ];
  // Day the traveller rests at for each phase step.
  var stepDays = [3, 9.5, 14.5, 22];
  // Typical hormone shapes (normalised 0..1), control points [day, value].
  var ESTROGEN = [[1, .15], [5, .18], [8, .42], [11, .68], [13, .9], [14, .97], [16, .55], [19, .5], [22, .6], [25, .45], [28, .16]];
  var PROGESTERONE = [[1, .08], [5, .06], [13, .1], [15, .25], [18, .85], [21, .95], [24, .8], [27, .35], [28, .12]];

  function angleForDay(d) {
    return -Math.PI / 2 + ((d - 1) / 28) * Math.PI * 2;
  }

  // Smooth keyframe interpolation (cosine ease between control points).
  function track(day, points) {
    if (day <= points[0][0]) return points[0][1];
    for (var i = 1; i < points.length; i++) {
      if (day <= points[i][0]) {
        var d0 = points[i - 1][0], v0 = points[i - 1][1];
        var d1 = points[i][0], v1 = points[i][1];
        var t = (day - d0) / (d1 - d0);
        var s = (1 - Math.cos(t * Math.PI)) / 2;
        return v0 + (v1 - v0) * s;
      }
    }
    return points[points.length - 1][1];
  }

  function ringPoint(day, radius, z) {
    var a = angleForDay(day);
    return new THREE.Vector3(Math.cos(a) * radius, Math.sin(a) * radius, z || 0);
  }

  var segments = [];
  var dot, dotGlow, lining, follicle, egg, lhGlow;
  var eCurve, pCurve, eMarker, pMarker, particles;
  var labelSprites = [];

  function makeLabel(text, colorHex) {
    var c = document.createElement('canvas');
    c.width = 512;
    c.height = 128;
    var ctx = c.getContext('2d');
    ctx.font = '600 54px Inter, Arial, sans-serif';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillStyle = '#ffffff';
    ctx.fillText(text, 256, 64);
    var tex = new THREE.CanvasTexture(c);
    tex.anisotropy = 4;
    var spr = new THREE.Sprite(
      new THREE.SpriteMaterial({
        map: tex,
        color: new THREE.Color(colorHex),
        transparent: true,
        opacity: 0.9,
        depthWrite: false
      })
    );
    spr.scale.set(1.45, 0.36, 1);
    return spr;
  }

  function build() {
    // guide ring
    var guide = new THREE.Mesh(
      new THREE.TorusGeometry(R, 0.006, 6, 200),
      new THREE.MeshBasicMaterial({
        color: new THREE.Color(palette.onSolid),
        transparent: true,
        opacity: 0.14
      })
    );
    root.add(guide);

    // proportional phase arcs
    PHASES.forEach(function (ph) {
      var arc = (ph.len / 28) * Math.PI * 2 - 0.05;
      var mat = new THREE.MeshBasicMaterial({
        color: new THREE.Color(palette[ph.key]),
        transparent: true,
        opacity: 0.4
      });
      var mesh = new THREE.Mesh(new THREE.TorusGeometry(R, 0.034, 8, 96, arc), mat);
      mesh.rotation.z = angleForDay(ph.start);
      mesh.userData.phase = ph.key;
      root.add(mesh);
      segments.push(mesh);
    });

    // day ticks (28), longer at phase starts
    var tickMat = new THREE.MeshBasicMaterial({
      color: new THREE.Color(palette.onSolid),
      transparent: true,
      opacity: 0.22
    });
    var phaseStarts = { 1: 1, 6: 1, 14: 1, 16: 1 };
    for (var i = 1; i <= 28; i++) {
      var a = angleForDay(i);
      var tick = new THREE.Mesh(
        new THREE.BoxGeometry(0.012, phaseStarts[i] ? 0.14 : 0.06, 0.012),
        tickMat
      );
      tick.position.set(Math.cos(a) * (R + 0.16), Math.sin(a) * (R + 0.16), 0);
      tick.rotation.z = a - Math.PI / 2;
      root.add(tick);
    }

    // hormone curves riding outside the ring
    function hormoneTube(points, baseOffset) {
      var pts = [];
      for (var d = 1; d <= 28; d++) {
        pts.push(ringPoint(d, R + baseOffset + track(d, points) * 0.55, 0));
      }
      var curve = new THREE.CatmullRomCurve3(pts, true, 'catmullrom', 0.6);
      return new THREE.TubeGeometry(curve, 220, 0.014, 6, true);
    }
    eCurve = new THREE.Mesh(
      hormoneTube(ESTROGEN, 0.3),
      new THREE.MeshBasicMaterial({
        color: new THREE.Color(palette.follicular),
        transparent: true,
        opacity: 0.85
      })
    );
    root.add(eCurve);
    pCurve = new THREE.Mesh(
      hormoneTube(PROGESTERONE, 1.02),
      new THREE.MeshBasicMaterial({
        color: new THREE.Color(palette.luteal),
        transparent: true,
        opacity: 0.85
      })
    );
    root.add(pCurve);

    // hormone markers riding the curves at the current day
    eMarker = new THREE.Mesh(
      new THREE.SphereGeometry(0.05, 16, 16),
      new THREE.MeshBasicMaterial({ color: new THREE.Color(palette.onSolid) })
    );
    root.add(eMarker);
    pMarker = new THREE.Mesh(
      new THREE.SphereGeometry(0.05, 16, 16),
      new THREE.MeshBasicMaterial({ color: new THREE.Color(palette.luteal) })
    );
    root.add(pMarker);

    // LH-surge flash at the ovulation point of the estrogen curve
    lhGlow = new THREE.Mesh(
      new THREE.SphereGeometry(0.1, 18, 18),
      new THREE.MeshBasicMaterial({
        color: new THREE.Color(palette.ovulatory),
        transparent: true,
        opacity: 0
      })
    );
    lhGlow.position.copy(ringPoint(14, R + 0.3 + track(14, ESTROGEN) * 0.55, 0.05));
    root.add(lhGlow);

    // uterine lining: sheds, rebuilds, thins
    lining = new THREE.Mesh(
      new THREE.CircleGeometry(0.95, 48),
      new THREE.MeshBasicMaterial({
        color: new THREE.Color(palette.menstrual),
        transparent: true,
        opacity: 0.5,
        depthWrite: false
      })
    );
    lining.position.z = -0.06;
    root.add(lining);

    // follicle, upper-right of centre; grows, releases, becomes corpus luteum
    follicle = new THREE.Mesh(
      new THREE.SphereGeometry(0.5, 24, 24),
      new THREE.MeshBasicMaterial({
        color: new THREE.Color(palette.follicular),
        transparent: true,
        opacity: 0.9
      })
    );
    follicle.position.set(0.52, 0.6, 0.12);
    root.add(follicle);

    // the egg, released at ovulation
    egg = new THREE.Mesh(
      new THREE.SphereGeometry(0.1, 18, 18),
      new THREE.MeshBasicMaterial({
        color: new THREE.Color(palette.onSolid),
        transparent: true,
        opacity: 0
      })
    );
    egg.position.copy(follicle.position);
    root.add(egg);

    // the day traveller on the ring
    dot = new THREE.Mesh(
      new THREE.SphereGeometry(0.095, 24, 24),
      new THREE.MeshBasicMaterial({ color: new THREE.Color(palette.onSolid) })
    );
    dotGlow = new THREE.Mesh(
      new THREE.SphereGeometry(0.26, 24, 24),
      new THREE.MeshBasicMaterial({
        color: new THREE.Color(palette.onSolid),
        transparent: true,
        opacity: 0.2
      })
    );
    root.add(dot);
    root.add(dotGlow);

    // phase labels just inside the ring
    PHASES.forEach(function (ph) {
      var spr = makeLabel(ph.label, palette[ph.key]);
      var p = ringPoint(ph.mid, 1.72, 0.1);
      spr.position.copy(p);
      spr.userData.phase = ph.key;
      root.add(spr);
      labelSprites.push(spr);
    });

    // dust (fewer points on small screens so phones stay smooth)
    var N = window.innerWidth < 680 ? 240 : 520;
    var pos = new Float32Array(N * 3);
    for (var j = 0; j < N; j++) {
      var r = 3.1 + Math.random() * 2.4;
      var t = Math.random() * Math.PI * 2;
      pos[j * 3] = Math.cos(t) * r;
      pos[j * 3 + 1] = Math.sin(t) * r * 0.62;
      pos[j * 3 + 2] = (Math.random() - 0.5) * 1.6;
    }
    var g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
    particles = new THREE.Points(
      g,
      new THREE.PointsMaterial({
        color: new THREE.Color(palette.faint),
        size: 0.018,
        transparent: true,
        opacity: 0.4,
        depthWrite: false
      })
    );
    root.add(particles);
  }
  build();

  function paint() {
    segments.forEach(function (m) {
      m.material.color.set(palette[m.userData.phase]);
    });
    if (eCurve) eCurve.material.color.set(palette.follicular);
    if (pCurve) pCurve.material.color.set(palette.luteal);
    if (pMarker) pMarker.material.color.set(palette.luteal);
    if (lhGlow) lhGlow.material.color.set(palette.ovulatory);
    if (lining) lining.material.color.set(palette.menstrual);
    if (dot) dot.material.color.set(palette.onSolid);
    if (dotGlow) dotGlow.material.color.set(palette.onSolid);
    if (particles) particles.material.color.set(palette.faint);
    labelSprites.forEach(function (s) {
      s.material.color.set(palette[s.userData.phase]);
    });
  }

  // ---- step state ---------------------------------------------------------
  var step = 0;
  var currentDay = stepDays[0];
  var autoTimer = null;
  var userTookOver = false;
  var visible = false;

  function setStep(i, manual) {
    step = Math.max(0, Math.min(3, i));
    if (manual) {
      userTookOver = true;
      stopAuto();
    }
    steps.forEach(function (btn, idx) {
      var on = idx === step;
      btn.classList.toggle('is-active', on);
      btn.setAttribute('aria-current', on ? 'step' : 'false');
    });
    if (manual && reduce.matches === false) loop();
  }

  function startAuto() {
    if (userTookOver || reduce.matches || autoTimer) return;
    autoTimer = window.setInterval(function () {
      if (!visible || document.hidden) return;
      if (step >= 3) {
        stopAuto();
        return;
      }
      setStep(step + 1, false);
    }, 4200);
  }
  function stopAuto() {
    if (autoTimer) {
      window.clearInterval(autoTimer);
      autoTimer = null;
    }
  }

  steps.forEach(function (btn, idx) {
    btn.addEventListener('click', function () { setStep(idx, true); });
  });

  // pointer parallax, gentle and clamped (fine pointers only)
  var pointer = { x: 0, y: 0, tx: 0, ty: 0 };
  function onMove(e) {
    var r = canvas.getBoundingClientRect();
    var px = (e.clientX - r.left) / r.width - 0.5;
    var py = (e.clientY - r.top) / r.height - 0.5;
    pointer.tx = Math.max(-0.5, Math.min(0.5, px));
    pointer.ty = Math.max(-0.4, Math.min(0.4, py));
  }
  if (window.matchMedia('(pointer:fine)').matches) {
    canvas.addEventListener('pointermove', onMove, { passive: true });
  }
  canvas.addEventListener('pointerleave', function () {
    pointer.tx = 0;
    pointer.ty = 0;
  });

  // Aspect-aware framing: the stage column can be near-square or portrait,
  // so the camera distance grows as the canvas narrows. EXTENT is the
  // half-size that must always fit (progesterone curve reaches ~3.8).
  var EXTENT = 3.95;
  var HALF_FOV_TAN = Math.tan((38 * Math.PI) / 360);
  var frameZ = EXTENT / HALF_FOV_TAN;
  var framedOnce = false;
  function resize() {
    var w = canvas.clientWidth || 480;
    var h = canvas.clientHeight || 480;
    renderer.setSize(w, h, false);
    camera.aspect = w / h;
    camera.updateProjectionMatrix();
    frameZ = (EXTENT / HALF_FOV_TAN) / Math.min(1, camera.aspect);
    if (!framedOnce) {
      framedOnce = true;
      camera.position.z = frameZ;
    }
  }
  if (window.ResizeObserver) {
    new ResizeObserver(resize).observe(canvas);
  } else {
    window.addEventListener('resize', resize);
  }
  resize();

  var clock = new THREE.Clock();
  var raf = 0;
  var _cA = new THREE.Color();
  var _cB = new THREE.Color();
  var eggTarget = ringPoint(14, R, 0.1);

  function phaseIndexForDay(day) {
    for (var i = PHASES.length - 1; i >= 0; i--) {
      if (day >= PHASES[i].start) return i;
    }
    return 0;
  }

  function frame() {
    if (!visible || document.hidden) {
      raf = 0;
      return;
    }
    var t = clock.getElapsedTime();

    // ease the traveller toward the step's day
    var target = stepDays[step];
    currentDay += (target - currentDay) * 0.045;
    if (Math.abs(target - currentDay) < 0.01) currentDay = target;
    var day = currentDay;
    var phaseIdx = phaseIndexForDay(day);

    // traveller on the ring
    var dp = ringPoint(day, R, 0.02);
    dot.position.copy(dp);
    dotGlow.position.copy(dp);
    dot.scale.setScalar(1 + Math.sin(t * 2.4) * 0.07);
    dotGlow.scale.setScalar(1 + Math.sin(t * 2.4) * 0.12);

    // phase arcs: the current phase glows, neighbours stay quiet
    segments.forEach(function (m, i) {
      var on = i === phaseIdx;
      m.material.opacity += ((on ? 0.95 : 0.38) - m.material.opacity) * 0.08;
    });

    // hormone markers ride their curves at the current day
    eMarker.position.copy(
      ringPoint(day, R + 0.3 + track(day, ESTROGEN) * 0.55, 0)
    );
    pMarker.position.copy(
      ringPoint(day, R + 1.02 + track(day, PROGESTERONE) * 0.55, 0)
    );

    // LH flash around ovulation
    var lh = Math.max(0, 1 - Math.abs(day - 14) / 1.6);
    lhGlow.material.opacity = lh * (0.55 + Math.sin(t * 6) * 0.2);
    lhGlow.scale.setScalar(1 + lh * (0.5 + Math.sin(t * 6) * 0.15));

    // lining: sheds (days 1-5), rebuilds, holds, thins late luteal
    var liningScale = track(day, [[1, 0.95], [3, 0.62], [5, 0.38], [8, 0.66], [13, 0.92], [15, 0.98], [24, 0.95], [28, 0.7]]);
    lining.scale.set(liningScale, liningScale, 1);
    lining.material.opacity = 0.34 + liningScale * 0.22;

    // follicle: grows through follicular phase, then corpus luteum
    var folScale = track(day, [[1, 0.02], [5, 0.05], [8, 0.3], [11, 0.55], [13, 0.78], [14, 0.82], [16, 0.6], [20, 0.52], [28, 0.3]]);
    follicle.scale.setScalar(Math.max(0.02, folScale));
    var lutealBlend = track(day, [[13, 0], [15, 1]]);
    follicle.material.color
      .copy(_cA.set(palette.follicular))
      .lerp(_cB.set(palette.luteal), lutealBlend);
    follicle.material.opacity = 0.25 + folScale * 0.75;

    // egg release: follicle -> ring point at day 14, then gone
    var ep = Math.max(0, Math.min(1, (day - 13.7) / 1.2));
    egg.position.lerpVectors(follicle.position, eggTarget, ep);
    egg.position.z += Math.sin(ep * Math.PI) * 0.35;
    egg.material.opacity =
      day > 13.4 && day < 15.6 ? Math.sin(((day - 13.4) / 2.2) * Math.PI) : 0;
    egg.scale.setScalar(0.7 + ep * 0.5);

    // phase labels: current phase fully lit, others quiet
    labelSprites.forEach(function (s, i) {
      var targetO = i === phaseIdx ? 1 : 0.42;
      s.material.opacity += (targetO - s.material.opacity) * 0.08;
    });

    // camera breathes with the step, never jumps
    var camZ = frameZ - phaseIdx * 0.15;
    camera.position.z += (camZ - camera.position.z) * 0.04;
    pointer.x += (pointer.tx - pointer.x) * 0.05;
    pointer.y += (pointer.ty - pointer.y) * 0.05;
    root.rotation.z = pointer.x * 0.18;
    root.rotation.x = -0.52 + pointer.y * 0.14;
    particles.rotation.z = t * 0.012;

    renderer.render(scene, camera);
    raf = requestAnimationFrame(frame);
  }

  function loop() {
    if (!raf) raf = requestAnimationFrame(frame);
  }

  if (window.IntersectionObserver) {
    new IntersectionObserver(
      function (entries) {
        visible = entries[0].isIntersecting;
        if (visible) {
          loop();
          startAuto();
        } else {
          stopAuto();
          if (raf) {
            cancelAnimationFrame(raf);
            raf = 0;
          }
        }
      },
      { threshold: 0.15 }
    ).observe(canvas);
  } else {
    visible = true;
    loop();
    startAuto();
  }

  document.addEventListener('visibilitychange', function () {
    if (document.hidden) {
      if (raf) {
        cancelAnimationFrame(raf);
        raf = 0;
      }
      stopAuto();
    } else if (visible) {
      loop();
      startAuto();
    }
  });

  // live theme swap: re-read tokens and repaint, no reload
  if (window.MutationObserver) {
    new MutationObserver(function () {
      readTokens();
      paint();
    }).observe(document.documentElement, {
      attributes: true,
      attributeFilter: ['data-theme']
    });
  }

  setStep(0, false);
})();
