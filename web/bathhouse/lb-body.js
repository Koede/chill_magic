// Lantern Bath module BODY: the player's own arms, shins, feet and linen bathing wrap (LB.you), first-person hands, the towels you
// wear, and what you hold. LB.you.joints are world points updated every frame for WATER and SCENE (CONTRACT.md 4.4).
// Draw calls (at most 4 at any time): one InstancedMesh of tapered capped cylinders (every limb segment and finger), one InstancedMesh
// of unit spheres (joints, palms, heels, toes), the wrap's core cloth (torso, collar, sash and the two dynamic cap sleeves in one
// geometry), and the lower cloth (lap drape when seated, skirt when standing). The sage towel and rose drape are extra, and only
// exist while worn.
(function () { 'use strict';
const LB = window.LB = window.LB || { modules: {} }; LB.modules = LB.modules || {};
LB.modules.body = function (LB) {
  const E = LB.E, T = LB.T, PI = Math.PI, you = LB.you, P = LB.P, sc = LB.sc;
  LB.ownDeep(you); LB.probeHide.push(you);
  const inner = new T.Group(); you.add(inner);      // the 'hidden' pose hides this; you.visible stays for the pipe ritual's toggle
  const NAMES = ['head', 'chest', 'shoulderL', 'shoulderR', 'elbowL', 'elbowR', 'wristL', 'wristR', 'handL', 'handR', 'hipL', 'hipR', 'kneeL', 'kneeR', 'ankleL', 'ankleR', 'toeL', 'toeR'];
  you.joints = {}; for (const n of NAMES) you.joints[n] = new T.Vector3();
  you.radius = { arm: 0.035, shin: 0.045, foot: 0.05 }; you.wet = 0; you.pose = 'tubRest';
  const J = you.joints;
  const waterU = { value: LB.waterY !== undefined ? LB.waterY : -0.12 };

  // ------------------------------------------------------------------ pose tables (local frame, left side s = +1; right mirrors x)
  const L = (x, y, z) => [x, y, z];
  const ARM = {                                    // e elbow, w wrist, c finger curl, r palm roll (0 down, PI/2 inward), h hand direction (default: along the forearm)
    rest: { e: L(.27, .36, .06), w: L(.155, .150, .26), c: 0.22, r: 0.42, h: L(-.10, -.05, 1) },   // hand lying on the thigh
    out: { e: L(.44, .54, .08), w: L(.46, .54, .34), c: 0.0, r: 0.0 },          // forearm along the pier edge, hand flat, palm down
    lean: { e: L(.24, .32, .14), w: L(.125, .165, .32), c: 0.30, r: 0.30, h: L(-.10, -.10, 1) },   // resting on the knees
    feet: { e: L(.30, .28, .02), w: L(.29, .06, .06), c: 0.75, r: 0.0 },        // gripping the seat edge
    settee: { e: L(.25, .35, .06), w: L(.135, .155, .25), c: 0.22, r: 0.36, h: L(-.10, -.05, 1) },
    reach: { e: L(.26, .42, .14), w: L(.30, .36, .25), c: 0.10, r: 0.5 },
    cup: { e: L(.25, .38, .10), w: L(.105, .45, .25), c: 0.36, r: 1.35, h: L(-.24, .12, 1) },        // palms facing in around the cup, raised into view (eye 1.24)
    stand: { e: L(.22, 1.10, 0), w: L(.24, .85, .05), c: 0.3, r: 0.0 },
  };
  const LEG = {
    rest: { k: L(.12, .06, .42), a: L(.13, -.37, .50), t: L(.14, -.43, .68) },
    stand: { k: L(.10, .48, .04), a: L(.11, .07, 0), t: L(.12, .02, .18) },
    settee: { k: L(.11, .10, .40), a: L(.12, -.35, .44), t: L(.13, -.40, .60) },
    feet: { k: L(.12, .22, .42), a: L(.13, .47, .78), t: L(.14, .58, .86) },     // heels on the rail, toes out of the water
    kick: { k: L(.12, .30, .46), a: L(.13, .62, .84), t: L(.14, .73, .92) },
  };
  const POSES = {
    tubRest: { al: 'rest', ar: 'rest', ll: 'rest', lr: 'rest' },
    tubArmL: { al: 'out', ar: 'rest', ll: 'rest', lr: 'rest' },
    tubArmR: { al: 'rest', ar: 'out', ll: 'rest', lr: 'rest' },
    tubArms: { al: 'out', ar: 'out', ll: 'rest', lr: 'rest' },
    tubLean: { al: 'lean', ar: 'lean', ll: 'rest', lr: 'rest', lean: 1 },
    tubFeet: { al: 'feet', ar: 'feet', ll: 'feet', lr: 'feet', wig: 1 },
    tubKick: { al: 'feet', ar: 'feet', ll: 'feet', lr: 'kick', wig: 1 },
    stand: { al: 'stand', ar: 'stand', ll: 'stand', lr: 'stand', oy: 0.82 },
    settee: { al: 'settee', ar: 'settee', ll: 'settee', lr: 'settee' },
    setteeReach: { al: 'reach', ar: 'settee', ll: 'settee', lr: 'settee' },
    setteeCup: { al: 'cup', ar: 'cup', ll: 'settee', lr: 'settee' },
  };
  const NS = 43;                                    // state: per side 15 (elbow, wrist, knee, ankle, toe xyz), then oy, lean, wig, curlL, curlR, rollL, rollR, hand direction L xyz, R xyz
  const cur = new Float32Array(NS), from = new Float32Array(NS), tgt = new Float32Array(NS);
  const pose = { k: 1, dur: 0.6, name: 'tubRest', hidden: false };
  function fillTarget(name, out) {
    const d = POSES[name] || POSES.tubRest;
    for (let i = 0; i < 2; i++) {
      const s = i === 0 ? 1 : -1, a = ARM[i === 0 ? d.al : d.ar], l = LEG[i === 0 ? d.ll : d.lr], b = i * 15;
      const put = (o, v) => { out[b + o] = v[0] * s; out[b + o + 1] = v[1]; out[b + o + 2] = v[2]; };
      put(0, a.e); put(3, a.w); put(6, l.k); put(9, l.a); put(12, l.t);
      out[33 + i] = a.c; out[35 + i] = a.r;
      const h = a.h || [a.w[0] - a.e[0], a.w[1] - a.e[1], a.w[2] - a.e[2]], hl = Math.hypot(h[0], h[1], h[2]) || 1;
      out[37 + i * 3] = h[0] * s / hl; out[38 + i * 3] = h[1] / hl; out[39 + i * 3] = h[2] / hl;
    }
    out[30] = d.oy || 0; out[31] = d.lean || 0; out[32] = d.wig || 0;
  }
  fillTarget('tubRest', tgt); cur.set(tgt); from.set(tgt);

  // ------------------------------------------------------------------ materials (water tint below LB.waterY)
  function waterPatch(mat, skin) {
    mat.onBeforeCompile = sh => {
      sh.uniforms.uWaterY = waterU;
      sh.vertexShader = sh.vertexShader.replace('#include <common>', '#include <common>\nvarying float vWY;')
        .replace('#include <begin_vertex>', '#include <begin_vertex>\n#ifdef USE_INSTANCING\nvWY = (modelMatrix * instanceMatrix * vec4(transformed, 1.0)).y;\n#else\nvWY = (modelMatrix * vec4(transformed, 1.0)).y;\n#endif');
      let f = sh.fragmentShader.replace('#include <common>', '#include <common>\nvarying float vWY;\nuniform float uWaterY;')
        .replace('#include <color_fragment>', '#include <color_fragment>\n{ float wd = vWY - uWaterY; if (wd < 0.0) diffuseColor.rgb *= 0.62 * vec3(0.78, 1.05, 1.05); if (abs(wd) < 0.005) diffuseColor.rgb *= 0.8; }');
      if (skin) f = f.replace('#include <roughnessmap_fragment>', '#include <roughnessmap_fragment>\nif (vWY < uWaterY) roughnessFactor *= 0.6;');
      sh.fragmentShader = f;
    };
    mat.customProgramCacheKey = () => 'lbbody' + (skin ? 's' : 'l');
    return mat;
  }
  const skin = waterPatch(new T.MeshStandardMaterial({ color: 0xd9a98a, roughness: 0.6, emissive: 0x3a1a12, emissiveIntensity: 0.12 }), true);
  const linen = waterPatch(E.mat('rough_linen', { size: 0.5, c: 0xefe6d4 }).clone(), false);
  linen.color.setHex(0xfff4e2); linen.emissive.setHex(0x3a3020); linen.emissiveIntensity = 0.55; linen.side = T.DoubleSide; linen.vertexColors = true;

  // ------------------------------------------------------------------ instanced limbs and joints
  const limbGeo = new T.CylinderGeometry(0.88, 1, 1, 14, 1, false); limbGeo.translate(0, 0.5, 0);   // y 0..1, radius 1 at the base, 0.88 at the tip
  const NL = 96, NB = 176, limbs = new T.InstancedMesh(limbGeo, skin, NL), balls = new T.InstancedMesh(new T.SphereGeometry(1, 16, 12), skin, NB);
  for (const m of [limbs, balls]) { m.frustumCulled = false; m.castShadow = false; m.receiveShadow = false; m.instanceMatrix.setUsage(T.DynamicDrawUsage); inner.add(m); }
  const _q = new T.Quaternion(), _m = new T.Matrix4(), _s = new T.Vector3(), _d = new T.Vector3(), _up = new T.Vector3(0, 1, 0), _id = new T.Quaternion();
  let nSeg = 0, nSph = 0;
  const seg = (a, b, r) => { _d.subVectors(b, a); const len = _d.length(); if (len < 1e-5 || nSeg >= NL) return; _d.multiplyScalar(1 / len);
    _q.setFromUnitVectors(_up, _d); _s.set(r, len, r); _m.compose(a, _q, _s); limbs.setMatrixAt(nSeg++, _m); };
  const sph = (p, r) => { if (nSph >= NB) return; _s.set(r, r, r); _m.compose(p, _id, _s); balls.setMatrixAt(nSph++, _m); };
  const _e1 = new T.Vector3(), _e2 = new T.Vector3(), _e3 = new T.Vector3();
  // an ellipsoid on a right-handed unit basis (ax, ay, az) with half-sizes rx, ry, rz
  const ell = (c, ax, ay, az, rx, ry, rz) => { if (nSph >= NB) return; _m.makeBasis(_e1.copy(ax).multiplyScalar(rx), _e2.copy(ay).multiplyScalar(ry), _e3.copy(az).multiplyScalar(rz)); _m.setPosition(c); balls.setMatrixAt(nSph++, _m); };

  // ------------------------------------------------------------------ the wrap: merged cloth geometry
  const SZ = 0.5, V3 = T.Vector3;
  const acc = () => ({ p: [], n: [], uv: [], c: [], i: [] });
  function add(a, geo, mat, col) {
    const pos = geo.attributes.position, nor = geo.attributes.normal, base = a.p.length / 3, nm = new T.Matrix3().getNormalMatrix(mat), v = new V3();
    for (let i = 0; i < pos.count; i++) {
      v.fromBufferAttribute(pos, i).applyMatrix4(mat); a.p.push(v.x, v.y, v.z); a.uv.push((v.x + v.z * 0.5) / SZ, v.y / SZ);
      v.fromBufferAttribute(nor, i).applyMatrix3(nm).normalize(); a.n.push(v.x, v.y, v.z); a.c.push(col[0], col[1], col[2]);
    }
    const ix = geo.index.array; for (let i = 0; i < ix.length; i++) a.i.push(ix[i] + base);
    geo.dispose();
  }
  const mk = a => { const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(a.p, 3)); g.setAttribute('normal', new T.Float32BufferAttribute(a.n, 3));
    g.setAttribute('uv', new T.Float32BufferAttribute(a.uv, 2)); g.setAttribute('color', new T.Float32BufferAttribute(a.c, 3)); g.setIndex(a.i); return g; };
  const scaleM = (sx, sy, sz, x, y, z, rx) => { const m = new T.Matrix4().makeScale(sx, sy, sz); if (rx) m.premultiply(new T.Matrix4().makeRotationX(rx)); m.setPosition(x || 0, y || 0, z || 0); return m; };
  const WHITE = [1, 1, 1], SAGE = [0.55, 0.78, 0.5];
  const lathe = pts => new T.LatheGeometry(pts.map(p => new T.Vector2(p[0], p[1])), 28);
  // core: torso lathe y 0.04..0.55 scaled (1.15, 1, 0.80), hem roll, collar (two bulged tori), sage sash at y 0.22, then the sleeve rings
  const core = acc();
  add(core, lathe([[0.215, 0.04], [0.225, 0.10], [0.200, 0.22], [0.180, 0.32], [0.190, 0.42], [0.205, 0.50], [0.185, 0.548], [0.165, 0.556]]), scaleM(1.15, 1, 0.8), WHITE);
  add(core, new T.TorusGeometry(0.215, 0.016, 8, 28).rotateX(PI / 2), scaleM(1.15, 1, 0.8, 0, 0.04, 0), WHITE);
  add(core, new T.TorusGeometry(0.17, 0.022, 8, 28).rotateX(PI / 2), scaleM(1.15, 1, 0.8, 0, 0.552, 0), WHITE);
  add(core, new T.TorusGeometry(0.155, 0.02, 8, 28).rotateX(PI / 2), scaleM(1.15, 1, 0.8, 0, 0.578, 0), WHITE);
  add(core, new T.TorusGeometry(0.205, 0.017, 8, 28).rotateX(PI / 2), scaleM(1.15, 1, 0.8, 0, 0.22, 0), SAGE);
  const SL_N = 12, SL_R = 3, slBase = core.p.length / 3;           // two sleeves x 3 rings x 12 verts, positions rewritten every frame
  for (let s = 0; s < 2; s++) for (let r = 0; r < SL_R; r++) for (let j = 0; j < SL_N; j++) { core.p.push(0, 0, 0); core.n.push(0, 1, 0); core.uv.push(j / SL_N * 0.35 / SZ, r * 0.05 / SZ); core.c.push(1, 1, 1); }
  for (let s = 0; s < 2; s++) for (let r = 0; r < SL_R - 1; r++) for (let j = 0; j < SL_N; j++) {
    const a = slBase + s * SL_R * SL_N + r * SL_N + j, b = slBase + s * SL_R * SL_N + r * SL_N + (j + 1) % SL_N; core.i.push(a, b, a + SL_N, b, b + SL_N, a + SL_N); }
  const coreGeo = mk(core); coreGeo.attributes.position.setUsage(T.DynamicDrawUsage); coreGeo.attributes.normal.setUsage(T.DynamicDrawUsage);
  const coreMesh = new T.Mesh(coreGeo, linen); coreMesh.frustumCulled = false; coreMesh.castShadow = false; inner.add(coreMesh);
  // lap drape: an elliptic arch over both thighs from the torso hem to the knees, with a rolled hem
  const lapA = acc(), LZ = 12, LA = 18, lp = lapA;
  for (let r = 0; r <= LZ; r++) { const t = r / LZ, z = 0.02 + t * 0.44, rx = 0.247 - 0.057 * t, ry = 0.13 - 0.03 * t, y0 = 0.04 - 0.01 * t;
    for (let j = 0; j <= LA; j++) { const th = j / LA * PI, c = Math.cos(th), s = Math.sin(th), nx = c / rx, ny = s / ry, nl = Math.hypot(nx, ny);
      lp.p.push(c * rx, y0 + s * ry, z); lp.n.push(nx / nl, ny / nl, 0); lp.uv.push(c * rx / SZ + z * 0.5 / SZ, (y0 + s * ry + z) / SZ); lp.c.push(1, 1, 1); } }
  for (let r = 0; r < LZ; r++) for (let j = 0; j < LA; j++) { const a = r * (LA + 1) + j, b = a + 1, c = a + LA + 1, d = c + 1; lp.i.push(a, c, b, b, c, d); }
  add(lapA, new T.TorusGeometry(1, 0.013 / 0.19, 8, 20, PI), scaleM(0.19, 0.1, 1, 0, 0.03, 0.46), WHITE);
  const lapMesh = new T.Mesh(mk(lapA), linen); lapMesh.frustumCulled = false; lapMesh.castShadow = false; inner.add(lapMesh);
  // standing skirt to just above the knees, hem visible when looking down
  const skA = acc();
  add(skA, lathe([[0.22, 0.90], [0.23, 0.80], [0.235, 0.68], [0.235, 0.54]]), scaleM(1.15, 1, 0.8), WHITE);
  add(skA, new T.TorusGeometry(0.235, 0.014, 8, 28).rotateX(PI / 2), scaleM(1.15, 1, 0.8, 0, 0.54, 0), WHITE);
  const skirtMesh = new T.Mesh(mk(skA), linen); skirtMesh.frustumCulled = false; skirtMesh.castShadow = false; skirtMesh.visible = false; inner.add(skirtMesh);

  // worn towels (extra, not part of the 4-call body)
  const towelM = new T.MeshStandardMaterial({ color: 0x9fb89a, roughness: 1, side: T.DoubleSide });
  const towelW = new T.Mesh(new T.CylinderGeometry(0.22, 0.22, 0.95, 18, 1, true), towelM); towelW.scale.set(1.15, 1, 0.85); towelW.visible = false; you.add(towelW);
  const drapeM = new T.MeshStandardMaterial({ color: 0xe2bcb2, roughness: 1, side: T.DoubleSide });
  const drape = new T.Mesh(new T.CylinderGeometry(0.25, 0.25, 0.15, 18, 1, true, 0.35 * PI, 1.3 * PI), drapeM);   // over the shoulders and back, open at the front (looking down shows your lap, not a ring of towel) drape.visible = false; you.add(drape);

  // ------------------------------------------------------------------ hands: flat palm, heel and thenar pad, four 3-joint fingers on a
  // knuckle arc with a little fan, a 3-joint thumb, curl
  const fa = new V3(), fb = new V3(), fc = new V3(), n0 = new V3(), nn = new V3(), ac = new V3(), td = new V3(), pc = new V3(), t1 = new V3(), fd = new V3();
  const FX = [0.0275, 0.0095, -0.0085, -0.0250], FZ = [0.047, 0.051, 0.047, 0.039], FSP = [0.06, 0.01, -0.04, -0.10];
  const F1 = [0.040, 0.044, 0.040, 0.031], F2 = [0.025, 0.029, 0.027, 0.019], F3 = [0.021, 0.022, 0.021, 0.018], FR = [0.0086, 0.0088, 0.0083, 0.0073], FC = [0.9, 1, 1.08, 1.16];
  const bend = (o, from, a, len) => o.copy(from).addScaledVector(fd, Math.cos(a) * len).addScaledVector(nn, Math.sin(a) * len);
  // palm centre p, hand direction f (unit, you-local), s = +1 left hand / -1 right hand, curl 0..1, roll radians (0 palm down, PI/2 palm inward)
  function hand(p, f, s, curl, roll) {
    n0.set(0, -1, 0); n0.addScaledVector(f, -n0.dot(f)); if (n0.lengthSq() < 0.04) n0.set(0, 0, 1).addScaledVector(f, -f.z); n0.normalize();
    const ph = -s * roll, cs = Math.cos(ph), sn = Math.sin(ph);
    nn.crossVectors(f, n0).multiplyScalar(sn).addScaledVector(n0, cs).normalize();                 // palm normal
    ac.crossVectors(nn, f).normalize(); td.copy(ac).multiplyScalar(s);                              // ac: right-handed across axis, td: toward the thumb
    ell(p, ac, nn, f, 0.040, 0.0135, 0.050);                                                        // palm
    pc.copy(p).addScaledVector(f, -0.046).addScaledVector(nn, -0.002); ell(pc, ac, nn, f, 0.0265, 0.0185, 0.032);   // heel of the hand into the wrist
    for (let i = 0; i < 4; i++) {
      const sp = FSP[i] * (1 - 0.8 * curl), c = Math.min(1.15, (0.10 + curl) * FC[i]), a1 = c * 1.25 - 0.05, a2 = a1 + c * 1.5, a3 = a2 + c * 0.95, r = FR[i];
      fd.copy(f).multiplyScalar(Math.cos(sp)).addScaledVector(td, Math.sin(sp));
      pc.copy(p).addScaledVector(f, FZ[i]).addScaledVector(td, FX[i]).addScaledVector(nn, -0.003);
      bend(fa, pc, a1, F1[i]); bend(fb, fa, a2, F2[i]); bend(fc, fb, a3, F3[i]);
      sph(pc, r * 1.12); seg(pc, fa, r); sph(fa, r * 0.90); seg(fa, fb, r * 0.89); sph(fb, r * 0.80); seg(fb, fc, r * 0.79); sph(fc, r * 0.70);
    }
    // thumb: metacarpal under the thenar pad, then two joints that fold across the palm as the hand curls
    pc.copy(p).addScaledVector(td, 0.026).addScaledVector(f, -0.028).addScaledVector(nn, 0.003);
    t1.set(0, 0, 0).addScaledVector(f, 0.74).addScaledVector(td, 0.56).addScaledVector(nn, 0.08 + 0.30 * curl).normalize(); fa.copy(pc).addScaledVector(t1, 0.040);
    fd.copy(pc).addScaledVector(t1, 0.017).addScaledVector(nn, 0.002); ell(fd, ac, nn, f, 0.017, 0.0125, 0.027);
    t1.set(0, 0, 0).addScaledVector(f, 0.90).addScaledVector(td, 0.30 - 0.5 * curl).addScaledVector(nn, 0.10 + 0.5 * curl).normalize(); fb.copy(fa).addScaledVector(t1, 0.031);
    t1.set(0, 0, 0).addScaledVector(f, 0.94).addScaledVector(td, 0.16 - 0.7 * curl).addScaledVector(nn, 0.12 + 0.7 * curl).normalize(); fc.copy(fb).addScaledVector(t1, 0.026);
    sph(pc, 0.0122); seg(pc, fa, 0.0120); sph(fa, 0.0107); seg(fa, fb, 0.0105); sph(fb, 0.0094); seg(fb, fc, 0.0092); sph(fc, 0.0082);
  }

  // ------------------------------------------------------------------ API
  const rollOf = p => p === undefined || p === 'down' ? 0 : p === 'in' ? PI / 2 : p === 'up' ? PI : p === 'out' ? -PI / 2 : +p || 0;
  const hs = { L: { tgt: null, e: 0, on: false, curl: 0.3, roll: 0, last: new V3() }, R: { tgt: null, e: 0, on: false, curl: 0.3, roll: 0, last: new V3() } };
  const held = { name: null }, rel = { pr: null, t: 0, from: new V3() };
  LB.bodyPose = (name, dur) => {
    if (name === 'hidden') { pose.hidden = true; inner.visible = false; you.pose = name; return; }
    const snap = pose.hidden; pose.hidden = false; inner.visible = true; you.pose = name; pose.name = name;
    from.set(cur); fillTarget(name, tgt); pose.dur = snap ? 0 : (dur === undefined ? 0.6 : dur); pose.k = pose.dur > 0 ? 0 : 1;
    if (pose.k >= 1) cur.set(tgt);
  };
  LB.bodyHand = (side, target, opts) => { const h = hs[side === 'L' ? 'L' : 'R']; if (target) { h.tgt = target; h.on = true; h.curl = opts && opts.curl !== undefined ? opts.curl : 0.3; h.roll = rollOf(opts && opts.palm); } else h.on = false; };
  LB.youHold = (name, side) => {
    if (held.name && LB.prop[held.name]) {
      const pr = LB.prop[held.name];
      if (pr.park === 'hidden' || !pr.park) { pr.holder = null; pr.hand = null; } else { rel.pr = pr; rel.t = 0; rel.from.copy(pr.obj.position); }
    }
    held.name = name && LB.prop[name] ? name : null;
    if (held.name) { const pr = LB.prop[held.name]; if (rel.pr === pr) rel.pr = null; pr.holder = 'you'; pr.hand = side || 'both'; }
  };
  // Your own body (arms, legs, towel) is only drawn when you sit in the tub, hold the tea, or stand at the sinks and mirror (writing and wiping there); walking about or sitting on the settee, looking down shows nothing of you.
  const towelOn = { wrap: false, drape: false }, bodyShown = () => { const n = pose.name || '', sinks = P.x < 1.4 && P.z > 2.2 && P.z < 4.8; return /^tub/.test(n) || n === 'setteeCup' || n === 'setteeReach' || sinks; };
  LB.towel = (on, which) => { if ((which || 'wrap') === 'wrap') towelOn.wrap = !!on; else towelOn.drape = !!on; };

  // ------------------------------------------------------------------ per frame
  const sh = [new V3(), new V3()], el = [new V3(), new V3()], wr = [new V3(), new V3()], pa = [new V3(), new V3()], kn = [new V3(), new V3()], an = [new V3(), new V3()], to = [new V3(), new V3()];
  const hipL = [new V3(), new V3()], hd = [new V3(), new V3()], fX = new V3(), fF = new V3(), fD = new V3(), fO = new V3(), fF2 = new V3(), fD2 = new V3(), fdir = new V3(), ex = new V3(), ey = new V3(), cp = new V3(), cs = new V3(), cr = new V3(), cw = new V3(), ref = new V3(), tp = new V3();
  const sleeve = (s, a, b, oy, on, oz) => {                     // a shoulder, b elbow (you-local); writes the sleeve rings into the core geometry (core-local = local - oy)
    const pos = coreGeo.attributes.position, nor = coreGeo.attributes.normal; fdir.subVectors(b, a); const len = fdir.length(); fdir.multiplyScalar(1 / (len || 1));
    ref.set(0, 0, 1); if (Math.abs(fdir.z) > 0.9) ref.set(1, 0, 0); ex.crossVectors(fdir, ref).normalize(); ey.crossVectors(fdir, ex);
    const base = slBase + s * SL_R * SL_N, ts = [-0.02, len * 0.2, len * 0.4], rs = [0.046, 0.044, 0.048];
    for (let r = 0; r < SL_R; r++) for (let j = 0; j < SL_N; j++) {
      const ph = j / SL_N * PI * 2, c = Math.cos(ph), sn = Math.sin(ph), k = base + r * SL_N + j, rr = on ? rs[r] : 0;
      cp.copy(a).addScaledVector(fdir, ts[r]); const nxv = ex.x * c + ey.x * sn, nyv = ex.y * c + ey.y * sn, nzv = ex.z * c + ey.z * sn;
      pos.setXYZ(k, cp.x + nxv * rr, cp.y - oy + nyv * rr, cp.z - oz + nzv * rr); nor.setXYZ(k, nxv, nyv, nzv);
    }
  };
  let wigT = 0;
  const TX = [0.0275, 0.0095, -0.0055, -0.0195, -0.0320], TF = [0.172, 0.171, 0.163, 0.152, 0.139], TRX = [0.0135, 0.0095, 0.0090, 0.0085, 0.0080], TRF = [0.022, 0.017, 0.016, 0.014, 0.0125], TD = [0.0115, 0.0092, 0.0087, 0.0082, 0.0077];
  return {
    update(dt, t) {
      const a = LB.anchors && LB.anchors[sc.anchor];
      const seated = sc.on && (sc.anchor === 'tub' || sc.anchor === 'settee') && you.pose !== 'stand' && you.pose !== 'hidden';
      if (seated) you.position.set(sc.seat.x, sc.anchor === 'settee' ? 0.44 : (a ? a.ground : -0.46), sc.seat.z);
      else you.position.set(P.x, P.y, P.z);
      you.rotation.y = (seated ? sc.seat.yaw : P.yaw) - PI;
      you.updateMatrixWorld(true);
      waterU.value = LB.waterY !== undefined ? LB.waterY : -0.12;
      // ease toward the pose target
      if (pose.k < 1) { pose.k = Math.min(1, pose.k + dt / pose.dur); const w = pose.k * pose.k * (3 - 2 * pose.k); for (let i = 0; i < NS; i++) cur[i] = from[i] + (tgt[i] - from[i]) * w; }
      const oy = cur[30], lean = cur[31], wig = cur[32], standing = oy > 0.41, arms = pose.name !== 'stand';
      skin.roughness = 0.6 - 0.2 * Math.max(0, Math.min(1, you.wet || 0));
      // torso (shared)
      J.head.set(0, 0.86 + oy * 0.926 - 0.04 * lean, -0.02 + 0.12 * lean); J.chest.set(0, 0.42 + oy, 0.05 * lean);
      you.localToWorld(J.head); you.localToWorld(J.chest);
      wigT += dt * 9;
      for (let i = 0; i < 2; i++) {
        const s = i === 0 ? 1 : -1, k = i === 0 ? 'L' : 'R', b = i * 15;
        sh[i].set(s * 0.19, 0.58 + oy - 0.02 * lean, -0.02 + 0.14 * lean); hipL[i].set(s * 0.10, 0.08 + oy * 1.06, 0.02);
        el[i].set(cur[b], cur[b + 1], cur[b + 2]); wr[i].set(cur[b + 3], cur[b + 4], cur[b + 5]);
        hd[i].set(cur[37 + i * 3], cur[38 + i * 3], cur[39 + i * 3]).normalize(); pa[i].copy(wr[i]).addScaledVector(hd[i], 0.05);
        kn[i].set(cur[b + 6], cur[b + 7], cur[b + 8]); an[i].set(cur[b + 9], cur[b + 10], cur[b + 11]); to[i].set(cur[b + 12], cur[b + 13], cur[b + 14]);
        if (wig > 0.01) { const ph = 0.2 * wig * Math.sin(wigT + s * 1.7), cph = Math.cos(ph), sph2 = Math.sin(ph), dy = to[i].y - an[i].y, dz = to[i].z - an[i].z;
          to[i].y = an[i].y + dy * cph - dz * sph2; to[i].z = an[i].z + dy * sph2 + dz * cph; }
        J['shoulder' + k].copy(sh[i]); J['hip' + k].copy(hipL[i]); J['elbow' + k].copy(el[i]); J['wrist' + k].copy(wr[i]); J['hand' + k].copy(pa[i]);
        J['knee' + k].copy(kn[i]); J['ankle' + k].copy(an[i]); J['toe' + k].copy(to[i]);
        for (const nm of ['shoulder', 'hip', 'elbow', 'wrist', 'hand', 'knee', 'ankle', 'toe']) you.localToWorld(J[nm + k]);
      }
      // instances
      nSeg = 0; nSph = 0;
      // the neckline: a flat skin oval closing the wrap's collar, so looking down shows your upper chest, not the inside of a linen tube
      _s.set(0.172, 0.03, 0.118); tp.set(0, 0.566 + oy, 0.1 * lean); _m.compose(tp, _id, _s); balls.setMatrixAt(nSph++, _m);
      for (let i = 0; i < 2; i++) {
        const s = i === 0 ? 1 : -1;
        if (arms) {
          seg(sh[i], el[i], 0.036); seg(el[i], wr[i], 0.0315); sph(el[i], 0.034);
          hand(pa[i], hd[i], s, cur[33 + i], cur[35 + i]);
        }
        seg(kn[i], an[i], 0.043); sph(kn[i], 0.05); sph(an[i], 0.038);
        fdir.subVectors(an[i], kn[i]).normalize(); _q.setFromUnitVectors(_up, fdir); _s.set(0.05, 0.13, 0.052); tp.copy(kn[i]).addScaledVector(fdir, 0.15); _m.compose(tp, _q, _s); balls.setMatrixAt(nSph++, _m);   // calf
        // foot: heel, instep, ball, outer edge, ankle bones and five toes, on a sole frame (fX across, fF heel to toe, fD up through the instep)
        fdir.subVectors(to[i], an[i]).normalize(); ex.set(1, 0, 0).addScaledVector(fdir, -fdir.x).normalize(); ey.crossVectors(fdir, ex);
        fF.copy(fdir).multiplyScalar(0.963).addScaledVector(ey, 0.267); fD.copy(ey).multiplyScalar(0.963).addScaledVector(fdir, -0.267); fX.crossVectors(fD, fF);
        fO.copy(an[i]).addScaledVector(fD, -0.062);
        const inn = -s, at = (x, f, d) => tp.copy(fO).addScaledVector(fX, x).addScaledVector(fF, f).addScaledVector(fD, d);
        ell(at(0, -0.020, 0.031), fX, fD, fF, 0.031, 0.031, 0.040);
        fF2.copy(fF).multiplyScalar(0.94).addScaledVector(fD, -0.34); fD2.copy(fD).multiplyScalar(0.94).addScaledVector(fF, 0.34);
        ell(at(inn * 0.003, 0.058, 0.040), fX, fD2, fF2, 0.033, 0.029, 0.082);
        ell(at(inn * 0.002, 0.126, 0.021), fX, fD, fF, 0.046, 0.021, 0.044);
        ell(at(-inn * 0.012, 0.055, 0.015), fX, fD, fF, 0.028, 0.015, 0.072);
        sph(at(inn * 0.030, 0.0, 0.066), 0.0105); sph(at(-inn * 0.029, -0.004, 0.057), 0.0095);
        for (let j = 0; j < 5; j++) {
          const wg = wig * 0.006 * Math.sin(wigT * 1.2 + j * 0.9 + s);
          ell(at(inn * TX[j], TF[j], TD[j] + 0.002 + wg), fX, fD, fF, TRX[j], TD[j], TRF[j]);
        }
        sleeve(i, sh[i], el[i], oy, arms, 0.1 * lean);
      }
      // first-person hands
      for (const k of ['L', 'R']) {
        const h = hs[k]; h.e += (h.on ? 1 : -1) * dt / 0.35; h.e = Math.max(0, Math.min(1, h.e));
        if (h.on && h.tgt) h.last.copy(h.tgt);
        if (h.e <= 0) continue;
        const cam = LB.camera, sx = k === 'L' ? -0.20 : 0.20, w = h.e * h.e * (3 - 2 * h.e); cam.updateMatrixWorld();
        cs.set(sx, -0.24, -0.30); cam.localToWorld(cs); you.worldToLocal(cs);
        cr.set(sx * 0.8, -0.30, -0.30); cam.localToWorld(cr); you.worldToLocal(cr);
        cw.copy(h.last); you.worldToLocal(cw); cw.sub(cr).multiplyScalar(w).add(cr);                      // palm
        fdir.subVectors(cw, cs).normalize(); wr[0].copy(cw).addScaledVector(fdir, -0.05);
        seg(cs, wr[0], 0.030); hand(cw, fdir, k === 'L' ? 1 : -1, h.curl, h.roll);
      }
      limbs.count = nSeg; balls.count = nSph; limbs.instanceMatrix.needsUpdate = true; balls.instanceMatrix.needsUpdate = true;
      coreGeo.attributes.position.needsUpdate = true; coreGeo.attributes.normal.needsUpdate = true;
      const shown = bodyShown() && !pose.hidden; inner.visible = shown; towelW.visible = towelOn.wrap && shown; drape.visible = towelOn.drape && shown;
      const tw = towelW.visible;
      // on the settee the towel wraps the torso from the seat to under the arms (local 0.04 to 0.56), the linen lap drape stays over the
      // thighs, and the rose drape sits on the shoulders: the camera (eye 1.24 = seat 0.44 + 0.80) is always above the cloth, never in it
      const onSettee = seated && sc.anchor === 'settee';
      coreMesh.position.set(0, oy, 0.1 * lean); lapMesh.visible = !standing && (!tw || onSettee); skirtMesh.visible = standing && !tw;
      towelW.scale.y = onSettee ? 0.55 : 1; towelW.position.set(0, onSettee ? 0.30 : 0.925, 0); drape.position.set(0, onSettee ? 0.60 : 1.37, 0);
      // what you hold
      if (held.name) {
        const pr = LB.prop[held.name];
        if (pr && pr.holder === 'you') { pr.obj.visible = true; const p = pr.obj.position;
          if (pr.hand === 'L') p.copy(J.handL); else if (pr.hand === 'R') p.copy(J.handR); else p.addVectors(J.handL, J.handR).multiplyScalar(0.5);
          p.y += 0.03; }
        else held.name = null;
      }
      if (rel.pr) {                                           // let go: glide back to the park in 0.4 s, then FIGURES takes it over
        rel.t += dt / 0.4; const pr = rel.pr, pk = pr.park;
        if (rel.t >= 1 || !pk || pk === 'hidden') { pr.holder = null; pr.hand = null; rel.pr = null; }
        else { const w = rel.t * rel.t * (3 - 2 * rel.t); pr.obj.position.set(rel.from.x + (pk.x - rel.from.x) * w, rel.from.y + (pk.y - rel.from.y) * w, rel.from.z + (pk.z - rel.from.z) * w); }
      }
    },
    onMood() {},
    dispose() { if (held.name && LB.prop[held.name]) { LB.prop[held.name].holder = null; LB.prop[held.name].hand = null; } if (rel.pr) { rel.pr.holder = null; rel.pr = null; } },
  };
};
})();
