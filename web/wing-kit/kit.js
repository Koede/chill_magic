// Wing kit: the small shared engine behind the Herbology, Charms, Baths and Headmaster's Office pages.
// Plain script (no modules) so the pages also open straight from disk. Needs three.js r128 and, optionally, GLTFLoader.
//
//   Wing.boot({ id, title, intro, bounds, start, moods, build(E) { ... } })
//
// E is the room toolkit: materials with full PBR sets, wall builders, lamps, interactables, tweens, weather, sound.
// See web/wing-kit/README.md.
(function () {
'use strict';
const T = window.THREE;
const Wing = window.Wing = {};
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const lerp = (a, b, t) => a + (b - a) * t;
const ease = (cur, target, rate, dt) => cur + (target - cur) * (1 - Math.exp(-rate * dt));
const smooth = t => t * t * (3 - 2 * t);
let _seed = 20261128;
const rnd = () => { _seed |= 0; _seed = _seed + 0x6D2B79F5 | 0; let t = Math.imul(_seed ^ _seed >>> 15, 1 | _seed);
  t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd();
Wing.rnd = rnd; Wing.rr = rr; Wing.clamp = clamp; Wing.lerp = lerp; Wing.smooth = smooth;

const CSS = `
:root { color-scheme: dark; --night:#0b0d12; --ink:#2a1d14; --paper:#e9dcc0; --paper-edge:#c9b48a; --candle:#f2b765; --mist:#c9d3d6;
  --serif:"Fell","Iowan Old Style","Palatino Linotype",Palatino,"Book Antiqua",Georgia,serif; --hand:"Hand","Segoe Script","Bradley Hand","Snell Roundhand",cursive; }
[hidden]{display:none!important}
html,body{height:100%}
body{margin:0;background:var(--night);color:var(--mist);font-family:var(--serif);overflow:hidden;-webkit-user-select:none;user-select:none;touch-action:none}
#view{position:fixed;inset:0;width:100%;height:100%;display:block}
#shade{position:fixed;inset:0;pointer-events:none;background:radial-gradient(ellipse at 50% 55%,transparent 50%,rgba(4,5,8,.55) 100%)}
#fade{position:fixed;inset:0;background:var(--night);opacity:0;pointer-events:none;transition:opacity .7s ease}
#fade.on{opacity:1}
#flash{position:fixed;inset:0;background:#cfe0ff;opacity:0;pointer-events:none}
#veil{position:fixed;inset:0;display:flex;flex-direction:column;align-items:flex-start;justify-content:flex-end;gap:14px;padding-block:8vh;
  padding-left:max(7vw,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px));
  background:linear-gradient(180deg,rgba(11,13,18,.3),rgba(11,13,18,.92));transition:opacity 1.2s ease;overflow:auto}
#veil.gone{opacity:0;pointer-events:none}
#veil h1{margin:0;font-weight:400;font-size:clamp(32px,6vw,64px);color:#efe6d2;text-wrap:balance}
#veil p{margin:0;max-width:46ch;font-size:16px;line-height:1.55;color:var(--mist)}
#veil .keys{font-size:14px;opacity:.8}
#enter{font:inherit;font-size:18px;color:var(--night);background:var(--candle);border:0;padding:12px 22px;border-radius:2px;cursor:pointer;margin-top:6px}
#enter[disabled]{opacity:.5;cursor:wait}
button:focus-visible{outline:2px solid var(--candle);outline-offset:3px}
#hint{position:fixed;left:50%;bottom:calc(10vh + env(safe-area-inset-bottom,0px));transform:translateX(-50%);font:italic 19px/1.3 var(--serif);color:#f3ead6;
  text-shadow:0 1px 8px #000,0 0 2px #000;background:rgba(10,8,6,.25);border:0;padding:10px 16px;border-radius:3px;opacity:0;transition:opacity .3s ease;cursor:pointer;white-space:nowrap;max-width:92vw;overflow:hidden;text-overflow:ellipsis}
#hint.on{opacity:1}
#hint b{font-style:normal;font-weight:400;color:var(--candle);margin-right:.5em}
#note{position:fixed;right:max(16px,env(safe-area-inset-right,0px));top:calc(16px + env(safe-area-inset-top,0px));max-width:min(23em,calc(100vw - 32px));
  font:18px/1.4 var(--hand);color:#f3ead6;text-shadow:0 1px 6px #000,0 0 3px #000;opacity:0;transform:translateY(-6px);transition:opacity .7s ease,transform .7s ease;pointer-events:none;text-align:right}
#note.on{opacity:1;transform:none}
#note small{display:block;font:italic 13px var(--serif);opacity:.7;margin-top:2px}
#where{position:fixed;left:max(16px,env(safe-area-inset-left,0px));top:calc(14px + env(safe-area-inset-top,0px));font:italic 14px var(--serif);color:var(--mist);opacity:.55;pointer-events:none}
#found{position:fixed;left:max(16px,env(safe-area-inset-left,0px));top:calc(34px + env(safe-area-inset-top,0px));font:italic 13px var(--serif);color:var(--candle);opacity:.6;pointer-events:none}
.ctl{position:fixed;left:max(12px,env(safe-area-inset-left,0px));bottom:calc(10px + env(safe-area-inset-bottom,0px));display:flex;flex-wrap:wrap;gap:2px 12px;font-size:13px;opacity:.6;transition:opacity .3s;max-width:calc(100vw - 24px)}
.ctl:hover,.ctl:focus-within{opacity:1}
.ctl button{font:inherit;color:var(--mist);background:none;border:0;padding:8px 2px;cursor:pointer;min-height:32px}
.ctl button[aria-pressed="true"]{color:var(--candle)}
.ctl span{align-self:center;opacity:.5}
#page{position:fixed;inset:0;display:flex;align-items:center;justify-content:center;padding-inline:max(16px,env(safe-area-inset-left,0px));background:rgba(6,7,10,.62)}
#page article{max-width:30em;max-height:84vh;overflow:auto;padding:32px 36px;color:var(--ink);background:linear-gradient(170deg,var(--paper),var(--paper-edge));box-shadow:0 18px 60px rgba(0,0,0,.6);font:20px/1.55 var(--hand);transform:rotate(-.5deg);user-select:text;touch-action:pan-y}
#page article h2{font:400 26px var(--serif);margin:0 0 .4em}
#page article p{margin:0 0 .8em}
#page article small{display:block;margin-top:1.1em;font:italic 13px var(--serif);opacity:.6}
#page article.dark{color:#e8e1d0;background:radial-gradient(circle at 50% 30%,#1b2338,#0a0e1a);font-family:var(--serif)}
#page .close{position:absolute;right:max(14px,env(safe-area-inset-right,0px));top:calc(14px + env(safe-area-inset-top,0px));font:inherit;color:var(--mist);background:rgba(0,0,0,.3);border:0;padding:8px 14px;cursor:pointer;border-radius:2px}
#joy{position:fixed;width:84px;height:84px;margin:-42px 0 0 -42px;border-radius:50%;border:1px solid rgba(255,255,255,.25);background:rgba(255,255,255,.05);pointer-events:none;opacity:0}
#joy i{position:absolute;left:30px;top:30px;width:24px;height:24px;border-radius:50%;background:rgba(255,255,255,.3)}
#err{position:fixed;inset:auto 16px 16px;color:#ffb4a8;font:14px var(--serif)}
#dot{position:fixed;left:50%;top:50%;width:4px;height:4px;margin:-2px;border-radius:50%;background:rgba(255,248,230,.5);pointer-events:none}
@media (max-width:520px){#page article{padding:22px 20px;font-size:18px}}
@media (prefers-reduced-motion:reduce){#fade,#veil,#hint,#note{transition:none}}
`;

// ---------------------------------------------------------------- boot
Wing.boot = function (cfg) {
  const $ = id => document.getElementById(id);
  const st = document.createElement('style'); st.textContent = CSS; document.head.appendChild(st);
  const base = cfg.assets || '../../assets/';
  // fonts from the shared assets, if they load
  const ff = document.createElement('style');
  ff.textContent = `@font-face{font-family:"Fell";src:url("${base}fonts/IMFellEnglish-Regular.ttf")}@font-face{font-family:"Hand";src:url("${base}fonts/Caveat-Variable.ttf");font-weight:400 700}`;
  document.head.appendChild(ff);
  document.title = cfg.title;
  document.body.insertAdjacentHTML('beforeend', `
<canvas id="view" aria-label="${cfg.title}"></canvas><div id="shade"></div><div id="flash"></div><div id="dot" hidden></div><div id="fade"></div>
<div id="where" hidden>${cfg.title}</div><div id="found" hidden></div>
<button id="hint" type="button" tabindex="-1"></button><div id="note" aria-live="polite"></div>
<div id="joy" hidden><i></i></div>
<div class="ctl" id="ctl" hidden></div>
<div id="page" hidden><article id="pageBody"></article><button class="close" id="pageClose" type="button">close</button></div>
<div id="veil"><h1>${cfg.title}</h1><p>${cfg.intro}</p>
<p class="keys">Walk with W A S D (Shift to hurry). Drag to look, or click to hold the mouse. E does whatever your hands would do. On a phone, drag the left side to walk, the right side to look, and tap the words at the bottom.</p>
<button id="enter" type="button" disabled>Come in</button></div><div id="err" hidden></div>`);
  if (!T) { $('err').hidden = false; $('err').textContent = 'The 3D library did not load. Check your connection and reload.'; return; }
  try { start(cfg, $, base); }
  catch (e) { console.error(e); $('err').hidden = false; $('err').textContent = 'Something went wrong starting this room: ' + e.message; }
};

function start(cfg, $, base) {
  const Q = new URLSearchParams(location.search);
  const E = { T, cfg, base, rnd, rr, clamp, lerp, smooth, $, Q };
  window.__wing = E;

  // ------------------------------------------------------------ renderer, scene, camera
  const canvas = $('view');
  const renderer = new T.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, Q.get('dpr') ? +Q.get('dpr') : 2));
  renderer.outputEncoding = T.sRGBEncoding;
  renderer.toneMapping = T.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1;
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = T.PCFSoftShadowMap;
  const scene = new T.Scene();
  const camera = new T.PerspectiveCamera(72, 1, 0.05, 140);
  scene.add(camera);
  scene.fog = new T.FogExp2(0x20262c, 0.02);
  E.renderer = renderer; E.scene = scene; E.camera = camera;
  const maxAniso = Math.min(8, renderer.capabilities.getMaxAnisotropy());

  function resize() {
    const w = window.innerWidth, h = window.innerHeight;
    renderer.setSize(w, h, false); camera.aspect = w / h;
    camera.fov = w / h < 0.8 ? 84 : 72; camera.updateProjectionMatrix();
  }
  window.addEventListener('resize', resize); resize();

  // ------------------------------------------------------------ loading bookkeeping
  let pending = 0;
  const loaded = () => { pending--; };
  E.loading = () => pending;

  // ------------------------------------------------------------ textures and materials
  const texLoader = new T.TextureLoader();
  const texCache = {};
  const texErr = {};                                   // key -> callbacks to run if that file fails (every material sharing it, not only the first)
  function tex(path, srgb, onerr) {
    const key = path + (srgb ? ':s' : '');
    if (texCache[key] !== undefined) { if (onerr && texErr[key]) texErr[key].push(onerr); return texCache[key]; }
    pending++; texErr[key] = onerr ? [onerr] : [];
    const t = texLoader.load(base + path, () => { loaded(); delete texErr[key]; }, undefined, () => { loaded(); texCache[key] = null; const f = texErr[key] || []; delete texErr[key]; f.forEach(g => g()); });
    t.wrapS = t.wrapT = T.RepeatWrapping; t.anisotropy = maxAniso;
    if (srgb) t.encoding = T.sRGBEncoding;
    texCache[key] = t; return t;
  }
  const matCache = {};
  // E.mat('oak', { size: 1.2, c: 0x6a4a2a (fallback), tint, rough, metal, ns, env })
  E.mat = function (name, o) {
    o = o || {};
    const key = name + JSON.stringify(o);
    if (matCache[key]) return matCache[key];
    const m = new T.MeshStandardMaterial({ color: o.c !== undefined ? o.c : 0x888888, roughness: o.rough !== undefined ? o.rough : 0.85, metalness: o.metal || 0 });
    if (o.emissive !== undefined) { m.emissive = new T.Color(o.emissive); m.emissiveIntensity = o.ei !== undefined ? o.ei : 1; }
    if (o.side) m.side = o.side;
    if (o.transparent) { m.transparent = true; m.opacity = o.opacity !== undefined ? o.opacity : 1; m.depthWrite = o.depthWrite !== undefined ? o.depthWrite : false; }
    m.userData.size = o.size || 1; m.userData.name = name;
    if (name && name !== 'flat') {
      const dir = 'textures/' + name + '/';
      let failed = false;
      const albedo = tex(dir + 'albedo.jpg', true, () => { failed = true; m.map = null; m.color.setHex(o.c !== undefined ? o.c : 0x888888); m.needsUpdate = true; });
      m.map = albedo; if (Array.isArray(o.tint)) m.color.setRGB(o.tint[0], o.tint[1], o.tint[2]); else m.color.setHex(o.tint !== undefined ? o.tint : 0xffffff);
      // a normal or roughness map that fails to load must come off the material: an empty map samples black (a black, glossy surface)
      m.normalMap = tex(dir + 'normal.jpg', false, () => { m.normalMap = null; m.needsUpdate = true; }); m.normalScale = new T.Vector2(o.ns !== undefined ? o.ns : 1, o.ns !== undefined ? o.ns : 1);
      const r = tex(dir + 'rough.jpg', false, () => { m.roughnessMap = null; m.roughness = o.rough !== undefined ? o.rough : 0.85; m.needsUpdate = true; });
      m.roughnessMap = r; m.roughness = o.rough !== undefined ? o.rough : 1;
      if (r === null) m.roughness = o.rough !== undefined ? o.rough : 0.85;
      if (o.ao) { m.aoMap = tex(dir + 'ao.jpg', false); m.userData.ao = true; }
      // if any map is missing the flat colour stands in
      if (albedo === null) { m.map = null; m.color.setHex(o.c !== undefined ? o.c : 0x888888); }
    }
    m.envMapIntensity = o.env !== undefined ? o.env : 0.7;
    matCache[key] = m; return m;
  };
  E.flat = (c, o) => E.mat('flat', Object.assign({ c }, o || {}));

  // world-scale UVs: texture repeats every `size` metres, whatever the shape
  function worldUV(g, size) {
    const p = g.attributes.position, n = g.attributes.normal;
    if (!g.attributes.uv) g.setAttribute('uv', new T.BufferAttribute(new Float32Array(p.count * 2), 2));
    const uv = g.attributes.uv, cyl = g.type === 'CylinderGeometry' || g.type === 'CylinderBufferGeometry';
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i), y = p.getY(i), z = p.getZ(i);
      const ax = Math.abs(n.getX(i)), ay = Math.abs(n.getY(i)), az = Math.abs(n.getZ(i));
      let u, v;
      if (cyl && ay < 0.7) { const R = Math.hypot(x, z); u = Math.atan2(x, z) * Math.max(R, 0.05); v = y; }
      else if (ay >= ax && ay >= az) { u = x; v = z; } else if (ax >= az) { u = z; v = y; } else { u = x; v = y; }
      uv.setXY(i, u / size, v / size);
    }
    uv.needsUpdate = true;
    g.setAttribute('uv2', new T.BufferAttribute(uv.array, 2));
  }
  E.worldUV = worldUV;
  E.mesh = function (g, m, x, y, z, parent) {
    if (m.userData.name && m.userData.name !== 'flat') worldUV(g, m.userData.size);
    const o = new T.Mesh(g, m); o.position.set(x || 0, y || 0, z || 0);
    o.castShadow = true; o.receiveShadow = true;
    (parent || scene).add(o); return o;
  };
  // box between plan corners (x0,z0)-(x1,z1), from y0 to y1
  E.slab = (x0, z0, x1, z1, y0, y1, m, parent) => E.mesh(new T.BoxGeometry(Math.abs(x1 - x0), y1 - y0, Math.abs(z1 - z0)), m, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, parent);
  // box by size, centred at (x,y,z)
  E.box = (w, h, d, m, x, y, z, parent) => E.mesh(new T.BoxGeometry(w, h, d), m, x, y, z, parent);
  // cylinder standing on y (base), centred on x,z
  E.cyl = (rt, rb, h, m, x, y, z, seg, parent, open) => E.mesh(new T.CylinderGeometry(rt, rb, h, seg || 24, 1, !!open), m, x, y + h / 2, z, parent);
  E.sphere = (r, m, x, y, z, parent, ws, hs) => E.mesh(new T.SphereGeometry(r, ws || 24, hs || 16), m, x, y, z, parent);
  // A wall along a line from (x0,z0) to (x1,z1), thickness t to the left of that direction (so run it with the room on its right).
  // holes: [{ at, w, y0, y1, arch, door }] measured along the wall. Door holes leave a gap in the collision.
  E.wall = function (x0, z0, x1, z1, h, t, m, holes, parent, arc) {
    const dx = x1 - x0, dz = z1 - z0, L = Math.hypot(dx, dz);
    const g = new T.ExtrudeGeometry(Wing.wallGeometry(L, h, holes, arc), { depth: t, bevelEnabled: false, curveSegments: 14 });
    if (m.userData.name && m.userData.name !== 'flat') worldUV(g, m.userData.size);
    const o = new T.Mesh(g, m); o.position.set(x0, 0, z0); o.rotation.y = Math.atan2(-dz, dx); o.castShadow = o.receiveShadow = true;
    (parent || scene).add(o);
    // collision: whole wall except door gaps
    const ux = dx / L, uz = dz / L, nx = -uz, nz = ux, doors = (holes || []).filter(q => q.door).sort((a, b) => a.at - b.at);
    const seg = (a, b) => { if (b - a < 0.02) return; const ax = x0 + ux * a, az = z0 + uz * a, bx = x0 + ux * b, bz = z0 + uz * b;
      E.collideBox(Math.min(ax, bx, ax + nx * t, bx + nx * t), Math.min(az, bz, az + nz * t, bz + nz * t), Math.max(ax, bx, ax + nx * t, bx + nx * t), Math.max(az, bz, az + nz * t, bz + nz * t)); };
    let c = 0; for (const d of doors) { seg(c, d.at); c = d.at + d.w; } seg(c, L);
    return o;
  };
  // four walls round the interior rectangle (0,0)-(W,D); each side takes its own holes, measured from the NW corner clockwise-free: N and S along x, W and E along z
  E.roomWalls = function (W, D, h, t, m, holes, parent, arcs) {
    holes = holes || {}; arcs = arcs || {};
    const mirror = (hs, L) => (hs || []).map(o => Object.assign({}, o, { at: L - o.at - o.w }));
    return [E.wall(0, -t, W, -t, h, t, m, holes.N, parent, arcs.N), E.wall(0, D, W, D, h, t, m, holes.S, parent, arcs.S),
      E.wall(0, 0, 0, D, h, t, m, holes.W, parent, arcs.W), E.wall(W, D, W, 0, h, t, m, mirror(holes.E, D), parent, arcs.E)];
  };
  E.group = (x, y, z, parent) => { const g = new T.Group(); g.position.set(x || 0, y || 0, z || 0); (parent || scene).add(g); return g; };

  // ------------------------------------------------------------ canvas textures
  E.canvasTex = function (w, h, draw, opts) {
    const c = document.createElement('canvas'); c.width = w; c.height = h;
    const g = c.getContext('2d'); draw(g, w, h);
    const t = new T.CanvasTexture(c); t.encoding = T.sRGBEncoding; t.anisotropy = maxAniso;
    if (opts && opts.repeat) { t.wrapS = t.wrapT = T.RepeatWrapping; t.repeat.set(opts.repeat[0], opts.repeat[1]); }
    t.cv = c; t.cg = g; return t;
  };
  const radialTex = E.canvasTex(64, 64, (g, w, h) => { const gr = g.createRadialGradient(32, 32, 0, 32, 32, 32);
    gr.addColorStop(0, 'rgba(255,255,255,1)'); gr.addColorStop(.35, 'rgba(255,255,255,.35)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.fillRect(0, 0, w, h); });
  radialTex.encoding = T.LinearEncoding;
  E.radialTex = radialTex;

  // ------------------------------------------------------------ colliders and the player
  const boxes = [], circles = [];
  E.collideBox = (x0, z0, x1, z1) => { const b = { x0: Math.min(x0, x1), z0: Math.min(z0, z1), x1: Math.max(x0, x1), z1: Math.max(z0, z1), on: true }; boxes.push(b); return b; };
  E.collideCircle = (x, z, r) => { const c = { x, z, r, on: true }; circles.push(c); return c; };
  const B = cfg.bounds;
  const P = E.player = { x: cfg.start.x, z: cfg.start.z, yaw: cfg.start.yaw || 0, pitch: 0, vx: 0, vz: 0, eye: 1.62, y: 0, bob: 0, step: 0, locked: false };
  E.ground = () => 0;      // rooms with steps or sunken pools override this
  const R = 0.28;
  function resolve() {
    P.x = clamp(P.x, B.x0 + R, B.x1 - R); P.z = clamp(P.z, B.z0 + R, B.z1 - R);
    for (const b of boxes) {
      if (!b.on) continue;
      const cx = clamp(P.x, b.x0, b.x1), cz = clamp(P.z, b.z0, b.z1);
      let dx = P.x - cx, dz = P.z - cz; const d = Math.hypot(dx, dz);
      if (d < R) {
        if (d > 1e-5) { P.x = cx + dx / d * R; P.z = cz + dz / d * R; }
        else { // inside the box: leave by the nearest side
          const l = P.x - b.x0, r = b.x1 - P.x, t = P.z - b.z0, bt = b.z1 - P.z, m = Math.min(l, r, t, bt);
          if (m === l) P.x = b.x0 - R; else if (m === r) P.x = b.x1 + R; else if (m === t) P.z = b.z0 - R; else P.z = b.z1 + R;
        }
      }
    }
    for (const c of circles) {
      if (!c.on) continue;
      const dx = P.x - c.x, dz = P.z - c.z, d = Math.hypot(dx, dz), m = c.r + R;
      if (d < m && d > 1e-5) { P.x = c.x + dx / d * m; P.z = c.z + dz / d * m; }
    }
  }

  // ------------------------------------------------------------ input
  const keys = {};
  let overlayOpen = false, entered = false, joy = null, look = null, mouseDown = null, dragged = false;
  window.addEventListener('keydown', ev => {
    if (ev.repeat && ev.code !== 'KeyE') { keys[ev.code] = true; return; }
    keys[ev.code] = true;
    if (ev.code === 'KeyE' || ev.code === 'Enter' || ev.code === 'Space') {
      if (overlayOpen) { E.closePage(); ev.preventDefault(); } else if (entered) { E.use(); ev.preventDefault(); }
    }
    if (ev.code === 'Escape' && overlayOpen) E.closePage();
    if (E.onKey) E.onKey(ev.code);
  });
  window.addEventListener('keyup', ev => { keys[ev.code] = false; });
  window.addEventListener('blur', () => { for (const k in keys) keys[k] = false; });
  document.addEventListener('pointerlockchange', () => { P.locked = document.pointerLockElement === canvas; });
  canvas.addEventListener('mousedown', ev => { if (!entered || overlayOpen) return; mouseDown = { x: ev.clientX, y: ev.clientY }; dragged = false; });
  window.addEventListener('mouseup', () => {
    if (mouseDown && !dragged && !P.locked && canvas.requestPointerLock && matchMedia('(pointer:fine)').matches) { try { const lk = canvas.requestPointerLock(); if (lk && lk.catch) lk.catch(() => {}); } catch (e) {} }      // a refused lock (a sandboxed frame, a page not in focus) rejects its promise
    mouseDown = null;
  });
  window.addEventListener('mousemove', ev => {
    if (!entered || overlayOpen) return;
    if (P.locked) { P.yaw -= ev.movementX * 0.0022; P.pitch = clamp(P.pitch - ev.movementY * 0.0022, -1.4, 1.4); }
    else if (mouseDown) {
      if (Math.abs(ev.clientX - mouseDown.x) + Math.abs(ev.clientY - mouseDown.y) > 3) dragged = true;
      P.yaw -= ev.movementX * 0.0032; P.pitch = clamp(P.pitch - ev.movementY * 0.0032, -1.4, 1.4);
    }
  });
  const joyEl = $('joy');
  canvas.addEventListener('touchstart', ev => {
    if (!entered || overlayOpen) return;
    for (const t of ev.changedTouches) {
      if (t.clientX < window.innerWidth * 0.5 && !joy) { joy = { id: t.identifier, x: t.clientX, y: t.clientY, dx: 0, dy: 0 }; joyEl.hidden = false; joyEl.style.left = t.clientX + 'px'; joyEl.style.top = t.clientY + 'px'; joyEl.style.opacity = 1; }
      else if (!look) look = { id: t.identifier, x: t.clientX, y: t.clientY };
    }
  }, { passive: true });
  canvas.addEventListener('touchmove', ev => {
    for (const t of ev.changedTouches) {
      if (joy && t.identifier === joy.id) { joy.dx = clamp((t.clientX - joy.x) / 50, -1, 1); joy.dy = clamp((t.clientY - joy.y) / 50, -1, 1);
        joyEl.firstElementChild.style.transform = `translate(${joy.dx * 24}px,${joy.dy * 24}px)`; }
      else if (look && t.identifier === look.id) { P.yaw -= (t.clientX - look.x) * 0.0055; P.pitch = clamp(P.pitch - (t.clientY - look.y) * 0.0055, -1.4, 1.4); look.x = t.clientX; look.y = t.clientY; }
    }
    ev.preventDefault();
  }, { passive: false });
  const endTouch = ev => { for (const t of ev.changedTouches) {
    if (joy && t.identifier === joy.id) { joy = null; joyEl.style.opacity = 0; joyEl.firstElementChild.style.transform = ''; }
    if (look && t.identifier === look.id) look = null; } };
  canvas.addEventListener('touchend', endTouch); canvas.addEventListener('touchcancel', endTouch);

  // ------------------------------------------------------------ tweens and update hooks
  const tweens = [], hooks = [];
  E.tween = function (dur, fn, done, easeFn) {
    const tw = { t: 0, dur: Math.max(dur, 0.001), fn, done, e: easeFn || smooth }; tweens.push(tw); fn(0); return tw;
  };
  E.each = fn => { hooks.push(fn); return fn; };
  E.time = 0;
  E.wait = (sec, fn) => { let t = 0; const h = E.each(dt => { t += dt; if (t >= sec) { hooks.splice(hooks.indexOf(h), 1); fn(); } }); };

  // ------------------------------------------------------------ sound
  E.amb = null; let soundOn = true, ambTried = false;
  const fallback = { ctx: null, g: null };
  function fallbackRain() {
    try {
      const AC = window.AudioContext || window.webkitAudioContext; if (!AC) return;
      const ctx = new AC(); const len = ctx.sampleRate * 2, buf = ctx.createBuffer(1, len, ctx.sampleRate), d = buf.getChannelData(0);
      let b0 = 0; for (let i = 0; i < len; i++) { const w = Math.random() * 2 - 1; b0 = 0.97 * b0 + 0.03 * w; d[i] = (w * 0.4 + b0 * 6) * 0.35; }
      const src = ctx.createBufferSource(); src.buffer = buf; src.loop = true;
      const lp = ctx.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 2400;
      const g = ctx.createGain(); g.gain.value = 0.0; src.connect(lp).connect(g).connect(ctx.destination); src.start();
      fallback.ctx = ctx; fallback.g = g;
    } catch (e) {}
  }
  E.startSound = async function () {
    if (ambTried) return; ambTried = true;
    try {
      let mod, soundscape = false;
      try { mod = await import(cfg.soundscape || '../shared/soundscape.js'); soundscape = !!mod.Soundscape; } catch (e) { mod = await import(cfg.ambience || '../shared/ambience.js'); }
      E.amb = soundscape ? new mod.Soundscape({ base: base + 'audio/' }) : new mod.Ambience({ base: base + 'audio/' });
      await E.amb.start();
      if (soundscape) { E.amb.goTo(cfg.id); E.amb.setTime((E.mood && E.mood.time) || 'day'); } else E.amb.setRoom(cfg.soundRoom || 'study');
      E.amb.setRain(rainLevel());
      E.amb.onLightning = s => E.flash(s);
      applySound();
    } catch (e) { console.warn('[wing] sound module unavailable, using a plain rain bed', e && e.message); E.amb = null; fallbackRain(); applySound(); }
  };
  function rainLevel() { return ({ off: 'off', drizzle: 'drizzle', rain: 'steady', storm: 'storm' })[E.weather]; }
  function applySound() {
    if (E.amb && E.amb.started && E.amb.setTime && E.mood && E.mood.time) E.amb.setTime(E.mood.time);
    if (E.amb && E.amb.started) { E.amb.setVolume(soundOn ? 0.8 : 0); E.amb.setRain(rainLevel()); if (E.fireLevel !== undefined) E.amb.setFire(E.fireLevel); }
    if (fallback.g) fallback.g.gain.value = soundOn ? ({ off: 0, drizzle: 0.05, rain: 0.1, storm: 0.18 })[E.weather] : 0;
  }
  E.sfx = (name, o) => { if (soundOn && E.amb && E.amb.started) E.amb.play(name, o); };
  E.setFireSound = lv => { E.fireLevel = lv; if (E.amb && E.amb.started) E.amb.setFire(lv); };

  // ------------------------------------------------------------ notes, pages, secrets
  const noteEl = $('note'); let noteT = 0;
  E.note = function (text, small) { noteEl.innerHTML = text + (small ? `<small>${small}</small>` : ''); noteEl.classList.add('on'); clearTimeout(noteT); noteT = setTimeout(() => noteEl.classList.remove('on'), 4600 + text.length * 40); };
  const pageEl = $('page'), pageBody = $('pageBody');
  E.page = function (html, cls) { pageBody.className = cls || ''; pageBody.innerHTML = html; pageEl.hidden = false; overlayOpen = true; $('hint').classList.remove('on'); if (document.pointerLockElement) document.exitPointerLock(); };
  E.closePage = function () { if (!overlayOpen) return; pageEl.hidden = true; overlayOpen = false; if (E.onPageClose) { const f = E.onPageClose; E.onPageClose = null; f(); } };
  $('pageClose').addEventListener('click', () => E.closePage());
  pageEl.addEventListener('click', ev => { if (ev.target === pageEl) E.closePage(); });
  const foundKey = 'wing.' + cfg.id + '.found';
  let foundSet = {}; try { foundSet = JSON.parse(localStorage.getItem(foundKey) || '{}'); } catch (e) {}
  E.found = id => !!foundSet[id];
  E.secret = function (id, text, small) {
    if (!foundSet[id]) { foundSet[id] = 1; try { localStorage.setItem(foundKey, JSON.stringify(foundSet)); } catch (e) {} updateFound(); }
    E.note(text, small || 'a secret');
  };
  function updateFound() { const n = Object.keys(foundSet).length; const f = $('found'); if (n) { f.hidden = false; f.textContent = 'secrets found: ' + n; } }
  if (Q.get('reset') !== null) { foundSet = {}; try { localStorage.removeItem(foundKey); } catch (e) {} }
  // stuck doors, and doors to rooms that exist
  E.stuckDoor = function (obj, label, line) {
    E.use1(obj, label || 'try the door', () => { E.sfx('foley/door_creak_open', { volume: 0.4 }); E.note(line || 'The door is stuck fast. That part of Wrenhaven is not quite built yet.'); }, { range: 2.4 });
  };

  // ------------------------------------------------------------ interactables
  const ixs = [];
  const ray = new T.Raycaster();
  // E.use1(object3D, label, fn, {range, enabled}) -> handle
  E.use1 = function (obj, label, fn, o) {
    o = o || {};
    const ix = { obj, label, fn, range: o.range || 2.3, enabled: o.enabled || null, on: true };
    obj.userData.ix = ix; ixs.push(ix); return ix;
  };
  let target = null;
  function aimed() {
    ray.setFromCamera({ x: 0, y: 0 }, camera);
    const roots = []; for (const ix of ixs) if (ix.on && (!ix.enabled || ix.enabled()) && ix.obj.visible) roots.push(ix.obj);
    if (!roots.length) return null;
    const hits = ray.intersectObjects(roots, true);
    for (const h of hits) {
      let o = h.object, ix = null; while (o && !ix) { ix = o.userData.ix; o = o.parent; }
      if (ix && h.distance <= ix.range) return ix;
      if (ix) return null;
    }
    return null;
  }
  E.ixs = ixs; E.probe = aimed;
  E.canStand = function (x, z) { if (x < B.x0 + R || x > B.x1 - R || z < B.z0 + R || z > B.z1 - R) return false;
    for (const b of boxes) { if (!b.on) continue; const cx = clamp(x, b.x0, b.x1), cz = clamp(z, b.z0, b.z1); if (Math.hypot(x - cx, z - cz) < R - 0.01) return false; }
    for (const c of circles) { if (c.on && Math.hypot(x - c.x, z - c.z) < c.r + R - 0.01) return false; } return true; };
  E.use = function () { if (overlayOpen || !entered) return; if (target) { const l = target; l.fn(l); } };
  $('hint').addEventListener('click', ev => { ev.stopPropagation(); E.use(); });
  $('hint').addEventListener('touchend', ev => { ev.preventDefault(); ev.stopPropagation(); E.use(); });

  // ------------------------------------------------------------ lamps and the mood system
  const lamps = [];
  const glowMats = [];
  // E.lamp(x,y,z,{color,i,dist,group,flicker,glow,size})
  E.lamp = function (x, y, z, o) {
    o = o || {};
    const L = new T.PointLight(o.color || 0xffb36b, o.i !== undefined ? o.i : 1.2, o.dist || 7, 1.6); L.position.set(x, y, z);
    if (o.shadow) { L.castShadow = true; L.shadow.mapSize.set(512, 512); L.shadow.bias = -0.002; }
    scene.add(L);
    const lamp = { light: L, base: L.intensity, group: o.group || 'night', flicker: o.flicker === undefined ? 0.12 : o.flicker, user: 1, phase: rnd() * 100, spr: null, on: true, glowBase: o.glow === undefined ? 1 : o.glow };
    if (lamp.glowBase) {
      const sm = new T.SpriteMaterial({ map: radialTex, color: o.color || 0xffb36b, blending: T.AdditiveBlending, depthWrite: false, transparent: true, opacity: 0.8, fog: false });
      const s = new T.Sprite(sm); const sz = o.size || 0.35; s.scale.set(sz, sz, 1); s.position.copy(L.position); scene.add(s); lamp.spr = s; lamp.sprBase = sz;
    }
    lamps.push(lamp); return lamp;
  };
  E.flame = function (x, y, z, o) { // small candle flame mesh plus lamp
    o = o || {};
    const lamp = E.lamp(x, y + 0.04, z, Object.assign({ i: 0.5, dist: 4, size: 0.16 }, o));
    const f = new T.Mesh(new T.SphereGeometry(0.011, 8, 8), new T.MeshBasicMaterial({ color: 0xffe2a0, fog: false }));
    f.scale.set(1, 2.2, 1); f.position.set(x, y + 0.015, z); scene.add(f); lamp.flame = f;
    return lamp;
  };
  E.lampOn = (lamp, on) => { lamp.user = on ? 1 : 0; };
  E.moods = cfg.moods; E.mood = null; E.moodName = null;
  const cur = { sky0: new T.Color(), sky1: new T.Color(), sun: new T.Color(), sunI: 0, hemi0: new T.Color(), hemi1: new T.Color(), hemiI: 0, exp: 1, fog: new T.Color(), fogD: 0.02, lamps: {} };
  const sun = new T.DirectionalLight(0xffffff, 1); sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048);
  sun.shadow.bias = -0.0004; sun.shadow.normalBias = 0.03; scene.add(sun); scene.add(sun.target);
  const hemi = new T.HemisphereLight(0xffffff, 0x444444, 0.4); scene.add(hemi);
  E.sun = sun; E.hemi = hemi;
  if (cfg.shadowBox) { const c = sun.shadow.camera, s = cfg.shadowBox; c.left = -s; c.right = s; c.top = s; c.bottom = -s; c.near = 0.5; c.far = 60; c.updateProjectionMatrix(); }
  E.weather = 'rain';
  const wxK = { off: { sun: 1, sky: 0, rain: 0 }, drizzle: { sun: 0.55, sky: 0.5, rain: 0.35 }, rain: { sun: 0.38, sky: 0.8, rain: 0.7 }, storm: { sun: 0.22, sky: 1, rain: 1 } };
  let flashV = 0;
  E.flash = function (s) { flashV = Math.max(flashV, 0.5 + 0.5 * (s || 1)); };
  E.setMood = function (name, instant) {
    if (!cfg.moods[name]) return; E.moodName = name; E.mood = cfg.moods[name];
    for (const b of document.querySelectorAll('[data-mood]')) b.setAttribute('aria-pressed', b.dataset.mood === name);
    if (instant) moodSnap = true;
    if (E.amb && E.amb.started && E.amb.setTime && E.mood.time) E.amb.setTime(E.mood.time);
    if (E.onMood) E.onMood(name, E.mood);
  };
  let moodSnap = true;
  E.setWeather = function (w) {
    E.weather = w; for (const b of document.querySelectorAll('[data-wx]')) b.setAttribute('aria-pressed', b.dataset.wx === w);
    applySound(); if (E.onWeather) E.onWeather(w);
  };
  const tmpC = new T.Color(); let envK = 1, envApplied = 1, glassLum = 1;
  function updateMood(dt) {
    const m = E.mood; if (!m) return; const k = wxK[E.weather], rate = moodSnap ? 1000 : 1.6; moodSnap = false;
    const g = new T.Color(m.skyGrey || 0x6b7480);
    const t0 = tmpC.set(m.sky0).lerp(g, k.sky * 0.7), t1 = new T.Color(m.sky1).lerp(g, k.sky * 0.75);
    const a = 1 - Math.exp(-rate * dt);
    cur.sky0.lerp(t0, a); cur.sky1.lerp(t1, a);
    cur.sun.lerp(tmpC.set(m.sun), a); cur.sunI = lerp(cur.sunI, m.sunI * k.sun + flashV * 3, a);
    cur.hemi0.lerp(tmpC.set(m.hemi[0]), a); cur.hemi1.lerp(tmpC.set(m.hemi[1]), a); cur.hemiI = lerp(cur.hemiI, m.hemi[2] * (0.75 + 0.25 * k.sun) + flashV * 0.5, a);
    cur.exp = lerp(cur.exp || 1, m.exp, a); cur.fog.lerp(tmpC.set(m.fog), a); cur.fogD = lerp(cur.fogD, m.fogD, a);
    sun.color.copy(cur.sun); sun.intensity = cur.sunI; sun.position.set(...(m.sunPos || [-8, 12, -4])).add(sun.target.position);
    hemi.color.copy(cur.hemi0); hemi.groundColor.copy(cur.hemi1); hemi.intensity = cur.hemiI;
    renderer.toneMappingExposure = cur.exp; scene.fog.color.copy(cur.fog); scene.fog.density = cur.fogD;
    glassLum = lerp(glassLum, m.glass !== undefined ? m.glass : 1, a);
    envK = lerp(envK, m.env !== undefined ? m.env : 1, a);
    if (Math.abs(envK - envApplied) > 0.01) { envApplied = envK; scene.traverse(o => { const mt = o.material; if (mt && mt.isMeshStandardMaterial) { if (mt.userData.env0 === undefined) mt.userData.env0 = mt.envMapIntensity; mt.envMapIntensity = mt.userData.env0 * envK; } }); }
    for (const k2 in (m.lamps || {})) cur.lamps[k2] = lerp(cur.lamps[k2] === undefined ? m.lamps[k2] : cur.lamps[k2], m.lamps[k2], a);
    if (E.skyU) { E.skyU.top.value.copy(cur.sky0); E.skyU.hor.value.copy(cur.sky1); E.skyU.flash.value = flashV; E.skyU.cloud.value = 0.3 + k.sky * 0.7; }
  }
  E.cur = cur;

  // ------------------------------------------------------------ the sky and the rain beyond the glass
  const skyU = { top: { value: new T.Color(0x203040) }, hor: { value: new T.Color(0x889aa8) }, flash: { value: 0 }, cloud: { value: 0.6 }, time: { value: 0 } };
  E.skyU = skyU;
  const sky = new T.Mesh(new T.SphereGeometry(100, 32, 16), new T.ShaderMaterial({
    side: T.BackSide, depthWrite: false, fog: false, uniforms: skyU,
    vertexShader: 'varying vec3 vD; void main(){ vD=normalize(position); gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
    fragmentShader: `varying vec3 vD; uniform vec3 top,hor; uniform float flash,cloud,time;
      float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
      float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
      float fbm(vec2 p){float a=.5,s=0.;for(int i=0;i<5;i++){s+=a*n(p);p*=2.03;a*=.5;}return s;}
      void main(){ float e=clamp(vD.y,-0.1,1.); vec3 c=mix(hor,top,pow(max(e,0.),.55));
        vec2 uv=vD.xz/(vD.y+.35)*1.4+vec2(time*.01,0.); float cl=smoothstep(.35,.85,fbm(uv)); c=mix(c,mix(hor,vec3(.75,.78,.82),.3)*(.55+.45*e),cl*cloud*.6);
        c+=vec3(.55,.62,.8)*flash*(.4+.6*e); gl_FragColor=vec4(c,1.); }`
  }));
  sky.renderOrder = -10; scene.add(sky); E.skyMesh = sky;

  // rain streaks beyond the glass: one field of lines that fall on the GPU
  const rainFields = [];
  E.rainField = function (x0, x1, y0, y1, z0, z1, count) {
    const n = count || 1400, pos = new Float32Array(n * 6), seed = new Float32Array(n * 2);
    for (let i = 0; i < n; i++) {
      const x = rr(x0, x1), y = rr(0, 1), z = rr(z0, z1), len = rr(0.35, 0.7);
      pos.set([x, y, z, x, y - len / (y1 - y0), z], i * 6); seed[i * 2] = seed[i * 2 + 1] = rnd();
    }
    const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(pos, 3)); g.setAttribute('seed', new T.BufferAttribute(seed, 1));
    const mat = new T.ShaderMaterial({ transparent: true, depthWrite: false, fog: false, uniforms: { time: { value: 0 }, amt: { value: 0.7 }, y0: { value: y0 }, y1: { value: y1 }, light: { value: new T.Color(0xaabbcc) } },
      vertexShader: `uniform float time,y0,y1; attribute float seed; varying float vA; void main(){ float sp=14.+seed*8.; float y=fract(position.y-time*sp/(y1-y0)*0.9+seed);
        float yy=y0+ (y)*(y1-y0); float tail=(position.y-floor(position.y)); vec3 p=vec3(position.x,yy,position.z); p.x+=(y-.5)*.9; vA=0.35; gl_Position=projectionMatrix*modelViewMatrix*vec4(p,1.); }`,
      fragmentShader: 'uniform float amt; uniform vec3 light; varying float vA; void main(){ gl_FragColor=vec4(light,vA*amt); }' });
    const l = new T.LineSegments(g, mat); l.frustumCulled = false; l.renderOrder = 5; scene.add(l); rainFields.push(l); return l;
  };
  // rainy glass: droplets and trails over a window pane
  const glassMats = [];
  E.glass = function (w, h, x, y, z, ry, o) {
    o = o || {};
    const m = new T.ShaderMaterial({ transparent: true, depthWrite: false, fog: false,
      uniforms: { time: { value: 0 }, rain: { value: 0.7 }, aspect: { value: w / h }, tint: { value: new T.Color(o.tint || 0xbfd4dc) }, steam: { value: 0 }, flash: { value: 0 }, lum: { value: 1 } },
      vertexShader: 'varying vec2 vUv; void main(){ vUv=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
      fragmentShader: `varying vec2 vUv; uniform float time,rain,aspect,steam,flash,lum; uniform vec3 tint;
        float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
        void main(){ float a=0.; vec2 uv=vUv; uv.x*=aspect;
          for(int i=0;i<3;i++){ float fi=float(i); vec2 g=uv*vec2(7.+fi*5.,2.4+fi*1.3); vec2 id=floor(g), f=fract(g); float r=h(id+fi*17.3);
            float sp=.05+.16*r; float y=fract(1.-time*sp*(.3+rain)+r*7.); float cx=.5+.3*(h(id+3.1)-.5);
            float d=length((f-vec2(cx,y))*vec2(1.,.5)); float drop=smoothstep(.1,.02,d)*step(.45,h(id+9.));
            float tr=smoothstep(.035,.0,abs(f.x-cx))*smoothstep(0.,.5,f.y-y+0.0)*step(f.y,y+.001)*smoothstep(.45,.0,y-f.y)*step(.6,h(id+5.))*.6;
            a+=drop+tr*0.5; }
          vec2 q=vUv*vec2(5.*aspect,5.); vec2 qi=floor(q), qf=fract(q); qf=qf*qf*(3.-2.*qf);
          float nz=mix(mix(h(qi),h(qi+vec2(1,0)),qf.x),mix(h(qi+vec2(0,1)),h(qi+vec2(1,1)),qf.x),qf.y);
          float fog=steam*(.3+.5*nz);
          gl_FragColor=vec4((mix(vec3(.9,.95,1.),tint,.4)+flash*.3)*lum, clamp(a*rain*.5+fog+.04,0.,.95)); }` });
    const p = new T.Mesh(new T.PlaneGeometry(w, h), m); p.position.set(x, y, z); p.rotation.y = ry || 0; p.renderOrder = 6; scene.add(p); glassMats.push(m); return p;
  };
  E.glassSteam = v => { for (const m of glassMats) m.uniforms.steam.value = v; };

  // soft light shafts from a window to the floor: two crossed additive strips that fade with the sun
  const shafts = [];
  E.shaft = function (x0, y0, z0, x1, y1, z1, w, col) {
    const a = new T.Vector3(x0, y0, z0), b = new T.Vector3(x1, y1, z1), L = a.distanceTo(b), dir = b.clone().sub(a).normalize();
    const m = new T.ShaderMaterial({ transparent: true, depthWrite: false, blending: T.AdditiveBlending, side: T.DoubleSide, fog: false, uniforms: { amt: { value: 0 }, col: { value: new T.Color(col || 0xfff0d0) } },
      vertexShader: 'varying vec2 vUv; void main(){ vUv=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
      fragmentShader: 'varying vec2 vUv; uniform float amt; uniform vec3 col; void main(){ float e=1.-abs(vUv.x-.5)*2.; float l=smoothstep(0.,.15,vUv.y)*smoothstep(1.,.5,vUv.y); gl_FragColor=vec4(col, amt*e*e*l); }' });
    for (let k = 0; k < 2; k++) { const p = new T.Mesh(new T.PlaneGeometry(w, L), m); const q = new T.Quaternion().setFromUnitVectors(new T.Vector3(0, 1, 0), dir); p.quaternion.copy(q); p.rotateY(k * Math.PI / 2); p.position.copy(a).add(b).multiplyScalar(0.5); p.renderOrder = 7; p.userData.noAO = true; scene.add(p); }
    shafts.push(m); return m;
  };

  // ------------------------------------------------------------ particles (steam, smoke, motes)
  const parts = [];
  E.particles = function (o) {
    const n = o.count || 60, pos = new Float32Array(n * 3), life = new Float32Array(n);
    for (let i = 0; i < n; i++) { life[i] = rnd(); }
    const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(pos, 3));
    const m = new T.PointsMaterial({ map: radialTex, color: o.color || 0xffffff, size: o.size || 0.9, sizeAttenuation: true, transparent: true, opacity: o.opacity !== undefined ? o.opacity : 0.18, depthWrite: false, blending: o.add ? T.AdditiveBlending : T.NormalBlending, fog: !o.add });
    const pts = new T.Points(g, m); pts.frustumCulled = false; scene.add(pts);
    const P2 = { pts, n, pos, life, o, m, amount: o.amount !== undefined ? o.amount : 1, base: m.opacity };
    parts.push(P2); stepPart(P2, 0, true); return P2;
  };
  function stepPart(p, dt, init) {
    const o = p.o, r = o.region;
    for (let i = 0; i < p.n; i++) {
      p.life[i] += dt * (o.speed || 0.12) * (0.6 + 0.8 * ((i * 37) % 10) / 10);
      if (p.life[i] >= 1 || init) { if (!init) p.life[i] -= 1; else p.life[i] = (i / p.n);
        p.pos[i * 3] = rr(r[0], r[1]); p.pos[i * 3 + 2] = rr(r[4], r[5]); p.pos[i * 3 + 1] = r[2]; p.seedX = p.seedX || []; p.seedX[i] = rr(-1, 1); }
      const l = p.life[i];
      p.pos[i * 3 + 1] = lerp(r[2], r[3], l);
      if (!init) { p.pos[i * 3] += Math.sin(E.time * 0.5 + i) * dt * (o.drift || 0.05); p.pos[i * 3 + 2] += Math.cos(E.time * 0.4 + i * 1.7) * dt * (o.drift || 0.05); }
    }
    p.pts.geometry.attributes.position.needsUpdate = true;
    p.m.opacity = p.base * p.amount * (o.fadeGlobal ? 1 : 1);
  }

  // ------------------------------------------------------------ environment light for reflections
  function makeEnv() {
    const es = new T.Scene(); const e = cfg.env || {};
    const c = document.createElement('canvas'); c.width = 512; c.height = 256; const g = c.getContext('2d');
    const gr = g.createLinearGradient(0, 0, 0, 256); gr.addColorStop(0, e.top || '#8a96a4'); gr.addColorStop(.5, e.mid || '#b8a58a'); gr.addColorStop(1, e.bot || '#3a2c20');
    g.fillStyle = gr; g.fillRect(0, 0, 512, 256);
    // bright windows and lamps so brass, glass and wet stone have something to reflect
    for (const w of (e.spots || [])) { g.fillStyle = w[4] || '#fff7e6'; g.fillRect(w[0], w[1], w[2], w[3]); }
    const t = new T.CanvasTexture(c); t.mapping = T.EquirectangularReflectionMapping; t.encoding = T.sRGBEncoding;
    es.background = t;
    const pm = new T.PMREMGenerator(renderer); const rt = pm.fromEquirectangular(t); scene.environment = rt.texture; pm.dispose();
  }

  // ------------------------------------------------------------ models
  let gltf = null;
  E.model = function (name, cb, o) {
    o = o || {};
    if (!T.GLTFLoader) { if (o.fallback) cb(o.fallback()); return; }
    gltf = gltf || new T.GLTFLoader();
    const done = obj => { obj.traverse(c => { if (c.isMesh) { c.castShadow = true; c.receiveShadow = true; if (c.material) c.material.envMapIntensity = 0.8; } }); cb(obj); };
    const fail = () => { loaded(); if (o.fallback) cb(o.fallback()); };
    pending++;
    const emb = window.WING_MODELS && window.WING_MODELS[name];
    if (emb) { const bin = atob(emb), buf = new Uint8Array(bin.length); for (let i = 0; i < bin.length; i++) buf[i] = bin.charCodeAt(i);
      gltf.parse(buf.buffer, '', gl => { loaded(); done(gl.scene); }, fail); }
    else gltf.load(base + (o.dir || 'props/polyhaven/') + name + '.glb', gl => { loaded(); done(gl.scene); }, undefined, fail);
  };

  // ------------------------------------------------------------ the room
  const setup = cfg.build(E) || {};
  if (cfg.focus) scene.add(sun.target), sun.target.position.set(cfg.focus[0], cfg.focus[1], cfg.focus[2]);
  makeEnv();
  // controls bar
  const ctl = $('ctl');
  const btns = [];
  btns.push(['w', 'drizzle', 'data-wx="drizzle"'], ['w', 'rain', 'data-wx="rain"'], ['w', 'storm', 'data-wx="storm"'], ['s']);
  for (const k in cfg.moods) btns.push(['m', cfg.moods[k].label || k, `data-mood="${k}"`]);
  btns.push(['s'], ['x', 'sound', 'id="snd" aria-pressed="true"']);
  if (cfg.extraControls) { btns.push(['s']); for (const c of cfg.extraControls) btns.push(['x', c.label, `id="${c.id}"`]); }
  btns.push(['s'], ['x', 'other rooms', 'id="rooms"']);
  ctl.innerHTML = btns.map(b => b[0] === 's' ? '<span>·</span>' : `<button type="button" ${b[2] || ''} ${b[0] === 'w' || b[0] === 'm' ? 'aria-pressed="false"' : ''}>${b[1]}</button>`).join('');
  ctl.addEventListener('click', ev => {
    const b = ev.target.closest('button'); if (!b) return;
    if (b.dataset.wx) E.setWeather(b.dataset.wx);
    else if (b.dataset.mood) E.setMood(b.dataset.mood);
    else if (b.id === 'snd') { soundOn = !soundOn; b.setAttribute('aria-pressed', soundOn); applySound(); }
    else if (b.id === 'rooms') E.go('../wing-kit/index.html');
    else if (cfg.extraControls) { const c = cfg.extraControls.find(c => c.id === b.id); if (c) c.fn(b); }
    b.blur();
  });
  E.go = function (url, stuck) {
    const no = () => E.note(stuck || 'The door will not budge. That part of the castle is not built yet.');
    if (window.Wrenhaven && Wrenhaven.embedded) {   // inside the game shell the shell swaps areas; a door it does not know is stuck
      if (!Wrenhaven.can(url)) return no();
      $('fade').classList.add('on'); setTimeout(() => { if (!Wrenhaven.go(url)) { $('fade').classList.remove('on'); no(); } }, 700); return;
    }
    fetch(url, { method: 'HEAD' }).then(r => { if (!r.ok) throw 0; $('fade').classList.add('on'); setTimeout(() => { location.href = url; }, 700); })
      .catch(() => E.note(stuck || 'The door will not budge. That part of the castle is not built yet.'));
  };
  E.setWeather(Q.get('weather') || cfg.weather || 'rain');
  E.setMood(Q.get('mood') && cfg.moods[Q.get('mood')] ? Q.get('mood') : Object.keys(cfg.moods)[0], true);
  if (Q.get('at')) { const a = Q.get('at').split(',').map(Number); P.x = a[0]; P.z = a[1]; if (a[2] !== undefined) P.yaw = a[2]; if (a[3] !== undefined) P.pitch = a[3]; }
  updateFound();

  // ------------------------------------------------------------ enter
  const enter = $('enter');
  function ready() {
    if (pending > 0) { setTimeout(ready, 200); return; }
    enter.disabled = false;
    if (Q.get('go') !== null) go();
  }
  setTimeout(() => { if (enter.disabled) enter.disabled = false; }, 7000);
  function go() {
    if (entered) return; entered = true; $('veil').classList.add('gone'); ctl.hidden = false; $('where').hidden = false;
    $('dot').hidden = !matchMedia('(pointer:fine)').matches;
    E.startSound();
  }
  enter.addEventListener('click', go);
  ready();

  // ------------------------------------------------------------ the loop
  const clock = new T.Clock(); const fv = new T.Vector3();
  const hint = $('hint'); let lastHint = '';
  function frame() {
    requestAnimationFrame(frame);
    const dt = Math.min(clock.getDelta(), 0.05); E.time += dt;
    // movement
    if (entered && !overlayOpen) {
      let f = (keys.KeyW || keys.ArrowUp ? 1 : 0) - (keys.KeyS || keys.ArrowDown ? 1 : 0), s = (keys.KeyD || keys.ArrowRight ? 1 : 0) - (keys.KeyA || keys.ArrowLeft ? 1 : 0);
      if (joy) { f += -joy.dy; s += joy.dx; }
      if (keys.KeyQ) P.yaw += dt * 1.6; if (keys.ArrowLeft && !keys.KeyA) P.yaw += 0; 
      const len = Math.hypot(f, s); if (len > 1) { f /= len; s /= len; }
      const sp = (keys.ShiftLeft || keys.ShiftRight ? 3.4 : 1.9) * (E.slow ? E.slow() : 1);
      const tx = (-Math.sin(P.yaw) * f + Math.cos(P.yaw) * s) * sp, tz = (-Math.cos(P.yaw) * f - Math.sin(P.yaw) * s) * sp;
      P.vx = ease(P.vx, tx, 10, dt); P.vz = ease(P.vz, tz, 10, dt);
      P.x += P.vx * dt; P.z += P.vz * dt; resolve();
      const spd = Math.hypot(P.vx, P.vz); P.bob += spd * dt * 3.2;
      if (E.amb && E.amb.started && E.amb.walk) { E.amb.walk(spd * dt, { running: !!(keys.ShiftLeft || keys.ShiftRight) }); } else { P.step += spd * dt; } if (!(E.amb && E.amb.walk) && P.step > 1.15) { P.step = 0; E.sfx(cfg.stepSound || 'foley/footstep_rug_', { variants: 4, volume: 0.18 }); }
    }
    const gy = E.ground(P.x, P.z); P.y = ease(P.y, gy, 9, dt);
    camera.position.set(P.x, P.y + P.eye + Math.sin(P.bob) * 0.012 * Math.min(1, Math.hypot(P.vx, P.vz)), P.z);
    camera.rotation.order = 'YXZ'; camera.rotation.y = P.yaw; camera.rotation.x = P.pitch; camera.rotation.z = 0;
    // tweens
    for (let i = tweens.length - 1; i >= 0; i--) {
      const tw = tweens[i]; tw.t += dt; const k = clamp(tw.t / tw.dur, 0, 1); tw.fn(tw.e(k));
      if (k >= 1) { tweens.splice(i, 1); if (tw.done) tw.done(); }
    }
    for (const h of hooks.slice()) h(dt, E.time);
    // flash decay
    flashV = Math.max(0, flashV - dt * 2.2); $('flash').style.opacity = (flashV * 0.2).toFixed(3);
    updateMood(dt);
    // lamps
    const lk = cur.lamps;
    for (const l of lamps) {
      const gk = lk[l.group] === undefined ? 1 : lk[l.group];
      const fl = 1 + l.flicker * (Math.sin(E.time * 11 + l.phase) * 0.4 + Math.sin(E.time * 23.7 + l.phase * 2) * 0.35 + Math.sin(E.time * 4.1 + l.phase) * 0.25);
      const v = gk * l.user; l.cur = ease(l.cur === undefined ? v : l.cur, v, 5, dt);
      l.light.intensity = l.base * l.cur * fl; l.light.visible = l.cur > 0.01;
      if (l.spr) { l.spr.visible = l.cur > 0.04; l.spr.material.opacity = 0.75 * l.cur * l.glowBase; const sc = l.sprBase * (0.9 + 0.2 * fl); l.spr.scale.set(sc, sc, 1); }
      if (l.flame) { l.flame.visible = l.cur > 0.05; l.flame.scale.set(1 * fl, 2.2 * fl, 1); }
    }
    // weather uniforms
    const k = wxK[E.weather];
    skyU.time.value = E.time;
    for (const rf of rainFields) { rf.material.uniforms.time.value = E.time; rf.material.uniforms.amt.value = ease(rf.material.uniforms.amt.value, k.rain, 2, dt); rf.visible = rf.material.uniforms.amt.value > 0.02;
      const m = E.mood; if (m) rf.material.uniforms.light.value.setHex(m.rainColor || 0xaabbcc); }
    for (const gm of glassMats) { gm.uniforms.time.value = E.time; gm.uniforms.rain.value = ease(gm.uniforms.rain.value, k.rain, 2, dt); gm.uniforms.flash.value = flashV; gm.uniforms.lum.value = glassLum; }
    const shaftA = clamp(cur.sunI / 3.2, 0, 1) * (E.weather === 'storm' ? 0.55 : 1) * 0.16; for (const m of shafts) m.uniforms.amt.value = shaftA;
    for (const p of parts) stepPart(p, dt, false);
    if (setup.update) setup.update(dt, E.time);
    // lightning in storms when the sound module isn't doing it
    if (E.weather === 'storm' && !(E.amb && E.amb.started)) { E._lt = (E._lt === undefined ? rr(8, 18) : E._lt) - dt; if (E._lt < 0) { E._lt = rr(14, 30); E.flash(1); } }
    else if (E.weather !== 'storm') E._lt = undefined;
    // interaction hint
    if (entered && !overlayOpen) {
      target = aimed();
      const txt = target ? (typeof target.label === 'function' ? target.label() : target.label) : '';
      if (txt !== lastHint) { lastHint = txt; hint.innerHTML = txt ? `<b>E</b>${txt}` : ''; }
      hint.classList.toggle('on', !!target);
    }
    if (E.windowDist && E.amb && E.amb.started) E.amb.setWindowDistance(E.windowDist(P.x, P.z));
    renderer.render(scene, camera);
  }
  frame();
  E.ready = true;
}

