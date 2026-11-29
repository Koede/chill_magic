// Lantern Bath module BODY: the player's own body (LB.you): a man's bare chest, arms, hands, legs and feet from the free VRoid sample
// model HairSample Male (CC0, built by web/bedroom/tools/build-bedfolk.mjs player body; see web/shared/folk/CREDITS.md), a linen
// wrap tied at the waist, the towels you wear, and what you hold. LB.you.joints are world points updated every frame for WATER and
// SCENE (CONTRACT.md 4.4). The pose tables below give targets for the elbows, wrists, knees, ankles and toes; each frame the model's
// skeleton is reset to its bind pose and bent to them (two-bone reach for each arm and leg, the elbow or knee toward its target, the
// hand turned to its direction and palm roll, the fingers curled). The head is not part of the file, and the neck is folded away so
// looking down never shows into it. Draw calls: the skinned body, the waist wrap, and the lap drape or the standing skirt; the sage
// towel and rose drape are extra, and only exist while worn.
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
    cup: { e: L(.24, .38, .12), w: L(.105, .52, .30), c: 0.36, r: 1.35, h: L(-.24, .12, 1) },        // palms facing in around the cup, raised into view (eye 1.24)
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
        .replace('#include <project_vertex>', '#include <project_vertex>\n#ifdef USE_INSTANCING\nvWY = (modelMatrix * instanceMatrix * vec4(transformed, 1.0)).y;\n#else\nvWY = (modelMatrix * vec4(transformed, 1.0)).y;\n#endif');   // after skinning, so the skinned body tints where it really is
      let f = sh.fragmentShader.replace('#include <common>', '#include <common>\nvarying float vWY;\nuniform float uWaterY;')
        .replace('#include <color_fragment>', '#include <color_fragment>\n{ float wd = vWY - uWaterY; if (wd < 0.0) diffuseColor.rgb *= 0.62 * vec3(0.78, 1.05, 1.05); if (abs(wd) < 0.005) diffuseColor.rgb *= 0.8; }');
      if (skin) f = f.replace('#include <roughnessmap_fragment>', '#include <roughnessmap_fragment>\nif (vWY < uWaterY) roughnessFactor *= 0.6;');
      sh.fragmentShader = f;
    };
    mat.customProgramCacheKey = () => 'lbbody' + (skin ? 's' : 'l');
    return mat;
  }
  const V3 = T.Vector3, Q = T.Quaternion;
  const linen = waterPatch(E.mat('rough_linen', { size: 0.5, c: 0xefe6d4 }).clone(), false);
  linen.color.setHex(0xfff4e2); linen.emissive.setHex(0x3a3020); linen.emissiveIntensity = 0.55; linen.side = T.DoubleSide; linen.vertexColors = true;
  let skinMat = null;

  // ------------------------------------------------------------------ the body model (loaded once, async; until then only the cloth shows)
  const M = { ok: false, root: null, bone: {}, rest: [], bones: [], H: {} };
  const bk = n => M.bone['J_Bip_' + n];
  (function loadBody() {
    const b64 = window.BEDFOLK && window.BEDFOLK['player-body'];
    if (!b64 || !T.GLTFLoader) { console.warn('[LB body] no player-body model; only the wrap is drawn'); return; }
    new T.GLTFLoader().parse(Uint8Array.from(atob(b64), c => c.charCodeAt(0)).buffer, '', g => {
      if (!LB.alive) return;
      const root = new T.Group(); root.add(g.scene); g.scene.rotation.y = PI;      // the VRoid model faces -z; you face +z
      g.scene.traverse(x => {
        if (x.isBone) { M.bone[x.name] = x; M.bones.push(x); M.rest.push(x.quaternion.clone()); }
        if (x.isMesh) { x.frustumCulled = false; x.castShadow = false; x.receiveShadow = true;
          const m = x.material; m.metalness = 0; m.roughness = 0.6; m.emissive = new T.Color(0x3a1a12); m.emissiveIntensity = 0.2; waterPatch(m, true); skinMat = m; }
      });
      inner.add(root); M.root = root; root.updateMatrixWorld(true);
      M.hipY = bk('L_UpperLeg').getWorldPosition(new V3()).y;                         // 0.964 m in the file
      // hands: the finger axis and the palm normal (down in the bind pose) in hand-bone space, and the finger and thumb bones
      for (const sd of ['L', 'R']) {
        const hn = bk(sd + '_Hand'), wq = hn.getWorldQuaternion(new Q()).invert(), hp = hn.getWorldPosition(new V3());
        const fing = [], thumb = [];
        for (const f of ['Index', 'Middle', 'Ring', 'Little']) for (let j = 1; j <= 3; j++) fing.push([bk(sd + '_' + f + j), j, fing.length / 3 | 0]);
        for (let j = 1; j <= 3; j++) thumb.push(bk(sd + '_Thumb' + j));
        M.H[sd] = { finger: bk(sd + '_Middle1').getWorldPosition(new V3()).sub(hp).normalize().applyQuaternion(wq), palmN: new V3(0, -1, 0).applyQuaternion(wq),
          reach: bk(sd + '_Middle1').getWorldPosition(new V3()).distanceTo(hp), fing: fing.filter(f => f[0]), thumb: thumb.filter(Boolean) };
      }
      for (const sd of ['L', 'R']) {                                                   // feet: the toe axis and the shin direction (up the leg) in foot-bone space
        const ft = bk(sd + '_Foot'), wq = ft.getWorldQuaternion(new Q()).invert(), fp = ft.getWorldPosition(new V3());
        M.H[sd].toe = bk(sd + '_ToeBase').getWorldPosition(new V3()).sub(fp).normalize().applyQuaternion(wq);
        M.H[sd].shin = bk(sd + '_LowerLeg').getWorldPosition(new V3()).sub(fp).normalize().applyQuaternion(wq);
      }
      M.ok = true;
    }, e => console.warn('[LB body] model failed to load', e));
  })();

  // ------------------------------------------------------------------ the wrap: linen tied at the waist, a lap drape when seated, a skirt when standing
  const SZ = 0.5;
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
  const scaleM = (sx, sy, sz, x, y, z) => { const m = new T.Matrix4().makeScale(sx, sy, sz); m.setPosition(x || 0, y || 0, z || 0); return m; };
  const WHITE = [1, 1, 1], SAGE = [0.55, 0.78, 0.5];
  const lathe = pts => new T.LatheGeometry(pts.map(p => new T.Vector2(p[0], p[1])), 28);
  // waist: a band round the hips from the seat to just under the navel (hip joint at local y 0.08 + oy), rolled top, sage tie
  const wA = acc();
  add(wA, lathe([[0.172, -0.03], [0.170, 0.05], [0.160, 0.12], [0.152, 0.18], [0.150, 0.215]]), scaleM(1.0, 1, 0.80), WHITE);
  add(wA, new T.TorusGeometry(0.150, 0.013, 8, 28).rotateX(PI / 2), scaleM(1.0, 1, 0.80, 0, 0.215, 0), WHITE);
  add(wA, new T.TorusGeometry(0.160, 0.009, 8, 28).rotateX(PI / 2), scaleM(1.0, 1, 0.80, 0, 0.13, 0), SAGE);
  const waistMesh = new T.Mesh(mk(wA), linen); waistMesh.frustumCulled = false; waistMesh.castShadow = false; inner.add(waistMesh);
  // lap drape: an elliptic arch over both thighs from the waist to the knees, with a rolled hem
  const lapA = acc(), LZ = 12, LA = 18, lp = lapA;
  for (let r = 0; r <= LZ; r++) { const t = r / LZ, z = 0.02 + t * 0.40, rx = 0.215 - 0.04 * t, ry = 0.13 - 0.025 * t, y0 = 0.04 - 0.01 * t;
    for (let j = 0; j <= LA; j++) { const th = j / LA * PI, c = Math.cos(th), s = Math.sin(th), nx = c / rx, ny = s / ry, nl = Math.hypot(nx, ny);
      lp.p.push(c * rx, y0 + s * ry, z); lp.n.push(nx / nl, ny / nl, 0); lp.uv.push(c * rx / SZ + z * 0.5 / SZ, (y0 + s * ry + z) / SZ); lp.c.push(1, 1, 1); } }
  for (let r = 0; r < LZ; r++) for (let j = 0; j < LA; j++) { const a = r * (LA + 1) + j, b = a + 1, c = a + LA + 1, d = c + 1; lp.i.push(a, c, b, b, c, d); }
  add(lapA, new T.TorusGeometry(1, 0.013 / 0.175, 8, 20, PI), scaleM(0.175, 0.105, 1, 0, 0.03, 0.42), WHITE);
  const lapMesh = new T.Mesh(mk(lapA), linen); lapMesh.frustumCulled = false; lapMesh.castShadow = false; inner.add(lapMesh);
  // standing skirt from the waist to just above the knees, hem visible when looking down
  const skA = acc();
  add(skA, lathe([[0.155, 1.06], [0.175, 0.98], [0.205, 0.82], [0.22, 0.66], [0.225, 0.56]]), scaleM(1.05, 1, 0.8), WHITE);
  add(skA, new T.TorusGeometry(0.225, 0.014, 8, 28).rotateX(PI / 2), scaleM(1.05, 1, 0.8, 0, 0.56, 0), WHITE);
  add(skA, new T.TorusGeometry(0.155, 0.014, 8, 28).rotateX(PI / 2), scaleM(1.05, 1, 0.8, 0, 1.06, 0), WHITE);
  const skirtMesh = new T.Mesh(mk(skA), linen); skirtMesh.frustumCulled = false; skirtMesh.castShadow = false; skirtMesh.visible = false; inner.add(skirtMesh);

  // worn towels (extra): the sage towel round the waist, the rose drape over the shoulders and back
  const towelM = new T.MeshStandardMaterial({ color: 0x9fb89a, roughness: 1, side: T.DoubleSide });
  const towelW = new T.Mesh(new T.CylinderGeometry(0.205, 0.235, 0.5, 18, 1, true), towelM); towelW.scale.set(1.05, 1, 0.82); towelW.visible = false; you.add(towelW);
  const drapeM = new T.MeshStandardMaterial({ color: 0xe2bcb2, roughness: 1, side: T.DoubleSide });
  const drape = new T.Mesh(new T.CylinderGeometry(0.25, 0.25, 0.15, 18, 1, true, 0.35 * PI, 1.3 * PI), drapeM);   // open at the front: looking down shows your chest, not a ring of towel
  drape.visible = false; you.add(drape);

  // ------------------------------------------------------------------ bending the skeleton
  const qA = new Q(), qB = new Q(), qC = new Q(), vA = new V3(), vB = new V3(), vC = new V3(), vD = new V3(), vE = new V3(), vF = new V3(), vG = new V3();
  const XV = new V3(1, 0, 0), YV = new V3(0, 1, 0), ZV = new V3(0, 0, 1), m3 = new T.Matrix4(), m4 = new T.Matrix4();
  // rotate bone b so its world direction `from` turns to `to` (both unit, world)
  function turn(b, from, to) { qA.setFromUnitVectors(from, to); b.parent.getWorldQuaternion(qB); qC.copy(qB).invert(); b.quaternion.premultiply(qB).premultiply(qA).premultiply(qC); b.updateMatrixWorld(true); }
  function rotWorld(b, axis, ang) { qA.setFromAxisAngle(axis, ang); b.parent.getWorldQuaternion(qB); qC.copy(qB).invert(); b.quaternion.premultiply(qB).premultiply(qA).premultiply(qC); b.updateMatrixWorld(true); }
  // two bones (U, Lo) ending at En reach the world point `target`, bending toward the world point `bendAt`
  function solve2(U, Lo, En, target, bendAt) {
    U.getWorldPosition(vA); Lo.getWorldPosition(vB); En.getWorldPosition(vC); const a = vA.distanceTo(vB), c = vB.distanceTo(vC);
    vD.copy(target).sub(vA); const dist = Math.max(0.05, Math.min(vD.length(), (a + c) * 0.995)); vD.normalize();
    const a1 = (a * a - c * c + dist * dist) / (2 * dist), h = Math.sqrt(Math.max(0, a * a - a1 * a1));
    vE.copy(bendAt).sub(vA); vE.addScaledVector(vD, -vE.dot(vD)); if (vE.lengthSq() < 1e-8) vE.set(0, -1, 0); vE.normalize();
    vF.copy(vA).addScaledVector(vD, a1).addScaledVector(vE, h);                                         // the joint
    turn(U, vB.sub(vA).normalize(), vG.copy(vF).sub(vA).normalize());
    Lo.getWorldPosition(vB); En.getWorldPosition(vC); vG.copy(vA).addScaledVector(vD, dist); turn(Lo, vC.sub(vB).normalize(), vG.sub(vB).normalize());
  }
  // turn bone b so its local axis `ax` runs along f and its local axis `rf` (made square to ax) leans toward n (f, n unit, world)
  const bx = new V3(), by = new V3(), bz = new V3();
  function orient(b, ax, rf, f, n) {
    bx.copy(rf).addScaledVector(ax, -rf.dot(ax)).normalize(); bz.crossVectors(ax, bx); m3.makeBasis(ax, bx, bz);                          // bone-local frame
    by.copy(n).addScaledVector(f, -n.dot(f)).normalize(); bz.crossVectors(f, by); m4.makeBasis(f, by, bz);                                // world frame
    m4.multiply(m3.transpose()); qA.setFromRotationMatrix(m4);
    b.parent.getWorldQuaternion(qB); b.quaternion.copy(qB.invert().multiply(qA)); b.updateMatrixWorld(true);
  }
  const orientHand = (sd, f, n) => orient(bk(sd + '_Hand'), M.H[sd].finger, M.H[sd].palmN, f, n);
  // fingers: VRoid hands are bound flat, palm down; each finger curls about local z (more at the middle joint and toward the little
  // finger), the fingers close up sideways as they curl; the thumb swings in beside the index finger, drops toward the palm, then bends
  const HP = { f: [1.0, 1.35, 0.9], per: [0.93, 1.0, 1.05, 1.11], spread: [0.07, 0.0, -0.06, -0.13] };
  function curl(sd, c) {
    const H = M.H[sd], sg = sd === 'L' ? 1 : -1;
    for (const [b, j, fi] of H.fing) { if (j === 1) b.quaternion.multiply(qA.setFromAxisAngle(YV, sg * HP.spread[fi] * (0.4 + c))); b.quaternion.multiply(qA.setFromAxisAngle(ZV, sg * c * HP.per[fi] * HP.f[j - 1])); }
    H.thumb.forEach((b, i) => {
      if (i === 0) { b.quaternion.multiply(qA.setFromAxisAngle(YV, sg * (0.42 + 0.25 * c))); b.quaternion.multiply(qA.setFromAxisAngle(XV, -(0.18 + 0.4 * c))); }
      else b.quaternion.multiply(qA.setFromAxisAngle(YV, sg * (i === 1 ? 0.2 + 0.55 * c : 0.1 + 0.6 * c))); });
    bk(sd + '_Hand').updateMatrixWorld(true);
  }
  // palm normal for a hand direction f (unit, you-local), left s = +1, roll radians (0 palm down, PI/2 palm inward): the old hand frame
  const n0 = new V3();
  function palmNormal(f, s, roll, out) {
    n0.set(0, -1, 0); n0.addScaledVector(f, -n0.dot(f)); if (n0.lengthSq() < 0.04) n0.set(0, 0, 1).addScaledVector(f, -f.z); n0.normalize();
    const ph = -s * roll; return out.crossVectors(f, n0).multiplyScalar(Math.sin(ph)).addScaledVector(n0, Math.cos(ph)).normalize();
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
  const hipL = [new V3(), new V3()], hd = [new V3(), new V3()], wT = new V3(), eT = new V3(), fW = new V3(), nW = new V3(), nL = new V3(), cs = new V3(), cr = new V3(), cw = new V3(), fdir = new V3(), yq = new Q();
  let wigT = 0; const TUNE = LB._bodyTune = { z: -0.06, neck: 0.02 };      // hips a little behind the eye; the neck folded to 2% (tweak live from the console)
  // pose the skeleton to this frame's targets (all you-local; converted to world here)
  function bend(oy, lean, wig) {
    for (let i = 0; i < M.bones.length; i++) M.bones[i].quaternion.copy(M.rest[i]);
    M.root.position.set(0, 0.08 + oy * 1.06 - M.hipY, TUNE.z); M.root.updateMatrixWorld(true);
    bk('C_Neck').scale.setScalar(TUNE.neck);                                   // no head in the file: fold the neck away so looking down never shows into it
    you.getWorldQuaternion(yq);
    if (lean > 0.001) { rotWorld(bk('C_Spine'), vA.copy(XV).applyQuaternion(yq), 0.22 * lean); rotWorld(bk('C_Chest'), vA.copy(XV).applyQuaternion(yq), 0.12 * lean); }
    for (let i = 0; i < 2; i++) {
      const s = i === 0 ? 1 : -1, sd = i === 0 ? 'L' : 'R', h = hs[sd];
      // arm: the wrist to its target (or toward what a first-person hand reaches for), the elbow toward its target
      let w = 0; if (h.e > 0) w = h.e * h.e * (3 - 2 * h.e);
      eT.copy(el[i]); you.localToWorld(eT);
      if (w > 0) {
        cs.copy(sh[i]); you.localToWorld(cs); cw.lerpVectors(vB.copy(wr[i]).addScaledVector(hd[i], 0.05), you.worldToLocal(vC.copy(h.last)), w);   // palm, you-local
        fdir.subVectors(cw, sh[i]).normalize(); fdir.lerp(hd[i], 1 - w).normalize();
        wT.copy(cw).addScaledVector(fdir, -0.05); eT.copy(sh[i]).lerp(wT, 0.5); eT.x += s * 0.12; eT.y -= 0.15; you.localToWorld(eT);
        hd[i].copy(fdir); you.localToWorld(wT);
      } else { wT.copy(wr[i]); you.localToWorld(wT); }
      solve2(bk(sd + '_UpperArm'), bk(sd + '_LowerArm'), bk(sd + '_Hand'), wT, eT);
      fW.copy(hd[i]).applyQuaternion(yq); palmNormal(hd[i], s, w > 0 ? cur[35 + i] * (1 - w) + h.roll * w : cur[35 + i], nL); nW.copy(nL).applyQuaternion(yq);
      orientHand(sd, fW, nW); curl(sd, w > 0 ? cur[33 + i] * (1 - w) + h.curl * w : cur[33 + i]);
      // leg: the ankle to its target, the knee toward its target, the sole along the ankle-to-toe line
      wT.copy(an[i]); you.localToWorld(wT); eT.copy(kn[i]); you.localToWorld(eT);
      solve2(bk(sd + '_UpperLeg'), bk(sd + '_LowerLeg'), bk(sd + '_Foot'), wT, eT);
      const ft = bk(sd + '_Foot'), tb = bk(sd + '_ToeBase'); ft.getWorldPosition(vA); bk(sd + '_LowerLeg').getWorldPosition(vB);
      vC.copy(to[i]); you.localToWorld(vC); vC.sub(vA).normalize(); orient(ft, M.H[sd].toe, M.H[sd].shin, vC, vB.sub(vA).normalize());
      if (wig > 0.01) { tb.quaternion.multiply(qA.setFromAxisAngle(XV, 0.35 * wig * Math.sin(wigT * 1.2 + s))); tb.updateMatrixWorld(true); }
    }
  }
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
      const oy = cur[30], lean = cur[31], wig = cur[32], standing = oy > 0.41;
      if (skinMat) skinMat.roughness = 0.6 - 0.2 * Math.max(0, Math.min(1, you.wet || 0));
      // the pose targets, and the joints from them (replaced below by where the model's joints really are, once it is posed)
      J.head.set(0, 0.86 + oy * 0.926 - 0.04 * lean, -0.02 + 0.12 * lean); J.chest.set(0, 0.42 + oy, 0.05 * lean);
      you.localToWorld(J.head); you.localToWorld(J.chest);
      wigT += dt * 9;
      for (let i = 0; i < 2; i++) {
        const s = i === 0 ? 1 : -1, k = i === 0 ? 'L' : 'R', b = i * 15;
        sh[i].set(s * 0.15, 0.52 + oy - 0.02 * lean, -0.01 + 0.14 * lean); hipL[i].set(s * 0.084, 0.08 + oy * 1.06, 0.02);
        el[i].set(cur[b], cur[b + 1], cur[b + 2]); wr[i].set(cur[b + 3], cur[b + 4], cur[b + 5]);
        hd[i].set(cur[37 + i * 3], cur[38 + i * 3], cur[39 + i * 3]).normalize(); pa[i].copy(wr[i]).addScaledVector(hd[i], 0.05);
        kn[i].set(cur[b + 6], cur[b + 7], cur[b + 8]); an[i].set(cur[b + 9], cur[b + 10], cur[b + 11]); to[i].set(cur[b + 12], cur[b + 13], cur[b + 14]);
        J['shoulder' + k].copy(sh[i]); J['hip' + k].copy(hipL[i]); J['elbow' + k].copy(el[i]); J['wrist' + k].copy(wr[i]); J['hand' + k].copy(pa[i]);
        J['knee' + k].copy(kn[i]); J['ankle' + k].copy(an[i]); J['toe' + k].copy(to[i]);
        for (const nm of ['shoulder', 'hip', 'elbow', 'wrist', 'hand', 'knee', 'ankle', 'toe']) you.localToWorld(J[nm + k]);
      }
      for (const k of ['L', 'R']) {                                         // first-person hands ease in and out over 0.35 s
        const h = hs[k]; h.e += (h.on ? 1 : -1) * dt / 0.35; h.e = Math.max(0, Math.min(1, h.e)); if (h.on && h.tgt) h.last.copy(h.tgt); }
      const shown = bodyShown() && !pose.hidden; inner.visible = shown; towelW.visible = towelOn.wrap && shown; drape.visible = towelOn.drape && shown;
      if (shown && M.ok) {
        bend(oy, lean, wig);
        for (const k of ['L', 'R']) {
          bk(k + '_UpperArm').getWorldPosition(J['shoulder' + k]); bk(k + '_LowerArm').getWorldPosition(J['elbow' + k]); bk(k + '_Hand').getWorldPosition(J['wrist' + k]);
          bk(k + '_Middle1').getWorldPosition(J['hand' + k]).lerp(J['wrist' + k], 0.35);
          bk(k + '_UpperLeg').getWorldPosition(J['hip' + k]); bk(k + '_LowerLeg').getWorldPosition(J['knee' + k]); bk(k + '_Foot').getWorldPosition(J['ankle' + k]);
          (bk(k + '_ToeBase_end') || bk(k + '_ToeBase')).getWorldPosition(J['toe' + k]);
        }
      }
      const tw = towelW.visible;
      // on the settee the sage towel sits round the hips and the linen lap drape stays over the thighs; the rose drape sits on the
      // shoulders. The camera (eye 1.24 = seat 0.44 + 0.80) is always above the cloth, never in it
      const onSettee = seated && sc.anchor === 'settee';
      const bz = TUNE.z;                                      // the model's hips sit a little behind the eye; the cloth follows them
      waistMesh.position.set(0, oy * 1.06, bz); waistMesh.visible = !standing && !(tw && !onSettee); lapMesh.position.z = bz - 0.03; skirtMesh.position.z = bz;
      lapMesh.visible = !standing && (!tw || onSettee); skirtMesh.visible = standing && !tw;
      towelW.scale.y = onSettee ? 0.48 : 1; towelW.position.set(0, onSettee ? 0.13 : 0.80, bz); drape.position.set(0, onSettee ? 0.53 : 1.40, bz);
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
