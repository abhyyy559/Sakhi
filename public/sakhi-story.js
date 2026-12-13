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

  function fallback() {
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
  if ('outputColorSpace' in renderer && THREE.SRGBColorSpace) {
    renderer.outputColorSpace = THREE.SRGBColorSpace;
  }
  // Filmic response: highlights roll off instead of clipping to flat pink,
  // which is most of the difference between "diagram" and "tissue".
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.04;

  var scene = new THREE.Scene();
  var camera = new THREE.PerspectiveCamera(38, 1, 0.1, 100);
  camera.position.set(0, 0.3, 9);

  // A tiny procedural studio: warm key above-left, cool fill right, dark
  // floor. Used only as an environment map, so every curved surface picks
  // up a believable sheen without adding a visible backdrop.
  function studioEnvironment() {
    var c = document.createElement('canvas');
    c.width = 1024; c.height = 512;
    var x = c.getContext('2d');
    var sky = x.createLinearGradient(0, 0, 0, 512);
    sky.addColorStop(0, '#4a3038');
    sky.addColorStop(0.42, '#2a1a20');
    sky.addColorStop(0.62, '#160d11');
    sky.addColorStop(1, '#0a0608');
    x.fillStyle = sky;
    x.fillRect(0, 0, 1024, 512);
    function blob(cx, cy, r, color) {
      var g = x.createRadialGradient(cx, cy, 0, cx, cy, r);
      g.addColorStop(0, color);
      g.addColorStop(1, 'rgba(0,0,0,0)');
      x.fillStyle = g;
      x.fillRect(cx - r, cy - r, r * 2, r * 2);
    }
    blob(250, 130, 260, 'rgba(255,238,226,0.95)');
    blob(800, 190, 230, 'rgba(255,168,196,0.55)');
    blob(520, 60, 300, 'rgba(255,214,196,0.4)');
    var tex = new THREE.CanvasTexture(c);
    tex.mapping = THREE.EquirectangularReflectionMapping;
    if ('colorSpace' in tex && THREE.SRGBColorSpace) tex.colorSpace = THREE.SRGBColorSpace;
    try {
      var pmrem = new THREE.PMREMGenerator(renderer);
      var env = pmrem.fromEquirectangular(tex).texture;
      pmrem.dispose();
      tex.dispose();
      return env;
    } catch (e) {
      return tex;
    }
  }
  scene.environment = studioEnvironment();

  scene.add(new THREE.HemisphereLight(0xffe9e2, 0x2a1119, 0.38));
  var key = new THREE.DirectionalLight(0xfff1e6, 1.08);
  key.position.set(3.4, 4.2, 5.6);
  scene.add(key);
  var fill = new THREE.DirectionalLight(0xbfd4ff, 0.3);
  fill.position.set(-4.5, 1.6, 3.4);
  scene.add(fill);
  var rim = new THREE.DirectionalLight(0xff9fbe, 0.7);
  rim.position.set(-3.4, 2.4, -4.2);
  scene.add(rim);
  var under = new THREE.PointLight(0xff7d9c, 0.35, 9, 2);
  under.position.set(0, -2.6, 1.6);
  scene.add(under);

  var root = new THREE.Group();
  root.position.y = 0.35;
  root.rotation.x = -0.12;
  scene.add(root);

  var palette = {};
  // The phase tokens drive the UI chips and meters. Anatomy needs its own
  // muted, tissue-plausible range — hot pink and teal read as plastic.
  var anat = {
    liningMenses: '#8F2438',
    liningFollicular: '#C97884',
    liningOvulatory: '#B85A6A',
    liningLuteal: '#A34859',
    liningLate: '#7E2635',
    myometrium: '#4E1A23',
    serosa: '#8E3E4F',
    tube: '#C07580',
    tubeDeep: '#8E4A57',
    fimbria: '#C97A87',
    ovary: '#A96352',
    ovaryDeep: '#8E4F40',
    follicle: '#E0B183',
    follicleRim: '#B77D5B',
    luteum: '#B9862F',
    luteumDeep: '#A9772A',
    luteumCore: '#4E1420',
    scar: '#C6B09F',
    cervix: '#A75E6B',
    os: '#5E1E2C',
    blood: '#6E1A2A'
  };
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
  function std(color, opacity) {
    return new THREE.MeshStandardMaterial({
      color: new THREE.Color(color),
      roughness: 0.95,
      metalness: 0,
      transparent: opacity < 1,
      opacity: opacity
    });
  }

  // A fine, procedural bump map. Shared by every tissue surface so the model
  // has grain instead of reading as smooth plastic.
  var tissueBump = (function () {
    var c = document.createElement('canvas');
    c.width = c.height = 512;
    var x = c.getContext('2d');
    x.fillStyle = '#808080';
    x.fillRect(0, 0, 512, 512);
    for (var i = 0; i < 240; i++) {
      var px = Math.random() * 512, py = Math.random() * 512;
      var r = 6 + Math.random() * 46;
      var up = Math.random() > 0.5;
      var v = up ? 255 : 0;
      var g = x.createRadialGradient(px, py, 0, px, py, r);
      g.addColorStop(0, 'rgba(' + v + ',' + v + ',' + v + ',' + (0.05 + Math.random() * 0.09).toFixed(3) + ')');
      g.addColorStop(1, 'rgba(' + v + ',' + v + ',' + v + ',0)');
      x.fillStyle = g;
      x.beginPath();
      x.arc(px, py, r, 0, Math.PI * 2);
      x.fill();
    }
    // vertical streaks: reads as rugae on the lining and as fibre on muscle
    for (var s = 0; s < 90; s++) {
      var sx = Math.random() * 512;
      var sy = Math.random() * 512;
      var h = 20 + Math.random() * 90;
      var grad = x.createLinearGradient(sx, sy, sx, sy + h);
      grad.addColorStop(0, 'rgba(255,255,255,0)');
      grad.addColorStop(0.5, 'rgba(' + (Math.random() > 0.5 ? '255,255,255' : '0,0,0') + ',0.07)');
      grad.addColorStop(1, 'rgba(255,255,255,0)');
      x.strokeStyle = grad;
      x.lineWidth = 1 + Math.random() * 3;
      x.beginPath();
      x.moveTo(sx, sy);
      x.lineTo(sx + (Math.random() - 0.5) * 8, sy + h);
      x.stroke();
    }
    var t = new THREE.CanvasTexture(c);
    t.wrapS = t.wrapT = THREE.RepeatWrapping;
    t.repeat.set(3, 2.2);
    t.anisotropy = 4;
    return t;
  })();

  function tissue(color, opts) {
    opts = opts || {};
    var m = new THREE.MeshPhysicalMaterial({
      color: new THREE.Color(color),
      roughness: opts.roughness != null ? opts.roughness : 0.68,
      metalness: 0,
      clearcoat: opts.clearcoat != null ? opts.clearcoat : 0.1,
      clearcoatRoughness: 0.7,
      sheen: opts.sheen != null ? opts.sheen : 0.28,
      sheenRoughness: 0.85,
      sheenColor: new THREE.Color(opts.sheenColor || '#ffd2dd'),
      transparent: opts.opacity != null && opts.opacity < 1,
      opacity: opts.opacity != null ? opts.opacity : 1,
      vertexColors: !!opts.vertexColors,
      depthWrite: opts.depthWrite != null ? opts.depthWrite : true,
      side: opts.side || THREE.FrontSide
    });
    if (opts.map !== false) m.map = tissueMottle;
    if (opts.bump !== false) {
      m.bumpMap = tissueBump;
      m.bumpScale = opts.bumpScale != null ? opts.bumpScale : 0.012;
    }
    return m;
  }

  // A soft, neutral mottle multiplied over every tissue colour: enough
  // variation to stop surfaces reading as single flat plastic panels.
  var tissueMottle = (function () {
    var c = document.createElement('canvas');
    c.width = c.height = 512;
    var x = c.getContext('2d');
    x.fillStyle = '#f2e9e5';
    x.fillRect(0, 0, 512, 512);
    for (var i = 0; i < 200; i++) {
      var px = Math.random() * 512, py = Math.random() * 512;
      var r = 18 + Math.random() * 80;
      var light = Math.random() > 0.45;
      var g = x.createRadialGradient(px, py, 0, px, py, r);
      g.addColorStop(0, light ? 'rgba(255,252,249,.10)' : 'rgba(140,96,96,.09)');
      g.addColorStop(1, 'rgba(0,0,0,0)');
      x.fillStyle = g;
      x.fillRect(px - r, py - r, r * 2, r * 2);
    }
    // fine speckle
    for (var s = 0; s < 1600; s++) {
      x.fillStyle = Math.random() > 0.5 ? 'rgba(255,255,255,.05)' : 'rgba(120,70,70,.05)';
      x.fillRect(Math.random() * 512, Math.random() * 512, 1.4, 1.4);
    }
    // faint capillary traces
    x.lineCap = 'round';
    for (var v = 0; v < 26; v++) {
      var sx = Math.random() * 512, sy = Math.random() * 512;
      x.strokeStyle = 'rgba(150,70,80,.07)';
      x.lineWidth = 1 + Math.random() * 1.4;
      x.beginPath();
      x.moveTo(sx, sy);
      for (var k = 0; k < 4; k++) {
        sx += (Math.random() - 0.5) * 60;
        sy += (Math.random() - 0.3) * 50;
        x.lineTo(sx, sy);
      }
      x.stroke();
    }
    var t = new THREE.CanvasTexture(c);
    t.wrapS = t.wrapT = THREE.RepeatWrapping;
    t.repeat.set(1.5, 1.2);
    if ('colorSpace' in t && THREE.SRGBColorSpace) t.colorSpace = THREE.SRGBColorSpace;
    t.anisotropy = 4;
    return t;
  })();

  // Darken a half-lathe toward its back wall, so the cut cavity always
  // reads as depth instead of a flat lit panel.
  function shadeCavity(geometry, strength, floor) {
    var pos = geometry.attributes.position;
    var maxZ = 0;
    for (var i = 0; i < pos.count; i++) {
      var z = pos.getZ(i);
      if (-z > maxZ) maxZ = -z;
    }
    if (maxZ <= 0) return geometry;
    var col = new Float32Array(pos.count * 3);
    for (var j = 0; j < pos.count; j++) {
      var d = Math.min(1, Math.max(0, -pos.getZ(j) / maxZ));
      var k = 1 - strength * Math.pow(d, 0.75);
      k = Math.max(floor != null ? floor : 0.32, k);
      col[j * 3] = k;
      col[j * 3 + 1] = k;
      col[j * 3 + 2] = k;
    }
    geometry.setAttribute('color', new THREE.BufferAttribute(col, 3));
    return geometry;
  }

  // A tube whose radius changes along its length: narrow isthmus, wide
  // ampulla, flared infundibulum. Real tubes are not pipes.
  function taperedTube(curve, radiusFn, segs, radial) {
    var frames = curve.computeFrenetFrames(segs, false);
    var pos = [], nor = [], uv = [], idx = [];
    for (var i = 0; i <= segs; i++) {
      var t = i / segs;
      var p = curve.getPoint(t);
      var N = frames.normals[i], B = frames.binormals[i];
      var rad = radiusFn(t);
      for (var j = 0; j <= radial; j++) {
        var v = (j / radial) * Math.PI * 2;
        var sn = Math.sin(v), cs = Math.cos(v);
        var nx = cs * N.x + sn * B.x;
        var ny = cs * N.y + sn * B.y;
        var nz = cs * N.z + sn * B.z;
        pos.push(p.x + rad * nx, p.y + rad * ny, p.z + rad * nz);
        nor.push(nx, ny, nz);
        uv.push(t, j / radial);
      }
    }
    for (var a = 0; a < segs; a++) {
      for (var b = 0; b < radial; b++) {
        var i0 = a * (radial + 1) + b;
        var i1 = i0 + radial + 1;
        idx.push(i0, i1, i0 + 1, i1, i1 + 1, i0 + 1);
      }
    }
    var g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
    g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    g.setIndex(idx);
    return g;
  }

  // The cut face of the uterine wall: a solid band of myometrium between the
  // lining and the outer serosa. This is what makes the anatomy read as a
  // body part rather than a surface.
  function cutFaceBand(profile, innerScale, outerScale, dy, material) {
    var pos = [], uv = [], idx = [];
    for (var i = 0; i < profile.length; i++) {
      var p = profile[i];
      var y = p.y + dy;
      pos.push(-p.x * outerScale, y, 0);
      pos.push(-p.x * innerScale, y, 0);
      pos.push(p.x * innerScale, y, 0);
      pos.push(p.x * outerScale, y, 0);
      var v = i / (profile.length - 1);
      uv.push(0, v, 0.35, v, 0.65, v, 1, v);
    }
    for (var k = 0; k < profile.length - 1; k++) {
      var a = k * 4, b = (k + 1) * 4;
      // left band
      idx.push(a, a + 1, b + 1, a, b + 1, b);
      // right band
      idx.push(a + 2, a + 3, b + 3, a + 2, b + 3, b + 2);
    }
    var g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    g.setIndex(idx);
    g.computeVertexNormals();
    var mesh = new THREE.Mesh(g, material);
    mesh.renderOrder = 1;
    return mesh;
  }

  var lining, follicle, corpus, scar, egg, eggCorona, lhGlow, shedPoints, shedSeeds = [];
  var eggCurve, labelFollicle, labelEgg, labelLuteum;
  var labelSprites = [];
  var staticLabels = [];

  function makeLabel(text, colorHex, scale) {
    var c = document.createElement('canvas');
    c.width = 512;
    c.height = 128;
    var ctx = c.getContext('2d');
    ctx.font = '700 50px Inter, Arial, sans-serif';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.shadowColor = 'rgba(8,3,5,.9)';
    ctx.shadowBlur = 18;
    ctx.shadowOffsetY = 2;
    ctx.fillStyle = '#FFF8F2';
    ctx.fillText(text, 256, 64);
    var tex = new THREE.CanvasTexture(c);
    tex.anisotropy = 4;
    if ('colorSpace' in tex && THREE.SRGBColorSpace) tex.colorSpace = THREE.SRGBColorSpace;
    var spr = new THREE.Sprite(
      new THREE.SpriteMaterial({
        map: tex,
        color: new THREE.Color(colorHex),
        transparent: true,
        opacity: 1,
        depthWrite: false,
        toneMapped: false
      })
    );
    var s = scale || 1;
    spr.scale.set(1.12 * s, 0.28 * s, 1);
    root.add(spr);
    labelSprites.push(spr);
    return spr;
  }

  // Uterus profile shared by the outer wall and the lining. Control points
  // are resampled through a spline so the cut silhouette is a smooth curve,
  // not a ten-sided polygon.
  var uterusProfile = (function () {
    var pts = [
      [0.001, -1.12], [0.14, -1.06], [0.3, -0.88], [0.46, -0.58], [0.57, -0.24],
      [0.62, 0.1], [0.63, 0.42], [0.6, 0.7], [0.5, 0.92], [0.26, 1.02], [0.001, 1.04]
    ].map(function (p) { return new THREE.Vector2(p[0], p[1]); });
    return new THREE.SplineCurve(pts).getPoints(48).map(function (p) {
      return new THREE.Vector2(Math.max(0.001, p.x), p.y);
    });
  })();

  var FOLLICLE_POS = new THREE.Vector3(1.56, -0.1, 0.05);

  function build() {
    // uterine lining (inner, seen through the half-cut outer wall)
    var liningGeo = new THREE.LatheGeometry(uterusProfile, 96, Math.PI / 2, Math.PI);
    shadeCavity(liningGeo, 0.78, 0.2);
    lining = new THREE.Mesh(
      liningGeo,
      tissue(anat.liningMenses, {
        side: THREE.DoubleSide,
        vertexColors: true,
        roughness: 0.9,
        clearcoat: 0,
        sheen: 0,
        bumpScale: 0.004
      })
    );
    lining.material.vertexColors = true;
    lining.position.y = 0.15;
    lining.renderOrder = 1;
    root.add(lining);

    // outer uterus wall, cut in half so the cavity is open to the camera
    var outer = new THREE.Mesh(
      new THREE.LatheGeometry(uterusProfile, 96, Math.PI / 2, Math.PI),
      tissue(anat.serosa, {
        side: THREE.DoubleSide,
        roughness: 0.64,
        clearcoat: 0.08,
        sheen: 0.22,
        bumpScale: 0.01
      })
    );
    outer.position.y = 0.15;
    outer.scale.setScalar(1.18);
    root.add(outer);

    // the cut surface: a real band of myometrium between lining and serosa
    var wallBand = cutFaceBand(
      uterusProfile, 1.0, 1.18, 0.15,
      tissue(anat.myometrium, {
        side: THREE.DoubleSide,
        roughness: 0.86,
        sheen: 0.08,
        clearcoat: 0,
        bump: false,
        map: false
      })
    );
    root.add(wallBand);

    // a thin pale membrane along both cut edges — the peritoneal lip
    function cutEdge(profile, scale, dy, color, opacity) {
      var pts = profile.map(function (p) {
        return new THREE.Vector3(p.x * scale, p.y + dy, 0);
      });
      var ptsL = pts.map(function (p) { return new THREE.Vector3(-p.x, p.y, p.z); });
      var mat = new THREE.LineBasicMaterial({ color: color, transparent: true, opacity: opacity });
      root.add(new THREE.Line(new THREE.BufferGeometry().setFromPoints(pts), mat));
      root.add(new THREE.Line(new THREE.BufferGeometry().setFromPoints(ptsL), mat));
    }
    cutEdge(uterusProfile, 1.172, 0.15, '#EBB9BE', 0.3);
    cutEdge(uterusProfile, 1.0, 0.15, '#F6CBD1', 0.36);

    // cervix with a real external os at the vaginal end
    var cervix = new THREE.Mesh(
      new THREE.CylinderGeometry(0.15, 0.19, 0.46, 40, 1, true, Math.PI / 2, Math.PI),
      tissue(anat.cervix, {
        side: THREE.DoubleSide,
        roughness: 0.6,
        sheen: 0.3,
        clearcoat: 0.08,
        bumpScale: 0.01
      })
    );
    cervix.position.y = -1.17;
    root.add(cervix);
    var os = new THREE.Mesh(
      new THREE.TorusGeometry(0.11, 0.033, 12, 32, Math.PI),
      tissue(anat.os, { side: THREE.DoubleSide, roughness: 0.66, bump: false })
    );
    os.position.y = -1.4;
    os.rotation.z = Math.PI;
    root.add(os);
    var osInner = new THREE.Mesh(
      new THREE.CylinderGeometry(0.1, 0.085, 0.16, 24, 1, true, Math.PI / 2, Math.PI),
      std('#3E0C1B', 1)
    );
    osInner.material.side = THREE.DoubleSide;
    osInner.position.y = -1.34;
    root.add(osInner);

    // fallopian tubes with a narrow isthmus, a wide ampulla, a flared
    // infundibulum and soft fimbriae that drape toward the ovary
    var tubeMat = tissue(anat.tube, {
      opacity: 0.9,
      side: THREE.DoubleSide,
      roughness: 0.58,
      clearcoat: 0.1,
      sheen: 0.32,
      bumpScale: 0.007
    });
    tubeMat.depthWrite = false;
    var fimbriaMat = tissue(anat.fimbria, {
      side: THREE.DoubleSide,
      roughness: 0.64,
      sheen: 0.2,
      bump: false,
      map: false
    });
    fimbriaMat.depthWrite = false;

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
    var tubeCurveL = new THREE.CatmullRomCurve3(mirror(tubePtsR));

    [tubeCurveR, tubeCurveL].forEach(function (curve, sideIndex) {
      var sign = sideIndex === 0 ? 1 : -1;
      var tube = new THREE.Mesh(
        taperedTube(curve, function (t) {
          if (t < 0.3) return 0.05 + t * 0.06;
          if (t < 0.72) return 0.068 + (t - 0.3) * 0.23;
          return 0.165 + (t - 0.72) * 0.05;
        }, 72, 16),
        tubeMat
      );
      tube.renderOrder = 4;
      root.add(tube);

      // the lumen, so the egg has a visible path even through the tube wall
      var lumen = new THREE.Line(
        new THREE.BufferGeometry().setFromPoints(curve.getPoints(64)),
        new THREE.LineBasicMaterial({ color: '#FFE3EA', transparent: true, opacity: 0.32, depthWrite: false })
      );
      lumen.renderOrder = 5;
      root.add(lumen);

      // fimbriae: a soft fringe that hangs from the tube mouth over the ovary
      var end = curve.getPoint(1);
      var tan = curve.getTangent(1).normalize();
      for (var k = 0; k < 5; k++) {
        var a = (k / 5) * Math.PI * 2 + 0.3;
        var radial = new THREE.Vector3(
          Math.cos(a) * sign * 0.85,
          -0.42 - Math.abs(Math.sin(a)) * 0.34,
          Math.sin(a) * 0.45
        );
        var base = end.clone().addScaledVector(radial, 0.05);
        var mid = base.clone().addScaledVector(radial, 0.1).addScaledVector(tan, 0.03);
        var tip = base.clone()
          .addScaledVector(radial, 0.17)
          .add(new THREE.Vector3(0, -0.2, 0.04));
        var fc = new THREE.CatmullRomCurve3([base, mid, tip]);
        var tendril = new THREE.Mesh(new THREE.TubeGeometry(fc, 12, 0.024, 8, false), fimbriaMat);
        tendril.renderOrder = 4;
        root.add(tendril);
      }
    });

    // ovaries: irregular, with small resting follicles embedded in the cortex
    function ovaryGeometry() {
      var g = new THREE.SphereGeometry(0.36, 48, 32);
      var p = g.attributes.position;
      var v = new THREE.Vector3();
      for (var i = 0; i < p.count; i++) {
        v.fromBufferAttribute(p, i).normalize();
        var n = 1 +
          0.03 * Math.sin(v.x * 6.3 + v.y * 4.1 + 0.7) +
          0.02 * Math.sin(v.z * 8.4 - v.y * 3.2) +
          0.012 * Math.cos(v.x * 13.1 + v.z * 5.5);
        p.setXYZ(i, v.x * 0.44 * n, v.y * 0.31 * n, v.z * 0.30 * n);
      }
      g.computeVertexNormals();
      return g;
    }
    [1, -1].forEach(function (side) {
      var ovary = new THREE.Mesh(
        ovaryGeometry(),
        tissue(anat.ovary, {
          roughness: 0.68,
          clearcoat: 0.08,
          sheen: 0.2,
          bumpScale: 0.006
        })
      );
      ovary.position.set(side * 1.66, -0.24, 0);
      ovary.rotation.set(0.08, side * 0.16, side * 0.42);
      root.add(ovary);
      for (var b = 0; b < 7; b++) {
        var ba = b * 2.41 + (side > 0 ? 0.2 : 1.7);
        var lx = Math.cos(ba) * 0.27;
        var ly = Math.sin(ba) * 0.17;
        var inside = 1 - (lx / 0.44) * (lx / 0.44) - (ly / 0.31) * (ly / 0.31);
        var lz = 0.30 * Math.sqrt(Math.max(0.05, inside)) - 0.006;
        var bump = new THREE.Mesh(
          new THREE.SphereGeometry(0.014 + (b % 3) * 0.005, 14, 12),
          tissue(anat.ovaryDeep, {
            roughness: 0.8,
            clearcoat: 0,
            sheen: 0.08,
            bump: false,
            map: false
          })
        );
        bump.position.set(lx, ly, lz);
        bump.scale.set(1, 1, 0.4);
        ovary.add(bump);
      }
    });

    // the growing follicle (right ovary, bulging from the cortex)
    follicle = new THREE.Mesh(
      new THREE.SphereGeometry(0.3, 40, 30),
      tissue(anat.follicle, {
        opacity: 0.78,
        depthWrite: false,
        roughness: 0.3,
        clearcoat: 0.28,
        sheen: 0.14,
        bump: false,
        map: false
      })
    );
    follicle.renderOrder = 2;
    follicle.position.copy(FOLLICLE_POS);
    root.add(follicle);
    // a slightly darker inner wall gives the cyst a rim, not a marble look
    var follicleWall = new THREE.Mesh(
      new THREE.SphereGeometry(0.235, 28, 22),
      tissue(anat.follicleRim, {
        opacity: 0.14,
        depthWrite: false,
        roughness: 0.55,
        sheen: 0.06,
        bump: false,
        map: false
      })
    );
    follicle.add(follicleWall);

    // corpus luteum: a lobed golden body with a dark, vascular centre
    corpus = new THREE.Group();
    var corpusMat = tissue(anat.luteum, {
      roughness: 0.68,
      clearcoat: 0.04,
      sheen: 0.16,
      bumpScale: 0.008
    });
    var corpusBody = new THREE.Mesh(new THREE.SphereGeometry(0.2, 32, 24), corpusMat);
    corpusBody.scale.set(1.2, 0.96, 1.0);
    corpus.add(corpusBody);
    var lobeA = new THREE.Mesh(new THREE.SphereGeometry(0.115, 24, 18), corpusMat);
    lobeA.position.set(0.2, 0.09, 0.03);
    corpus.add(lobeA);
    var lobeB = new THREE.Mesh(new THREE.SphereGeometry(0.1, 24, 18), corpusMat);
    lobeB.position.set(-0.2, -0.04, 0.05);
    corpus.add(lobeB);
    var core = new THREE.Mesh(
      new THREE.SphereGeometry(0.06, 18, 14),
      std(anat.luteumCore, 1)
    );
    core.position.set(0.01, 0.015, 0.198);
    corpus.add(core);
    var coreRim = new THREE.Mesh(
      new THREE.TorusGeometry(0.078, 0.012, 8, 24),
      tissue('#7E3026', { roughness: 0.78, sheen: 0.04, bump: false, map: false })
    );
    coreRim.position.set(0.01, 0.015, 0.205);
    corpus.add(coreRim);
    // superficial vessels running out from the core
    for (var cv = 0; cv < 4; cv++) {
      var ang = cv * 1.7 + 0.4;
      var vpts = [
        new THREE.Vector3(0.01, 0.015, 0.183),
        new THREE.Vector3(Math.cos(ang) * 0.08, Math.sin(ang) * 0.07, 0.19),
        new THREE.Vector3(Math.cos(ang) * 0.15, Math.sin(ang) * 0.12, 0.15),
        new THREE.Vector3(Math.cos(ang) * 0.2, Math.sin(ang) * 0.16, 0.06)
      ];
      var vessel = new THREE.Mesh(
        new THREE.TubeGeometry(new THREE.CatmullRomCurve3(vpts), 14, 0.0055, 6, false),
        std('#8E3A2E', 1)
      );
      corpus.add(vessel);
    }
    corpus.position.copy(FOLLICLE_POS);
    corpus.scale.setScalar(0.001);
    root.add(corpus);

    // corpus albicans: the pale scar it leaves behind
    scar = new THREE.Mesh(
      new THREE.SphereGeometry(0.14, 22, 16),
      tissue(anat.scar, { roughness: 0.88, sheen: 0.08, bumpScale: 0.012 })
    );
    scar.scale.set(1.1, 0.9, 0.8);
    scar.position.copy(FOLLICLE_POS);
    scar.scale.multiplyScalar(0.001);
    root.add(scar);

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
      new THREE.SphereGeometry(0.105, 26, 22),
      tissue('#F7E6C4', { opacity: 0, roughness: 0.42, clearcoat: 0.2, bump: false, map: false })
    );
    egg.material.emissive = new THREE.Color('#FFD9A0');
    egg.material.emissiveIntensity = 0.45;
    egg.position.copy(FOLLICLE_POS);
    var corona = new THREE.Mesh(
      new THREE.SphereGeometry(0.135, 20, 16),
      new THREE.MeshBasicMaterial({ color: '#FFE3B8', transparent: true, opacity: 0.16, depthWrite: false })
    );
    egg.add(corona);
    eggCorona = corona;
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
        color: new THREE.Color(anat.blood),
        size: 0.042,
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
    staticLabels.push(place('Uterus', '#FFE4E0', 0, 1.72, 0));
    staticLabels.push(place('Uterine lining', '#FFF6F0', -1.52, -0.76, 0));
    staticLabels.push(place('Fallopian tube', '#FFE4E0', 1.12, 1.72, 0));
    staticLabels.push(place('Ovary', '#F6D3BC', 1.72, -1.02, 0));
    labelFollicle = place('Follicle', '#EBD3A8', 2.45, 0.14, 0.2, 0.72);
    labelLuteum = place('Corpus luteum', '#E3C07A', 2.45, 0.14, 0.2, 0.72);
    labelEgg = place('Egg', '#FFF3D6', 2.0, 0.95, 0.1, 0.85);
  }
  build();

  function paint() {
    if (lining) lining.material.color.set(anat.liningMenses);
    if (lhGlow) lhGlow.material.color.set(palette.ovulatory);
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
    if (slider && document.activeElement !== slider) slider.value = String(d);
    var pi = phaseIndexForDay(d);
    var phaseName = PHASES[pi].name;
    var key = di + ':' + pi;
    if (key === lastShownKey) return;
    lastShownKey = key;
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
      setPlaying(!playing);
      if (playing) hold = false;
      loop();
    });
  }
  if (slider) {
    slider.addEventListener('input', function () {
      setPlaying(false);
      hold = true;
      day = parseFloat(slider.value);
      syncDom(day);
      loop();
    });
  }

  function setStep(i, manual) {
    hold = false;
    step = Math.max(0, Math.min(3, i));
    steps.forEach(function (btn, idx) {
      var on = idx === step;
      btn.classList.toggle('is-active', on);
      btn.setAttribute('aria-current', on ? 'step' : 'false');
    });
    if (manual) loop();
  }
  steps.forEach(function (btn, idx) {
    btn.addEventListener('click', function () {
      setPlaying(false);
      setStep(idx, true);
    });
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
  var _lc = new THREE.Color();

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
    steps.forEach(function (btn, idx) {
      var on = idx === pi;
      if (btn.classList.contains('is-active') !== on) {
        btn.classList.toggle('is-active', on);
        btn.setAttribute('aria-current', on ? 'step' : 'false');
      }
    });
    syncDom(day);

    // lining thickness: sheds, rebuilds, holds, thins
    var liningScale = track(day, [[1, 0.95], [3, 0.66], [5, 0.45], [8, 0.62], [13, 0.85], [16, 0.9], [24, 0.88], [28, 0.72]]);
    lining.scale.set(liningScale, liningScale, 1);
    lining.material.opacity = 1;
    // the lining's colour follows its state: blood, rebuild, rich luteal, breakdown
    if (day < 7) {
      _lc.set(anat.liningMenses).lerp(_cB.set(anat.liningFollicular), track(day, [[2, 0], [7, 0.65]]));
    } else if (day < 15.5) {
      _lc.set(anat.liningFollicular).lerp(_cB.set(anat.liningOvulatory), track(day, [[10, 0], [14, 1]]));
    } else if (day < 24) {
      _lc.set(anat.liningOvulatory).lerp(_cB.set(anat.liningLuteal), track(day, [[15.5, 0], [18, 1]]));
    } else {
      _lc.set(anat.liningLuteal).lerp(_cB.set(anat.liningLate), track(day, [[23, 0], [27.5, 1]]));
    }
    lining.material.color.copy(_lc);

    // follicle growth → rupture at ovulation → corpus luteum → pale scar
    var folScale = track(day, [[1, 0.04], [5, 0.08], [8, 0.34], [11, 0.6], [13, 0.82], [14, 0.9], [14.7, 0.62], [15.7, 0.14]]);
    follicle.scale.setScalar(Math.max(0.001, folScale));
    var folFade = 1 - clamp01((day - 15.3) / 1.1);
    follicle.material.opacity = 0.78 * folFade;
    follicle.visible = folScale > 0.02 && folFade > 0.02;
    follicle.material.color.set(anat.follicle);

    // the ruptured follicle swells into a lobed yellow body
    var corpusScale = track(day, [[14.4, 0.001], [16, 0.62], [18, 1], [23.5, 1], [26, 0.8], [28.4, 0.001]]);
    corpus.scale.setScalar(Math.max(0.001, corpusScale));
    corpus.visible = corpusScale > 0.02;
    corpus.rotation.y = t * 0.16;

    // and by the end of the cycle only a small pale scar is left
    var scarScale = track(day, [[24.4, 0.001], [26.8, 0.55], [28.4, 1]]);
    scar.scale.set(1.1 * scarScale, 0.9 * scarScale, 0.8 * scarScale);
    scar.visible = scarScale > 0.02;

    labelFollicle.material.opacity = day > 4.5 && day < 15.1 ? 0.95 : 0;
    labelLuteum.material.opacity = day > 15.1 && day < 26.8 ? 0.95 : 0;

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
    if (eggCorona) eggCorona.material.opacity = egg.material.opacity * 0.18;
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

