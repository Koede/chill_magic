// Lantern Bath module SHELL: the room's fixed stone. Floor, sunken keyhole tub with its levels, rail, lion plinth, valves, posts,
// walls, barrel vault and ribs, the rain window, the hatch back to the Baths. Owns E.ground, E.slow, E.windowDist and every
// coordinate table the other modules read (CONTRACT.md section 3).
// Static pieces are merged into one mesh per material (see put/flush) to keep the draw calls low.
(function () { 'use strict';
const LB = window.LB = window.LB || { modules: {} }; LB.modules = LB.modules || {};
LB.modules.shell = function (LB) {
  const E = LB.E, T = LB.T, P = LB.P, G = LB.groups.shell, PI = Math.PI;
  const BT = '../../web/assets/bulk-textures/';
  LB.ownDeep(G);

  // ------------------------------------------------------------ data exports (final numbers, section 3)
  const OPEN = [[2.00, 1.80], [2.80, 1.80], [2.80, 1.30], [3.60, 1.30], [3.60, 1.80], [4.40, 1.80], [4.40, 4.50], [2.00, 4.50]];
  LB.tub = { open: OPEN, outer: { x0: 1.78, z0: 1.00, x1: 4.62, z1: 4.72 }, floorY: -0.92, rimY: 0.04, center: { x: 3.2, z: 3.15 } };
  LB.waterY = -0.12;
  LB.steps = [{ x0: 2.00, x1: 2.30, y: -0.23 }, { x0: 2.30, x1: 2.60, y: -0.46 }, { x0: 2.60, x1: 2.90, y: -0.69 }];      // all run z 2.25 to 4.50
  LB.rim = { east: { x0: 3.60, x1: 4.62, z0: 1.00, z1: 1.80, y: 0.04 }, west: { x0: 1.78, x1: 2.80, z0: 1.00, z1: 1.80, y: 0.04 }, north: { x0: 2.80, x1: 3.60, z0: 1.00, z1: 1.30, y: 0.04 } };
  LB.seat = { x: 3.20, z: 1.54, y: -0.46, yaw: PI, eye: 0.84 };
  LB.anchors = {
    tub: { x: 3.20, z: 1.54, yaw: PI, ground: -0.46, eye: 0.84 },
    basin: { x: 0.95, z: 2.85, yaw: PI / 2, ground: 0, eye: 1.62 },
    towel: { x: 1.55, z: 3.30, yaw: PI / 2, ground: 0, eye: 1.62 },
    mirror: { x: 0.95, z: 3.50, yaw: PI / 2, ground: 0, eye: 1.62 },
    settee: { x: 3.20, z: 5.95, yaw: PI, ground: 0, eye: 1.24 },        // seat top 0.44 + 0.80 (the body's head); was 1.00, inside the chest
    stand: { x: 2.35, z: 5.70, yaw: PI / 2, ground: 0, eye: 1.62 },
    out: { x: 1.55, z: 3.30, yaw: PI / 2, ground: 0, eye: 1.62 },
  };
  const sp = (x, y, z, yaw, pose) => ({ x, y, z, yaw, pose });
  LB.spots = {
    elenwe: { idle: sp(3.60, -0.92, 3.55, 1.57, 'stand'), rim: sp(3.92, 0.04, 1.62, PI - 0.25, 'kneel'), rimArms: sp(3.92, 0.04, 1.62, PI, 'kneel'),
      wait: sp(3.60, -0.92, 3.55, 1.57, 'stand'), meet: sp(3.00, -0.92, 3.50, 1.30, 'stand'), bench: sp(3.75, -0.46, 1.97, 0.95, 'stand'),
      rimBack: sp(3.92, 0.04, 1.46, PI - 0.35, 'kneel'), rimStand: sp(3.95, 0.04, 1.40, PI, 'stand'), towel: sp(1.05, 0, 3.40, -PI / 2, 'stand'),
      mirror: sp(1.20, 0, 4.15, PI / 2 - 0.25, 'stand'), pouf: sp(3.95, 0.42, 6.50, PI / 2 + 0.35, 'sitpouf') },
    second: { idle: sp(3.55, -0.92, 4.10, 1.57, 'stand'), basin: sp(0.74, 0, 3.24, 0.93, 'stand'), rim: sp(2.48, 0.04, 1.62, -(PI - 0.25), 'kneel'),
      wait: sp(3.55, -0.92, 4.10, 1.57, 'stand'), meet: sp(2.95, -0.92, 3.00, 1.9, 'stand'), bench: sp(2.55, -0.46, 2.00, -0.95, 'stand'),
      rimArms: sp(2.48, 0.04, 1.62, PI, 'kneel'), rimBack: sp(2.56, 0.04, 1.46, -(PI - 0.35), 'kneel'), feet: sp(3.05, -0.12, 2.70, 0, 'hoverkneel'),   // integrator: rimBack hip 8 cm toward the bay, feet 18 cm nearer your toes (reach protocol 3.6, step 4)
      towel: sp(1.45, 0, 2.80, -2.94, 'stand'), mirror: sp(1.20, 0, 2.85, PI / 2 + 0.25, 'stand'), pouf: sp(2.45, 0.42, 6.50, -(PI / 2 + 0.35), 'sitpouf') },
  };
  const sl = (x, y, z, yaw) => ({ x, y, z, yaw });
  LB.slots = { besideElenwe: sl(4.95, 0, 2.15, PI / 2), second: sl(5.20, 0, 4.40, PI / 2 + 0.5), overTub: sl(3.70, 1.10, 3.40, 0), vanity: sl(0.35, 0.91, 3.00, -PI / 2),
    windowSill: sl(3.20, 1.25, 7.02, 0), stoveTop: sl(6.05, 0.78, 3.00, PI / 2), tray: sl(3.20, 0.50, 6.71, PI) };
  LB.paths = {
    playerIn: [[1.60, 3.30], [2.15, 3.25], [2.45, 3.20], [2.75, 3.10], [3.10, 2.85], [3.20, 2.10]],
    playerOut: [[3.20, 2.05], [3.10, 2.85], [2.75, 3.10], [2.45, 3.20], [2.15, 3.25], [1.55, 3.30]],
    toMirror: [[0.95, 3.50]],
    toSettee: [[1.30, 4.95], [2.45, 5.95]],
    elenweIdleToRim: [[4.20, 3.00], [4.55, 2.00], [4.60, 1.05], [3.95, 1.05], [3.95, 1.40]],
    // index 0 is the stand-up point on the pier; index 5 (1.62, 1.90) is where she picks the towel off the horse
    elenweRimToTowel: [[3.95, 1.40], [3.95, 1.10], [3.20, 1.14], [2.40, 1.15], [1.85, 1.15], [1.52, 1.90], [1.62, 2.55], [1.05, 3.40]],
    elenweTowelToMirror: [[1.20, 4.15]],
    elenweMirrorToPouf: [[1.40, 5.10], [3.95, 5.10], [3.95, 6.10]],
    elenweBenchToRim: [[4.20, 2.00], [4.55, 1.90], [4.60, 1.05], [3.95, 1.05]],
    elenwePoufToIdle: [[3.95, 5.10], [4.60, 4.90], [4.50, 4.30], [4.10, 3.80]],
  };
  LB.ground = (x, z) => {
    if (x > 2.80 && x < 3.60 && z > 1.30 && z < 1.80) return -0.46;            // seat bay
    if (x > 2.00 && x < 4.40 && z > 1.80 && z < 4.50) {
      if (z < 2.25) return (x < 2.80 || x > 3.60) ? -0.46 : -0.92;            // benches, foot well
      if (x < 2.30) return -0.23; if (x < 2.60) return -0.46; if (x < 2.90) return -0.69;
      if (x > 4.05) return -0.46; return -0.92; }
    if (x > 1.78 && x < 4.62 && z > 1.00 && z < 4.72) return 0.04;            // coping, piers, north rim
    return 0; };
  E.ground = LB.ground;
  E.slow = () => LB.sc.lock ? 0 : (LB.ground(P.x, P.z) < -0.3 ? 0.55 : 1);
  E.windowDist = (x, z) => Math.hypot(x - 3.2, z - 7.2);

  // ------------------------------------------------------------ materials (section 7.1)
  const plaster = E.mat('limewash_plaster', { size: 2.0, ao: true, tint: [1.02, 0.96, 0.88] });
  const vaultM = E.mat('limewash_plaster', { size: 2.0, ao: true, tint: [1.02, 0.96, 0.88], side: T.DoubleSide });
  const floorM = E.mat('interior_tiles', { size: 1.6, ao: true, rough: 0.7, env: 0.7 });
  const marble = E.mat(BT + 'stone/acg-marble-marble001', { size: 1.1, rough: 0.55, env: 1.0, tint: [1.0, 0.97, 0.92] });
  const wet = marble.clone(); wet.roughness = marble.roughness * 0.6; wet.userData = Object.assign({}, marble.userData);
  const black = E.mat(BT + 'stone/acg-marble-marble002', { size: 0.9, rough: 0.6, env: 0.9 });
  // the tiles070 albedo is a deep blue-teal hex (mean rgb 48, 65, 72); the tint pushes it toward a bath teal
  const mosaic = E.mat(BT + 'roof-tiles/acg-tiles-3-tiles070', { size: 0.35, ao: true, rough: 0.5, env: 1.1, tint: [0.9, 1.3, 1.25] });
  const dadoM = E.mat('long_white_tiles', { size: 1.2, ao: true, env: 0.9, tint: [1.0, 0.97, 0.92] });
  const brass = E.mat('brass_aged', { metal: 1, env: 1.3, size: 0.3 });
  const iron = E.mat('cast_iron', { metal: 0.6, env: 0.8 });
  const pine = E.mat('rough_pine_door', { ao: true, tint: [0.7, 0.62, 0.55] });
  const ribM = E.mat('stone_wall', { size: 1.2, ao: true });
  const dark = E.flat(0x15120f, { rough: 1 });
  const red = E.flat(0xa83a2a, { rough: 0.3 }), blue = E.flat(0x2a4a8a, { rough: 0.3 });

  // ------------------------------------------------------------ static merge: every fixed piece goes into one mesh per material
  // (three r128 has no BufferGeometryUtils on the page, so this is a small local merge). Stone gets world-space UVs after the
  // piece is placed, so tiles and veining run on across neighbouring slabs; brass and iron keep their own UVs.
  const buckets = new Map();
  const M4 = new T.Matrix4(), Q4 = new T.Quaternion(), EU = new T.Euler(), ONE = new T.Vector3(1, 1, 1), PV = new T.Vector3();
  function put(g, m, x, y, z, rx, ry, rz, o) {
    o = o || {};
    EU.set(rx || 0, ry || 0, rz || 0); Q4.setFromEuler(EU); PV.set(x || 0, y || 0, z || 0); M4.compose(PV, Q4, ONE); g.applyMatrix4(M4);
    if (g.index) { const n = g.toNonIndexed(); g.dispose(); g = n; }
    if (!o.keepUV && m.userData.name && m.userData.name !== 'flat') E.worldUV(g, m.userData.size);
    if (!g.attributes.uv) g.setAttribute('uv', new T.BufferAttribute(new Float32Array(g.attributes.position.count * 2), 2));
    const key = m.uuid + (o.cast === false ? ':n' : ':c');
    let b = buckets.get(key); if (!b) buckets.set(key, b = { m, cast: o.cast !== false, list: [] });
    b.list.push(g); return g;
  }
  function flush() {
    for (const b of buckets.values()) {
      let n = 0; for (const g of b.list) n += g.attributes.position.count;
      const pos = new Float32Array(n * 3), nor = new Float32Array(n * 3), uv = new Float32Array(n * 2); let o = 0;
      for (const g of b.list) { const c = g.attributes.position.count;
        pos.set(g.attributes.position.array, o * 3); nor.set(g.attributes.normal.array, o * 3); uv.set(g.attributes.uv.array, o * 2); o += c; g.dispose(); }
      const g = new T.BufferGeometry();
      g.setAttribute('position', new T.BufferAttribute(pos, 3)); g.setAttribute('normal', new T.BufferAttribute(nor, 3));
      g.setAttribute('uv', new T.BufferAttribute(uv, 2)); g.setAttribute('uv2', new T.BufferAttribute(uv, 2));
      g.computeBoundingSphere();
      const mesh = new T.Mesh(g, b.m); mesh.castShadow = b.cast; mesh.receiveShadow = true; mesh.matrixAutoUpdate = false; mesh.name = 'shell:' + (b.m.userData.name || 'mat');
      G.add(mesh);
    }
    buckets.clear();
  }
  const slab = (x0, z0, x1, z1, y0, y1, m, o) => put(new T.BoxGeometry(Math.abs(x1 - x0), y1 - y0, Math.abs(z1 - z0)), m, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, 0, 0, 0, o);
  const box = (w, h, d, m, x, y, z, rx, ry, rz, o) => put(new T.BoxGeometry(w, h, d), m, x, y, z, rx, ry, rz, o);
  const KEEP = { keepUV: true };
  // a lathe from [radius, height] pairs
  const lathe = (pts, seg) => new T.LatheGeometry(pts.map(p => new T.Vector2(p[0], p[1])), seg || 16);
  // a two-strand brass rope along a straight line (a twisted pair of thin tubes)
  function rope(ax, ay, az, bx, by, bz, R, r, m) {
    const A = new T.Vector3(ax, ay, az), B = new T.Vector3(bx, by, bz), L = A.distanceTo(B), d = B.clone().sub(A).normalize();
    const u = Math.abs(d.y) > 0.9 ? new T.Vector3(1, 0, 0) : new T.Vector3(0, 1, 0); const v = new T.Vector3().crossVectors(d, u).normalize(); u.crossVectors(v, d).normalize();
    const turns = L / 0.045;
    for (let s = 0; s < 2; s++) {
      const curve = new T.Curve(); const off = s * PI;
      curve.getPoint = (t, out) => { const a = t * turns * 2 * PI + off; return (out || new T.Vector3()).copy(A).addScaledVector(d, t * L).addScaledVector(u, Math.cos(a) * R).addScaledVector(v, Math.sin(a) * R); };
      put(new T.TubeGeometry(curve, Math.max(8, Math.ceil(turns * 6)), r, 3, false), m || brass, 0, 0, 0, 0, 0, 0, { keepUV: true, cast: false });
    }
  }

  // ------------------------------------------------------------ floor and border (ShapeGeometry: shape (x, y) becomes world (x, 0, -y), so y = -z)
  const rect = (p, x0, z0, x1, z1) => { p.moveTo(x0, -z0); p.lineTo(x1, -z0); p.lineTo(x1, -z1); p.lineTo(x0, -z1); p.lineTo(x0, -z0); return p; };
  const fs = rect(new T.Shape(), 0, 0, 6.4, 7.2); fs.holes.push(rect(new T.Path(), 1.78, 1.00, 4.62, 4.72));
  put(new T.ShapeGeometry(fs, 40).rotateX(-PI / 2), floorM, 0, 0, 0, 0, 0, 0, { cast: false });
  const bs = rect(new T.Shape(), 1.66, 0.88, 4.74, 4.84); bs.holes.push(rect(new T.Path(), 1.78, 1.00, 4.62, 4.72));
  put(new T.ShapeGeometry(bs, 4).rotateX(-PI / 2), black, 0, 0.002, 0, 0, 0, 0, { cast: false });
  // a thin brass inlay line round the black border
  for (const [x0, z0, x1, z1] of [[1.62, 0.84, 4.78, 0.86], [1.62, 4.86, 4.78, 4.88], [1.62, 0.84, 1.64, 4.88], [4.76, 0.84, 4.78, 4.88]]) slab(x0, z0, x1, z1, 0, 0.004, brass, { keepUV: true, cast: false });
  // coping, piers and north rim: one extrude, outer rectangle with the keyhole as its hole, y 0 to 0.04
  const cs = rect(new T.Shape(), 1.78, 1.00, 4.62, 4.72); const kh = new T.Path(); OPEN.forEach(([x, z], i) => i ? kh.lineTo(x, -z) : kh.moveTo(x, -z)); kh.lineTo(OPEN[0][0], -OPEN[0][1]); cs.holes.push(kh);
  put(new T.ExtrudeGeometry(cs, { depth: 0.04, bevelEnabled: false }).rotateX(-PI / 2), marble);

  // ------------------------------------------------------------ the keyhole's edges: bullnose, brass rope, mosaic lining, frieze
  // inward normal of each edge (toward the water), found by probing the polygon
  const inside = (x, z) => { let c = false; for (let i = 0, j = OPEN.length - 1; i < OPEN.length; j = i++) { const [xi, zi] = OPEN[i], [xj, zj] = OPEN[j];
    if ((zi > z) !== (zj > z) && x < (xj - xi) * (z - zi) / (zj - zi) + xi) c = !c; } return c; };
  const EDGES = OPEN.map((p, i) => { const q = OPEN[(i + 1) % OPEN.length], L = Math.hypot(q[0] - p[0], q[1] - p[1]), dx = (q[0] - p[0]) / L, dz = (q[1] - p[1]) / L;
    let nx = -dz, nz = dx; const mx = (p[0] + q[0]) / 2, mz = (p[1] + q[1]) / 2; if (!inside(mx + nx * 0.01, mz + nz * 0.01)) { nx = -nx; nz = -nz; }
    return { ax: p[0], az: p[1], bx: q[0], bz: q[1], L, dx, dz, nx, nz, mx, mz }; });
  const friezeTex = LB.own(E.canvasTex(1024, 64, (g, w, h) => {
    g.fillStyle = '#1d5a5c'; g.fillRect(0, 0, w, h);
    g.fillStyle = '#121010'; g.fillRect(0, 0, w, 5); g.fillRect(0, h - 5, w, 5);
    g.fillStyle = '#c9a24a'; g.fillRect(0, 5, w, 2); g.fillRect(0, h - 7, w, 2);
    // a running wave scroll (Vitruvian): a crest that curls over into a spiral, eight per tile
    g.strokeStyle = '#d8b45a'; g.lineWidth = 3.2; g.lineCap = 'round';
    const P = w / 8, base = h - 16, top = 16;
    for (let k = -1; k <= 8; k++) { const x0 = k * P;
      g.beginPath(); g.moveTo(x0, base);
      g.bezierCurveTo(x0 + P * 0.35, base, x0 + P * 0.45, top, x0 + P * 0.66, top);
      // the curl
      const cx = x0 + P * 0.66, cy = top + 13; let a = -PI / 2, r = 13; g.moveTo(cx + Math.cos(a) * r, cy + Math.sin(a) * r);
      for (let s = 0; s < 40; s++) { a += 0.16; r *= 0.975; g.lineTo(cx + Math.cos(a) * r, cy + Math.sin(a) * r); }
      g.stroke();
      g.beginPath(); g.moveTo(x0 + P * 0.66, top); g.bezierCurveTo(x0 + P * 0.86, top, x0 + P * 0.9, base, x0 + P, base); g.stroke();
      g.fillStyle = '#d8b45a'; g.beginPath(); g.arc(x0 + P * 0.2, base - 9, 2.4, 0, 2 * PI); g.fill(); }
  }, { repeat: [1, 1] }));
  friezeTex.wrapT = T.ClampToEdgeWrapping;
  const friezeM = LB.own(new T.MeshStandardMaterial({ map: friezeTex, roughness: 0.38, metalness: 0.15, envMapIntensity: 1.0 }));
  for (const e of EDGES) {
    // bullnose along the edge: a round whose inner half hides in the lining, the other half proud of the water face
    put(new T.CylinderGeometry(0.03, 0.03, e.L + 0.03, 12, 1, true).rotateZ(PI / 2), marble, e.mx, 0.01, e.mz, 0, Math.atan2(-e.dz, e.dx), 0, { cast: false });
    // brass rope on the coping, set back from the bullnose
    const o = 0.05; rope(e.ax - e.nx * o, 0.046, e.az - e.nz * o, e.bx - e.nx * o, 0.046, e.bz - e.nz * o, 0.004, 0.0045);
    // frieze band on the pit wall just under the coping (a plane facing the water)
    const fg = new T.PlaneGeometry(e.L, 0.10); const uv = fg.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setX(i, uv.getX(i) * e.L / 1.6);
    put(fg, friezeM, e.mx + e.nx * 0.003, -0.05, e.mz + e.nz * 0.003, 0, Math.atan2(e.nx, e.nz), 0, { keepUV: true, cast: false });
  }
  // mosaic walls, 0.10 thick, outside every opening edge, from -0.95 to 0
  for (const [x0, z0, x1, z1] of [[1.90, 1.70, 2.80, 1.80], [2.70, 1.30, 2.80, 1.80], [2.70, 1.20, 3.70, 1.30], [3.60, 1.30, 3.70, 1.80], [3.60, 1.70, 4.50, 1.80], [4.40, 1.70, 4.50, 4.60], [1.90, 4.50, 4.50, 4.60], [1.90, 1.70, 2.00, 4.60]])
    slab(x0, z0, x1, z1, -0.95, 0, mosaic, { cast: false });

  // ------------------------------------------------------------ the levels: mosaic bodies with wet-marble tops (0.04, 0.02 nosing toward the water)
  slab(2.00, 1.80, 4.40, 4.50, -0.95, -0.92, mosaic, { cast: false });                    // deep floor and foot well
  const level = (x0, z0, x1, z1, y, nose) => {                                              // nose: 'x+', 'x-', 'z+'
    slab(x0, z0, x1, z1, -0.95, y - 0.04, mosaic);
    let a = x0, b = z0, c = x1, d = z1; if (nose === 'x+') c += 0.02; else if (nose === 'x-') a -= 0.02; else d += 0.02;
    slab(a, b, c, d, y - 0.04, y, wet);
    // a rounded lip on the nosing
    const L = nose === 'z+' ? x1 - x0 : z1 - z0, lip = new T.CylinderGeometry(0.02, 0.02, L, 8, 1, true);
    if (nose === 'z+') put(lip.rotateZ(PI / 2), wet, (x0 + x1) / 2, y - 0.02, d, 0, 0, 0, { cast: false });
    else put(lip.rotateX(PI / 2), wet, nose === 'x+' ? c : a, y - 0.02, (z0 + z1) / 2, 0, 0, 0, { cast: false });
  };
  level(2.80, 1.30, 3.60, 1.80, -0.46, 'z+');                                               // seat bay
  level(2.00, 1.80, 2.80, 2.25, -0.46, 'z+'); level(3.60, 1.80, 4.40, 2.25, -0.46, 'z+');   // north benches
  for (const s of LB.steps) level(s.x0, 2.25, s.x1, 4.50, s.y, 'x+');                       // the three west steps
  level(4.05, 2.25, 4.40, 4.50, -0.46, 'x-');                                               // east soaking bench
  // the carved backrest on the bay's north wall: raked 12 degrees, top at 0.0, with fluted panels and a brass rail along its crest
  {
    const rk = 12 * PI / 180, h = 0.46, cz = 1.34 - Math.sin(rk) * h / 2;
    box(0.80, h, 0.08, marble, 3.20, -0.46 + h / 2 * Math.cos(rk), cz, -rk, 0, 0);
    for (let i = 0; i < 7; i++) box(0.05, h - 0.12, 0.02, marble, 2.90 + i * 0.05 * 2, -0.46 + h / 2 * Math.cos(rk), cz + 0.045 - 0.0, -rk, 0, 0, { cast: false });
    const crest = new T.CylinderGeometry(0.018, 0.018, 0.80, 12).rotateZ(PI / 2);
    put(crest, brass, 3.20, -0.005, 1.30 - Math.sin(rk) * h + 0.05, 0, 0, 0, KEEP);
  }

  // ------------------------------------------------------------ floor medallion: an eight-point star with a wren carrying a lantern
  const medTex = LB.own(E.canvasTex(512, 512, (g, w, h) => {
    const c = w / 2; g.fillStyle = '#1b5557'; g.fillRect(0, 0, w, h);
    const star = (r0, r1, rot, fill) => { g.beginPath(); for (let i = 0; i < 16; i++) { const a = rot + i * PI / 8, r = i % 2 ? r1 : r0; g.lineTo(c + Math.cos(a) * r, c + Math.sin(a) * r); } g.closePath(); g.fillStyle = fill; g.fill(); };
    g.fillStyle = '#efe4cc'; g.beginPath(); g.arc(c, c, 246, 0, 2 * PI); g.fill();
    g.fillStyle = '#1b5557'; g.beginPath(); g.arc(c, c, 236, 0, 2 * PI); g.fill();
    star(226, 120, -PI / 2, '#c9a24a'); star(196, 104, -PI / 2 + PI / 8, '#efe4cc'); star(150, 92, -PI / 2, '#2a7a7a');
    g.strokeStyle = '#111'; g.lineWidth = 6; g.beginPath(); g.arc(c, c, 96, 0, 2 * PI); g.stroke();
    g.fillStyle = '#efe4cc'; g.beginPath(); g.arc(c, c, 93, 0, 2 * PI); g.fill();
    // the wren: round body, cocked tail, small beak; a lantern hangs from the beak
    g.fillStyle = '#b8862e';
    g.beginPath(); g.ellipse(c - 6, c + 12, 40, 30, -0.15, 0, 2 * PI); g.fill();
    g.beginPath(); g.arc(c + 30, c - 14, 20, 0, 2 * PI); g.fill();
    g.beginPath(); g.moveTo(c - 38, c + 4); g.lineTo(c - 66, c - 44); g.lineTo(c - 50, c - 48); g.lineTo(c - 26, c - 4); g.fill();
    g.beginPath(); g.moveTo(c + 48, c - 18); g.lineTo(c + 64, c - 12); g.lineTo(c + 48, c - 8); g.fill();
    g.fillStyle = '#111'; g.beginPath(); g.arc(c + 36, c - 18, 3.2, 0, 2 * PI); g.fill();
    g.strokeStyle = '#8a6420'; g.lineWidth = 3; g.beginPath(); g.moveTo(c - 20, c + 40); g.lineTo(c - 24, c + 58); g.moveTo(c + 4, c + 40); g.lineTo(c + 2, c + 58); g.stroke();
    g.beginPath(); g.moveTo(c + 58, c - 11); g.lineTo(c + 62, c + 16); g.stroke();
    g.fillStyle = '#b8862e'; g.fillRect(c + 52, c + 16, 20, 4); g.fillRect(c + 54, c + 42, 16, 4);
    g.fillStyle = '#f3c75e'; g.fillRect(c + 55, c + 20, 14, 22);
    g.fillStyle = '#b8862e'; g.fillRect(c + 61, c + 20, 2, 22);
  }));
  const medM = LB.own(new T.MeshStandardMaterial({ map: medTex, roughness: 0.4, metalness: 0.1, envMapIntensity: 1.0, polygonOffset: true, polygonOffsetFactor: -1 }));
  const med = new T.Mesh(LB.own(new T.CircleGeometry(0.55, 48).rotateX(-PI / 2)), medM); med.position.set(3.48, -0.915, 3.38); med.receiveShadow = true; G.add(med);

  // ------------------------------------------------------------ brass foot rail, its posts and lion-paw feet
  put(new T.CylinderGeometry(0.022, 0.022, 0.76, 16).rotateZ(PI / 2), brass, 3.20, -0.02, 2.30, 0, 0, 0, KEEP);
  for (const x of [2.82, 3.58]) {
    put(new T.CylinderGeometry(0.02, 0.02, 0.90, 12), brass, x, -0.47, 2.30, 0, 0, 0, KEEP);
    put(new T.SphereGeometry(0.03, 14, 10), brass, x, -0.02, 2.30, 0, 0, 0, KEEP);
    put(lathe([[0, 0], [0.05, 0.004], [0.052, 0.018], [0.04, 0.034], [0.026, 0.05], [0.02, 0.07], [0, 0.07]], 14), brass, x, -0.92, 2.30, 0, 0, 0, KEEP);
    for (let i = 0; i < 4; i++) { const a = i * PI / 2 + PI / 4; put(new T.SphereGeometry(0.018, 8, 6).scale(1, 0.7, 1), brass, x + Math.cos(a) * 0.045, -0.912, 2.30 + Math.sin(a) * 0.045, 0, 0, 0, KEEP); }
  }

  // ------------------------------------------------------------ lion plinth, rope moulding, lion, taps
  slab(2.75, 4.50, 3.65, 4.85, 0, 0.66, marble);
  slab(2.72, 4.47, 3.68, 4.88, 0.66, 0.70, marble);                                     // a cap with a small overhang
  slab(2.73, 4.48, 3.67, 4.87, 0.04, 0.10, black);                                      // dark base band
  rope(2.75, 0.58, 4.488, 3.65, 0.58, 4.488, 0.007, 0.007);
  rope(2.75, 0.12, 4.488, 3.65, 0.12, 4.488, 0.006, 0.006);
  // a shallow carved shell niche around the lion (a raised marble arch frame on the north face)
  { const arc = new T.TorusGeometry(0.27, 0.025, 6, 28, PI); put(arc, marble, 3.20, 0.30, 4.495, 0, 0, 0); box(0.05, 0.22, 0.05, marble, 2.93, 0.19, 4.495); box(0.05, 0.22, 0.05, marble, 3.47, 0.19, 4.495); }
  LB.lion = { mouth: new T.Vector3(3.20, 0.28, 4.38), impact: new T.Vector3(3.20, -0.12, 4.16), obj: null };
  const lionG = new T.Group(); lionG.name = 'lion'; G.add(lionG);
  // fallback: a brass fish spout pointing north (procedural, two lathes)
  const fishSpout = () => { const f = new T.Group();
    const body = new T.Mesh(lathe([[0, 0], [0.05, 0.03], [0.075, 0.09], [0.07, 0.16], [0.045, 0.22], [0.02, 0.25], [0.022, 0.27], [0, 0.27]], 20), brass); body.rotation.x = -PI / 2; f.add(body);
    const tail = new T.Mesh(lathe([[0, 0], [0.02, 0.0], [0.08, 0.08], [0, 0.06]], 16), brass); tail.scale.set(1, 1, 0.3); tail.rotation.x = PI / 2; f.add(tail);
    f.position.set(3.20, 0.28, 4.66); f.userData.fallback = true; return f; };
  E.model('lion_head', obj => {
    if (!obj.userData.fallback) try {
      // measured: the model is 0.32 wide, 0.44 tall, 0.21 deep, y from 0, centred in x and z. The face side carries most of the
      // detail, so the vertex mass sits toward the muzzle: turn the model so that side points north (-z).
      let zs = 0, n = 0; obj.traverse(c => { if (c.isMesh && c.geometry && c.geometry.attributes.position) { const p = c.geometry.attributes.position; for (let i = 0; i < p.count; i += 7) { zs += p.getZ(i); n++; } } });
      const faceZ = n ? zs / n : 1; obj.rotation.y = faceZ > 0 ? PI : 0;
      const bb = new T.Box3().setFromObject(obj), sz = bb.getSize(new T.Vector3()), s = 0.40 / Math.max(0.01, sz.y); obj.scale.setScalar(s);
      obj.updateMatrixWorld(true); const b2 = new T.Box3().setFromObject(obj), c2 = b2.getCenter(new T.Vector3());
      obj.position.set(3.20 - c2.x, 0.36 - c2.y, 4.47 - c2.z);
      obj.traverse(c => { if (c.isMesh) { c.castShadow = false; if (c.material) { c.material.envMapIntensity = 1.2; c.material.needsUpdate = true; } } });
    } catch (e) { console.warn('[LB shell] lion fit failed', e); }
    lionG.add(obj); LB.lion.obj = obj;
  }, { dir: '../web/assets/bulk-decor/decor-and-art/', fallback: fishSpout });
  for (const [x, cap] of [[2.95, red], [3.45, blue]]) {
    put(lathe([[0, 0], [0.04, 0], [0.04, 0.012], [0.024, 0.02], [0.018, 0.06], [0.024, 0.075], [0.02, 0.09], [0, 0.09]], 16), brass, x, 0.70, 4.62, 0, 0, 0, KEEP);
    put(new T.TorusGeometry(0.05, 0.007, 8, 24).rotateX(PI / 2), brass, x, 0.10 + 0.70 - 0.005, 4.62, 0, 0, 0, KEEP);
    for (let i = 0; i < 2; i++) put(new T.BoxGeometry(0.10, 0.007, 0.007), brass, x, 0.795, 4.62, 0, i * PI / 2, 0, KEEP);
    put(new T.SphereGeometry(0.016, 10, 8), cap, x, 0.805, 4.62, 0, 0, 0, KEEP);
  }

  // ------------------------------------------------------------ valves on the piers: east one turns (Elenwe), west one is decorative
  const wheelGeo = () => { const parts = [new T.TorusGeometry(0.07, 0.009, 8, 28).rotateX(PI / 2), new T.BoxGeometry(0.14, 0.008, 0.01), new T.BoxGeometry(0.01, 0.008, 0.14), new T.CylinderGeometry(0.016, 0.016, 0.02, 12)];
    for (let i = 0; i < 4; i++) { const a = i * PI / 2 + PI / 4; parts.push(new T.SphereGeometry(0.011, 8, 6).translate(Math.cos(a) * 0.07, 0, Math.sin(a) * 0.07)); }
    const list = parts.map(g => g.index ? g.toNonIndexed() : g); let n = 0; list.forEach(g => n += g.attributes.position.count);
    const pos = new Float32Array(n * 3), nor = new Float32Array(n * 3), uv = new Float32Array(n * 2); let o = 0;
    for (const g of list) { pos.set(g.attributes.position.array, o * 3); nor.set(g.attributes.normal.array, o * 3); uv.set(g.attributes.uv.array, o * 2); o += g.attributes.position.count; g.dispose(); }
    const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(pos, 3)); g.setAttribute('normal', new T.BufferAttribute(nor, 3)); g.setAttribute('uv', new T.BufferAttribute(uv, 2)); g.setAttribute('uv2', new T.BufferAttribute(uv, 2)); return g; };
  const wheels = [];
  for (const x of [4.24, 2.16]) {
    put(lathe([[0, 0], [0.05, 0], [0.05, 0.015], [0.03, 0.025], [0, 0.025]], 18), brass, x, 0.04, 1.33, 0, 0, 0, KEEP);
    put(new T.CylinderGeometry(0.025, 0.025, 0.27, 14), brass, x, 0.175, 1.33, 0, 0, 0, KEEP);
    put(lathe([[0, 0], [0.032, 0], [0.034, 0.02], [0.022, 0.035], [0, 0.035]], 14), brass, x, 0.29, 1.33, 0, 0, 0, KEEP);
    const w = new T.Group(); w.position.set(x, 0.34, 1.33); G.add(w);
    const wm = new T.Mesh(wheelGeo(), brass); wm.castShadow = true; w.add(wm);
    wheels.push(w); }
  const valve = { goal: 0, from: 0, k: 1, dur: 1 };
  LB.valve = { pos: new T.Vector3(4.24, 0.34, 1.33), obj: wheels[0], turn(rad, dur) { valve.from = wheels[0].rotation.y; valve.goal = valve.from + (rad || 0); valve.k = 0; valve.dur = Math.max(0.05, dur || 1); } };

  // ------------------------------------------------------------ corner posts by the lion end
  for (const [x0, z0] of [[1.66, 4.54], [4.44, 4.54]]) {
    slab(x0, z0, x0 + 0.30, z0 + 0.30, 0.04, 0.55, black);
    slab(x0 - 0.01, z0 - 0.01, x0 + 0.31, z0 + 0.31, 0.55, 0.59, marble);
    slab(x0 - 0.01, z0 - 0.01, x0 + 0.31, z0 + 0.31, 0, 0.04, marble);
    // brass bands at the cap and the plinth
    slab(x0 - 0.004, z0 - 0.004, x0 + 0.304, z0 + 0.304, 0.52, 0.53, brass, KEEP); slab(x0 - 0.004, z0 - 0.004, x0 + 0.304, z0 + 0.304, 0.06, 0.07, brass, KEEP);
  }
  LB.colliders = Object.assign(LB.colliders || {}, {
    plinth: LB.collideBox(2.75, 4.50, 3.65, 4.85), postSW: LB.collideBox(1.66, 4.54, 1.96, 4.84), postSE: LB.collideBox(4.44, 4.54, 4.74, 4.84), rail: LB.collideBox(2.80, 2.27, 3.60, 2.33) });

  // ------------------------------------------------------------ walls, dado, chair rail, skirting, cornice, vault and ribs
  E.roomWalls(6.4, 7.2, 3.0, 0.45, plaster, { N: [{ at: 0.75, w: 0.9, y0: 0, y1: 1.5 }], S: [{ at: 2.55, w: 1.3, y0: 1.2, y1: 3.1, arch: true }] }, G, { N: 0.7, S: 0.7 });
  // runs along each wall's inner face: [axis, fixed coord, from, to, sign into the room]; the north run skips the hatch
  const RUNS = [['x', 0, 0, 0.72, 1], ['x', 0, 1.68, 6.4, 1], ['x', 7.2, 0, 6.4, -1], ['z', 0, 0, 7.2, 1], ['z', 6.4, 0, 7.2, -1]];
  const strip = (r, y0, y1, proud, m, o) => { const [ax, c, a, b, s] = r; const f0 = c, f1 = c + s * proud;
    return ax === 'x' ? slab(a, Math.min(f0, f1), b, Math.max(f0, f1), y0, y1, m, o) : slab(Math.min(f0, f1), a, Math.max(f0, f1), b, y0, y1, m, o); };
  for (const r of RUNS) {
    strip(r, 0, 1.05, 0.03, dadoM, { cast: false });
    strip(r, 1.05, 1.12, 0.05, black, { cast: false });
    strip(r, 0, 0.12, 0.045, black, { cast: false });
  }
  // a stone cornice where the vault springs from the long walls
  slab(0, 0, 0.07, 7.2, 2.92, 3.0, ribM, { cast: false }); slab(6.33, 0, 6.4, 7.2, 2.92, 3.0, ribM, { cast: false });
  slab(0, 0, 0.04, 7.2, 2.86, 2.92, ribM, { cast: false }); slab(6.36, 0, 6.4, 7.2, 2.86, 2.92, ribM, { cast: false });
  // hatch surround: a dark-marble architrave round the hole
  slab(0.66, 0, 0.75, 0.035, 0, 1.58, black, { cast: false }); slab(1.65, 0, 1.74, 0.035, 0, 1.58, black, { cast: false }); slab(0.66, 0, 1.74, 0.035, 1.50, 1.60, black, { cast: false });
  const vg = new T.CylinderGeometry(7.66, 7.66, 8.1, 40, 1, true, -0.431, 0.862).rotateX(-PI / 2);
  const vault = E.mesh(vg, vaultM, 3.2, -3.96, 3.6, G); vault.castShadow = false;
  for (const z of [1.8, 3.6, 5.4]) put(new T.TorusGeometry(7.6, 0.09, 4, 24, 0.862), ribM, 3.2, -3.96, z, 0, 0, PI / 2 - 0.431, { cast: false });

  // ------------------------------------------------------------ window, leading, sill, rain
  E.glass(1.3, 1.9, 3.2, 2.15, 7.42, PI, { tint: 0xc3d5d8 });
  box(0.04, 1.9, 0.04, iron, 3.2, 2.15, 7.40, 0, 0, 0, KEEP); for (const y of [1.75, 2.35]) box(1.3, 0.03, 0.03, iron, 3.2, y, 7.40, 0, 0, 0, KEEP);
  box(1.34, 0.03, 0.03, iron, 3.2, 1.215, 7.40, 0, 0, 0, KEEP);
  // the diamond lattice in the two lower lights: thin dark bars at +-45 degrees, clipped to each light
  for (const [lx0, lx1] of [[2.55, 3.18], [3.22, 3.85]]) {
    const y0 = 1.23, y1 = 1.735, w = lx1 - lx0, h = y1 - y0, step = 0.16;
    for (const sgn of [1, -1]) for (let c = -h + step / 2; c < w + h; c += step) {
      let u0, u1; if (sgn > 0) { u0 = Math.max(0, c); u1 = Math.min(w, h + c); } else { u0 = Math.max(0, c - h); u1 = Math.min(w, c); }
      if (u1 - u0 < 0.03) continue;
      const v0 = sgn > 0 ? u0 - c : c - u0, v1 = sgn > 0 ? u1 - c : c - u1, L = Math.hypot(u1 - u0, v1 - v0);
      box(L, 0.008, 0.008, dark, lx0 + (u0 + u1) / 2, y0 + (v0 + v1) / 2, 7.405, 0, 0, sgn * PI / 4, { cast: false });
    }
  }
  slab(2.45, 6.92, 3.95, 7.32, 1.15, 1.20, marble);
  slab(2.50, 7.15, 3.90, 7.20, 1.04, 1.15, marble, { cast: false });                     // apron under the sill
  E.rainField(1.8, 4.6, -1, 5, 8.0, 13.2, 600);
  // the world outside: the 3D headland (web/tower/exterior.html) runs in one small hidden frame; every frame it is told where you stand and look (this window faces +z,
  // turned to the way the circle room's Sea Bay faces), and its picture is laid in the window's reveal, screen-space, behind the rain on the glass. ?noext keeps the painted sky.
  const ext = { frame: null, tex: null, k: 0, t0: 0, mood: 'rain', mesh: null };
  if (!/[?&]noext\b/.test(location.search) && location.protocol !== 'file:') {
    const D = 10 * PI / 180, cD = Math.cos(D), sD = Math.sin(D), fw = new T.Vector3(), u = { uExt: { value: null }, uK: { value: 0 } };
    const f = ext.frame = document.createElement('iframe'); f.setAttribute('aria-hidden', 'true'); f.tabIndex = -1; f.title = '';
    f.style.cssText = 'position:fixed;left:0;top:0;border:0;opacity:0;pointer-events:none;z-index:-1';
    const size = ext.size = () => { const k = Math.min(1, 720 / Math.max(innerWidth, innerHeight)); f.style.width = Math.round(innerWidth * k) + 'px'; f.style.height = Math.round(innerHeight * k) + 'px'; };
    f.src = new URL('../tower/exterior.html?embed=1&nopolish=1&backdrop=1&view=window', location.href).href; size(); addEventListener('resize', size);
    f.addEventListener('load', () => { try { const c = f.contentDocument.getElementById('view'); if (!c) return;
      ext.tex = new T.Texture(c); ext.tex.minFilter = ext.tex.magFilter = T.LinearFilter; ext.tex.generateMipmaps = false; u.uExt.value = ext.tex; ext.t0 = performance.now(); } catch (e) { ext.frame = null; } });
    document.body.appendChild(f);
    const mat = new T.ShaderMaterial({ uniforms: u, toneMapped: false, fog: false, depthWrite: true,
      vertexShader: 'varying vec4 vClip; void main(){ gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.); vClip = gl_Position; }',
      fragmentShader: 'precision highp float; varying vec4 vClip; uniform sampler2D uExt; uniform float uK; void main(){ gl_FragColor = vec4(texture2D(uExt, clamp(vClip.xy/vClip.w*.5+.5, .001, .999)).rgb, 1.); }' });
    ext.mesh = new T.Mesh(new T.PlaneGeometry(1.5, 2.1), mat); ext.mesh.position.set(3.2, 2.15, 7.58); ext.mesh.rotation.y = PI; ext.mesh.visible = false; ext.mesh.userData.noPick = true; E.scene.add(ext.mesh);
    ext.step = dt => { const w = ext.frame && ext.tex && ext.frame.contentWindow; if (!w) return; const rain = E.rain || 'steady'; ext.mood = rain === 'storm' ? 'storm' : rain === 'off' ? (ext.name === 'morning' ? 'golden' : 'night') : 'rain'; const cam = E.camera; cam.getWorldDirection(fw);
      const ox = cam.position.x - 3.2, oz = cam.position.z - 7.42, k = .12;
      w.WV_CAM = { p: [Math.cos(100 * PI / 180) * 1.6 + (ox * cD - oz * sD) * k, (cam.position.y - 1.7) * k, Math.sin(100 * PI / 180) * 1.6 + (ox * sD + oz * cD) * k],
        lift: 0, yaw: Math.atan2(fw.z, fw.x) + D, pitch: Math.asin(Math.max(-1, Math.min(1, fw.y))), fov: cam.fov, aspect: cam.aspect, mood: ext.mood };
      ext.tex.needsUpdate = true; if (performance.now() - ext.t0 > 2500) ext.k = Math.min(1, ext.k + dt * .8); ext.mesh.visible = ext.k > .02; };
    ext.dispose = () => { removeEventListener('resize', size); if (ext.frame) { ext.frame.src = 'about:blank'; ext.frame.remove(); } ext.frame = null;
      if (ext.tex) ext.tex.dispose(); if (ext.mesh) { E.scene.remove(ext.mesh); ext.mesh.geometry.dispose(); ext.mesh.material.dispose(); } };
  }

  // ------------------------------------------------------------ the bath rules: a painted board screwed to the north wall beside the hatch (docs/design_bible.md row 38)
  { const tex = new T.TextureLoader().load('../../web/bathhouse/rules_sign.png'); tex.encoding = T.sRGBEncoding; tex.anisotropy = 4;
    const board = E.mesh(new T.BoxGeometry(0.96, 0.60, 0.03), new T.MeshStandardMaterial({ map: tex, roughness: 0.85, metalness: 0 }), 2.65, 1.72, 0.025, G);
    board.castShadow = false; board.userData.noPick = true; }

  // ------------------------------------------------------------ the hatch back to the Baths
  box(0.9, 1.5, 0.3, dark, 1.2, 0.75, -0.25, 0, 0, 0, { cast: false });
  const hatch = E.mesh(new T.BoxGeometry(0.86, 1.46, 0.05), pine, 1.2, 0.73, -0.06, G);
  for (const y of [0.28, 1.18]) box(0.62, 0.05, 0.012, iron, 1.02, y, -0.03, 0, 0, 0, KEEP);           // strap hinges
  for (const y of [0.28, 1.18]) for (const x of [0.82, 0.98, 1.14, 1.28]) put(new T.SphereGeometry(0.008, 6, 4), iron, x, y, -0.022, 0, 0, 0, KEEP);
  // the brass fish pull (two lathes), nose up, echoing the fish panel on the Baths side
  put(lathe([[0, 0], [0.010, 0.008], [0.017, 0.028], [0.016, 0.05], [0.009, 0.068], [0, 0.074]], 14).scale(1, 1, 0.55), brass, 1.50, 0.80 - 0.035, -0.02, 0, 0, 0, KEEP);
  put(lathe([[0, 0], [0.004, 0], [0.02, -0.03], [0, -0.024]], 12).scale(1, 1, 0.3), brass, 1.50, 0.80 - 0.033, -0.02, 0, 0, 0, KEEP);
  put(new T.SphereGeometry(0.003, 6, 4), dark, 1.507, 0.80 + 0.018, -0.011, 0, 0, 0, KEEP);
  const hatchIx = LB.use1(hatch, 'duck back out to the circle room', () => {
    E.sfx('../../web/assets/bulk-sounds/door/door-stone', { volume: 0.5 });
    const url = '../bedroom/index.html?from=bathhouse';
    if (window.Wrenhaven && window.Wrenhaven.go(url)) return;   // inside the game shell
    E.go(url, 'The panel sticks. Try again in a moment.'); }, { range: 2.4 });
  LB.hatch = { obj: hatch, ix: hatchIx };

  flush();

  return {
    update(dt) { if (ext.step) ext.step(dt); if (valve.k < 1) { valve.k = Math.min(1, valve.k + dt / valve.dur); wheels[0].rotation.y = LB.lerp(valve.from, valve.goal, LB.smooth(valve.k)); } },
    onMood(name) { ext.name = name; },
    dispose() { if (ext.dispose) ext.dispose(); if (E.ground === LB.ground) E.ground = () => 0; },
  };
};
})();
