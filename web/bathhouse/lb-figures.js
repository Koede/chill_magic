// Lantern Bath module FIGURES: Elenwë and the second attendant (Wynn by default, or whoever addAttendant registers).
// Loading through Folk.load, holders, poses, reach IK, lean and tilt, hands that hold things, gaze, blink, mouth, the props.
// SKELETON STUB: both figures load (Elenwë still wears the current room's cut-out sporty two-piece until the bikini shell lands),
// crude pose bends, a plain two-bone reach (no fingers, no tool-tip grip), props are placeholder shapes that ride the hand.
(function () { 'use strict';
const LB = window.LB = window.LB || { modules: {} }; LB.modules = LB.modules || {};
LB.modules.figures = function (LB) {
  const E = LB.E, T = LB.T, PI = Math.PI, G = LB.groups.figures, FOLK = LB.FOLK;
  LB.ownDeep(G);
  const FRONT = -1;                                   // figures face -Z in model space (VRM 0.x export)
  const invisible = new T.MeshBasicMaterial({ visible: false }); LB.own(invisible);
  const ST = {};                                      // per-figure state by id (internal)
  let secondId = null, alive = true;
  const addedKeys = [];                               // BEDFOLK keys this module set (removed on dispose)

  // ------------------------------------------------------------ scratch (no allocation per frame)
  const vA = new T.Vector3(), vB = new T.Vector3(), vC = new T.Vector3(), vD = new T.Vector3(), vE = new T.Vector3(), vF = new T.Vector3(), vG = new T.Vector3();
  const qA = new T.Quaternion(), qB = new T.Quaternion(), qC = new T.Quaternion(), UP = new T.Vector3(0, 1, 0);
  const turn = (b, from, to) => { qA.setFromUnitVectors(from, to); b.parent.getWorldQuaternion(qB); b.getWorldQuaternion(qC); b.quaternion.copy(qB.invert().multiply(qA).multiply(qC)); b.updateMatrixWorld(true); };
  const rotWorld = (b, axis, ang) => { qA.setFromAxisAngle(axis, ang); b.parent.getWorldQuaternion(qB); b.getWorldQuaternion(qC); b.quaternion.copy(qB.invert().multiply(qA).multiply(qC)); b.updateMatrixWorld(true); };
  const figDir = (st, l, u, f, out) => out.set(FRONT * l, u, FRONT * f).normalize().applyQuaternion(st.holder.quaternion);

  // ------------------------------------------------------------ pose tables ({ Bone: [her left, up, her front] }) and hip heights over the support
  const POSES = {
    stand: { hip: null },
    rimsit: { hip: 0.10, C_Spine: [0, 1, .12], C_Chest: [0, 1, .08], C_UpperChest: [0, 1, .04], L_UpperLeg: [.06, -.08, 1], R_UpperLeg: [-.06, -.08, 1], L_LowerLeg: [0, -1, .08], R_LowerLeg: [0, -1, .08], L_Foot: [0, -.45, 1], R_Foot: [0, -.45, 1] },
    sitpouf: { hip: 0.10, C_Spine: [0, 1, .05], L_UpperLeg: [.08, -.05, 1], R_UpperLeg: [-.08, -.05, 1], L_LowerLeg: [0, -1, .15], R_LowerLeg: [0, -1, .15], L_Foot: [0, -.4, 1], R_Foot: [0, -.4, 1] },
    kneel: { hip: 0.42, L_UpperLeg: [.06, -1, .35], R_UpperLeg: [-.06, -1, .35], L_LowerLeg: [0, -.08, -1], R_LowerLeg: [0, -.08, -1], L_Foot: [0, -.3, -1], R_Foot: [0, -.3, -1] },
    tallkneel: { hip: 0.50, L_UpperLeg: [.06, -1, .05], R_UpperLeg: [-.06, -1, .05], L_LowerLeg: [0, -.08, -1], R_LowerLeg: [0, -.08, -1], L_Foot: [0, -.3, -1], R_Foot: [0, -.3, -1] },
  };
  POSES.hoverkneel = POSES.kneel;
  // arms at rest when a hand has no target: at the sides standing, on the thighs sitting
  const ARMS = { stand: { L_UpperArm: [.12, -1, .05], R_UpperArm: [-.12, -1, .05], L_LowerArm: [.02, -1, .15], R_LowerArm: [-.02, -1, .15] },
    sit: { L_UpperArm: [.1, -1, .25], R_UpperArm: [-.1, -1, .25], L_LowerArm: [-.05, -.4, 1], R_LowerArm: [.05, -.4, 1] } };
  const CHILD = { L_UpperArm: 'L_LowerArm', R_UpperArm: 'R_LowerArm', L_LowerArm: 'L_Hand', R_LowerArm: 'R_Hand', C_Spine: 'C_Chest', C_Chest: 'C_UpperChest', C_UpperChest: 'C_Neck', L_UpperLeg: 'L_LowerLeg', R_UpperLeg: 'R_LowerLeg', L_LowerLeg: 'L_Foot', R_LowerLeg: 'R_Foot', L_Foot: 'L_ToeBase', R_Foot: 'R_ToeBase' };

  // ------------------------------------------------------------ props (placeholders at the park points, section 4.3)
  const pm = (c, r) => { const m = new T.MeshStandardMaterial({ color: c, roughness: r === undefined ? 0.5 : r }); LB.own(m); return m; };
  const brassM = pm(0xb88a3a, 0.35); brassM.metalness = 1;
  const PROPS = {
    ewer: [[4.24, 0.18, 1.50], () => new T.CylinderGeometry(0.05, 0.07, 0.24, 14), pm(0xc9c2b0), { lip: [0.06, 0.11, 0] }],
    soap: [[4.24, 0.19, 1.70], () => new T.BoxGeometry(0.08, 0.03, 0.055), pm(0xefe2c4)],
    sponge: [[4.24, 0.18, 1.64], () => new T.IcosahedronGeometry(0.045, 1), pm(0xd9a85a, 1)],
    brush: [[4.24, 0.18, 1.76], () => new T.CylinderGeometry(0.012, 0.012, 0.70, 8), pm(0x5a3a22), { tip: [0, 0.34, 0], tipLen: 0.68 }],
    jug: [[2.16, 0.18, 1.50], () => new T.CylinderGeometry(0.04, 0.05, 0.13, 12), brassM, { lip: [0.045, 0.06, 0] }],
    sponge2: [[2.16, 0.18, 1.64], () => new T.IcosahedronGeometry(0.045, 1), pm(0xe8c890, 1)],
    wand: [[2.16, 0.18, 1.76], () => new T.TorusGeometry(0.035, 0.006, 6, 16), brassM, { tip: [0, 0, 0], tipLen: 0.20 }],
    towel: [[1.30, 1.05, 1.80], () => new T.PlaneGeometry(0.5, 0.9), pm(0x9fb89a, 1)],
    towel2: [[1.30, 1.05, 2.05], () => new T.PlaneGeometry(0.4, 0.6), pm(0xe2bcb2, 1)],
    teapot: [[4.36, 0.55, 6.04], () => new T.SphereGeometry(0.07, 14, 10), pm(0xe8e2d4, 0.3), { lip: [0.09, 0.06, 0] }],
    cup: [[4.44, 0.55, 6.20], () => new T.CylinderGeometry(0.04, 0.03, 0.06, 14), pm(0xeae4d6, 0.3)],
  };
  LB.prop = {};
  for (const name in PROPS) {
    const [p, geo, mat, ex] = PROPS[name], obj = new T.Group(), m = new T.Mesh(geo(), mat); m.castShadow = false; obj.add(m); G.add(obj);
    const pr = LB.prop[name] = { obj, park: { x: p[0], y: p[1], z: p[2], yaw: 0 }, holder: null, hand: null, lip: null, tip: null, tipLen: 0, grips: { R: new T.Vector3(), L: new T.Vector3() }, curl: 0.6, tilt: 0, to: null };
    if (ex && ex.lip) { pr.lip = new T.Object3D(); pr.lip.position.fromArray(ex.lip); obj.add(pr.lip); }
    if (ex && ex.tip) { pr.tip = new T.Object3D(); pr.tip.position.fromArray(ex.tip); obj.add(pr.tip); pr.tipLen = ex.tipLen; }
    obj.position.set(p[0], p[1], p[2]);
  }
  LB.propPark = (name, p) => { const pr = LB.prop[name]; if (pr) pr.park = p; };
  LB.propTilt = (name, rad, dur) => { const pr = LB.prop[name]; if (!pr) return; const a = pr.tilt; LB.tween(dur === undefined ? 0.6 : dur, k => { pr.tilt = LB.lerp(a, rad, k); }); };
  LB.propTo = (name, pos, yaw, dur) => { const pr = LB.prop[name]; if (!pr) return; pr.to = pr.to || new T.Vector3(); pr.to.copy(pos); pr.toYaw = yaw || 0; };

  // ------------------------------------------------------------ loading
  function loadFolk(id, folkName, o) {
    if (!window.Folk || !window.BEDFOLK || !window.BEDFOLK[folkName + '-body'] || !window.BEDFOLK[folkName + '-head'] || !T.GLTFLoader) return Promise.reject(new Error('no model for ' + folkName));
    return window.Folk.load(T, folkName, o);
  }
  // Elenwë's current swimsuit (ported unchanged from the old room until FIGURES replaces it with the bikini shell, section 7.3)
  function suitUp(f) {
    const s0 = f.scene.scale.x, wp = n => f.bone['J_Bip_' + n].getWorldPosition(new T.Vector3());
    const sh = wp('L_UpperArm').divideScalar(s0), leg = wp('L_UpperLeg').divideScalar(s0), bustB = f.bone.J_Sec_L_Bust1, bustY = bustB ? bustB.getWorldPosition(new T.Vector3()).y / s0 : sh.y - 0.12, shX = Math.abs(sh.x);
    let body = null; f.scene.traverse(x => { if (!x.isSkinnedMesh) return; if (/CLOTH/.test(x.material.name)) x.visible = false; if (/Body_00_SKIN/.test(x.material.name)) body = x; });
    if (!body) throw new Error('no body mesh');
    const g0 = body.geometry, pos = g0.attributes.position, nor = g0.attributes.normal, si = g0.attributes.skinIndex, sw = g0.attributes.skinWeight, ix = g0.index.array, keep = [];
    const G4 = ['getX', 'getY', 'getZ', 'getW'], limb = v => { let b = 0, w = -1; for (let k = 0; k < 4; k++) { const ww = sw[G4[k]](v); if (ww > w) { w = ww; b = si[G4[k]](v); } } const bn = body.skeleton.bones[b]; return !!bn && /Arm|Hand|Thumb|Index|Middle|Ring|Little/.test(bn.name); };
    const inSuit = v => { const cx = Math.abs(pos.getX(v)), cy = pos.getY(v); return (cy > bustY - 0.11 && cy < sh.y - 0.025 && cx < shX * 1.25) || (cy >= sh.y - 0.025 && cy < sh.y + 0.06 && cx > shX * 0.4 && cx < shX * 0.85) || (cy > leg.y - 0.14 && cy < leg.y + 0.1); };
    for (let t = 0; t < ix.length; t += 3) { const a = ix[t], b = ix[t + 1], c = ix[t + 2]; if (limb(a) && limb(b) && limb(c)) continue; if (inSuit(a) || inSuit(b) || inSuit(c)) keep.push(a, b, c); }
    const g = new T.BufferGeometry(), p2 = new Float32Array(pos.count * 3); for (let v = 0; v < pos.count; v++) { p2[v * 3] = pos.getX(v) + nor.getX(v) * 0.005; p2[v * 3 + 1] = pos.getY(v) + nor.getY(v) * 0.005; p2[v * 3 + 2] = pos.getZ(v) + nor.getZ(v) * 0.005; }
    g.setAttribute('position', new T.BufferAttribute(p2, 3)); g.setAttribute('normal', nor); g.setAttribute('skinIndex', si); g.setAttribute('skinWeight', sw); g.setIndex(keep);
    const suit = new T.SkinnedMesh(g, new T.MeshStandardMaterial({ color: 0x5b8a72, roughness: 0.85, skinning: true })); suit.bind(body.skeleton, body.bindMatrix); suit.frustumCulled = false; suit.castShadow = suit.receiveShadow = true; body.parent.add(suit);
  }
  function ears(f) {
    const skin = new T.MeshStandardMaterial({ color: 0xf6dfd2, roughness: 0.7, emissive: 0x3a1a12, emissiveIntensity: 0.2 });
    for (const s of [-1, 1]) { const ear = new T.Mesh(new T.ConeGeometry(0.03, 0.16, 14), skin); ear.position.set(s * 0.115, 0.08, 0.022); ear.scale.set(1, 1, 0.4); ear.quaternion.setFromUnitVectors(UP, new T.Vector3(s * 0.8, 0.38, 0.46).normalize()); f.bone.J_Bip_C_Head.add(ear); }
  }
  function enroll(id, name, role, f, ghost) {
    const holder = new T.Group(); holder.name = 'lb-fig-' + id; holder.add(f.root); G.add(holder); LB.probeHide.push(holder);
    f.root.updateMatrixWorld(true);
    const bone = {}; for (const k in f.bone) if (k.indexOf('J_Bip_') === 0) bone[k.slice(6)] = f.bone[k];
    const rest = []; for (const k in bone) rest.push([bone[k], bone[k].quaternion.clone()]);
    const hipY = bone.L_UpperLeg.getWorldPosition(new T.Vector3()).y - f.root.position.y;
    const hit = new T.Mesh(new T.BoxGeometry(0.5, 1.7, 0.5), invisible); hit.position.y = 0.85; holder.add(hit);
    const entry = { id, name, role, ghost: !!ghost, f, holder, bone: f.bone, s: f.scene.scale.x, scrub: 0, smileGoal: 0.25, hit, block: ghost ? null : LB.collideCircle(0, 0, 0.25), spot: null, moving: false };
    const st = ST[id] = { id, holder, f, bone, rest, hipY, pose: 'stand', poseGoal: 'stand', x: 0, z: 0, y: 0, yaw: 0, tx: 0, tz: 0, ty: 0, tyaw: 0, spotName: null, move: null,
      L: new T.Vector3(), R: new T.Vector3(), hasL: false, hasR: false, lean: 0, leanGoal: 0, tilt: 0, tiltGoal: 0, scrubPh: Math.random() * 6, gaze: null, gazeV: new T.Vector3(), gazeMode: 'player',
      talkT: 0, blink: 2 + Math.random() * 3, smile: 0.25, faceGoal: { smile: 0.25, blush: 0, surprise: 0, shut: 0 }, rep: { L: { who: id, side: 'L', dist: 0, max: 0, clamped: false }, R: { who: id, side: 'R', dist: 0, max: 0, clamped: false } } };
    FOLK[id] = entry;
    const idle = (LB.spots && LB.spots[role] && LB.spots[role].idle) || { x: role === 'elenwe' ? 4.9 : 1.15, y: 0, z: role === 'elenwe' ? 1.4 : 3.95, yaw: 0, pose: 'stand' };
    place(id, idle, { snap: true });
    return entry;
  }
  function removeFig(id) {
    const e = FOLK[id]; if (!e) return; for (const k in LB.prop) if (LB.prop[k].holder === id) LB.prop[k].holder = null;
    if (e.holder.parent) e.holder.parent.remove(e.holder); const i = LB.probeHide.indexOf(e.holder); if (i >= 0) LB.probeHide.splice(i, 1);
    if (e.block) e.block.on = false; e.holder.traverse(x => { if (x.geometry) x.geometry.dispose(); });
    delete FOLK[id]; delete ST[id];
  }

  // ------------------------------------------------------------ the API
  LB.role = r => { if (r === 'elenwe') return FOLK.elenwe ? 'elenwe' : null; if (r === 'second') return secondId && FOLK[secondId] ? secondId : null; return null; };
  const resolveSpot = (id, spot) => { if (spot && typeof spot === 'object') return spot; const e = FOLK[id]; const tab = LB.spots && e && LB.spots[e.role]; return tab && tab[spot] || null; };
  function place(id, spot, opts) {
    const st = ST[id], e = FOLK[id]; if (!st) return 0; opts = opts || {};
    const s = resolveSpot(id, spot); if (!s) return 0;
    const pose = s.pose || 'stand', P0 = POSES[pose] || POSES.stand;
    st.spotName = e.spot = typeof spot === 'string' ? spot : null;
    st.tx = s.x; st.tz = s.z; st.tyaw = s.yaw || 0;
    st.ty = P0.hip === null ? s.y : s.y + P0.hip - st.hipY - (e.ghost ? 0.09 : 0);
    if (opts.snap) { st.move = null; st.x = st.tx; st.z = st.tz; st.y = st.ty; st.yaw = st.tyaw; st.pose = st.poseGoal = pose; return 0; }
    let pts = null; if (Array.isArray(opts.walk)) pts = opts.walk.map(p => [p[0], p[1]]);
    const dist = Math.hypot(st.tx - st.x, st.tz - st.z);
    if (opts.walk && dist > 0.05) {
      pts = (pts || []).concat([[st.tx, st.tz]]);
      let L = 0, px = st.x, pz = st.z; for (const p of pts) { L += Math.hypot(p[0] - px, p[1] - pz); px = p[0]; pz = p[1]; }
      const speed = e.ghost ? 0.9 : 1.25, stand = st.pose !== 'stand' && !e.ghost ? 0.6 : 0;
      st.move = { pts, i: 0, speed, wait: stand, pose, pickup: opts.pickup || null };
      st.poseGoal = 'stand';
      return stand + L / speed + 0.8;
    }
    st.move = null; st.poseGoal = pose; st.blend = opts.dur === undefined ? 0.8 : opts.dur;
    if (dist > 0.01) { const x0 = st.x, z0 = st.z, y0 = st.y, a0 = st.yaw; LB.tween(st.blend, k => { st.x = LB.lerp(x0, st.tx, k); st.z = LB.lerp(z0, st.tz, k); st.y = LB.lerp(y0, st.ty, k); st.yaw = LB.lerp(a0, st.tyaw, k); }); }
    return st.blend;
  }
  LB.place = place;
  LB.pose = (id, name, dur) => { const st = ST[id]; if (st && POSES[name]) { st.poseGoal = name; st.pose = name; } };
  LB.hands = (id, L, R, lean, scrub, opts) => {
    const st = ST[id], e = FOLK[id]; if (!st) return; opts = opts || {};
    st.hasL = !!L; if (L) st.L.copy(L); st.hasR = !!R; if (R) st.R.copy(R);
    st.leanGoal = LB.clamp(lean || 0, 0, 0.75); st.tiltGoal = LB.clamp(opts.tilt || 0, -0.35, 0.35); e.scrub = LB.clamp(scrub || 0, 0, 1);
    if (opts.gaze !== undefined) LB.look(id, opts.gaze);
  };
  LB.hold = (id, name, hand) => {
    if (!FOLK[id]) return 0;
    if (!name) { let n = 0; for (const k in LB.prop) { const pr = LB.prop[k]; if (pr.holder === id) { pr.holder = null; pr.hand = null; pr.to = null; pr.tilt = 0; n++; } } return n ? 0.6 : 0; }
    const pr = LB.prop[name]; if (!pr) return 0; hand = hand || 'R';
    for (const k in LB.prop) { const o = LB.prop[k]; if (o !== pr && o.holder === id && (o.hand === hand || o.hand === 'both' || hand === 'both')) { o.holder = null; o.hand = null; o.to = null; o.tilt = 0; } }
    const was = pr.holder; pr.holder = id; pr.hand = hand;
    return was === id ? 0 : 1.0;
  };
  LB.look = (id, target) => { const st = ST[id]; if (!st) return; if (target && target.isVector3) { st.gazeV.copy(target); st.gazeMode = 'point'; } else st.gazeMode = target || 'player'; };
  LB.face = (id, key, v) => { const st = ST[id]; if (st && key in st.faceGoal) st.faceGoal[key] = v; if (key === 'smile' && FOLK[id]) FOLK[id].smileGoal = v; };
  LB.talk = (id, sec) => { const st = ST[id]; if (st) st.talkT = Math.max(st.talkT, sec || 0); };
  LB.reachReport = () => { const out = []; for (const id in ST) { const r = ST[id].rep; if (ST[id].hasL) out.push(Object.assign({}, r.L)); if (ST[id].hasR) out.push(Object.assign({}, r.R)); } return out; };
  LB.addAttendant = opts => {
    opts = opts || {}; const id = opts.id; if (!id) return Promise.resolve(null);
    let folkName = opts.folk || id;
    if (opts.body && opts.head) { window.BEDFOLK = window.BEDFOLK || {}; window.BEDFOLK[id + '-body'] = opts.body; window.BEDFOLK[id + '-head'] = opts.head; addedKeys.push(id + '-body', id + '-head'); folkName = id; }
    const lo = { height: opts.height || 1.72 }; if (opts.ghost) lo.ghost = opts.ghost;
    return loadFolk(id, folkName, lo).then(f => {
      if (!alive) return null;
      if (secondId) removeFig(secondId);
      const e = enroll(id, opts.name || id.charAt(0).toUpperCase() + id.slice(1), 'second', f, !!opts.ghost); secondId = id;
      if (opts.lines) LB.secondLines[id] = opts.lines;
      if (opts.at) place(id, opts.at, { snap: true });
      if (opts.build) try { opts.build(e, LB); } catch (err) { console.warn('[LB] attendant build failed', err); }
      return e;
    }).catch(err => { console.warn('[LB] attendant ' + id + ' did not load', err && err.message); return null; });
  };

  const pE = LB.flags.noelenwe ? Promise.resolve(false) : loadFolk('elenwe', 'elenwe', { height: 1.83, bust: 1.2 }).then(f => {
    if (!alive) return false; suitUp(f); ears(f); enroll('elenwe', 'Elenwë', 'elenwe', f, false); return true;
  }).catch(err => { console.warn('[LB] Elenwë did not load; the bath is quiet tonight.', err && err.message); return false; });
  const pS = (!LB.flags.nowynn && window.BEDFOLK && window.BEDFOLK['wynn-body']) ? LB.addAttendant({ id: 'wynn', name: 'Wynn', folk: 'wynn', ghost: 0.62, height: 1.72 }) : Promise.resolve(null);
  LB.figuresReady = Promise.all([pE, pS]).then(([el, s]) => ({ elenwe: !!el, second: s ? s.id : null }));

  // ------------------------------------------------------------ per frame
  const reach = (st, side, target, hintV) => {
    const b = st.bone, U = b[side + '_UpperArm'], Lo = b[side + '_LowerArm'], Hn = b[side + '_Hand'];
    U.getWorldPosition(vA); Lo.getWorldPosition(vB); Hn.getWorldPosition(vC); const a = vA.distanceTo(vB), c = vB.distanceTo(vC), max = (a + c) * 0.985;
    vD.copy(target).sub(vA); const d0 = vD.length(), dist = LB.clamp(d0, 0.05, max); vD.normalize();
    const r = st.rep[side]; r.dist = d0; r.max = max; r.clamped = d0 > max;
    const cosA = LB.clamp((a * a + dist * dist - c * c) / (2 * a * dist), -1, 1);
    vE.copy(hintV).addScaledVector(vD, -hintV.dot(vD)).normalize();
    vF.copy(vA).addScaledVector(vD, a * cosA).addScaledVector(vE, a * Math.sqrt(1 - cosA * cosA));     // elbow
    turn(U, vB.sub(vA).normalize(), vF.sub(vA).normalize());
    Lo.getWorldPosition(vB); Hn.getWorldPosition(vC); turn(Lo, vC.sub(vB).normalize(), vG.copy(target).sub(vB).normalize());
  };
  function poseFig(st, dt, t) {
    const e = FOLK[st.id], f = st.f, b = st.bone;
    // move along a walk
    const mv = st.move;
    if (mv) { if (mv.wait > 0) mv.wait -= dt; else { const p = mv.pts[mv.i], dx = p[0] - st.x, dz = p[1] - st.z, d = Math.hypot(dx, dz), step = mv.speed * dt;
        if (d > 1e-4) st.yaw = Math.atan2(-dx, -dz);
        if (d <= step) { st.x = p[0]; st.z = p[1]; if (mv.pickup && mv.pickup.atWaypoint === mv.i) LB.hold(st.id, mv.pickup.prop, mv.pickup.hand || 'both'); mv.i++;
          if (mv.i >= mv.pts.length) { st.move = null; st.poseGoal = st.pose = mv.pose; const y0 = st.y, a0 = st.yaw; LB.tween(0.8, k => { st.y = LB.lerp(y0, st.ty, k); st.yaw = LB.lerp(a0, st.tyaw, k); }); } }
        else { st.x += dx / d * step; st.z += dz / d * step; }
        if (st.move) st.y = LB.lerp(st.y, e.ghost ? st.ty : (LB.ground ? Math.max(0, LB.ground(st.x, st.z)) : 0), Math.min(1, dt * 6)); } }
    if (st.move && st.move.wait <= 0) st.pose = 'stand';
    st.holder.position.set(st.x, st.y, st.z); st.holder.rotation.y = st.yaw;
    f.update(dt, t);
    st.holder.updateMatrixWorld(true);
    for (let i = 0; i < st.rest.length; i++) st.rest[i][0].quaternion.copy(st.rest[i][1]);
    st.holder.updateMatrixWorld(true);
    // pose bends
    const P0 = POSES[st.pose] || POSES.stand;
    for (const k in P0) { if (k === 'hip' || !b[k] || !b[CHILD[k]]) continue; const d = P0[k];
      b[k].getWorldPosition(vA); b[CHILD[k]].getWorldPosition(vB); turn(b[k], vB.sub(vA).normalize(), figDir(st, d[0], d[1], d[2], vC)); }
    const AR = st.pose === 'stand' ? ARMS.stand : ARMS.sit;
    for (const k in AR) { if (st['has' + k[0]] || !b[k] || !b[CHILD[k]]) continue; const d = AR[k];
      b[k].getWorldPosition(vA); b[CHILD[k]].getWorldPosition(vB); turn(b[k], vB.sub(vA).normalize(), figDir(st, d[0], d[1], d[2], vC)); }
    // lean (forward, about her left axis) then tilt (toward the player, about her front axis)
    const k = 1 - Math.exp(-3.2 * dt); st.lean = LB.lerp(st.lean, st.leanGoal, k); st.tilt = LB.lerp(st.tilt, st.tiltGoal, k);
    if (st.lean > 0.001) rotWorld(b.C_Spine, figDir(st, 1, 0, 0, vA), st.lean);
    if (Math.abs(st.tilt) > 0.001) { b.C_Hips.getWorldPosition(vB); vB.subVectors(LB.camera.position, vB); const side = vB.dot(figDir(st, -1, 0, 0, vC)) >= 0 ? 1 : -1; rotWorld(b.C_Spine, figDir(st, 0, 0, 1, vA), st.tilt * side); }
    // reach
    for (const s of ['L', 'R']) { if (!st['has' + s]) continue; const tg = vG.copy(st[s]);
      if (e.scrub > 0) { figDir(st, 1, 0, 0, vD); tg.addScaledVector(vD, Math.sin(t * 31.4 + st.scrubPh) * 0.04 * e.scrub); }
      figDir(st, s === 'L' ? 0.7 : -0.7, -0.8, -0.3, vE); vB.copy(vE); reach(st, s, vF.copy(tg), vB); }
    // gaze: 0.7 on the head
    const hd = b.C_Head; hd.getWorldPosition(vA);
    if (st.gazeMode === 'point') vB.copy(st.gazeV); else vB.copy(LB.camera.position);
    vB.sub(vA).normalize(); hd.getWorldQuaternion(qC); vC.set(0, 0, FRONT).applyQuaternion(qC);
    if (vC.dot(vB) > 0.2) { qA.setFromUnitVectors(vC, vB); qB.identity().slerp(qA, 0.7); qB.multiply(qC); hd.parent.getWorldQuaternion(qA); hd.quaternion.copy(qA.invert().multiply(qB)); }
    // face: blink, mouth, smile
    st.blink -= dt; if (st.blink < 0) st.blink = 2.4 + Math.random() * 3.6;
    st.smile = LB.lerp(st.smile, e.smileGoal, k);
    f.face('Fcl_EYE_Close', st.blink < 0.17 ? 1 : st.faceGoal.shut);
    f.face('Fcl_MTH_Fun', st.smile);
    st.talkT = Math.max(0, st.talkT - dt); f.face('Fcl_MTH_A', st.talkT > 0 ? 0.35 + 0.35 * Math.sin(t * 17) : 0);
    e.moving = !!st.move;
    if (e.block) { e.block.x = st.x; e.block.z = st.z; e.block.on = st.spotName === 'idle' && !st.move; }
  }
  function placeProps() {
    for (const name in LB.prop) { const pr = LB.prop[name], o = pr.obj;
      if (pr.holder === 'you') continue;                                                     // BODY positions what the player holds
      const st = pr.holder && ST[pr.holder];
      if (st) { o.visible = true;
        if (pr.hand === 'both') { if (pr.to) o.position.copy(pr.to); else { st.bone.L_Hand.getWorldPosition(vA); st.bone.R_Hand.getWorldPosition(vB); o.position.addVectors(vA, vB).multiplyScalar(0.5); } }
        else { st.bone[(pr.hand || 'R') + '_Hand'].getWorldPosition(o.position); o.position.y -= 0.03; }
        o.rotation.set(0, st.yaw, pr.tilt); }
      else if (pr.park === 'hidden') o.visible = false;
      else { o.visible = true; o.position.set(pr.park.x, pr.park.y, pr.park.z); o.rotation.set(0, pr.park.yaw || 0, 0); } }
  }

  return {
    update(dt, t) { for (const id in ST) poseFig(ST[id], dt, t); placeProps(); },
    onMood() {},
    dispose() { alive = false; for (const id in ST) { const e = FOLK[id]; if (e && e.block) e.block.on = false; } for (const k of addedKeys) delete window.BEDFOLK[k]; },
  };
};
})();
