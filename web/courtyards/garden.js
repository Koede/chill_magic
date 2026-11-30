// The Overgrown Garden (design bible section 6, "The overgrown garden"): 26 x 18 m of kept-wild ground west of the Tree Court,
// running down towards the forest and the cliff. x runs east, z south, y up. The gate from the Tree Court is in the east wall (z = 9).
// Pond at (15, 9). Ruins in the north-west, herb beds in the south-east, the hidden cedar gazebo behind a salmonberry thicket in the south-west.
(function () {
'use strict';
const K = CourtKit, T = K.T, P = K.props, rnd = K.rnd, rr = K.rr, clamp = K.clamp, lerp = K.lerp;
if (!window.THREE) { document.body.innerHTML = '<p style="color:#ffb4a8;font:16px Georgia;padding:20px">The 3D library did not load. Check your connection and reload.</p>'; return; }

const GZX = 4.6, GZZ = 14.2, PX = 15, PZ = 9;       // gazebo, pond
const W = K.create({
  id: 'garden', title: 'The Overgrown Garden', aria: 'The Overgrown Garden: a lily pond, a ruined wall, a herb bed and a hidden gazebo, under the forest edge',
  intro: ['West of the Tree Court the grounds stop being tidy. Tobiah keeps the beds and the paths; the rest has been left to get on with it.',
          'There is a pond with something glowing in it, a wall the ivy has taken over, and, if the familiars are to be believed, a gazebo nobody has found.'],
  enter: 'Go into the garden',
  start: { x: 24.7, z: 9.0, yaw: Math.PI / 2, pitch: .08 }, center: [13, 9], shadow: { size: 17, far: 80 },
  time: 'golden', rain: 'off',
  circShelter: { x: GZX, z: GZZ, r: 2.7, h: 3.1 },
  sound: { roof: 'none', windows: 0, fire: 'none', walls: 'thin', sea: .35 }
});
if (!W) return;
const scene = W.scene, cur = W.cur;
P.tick(W);

// ------------------------------------------------------------------ materials
const rustic = K.pbr('rustic_stone_wall', { color: 0xc8c2b8, normal: 1, desat: .5 });
const flags = K.pbr('flagstone_floor', { color: 0xffffff, normal: 1.1, desat: .5 }); flags.color.setRGB(1.4, 1.35, 1.3); flags.userData.baseColor.copy(flags.color);
const cedar = K.pbr('cedar_rafter', { color: 0xc9b9a4, normal: .9, desat: .72 });
const oak = K.pbr('rough_pine_door', { color: 0x8a6a4a, normal: 1 });
const iron = K.std(0x1d1b19, { roughness: .5, metalness: .8 });
const tile = (tex, rx, ry) => { tex.wrapS = tex.wrapT = T.RepeatWrapping; tex.repeat.set(rx, ry); tex.anisotropy = K.maxAniso; return tex; };
const grassTex = tile(K.canvasTex(256, 256, (g, w, h) => { g.fillStyle = '#3a5a2f'; g.fillRect(0, 0, w, h);
  for (let i = 0; i < 5200; i++) { g.fillStyle = `hsla(${rr(72, 118)},${rr(30, 52)}%,${rr(17, 36)}%,${rr(.25, .6)})`; g.fillRect(rnd() * w, rnd() * h, rr(1, 2), rr(2, 6)); }
  for (let i = 0; i < 260; i++) { g.fillStyle = ['#e8e0b8', '#d9c36a', '#cfc2ea', '#f0ece4'][i % 4]; g.fillRect(rnd() * w, rnd() * h, 2, 2); } }), 11, 8);
const gravelTex = tile(K.canvasTex(256, 256, (g, w, h) => { g.fillStyle = '#8b8678'; g.fillRect(0, 0, w, h);
  for (let i = 0; i < 2600; i++) { const v = rr(95, 175) | 0; g.fillStyle = `rgba(${v},${v - 4},${v - 14},${rr(.4, .9)})`; g.beginPath(); g.arc(rnd() * w, rnd() * h, rr(1, 3), 0, 7); g.fill(); }
  for (let i = 0; i < 400; i++) { g.fillStyle = 'rgba(70,95,50,.35)'; g.fillRect(rnd() * w, rnd() * h, rr(2, 5), 1.5); } }), 1, 1);
const mossTex = K.canvasTex(128, 128, (g, w, h) => { g.fillStyle = '#4c6a38'; g.fillRect(0, 0, w, h); for (let i = 0; i < 1400; i++) { g.fillStyle = `hsla(${rr(70, 110)},${rr(35, 55)}%,${rr(20, 40)}%,.5)`; g.fillRect(rnd() * w, rnd() * h, rr(1, 3), rr(1, 3)); } });
const groundMat = K.std(0xffffff, { map: grassTex, roughness: 1, wet: true });
const gravelMat = K.std(0xffffff, { map: gravelTex, roughness: 1, wet: true });

const add = (m, parent, cast) => { m.castShadow = cast !== false; m.receiveShadow = true; (parent || scene).add(m); return m; };
const box = (w, h, d, mat, x, y, z, parent, t) => { const m = new T.Mesh(K.worldUV(new T.BoxBufferGeometry(w, h, d), t || 1.2), mat); m.position.set(x, y, z); return add(m, parent); };
const cyl = (rt, rb, h, mat, x, y, z, parent, seg) => { const m = new T.Mesh(new T.CylinderBufferGeometry(rt, rb, h, seg || 12), mat); m.position.set(x, y, z); return add(m, parent); };

// ------------------------------------------------------------------ ground and paths
const ground = new T.Mesh(new T.PlaneBufferGeometry(120, 120), groundMat); ground.rotation.x = -Math.PI / 2; ground.receiveShadow = true; scene.add(ground);
function ribbon(pts, width, y, mat, order) {
  const c = new T.CatmullRomCurve3(pts.map(p => new T.Vector3(p[0], 0, p[1])), false, 'catmullrom', .4), n = Math.max(12, Math.round(c.getLength() * 3));
  const pos = [], uv = [], idx = []; let len = 0, prev = null;
  for (let i = 0; i <= n; i++) { const t = i / n, p = c.getPointAt(t), tg = c.getTangentAt(t); if (prev) len += p.distanceTo(prev); prev = p;
    const nx = -tg.z, nz = tg.x, wv = width * (1 + .12 * Math.sin(i * 1.7)) / 2;
    pos.push(p.x + nx * wv, y, p.z + nz * wv, p.x - nx * wv, y, p.z - nz * wv); uv.push(0, len / 1.6, 1, len / 1.6);
    if (i < n) { const a = i * 2; idx.push(a, a + 2, a + 1, a + 1, a + 2, a + 3); } }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals();
  const m = new T.Mesh(g, mat); m.receiveShadow = true; m.renderOrder = order || 0; scene.add(m); return m;
}
const mat2 = (map, o) => K.std(0xffffff, Object.assign({ map, roughness: 1, wet: true, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 }, o || {}));
const gravelP = mat2(gravelTex), mossP = mat2(tile(mossTex.clone(), 1, 4), { transparent: true, opacity: .8 });
ribbon([[26.4, 9], [23, 9.1], [20.6, 9.1], [19.1, 9]], 1.7, .012, gravelP);
ribbon([[10.9, 9], [8.6, 8.7], [6, 8.1], [3, 7.7], [.5, 7.5]], 1.5, .012, gravelP);                 // to the cliff gate
ribbon([[13.4, 3.5], [12, 6.2], [10.8, 8.2]], 1.2, .012, gravelP);                                   // up to the ruin and the trowel
ribbon([[20.2, 9.1], [20.8, 11], [21, 12.6]], 1.3, .012, gravelP);                                  // to the herb beds
ribbon([[21, 6.4], [20.6, 8], [20.2, 9.1]], 1.1, .012, gravelP);                                     // to the birdbath
ribbon([[10.2, 9.6], [9.6, 11.3], [8.9, 12.6], [8.4, 14]], .6, .014, mossP);                         // the path the familiars use

// ------------------------------------------------------------------ the pond: sunken coping, lilies, moonkoi
const pond = new T.Mesh(new T.CircleBufferGeometry(2.6, 48), W.water({ deep: 0x0d2230, glowCol: 0x6fd3ff, alpha: .94, flow: .012 }));
pond.rotation.x = -Math.PI / 2; pond.position.set(PX, .12, PZ); scene.add(pond); pond.material.uniforms.uGlow.value = .55;
{ const bed = new T.Mesh(new T.CircleBufferGeometry(2.7, 40), K.std(0x0b1620, { roughness: 1 })); bed.rotation.x = -Math.PI / 2; bed.position.set(PX, .02, PZ); scene.add(bed);
  const ring = new T.Mesh(K.worldUV(new T.RingBufferGeometry(2.55, 3.45, 48, 1), 1.6), flags); ring.rotation.x = -Math.PI / 2; ring.position.set(PX, .06, PZ); ring.receiveShadow = true; scene.add(ring);
  const lip = new T.Mesh(K.worldUV(new T.TorusBufferGeometry(2.62, .13, 8, 48), .6), rustic); lip.rotation.x = Math.PI / 2; lip.position.set(PX, .11, PZ); add(lip); }
W.addCircle(PX, PZ, 2.45);
{ const padMat = new T.MeshStandardMaterial({ color: 0x3f7a3c, roughness: .8, side: T.DoubleSide }), pads = new T.InstancedMesh(new T.CircleBufferGeometry(.2, 12), padMat, 30), d = new T.Object3D();
  for (let i = 0; i < 30; i++) { const a = rnd() * 6.28, r = Math.sqrt(rnd()) * 2.15; d.position.set(PX + Math.cos(a) * r, .135, PZ + Math.sin(a) * r); d.rotation.set(-Math.PI / 2, 0, rnd() * 6.28); d.scale.setScalar(rr(.6, 1.3)); d.updateMatrix(); pads.setMatrixAt(i, d.matrix); }
  scene.add(pads);
  const lilM = new T.MeshStandardMaterial({ color: 0xf5eef4, emissive: new T.Color(0xaec8ff), emissiveIntensity: 0, roughness: .6 }), lils = new T.InstancedMesh(new T.SphereBufferGeometry(.07, 8, 6), lilM, 11);
  for (let i = 0; i < 11; i++) { const a = rnd() * 6.28, r = Math.sqrt(rnd()) * 2.0; d.position.set(PX + Math.cos(a) * r, .17, PZ + Math.sin(a) * r); d.rotation.set(0, 0, 0); d.scale.set(1, .8, 1); d.updateMatrix(); lils.setMatrixAt(i, d.matrix); }
  scene.add(lils); W.onFrame(() => { lilM.emissiveIntensity = clamp(cur.lamp - .2, 0, 1) * 1.8; }); }
// moonkoi circle, gather when you kneel, flash colours when fed
const fish = [], fishCols = [0xffe9a8, 0x9ad7ff, 0xffc58a, 0xd9f4ff];
for (let i = 0; i < 8; i++) { const f = new T.Group(), c = fishCols[i % 4];
  const body = new T.Mesh(new T.SphereBufferGeometry(.5, 8, 6), new T.MeshBasicMaterial({ color: c, fog: false })); body.scale.set(.06, .026, .17); f.add(body);
  const tl = new T.Mesh(new T.ConeBufferGeometry(.04, .09, 4), new T.MeshBasicMaterial({ color: c, fog: false })); tl.rotation.x = Math.PI / 2; tl.position.z = -.15; f.add(tl);
  f.userData = { r: rr(.7, 2.0), s: (i % 3 ? 1 : -1) * rr(.25, .5), ph: rnd() * 6.28, y: .09 + rnd() * .03, c, body }; scene.add(f); fish.push(f); }
let fishFlash = 0, kneelAt = null;
const pondLight = new T.PointLight(0x9ac4ff, 0, 11, 2); pondLight.position.set(PX, 1.0, PZ); scene.add(pondLight);
W.onFrame((dt, t) => { const g = clamp((cur.lamp - .35) * 1.6, 0, 1), day = .22 + g * .78; fishFlash = Math.max(0, fishFlash - dt);
  for (const f of fish) { const u = f.userData, a = t * u.s + u.ph; let cx = PX, cz = PZ, r = u.r;
    if (kneelAt) { cx = lerp(PX, kneelAt.x, .75); cz = lerp(PZ, kneelAt.z, .75); r = .35 + u.r * .18; }
    f.position.set(cx + Math.cos(a) * r, u.y, cz + Math.sin(a) * r); f.rotation.y = -a + (u.s > 0 ? Math.PI : 0) + Math.PI / 2;
    u.body.material.color.setHex(u.c); if (fishFlash > 0) u.body.material.color.setHSL((t * .8 + f.id * .13) % 1, .85, .62);
    u.body.material.opacity = 1; u.body.material.color.multiplyScalar(day); }
  pondLight.intensity = clamp((cur.lamp - .3) * 1.4, 0, 1) * 15 * (fishFlash > 0 ? 1.6 : 1); pondLight.visible = pondLight.intensity > .1; });
const sitKneel = (x, z, yaw) => { kneelAt = { x, z }; W.player.yaw = yaw; W.player.pitch = .5;
  W.sit({ pos: () => ({ x, y: .85, z }), yawLock: yaw, exit: { x: x + Math.sin(yaw) * 1.5, z: z + Math.cos(yaw) * 1.5 }, onExit: () => { kneelAt = null; } }); };
const kneelPoint = { x: PX + 3.35, z: PZ };
W.addInteract({ pos: new T.Vector3(PX + 2.8, .3, PZ), radius: 2.1, cone: .5, enabled: () => !W.state.sit, label: 'Kneel by the pond',
  use: () => { W.discover('moonkoi', 'Moonkoi', 'Kneel at the edge and the fish come in close and lie still, blue and gold, like coins someone forgot to spend. They are warm to look at even in the rain.');
    sitKneel(kneelPoint.x, kneelPoint.z, Math.PI / 2); W.say('The moonkoi gather.', 'Press E again to share a crumb.', 4200); } });
W.addInteract({ pos: new T.Vector3(PX + 2.8, .3, PZ), radius: 2.6, cone: 1, enabled: () => !!kneelAt, label: 'Scatter a crumb',
  use: () => { fishFlash = 2.6; W.playOnce && W.playOnce('chime'); W.discover('feed', 'Rainbow in the water', 'A crumb of the cook\'s oatcake and the whole pond goes the colours of a soap bubble for a moment. Then they are gold again and pretend nothing happened.'); W.say('Every colour at once.', null, 3200); } });

// ------------------------------------------------------------------ walls, the ruin and the gate
const wallMat = rustic;
function ruinWall(x0, z0, x1, z1, h, th, gaps) { const L = Math.hypot(x1 - x0, z1 - z0), n = Math.ceil(L / 1.3), yaw = Math.atan2(x1 - x0, z1 - z0) - Math.PI / 2;
  for (let i = 0; i < n; i++) { const t = (i + .5) / n, hh = h * rr(.55, 1) * (gaps ? 1 : 1); const m = box(L / n + .02, hh, th, wallMat, lerp(x0, x1, t), hh / 2, lerp(z0, z1, t), scene, 1.4); m.rotation.y = yaw; m.rotation.z = rr(-.02, .02); } }
ruinWall(-.3, -.3, 26.3, -.3, 2.6, .6); ruinWall(-.3, 18.3, 26.3, 18.3, 2.4, .6);
ruinWall(26.3, -.3, 26.3, 7.9, 2.8, .6); ruinWall(26.3, 10.1, 26.3, 18.3, 2.8, .6);
P.ivy(scene, 13, -0.0, 'S', 25, .2, 2.5, 520); P.ivy(scene, 13, 18.0, 'N', 25, .2, 2.4, 520); P.ivy(scene, 26.0, 4, 'W', 7.5, .2, 2.6, 200); P.ivy(scene, 26.0, 14, 'W', 7.5, .2, 2.6, 200);
{ // the gate from the Tree Court
  const gt = new T.Group(); gt.position.set(26.25, 0, 9); scene.add(gt);
  box(.5, 2.9, .5, rustic, 0, 1.45, -1.05, gt, 1.2); box(.5, 2.9, .5, rustic, 0, 1.45, 1.05, gt, 1.2);
  const arch = new T.Mesh(new T.TorusBufferGeometry(1.05, .16, 8, 24, Math.PI), rustic); arch.rotation.z = 0; arch.rotation.y = Math.PI / 2; arch.position.set(0, 2.9, 0); add(arch, gt);
  box(.12, 2.5, 1.9, oak, .1, 1.25, 0, gt, 1.2); P.lantern(W, gt, -.45, 2.0, -1.05, { power: 34, light: true }); }
W.addInteract({ pos: new T.Vector3(25.6, 1.3, 9), radius: 2.1, cone: .5, label: 'Go back to the Tree Court',
  use: () => window.Wrenhaven && Wrenhaven.polish ? Wrenhaven.polish.go('../tree-court/index.html?from=garden', 'The gate is stuck. Roots, again.') : W.say('The gate is stuck. Roots, again.') });
// the vine-swallowed ruin, north-west
{ const g = new T.Group(); scene.add(g);
  const seg = (x, z, w, h, yaw) => { const m = box(w, h, .7, wallMat, x, h / 2, z, g, 1.4); m.rotation.y = yaw || 0; W.addRect(x - Math.abs(Math.cos(yaw || 0)) * w / 2 - .1, z - Math.abs(Math.sin(yaw || 0)) * w / 2 - .4, x + Math.abs(Math.cos(yaw || 0)) * w / 2 + .1, z + Math.abs(Math.sin(yaw || 0)) * w / 2 + .4); return m; };
  seg(4, 3.3, 3.4, 2.7); seg(7.8, 2.4, 1.8, 1.6); seg(2.2, 1.7, .8, 3.4, Math.PI / 2); seg(8.8, 4.7, 1.4, .9);
  const a = new T.Mesh(new T.TorusBufferGeometry(1.1, .26, 8, 20, Math.PI * .8), wallMat); a.position.set(5.9, 1.2, 2.7); a.rotation.z = Math.PI * .1; add(a, g);
  for (let i = 0; i < 3; i++) { const c = cyl(.32, .36, 1.9, rustic, 6.6 + i * 1.7, .3, 5.6 + i * .5, g, 10); c.rotation.z = Math.PI / 2; c.rotation.y = rr(-.4, .4); W.addCircle(c.position.x, c.position.z, .5); }
  P.ivy(g, 4, 3.0, 'S', 3.4, .3, 2.7, 160); P.ivy(g, 4, 3.64, 'N', 3.4, .3, 2.7, 140); P.ivy(g, 7.8, 2.04, 'S', 1.8, .3, 1.6, 70);
  // a mossy stump with Tobiah's trowel on it
  const st = cyl(.55, .65, .6, K.std(0x5a4632, { roughness: 1 }), 13.8, .3, 3.2, g, 10); W.addCircle(13.8, 3.2, .7);
  const moss = new T.Mesh(new T.CircleBufferGeometry(.5, 12), K.std(0x4f7a3a, { roughness: 1 })); moss.rotation.x = -Math.PI / 2; moss.position.set(13.75, .61, 3.25); g.add(moss);
  const trowel = new T.Group(); trowel.position.set(13.9, .66, 3.1); trowel.rotation.y = .6; g.add(trowel);
  const blade = new T.Mesh(new T.CylinderBufferGeometry(.05, .01, .22, 4), K.std(0xaab0b4, { metalness: .8, roughness: .35 })); blade.rotation.z = Math.PI / 2; blade.position.x = .15; blade.scale.z = .4; trowel.add(blade);
  const handle = new T.Mesh(new T.CylinderBufferGeometry(.022, .022, .16, 8), K.std(0x7a4a2a, { roughness: .8 })); handle.rotation.z = Math.PI / 2; handle.position.x = -.04; trowel.add(handle);
  W.addInteract({ pos: new T.Vector3(13.8, .7, 3.2), radius: 1.9, cone: .5, label: 'Look at the trowel',
    use: () => { W.discover('trowel', 'Tobiah\'s lucky trowel', 'The handle is worn to the shape of one particular hand. It lives on this stump, which is not where Tobiah thinks he left it. The beds have never once done badly while it was within sight.'); W.say('Left on the stump again.', 'It is warm from the sun.', 4200); } });
  W.addInteract({ pos: new T.Vector3(5.8, 1.0, 4.2), radius: 3.0, cone: .6, label: 'Look at the ruin',
    use: () => { W.discover('ruin', 'The ivy wall', 'Whatever stood here was older than the school. The ivy has taken it so completely that the ivy is now what holds it up. A flat stone in the foot of the arch has been rubbed smooth by sitting.'); W.say('The ivy holds it up now.', null, 4200); } }); }

// ------------------------------------------------------------------ trees and the forest beyond
function cedarTree(x, z, s) { const g = new T.Group(); g.position.set(x, 0, z); g.scale.setScalar(s); scene.add(g);
  const trunk = cyl(.34, .55, 7, K.std(0x5a3d2c, { roughness: 1 }), 0, 3.5, 0, g, 9);
  for (let i = 0; i < 4; i++) { const r = 2.7 - i * .5, c = new T.Mesh(new T.ConeBufferGeometry(r, 3.1, 9, 1, true), K.std(i % 2 ? 0x1c3a2d : 0x234632, { roughness: 1, side: T.DoubleSide, flatShading: true })); c.position.y = 2.9 + i * 1.5; c.castShadow = true; g.add(c); }
  W.addCircle(x, z, .5 * s); return g; }
[[1.6, 1.2, 1.15], [11.5, .9, 1.05], [23.5, 1.1, 1.1], [24.2, 16.8, 1.15], [13.2, 17, 1.0], [.9, 17, 1.1]].forEach(a => cedarTree(a[0], a[1], a[2]));
P.firs(scene, 13, 9, 17, 30, 46); P.treeline(scene, 13, 9, 120, 46, 0x0d1713, 0); P.treeline(scene, 13, 9, 85, 34, 0x14211b, 1.7); P.treeline(scene, 13, 9, 58, 24, 0x1b2c23, 3.1);

// ------------------------------------------------------------------ planting: flowers in the long grass, ferns, foxgloves, moonbells
{ const spots = []; for (let i = 0; i < 150; i++) { const x = rr(.8, 25.2), z = rr(.8, 17.2); if (Math.hypot(x - PX, z - PZ) < 3.6) continue; spots.push({ x, z, s: rr(.8, 1.7) }); }
  P.tufts(scene, spots, {});
  const fs = []; for (let i = 0; i < 40; i++) { const x = rr(.8, 25.2), z = rr(.8, 17.2); if (Math.hypot(x - PX, z - PZ) < 3.6 || (x > 17 && z > 10.6 && z < 17)) continue; fs.push({ x, z, s: rr(.9, 1.6) }); }
  P.ferns(scene, fs, { per: 9 }); }
{ // meadow flowers (small coloured heads on stems) and foxglove spikes
  const n = 520, heads = new T.InstancedMesh(new T.SphereBufferGeometry(.045, 6, 5), new T.MeshStandardMaterial({ roughness: .9 }), n), stems = new T.InstancedMesh(new T.CylinderBufferGeometry(.006, .006, 1, 3), K.std(0x3c6a30, { roughness: 1 }), n), d = new T.Object3D(), col = new T.Color();
  const pal = [0xf1ecd6, 0xe3c75a, 0xc9b6ee, 0xe8a1bd, 0xf2f2f2, 0xd9824a]; let k = 0;
  while (k < n) { const x = rr(.7, 25.3), z = rr(.7, 17.3); if (Math.hypot(x - PX, z - PZ) < 3.5 || (x > 17.6 && z > 10.8 && z < 17.2) || (z > 8.2 && z < 9.9 && (x > 19 || x < 11) && Math.abs(x - 22) < 5)) continue;
    const h = rr(.2, .5); d.position.set(x, h, z); d.scale.set(rr(.8, 1.4), 1, rr(.8, 1.4)); d.updateMatrix(); heads.setMatrixAt(k, d.matrix); heads.setColorAt(k, col.setHex(pal[(rnd() * pal.length) | 0]));
    d.position.set(x, h / 2, z); d.scale.set(1, h, 1); d.updateMatrix(); stems.setMatrixAt(k, d.matrix); k++; }
  heads.instanceColor.needsUpdate = true; scene.add(heads, stems);
  const fg = new T.InstancedMesh(new T.ConeBufferGeometry(.07, .95, 6), new T.MeshStandardMaterial({ roughness: .8 }), 46); let j = 0;
  const cl = [0xc76aa8, 0xdc8ac4, 0x9a5fb8, 0xf0d8e4];
  while (j < 46) { const cx = [3, 9.5, 22.8, 17.6][j % 4] + rr(-1.6, 1.6), cz = [5.6, 16, 14, 2.6][j % 4] + rr(-1.2, 1.2); if (cz > 11 && cx < 9) continue; d.position.set(cx, .5, cz); d.scale.set(1, rr(.8, 1.3), 1); d.updateMatrix(); fg.setMatrixAt(j, d.matrix); fg.setColorAt(j, col.setHex(cl[j % 4])); j++; }
  fg.instanceColor.needsUpdate = true; fg.castShadow = false; scene.add(fg); }
// moonbells: glow silver at night, chime when touched
const bellM = new T.MeshStandardMaterial({ color: 0xb8d4f4, emissive: new T.Color(0x9cc4ff), emissiveIntensity: 0, roughness: .35, side: T.DoubleSide });
const bellSpots = []; { const nb = 38, bells = new T.InstancedMesh(new T.SphereBufferGeometry(.06, 8, 6, 0, 6.283, 0, 1.9), bellM, nb), st = new T.InstancedMesh(new T.CylinderBufferGeometry(.007, .007, 1, 3), K.std(0x4a6e3a, { roughness: 1 }), nb), d = new T.Object3D();
  const cen = [[16.8, 14.6], [12.2, 4.4], [2.6, 9.4]]; for (let i = 0; i < nb; i++) { const c = cen[i % 3], x = c[0] + rr(-1.1, 1.1), z = c[1] + rr(-1, 1), h = rr(.35, .6);
    d.position.set(x, h, z); d.rotation.set(Math.PI, 0, 0); d.scale.setScalar(rr(.9, 1.4)); d.updateMatrix(); bells.setMatrixAt(i, d.matrix); d.rotation.set(0, 0, 0); d.position.set(x, h / 2, z); d.scale.set(1, h, 1); d.updateMatrix(); st.setMatrixAt(i, d.matrix); }
  scene.add(bells, st); W.onFrame((dt, t) => { bellM.emissiveIntensity = clamp(cur.lamp - .25, 0, 1) * 2.4 + .08 + Math.max(0, bellRing) * 3; bellRing = Math.max(0, bellRing - dt); });
  const gl = new T.PointLight(0x9cc4ff, 0, 7, 2); gl.position.set(12.2, .7, 4.4); scene.add(gl); W.onFrame(() => { gl.intensity = clamp(cur.lamp - .35, 0, 1) * 7; gl.visible = gl.intensity > .1; }); }
let bellRing = 0, bellN = 0;
W.addInteract({ pos: new T.Vector3(12.2, .45, 4.4), radius: 1.9, cone: .55, label: 'Brush the moonbells',
  use: () => { bellRing = 1.6; W.playOnce && W.playOnce('chime'); W.discover('moonbells', 'Moonbells', 'Pale blue bells that ring when you touch them, low and soft, and keep ringing a moment after you have stopped. At night they glow silver. Tobiah dries them for sleeping tea.'); W.say(['A small silver note.', 'The bells answer one another.', 'Somewhere nearby, another bell rings back.'][bellN++ % 3], null, 3600); } });
{ // fireflies and mist
  P.motes(W, scene, 1, .3, 1, 25, 2.6, 17, 140, 0xcff2a0); P.mist(W, scene, 1, 1, 25, 17); }

// ------------------------------------------------------------------ seats: two benches, one at the pond and one under the ruin
const cushions = [];
function bench(cx, cz, theta) {   // sitter faces (sin theta, cos theta)
  const g = new T.Group(); g.position.set(cx, 0, cz); g.rotation.y = theta; scene.add(g);
  box(1.9, .07, .5, cedar, 0, .46, 0, g, .8); box(1.9, .5, .06, cedar, 0, .78, -.24, g, .8);
  for (const sx of [-.8, .8]) { box(.08, .46, .5, iron, sx, .23, 0, g, .6); box(.06, .5, .06, iron, sx, .75, -.24, g, .6); }
  const mm = new T.Mesh(new T.PlaneBufferGeometry(1.7, .5), K.std(0x4f7a3a, { map: mossTex, roughness: 1, transparent: true, opacity: .75 })); mm.rotation.x = -Math.PI / 2; mm.position.set(.1, .5, 0); g.add(mm);
  W.addRect(cx - Math.abs(Math.cos(theta)) * 1.0 - Math.abs(Math.sin(theta)) * .3, cz - Math.abs(Math.sin(theta)) * 1.0 - Math.abs(Math.cos(theta)) * .3, cx + Math.abs(Math.cos(theta)) * 1.0 + Math.abs(Math.sin(theta)) * .3, cz + Math.abs(Math.sin(theta)) * 1.0 + Math.abs(Math.cos(theta)) * .3);
  return g; }
function seatInteract(x, z, theta, label, line, sub) { const yaw = theta + Math.PI; const fx = Math.sin(theta), fz = Math.cos(theta);
  W.addInteract({ pos: new T.Vector3(x + fx * .6, .5, z + fz * .6), radius: 2.0, cone: .6, enabled: () => !W.state.sit, label,
    use: () => { W.player.yaw = yaw; W.player.pitch = .02; W.sit({ pos: t => ({ x, y: 1.1 + Math.sin(t * 1.0) * .004, z }), yawLock: yaw, exit: { x: x + fx * 1.3, z: z + fz * 1.3 } }); W.say(line, sub, 4200); } }); }
bench(PX, 13.2, Math.PI); seatInteract(PX, 13.2, Math.PI, 'Sit by the pond', 'The pond is a better listener than most.', 'Press E or move to get up.');
bench(10.0, 7.0, Math.PI / 2 + .15); seatInteract(10.0, 7.0, Math.PI / 2 + .15, 'Sit on the old bench', 'Someone has sat here every evening for years. You can tell by the moss.', null);
// the birdbath
{ const g = new T.Group(); g.position.set(21, 0, 5.4); scene.add(g);
  const ped = new T.Mesh(new T.LatheBufferGeometry([[.28, 0], [.28, .08], [.14, .16], [.12, .7], [.2, .78], [.62, .9], [.66, .96], [.58, .98], [.5, .94], [0, .94]].map(a => new T.Vector2(a[0], a[1])), 24), rustic); add(ped, g);
  const w = new T.Mesh(new T.CircleBufferGeometry(.52, 24), W.water({ deep: 0x1a3036, alpha: .8, flow: .01 })); w.rotation.x = -Math.PI / 2; w.position.y = .95; g.add(w); W.addCircle(21, 5.4, .7);
  const wren = new T.Group(); wren.position.set(.15, 1.05, 0); const wb = new T.Mesh(new T.SphereBufferGeometry(.06, 8, 6), K.std(0x7a5a3c)); wb.scale.set(1, .9, 1.3); wren.add(wb); const wt = new T.Mesh(new T.ConeBufferGeometry(.03, .07, 5), K.std(0x7a5a3c)); wt.rotation.x = -1.2; wt.position.set(0, .06, -.08); wren.add(wt); g.add(wren);
  W.onFrame((dt, t) => { wren.visible = cur.lamp < .4 && cur.rain < .3; wren.position.y = 1.03 + Math.abs(Math.sin(t * 6)) * (Math.sin(t * .5) > .3 ? .02 : 0); wren.rotation.y = Math.sin(t * .7) * 1.2; });
  W.addInteract({ pos: new T.Vector3(21, 1.0, 5.4), radius: 2.0, cone: .5, label: 'Look into the birdbath', use: () => { W.discover('wren', 'A small bath', 'A wren treats the birdbath as private property between breakfast and lunch. If you wait quietly it comes, rattles its tail at you, splashes about and leaves. Nothing else here is that confident.'); W.say(wren.visible ? 'A wren, in the middle of its wash.' : 'Just clear water, and a leaf going round.', null, 4200); } }); }

// ------------------------------------------------------------------ Tobiah's beds: raised cedar boxes, herbs, a chalk sign
{ const g = new T.Group(); scene.add(g); const soil = K.std(0x3a2a1e, { roughness: 1, wet: true });
  const herbs = [['lavender', 0x8a7ac8, .5], ['sage', 0x8fa88a, .35], ['mint', 0x4f8f46, .3], ['lemon balm', 0x8aa83a, .35]];
  [[19.4, 13.0], [23.0, 13.0], [19.4, 15.9], [23.0, 15.9]].forEach((b, i) => { const [x, z] = b, h = herbs[i];
    box(2.6, .45, 1.4, cedar, x, .22, z, g, .8); box(2.4, .06, 1.2, soil, x, .46, z, g, .8); W.addRect(x - 1.35, z - .75, x + 1.35, z + .75);
    const hc = new T.InstancedMesh(new T.IcosahedronBufferGeometry(.2, 0), K.std(h[1], { roughness: 1, flatShading: true }), 18), d = new T.Object3D();
    for (let k = 0; k < 18; k++) { d.position.set(x + rr(-1.05, 1.05), .55 + rr(0, .1), z + rr(-.5, .5)); d.scale.set(rr(.7, 1.3), rr(.8, 1.6) * (h[2] + .3), rr(.7, 1.3)); d.updateMatrix(); hc.setMatrixAt(k, d.matrix); } hc.castShadow = true; g.add(hc); });
  const sign = box(.7, .55, .05, cedar, 21.2, 1.0, 11.3, g, .5); sign.rotation.y = .1; cyl(.04, .04, 1.1, cedar, 21.2, .55, 11.3, g, 6);
  sign.material = new T.MeshStandardMaterial({ roughness: .9, map: K.canvasTex(256, 192, (c, w, h) => { c.fillStyle = '#6d5335'; c.fillRect(0, 0, w, h); c.fillStyle = '#f2ecd8'; c.font = 'italic 30px Georgia'; c.textAlign = 'center'; c.fillText('Tobiah’s', w / 2, 64); c.fillText('please don’t', w / 2, 112); c.fillText('(the snapdragon bites)', w / 2, 158); c.font = 'italic 21px Georgia'; }) });
  let hi = 0; const lines = ['Lavender. It smells like the inside of a good drawer.', 'Sage, silver-green and a bit dusty.', 'Mint. It has escaped the bed twice already.', 'Lemon balm. One leaf between the fingers and the whole afternoon brightens.'];
  W.addInteract({ pos: new T.Vector3(21.2, .8, 14.4), radius: 2.6, cone: .7, label: 'Smell the herbs',
    use: () => { W.discover('beds', 'Tobiah\'s herb beds', 'Four raised beds of cedar, built by the gardener\'s grandfather out of the same storm-fallen tree as the madrone bed. The herbs here go to the kitchen, the potion lab and, now and then, your tea.'); W.say(lines[hi++ % 4], null, 4200); } }); }

// ------------------------------------------------------------------ the hidden gazebo: cedar posts, mossy shingle roof, cushions, a table and a tea set
{ const g = new T.Group(); g.position.set(GZX, 0, GZZ); scene.add(g);
  const floor = cyl(2.4, 2.45, .16, cedar, 0, .08, 0, g, 8); floor.rotation.y = Math.PI / 8;
  const R = 2.15; for (let i = 0; i < 8; i++) { const a = i / 8 * 6.2832, x = Math.cos(a) * R, z = Math.sin(a) * R; cyl(.09, .1, 2.7, cedar, x, 1.5, z, g, 8);
    W.addCircle(GZX + x, GZZ + z, .22);
    const a2 = (i + .5) / 8 * 6.2832, mx = Math.cos(a2) * R * .96, mz = Math.sin(a2) * R * .96; if (i !== 0 && i !== 7) { const rail = box(1.55, .06, .06, cedar, mx, .95, mz, g, .6); rail.rotation.y = -a2 + Math.PI / 2; const rail2 = box(1.55, .05, .05, cedar, mx, .45, mz, g, .6); rail2.rotation.y = -a2 + Math.PI / 2; } }
  const roofTex = tile(K.canvasTex(256, 128, (c, w, h) => { c.fillStyle = '#4a4034'; c.fillRect(0, 0, w, h); for (let r = 0; r < 8; r++) for (let i = 0; i < 18; i++) { c.fillStyle = `hsl(${rr(24, 34)},${rr(18, 28)}%,${rr(20, 30)}%)`; c.fillRect(i * 15 + (r % 2) * 7, r * 16, 14, 15); }
    for (let i = 0; i < 2200; i++) { c.fillStyle = `hsla(${rr(78, 112)},${rr(35, 55)}%,${rr(24, 42)}%,.4)`; c.fillRect(rnd() * w, rnd() * h, rr(2, 6), rr(2, 5)); } }), 4, 1);
  const roof = new T.Mesh(new T.ConeBufferGeometry(3.15, 1.45, 8, 1, true), K.std(0xffffff, { map: roofTex, roughness: 1, side: T.DoubleSide, wet: true })); roof.position.y = 3.4; roof.rotation.y = Math.PI / 8; add(roof, g);
  cyl(.04, .09, .5, iron, 0, 4.35, 0, g, 6);
  const tab = cyl(.5, .5, .05, cedar, 0, .74, 0, g, 16); cyl(.07, .12, .58, cedar, 0, .45, 0, g, 8); W.addCircle(GZX, GZZ, .6);
  // tea set: pot, spout, lid, two cups
  const china = K.std(0xe9e4d6, { roughness: .35, metalness: .05 }), pot = new T.Mesh(new T.SphereBufferGeometry(.13, 12, 10), china); pot.position.set(-.05, .91, .03); pot.scale.y = .85; g.add(pot);
  const sp = new T.Mesh(new T.CylinderBufferGeometry(.012, .03, .12, 6), china); sp.position.set(.11, .93, .03); sp.rotation.z = -.9; g.add(sp);
  const lid = new T.Mesh(new T.SphereBufferGeometry(.04, 8, 6), china); lid.position.set(-.05, 1.03, .03); g.add(lid);
  for (const dz of [-.22, .27]) { const cup = new T.Mesh(new T.CylinderBufferGeometry(.06, .04, .06, 10), china); cup.position.set(.12, .8, dz); g.add(cup); }
  // cushions round the bench ring, entrance on the east side
  const cushM = K.std(0x9a4a3a, { roughness: 1 }), cushM2 = K.std(0x4e6a8a, { roughness: 1 });
  for (let i = 1; i < 8; i++) { const a = i / 8 * 6.2832, x = Math.cos(a) * 1.55, z = Math.sin(a) * 1.55, c = box(.62, .14, .5, i % 2 ? cushM : cushM2, x, .26, z, g, .5); c.rotation.y = -a + Math.PI / 2; const b = box(1.0, .2, .46, cedar, x * 1.18, .15, z * 1.18, g, .5); b.rotation.y = -a + Math.PI / 2; }
  P.lantern(W, g, 0, 2.6, 0, { power: 52, light: true, chain: .5 });
  const seatAt = (a, label) => { const x = GZX + Math.cos(a) * 1.6, z = GZZ + Math.sin(a) * 1.6, yaw = Math.atan2(-(GZX - x), -(GZZ - z));
    W.addInteract({ pos: new T.Vector3(x, .4, z), radius: 1.6, cone: .6, enabled: () => !W.state.sit, label,
      use: () => { W.discover('gazebo', 'The hidden gazebo', 'Cedar posts, a roof of green shingles, cushions that smell of rain and old tea. Nobody on staff will admit to keeping it. The cups are always warm.'); W.player.yaw = yaw; W.sit({ pos: t => ({ x, y: .98 + Math.sin(t) * .004, z }), yawLock: yaw, exit: { x: GZX + Math.cos(a) * 2.9, z: GZZ + Math.sin(a) * 2.9 } }); W.say('You have found the quietest place on the grounds.', 'Rain on the roof, and the tea is still warm.', 5200); } }); };
  seatAt(Math.PI * 1.5 + .2, 'Sit on the cushions'); seatAt(Math.PI * .5 + .2, 'Take the other cushions'); seatAt(Math.PI + .15, 'Sit with your back to the forest');
  W.addInteract({ pos: new T.Vector3(GZX, .85, GZZ), radius: 1.9, cone: .8, label: 'Pour a cup',
    use: () => { W.discover('tea', 'The old tea set', 'A pot, two cups with different chips, and a tin marked in pencil "moonbell + a little honey". Whoever came last left the lid slightly ajar, the way you do when you plan to be back.'); W.say('Still warm.', 'Moonbell, with a little honey.', 4600); } });
  // the lock-in: hedge walls around the grotto so the only way in is through the thicket
  W.addRect(.3, 10.4, 8.6, 11.3); W.addRect(.3, 17.0, 8.6, 17.7); }

// ------------------------------------------------------------------ the salmonberry thicket: push through to find the gazebo
const bushMat = K.std(0x2f5a2a, { roughness: 1, flatShading: true }), berryM = K.std(0xf28a3a, { roughness: .5 });
const thicket = [[8.0, 12.4, 1.1], [8.0, 16.2, 1.1], [8.1, 14.3, 1.0], [7.1, 11.4, 1.0], [7.2, 17.2, 1.0]];
const bushG = []; for (const b of thicket) { const g = new T.Group(); g.position.set(b[0], 0, b[1]); scene.add(g);
  for (let i = 0; i < 6; i++) { const s = new T.Mesh(new T.IcosahedronBufferGeometry(b[2] * rr(.45, .72), 1), bushMat); s.position.set(rr(-.5, .5), rr(.55, 1.2), rr(-.5, .5)); s.scale.y = rr(.8, 1.25); s.castShadow = true; g.add(s); }
  for (let i = 0; i < 9; i++) { const s = new T.Mesh(new T.SphereBufferGeometry(.05, 6, 5), berryM); const a = rnd() * 6.28; s.position.set(Math.cos(a) * b[2] * .75, rr(.5, 1.2), Math.sin(a) * b[2] * .75); g.add(s); }
  W.addCircle(b[0], b[1], b[2] * .95); bushG.push(g); }
let thicketOpen = false;
W.addInteract({ pos: new T.Vector3(8.5, .9, 14.3), radius: 2.0, cone: .7, enabled: () => !thicketOpen, label: 'Push through the salmonberries',
  use: () => { thicketOpen = true; W.removeColliderAt(8.1, 14.3); bushG[2].visible = false; W.discover('thicket', 'The path the familiars use', 'Small paw prints, mossed over, lead to a thicket of salmonberry. Pip uses it. So, it seems, does Bartleby. There is a way through if you do not mind a scratch or two.'); W.say('The bushes part, then close behind you.', 'Something cedar-coloured shows through the leaves.', 5200); } });
// paw prints along the familiars' path
{ const pm = new T.MeshBasicMaterial({ color: 0x1c140e, transparent: true, opacity: .42, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -3 }), pg = new T.CircleBufferGeometry(.05, 8), d = new T.Group();
  const c = new T.CatmullRomCurve3([[10.2, 9.6], [9.6, 11.3], [8.9, 12.6], [8.5, 14]].map(p => new T.Vector3(p[0], .02, p[1])));
  for (let i = 0; i < 14; i++) { const p = c.getPointAt(i / 13), tg = c.getTangentAt(i / 13), side = i % 2 ? 1 : -1; for (let k = 0; k < 4; k++) { const m = new T.Mesh(pg, pm); m.rotation.x = -Math.PI / 2; m.position.set(p.x - tg.z * side * .12 + (k % 2) * .05 * tg.x, .02, p.z + tg.x * side * .12 + (k % 2) * .05 * tg.z); m.scale.set(k ? .6 : 1, k ? .6 : 1, 1); if (k) m.position.x += (k - 2) * .035; scene.add(m); } } }

// ------------------------------------------------------------------ the cliff gate (west): the path down to the beach is chained for now
{ const g = new T.Group(); g.position.set(.2, 0, 7.5); scene.add(g);
  box(.35, 1.9, .35, cedar, 0, .95, -.9, g, .6); box(.35, 1.9, .35, cedar, 0, .95, .9, g, .6); box(.08, .1, 1.8, cedar, 0, 1.6, 0, g, .6); box(.08, .1, 1.8, cedar, 0, .9, 0, g, .6);
  for (let i = -3; i <= 3; i++) box(.06, 1.0, .06, cedar, .02, .9, i * .27, g, .5);
  P.lantern(W, g, .5, 2.1, .9, { power: 30, light: false });
  W.addInteract({ pos: new T.Vector3(.9, 1.2, 7.5), radius: 2.2, cone: .5, label: 'Look through the cliff gate',
    use: () => window.Wrenhaven && Wrenhaven.polish ? Wrenhaven.polish.go('../cliff-path/index.html?from=garden', 'The cliff path is chained off tonight. The sea is audible, and that will have to do.') : W.say('The cliff path is chained off tonight.', 'The sea is audible, and that will have to do.') }); }

// ------------------------------------------------------------------ lanterns along the main path
function lampPost(x, z, lit) { const g = new T.Group(); g.position.set(x, 0, z); scene.add(g); cyl(.045, .06, 2.1, iron, 0, 1.05, 0, g, 6); P.lantern(W, g, 0, 2.2, 0, { power: 42, light: !!lit }); W.addCircle(x, z, .2); }
lampPost(23.4, 7.9, true); lampPost(18.2, 11.1, false); lampPost(11.6, 10.8, true); lampPost(10.6, 5.2, false); lampPost(21.3, 10.9, false);
W.addArea(.4, .4, 25.6, 17.6);

// ------------------------------------------------------------------ journal, controls, entry
W.addCtl('reset journal', () => { W.forgetAll(); W.say('The journal is blank again.'); });
W.onEnter = () => { W.say('The Overgrown Garden', 'West of the Tree Court', 4200); };
W.start();
})();
