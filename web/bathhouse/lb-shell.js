// Lantern Bath module SHELL: the room's fixed stone. Floor, sunken keyhole tub with its levels, rail, lion plinth, valves, posts,
// walls, barrel vault and ribs, the rain window, the hatch back to the Baths. Owns E.ground, E.slow, E.windowDist and every
// coordinate table the other modules read (CONTRACT.md section 3).
// SKELETON STUB: placeholder geometry at the real coordinates; the data exports are final.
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
    settee: { x: 3.20, z: 5.95, yaw: PI, ground: 0, eye: 1.00 },
    stand: { x: 2.35, z: 5.70, yaw: PI / 2, ground: 0, eye: 1.62 },
    out: { x: 1.55, z: 3.30, yaw: PI / 2, ground: 0, eye: 1.62 },
  };
  const sp = (x, y, z, yaw, pose) => ({ x, y, z, yaw, pose });
  LB.spots = {
    elenwe: { idle: sp(4.90, 0, 1.40, 1.42, 'stand'), rim: sp(3.92, 0.04, 1.62, PI - 0.25, 'rimsit'), rimArms: sp(3.92, 0.04, 1.62, PI, 'rimsit'),
      rimBack: sp(3.92, 0.04, 1.46, PI - 0.35, 'rimsit'), rimStand: sp(3.95, 0.04, 1.40, PI, 'stand'), towel: sp(1.05, 0, 3.40, -PI / 2, 'stand'),
      mirror: sp(1.20, 0, 4.15, PI / 2 - 0.25, 'stand'), pouf: sp(3.95, 0.42, 6.50, PI / 2 + 0.35, 'sitpouf') },
    second: { idle: sp(1.15, 0, 3.95, PI / 2, 'stand'), basin: sp(1.35, 0, 3.40, 0.63, 'stand'), rim: sp(2.48, 0.04, 1.62, -(PI - 0.25), 'rimsit'),
      rimArms: sp(2.48, 0.04, 1.62, PI, 'rimsit'), rimBack: sp(2.48, 0.04, 1.46, -(PI - 0.35), 'rimsit'), feet: sp(2.95, -0.12, 2.88, 0, 'hoverkneel'),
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
    elenweIdleToRim: [[4.60, 1.05], [3.95, 1.05], [3.95, 1.40]],
    // index 0 is the stand-up point on the pier; index 5 (1.62, 1.90) is where she picks the towel off the horse
    elenweRimToTowel: [[3.95, 1.40], [3.95, 1.10], [3.20, 1.14], [2.40, 1.15], [1.85, 1.15], [1.62, 1.90], [1.62, 2.55], [1.05, 3.40]],
    elenweTowelToMirror: [[1.20, 4.15]],
    elenweMirrorToPouf: [[1.40, 5.10], [3.95, 5.10], [3.95, 6.10]],
    elenwePoufToIdle: [[3.95, 5.10], [4.90, 5.10], [4.90, 1.40]],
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
  const floorM = E.mat('monastery_stone_floor', { size: 1.6, ao: true, rough: 0.9, env: 0.5, tint: [1.05, 1.0, 0.94] });
  const marble = E.mat(BT + 'stone/acg-marble-marble001', { size: 1.1, rough: 0.55, env: 1.0, tint: [1.0, 0.97, 0.92] });
  const black = E.mat(BT + 'stone/acg-marble-marble002', { size: 0.9, rough: 0.6, env: 0.9 });
  const mosaic = E.mat(BT + 'roof-tiles/acg-tiles-3-tiles070', { size: 0.35, ao: true, rough: 0.5, env: 1.1 });
  const brass = E.mat('brass_aged', { metal: 1, env: 1.3, size: 0.3 });
  const iron = E.mat('cast_iron', { metal: 0.6, env: 0.8 });
  const pine = E.mat('rough_pine_door', { ao: true, tint: [0.7, 0.62, 0.55] });
  const ribM = E.mat('stone_wall', { size: 1.2, ao: true });
  const dark = E.flat(0x15120f, { rough: 1 });
  const slab = (x0, z0, x1, z1, y0, y1, m) => E.slab(x0, z0, x1, z1, y0, y1, m, G);
  const box = (w, h, d, m, x, y, z) => E.box(w, h, d, m, x, y, z, G);

  // ------------------------------------------------------------ floor and border (ShapeGeometry: shape (x, y) becomes world (x, 0, -y), so y = -z)
  const rect = (p, x0, z0, x1, z1) => { p.moveTo(x0, -z0); p.lineTo(x1, -z0); p.lineTo(x1, -z1); p.lineTo(x0, -z1); p.lineTo(x0, -z0); return p; };
  const fs = rect(new T.Shape(), 0, 0, 6.4, 7.2); fs.holes.push(rect(new T.Path(), 1.78, 1.00, 4.62, 4.72));
  const fg = new T.ShapeGeometry(fs, 40).rotateX(-PI / 2); const floor = E.mesh(fg, floorM, 0, 0, 0, G); floor.castShadow = false;
  const bs = rect(new T.Shape(), 1.66, 0.88, 4.74, 4.84); bs.holes.push(rect(new T.Path(), 1.78, 1.00, 4.62, 4.72));
  const border = E.mesh(new T.ShapeGeometry(bs, 4).rotateX(-PI / 2), black, 0, 0.002, 0, G); border.castShadow = false;
  // coping, piers and north rim: one extrude, outer rectangle with the keyhole as its hole, y 0 to 0.04
  const cs = rect(new T.Shape(), 1.78, 1.00, 4.62, 4.72); const kh = new T.Path(); OPEN.forEach(([x, z], i) => i ? kh.lineTo(x, -z) : kh.moveTo(x, -z)); kh.lineTo(OPEN[0][0], -OPEN[0][1]); cs.holes.push(kh);
  E.mesh(new T.ExtrudeGeometry(cs, { depth: 0.04, bevelEnabled: false }).rotateX(-PI / 2), marble, 0, 0, 0, G);

  // ------------------------------------------------------------ the pit (placeholder: mosaic linings outside each opening edge, marble-topped levels)
  for (const [x0, z0, x1, z1] of [[1.90, 1.70, 2.80, 1.80], [2.70, 1.30, 2.80, 1.80], [2.70, 1.20, 3.70, 1.30], [3.60, 1.30, 3.70, 1.80], [3.60, 1.70, 4.50, 1.80], [4.40, 1.70, 4.50, 4.60], [1.90, 4.50, 4.50, 4.60], [1.90, 1.70, 2.00, 4.60]])
    slab(x0, z0, x1, z1, -0.95, 0, mosaic).castShadow = false;
  slab(2.00, 1.80, 4.40, 4.50, -0.95, -0.92, mosaic);                                   // deep floor and foot well
  slab(2.80, 1.30, 3.60, 1.80, -0.95, -0.46, marble);                                   // seat bay
  slab(2.80, 1.30, 3.60, 1.38, -0.46, 0.0, marble);                                     // backrest (12 degree rake to come)
  slab(2.00, 1.80, 2.80, 2.25, -0.95, -0.46, marble); slab(3.60, 1.80, 4.40, 2.25, -0.95, -0.46, marble);   // north benches
  for (const s of LB.steps) slab(s.x0, 2.25, s.x1, 4.50, -0.95, s.y, marble);
  slab(4.05, 2.25, 4.40, 4.50, -0.95, -0.46, marble);                                   // east soaking bench

  // brass foot rail and its posts
  const rail = E.mesh(new T.CylinderGeometry(0.022, 0.022, 0.76, 12), brass, 3.20, -0.02, 2.30, G); rail.rotation.z = PI / 2;
  for (const x of [2.82, 3.58]) E.mesh(new T.CylinderGeometry(0.02, 0.02, 0.90, 10), brass, x, -0.47, 2.30, G);

  // lion plinth, lion (placeholder sphere), taps
  slab(2.75, 4.50, 3.65, 4.85, 0, 0.70, marble);
  const lion = E.mesh(new T.SphereGeometry(0.18, 20, 14), brass, 3.20, 0.36, 4.47, G); lion.scale.set(1, 1.1, 0.8);
  for (const [x, c] of [[2.95, 0xa83a2a], [3.45, 0x2a4a8a]]) { E.mesh(new T.CylinderGeometry(0.02, 0.025, 0.08, 10), brass, x, 0.74, 4.62, G);
    const w = E.mesh(new T.TorusGeometry(0.05, 0.008, 6, 20), brass, x, 0.79, 4.62, G); w.rotation.x = PI / 2; E.mesh(new T.SphereGeometry(0.015, 8, 6), E.flat(c, { rough: 0.3 }), x, 0.80, 4.62, G); }
  LB.lion = { mouth: new T.Vector3(3.20, 0.28, 4.38), impact: new T.Vector3(3.20, -0.12, 4.16) };

  // valves on the piers: east one turns (Elenwe), west one is decorative
  const wheels = [];
  for (const x of [4.24, 2.16]) { E.mesh(new T.CylinderGeometry(0.025, 0.025, 0.26, 10), brass, x, 0.17, 1.33, G);
    const w = new T.Group(); w.position.set(x, 0.34, 1.33); G.add(w);
    const ring = new T.Mesh(new T.TorusGeometry(0.07, 0.01, 6, 24), brass); ring.rotation.x = PI / 2; w.add(ring);
    for (let i = 0; i < 2; i++) { const sk = new T.Mesh(new T.BoxGeometry(0.14, 0.008, 0.008), brass); sk.rotation.y = i * PI / 2; w.add(sk); }
    wheels.push(w); }
  const valve = { goal: 0, from: 0, k: 1, dur: 1 };
  LB.valve = { pos: new T.Vector3(4.24, 0.34, 1.33), obj: wheels[0], turn(rad, dur) { valve.from = wheels[0].rotation.y; valve.goal = valve.from + (rad || 0); valve.k = 0; valve.dur = Math.max(0.05, dur || 1); } };

  // corner posts by the lion end
  for (const [x0, z0] of [[1.66, 4.54], [4.44, 4.54]]) { slab(x0, z0, x0 + 0.30, z0 + 0.30, 0.04, 0.55, black); slab(x0 - 0.01, z0 - 0.01, x0 + 0.31, z0 + 0.31, 0.55, 0.59, marble); slab(x0 - 0.01, z0 - 0.01, x0 + 0.31, z0 + 0.31, 0, 0.04, marble); }
  LB.colliders = Object.assign(LB.colliders || {}, {
    plinth: LB.collideBox(2.75, 4.50, 3.65, 4.85), postSW: LB.collideBox(1.66, 4.54, 1.96, 4.84), postSE: LB.collideBox(4.44, 4.54, 4.74, 4.84), rail: LB.collideBox(2.80, 2.27, 3.60, 2.33) });

  // ------------------------------------------------------------ walls, skirting, vault and ribs
  E.roomWalls(6.4, 7.2, 3.0, 0.45, plaster, { N: [{ at: 0.75, w: 0.9, y0: 0, y1: 1.5 }], S: [{ at: 2.55, w: 1.3, y0: 1.2, y1: 3.1, arch: true }] }, G, { N: 0.7, S: 0.7 });
  slab(0, 0, 6.4, 0.03, 0, 0.12, black); slab(0, 7.17, 6.4, 7.2, 0, 0.12, black); slab(0, 0, 0.03, 7.2, 0, 0.12, black); slab(6.37, 0, 6.4, 7.2, 0, 0.12, black);
  const vg = new T.CylinderGeometry(7.66, 7.66, 8.1, 40, 1, true, -0.431, 0.862).rotateX(-PI / 2);
  const vault = E.mesh(vg, vaultM, 3.2, -3.96, 3.6, G); vault.castShadow = false;
  for (const z of [1.8, 3.6, 5.4]) { const r = E.mesh(new T.TorusGeometry(7.6, 0.09, 4, 24, 0.862), ribM, 3.2, -3.96, z, G); r.rotation.z = PI / 2 - 0.431; }

  // ------------------------------------------------------------ window, leading, sill, rain
  E.glass(1.3, 1.9, 3.2, 2.15, 7.42, PI, { tint: 0xc3d5d8 });
  box(0.04, 1.9, 0.04, iron, 3.2, 2.15, 7.40); for (const y of [1.75, 2.35]) box(1.3, 0.03, 0.03, iron, 3.2, y, 7.40);
  slab(2.45, 7.0, 3.95, 7.40, 1.15, 1.20, marble);
  E.rainField(1.8, 4.6, -1, 5, 8.0, 13.2, 600);

  // ------------------------------------------------------------ the hatch back to the Baths
  box(0.9, 1.5, 0.3, dark, 1.2, 0.75, -0.25);
  const hatch = box(0.86, 1.46, 0.05, pine, 1.2, 0.73, -0.06);
  E.mesh(new T.SphereGeometry(0.03, 10, 8), brass, 1.50, 0.80, -0.02, G);
  const hatchIx = LB.use1(hatch, 'duck back through to the Baths', () => {
    E.sfx('../../web/assets/bulk-sounds/door/door-stone', { volume: 0.5 });
    E.go('../baths/index.html?from=bathhouse', 'The panel sticks. Try again in a moment.'); }, { range: 2.4 });
  LB.hatch = { obj: hatch, ix: hatchIx };

  return {
    update(dt) { if (valve.k < 1) { valve.k = Math.min(1, valve.k + dt / valve.dur); wheels[0].rotation.y = LB.lerp(valve.from, valve.goal, LB.smooth(valve.k)); } },
    onMood() {},
    dispose() { if (E.ground === LB.ground) E.ground = () => 0; },
  };
};
})();