// ---------------------------------------------------------------- shared helpers that need no scene
// plan-coordinate wall builder, defined on E by Wing.walls after boot (kept here so rooms stay short)
Wing.wallGeometry = function (len, h, holes, arc) {
  const s = new T.Shape(); s.moveTo(0, 0); s.lineTo(len, 0); s.lineTo(len, h);
  if (arc) { const R = (len * len / 4 + arc * arc) / (2 * arc), cy = h + arc - R, a0 = Math.atan2(h - cy, len / 2); s.absarc(len / 2, cy, R, a0, Math.PI - a0, false); } else s.lineTo(0, h);
  s.lineTo(0, 0);
  for (const o of holes || []) {
    const p = new T.Path(), x0 = o.at, x1 = o.at + o.w, y0 = o.y0 || 0, y1 = o.y1;
    if (o.arch) {
      const r = o.w / 2, ys = y1 - r;
      p.moveTo(x0, y0); p.lineTo(x1, y0); p.lineTo(x1, ys); p.absarc(x0 + r, ys, r, 0, Math.PI, false); p.lineTo(x0, y0);
    } else { p.moveTo(x0, y0); p.lineTo(x1, y0); p.lineTo(x1, y1); p.lineTo(x0, y1); p.lineTo(x0, y0); }
    s.holes.push(p);
  }
  return s;
};
})();
