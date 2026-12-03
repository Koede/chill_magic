/* Wrenhaven tower rooms: shared engine (Potion Lab, Greenhouse, Observatory).
 *
 * A classic script that needs three.js r128 loaded first. Each room page calls Kit.start({...}).
 * Controls (same as the bedroom and library): WASD / arrows to walk, drag to look, E or tap to use things.
 * Phone: left thumb is a joystick, right thumb drags to look, the round button uses what's in the crosshair.
 *
 * Coordinates: metres, room centre at (0,0), +x east, -z north, y up.
 * Blueprint compass angles (0 = north, 90 = east, clockwise) become  x = sin(a)*r,  z = -cos(a)*r.
 * Test hook: window.__room.use('label part'), .go(x,z,yawDeg,pitchDeg), .mood('id'), .list()
 */
(function () {
'use strict';
const T = THREE;
// three r128 treats hex colours as linear, which washes everything out under sRGB output; treat them as sRGB instead
if (+T.REVISION < 152) ['MeshStandardMaterial', 'MeshPhysicalMaterial'].forEach(n => { const O = T[n]; T[n] = class extends O { constructor(p) { super(p); if (p) { if (p.color !== undefined) this.color.convertSRGBToLinear(); if (p.emissive !== undefined) this.emissive.convertSRGBToLinear(); } } }; });
const D2R = Math.PI / 180;
const BASE = new URL('.', document.currentScript.src).href;
const ASSETS = new URL('../../assets/', BASE).href;
const SHARED = new URL('../shared/', BASE).href;

const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const lerp = (a, b, k) => a + (b - a) * k;
const ease = k => k < .5 ? 2 * k * k : 1 - Math.pow(-2 * k + 2, 2) / 2;
const rr = (a, b) => a + Math.random() * (b - a);
const polar = (a, r) => [Math.sin(a * D2R) * r, -Math.cos(a * D2R) * r];
// small seeded generator so stars, plants and drawers are the same every visit
function rng(seed) { let s = seed >>> 0; return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296); }

// ---------------------------------------------------------------- page chrome
const CSS = `
html,body{margin:0;height:100%;background:#0b0907;overflow:hidden;font-family:"EB Garamond",Georgia,serif;color:#f3e7cf;-webkit-user-select:none;user-select:none;touch-action:none}
canvas#view{position:fixed;inset:0;width:100%;height:100%;display:block;outline:none}
.hud{position:fixed;pointer-events:none;z-index:5}
#title{left:16px;top:12px;text-shadow:0 1px 6px #000}
#title b{display:block;font-size:20px;letter-spacing:.04em}
#title span{font-size:13px;opacity:.75}
#found{left:16px;top:56px;font-size:13px;opacity:.85;text-shadow:0 1px 4px #000}
#nav{right:12px;top:10px;pointer-events:auto;display:flex;gap:6px;flex-wrap:wrap;justify-content:flex-end;max-width:60vw}
.btn{pointer-events:auto;background:rgba(20,14,8,.62);border:1px solid rgba(240,214,160,.35);color:#f3e7cf;padding:7px 12px;border-radius:999px;font:inherit;font-size:14px;cursor:pointer;text-decoration:none;backdrop-filter:blur(4px)}
.btn:hover,.btn.on{background:rgba(120,78,30,.75);border-color:#f0d6a0}
#moods{left:12px;bottom:14px;display:flex;gap:6px;pointer-events:auto}
#cross{left:50%;top:50%;width:6px;height:6px;margin:-3px;border-radius:50%;background:rgba(255,240,210,.7);box-shadow:0 0 0 2px rgba(0,0,0,.35)}
#cross.on{background:#ffd27a;width:10px;height:10px;margin:-5px}
#prompt{left:50%;bottom:74px;transform:translateX(-50%);padding:8px 16px;border-radius:999px;background:rgba(20,14,8,.7);border:1px solid rgba(240,214,160,.4);font-size:17px;opacity:0;transition:opacity .15s;white-space:nowrap;max-width:92vw;overflow:hidden;text-overflow:ellipsis}
#prompt.on{opacity:1}
#toast{left:50%;top:18%;transform:translateX(-50%);width:min(560px,88vw);text-align:center;font-size:18px;line-height:1.35;padding:12px 18px;border-radius:14px;background:rgba(20,14,8,.78);border:1px solid rgba(240,214,160,.4);opacity:0;transition:opacity .35s}
#toast.on{opacity:1}
#toast.secret{border-color:#ffd27a;box-shadow:0 0 22px rgba(255,200,100,.45);color:#fff3cf}
#panel{position:fixed;inset:0;z-index:20;display:none;align-items:center;justify-content:center;background:rgba(5,3,1,.55)}
#panel.on{display:flex}
#panel .card{max-width:min(560px,90vw);max-height:80vh;overflow:auto;background:#2a1d10 url() ;background-image:linear-gradient(#34261a,#241810);border:1px solid #d9b877;border-radius:12px;padding:18px 24px;font-size:18px;line-height:1.45;box-shadow:0 10px 40px #000}
#panel h3{margin:0 0 8px;font-size:22px;color:#ffd9a0}
#panel small{opacity:.6}
#start{position:fixed;inset:0;z-index:30;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:10px;text-align:center;background:radial-gradient(#3b2a18cc,#0b0907f2);cursor:pointer;padding:20px}
#start h1{margin:0;font-size:34px;letter-spacing:.05em;font-weight:500}
#start p{margin:0;opacity:.8;max-width:30em}
#start .go{margin-top:10px;font-size:20px;padding:10px 26px}
#joy{position:fixed;left:26px;bottom:26px;width:120px;height:120px;border-radius:50%;border:2px solid rgba(255,240,210,.3);background:rgba(20,14,8,.25);z-index:6;display:none;pointer-events:none}
#joy i{position:absolute;left:40px;top:40px;width:40px;height:40px;border-radius:50%;background:rgba(255,240,210,.45)}
#use{position:fixed;right:26px;bottom:34px;width:76px;height:76px;border-radius:50%;z-index:6;display:none;font-size:18px;padding:0}
#fade{position:fixed;inset:0;background:#000;opacity:0;pointer-events:none;transition:opacity .6s;z-index:40}
#eye{position:fixed;inset:0;z-index:7;pointer-events:none;display:none;background:radial-gradient(circle at center,transparent 0,transparent 31vmin,#000 32vmin)}
#eye.on{display:block}
#eyeinfo{position:fixed;left:50%;bottom:22px;transform:translateX(-50%);z-index:8;display:none;text-align:center;font-size:18px;text-shadow:0 1px 6px #000}
@media (pointer:coarse){#joy{display:block}#use{display:block}#prompt{bottom:130px}#moods{bottom:205px;flex-wrap:wrap;max-width:60vw}}
`;

function dom(html, parent) { const d = document.createElement('div'); d.innerHTML = html; const e = d.firstElementChild; (parent || document.body).appendChild(e); return e; }

// ---------------------------------------------------------------- main
function start(cfg) {
  const st = document.createElement('style'); st.textContent = CSS; document.head.appendChild(st);
  const canvas = dom('<canvas id="view" tabindex="0"></canvas>');
  dom(`<div class="hud" id="title"><b>${cfg.title}</b><span>${cfg.where || ''}</span></div>`);
  const foundEl = dom('<div class="hud" id="found"></div>');
  const nav = dom('<div class="hud" id="nav"></div>');
  (window.Wrenhaven && Wrenhaven.embedded ? [] : cfg.nav || []).forEach(n => { const a = document.createElement('a'); a.className = 'btn'; a.href = n.href; a.textContent = n.label; nav.appendChild(a); });
  const moodBar = dom('<div class="hud" id="moods"></div>');
  const cross = dom('<div class="hud" id="cross"></div>');
  const promptEl = dom('<div class="hud" id="prompt"></div>');
  const toastEl = dom('<div class="hud" id="toast"></div>');
  const panel = dom('<div id="panel"><div class="card"></div></div>');
  const joy = dom('<div id="joy"><i></i></div>');
  const useBtn = dom('<button class="btn" id="use">Use</button>');
  const fade = dom('<div id="fade"></div>');
  const eye = dom('<div id="eye"></div>');
  const eyeInfo = dom('<div id="eyeinfo"></div>');
  const startEl = dom(`<div id="start"><h1>${cfg.title}</h1><p>${(cfg.intro || []).join(' ')}</p><p><small>WASD walk · drag to look · E or tap to use · ${cfg.moods ? 'keys 1-' + cfg.moods.length + ' change the mood' : ''}</small></p><button class="btn go">Step inside</button></div>`);

  // ---- renderer, scene, camera
  const renderer = new T.WebGLRenderer({ canvas, antialias: true, preserveDrawingBuffer: true });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
  renderer.outputEncoding = T.sRGBEncoding;
  renderer.toneMapping = T.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1;
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = T.PCFSoftShadowMap;
  const scene = new T.Scene();
  const camera = new T.PerspectiveCamera(70, 1, .05, 120);
  camera.rotation.order = 'YXZ';
  const EYE = 1.62;
  const maxAniso = renderer.capabilities.getMaxAnisotropy();

  // a warm studio-ish environment so metal and glass have something to reflect
  (function env() {
    const c = document.createElement('canvas'); c.width = 256; c.height = 128; const g = c.getContext('2d');
    const gr = g.createLinearGradient(0, 0, 0, 128); (cfg.env || ['#8aa0b8', '#cdb28a', '#4a3828']).forEach((col, i, a) => gr.addColorStop(i / (a.length - 1), col));
    g.fillStyle = gr; g.fillRect(0, 0, 256, 128);
    g.fillStyle = '#fff4d8'; g.fillRect(40, 30, 30, 18); g.fillRect(170, 22, 40, 12);
    const tex = new T.CanvasTexture(c); tex.mapping = T.EquirectangularReflectionMapping; tex.encoding = T.sRGBEncoding;
    const pm = new T.PMREMGenerator(renderer); scene.environment = pm.fromEquirectangular(tex).texture; pm.dispose();
  })();

  // ---- textures and materials (PBR sets from assets/textures; plain colour if a set is missing)
  const loader = new T.TextureLoader(); const texCache = {};
  function tex(url, srgb, repeat) {
    const key = url + '|' + repeat;
    if (texCache[key]) return texCache[key];
    const t = loader.load(url, undefined, undefined, () => {});
    t.wrapS = t.wrapT = T.RepeatWrapping; t.anisotropy = Math.min(8, maxAniso);
    if (repeat) t.repeat.set(repeat[0], repeat[1]);
    if (srgb) t.encoding = T.sRGBEncoding;
    return (texCache[key] = t);
  }
  /** mat('basalt_wall', {repeat:[u,v], color, rough, metal, normal, emissive}) */
  function mat(name, o) {
    o = o || {};
    const m = new T.MeshStandardMaterial({ color: o.color || '#fff', roughness: o.rough != null ? o.rough : .85, metalness: o.metal || 0, side: o.side || T.FrontSide }); m.envMapIntensity = o.envI != null ? o.envI : (o.metal > .5 ? 1 : .45);
    if (o.emissive) { m.emissive = new T.Color(o.emissive); if (+T.REVISION < 152) m.emissive.convertSRGBToLinear(); m.emissiveIntensity = o.ei != null ? o.ei : 1; }
    if (o.opacity != null) { m.transparent = true; m.opacity = o.opacity; if (o.depthWrite === false) m.depthWrite = false; }
    if (name) {
      const d = ASSETS + 'textures/' + name + '/', rp = o.repeat || [1, 1];
      m.map = tex(d + 'albedo.jpg', true, rp);
      m.normalMap = tex(d + 'normal.jpg', false, rp); m.normalScale.set(o.normal != null ? o.normal : .8, o.normal != null ? o.normal : .8);
      m.roughnessMap = tex(d + 'rough.jpg', false, rp);
      if (o.rough != null) m.roughness = o.rough; else m.roughness = 1;
    }
    return m;
  }
  const flat = (color, o) => mat(null, Object.assign({ color }, o || {}));

  // ---- audio (module loaded lazily; the room still works silently if anything fails)
  const ctx = { T, scene, camera, renderer, canvas, mat, flat, polar, D2R, rr, lerp, ease, clamp, rng, EYE, cfg,
    mood: null, amb: null, ix: [], colliders: [], anims: [], updaters: [], seen: new Set(), secrets: new Set() };
  let ambReady = null;
  function loadAmb() {
    if (ambReady) return ambReady;
    return (ambReady = import(SHARED + 'soundscape.js').then(M => {
      const a = new M.Soundscape({ base: ASSETS + 'audio/', volume: .85 }); ctx.amb = a;
      return a.start().then(() => { if (cfg.soundRoom) a.goTo(cfg.soundRoom, { fade: 1.5 }); cfg.audio && cfg.audio(a, ctx); applyAudioMood(); });
    }).catch(e => console.warn('[towers] no sound:', e.message)));
  }
  ctx.sfx = (name, o) => { try { ctx.amb && ctx.amb.started && ctx.amb.play(name, o || {}); } catch (e) {} };
  ctx.ui = name => { try { ctx.amb && ctx.amb.started && ctx.amb.ui && ctx.amb.ui(name); } catch (e) {} };
  ctx.voice = (name, o) => { try { ctx.amb && ctx.amb.started && ctx.amb.sfx && ctx.amb.sfx(name, o || {}); } catch (e) {} };
  function applyAudioMood() { const m = (cfg.moods || []).find(x => x.id === ctx.mood); if (ctx.amb && ctx.amb.started && m && m.audio) m.audio(ctx.amb, ctx); }

  // ---- ui helpers
  let toastTimer = 0;
  ctx.toast = (txt, secret) => { toastEl.textContent = txt; toastEl.className = 'hud on' + (secret ? ' secret' : ''); clearTimeout(toastTimer); toastTimer = setTimeout(() => toastEl.className = 'hud', secret ? 6000 : 3600); };
  ctx.secret = (id, txt) => { if (ctx.secrets.has(id)) return false; ctx.secrets.add(id); ctx.toast('✦ Secret found: ' + txt, true); updFound(); try { localStorage.setItem('wren-secrets-' + cfg.id, JSON.stringify([...ctx.secrets])); } catch (e) {} ctx.sfx('candle/wick_catch', { volume: .7 }); ctx.ui('secret'); return true; };
  function updFound() { foundEl.textContent = ctx.secrets.size ? '✦ ' + ctx.secrets.size + ' secret' + (ctx.secrets.size > 1 ? 's' : '') + ' found' : ''; }
  try { (JSON.parse(localStorage.getItem('wren-secrets-' + cfg.id) || '[]')).forEach(s => ctx.secrets.add(s)); updFound(); } catch (e) {}
  ctx.read = (title, html) => { panel.firstElementChild.innerHTML = '<h3>' + title + '</h3>' + html + '<p><small>E, Esc or tap to close</small></p>'; panel.classList.add('on'); ctx.ui('open'); };
  const closePanel = () => { if (panel.classList.contains('on')) ctx.ui('close'); panel.classList.remove('on'); };
  panel.addEventListener('pointerdown', e => { e.stopPropagation(); closePanel(); });
  ctx.go = href => { fade.style.opacity = 1; setTimeout(() => {
    // inside the game shell (web/game/) the shell swaps areas; if it does not take this door, say so rather than navigate the frame away
    try { if (window.Wrenhaven && window.Wrenhaven.go && window.Wrenhaven.go(new URL(href, location.href).href)) return; if (window.Wrenhaven && window.Wrenhaven.embedded) { fade.style.opacity = 0; ctx.stuck('The way is stuck. Not that way, not yet.'); return; } } catch (e) {}
    location.href = href; }, 650); };
  ctx.stuck = what => { ctx.toast(what || 'The door is stuck. Nothing gives, however hard you push.'); ctx.sfx('foley/door_creak_open', { volume: .3, rate: .6 }); };

  // ---- animation helpers: ctx.anim(seconds, k => ..., done)
  ctx.anim = (dur, fn, done) => { ctx.anims.push({ t: 0, dur, fn, done }); };
  ctx.tween = (obj, prop, to, dur, done) => { const from = obj[prop]; ctx.anim(dur, k => { obj[prop] = lerp(from, to, ease(k)); }, done); };

  // ---- interactables: ctx.interact(object3D, {label, fn, range})
  // A part with its own interaction keeps it when the thing it sits on is registered too (the herb jars on the brewing table).
  ctx.interact = (obj, o) => {
    const rec = Object.assign({ obj, range: 3.2 }, o); obj.userData.ixRoot = true;
    (function mark(c) { if (c !== obj && c.userData.ixRoot) return; c.userData.ixRec = rec; c.children.forEach(mark); })(obj);
    ctx.ix.push(rec); return rec;
  };
  ctx.collide = (x, z, r) => { const c = { x, z, r }; ctx.colliders.push(c); return c; };

  // ---- moods
  ctx.setMood = (id, quiet) => {
    const m = (cfg.moods || []).find(x => x.id === id) || (cfg.moods || [])[0]; if (!m) return;
    ctx.mood = m.id; if (!quiet) ctx.ui('click');
    [...moodBar.children].forEach(b => b.classList.toggle('on', b.dataset.id === m.id));
    cfg.onMood && cfg.onMood(m.id, ctx, quiet);
    applyAudioMood();
  };
  (cfg.moods || []).forEach((m, i) => { const b = document.createElement('button'); b.className = 'btn'; b.dataset.id = m.id; b.textContent = (i + 1) + ' · ' + m.label; b.onclick = () => ctx.setMood(m.id); moodBar.appendChild(b); });

  // ---- player
  const P = { x: 0, z: 0, yaw: 0, pitch: 0, vy: 0, eye: EYE, lock: null };
  ctx.player = P;
  const sp = cfg.spawn || { x: 0, z: 2, yaw: 180 };
  P.x = sp.x; P.z = sp.z; P.yaw = sp.yaw * D2R; P.pitch = (sp.pitch || 0) * D2R;
  const keys = {};
  addEventListener('keydown', e => {
    if (e.target && /input|textarea/i.test(e.target.tagName)) return;
    const k = e.key.toLowerCase(); keys[k] = true;
    if (['arrowup', 'arrowdown', 'arrowleft', 'arrowright', ' '].includes(k)) e.preventDefault();
    if (k === 'e' || k === 'enter') { if (panel.classList.contains('on')) closePanel(); else useTarget(); }
    if (k === 'escape') { closePanel(); cfg.onEscape && cfg.onEscape(ctx); }
    if (/^[1-9]$/.test(k) && cfg.moods && cfg.moods[+k - 1]) ctx.setMood(cfg.moods[+k - 1].id);
    cfg.onKey && cfg.onKey(k, true, ctx);
  });
  addEventListener('keyup', e => { const k = e.key.toLowerCase(); keys[k] = false; cfg.onKey && cfg.onKey(k, false, ctx); });
  ctx.keys = keys;

  // pointer: mouse drag looks; touch: left third is the joystick, the rest looks
  const ptr = new Map(); let joyId = null, joyV = { x: 0, y: 0 };
  canvas.addEventListener('pointerdown', e => {
    if (startEl.parentNode) return;
    canvas.setPointerCapture(e.pointerId);
    const isJoy = e.pointerType !== 'mouse' && e.clientX < innerWidth * .38 && e.clientY > innerHeight * .35;
    ptr.set(e.pointerId, { x: e.clientX, y: e.clientY, sx: e.clientX, sy: e.clientY, t: performance.now(), joy: isJoy });
    if (isJoy) { joyId = e.pointerId; }
  });
  canvas.addEventListener('pointermove', e => {
    const p = ptr.get(e.pointerId); if (!p) return;
    const dx = e.clientX - p.x, dy = e.clientY - p.y; p.x = e.clientX; p.y = e.clientY;
    if (p.joy) {
      const jx = clamp((e.clientX - 86) / 55, -1, 1), jy = clamp((e.clientY - (innerHeight - 86)) / 55, -1, 1);
      joyV.x = jx; joyV.y = jy; const i = joy.firstElementChild; i.style.transform = `translate(${jx * 34}px,${jy * 34}px)`;
    } else if (!P.lock || P.lock.look) {
      const s = e.pointerType === 'mouse' ? .0042 : .0058;
      P.yaw -= dx * s; P.pitch = clamp(P.pitch - dy * s, -1.45, 1.45);
      cfg.onLook && cfg.onLook(dx, dy, ctx);
    }
  });
  const up = e => {
    const p = ptr.get(e.pointerId); if (!p) return;
    ptr.delete(e.pointerId);
    if (p.joy) { joyId = null; joyV.x = joyV.y = 0; joy.firstElementChild.style.transform = ''; return; }
    if (Math.hypot(e.clientX - p.sx, e.clientY - p.sy) < 7 && performance.now() - p.t < 420) tapAt(e.clientX, e.clientY);
  };
  canvas.addEventListener('pointerup', up); canvas.addEventListener('pointercancel', up);
  useBtn.addEventListener('pointerdown', e => { e.stopPropagation(); useTarget(); });

  // ---- picking
  const ray = new T.Raycaster(); ray.far = 8; ray.params.Line.threshold = .02;   // three.js picks a line from a whole metre away: the terrarium's glass edges answered for everything near it
  function pickAt(nx, ny) {
    ray.setFromCamera({ x: nx, y: ny }, camera);
    const objs = ctx.ix.filter(r => r.obj.visible !== false && !r.off).map(r => r.obj);
    const hits = ray.intersectObjects(objs, true);
    for (const h of hits) {
      let o = h.object; if (!o.visible) continue;
      const rec = o.userData.ixRec; if (!rec || rec.off) continue;
      const d = h.distance; if (d <= rec.range) return rec;
      return null;
    }
    return null;
  }
  let target = null;
  function useTarget() { if (startEl.parentNode) return; if (cfg.beforeUse && cfg.beforeUse(ctx)) return; if (target) { target.fn(ctx, target); } }
  function tapAt(x, y) { if (panel.classList.contains('on')) return; const r = pickAt(x / innerWidth * 2 - 1, -(y / innerHeight) * 2 + 1); if (r) { r.fn(ctx, r); } }
  ctx.useNear = label => { const r = ctx.ix.find(r => (typeof r.label === 'function' ? r.label() : r.label).toLowerCase().includes(label.toLowerCase())); if (r) r.fn(ctx, r); return !!r; };

  // ---- helpers other rooms use
  ctx.softDot = (function () { const c = document.createElement('canvas'); c.width = c.height = 64; const g = c.getContext('2d'); const gr = g.createRadialGradient(32, 32, 0, 32, 32, 32); gr.addColorStop(0, 'rgba(255,255,255,1)'); gr.addColorStop(.4, 'rgba(255,255,255,.5)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.fillRect(0, 0, 64, 64); return new T.CanvasTexture(c); })();

  // ---- the world
  const key = new T.DirectionalLight('#ffe8c0', 0); scene.add(key);
  ctx.hemi = new T.HemisphereLight('#bcd0e8', '#6a4a30', .3); scene.add(ctx.hemi);
  ctx.keyLight = key;
  cfg.build(ctx);
  ctx.setMood((new URLSearchParams(location.search).get('mood')) || (cfg.moods && cfg.moods[0].id), true);

  // ---- resize
  function resize() { renderer.setSize(innerWidth, innerHeight, false); camera.aspect = innerWidth / innerHeight; camera.updateProjectionMatrix(); ctx.rk && ctx.rk.resize(innerWidth, innerHeight); }
  addEventListener('resize', resize); resize();

  // ---- start overlay: also unlocks sound
  const go = () => { if (!startEl.parentNode) return; startEl.remove(); loadAmb(); canvas.focus(); };
  startEl.addEventListener('click', go); startEl.addEventListener('touchend', e => { e.preventDefault(); go(); }, { passive: false });
  if (/[?&]nostart/.test(location.search)) startEl.remove();

  // ---- main loop
  const clock = new T.Clock(); let bob = 0, elapsed = 0;
  ctx.fov = 70; ctx.eyeMode = false;
  function frame() {
    const dt = Math.min(clock.getDelta(), .05); elapsed += dt; ctx.time = elapsed;
    // movement
    if (!panel.classList.contains('on') && !startEl.parentNode && !(P.lock && P.lock.still)) {
      let f = (keys['w'] || keys['arrowup'] ? 1 : 0) - (keys['s'] || keys['arrowdown'] ? 1 : 0) - joyV.y;
      let s = (keys['d'] ? 1 : 0) - (keys['a'] ? 1 : 0) + joyV.x;
      if (keys['arrowleft']) P.yaw += 1.8 * dt; if (keys['arrowright']) P.yaw -= 1.8 * dt;
      const len = Math.hypot(f, s); if (len > 1) { f /= len; s /= len; }
      if (len > .02) {
        const v = (keys['shift'] ? 3.6 : 2.0) * dt, sy = Math.sin(P.yaw), cy = Math.cos(P.yaw);
        let nx = P.x + (-sy * f + cy * s) * v, nz = P.z + (-cy * f - sy * s) * v;
        [nx, nz] = resolve(nx, nz); ctx.amb && ctx.amb.walk && ctx.amb.walk(Math.hypot(nx - P.x, nz - P.z), { running: !!keys['shift'] }); P.x = nx; P.z = nz; bob += dt * 7 * Math.min(1, len);
      }
    }
    P.yaw += 0;
    const sitDrop = P.lock && P.lock.eye != null ? P.lock.eye : EYE;
    P.eye = lerp(P.eye, sitDrop, Math.min(1, dt * 6));
    camera.position.set(P.x, P.eye + Math.sin(bob) * .012 + (cfg.floorY ? cfg.floorY(P.x, P.z, ctx) : 0), P.z);
    camera.rotation.set(P.pitch, P.yaw, 0);
    cfg.camera && cfg.camera(camera, ctx);
    if (camera.fov !== ctx.fov) { camera.fov = lerp(camera.fov, ctx.fov, Math.min(1, dt * 8)); if (Math.abs(camera.fov - ctx.fov) < .05) camera.fov = ctx.fov; camera.updateProjectionMatrix(); }
    // animation list
    for (let i = ctx.anims.length - 1; i >= 0; i--) { const a = ctx.anims[i]; a.t += dt; const k = Math.min(1, a.t / a.dur); a.fn(k); if (k >= 1) { ctx.anims.splice(i, 1); a.done && a.done(); } }
    cfg.update && cfg.update(dt, elapsed, ctx);
    // crosshair target
    target = panel.classList.contains('on') || startEl.parentNode ? null : pickAt(0, 0);
    if (target) { const l = typeof target.label === 'function' ? target.label() : target.label; promptEl.textContent = (matchMedia('(pointer:coarse)').matches ? '' : 'E · ') + l; promptEl.classList.add('on'); cross.classList.add('on'); }
    else { promptEl.classList.remove('on'); cross.classList.remove('on'); }
    if (ctx.rk) ctx.rk.render(); else renderer.render(scene, camera);
    requestAnimationFrame(frame);
  }
  function resolve(x, z) {
    const lim = (cfg.R || 4) - .45; const d = Math.hypot(x, z);
    if (d > lim) { x *= lim / d; z *= lim / d; }
    for (const c of ctx.colliders) {
      if (c.off) continue;
      const dx = x - c.x, dz = z - c.z, dd = Math.hypot(dx, dz), m = c.r + .28;
      if (dd < m && dd > 1e-4) { x = c.x + dx / dd * m; z = c.z + dz / dd * m; }
    }
    return [x, z];
  }
  frame();

  // ---- test hook
  ctx.eye = eye; ctx.eyeInfo = eyeInfo; ctx.closePanel = closePanel;
  window.__room = {
    ctx,
    use: l => ctx.useNear(l),
    go: (x, z, yawDeg, pitchDeg) => { P.x = x; P.z = z; if (yawDeg != null) P.yaw = yawDeg * D2R; if (pitchDeg != null) P.pitch = pitchDeg * D2R; },
    mood: id => ctx.setMood(id),
    list: () => ctx.ix.map(r => typeof r.label === 'function' ? r.label() : r.label),
    start: go
  };
  const q = new URLSearchParams(location.search);
  if (q.get('mood')) { try { window.__room.mood(q.get('mood')); } catch (e) {} }
  if (q.get('at')) { const a = q.get('at').split(',').map(Number); window.__room.go(a[0], a[1], a[2], a[3]); }
  return ctx;
}

// ---------------------------------------------------------------- geometry helpers
/** A curved wall strip around the room centre. radius r, from angle a0 to a1 (deg, compass), y0..y1. facing 'in' or 'out'. */
function curved(r, a0, a1, y0, y1, o) {
  o = o || {}; const n = Math.max(1, Math.ceil(Math.abs(a1 - a0) / (o.step || 6))), inward = o.facing !== 'out';
  const pos = [], uv = [], nor = [], idx = [], uS = o.uScale != null ? o.uScale : 1, vS = o.vScale != null ? o.vScale : 1;
  for (let i = 0; i <= n; i++) {
    const a = lerp(a0, a1, i / n), x = Math.sin(a * D2R), z = -Math.cos(a * D2R);
    for (let j = 0; j < 2; j++) {
      const y = j ? y1 : y0;
      pos.push(x * r, y, z * r); nor.push(inward ? -x : x, 0, inward ? -z : z);
      uv.push((a * D2R * r) * uS * (inward ? 1 : 1), y * vS);
    }
  }
  // wound so the front face is the side the normals point to (it had them the other way round: inner walls were culled)
  for (let i = 0; i < n; i++) { const b = i * 2; if (inward) idx.push(b, b + 2, b + 1, b + 1, b + 2, b + 3); else idx.push(b, b + 1, b + 2, b + 1, b + 3, b + 2); }
  const g = new T.BufferGeometry();
  g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new T.Float32BufferAttribute(nor, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(uv, 2));
  g.setIndex(idx); return g;
}

/** Full round wall (inside face + outside face) with openings [{a, w, sill, head}] where w is width in metres. */
function roundWall(R, H, thick, openings, mIn, mOut, uvScale) {
  const grp = new T.Group(); const full = [];
  const ops = (openings || []).map(o => { const half = Math.atan2(o.w / 2, R) / D2R; return Object.assign({ a0: o.a - half, a1: o.a + half }, o); }).sort((p, q) => p.a0 - q.a0);
  // split 0..360 into solid spans and opening spans
  let cur = 0; const spans = [];
  ops.forEach(o => { let a0 = (o.a0 + 360) % 360, a1 = a0 + (o.a1 - o.a0); spans.push(Object.assign({}, o, { a0, a1 })); });
  spans.sort((p, q) => p.a0 - q.a0);
  const add = (a0, a1, y0, y1) => {
    if (a1 - a0 < .01 || y1 - y0 < .01) return;
    const i = new T.Mesh(curved(R, a0, a1, y0, y1, { facing: 'in', uScale: uvScale || .5, vScale: uvScale || .5 }), mIn); i.receiveShadow = true; i.castShadow = false; grp.add(i);
    const o = new T.Mesh(curved(R + thick, a0, a1, y0, y1, { facing: 'out', uScale: uvScale || .5, vScale: uvScale || .5 }), mOut || mIn); o.castShadow = true; grp.add(o);
    // reveals (the thickness of the wall at each end)
  };
  let a = spans.length ? spans[0].a1 - 360 : 0; const start = a;
  if (!spans.length) { add(0, 359.99, 0, H); return grp; }
  let prev = spans[spans.length - 1].a1 - 360;
  for (let i = 0; i < spans.length; i++) {
    const s = spans[i];
    add(prev, s.a0, 0, H);
    add(s.a0, s.a1, 0, s.sill); add(s.a0, s.a1, s.head, H);
    // jambs: little quads so the opening has depth
    [s.a0, s.a1].forEach(ang => {
      const x = Math.sin(ang * D2R), z = -Math.cos(ang * D2R), g = new T.PlaneGeometry(thick, s.head - s.sill);
      const m = new T.Mesh(g, mIn); m.position.set(x * (R + thick / 2), (s.sill + s.head) / 2, z * (R + thick / 2)); m.rotation.y = -ang * D2R + (ang === s.a0 ? -Math.PI / 2 : Math.PI / 2) + Math.PI; grp.add(m);
    });
    prev = s.a1;
  }
  return grp;
}

/** floor disc */
function disc(R, y, m, segs) { const g = new T.CircleGeometry(R, segs || 64); g.rotateX(-Math.PI / 2); const me = new T.Mesh(g, m); me.position.y = y || 0; me.receiveShadow = true; return me; }

/** A canvas sign / label plane. */
function sign(text, o) {
  o = o || {}; const W = o.px || 256, H = o.py || 128, c = document.createElement('canvas'); c.width = W; c.height = H; const g = c.getContext('2d');
  g.fillStyle = o.bg || '#e8d7ae'; g.fillRect(0, 0, W, H);
  if (o.border !== false) { g.strokeStyle = o.fg || '#3a2812'; g.lineWidth = 4; g.strokeRect(5, 5, W - 10, H - 10); }
  g.fillStyle = o.fg || '#3a2812'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.font = (o.font || 'italic 34px Georgia,serif');
  const lines = String(text).split('\n'); lines.forEach((l, i) => g.fillText(l, W / 2, H / 2 + (i - (lines.length - 1) / 2) * (o.lh || 40)));
  const t = new T.CanvasTexture(c); t.encoding = T.sRGBEncoding; t.anisotropy = 4;
  const m = new T.Mesh(new T.PlaneGeometry(o.w || .5, (o.w || .5) * H / W), new T.MeshStandardMaterial({ map: t, roughness: .9, side: T.DoubleSide }));
  return m;
}

/** glass bottle / flask via lathe: pts = [[r,y],...] */
function lathe(pts, m, segs) { const g = new T.LatheGeometry(pts.map(p => new T.Vector2(p[0], p[1])), segs || 20); const me = new T.Mesh(g, m); me.castShadow = true; return me; }
const glassMat = (color, op) => new T.MeshPhysicalMaterial({ color: color || '#cfe8e0', roughness: .05, metalness: 0, transparent: true, opacity: op != null ? op : .35, depthWrite: false, clearcoat: 1, side: T.DoubleSide });
function bottle(color, h, r, liquid) {
  const g = new T.Group(); h = h || .22; r = r || .05;
  g.add(lathe([[0, 0], [r, 0], [r, h * .6], [r * .45, h * .85], [r * .45, h], [r * .3, h]], glassMat(null, .3)));
  if (liquid !== false) { const l = lathe([[0, .005], [r * .92, .005], [r * .92, h * .5], [0, h * .5]], new T.MeshStandardMaterial({ color: color || '#6bd48a', roughness: .2, emissive: color || '#6bd48a', emissiveIntensity: .25, transparent: true, opacity: .85 })); g.add(l); g.userData.liquid = l; }
  const cork = new T.Mesh(new T.CylinderGeometry(r * .3, r * .26, h * .12, 10), new T.MeshStandardMaterial({ color: '#8a6a45', roughness: .9 })); cork.position.y = h * 1.03; g.add(cork);
  return g;
}

/** particle cloud helper: soft sprites that drift up */
function puffs(ctx, n, o) {
  o = o || {}; const g = new T.BufferGeometry(), pos = new Float32Array(n * 3), seed = new Float32Array(n);
  for (let i = 0; i < n; i++) { seed[i] = Math.random(); }
  g.setAttribute('position', new T.BufferAttribute(pos, 3));
  const m = new T.PointsMaterial({ map: ctx.softDot, color: o.color || '#ffffff', size: o.size || .5, transparent: true, opacity: o.opacity != null ? o.opacity : .35, depthWrite: false, sizeAttenuation: true, blending: o.additive ? T.AdditiveBlending : T.NormalBlending });
  const pts = new T.Points(g, m); pts.frustumCulled = false; pts.userData = { n, seed, o, base: new T.Vector3(), spread: o.spread || .2, rise: o.rise || 1.5, speed: o.speed || .25 };
  pts.update = function (t, power) {
    const u = this.userData, p = this.geometry.attributes.position.array;
    for (let i = 0; i < u.n; i++) {
      const ph = (t * u.speed + u.seed[i]) % 1, a = u.seed[i] * 43.7;
      p[i * 3] = u.base.x + Math.sin(a + t * .6) * u.spread * ph * 1.4 + Math.cos(a * 2.1) * u.spread * .5;
      p[i * 3 + 1] = u.base.y + ph * u.rise * (power == null ? 1 : Math.max(.15, power));
      p[i * 3 + 2] = u.base.z + Math.cos(a + t * .5) * u.spread * ph * 1.4 + Math.sin(a * 1.7) * u.spread * .5;
    }
    this.geometry.attributes.position.needsUpdate = true;
    if (power != null) this.material.opacity = (u.o.opacity != null ? u.o.opacity : .35) * Math.min(1, power * 1.6);
  };
  return pts;
}

window.Kit = { start, curved, roundWall, disc, sign, lathe, glassMat, bottle, puffs, clamp, lerp, ease, rr, rng, polar, D2R };
})();
