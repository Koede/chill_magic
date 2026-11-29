// The Lantern Bath: the boot file. A marble bath sunk into the floor behind the Baths, a stone lion who pours, a steamed mirror,
// two copper basins, and Elenwë and Wynn (both adults, bible section 20 rows 26 to 29 and 38) who wash you step by step.
// Cozy and silly, never sexual: everyone is decently dressed, bubbles are never clothing, the view is hands, water and foam.
//
// This file only boots. The room is seven modules (lb-shell.js, lb-furnish.js, lb-figures.js, lb-body.js, lb-water.js,
// lb-sound.js, lb-scene.js), each a plain script that registers a factory on window.LB.modules. See CONTRACT.md.
// Here: the LB core (section 2.2 of the contract), the no-op stubs every contract name starts as (2.4), the Wing.boot config (2.3),
// the factory calls in INIT order, the frame loop in UPDATE order, and LB.dispose().
(function () {
'use strict';
const LB = window.LB = window.LB || { modules: {} }; LB.modules = LB.modules || {};
const INIT = ['shell', 'furnish', 'figures', 'body', 'water', 'sound', 'scene'];
const UPDATE = ['scene', 'figures', 'body', 'water', 'furnish', 'shell', 'sound'];
const lerp = (a, b, t) => a + (b - a) * t, clamp = (v, a, b) => Math.max(a, Math.min(b, v)), smooth = t => t * t * (3 - 2 * t);

// Fallback moods and environment (FURNISH may register LB.cfgParts = { env, moods } at file load to replace them).
const ENV = { top: '#4e4236', mid: '#b08758', bot: '#241a12', spots: [[40, 70, 26, 36, '#ffd9a0'], [150, 70, 26, 36, '#ffd9a0'], [300, 70, 26, 36, '#ffd9a0'], [410, 70, 26, 36, '#ffd9a0'], [96, 96, 60, 20, '#e8dcc2'], [230, 80, 30, 46, '#cfe0ff']] };
const MOODS = {
  lanterns: { label: 'lanterns', sky0: 0x1b2438, sky1: 0x45465a, skyGrey: 0x2c303c, sun: 0x93a8d8, sunI: 0.5, sunPos: [1, 7, 14], hemi: [0xb89a78, 0x3a2418, 0.12], exp: 0.78, env: 0.18, fog: 0x2e2620, fogD: 0.03, rainColor: 0x8899bb, glass: 0.3, lamps: { night: 1.1, niche: 1.1 }, steam: 1, mirrorFog: 0.85, time: 'night' },
  morning: { label: 'grey morning', sky0: 0x9db4c9, sky1: 0xf1cdb9, skyGrey: 0x8d98a2, sun: 0xffc896, sunI: 1.6, sunPos: [1, 6, 14], hemi: [0xf2e4d2, 0x9a7a58, 0.5], exp: 0.95, env: 0.5, fog: 0xd8c4ae, fogD: 0.022, rainColor: 0xc8d4de, glass: 1, lamps: { night: 0.35, niche: 0.3 }, steam: 0.6, mirrorFog: 0.7, time: 'day' },
};
const parts = LB.cfgParts || {};

Wing.boot({
  id: 'bathhouse', title: 'The Lantern Bath',
  intro: 'A bath nobody put on the plans: marble sunk into the floor, a stone lion who pours, a big mirror gone blind with steam, and two people who were clearly expecting you.',
  bounds: { x0: 0.15, z0: 0.15, x1: 6.25, z1: 7.05 }, start: { x: 1.20, z: 0.80, yaw: Math.PI + 0.6 },
  soundRoom: { roof: 'none', windows: 1, fire: 'none', walls: 'thick', sea: 0.05 },
  weather: 'rain', focus: [3.2, 0, 3.6], shadowBox: 8,
  env: parts.env || ENV, moods: parts.moods || MOODS,
  build(E) { return boot(E); },
});

function boot(E) {
  const T = E.T;
  // ---------------------------------------------------------------- 2.2 the LB core
  LB.E = E; LB.T = T; LB.scene = E.scene; LB.camera = E.camera; LB.P = E.player; LB.alive = true;
  const q = location.search;
  LB.flags = { nowynn: /[?&]nowynn=1/.test(q), noelenwe: /[?&]noelenwe=1/.test(q), second: (/[?&]second=(\w+)/.exec(q) || [])[1] || '' };
  LB.visits = 0; try { LB.visits = Math.max(0, parseInt(localStorage.getItem('lb.visits'), 10) || 0); } catch (e) {}
  LB.sc = { on: false, step: -1, busy: false, yaw: Math.PI, pitch: -0.3, wob: 0, pour: 0, held: {}, pipe: false, pipeActive: false, anchor: 'tub',
    seat: { x: 3.20, z: 1.54, yaw: Math.PI }, lean: 0, washedHands: false, lock: false };
  LB.FOLK = {};
  LB.names = {};                 // helper display names by id (SCENE fills it)
  LB.secondLines = {};           // second-attendant lines by id (FIGURES fills it from addAttendant opts.lines)
  LB.lerp = lerp; LB.clamp = clamp; LB.smooth = smooth;
  // V(x, y, z, out): x toward the player's left, z ahead, y world height; relative to sc.seat (position and base yaw)
  LB.V = (x, y, z, out) => { const s = LB.sc.seat, c = Math.cos(s.yaw), sn = Math.sin(s.yaw);
    return (out || new T.Vector3()).set(s.x - c * x - sn * z, y, s.z + sn * x - c * z); };

  // timers and tweens that can be cancelled, and die with dispose. An exception inside one is logged once and the tween is dropped,
  // so a bad callback can never wedge the kit's frame loop.
  const timers = new Set(); let timerErr = 0;
  const guard = (h, fn, arg) => { try { fn(arg); } catch (e) { h.cancel(); if (timerErr++ < 3) console.error('[LB] timer callback failed', e); } };
  LB.wait = (sec, fn) => { const h = { dead: false, cancel() { h.dead = true; timers.delete(h); } }; timers.add(h);
    E.wait(Math.max(0, sec || 0), () => { const live = !h.dead && LB.alive; timers.delete(h); if (live) guard(h, fn); }); return h; };
  LB.tween = (dur, fn, done, ease) => { const h = { dead: false, cancel() { h.dead = true; timers.delete(h); } }; timers.add(h);
    E.tween(dur, k => { if (!h.dead && LB.alive) guard(h, fn, k); }, () => { const live = !h.dead && LB.alive; timers.delete(h); if (live && done) guard(h, done); }, ease); return h; };
  const listeners = [];
  LB.on = (target, type, fn, opts) => { target.addEventListener(type, fn, opts); listeners.push([target, type, fn, opts]); return fn; };
  const owned = [];
  LB.own = x => { if (x) owned.push(x); return x; };
  // ownDeep(root): at dispose, remove root and dispose every geometry, material and texture under it (added to the contract)
  LB.ownDeep = root => { if (root) owned.push({ deep: root }); return root; };
  LB.probeHide = [];
  // LB.batch(root, opts) [added by the integrator]: merge the static meshes under root into one mesh per material (and shadow flags),
  // so a room built from many small E.mesh calls costs a handful of draw calls (and shadow-map draws). Skipped: instanced, skinned,
  // transparent, invisible and multi-material meshes, anything with userData.dyn / userData.ix (or under such an ancestor), and the
  // Object3Ds in opts.keep. opts.byName merges different material instances that share a name and colour map (clones of one model).
  // The merged meshes are added to root in root space; the originals are removed (their geometries are released at dispose).
  LB.batch = (root, opts) => {
    if (!root) return 0; opts = opts || {}; const keep = new Set(opts.keep || []);
    root.updateMatrixWorld(true);
    const inv = new T.Matrix4().copy(root.matrixWorld).invert(), m = new T.Matrix4(), nm = new T.Matrix3(), v = new T.Vector3(), bins = new Map(), rep = new Map();
    const skip = o => { for (let p = o; p && p !== root; p = p.parent) if (!p.visible || p.userData.dyn || p.userData.ix || keep.has(p)) return true; return false; };
    root.traverse(o => {
      if (o === root || !o.isMesh || o.isInstancedMesh || o.isSkinnedMesh || Array.isArray(o.material) || !o.material || o.material.transparent || o.material.visible === false) return;
      const g = o.geometry; if (!g || !g.attributes.position || g.morphAttributes.position || o.renderOrder || skip(o)) return;
      const names = Object.keys(g.attributes).sort(); if (names.some(n => !/^(position|normal|uv|uv2|color)$/.test(n))) return;
      let mat = o.material;
      if (opts.byName && mat.name) { const tx = n => (mat[n] ? mat[n].uuid : ''), rk = [mat.type, mat.name, tx('map'), tx('normalMap'), tx('roughnessMap'), tx('emissiveMap'), mat.color ? mat.color.getHex() : '', mat.emissive ? mat.emissive.getHex() : '', mat.roughness, mat.metalness, mat.side, mat.vertexColors].join('|'); if (!rep.has(rk)) rep.set(rk, mat); mat = rep.get(rk); }
      const k = mat.uuid + '|' + o.castShadow + o.receiveShadow + '|' + names.join() + '|' + !!g.index;
      if (!bins.has(k)) bins.set(k, { mat, cast: o.castShadow, recv: o.receiveShadow, names, list: [] });
      bins.get(k).list.push(o);
    });
    let made = 0;
    for (const b of bins.values()) {
      if (b.list.length < 2) continue;
      const arr = {}, idx = []; let base = 0; for (const n of b.names) arr[n] = [];
      for (const o of b.list) {
        const g = o.geometry, pos = g.attributes.position, nrm = g.attributes.normal; m.multiplyMatrices(inv, o.matrixWorld); nm.getNormalMatrix(m); const flip = m.determinant() < 0;
        for (let i = 0; i < pos.count; i++) {
          v.fromBufferAttribute(pos, i).applyMatrix4(m); arr.position.push(v.x, v.y, v.z);
          if (nrm) { v.fromBufferAttribute(nrm, i).applyMatrix3(nm).normalize(); arr.normal.push(v.x, v.y, v.z); }
          for (const n of b.names) { if (n === 'position' || n === 'normal') continue; const a = g.attributes[n]; for (let c = 0; c < a.itemSize; c++) arr[n].push(c === 0 ? a.getX(i) : c === 1 ? a.getY(i) : c === 2 ? a.getZ(i) : a.getW(i)); }
        }
        if (g.index) { const ix = g.index; for (let i = 0; i + 2 < ix.count; i += 3) { const a = ix.getX(i) + base, c1 = ix.getX(i + 1) + base, c2 = ix.getX(i + 2) + base; if (flip) idx.push(a, c2, c1); else idx.push(a, c1, c2); } }
        else if (flip) { const n0 = pos.count; for (const n of b.names) { const a = arr[n], sz = g.attributes[n].itemSize, s0 = a.length - n0 * sz;
            for (let t = 0; t + 2 < n0; t += 3) for (let c = 0; c < sz; c++) { const i1 = s0 + (t + 1) * sz + c, i2 = s0 + (t + 2) * sz + c, tmp = a[i1]; a[i1] = a[i2]; a[i2] = tmp; } } }
        base += pos.count;
        LB.own(g); if (o.parent) o.parent.remove(o);
      }
      const g = new T.BufferGeometry();
      for (const n of b.names) g.setAttribute(n, new T.Float32BufferAttribute(arr[n], b.list[0].geometry.attributes[n].itemSize));
      if (idx.length) g.setIndex(base > 65535 ? new T.Uint32BufferAttribute(idx, 1) : new T.Uint16BufferAttribute(idx, 1));
      g.computeBoundingSphere();
      const mesh = new T.Mesh(g, b.mat); mesh.castShadow = b.cast; mesh.receiveShadow = b.recv; mesh.name = 'lb-batch'; mesh.matrixAutoUpdate = false;
      root.add(mesh); mesh.matrix.identity(); mesh.updateMatrixWorld(true); made++;
    }
    return made;
  };
  // tracked kit handles (added to the contract): interactables and colliders made through these are switched off at dispose
  const ixs = [], cols = [];
  LB.use1 = (obj, label, fn, o) => { const ix = E.use1(obj, label, fn, o); ixs.push(ix); return ix; };
  LB.collideBox = (x0, z0, x1, z1) => { const c = E.collideBox(x0, z0, x1, z1); cols.push(c); return c; };
  LB.collideCircle = (x, z, r) => { const c = E.collideCircle(x, z, r); cols.push(c); return c; };
  // one group per module that owns scene-graph objects (4. MODULE CONTRACTS); BODY uses LB.you, FURNISH's small props LB.decor
  LB.groups = {}; for (const k of ['shell', 'furnish', 'figures', 'water', 'scene']) { const g = new T.Group(); g.name = 'lb-' + k; E.scene.add(g); LB.groups[k] = g; LB.own(g); }

  // ---------------------------------------------------------------- 2.4 stubs (modules overwrite them)
  const nop = () => {};
  LB.snd = { pop: nop, scrub: nop, pour: nop, splash: nop, giggle: nop, sigh: nop, chime: nop, tap: nop, cloth: nop, voice: nop, file: nop, ready: () => false };
  LB.pour = nop; LB.lather = nop; LB.blow = nop; LB.splash = nop; LB.steam = nop;
  LB.water = { y: -0.12, foamLevel: 0, popped: 0, ripple: nop, float: nop, unfloat: nop, popNear: nop, mesh: null, bubbles: null, foam: null };
  LB.hands = nop; LB.hold = () => 0; LB.pose = nop; LB.place = () => 0; LB.look = nop; LB.face = nop; LB.talk = nop; LB.propTilt = nop; LB.propTo = nop; LB.propPark = nop;
  LB.role = r => null;
  LB.addAttendant = () => Promise.resolve(null);
  LB.reachReport = () => [];
  LB.figuresReady = Promise.resolve({ elenwe: false, second: null });
  LB.prop = {};
  LB.you = new T.Group(); LB.you.name = 'lb-you'; E.scene.add(LB.you); LB.own(LB.you);
  LB.you.joints = {}; LB.you.radius = { arm: 0.035, shin: 0.045, foot: 0.05 }; LB.you.wet = 0; LB.you.pose = 'hidden';
  LB.bodyPose = nop; LB.bodyHand = nop; LB.youHold = nop; LB.towel = nop;
  LB.mirror = { glass: null, wipe: nop, stroke: nop, write: nop, reveal: nop, fog: nop, worldAt(u, v, out) { return out; }, hit: null };
  LB.sinks = []; LB.lights = {};
  LB.decor = new T.Group(); LB.decor.name = 'lb-decor'; E.scene.add(LB.decor); LB.own(LB.decor);
  LB.probe = nop;
  LB.colliders = {};
  // LB.tub, LB.seat, LB.slots, LB.spots, LB.anchors, LB.paths, LB.ground ... are filled by SHELL (numbers in CONTRACT.md section 3)

  // ---------------------------------------------------------------- the modules, in INIT order
  const mods = {}; LB.mods = mods;
  for (const k of INIT) {
    const f = LB.modules[k];
    if (typeof f !== 'function') { console.warn('[LB] module missing: ' + k); continue; }
    try { mods[k] = f(LB) || {}; } catch (e) { mods[k] = null; console.error('[LB] module ' + k + ' failed to build; its stubs stay', e); }
  }
  E.onMood = (n, m) => { for (const k of INIT) { const md = mods[k]; if (md && md.onMood) try { md.onMood(n, m); } catch (e) { console.error('[LB] ' + k + '.onMood', e); } } };
  E.onWeather = () => {};

  LB.dispose = () => {
    if (!LB.alive) return; LB.alive = false;
    for (const h of Array.from(timers)) h.cancel();
    for (const k of INIT.slice().reverse()) { const md = mods[k]; if (md && md.dispose) try { md.dispose(); } catch (e) { console.warn('[LB] ' + k + '.dispose', e); } }
    for (const ix of ixs) { ix.on = false; const i = E.ixs.indexOf(ix); if (i >= 0) E.ixs.splice(i, 1); } ixs.length = 0;
    for (const c of cols) c.on = false; cols.length = 0;
    for (const [t, type, fn, opts] of listeners) t.removeEventListener(type, fn, opts); listeners.length = 0;
    const seen = new Set(), drop = x => { if (x && !seen.has(x) && x.dispose) { seen.add(x); x.dispose(); } };
    for (const o of owned.reverse()) {
      if (o.deep) { o.deep.traverse(x => { if (x.geometry) drop(x.geometry); const ms = Array.isArray(x.material) ? x.material : x.material ? [x.material] : [];
          for (const m of ms) { for (const key in m) if (m[key] && m[key].isTexture) drop(m[key]); drop(m); } }); if (o.deep.parent) o.deep.parent.remove(o.deep); }
      else if (o.isObject3D) { if (o.parent) o.parent.remove(o); }
      else drop(o);
    }
    owned.length = 0;
    if (E.onMood) E.onMood = null; E.ground = () => 0; E.slow = null; E.windowDist = null;
    try { delete window.__bathhouse; } catch (e) { window.__bathhouse = undefined; }
  };
  window.addEventListener('pagehide', () => LB.dispose(), { once: true });   // the game shell unloads the bath by blanking its frame

  const errd = {};
  return {
    update(dt, t) {
      if (!LB.alive) return;
      for (const k of UPDATE) { const md = mods[k]; if (!md || !md.update) continue;
        try { md.update(dt, t); } catch (e) { if (!errd[k]) { errd[k] = 1; console.error('[LB] ' + k + '.update failed (logged once)', e); } } }
    },
  };
}
})();
