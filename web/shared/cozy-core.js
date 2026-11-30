/* Cozy room kit: the small engine under the Study, Elenwë's room and the Kitchen.
 *
 * Classic script (works from disk). Needs three.js r128 loaded first and, for textures, cozy-assets.js.
 * Gives each room page: renderer, walk controls (WASD + drag, touch sticks), collision, "use" targets,
 * tweens, wall-with-openings builder, window views with rain, lights that flicker, notes/pages UI,
 * sound (the shared Ambience module when served over http, plain audio otherwise) and stuck doors.
 * Rooms live in their own files and only describe what is in them.
 */
(function () {
'use strict';
const T = window.THREE;
const $q = new URLSearchParams(location.search);
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const lerp = (a, b, t) => a + (b - a) * t;
const ease = (cur, target, rate, dt) => cur + (target - cur) * (1 - Math.exp(-rate * dt));
const easeIO = t => t < .5 ? 2 * t * t : 1 - Math.pow(-2 * t + 2, 2) / 2;
const easeOut = t => 1 - Math.pow(1 - t, 3);
let seed = 4242;
const rnd = () => { seed |= 0; seed = seed + 0x6D2B79F5 | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed);
  t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd();

const CSS = `
:root{color-scheme:dark;--night:#0b0d12;--ink:#2a1d14;--paper:#e9dcc0;--paper-edge:#c9b48a;--candle:#f2b765;--mist:#c9d3d6;
--serif:"Iowan Old Style","Palatino Linotype",Palatino,"Book Antiqua",Georgia,serif;--hand:"Segoe Script","Bradley Hand","Snell Roundhand","Apple Chancery",cursive}
[hidden]{display:none!important}
html,body{height:100%}
body{margin:0;background:var(--night);color:var(--mist);font-family:var(--serif);overflow:hidden;-webkit-user-select:none;user-select:none;touch-action:none}
#view{position:fixed;inset:0;width:100%;height:100%;display:block}
#shade{position:fixed;inset:0;pointer-events:none;background:radial-gradient(ellipse at 50% 55%,transparent 45%,rgba(4,5,8,.55) 100%)}
#fade{position:fixed;inset:0;background:var(--night);opacity:0;pointer-events:none;transition:opacity .7s ease}
#fade.on{opacity:1}
#veil{position:fixed;inset:0;display:flex;flex-direction:column;align-items:flex-start;justify-content:flex-end;gap:14px;padding-block:8vh;
padding-left:max(7vw,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px));background:linear-gradient(180deg,rgba(11,13,18,.3),rgba(11,13,18,.88));transition:opacity 1.2s ease;z-index:5;touch-action:auto}
#veil.gone{opacity:0;pointer-events:none}
#veil h1{margin:0;font-weight:400;font-size:clamp(34px,6vw,68px);letter-spacing:.01em;color:#efe6d2;text-wrap:balance;font-family:"CozyFell",var(--serif)}
#veil p{margin:0;max-width:46ch;font-size:16px;line-height:1.55;color:var(--mist)}
#veil .keys{font-size:14px;opacity:.8}
#enter{font:inherit;font-size:18px;color:var(--night);background:var(--candle);border:0;padding:12px 22px;border-radius:2px;cursor:pointer;margin-top:6px}
#enter:focus-visible,.ctl button:focus-visible,#hint:focus-visible{outline:2px solid var(--candle);outline-offset:3px}
#hint{position:fixed;left:50%;bottom:calc(9vh + env(safe-area-inset-bottom,0px));transform:translateX(-50%);font:italic 18px/1.3 var(--serif);color:#f3ead6;
text-shadow:0 1px 8px #000,0 0 2px #000;background:none;border:0;padding:8px 14px;opacity:0;transition:opacity .35s ease;cursor:pointer;white-space:nowrap;max-width:94vw;overflow:hidden;text-overflow:ellipsis;pointer-events:none}
#hint.on{opacity:1;pointer-events:auto}
#hint b{font-style:normal;font-weight:400;color:var(--candle);margin-right:.5em}
#note{position:fixed;right:max(16px,env(safe-area-inset-right,0px));top:calc(16px + env(safe-area-inset-top,0px));max-width:min(22em,calc(100vw - 32px));
font:17px/1.4 "CozyHand",var(--hand);color:#f3ead6;text-shadow:0 1px 6px #000;opacity:0;transform:translateY(-6px);transition:opacity .8s ease,transform .8s ease;pointer-events:none;text-align:right}
#note.on{opacity:1;transform:none}
#note small{display:block;font:italic 13px var(--serif);opacity:.7;margin-top:2px}
.ctl{position:fixed;left:max(16px,env(safe-area-inset-left,0px));bottom:calc(14px + env(safe-area-inset-bottom,0px));display:flex;flex-wrap:wrap;gap:4px 14px;font-size:13px;opacity:.6;transition:opacity .3s;max-width:calc(100vw - 32px)}
.ctl:hover,.ctl:focus-within{opacity:1}
.ctl button{font:inherit;color:var(--mist);background:none;border:0;padding:8px 2px;cursor:pointer;touch-action:manipulation}
.ctl button[aria-pressed="true"]{color:var(--candle)}
.ctl span{align-self:center;opacity:.5}
#where{position:fixed;left:max(16px,env(safe-area-inset-left,0px));top:calc(14px + env(safe-area-inset-top,0px));font:italic 14px var(--serif);color:var(--mist);opacity:.55;pointer-events:none}
#page{position:fixed;inset:0;display:flex;align-items:center;justify-content:center;padding-inline:max(16px,env(safe-area-inset-left,0px));background:rgba(6,7,10,.6);z-index:4;touch-action:auto}
#page article{max-width:30em;max-height:82vh;overflow:auto;padding:34px 38px;color:var(--ink);background:linear-gradient(170deg,var(--paper),var(--paper-edge));box-shadow:0 18px 60px rgba(0,0,0,.6);font:19px/1.6 "CozyHand",var(--hand);transform:rotate(-.6deg);-webkit-user-select:text;user-select:text}
#page article h2{font:400 26px "CozyFell",var(--serif);margin:0 0 .5em}
#page article p{margin:0 0 .9em}
#page article small{display:block;margin-top:1.2em;font:italic 13px var(--serif);opacity:.6}
#page .row{display:flex;gap:10px;margin-top:14px}
#page input{flex:1;font:19px "CozyHand",var(--hand);padding:8px 10px;background:rgba(255,255,255,.5);border:1px solid var(--paper-edge);color:var(--ink);-webkit-user-select:text;user-select:text;min-width:0}
#page button{font:16px var(--serif);padding:8px 14px;background:var(--ink);color:var(--paper);border:0;cursor:pointer}
#err{position:fixed;inset:auto 16px 16px;color:#ffb4a8;font:14px var(--serif);z-index:9}
#stickL,#stickR{position:fixed;bottom:12vh;width:96px;height:96px;border-radius:50%;border:1px solid rgba(255,255,255,.18);pointer-events:none;opacity:0;transition:opacity .2s}
#stickL{left:8vw}#stickR{right:8vw}
@media (max-width:520px){#page article{padding:24px 22px;font-size:17px}}
@media (prefers-reduced-motion:reduce){#fade,#veil,#hint,#note{transition:none}}
@font-face{font-family:"CozyFell";src:url("../../assets/fonts/IMFellEnglish-Regular.ttf")}
@font-face{font-family:"CozyHand";src:url("../../assets/fonts/Caveat-Variable.ttf");font-weight:400 700}
`;

function buildDom(cfg) {
  const st = document.createElement('style'); st.textContent = CSS; document.head.appendChild(st);
  document.title = cfg.title;
  document.body.insertAdjacentHTML('beforeend', `
<canvas id="view" aria-label="${cfg.aria || cfg.title}"></canvas><div id="shade"></div><div id="fade"></div>
<div id="where" hidden></div><button id="hint" type="button" tabindex="-1"></button><div id="note" aria-live="polite"></div>
<div class="ctl" id="ctl" hidden></div><div id="stickL"></div><div id="stickR"></div>
<div id="page" hidden><article id="pageBody"></article></div>
<div id="veil"><h1>${cfg.title}</h1><p>${cfg.intro}</p>
<p class="keys">Walk with W A S D (Shift to hurry). Drag to look, or click to hold the mouse. E does whatever your hands would do; you can also click or tap the thing itself. 1 to 4 change the rain, M mutes. On a phone, drag the left side to walk and the right side to look; tap to use.</p>
<button id="enter" type="button">Come in</button></div><div id="err" hidden></div>`);
}

/* ---------------------------------------------------------------------------------------------- */
function create(cfg) {
  buildDom(cfg);
  const $ = id => document.getElementById(id);
  if (!T) { $('err').hidden = false; $('err').textContent = 'The 3D library did not load. Check your connection and reload.'; return null; }
  const A = { cfg, T, rnd, rr, clamp, lerp, easeIO, easeOut, uses: {}, state: {}, tickers: [], anims: [], solids: [], flick: [], glass: [], clock: 0 };
  const fast = +($q.get('fast') || 1);
  const touch = matchMedia('(pointer:coarse)').matches;
  A.touch = touch;

  /* ---------- renderer / scene ---------- */
  const canvas = $('view');
  const renderer = new T.WebGLRenderer({ canvas, antialias: !touch, powerPreference: 'high-performance', preserveDrawingBuffer: $q.has('shot') });
  renderer.setPixelRatio(Math.min(devicePixelRatio || 1, touch ? 1.5 : 2));
  renderer.outputEncoding = T.sRGBEncoding;
  renderer.toneMapping = T.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.0;
  const lowfx = $q.get('q') === 'low';
  renderer.shadowMap.enabled = !lowfx; renderer.shadowMap.type = T.PCFSoftShadowMap;
  const scene = new T.Scene(); scene.background = new T.Color(0x0b0d12);
  scene.fog = new T.FogExp2(0x1a1612, .02);
  const camera = new T.PerspectiveCamera(66, 1, .05, 80);
  scene.add(camera);
  Object.assign(A, { renderer, scene, camera, canvas, $ });

  function resize() { const w = innerWidth, h = innerHeight; renderer.setSize(w, h, false); camera.aspect = w / h;
    camera.fov = w / h < .8 ? 78 : 66; camera.updateProjectionMatrix(); }
  addEventListener('resize', resize); resize();

  /* ---------- materials ---------- */
  const texCache = {}, matCache = {};
  const loader = new T.TextureLoader();
  function tex(name, kind) {
    const key = name + ':' + kind; if (texCache[key]) return texCache[key];
    const set = window.COZY_TEX && window.COZY_TEX[name]; if (!set || !set[kind]) return null;
    const t = loader.load(set[kind]);
    t.wrapS = t.wrapT = T.RepeatWrapping; t.anisotropy = 4;
    if (kind === 'a') t.encoding = T.sRGBEncoding;
    return texCache[key] = t;
  }
  /* mat('walnut', {tile: 1.2, color: 0xffffff, rough: 1, metal: 0, emissive}) -> MeshStandardMaterial. tile = metres per texture repeat */
  function mat(spec, o) {
    o = o || {};
    if (spec && spec.isMaterial) return spec;
    const key = JSON.stringify([spec, o.tile, o.color, o.rough, o.metal, o.emissive, o.eI, o.side, o.opacity, o.nrm]);
    if (matCache[key]) return matCache[key];
    const m = new T.MeshStandardMaterial({ color: o.color !== undefined ? o.color : 0xffffff, roughness: o.rough !== undefined ? o.rough : .85,
      metalness: o.metal || 0, side: o.side || T.FrontSide, transparent: o.opacity !== undefined && o.opacity < 1, opacity: o.opacity !== undefined ? o.opacity : 1 });
    if (typeof spec === 'string') {
      const a = tex(spec, 'a');
      if (a) { m.map = a; m.userData.tile = o.tile || 1; const n = tex(spec, 'n'); if (n) { m.normalMap = n; m.normalScale = new T.Vector2(o.nrm || .8, o.nrm || .8); }
        const r = tex(spec, 'r'); if (r && o.rough === undefined) { m.roughnessMap = r; m.roughness = 1; } }
    } else if (typeof spec === 'number') m.color.setHex(spec);
    if (o.emissive !== undefined) { m.emissive = new T.Color(o.emissive); m.emissiveIntensity = o.eI !== undefined ? o.eI : 1; }
    m.userData.tile = o.tile || 1;
    return matCache[key] = m;
  }
  A.mat = mat;

  /* world-scale UVs on a box so a texture's repeat is in metres whatever the box's size */
  function scaleBoxUV(g, w, h, d, tile) {
    const uv = g.attributes.uv, dims = [[d, h], [d, h], [w, d], [w, d], [w, h], [w, h]];
    for (let f = 0; f < 6; f++) for (let i = 0; i < 4; i++) { const k = f * 4 + i; uv.setXY(k, uv.getX(k) * dims[f][0] / tile, uv.getY(k) * dims[f][1] / tile); }
    uv.needsUpdate = true;
  }
  function place(mesh, x, y, z, parent) { mesh.position.set(x, y, z); (parent || scene).add(mesh); mesh.castShadow = mesh.receiveShadow = true; return mesh; }
  /* box(w,h,d, material, x,y,z) -> y is the CENTRE; use bx() for floor-standing boxes */
  function box(w, h, d, m, x, y, z, parent) {
    m = mat(m); const g = new T.BoxGeometry(w, h, d); scaleBoxUV(g, w, h, d, m.userData.tile || 1);
    return place(new T.Mesh(g, m), x, y, z, parent);
  }
  /* bx: floor-standing box from y0 up; x,z = centre */
  function bx(w, h, d, m, x, y0, z, parent) { return box(w, h, d, m, x, y0 + h / 2, z, parent); }
  function cyl(rt, rb, h, m, x, y, z, seg, parent) {
    m = mat(m); const g = new T.CylinderGeometry(rt, rb, h, seg || 20);
    const u = g.attributes.uv, tile = m.userData.tile || 1; for (let i = 0; i < u.count; i++) u.setXY(i, u.getX(i) * (2 * Math.PI * Math.max(rt, rb)) / tile, u.getY(i) * h / tile);
    return place(new T.Mesh(g, m), x, y, z, parent);
  }
  function sph(r, m, x, y, z, parent, ws, hs) { return place(new T.Mesh(new T.SphereGeometry(r, ws || 18, hs || 14), mat(m)), x, y, z, parent); }
  function grp(x, y, z, parent) { const g = new T.Group(); g.position.set(x || 0, y || 0, z || 0); (parent || scene).add(g); return g; }
  /* a plane facing +z by default */
  function plane(w, h, m, x, y, z, ry, parent) { const g = new T.PlaneGeometry(w, h); const mesh = new T.Mesh(g, mat(m)); mesh.position.set(x, y, z); mesh.rotation.y = ry || 0; (parent || scene).add(mesh); return mesh; }
  /* proxy: an invisible box that can still be pointed at, for thin things like ladders and ropes */
  function proxy(w, h, d, x, y, z, parent) { const m = new T.Mesh(new T.BoxGeometry(w, h, d), new T.MeshBasicMaterial({ visible: false })); m.position.set(x, y, z); (parent || scene).add(m); return m; }
  Object.assign(A, { box, bx, cyl, sph, grp, plane, place, proxy });

  /* canvas textures for painted things (views, labels, art) */
  function canvasTex(w, h, draw, repeat) {
    const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d'), w, h);
    const t = new T.CanvasTexture(c); t.encoding = T.sRGBEncoding; t.anisotropy = 4;
    if (repeat) { t.wrapS = t.wrapT = T.RepeatWrapping; t.repeat.set(repeat[0], repeat[1]); } return t;
  }
  A.canvasTex = canvasTex;
  function label(text, w, h, bg, fg, font) {
    return canvasTex(256, Math.round(256 * h / w), (g, W, H) => { g.fillStyle = bg || '#e9dcc0'; g.fillRect(0, 0, W, H); g.fillStyle = fg || '#2a1d14';
      g.font = font || `${Math.round(H * .34)}px CozyHand, cursive`; g.textAlign = 'center'; g.textBaseline = 'middle';
      String(text).split('\n').forEach((ln, i, a) => g.fillText(ln, W / 2, H / 2 + (i - (a.length - 1) / 2) * H * .36)); });
  }
  A.label = label;

  /* ---------- walls with openings ----------
   * wall({ ax:'x'|'z', at: coordinate on the other axis, a, b: span along axis, h, t: thickness, mat, ops:[{at,w,y0,y1,name}] })
   * ax 'x' = runs along x at z = at. Door: y0=0. Window: y0>0. Everything not an opening becomes solid for walking. */
  function wall(o) {
    const ops = (o.ops || []).slice().sort((p, q) => p.at - q.at), t = o.t || .3, m = o.mat, parts = [];
    const along = (s, e, y0, y1) => { if (e - s < .001 || y1 - y0 < .001) return; parts.push([s, e, y0, y1]); };
    let cur = o.a;
    ops.forEach(op => { const s = op.at, e = op.at + op.w; along(cur, s, 0, o.h); if (!op.skip) { along(s, e, op.y1, o.h); if (op.y0 > 0) along(s, e, 0, op.y0); } cur = e; });
    along(cur, o.b, 0, o.h);
    const g = grp(0, 0, 0); g.name = 'wall';
    parts.forEach(([s, e, y0, y1]) => {
      const len = e - s, hh = y1 - y0, mid = (s + e) / 2;
      const mesh = o.ax === 'x' ? box(len, hh, t, m, mid, y0 + hh / 2, o.at, g) : box(t, hh, len, m, o.at, y0 + hh / 2, mid, g);
      mesh.userData.wall = true;
      if (y0 < 1.2) { // blocks walking when it reaches knee height
        if (o.ax === 'x') solid(s, o.at - t / 2, e, o.at + t / 2); else solid(o.at - t / 2, s, o.at + t / 2, e);
      }
    });
    return g;
  }
  function solid(x0, z0, x1, z1) { const r = { x0: Math.min(x0, x1), z0: Math.min(z0, z1), x1: Math.max(x0, x1), z1: Math.max(z0, z1), on: true }; A.solids.push(r); return r; }
  /* solid centred on a footprint (cx,cz,w,d) */
  function solidC(cx, cz, w, d) { return solid(cx - w / 2, cz - d / 2, cx + w / 2, cz + d / 2); }
  Object.assign(A, { wall, solid, solidC });


  /* archWindow({ax,at,t,h,mat, a,b, hole:{x0,x1,y0,ySpring,yTop}}): a wall piece from a to b with a pointed-arch (or round) hole */
  A.archWindow = function (o) {
    const sh = new T.Shape(); sh.moveTo(o.a, 0); sh.lineTo(o.b, 0); sh.lineTo(o.b, o.h); sh.lineTo(o.a, o.h); sh.closePath();
    const hl = o.hole, hp = new T.Path(), mx = (hl.x0 + hl.x1) / 2, rise = hl.yTop - hl.ySpring, hw = (hl.x1 - hl.x0) / 2;
    hp.moveTo(hl.x0, hl.y0); hp.lineTo(hl.x1, hl.y0); hp.lineTo(hl.x1, hl.ySpring);
    const N = 14; for (let i = 1; i <= N; i++) { const th = i / N * Math.PI; // from right to left over the top
      const px = mx + Math.cos(th) * hw, py = hl.ySpring + Math.pow(Math.sin(th), o.pointed ? .8 : 1) * rise; hp.lineTo(px, py); }
    hp.lineTo(hl.x0, hl.ySpring); hp.closePath(); sh.holes.push(hp);
    const g = new T.ExtrudeGeometry(sh, { depth: o.t, bevelEnabled: false, curveSegments: 8 });
    const m = mat(o.mat), tile = m.userData.tile || 1, uv = g.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) / tile, uv.getY(i) / tile);
    g.translate(0, 0, -o.t / 2);
    const mesh = new T.Mesh(g, m); mesh.castShadow = mesh.receiveShadow = true; mesh.userData.wall = true;
    if (o.ax === 'x') mesh.position.z = o.at; else { mesh.rotation.y = -Math.PI / 2; mesh.position.x = o.at; }
    scene.add(mesh);
    if (o.ax === 'x') solid(o.a, o.at - o.t / 2, o.b, o.at + o.t / 2); else solid(o.at - o.t / 2, o.a, o.at + o.t / 2, o.b);
    return mesh;
  };

  /* ---------- models (base64 .glb packed by scripts/bundle_cozy_assets.py) ---------- */
  const models = {};
  A.loadModels = function (names) {
    return new Promise(resolve => {
      if (!T.GLTFLoader || !window.COZY_MODELS) return resolve();
      const gl = new T.GLTFLoader(); let left = names.length; if (!left) return resolve();
      names.forEach(n => {
        const b64 = window.COZY_MODELS[n]; if (!b64) { if (!--left) resolve(); return; }
        const bin = atob(b64), u = new Uint8Array(bin.length); for (let i = 0; i < bin.length; i++) u[i] = bin.charCodeAt(i);
        gl.parse(u.buffer, '', gltf => { models[n] = gltf.scene; if (!--left) resolve(); }, () => { if (!--left) resolve(); });
      });
    });
  };
  /* mdl('kettle', {h:.25} or {w:..} or {s:..}, x,y,z, ry, parent): clone, scaled, standing on y with its footprint centred.
     Returns null (and nothing is drawn) if the model did not load, so rooms add a plain stand-in with `|| fallback`. */
  A.mdl = function (name, o, x, y, z, ry, parent) {
    const src = models[name]; if (!src) return null; o = o || {};
    const obj = src.clone(true), bb = new T.Box3().setFromObject(obj), sz = bb.getSize(new T.Vector3()), ctr = bb.getCenter(new T.Vector3());
    const s = o.s || (o.h ? o.h / sz.y : o.w ? o.w / sz.x : o.d ? o.d / sz.z : 1);
    const inner = new T.Group(); inner.add(obj); obj.position.set(-ctr.x, -bb.min.y, -ctr.z); inner.scale.setScalar(s);
    const g = new T.Group(); g.add(inner); g.position.set(x || 0, y || 0, z || 0); g.rotation.y = ry || 0; (parent || scene).add(g);
    obj.traverse(m => { if (m.isMesh) { m.castShadow = m.receiveShadow = true; if (o.tint !== undefined) { m.material = m.material.clone(); m.material.color.setHex(o.tint); }
      if (m.material && m.material.map) m.material.map.anisotropy = 4; } });
    g.userData.size = sz.clone().multiplyScalar(s); return g;
  };

  /* ---------- lights ---------- */
  function pt(color, I, dist, x, y, z, shadow, parent) {
    const l = new T.PointLight(color, I, dist, 2); l.position.set(x, y, z); (parent || scene).add(l);
    if (shadow && !lowfx && !touch) { l.castShadow = true; l.shadow.mapSize.set(512, 512); l.shadow.bias = -.0012; l.shadow.radius = 4; l.shadow.camera.near = .1; l.shadow.camera.far = dist; }
    return l;
  }
  function flicker(l, amp, speed) { A.flick.push({ l, base: l.intensity, amp: amp || .12, sp: speed || 9, ph: rnd() * 10 }); return l; }
  Object.assign(A, { pt, flicker });

  /* small helper: a candle-flame sprite-ish glow */
  const glowTex = canvasTex(64, 64, (g, w, h) => { const r = g.createRadialGradient(32, 32, 0, 32, 32, 32);
    r.addColorStop(0, 'rgba(255,240,200,1)'); r.addColorStop(.25, 'rgba(255,190,100,.55)'); r.addColorStop(1, 'rgba(255,150,60,0)'); g.fillStyle = r; g.fillRect(0, 0, 64, 64); });
  function glow(x, y, z, size, color, parent) {
    const s = new T.Sprite(new T.SpriteMaterial({ map: glowTex, color: color || 0xffc070, transparent: true, blending: T.AdditiveBlending, depthWrite: false, fog: false }));
    s.scale.set(size, size, 1); s.position.set(x, y, z); (parent || scene).add(s); return s;
  }
  A.glow = glow;

  /* ---------- environment for reflections (brass, copper, glass) ---------- */
  A.makeEnv = function (warm, cool) {
    const pm = new T.PMREMGenerator(renderer), es = new T.Scene();
    es.background = new T.Color(0x14110e);
    const lamp = (col, I, x, y, z, s) => { const m = new T.Mesh(new T.BoxGeometry(s, s, s), new T.MeshBasicMaterial({ color: new T.Color(col).multiplyScalar(I) })); m.position.set(x, y, z); es.add(m); };
    lamp(warm || 0xffb060, 9, 4, 1.5, -2, 1.6); lamp(cool || 0x9fb6d6, 5, -5, 3, 2, 2.4); lamp(0xffe0b0, 3, 0, 6, 0, 3); lamp(0x6a4a30, 1, 0, -4, 0, 8);
    scene.environment = pm.fromScene(es, .04).texture; pm.dispose();
  };

  /* envSet(v): reflection/ambient strength on every material, so night is dark and day is bright */
  let envNow = -1, envMats = null;
  A.envSet = function (v) {
    if (A.kit) { A.kit.envScale = v * 1.6; A.kit._applyEnv(); return; }
    if (Math.abs(v - envNow) < .008) return; envNow = v; envMats = new Set();
    scene.traverse(o => { if (o.isMesh && o.material) [].concat(o.material).forEach(m => envMats.add(m)); });
    envMats.forEach(m => { if ('envMapIntensity' in m) m.envMapIntensity = v; });
  };

  /* optional render kit (three 0.170 through cozy-boot.js, ?kit=hero|painterly) */
  if (window.__KIT) import('./render-kit.js').then(m => m.createKit({ renderer, scene, camera, preset: window.__KIT, quality: $q.get('q') === 'low' ? 'low' : 'auto' })).then(kit => {
    A.kit = kit; addEventListener('resize', () => kit.resize(innerWidth, innerHeight)); kit.resize(innerWidth, innerHeight);
    lightsScale(Math.PI); try { kit.bakeProbe(new T.Vector3(cfg.start.x, 1.4, cfg.start.z)); } catch (e) { console.warn('probe', e); } lightsScale(1 / Math.PI);
  }).catch(e => console.warn('render kit unavailable', e));

  /* ---------- tweens ---------- */
  function anim(dur, fn, done, ease_) { const a = { t: 0, dur: Math.max(.01, dur), fn, done, e: ease_ || easeIO }; A.anims.push(a); return a; }
  /* to(obj, {position:{x:..}, rotation:{y:..}, scale:{...}}, dur) */
  function to(obj, props, dur, done, ease_) {
    const from = {}; for (const k in props) { from[k] = {}; for (const p in props[k]) from[k][p] = obj[k][p]; }
    return anim(dur, e => { for (const k in props) for (const p in props[k]) obj[k][p] = lerp(from[k][p], props[k][p], e); }, done, ease_);
  }
  /* value tween with a getter/setter */
  function val(get, set, target, dur, done) { const s = get(); return anim(dur, e => set(lerp(s, target, e)), done); }
  Object.assign(A, { anim, to, val });

  /* ---------- use targets ---------- */
  /* use({id, obj: Object3D | [Object3D], label: () => string | string, verb:'open', act(), dist, on:()=>bool}) */
  function use(o) {
    const objs = [].concat(o.obj); o.dist = o.dist || 2.3; objs.forEach(ob => ob.traverse(m => { if (m.isMesh) { m.userData.use = o; } }));
    o.objs = objs; if (o.id) A.uses[o.id] = o; return o;
  }
  A.use = use;
  let hover = null;
  const ray = new T.Raycaster(), v2 = new T.Vector2();
  const useMeshes = () => { const out = []; Object.values(A.uses).forEach(u => { if (u.hidden && u.hidden()) return; u.objs.forEach(ob => ob.traverse(m => { if (m.isMesh && m.userData.use === u && m.visible) out.push(m); })); }); return out; };
  function pick(ndcx, ndcy, maxd) {
    v2.set(ndcx, ndcy); ray.setFromCamera(v2, camera);
    const hits = ray.intersectObjects(scene.children, true).filter(h => h.object.isMesh && !h.object.userData.noPick && h.object.visible);
    for (const h of hits) {
      if (h.object.userData.use) { const u = h.object.userData.use; if ((u.hidden && u.hidden()) || (u.through && u.through())) continue; if (h.distance <= (maxd || u.dist)) return u; return null; }
      if (h.object.userData.wall || h.object.userData.block) return null; // something solid in front
    }
    return null;
  }
  A.pick = pick;
  function labelOf(u) { return typeof u.label === 'function' ? u.label() : u.label; }
  function doUse(u) { if (!u || A.busy) return; try { u.act(); } catch (e) { console.error(e); } }
  A.useById = id => { const u = A.uses[id]; if (u) doUse(u); return !!u; };

  /* ---------- notes, pages, stuck doors ---------- */
  let noteT = 0;
  function note(t, sub) { const n = $('note'); n.innerHTML = t + (sub ? `<small>${sub}</small>` : ''); n.classList.add('on'); clearTimeout(noteT); noteT = setTimeout(() => n.classList.remove('on'), 5200); }
  A.note = note;
  let pageOpen = false;
  function page(html, o) {
    $('pageBody').innerHTML = html; $('page').hidden = false; pageOpen = true; if (document.pointerLockElement) document.exitPointerLock();
    const f = $('pageBody').querySelector('input'); if (f && !touch) setTimeout(() => f.focus(), 50);
    A.onPage && A.onPage(o);
  }
  function closePage() { if (!pageOpen) return; $('page').hidden = true; pageOpen = false; A.onPageClose && A.onPageClose(); }
  $('page').addEventListener('pointerdown', e => { if (e.target === $('page')) closePage(); });
  addEventListener('keydown', e => { if (pageOpen && (e.key === 'Escape')) closePage(); });
  Object.assign(A, { page, closePage });
  A.isPageOpen = () => pageOpen;

  const BUILT = ['/study/', '/elenwes-room/', '/kitchen/'];
  /* go(url, stuckMessage): navigates if the page exists, else says the door is stuck */
  A.go = async function (url, msg, fadeDelay) {
    if (window.Wrenhaven && Wrenhaven.embedded) {   // inside the game shell: the shell owns navigation, a door it does not know is "stuck"
      if (Wrenhaven.can(url)) { $('fade').classList.add('on'); A.busy = true; setTimeout(() => { if (!Wrenhaven.go(url)) { $('fade').classList.remove('on'); A.busy = false; } }, fadeDelay || 700); }
      else note(msg || 'The door sticks. Nobody has finished this part of the castle yet.', 'It is stuck for now.');
      return;
    }
    const ok = async () => { if (BUILT.some(b => url.includes(b))) return true; if (location.protocol === 'file:') return false;
      try { const r = await fetch(url.split('?')[0], { method: 'HEAD' }); return r.ok; } catch (e) { return false; } };
    if (await ok()) { $('fade').classList.add('on'); A.busy = true; setTimeout(() => { location.href = url; }, fadeDelay || 700); }
    else note(msg || 'The door sticks. Nobody has finished this part of the castle yet.', 'It is stuck for now.');
  };

  /* ---------- player ---------- */
  const P = { x: cfg.start.x, z: cfg.start.z, yaw: cfg.start.yaw || 0, pitch: 0, vx: 0, vz: 0, bob: 0, eye: 1.62 };
  A.P = P;
  const keys = {};
  const R = .26;
  function blocked(x, z) {
    const b = cfg.bounds; if (x < b[0] + R || x > b[2] - R || z < b[1] + R || z > b[3] - R) return true;
    for (const s of A.solids) { if (!s.on) continue; if (x > s.x0 - R && x < s.x1 + R && z > s.z0 - R && z < s.z1 + R) return true; }
    return false;
  }
  A.blocked = blocked;
  /* sitting: A.sit(x, z, yaw, { eye, pitch, stand: { x, z } }) puts you on a seat with a lowered eye; any walking key stands you up at `stand`. A.standUp() does it too. */
  A.seat = null;
  A.sit = (x, z, yaw, o) => { o = o || {}; A.seat = { eye: o.eye || 1.1, stand: o.stand || { x: P.x, z: P.z } }; P.x = x; P.z = z; P.yaw = yaw; P.pitch = o.pitch !== undefined ? o.pitch : -.2; P.vx = P.vz = 0; };
  A.standUp = () => { const s = A.seat; if (!s) return; A.seat = null; P.x = s.stand.x; P.z = s.stand.z; P.vx = P.vz = 0; };
  function walk(dt) {
    let fx = 0, fz = 0;
    if (A.seat) {
      if (keys.KeyW || keys.KeyS || keys.KeyA || keys.KeyD || keys.ArrowUp || keys.ArrowDown || Math.hypot(stick.x, stick.y) > .4) A.standUp();
      else { P.eye = ease(P.eye, A.seat.eye, 8, dt); if (keys.ArrowLeft) P.yaw += 1.6 * dt; if (keys.ArrowRight) P.yaw -= 1.6 * dt; camera.position.set(P.x, P.eye, P.z); camera.rotation.order = 'YXZ'; camera.rotation.y = P.yaw; camera.rotation.x = P.pitch; return; }
    }
    if (P.eye < 1.62) P.eye = Math.min(1.62, ease(P.eye, 1.62, 8, dt) + .002);
    if (keys.KeyW || keys.ArrowUp) fz -= 1; if (keys.KeyS || keys.ArrowDown) fz += 1; if (keys.KeyA) fx -= 1; if (keys.KeyD) fx += 1;
    fx += stick.x; fz += stick.y;
    const L = Math.hypot(fx, fz); if (L > 1) { fx /= L; fz /= L; }
    const sp = (keys.ShiftLeft || keys.ShiftRight ? 3.0 : 1.7) * (A.speedMul || 1);
    const sx = fx * Math.cos(P.yaw) + fz * Math.sin(P.yaw), sz = -fx * Math.sin(P.yaw) + fz * Math.cos(P.yaw);
    P.vx = ease(P.vx, sx * sp, 12, dt); P.vz = ease(P.vz, sz * sp, 12, dt);
    const nx = P.x + P.vx * dt, nz = P.z + P.vz * dt;
    if (!blocked(nx, P.z)) P.x = nx; else P.vx = 0;
    if (!blocked(P.x, nz)) P.z = nz; else P.vz = 0;
    const spd = Math.hypot(P.vx, P.vz); P.bob += spd * dt * 2.6;
    if (keys.ArrowLeft) P.yaw += 1.6 * dt; if (keys.ArrowRight) P.yaw -= 1.6 * dt;
    camera.position.set(P.x, P.eye + Math.sin(P.bob) * .012 * Math.min(1, spd), P.z);
    camera.rotation.order = 'YXZ'; camera.rotation.y = P.yaw; camera.rotation.x = P.pitch;
    A.walking = spd;
    if (A.soundscape && A.soundOn && spd > .05) A.soundscape.walk(spd * dt, { running: spd > 2.2 });
  }
  A.teleport = (x, z, yaw, pitch) => { P.x = x; P.z = z; if (yaw !== undefined) P.yaw = yaw; if (pitch !== undefined) P.pitch = pitch; P.vx = P.vz = 0; };

  /* ---------- input ---------- */
  const stick = { x: 0, y: 0 };
  let started = false;
  addEventListener('keydown', e => {
    if (pageOpen) { if (e.key === 'Escape') closePage(); return; }
    if (e.target && /INPUT|TEXTAREA/.test(e.target.tagName)) return;
    keys[e.code] = true;
    if (!started) return;
    if (e.code === 'KeyE' || e.code === 'Space') { e.preventDefault(); doUse(hover); }
    else if (e.code === 'KeyM') A.toggleSound && A.toggleSound();
    else if (/^Digit[1-4]$/.test(e.code)) A.setRain && A.setRain(['off', 'drizzle', 'steady', 'storm'][+e.code[5] - 1]);
    else if (A.onKey) A.onKey(e);
  });
  addEventListener('keyup', e => { keys[e.code] = false; });
  addEventListener('blur', () => { for (const k in keys) keys[k] = false; });

  const ptrs = new Map();
  canvas.addEventListener('contextmenu', e => e.preventDefault());
  canvas.addEventListener('pointerdown', e => {
    if (!started || pageOpen) return;
    try { canvas.setPointerCapture(e.pointerId); } catch (err) {}
    const left = e.pointerType === 'touch' && e.clientX < innerWidth * .45;
    ptrs.set(e.pointerId, { x: e.clientX, y: e.clientY, sx: e.clientX, sy: e.clientY, t: performance.now(), mode: left ? 'move' : 'look', moved: 0 });
    if (left) { const s = $('stickL'); s.style.opacity = '.6'; }
  });
  canvas.addEventListener('pointermove', e => {
    const p = ptrs.get(e.pointerId); if (!p) return;
    const dx = e.clientX - p.x, dy = e.clientY - p.y; p.x = e.clientX; p.y = e.clientY; p.moved += Math.abs(dx) + Math.abs(dy);
    if (p.mode === 'look') { const k = e.pointerType === 'touch' ? .0052 : .0042; P.yaw -= dx * k; P.pitch = clamp(P.pitch - dy * k, -1.25, 1.25); }
    else { const ox = e.clientX - p.sx, oy = e.clientY - p.sy, m = Math.hypot(ox, oy), cap = 60; const f = Math.min(1, m / cap);
      stick.x = m > 6 ? ox / m * f : 0; stick.y = m > 6 ? oy / m * f : 0; }
  });
  function endPtr(e) {
    const p = ptrs.get(e.pointerId); if (!p) return; ptrs.delete(e.pointerId);
    if (p.mode === 'move') { stick.x = stick.y = 0; $('stickL').style.opacity = '0'; }
    if (p.moved < 10 && performance.now() - p.t < 450) { // a tap or a click: use whatever was touched
      const u = pick(e.clientX / innerWidth * 2 - 1, -(e.clientY / innerHeight) * 2 + 1, 3.4); if (u) doUse(u); }
  }
  canvas.addEventListener('pointerup', endPtr); canvas.addEventListener('pointercancel', endPtr);
  $('hint').addEventListener('click', () => doUse(hover));

  /* ---------- controls bar ---------- */
  const ctlBtns = [];
  A.addControl = function (text, fn, pressed, group) {
    const c = $('ctl'); c.hidden = false;
    if (c.children.length && group === 'sep') c.insertAdjacentHTML('beforeend', '<span>·</span>');
    const b = document.createElement('button'); b.type = 'button'; b.textContent = text; if (pressed) b.setAttribute('aria-pressed', String(!!pressed()));
    b.addEventListener('click', () => { fn(); ctlBtns.forEach(x => x.refresh()); });
    c.appendChild(b); const rec = { b, refresh() { if (pressed) b.setAttribute('aria-pressed', String(!!pressed())); } }; ctlBtns.push(rec); return b;
  };
  A.sep = () => { const c = $('ctl'); c.insertAdjacentHTML('beforeend', '<span>·</span>'); };
  A.refreshCtl = () => ctlBtns.forEach(x => x.refresh());

  /* ---------- weather and look ---------- */
  A.rain = $q.get('rain') || 'steady';
  A.rainAmt = { off: 0, drizzle: .35, steady: .65, storm: 1 };
  A.setRain = function (lv) { A.rain = lv; A.ambience && A.ambience.setRain(lv); A.onRain && A.onRain(lv); A.refreshCtl(); };

  /* window with a painted view behind it, rain on the glass */
  function rainStreakTex() {
    return canvasTex(256, 512, (g, w, h) => { g.clearRect(0, 0, w, h); for (let i = 0; i < 70; i++) { const x = rnd() * w, y = rnd() * h, l = rr(18, 70);
      const gr = g.createLinearGradient(0, y, 0, y + l); gr.addColorStop(0, 'rgba(210,225,235,0)'); gr.addColorStop(.7, `rgba(210,225,235,${rr(.25, .6)})`); gr.addColorStop(1, 'rgba(255,255,255,.7)');
      g.strokeStyle = gr; g.lineWidth = rr(1, 2.4); g.beginPath(); g.moveTo(x, y); g.lineTo(x + rr(-2, 2), y + l); g.stroke(); }
      for (let i = 0; i < 90; i++) { g.fillStyle = `rgba(220,235,245,${rr(.1, .38)})`; g.beginPath(); g.arc(rnd() * w, rnd() * h, rr(1, 3), 0, 7); g.fill(); } }, [1, 1]);
  }
  /* glass(cx, cy, cz, w, h, ry): a pane at the opening with rain running down it. Returns the pane. */
  A.glass = function (cx, cy, cz, w, h, ry, parent) {
    const tx = rainStreakTex(); tx.wrapT = T.RepeatWrapping; tx.repeat.set(Math.max(1, w / .8), Math.max(1, h / 1.1));
    const m = new T.MeshBasicMaterial({ map: tx, transparent: true, opacity: 0, depthWrite: false, fog: false, side: T.DoubleSide });
    const p = new T.Mesh(new T.PlaneGeometry(w, h), m); p.position.set(cx, cy, cz); p.rotation.y = ry || 0; p.userData.noPick = true; (parent || scene).add(p);
    const rec = { p, tx, m }; A.glassList = A.glassList || []; A.glassList.push(rec); return p;
  };
  /* view: a big plane far outside the opening. draw(g,w,h,time) paints it; kept simple and static. */
  A.view = function (cx, cy, cz, w, h, ry, texture) {
    const m = new T.MeshBasicMaterial({ map: texture, fog: false, toneMapped: false, side: T.DoubleSide }); const p = new T.Mesh(new T.PlaneGeometry(w, h), m);
    p.position.set(cx, cy, cz); p.rotation.y = ry || 0; p.userData.noPick = true; scene.add(p); return p;
  };

  /* ---------- sound ---------- */
  A.soundOn = true;
  A.audioBase = (cfg.audioBase || '../../assets/audio/');
  const sfxCache = {};
  A.sfx = function (name, vol, variants) {
    if (!A.soundOn || !started) return null;
    try { const n = variants ? name + (1 + Math.floor(rnd() * variants)) : name;
      const a = new Audio(A.audioBase + n + '.ogg'); a.volume = clamp(vol === undefined ? .6 : vol, 0, 1); a.play().catch(() => {}); return a; } catch (e) { return null; }
  };
  const loops = {};
  A.loop = function (name, vol) {
    if (!loops[name]) { try { const a = new Audio(A.audioBase + name + '.ogg'); a.loop = true; a.volume = 0; loops[name] = { a, v: 0, t: 0 }; } catch (e) { return; } }
    loops[name].t = vol; return loops[name];
  };
  function tickLoops(dt) {
    for (const k in loops) { const l = loops[k]; const tgt = (A.soundOn && started && !A.ambience) ? l.t : 0; l.v = ease(l.v, tgt, 3, dt);
      try { l.a.volume = clamp(l.v, 0, 1); if (l.v > .01 && l.a.paused) l.a.play().catch(() => {}); else if (l.v <= .01 && !l.a.paused) l.a.pause(); } catch (e) {} }
  }
  async function startSound() {
    // the shared Ambience module is an ES module, so it only loads over http(s)
    if (location.protocol === 'file:') return;
    try {
      let amb;
      try { const m = await import('./soundscape.js'); amb = new m.Soundscape({ base: A.audioBase, volume: .75 }); await amb.start(); amb.goTo(cfg.soundRoom || 'study', { fade: 1 }); amb.setTime(cfg.soundTime || 'day'); A.soundscape = amb; }
      catch (e) { console.warn('soundscape unavailable, falling back to ambience', e); const mod = await import(cfg.ambienceUrl || '../shared/ambience.js'); amb = new mod.Ambience({ base: A.audioBase, volume: .75 }); await amb.start(); amb.setRoom(cfg.ambienceRoom || 'study'); }
      amb.setRain(A.rain);
      amb.onLightning = s => A.onLightning && A.onLightning(s);
      A.ambience = amb;
    } catch (e) { console.warn('ambience module unavailable, using plain loops', e); }
  }
  A.toggleSound = function () {
    A.soundOn = !A.soundOn;
    if (A.soundscape) A.soundscape.setVolumes({ master: A.soundOn ? 1 : 0 }); else if (A.ambience) A.ambience.master.gain.value = A.soundOn ? .75 : 0;
    note(A.soundOn ? 'Sound on' : 'Sound off'); A.refreshCtl();
  };

  /* ---------- main loop ---------- */
  let last = performance.now(); A.timeScale = fast;
  function frame(now) {
    requestAnimationFrame(frame);
    const dt = Math.min(.05, (now - last) / 1000) * 1; last = now; A.clock += dt;
    if (!pageOpen && started && !A.busy) walk(dt); else { camera.position.set(P.x, P.eye, P.z); camera.rotation.set(P.pitch, P.yaw, 0, 'YXZ'); }
    // tweens
    for (let i = A.anims.length - 1; i >= 0; i--) { const a = A.anims[i]; a.t += dt / a.dur; const k = Math.min(1, a.t); a.fn(a.e(k), dt); if (k >= 1) { A.anims.splice(i, 1); a.done && a.done(); } }
    A.tickers.forEach(f => f(dt, A.clock));
    A.flick.forEach(f => { const w = Math.sin(A.clock * f.sp + f.ph) * .5 + Math.sin(A.clock * f.sp * 2.3 + f.ph * 2) * .5; f.l.intensity = f.base * (f.scale === undefined ? 1 : f.scale) * (1 + w * f.amp); });
    (A.glassList || []).forEach(g => { const a = A.rainAmt[A.rain]; g.m.opacity = ease(g.m.opacity, a * (g.max || .85), 2, dt); g.tx.offset.y -= dt * (.25 + a * .9); });
    ['drizzle', 'steady', 'storm'].forEach(l => A.loop('rain/rain_window_' + l, A.rain === l ? (cfg.rainVol || .35) : 0));
    tickLoops(dt);
    // what is the player looking at?
    if (started && !pageOpen && !A.busy) { const u = pick(0, 0); if (u !== hover) { hover = u; } }
    else hover = null;
    const h = $('hint'); if (hover) { h.innerHTML = '<b>' + (touch ? 'tap' : 'E') + '</b>' + labelOf(hover); h.classList.add('on'); } else h.classList.remove('on');
    if (A.kit) { lightsScale(Math.PI); A.kit.render(); lightsScale(1 / Math.PI); } else renderer.render(scene, camera);
  }
  // 0.170 lights are physical: the old look needs every intensity times pi
  function lightsScale(k) { const pk = window.__KITPT || 6; scene.traverse(o => { if (o.isLight) o.intensity *= (o.isPointLight || o.isSpotLight) ? (k > 1 ? k * pk : k / pk) : k; }); }

  A.start = function () { requestAnimationFrame(frame); };
  $('enter').addEventListener('click', () => {
    started = true; A.started = true; $('veil').classList.add('gone'); $('where').hidden = false; $('where').textContent = cfg.where || cfg.title;
    startSound(); cfg.onEnter && cfg.onEnter();
    if (A.setRain) A.setRain(A.rain);
  });
  if ($q.has('skipintro')) setTimeout(() => $('enter').click(), 50);
  A.ui = { $ };
  return A;
}
window.Cozy = { create, clamp, lerp, rnd, rr };
})();
