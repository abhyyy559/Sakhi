/* Sakhi — "inside the body: a whole menstrual cycle, in 3D".
 *
 * A cartoon x-ray anatomy model, built to explain what actually happens
 * inside the body: the uterine lining sheds and rebuilds, a follicle
 * grows in the ovary, an LH surge releases the egg, the egg travels down
 * the fallopian tube and dissolves, the follicle becomes the corpus
 * luteum, hormones rise and fall, and the lining sheds again.
 *
 * Education, not measurement: a typical 28-day pattern, honestly
 * labelled. Real cycles vary in length and timing. No network, no
 * analytics, no external assets. Falls back to a static SVG diagram when
 * WebGL is missing or the user prefers reduced motion.
 */
(function () {
  var canvas = document.getElementById('story3d');
  if (!canvas) return;

  var reduce = window.matchMedia('(prefers-reduced-motion: reduce)');
  var THREE = window.THREE;
  var steps = Array.prototype.slice.call(
    document.querySelectorAll('[data-story-step]')
  );

  // ---- cycle model -------------------------------------------------------
  var stepDays = [3, 9.5, 14, 21.5];
  var ESTROGEN = [[1, .15], [5, .18], [8, .42], [11, .68], [13, .9], [14, .97], [16, .55], [19, .5], [22, .6], [25, .45], [28, .16]];
  var PROGESTERONE = [[1, .08], [5, .06], [13, .1], [15, .25], [18, .85], [21, .95], [24, .8], [27, .35], [28, .12]];
  var PHASES = [
    { name: 'Menstrual', until: 5 },
    { name: 'Follicular', until: 13 },
    { name: 'Ovulatory', until: 15 },
    { name: 'Luteal', until: 28 }
  ];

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
  function clamp01(x) { return Math.max(0, Math.min(1, x)); }
  function phaseIndexForDay(day) {
    for (var i = 0; i < PHASES.length; i++) {
      if (day <= PHASES[i].until) return i;
    }
    return 3;
  }
  // ---- timeline state ------------------------------------------------------
  var step = 0;
  var day = stepDays[0];
  var playing = false;
  var hold = false;
  var autoStarted = false;
  var visible = false;

  var playBtn = document.getElementById('cyclePlay');
  var slider = document.getElementById('cycleDay');
  var dayLabel = document.getElementById('cycleDayLabel');
  var captionEl = document.getElementById('cycleCaption');
  var meterE = document.getElementById('meterE');
  var meterP = document.getElementById('meterP');

  var CAPTIONS = [
    [1, 'Period days: the thickened lining sheds and flows out through the cervix. Estrogen and progesterone are low.'],
    [6, 'Follicular days: a follicle grows in the ovary and estrogen rises, rebuilding the lining.'],
    [14, 'Ovulation: an LH surge pops the egg out of the follicle, and the tube sweeps it in.'],
    [15, 'The egg travels down the fallopian tube toward the uterus.'],
    [18, 'Luteal days: the follicle becomes the corpus luteum and progesterone maintains the lining.'],
    [26, 'If no pregnancy, both hormones fall, the lining breaks down — and the next period starts.']
  ];
  var lastShownKey = '';

  function syncDom(d) {
    var di = Math.round(d);
    if (slider && Number(slider.value) !== d) slider.value = String(d);
    var pi = phaseIndexForDay(di);
    var phaseName = PHASES[pi].name;
    var key = di + ':' + pi;
    if (key === lastShownKey) return;
    lastShownKey = key;
    steps.forEach(function (btn, idx) {
      btn.classList.toggle('is-active', idx === pi);
      btn.setAttribute('aria-current', idx === pi ? 'step' : 'false');
    });
    if (dayLabel) dayLabel.textContent = 'Day ' + di + ' · ' + phaseName;
    if (slider) slider.setAttribute('aria-valuetext', 'Day ' + di + ', ' + phaseName + ' phase');
    // The hero's oversized day numeral is part of the scene, not a second control.
    var dayMarks = document.querySelectorAll('[data-cycle-day]');
    for (var k = 0; k < dayMarks.length; k++) dayMarks[k].textContent = di;
    var phaseMarks = document.querySelectorAll('[data-cycle-phase]');
    for (var m = 0; m < phaseMarks.length; m++) phaseMarks[m].textContent = phaseName;
    if (captionEl) {
      var text = CAPTIONS[0][1];
      for (var i = 0; i < CAPTIONS.length; i++) {
        if (di >= CAPTIONS[i][0]) text = CAPTIONS[i][1];
      }
      captionEl.textContent = text;
    }
    if (meterE) meterE.style.width = Math.round(track(d, ESTROGEN) * 100) + '%';
    if (meterP) meterP.style.width = Math.round(track(d, PROGESTERONE) * 100) + '%';
  }

  function setPlaying(on) {
    playing = on;
    if (!on) hold = true;
    if (playBtn) {
      playBtn.textContent = on ? '❚❚ Pause' : '▶ Play the cycle';
      playBtn.setAttribute('aria-pressed', String(on));
    }
  }
  if (playBtn) {
    playBtn.addEventListener('click', function () {
      autoStarted = true;
      setPlaying(!playing);
      if (playing) hold = false;
      loop();
    });
  }
  if (slider) {
    slider.addEventListener('input', function () {
      autoStarted = true;
      setPlaying(false);
      hold = true;
      day = parseFloat(slider.value);
      syncDom(day);
      if (renderer) loop();
    });
  }

  function setStep(i, manual) {
    hold = false;
    step = Math.max(0, Math.min(3, i));
    if (!renderer) {
      day = stepDays[step];
      syncDom(day);
    } else if (manual) {
      loop();
    }
  }
  steps.forEach(function (btn, idx) {
    btn.addEventListener('click', function () {
      autoStarted = true;
      setPlaying(false);
      setStep(idx, true);
    });
  });

  // Keep day selection, text and meters available without motion or WebGL.
  function fallback() {
    if (playBtn) playBtn.hidden = true;
    syncDom(day);
    var stage = canvas.closest('.story-stage') || canvas.parentElement;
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
  camera.position.set(0, 0.3, 9);

  scene.add(new THREE.HemisphereLight(0xfff5ee, 0x8a5a6a, 0.8));
  var key = new THREE.DirectionalLight(0xffffff, 0.72);
  key.position.set(3, 4, 5);
  scene.add(key);
  var rim = new THREE.DirectionalLight(0xffc2d2, 0.28);
  rim.position.set(-4, 1.5, 2.5);
  scene.add(rim);

  var root = new THREE.Group();
  root.position.y = 0.35;
  root.rotation.x = -0.12;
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
      onSolid: v('--on-solid', '#FDF7F4')
    };
  }
  readTokens();

  function std(color, opacity) {
    return new THREE.MeshStandardMaterial({
      color: new THREE.Color(color),
      roughness: 0.95,
      metalness: 0,
      transparent: opacity < 1,
      opacity: opacity
    });
  }

  var lining, follicle, egg, lhGlow, shedPoints, shedSeeds = [];
  var eggCurve, labelFollicle, labelEgg, labelLuteum;
  var labelSprites = [];
  var staticLabels = [];

  function makeLabel(text, colorHex, scale) {
    var c = document.createElement('canvas');
    c.width = 512;
    c.height = 128;
    var ctx = c.getContext('2d');
    ctx.font = '600 52px Inter, Arial, sans-serif';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.shadowColor = 'rgba(20,10,16,.6)';
    ctx.shadowBlur = 12;
    ctx.shadowOffsetY = 2;
    ctx.fillStyle = '#ffffff';
    ctx.fillText(text, 256, 64);
    var tex = new THREE.CanvasTexture(c);
    tex.anisotropy = 4;
    var spr = new THREE.Sprite(
      new THREE.SpriteMaterial({
        map: tex,
        color: new THREE.Color(colorHex),
        transparent: true,
        opacity: 0.92,
        depthWrite: false
      })
    );
    var s = scale || 1;
    spr.scale.set(1.12 * s, 0.28 * s, 1);
    root.add(spr);
    labelSprites.push(spr);
    return spr;
  }

  // Uterus profile shared by the outer wall and the lining (lathe points).
  var uterusProfile = [
    [0.001, -1.12], [0.16, -1.08], [0.3, -0.92], [0.46, -0.62], [0.58, -0.28],
    [0.64, 0.08], [0.62, 0.42], [0.52, 0.72], [0.34, 0.94], [0.001, 1.04]
  ].map(function (p) { return new THREE.Vector2(p[0], p[1]); });

  var FOLLICLE_POS = new THREE.Vector3(1.52, 0.08, 0.18);

  function build() {
    // uterine lining (inner, seen through the half-cut outer wall)
    lining = new THREE.Mesh(
      new THREE.LatheGeometry(uterusProfile, 64, Math.PI / 2, Math.PI),
      std(palette.menstrual, 1)
    );
    lining.material.side = THREE.DoubleSide;
    lining.position.y = 0.15;
    lining.renderOrder = 1;
    root.add(lining);

    // outer uterus wall, cut in half so the cavity is open to the camera
    var outer = new THREE.Mesh(
      new THREE.LatheGeometry(uterusProfile, 64, Math.PI / 2, Math.PI),
      std('#8E2145', 1)
    );
    outer.material.side = THREE.DoubleSide;
    outer.position.y = 0.15;
    outer.scale.setScalar(1.12);
    root.add(outer);

    // the two cut edges: a thin, pale section line down each side
    function cutEdge(profile, scale, dy, color, opacity) {
      var pts = profile.map(function (p) {
        return new THREE.Vector3(p.x * scale, p.y + dy, 0);
      });
      var ptsL = pts.map(function (p) { return new THREE.Vector3(-p.x, p.y, p.z); });
      var mat = new THREE.LineBasicMaterial({ color: color, transparent: true, opacity: opacity });
      root.add(new THREE.Line(new THREE.BufferGeometry().setFromPoints(pts), mat));
      root.add(new THREE.Line(new THREE.BufferGeometry().setFromPoints(ptsL), mat));
    }
    cutEdge(uterusProfile, 1.12, 0.15, '#E9A3B8', 0.38);
    cutEdge(uterusProfile, 1.0, 0.15, '#FFE0E9', 0.22);

    // cervix + a short vaginal cuff, opened toward the camera
    var cervix = new THREE.Mesh(
      new THREE.CylinderGeometry(0.14, 0.17, 0.38, 24, 1, true, Math.PI / 2, Math.PI),
      std('#CE5A74', 0.95)
    );
    cervix.material.side = THREE.DoubleSide;
    cervix.position.y = -1.1;
    root.add(cervix);

    // fallopian tubes with finger-like fimbriae at the ovary end
    var tubeColor = std('#FF9FBB', 0.6);
    tubeColor.depthWrite = false;
    function mirror(pts) {
      return pts.map(function (p) { return new THREE.Vector3(-p.x, p.y, p.z); });
    }
    var tubePtsR = [
      new THREE.Vector3(0.42, 1.05, 0),
      new THREE.Vector3(0.88, 1.3, 0),
      new THREE.Vector3(1.32, 1.22, 0),
      new THREE.Vector3(1.62, 0.82, 0.02),
      new THREE.Vector3(1.66, 0.42, 0.06)
    ];
    var tubeCurveR = new THREE.CatmullRomCurve3(tubePtsR);
    [tubeCurveR, new THREE.CatmullRomCurve3(mirror(tubePtsR))].forEach(function (curve) {
      var tube = new THREE.Mesh(new THREE.TubeGeometry(curve, 48, 0.085, 10, false), tubeColor);
      tube.renderOrder = 3;
      root.add(tube);
      // the lumen, so the egg has a visible path even through the tube wall
      var lumen = new THREE.Line(
        new THREE.BufferGeometry().setFromPoints(curve.getPoints(48)),
        new THREE.LineBasicMaterial({ color: '#FFE3EA', transparent: true, opacity: 0.38, depthWrite: false })
      );
      root.add(lumen);
    });
    for (var f = 0; f < 4; f++) {
      [-1, 1].forEach(function (side) {
        var cone = new THREE.Mesh(new THREE.ConeGeometry(0.04, 0.24, 8), std('#FF9FBB', 0.95));
        var spread = (f - 1.5) * 0.16;
        cone.position.set(side * (1.66 + spread * 0.4), 0.3 - Math.abs(spread) * 0.4, 0.06 + spread * 0.5);
        cone.rotation.set(spread * 1.4, 0, side * (2.6 + spread));
        root.add(cone);
      });
    }

    // ovaries with small resting follicle bumps
    [1, -1].forEach(function (side) {
      var ovary = new THREE.Mesh(new THREE.SphereGeometry(0.36, 28, 22), std('#ECA86E', 1));
      ovary.scale.set(1.25, 0.88, 0.85);
      ovary.position.set(side * 1.66, -0.24, 0);
      root.add(ovary);
      for (var b = 0; b < 4; b++) {
        var bump = new THREE.Mesh(new THREE.SphereGeometry(0.075, 14, 12), std('#E8A265', 1));
        var ba = b * 1.7 + side;
        bump.position.set(
          side * 1.66 + Math.cos(ba) * 0.34,
          -0.24 + Math.sin(ba) * 0.22,
          0.16 + (b % 2) * 0.12
        );
        root.add(bump);
      }
    });

    // the growing follicle (right ovary, facing the tube opening)
    follicle = new THREE.Mesh(new THREE.SphereGeometry(0.3, 26, 22), std(palette.follicular, 0.95));
    follicle.position.copy(FOLLICLE_POS);
    root.add(follicle);

    // LH-surge flash where the egg pops out (soft sprite, not a solid disc)
    function glowTexture() {
      var c = document.createElement('canvas');
      c.width = c.height = 128;
      var x = c.getContext('2d');
      var g = x.createRadialGradient(64, 64, 0, 64, 64, 64);
      g.addColorStop(0, 'rgba(255,255,255,.95)');
      g.addColorStop(.4, 'rgba(255,255,255,.38)');
      g.addColorStop(1, 'rgba(255,255,255,0)');
      x.fillStyle = g;
      x.fillRect(0, 0, 128, 128);
      return new THREE.CanvasTexture(c);
    }
    lhGlow = new THREE.Sprite(
      new THREE.SpriteMaterial({
        map: glowTexture(),
        color: new THREE.Color(palette.ovulatory),
        transparent: true,
        opacity: 0,
        depthWrite: false,
        blending: THREE.AdditiveBlending
      })
    );
    lhGlow.scale.set(1.5, 1.5, 1);
    lhGlow.position.copy(FOLLICLE_POS);
    root.add(lhGlow);

    // egg journey: follicle -> tube opening -> along the tube -> uterus
    var eggPts = [FOLLICLE_POS.clone(), new THREE.Vector3(1.64, 0.34, 0.08)];
    [1, 0.8, 0.6, 0.4, 0.2, 0].forEach(function (t) {
      eggPts.push(tubeCurveR.getPoint(t));
    });
    eggPts.push(new THREE.Vector3(0.2, 0.85, 0));
    eggPts.push(new THREE.Vector3(0, 0.55, 0));
    eggCurve = new THREE.CatmullRomCurve3(eggPts);
    egg = new THREE.Mesh(
      new THREE.SphereGeometry(0.11, 20, 18),
      std('#FFF3D6', 0)
    );
    egg.material.emissive = new THREE.Color('#FFD9A0');
    egg.material.emissiveIntensity = 0.55;
    egg.position.copy(FOLLICLE_POS);
    root.add(egg);

    // shed lining droplets (menstrual days)
    var N = 110;
    var pos = new Float32Array(N * 3);
    for (var j = 0; j < N; j++) {
      shedSeeds.push({ seed: Math.random(), x: (Math.random() - 0.5), z: (Math.random() - 0.5) * 0.3 });
    }
    var g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(pos, 3).setUsage(THREE.DynamicDrawUsage));
    shedPoints = new THREE.Points(
      g,
      new THREE.PointsMaterial({
        color: new THREE.Color('#E0576F'),
        size: 0.05,
        transparent: true,
        opacity: 0,
        depthWrite: false
      })
    );
    root.add(shedPoints);

    // labels
    function place(text, hex, x, y, z, scale) {
      var s = makeLabel(text, hex, scale);
      s.position.set(x, y, z || 0);
      return s;
    }
    staticLabels.push(place('Uterus', '#F5C6D4', 0, 1.66, 0));
    staticLabels.push(place('Uterine lining', '#FFFFFF', -1.52, -0.76, 0));
    staticLabels.push(place('Fallopian tube', '#F5C6D4', 1.12, 1.66, 0));
    staticLabels.push(place('Ovary', '#FBD9B5', 1.72, -0.98, 0));
    labelFollicle = place('Follicle', '#7BC9A6', 2.45, 0.03, 0.2, 0.72);
    labelLuteum = place('Corpus luteum', '#C3B8E4', 2.45, 0.03, 0.2, 0.72);
    labelEgg = place('Egg', '#FFF3D6', 2.0, 0.95, 0.1, 0.85);
  }
  build();

  function paint() {
    if (lining) lining.material.color.set(palette.menstrual);
    if (lhGlow) lhGlow.material.color.set(palette.ovulatory);
  }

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

  // Aspect-aware framing so the whole anatomy always fits the stage.
  var EXTENT = 3.05;
  var SIDE_EXTENT = 2.42;
  var HALF_FOV_TAN = Math.tan((38 * Math.PI) / 360);
  var frameZ = EXTENT / HALF_FOV_TAN;
  var baseFrameZ = frameZ;
  var framedOnce = false;
  var compact = false;

  // One camera move per phase: wide in the uterus, close on the ovary at
  // ovulation, then back out as the egg travels the tube.
  var lookAt = new THREE.Vector3(0, 0.42, 0);
  var CAM = [
    [1, 1.0, 0, 0.15, 0, 0.15],
    [5, 1.0, 0, 0.15, 0, 0.15],
    [7.5, 0.95, 0.05, 0.24, 0.08, 0.26],
    [10.5, 0.9, 0.14, 0.32, 0.16, 0.34],
    [13, 0.83, 0.24, 0.38, 0.26, 0.39],
    [14, 0.79, 0.3, 0.4, 0.3, 0.4],
    [15, 0.79, 0.3, 0.4, 0.3, 0.4],
    [16.5, 0.86, 0.2, 0.36, 0.16, 0.34],
    [19.5, 0.96, 0.06, 0.28, 0.04, 0.24],
    [22, 1.0, 0, 0.2, 0, 0.2],
    [25, 1.0, 0, 0.15, 0, 0.15],
    [28, 1.0, 0, 0.15, 0, 0.15]
  ];
  function camAt(d) {
    var a = CAM[0], b = CAM[CAM.length - 1];
    for (var i = 1; i < CAM.length; i++) {
      if (d <= CAM[i][0]) {
        a = CAM[i - 1];
        b = CAM[i];
        var t = clamp01((d - a[0]) / (b[0] - a[0]));
        t = (1 - Math.cos(t * Math.PI)) / 2;
        return {
          zoom: a[1] + (b[1] - a[1]) * t,
          x: a[2] + (b[2] - a[2]) * t,
          y: a[3] + (b[3] - a[3]) * t,
          lx: a[4] + (b[4] - a[4]) * t,
          ly: a[5] + (b[5] - a[5]) * t
        };
      }
    }
    return { zoom: b[1], x: b[2], y: b[3], lx: b[4], ly: b[5] };
  }

  function resize() {
    var w = canvas.clientWidth || 480;
    var h = canvas.clientHeight || 480;
    renderer.setSize(w, h, false);
    camera.aspect = w / h;
    camera.updateProjectionMatrix();
    // Fit the height on wide stages, but let a portrait stage fill its width
    // instead of shrinking the anatomy to a postage stamp.
    frameZ = Math.max(
      EXTENT / HALF_FOV_TAN,
      SIDE_EXTENT / (HALF_FOV_TAN * camera.aspect)
    );
    baseFrameZ = frameZ;
    compact = w < 560;
    if (!compact) {
      for (var i = 0; i < staticLabels.length; i++) staticLabels[i].material.opacity = 0.92;
    }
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

  function frame() {
    if (!visible || document.hidden) {
      raf = 0;
      return;
    }
    var dt = Math.min(0.05, clock.getDelta());
    var t = clock.elapsedTime;

    if (playing) {
      day += dt * 1.1; // ~25s per cycle
      if (day > 28.4) day = 1 + (day - 28.4);
      step = phaseIndexForDay(day);
    } else if (!hold) {
      var target = stepDays[step];
      day += (target - day) * 0.045;
      if (Math.abs(target - day) < 0.01) day = target;
    }
    var pi = phaseIndexForDay(day);
    if (!playing && !hold) {
      // keep step buttons honest while easing (no DOM churn unless changed)
      if (pi !== step && Math.abs(day - stepDays[step]) < 0.6) step = pi;
    }
    syncDom(day);

    // lining thickness: sheds, rebuilds, holds, thins
    var liningScale = track(day, [[1, 0.95], [3, 0.66], [5, 0.45], [8, 0.62], [13, 0.85], [16, 0.9], [24, 0.88], [28, 0.72]]);
    lining.scale.set(liningScale, liningScale, 1);
    lining.material.opacity = 1;
    // late luteal: the lining dulls as it gets ready to break down
    var dull = track(day, [[23, 0], [26.5, 1], [28.4, 1]]);
    lining.material.color
      .copy(_cA.set(palette.menstrual))
      .lerp(_cB.set('#7C1236'), dull * 0.62);

    // follicle growth, then corpus luteum
    var folScale = track(day, [[1, 0.04], [5, 0.08], [8, 0.34], [11, 0.6], [13, 0.82], [14, 0.88], [16, 0.66], [20, 0.58], [28, 0.36]]);
    follicle.scale.setScalar(Math.max(0.03, folScale));
    var lutealBlend = track(day, [[13.5, 0], [15.5, 1]]);
    follicle.material.color
      .copy(_cA.set(palette.follicular))
      .lerp(_cB.set(palette.luteal), lutealBlend);
    labelFollicle.material.opacity = day > 4.5 && day < 15.15 ? 0.95 : 0;
    labelLuteum.material.opacity = day > 15.15 && day < 27.5 ? 0.95 : 0;

    // LH flash at release
    var lh = Math.max(0, 1 - Math.abs(day - 14) / 1.5);
    lhGlow.material.opacity = lh * (0.5 + Math.sin(t * 6) * 0.14);
    var lhScale = 1.3 + lh * (0.55 + Math.sin(t * 6) * 0.12);
    lhGlow.scale.set(lhScale, lhScale, 1);

    // egg: release, travel the tube, dissolve in the uterus
    var eggT = track(day, [[13.7, 0], [14.3, 0.1], [17.5, 0.82], [19, 0.97], [20.5, 1]]);
    eggCurve.getPoint(eggT, egg.position);
    var eggOpIn = clamp01((day - 13.6) / 0.5);
    var eggOpOut = clamp01((20.6 - day) / 1.2);
    egg.material.opacity = Math.min(eggOpIn, eggOpOut);
    var eggShrink = day > 18.5 ? Math.max(0.15, 1 - (day - 18.5) / 2.5) : 1;
    egg.scale.setScalar(eggShrink);
    egg.visible = egg.material.opacity > 0.01;
    labelEgg.position.copy(egg.position).add(new THREE.Vector3(0.5, 0.3, 0));
    labelEgg.material.opacity = egg.visible && day > 14.35 && day < 17.6 ? 0.95 : 0;

    // shedding droplets during menstrual days (and a hint late in luteal)
    var shed = track(day, [[1, 1], [4, 1], [6.5, 0], [26, 0], [28, 0.6]]);
    var sp = shedPoints.geometry.attributes.position;
    for (var j = 0; j < shedSeeds.length; j++) {
      var sd = shedSeeds[j];
      var life = (sd.seed + day * 0.55) % 1;
      var y = 0.8 - life * 2.9;
      var narrow = y < -1.0 ? 0.35 : 1;
      sp.setXYZ(
        j,
        sd.x * 0.62 * liningScale * narrow,
        y,
        sd.z
      );
    }
    sp.needsUpdate = true;
    shedPoints.material.opacity = shed * 0.9;
    shedPoints.visible = shed > 0.02;

    // camera: one deliberate move per phase, eased so it never jumps.
    // Portrait stages keep a fixed wide framing — the labels are off there.
    var cam = camAt(day);
    var zoom = compact ? 1 : cam.zoom;
    var camX = compact ? 0 : cam.x;
    var camY = compact ? 0.15 : cam.y;
    var lookX = compact ? 0 : cam.lx;
    var lookY = compact ? 0.15 : cam.ly;
    var ease = 0.05;
    camera.position.x += (camX - camera.position.x) * ease;
    camera.position.y += (camY - camera.position.y) * ease;
    camera.position.z += (baseFrameZ * zoom - camera.position.z) * ease;
    lookAt.x += (lookX - lookAt.x) * ease;
    lookAt.y += (lookY - lookAt.y) * ease;
    camera.lookAt(lookAt);

    if (compact) {
      for (var ls = 0; ls < labelSprites.length; ls++) labelSprites[ls].material.opacity = 0;
    }

    pointer.x += (pointer.tx - pointer.x) * 0.05;
    pointer.y += (pointer.ty - pointer.y) * 0.05;
    root.rotation.z = pointer.x * 0.1;
    root.rotation.x = -0.12 + pointer.y * 0.07;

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
          if (!autoStarted) {
            autoStarted = true;
            setPlaying(true);
          }
          loop();
        } else {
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
    setPlaying(true);
    loop();
  }

  document.addEventListener('visibilitychange', function () {
    if (document.hidden) {
      if (raf) {
        cancelAnimationFrame(raf);
        raf = 0;
      }
    } else if (visible) {
      loop();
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
  syncDom(day);
})();
