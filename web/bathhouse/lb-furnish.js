// Lantern Bath module FURNISH: vanity, two copper basins, the steamed mirror stack, sconces, caddies, towel horse, settee, poufs,
// side table, stove, dressing, discoveries (duck, shell, House Rules), the eight lights, the room probe and ViewStream.
// SKELETON STUB: boxes and cylinders at the real coordinates, the eight lights, working tap(), a mirror API that does nothing yet.
(function () { 'use strict';
const LB = window.LB = window.LB || { modules: {} }; LB.modules = LB.modules || {};
// FURNISH may register LB.cfgParts = { env, moods } here at file load (room.js reads it); the stub leaves room.js's fallbacks.
LB.modules.furnish = function (LB) {
  const E = LB.E, T = LB.T, PI = Math.PI, G = LB.groups.furnish, D = LB.decor;
  LB.ownDeep(G); LB.ownDeep(D);
  const walnut = E.mat('walnut_veneer', { size: 0.8, ao: true }), darkWood = E.mat('dark_wood', { size: 0.6, ao: true });
  const marble = E.mat('../../web/assets/bulk-textures/stone/acg-marble-marble001', { size: 1.1, rough: 0.55, env: 1.0, tint: [1.0, 0.97, 0.92] });
  const brass = E.mat('brass_aged', { metal: 1, env: 1.3, size: 0.3 }), copper = E.mat('copper_hammered', { metal: 1, env: 1.3, size: 0.4 });
  const iron = E.mat('cast_iron', { metal: 0.6, env: 0.8 }), damask = E.mat('rose_damask', { size: 0.5, ao: true }), velour = E.mat('velour_velvet', { ao: true, tint: [1.0, 0.75, 0.72] });
  const invisible = new T.MeshBasicMaterial({ visible: false }); LB.own(invisible);
  const hitBox = (w, h, d, x, y, z, parent) => { const m = new T.Mesh(new T.BoxGeometry(w, h, d), invisible); m.position.set(x, y, z); (parent || G).add(m); return m; };
  const slab = (x0, z0, x1, z1, y0, y1, m, p) => E.slab(x0, z0, x1, z1, y0, y1, m, p || G);
  const col = LB.colliders = LB.colliders || {};

  // vanity on the west wall
  slab(0, 2.20, 0.62, 4.80, 0, 0.86, walnut); slab(0, 2.20, 0.66, 4.80, 0.86, 0.91, marble);
  col.vanity = LB.collideBox(0, 2.20, 0.66, 4.80);

  // two copper basins with gooseneck and handle; tap(on) turns the handle, pours and fills
  const waterM = new T.MeshStandardMaterial({ color: 0x63a6a0, roughness: 0.05, transparent: true, opacity: 0.8, depthWrite: false }); LB.own(waterM);
  LB.sinks = [2.85, 4.15].map((z, i) => {
    E.mesh(new T.CylinderGeometry(0.22, 0.16, 0.14, 24, 1, true), copper, 0.36, 0.98, z, G).material.side = T.DoubleSide;
    const water = new T.Mesh(new T.CircleGeometry(0.2, 24), waterM); water.rotation.x = -PI / 2; water.position.set(0.36, 0.93, z); water.renderOrder = 3; G.add(water);
    E.mesh(new T.CylinderGeometry(0.012, 0.012, 0.26, 8), brass, 0.10, 1.04, z, G);
    const handle = E.box(0.08, 0.012, 0.012, brass, 0.10, 1.00, z + 0.10, G);
    const s = { pos: new T.Vector3(0.36, 0.98, z), spout: new T.Vector3(0.26, 1.10, z), handle: new T.Vector3(0.10, 1.00, z + 0.10), water, level: 0, on: false,
      hit: hitBox(0.5, 0.25, 0.5, 0.36, 1.0, z),
      tap(on) { s.on = !!on; const r0 = handle.rotation.y, r1 = on ? PI / 2 : 0; LB.tween(0.4, k => { handle.rotation.y = LB.lerp(r0, r1, k); });
        LB.pour(s.on, 'sink' + i); LB.snd.tap(s.on ? 'open' : 'close'); } };
    return s; });

  // the mirror (placeholder frame and glass; the real stack is section 8). u 0 = viewer's left (south, z 4.58), v 0 = bottom.
  const GL = { x: 0.040, z0: 4.58, z1: 2.42, y0: 1.15, y1: 2.81 };
  slab(0, 2.36, 0.05, 4.64, 1.09, 2.87, brass);
  const glass = new T.Mesh(new T.PlaneGeometry(GL.z0 - GL.z1, GL.y1 - GL.y0), new T.MeshStandardMaterial({ color: 0xdfe6e8, metalness: 1, roughness: 0.07 }));
  glass.rotation.y = PI / 2; glass.position.set(0.055, (GL.y0 + GL.y1) / 2, (GL.z0 + GL.z1) / 2); G.add(glass); LB.probeHide.push(glass);
  const fogM = new T.MeshStandardMaterial({ color: 0xebe8e1, roughness: 1, transparent: true, opacity: 0.85, depthWrite: false });
  const fog = new T.Mesh(glass.geometry, fogM); fog.rotation.y = PI / 2; fog.position.set(0.061, glass.position.y, glass.position.z); fog.renderOrder = 6; G.add(fog); LB.probeHide.push(fog);
  const nop = () => {};
  LB.mirror = { glass, hit: hitBox(0.06, GL.y1 - GL.y0, GL.z0 - GL.z1, 0.07, glass.position.y, glass.position.z),
    fog(base) { fogM.opacity = LB.clamp(base, 0, 1) * 0.85; }, wipe: nop, stroke: nop, write: nop, reveal: nop,
    worldAt(u, v, out) { return (out || new T.Vector3()).set(0.065, LB.lerp(GL.y0, GL.y1, v), LB.lerp(GL.z0, GL.z1, u)); } };

  // bath caddies on the piers (sockets along z at 1.50, 1.64, 1.76)
  for (const [x0, x1] of [[4.16, 4.32], [2.08, 2.24]]) slab(x0, 1.40, x1, 1.80, 0.04, 0.18, walnut);
  // towel horse
  for (const z of [1.55, 2.25]) E.mesh(new T.CylinderGeometry(0.012, 0.012, 1.10, 8), brass, 1.30, 0.55, z, G);
  for (const y of [0.60, 0.85, 1.05]) { const b = E.mesh(new T.CylinderGeometry(0.01, 0.01, 0.70, 8), brass, 1.30, y, 1.90, G); b.rotation.x = PI / 2; }
  col.horse = LB.collideBox(1.20, 1.50, 1.40, 2.30);
  // settee, poufs, side table
  slab(2.70, 5.55, 3.70, 6.28, 0.05, 0.44, damask); slab(2.70, 5.35, 3.70, 5.55, 0.05, 0.85, darkWood);
  col.settee = LB.collideBox(2.70, 5.35, 3.70, 6.30);
  for (const [x, k] of [[3.95, 'poufE'], [2.45, 'poufW']]) { E.cyl(0.22, 0.22, 0.42, velour, x, 0, 6.50, 20, G); col[k] = LB.collideCircle(x, 6.50, 0.22); }
  E.cyl(0.20, 0.20, 0.03, walnut, 4.40, 0.52, 6.10, 20, G); E.cyl(0.03, 0.03, 0.52, walnut, 4.40, 0, 6.10, 8, G); col.side = LB.collideCircle(4.40, 6.10, 0.20);
  // stove
  slab(5.75, 2.70, 6.35, 3.30, 0, 0.75, iron); E.mesh(new T.CylinderGeometry(0.07, 0.07, 2.9, 12), copper, 6.05, 2.2, 3.0, G);
  col.stove = LB.collideBox(5.70, 2.60, 6.40, 3.40);

  // discoveries and small dressing live under LB.decor (ViewStream root). Exported objects are stable groups; models load into them.
  const mk = (x, y, z) => { const g = new T.Group(); g.position.set(x, y, z); D.add(g); return g; };
  LB.duck = { obj: new T.Group() }; LB.duck.obj.position.set(4.59, 0.59, 4.69); G.add(LB.duck.obj);   // not under the ViewStream root: it gets floated
  E.mesh(new T.SphereGeometry(0.035, 12, 10), E.flat(0xf2c230, { rough: 0.4 }), 0, 0.035, 0, LB.duck.obj);
  LB.shell = { obj: mk(1.81, 0.59, 4.69) }; E.mesh(new T.ConeGeometry(0.04, 0.12, 10), E.flat(0xe8cdb8, { rough: 0.5 }), 0, 0.04, 0, LB.shell.obj).rotation.z = PI / 2;
  LB.rules = { obj: mk(6.37, 1.60, 5.20) }; E.box(0.03, 0.62, 0.5, darkWood, 0, 0, 0, LB.rules.obj);
  D.traverse(o => { if (o.isMesh) o.castShadow = false; });
  const vs = window.ViewStream ? window.ViewStream.attach(T, { camera: E.camera, root: D }) : null; LB.vs = vs;

  // the eight point lights (section 6); one shadow caster
  LB.lights = {
    chandelier: E.lamp(3.20, 2.55, 3.10, { color: 0xffb36b, i: 1.4, dist: 7.5, shadow: true, group: 'night', flicker: 0.06, glow: 0.6 }),
    pierW: E.lamp(2.20, 2.20, 1.25, { color: 0xffb060, i: 0.8, dist: 4.5, group: 'niche', glow: 0.5 }),
    pierE: E.lamp(4.20, 2.20, 1.25, { color: 0xffb060, i: 0.8, dist: 4.5, group: 'niche', glow: 0.5 }),
    sconceN: E.flame(0.15, 2.12, 2.15, {}), sconceS: E.flame(0.15, 2.12, 4.85, {}),
    stove: E.lamp(5.85, 0.35, 3.00, { color: 0xff7a3a, i: 0.6, dist: 3, flicker: 0.25, glow: 0 }),
    plinth: E.lamp(3.20, 0.90, 4.80, { color: 0xffa860, i: 0.6, dist: 3.5, glow: 0.3 }),
    under: E.lamp(3.25, -0.55, 3.20, { color: 0x7fd0c8, i: 0.35, dist: 2.6, glow: 0, flicker: 0 }),
  };
  LB.probe = () => {};

  let vsStarted = false;
  return {
    update(dt) {
      for (const s of LB.sinks) { s.level = LB.clamp(s.level + (s.on ? dt * 0.25 : -dt * 0.02), 0, 1); s.water.position.y = 0.93 + 0.06 * s.level; }
      if (vs) { if (!vsStarted && E.loading() === 0) vsStarted = true; if (vsStarted) vs.tick(dt); }
    },
    onMood(name, mood) { E.glassSteam(name === 'lanterns' ? 0.5 : 0.2); LB.mirror.fog(mood && mood.mirrorFog !== undefined ? mood.mirrorFog : 0.85); },
    dispose() { for (const k in LB.lights) { const l = LB.lights[k]; l.light.parent && l.light.parent.remove(l.light); if (l.spr && l.spr.parent) l.spr.parent.remove(l.spr); if (l.flame && l.flame.parent) l.flame.parent.remove(l.flame); } },
  };
};
})();
