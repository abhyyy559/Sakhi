/* Sakhi — "one data point" story.
 *
 * A small, self-contained Three.js scene: four phase arcs, one data point,
 * a seal at the centre, and a ghost cloud that fades out. Four step buttons
 * drive it; it also advances once while visible, then stops learning nothing.
 *
 * No network, no analytics, no external assets. Falls back to a static SVG
 * when WebGL is missing or the user prefers reduced motion.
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
  camera.position.set(0, 0.55, 7.4);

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

  var order = ['menstrual', 'follicular', 'ovulatory', 'luteal'];
  var segments = [];
  var guide, dot, dotGlow, seal, sealGlow, cloud, cloudLine, particles;
  var trail, coreDisc, cards = [];
  // Per-step base tilt of the whole ring (radians on X): the camera drifts
  // a little at each stage so steps feel like chapters, never hard cuts.
  var stepTilts = [-0.52, -0.66, -0.46, -0.56];

  function build() {
    var R = 2.2;

    guide = new THREE.Mesh(
      new THREE.TorusGeometry(R, 0.006, 6, 180),
      new THREE.MeshBasicMaterial({
        color: new THREE.Color(palette.onSolid),
        transparent: true,
        opacity: 0.14
      })
    );
    root.add(guide);

    order.forEach(function (key, i) {
      var mat = new THREE.MeshBasicMaterial({
        color: new THREE.Color(palette[key]),
        transparent: true,
        opacity: 0.4
      });
      var mesh = new THREE.Mesh(
        new THREE.TorusGeometry(R, 0.032, 8, 96, Math.PI / 2 - 0.1),
        mat
      );
      mesh.rotation.z = i * (Math.PI / 2) + 0.05;
      root.add(mesh);
      segments.push(mesh);
    });

    // hour ticks, so the ring reads as a cycle rather than a logo
    var tickMat = new THREE.MeshBasicMaterial({
      color: new THREE.Color(palette.onSolid),
      transparent: true,
      opacity: 0.22
    });
    for (var i = 0; i < 28; i++) {
      var a = (i / 28) * Math.PI * 2;
      var tick = new THREE.Mesh(
        new THREE.BoxGeometry(0.012, i % 7 === 0 ? 0.13 : 0.06, 0.012),
        tickMat
      );
      tick.position.set(Math.cos(a) * (R + 0.18), Math.sin(a) * (R + 0.18), 0);
      tick.rotation.z = a - Math.PI / 2;
      root.add(tick);
    }

    // phase core: a soft radial glow behind the seal (canvas-generated
    // gradient sprite — no hard disc edge) that takes the colour of the
    // phase the point is currently travelling through
    var glowCanvas = document.createElement('canvas');
    glowCanvas.width = glowCanvas.height = 128;
    var gctx = glowCanvas.getContext('2d');
    var grad = gctx.createRadialGradient(64, 64, 0, 64, 64, 64);
    grad.addColorStop(0, 'rgba(255,255,255,1)');
    grad.addColorStop(0.55, 'rgba(255,255,255,0.45)');
    grad.addColorStop(1, 'rgba(255,255,255,0)');
    gctx.fillStyle = grad;
    gctx.fillRect(0, 0, 128, 128);
    coreDisc = new THREE.Sprite(
      new THREE.SpriteMaterial({
        map: new THREE.CanvasTexture(glowCanvas),
        color: new THREE.Color(palette.menstrual),
        transparent: true,
        opacity: 0.14,
        depthWrite: false
      })
    );
    coreDisc.scale.set(2.5, 2.5, 1);
    coreDisc.position.z = -0.12;
    root.add(coreDisc);

    // the data point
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

    // trail: the logged days behind the point, strung along the ring
    var trailPos = new Float32Array(28 * 3);
    var trailGeo = new THREE.BufferGeometry();
    trailGeo.setAttribute(
      'position',
      new THREE.BufferAttribute(trailPos, 3).setUsage(THREE.DynamicDrawUsage)
    );
    trail = new THREE.Points(
      trailGeo,
      new THREE.PointsMaterial({
        color: new THREE.Color(palette.onSolid),
        size: 0.055,
        transparent: true,
        opacity: 0.5,
        depthWrite: false
      })
    );
    root.add(trail);

    // central seal
    seal = new THREE.Group();
    var ring1 = new THREE.Mesh(
      new THREE.TorusGeometry(0.62, 0.022, 8, 96),
      new THREE.MeshBasicMaterial({
        color: new THREE.Color(palette.faint),
        transparent: true,
        opacity: 0.8
      })
    );
    var ring2 = new THREE.Mesh(
      new THREE.TorusGeometry(0.44, 0.012, 6, 96),
      new THREE.MeshBasicMaterial({
        color: new THREE.Color(palette.onSolid),
        transparent: true,
        opacity: 0.35
      })
    );
    seal.add(ring1);
    seal.add(ring2);
    // padlock body + shackle
    var body = new THREE.Mesh(
      new THREE.BoxGeometry(0.26, 0.2, 0.06),
      new THREE.MeshBasicMaterial({ color: new THREE.Color(palette.onSolid) })
    );
    body.position.y = -0.06;
    seal.add(body);
    var shackle = new THREE.Mesh(
      new THREE.TorusGeometry(0.095, 0.022, 8, 40, Math.PI),
      new THREE.MeshBasicMaterial({ color: new THREE.Color(palette.onSolid) })
    );
    shackle.position.y = 0.06;
    seal.add(shackle);
    root.add(seal);

    sealGlow = new THREE.Mesh(
      new THREE.TorusGeometry(0.92, 0.008, 6, 96),
      new THREE.MeshBasicMaterial({
        color: new THREE.Color(palette.menstrual),
        transparent: true,
        opacity: 0
      })
    );
    root.add(sealGlow);

    // ghost cloud, only ever decorative: it fades to nothing
    cloud = new THREE.Group();
    var cloudMat = new THREE.MeshBasicMaterial({
      color: new THREE.Color(palette.faint),
      transparent: true,
      opacity: 0.22
    });
    [
      [0, 0, 0, 0.34],
      [0.36, 0.06, 0, 0.26],
      [-0.36, 0.02, 0, 0.24],
      [0.1, 0.22, 0, 0.24]
    ].forEach(function (p) {
      var s = new THREE.Mesh(new THREE.SphereGeometry(p[3], 18, 18), cloudMat);
      s.position.set(p[0], p[1], p[2]);
      cloud.add(s);
    });
    cloud.position.set(3.02, 0.5, -0.6);
    root.add(cloud);

    var pts = [
      new THREE.Vector3(2.25, 0.2, 0),
      new THREE.Vector3(2.72, 0.42, -0.3),
      new THREE.Vector3(2.9, 0.5, -0.55)
    ];
    var lineGeo = new THREE.BufferGeometry().setFromPoints(pts);
    cloudLine = new THREE.Line(
      lineGeo,
      new THREE.LineDashedMaterial({
        color: new THREE.Color(palette.faint),
        dashSize: 0.08,
        gapSize: 0.09,
        transparent: true,
        opacity: 0.35
      })
    );
    cloudLine.computeLineDistances();
    root.add(cloudLine);

    // insight cards: what the compute step builds from your days. Three
    // quiet cards float just outside the ring from step 02 on, each with a
    // phase-coloured spine. They never leave the ring's orbit — computed
    // here, shown here, kept here.
    var cardDefs = [
      { pos: [-2.32, 1.28, -0.2], phase: 'follicular', spin: 0.1 },
      { pos: [2.38, 1.16, -0.2], phase: 'ovulatory', spin: -0.08 },
      { pos: [0.35, -2.28, -0.2], phase: 'luteal', spin: 0.04 }
    ];
    cardDefs.forEach(function (def, ci) {
      var card = new THREE.Group();
      var face = new THREE.Mesh(
        new THREE.BoxGeometry(0.86, 0.54, 0.045),
        new THREE.MeshBasicMaterial({
          color: new THREE.Color(palette.onSolid),
          transparent: true,
          opacity: 0
        })
      );
      var spine = new THREE.Mesh(
        new THREE.BoxGeometry(0.09, 0.54, 0.055),
        new THREE.MeshBasicMaterial({
          color: new THREE.Color(palette[def.phase]),
          transparent: true,
          opacity: 0
        })
      );
      spine.position.x = -0.385;
      var line1 = new THREE.Mesh(
        new THREE.BoxGeometry(0.52, 0.055, 0.05),
        new THREE.MeshBasicMaterial({
          color: new THREE.Color(palette.menstrual),
          transparent: true,
          opacity: 0
        })
      );
      line1.position.set(0.06, 0.1, 0.002);
      var line2 = new THREE.Mesh(
        new THREE.BoxGeometry(0.38, 0.05, 0.05),
        new THREE.MeshBasicMaterial({
          color: new THREE.Color(palette.menstrual),
          transparent: true,
          opacity: 0
        })
      );
      line2.position.set(-0.01, -0.08, 0.002);
      card.add(face);
      card.add(spine);
      card.add(line1);
      card.add(line2);
      card.position.set(def.pos[0], def.pos[1], def.pos[2]);
      card.rotation.z = def.spin;
      card.userData = { baseY: def.pos[1], phaseOff: ci * 2.1, spin: def.spin, phase: def.phase };
      root.add(card);
      cards.push(card);
    });

    // dust (fewer points on small screens so phones stay smooth)
    var N = window.innerWidth < 680 ? 240 : 520;
    var pos = new Float32Array(N * 3);
    for (var j = 0; j < N; j++) {
      var r = 2.8 + Math.random() * 2.6;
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
    if (segments[0]) {
      segments[0].material.color.set(palette.menstrual);
      segments[1].material.color.set(palette.follicular);
      segments[2].material.color.set(palette.ovulatory);
      segments[3].material.color.set(palette.luteal);
    }
    if (dot) dot.material.color.set(palette.onSolid);
    if (dotGlow) dotGlow.material.color.set(palette.onSolid);
    if (particles) particles.material.color.set(palette.faint);
    if (sealGlow) sealGlow.material.color.set(palette.menstrual);
    if (trail) trail.material.color.set(palette.onSolid);
    cards.forEach(function (card) {
      card.children[1].material.color.set(palette[card.userData.phase]);
      card.children[2].material.color.set(palette.faint);
      card.children[3].material.color.set(palette.faint);
    });
  }

  // step state
  var step = 0;          // integer target
  var current = 0;       // eased float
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
    }, 3600);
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

  // pointer parallax, gentle and clamped
  var pointer = { x: 0, y: 0, tx: 0, ty: 0 };
  function onMove(e) {
    var r = canvas.getBoundingClientRect();
    var px = (e.clientX - r.left) / r.width - 0.5;
    var py = (e.clientY - r.top) / r.height - 0.5;
    pointer.tx = Math.max(-0.5, Math.min(0.5, px));
    pointer.ty = Math.max(-0.4, Math.min(0.4, py));
  }
  // parallax only where a precise pointer exists (not touch-only phones)
  if (window.matchMedia('(pointer:fine)').matches) {
    canvas.addEventListener('pointermove', onMove, { passive: true });
  }
  canvas.addEventListener('pointerleave', function () {
    pointer.tx = 0;
    pointer.ty = 0;
  });

  // Aspect-aware framing: the stage column can be near-square or portrait,
  // so the camera distance grows as the canvas narrows. EXTENT is the
  // half-size that must always fit (ring 2.2 + ticks + cards at ~2.8);
  // with fov 38 the visible half-height at distance z is z*tan(19deg).
  var EXTENT = 3.05;
  var frameZ = EXTENT / Math.tan((38 * Math.PI) / 360);
  var framedOnce = false;
  function resize() {
    var w = canvas.clientWidth || 480;
    var h = canvas.clientHeight || 480;
    renderer.setSize(w, h, false);
    camera.aspect = w / h;
    camera.updateProjectionMatrix();
    frameZ = EXTENT / Math.tan((38 * Math.PI) / 360) / Math.min(1, camera.aspect);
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
    var t = clock.getElapsedTime();
    var ease = 0.055;
    current += (step - current) * ease;
    if (Math.abs(step - current) < 0.001) current = step;

    // dot: orbit, then spiral into the seal
    var span = Math.max(0, current);
    var angle = -Math.PI / 2 + span * 1.22 * Math.PI + t * 0.06;
    var radius = current < 1 ? 2.2 : 2.2 * Math.max(0, 1 - (current - 1));
    dot.position.set(
      Math.cos(angle) * radius,
      Math.sin(angle) * radius,
      0.02
    );
    dotGlow.position.copy(dot.position);
    dot.scale.setScalar(1 + Math.sin(t * 2.4) * 0.07);
    dotGlow.scale.setScalar(1 + Math.sin(t * 2.4) * 0.12);

    // trail of logged days strung behind the point along the ring; it
    // dissolves as the point spirals into the seal
    if (trail) {
      var tp = trail.geometry.attributes.position;
      for (var j = 0; j < 28; j++) {
        var ta = angle - j * 0.05;
        tp.setXYZ(j, Math.cos(ta) * radius, Math.sin(ta) * radius, 0.02);
      }
      tp.needsUpdate = true;
      var sealAmt = Math.max(0, Math.min(1, current - 1.5));
      trail.material.opacity = 0.5 * (1 - sealAmt);
    }

    // phase core takes the colour of the phase being travelled through
    if (coreDisc) {
      var segFloat = Math.max(0, Math.min(2.999, current));
      var segIdx = Math.floor(segFloat);
      coreDisc.material.color
        .copy(_cA.set(palette[order[segIdx]]))
        .lerp(
          _cB.set(palette[order[Math.min(3, segIdx + 1)]]),
          segFloat - segIdx
        );
      coreDisc.material.opacity =
        0.1 + Math.min(1, Math.max(0, current + 0.4)) * 0.08;
    }

    // phase arcs light up as the point moves
    for (var i = 0; i < segments.length; i++) {
      var lit = Math.max(0, Math.min(1, current + 0.4 - i * 0.55));
      segments[i].material.opacity = 0.44 + lit * 0.5;
    }

    // insight cards fade in as computing begins, then stay hovering —
    // computed here, shown here, kept here
    var cardIn = Math.max(0, Math.min(1, current - 0.55));
    var cardDim = 1 - Math.max(0, Math.min(1, current - 2.3)) * 0.45;
    cards.forEach(function (card) {
      var o = cardIn * cardDim;
      card.children[0].material.opacity = o * 0.88;
      card.children[1].material.opacity = o * 0.95;
      card.children[2].material.opacity = o * 0.3;
      card.children[3].material.opacity = o * 0.2;
      card.position.y =
        card.userData.baseY +
        Math.sin(t * 0.85 + card.userData.phaseOff) * 0.07;
      card.rotation.z =
        card.userData.spin +
        Math.sin(t * 0.5 + card.userData.phaseOff) * 0.02;
      card.visible = o > 0.01;
    });

    // seal closes as the point arrives
    var sealed = Math.max(0, Math.min(1, current - 1.6));
    seal.scale.setScalar(0.86 + sealed * 0.14 + Math.sin(t * 2) * 0.008 * sealed);
    sealGlow.material.opacity = sealed * (0.25 + Math.sin(t * 1.8) * 0.08);
    sealGlow.scale.setScalar(1 + sealed * 0.05);

    // cloud and its dashed link leave when the point stays home
    var away = Math.max(0, Math.min(1, current - 2));
    if (cloud) {
      cloud.children.forEach(function (c) {
        c.material.opacity = 0.22 * (1 - away);
      });
      cloud.position.x = 3.02 + away * 0.9;
      cloud.position.y = 0.5 + Math.sin(t * 0.8) * 0.055 * (1 - away);
      cloud.visible = away < 0.995;
    }
    if (cloudLine) {
      cloudLine.material.opacity = 0.35 * (1 - away);
      cloudLine.visible = away < 0.995;
    }

    // camera breathes with the step, never jumps (frameZ keeps the whole
    // ring + cards in view at any canvas aspect)
    var camZ = frameZ - Math.min(current, 2) * 0.18 + away * 0.5;
    camera.position.z += (camZ - camera.position.z) * 0.04;
    pointer.x += (pointer.tx - pointer.x) * 0.05;
    pointer.y += (pointer.ty - pointer.y) * 0.05;
    root.rotation.z = pointer.x * 0.18;
    var tiltIdx = Math.max(0, Math.min(2, Math.floor(current)));
    var tiltFrac = Math.max(0, Math.min(1, current - tiltIdx));
    var tilt =
      stepTilts[tiltIdx] +
      (stepTilts[tiltIdx + 1] - stepTilts[tiltIdx]) * tiltFrac;
    root.rotation.x = tilt + pointer.y * 0.14;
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
