/* Shared engine for the Entrance Hall and the Grand Dining Hall (three.js r128, global THREE).
 * Each room page builds its geometry with these helpers and then calls Halls.run(config).
 * Conventions match web/bedroom and web/library: W A S D (Shift to hurry), drag to look, E to use things,
 * 1 2 3 for drizzle / rain / storm, J for the journal, M for sound. Phone: left half walks, right half looks.
 */
(function () {
'use strict';
if (!window.THREE) { var er = document.getElementById('err'); if (er) { er.hidden = false; er.textContent = 'The 3D library did not load. Check your connection and reload.'; } return; }
const T = THREE;
const H = window.Halls = {};
const HK = window.HALLS_KIT || {};
const srgb = t => { if (T.SRGBColorSpace) t.colorSpace = T.SRGBColorSpace; else t.encoding = T.sRGBEncoding; return t; };
if (!T.CapsuleGeometry) T.CapsuleGeometry = function (r, len) { return new T.CylinderGeometry(r, r, len + 2 * r, 10); };   // r128 has none; a plain rod will do for boots and gloves
const $ = id => document.getElementById(id);
const Q = new URLSearchParams(location.search);
const AS = window.HALLS_ASSETS || null, MD = window.HALLS_MODELS || null;
H.Q = Q; H.T = T; H.$ = $;
H.touch = matchMedia('(pointer: coarse)').matches;
H.lowQ = Q.has('lq') || (H.touch && !Q.has('hq'));

// ---------- small helpers ----------
let seed = 20261128;
const rnd = H.rnd = () => { seed |= 0; seed = seed + 0x6D2B79F5 | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const rr = H.rr = (a, b) => a + (b - a) * rnd();
const lerp = H.lerp = (a, b, t) => a + (b - a) * t;
const clamp = H.clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const ease = H.ease = (cur, target, rate, dt) => cur + (target - cur) * (1 - Math.exp(-rate * dt));
const smooth = H.smooth = t => { t = clamp(t, 0, 1); return t * t * (3 - 2 * t); };

// ---------- renderer, scene, camera ----------
const canvas = $('view');
const renderer = H.renderer = new T.WebGLRenderer({ canvas, antialias: !H.lowQ, powerPreference: 'high-performance', preserveDrawingBuffer: Q.has('shot') });
if (!HK.createKit) renderer.setPixelRatio(Math.min(devicePixelRatio || 1, H.lowQ ? 1.5 : 2));
if (!HK.createKit) { renderer.outputEncoding = T.sRGBEncoding; renderer.toneMapping = T.ACESFilmicToneMapping; renderer.physicallyCorrectLights = true; }
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = T.PCFSoftShadowMap;
const scene = H.scene = new T.Scene();
scene.background = new T.Color(0x07080c);
const camera = H.camera = new T.PerspectiveCamera(70, 1, 0.05, 80);
camera.rotation.order = 'YXZ';
const room = H.room = new T.Group(); scene.add(room);

// ---------- textures and materials ----------
const loader = new T.TextureLoader();
const texCache = {}, matCache = {};
const imgCache = {};
const srgb_ = t => { if (T.SRGBColorSpace) t.colorSpace = T.SRGBColorSpace; else t.encoding = T.sRGBEncoding; };
function loadTex(src, srgb, key) {   // textures with different repeats share one decoded image
  let img = imgCache[key]; if (!img) { img = imgCache[key] = new Image(); img.src = src; }
  const t = new T.Texture(img); t.wrapS = t.wrapT = T.RepeatWrapping; t.anisotropy = H.lowQ ? 2 : 8; if (srgb) srgb_(t);
  if (img.complete && img.naturalWidth) t.needsUpdate = true; else img.addEventListener('load', () => { t.needsUpdate = true; });
  return t;
}
/** A PBR material from a bundled photo set. `tile` is the size in metres of one texture repeat. */
const LIFT = { slate: 2.6, floor: 2.0, panel: 1.8, oak: 1.35, walnut: 1.3 };
H.mat = function (name, tile, o) {
  o = o || {};
  const key = name + '|' + tile + '|' + JSON.stringify(o);
  if (matCache[key]) return matCache[key];
  const set = AS && AS.tex && AS.tex[name];
  const p = { color: o.color != null ? o.color : (set ? 0xffffff : (o.fallback || 0x7a6a58)), roughness: o.rough != null ? o.rough : 0.8, metalness: o.metal || 0 };
  if (set) {
    const rep = 1 / (tile || 1);
    const get = (m, srgb) => {
      if (!set[m]) return null;
      const t = loadTex(set[m], srgb, name + m); t.repeat.set(rep, rep); return t;
    };
    p.map = get('albedo', true);
    const nm = get('normal', false); if (nm) { p.normalMap = nm; p.normalScale = new T.Vector2(o.normal != null ? o.normal : 1, o.normal != null ? o.normal : 1); }
    const rm = get('rough', false); if (rm && o.rough == null) { p.roughnessMap = rm; p.roughness = 1; }
  }
  if (o.emissive) { p.emissive = new T.Color(o.emissive); p.emissiveIntensity = o.ei || 1; }
  if (o.transparent) { p.transparent = true; p.opacity = o.opacity; }
  const m = new T.MeshStandardMaterial(p);
  if (HK.createKit && LIFT[name]) m.color.multiplyScalar(LIFT[name]);   // modern light units are truer and darker; lift the dark albedos
  if (o.side) m.side = o.side;
  matCache[key] = m; return m;
};
H.plain = (color, rough, metal, extra) => new T.MeshStandardMaterial(Object.assign({ color, roughness: rough == null ? .7 : rough, metalness: metal || 0 }, extra || {}));
H.canvasTex = function (w, h, draw, srgb) {
  const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d'), w, h);
  const t = new T.CanvasTexture(c); t.anisotropy = 4; if (srgb !== false) srgb_(t); t.userData = { canvas: c }; return t;
};

// ---------- geometry helpers (UVs in metres, so a material's `tile` is a real size) ----------
function worldUV(geo) {
  const p = geo.attributes.position, n = geo.attributes.normal, uv = geo.attributes.uv;
  for (let i = 0; i < p.count; i++) {
    const ax = Math.abs(n.getX(i)), ay = Math.abs(n.getY(i)), az = Math.abs(n.getZ(i));
    if (ay >= ax && ay >= az) uv.setXY(i, p.getX(i), p.getZ(i));
    else if (ax >= az) uv.setXY(i, p.getZ(i), p.getY(i));
    else uv.setXY(i, p.getX(i), p.getY(i));
  }
  uv.needsUpdate = true; return geo;
}
H.worldUV = worldUV;
/** Axis-aligned box from min/max corners. */
H.box = function (x0, x1, y0, y1, z0, z1, mat, parent, o) {
  const g = worldUV(new T.BoxGeometry(x1 - x0, y1 - y0, z1 - z0));
  // BoxGeometry is centred; UVs are computed in local space, offset so the pattern is anchored in the world
  const m = new T.Mesh(g, mat); m.position.set((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2);
  m.castShadow = !(o && o.noCast); m.receiveShadow = true; (parent || room).add(m); return m;
};
H.put = function (geo, mat, x, y, z, parent, o) {
  const m = new T.Mesh(geo, mat); m.position.set(x, y, z); m.castShadow = !(o && o.noCast); m.receiveShadow = !(o && o.noRecv); (parent || room).add(m); return m;
};
H.cyl = function (rt, rb, h, seg, mat, x, y, z, parent, o) {
  const g = new T.CylinderGeometry(rt, rb, h, seg || 24); const m = H.put(g, mat, x, y, z, parent, o); return m;
};
H.plane = function (w, h, mat, x, y, z, ry, parent, rx) {
  const g = new T.PlaneGeometry(w, h); const m = new T.Mesh(g, mat); m.position.set(x, y, z); m.rotation.set(rx || 0, ry || 0, 0, 'YXZ');
  m.receiveShadow = true; (parent || room).add(m); return m;
};
/** A beam between two points. Section w x d. */
H.beam = function (a, b, w, d, mat, parent) {
  const len = a.distanceTo(b); const g = worldUV(new T.BoxGeometry(len, w, d));
  const m = new T.Mesh(g, mat); m.position.copy(a).add(b).multiplyScalar(.5);
  const dir = b.clone().sub(a).normalize(); m.quaternion.setFromUnitVectors(new T.Vector3(1, 0, 0), dir);
  m.castShadow = m.receiveShadow = true; (parent || room).add(m); return m;
};
/** Rounded-corner box for upholstery. */
H.rbox = function (w, h, d, r, mat, x, y, z, parent) {
  r = Math.min(r, w / 2 - .001, h / 2 - .001, d / 2 - .001);
  const s = new T.Shape(); const hw = w / 2 - r, hh = h / 2 - r;
  s.moveTo(-hw, -h / 2); s.lineTo(hw, -h / 2); s.absarc(hw, -hh, r, -Math.PI / 2, 0); s.lineTo(w / 2, hh); s.absarc(hw, hh, r, 0, Math.PI / 2);
  s.lineTo(-hw, h / 2); s.absarc(-hw, hh, r, Math.PI / 2, Math.PI); s.lineTo(-w / 2, -hh); s.absarc(-hw, -hh, r, Math.PI, Math.PI * 1.5);
  const g = new T.ExtrudeGeometry(s, { depth: d - 2 * r, bevelEnabled: true, bevelThickness: r, bevelSize: r, bevelSegments: 3, curveSegments: 6 });
  g.translate(0, 0, -(d - 2 * r) / 2); const m = new T.Mesh(g, mat); m.position.set(x, y, z); m.castShadow = m.receiveShadow = true; (parent || room).add(m); return m;
};

/** A wall slab with rectangular or arched openings, built from one extruded shape.
 *  axis 'x': runs along x from `a` to `b` at fixed z (thick wall spans z..z+th, facing inward by `th` sign).
 *  axis 'z': runs along z from `a` to `b` at fixed x.
 *  openings: [{ at, w, h0, h1, arch }] along the wall measured from `a`. */
H.wall = function (axis, a, b, fixed, th, h, mat, openings, parent, y0) {
  const len = b - a; const s = new T.Shape();
  s.moveTo(0, 0); s.lineTo(len, 0); s.lineTo(len, h); s.lineTo(0, h); s.lineTo(0, 0);
  (openings || []).forEach(o => {
    const x0 = o.at, x1 = o.at + o.w, h0 = o.h0 || 0, h1 = o.h1; const hp = new T.Path();
    if (o.arch) {
      const r = o.w / 2, sp = h1 - r; hp.moveTo(x0, h0); hp.lineTo(x1, h0); hp.lineTo(x1, sp);
      hp.absarc(x0 + r, sp, r, 0, Math.PI, false); hp.lineTo(x0, h0);
    } else { hp.moveTo(x0, h0); hp.lineTo(x1, h0); hp.lineTo(x1, h1); hp.lineTo(x0, h1); hp.lineTo(x0, h0); }
    s.holes.push(hp);
  });
  const g = new T.ExtrudeGeometry(s, { depth: Math.abs(th), bevelEnabled: false, curveSegments: 20 });
  const m = new T.Mesh(g, mat); m.castShadow = m.receiveShadow = true;
  if (axis === 'x') { m.position.set(a, y0 || 0, th > 0 ? fixed : fixed + th); }
  else { m.rotation.y = -Math.PI / 2; m.position.set(th > 0 ? fixed + th : fixed, y0 || 0, a); }
  // extrude depth runs along local +z; for axis 'z' rotate so local +x runs along world +z and depth along +x
  (parent || room).add(m); return m;
};

// ---------- models ----------
H.models = {};
let gltfLoader = null;
H.loadModels = function (names) {
  return new Promise(res => {
    if (!MD || !T.GLTFLoader) return res();
    gltfLoader = gltfLoader || new T.GLTFLoader();
    let n = names.filter(k => MD[k]).length; if (!n) return res();
    names.forEach(k => {
      if (!MD[k]) return;
      const bin = atob(MD[k]), buf = new Uint8Array(bin.length); for (let i = 0; i < bin.length; i++) buf[i] = bin.charCodeAt(i);
      gltfLoader.parse(buf.buffer, '', g => { H.models[k] = g.scene; if (--n === 0) res(); }, () => { if (--n === 0) res(); });
    });
  });
};
/** Clone a loaded model, scale it so its tallest side (or `fit` axis) is `size` metres, and put its base at (x,y,z). */
H.model = function (name, x, y, z, o) {
  o = o || {}; const src = H.models[name]; if (!src) return null;
  const g = src.clone(true); const box = new T.Box3().setFromObject(g); const sz = box.getSize(new T.Vector3());
  const dim = o.axis === 'x' ? sz.x : o.axis === 'z' ? sz.z : sz.y; const k = (o.size || 1) / dim;
  g.scale.setScalar(k); box.setFromObject(g); const c = box.getCenter(new T.Vector3());
  const wrap = new T.Group(); wrap.add(g); g.position.set(-c.x, -box.min.y + (o.lift || 0), -c.z);
  if (o.top) { g.position.y = -box.max.y; }
  wrap.position.set(x, y, z); wrap.rotation.y = o.ry || 0; if (o.rz) wrap.rotation.z = o.rz;
  g.traverse(m => { if (m.isMesh) { m.castShadow = o.cast !== false; m.receiveShadow = true; if (m.material && m.material.envMapIntensity != null) m.material.envMapIntensity = 1; } });
  (o.parent || room).add(wrap); return wrap;
};

// ---------- fake contact shadows under furniture ----------
let blobTex = null;
H.blob = function (x, z, w, d, op, y, parent) {
  if (!blobTex) blobTex = H.canvasTex(64, 64, (g, W, Hh) => { const gr = g.createRadialGradient(32, 32, 2, 32, 32, 32); gr.addColorStop(0, 'rgba(0,0,0,1)'); gr.addColorStop(.6, 'rgba(0,0,0,.45)'); gr.addColorStop(1, 'rgba(0,0,0,0)'); g.fillStyle = gr; g.fillRect(0, 0, W, Hh); }, false);
  const m = new T.Mesh(new T.PlaneGeometry(w, d), new T.MeshBasicMaterial({ map: blobTex, transparent: true, opacity: op == null ? .5 : op, depthWrite: false }));
  m.rotation.x = -Math.PI / 2; m.position.set(x, (y || 0) + .012, z); m.renderOrder = 2; (parent || room).add(m); return m;
};

// ---------- flames and lights ----------
const flameTex = H.canvasTex(64, 128, (g, w, h) => {
  const gr = g.createRadialGradient(32, 84, 2, 32, 80, 50); gr.addColorStop(0, 'rgba(255,250,225,1)'); gr.addColorStop(.25, 'rgba(255,205,110,.95)'); gr.addColorStop(.6, 'rgba(255,130,40,.45)'); gr.addColorStop(1, 'rgba(255,90,20,0)');
  g.fillStyle = gr; g.beginPath(); g.moveTo(32, 4); g.bezierCurveTo(52, 50, 60, 84, 32, 118); g.bezierCurveTo(4, 84, 12, 50, 32, 4); g.fill();
}, true);
const blueFlameTex = H.canvasTex(64, 128, (g, w, h) => {
  const gr = g.createRadialGradient(32, 84, 2, 32, 80, 50); gr.addColorStop(0, 'rgba(235,245,255,1)'); gr.addColorStop(.25, 'rgba(120,180,255,.95)'); gr.addColorStop(.6, 'rgba(60,110,255,.45)'); gr.addColorStop(1, 'rgba(40,70,255,0)');
  g.fillStyle = gr; g.beginPath(); g.moveTo(32, 4); g.bezierCurveTo(52, 50, 60, 84, 32, 118); g.bezierCurveTo(4, 84, 12, 50, 32, 4); g.fill();
}, true);
H.flames = [];
/** A flame sprite at world (x,y,z). `size` is flame height in metres. Optional `light` adds a flickering PointLight. */
H.flame = function (x, y, z, size, o) {
  o = o || {};
  const mat = new T.SpriteMaterial({ map: o.blue ? blueFlameTex : flameTex, transparent: true, depthWrite: false, blending: T.AdditiveBlending, fog: false });
  mat.color.setScalar(o.hdr || 1.8); const sp = new T.Sprite(mat); sp.scale.set(size * .5, size, 1); sp.center.set(.5, .12); sp.position.set(x, y, z); (o.parent || room).add(sp);
  const f = { sp, size, base: size, seed: rnd() * 100, on: o.lit !== false, k: o.lit === false ? 0 : 1, light: null, li: o.li || 0, blue: !!o.blue };
  if (o.light) {
    const L = new T.PointLight(o.blue ? 0x6f9bff : 0xffb55e, 0, o.dist || 9, 2); L.position.set(x, y + size * .4, z); L.castShadow = !!o.shadow && !H.lowQ;
    if (L.castShadow) { L.shadow.mapSize.set(512, 512); L.shadow.bias = -0.002; L.shadow.radius = 3; L.shadow.camera.near = .2; }
    (o.parent || room).add(L); f.light = L;
  }
  H.flames.push(f); return f;
};
H.setFlame = (f, on) => { f.on = on; };
function flameFrame(dt, t) {
  H.flames.forEach(f => {
    f.k = ease(f.k, f.on ? 1 : 0, f.on ? 6 : 10, dt);
    const fl = .88 + .12 * Math.sin(t * 9 + f.seed) * Math.sin(t * 13.3 + f.seed * 2) + .05 * Math.sin(t * 27 + f.seed);
    const s = f.size * f.k * fl; f.sp.visible = f.k > .02; f.sp.scale.set(s * .5, s, 1); f.sp.material.opacity = Math.min(1, f.k * 1.1);
    f.sp.position.x += Math.sin(t * 3 + f.seed) * .0004;
    if (f.light) f.light.intensity = f.li * f.k * (.9 + .1 * fl) * (H.dim || 1);
  });
}
H.candle = function (x, y, z, h, o) {
  o = o || {}; const g = new T.Group(); g.position.set(x, y, z); (o.parent || room).add(g);
  const wax = H.plain(o.color || 0xefe2c4, .55, 0, { emissive: 0x3a2208, emissiveIntensity: .0 });
  const c = new T.Mesh(new T.CylinderGeometry(.011, .013, h, 12), wax); c.position.y = h / 2; c.castShadow = true; g.add(c);
  const drip = new T.Mesh(new T.SphereGeometry(.014, 8, 6), wax); drip.scale.y = .5; drip.position.set(.006, h - .004, .003); g.add(drip);
  const f = H.flame(x, y + h + .004, z, o.flame || .06, { lit: o.lit, light: o.light, li: o.li, dist: o.dist, shadow: o.shadow, blue: o.blue, parent: o.parent });
  f.wax = c; return f;
};

// ---------- environment map (so metals and varnish reflect something) ----------
H.bakeEnv = function (tint) {
  try {
    const pm = new T.PMREMGenerator(renderer); const es = new T.Scene(); es.background = new T.Color(0x0e0c0a);
    const mk = (c, i) => new T.MeshBasicMaterial({ color: new T.Color(c).multiplyScalar(i) });
    const wallm = new T.Mesh(new T.BoxGeometry(20, 12, 20), new T.MeshBasicMaterial({ color: tint || 0x3a3028, side: T.BackSide })); es.add(wallm);
    [[-8, 4, -9.5], [0, 4, -9.5], [8, 4, -9.5]].forEach(p => { const w = new T.Mesh(new T.PlaneGeometry(2.4, 5), mk(0x9db4c8, 2.2)); w.position.set(p[0], p[1], p[2]); es.add(w); });
    const lamp = new T.Mesh(new T.SphereGeometry(.6, 8, 8), mk(0xffb060, 14)); lamp.position.set(2, 6, 3); es.add(lamp);
    const rt = pm.fromScene(es, 0.03); scene.environment = rt.texture; pm.dispose();
  } catch (e) { /* the room still renders without it */ }
};

// ---------- weather and time of day ----------
const TOD = {
  night:{ sun: [0.55, 0xa8bfe8], hemi: [0.22, 0x5a6f96, 0x1a1612], amb: 0.1, exp: 0.95, sky: [0x0b1020, 0x1a2638], light: .1, env:.55 },
  dawn: { sun: [0.9, 0xffd6c2], hemi: [0.9, 0x9fb0c8, 0x40382e], amb: 0.12, exp: 1.0, sky: [0x55698a, 0xe3b9a0], light: .45, env: .6 },
  day: { sun: [4.0, 0xfff1dd], hemi: [1.4, 0xbcd0e6, 0x5a4a3a], amb: 0.1, exp: 1.0, sky: [0x7fa4d0, 0xdfe9f0], light: 1, env: 1 },
  gold: { sun: [5.5, 0xffa347], hemi: [0.9, 0xe3b98a, 0x4e3a28], amb: 0.1, exp: 1.0, sky: [0x5d78a8, 0xf7b56a], light: .8, env: .8 },
};
H.TOD = TOD; H.todNames = ['night', 'dawn', 'day', 'gold'];
H.S = { tod: Q.get('tod') || 'night', rain: Q.has('rain') ? +Q.get('rain') : 1, sound: true, started: false, busy: false, found: [], reading: false };
if (!TOD[H.S.tod]) H.S.tod = 'night';
H.sun = new T.DirectionalLight(0xffffff, 0); H.sun.castShadow = true;
H.sun.shadow.mapSize.set(H.lowQ ? 1024 : 2048, H.lowQ ? 1024 : 2048); H.sun.shadow.bias = -0.0004; H.sun.shadow.normalBias = 0.03; H.sun.shadow.radius = 3;
scene.add(H.sun, H.sun.target);
H.hemi = new T.HemisphereLight(0xffffff, 0x222222, 0); scene.add(H.hemi);
H.cur = { sun: 0, hemi: 0, exp: 1, sc: new T.Color(), hc: new T.Color(), hg: new T.Color(), light: .1 };
H.views = [];        // window views: { mat, paint(g, w, h, sky), canvas, tex, dirty }
H.rainPanes = [];
H.onTod = [];
/** Where the sun/moon comes from, as a unit vector from the room's centre; its shadow box covers x/z within `r`. */
H.setSun = function (from, cx, cz, r, h) {
  const d = from.clone().normalize(); H.sun.position.set(cx + d.x * 24, (h || 3) + d.y * 24, cz + d.z * 24); H.sun.target.position.set(cx, h || 3, cz);
  const c = H.sun.shadow.camera; c.left = -r; c.right = r; c.top = r; c.bottom = -r; c.near = 1; c.far = 60; c.updateProjectionMatrix();
};
H.skyNow = () => { const k = TOD[H.S.tod]; const rain = H.S.rain; const light = k.light * (1 - rain * .28); return { top: new T.Color(k.sky[0]).lerp(new T.Color(0x39434d), rain * .35), bottom: new T.Color(k.sky[1]).lerp(new T.Color(0x5a6168), rain * .45), light, rain, tod: H.S.tod }; };
H.markViews = () => H.views.forEach(v => v.dirty = true);
function viewFrame() {
  H.views.forEach(v => {
    if (!v.dirty) return; v.dirty = false; const sky = H.skyNow(); const g = v.canvas.getContext('2d');
    v.paint(g, v.canvas.width, v.canvas.height, sky); v.tex.needsUpdate = true;
    v.mat.color.setScalar(H.kit ? 1.7 : 1);
  });
}
/** Glass with a painted outdoor scene behind it. `paint(g, w, h, sky)` draws the view. */
H.windowView = function (w, h, x, y, z, ry, paint, o) {
  o = o || {}; const px = o.px || 96;
  const cw = Math.round(w * px), ch = Math.round(h * px);
  const tex = H.canvasTex(cw, ch, () => {}, true); const mat = new T.MeshBasicMaterial({ map: tex, fog: false, toneMapped: false });
  const m = new T.Mesh(new T.PlaneGeometry(w, h), mat); m.position.set(x, y, z); m.rotation.y = ry; room.add(m);
  const v = { mat, paint, canvas: tex.userData.canvas, tex, dirty: true, mesh: m }; H.views.push(v);
  if (o.bare) return v;
  // glass, with a hint of reflection
  const gl = new T.Mesh(new T.PlaneGeometry(w, h), new T.MeshPhysicalMaterial({ color: 0xffffff, transparent: true, opacity: .06, roughness: .05, metalness: 0, clearcoat: 1, depthWrite: false }));
  const n = new T.Vector3(Math.sin(ry), 0, Math.cos(ry)); gl.position.copy(m.position).addScaledVector(n, .02); gl.rotation.y = ry; room.add(gl);
  // rain streaks on the glass
  const rp = H.rainPane(w, h, m.position.x + n.x * .03, y, m.position.z + n.z * .03, ry); v.rain = rp;
  return v;
};
let dropTex = null;
H.rainPane = function (w, h, x, y, z, ry) {
  if (!dropTex) { dropTex = H.canvasTex(256, 256, (g, W, Hh) => {
    g.clearRect(0, 0, W, Hh);
    for (let i = 0; i < 70; i++) { const px = rnd() * W, py = rnd() * Hh, len = 30 + rnd() * 90; const gr = g.createLinearGradient(px, py, px, py + len); gr.addColorStop(0, 'rgba(210,225,240,0)'); gr.addColorStop(.7, 'rgba(210,225,240,.35)'); gr.addColorStop(1, 'rgba(240,250,255,.6)'); g.strokeStyle = gr; g.lineWidth = .8 + rnd() * 1.2; g.beginPath(); g.moveTo(px, py); g.lineTo(px + 1, py + len); g.stroke(); }
    for (let i = 0; i < 160; i++) { g.fillStyle = 'rgba(230,240,250,' + (.12 + rnd() * .25) + ')'; g.beginPath(); g.arc(rnd() * W, rnd() * Hh, .8 + rnd() * 1.7, 0, 7); g.fill(); }
  }, true); dropTex.wrapS = dropTex.wrapT = T.RepeatWrapping; }
  const t = dropTex.clone(); t.needsUpdate = true; t.repeat.set(Math.max(1, w / 1.1), Math.max(1, h / 1.1));
  const m = new T.Mesh(new T.PlaneGeometry(w, h), new T.MeshBasicMaterial({ map: t, transparent: true, opacity: 0, depthWrite: false, fog: false, toneMapped: false }));
  m.position.set(x, y, z); m.rotation.y = ry; m.renderOrder = 3; room.add(m); const p = { m, t, off: rnd() }; H.rainPanes.push(p); return p;
};
function rainFrame(dt) {
  const r = H.S.rain; H.rainPanes.forEach(p => { p.off += dt * (.04 + r * .07); p.t.offset.y = -p.off; p.m.material.opacity = r === 0 ? 0 : (.35 + .3 * r) * (H.cur.light < .3 ? .75 : 1); p.m.visible = r > 0; });
}
H.setTod = function (name, silent) {
  if (!TOD[name]) return; H.S.tod = name; H.markViews(); H.onTod.forEach(f => f(name)); if (H.kit) { H.kit.envScale = TOD[name].env; H.kit._applyEnv(); clearTimeout(H._probeT); H._probeT = setTimeout(() => H.bakeProbe(), 2500); } if (H.ss && H.ss.started) H.ss.setTime(SSTIME[name]);
  document.querySelectorAll('[data-tod]').forEach(b => b.setAttribute('aria-pressed', String(b.dataset.tod === name)));
  if (!silent) H.note({ night: 'Night comes back down over the headland.', dawn: 'The first grey light, thin and cold, under the doors.', day: 'Midday: the whole sky is one bright, wet, silvery colour.', gold: 'The rain thins, and low gold light comes in through the glass.' }[name], 3200);
};
H.setRain = function (i, silent) {
  H.S.rain = i; ['w0', 'w1', 'w2'].forEach((id, k) => { const b = $(id); if (b) b.setAttribute('aria-pressed', String(k + 1 === i)); });
  H.markViews(); if (i === 3) H.S.nextFlash = Math.min(H.S.nextFlash || 9, 3);
  if (H.A) H.A.setRain(i);
};
function todFrame(dt) {
  const k = TOD[H.S.tod], c = H.cur, rain = H.S.rain / 3;
  const sunI = k.sun[0] * (1 - rain * (H.S.tod === 'night' ? .25 : .6));
  const sunTarget = H.sunOn === false ? 0 : sunI;
  c.sun = ease(c.sun, sunTarget, 2.5, dt); c.hemi = ease(c.hemi, k.hemi[0] * (1 - rain * .25), 2.5, dt); c.exp = ease(c.exp, k.exp, 2, dt); c.light = ease(c.light, k.light * (1 - rain * .28), 2, dt);
  c.sc.lerp(new T.Color(k.sun[1]), 1 - Math.exp(-3 * dt)); c.hc.lerp(new T.Color(k.hemi[1]), 1 - Math.exp(-3 * dt)); c.hg.lerp(new T.Color(k.hemi[2]), 1 - Math.exp(-3 * dt));
  H.sun.intensity = c.sun; H.sun.color.copy(c.sc); H.hemi.intensity = c.hemi; H.hemi.color.copy(c.hc); H.hemi.groundColor.copy(c.hg);
  // storm flashes
  let flash = 0;
  if (H.S.rain === 3 && H.S.started && !H.ss) {
    H.S.nextFlash = (H.S.nextFlash == null ? 8 : H.S.nextFlash) - dt;
    if (H.S.nextFlash < 0) { H.S.flashT = .45; H.S.nextFlash = rr(12, 28); }
  }
  if (H.S.flashT > 0) { H.S.flashT -= dt; flash = Math.max(0, Math.sin(H.S.flashT * 30)) * (H.S.flashT > .2 ? 1 : .5); }
  if (flash > 0) H.hemi.intensity += flash * 3.5;
  renderer.toneMappingExposure = c.exp * (H.exposure || 1);
  H.flash = flash;
  scene.background.copy(new T.Color(k.sky[0]).multiplyScalar(.35));
}

// ---------- audio (the shared soundscape kit, web/shared/soundscape.js) ----------
H.A = null; H.ss = null;
const SFX = { creak: 'creak', door: 'creak', cloth: 'stir', clink: 'clink', page: 'pageTurn', drawer: 'scrape', match: 'candlePop', wick: 'candlePop', blow: 'gust', clock: 'clock', step: null };
const SSTIME = { night: 'night', dawn: 'dawn', day: 'day', gold: 'golden' };
function startAudio() {
  if (!HK.Soundscape) return;
  const ss = H.ss = new HK.Soundscape({ base: window.HALLS_AUDIO_BASE || '../../assets/audio/' });
  ss.onLightning = st => { H.S.flashT = .45; };
  ss.start().then(() => {
    ss.goTo(H.cfg.room || 'entrance', { fade: 1.2 }); ss.setWeather(['off', 'drizzle', 'steady', 'storm'][H.S.rain]); ss.setTime(SSTIME[H.S.tod]);
    if (!H.S.sound) ss.setVolumes({ master: 0 });
    H.A = { ctx: ss.ctx, master: ss.sfxBus,
      play(name, vol, rate) { const v = SFX[name]; if (!v) return false; try { ss.sfx(v, { level: vol == null ? .5 : vol, pitch: rate }); } catch (e) {} return true; },
      set(name, v) { if (name === 'fire') ss.setFire(Math.min(1, v * 1.6)); },
      setRain(i) { ss.setWeather(['off', 'drizzle', 'steady', 'storm'][i]); },
      window(d) { ss.setWindowDistance(d); },
      room(key) { if (H.A._room !== key) { H.A._room = key; ss.goTo(key, { fade: 1.5 }); } },
      mute(m) { ss.setVolumes({ master: m ? 0 : 1 }); } };
    H.A._room = H.cfg.room || 'entrance'; if (H.onAudio) H.onAudio(H.A);
  }).catch(() => {});
}
H.sfx = (n, v, r) => { if (H.A && H.S.sound) H.A.play(n, v, r); };

// ---------- UI: notes, hints, journal ----------
let noteTimer = 0;
H.note = function (html, ms) { const n = $('note'); n.innerHTML = html; n.classList.add('on'); clearTimeout(noteTimer); noteTimer = setTimeout(() => n.classList.remove('on'), ms || 4400); };
const JKEY = 'wrenhaven.journal.halls';
H.loadJournal = () => { try { H.S.found = JSON.parse(localStorage.getItem(JKEY) || '[]'); } catch (e) { H.S.found = []; } };
H.found = function (id, line, entry) {
  if (H.S.found.some(f => f.id === id)) return;
  H.S.found.push({ id, entry: entry || line }); try { localStorage.setItem(JKEY, JSON.stringify(H.S.found)); } catch (e) {}
  H.note(line + '<small>noted in your journal</small>', 5600);
};
H.journalHTML = function (intro) {
  const items = H.S.found.map(f => '<li>' + f.entry + '</li>').join('');
  return '<p class="date">Your journal</p>' + (intro || '') + (items ? '<ul>' + items + '</ul>' : '<p>Nothing written yet. Look at things closely.</p>');
};
H.readPage = function (html, cls) { H.S.reading = true; $('pageBody').className = cls || ''; $('pageBody').innerHTML = html + '<small>E, or a click, puts it down.</small>'; $('page').hidden = false; if (document.pointerLockElement) document.exitPointerLock(); H.sfx('page', .5); };
H.closePage = function () { H.S.reading = false; $('page').hidden = true; if (H.onClosePage) H.onClosePage(); };

// ---------- movement, look, interaction ----------
const keys = {}; let yaw = 0, pitch = 0; H.player = { x: 0, y: 0, z: 0, eye: 1.6 };
H.cfg = null; let bob = 0, stepDist = 0;
H.things = [];
let target = null;
function findThing() {
  const p = H.player, fwd = new T.Vector3(-Math.sin(yaw) * Math.cos(pitch), Math.sin(pitch), -Math.cos(yaw) * Math.cos(pitch));
  let best = null, bs = 1e9; const eye = new T.Vector3(p.x, p.y + p.eye, p.z);
  H.things.forEach(t => {
    if (t.on && !t.on()) return;
    const pos = typeof t.pos === 'function' ? t.pos() : t.pos; const d = pos.clone().sub(eye); const dist = d.length();
    if (dist > (t.r || 1.8)) return; d.normalize(); const dot = d.dot(fwd); if (dot < (t.cone != null ? t.cone : .72)) return;
    const sc = dist * (2.2 - dot); if (sc < bs) { bs = sc; best = t; }
  });
  return best;
}
H.interact = function () { if (!H.S.started || H.S.busy || H.S.reading) { if (H.S.reading && !H.S.noClose) H.closePage(); return; } const t = findThing(); if (t) { t.act(t); } };
function hintFrame() {
  const t = (!H.S.started || H.S.reading || H.S.busy) ? null : findThing(); target = t;
  const hb = $('hint'); if (t) { const lab = typeof t.label === 'function' ? t.label() : t.label; hb.innerHTML = '<b>' + (H.touch ? 'tap' : 'E') + '</b>' + lab; hb.classList.add('on'); } else hb.classList.remove('on');
}
function resize() { const w = innerWidth, h = innerHeight; if (H.kit) H.kit.resize(w, h); else renderer.setSize(w, h, false); camera.aspect = w / h; camera.fov = w < h ? 84 : 70; camera.updateProjectionMatrix(); }
addEventListener('resize', resize);
addEventListener('keydown', e => {
  if (e.target && e.target.tagName === 'INPUT') { if (e.code === 'Enter' && H.onSay) H.onSay(e.target.value); if (e.code === 'Escape') H.closeSay(); return; }
  keys[e.code] = true;
  if (e.code === 'KeyE' || e.code === 'Enter') H.interact();
  if (e.code === 'Escape') { if (H.S.reading) H.closePage(); }
  if (e.code === 'KeyJ') { if (H.S.reading) H.closePage(); else if (H.S.started) H.readPage(H.journalHTML(H.cfg && H.cfg.journalIntro)); }
  if (e.code === 'KeyM') H.setSound(!H.S.sound);
  if (e.code === 'Digit1') H.setRain(1); if (e.code === 'Digit2') H.setRain(2); if (e.code === 'Digit3') H.setRain(3);
  if (e.code === 'KeyT' && H.S.started) { const i = H.todNames.indexOf(H.S.tod); H.setTod(H.todNames[(i + 1) % 4]); }
  if (e.code === 'KeyG' && H.S.started) H.setTod(H.S.tod === 'gold' ? 'night' : 'gold');
  if (e.code === 'ArrowRight' && H.S.reading && H.onArrow) H.onArrow(1); if (e.code === 'ArrowLeft' && H.S.reading && H.onArrow) H.onArrow(-1);
});
addEventListener('keyup', e => { keys[e.code] = false; });
addEventListener('blur', () => { for (const k in keys) keys[k] = false; });
H.setSound = v => { H.S.sound = v; const b = $('snd'); if (b) b.setAttribute('aria-pressed', String(v)); if (H.A) H.A.mute(!v); };
let drag = null, moved = 0; const joy = { id: null, x0: 0, y0: 0, x: 0, y: 0 };
function look(dx, dy, k) { yaw -= dx * k; pitch = clamp(pitch - dy * k, -1.35, 1.35); }
canvas.addEventListener('pointerdown', e => {
  if (!H.S.started) return; canvas.setPointerCapture(e.pointerId);
  if (e.pointerType === 'touch' && e.clientX < innerWidth * .45) { joy.id = e.pointerId; joy.x0 = e.clientX; joy.y0 = e.clientY; joy.x = joy.y = 0; return; }
  drag = { id: e.pointerId, x: e.clientX, y: e.clientY }; moved = 0;
});
canvas.addEventListener('pointermove', e => {
  if (e.pointerId === joy.id) { joy.x = clamp((e.clientX - joy.x0) / 50, -1, 1); joy.y = clamp((e.clientY - joy.y0) / 50, -1, 1); return; }
  if (!drag || e.pointerId !== drag.id) return; const dx = e.clientX - drag.x, dy = e.clientY - drag.y; drag.x = e.clientX; drag.y = e.clientY; moved += Math.abs(dx) + Math.abs(dy);
  look(dx, dy, e.pointerType === 'touch' ? .0075 : .0042);
});
const up = e => { if (e.pointerId === joy.id) { joy.id = null; joy.x = joy.y = 0; } if (drag && e.pointerId === drag.id) { if (moved < 6 && H.S.reading) H.closePage(); drag = null; } };
canvas.addEventListener('pointerup', up); canvas.addEventListener('pointercancel', up);
$('page').addEventListener('click', () => { if (H.S.reading && !H.S.noClose) H.closePage(); });
$('hint').addEventListener('click', e => { e.stopPropagation(); H.interact(); });
/** Sit down at (x,z), looking `yaw`; any movement key stands you back up at `stand`. The seat lowers the eye by `drop`. */
H.sit = function (x, z, yawTo, stand, drop) { H.S.seat = { x, z, stand, drop: drop || .5 }; H.player.x = x; H.player.z = z; yaw = yawTo; pitch = -.18; };
H.standUp = function () { const s = H.S.seat; if (!s) return; H.S.seat = null; H.player.x = s.stand.x; H.player.z = s.stand.z; };
function move(dt) {
  if (H.S.reading || H.S.busy || H.S.noMove) return;
  if (H.S.seat) { if (keys.KeyW || keys.KeyS || keys.KeyA || keys.KeyD || keys.ArrowUp || keys.ArrowDown || Math.hypot(joy.x, joy.y) > .4) H.standUp(); return; }
  const f = (keys.KeyW || keys.ArrowUp ? 1 : 0) - (keys.KeyS || keys.ArrowDown ? 1 : 0) - joy.y, s = (keys.KeyD ? 1 : 0) - (keys.KeyA ? 1 : 0) + joy.x;
  const len = Math.hypot(f, s); if (len < .05) return;
  const sp = (keys.ShiftLeft || keys.ShiftRight ? 3.1 : 1.7) * dt * Math.min(1, len); const nf = f / Math.max(1, len), ns = s / Math.max(1, len);
  const dx = (-Math.sin(yaw) * nf + Math.cos(yaw) * ns) * sp, dz = (-Math.cos(yaw) * nf - Math.sin(yaw) * ns) * sp;
  const p = H.player, w = H.cfg.walkable;
  if (w(p.x + dx, p.z + dz)) { p.x += dx; p.z += dz; } else if (w(p.x + dx, p.z)) p.x += dx; else if (w(p.x, p.z + dz)) p.z += dz;
  stepDist += Math.hypot(dx, dz); bob += Math.hypot(dx, dz) * 5.2;
  if (H.ss && H.ss.started && H.S.sound) H.ss.walk(Math.hypot(dx, dz), { running: !!(keys.ShiftLeft || keys.ShiftRight) });
}

// ---------- leaving through doors ----------
H.leaveTo = function (url, stuck, onStuck) {
  if (H.S.busy) return; H.S.busy = true;
  const go = () => { location.href = url; };
  const back = () => { $('fade').classList.remove('on'); H.S.busy = false; H.note(stuck, 4400); if (onStuck) onStuck(); };
  const sh = window.Wrenhaven && Wrenhaven.embedded;   // inside the game shell the shell swaps areas; a door it does not know is stuck
  if (sh && !Wrenhaven.can(url)) { H.S.busy = false; H.note(stuck, 4400); if (onStuck) onStuck(); return; }
  $('fade').classList.add('on');
  setTimeout(() => {
    if (sh) { if (!Wrenhaven.go(url)) back(); return; }
    if (location.protocol === 'file:') { go(); return; }
    fetch(url, { method: 'HEAD' }).then(r => r.ok ? go() : back()).catch(back);
  }, 600);
};
/** Query string to carry the weather and time of day across a door. */
H.carry = (extra) => '?rain=' + H.S.rain + '&tod=' + H.S.tod + (extra || '');
H.stuck = (what) => () => H.note(what, 4600);

// ---------- say-it prompt (for the portrait passage) ----------
H.openSay = function (placeholder, onSay) {
  const box = $('say'); box.hidden = false; const inp = box.querySelector('input'); inp.placeholder = placeholder; inp.value = ''; H.onSay = onSay; H.S.noMove = true; keysClear(); setTimeout(() => inp.focus(), 50);
};
H.closeSay = function () { const box = $('say'); box.hidden = true; box.querySelector('input').blur(); H.S.noMove = false; H.onSay = null; };
function keysClear() { for (const k in keys) keys[k] = false; }

// ---------- start / main loop ----------
H.begin = function () {
  if (H.S.started) return; H.S.started = true; $('veil').classList.add('gone'); $('ctl').hidden = false; $('where').hidden = false;
  try { startAudio(); } catch (e) {}
  if (H.cfg.onBegin) H.cfg.onBegin();
};
let last = 0, tAll = 0;
function frame(now) {
  requestAnimationFrame(frame);
  const dt = Math.min(.05, (now - last) / 1000 || .016); last = now; tAll += dt;
  if (H.S.started) move(dt);
  const p = H.player; const floorY = (H.cfg.floorY ? H.cfg.floorY(p.x, p.z) : 0) - (H.S.seat ? H.S.seat.drop : 0); p.y = ease(p.y, floorY, 14, dt);
  const b = Math.sin(bob) * .018 * (H.S.started ? 1 : 0);
  camera.position.set(p.x, p.y + p.eye + b, p.z); camera.rotation.y = yaw; camera.rotation.x = pitch;
  H.yaw = yaw; H.camY = camera.position.y;
  todFrame(dt); viewFrame(); rainFrame(dt); flameFrame(dt, tAll);
  if (H.cfg.frame) H.cfg.frame(dt, tAll);
  if (H.A) { const rs = H.cfg.audioFrame; if (rs) rs(H.A, dt); }
  hintFrame();
  const w = $('where'); if (H.cfg.where && !H.S.reading) { const t = H.cfg.where(); if (w.textContent !== t) w.textContent = t; }
  if (H.kit) H.kit.render(); else renderer.render(scene, camera);
}
H.bakeProbe = function () { if (H.kit && H.cfg && H.cfg.probeAt) { H.sunWas = H.sun.visible; H.kit.bakeProbe(new T.Vector3(...H.cfg.probeAt)); } };
H.run = async function (cfg) {
  H.cfg = cfg;
  if (HK.createKit) { try { H.kit = await HK.createKit({ renderer, scene, camera, preset: Q.get('preset') || 'photoreal-hero', quality: H.lowQ ? 'low' : (Q.get('q') || 'auto') }); H.exposure = +(Q.get("ex") || 1.1); H.kit.envScale = TOD[H.S.tod].env; } catch (e) { console.warn('render kit failed, plain three.js', e); H.kit = null; } }
  H.loadJournal(); resize(); if (H.kit && cfg.onKit) cfg.onKit(H.kit);
  const s = cfg.spawn; H.player.x = s.x; H.player.z = s.z; H.player.y = cfg.floorY ? cfg.floorY(s.x, s.z) : 0; yaw = s.yaw || 0; pitch = s.pitch || 0;
  H.things = cfg.things || [];
  H.setRain(H.S.rain, true); H.setTod(H.S.tod, true); H.cur.sc.set(TOD[H.S.tod].sun[1]); H.cur.hc.set(TOD[H.S.tod].hemi[1]); H.cur.hg.set(TOD[H.S.tod].hemi[2]);
  $('enter').addEventListener('click', H.begin);
  $('w0') && $('w0').addEventListener('click', () => H.setRain(1)); $('w1') && $('w1').addEventListener('click', () => H.setRain(2)); $('w2') && $('w2').addEventListener('click', () => H.setRain(3));
  document.querySelectorAll('[data-tod]').forEach(b => b.addEventListener('click', () => H.setTod(b.dataset.tod)));
  $('jr') && $('jr').addEventListener('click', () => { if (H.S.reading) H.closePage(); else H.readPage(H.journalHTML(cfg.journalIntro)); });
  $('snd') && $('snd').addEventListener('click', () => H.setSound(!H.S.sound));
  if (Q.has('go')) H.begin();
  requestAnimationFrame(frame);
  setTimeout(() => H.bakeProbe(), 1200);
  document.body.dataset.ready = '1';
};
H.fontFaces = function () {
  if (!AS) return; const css = [['Fell', AS.font.fell], ['FellItalic', AS.font.fellItalic], ['Hand', AS.font.hand]].map(([n, u]) => '@font-face{font-family:"' + n + '";src:url(' + u + ')}').join('');
  const st = document.createElement('style'); st.textContent = css; document.head.appendChild(st);
};
H.setLook = (y, p) => { yaw = y; pitch = p || 0; };
H.getLook = () => ({ yaw, pitch });
})();
