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
    cloud.position.set(3.55, 0.55, -0.6);
    root.add(cloud);

    var pts = [
      new THREE.Vector3(2.25, 0.2, 0),
      new THREE.Vector3(3.2, 0.45, -0.3),
      new THREE.Vector3(3.35, 0.55, -0.55)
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

    // dust
    var N = 520;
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
  canvas.addEventListener('pointermove', onMove, { passive: true });
  canvas.addEventListener('pointerleave', function () {
    pointer.tx = 0;
    pointer.ty = 0;
  });

  function resize() {
    var w = canvas.clientWidth || 480;
    var h = canvas.clientHeight || 480;
    renderer.setSize(w, h, false);
    camera.aspect = w / h;
    camera.updateProjectionMatrix();
  }
  if (window.ResizeObserver) {
    new ResizeObserver(resize).observe(canvas);
  } else {
    window.addEventListener('resize', resize);
  }
  resize();

  var clock = new THREE.Clock();
  var raf = 0;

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

    // phase arcs light up as the point moves
    for (var i = 0; i < segments.length; i++) {
      var lit = Math.max(0, Math.min(1, current + 0.4 - i * 0.55));
      segments[i].material.opacity = 0.44 + lit * 0.5;
    }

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
      cloud.position.x = 3.55 + away * 0.9;
      cloud.visible = away < 0.995;
    }
    if (cloudLine) {
      cloudLine.material.opacity = 0.35 * (1 - away);
      cloudLine.visible = away < 0.995;
    }

    // camera breathes with the step, never jumps
    var camZ = 7.4 - Math.min(current, 2) * 0.18 + away * 0.5;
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
