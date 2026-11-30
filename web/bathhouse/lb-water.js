// Lantern Bath module WATER (contract 4.5): the water surface and caustics, pours (the lion, the two basins, any held vessel), ripples,
// splashes and droplets, foam on the water and on you (and the attendants' hands), iridescent air bubbles that drift, wobble and pop,
// floating things (the duck), and steam.
// Hard rule, checked in code every frame: foam is never clothing. No foam instance is ever drawn within 0.12 m of your chest or wrap
// collar, or of any attendant's Spine, Chest or UpperChest bone; attendant suds live only on Hand and LowerArm; surface foam keeps
// 0.35 m (plan) away from your chest.
// Draw calls: surface, caustics, ripples, droplets, foam, bubbles, steam, lion stream, strands (+ basin steam or cup steam while on).
// Pools: foam 392 (260 on the water incl. 14 churn at the spout, 100 on you, 2 x 16 attendant suds), bubbles 90, droplets 64,
// ripples 24, strands 4. Nothing is allocated per frame.
(function () { 'use strict';
const LB = window.LB = window.LB || { modules: {} }; LB.modules = LB.modules || {};
LB.modules.water = function (LB) {
  const E = LB.E, T = LB.T, PI = Math.PI, G = LB.groups.water;
  LB.ownDeep(G);
  const Y = LB.waterY !== undefined ? LB.waterY : -0.12;
  const OPEN = (LB.tub && LB.tub.open) || [[2.00, 1.80], [2.80, 1.80], [2.80, 1.30], [3.60, 1.30], [3.60, 1.80], [4.40, 1.80], [4.40, 4.50], [2.00, 4.50]];
  const NP = OPEN.length, rnd = Math.random, rr = (a, b) => a + (b - a) * rnd(), clamp = LB.clamp;
  const sc = LB.sc;
  // scratch (hot paths use only these)
  const vA = new T.Vector3(), vB = new T.Vector3(), vC = new T.Vector3(), vD = new T.Vector3(), vU = new T.Vector3(), vW = new T.Vector3();
  const vL = new T.Vector3(), vP = new T.Vector3(), vS = new T.Vector3(), vSnd = new T.Vector3(), vBl = new T.Vector3(), vBd = new T.Vector3();
  const qA = new T.Quaternion(), mA = new T.Matrix4(), cA = new T.Color(), UPV = new T.Vector3(0, 1, 0), sV = new T.Vector3();

  // ---------------------------------------------------------------- plan helpers (the keyhole opening)
  function inPoly(x, z) { let c = false; for (let i = 0, j = NP - 1; i < NP; j = i++) { const xi = OPEN[i][0], zi = OPEN[i][1], xj = OPEN[j][0], zj = OPEN[j][1];
    if ((zi > z) !== (zj > z) && x < (xj - xi) * (z - zi) / (zj - zi) + xi) c = !c; } return c; }
  function edgeDist(x, z) { let m = 1e9; for (let i = 0, j = NP - 1; i < NP; j = i++) { const ax = OPEN[j][0], az = OPEN[j][1], bx = OPEN[i][0], bz = OPEN[i][1];
    const dx = bx - ax, dz = bz - az, l2 = dx * dx + dz * dz, k = l2 > 0 ? clamp(((x - ax) * dx + (z - az) * dz) / l2, 0, 1) : 0;
    const ex = ax + dx * k - x, ez = az + dz * k - z, d = Math.sqrt(ex * ex + ez * ez); if (d < m) m = d; } return m; }
  const inside = (x, z, inset) => inPoly(x, z) && (!inset || edgeDist(x, z) >= inset);
  const groundAt = (x, z) => (LB.ground ? LB.ground(x, z) : 0);

  // ---------------------------------------------------------------- the surface
  const sh = new T.Shape(); OPEN.forEach(([x, z], i) => i ? sh.lineTo(x, -z) : sh.moveTo(x, -z));
  const nTex = E.canvasTex(256, 256, (g, w, h) => {   // baths/room.js recipe: a tileable sum of cosines as a normal map
    const im = g.createImageData(w, h);
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const u = x / w * 6.2832, v = y / h * 6.2832;
      const dx = 0.5 * Math.cos(2 * u + v) * 2 + 0.35 * Math.cos(u - 3 * v) + 0.25 * Math.cos(4 * u + 2 * v) * 4 + 0.2 * Math.cos(7 * u - 5 * v) * 7;
      const dy = 0.5 * Math.cos(2 * u + v) + 0.35 * Math.cos(u - 3 * v) * -3 + 0.25 * Math.cos(4 * u + 2 * v) * 2 + 0.2 * Math.cos(7 * u - 5 * v) * -5;
      const k = 0.06, nx = -dx * k, ny = -dy * k, nl = Math.hypot(nx, ny, 1), i = (y * w + x) * 4;
      im.data[i] = (nx / nl * 0.5 + 0.5) * 255; im.data[i + 1] = (ny / nl * 0.5 + 0.5) * 255; im.data[i + 2] = (1 / nl * 0.5 + 0.5) * 255; im.data[i + 3] = 255; }
    g.putImageData(im, 0, 0);
  }, { repeat: [4, 3.5] });
  nTex.encoding = T.LinearEncoding;
  const COL_CLEAR = new T.Color(0x22625e), COL_MILK = new T.Color(0x3f7c76);   // integrator: deeper and clearer, so the mosaic and steps read through it
  const mat = new T.MeshStandardMaterial({ color: 0x22625e, roughness: 0.04, metalness: 0, transparent: true, opacity: 0.58, depthWrite: false,
    envMapIntensity: 1.0, normalMap: nTex, normalScale: new T.Vector2(0.45, 0.45) });
  const surf = new T.Mesh(new T.ShapeGeometry(sh, 8).rotateX(-PI / 2), mat); surf.position.y = Y; surf.renderOrder = 3; surf.name = 'lb-water-surface';
  G.add(surf); LB.probeHide.push(surf);

  // ---------------------------------------------------------------- caustics: one additive mesh over every underwater level
  const cauTex = E.canvasTex(256, 256, (g, w, h) => {   // tileable F2-F1 cell web
    const n = 14, px = [], pz = []; for (let i = 0; i < n; i++) { px.push(rnd() * w); pz.push(rnd() * h); }
    const im = g.createImageData(w, h);
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { let f1 = 1e9, f2 = 1e9;
      for (let i = 0; i < n; i++) for (let oy = -1; oy <= 1; oy++) for (let ox = -1; ox <= 1; ox++) {
        const dx = px[i] + ox * w - x, dy = pz[i] + oy * h - y, d = dx * dx + dy * dy; if (d < f1) { f2 = f1; f1 = d; } else if (d < f2) f2 = d; }
      const e = Math.sqrt(f2) - Math.sqrt(f1), l = Math.max(0, 1 - e / 7), v = Math.round(255 * l * l), i4 = (y * w + x) * 4;
      im.data[i4] = im.data[i4 + 1] = im.data[i4 + 2] = v; im.data[i4 + 3] = 255; }
    g.putImageData(im, 0, 0);
  }, { repeat: [1, 1] });
  cauTex.encoding = T.LinearEncoding; LB.own(cauTex);
  const LEVELS = [[2.80, 3.60, 1.30, 1.80, -0.46], [2.00, 2.80, 1.80, 2.25, -0.46], [3.60, 4.40, 1.80, 2.25, -0.46], [2.80, 3.60, 1.80, 2.25, -0.92],
    [2.00, 2.30, 2.25, 4.50, -0.23], [2.30, 2.60, 2.25, 4.50, -0.46], [2.60, 2.90, 2.25, 4.50, -0.69], [2.90, 4.05, 2.25, 4.50, -0.92], [4.05, 4.40, 2.25, 4.50, -0.46]];
  const cauG = new T.BufferGeometry(); { const p = [], ix = []; LEVELS.forEach(([x0, x1, z0, z1, y], k) => { const yy = y + (y < -0.9 ? 0.017 : 0.012);
      p.push(x0, yy, z0, x1, yy, z0, x1, yy, z1, x0, yy, z1); const b = k * 4; ix.push(b, b + 2, b + 1, b, b + 3, b + 2); });
    cauG.setAttribute('position', new T.Float32BufferAttribute(p, 3)); cauG.setIndex(ix); }
  const cauM = new T.ShaderMaterial({ uniforms: { map: { value: cauTex }, t: { value: 0 }, amt: { value: 0.18 }, col: { value: new T.Color(0xd9f2ee) } },
    vertexShader: 'varying vec2 vUv; varying float vD; void main(){ vec4 w = modelMatrix * vec4(position,1.0); vUv = w.xz; vD = w.y; gl_Position = projectionMatrix * viewMatrix * w; }',
    fragmentShader: 'uniform sampler2D map; uniform float t, amt; uniform vec3 col; varying vec2 vUv; varying float vD;\n' +
      'void main(){ vec2 u = vUv * 1.25; float a = texture2D(map, u + t * vec2(0.031, 0.022)).r; float b = texture2D(map, u * 1.17 + vec2(0.37, 0.11) + t * vec2(-0.024, 0.029)).r;\n' +
      'float c = min(a, b) * 1.6 + a * b * 0.6; float depth = clamp(1.15 + vD * 0.55, 0.45, 1.0); gl_FragColor = vec4(col * c * amt * depth, 1.0); }',
    transparent: true, depthWrite: false, blending: T.AdditiveBlending, fog: false });
  const caustics = new T.Mesh(cauG, cauM); caustics.renderOrder = 1; caustics.frustumCulled = false; G.add(caustics); LB.probeHide.push(caustics);

  // ---------------------------------------------------------------- ripples (24 additive rings)
  const RN = 24, rings = new T.InstancedMesh(new T.RingGeometry(0.93, 1, 40).rotateX(-PI / 2),
    new T.MeshBasicMaterial({ color: 0xd4ecef, transparent: true, opacity: 0.5, blending: T.AdditiveBlending, depthWrite: false }), RN);
  rings.instanceMatrix.setUsage(T.DynamicDrawUsage); rings.renderOrder = 4; rings.frustumCulled = false; G.add(rings); LB.probeHide.push(rings);
  const rX = new Float32Array(RN), rZ = new Float32Array(RN), rY = new Float32Array(RN), rSz = new Float32Array(RN), rStr = new Float32Array(RN), rAge = new Float32Array(RN).fill(99);
  for (let i = 0; i < RN; i++) { mA.makeScale(0, 0, 0); rings.setMatrixAt(i, mA); rings.setColorAt(i, cA.setScalar(0)); }
  let rNext = 0;
  function ripple(x, z, size, strength, y) {
    if (!isFinite(x) || !isFinite(z)) return; const i = rNext; rNext = (rNext + 1) % RN;
    rX[i] = x; rZ[i] = z; rY[i] = (y === undefined ? Y : y) + 0.003; rSz[i] = size === undefined ? 0.5 : size; rStr[i] = strength === undefined ? 0.25 : strength; rAge[i] = 0; }

  // ---------------------------------------------------------------- droplets (0..23 the two vessel arcs, 24..63 ballistic)
  const DN = 64, DRES = 24, drops = new T.InstancedMesh(new T.SphereGeometry(0.008, 6, 4),
    new T.MeshStandardMaterial({ color: 0xe2f1f4, roughness: 0.05, transparent: true, opacity: 0.75, depthWrite: false, envMapIntensity: 2 }), DN);
  drops.instanceMatrix.setUsage(T.DynamicDrawUsage); drops.renderOrder = 4; drops.frustumCulled = false; G.add(drops); LB.probeHide.push(drops);
  const dP = new Float32Array(DN * 3), dV = new Float32Array(DN * 3), dLife = new Float32Array(DN), dKill = new Float32Array(DN), dRip = new Uint8Array(DN);
  let dNext = DRES; for (let i = 0; i < DN; i++) { mA.makeScale(0, 0, 0); drops.setMatrixAt(i, mA); }
  function drop(x, y, z, vx, vy, vz, killY, rip) {
    const i = dNext; dNext = dNext + 1 >= DN ? DRES : dNext + 1;
    dP[i * 3] = x; dP[i * 3 + 1] = y; dP[i * 3 + 2] = z; dV[i * 3] = vx; dV[i * 3 + 1] = vy; dV[i * 3 + 2] = vz; dLife[i] = 2.5; dKill[i] = killY; dRip[i] = rip ? 1 : 0; }
  const killYAt = (x, z) => inside(x, z, 0) ? Y : groundAt(x, z);
  function spray(x, y, z, n, speed, up) { const ky = killYAt(x, z);
    for (let k = 0; k < n; k++) { const a = rnd() * 2 * PI, s = speed * rr(0.3, 1); drop(x, y, z, Math.cos(a) * s, up * rr(0.5, 1.2), Math.sin(a) * s, ky, k === 0); } }

  // ---------------------------------------------------------------- streams: the lion's tube and four instanced strands
  function streakTex(alongX) { const t = E.canvasTex(64, 128, (g, w, h) => {
      g.fillStyle = '#9a9a9a'; g.fillRect(0, 0, w, h);
      for (let k = 0; k < 40; k++) { const v = Math.round(rr(110, 255)); g.fillStyle = 'rgb(' + v + ',' + v + ',' + v + ')';
        if (alongX) g.fillRect(0, rnd() * h, w, rr(1, 5)); else g.fillRect(rnd() * w, 0, rr(1, 4), h); }
      for (let k = 0; k < 24; k++) { g.fillStyle = 'rgba(255,255,255,' + rr(0.15, 0.5).toFixed(2) + ')'; if (alongX) g.fillRect(rnd() * w, rnd() * h, rr(3, 10), rr(4, 14)); else g.fillRect(rnd() * w, rnd() * h, rr(2, 8), rr(6, 20)); }
    }, { repeat: alongX ? [3, 1] : [1, 2] }); t.encoding = T.LinearEncoding; return t; }
  const tubeTex = streakTex(true), strandTex = streakTex(false);
  const streamMat = (tex) => new T.MeshStandardMaterial({ color: 0xdcecf2, roughness: 0.05, metalness: 0, transparent: true, opacity: 0.72, alphaMap: tex,
    depthWrite: false, envMapIntensity: 1.8, emissive: 0x2a3a40, emissiveIntensity: 0.4 });
  const lionM = streamMat(tubeTex);
  const LSEG = 28, LRAD = 10, LTOT = LSEG * LRAD * 6;
  let lionMesh = null; const lion = { on: false, rate: 1, grow: 0, tail: 1, rip: 0, k: 0 };
  const LMOUTH = new T.Vector3(3.20, 0.28, 4.38), LIMPACT = new T.Vector3(3.20, -0.12, 4.16);
  function lionPts() { const L = LB.lion; return { m: (L && L.mouth) || LMOUTH, i: (L && L.impact) || LIMPACT }; }
  function buildLion() { const p = lionPts();
    const curve = new T.QuadraticBezierCurve3(p.m.clone(), new T.Vector3(p.m.x, 0.26, p.m.z + (p.i.z - p.m.z) * 0.64), p.i.clone());
    lionMesh = new T.Mesh(new T.TubeGeometry(curve, LSEG, 0.022, LRAD, false), lionM); lionMesh.renderOrder = 4; lionMesh.visible = false; lionMesh.frustumCulled = false;
    G.add(lionMesh); LB.probeHide.push(lionMesh); }
  const SN = 4, strands = new T.InstancedMesh(new T.CylinderGeometry(1, 1, 1, 8, 1, true), streamMat(strandTex), SN);
  strands.instanceMatrix.setUsage(T.DynamicDrawUsage); strands.renderOrder = 4; strands.frustumCulled = false; G.add(strands); LB.probeHide.push(strands);
  for (let i = 0; i < SN; i++) { mA.makeScale(0, 0, 0); strands.setMatrixAt(i, mA); }
  function strand(i, ax, ay, az, bx, by, bz, r) {   // a cylinder from a to b
    vD.set(bx - ax, by - ay, bz - az); const len = vD.length(); if (len < 1e-4 || r <= 0) { mA.makeScale(0, 0, 0); strands.setMatrixAt(i, mA); return; }
    vD.multiplyScalar(1 / len); qA.setFromUnitVectors(UPV, vD); sV.set(r, len, r); vS.set((ax + bx) / 2, (ay + by) / 2, (az + bz) / 2);
    mA.compose(vS, qA, sV); strands.setMatrixAt(i, mA); }
  // vessels: two slots, each with 12 droplets in the arc
  const vessels = [0, 1].map(i => ({ i, obj: null, on: false, k: 0, rate: 1, toMode: 0, toY: 0, toV: new T.Vector3(), rip: 0 }));
  const sinkS = [0, 1].map(i => ({ on: false, k: 0, rip: 0 }));

  // ---------------------------------------------------------------- foam (one InstancedMesh for every blob)
  const FS = 260, CHURN = 14, FSI = FS - CHURN;
  const PARTS = [
    { name: 'hair', n: 14, cam: true },
    { name: 'armL', n: 12, segs: [['elbowL', 'wristL', 0.05, 1, 0.035]] }, { name: 'armR', n: 12, segs: [['elbowR', 'wristR', 0.05, 1, 0.035]] },
    { name: 'handsYou', n: 10, segs: [['wristL', 'handL', 0, 1.25, 0.028], ['wristR', 'handR', 0, 1.25, 0.028]] },
    { name: 'shoulderL', n: 8, segs: [['shoulderL', 'elbowL', 0.08, 0.42, 0.055]] }, { name: 'shoulderR', n: 8, segs: [['shoulderR', 'elbowR', 0.08, 0.42, 0.055]] },
    { name: 'shinL', n: 10, segs: [['kneeL', 'ankleL', 0.1, 1, 0.045]] }, { name: 'shinR', n: 10, segs: [['kneeR', 'ankleR', 0.1, 1, 0.045]] },
    { name: 'footL', n: 8, segs: [['ankleL', 'toeL', 0, 1, 0.05]] }, { name: 'footR', n: 8, segs: [['ankleR', 'toeR', 0, 1, 0.05]] },
    { name: 'suds0', n: 16, suds: true, segs: [['L_LowerArm', 'L_Hand', 0.45, 1, 0.034], ['L_Hand', 'L_Index3', 0, 0.85, 0.028], ['R_LowerArm', 'R_Hand', 0.45, 1, 0.034], ['R_Hand', 'R_Index3', 0, 0.85, 0.028]] },
    { name: 'suds1', n: 16, suds: true, segs: [['L_LowerArm', 'L_Hand', 0.45, 1, 0.034], ['L_Hand', 'L_Index3', 0, 0.85, 0.028], ['R_LowerArm', 'R_Hand', 0.45, 1, 0.034], ['R_Hand', 'R_Index3', 0, 0.85, 0.028]] },
  ];
  let FN = FS; const PART = {};
  for (const p of PARTS) { p.base = FN; FN += p.n; p.level = 0; p.goal = 0; p.owner = null; p.used = 0; PART[p.name] = p;
    if (p.segs) { p.a = p.segs.map(() => new T.Vector3()); p.b = p.segs.map(() => new T.Vector3()); p.ok = p.segs.map(() => false);
      p.bones = p.suds ? p.segs.map(s => ['J_Bip_' + s[0], 'J_Bip_' + s[1]]) : null; } }
  const foamM = new T.MeshStandardMaterial({ color: 0xf4f1ec, roughness: 0.55, metalness: 0, emissive: 0x6a6f74, emissiveIntensity: 0.3 });
  const foamGeo = new T.IcosahedronGeometry(1, 1); { const fp = foamGeo.attributes.position, fn = foamGeo.attributes.normal; for (let i = 0; i < fp.count; i++) { vA.set(fp.getX(i), fp.getY(i), fp.getZ(i)).normalize(); fn.setXYZ(i, vA.x, vA.y, vA.z); } }   // smooth normals: round blobs, not facets
  const foam = new T.InstancedMesh(foamGeo, foamM, FN);
  foam.instanceMatrix.setUsage(T.DynamicDrawUsage); foam.frustumCulled = false; foam.castShadow = false; foam.receiveShadow = false; foam.name = 'lb-foam'; G.add(foam); LB.probeHide.push(foam);
  const fx = new Float32Array(FN), fz = new Float32Array(FN), fhx = new Float32Array(FN), fhz = new Float32Array(FN), fSz = new Float32Array(FN), fS = new Float32Array(FN),
    fPop = new Float32Array(FN), fPh = new Float32Array(FN), fRank = new Float32Array(FN), fLife = new Float32Array(FN), fWait = new Float32Array(FN), fAlive = new Uint8Array(FN),
    fT = new Float32Array(FN), fTh = new Float32Array(FN), fSeg = new Uint8Array(FN);
  const ISL = [[2.38, 2.04, 0.22], [4.05, 2.06, 0.22], [3.20, 2.36, 0.2], [2.58, 3.30, 0.3], [3.66, 3.04, 0.3], [4.12, 4.06, 0.25], [2.80, 4.18, 0.22]];
  { let tot = 0; for (const s of ISL) tot += s[2] * s[2]; let i = 0;
    ISL.forEach((s, k) => { const n = k === ISL.length - 1 ? FSI - i : Math.round(FSI * s[2] * s[2] / tot);
      for (let j = 0; j < n && i < FSI; j++, i++) { let x, z, d, tries = 0;
        do { const a = rnd() * 2 * PI; d = s[2] * Math.sqrt(-2 * Math.log(1 - rnd() * 0.97)) * 0.42; x = s[0] + Math.cos(a) * d; z = s[1] + Math.sin(a) * d; } while (!inside(x, z, 0.08) && ++tries < 20);
        if (!inside(x, z, 0.08)) { x = s[0]; z = s[1]; d = 0; }
        fhx[i] = fx[i] = x; fhz[i] = fz[i] = z; fSz[i] = (0.03 + 0.06 * Math.max(0, 1 - d / s[2])) * rr(0.7, 1.25); fRank[i] = rnd(); fWait[i] = rr(0, 1.5); } }); }
  for (let i = FSI; i < FS; i++) { fSz[i] = rr(0.03, 0.06); fRank[i] = 0; }
  for (const p of PARTS) for (let k = 0; k < p.n; k++) { const i = p.base + k;
    if (p.cam) { fT[i] = rr(-0.15, 0.15); fTh[i] = rr(-1, 1); fSz[i] = rr(0.008, 0.016); }
    else { fSeg[i] = k % p.segs.length; const s = p.segs[fSeg[i]]; fT[i] = rr(s[2], s[3]); fTh[i] = rr(-1.25, 1.25); fSz[i] = rr(0.011, 0.024) * (p.suds ? 0.9 : 1); } }
  for (let i = 0; i < FN; i++) { fPh[i] = rnd() * 2 * PI; fPop[i] = -1; mA.makeScale(0, 0, 0); foam.setMatrixAt(i, mA); const w = rr(0.93, 1.04); foam.setColorAt(i, cA.setRGB(w, w * rr(0.98, 1.0), w * rr(0.96, 1.0))); }

  // ---------------------------------------------------------------- air bubbles: fresnel thin-film shader, wobble, pop
  const BN = 90, aSeed = new Float32Array(BN); for (let i = 0; i < BN; i++) aSeed[i] = rnd();
  const bubG = new T.SphereGeometry(1, 14, 9); bubG.setAttribute('aSeed', new T.InstancedBufferAttribute(aSeed, 1));
  const bubM = new T.ShaderMaterial({ uniforms: { uTime: { value: 0 } },
    vertexShader: 'attribute float aSeed; varying vec3 vN; varying vec3 vV; varying float vSeed;\n' +
      'void main(){ vec4 p = vec4(position, 1.0); vec3 n = normal;\n#ifdef USE_INSTANCING\n p = instanceMatrix * p; n = mat3(instanceMatrix) * n;\n#endif\n' +
      ' vec4 mv = modelViewMatrix * p; vN = normalize(normalMatrix * n); vV = normalize(-mv.xyz); vSeed = aSeed; gl_Position = projectionMatrix * mv; }',
    fragmentShader: 'uniform float uTime; varying vec3 vN; varying vec3 vV; varying float vSeed;\n' +
      'void main(){ vec3 n = normalize(vN), v = normalize(vV); float c = abs(dot(n, v)); float f = pow(1.0 - c, 2.0);\n' +
      ' float th = vSeed * 6.2831 + uTime * 0.7 + n.y * 2.6 + n.x * 1.3 + f * 5.0; vec3 film = 0.5 + 0.5 * cos(th + vec3(0.0, 2.1, 4.2));\n' +
      ' vec3 h1 = normalize(normalize(vec3(-0.35, 0.8, 0.45)) + v), h2 = normalize(normalize(vec3(0.6, -0.2, 0.7)) + v);\n' +
      ' float sp = pow(max(dot(n, h1), 0.0), 70.0) + 0.35 * pow(max(dot(n, h2), 0.0), 24.0);\n' +
      ' vec3 col = mix(vec3(0.92, 0.96, 1.0), film, 0.7) * (0.3 + 0.9 * f) + vec3(sp);\n' +
      ' gl_FragColor = vec4(col, clamp(0.045 + 0.7 * f + sp, 0.0, 0.92)); }',
    transparent: true, depthWrite: false, fog: false });
  const bubbles = new T.InstancedMesh(bubG, bubM, BN); bubbles.instanceMatrix.setUsage(T.DynamicDrawUsage); bubbles.renderOrder = 6; bubbles.frustumCulled = false;
  bubbles.name = 'lb-bubbles'; G.add(bubbles); LB.probeHide.push(bubbles);
  const bP = new Float32Array(BN * 3), bV = new Float32Array(BN * 3), bR = new Float32Array(BN), bAge = new Float32Array(BN), bLife = new Float32Array(BN), bPop = new Float32Array(BN),
    bRise = new Float32Array(BN), bPh = new Float32Array(BN), bAlive = new Uint8Array(BN);
  for (let i = 0; i < BN; i++) { mA.makeScale(0, 0, 0); bubbles.setMatrixAt(i, mA); bPh[i] = rnd() * 2 * PI; }
  let bubFallback = false, bubChecks = 0;
  function bubbleFallback() { if (bubFallback) return; bubFallback = true;
    bubbles.material = new T.MeshStandardMaterial({ color: 0xeaf4ff, roughness: 0.05, metalness: 0, transparent: true, opacity: 0.22, depthWrite: false, envMapIntensity: 2.5 });
    bubM.dispose(); }
  function spawnBubble(x, y, z, vx, vy, vz, r) {
    let i = -1; for (let k = 0; k < BN; k++) if (!bAlive[k]) { i = k; break; } if (i < 0) return -1;
    bAlive[i] = 1; bP[i * 3] = x; bP[i * 3 + 1] = y; bP[i * 3 + 2] = z; bV[i * 3] = vx; bV[i * 3 + 1] = vy; bV[i * 3 + 2] = vz;
    bR[i] = r; bAge[i] = 0; bLife[i] = rr(3, 9); bPop[i] = -1; bRise[i] = rr(0.05, 0.15); return i; }
  let popTokens = 3;
  function popBubble(i, onWater) { if (!bAlive[i] || bPop[i] >= 0) return; bPop[i] = 0.08;
    const x = bP[i * 3], y = bP[i * 3 + 1], z = bP[i * 3 + 2], ky = killYAt(x, z);
    for (let k = 0; k < 4; k++) { const a = rnd() * 2 * PI; drop(x, y, z, Math.cos(a) * 0.35, rr(0.05, 0.35), Math.sin(a) * 0.35, ky, false); }
    if (onWater) ripple(x, z, 0.12 + bR[i] * 3, 0.18);
    LB.water.popped++;
    if (popTokens >= 1) { popTokens -= 1; vSnd.set(x, y, z); try { LB.snd.pop(clamp(0.02 / Math.max(bR[i], 0.005), 0.6, 1.8), 0.7, vSnd); } catch (e) {} } }

  // ---------------------------------------------------------------- steam
  const steam = E.particles({ count: 60, size: 1.4, opacity: 0.12, region: [2.0, 4.4, -0.10, 2.4, 1.3, 4.5], speed: 0.07 }); steam.pts.renderOrder = 4; LB.probeHide.push(steam.pts);
  const sinkSteam = E.particles({ count: 16, size: 0.5, opacity: 0.1, region: [0.25, 0.45, 1.0, 1.55, 2.75, 2.95], speed: 0.12, amount: 0 }); sinkSteam.pts.renderOrder = 4; sinkSteam.pts.visible = false;
  const cupSteam = E.particles({ count: 10, size: 0.22, opacity: 0.16, region: [0, 0.01, 0, 0.3, 0, 0.01], speed: 0.18, drift: 0.02, amount: 0 }); cupSteam.pts.renderOrder = 4; cupSteam.pts.visible = false;
  LB.probeHide.push(sinkSteam.pts, cupSteam.pts);
  let steamLevel = 1, moodSteam = 1;

  // ---------------------------------------------------------------- floating things (the duck)
  const floats = [];
  // ---------------------------------------------------------------- per-frame shared state
  const FB = []; for (let i = 0; i < 12; i++) FB.push(new T.Vector3()); let nFB = 0;   // forbidden points for the foam rule
  const HP = []; for (let i = 0; i < 6; i++) HP.push(new T.Vector3()); let nHP = 0;    // palms near the water
  const PSX = new Float32Array(6), PSZ = new Float32Array(6), PSR = new Float32Array(6), PSV = new Float32Array(6); let nPS = 0;   // push sources
  const TIPS = [new T.Vector3(), new T.Vector3()]; let nTips = 0; const TIPN = ['J_Bip_L_Index3_end', 'J_Bip_R_Index3_end'], TIPN2 = ['J_Bip_L_Index3', 'J_Bip_R_Index3'], HANDS = ['handL', 'handR'];                         // Wynn's fingertips (she pops bubbles)
  const chestP = new T.Vector3(); let chestOn = false, youOn = false;
  const check = { min: 99, hidden: 0, visible: 0, forbidden: 0, frames: 0 };
  let tNow = 0, bubAcc = 0, wadeRip = 0, lastPX = NaN, lastPZ = NaN;
  const addPush = (x, z, r, v) => { if (nPS < 6) { PSX[nPS] = x; PSZ[nPS] = z; PSR[nPS] = r; PSV[nPS] = v; nPS++; } };
  const boneOf = (id, name) => { const f = LB.FOLK[id]; return f && f.bone ? f.bone[name] : null; };

  function setFoam(i, x, y, z, sx, sy, sz) {
    if (sx > 0) { let m = 99; for (let k = 0; k < nFB; k++) { const dx = FB[k].x - x, dy = FB[k].y - y, dz = FB[k].z - z, d = Math.sqrt(dx * dx + dy * dy + dz * dz); if (d < m) m = d; }
      if (m < 0.12) { sx = sy = sz = 0; check.hidden++; } else { check.visible++; if (m < check.min) check.min = m; } }
    mA.makeScale(sx, sy, sz); mA.setPosition(x, y, z); foam.setMatrixAt(i, mA); }
  function popFoam(i, surface) { fPop[i] = 0.08;
    if (surface) { if (rnd() < 0.25) ripple(fx[i], fz[i], 0.08 + fSz[i] * 2, 0.15);
      if (sc.on && rnd() < 1 / 6 && popTokens >= 1) { popTokens -= 1; vSnd.set(fx[i], Y, fz[i]); try { LB.snd.pop(rr(0.8, 1.3), 0.35, vSnd); } catch (e) {} } } }

  // ---------------------------------------------------------------- the API
  const keyOf = from => typeof from === 'string' ? from : (from && from.uuid) || 'vessel';
  LB.water = { y: Y, mesh: surf, foamLevel: 0, popped: 0, bubbles, foam,
    ripple(x, z, size, strength, y) { ripple(x, z, size, strength, y); },
    float(obj, x, z) { if (!obj) return; let f = null; for (const e of floats) if (e.obj === obj) f = e;
      if (!f) { f = { obj, x, z, vx: 0, vz: 0, ph: rnd() * 6, yaw: obj.rotation.y }; floats.push(f); }
      f.x = x === undefined ? obj.position.x : x; f.z = z === undefined ? obj.position.z : z; obj.position.set(f.x, Y + 0.01, f.z); },
    unfloat(obj) { for (let k = floats.length - 1; k >= 0; k--) if (floats[k].obj === obj) floats.splice(k, 1); },
    popNear(point, r) { if (!point) return false; let best = -1, bd = (r === undefined ? 0.3 : r);
      for (let i = 0; i < BN; i++) if (bAlive[i] && bPop[i] < 0) { const dx = bP[i * 3] - point.x, dy = bP[i * 3 + 1] - point.y, dz = bP[i * 3 + 2] - point.z, d = Math.sqrt(dx * dx + dy * dy + dz * dz); if (d < bd) { bd = d; best = i; } }
      if (best < 0) return false; popBubble(best, false); return true; },
    foamCheck() { return { min: +check.min.toFixed(3), hidden: check.hidden, visible: check.visible, forbidden: check.forbidden }; },
    count() { let b = 0, f = 0; for (let i = 0; i < BN; i++) b += bAlive[i]; for (let i = 0; i < FN; i++) if (fS[i] > 0.01) f++; return { bubbles: b, foam: f, popped: LB.water.popped }; },
  };
  LB.pour = (on, from, opts) => {
    if (from === null || from === undefined) return;
    const rate = opts && opts.rate !== undefined ? clamp(+opts.rate || 0, 0, 1) : 1; let pos;
    if (from === 'lion') { if (!lionMesh) buildLion(); if (on && !lion.on) { lion.grow = lion.tail >= 1 ? 0 : lion.grow; lion.tail = 0; } lion.on = !!on; lion.rate = rate; pos = lionPts().m; }
    else if (typeof from === 'string' && /^sink[01]$/.test(from)) { const i = +from[4]; sinkS[i].on = !!on; const s = LB.sinks && LB.sinks[i]; pos = s && s.spout; }
    else if (from.isObject3D) {
      let v = null; for (const s of vessels) if (s.obj === from) v = s;
      if (!on) { if (v) v.on = false; }
      else { if (!v) { v = vessels[0].k <= 0 && !vessels[0].on ? vessels[0] : vessels[1].k <= 0 && !vessels[1].on ? vessels[1] : (vessels[0].k < vessels[1].k ? vessels[0] : vessels[1]); v.k = 0; }
        v.obj = from; v.on = true; v.rate = rate; v.rip = 0; v.toMode = 0; const to = opts && opts.to;
        if (typeof to === 'number' && isFinite(to)) { v.toMode = 1; v.toY = to; } else if (to && to.isVector3) { v.toMode = 2; v.toV.copy(to); } }
      pos = from.getWorldPosition(vP);
    } else return;
    try { LB.snd.pour(keyOf(from), !!on, rate, pos || undefined); } catch (e) {}
  };
  const ALLYOU = ['hair', 'armL', 'armR', 'handsYou', 'shoulderL', 'shoulderR', 'shinL', 'shinR', 'footL', 'footR'];
  function sudsPart(id, create) { let p = null; for (const n of ['suds0', 'suds1']) if (PART[n].owner === id) p = PART[n];
    if (!p && create) { const a = PART.suds0, b = PART.suds1; p = !a.owner || (a.goal === 0 && a.level === 0) ? a : !b.owner || (b.goal === 0 && b.level === 0) ? b : (a.used < b.used ? a : b); p.owner = id; p.level = 0; }
    if (p) p.used = tNow; return p; }
  LB.lather = (part, on, amount) => {
    const g = on ? clamp(amount === undefined ? 1 : +amount || 0, 0, 1) : 0;
    if (part === 'all') { for (const n of ALLYOU) PART[n].goal = g; return; }
    if (typeof part === 'string' && part.indexOf('suds:') === 0) { const p = sudsPart(part.slice(5), g > 0); if (p) p.goal = g; return; }
    if (PART[part] && !PART[part].suds) PART[part].goal = g;
  };
  LB.blow = (x, y, z, n, dir) => {
    if (x && typeof x === 'object') { dir = z; n = y; vBl.set(x.x, x.y, x.z); } else vBl.set(+x, +y, +z);
    if (!isFinite(vBl.x) || !isFinite(vBl.y) || !isFinite(vBl.z)) return;
    n = clamp(Math.round(n === undefined ? 1 : +n || 1), 1, 30);
    if (dir && dir.isVector3 && dir.lengthSq() > 1e-8) vBd.copy(dir).normalize(); else { E.camera.getWorldPosition(vBd); vBd.sub(vBl); if (vBd.lengthSq() < 1e-6) vBd.set(0, 1, 0); vBd.normalize(); }
    for (let k = 0; k < n; k++) { const s = rr(0.1, 0.28);
      spawnBubble(vBl.x + rr(-0.02, 0.02), vBl.y + rr(-0.01, 0.02), vBl.z + rr(-0.02, 0.02), vBd.x * s + rr(-0.07, 0.07), vBd.y * s + rr(-0.02, 0.08), vBd.z * s + rr(-0.07, 0.07), rr(0.007, 0.026)); }
  };
  LB.splash = (x, z, size) => { size = size === undefined ? 1 : +size || 1; if (!isFinite(x) || !isFinite(z)) return;
    const wy = inside(x, z, 0) ? Y : groundAt(x, z);
    ripple(x, z, 0.35 * size, 0.35); LB.wait(0.12, () => ripple(x, z, 0.6 * size, 0.22)); spray(x, wy + 0.01, z, Math.round(8 * size), 0.5 * size, 1.3 * Math.sqrt(size));
    if (size > 1.2 && wy === Y) { let n = 0; for (let i = 0; i < FSI && n < 3; i++) { const j = (i * 37 + (tNow * 1000 | 0)) % FSI; if (!fAlive[j]) {
      const a = rnd() * 2 * PI, d = rr(0.08, 0.2), nx = x + Math.cos(a) * d, nz = z + Math.sin(a) * d; if (!inside(nx, nz, 0.08)) continue;
      fAlive[j] = 1; fS[j] = 0.4; fPop[j] = -1; fLife[j] = rr(5, 12); fx[j] = nx; fz[j] = nz; n++; } } }
    vSnd.set(x, wy, z); try { LB.snd.splash(0.3 * size, vSnd, size > 1.2); } catch (e) {} };
  LB.steam = level => { steamLevel = clamp(+level || 0, 0, 2); };

  // ---------------------------------------------------------------- per-frame
  function gather() {
    nFB = 0; nHP = 0; nPS = 0; nTips = 0;
    const you = LB.you, J = you && you.joints; youOn = !!(you && you.visible !== false && you.pose !== 'hidden' && J && J.chest);
    chestOn = youOn;
    if (youOn) { chestP.copy(J.chest); FB[nFB++].copy(J.chest); if (J.head) FB[nFB++].copy(J.chest).lerp(J.head, 0.5);
      for (const h of HANDS) if (J[h] && Math.abs(J[h].y - Y) < 0.12) HP[nHP++].copy(J[h]); }
    const FOLK = LB.FOLK;
    for (const id in FOLK) { const b = FOLK[id] && FOLK[id].bone; if (!b) continue;
      if (b.J_Bip_C_Spine && nFB < 12) b.J_Bip_C_Spine.getWorldPosition(FB[nFB++]);
      if (b.J_Bip_C_Chest && nFB < 12) b.J_Bip_C_Chest.getWorldPosition(FB[nFB++]);
      if (b.J_Bip_C_UpperChest && nFB < 12) b.J_Bip_C_UpperChest.getWorldPosition(FB[nFB++]);
      if (b.J_Bip_L_Hand && nHP < 6) { b.J_Bip_L_Hand.getWorldPosition(HP[nHP]); if (Math.abs(HP[nHP].y - Y) < 0.12) nHP++; }
      if (b.J_Bip_R_Hand && nHP < 6) { b.J_Bip_R_Hand.getWorldPosition(HP[nHP]); if (Math.abs(HP[nHP].y - Y) < 0.12) nHP++; } }
    const sid = LB.role ? LB.role('second') : null, sb = sid && FOLK[sid] && FOLK[sid].bone;
    if (sb) for (let k = 0; k < 2; k++) { const bn = sb[TIPN[k]] || sb[TIPN2[k]]; if (bn) bn.getWorldPosition(TIPS[nTips++]); }
    check.forbidden = nFB;
  }

  function updateLion(dt) {
    if (!lionMesh) return;
    if (lion.on) { lion.grow = Math.min(1, lion.grow + dt / 0.35); lion.tail = 0; } else if (lion.grow > 0) lion.tail = Math.min(1, lion.tail + dt / 0.35);
    lion.k = lion.on ? lion.grow : 1 - lion.tail;
    const vis = lion.grow > 0 && lion.tail < 1; lionMesh.visible = vis;
    if (!vis) { if (!lion.on) lion.grow = 0; return; }
    const s0 = Math.floor(lion.tail * LSEG) * LRAD * 6, s1 = Math.max(s0, Math.floor(lion.grow * LSEG) * LRAD * 6);
    lionMesh.geometry.setDrawRange(s0, s1 - s0);
    tubeTex.offset.x -= dt * 2.2; lionM.opacity = 0.5 + 0.3 * lion.rate;
    if (lion.grow >= 1 && lion.on) { const p = lionPts().i;
      addPush(p.x, p.z, 0.6, 0.08 * lion.rate);
      lion.rip -= dt; if (lion.rip <= 0) { lion.rip = 0.18; ripple(p.x + rr(-0.03, 0.03), p.z + rr(-0.03, 0.03), 0.3 + 0.25 * lion.rate, 0.22 * lion.rate); spray(p.x, Y + 0.01, p.z, 3, 0.35, 0.9); }
      if (rnd() < dt * 0.8) spawnBubble(p.x + rr(-0.1, 0.1), Y + 0.02, p.z + rr(-0.12, 0.02), rr(-0.03, 0.03), rr(0.05, 0.1), rr(-0.05, 0), rr(0.008, 0.02)); }
  }

  function updateVessels(dt) {
    let any = false; const cam = E.camera; cam.getWorldPosition(vC);
    for (const s of vessels) {
      const base = s.i * 12;
      s.k = clamp(s.k + (s.on && s.obj ? dt * 5 : -dt * 3), 0, 1);
      if (s.k <= 0 || !s.obj || !s.obj.parent) { if (!s.on) s.obj = null; strand(s.i, 0, 0, 0, 0, 0, 0, 0); for (let j = 0; j < 12; j++) dLife[base + j] = 0; continue; }
      any = true;
      s.obj.getWorldPosition(vL); s.obj.parent.getWorldPosition(vP);
      let ty = s.toMode === 1 ? s.toY : s.toMode === 2 ? s.toV.y : (inside(vL.x, vL.z, 0) ? Y : groundAt(vL.x, vL.z));
      const v0y = 0.02, drop0 = vL.y - ty; if (drop0 < 0.01) { strand(s.i, 0, 0, 0, 0, 0, 0, 0); for (let j = 0; j < 12; j++) dLife[base + j] = 0; continue; }
      let tHit = (v0y + Math.sqrt(v0y * v0y + 19.6 * drop0)) / 9.8, vx, vz;
      if (s.toMode === 2) { vx = (s.toV.x - vL.x) / tHit; vz = (s.toV.z - vL.z) / tHit; }
      else { let hx = vL.x - vP.x, hz = vL.z - vP.z; const hl = Math.sqrt(hx * hx + hz * hz); if (hl > 1e-4) { hx /= hl; hz /= hl; } else { hx = 0; hz = 0; }
        const sp = 0.18 + 0.22 * s.rate; vx = hx * sp; vz = hz * sp; }
      // a stream poured over your head stops at your hair and runs off around the view
      let head = false; { const dx = vC.x - vL.x, dz = vC.z - vL.z; if (s.toMode !== 2 && dx * dx + dz * dz < 0.09 && vL.y > vC.y + 0.1 && ty < vC.y) {
        const hy = vC.y + 0.1, dd = vL.y - hy; tHit = (v0y + Math.sqrt(v0y * v0y + 19.6 * dd)) / 9.8; head = true; } }
      const ix = vL.x + vx * tHit, iy = vL.y + v0y * tHit - 4.9 * tHit * tHit, iz = vL.z + vz * tHit;
      strand(s.i, vL.x, vL.y, vL.z, ix, iy, iz, (0.0035 + 0.0065 * s.rate) * s.k);
      for (let j = 0; j < 12; j++) { const q = ((j / 12 + tNow * 1.7 + s.i * 0.37) % 1), tt = q * tHit, i = base + j;
        dP[i * 3] = vL.x + vx * tt + Math.sin(j * 2.3 + tNow * 9) * 0.004; dP[i * 3 + 1] = vL.y + v0y * tt - 4.9 * tt * tt; dP[i * 3 + 2] = vL.z + vz * tt + Math.cos(j * 1.7 + tNow * 8) * 0.004;
        dV[i * 3] = vx; dV[i * 3 + 1] = v0y - 9.8 * tt; dV[i * 3 + 2] = vz; dLife[i] = s.k; }
      s.rip -= dt;
      if (s.rip <= 0) { s.rip = 0.18;
        if (head) { for (let k = 0; k < 3; k++) { const a = rnd() * 2 * PI; drop(ix + Math.cos(a) * 0.12, iy - 0.05, iz + Math.sin(a) * 0.12, Math.cos(a) * 0.25, rr(-0.4, 0.1), Math.sin(a) * 0.25, killYAt(ix, iz), true); } }
        else if (Math.abs(iy - Y) < 0.02 && inside(ix, iz, 0)) { ripple(ix, iz, 0.22 + 0.2 * s.rate, 0.26 * s.k); spray(ix, Y + 0.01, iz, 2, 0.3, 0.7); }
        else if (s.toMode !== 2) spray(ix, iy + 0.005, iz, 2, 0.25, 0.5); }
      if (!head && Math.abs(iy - Y) < 0.02) addPush(ix, iz, 0.35, 0.08 * s.k);
    }
    return any;
  }

  function updateSinks(dt) {
    let any = false, sx = 0, sz = 0;
    for (let i = 0; i < 2; i++) { const s = sinkS[i], sk = LB.sinks && LB.sinks[i];
      s.k = clamp(s.k + (s.on && sk ? dt * 4 : -dt * 3), 0, 1);
      if (s.k <= 0 || !sk || !sk.spout) { strand(2 + i, 0, 0, 0, 0, 0, 0, 0); continue; }
      any = true; const sp = sk.spout; let wy = sk.pos ? sk.pos.y - 0.05 : sp.y - 0.15; if (sk.water) { sk.water.getWorldPosition(vA); wy = vA.y; }
      const bx = sp.x + 0.025, bz = sp.z; strand(2 + i, sp.x + 0.004, sp.y - 0.01, sp.z, bx, wy, bz, 0.0055 * s.k);
      s.rip -= dt; if (s.rip <= 0) { s.rip = 0.22; ripple(bx, bz, 0.09, 0.22 * s.k, wy); if (rnd() < 0.6) drop(bx, wy + 0.005, bz, rr(-0.15, 0.15), rr(0.3, 0.6), rr(-0.15, 0.15), wy, false); }
      sx = sk.pos ? sk.pos.x : bx; sz = bz; }
    const r = sinkSteam.o.region; if (any) { r[0] = sx - 0.12; r[1] = sx + 0.12; r[2] = 0.98; r[3] = 1.5; r[4] = sz - 0.12; r[5] = sz + 0.12; }
    sinkSteam.amount = LB.lerp(sinkSteam.amount, any ? moodSteam : 0, Math.min(1, dt * 0.8)); sinkSteam.pts.visible = sinkSteam.amount > 0.02;
    return any;
  }

  function updateCupSteam(dt) {
    const cup = LB.prop && LB.prop.cup; let on = false;
    if (cup && cup.obj && cup.obj.parent && (cup.holder === 'you' || (sc.on && sc.step === sc.teaStep && cup.holder))) { cup.obj.getWorldPosition(vA); on = true;
      const r = cupSteam.o.region; r[0] = vA.x - 0.025; r[1] = vA.x + 0.025; r[2] = vA.y + 0.04; r[3] = vA.y + 0.32; r[4] = vA.z - 0.025; r[5] = vA.z + 0.025; }
    cupSteam.amount = LB.lerp(cupSteam.amount, on ? 1 : 0, Math.min(1, dt * 1.5)); cupSteam.pts.visible = cupSteam.amount > 0.02;
  }

  function updateSurfaceFoam(dt, t) {
    const W = LB.water, fl = W.foamLevel * 1.1;
    for (let i = 0; i < FSI; i++) {
      const want = fRank[i] < fl;
      if (fAlive[i]) {
        if (fPop[i] >= 0) { fPop[i] -= dt; if (fPop[i] < 0) { fAlive[i] = 0; fS[i] = 0; fWait[i] = rr(0.4, 3); } }
        else { fS[i] = Math.min(1, fS[i] + dt * 1.6); fLife[i] -= dt; if (fLife[i] <= 0 || (!want && rnd() < dt * 0.9)) popFoam(i, true); }
      } else { fWait[i] -= dt; if (fWait[i] <= 0) { if (want) { fAlive[i] = 1; fS[i] = 0; fPop[i] = -1; fLife[i] = rr(6, 25); fx[i] = fhx[i] + rr(-0.03, 0.03); fz[i] = fhz[i] + rr(-0.03, 0.03); } else fWait[i] = rr(0.6, 2); } }
      if (!fAlive[i]) { setFoam(i, 0, -9, 0, 0, 0, 0); continue; }
      // drift, a weak pull home, pushes from the spout, pours, wading and palms
      let x = fx[i], z = fz[i];
      let vx = 0.02 * Math.sin(0.3 * t + 1.7 * z) + (fhx[i] - x) * 0.06, vz = 0.02 * Math.cos(0.27 * t + 1.3 * x) + (fhz[i] - z) * 0.06;
      for (let k = 0; k < nPS; k++) { const dx = x - PSX[k], dz = z - PSZ[k], d = Math.sqrt(dx * dx + dz * dz); if (d < PSR[k] && d > 1e-4) { const f = PSV[k] * (1 - d / PSR[k]) * 2.2 / d; vx += dx * f; vz += dz * f; } }
      let nx = x + vx * dt, nz = z + vz * dt;
      for (let k = 0; k < nHP; k++) { const dx = nx - HP[k].x, dz = nz - HP[k].z, d = Math.sqrt(dx * dx + dz * dz); if (d < 0.12 && d > 1e-4) { nx = HP[k].x + dx / d * 0.12; nz = HP[k].z + dz / d * 0.12; } }
      if (chestOn) { const dx = nx - chestP.x, dz = nz - chestP.z, d = Math.sqrt(dx * dx + dz * dz); if (d < 0.35) { const k = d > 1e-4 ? 0.35 / d : 0; nx = chestP.x + (d > 1e-4 ? dx * k : 0.35); nz = chestP.z + (d > 1e-4 ? dz * k : 0); } }
      if (inside(nx, nz, 0.08)) { fx[i] = nx; fz[i] = nz; }
      x = fx[i]; z = fz[i];
      let hide = false; if (chestOn) { const dx = x - chestP.x, dz = z - chestP.z; if (dx * dx + dz * dz < 0.1225) hide = true; }
      const pm = fPop[i] >= 0 ? 1.2 * fPop[i] / 0.08 : fS[i], wob = 1 + 0.06 * Math.sin(2.3 * t + fPh[i]), s = hide ? 0 : fSz[i] * pm * wob;
      setFoam(i, x, Y + 0.002 * Math.sin(1.7 * t + fPh[i]), z, s, s * 0.45 * (2 - wob), s);
    }
    // churn at the lion's impact
    const p = lionPts().i, k = lion.grow >= 1 && lion.on ? lion.rate : Math.max(0, lion.k * 0.8);
    for (let i = FSI; i < FS; i++) {
      fLife[i] -= dt; if (fLife[i] <= 0) { fLife[i] = rr(0.25, 0.8); const a = rnd() * 2 * PI, d = rr(0.02, 0.13); fx[i] = p.x + Math.cos(a) * d; fz[i] = p.z + Math.sin(a) * d * 0.8 - 0.02; }
      const ph = fLife[i] / 0.8, s = k > 0.02 ? fSz[i] * k * Math.min(1, ph * 3) * (0.8 + 0.3 * Math.sin(9 * t + fPh[i])) : 0;
      setFoam(i, fx[i], Y + 0.004, fz[i], s, s * 0.5, s);
    }
  }

  function updateLimbFoam(dt, t) {
    const J = LB.you && LB.you.joints, cam = E.camera;
    for (const p of PARTS) {
      const gN = p.goal * p.n; if (p.level < gN) p.level = Math.min(gN, p.level + dt * 6); else p.level = Math.max(gN, p.level - dt * 4);
      let ok = false;
      if (p.cam) ok = youOn;
      else if (p.suds) { const f = p.owner && LB.FOLK[p.owner]; if (f && f.bone) { ok = true;
          for (let s = 0; s < p.segs.length; s++) { const ba = f.bone[p.bones[s][0]], bb = f.bone[p.bones[s][1]]; p.ok[s] = !!(ba && bb); if (p.ok[s]) { ba.getWorldPosition(p.a[s]); bb.getWorldPosition(p.b[s]); } } } }
      else if (youOn) { ok = true; for (let s = 0; s < p.segs.length; s++) { const ja = J[p.segs[s][0]], jb = J[p.segs[s][1]]; p.ok[s] = !!(ja && jb); if (p.ok[s]) { p.a[s].copy(ja); p.b[s].copy(jb); } } }
      if (p.suds && p.level <= 0 && p.goal <= 0 && p.owner && tNow - p.used > 5) p.owner = null;
      for (let k = 0; k < p.n; k++) { const i = p.base + k, want = k < p.level;
        if (want) { if (fPop[i] >= 0) fPop[i] = -1; fS[i] = Math.min(1, fS[i] + dt * 3); }
        else if (fS[i] > 0) { if (fPop[i] < 0) { fPop[i] = 0.08; if (ok && rnd() < 0.3 && popTokens >= 1 && sc.on) { popTokens -= 1; try { LB.snd.pop(rr(1.1, 1.6), 0.25); } catch (e) {} } }
          fPop[i] -= dt; if (fPop[i] < 0) { fS[i] = 0; fPop[i] = -1; } }
        if (!ok || fS[i] <= 0) { setFoam(i, 0, -9, 0, 0, 0, 0); continue; }
        const pm = fPop[i] >= 0 ? 1.2 * fPop[i] / 0.08 : fS[i], wob = 1 + 0.06 * Math.sin(2.9 * t + fPh[i]), s = fSz[i] * pm * wob;
        if (p.cam) { vA.set(fT[i], 0.172 + 0.01 * Math.abs(fTh[i]) + 0.002 * Math.sin(1.3 * t + fPh[i]), -0.22 + 0.03 * fTh[i]).applyMatrix4(cam.matrixWorld);
          setFoam(i, vA.x, vA.y, vA.z, s, s * 0.8, s); continue; }
        const sg = fSeg[i], seg = p.segs[sg]; if (!p.ok[sg]) { setFoam(i, 0, -9, 0, 0, 0, 0); continue; }
        vD.subVectors(p.b[sg], p.a[sg]); const len = vD.length(); if (len < 1e-4) { setFoam(i, 0, -9, 0, 0, 0, 0); continue; } vD.multiplyScalar(1 / len);
        vU.copy(UPV).addScaledVector(vD, -vD.y); if (vU.lengthSq() < 1e-4) vU.set(1, 0, 0).addScaledVector(vD, -vD.x); vU.normalize(); vW.crossVectors(vD, vU);
        const r = seg[4] + s * 0.35, c = Math.cos(fTh[i]), sn = Math.sin(fTh[i]);
        vA.copy(p.a[sg]).addScaledVector(vD, len * fT[i]).addScaledVector(vU, r * c).addScaledVector(vW, r * sn);
        setFoam(i, vA.x, vA.y, vA.z, s, s * 0.85, s);
      }
    }
  }

  function updateBubbles(dt, t) {
    let alive = 0;
    for (let i = 0; i < BN; i++) { if (!bAlive[i]) continue; alive++;
      const o = i * 3;
      if (bPop[i] >= 0) { bPop[i] -= dt; if (bPop[i] < 0) { bAlive[i] = 0; mA.makeScale(0, 0, 0); bubbles.setMatrixAt(i, mA); continue; }
        const s = bR[i] * 1.2 * bPop[i] / 0.08; mA.makeScale(s, s, s); mA.setPosition(bP[o], bP[o + 1], bP[o + 2]); bubbles.setMatrixAt(i, mA); continue; }
      bAge[i] += dt;
      const drag = Math.exp(-1.3 * dt); bV[o] *= drag; bV[o + 2] *= drag; bV[o + 1] += (bRise[i] - bV[o + 1]) * Math.min(1, 1.4 * dt);
      bP[o] += (bV[o] + 0.035 * Math.sin(1.9 * t + bPh[i])) * dt; bP[o + 1] += bV[o + 1] * dt; bP[o + 2] += (bV[o + 2] + 0.035 * Math.cos(1.6 * t + bPh[i] * 1.3)) * dt;
      const x = bP[o], y = bP[o + 1], z = bP[o + 2], r = bR[i];
      let pop = bAge[i] > bLife[i] || x < 0.2 || x > 6.2 || z < 0.2 || z > 7.0 || y > 3.0, onW = false;
      if (!pop && y < Y + r && bV[o + 1] <= 0.02 && inside(x, z, 0)) { pop = true; onW = true; }
      if (!pop && y < groundAt(x, z) + r && !inside(x, z, 0)) pop = true;
      for (let k = 0; k < nTips && !pop; k++) { const dx = TIPS[k].x - x, dy = TIPS[k].y - y, dz = TIPS[k].z - z; if (dx * dx + dy * dy + dz * dz < (0.05 + r) * (0.05 + r)) pop = true; }
      if (pop) { popBubble(i, onW); continue; }
      const w = 0.09 * Math.sin(7.5 * t + bPh[i] * 3), sg = Math.min(1, bAge[i] * 8);
      mA.makeScale(r * (1 + w) * sg, r * (1 - w) * sg, r * (1 + w * 0.6) * sg); mA.setPosition(x, y, z); bubbles.setMatrixAt(i, mA);
    }
    // the foam breathes out a bubble now and then while you are in the bath
    if (sc.on && LB.water.foamLevel > 0.15) { bubAcc += dt * LB.water.foamLevel * 0.9;
      while (bubAcc > 1) { bubAcc -= 1; const j = (rnd() * FSI) | 0; if (fAlive[j] && fPop[j] < 0) spawnBubble(fx[j], Y + 0.02, fz[j], rr(-0.02, 0.02), rr(0.04, 0.09), rr(-0.02, 0.02), rr(0.008, 0.022)); } }
    let top = 0; for (let i = BN - 1; i >= 0; i--) if (bAlive[i]) { top = i + 1; break; } bubbles.count = top; bubbles.visible = alive > 0;
  }

  function updateDrops(dt) {
    let alive = 0;
    for (let i = 0; i < DN; i++) { const o = i * 3;
      if (i < DRES) { if (dLife[i] <= 0) { mA.makeScale(0, 0, 0); drops.setMatrixAt(i, mA); continue; } alive++;
        vD.set(dV[o], dV[o + 1], dV[o + 2]); const sp = vD.length(); if (sp > 1e-4) qA.setFromUnitVectors(UPV, vD.multiplyScalar(1 / sp)); else qA.identity();
        const k = dLife[i]; sV.set(k, k * (1 + sp * 1.4), k); vS.set(dP[o], dP[o + 1], dP[o + 2]); mA.compose(vS, qA, sV); drops.setMatrixAt(i, mA); continue; }
      if (dLife[i] <= 0) continue;
      dLife[i] -= dt; dV[o + 1] -= 9.8 * dt; dP[o] += dV[o] * dt; dP[o + 1] += dV[o + 1] * dt; dP[o + 2] += dV[o + 2] * dt;
      if (dP[o + 1] < dKill[i] && dV[o + 1] < 0) { dLife[i] = 0; if (dRip[i] && Math.abs(dKill[i] - Y) < 0.01) ripple(dP[o], dP[o + 2], 0.1, 0.16); }
      if (dLife[i] <= 0) { mA.makeScale(0, 0, 0); drops.setMatrixAt(i, mA); continue; }
      alive++; vD.set(dV[o], dV[o + 1], dV[o + 2]); const sp = vD.length(); if (sp > 1e-4) qA.setFromUnitVectors(UPV, vD.multiplyScalar(1 / sp)); else qA.identity();
      sV.set(1, 1 + sp * 0.8, 1); vS.set(dP[o], dP[o + 1], dP[o + 2]); mA.compose(vS, qA, sV); drops.setMatrixAt(i, mA);
    }
    drops.visible = alive > 0;
  }

  function updateRipples(dt) {
    let alive = 0;
    for (let i = 0; i < RN; i++) { if (rAge[i] > 1.4) { if (rAge[i] < 50) { rAge[i] = 99; mA.makeScale(0, 0, 0); rings.setMatrixAt(i, mA); rings.setColorAt(i, cA.setScalar(0)); } continue; }
      rAge[i] += dt; const k = Math.min(1, rAge[i] / 1.4), e = 1 - (1 - k) * (1 - k), s = 0.05 + (rSz[i] - 0.05) * e;
      mA.makeScale(s, 1, s); mA.setPosition(rX[i], rY[i], rZ[i]); rings.setMatrixAt(i, mA); rings.setColorAt(i, cA.setScalar(rStr[i] * 1.3 * (1 - k) * (1 - k * 0.5))); alive++; }
    rings.visible = alive > 0;
  }

  function updateFloats(dt, t) {
    for (const f of floats) {
      let vx = 0.02 * Math.sin(0.3 * t + 1.7 * f.z) * 0.6, vz = 0.02 * Math.cos(0.27 * t + 1.3 * f.x) * 0.6;
      for (let k = 0; k < nPS; k++) { const dx = f.x - PSX[k], dz = f.z - PSZ[k], d = Math.sqrt(dx * dx + dz * dz); if (d < PSR[k] + 0.1 && d > 1e-4) { const g = PSV[k] * 2 / d; f.vx += dx * g * dt * 4; f.vz += dz * g * dt * 4; } }
      f.vx *= Math.exp(-0.8 * dt); f.vz *= Math.exp(-0.8 * dt);
      const nx = f.x + (vx + f.vx) * dt, nz = f.z + (vz + f.vz) * dt;
      if (inside(nx, nz, 0.1)) { f.x = nx; f.z = nz; } else { f.vx *= -0.5; f.vz *= -0.5; }
      let bob = 0; for (let i = 0; i < RN; i++) { if (rAge[i] > 1.4) continue; const dx = f.x - rX[i], dz = f.z - rZ[i], d = Math.sqrt(dx * dx + dz * dz), rad = 0.05 + (rSz[i] - 0.05) * Math.min(1, rAge[i] / 1.4);
        if (Math.abs(d - rad) < 0.08) bob += rStr[i] * 0.025 * Math.cos((d - rad) / 0.08 * PI * 0.5) * (1 - rAge[i] / 1.4); }
      const o = f.obj; o.position.set(f.x, Y + 0.008 + bob + 0.003 * Math.sin(1.4 * t + f.ph), f.z);
      o.rotation.y = f.yaw + 0.25 * Math.sin(0.11 * t + f.ph); o.rotation.z = 0.05 * Math.sin(1.1 * t + f.ph) + bob * 2; o.rotation.x = 0.04 * Math.cos(0.9 * t + f.ph);
    }
  }

  return {
    update(dt, t) {
      if (t === undefined) t = E.time; tNow = t;
      const W = LB.water; W.foamLevel = clamp(W.foamLevel - 0.01 * dt, 0, 1);
      popTokens = Math.min(3, popTokens + dt * 6);
      check.min = 99; check.hidden = 0; check.visible = 0;
      gather();
      // wading: ripples and a push around your shins
      const P = LB.P || E.player;
      if (P && isFinite(lastPX)) { const dx = P.x - lastPX, dz = P.z - lastPZ, v = Math.sqrt(dx * dx + dz * dz) / Math.max(dt, 1e-3);
        if (v > 0.15 && v < 5 && inside(P.x, P.z, 0) && groundAt(P.x, P.z) < -0.2) { addPush(P.x, P.z, 0.5, 0.15); wadeRip -= dt; if (wadeRip <= 0) { wadeRip = 0.4; ripple(P.x, P.z, 0.45, 0.16); } } }
      if (P) { lastPX = P.x; lastPZ = P.z; }
      updateLion(dt); const ves = updateVessels(dt), snk = updateSinks(dt);
      strands.visible = ves || snk; if (ves || snk) strandTex.offset.y += dt * 2.4;
      updateSurfaceFoam(dt, t); updateLimbFoam(dt, t); foam.instanceMatrix.needsUpdate = true;
      updateBubbles(dt, t); bubbles.instanceMatrix.needsUpdate = true; bubM.uniforms.uTime.value = t;
      updateDrops(dt); drops.instanceMatrix.needsUpdate = true;
      updateRipples(dt); rings.instanceMatrix.needsUpdate = true; if (rings.instanceColor) rings.instanceColor.needsUpdate = true;
      updateFloats(dt, t); updateCupSteam(dt);
      strands.instanceMatrix.needsUpdate = true;
      // the surface: drifting normals, livelier under the spout, a little milkier with foam
      const agit = 0.45 + 0.35 * lion.k; nTex.offset.x += dt * 0.012 * (1 + lion.k); nTex.offset.y += dt * 0.008;
      mat.normalScale.x = mat.normalScale.y = LB.lerp(mat.normalScale.x, agit, Math.min(1, dt * 2));
      mat.color.copy(COL_CLEAR).lerp(COL_MILK, clamp(W.foamLevel, 0, 1) * 0.35);
      cauM.uniforms.t.value = t; cauM.uniforms.amt.value = 0.18 * (1 + 0.35 * lion.k);
      steam.amount = moodSteam * steamLevel; steam.pts.visible = steam.amount > 0.01;
      check.frames++;
      if (!bubFallback && bubChecks < 30 && bubbles.visible) { bubChecks++; try { const pr = E.renderer.properties.get(bubM), pg = pr && pr.program; if (pg && pg.diagnostics && pg.diagnostics.runnable === false) bubbleFallback(); } catch (e) {} }
    },
    onMood(name, mood) { moodSteam = mood && mood.steam !== undefined ? mood.steam : 1; },
    dispose() {
      for (const p of [steam, sinkSteam, cupSteam]) { if (p.pts.parent) p.pts.parent.remove(p.pts); p.pts.geometry.dispose(); p.m.dispose(); p.amount = 0; }
      floats.length = 0; if (bubFallback) bubbles.material.dispose(); else bubM.dispose(); cauM.dispose(); nTex.dispose(); tubeTex.dispose(); strandTex.dispose();
    },
  };
};
})();
