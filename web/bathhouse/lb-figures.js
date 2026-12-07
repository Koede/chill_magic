// Lantern Bath module FIGURES: Elenwë and the second attendant (Wynn by default, or whoever addAttendant registers).
// Loading through Folk.load, holders, blended poses, walking and gliding, reach IK with lean and tilt, hands that turn and curl
// round what they hold, tool-tip targeting, pickup / handoff / return of props, gaze (head and eyes), blink, mouth, smile,
// breathing and hair sway, and Elenwë's swimsuit. See CONTRACT.md section 4.3.
//
// Elenwë's swimsuit is now a slate-blue crossed-halter bikini (style 'halter'; see HALTER_GLSL). The older sage sport suit is below for the others:
// an opaque, full-coverage sage bikini (athletic top: full cups, wide under-band, shoulder straps; high-waisted
// full-seat bottoms). It is a skinned shell over her body mesh, pushed out 4 mm along the normal, and its outline is a smooth mask
// evaluated per pixel in her rest pose (so the edges are clean curves, not the triangle steps of a mesh cut). It is never hidden:
// if it cannot be built, her own dress stays on instead.
// Wynn is loaded only through Folk.load(THREE, 'wynn', { height: 1.72, ghost: 0.62 }), in her own clothes. This module never touches
// her materials, renderOrder or depthWrite; it only moves her bones and her holder.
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
  const rr = (a, b) => a + Math.random() * (b - a);
  const ease = (v, to, rate, dt) => v + (to - v) * (1 - Math.exp(-rate * dt));
  const smooth = k => k * k * (3 - 2 * k);
  const wrapA = a => { while (a > PI) a -= 2 * PI; while (a < -PI) a += 2 * PI; return a; };

  // ------------------------------------------------------------ scratch (no allocation per frame)
  const vA = new T.Vector3(), vB = new T.Vector3(), vC = new T.Vector3(), vD = new T.Vector3(), vE = new T.Vector3(), vF = new T.Vector3(), vG = new T.Vector3(),
    vH = new T.Vector3(), vI = new T.Vector3(), vJ = new T.Vector3(), vK = new T.Vector3();
  const mA = new T.Matrix4(), mB = new T.Matrix4();
  const qA = new T.Quaternion(), qB = new T.Quaternion(), qC = new T.Quaternion(), qD = new T.Quaternion();
  const UP = new T.Vector3(0, 1, 0), DOWN = new T.Vector3(0, -1, 0), XV = new T.Vector3(1, 0, 0), YV = new T.Vector3(0, 1, 0), ZV = new T.Vector3(0, 0, 1);
  const eul = new T.Euler(), SIDES = ['L', 'R'];
  const turn = (b, from, to) => { qA.setFromUnitVectors(from, to); b.parent.getWorldQuaternion(qB); b.getWorldQuaternion(qC); b.quaternion.copy(qB.invert().multiply(qA).multiply(qC)); b.updateMatrixWorld(true); };
  const rotWorld = (b, axis, ang) => { qA.setFromAxisAngle(axis, ang); b.parent.getWorldQuaternion(qB); b.getWorldQuaternion(qC); b.quaternion.copy(qB.invert().multiply(qA).multiply(qC)); b.updateMatrixWorld(true); };
  // a direction in the figure's own terms (her left, up, her front) as a world vector, following her holder's yaw
  const figDir = (st, l, u, f, out) => out.set(FRONT * l, u, FRONT * f).normalize().applyQuaternion(st.holder.quaternion);

  // ------------------------------------------------------------ pose tables ({ Bone: [her left, up, her front] }, parents before children)
  // hip: height of the hip joint over the support surface (null: standing on it). The figures' rest pose is arms-down (A-pose).
  const legs = (ul, ll, ft) => [['L_UpperLeg', ul[0], ul[1], ul[2]], ['R_UpperLeg', -ul[0], ul[1], ul[2]], ['L_LowerLeg', ll[0], ll[1], ll[2]], ['R_LowerLeg', -ll[0], ll[1], ll[2]],
    ['L_Foot', ft[0], ft[1], ft[2]], ['R_Foot', -ft[0], ft[1], ft[2]]];
  const arms = (ua, la, ha) => [['L_UpperArm', ua[0], ua[1], ua[2]], ['R_UpperArm', -ua[0], ua[1], ua[2]], ['L_LowerArm', la[0], la[1], la[2]], ['R_LowerArm', -la[0], la[1], la[2]],
    ['L_Hand', ha[0], ha[1], ha[2]], ['R_Hand', -ha[0], ha[1], ha[2]]];
  const torso = (sp, ch, uc, nk) => [['C_Spine', 0, 1, sp], ['C_Chest', 0, 1, ch], ['C_UpperChest', 0, 1, uc], ['C_Neck', 0, 1, nk]];
  const ARMS = {
    stand: arms([.2, -1, .02], [.1, -1, .2], [.02, -1, .14]),                          // hanging loose at her sides
    sit: arms([.12, -1, .24], [-.08, -.42, 1], [-.05, -.55, 1]),                          // forearms along the thighs, hands on the knees
    kneel: arms([.2, -1, .18], [-.1, -.6, .8], [-.12, -.4, 1]),
  };
  const POSES = {
    stand: { hip: null, arms: 'stand', dirs: torso(.01, .0, .0, .04) },
    glide: { hip: null, arms: 'stand', dirs: torso(.02, 0, 0, .04).concat(legs([.03, -1, -.15], [0, -1, -.2], [0, -.75, .55])) },         // a ghost's legs trailing
    rimsit: { hip: 0.10, arms: 'sit', hair: true, dirs: torso(.12, .08, .04, .10).concat(legs([.06, -.08, 1], [0, -1, .08], [0, -.45, 1])) },
    sitpouf: { hip: 0.10, arms: 'sit', hair: true, dirs: torso(.05, .06, .04, .12).concat(legs([.08, -.05, 1], [.02, -1, .15], [0, -.4, 1])) },
    kneel: { hip: 'kneel', arms: 'kneel', hair: true, dirs: torso(.08, .04, 0, .05).concat(legs([.05, -.35, 1], [.03, -.06, -1], [0, -.25, -1])) },
    tallkneel: { hip: 0.50, arms: 'stand', dirs: torso(.03, .02, 0, .05).concat(legs([.06, -1, .05], [0, -.08, -1], [0, -.3, -1])) },
  };
  POSES.hoverkneel = POSES.kneel;
  const hipOf = (st, P) => P.hip === 'kneel' ? 0.22 * st.s / 1.1075 : P.hip;
  const CHILD = { C_Spine: 'C_Chest', C_Chest: 'C_UpperChest', C_UpperChest: 'C_Neck', C_Neck: 'C_Head', L_UpperArm: 'L_LowerArm', R_UpperArm: 'R_LowerArm',
    L_LowerArm: 'L_Hand', R_LowerArm: 'R_Hand', L_Hand: 'L_Middle1', R_Hand: 'R_Middle1', L_UpperLeg: 'L_LowerLeg', R_UpperLeg: 'R_LowerLeg',
    L_LowerLeg: 'L_Foot', R_LowerLeg: 'R_Foot', L_Foot: 'L_ToeBase', R_Foot: 'R_ToeBase' };
  function aim(st, dirs) {
    const b = st.bone;
    for (let i = 0; i < dirs.length; i++) { const d = dirs[i], k = d[0]; if (!b[k] || !b[CHILD[k]]) continue;
      b[k].getWorldPosition(vA); b[CHILD[k]].getWorldPosition(vB); turn(b[k], vB.sub(vA).normalize(), figDir(st, d[1], d[2], d[3], vC)); }
  }
  // Sitting or kneeling, her long hair would run through the seat: bend each strand back and up, joint by joint, so it rests above it.
  function layHair(st, P) {
    const b = st.bone; b.L_UpperLeg.getWorldPosition(vA); const floor = vA.y - hipOf(st, P) + 0.03;
    figDir(st, 0, 0, -1, vH);                                                                // her back
    const walk = bn => { const c = bn.children.find(x => x.isBone);
      if (c && /^HairJoint/.test(bn.name)) { bn.getWorldPosition(vA); c.getWorldPosition(vB); const len = vA.distanceTo(vB);
        if (len > 1e-4 && vB.y < floor) { vD.copy(vB).sub(vA).normalize(); vE.copy(vD); vE.y = Math.max(-1, Math.min(1, (floor - vA.y) / len));
          const hz = Math.sqrt(Math.max(0, 1 - vE.y * vE.y)); vF.set(vD.x, 0, vD.z); if (vF.lengthSq() < 1e-4) vF.copy(vH); vF.normalize().lerp(vH, 0.5).normalize();
          vE.set(vF.x * hz, vE.y, vF.z * hz).normalize(); turn(bn, vD, vE); } }
      for (const ch of bn.children) if (ch.isBone) walk(ch); };
    walk(b.C_Head);
  }

  // ------------------------------------------------------------ Elenwë's swimsuit (CONTRACT 7.3)
  // The mask, in her rest pose (model units, front is -z). Positive inside. arm = skin weight on arm and hand bones.
  const SUIT_GLSL = `
float suitD(vec3 p, float arm) {
  float ax = abs(p.x), y = p.y, bk = smoothstep(-0.03, 0.05, p.z);
  float neck = mix(1.262, 1.302, smoothstep(0.0, 0.045, ax));
  float edge = mix(mix(neck, 1.236, smoothstep(0.100, 0.128, ax)), 1.214, bk);
  float strap = 0.0175 - abs(ax - 0.0825);
  float top = min(y - 1.100, max(edge - y, strap));
  float waist = mix(0.990, 1.002, bk);
  float u = smoothstep(0.02, 0.15, ax);
  float leg = mix(mix(0.785, 0.915, u), mix(0.785, 0.845, u), bk);
  float bot = min(waist - y, y - leg);
  float armCut = (0.5 - arm) * 0.06 + step(1.24, y) * step(ax, 0.104);           // not on the shoulder top, where the strap runs
  return min(max(top, bot), armCut);
}
`;
  const sst = (a, b, x) => { const k = Math.max(0, Math.min(1, (x - a) / (b - a))); return k * k * (3 - 2 * k); }, mix = (a, b, k) => a + (b - a) * k;
  const suitDjs = (x, y, z, arm) => { const ax = Math.abs(x), bk = sst(-0.03, 0.05, z), neck = mix(1.262, 1.302, sst(0, 0.045, ax)),
    edge = mix(mix(neck, 1.236, sst(0.100, 0.128, ax)), 1.214, bk), strap = 0.0175 - Math.abs(ax - 0.0825), top = Math.min(y - 1.100, Math.max(edge - y, strap)),
    waist = mix(0.990, 1.002, bk), u = sst(0.02, 0.15, ax), leg = mix(mix(0.785, 0.915, u), mix(0.785, 0.845, u), bk), bot = Math.min(waist - y, y - leg);
    return Math.min(Math.max(top, bot), (0.5 - arm) * 0.06 + (y >= 1.24 && ax <= 0.104 ? 1 : 0)); };

  // Elenwë's crossed-halter bikini (slate blue): plunge-cut ruched cups joined by a thin string, straps crossing at the breastbone to the nape,
  // a thin back band, and a low high-leg brief. Same rest-space mask idea as above.
  const HALTER_GLSL = `
float sdSeg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
float suitD(vec3 p, float arm) {
  float ax = abs(p.x), y = p.y, bk = smoothstep(-0.03, 0.05, p.z);
  float inner = 0.012 + (y - 1.105) * 0.55;
  float hi = 1.20 + 0.04 * smoothstep(0.064, 0.135, ax);
  float cup = (bk < 0.45) ? min(min(y - 1.105, hi - y), min(ax - inner, 0.14 - ax)) : -1.0;
  float band = (max(bk, step(0.13, ax)) >= 0.35) ? (0.012 - abs(y - 1.165)) : -1.0;
  float str = (0.006 - abs(y - 1.112)) * 1.0; str = min(str, 0.04 - ax); str = (bk < 0.45) ? str : -1.0;
  float s1 = (0.0065 - sdSeg(p.xy, vec2(0.064, 1.20), vec2(-0.035, 1.31))), s2 = (0.0065 - sdSeg(p.xy, vec2(-0.064, 1.20), vec2(0.035, 1.31)));
  float st = (bk < 0.45) ? max(s1, s2) : -1.0;
  float ring = (bk + step(0.05, ax) >= 0.3) ? min(0.006 - abs(y - 1.31), 0.06 - ax) : -1.0;
  float top = max(max(cup, band), max(max(str, st), ring));
  float wF = 0.955 + 0.02 * smoothstep(0.0, 0.16, ax), waist = mix(wF, 0.985, bk);
  float u = smoothstep(0.03, 0.17, ax);
  float leg = mix(mix(0.80, 0.935, u), mix(0.80, 0.905, u), bk);
  float bot = min(waist - y, y - leg);
  float armCut = (0.5 - arm) * 0.06 + step(1.24, y) * step(ax, 0.104);
  return min(max(top, bot), armCut);
}
`;
  const hsst = sst;
  const sdSegJs = (px, py, ax_, ay, bx, by) => { const pax = px - ax_, pay = py - ay, bax = bx - ax_, bay = by - ay; const h = Math.max(0, Math.min(1, (pax * bax + pay * bay) / (bax * bax + bay * bay))); return Math.hypot(pax - bax * h, pay - bay * h); };
  const halterDjs = (x, y, z, arm) => { const ax = Math.abs(x), bk = sst(-0.03, 0.05, z), inner = 0.012 + (y - 1.105) * 0.55, hi = 1.20 + 0.04 * sst(0.064, 0.135, ax);
    const cup = bk >= 0.45 ? -1 : Math.min(y - 1.105, hi - y, ax - inner, 0.14 - ax) , band = (bk >= 0.35 || ax >= 0.13) ? 0.012 - Math.abs(y - 1.165) : -1;
    const str = bk < 0.45 ? Math.min(0.006 - Math.abs(y - 1.112), 0.04 - ax) : -1;
    const st = bk < 0.45 ? Math.max(0.0065 - sdSegJs(x, y, 0.064, 1.20, -0.035, 1.31), 0.0065 - sdSegJs(x, y, -0.064, 1.20, 0.035, 1.31)) : -1;
    const ring = (bk + (ax >= 0.05 ? 1 : 0)) >= 0.3 ? Math.min(0.006 - Math.abs(y - 1.31), 0.06 - ax) : -1;
    const top = Math.max(cup, band, str, st, ring), wF = 0.955 + 0.02 * sst(0, 0.16, ax), waist = mix(wF, 0.985, bk), u = sst(0.03, 0.17, ax),
      leg = mix(mix(0.80, 0.935, u), mix(0.80, 0.905, u), bk), bot = Math.min(waist - y, y - leg);
    return Math.min(Math.max(top, bot), (0.5 - arm) * 0.06 + (y >= 1.24 && ax <= 0.104 ? 1 : 0)); };

  // A white terry towel worn as a twisted bandeau and a short wrap skirt (Wynn's bath outfit). Same rest-space mask; DY lifts her proportions to Elenwë's.
  const TOWEL_GLSL = `
float suitD(vec3 p, float arm) {
  float ax = abs(p.x), y = p.y, bk = smoothstep(-0.03, 0.05, p.z);
  float top = min(y - 1.112, (1.222 - 0.014 * smoothstep(0.05, 0.0, ax) * (1.0 - bk)) - y);
  float hem = mix(0.80 + 0.08 * smoothstep(-0.10, 0.10, p.x), 0.82, bk);
  float bot = min(0.985 - y, y - hem);
  float armCut = (0.5 - arm) * 0.06;
  return min(max(top, bot), armCut);
}
`;
  const towelDjs = (x, y, z, arm) => { const ax = Math.abs(x), bk = sst(-0.03, 0.05, z), top = Math.min(y - 1.112, 1.222 - 0.014 * (1 - sst(0, 0.05, ax)) * (1 - bk) - y),
    hem = mix(0.80 + 0.08 * sst(-0.10, 0.10, x), 0.82, bk), bot = Math.min(0.985 - y, y - hem); return Math.min(Math.max(top, bot), (0.5 - arm) * 0.06); };
  function swimsuit(f, color, style, dy) {
    let body = null; f.scene.traverse(x => { if (x.isSkinnedMesh && /Body_00_SKIN/.test(x.material.name) && x.material.colorWrite !== false) body = x; });
    if (!body) throw new Error('no body mesh');
    const g0 = body.geometry, pos = g0.attributes.position, si = g0.attributes.skinIndex, sw = g0.attributes.skinWeight, ix = g0.index.array, bones = body.skeleton.bones;
    const armBone = bones.map(b => !!b && /UpperArm|LowerArm|Hand|Thumb|Index|Middle|Ring|Little/.test(b.name));
    const n = pos.count, arm = new Float32Array(n), d = new Float32Array(n), GET = ['getX', 'getY', 'getZ', 'getW'];
    for (let v = 0; v < n; v++) { let a = 0; for (let k = 0; k < 4; k++) if (armBone[si[GET[k]](v)]) a += sw[GET[k]](v); arm[v] = a; d[v] = (style === 'halter' ? halterDjs : style === 'towel' ? towelDjs : suitDjs)(pos.getX(v), pos.getY(v) - (dy || 0), pos.getZ(v), a); }
    const keep = []; for (let t = 0; t < ix.length; t += 3) { const a = ix[t], b = ix[t + 1], c = ix[t + 2]; if (Math.max(d[a], d[b], d[c]) > -0.02) keep.push(a, b, c); }
    const g = new T.BufferGeometry();
    for (const k of ['position', 'normal', 'uv', 'skinIndex', 'skinWeight']) if (g0.attributes[k]) g.setAttribute(k, g0.attributes[k]);
    g.setAttribute('aArm', new T.BufferAttribute(arm, 1)); g.setIndex(keep);
    const m = new T.MeshStandardMaterial({ color: color || (style === 'halter' ? 0x3f5c86 : 0x5b8a72), roughness: 0.85, metalness: 0, skinning: true });
    m.alphaToCoverage = true; m.extensions = { derivatives: true }; m.name = 'LB_swimsuit';
    m.onBeforeCompile = sh => {
      sh.vertexShader = 'attribute float aArm;\nvarying vec3 vRest;\nvarying float vArm;\n' + sh.vertexShader.replace('#include <begin_vertex>',
        '#include <begin_vertex>\nvRest = position - vec3(0.0, ' + (dy || 0).toFixed(4) + ', 0.0); vArm = aArm; transformed += normal * 0.004;\n');
      sh.fragmentShader = 'varying vec3 vRest;\nvarying float vArm;\n' + (style === 'halter' ? HALTER_GLSL : style === 'towel' ? TOWEL_GLSL : SUIT_GLSL) + sh.fragmentShader.replace('vec4 diffuseColor = vec4( diffuse, opacity );',
        'float sd = suitD(vRest, vArm); float sw = max(fwidth(sd), 1e-5); float sa = smoothstep(-sw, sw, sd); if (sa < 0.02) discard;\n' +
        (style === 'towel' ? 'float band = (0.93 + 0.07 * sin(vRest.x * 40.0 + vRest.y * 25.0)) * (1.0 - 0.14 * smoothstep(0.05, 0.0, length(vRest.xy - vec2(0.0, 1.17))) * step(vRest.z, 0.0)); float wb = 1.0;\n'
          : style === 'halter' ? 'float band = 1.0 - 0.10 * smoothstep(0.098, 0.125, abs(vRest.x)) * step(vRest.y, 1.25) * step(1.10, vRest.y) * step(vRest.z, 0.0) * (0.5 + 0.5 * sin(vRest.y * 380.0)); float wb = 1.0;\n'
          : 'float band = 1.0 - smoothstep(0.026, 0.032, vRest.y - 1.112); band *= step(1.06, vRest.y);\n' +
            'float wb = 1.0 - smoothstep(0.014, 0.019, mix(0.990, 1.002, smoothstep(-0.03, 0.05, vRest.z)) - vRest.y); wb *= step(vRest.y, 1.05);\n') +
        'vec4 diffuseColor = vec4( diffuse * (' + (style === 'halter' || style === 'towel' ? 'band' : 'mix(1.0, 0.76, band)') + ') * mix(1.0, 0.84, wb), sa' + (style === 'towel' ? ' * opacity' : '') + ' );\n');
    };
    const suit = new T.SkinnedMesh(g, m); suit.name = 'lb-swimsuit'; suit.bind(body.skeleton, body.bindMatrix);
    suit.frustumCulled = false; suit.castShadow = false; suit.receiveShadow = false;      // (a 4 mm shell would only collect the body's own shadow-map acne)
    body.parent.add(suit);
    LB.own(g); LB.own(m);
    return suit;
  }
  function ears(f) {
    const skin = new T.MeshStandardMaterial({ color: 0xf6dfd2, roughness: 0.7, emissive: 0x3a1a12, emissiveIntensity: 0.2 }); LB.own(skin);
    const geo = new T.ConeGeometry(0.03, 0.16, 14); LB.own(geo);
    for (const s of [-1, 1]) { const ear = new T.Mesh(geo, skin); ear.position.set(s * 0.115, 0.08, 0.022); ear.scale.set(1, 1, 0.4); ear.quaternion.setFromUnitVectors(UP, new T.Vector3(s * 0.8, 0.38, 0.46).normalize()); f.bone.J_Bip_C_Head.add(ear); }
    return skin;
  }

  // ------------------------------------------------------------ props (section 4.3)
  // Each prop's local origin is where the hand grips it. kind: vessel (lip on local +x, handle at the origin), tool (tip on local +y),
  // small (held in the palm), cloth (the towels, deformed in world space). anchor: the local point that sits on the park point.
  const pm = (c, r, metal) => { const m = new T.MeshStandardMaterial({ color: c, roughness: r === undefined ? 0.5 : r, metalness: metal || 0 }); LB.own(m); return m; };
  const geo = g => LB.own(g);
  const brassM = pm(0xb88a3a, 0.32, 1); brassM.envMapIntensity = 1.2;
  const walnutM = pm(0x4a2f1c, 0.55), bristleM = pm(0xd8c7a0, 0.95);
  function canvasTex(w, h, draw) { const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d'), w, h); const t = new T.CanvasTexture(c); LB.own(t); return t; }
  const soapTex = canvasTex(64, 64, (g, w, h) => { g.fillStyle = '#efe4c8'; g.fillRect(0, 0, w, h); for (let i = 0; i < 70; i++) { g.fillStyle = Math.random() < 0.5 ? 'rgba(150,120,80,0.45)' : 'rgba(110,140,90,0.4)'; g.fillRect(Math.random() * w, Math.random() * h, 1.5, 1.5); } });
  function roundedBox(w, h, d, r) { const g = new T.BoxGeometry(w, h, d, 6, 3, 5), p = g.attributes.position; const hx = w / 2 - r, hy = h / 2 - r, hz = d / 2 - r;
    for (let i = 0; i < p.count; i++) { const x = p.getX(i), y = p.getY(i), z = p.getZ(i), cx = Math.max(-hx, Math.min(hx, x)), cy = Math.max(-hy, Math.min(hy, y)), cz = Math.max(-hz, Math.min(hz, z));
      vA.set(x - cx, y - cy, z - cz); if (vA.lengthSq() > 1e-10) vA.setLength(r); p.setXYZ(i, cx + vA.x, cy + vA.y, cz + vA.z); }
    g.computeVertexNormals(); return g; }
  function lumpy(r, seed) { const g = new T.IcosahedronGeometry(r, 3), p = g.attributes.position; for (let i = 0; i < p.count; i++) { vA.set(p.getX(i), p.getY(i), p.getZ(i));
      const k = 1 + 0.08 * Math.sin(vA.x * 90 + seed) * Math.sin(vA.y * 80 + seed * 2) + 0.05 * Math.sin(vA.z * 140 + seed * 3); vA.multiplyScalar(k); vA.y *= 0.72; p.setXYZ(i, vA.x, vA.y, vA.z); }
    g.computeVertexNormals(); return g; }
  // a procedural brass jug (Wynn's, and the stand-in if a model fails): body by lathe, handle on -x, spout on +x
  function brassJug(h, mat) { const grp = new T.Group(), r = h * 0.36, pts = [];
    for (let i = 0; i <= 12; i++) { const k = i / 12; pts.push(new T.Vector2(r * (0.72 + 0.38 * Math.sin(k * PI * 0.95) - 0.22 * k * k), k * h)); }
    const body = new T.Mesh(geo(new T.LatheGeometry(pts, 22)), mat); body.position.x = r + 0.012; grp.add(body);
    const hd = new T.Mesh(geo(new T.TorusGeometry(h * 0.22, h * 0.035, 6, 14, PI)), mat); hd.rotation.z = PI / 2; hd.position.set(0.012, h * 0.55, 0); grp.add(hd);
    const sp = new T.Mesh(geo(new T.ConeGeometry(h * 0.09, h * 0.3, 10, 1, true)), mat); sp.rotation.z = -PI / 2 - 0.5; sp.position.set(2 * r + 0.02, h * 0.86, 0); grp.add(sp);
    grp.position.y = -h * 0.55; return { grp, lip: [2 * r + 0.06, h * 0.33, 0] }; }
  const P = {};
  function addProp(name, o) {
    const obj = new T.Group(); obj.name = 'lb-prop-' + name; G.add(obj);
    const pr = { name, obj, kind: o.kind, park: o.park, holder: null, hand: null, lip: null, tip: null, tipLen: o.tipLen || 0, grips: { R: new T.Vector3(), L: new T.Vector3() },
      curl: o.curl === undefined ? 0.6 : o.curl, curls: o.curls || null, tilt: 0, to: null, toYaw: 0, anchor: new T.Vector3().fromArray(o.anchor || [0, 0, 0]),
      parkQ: new T.Quaternion().setFromEuler(new T.Euler().fromArray(o.parkRot || [0, 0, 0])), claim: null, toTw: null, cloth: null };
    if (o.lip) { pr.lip = new T.Object3D(); pr.lip.position.fromArray(o.lip); obj.add(pr.lip); }
    if (o.kind === 'tool') { pr.tip = new T.Object3D(); pr.tip.position.set(0, pr.tipLen, 0); obj.add(pr.tip); }
    if (o.build) o.build(obj, pr);
    LB.prop[name] = P[name] = pr; return pr;
  }
  // a loaded model, scaled to height h, handle (minimum x) moved to the origin and gripped at gy of its height; its lip at the maximum x
  function loadVessel(pr, file, dir, h, gy, lipY, fallbackH) {
    const inner = new T.Group(); pr.obj.add(inner);
    const stand = () => { const j = brassJug(fallbackH || h, pm(0xe6dfd0, 0.35)); inner.add(j.grp); pr.lip.position.fromArray(j.lip); pr.anchor.set(-(fallbackH || h) * 0.36 - 0.012, -(fallbackH || h) * 0.55, 0); };
    if (!E.model) { stand(); return; }
    E.model(file, obj => { if (!obj || !alive) return; obj.updateMatrixWorld(true); const b = new T.Box3().setFromObject(obj), s = h / Math.max(1e-4, b.max.y - b.min.y);
      obj.scale.setScalar(s); obj.position.set(-b.min.x * s - 0.012, -b.min.y * s - h * gy, -(b.min.z + b.max.z) / 2 * s);
      obj.traverse(c => { if (c.isMesh) { c.castShadow = false; LB.own(c.geometry); const ms = Array.isArray(c.material) ? c.material : [c.material]; ms.forEach(m => { LB.own(m); if (m.map) LB.own(m.map); }); } });
      inner.add(obj); pr.lip.position.set((b.max.x - b.min.x) * s - 0.012, h * (lipY - gy), 0); pr.anchor.set((b.max.x - b.min.x) * s * 0.5 - 0.012, -h * gy, 0); }, { dir, fallback: () => { stand(); return null; } });
  }
  LB.prop = {};
  addProp('ewer', { kind: 'vessel', park: { x: 4.24, y: 0.18, z: 1.50, yaw: PI / 2 }, lip: [0.24, 0.1, 0], curl: 0.9, curls: [0.9, 1.0, 0.6] });
  loadVessel(P.ewer, 'jug_1', '../web/assets/textiles-wash/', 0.24, 0.55, 0.95);
  addProp('soap', { kind: 'small', park: { x: 4.24, y: 0.19, z: 1.70, yaw: 0.2 }, anchor: [0, -0.015, 0], curl: 0.45, build: obj => {
    const m = new T.MeshStandardMaterial({ color: 0xffffff, map: soapTex, roughness: 0.6 }); LB.own(m); const s = new T.Mesh(geo(roundedBox(0.08, 0.03, 0.055, 0.012)), m); s.castShadow = false; obj.add(s); } });
  addProp('sponge', { kind: 'small', park: { x: 4.24, y: 0.18, z: 1.64, yaw: 0.4 }, anchor: [0, -0.032, 0], curl: 0.4, build: obj => {
    const s = new T.Mesh(geo(lumpy(0.045, 1.3)), pm(0xd9a85a, 1)); s.castShadow = false; obj.add(s); } });
  addProp('brush', { kind: 'tool', tipLen: 0.68, park: { x: 4.24, y: 0.18, z: 1.76, yaw: 0 }, anchor: [0, 0.71, 0], parkRot: [PI - 0.45, 0, 0], curl: 0.85, build: obj => {
    const pts = []; for (let i = 0; i <= 10; i++) { const k = i / 10; pts.push(new T.Vector2(0.011 + 0.005 * Math.sin(k * PI) + (k < 0.08 ? 0.004 : 0), -0.03 + k * 0.68)); }
    const h = new T.Mesh(geo(new T.LatheGeometry(pts, 10)), walnutM); obj.add(h);
    const head = new T.Mesh(geo(roundedBox(0.06, 0.12, 0.04, 0.012)), walnutM); head.position.set(0, 0.68, 0.0); obj.add(head);
    const br = new T.Mesh(geo(new T.BoxGeometry(0.05, 0.11, 0.035)), bristleM); br.position.set(0, 0.68, 0.03); obj.add(br); } });
  addProp('jug', { kind: 'vessel', park: { x: 2.16, y: 0.18, z: 1.50, yaw: PI / 2 }, curl: 0.9, curls: [0.9, 1.0, 0.6], build: (obj, pr) => {
    const j = brassJug(0.13, brassM); obj.add(j.grp); pr.lip = new T.Object3D(); pr.lip.position.fromArray(j.lip); obj.add(pr.lip); pr.anchor.set(-0.13 * 0.36 - 0.012, -0.13 * 0.55, 0); } });
  addProp('sponge2', { kind: 'small', park: { x: 2.16, y: 0.18, z: 1.64, yaw: -0.3 }, anchor: [0, -0.032, 0], curl: 0.4, build: obj => {
    const s = new T.Mesh(geo(lumpy(0.045, 4.1)), pm(0xead19a, 1)); s.castShadow = false; obj.add(s); } });
  addProp('wand', { kind: 'tool', tipLen: 0.20, park: { x: 2.16, y: 0.20, z: 1.76, yaw: PI / 2 }, anchor: [0, 0, 0], curl: 0.7, build: obj => {
    const st = new T.Mesh(geo(new T.CylinderGeometry(0.004, 0.005, 0.18, 6)), brassM); st.position.y = 0.075; obj.add(st);
    const ring = new T.Mesh(geo(new T.TorusGeometry(0.035, 0.0045, 6, 20)), brassM); ring.position.y = 0.2; obj.add(ring); } });
  { const cup = new T.Mesh(geo(new T.CylinderGeometry(0.028, 0.022, 0.06, 14, 1, true)), brassM); cup.position.set(2.16, 0.21, 1.76); G.add(cup);       // the wand's brass cup
    const bt = new T.Mesh(geo(new T.CircleGeometry(0.022, 14)), brassM); bt.rotation.x = -PI / 2; bt.position.set(2.16, 0.181, 1.76); G.add(bt); }
  addProp('teapot', { kind: 'vessel', park: { x: 4.28, y: 0.55, z: 6.12, yaw: PI }, lip: [0.25, 0.04, 0], curl: 0.85, curls: [0.85, 0.95, 0.6] });
  loadVessel(P.teapot, 'teapot', 'props/', 0.158, 0.6, 0.62, 0.13);
  addProp('cup', { kind: 'small', park: { x: 4.38, y: 0.55, z: 6.27, yaw: 0 }, anchor: [0, -0.012, 0], curl: 0.3, build: obj => {
    const inner = new T.Group(); obj.add(inner); const fb = () => { const c = new T.Mesh(geo(new T.CylinderGeometry(0.04, 0.03, 0.06, 14)), pm(0xeae4d6, 0.3)); c.position.y = 0.03; return c; };
    if (!E.model) { inner.add(fb()); return; }
    E.model('teacup_saucer', o => { if (!alive) return; o.updateMatrixWorld(true); const b = new T.Box3().setFromObject(o); o.position.set(-(b.min.x + b.max.x) / 2, -b.min.y, -(b.min.z + b.max.z) / 2);
      o.traverse(c => { if (c.isMesh) { c.castShadow = false; LB.own(c.geometry); const ms = Array.isArray(c.material) ? c.material : [c.material]; ms.forEach(m => { LB.own(m); if (m.map) LB.own(m.map); }); } }); inner.add(o); },
      { dir: 'props/', fallback: fb }); } });
  // towels: a cloth sheet drawn in world space. Draped over a bar when parked; held by its top corners (grips) otherwise.
  function towel(name, w, h, tint, bar) {
    const mat = E.mat ? E.mat('curly_teddy_natural', { tint, rough: 1, side: T.DoubleSide, env: 0.3 }) : pm(0x9fb89a, 1);
    const g = new T.PlaneGeometry(w, h, 10, 8); LB.own(g); const mesh = new T.Mesh(g, mat); mesh.castShadow = false; mesh.receiveShadow = true; mesh.frustumCulled = false;
    const pr = addProp(name, { kind: 'cloth', park: { x: 1.30, y: bar, z: name === 'towel' ? 1.80 : 2.05, yaw: 0 }, curl: 0.75 });
    pr.mesh = mesh; G.add(mesh); pr.cloth = { w, h, cols: 11, rows: 9, drawn: '' };
    pr.grips.L.set(-w * 0.42, 0, 0); pr.grips.R.set(w * 0.42, 0, 0);
    return pr;
  }
  towel('towel', 1.1, 0.9, [0.62, 0.74, 0.62], 1.05);
  towel('towel2', 0.8, 0.6, [0.93, 0.76, 0.72], 1.05).layer = 0.014;      // over the same top bar, hung just outside the sage towel

  LB.propPark = (name, p) => { const pr = P[name]; if (pr) { pr.park = p; if (pr.cloth) pr.cloth.drawn = ''; } };
  LB.propTilt = (name, rad, dur) => { const pr = P[name]; if (!pr) return; const a = pr.tilt; if (pr.tiltTw) pr.tiltTw.cancel(); pr.tiltTw = LB.tween(dur === undefined ? 0.6 : dur, k => { pr.tilt = LB.lerp(a, rad, smooth(k)); }); };
  LB.propTo = (name, pos, yaw, dur) => { const pr = P[name]; if (!pr || !pos) return;
    if (pr.holder && pr.holder !== 'you') { const from = pr.to ? pr.to.clone() : pr.obj.position.clone(), y0 = pr.to ? pr.toYaw : (ST[pr.holder] ? ST[pr.holder].yaw : 0), y1 = yaw || 0, tgt = pos.clone();
      pr.to = pr.to || new T.Vector3(); if (pr.toTw) pr.toTw.cancel(); if (!dur) { pr.to.copy(tgt); pr.toYaw = y1; return; }
      pr.toTw = LB.tween(dur, k => { const s = smooth(k); pr.to.lerpVectors(from, tgt, s); pr.toYaw = y0 + wrapA(y1 - y0) * s; }); }
    else LB.propPark(name, { x: pos.x, y: pos.y, z: pos.z, yaw: yaw || 0 }); };

  // ------------------------------------------------------------ loading and enrolling a figure
  function loadFolk(folkName, o) {
    if (!window.Folk || !window.BEDFOLK || !window.BEDFOLK[folkName + '-body'] || !window.BEDFOLK[folkName + '-head'] || !T.GLTFLoader) return Promise.reject(new Error('no model for ' + folkName));
    return window.Folk.load(T, folkName, o);
  }
  function enroll(id, name, role, f, ghost) {
    const holder = new T.Group(); holder.name = 'lb-fig-' + id; holder.add(f.root); G.add(holder); LB.probeHide.push(holder);
    f.root.updateMatrixWorld(true);
    const bone = {}; for (const k in f.bone) if (k.indexOf('J_Bip_') === 0) bone[k.slice(6)] = f.bone[k];
    const bones = [], rest = []; for (const k in f.bone) { const b = f.bone[k]; if (b.isBone) { bones.push(b); rest.push(b.quaternion.clone()); } }
    const hipY = bone.L_UpperLeg.getWorldPosition(new T.Vector3()).y - holder.position.y - f.root.position.y;
    const hitGeo = new T.BoxGeometry(0.5, 1.7, 0.5); LB.own(hitGeo); const hit = new T.Mesh(hitGeo, invisible); hit.position.y = 0.85; holder.add(hit);
    const entry = { id, name, role, ghost: !!ghost, f, holder, bone: f.bone, s: f.scene.scale.x, scrub: 0, smileGoal: 0.25, hit, block: ghost ? null : LB.collideCircle(0, 0, 0.25), spot: null, moving: false };
    const side = () => ({ on: false, goal: new T.Vector3(), cur: new T.Vector3(), w: 0, palm: new T.Vector3(), palmOn: false, flat: false, curlGoal: null, curl: 0.3,
      palmOff: new T.Vector3(), sv: [new T.Quaternion(), new T.Quaternion(), new T.Quaternion()], fing: [], thumb: [], finger: new T.Vector3(), palmN: new T.Vector3(),
      palmLocal: new T.Vector3(), gripLocal: new T.Vector3(), rep: { who: id, side: '', dist: 0, max: 0, clamped: false } });
    const st = ST[id] = { id, holder, f, bone, bones, rest, cache: {}, from: bones.map(b => b.quaternion.clone()), goal: null, goalName: null, bl: 1, blDur: 1,
      hipY, s: f.scene.scale.x, ghost: !!ghost, x: 0, z: 0, y: 0, yaw: 0, tx: 0, tz: 0, ty: 0, tyaw: 0, spotName: null, move: null, gait: 0, step: 0,
      H: { L: side(), R: side() }, lean: 0, leanGoal: 0, tilt: 0, tiltGoal: 0, bend: 0, bendAx: new T.Vector3(1, 0, 0), scrubPh: Math.random() * 6, gazeMode: null, gazeV: new T.Vector3(),
      gx: 0, gy: 0, glanceT: rr(2.5, 4), glancing: false, talkT: 0, talk: 0, blink: rr(1, 4), blinkPh: 0, smile: 0.25, ph: Math.random() * 6,
      faceGoal: { smile: 0.25, blush: role === 'elenwe' ? 0.25 : 0, surprise: 0, shut: 0 }, face: { blush: 0, surprise: 0, shut: 0 }, acts: [], skin: null, blushDrawn: -1,
      hair: [], sway: [], autoLean: 0, autoTilt: 0, autoPull: 0, autoSlide: 0, slideDir: new T.Vector3(), chest: bone.C_UpperChest, eyes: [f.bone.J_Adj_L_FaceEye, f.bone.J_Adj_R_FaceEye].filter(Boolean), headBase: new T.Quaternion() };
    bones.forEach((b, i) => { if (/^HairJoint|TipSleeve|LowerSleeve|J_Sec_[LR]_Skirt/.test(b.name)) st.sway.push(i); });
    // how thick her thigh is at mid length (rest pose, world metres), so a hand laid on it rests on the skin and never sinks in
    st.thighR = 0.085 * st.s / 1.1075;
    { const a = bone.L_UpperLeg.getWorldPosition(new T.Vector3()), c = bone.L_LowerLeg.getWorldPosition(new T.Vector3()).lerp(a, 0.5), v = new T.Vector3(), lim = 0.13 * st.s / 1.1075; let r = 0;
      f.scene.traverse(x => { if (!x.isSkinnedMesh || !x.material || !/Body_00_SKIN/.test(x.material.name || '')) return; const pos = x.geometry.attributes.position;
        for (let i = 0; i < pos.count; i++) { v.fromBufferAttribute(pos, i).applyMatrix4(x.matrixWorld); if (Math.abs(v.y - c.y) > 0.02) continue; const d = Math.hypot(v.x - c.x, v.z - c.z); if (d < lim && d > r) r = d; } });
      if (r > 0.04) st.thighR = r; }
    // hands: the finger axis, the palm normal, the palm centre and the grip point, all in hand-bone space
    for (const sd of SIDES) { const h = st.H[sd], hn = bone[sd + '_Hand'], sg = sd === 'L' ? 1 : -1; h.rep.side = sd;
      if (bone[sd + '_Middle1']) h.finger.copy(bone[sd + '_Middle1'].position).normalize(); else h.finger.set(0, -1, 0);
      // VRoid bones are bound in a T-pose: the fingers run along the hand's local ∓x and the palm faces local -y
      h.palmN.set(0, -1, 0); void hn; void sg;
      h.palmLocal.copy(h.finger).multiplyScalar(0.045).addScaledVector(h.palmN, 0.012);
      h.gripLocal.copy(h.finger).multiplyScalar(0.055).addScaledVector(h.palmN, 0.03).divideScalar(st.s);   // CONTRACT grip (∓0.055, −0.03, 0) × 1/s
      for (const fn of ['Index', 'Middle', 'Ring', 'Little']) for (let j = 1; j <= 3; j++) { const b = bone[sd + '_' + fn + j]; if (b) h.fing.push([bones.indexOf(b), j]); }
      for (let j = 1; j <= 3; j++) { const b = bone[sd + '_Thumb' + j]; if (b) h.thumb.push(bones.indexOf(b)); }
    }
    { const fy = bone.L_Foot.getWorldPosition(new T.Vector3()), ty = bone.L_ToeBase ? bone.L_ToeBase.getWorldPosition(new T.Vector3()) : fy.clone(), base = holder.position.y + f.root.position.y;
      st.ankleH = fy.y - base; st.toeH = ty.y - base; const d = ty.clone().sub(fy); const hl = Math.hypot(d.x, d.z) || 1e-3, n = Math.hypot(hl, d.y); st.footDY = d.y / n; st.footDH = hl / n;
      // each foot's own forward and up, in foot-bone space, so a planted foot can be laid flat with no roll
      st.footAx = {}; for (const sd of SIDES) { const Ft = bone[sd + '_Foot'], To = bone[sd + '_ToeBase']; if (!Ft || !To) continue; const fw = To.position.clone().normalize();
        const up = new T.Vector3(0, 1, 0).applyQuaternion(Ft.getWorldQuaternion(new T.Quaternion()).invert()); up.addScaledVector(fw, -up.dot(fw)).normalize(); st.footAx[sd] = { fw, up }; } }
    FOLK[id] = entry;
    buildPoses(st);
    const idle = (LB.spots && LB.spots[role] && LB.spots[role].idle) || { x: role === 'elenwe' ? 4.9 : 1.15, y: 0, z: role === 'elenwe' ? 1.4 : 3.95, yaw: role === 'elenwe' ? 1.42 : PI / 2, pose: 'stand' };
    place(id, idle, { snap: true });
    return entry;
  }
  function buildPoses(st) {
    const hy = st.holder.position.y; st.holder.position.y = 0;
    for (const name in POSES) { if (name === 'hoverkneel') continue;
      const P0 = POSES[name]; for (let i = 0; i < st.bones.length; i++) st.bones[i].quaternion.copy(st.rest[i]);
      st.holder.updateMatrixWorld(true); aim(st, P0.dirs); aim(st, ARMS[P0.arms]); restHands(st, P0.arms); if (P0.hair) layHair(st, P0);
      st.cache[name] = st.bones.map(b => b.quaternion.clone()); }
    st.cache.hoverkneel = st.cache.kneel;
    st.holder.position.y = hy; st.goal = st.cache.stand; st.goalName = 'stand'; st.bl = 1;
    for (let i = 0; i < st.bones.length; i++) { st.from[i].copy(st.goal[i]); st.bones[i].quaternion.copy(st.goal[i]); }
  }
  function setPose(st, name, dur) {
    const goal = st.cache[name]; if (!goal) return;
    if (st.goalName === name) { if (!dur) st.bl = 1; return; }
    const k = smooth(st.bl); for (let i = 0; i < st.from.length; i++) { if (st.bl >= 1) st.from[i].copy(st.goal[i]); else st.from[i].slerp(st.goal[i], k); }
    st.goal = goal; st.goalName = name; if (dur > 0) { st.bl = 0; st.blDur = dur; } else st.bl = 1;
  }
  function removeFig(id) {
    const e = FOLK[id], st = ST[id]; if (!e) return;
    for (const k in P) if (P[k].holder === id || P[k].claim === id) { P[k].holder = null; P[k].hand = null; P[k].claim = null; P[k].to = null; if (P[k].cloth) P[k].cloth.drawn = ''; }
    if (st) st.acts.length = 0;
    if (e.holder.parent) e.holder.parent.remove(e.holder); const i = LB.probeHide.indexOf(e.holder); if (i >= 0) LB.probeHide.splice(i, 1);
    if (e.block) e.block.on = false;
    const seen = new Set(); e.holder.traverse(x => { if (x.geometry) x.geometry.dispose();
      const ms = x.material ? (Array.isArray(x.material) ? x.material : [x.material]) : []; for (const m of ms) { if (!m || seen.has(m) || m === invisible) continue; seen.add(m); for (const k in m) if (m[k] && m[k].isTexture) m[k].dispose(); m.dispose(); } });
    delete FOLK[id]; delete ST[id];
  }

  // ------------------------------------------------------------ the API
  LB.role = r => { if (r === 'elenwe') return FOLK.elenwe ? 'elenwe' : null; if (r === 'second') return secondId && FOLK[secondId] ? secondId : null; return null; };
  const resolveSpot = (id, spot) => { if (spot && typeof spot === 'object') return spot; const e = FOLK[id]; const tab = LB.spots && e && LB.spots[e.role]; return tab && tab[spot] || null; };
  const rootY = (st, s, pose) => { const P0 = POSES[pose] || POSES.stand; return P0.hip === null ? s.y : s.y + hipOf(st, P0) - st.hipY - (st.ghost ? 0.09 : 0); };
  // the LB.paths route that fits a walk from where she is to (x, z): forward or reversed, ending near the target
  function routeFor(st, x, z) {
    const paths = LB.paths || {}; let best = null, bestD = 1e9;
    for (const k in paths) { if (/^player|^toMirror|^toSettee/.test(k)) continue; const p = paths[k]; if (!p || !p.length) continue;
      for (const rev of [false, true]) { const pts = rev ? p.slice().reverse() : p, a = pts[0], z1 = pts[pts.length - 1];
        const dEnd = Math.hypot(z1[0] - x, z1[1] - z), dStart = pts.length > 1 ? Math.hypot(a[0] - st.x, a[1] - st.z) : 0;
        if (dEnd < 0.55 && dStart < 1.0 && dEnd + dStart < bestD) { bestD = dEnd + dStart; best = pts; } } }
    return best ? best.map(p => [p[0], p[1]]) : null;
  }
  function place(id, spot, opts) {
    const st = ST[id], e = FOLK[id]; if (!st) return 0; opts = opts || {};
    const s = resolveSpot(id, spot); if (!s) return 0;
    const pose = s.pose || 'stand';
    st.spotName = e.spot = typeof spot === 'string' ? spot : null;
    st.tx = s.x; st.tz = s.z; st.tyaw = s.yaw || 0; st.ty = rootY(st, s, pose);
    if (st.settle) { st.settle.cancel(); st.settle = null; }
    if (opts.snap) { st.move = null; st.x = st.tx; st.z = st.tz; st.y = st.ty; st.yaw = st.tyaw; setPose(st, pose, 0); return 0; }
    const dist = Math.hypot(st.tx - st.x, st.tz - st.z);
    if (opts.walk && dist > 0.05) {
      let pts = Array.isArray(opts.walk) ? opts.walk.map(p => [p[0], p[1]]) : (st.ghost ? null : routeFor(st, st.tx, st.tz));
      pts = (pts || []).filter((p, i, a) => i < a.length - 1 || Math.hypot(p[0] - st.tx, p[1] - st.tz) > 0.02).concat([[st.tx, st.tz]]);
      let L = 0, px = st.x, pz = st.z; for (const p of pts) { L += Math.hypot(p[0] - px, p[1] - pz); px = p[0]; pz = p[1]; }
      const speed = opts.speed || (st.ghost ? 0.9 : 1.25), stand = st.goalName !== 'stand' && st.goalName !== 'glide' && !st.ghost ? 0.6 : 0;
      st.move = { pts, i: 0, speed, wait: stand, pose, pickup: opts.pickup || null, y0: st.y, wade: !!opts.wade || (s.y < 0 && !st.ghost) };
      setPose(st, st.ghost ? 'glide' : 'stand', st.ghost ? 0.6 : 0.6);
      return stand + L / speed + 0.8 + queued(st);
    }
    st.move = null; const dur = opts.dur === undefined ? 0.8 : opts.dur; setPose(st, pose, dur);
    if (dist > 0.005 || Math.abs(st.ty - st.y) > 0.005 || Math.abs(wrapA(st.tyaw - st.yaw)) > 0.01) {
      const x0 = st.x, z0 = st.z, y0 = st.y, a0 = st.yaw, da = wrapA(st.tyaw - a0);
      st.settle = LB.tween(Math.max(0.05, dur), k => { const s2 = smooth(k); st.x = LB.lerp(x0, st.tx, s2); st.z = LB.lerp(z0, st.tz, s2); st.y = LB.lerp(y0, st.ty, s2); st.yaw = a0 + da * s2; }, () => { st.settle = null; }); }
    return dur;
  }
  LB.place = place;
  LB.pose = (id, name, dur) => { const st = ST[id]; if (st && st.cache[name]) setPose(st, name, dur === undefined ? 0.8 : dur); };
  LB.hands = (id, L, R, lean, scrub, opts) => {
    const st = ST[id], e = FOLK[id]; if (!st) return; opts = opts || {};
    for (const sd of SIDES) { const h = st.H[sd], tg = sd === 'L' ? L : R;
      h.on = !!(tg && tg.isVector3); if (h.on) h.goal.copy(tg);
      const pd = opts['palm' + sd]; h.palmOn = !!(pd && pd.isVector3); if (h.palmOn) h.palm.copy(pd).normalize();
      h.flat = !!opts['flat' + sd]; const c = opts['curl' + sd]; h.curlGoal = typeof c === 'number' ? LB.clamp(c, 0, 1) : null; }
    st.leanGoal = LB.clamp(lean || 0, 0, 0.75); st.tiltGoal = LB.clamp(opts.tilt || 0, -0.35, 0.35); e.scrub = LB.clamp(scrub || 0, 0, 1);
    if (opts.gaze !== undefined) LB.look(id, opts.gaze);
  };
  // props: pickup, handoff and return as a little queue of hand actions per figure
  const heldBy = (id, hand) => { for (const k in P) { const pr = P[k]; if (pr.holder === id && (pr.hand === hand || pr.hand === 'both' || hand === 'both')) return pr; } return null; };
  const queued = st => { let s = 0; for (const a of st.acts) s += a.dur - a.t; return s; };
  // put a prop back: if its park is nearer her other shoulder and that hand is free (and not about to be used), hand it across first,
  // so she never reaches across her body to a caddy at her outer hip (integrator; the reach report showed 0.52 m against 0.47)
  function queueReturn(st, pr, busyHand) {
    let side = pr.hand; pr.claim = st.id; pr.aim = null;
    if (side !== 'both' && pr.kind !== 'cloth' && pr.park && pr.park !== 'hidden') {
      vA.set(pr.park.x, pr.park.y, pr.park.z); st.bone.L_UpperArm.getWorldPosition(vB); st.bone.R_UpperArm.getWorldPosition(vC);
      const near = vA.distanceTo(vB) < vA.distanceTo(vC) ? 'L' : 'R';
      if (near !== side && near !== busyHand && busyHand !== 'both' && !heldBy(st.id, near)) { st.acts.push({ kind: 'handoff', pr, from: side, side: near, t: 0, dur: 0.4 }); side = near; } }
    st.acts.push({ kind: 'return', pr, side, t: 0, dur: 0.6 });
  }
  function gripWorld(pr, sd, out) {        // where a hand takes this prop as it is now
    if (pr.kind === 'cloth') { const pk = pr.park, st = ST[pr.claim]; if (!pk || pk === 'hidden' || !st) return out.copy(pr.obj.position);
      const along = 0.2 * pr.cloth.w, sa = Math.sin(pk.yaw || 0), ca = Math.cos(pk.yaw || 0); figDir(st, 1, 0, 0, vK); const sg = (sa * vK.x + ca * vK.z) >= 0 ? 1 : -1;
      return out.set(pk.x + sa * along * sg * (sd === 'L' ? 1 : -1), pk.y + 0.02, pk.z + ca * along * sg * (sd === 'L' ? 1 : -1)); }
    return out.copy(pr.obj.position);
  }
  LB.hold = (id, name, hand) => {
    const st = ST[id]; if (!st) return 0;
    if (!name) { let n = 0; for (const k in P) { const pr = P[k]; if (pr.holder === id) { queueReturn(st, pr); n++; }
        else if (pr.claim === id && !pr.holder) pr.claim = null; }
      for (let i = st.acts.length - 1; i >= 0; i--) if (st.acts[i].kind === 'reach') st.acts.splice(i, 1);
      return queued(st); }
    const pr = P[name]; if (!pr) return 0; hand = hand || 'R';
    if (pr.holder === id && pr.hand === hand) return queued(st);
    // free the hand(s) it needs
    for (const k in P) { const o = P[k]; if (o === pr || o.holder !== id) continue; if (o.hand === hand || o.hand === 'both' || hand === 'both') queueReturn(st, o, hand); }
    if (pr.holder === id && hand !== 'both' && pr.hand !== 'both') st.acts.push({ kind: 'handoff', pr, from: pr.hand, side: hand, t: 0, dur: 0.4 });
    else {
      pr.holder = null; pr.hand = null; pr.to = null; pr.claim = id;
      let near = hand;
      if (hand !== 'both' && pr.kind !== 'cloth') { gripWorld(pr, 'R', vA); st.bone.L_UpperArm.getWorldPosition(vB); st.bone.R_UpperArm.getWorldPosition(vC); near = vA.distanceTo(vB) < vA.distanceTo(vC) ? 'L' : 'R'; }
      if (pr.kind === 'cloth') near = 'both';
      // far out of reach (a step jump, or a prop parked across the room): take it at once instead of a long stretch
      if (pr.kind !== 'cloth') { gripWorld(pr, near === 'both' ? 'R' : near, vA); st.bone[(near === 'L' ? 'L' : 'R') + '_UpperArm'].getWorldPosition(vB);
        if (vA.distanceTo(vB) > 1.0) { pr.holder = id; pr.hand = hand; pr.claim = null; pr.to = null; return queued(st); } }
      st.acts.push({ kind: 'reach', pr, side: near, t: 0, dur: 0.6 });
      if (near !== hand && hand !== 'both') st.acts.push({ kind: 'handoff', pr, from: near, side: hand, t: 0, dur: 0.4 });
    }
    return queued(st);
  };
  LB.look = (id, target) => { const st = ST[id]; if (!st) return; if (target && target.isVector3) { st.gazeV.copy(target); st.gazeMode = 'point'; } else st.gazeMode = target || null; };
  LB.face = (id, key, v) => { const st = ST[id]; if (st && key in st.faceGoal) st.faceGoal[key] = v; if (key === 'smile' && FOLK[id]) FOLK[id].smileGoal = v; };
  LB.talk = (id, sec) => { const st = ST[id]; if (st) st.talkT = Math.max(st.talkT, sec || 0); };
  LB._fig = { ST, P };                                                                      // for the test harness only
  LB.reachReport = () => { const out = []; for (const id in ST) for (const sd of SIDES) { const h = ST[id].H[sd]; if (h.on || h.w > 0.5) out.push(Object.assign({}, h.rep)); } return out; };
  // Anyone in the suit (Elenwë, or an attendant registered with `suit: true`): the dress stays on until the swimsuit has been drawn once with a working
  // shader; only then is the dress hidden. If the suit is ever missing or hidden later, the dress comes back (checked every frame in poseFig).
  // So nobody is shown without one or the other. Returns { suit, dress }; the caller stores them on the figure's state once it is enrolled.
  function wearSuit(f, id, label, color, style) {
    let suit = null;
    try { suit = swimsuit(f, color, style); } catch (err) { console.warn('[LB] swimsuit failed; ' + label + ' keeps her dress on', err && err.message); }
    const dress = []; f.scene.traverse(x => { if (x.isMesh && /CLOTH/.test(x.material.name)) dress.push(x); });
    if (suit) suit.onAfterRender = (renderer, scn, cam2, geo2, mat) => { if (mat !== suit.material) return;             // an override pass: wait for its own draw
      suit.onAfterRender = () => {};
      let ok = false; try { const pr = renderer.properties.get(suit.material).currentProgram, gl = renderer.getContext(); ok = !!(pr && pr.program && gl.getProgramParameter(pr.program, gl.LINK_STATUS)); } catch (err) { ok = false; }
      if (ok) { for (const x of dress) x.visible = false; if (ST[id]) ST[id].suitOk = true; }
      else { let log = ''; try { const pr = renderer.properties.get(suit.material).currentProgram; log = pr && pr.program ? renderer.getContext().getProgramInfoLog(pr.program) : 'no program'; } catch (e2) { log = String(e2); } console.warn('[LB] swimsuit shader did not link; ' + label + ' keeps her dress on', log); suit.visible = false; if (suit.parent) suit.parent.remove(suit); } };
    return { suit, dress };
  }

  // Wynn's towel outfit: terry bandeau and wrap skirt as a shell over her body, a turban on her head; her own top and shorts are hidden once it draws.
  function wearTowel(f) {
    const suit = swimsuit(f, 0xf3ece0, 'towel', 0); suit.material.transparent = false; suit.material.opacity = 1; suit.material.emissive = new T.Color(0x203c44); suit.material.emissiveIntensity = 0.25; suit.material.polygonOffset = true; suit.material.polygonOffsetFactor = -2; suit.material.polygonOffsetUnits = -2;
    f.scene.traverse(x => { if (x.isMesh && /^(Top|Trim|Shorts|ShortsTrim)_CLOTH/.test(x.material.name)) x.visible = false; });
    const tm = new T.MeshStandardMaterial({ color: 0xf3ece0, roughness: 1, emissive: 0x203c44, emissiveIntensity: 0.35, transparent: false }); LB.own(tm);
    const head = f.bone.J_Bip_C_Head, grp = new T.Group(); grp.name = 'lb-turban';
    const dome = new T.Mesh(LB.own(new T.SphereGeometry(0.14, 24, 16)), tm); dome.scale.set(1.0, 0.62, 1.12); dome.position.set(0, 0.215, -0.01); grp.add(dome);
    const roll = new T.Mesh(LB.own(new T.TorusGeometry(0.125, 0.024, 10, 28)), tm); roll.rotation.x = PI / 2 - 0.22; roll.position.set(0, 0.165, 0.005); grp.add(roll);
    for (const sgn of [-1, 1]) { const w = new T.Mesh(LB.own(new T.TorusGeometry(0.13, 0.016, 8, 24, PI)), tm); w.rotation.set(0.5, 0, sgn * 0.55 + PI / 2); w.position.set(0, 0.2, -0.01); grp.add(w); }   // diagonal wraps
    const tail = new T.Mesh(LB.own(new T.SphereGeometry(0.06, 14, 10)), tm); tail.scale.set(1.9, 0.75, 1.0); tail.position.set(0.075, 0.3, -0.06); tail.rotation.z = -0.65; grp.add(tail);   // the twisted end, leaning to one side
    grp.scale.setScalar(0.9); head.add(grp); grp.traverse(m => { if (m.isMesh) { m.castShadow = false; } });
    return suit;
  }
  LB.addAttendant = opts => {
    opts = opts || {}; const id = opts.id; if (!id || id === 'elenwe') return Promise.resolve(null);
    let folkName = opts.folk || id;
    if (opts.body && opts.head) { window.BEDFOLK = window.BEDFOLK || {}; window.BEDFOLK[id + '-body'] = opts.body; window.BEDFOLK[id + '-head'] = opts.head; addedKeys.push(id + '-body', id + '-head'); folkName = id; }
    const lo = { height: opts.height || 1.72 }; if (opts.ghost) { lo.ghost = opts.ghost; lo.towel = true; }      // Wynn in the bath: no pearl-bubble dress, a plain towelling wrap, and her drifting cloud of clear rainbow-rimmed bubbles
    if (opts.ghost) lo.ghost = opts.ghost; if (opts.bubbles !== undefined) lo.bubbles = opts.bubbles;      // a drifting cloud of bubbles: an effect only, never her cover
    return loadFolk(folkName, lo).then(f => {
      if (!alive) return null;
      if (secondId) removeFig(secondId);
      if (FOLK[id]) removeFig(id);
      const e = enroll(id, opts.name || id.charAt(0).toUpperCase() + id.slice(1), 'second', f, !!opts.ghost); secondId = id;
      LB.names[id] = e.name;
      if (opts.lines) LB.secondLines[id] = opts.lines;
      if (opts.suit) { const w = wearSuit(f, id, opts.name || id, opts.suitColor); ST[id].suit = w.suit; ST[id].dress = w.dress; }      // an adult in the same opaque, full-coverage suit as Elenwë
      if (opts.towelOutfit) { try { ST[id].suit = wearTowel(f); } catch (err) { console.warn('[LB] towel outfit failed; ' + id + ' keeps her own', err && err.message); } }
      if (opts.at) place(id, opts.at, { snap: true });
      if (opts.build) try { opts.build(e, LB); } catch (err) { console.warn('[LB] attendant build failed', err); }
      return e;
    }).catch(err => { console.warn('[LB] attendant ' + id + ' did not load', err && err.message); return null; });
  };

  const pE = LB.flags.noelenwe ? Promise.resolve(false) : loadFolk('elenwe', { height: 1.83, bust: 1.2 }).then(f => {
    if (!alive) return false;
    const worn = wearSuit(f, 'elenwe', 'Elenwë', null, 'halter'), suit = worn.suit, dress = worn.dress;
    const earM = ears(f); const e = enroll('elenwe', 'Elenwë', 'elenwe', f, false); LB.names.elenwe = 'Elenwë';
    const st = ST.elenwe; f.scene.traverse(x => { if (x.isMesh && /Face_00_SKIN/.test(x.material.name)) st.skin = [x.material, earM]; }); if (!st.skin) st.skin = [earM];
    st.skinBase = st.skin.map(m => [m.emissive.clone(), m.emissiveIntensity]);
    st.suit = suit; st.dress = dress;
    return !!e;
  }).catch(err => { console.warn('[LB] Elenwë did not load; the bath is quiet tonight.', err && err.message); return false; });
  const pS = LB.flags.nowynn ? Promise.resolve(null)
    : (LB.flags.second === 'maren' && window.BEDFOLK && window.BEDFOLK['maren-body']) ? LB.addAttendant({ id: 'maren', name: 'Maren', folk: 'maren', height: 1.74, suit: true, suitColor: 0x2f4f7a, bubbles: 260 })      // ?second=maren
    : (window.BEDFOLK && window.BEDFOLK['wynn-body']) ? LB.addAttendant({ id: 'wynn', name: 'Wynn', folk: 'wynn', ghost: 0.62, height: 1.72, towelOutfit: true }) : Promise.resolve(null);
  LB.figuresReady = Promise.all([pE, pS]).then(([el, s]) => ({ elenwe: !!el, second: s ? s.id : null }));

  // ------------------------------------------------------------ per frame
  const cam = LB.camera;
  const rose = new T.Color(0.62, 0.16, 0.2);
  // two-bone reach for the wrist; the elbow kept toward `pole`
  const noRep = { dist: 0, max: 0, clamped: false };
  function reach(st, sd, target, pole) { const b = st.bone; solve2(b[sd + '_UpperArm'], b[sd + '_LowerArm'], b[sd + '_Hand'], target, pole, st.H[sd].rep); }
  function solve2(U, Lo, Hn, target, pole, r) {
    U.getWorldPosition(vA); Lo.getWorldPosition(vB); Hn.getWorldPosition(vC); const a = vA.distanceTo(vB), c = vB.distanceTo(vC), max = (a + c) * 0.985;
    vD.copy(target).sub(vA); const d0 = vD.length(), dist = LB.clamp(d0, 0.06, max); vD.normalize();
    r.dist = d0; r.max = max; r.clamped = d0 > max + 0.002;
    const a1 = (a * a - c * c + dist * dist) / (2 * dist), hgt = Math.sqrt(Math.max(0, a * a - a1 * a1));
    vE.copy(pole).addScaledVector(vD, -pole.dot(vD)); if (vE.lengthSq() < 1e-6) vE.set(0, -1, 0); vE.normalize();
    vF.copy(vA).addScaledVector(vD, a1).addScaledVector(vE, hgt);                                   // elbow
    turn(U, vB.sub(vA).normalize(), vG.copy(vF).sub(vA).normalize());
    Lo.getWorldPosition(vB); Hn.getWorldPosition(vC); vG.copy(vA).addScaledVector(vD, dist); turn(Lo, vC.sub(vB).normalize(), vG.sub(vB).normalize());
  }
  // the hand: fingers along the forearm (level for a flat palm, laid along the surface for a palm direction), then rolled so the palm faces `palm`
  function orientHand(st, sd, palm, flat, fdir) {
    const h = st.H[sd], Hn = st.bone[sd + '_Hand'], Lo = st.bone[sd + '_LowerArm'];
    Hn.getWorldQuaternion(qD); vA.copy(h.finger).applyQuaternion(qD);
    Hn.getWorldPosition(vB); Lo.getWorldPosition(vC); vD.copy(vB).sub(vC).normalize();
    if (fdir) vD.copy(fdir).normalize();
    else if (flat) { vD.y *= 0.15; vD.normalize(); }
    else if (palm) { vD.addScaledVector(palm, -0.75 * vD.dot(palm)).normalize(); }               // lay the fingers along the surface the palm faces
    turn(Hn, vA, vD);
    if (!palm) return;
    Hn.getWorldQuaternion(qD); vE.copy(h.palmN).applyQuaternion(qD); vE.addScaledVector(vD, -vE.dot(vD)).normalize();
    vF.copy(palm).addScaledVector(vD, -palm.dot(vD)); if (vF.lengthSq() < 1e-5) return; vF.normalize();
    const ang = Math.atan2(vG.crossVectors(vE, vF).dot(vD), vE.dot(vF));
    rotWorld(Hn, vD, LB.clamp(ang, -1.6, 1.6));
  }
  // Fingers and thumb. VRoid hands are bound flat, fingers along local ∓x, palm down (-y), thumb pointing forward (-z) and out.
  // Each finger curls about local z, a little more toward the little finger and most at the middle joint, and the fingers close up
  // sideways as they curl. The thumb first swings in beside the index finger (about y), drops toward the palm (about x), then bends.
  const HP = { f1: 1.0, f2: 1.35, f3: 0.9, per: [0.93, 1.0, 1.05, 1.11], spread: [0.07, 0.0, -0.06, -0.13], th1y: 0.42, th1yc: 0.25, th1x: 0.18, th1xc: 0.4, th2: 0.2, th2c: 0.55, th3: 0.1, th3c: 0.6 };
  LB._fig.HP = HP;
  function curlFingers(st, sd, c) {
    const h = st.H[sd], sg = sd === 'L' ? 1 : -1;
    for (let i = 0; i < h.fing.length; i++) { const [bi, j] = h.fing[i]; if (bi < 0) continue; const fi = (i / 3) | 0, k = c * HP.per[fi] * (j === 1 ? HP.f1 : j === 2 ? HP.f2 : HP.f3);
      const b = st.bones[bi]; if (j === 1) b.quaternion.multiply(qA.setFromAxisAngle(YV, sg * HP.spread[fi] * (0.4 + c)));
      b.quaternion.multiply(qA.setFromAxisAngle(ZV, sg * k)); }
    for (let i = 0; i < h.thumb.length; i++) { const bi = h.thumb[i]; if (bi < 0) continue; const b = st.bones[bi];
      if (i === 0) { b.quaternion.multiply(qA.setFromAxisAngle(YV, sg * (HP.th1y + HP.th1yc * c))); b.quaternion.multiply(qA.setFromAxisAngle(XV, -(HP.th1x + HP.th1xc * c))); }
      else b.quaternion.multiply(qA.setFromAxisAngle(YV, sg * (i === 1 ? HP.th2 + HP.th2c * c : HP.th3 + HP.th3c * c))); }
    st.bone[sd + '_Hand'].updateMatrixWorld(true);
  }
  // Hands at rest, baked into each pose: standing, the palms face her thighs; sitting or kneeling, each hand lies flat on its own thigh.
  function restHands(st, kind) {
    const b = st.bone;
    for (const sd of SIDES) { const sg = sd === 'L' ? 1 : -1;
      if (kind === 'stand') { figDir(st, -sg, -0.1, 0.25, vH); orientHand(st, sd, vH, false); continue; }
      b[sd + '_UpperLeg'].getWorldPosition(vI); b[sd + '_LowerLeg'].getWorldPosition(vJ); vK.subVectors(vJ, vI);
      const at = kind === 'kneel' ? 0.42 : 0.5; vH.copy(vI).addScaledVector(vK, at); vH.y += st.thighR + (st.suit ? 0.02 : 0.03); figDir(st, sg, 0, 0, vG); vH.addScaledVector(vG, 0.01);
      figDir(st, sg * 0.8, -0.3, -0.6, vG); vI.copy(vH); reach(st, sd, vI, vG);
      b[sd + '_UpperLeg'].getWorldPosition(vI); b[sd + '_LowerLeg'].getWorldPosition(vJ); vK.subVectors(vJ, vI).normalize(); figDir(st, -sg, 0, 0, vG); vK.addScaledVector(vG, 0.12); vK.y -= 0.02;
      vJ.copy(vK); orientHand(st, sd, DOWN, false, vJ); }
  }
  // Feet never sink into what is under them: sitting or kneeling, a shin that would pass through the floor, a step or a bench bends at the knee
  // until the foot rests on it, and the foot lies flat. A foot hanging free is left alone.
  function groundFeet(st) {
    if (!LB.ground) return; const b = st.bone;
    for (const sd of SIDES) { const Lo = b[sd + '_LowerLeg'], Ft = b[sd + '_Foot'], To = b[sd + '_ToeBase']; if (!Lo || !Ft) continue;
      Lo.getWorldPosition(vA); Ft.getWorldPosition(vB); const g = LB.ground(vB.x, vB.z), need = g + st.ankleH;
      if (vB.y >= need - 0.002) { if (To) { To.getWorldPosition(vC); const gt = LB.ground(vC.x, vC.z) + st.toeH; if (vC.y < gt) { vD.subVectors(vC, vB); const len = vD.length(); vD.normalize(); vE.copy(vD); vE.y = LB.clamp((gt - vB.y) / len, -1, 1);
            const hz = Math.sqrt(Math.max(0, 1 - vE.y * vE.y)); vF.set(vD.x, 0, vD.z); if (vF.lengthSq() < 1e-6) figDir(st, 0, 0, 1, vF); vF.normalize(); vE.set(vF.x * hz, vE.y, vF.z * hz); turn(Ft, vD, vE); } }
        continue; }
      // lift the ankle straight up onto the surface and re-solve hip, knee, ankle with the knee kept up and forward (so a low seat raises the knees)
      vI.set(vB.x, need, vB.z); figDir(st, sd === 'L' ? 0.15 : -0.15, 1, 0.9, vJ); solve2(b[sd + '_UpperLeg'], Lo, Ft, vI, vJ, noRep);
      const ax = st.footAx && st.footAx[sd];
      if (To && ax) { figDir(st, sd === 'L' ? 0.1 : -0.1, st.footDY, st.footDH, vE); vF.copy(UP).addScaledVector(vE, -vE.y).normalize();      // toes ahead, sole down
        mA.makeBasis(vE, vF, vD.crossVectors(vE, vF)); mB.makeBasis(ax.fw, ax.up, vD.crossVectors(ax.fw, ax.up)); qA.setFromRotationMatrix(mA.multiply(mB.transpose()));
        Ft.parent.getWorldQuaternion(qB); Ft.quaternion.copy(qB.invert().multiply(qA)); Ft.updateMatrixWorld(true); } }
  }
  function actPoint(st, a, sd, out) {        // where a hand goes during an action
    if (a.kind === 'reach') return gripWorld(a.pr, sd, out);
    if (a.kind === 'return') { const pk = a.pr.park; if (pk === 'hidden' || !pk) { st.bone.C_Hips.getWorldPosition(out); figDir(st, sd === 'L' ? 0.25 : -0.25, 0, 0.1, vK); return out.addScaledVector(vK, 0.27); }     // (figDir is a unit vector: scale it)
      if (a.pr.kind === 'cloth') { out.set(pk.x, pk.y, pk.z); out.x += sd === 'L' ? -0.12 : 0.12; return out; }
      vK.copy(a.pr.anchor).applyQuaternion(qC.setFromAxisAngle(UP, pk.yaw || 0).multiply(a.pr.parkQ)); return out.set(pk.x, pk.y, pk.z).sub(vK); }
    st.bone.C_UpperChest.getWorldPosition(out); figDir(st, 0, -0.35, 1, vK); return out.addScaledVector(vK, 0.35);             // handoff: in front of her chest
  }
  function runActs(st, dt) {
    const a = st.acts[0]; if (!a) return;
    a.t += dt; const pr = a.pr;
    if (a.kind === 'handoff' && a.t >= a.dur * 0.5 && pr.hand !== a.side) { pr.hand = a.side; }
    if (a.t < a.dur) return;
    st.acts.shift();
    if (a.kind === 'reach') { pr.holder = st.id; pr.hand = a.side; pr.claim = null; pr.to = null; if (pr.cloth) pr.cloth.drawn = ''; }
    else if (a.kind === 'return') { pr.holder = null; pr.hand = null; pr.claim = null; pr.to = null; pr.tilt = 0; if (pr.cloth) pr.cloth.drawn = ''; }
  }
  function walkStep(st, dt) {
    const mv = st.move; if (!mv) return;
    if (mv.wait > 0) { mv.wait -= dt; return; }
    // a pickup, handoff or return in progress holds the walk (integrator): she takes or sets down the prop, then goes, so an arm never
    // trails back to a caddy or a towel rail while she walks away from it
    mv.paused = st.acts.length > 0; if (mv.paused) return;
    const p = mv.pts[mv.i], dx = p[0] - st.x, dz = p[1] - st.z, d = Math.hypot(dx, dz), step = mv.speed * dt;
    if (d > 0.02) st.yaw += wrapA(Math.atan2(-dx, -dz) - st.yaw) * Math.min(1, dt * 7);
    if (d <= step) { st.x = p[0]; st.z = p[1];
      if (mv.pickup && mv.pickup.atWaypoint === mv.i) LB.hold(st.id, mv.pickup.prop, mv.pickup.hand || 'both');
      mv.i++;
      if (mv.i >= mv.pts.length) { st.move = null; setPose(st, mv.pose, 0.8); const y0 = st.y, a0 = st.yaw, da = wrapA(st.tyaw - a0);
        st.settle = LB.tween(0.8, k => { const s2 = smooth(k); st.y = LB.lerp(y0, st.ty, s2); st.yaw = a0 + da * s2; }, () => { st.settle = null; }); } }
    else { st.x += dx / d * step; st.z += dz / d * step; st.step += step * 2 * PI / 1.25; }
    if (st.move) { const gr = LB.ground ? LB.ground(st.x, st.z) : 0, gy = st.ghost ? LB.lerp(mv.y0, st.ty, Math.min(1, mv.i / Math.max(1, mv.pts.length - 1))) : (mv.wade ? gr : Math.max(0, gr)); st.y = ease(st.y, gy, 6, dt); }
  }
  function poseFig(st, dt, t) {
    const e = FOLK[st.id], f = st.f, b = st.bone;
    walkStep(st, dt); runActs(st, dt);
    st.holder.position.set(st.x + st.slideDir.x * st.autoSlide, st.y, st.z + st.slideDir.z * st.autoSlide); st.holder.rotation.y = st.yaw;
    f.update(dt, t);                                                                          // a ghost's float and opacity (Folk's own)
    // 1. the blended pose
    if (st.bl < 1) st.bl = Math.min(1, st.bl + dt / st.blDur);
    const k = smooth(st.bl), bones = st.bones, n = bones.length;
    if (st.bl >= 1) for (let i = 0; i < n; i++) bones[i].quaternion.copy(st.goal[i]);
    else for (let i = 0; i < n; i++) bones[i].quaternion.copy(st.from[i]).slerp(st.goal[i], k);
    // walking: thighs swing, the knee of the leg coming forward bends, arms go the other way
    st.gait = ease(st.gait, st.move && st.move.wait <= 0 && !st.move.paused && !st.ghost ? 1 : 0, 7, dt);
    if (st.gait > 0.004) { const a = st.gait, w = st.step;
      for (const sd of SIDES) { const g = sd === 'L' ? 1 : -1, sw = Math.sin(w) * g, U = b[sd + '_UpperLeg'], L = b[sd + '_LowerLeg'], A = b[sd + '_UpperArm'];
        U.quaternion.premultiply(qA.setFromAxisAngle(XV, 0.44 * a * sw)); L.quaternion.multiply(qA.setFromAxisAngle(XV, -0.75 * a * Math.max(0, Math.cos(w) * g)));
        if (!st.H[sd].on) A.quaternion.premultiply(qA.setFromAxisAngle(XV, -0.3 * a * sw)); } }
    // idle life: hair and hems sway, a slow weight shift, breathing
    const amp = 0.012 + 0.03 * st.gait + (st.move && st.ghost ? 0.02 : 0), sp = 1 + 1.6 * st.gait;
    for (let j = 0; j < st.sway.length; j++) { const i = st.sway[j]; bones[i].quaternion.multiply(qA.setFromEuler(eul.set(Math.sin(t * 1.3 * sp + i * 0.7) * amp, 0, Math.sin(t * 0.9 * sp + i * 1.3) * amp))); }
    if (st.goalName === 'stand' && !st.move) b.C_Spine.quaternion.multiply(qA.setFromEuler(eul.set(0, Math.sin(t * 0.23 + st.ph) * 0.02, Math.sin(t * 0.31 + st.ph) * 0.012)));
    if (st.chest) st.chest.scale.setScalar(1 + 0.012 * Math.sin(1.25 * t + st.ph));
    st.holder.updateMatrixWorld(true);
    // 2. lean (forward, about her left axis), then tilt (toward the player, about her front axis); spread over spine and chest
    const ke = 1 - Math.exp(-3.2 * dt); st.lean = LB.lerp(st.lean, Math.min(0.75, st.leanGoal + st.autoLean), ke); st.tilt = LB.lerp(st.tilt, LB.clamp(st.tiltGoal + st.autoTilt, -0.35, 0.35), ke);
    if (st.lean > 0.001) { figDir(st, 1, 0, 0, vH); rotWorld(b.C_Spine, vH, st.lean * 0.6); rotWorld(b.C_Chest, vH, st.lean * 0.4); }
    if (Math.abs(st.tilt) > 0.001) { b.C_Hips.getWorldPosition(vB); vB.subVectors(cam.position, vB); const side = vB.dot(figDir(st, -1, 0, 0, vC)) >= 0 ? 1 : -1;
      figDir(st, 0, 0, 1, vH); rotWorld(b.C_Spine, vH, st.tilt * side * 0.6); rotWorld(b.C_Chest, vH, st.tilt * side * 0.4); }
    // 2b. (integrator) a pickup or set-down beyond 90% of her reach bends her upper body toward it, so the arm never overstretches
    // to a caddy below the rim: the bend axis is up x (hips to the point), the angle grows with the shortfall (at most 0.7 rad)
    const act = st.acts[0];
    { let g = 0;
      if (act && (act.kind === 'reach' || act.kind === 'return') && act.pr.park && act.pr.park !== 'hidden') {
        const sd = act.side === 'both' ? 'R' : act.side; actPoint(st, act, sd, vJ); b[sd + '_UpperArm'].getWorldPosition(vB); const mx = st.H[sd].rep.max || 0.45;
        g = LB.clamp((vB.distanceTo(vJ) - 0.9 * mx) / 0.4, 0, 0.7); b.C_Hips.getWorldPosition(vB); vJ.sub(vB); vJ.y = 0;
        if (vJ.lengthSq() > 1e-4) st.bendAx.crossVectors(UP, vJ.normalize()); else g = 0; }
      st.bend = ease(st.bend || 0, g, 5, dt);
      if (st.bend > 0.002) { rotWorld(b.C_Spine, st.bendAx, st.bend * 0.6); rotWorld(b.C_Chest, st.bendAx, st.bend * 0.4); } }
    if ((st.goalName === 'rimsit' || st.goalName === 'sitpouf') && !st.move) groundFeet(st);
    // 3-5. hands: the action queue first, then a 'both' prop's grips, then hands() targets; reach, turn the hand, curl the fingers
    for (const sd of SIDES) { const h = st.H[sd];
      let on = h.on, tgt = vI, tool = null, held = heldBy(st.id, sd);
      if (act && (act.side === sd || act.side === 'both' || (act.kind === 'handoff' && act.from === sd))) { actPoint(st, act, sd, tgt); on = true; if (act.kind === 'handoff') { figDir(st, sd === 'L' ? 1 : -1, 0, 0, vK); tgt.addScaledVector(vK, 0.04); } }
      else if (held && held.hand === 'both') { on = true; if (held.to) { vK.copy(held.grips[sd]).applyAxisAngle(UP, held.toYaw); tgt.copy(held.to).add(vK); }
        else { b.C_UpperChest.getWorldPosition(tgt); figDir(st, sd === 'L' ? 0.22 : -0.22, -0.55, 1, vK); tgt.addScaledVector(vK, 0.42); } }
      else if (on) { tgt.copy(h.goal);
        if (held && held.kind === 'tool' && held.tipLen) {                                    // the target is where the TIP goes; grip back along the tool toward her shoulder
          if (e.scrub > 0) { figDir(st, 1, 0, 0, vK); tgt.addScaledVector(vK, Math.sin(t * 37.7 + st.scrubPh) * 0.10 * e.scrub); }
          b[sd + '_UpperArm'].getWorldPosition(vJ); vK.copy(vJ).sub(tgt); const dd = vK.length(); vK.normalize();
          tool = held; held.tipT = held.tipT || new T.Vector3(); held.tipT.copy(tgt); tgt.addScaledVector(vK, Math.min(held.tipLen, Math.max(0, dd - 0.12))); }
        else if (e.scrub > 0) { figDir(st, 1, 0, 0, vK); tgt.addScaledVector(vK, Math.sin(t * 31.4 + st.scrubPh) * 0.04 * e.scrub); }
        if (st.autoPull > 0) { b[sd + '_UpperArm'].getWorldPosition(vK); vK.sub(tgt); vK.y = 0; if (vK.lengthSq() > 1e-6) tgt.addScaledVector(vK.normalize(), st.autoPull); } }
      if (on && h.w < 0.02) { b[sd + '_Hand'].localToWorld(h.cur.copy(h.palmLocal)); }        // start from where the hand is now
      if (on) h.cur.lerp(tgt, 1 - Math.exp(-9 * dt));
      h.w = ease(h.w, on ? 1 : 0, on ? 6 : 4, dt); if (!on && h.w < 0.003) h.w = 0;
      // fingers: the action, the prop held, or the caller's choice
      let cg = h.curlGoal !== null ? h.curlGoal : (held ? held.curl : on ? 0.22 : 0.32);
      if (act && act.kind === 'reach' && act.side !== 'both' && act.side === sd) cg = act.t > act.dur * 0.75 ? act.pr.curl : 0.08;
      h.curl = ease(h.curl, cg, 8, dt);
      if (h.w > 0) {
        const U = b[sd + '_UpperArm'], Lo = b[sd + '_LowerArm'], Hn = b[sd + '_Hand'];
        h.sv[0].copy(U.quaternion); h.sv[1].copy(Lo.quaternion); h.sv[2].copy(Hn.quaternion);
        figDir(st, sd === 'L' ? 0.7 : -0.7, -0.8, -0.3, vJ);
        vK.copy(h.cur).sub(h.palmOff); reach(st, sd, vK, vJ);
        let palm = null;
        if (h.palmOn) palm = h.palm;
        else if (held && held.kind === 'vessel') palm = figDir(st, sd === 'L' ? -1 : 1, 0, 0, vH);
        else if (held && held.kind === 'cloth') palm = figDir(st, 0, 0, -1, vH);
        else if (on) { palm = figDir(st, sd === 'L' ? -0.5 : 0.5, -1, 0.1, vH); }
        orientHand(st, sd, palm, h.flat);
        if (held && held.kind === 'vessel' && Math.abs(held.tilt) > 0.01) {                     // half the pour's roll on the forearm
          Lo.getWorldPosition(vA); Hn.getWorldPosition(vB); vC.subVectors(vB, vA).normalize(); Hn.getWorldQuaternion(qD); vD.copy(h.palmN).applyQuaternion(qD);
          vE.subVectors(cam.position, vB); vE.y = 0; if (vE.lengthSq() < 1e-4) figDir(st, 0, 0, 1, vE); vE.normalize();
          const sgn = vF.crossVectors(vD, vE).dot(vC) >= 0 ? 1 : -1; rotWorld(Lo, vC, sgn * Math.abs(held.tilt) * 0.5); }
        if (h.w < 0.999) { U.quaternion.copy(qD.copy(h.sv[0]).slerp(U.quaternion, h.w)); Lo.quaternion.copy(qD.copy(h.sv[1]).slerp(Lo.quaternion, h.w)); Hn.quaternion.copy(qD.copy(h.sv[2]).slerp(Hn.quaternion, h.w)); U.updateMatrixWorld(true); }
        if (h.w > 0.98) { Hn.getWorldPosition(vB); Hn.localToWorld(h.palmOff.copy(h.palmLocal)).sub(vB); }
      }
      if (h.curl > 0.01) curlFingers(st, sd, h.curl);
      if (tool) tool.tipSide = sd; }
    // reach out of range: first tilt toward the player (to 0.35), then lean (to 0.6), as the contract's tuning protocol says; ease back once inside
    let over = -1; for (const sd of SIDES) { const h = st.H[sd]; if (h.on && h.w > 0.9) over = Math.max(over, h.rep.dist - h.rep.max); }
    if (over > -0.005) { if (st.tiltGoal + st.autoTilt < 0.35) st.autoTilt = Math.min(0.35 - st.tiltGoal, st.autoTilt + dt * 0.5);
      else if (st.leanGoal + st.autoLean < 0.6) st.autoLean = Math.min(0.6 - st.leanGoal, st.autoLean + dt * 0.5);
      else if (st.autoPull < 0.06) st.autoPull = Math.min(0.06, st.autoPull + dt * 0.1);                  // 3. the touch moves up to 6 cm toward her
      else if (st.autoSlide < 0.08 && !st.move) {                                                       // 4. she shifts her seat up to 8 cm toward it
        if (st.autoSlide === 0) { st.slideDir.set(0, 0, 0); for (const sd of SIDES) if (st.H[sd].on) st.slideDir.add(st.H[sd].goal); st.bone.C_Hips.getWorldPosition(vA);
          st.slideDir.y = 0; st.slideDir.x = st.slideDir.x / ((st.H.L.on ? 1 : 0) + (st.H.R.on ? 1 : 0)) - vA.x; st.slideDir.z = st.slideDir.z / ((st.H.L.on ? 1 : 0) + (st.H.R.on ? 1 : 0)) - vA.z; st.slideDir.normalize(); }
        st.autoSlide = Math.min(0.08, st.autoSlide + dt * 0.12); } }
    else if (over < -0.04 || over === -1) { st.autoLean = Math.max(0, st.autoLean - dt * 0.25); st.autoTilt = Math.max(0, st.autoTilt - dt * 0.25);
      st.autoPull = Math.max(0, st.autoPull - dt * 0.05); if (over === -1 || st.move) st.autoSlide = Math.max(0, st.autoSlide - dt * 0.08); }
    // 6. head and eyes: 0.7 of the gaze on the head, the rest on the eyes
    const hd = b.C_Head; let gm = st.gazeMode, tgtOn = true;
    const busy = st.H.L.on || st.H.R.on || st.acts.length > 0;
    if (st.talkT > 0 || gm === 'player') vA.copy(cam.position);
    else if (gm === 'point') vA.copy(st.gazeV);
    else if (gm === 'hands' || busy) {
      st.glanceT -= dt; if (st.glanceT < 0) { st.glancing = !st.glancing; st.glanceT = st.glancing ? rr(0.7, 1.1) : rr(2.5, 4); }
      if (gm !== 'hands' && st.glancing) vA.copy(cam.position);
      else { let c = 0; vA.set(0, 0, 0); for (const sd of SIDES) if (st.H[sd].w > 0.3) { vA.add(st.H[sd].cur); c++; } if (c) vA.divideScalar(c); else tgtOn = false; } }
    else { hd.getWorldPosition(vB); if (vB.distanceTo(cam.position) < 5) vA.copy(cam.position); else tgtOn = false; }
    let gx = 0, gy = 0;
    if (tgtOn) { st.headBase.copy(hd.quaternion); hd.parent.worldToLocal(vA).sub(hd.position).applyQuaternion(qA.copy(st.headBase).invert());
      gx = Math.atan2(vA.x, -vA.z); gy = Math.atan2(vA.y, Math.hypot(vA.x, vA.z)); if (Math.abs(gx) > 2.0) gx = gy = 0; }
    st.gx = ease(st.gx, gx, 4.5, dt); st.gy = ease(st.gy, gy, 4.5, dt);
    const hx = LB.clamp(st.gx, -1.1, 1.1) * 0.7, hy = LB.clamp(st.gy, -0.6, 0.6) * 0.7;
    hd.quaternion.multiply(qA.setFromEuler(eul.set(hy + Math.sin(t * 1.25 + st.ph - 0.6) * 0.012, -hx, Math.sin(t * 0.7 + st.ph) * 0.025, 'YXZ')));
    for (let i = 0; i < st.eyes.length; i++) st.eyes[i].rotation.set(LB.clamp(st.gy - hy, -0.35, 0.35) * 0.6, -LB.clamp(st.gx - hx, -0.6, 0.6) * 0.55, 0);
    // 7-10. face: blink, mouth, smile, surprise, blush
    st.blink -= dt; if (st.blink < 0) { st.blink = rr(2.4, 6); st.blinkPh = 0.17; }
    st.blinkPh = Math.max(0, st.blinkPh - dt);
    const FG = st.faceGoal, FV = st.face; FV.shut = ease(FV.shut, FG.shut, 6, dt); FV.surprise = ease(FV.surprise, FG.surprise, 6, dt); FV.blush = ease(FV.blush, FG.blush, 1.6, dt);
    st.smile = ease(st.smile, e.smileGoal, 3.2, dt);
    st.talkT = Math.max(0, st.talkT - dt); st.talk = ease(st.talk, st.talkT > 0 ? 1 : 0, 14, dt);
    const blinkV = st.blinkPh > 0 ? 1 - Math.abs(st.blinkPh / 0.17 - 0.5) * 2 : 0, tk = st.talk;
    f.face('Fcl_EYE_Close', Math.min(1, Math.max(blinkV, FV.shut) * (1 - FV.surprise * 0.8)));
    f.face('Fcl_MTH_Fun', LB.clamp(st.smile * 0.85, 0, 1) * (1 - 0.6 * tk));
    f.face('Fcl_EYE_Joy', LB.clamp(st.smile - 0.6, 0, 1) * 0.5 * (1 - FV.shut) * (1 - blinkV));
    f.face('Fcl_BRW_Joy', st.smile * 0.35);
    f.face('Fcl_EYE_Surprised', FV.surprise * 0.8); f.face('Fcl_BRW_Surprised', FV.surprise); f.face('Fcl_MTH_Surprised', FV.surprise * 0.45 * (1 - tk));
    f.face('Fcl_MTH_A', tk * Math.max(0, Math.sin(t * 13.1 + st.ph)) * 0.5); f.face('Fcl_MTH_O', tk * Math.max(0, Math.sin(t * 8.3 + 1 + st.ph)) * 0.32); f.face('Fcl_MTH_I', tk * Math.max(0, Math.sin(t * 10.7 + 2)) * 0.28);
    if (st.skin && Math.abs(FV.blush - st.blushDrawn) > 0.01) { st.blushDrawn = FV.blush;                // Elenwë only: a warm flush on her face and ears (never Wynn's materials)
      for (let i = 0; i < st.skin.length; i++) { const m = st.skin[i], base = st.skinBase[i], w = FV.blush * (i === 0 ? 0.35 : 0.6); m.emissive.copy(base[0]).lerp(rose, w); m.emissiveIntensity = base[1] + w * 0.35; } }
    if (st.dress && st.dress.length && !st.dress[0].visible && !(st.suit && st.suit.parent && st.suit.visible)) for (const x of st.dress) x.visible = true;   // never without a suit
    e.moving = !!st.move;
    if (e.block) { e.block.x = st.x; e.block.z = st.z; e.block.on = st.spotName === 'idle' && !st.move; }
  }
  // ------------------------------------------------------------ props per frame
  function drawCloth(pr, mode, st) {
    const C = pr.cloth, pos = pr.mesh.geometry.attributes.position, cols = C.cols, rows = C.rows;
    if (mode === 'park') { const pk = pr.park; if (pk === 'hidden') { pr.mesh.visible = false; return; } pr.mesh.visible = true;
      if (C.drawn === pk) return; C.drawn = pk;                                 // redrawn only when the park changes
      const along = 0.5 * C.w, ca = Math.cos(pk.yaw || 0), sa = Math.sin(pk.yaw || 0);           // folded in half lengthwise, then hung over the bar
      for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++) { const u = i / (cols - 1) - 0.5, v = j / (rows - 1), s = (v - 0.5) * C.h * 1.0, side = s < 0 ? -1 : 1, drop = Math.abs(s);
        const off = 0.018 + (pr.layer || 0) + 0.012 * Math.min(1, drop / 0.06), lz = u * along, lx = side * off * (drop < 0.04 ? drop / 0.04 : 1), ly = -drop + 0.012 * Math.sin(u * 9 + side);
        pos.setXYZ(j * cols + i, pk.x + lx * ca + lz * sa, pk.y + 0.012 + (pr.layer || 0) + ly, pk.z - lx * sa + lz * ca); }
      pos.needsUpdate = true; pr.mesh.geometry.computeVertexNormals(); return; }
    // held: the top edge runs between her palms, the rest hangs with a soft sag and a little sway
    C.drawn = ''; pr.mesh.visible = true;
    const hl = st.H.L, hr = st.H.R; vA.copy(hl.cur); vB.copy(hr.cur); figDir(st, 0, 0, 1, vC);
    for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++) { const u = i / (cols - 1), v = j / (rows - 1), sag = Math.sin(u * PI) * 0.06;
      vD.lerpVectors(vB, vA, u); vD.y -= sag * (1 - v * 0.5) + v * C.h; vD.addScaledVector(vC, 0.05 * Math.sin(v * PI));
      pos.setXYZ(j * cols + i, vD.x, vD.y, vD.z); }
    pos.needsUpdate = true; pr.mesh.geometry.computeVertexNormals();
    pr.obj.position.lerpVectors(vA, vB, 0.5);
  }
  function placeProps() {
    for (const name in P) { const pr = P[name], o = pr.obj;
      if (pr.holder === 'you') { if (pr.cloth) pr.mesh.visible = false; continue; }             // BODY positions what the player holds
      const st = pr.holder && ST[pr.holder];
      // a prop being returned rides in the hand until the hand reaches the park
      let carrier = st, hand = pr.hand;
      if (!st && pr.claim && ST[pr.claim]) { const a = ST[pr.claim].acts[0]; if (a && a.kind === 'return' && a.pr === pr) { carrier = ST[pr.claim]; hand = a.side; } else carrier = null; }
      if (!carrier) { if (pr.cloth) { drawCloth(pr, 'park'); o.position.set(pr.park.x, pr.park.y, pr.park.z); o.rotation.set(0, pr.park.yaw || 0, 0); continue; }
        if (pr.park === 'hidden') { o.visible = false; continue; }
        o.visible = true; qA.setFromAxisAngle(UP, pr.park.yaw || 0).multiply(pr.parkQ); o.quaternion.copy(qA); vA.copy(pr.anchor).applyQuaternion(qA); o.position.set(pr.park.x, pr.park.y, pr.park.z).sub(vA); continue; }
      o.visible = true;
      if (pr.cloth) { drawCloth(pr, 'held', carrier); continue; }
      if (hand === 'both') hand = 'R';
      const Hn = carrier.bone[hand + '_Hand']; Hn.localToWorld(o.position.copy(carrier.H[hand].gripLocal));
      if (pr.kind === 'tool') { if (pr.tipT && carrier.H[hand].on && st) vA.copy(pr.tipT).sub(o.position); else { Hn.getWorldQuaternion(qB); vA.copy(carrier.H[hand].finger).applyQuaternion(qB); }
        if (vA.lengthSq() < 1e-6) vA.set(0, 1, 0); o.quaternion.setFromUnitVectors(UP, vA.normalize()); }
      else if (pr.kind === 'vessel') { vA.subVectors(pr.aim && pr.aim.isVector3 ? pr.aim : cam.position, o.position); vA.y = 0; if (vA.lengthSq() < 0.0144) figDir(carrier, 0, 0, 1, vA); vA.y = 0; vA.normalize();
        qA.setFromAxisAngle(UP, Math.atan2(-vA.z, vA.x)); qB.setFromAxisAngle(ZV, -pr.tilt); o.quaternion.copy(qA).multiply(qB); }
      else { o.quaternion.setFromAxisAngle(UP, carrier.yaw); }
    }
  }

  return {
    update(dt, t) { for (const id in ST) poseFig(ST[id], dt, t); placeProps(); },
    onMood() {},
    dispose() { alive = false; for (const id in ST) { const e = FOLK[id]; if (e && e.block) e.block.on = false; } for (const k of addedKeys) if (window.BEDFOLK) delete window.BEDFOLK[k]; },
  };
};
})();
