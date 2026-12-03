/* Tower kit: the shared engine for the tower landings and the exterior.
 *
 * Every page in web/tower/ loads three.js r128, then this file, then calls
 * TowerKit.start({...}) with a build(ctx) function that places its own furniture.
 * The kit owns: renderer, camera and walking, the round room shell with windows and
 * the stair that switches sides, the sky and sea outside, the four lights (night,
 * rain, golden hour, storm), sound, the interaction hint, and links between floors.
 *
 * Units are metres. x points east, z points south toward the sea, y points up.
 * Angles (for windows, stairs) are measured in the floor plane: angle 0 is east (+x),
 * 90 is south (+z, the sea), 180 is west, 270 is north.
 *
 * Assets come from ../../assets (textures, props, audio, fonts). Opened straight from
 * disk (file://) the browser will not hand images to WebGL, so the kit falls back to
 * flat colours and simple stand-in props. Serve the repo root over http for the full look.
 */
(function () {
'use strict';
const T = window.THREE;
const ASSET = '../../assets';
const LOCAL_FILE = location.protocol === 'file:';
const Q = new URLSearchParams(location.search);
const $ = id => document.getElementById(id);

// ---------- small helpers ----------
let seed = 20261128;
const rnd = () => { seed |= 0; seed = seed + 0x6D2B79F5 | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed);
  t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd();
const lerp = (a, b, t) => a + (b - a) * t;
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const ease = (cur, target, rate, dt) => cur + (target - cur) * (1 - Math.exp(-rate * dt));
const D2R = Math.PI / 180;
const wrapAng = a => { a %= 360; return a < 0 ? a + 360 : a; };
const inArc = (a, a0, a1) => { a = wrapAng(a); a0 = wrapAng(a0); a1 = wrapAng(a1); return a0 <= a1 ? a >= a0 && a <= a1 : a >= a0 || a <= a1; };
const polar = (r, deg, y) => new T.Vector3(Math.cos(deg * D2R) * r, y || 0, Math.sin(deg * D2R) * r);

function canvasTex(w, h, draw, repeat) {
  const c = document.createElement('canvas'); c.width = w; c.height = h;
  draw(c.getContext('2d'), w, h);
  const t = new T.CanvasTexture(c); t.encoding = T.sRGBEncoding; t.anisotropy = 4;
  if (repeat) { t.wrapS = t.wrapT = T.RepeatWrapping; t.repeat.set(repeat[0], repeat[1]); }
  return t;
}

// ---------- textures and materials ----------
// Fallback colours when the texture pack cannot be loaded (file:// or missing PR #4).
const TEX_COLOR = {
  fir_floor: '#b8834e', plaster_limewash: '#e6d9bf', basalt_wall: '#5d5a5e', flagstone_floor: '#8b8478',
  oak: '#a87a4a', walnut: '#5e3d27', cedar_rafter: '#8a5634', madrone: '#9c4a2e', slate_roof: '#454a5a',
  cast_iron: '#2c2a2c', copper_hammered: '#b06a3e', brass_aged: '#b8913f', leather_tan: '#a56b3e',
  velvet_moss: '#556b3a', wallpaper_fern: '#b9c4a2', parchment: '#e3d3ad', wool_knit: '#d9cdb3',
  wool_rug: '#9a4c3a', linen: '#e6dfcf', fur_silver: '#b9b8b6', patchwork_quilt: '#6b7fa0', starry_ceiling: '#1d2150'
};
const texLoader = new T.TextureLoader();
const texCache = {};
function loadTex(path, srgb, repeat) {
  const key = path + (repeat ? repeat.join('x') : '');
  if (texCache[key]) return texCache[key];
  const t = texLoader.load(path, undefined, undefined, () => { t._failed = true; (t._onFail || []).forEach(f => f()); t._onFail = []; });
  t._onFail = [];
  if (srgb) t.encoding = T.sRGBEncoding;
  t.wrapS = t.wrapT = T.RepeatWrapping; t.anisotropy = 8;
  if (repeat) t.repeat.set(repeat[0], repeat[1]);
  return (texCache[key] = t);
}
/* mat('fir_floor', {repeat:[2,2], color:'#fff', rough:.8, normal:.6, emissive, side}) */
function mat(name, o) {
  o = o || {};
  const m = new T.MeshStandardMaterial({ roughness: o.rough != null ? o.rough : 0.85, metalness: o.metal || 0, side: o.side || T.FrontSide });
  if (name && !LOCAL_FILE && TEX_COLOR[name]) {
    const base = `${ASSET}/textures/${name}/`;
    m.map = loadTex(base + 'albedo.jpg', true, o.repeat);
    if (o.normal !== 0) { m.normalMap = loadTex(base + 'normal.jpg', false, o.repeat); const n = o.normal == null ? 0.7 : o.normal; m.normalScale.set(n, n); }
    if (o.roughMap !== false) m.roughnessMap = loadTex(base + 'rough.jpg', false, o.repeat);
    if (o.color) m.color.set(o.color);
    // the texture pack is missing (served without the assets): fall back to the flat colour
    const fallback = () => { m.map = m.normalMap = m.roughnessMap = null; m.color.set(TEX_COLOR[name]); if (o.color) m.color.lerp(new T.Color(o.color), .5); m.needsUpdate = true; };
    if (m.map._failed) fallback(); else m.map._onFail.push(fallback);
  } else {
    m.color.set(o.color || TEX_COLOR[name] || '#999');
    if (o.color && TEX_COLOR[name] && name) m.color.set(TEX_COLOR[name]).lerp(new T.Color(o.color), 0.5);
  }
  if (o.emissive) { m.emissive.set(o.emissive); m.emissiveIntensity = o.emissiveIntensity || 1; }
  if (o.transparent) { m.transparent = true; m.opacity = o.opacity; m.depthWrite = false; }
  return m;
}
const flat = (color, o) => mat(null, Object.assign({ color }, o || {}));

// ---------- props (GLB from the asset pack) ----------
const gltf = T.GLTFLoader ? new T.GLTFLoader() : null;
/* prop('teapot', {pos:[x,y,z], rot:deg, scale}, fallbackFn) — fallbackFn(group) builds a stand-in */
function makePropLoader(scene) {
  return function prop(name, o, fallback) {
    o = o || {};
    const g = new T.Group();
    if (o.pos) g.position.set(o.pos[0], o.pos[1], o.pos[2]);
    if (o.rot) g.rotation.y = o.rot * D2R;
    if (o.scale) g.scale.setScalar(o.scale);
    (o.parent || scene).add(g);
    const useFallback = () => { if (fallback) fallback(g); };
    if (!gltf || LOCAL_FILE) { useFallback(); return g; }
    gltf.load(`${ASSET}/props/${name}.glb`, res => {
      res.scene.traverse(c => { if (c.isMesh) { c.castShadow = true; c.receiveShadow = true; if (g.userData.act) c.userData.act = g.userData.act; } });
      g.add(res.scene);
    }, undefined, useFallback);
    return g;
  };
}

// ---------- the four lights ----------
const MOODS = {
  night: { label: 'night', sky: ['#0b1030', '#262a5e'], sea: ['#0e1d42', '#2e3f7a'], cliff: '#18172a', amb: '#4d5596', ambI: .32, sun: '#9fb0ff', sunI: .3,
    stars: 1, moon: 1, sunDisc: 0, rain: 0, cloud: .15, beam: 1, fog: '#0b0e22', fogD: .018, lamp: 1, exposure: 1.0 },
  rain: { label: 'rain', sky: ['#1d2533', '#3d4858'], sea: ['#1f2b3a', '#4a5a6c'], cliff: '#1f2230', amb: '#5f6c80', ambI: .3, sun: '#a6b4c8', sunI: .2,
    stars: 0, moon: 0, sunDisc: 0, rain: .65, cloud: .85, beam: 1, fog: '#2a3240', fogD: .03, lamp: 1, exposure: 1.0 },
  golden: { label: 'golden hour', sky: ['#5f4688', '#ffb072'], sea: ['#7d5274', '#ffb37a'], cliff: '#46334f', amb: '#d9a07e', ambI: .42, sun: '#ffc283', sunI: 1.4,
    stars: 0, moon: 0, sunDisc: 1, rain: 0, cloud: .55, beam: 0, fog: '#c88a74', fogD: .012, lamp: .5, exposure: .95 },
  storm: { label: 'storm', sky: ['#20252f', '#4a5360'], sea: ['#252f3c', '#56677a'], cliff: '#22242f', amb: '#596274', ambI: .26, sun: '#9aa4b8', sunI: .15,
    stars: 0, moon: 0, sunDisc: 0, rain: 1, cloud: 1, beam: 1, fog: '#1d222c', fogD: .04, lamp: 1, exposure: 1.0, lightning: 1 }
};
const MOOD_ORDER = ['night', 'rain', 'golden', 'storm'];

// Panorama of the coast drawn onto a canvas, wrapped round a far cylinder.
// The sea lies to the south (+z). The lighthouse stands on the headland to the south-east.
const LIGHTHOUSE_DEG = 118;
function drawPanorama(m) {
  return canvasTex(4096, 1024, (g, w, h) => {
    const hz = h * 0.56;
    let gr = g.createLinearGradient(0, 0, 0, hz);
    gr.addColorStop(0, m.sky[0]); gr.addColorStop(1, m.sky[1]); g.fillStyle = gr; g.fillRect(0, 0, w, hz + 2);
    seed = 77;
    if (m.stars) for (let i = 0; i < 900; i++) { g.fillStyle = `rgba(255,${rr(230, 255) | 0},${rr(200, 255) | 0},${rr(.3, 1)})`; const s = rr(.8, 2.4); g.fillRect(rnd() * w, rnd() * hz * .9, s, s); }
    const u = deg => wrapAng(deg) / 360 * w;  // azimuth to x on the canvas (texture runs with angle)
    if (m.moon) { g.fillStyle = '#fff4d6'; g.beginPath(); g.arc(u(70), h * .2, 26, 0, 7); g.fill();
      const mg = g.createRadialGradient(u(70), h * .2, 20, u(70), h * .2, 140); mg.addColorStop(0, 'rgba(255,244,214,.35)'); mg.addColorStop(1, 'rgba(255,244,214,0)'); g.fillStyle = mg; g.fillRect(u(70) - 150, h * .2 - 150, 300, 300); }
    if (m.sunDisc) { const sx = u(95), sy = hz - 60; const sg = g.createRadialGradient(sx, sy, 10, sx, sy, 420); sg.addColorStop(0, 'rgba(255,220,150,1)'); sg.addColorStop(.12, 'rgba(255,190,110,.9)'); sg.addColorStop(1, 'rgba(255,150,90,0)'); g.fillStyle = sg; g.fillRect(sx - 440, sy - 440, 880, 880); }
    seed = 91;
    for (let i = 0; i < 60; i++) { g.fillStyle = `rgba(${m.sunDisc ? '255,210,190' : '220,225,235'},${m.cloud * rr(.05, .18)})`; g.beginPath(); g.ellipse(rnd() * w, rr(.08, .45) * hz, rr(120, 380), rr(14, 40), 0, 0, 7); g.fill(); }
    gr = g.createLinearGradient(0, hz, 0, h); gr.addColorStop(0, m.sea[1]); gr.addColorStop(1, m.sea[0]); g.fillStyle = gr; g.fillRect(0, hz, w, h - hz);
    // light paths on the water
    if (m.moon) { const x = u(70); const pg = g.createLinearGradient(x - 90, 0, x + 90, 0); pg.addColorStop(0, 'rgba(255,244,214,0)'); pg.addColorStop(.5, 'rgba(255,244,214,.28)'); pg.addColorStop(1, 'rgba(255,244,214,0)'); g.fillStyle = pg; g.fillRect(x - 90, hz, 180, h - hz); }
    if (m.sunDisc) { const x = u(95); const pg = g.createLinearGradient(x - 260, 0, x + 260, 0); pg.addColorStop(0, 'rgba(255,200,120,0)'); pg.addColorStop(.5, 'rgba(255,200,120,.5)'); pg.addColorStop(1, 'rgba(255,200,120,0)'); g.fillStyle = pg; g.fillRect(x - 260, hz, 520, h - hz); }
    seed = 13; g.strokeStyle = 'rgba(220,232,255,.16)'; g.lineWidth = 2;
    for (let i = 0; i < 260; i++) { const y = hz + 6 + Math.pow(rnd(), 1.6) * (h - hz); const x = rnd() * w, l = 10 + (y - hz) * .25; g.beginPath(); g.moveTo(x, y); g.quadraticCurveTo(x + l / 2, y - 3, x + l, y); g.stroke(); }
    // land: the coast wraps round the north side; headlands reach into the sea east and west
    g.fillStyle = m.cliff;
    g.beginPath(); g.moveTo(u(160), h); g.lineTo(u(160), hz - 30);
    for (let a = 160; a <= 380; a += 4) g.lineTo(u(a % 360 === 0 && a > 360 ? 359.9 : a) + (a >= 360 ? w : 0), hz - 40 - Math.sin(a * .13) * 22 - Math.sin(a * .41) * 10 - (a > 200 && a < 340 ? 40 : 0));
    g.lineTo(u(20) + w, h); g.closePath(); g.fill();
    g.beginPath(); g.moveTo(-10, h); for (let a = 0; a <= 22; a += 2) g.lineTo(u(a), hz - 40 + a * 1.2); g.lineTo(u(22), h); g.fill();
    // headland and lighthouse, sea stacks
    const lx = u(LIGHTHOUSE_DEG);
    g.beginPath(); g.moveTo(lx - 260, hz + 4); g.quadraticCurveTo(lx - 120, hz - 40, lx, hz - 46); g.quadraticCurveTo(lx + 90, hz - 46, lx + 200, hz + 4); g.fill();
    [[150, 46], [162, 30], [74, 26]].forEach(s => { const x = u(s[0]); g.beginPath(); g.moveTo(x - 18, hz + 4); g.lineTo(x - 10, hz - s[1]); g.lineTo(x + 6, hz - s[1] + 6); g.lineTo(x + 16, hz + 4); g.fill(); });
    g.fillStyle = '#e9dcc4'; g.fillRect(lx - 7, hz - 106, 14, 62); g.fillStyle = '#b5653a'; [0, 1, 2].forEach(i => g.fillRect(lx - 7, hz - 98 + i * 20, 14, 7));
    g.fillStyle = '#3b3640'; g.fillRect(lx - 9, hz - 118, 18, 12); g.beginPath(); g.moveTo(lx - 10, hz - 118); g.lineTo(lx, hz - 130); g.lineTo(lx + 10, hz - 118); g.fill();
    // a ragged conifer skyline on the land all round, and a castle on a far headland across the lake
    seed = 29; g.fillStyle = m.cliff;
    for (let a = 160; a <= 380; a += .7) { const x = u(a % 360) , ya = hz - 40 - Math.sin(a * .13) * 22 - Math.sin(a * .41) * 10 - (a > 200 && a < 340 ? 40 : 0), th = rr(10, 30); g.beginPath(); g.moveTo(x - 4, ya + 3); g.lineTo(x + rr(-1, 1), ya - th); g.lineTo(x + 4, ya + 3); g.fill(); }
    for (let a = 0; a <= 22; a += .7) { const x = u(a), ya = hz - 40 + a * 1.2, th = rr(8, 24); g.beginPath(); g.moveTo(x - 4, ya + 3); g.lineTo(x + rr(-1, 1), ya - th); g.lineTo(x + 4, ya + 3); g.fill(); }
    { const cx = u(140), by = hz + 2;
      g.beginPath(); g.moveTo(cx - 190, by); g.quadraticCurveTo(cx - 70, by - 26, cx, by - 30); g.quadraticCurveTo(cx + 80, by - 30, cx + 170, by); g.fill();   // the far headland
      const fade = c => { g.fillStyle = c; };
      fade(m.cliff); [[-44, 40, 20], [-20, 62, 26], [6, 48, 40], [30, 74, 22], [46, 36, 18]].forEach(([dx, h, w2]) => { g.fillRect(cx + dx - w2 / 2, by - 30 - h, w2, h + 30); });   // keep and towers
      [[-44, 40, 20], [30, 74, 22]].forEach(([dx, h, w2]) => { g.beginPath(); g.moveTo(cx + dx - w2 / 2 - 2, by - 30 - h); g.lineTo(cx + dx, by - 30 - h - 18); g.lineTo(cx + dx + w2 / 2 + 2, by - 30 - h); g.fill(); });   // pointed roofs
      for (let k = -50; k < 54; k += 8) g.fillRect(cx + k, by - 30 - 54 - 4, 4, 4);   // battlements
      g.fillStyle = m.sky[1]; g.globalAlpha = .38; g.fillRect(cx - 200, by - 160, 400, 170); g.globalAlpha = 1;   // distance haze over the whole headland
      g.fillStyle = m.lamp > .6 ? 'rgba(255,207,122,.95)' : 'rgba(255,207,122,.3)'; [[-20, 60], [6, 56], [30, 80], [-44, 52]].forEach(([dx, y]) => g.fillRect(cx + dx - 1, by - 30 - y, 3, 5)); }
    // cottage lights along the north shore
    seed = 5; for (let i = 0; i < 14; i++) { const x = u(rr(200, 340)); const y = hz - rr(30, 80); g.fillStyle = m.lamp > .6 ? 'rgba(255,207,122,.95)' : 'rgba(255,207,122,.25)'; g.fillRect(x, y, 3, 3); }
    // grass on the cliff top in the foreground (bottom band, only seen from the ground floor)
    gr = g.createLinearGradient(0, h * .86, 0, h); gr.addColorStop(0, 'rgba(40,64,38,0)'); gr.addColorStop(.3, '#2c4329'); gr.addColorStop(1, '#22351f');
    g.fillStyle = gr; g.fillRect(0, h * .86, w, h * .14);
  });
}

// ---------- start ----------
function start(cfg) {
  if (!T) { const e = $('err'); if (e) { e.hidden = false; e.textContent = 'The 3D library did not load. Check your connection and reload.'; } return; }
  injectUI(cfg);
  const canvas = $('view');
  let renderer;
  try { renderer = new T.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance', preserveDrawingBuffer: Q.has('shot') || Q.has('backdrop') }); }      // backdrop: another page reads this canvas as the view through its windows
  catch (e) { $('err').hidden = false; $('err').textContent = 'This browser could not start WebGL, which the tower needs.'; return; }
  renderer.setPixelRatio(Q.has('backdrop') ? 1 : Math.min(window.devicePixelRatio || 1, 2));
  renderer.outputEncoding = T.sRGBEncoding;
  renderer.toneMapping = T.ACESFilmicToneMapping;
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = T.PCFSoftShadowMap;

  const scene = new T.Scene();
  scene.fog = new T.FogExp2('#101018', .02);
  const camera = new T.PerspectiveCamera(cfg.fov || 68, 1, 0.05, 400);
  scene.add(camera);
  const elev = cfg.elevation || 0;  // height of this floor above the ground outside

  const hemi = new T.HemisphereLight('#8090c0', '#2a2018', .5); scene.add(hemi);
  const sun = new T.DirectionalLight('#ffffff', .5); sun.position.set(20, 30, 60); scene.add(sun); scene.add(sun.target);
  const flash = new T.AmbientLight('#dfe8ff', 0); scene.add(flash);

  // sky and sea all round
  const pano = new T.Mesh(new T.CylinderGeometry(120, 120, 120, 64, 1, true), new T.MeshBasicMaterial({ side: T.BackSide, fog: false, depthWrite: false }));
  // the canvas horizon sits at 56% down; put it a little under the eye of whoever stands on the ground floor
  pano.position.y = -elev - 60 + 120 * 0.56 - 4; pano.rotation.y = Math.PI / 2; pano.renderOrder = -10;
  // CylinderGeometry u starts at -z and runs clockwise seen from above; rotate so canvas angle matches our angle convention
  pano.scale.x = -1; pano.rotation.y = Math.PI;
  scene.add(pano);
  const panoTex = {};
  // lighthouse lamp and beam, far out on the headland
  const lhPos = polar(70, LIGHTHOUSE_DEG, -elev + 10);
  const beamGroup = new T.Group(); beamGroup.position.copy(lhPos); scene.add(beamGroup);
  const beamMat = new T.MeshBasicMaterial({ color: '#fff3c4', transparent: true, opacity: .16, blending: T.AdditiveBlending, depthWrite: false, fog: false, side: T.DoubleSide });
  const beamGeo = new T.ConeGeometry(5, 90, 24, 1, true); beamGeo.translate(0, -45, 0); beamGeo.rotateZ(Math.PI / 2);
  const beam = new T.Mesh(beamGeo, beamMat); beamGroup.add(beam);
  // a lens throws two beams, back to back; each narrower and brighter than the old single haze, and each flares when it sweeps across the viewer
  const beamGeo2 = new T.ConeGeometry(2.2, 110, 20, 1, true); beamGeo2.translate(0, -55, 0); beamGeo2.rotateZ(Math.PI / 2);
  const beamMat2 = beamMat.clone(), beamMat3 = beamMat.clone(), beam2 = new T.Mesh(beamGeo2, beamMat2), beam3 = new T.Mesh(beamGeo2, beamMat3); beam3.rotation.y = Math.PI; beam.add(beam2, beam3);
  const lhV = new T.Vector3();
  const lamp = new T.Sprite(new T.SpriteMaterial({ map: glowTex(), color: '#fff3c4', transparent: true, blending: T.AdditiveBlending, depthWrite: false, fog: false }));
  lamp.scale.set(10, 10, 1); beamGroup.add(lamp);

  // rain outside, in a ring round the tower
  const RAIN_N = 2400, rainPos = new Float32Array(RAIN_N * 6), rainSpd = new Float32Array(RAIN_N);
  const rainR0 = cfg.rainRadius || (cfg.radius || 2.6) + 0.7;
  for (let i = 0; i < RAIN_N; i++) { const a = rnd() * 6.283, r = rainR0 + Math.pow(rnd(), .7) * 14, y = rr(-4, 10); rainPos.set([Math.cos(a) * r, y, Math.sin(a) * r, Math.cos(a) * r - .03, y - .35, Math.sin(a) * r], i * 6); rainSpd[i] = rr(7, 10); }
  const rainGeo = new T.BufferGeometry(); rainGeo.setAttribute('position', new T.BufferAttribute(rainPos, 3));
  const rainMat = new T.LineBasicMaterial({ color: '#c9dcea', transparent: true, opacity: 0, depthWrite: false });
  const rain = new T.LineSegments(rainGeo, rainMat); rain.frustumCulled = false; scene.add(rain);

  // ---------- collision and walking ----------
  const R = cfg.radius || 2.6;
  const colliders = { boxes: [], arcs: [], circles: [] };
  const player = { pos: new T.Vector3(0, 0, 0), yaw: 0, pitch: -0.05, eye: 1.62, speed: 1.5 };
  if (cfg.spawn) { player.pos.set(cfg.spawn[0], 0, cfg.spawn[1]); player.yaw = (cfg.spawn[2] || 0) * D2R; }
  function collide(p) {
    const pr = 0.28;
    if (!cfg.open) { const d = Math.hypot(p.x, p.z), lim = R - pr; if (d > lim) { p.x *= lim / d; p.z *= lim / d; } }
    colliders.arcs.forEach(a => {  // blocked annular sector (a stair, a rail)
      const d = Math.hypot(p.x, p.z), ang = Math.atan2(p.z, p.x) / D2R;
      if (d > a.r0 - pr && d < a.r1 + pr && inArc(ang, a.a0, a.a1)) { const t = a.r0 - pr; if (d > 0.01) { p.x *= t / d; p.z *= t / d; } }
    });
    colliders.boxes.forEach(b => {
      const dx = p.x - b.x, dz = p.z - b.z, ox = b.hw + pr - Math.abs(dx), oz = b.hd + pr - Math.abs(dz);
      if (ox > 0 && oz > 0) { if (ox < oz) p.x += Math.sign(dx || 1) * ox; else p.z += Math.sign(dz || 1) * oz; }
    });
    colliders.circles.forEach(c => { const dx = p.x - c.x, dz = p.z - c.z, d = Math.hypot(dx, dz), m = c.r + pr; if (d < m && d > 1e-4) { p.x = c.x + dx / d * m; p.z = c.z + dz / d * m; } });
  }

  // ---------- interactions ----------
  const interact = [];
  const ray = new T.Raycaster(); ray.far = 2.4;
  let focus = null;

  // ---------- sound ----------
  const sound = makeSound();

  // ---------- the context handed to the page ----------
  const ticks = [];
  const lights = [];
  const ctx = {
    T, scene, camera, renderer, player, colliders, R, elev, rnd, rr, lerp, clamp, ease, D2R, polar, inArc, canvasTex, glowTex,
    mat, flat, prop: makePropLoader(scene), sound, LOCAL_FILE, ASSET,
    mood: null,
    onTick(fn) { ticks.push(fn); },
    /* addInteract(object3d, 'light the hob', fn, {range}) — label can be a function returning text */
    addInteract(obj, label, fn, o) { obj.traverse(c => { c.userData.act = { label, fn, range: (o && o.range) || 2.2 }; }); interact.push(obj); },
    box(x, z, hw, hd) { colliders.boxes.push({ x, z, hw, hd }); },
    circle(x, z, r) { colliders.circles.push({ x, z, r }); },
    arc(r0, r1, a0, a1) { colliders.arcs.push({ r0, r1, a0, a1 }); },
    /* lamp(pos, color, intensity, distance, {flicker, shadow, moodScale}) — flicker:0..1 */
    lamp(pos, color, intensity, distance, o) {
      o = o || {};
      const l = new T.PointLight(color, intensity, distance || 6, 2);
      l.position.copy(pos); scene.add(l);
      if (o.shadow) { l.castShadow = true; l.shadow.mapSize.set(o.shadowSize || 512, o.shadowSize || 512); l.shadow.bias = -0.004; l.shadow.radius = 4; l.shadow.camera.near = .1; }
      const rec = { l, base: intensity, flicker: o.flicker || 0, on: o.on !== false, k: 1, ph: rnd() * 100, moodScale: o.moodScale || 0 };
      lights.push(rec); l.intensity = rec.on ? intensity : 0;
      return rec;
    },
    flame(pos, size) {  // a little glowing flame sprite (candle, lantern)
      const s = new T.Sprite(new T.SpriteMaterial({ map: glowTex(), color: '#ffc067', transparent: true, blending: T.AdditiveBlending, depthWrite: false }));
      s.scale.set(size || .06, (size || .06) * 1.6, 1); s.position.copy(pos); scene.add(s);
      const ph = rnd() * 9; ticks.push((dt, t) => { const f = .85 + Math.sin(t * 11 + ph) * .08 + Math.sin(t * 23 + ph) * .05; s.scale.y = (size || .06) * 1.6 * f; });
      return s;
    },
    shell: o => buildShell(ctx, o),
    glassMat: () => glassMat(ctx),
    stairs: o => buildStair(ctx, o),
    setMood: m => applyMood(m),
    toast: t => toast(t)
  };

  // ---------- moods ----------
  const moodState = { amb: new T.Color(), ambI: .5, sunI: .3, rain: 0, fogD: .02, lamp: 1, exposure: 1.25, beam: 1 };
  let target = null;
  function applyMood(name) {
    const m = MOODS[name] || MOODS.night;
    ctx.mood = name; target = m;
    if (!panoTex[name]) panoTex[name] = drawPanorama(m);
    pano.material.map = panoTex[name]; pano.material.needsUpdate = true;
    scene.fog.color.set(m.fog);
    sun.color.set(m.sun);
    const az = m.sunDisc ? 95 : 70; sun.position.copy(polar(60, az, m.sunDisc ? 10 : 40));
    document.querySelectorAll('[data-mood]').forEach(b => b.setAttribute('aria-pressed', String(b.dataset.mood === name)));
    sound.weather(name);
    (cfg.onMood || (() => {}))(name, m, ctx);
    try { localStorage.setItem('tower-mood', name); } catch (e) {}
  }
  function snapMood() { const m = target; moodState.amb.set(m.amb); moodState.ambI = m.ambI; moodState.sunI = m.sunI; moodState.rain = m.rain; moodState.fogD = m.fogD; moodState.lamp = m.lamp; moodState.exposure = m.exposure; moodState.beam = m.beam; }

  // ---------- build the page ----------
  cfg.build(ctx);
  let startMood = Q.get('mood') || cfg.mood;
  if (!startMood) { try { startMood = localStorage.getItem('tower-mood'); } catch (e) {} }
  applyMood(MOODS[startMood] ? startMood : 'rain'); snapMood();
  // a cup of tea carried up from the kettle landing (kettle.html stores when you took it)
  let teaAt = 0; try { teaAt = +localStorage.getItem('tower-tea') || 0; } catch (e) {}
  if (!cfg.noCarriedTea && cfg.controls !== 'orbit' && teaAt && Date.now() - teaAt < 30 * 60 * 1000) {
    const cup = new T.Group(); cup.position.set(.2, -.22, -.5); cup.scale.setScalar(.6); camera.add(cup);
    const china = new T.MeshStandardMaterial({ color: '#efe6d6', roughness: .35 });
    const body = new T.Mesh(new T.CylinderGeometry(.04, .03, .055, 20, 1, true), china); body.material.side = T.DoubleSide; cup.add(body);
    const tea = new T.Mesh(new T.CircleGeometry(.038, 20), new T.MeshStandardMaterial({ color: '#7a3e16', roughness: .2 })); tea.rotation.x = -Math.PI / 2; tea.position.y = .02; cup.add(tea);
    const band = new T.Mesh(new T.CylinderGeometry(.0405, .0405, .008, 20, 1, true), new T.MeshStandardMaterial({ color: '#2f4f8f' })); band.position.y = .018; cup.add(band);
    const handle = new T.Mesh(new T.TorusGeometry(.017, .005, 6, 12), china); handle.position.set(.045, 0, 0); cup.add(handle);
    const saucer = new T.Mesh(new T.CylinderGeometry(.07, .05, .008, 24), china); saucer.position.y = -.03; cup.add(saucer);
    const warm = Date.now() - teaAt < 10 * 60 * 1000;
    if (warm) { const st = new T.Sprite(new T.SpriteMaterial({ map: glowTex(), color: '#ffffff', transparent: true, opacity: .12, depthWrite: false })); st.scale.set(.05, .1, 1); st.position.y = .07; cup.add(st);
      ticks.push((dt, t) => { st.position.y = .07 + (t * .05 % .05); st.material.opacity = .12 * (1 - (t * .05 % .05) / .05); }); }
    ticks.push((dt, t) => { cup.position.y = -.22 + Math.sin(t * 1.3) * .003; });
    setTimeout(() => toast(warm ? 'You brought your tea up. Still warm.' : 'You brought your tea up. It has gone a bit cold.'), 1500);
  }
  scene.traverse(o => { if (o.isMesh && o.userData.noShadow !== true) { o.receiveShadow = true; if (o.userData.cast !== false && o !== pano) o.castShadow = o.castShadow || !!o.userData.cast; } });

  // ---------- camera control ----------
  const keys = {};
  const orbit = cfg.controls === 'orbit' ? Object.assign({ target: new T.Vector3(0, 6, 0), dist: 30, yaw: 200 * D2R, pitch: 0.12, min: 8, max: 70 }, cfg.orbit || {}) : null;
  if (Q.get('cam')) { const c = Q.get('cam').split(',').map(Number); if (orbit) { orbit.yaw = c[0] * D2R; orbit.pitch = c[1] * D2R; orbit.dist = c[2] || orbit.dist; } else { player.pos.set(c[0], 0, c[1]); player.yaw = c[2] * D2R; player.pitch = (c[3] || 0) * D2R; } }
  let drag = null, locked = false, started = false;
  addEventListener('keydown', e => {
    if (e.target && e.target.tagName === 'INPUT') return;
    keys[e.code] = true; if (e.repeat) return;
    if (!$('page').hidden && (e.code === 'Escape' || e.code === 'KeyE' || e.code === 'Enter')) { closePage(); return; }
    if (e.code === 'KeyE' || e.code === 'Enter') use();
    const n = { Digit1: 'night', Digit2: 'rain', Digit3: 'golden', Digit4: 'storm' }[e.code]; if (n) applyMood(n);
    if (e.code === 'KeyT') applyMood(MOOD_ORDER[(MOOD_ORDER.indexOf(ctx.mood) + 1) % 4]);
    if (e.code === 'KeyM') toggleSound();
  });
  addEventListener('keyup', e => { keys[e.code] = false; });
  canvas.addEventListener('pointerdown', e => {
    if (!started) return;
    drag = { x: e.clientX, y: e.clientY, id: e.pointerId, moved: 0, walk: !orbit && e.pointerType === 'touch' && e.clientX < innerWidth * .4 };
    canvas.setPointerCapture(e.pointerId);
  });
  canvas.addEventListener('pointermove', e => {
    if (locked) { player.yaw += e.movementX * .0024; player.pitch = clamp(player.pitch - e.movementY * .0024, -1.3, 1.3); return; }
    if (!drag || drag.id !== e.pointerId) return;
    const dx = e.clientX - drag.x, dy = e.clientY - drag.y; drag.moved += Math.abs(dx) + Math.abs(dy);
    if (drag.walk) { drag.vx = dx; drag.vy = dy; return; }
    drag.x = e.clientX; drag.y = e.clientY;
    if (orbit) { orbit.yaw -= dx * .005; orbit.pitch = clamp(orbit.pitch + dy * .004, -0.05, 1.2); }
    else { player.yaw += dx * .004; player.pitch = clamp(player.pitch - dy * .004, -1.3, 1.3); }
  });
  canvas.addEventListener('pointerup', e => {
    if (drag && drag.moved < 8 && !drag.walk) { if (focus) use(); else if (!orbit && e.pointerType === 'mouse' && canvas.requestPointerLock) { try { const lk = canvas.requestPointerLock(); if (lk && lk.catch) lk.catch(() => {}); } catch (e) {} } }
    drag = null;
  });
  canvas.addEventListener('wheel', e => { if (orbit) { orbit.dist = clamp(orbit.dist * (1 + e.deltaY * .001), orbit.min, orbit.max); e.preventDefault(); } }, { passive: false });
  document.addEventListener('pointerlockchange', () => { locked = document.pointerLockElement === canvas; });
  $('hint').addEventListener('click', () => use());

  function use() { if (focus && focus.fn) { focus.fn(focus.obj); sound.wake(); } }

  // ---------- pages to read (notes, labels) ----------
  ctx.showPage = function (html) { $('pageBody').innerHTML = html + '<small>E or click to put it down</small>'; $('page').hidden = false; if (locked) document.exitPointerLock(); };
  function closePage() { $('page').hidden = true; }
  $('page').addEventListener('click', closePage);

  // ---------- veil / start ----------
  function begin() {
    if (started) return; started = true;
    $('veil').classList.add('gone'); $('ctl').hidden = false;
    sound.start(cfg.sounds || [], ctx.mood);
  }
  $('enter').addEventListener('click', begin);
  if (Q.has('shot')) { $('veil').style.display = 'none'; started = true; $('ctl').hidden = false; }
  else if (Q.has('embed')) { $('veil').style.display = 'none'; begin(); }      // seen through a window of another page (web/shared/window-view.js): no title card
  let soundOn = true;
  function toggleSound() { soundOn = !soundOn; sound.mute(!soundOn); $('snd').setAttribute('aria-pressed', String(soundOn)); }
  $('snd').addEventListener('click', toggleSound);
  document.querySelectorAll('[data-mood]').forEach(b => b.addEventListener('click', () => applyMood(b.dataset.mood)));

  // ---------- frame loop ----------
  function resize() { const w = innerWidth, h = innerHeight; renderer.setSize(w, h, false); camera.aspect = w / h; camera.updateProjectionMatrix(); }
  addEventListener('resize', resize); resize();
  const clock = new T.Clock();
  let tAll = 0, stepAcc = 0, nextFlash = 6 + rnd() * 8, flashT = -1;
  const fwd = new T.Vector3(), right = new T.Vector3(), center = new T.Vector2(0, 0);
  function frame() {
    const dt = Math.min(clock.getDelta(), 0.05); tAll += dt;
    // mood easing
    const m = target;
    moodState.amb.lerp(new T.Color(m.amb), 1 - Math.exp(-2 * dt));
    moodState.ambI = ease(moodState.ambI, m.ambI, 2, dt); moodState.sunI = ease(moodState.sunI, m.sunI, 2, dt);
    moodState.rain = ease(moodState.rain, m.rain, 1.5, dt); moodState.fogD = ease(moodState.fogD, m.fogD, 2, dt);
    moodState.lamp = ease(moodState.lamp, m.lamp, 2, dt); moodState.exposure = ease(moodState.exposure, m.exposure, 2, dt);
    moodState.beam = ease(moodState.beam, m.beam, 2, dt);
    hemi.color.copy(moodState.amb); hemi.intensity = moodState.ambI * (cfg.ambient != null ? cfg.ambient : 1); sun.intensity = moodState.sunI * (cfg.sunScale != null ? cfg.sunScale : 1);
    scene.fog.density = cfg.indoorFog != null ? moodState.fogD * cfg.indoorFog : moodState.fogD;
    renderer.toneMappingExposure = moodState.exposure * (cfg.exposure || .85);
    rainMat.opacity = moodState.rain * .45;
    // lightning
    if (m.lightning) {
      nextFlash -= dt;
      if (nextFlash < 0) { flashT = 0; nextFlash = 7 + rnd() * 12; const delay = 1.2 + rnd() * 2.5; setTimeout(() => sound.oneshot(['weather/thunder_far.ogg', 'weather/thunder_mid.ogg', 'weather/thunder_near.ogg'][Math.floor(rnd() * 3)], .6), delay * 1000); }
    }
    if (flashT >= 0) { flashT += dt; const f = flashT < .08 ? 1 : flashT < .16 ? .2 : flashT < .3 ? .8 : Math.max(0, 1 - (flashT - .3) * 4); flash.intensity = f * 2.2; if (flashT > .6) { flashT = -1; flash.intensity = 0; } }
    // rain falling
    if (moodState.rain > .01) {
      const p = rainGeo.attributes.position.array;
      for (let i = 0; i < RAIN_N; i++) { const o = i * 6, d = rainSpd[i] * dt; p[o + 1] -= d; p[o + 4] -= d; if (p[o + 1] < -4) { p[o + 1] += 14; p[o + 4] += 14; } }
      rainGeo.attributes.position.needsUpdate = true;
    }
    rain.position.y = cfg.rainY != null ? cfg.rainY : 0;
    // lighthouse
    // one turn every nine seconds; how squarely each beam points at the camera decides how hard it flares
    beam.rotation.y = tAll * 0.7; beamMat.opacity = .04 * moodState.beam;
    lhV.copy(camera.position).sub(lhPos).setY(0).normalize(); const ba = beam.rotation.y, face = Math.cos(ba) * lhV.x - Math.sin(ba) * lhV.z, f1 = Math.pow(Math.max(0, face), 10), f2 = Math.pow(Math.max(0, -face), 10);
    beamMat2.opacity = (.07 + .5 * f1) * moodState.beam; beamMat3.opacity = (.07 + .5 * f2) * moodState.beam;
    lamp.material.opacity = (.6 + .4 * Math.max(f1, f2)) * moodState.beam; lamp.scale.setScalar(10 * (1 + .9 * Math.max(f1, f2)));
    // lamps
    lights.forEach(L => {
      let k = L.on ? 1 : 0; L.k = ease(L.k, k, 6, dt);
      const fl = L.flicker ? 1 - L.flicker * (.5 + .5 * Math.sin(tAll * 9 + L.ph) * Math.sin(tAll * 5.3 + L.ph * 2)) * .35 : 1;
      L.l.intensity = L.base * L.k * fl * (L.moodScale ? lerp(1, moodState.lamp, L.moodScale) : 1);
    });
    // movement
    if (orbit) {
      const cp = Math.cos(orbit.pitch);
      camera.position.set(orbit.target.x + Math.cos(orbit.yaw) * cp * orbit.dist, orbit.target.y + Math.sin(orbit.pitch) * orbit.dist, orbit.target.z + Math.sin(orbit.yaw) * cp * orbit.dist);
      camera.lookAt(orbit.target);
      if (!drag && !Q.has('shot') && cfg.orbitSpin !== false) orbit.yaw += dt * .03;
    } else {
      let mx = 0, mz = 0;
      if (keys.KeyW || keys.ArrowUp) mz += 1; if (keys.KeyS || keys.ArrowDown) mz -= 1;
      if (keys.KeyD || keys.ArrowRight) mx += 1; if (keys.KeyA || keys.ArrowLeft) mx -= 1;
      if (drag && drag.walk && drag.vx != null) { mx += clamp(drag.vx / 60, -1, 1); mz += clamp(-drag.vy / 60, -1, 1); }
      if (started && $('page').hidden && (mx || mz)) {
        const sp = player.speed * (keys.ShiftLeft || keys.ShiftRight ? 1.7 : 1) * dt;
        fwd.set(Math.cos(player.yaw), 0, Math.sin(player.yaw)); right.set(-fwd.z, 0, fwd.x);
        const before = player.pos.clone();
        player.pos.addScaledVector(fwd, mz * sp).addScaledVector(right, mx * sp);
        collide(player.pos);
        stepAcc += player.pos.distanceTo(before);
        if (stepAcc > .62) { stepAcc = 0; sound.step(cfg.floorSound || 'fir'); }
      }
      const bob = Math.sin(stepAcc / .62 * Math.PI) * .012;
      camera.position.set(player.pos.x, player.eye + bob, player.pos.z);
      const cp = Math.cos(player.pitch);
      camera.lookAt(player.pos.x + Math.cos(player.yaw) * cp, player.eye + bob + Math.sin(player.pitch), player.pos.z + Math.sin(player.yaw) * cp);
    }
    ticks.forEach(fn => fn(dt, tAll, moodState));
    // focus
    focus = null;
    if (started && $('page').hidden) {
      ray.setFromCamera(center, camera); ray.far = orbit ? 200 : 4;
      const hits = ray.intersectObjects(interact, true);
      for (const h of hits) { const a = h.object.userData.act; if (a && h.distance <= (orbit ? 200 : a.range)) { focus = { fn: a.fn, label: typeof a.label === 'function' ? a.label() : a.label, obj: h.object }; break; } if (!h.object.userData.seeThrough) break; }
    }
    const hint = $('hint');
    if (focus && focus.label) { hint.innerHTML = '<b>E</b>' + focus.label; hint.classList.add('on'); } else hint.classList.remove('on');
    renderer.render(scene, camera);
    if (!window.__ready && tAll > 0.6) window.__ready = true;
    requestAnimationFrame(frame);
  }
  requestAnimationFrame(frame);
  return ctx;
}

// ---------- glow sprite texture ----------
let _glow;
function glowTex() {
  if (_glow) return _glow;
  _glow = canvasTex(128, 128, (g, w) => { const gr = g.createRadialGradient(w / 2, w / 2, 0, w / 2, w / 2, w / 2); gr.addColorStop(0, 'rgba(255,255,255,1)'); gr.addColorStop(.25, 'rgba(255,230,180,.7)'); gr.addColorStop(1, 'rgba(255,200,120,0)'); g.fillStyle = gr; g.fillRect(0, 0, w, w); });
  return _glow;
}

// ---------- the round room ----------
/* shell({ radius, height, wall:'plaster_limewash'|'basalt_wall', floor:'fir_floor', ceiling, thick,
 *         openings:[{ at:deg, width:m, sill:m, head:m, arch:true, glass:true, frame:'#5b3a26', kind:'window'|'door'|'bay' }],
 *         floorHole:{ a0, a1, r0 }, ceilingHole:{ a0, a1, r0 }, beams:true })
 * Returns { group, openings:[{at, mesh(glass)}] }  */
function buildShell(ctx, o) {
  const { T, scene } = ctx;
  const R = o.radius || ctx.R, H = o.height || 2.7, TH = o.thick || 0.55, SEG = 72;
  const g = new T.Group(); scene.add(g);
  const openings = (o.openings || []).map(op => Object.assign({ width: 0.9, sill: 0.9, head: 2.1, glass: true, arch: true, frame: '#5b3a26' }, op));
  const inner = mat(o.wall || 'plaster_limewash', { repeat: [2 * Math.PI * R / 2, H / 2], side: T.FrontSide });
  const outer = mat('basalt_wall', { repeat: [2 * Math.PI * (R + TH) / 2, H / 2] });
  const reveal = mat(o.revealMat || o.wall || 'plaster_limewash', { repeat: [1, 1], side: T.DoubleSide });
  // build wall panel by panel, leaving gaps for openings
  const pos = [], uv = [], posO = [], uvO = [], posR = [], uvR = [];
  const quad = (P, U, a, b, c, d, ua, ub) => { P.push(...a, ...b, ...c, ...a, ...c, ...d); U.push(ua[0], ua[1], ub[0], ua[1], ub[0], ub[1], ua[0], ua[1], ub[0], ub[1], ua[0], ub[1]); };
  const pt = (r, deg, y) => [Math.cos(deg * D2R) * r, y, Math.sin(deg * D2R) * r];
  for (let i = 0; i < SEG; i++) {
    const a0 = i / SEG * 360, a1 = (i + 1) / SEG * 360, am = (a0 + a1) / 2;
    const op = openings.find(p => { const half = p.width / 2 / R / D2R; return inArc(am, p.at - half, p.at + half); });
    if (op) { const rel = x => ((x - op.at + 540) % 360) - 180; op._lo = Math.min(op._lo != null ? op._lo : 999, rel(a0)); op._hi = Math.max(op._hi != null ? op._hi : -999, rel(a1)); }
    const spans = op ? [[0, op.sill], [op.head, H]] : [[0, H]];
    spans.forEach(([y0, y1]) => {
      if (y1 - y0 < 0.001) return;
      quad(pos, uv, pt(R, a0, y0), pt(R, a1, y0), pt(R, a1, y1), pt(R, a0, y1), [a0 / 360, y0 / H], [a1 / 360, y1 / H]);
      quad(posO, uvO, pt(R + TH, a1, y0), pt(R + TH, a0, y0), pt(R + TH, a0, y1), pt(R + TH, a1, y1), [a1 / 360, y0 / H], [a0 / 360, y1 / H]);
    });
    if (op) {  // sill and head faces (reveals)
      if (op.sill > 0.001) quad(posR, uvR, pt(R, a1, op.sill), pt(R, a0, op.sill), pt(R + TH, a0, op.sill), pt(R + TH, a1, op.sill), [0, 0], [1, 1]);
      quad(posR, uvR, pt(R, a0, op.head), pt(R, a1, op.head), pt(R + TH, a1, op.head), pt(R + TH, a0, op.head), [0, 0], [1, 1]);
    }
  }
  // jamb faces at the edge of each opening
  openings.forEach(op => {
    const half = op.width / 2 / R / D2R;
    // snap to the segment edges the panel loop used
    const s0 = op.at + (op._lo != null ? op._lo : -half), s1 = op.at + (op._hi != null ? op._hi : half);
    op._s0 = s0; op._s1 = s1;
    quad(posR, uvR, pt(R, s0, op.sill), pt(R + TH, s0, op.sill), pt(R + TH, s0, op.head), pt(R, s0, op.head), [0, 0], [1, 1]);
    quad(posR, uvR, pt(R + TH, s1, op.sill), pt(R, s1, op.sill), pt(R, s1, op.head), pt(R + TH, s1, op.head), [0, 0], [1, 1]);
  });
  const mk = (P, U, m) => { const geo = new T.BufferGeometry(); geo.setAttribute('position', new T.Float32BufferAttribute(P, 3)); geo.setAttribute('uv', new T.Float32BufferAttribute(U, 2)); geo.computeVertexNormals(); const me = new T.Mesh(geo, m); g.add(me); return me; };
  const wallMesh = mk(pos, uv, inner);
  // uv for tiling: scale by real size
  inner.map && inner.map.repeat.set(2 * Math.PI * R / 2, H / 2);
  mk(posO, uvO, outer); mk(posR, uvR, reveal);
  // floor and ceiling discs, with holes for the stair
  const disc = (hole, y, m, up) => {
    const sh = new T.Shape(); sh.absarc(0, 0, R + TH, 0, Math.PI * 2, false);
    if (hole) { const p = new T.Path(); const r0 = hole.r0 || R - 1.05, steps = 24; for (let k = 0; k <= steps; k++) { const a = lerp(hole.a0, hole.a1, k / steps) * D2R; const v = [Math.cos(a) * r0, Math.sin(a) * r0]; k ? p.lineTo(v[0], v[1]) : p.moveTo(v[0], v[1]); } for (let k = steps; k >= 0; k--) { const a = lerp(hole.a0, hole.a1, k / steps) * D2R; p.lineTo(Math.cos(a) * (R + 0.02), Math.sin(a) * (R + 0.02)); } sh.holes.push(p); }
    const geo = new T.ShapeGeometry(sh, 48);
    // ShapeGeometry is in xy; lay it in xz. Shape y maps to world z.
    geo.rotateX(Math.PI / 2); if (up) geo.scale(1, -1, 1);
    const uvs = geo.attributes.uv; for (let k = 0; k < uvs.count; k++) uvs.setXY(k, uvs.getX(k) / 2, uvs.getY(k) / 2);
    const me = new T.Mesh(geo, m); me.position.y = y; me.material.side = T.DoubleSide; g.add(me); return me;
  };
  if (o.floorHole) {  // the storey below, glimpsed down the stair hole
    const st = o.below || 2.8, well = new T.Mesh(new T.CylinderGeometry(R, R, st, 48, 1, true), mat(o.wall || 'plaster_limewash', { repeat: [8, 1.4], side: T.BackSide, color: '#b8a58a' }));
    well.position.y = -st / 2 - .1; g.add(well);
    const bf = new T.Mesh(new T.CircleGeometry(R, 48), mat(o.belowFloor || 'fir_floor', { repeat: [2, 2] })); bf.rotation.x = -Math.PI / 2; bf.position.y = -st; g.add(bf);
    const slab = new T.Mesh(new T.CylinderGeometry(R, R, .1, 48, 1, true), flat('#3a2418', { side: T.BackSide })); slab.position.y = -.05; g.add(slab);
    ctx.lamp(polar(R - .9, (o.floorHole.a0 + o.floorHole.a1) / 2, -1.4), o.belowLight || '#ffb066', .9, 4, { flicker: .3 });
  }
  if (o.ceilingHole) {  // the storey above, glimpsed up the stair
    const up = new T.Mesh(new T.CylinderGeometry(R, R, 1.2, 48, 1, true), mat(o.aboveWall || 'plaster_limewash', { repeat: [8, .6], side: T.BackSide, color: '#c8b08a' }));
    up.position.y = H + .6; g.add(up);
    const lid = new T.Mesh(new T.CircleGeometry(R, 48), mat('cedar_rafter', { repeat: [2, 2], color: '#8a6a50' })); lid.rotation.x = Math.PI / 2; lid.position.y = H + 1.2; g.add(lid);
    if (o.aboveLight !== false) ctx.lamp(polar(R - .6, (o.ceilingHole.a0 + o.ceilingHole.a1) / 2, H + .8), o.aboveLight || '#ffb066', .8, 3.5, { flicker: .3 });
  }
  const floorMesh = disc(o.floorHole, 0, mat(o.floor || 'fir_floor', { repeat: [1, 1] }), false);
  const ceilMesh = o.ceiling === false ? null : disc(o.ceilingHole, H, mat(o.ceiling || 'cedar_rafter', { repeat: [1, 1], color: o.ceilingColor }), true);
  // floor slab thickness seen from the stair holes
  // beams radiating under the ceiling
  if (o.beams !== false && o.ceiling !== false) {
    const bm = mat('cedar_rafter', { repeat: [2, .2] });
    for (let k = 0; k < 6; k++) { const a = k * 60 + (o.beamOffset || 15); const b = new T.Mesh(new T.BoxGeometry(R * 2 - .02, .16, .14), bm); b.position.y = H - .08; b.rotation.y = -a * D2R; b.userData.cast = false; if (!o.ceilingHole || !inArc(a, o.ceilingHole.a0, o.ceilingHole.a1) && !inArc(a + 180, o.ceilingHole.a0, o.ceilingHole.a1)) g.add(b); }
    const hub = new T.Mesh(new T.CylinderGeometry(.22, .22, .2, 16), bm); hub.position.y = H - .1; g.add(hub);
  }
  // skirting
  const sk = new T.Mesh(new T.CylinderGeometry(R - .01, R - .01, .12, SEG, 1, true), mat('oak', { repeat: [12, .1], color: '#8a5634' })); sk.material.side = T.BackSide; sk.position.y = .06;
  if (!openings.some(p => p.sill < .05)) g.add(sk);
  // window frames and glass
  const outOps = openings.map(op => {
    const a0 = op._s0, a1 = op._s1, am = (a0 + a1) / 2, w = 2 * R * Math.sin((a1 - a0) / 2 * D2R);
    const hgt = op.head - op.sill;
    const fr = new T.Group(); fr.position.copy(polar(R + TH * (op.depth != null ? op.depth : .55), am, op.sill)); fr.rotation.y = -am * D2R - Math.PI / 2; g.add(fr);
    const fm = flat(op.frame, { rough: .7 });
    let glass = null;
    if (op.glass) {
      const shape = new T.Shape(); const hw = w / 2;
      if (op.arch) { shape.moveTo(-hw, 0); shape.lineTo(hw, 0); shape.lineTo(hw, hgt - hw); shape.absarc(0, hgt - hw, hw, 0, Math.PI, false); shape.lineTo(-hw, 0); }
      else { shape.moveTo(-hw, 0); shape.lineTo(hw, 0); shape.lineTo(hw, hgt); shape.lineTo(-hw, hgt); shape.lineTo(-hw, 0); }
      glass = new T.Mesh(new T.ShapeGeometry(shape, 16), glassMat(ctx)); glass.userData.seeThrough = true; glass.userData.noShadow = true; fr.add(glass);
      // mullions and the arch filler (the part of the square opening above the arch)
      const mul = (x, y, ww, hh) => { const b = new T.Mesh(new T.BoxGeometry(ww, hh, .05), fm); b.position.set(x, y, .02); fr.add(b); };
      mul(0, hgt / 2, .04, hgt); if (hgt > 1) mul(0, (hgt - (op.arch ? hw : 0)) * .55, w, .04);
      mul(-hw, hgt / 2, .07, hgt); mul(hw, hgt / 2, .07, hgt); mul(0, 0.02, w + .07, .06);
      if (op.arch) { const filler = new T.Shape(); filler.moveTo(-hw - .1, hgt - hw); filler.absarc(0, hgt - hw, hw, Math.PI, 0, true); filler.lineTo(hw + .1, hgt - hw); filler.lineTo(hw + .1, hgt + .02); filler.lineTo(-hw - .1, hgt + .02); const fm2 = new T.Mesh(new T.ShapeGeometry(filler, 16), reveal); fm2.position.z = -.01; fr.add(fm2);
        const ring = new T.Mesh(new T.TorusGeometry(hw, .035, 6, 24, Math.PI), fm); ring.position.set(0, hgt - hw, .02); fr.add(ring); }
    }
    return Object.assign({}, op, { group: fr, glass, mid: am, w });
  });
  return { group: g, wall: wallMesh, floor: floorMesh, ceiling: ceilMesh, openings: outOps, R, H, TH };
}

// rain on the glass: a moving drops texture; opacity follows the weather
let _glassTex;
function glassMat(ctx) {
  if (!_glassTex) {
    _glassTex = canvasTex(256, 512, (g, w, h) => {
      g.clearRect(0, 0, w, h); seed = 404;
      for (let i = 0; i < 180; i++) { const x = rnd() * w, y = rnd() * h, r = rr(1, 3.5); g.fillStyle = `rgba(230,240,255,${rr(.25, .6)})`; g.beginPath(); g.ellipse(x, y, r * .8, r, 0, 0, 7); g.fill(); if (rnd() < .25) { g.strokeStyle = 'rgba(230,240,255,.25)'; g.lineWidth = r * .7; g.beginPath(); g.moveTo(x, y); g.lineTo(x + rr(-3, 3), y - rr(20, 70)); g.stroke(); } }
    }, [1.5, 1]);
  }
  const m = new T.MeshBasicMaterial({ map: _glassTex, color: '#dde8f0', transparent: true, opacity: 0.08, depthWrite: false, side: T.DoubleSide });
  ctx.onTick((dt, t, ms) => { m.opacity = .06 + ms.rain * .5; _glassTex.offset.y = t * .02 * (ms.rain > .5 ? 2 : 1); });
  return m;
}

// ---------- the stair ----------
/* stairs({ from:deg, to:deg, up:true|false, height, r0, r1, rail:true })
 * up:true  — a flight that starts on this floor at angle `from` and climbs to the ceiling at `to`.
 * up:false — the top of the flight from the floor below, arriving through a hole in this floor;
 *            steps go down from `from` (at the floor edge) to `to` below.
 * Adds colliders and returns { foot: Vector3 (where to stand to use it), group } */
function buildStair(ctx, o) {
  const { T, scene, R } = ctx;
  const H = o.height || 2.7, r1 = o.r1 || R, r0 = o.r0 || R - 1.0, N = o.steps || 15;
  const g = new T.Group(); scene.add(g);
  const tread = mat(o.treadMat || 'oak', { repeat: [1, .3] });
  const riser = mat('basalt_wall', { repeat: [.5, .1] });
  const span = wrapAng(o.to - o.from) > 180 ? -(360 - wrapAng(o.to - o.from)) : wrapAng(o.to - o.from);
  for (let k = 0; k < N; k++) {
    const a = o.from + span * (k + .5) / N, da = Math.abs(span) / N;
    const y = o.up ? (k + 1) * H / N : -k * H / N;
    const w = (r1 - r0), len = (r0 + r1) / 2 * da * D2R + .02;
    // a solid block from below up to the tread, so it reads as stone underneath
    const body = new T.Mesh(new T.BoxGeometry(w, Math.max(.06, o.up ? y : .25), len), riser);
    body.position.copy(polar((r0 + r1) / 2, a, o.up ? y / 2 : y - .125)); body.rotation.y = -a * D2R; g.add(body);
    const tr = new T.Mesh(new T.BoxGeometry(w + .04, .05, len + .03), tread); tr.position.copy(polar((r0 + r1) / 2, a, y + .025)); tr.rotation.y = -a * D2R; tr.userData.cast = true; g.add(tr);
  }
  // rail on the open (inner) side
  if (o.rail !== false) {
    const rm = flat('#5b3a26', { rough: .6 });
    const pts = []; const M = 24;
    for (let k = 0; k <= M; k++) { const a = o.from + span * k / M; const y = o.up ? (k / M) * H + .9 : .9; pts.push(polar(r0 + .03, a, y)); }
    const curve = new T.CatmullRomCurve3(pts);
    const rail = new T.Mesh(new T.TubeGeometry(curve, 48, .03, 6, false), rm); g.add(rail);
    for (let k = 0; k <= 6; k++) { const a = o.from + span * k / 6; const y0 = o.up ? (k / 6) * H : 0; const p = new T.Mesh(new T.CylinderGeometry(.018, .018, .9, 6), rm); p.position.copy(polar(r0 + .03, a, y0 + .45)); g.add(p); }
  }
  const lo = Math.min(o.from, o.from + span), hi = Math.max(o.from, o.from + span);
  // block walking over the stair (the first step stays reachable from the front)
  if (o.up) ctx.arc(r0, r1 + .5, wrapAng(lo + (span > 0 ? Math.abs(span) / N * 1.5 : 0)), wrapAng(hi - (span < 0 ? Math.abs(span) / N * 1.5 : 0)));
  else ctx.arc(r0, r1 + .5, wrapAng(lo), wrapAng(hi));
  const footAng = o.up ? o.from - Math.sign(span) * 4 : o.from + Math.sign(span) * 8;
  return { group: g, foot: polar((r0 + r1) / 2, footAng, 0), span, from: o.from, to: o.to };
}

// ---------- sound ----------
function makeSound() {
  const loops = {}; let muted = false, live = false, mood = 'rain';
  const VOL = { 'rain/rain_window_drizzle.ogg': 0, 'rain/rain_window_steady.ogg': 0, 'rain/rain_window_storm.ogg': 0, 'weather/wind_storm.ogg': 0, 'castle/sea_surf_distant.ogg': 0 };
  const WEATHER = { night: { 'castle/sea_surf_distant.ogg': .35 }, rain: { 'rain/rain_window_steady.ogg': .4, 'castle/sea_surf_distant.ogg': .15 },
    golden: { 'castle/sea_surf_distant.ogg': .4 }, storm: { 'rain/rain_window_storm.ogg': .55, 'weather/wind_storm.ogg': .35, 'castle/sea_surf_distant.ogg': .2 } };
  let weatherScale = 1;
  function loop(file, vol) {
    if (!loops[file]) { const a = new Audio(`${ASSET}/audio/${file}`); a.loop = true; a.volume = 0; a.preload = 'auto'; loops[file] = { a, vol: 0, target: vol }; if (live) a.play().catch(() => {}); }
    loops[file].target = vol;
    return loops[file];
  }
  setInterval(() => { Object.values(loops).forEach(L => { L.vol += (L.target * (muted ? 0 : 1) - L.vol) * .12; L.a.volume = clamp(L.vol, 0, 1); }); }, 50);
  const api = {
    scale: s => { weatherScale = s; api.weather(mood); },
    start(list, m) { live = true; Object.values(loops).forEach(L => L.a.play().catch(() => {})); list.forEach(s => loop(s.file, s.vol)); api.weather(m); },
    weather(m) { mood = m; const w = WEATHER[m] || {}; Object.keys(VOL).forEach(f => { if (w[f] || loops[f]) loop(f, (w[f] || 0) * weatherScale); }); },
    loop, wake() {},
    oneshot(file, vol) { if (!live || muted) return; const a = new Audio(`${ASSET}/audio/${file}`); a.volume = vol == null ? .6 : vol; a.play().catch(() => {}); return a; },
    step(kind) { api.oneshot(`foley/footstep_${kind === 'rug' ? 'rug' : 'fir'}_${1 + Math.floor(Math.random() * 4)}.ogg`, kind === 'stone' ? .18 : .25); },
    mute(m) { muted = m; },
    muted: () => muted
  };
  return api;
}

// ---------- the page around the canvas ----------
function injectUI(cfg) {
  const fonts = `@font-face{font-family:"IM Fell";src:url(${ASSET}/fonts/IMFellEnglish-Regular.ttf)}@font-face{font-family:"IM Fell";font-style:italic;src:url(${ASSET}/fonts/IMFellEnglish-Italic.ttf)}@font-face{font-family:"EB Garamond";src:url(${ASSET}/fonts/EBGaramond-Variable.ttf)}@font-face{font-family:"Caveat";src:url(${ASSET}/fonts/Caveat-Variable.ttf)}`;
  const css = document.createElement('style');
  css.textContent = fonts + `
:root { color-scheme: dark; --night:#0b0d12; --ink:#2a1d14; --paper:#e9dcc0; --paper-edge:#c9b48a; --candle:#f2b765; --mist:#c9d3d6;
  --title:"IM Fell","Iowan Old Style","Palatino Linotype",Palatino,Georgia,serif; --serif:"EB Garamond","Iowan Old Style","Palatino Linotype",Palatino,Georgia,serif; --hand:"Caveat","Segoe Script","Bradley Hand",cursive; }
[hidden]{display:none!important}
html,body{height:100%;margin:0;background:var(--night);color:var(--mist);font-family:var(--serif);overflow:hidden;-webkit-user-select:none;user-select:none;touch-action:none}
#view{position:fixed;inset:0;width:100%;height:100%;display:block}
#shade{position:fixed;inset:0;pointer-events:none;background:radial-gradient(ellipse at 50% 55%,transparent 45%,rgba(4,5,8,.5) 100%)}
#veil{position:fixed;inset:0;display:flex;flex-direction:column;align-items:flex-start;justify-content:flex-end;gap:14px;padding-block:8vh;padding-left:max(7vw,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px));background:linear-gradient(180deg,rgba(11,13,18,.25),rgba(11,13,18,.9));transition:opacity 1.2s ease}
#veil.gone{opacity:0;pointer-events:none}
#veil .where{font:italic 15px var(--serif);letter-spacing:.06em;color:var(--candle);opacity:.9}
#veil h1{margin:0;font:400 clamp(34px,6vw,68px)/1.05 var(--title);color:#efe6d2;text-wrap:balance}
#veil p{margin:0;max-width:46ch;font-size:17px;line-height:1.55}
#veil .keys{font-size:14px;opacity:.8}
#enter{font:inherit;font-size:18px;color:var(--night);background:var(--candle);border:0;padding:12px 22px;border-radius:2px;cursor:pointer;margin-top:6px}
#enter:focus-visible,.ctl button:focus-visible,.ctl a:focus-visible,#hint:focus-visible{outline:2px solid var(--candle);outline-offset:3px}
#hint{position:fixed;left:50%;bottom:calc(9vh + env(safe-area-inset-bottom,0px));transform:translateX(-50%);font:italic 19px/1.3 var(--serif);color:#f3ead6;text-shadow:0 1px 8px #000,0 0 2px #000;background:none;border:0;padding:8px 14px;opacity:0;transition:opacity .35s;cursor:pointer;white-space:nowrap}
#hint.on{opacity:1}#hint b{font-style:normal;font-weight:400;color:var(--candle);margin-right:.5em}
#dot{position:fixed;left:50%;top:50%;width:4px;height:4px;margin:-2px;border-radius:50%;background:rgba(255,240,220,.5);pointer-events:none}
.ctl{position:fixed;left:max(16px,env(safe-area-inset-left,0px));right:max(16px,env(safe-area-inset-right,0px));bottom:calc(12px + env(safe-area-inset-bottom,0px));display:flex;flex-wrap:wrap;gap:2px 14px;font-size:14px;opacity:.6;transition:opacity .3s;align-items:center}
.ctl:hover,.ctl:focus-within{opacity:1}
.ctl button,.ctl a{font:inherit;color:var(--mist);background:none;border:0;padding:6px 2px;cursor:pointer;text-decoration:none}
.ctl button[aria-pressed="true"]{color:var(--candle)}
.ctl span{opacity:.45}
.ctl .floors{margin-left:auto;display:flex;gap:14px}
.ctl .floors a::before{content:attr(data-arrow) " ";opacity:.6}
#page{position:fixed;inset:0;display:flex;align-items:center;justify-content:center;padding-inline:16px;background:rgba(6,7,10,.6)}
#page article{max-width:30em;max-height:82vh;overflow:auto;padding:34px 38px;color:var(--ink);background:linear-gradient(170deg,var(--paper),var(--paper-edge));box-shadow:0 18px 60px rgba(0,0,0,.6);font:23px/1.45 var(--hand);transform:rotate(-.6deg)}
#page article p{margin:0 0 .8em}#page article h2{font:400 26px var(--title);margin:0 0 .5em}
#page small{display:block;margin-top:1.2em;font:italic 14px var(--serif);opacity:.6}
#toast{position:fixed;left:50%;top:calc(18px + env(safe-area-inset-top,0px));transform:translateX(-50%);font:italic 17px var(--serif);color:#f3ead6;text-shadow:0 1px 6px #000;opacity:0;transition:opacity .5s;pointer-events:none;text-align:center;max-width:90vw}
#toast.on{opacity:1}
#err{position:fixed;inset:auto 16px 16px;color:#ffb4a8;font:14px var(--serif)}
@media (prefers-reduced-motion:reduce){#veil,#hint,#toast{transition:none}}`;
  document.head.appendChild(css);
  const nav = cfg.nav || {};
  const link = (n, arrow) => n ? `<a href="${n.href}" data-arrow="${arrow}">${n.label}</a>` : '';
  document.body.insertAdjacentHTML('afterbegin', `
<canvas id="view" aria-label="${cfg.title}"></canvas><div id="shade"></div><div id="dot"></div>
<button id="hint" type="button" tabindex="-1"></button><div id="toast" role="status"></div>
<div class="ctl" id="ctl" hidden>
  <button type="button" data-mood="night">night</button><button type="button" data-mood="rain">rain</button><button type="button" data-mood="golden">golden hour</button><button type="button" data-mood="storm">storm</button>
  <span>·</span><button type="button" id="snd" aria-pressed="true">sound</button>
  <div class="floors">${link(nav.down, '↓')}${link(nav.map, '◦')}${link(nav.up, '↑')}</div>
</div>
<div id="page" hidden><article id="pageBody"></article></div>
<div id="veil"><div class="where">${cfg.where || ''}</div><h1>${cfg.title}</h1>${(cfg.intro || []).map(p => `<p>${p}</p>`).join('')}
  <p class="keys">${cfg.controls === 'orbit' ? 'Drag to walk round the tower, scroll to come closer. Click a window to go inside. 1 to 4 change the light.' : 'Walk with W A S D. Drag to look, or click to hold the mouse. E does whatever your hands would do. 1 to 4 change the light. On a phone, drag the left side to walk and the right side to look.'}</p>
  <button id="enter" type="button">${cfg.enter || 'Step inside'}</button></div>
<div id="err" hidden></div>`);
  if (cfg.controls === 'orbit') $('dot').hidden = true;
}
let toastTimer;
function toast(t) { const el = $('toast'); el.textContent = t; el.classList.add('on'); clearTimeout(toastTimer); toastTimer = setTimeout(() => el.classList.remove('on'), 3200); }

/* The shared plan of the tower, so every landing lines up with the ones above and below.
 * Each storey is 2.8 m floor to floor (2.7 m clear). The stair hugs the wall and switches sides each floor:
 * it leaves the ground floor on the west side, the kettle landing on the east, the greenhouse on the west,
 * and from the coat landing a ladder on the east climbs to the trapdoor of the Alcove Gallery.
 * The stovepipe from the kettle-landing hob rises up the north-west wall through every floor above it. */
const PLAN = {
  radius: 2.6, height: 2.7, storey: 2.8,
  door:       { elevation: 0,   up: { from: 130, to: 250 } },
  kettle:     { elevation: 2.8, down: { from: 250, to: 190 }, up: { from: 310, to: 70 } },
  greenhouse: { elevation: 5.6, down: { from: 70, to: 10 },  up: { from: 130, to: 250 } },
  coats:      { elevation: 8.4, down: { from: 250, to: 190 }, ladder: 0 },
  stovepipe: { at: 285, r: 2.34 }
};
// a stovepipe running floor to ceiling at the shared spot (used on the kettle landing and above)
function stovepipe(ctx, o) {
  o = o || {};
  const p = new T.Mesh(new T.CylinderGeometry(.075, .075, (o.top || 2.7) - (o.bottom || 0), 16), ctx.mat('cast_iron', { repeat: [1, 3], metal: .4, rough: .6 }));
  p.position.copy(polar(PLAN.stovepipe.r, PLAN.stovepipe.at, ((o.top || 2.7) + (o.bottom || 0)) / 2)); ctx.scene.add(p);
  [.4, 1.6].forEach(y => { if (y > (o.bottom || 0)) { const b = new T.Mesh(new T.BoxGeometry(.04, .04, .3), ctx.flat('#2a2626')); b.position.copy(polar(PLAN.stovepipe.r + .13, PLAN.stovepipe.at, y)); b.rotation.y = -PLAN.stovepipe.at * D2R; ctx.scene.add(b); } });
  ctx.circle(p.position.x, p.position.z, .12);
  return p;
}

window.TowerKit = { start, MOODS, LIGHTHOUSE_DEG, PLAN, stovepipe, drawPanorama };
})();
