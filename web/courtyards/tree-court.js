// The Tree Court (design bible section 6, blueprint "tree"): an 18 x 11 m wild court around a 600-year-old bigleaf maple.
// x runs east, z south, y up. The maple's trunk is at (7.2, 5.2). The west wing door (to the Dining Hall) is in the south wall (x = 8); the garden gate is in the west wall (z = 4.5); the arch to the Fountain Court is in the east wall (z = 3).
(function () {
'use strict';
const K = CourtKit, T = K.T, P = K.props, rnd = K.rnd, rr = K.rr, clamp = K.clamp, lerp = K.lerp;
if (!window.THREE) { document.body.innerHTML = '<p style="color:#ffb4a8;font:16px Georgia;padding:20px">The 3D library did not load. Check your connection and reload.</p>'; return; }

const TX = 7.2, TZ = 5.2;
const W = K.create({
  id: 'tree', title: 'The Tree Court', aria: 'The Tree Court: a six-hundred-year-old bigleaf maple in a wild courtyard',
  intro: ['Inside the west wing, where the Dining Hall windows look out: a wilder court, ferns and moss, and one very old bigleaf maple that has outlived everything built around it.',
          'There is a swing for two on its lowest limb, a bench round its trunk, and a roof of leaves thick enough to sit under in the rain.'],
  enter: 'Step outside',
  start: K.query.get('from') === 'garden' ? { x: 1.7, z: 4.5, yaw: -Math.PI / 2, pitch: .05 } : K.query.get('from') === 'fountain' ? { x: 16.6, z: 3, yaw: Math.PI / 2, pitch: .05 } : { x: 8.55, z: 10.2, yaw: .05, pitch: .12 }, center: [9, 5.5], shadow: { size: 14, far: 70 },
  time: 'golden', rain: 'off',
  circShelter: { x: TX, z: TZ, r: 4.0, h: 9.5 },
  sound: { roof: 'none', windows: 0, fire: 'none', walls: 'thin', sea: .12 }
});
if (!W) return;
const scene = W.scene, cur = W.cur;
P.tick(W);
W.state.season = K.query.get('season') === 'summer' ? 'summer' : 'autumn';
const seasonU = { value: W.state.season === 'autumn' ? 1 : 0 };

// ------------------------------------------------------------------ materials
const stoneWall = K.pbr('castle_wall_slates', { color: 0xd8d2c8, normal: 1.1, desat: .55 });
const rustic = K.pbr('rustic_stone_wall', { color: 0xc8c2b8, normal: 1, desat: .5 });
const flags = K.pbr('flagstone_floor', { color: 0xffffff, normal: 1.1, desat: .5 }); flags.color.setRGB(1.5, 1.45, 1.35); flags.userData.baseColor.copy(flags.color);
const cedar = K.pbr('cedar_rafter', { color: 0xc9b9a4, normal: .9, desat: .72 });
const oak = K.pbr('rough_pine_door', { color: 0x8a6a4a, normal: 1 });
const slate = K.pbr('roof_slates_02', { color: 0xa5a8ae, normal: 1.2 });
const ironM = K.std(0x1c1a18, { roughness: .45, metalness: .85 });
const box = (w, h, d, mat, x, y, z, parent, tile) => { const m = new T.Mesh(K.worldUV(new T.BoxBufferGeometry(w, h, d), tile || 2.4), mat); m.position.set(x, y, z); m.castShadow = m.receiveShadow = true; (parent || scene).add(m); return m; };

// ------------------------------------------------------------------ ground: grass, moss, dirt under the tree, flagstone paths
const grassTex = K.canvasTex(512, 512, (g, w, h) => {
  g.fillStyle = '#3a5a2c'; g.fillRect(0, 0, w, h);
  for (let i = 0; i < 160; i++) { const px = rnd() * w, py = rnd() * h, r = rr(14, 60), gr = g.createRadialGradient(px, py, 0, px, py, r); const moss = rnd() < .35;
    gr.addColorStop(0, moss ? `rgba(70,105,45,${rr(.3, .6)})` : `rgba(${Math.floor(rr(40, 70))},${Math.floor(rr(75, 110))},35,${rr(.25, .5)})`); gr.addColorStop(1, 'rgba(60,90,40,0)'); g.fillStyle = gr; g.beginPath(); g.arc(px, py, r, 0, 7); g.fill(); }
  for (let i = 0; i < 9000; i++) { g.fillStyle = `hsla(${rr(70, 110)},${rr(30, 55)}%,${rr(14, 38)}%,${rr(.2, .75)})`; g.fillRect(rnd() * w, rnd() * h, rr(1, 2.4), rr(2, 8)); }
}, { repeat: [5, 3] });
{
  const geo = new T.PlaneBufferGeometry(18.6, 11.6); geo.rotateX(-Math.PI / 2);
  const m = new T.Mesh(geo, new T.MeshStandardMaterial({ map: grassTex, roughness: 1, envMapIntensity: .3 })); m.position.set(9, 0, 5.5); m.receiveShadow = true; scene.add(m);
  K.wetMats.push(m.material); m.material.userData.baseRough = 1; m.material.userData.baseColor = m.material.color.clone();
  const out = new T.Mesh(new T.PlaneBufferGeometry(400, 400), K.std(0x2a3a26, { roughness: 1, wet: true })); out.rotation.x = -Math.PI / 2; out.position.set(9, -.05, 5.5); out.receiveShadow = true; scene.add(out);
  // dirt and leaf litter under the maple
  const dirt = K.canvasTex(512, 512, (g, w, h) => { g.clearRect(0, 0, w, h); const gr = g.createRadialGradient(256, 256, 20, 256, 256, 250); gr.addColorStop(0, 'rgba(70,52,34,.95)'); gr.addColorStop(.7, 'rgba(70,52,34,.55)'); gr.addColorStop(1, 'rgba(70,52,34,0)'); g.fillStyle = gr; g.fillRect(0, 0, w, h);
    for (let i = 0; i < 900; i++) { const a = rnd() * 6.28, r = Math.sqrt(rnd()) * 230; g.fillStyle = `hsla(${rr(18, 42)},${rr(40, 70)}%,${rr(16, 40)}%,${rr(.3, .8)})`; g.fillRect(256 + Math.cos(a) * r, 256 + Math.sin(a) * r, rr(2, 7), rr(1, 4)); } });
  const dm = new T.Mesh(new T.PlaneBufferGeometry(8.4, 8.4), new T.MeshStandardMaterial({ map: dirt, transparent: true, depthWrite: false, roughness: 1, polygonOffset: true, polygonOffsetFactor: -2 }));
  dm.rotation.x = -Math.PI / 2; dm.position.set(TX, .012, TZ); dm.receiveShadow = true; scene.add(dm);
  // paths
  const path = (x0, z0, x1, z1) => { const geo2 = new T.BoxBufferGeometry(x1 - x0, .06, z1 - z0); K.worldUV(geo2, 2.2); const p = new T.Mesh(geo2, flags); p.position.set((x0 + x1) / 2, .03, (z0 + z1) / 2); p.receiveShadow = true; scene.add(p); };
  path(.2, 4.45, 5.6, 5.35); path(8.1, 6.2, 9.0, 10.9);
  for (let i = 0; i < 18; i++) P.mossDecal(scene, rr(.5, 17.5), rr(.5, 10.5), rr(1.2, 3), rr(1, 2.2), .07 + i * .0002, rr(.3, .7));
}
{ const spots = []; for (let i = 0; i < 1100; i++) { const x = rr(.4, 17.6), z = rr(.4, 10.6); if (Math.hypot(x - TX, z - TZ) < 1.2) continue; if (x < 5.6 && z > 4.4 && z < 5.4) continue; if (x > 8.1 && x < 9 && z > 6.2) continue; spots.push({ x, z, y: .0, s: rr(.8, 1.6) }); } P.tufts(scene, spots, { scale: 1.3 }); }
// wildflowers
{ const n = 380, im = new T.InstancedMesh(new T.SphereBufferGeometry(.028, 6, 4), new T.MeshStandardMaterial({ roughness: .8 }), n), m4 = new T.Matrix4(), col = new T.Color(); let k = 0;
  const palette = [0xf2efe0, 0xe8d36a, 0xb48be0, 0xf0a0c0, 0xffffff];
  while (k < n) { const x = rr(.5, 17.5), z = rr(.5, 10.5); if (Math.hypot(x - TX, z - TZ) < 1.8 || (x < 5.7 && z > 4.3 && z < 5.5) || (x > 8 && x < 9.1 && z > 6.1)) continue;
    const s = rr(.8, 1.5); m4.makeScale(s, s * .7, s); m4.setPosition(x, .12 + rnd() * .1, z); im.setMatrixAt(k, m4); col.setHex(palette[Math.floor(rnd() * palette.length)]); im.setColorAt(k++, col); }
  im.instanceMatrix.needsUpdate = true; im.instanceColor.needsUpdate = true; scene.add(im); }

// ------------------------------------------------------------------ the enclosing walls
const wall = (w, h, d, mat, x, y, z) => box(w, h, d, mat, x, y, z, null, 2.4);
wall(19.4, 7.4, .7, stoneWall, 9, 3.7, -.35);                     // north: the Dining Hall
wall(19.4, 7.2, .7, stoneWall, 9, 3.6, 11.35);                    // south: the west wing
wall(.7, 3.4, 12, rustic, -.35, 1.7, 5.5);                        // west: the low garden wall
wall(.7, 7.0, 12, stoneWall, 18.35, 3.5, 5.5);                    // east
function eaveRoof(x, z, len, dirX, dirZ, y, rise) {
  const ang = Math.atan2(rise, 3.4); const g = K.worldUV(new T.BoxBufferGeometry(dirX ? 3.8 : len + .6, .16, dirX ? len + .6 : 3.8), 1.4);
  const m = new T.Mesh(g, slate); m.position.set(x + dirX * 1.7, y + rise / 2, z + dirZ * 1.7); if (dirZ) m.rotation.x = -dirZ * ang; if (dirX) m.rotation.z = dirX * ang; m.castShadow = true; scene.add(m);
  const cor = box(dirX ? .4 : len + .8, .22, dirX ? len + .8 : .4, stoneWall, x, y - .05, z, null, 1.2); }
eaveRoof(9, -.6, 19.4, 0, -1, 7.4, 3); eaveRoof(9, 11.6, 19.4, 0, 1, 7.2, 3); eaveRoof(18.6, 5.5, 12, 1, 0, 7.0, 2.6);
for (const x of [2.6, 13]) box(.9, 3, .9, stoneWall, x, 9.2, -2.2, null, 1.2);
// the Dining Hall's tall leaded windows, glowing at dusk
for (const x of [5.2, 8.2, 11.2]) P.window(W, scene, x, 2.35, .02, 'S', 1.3, 2.5, { stone: stoneWall, on: true, cols: 4, rows: 7 });
for (const x of [3.0, 13.4, 15.6]) P.window(W, scene, x, 5.4, .02, 'S', .9, 1.5, { stone: stoneWall, on: rnd() < .8 });
for (const x of [2.4, 5.2, 11.5, 14.2]) P.window(W, scene, x, 5.2, 11.02 - .04, 'N', .9, 1.5, { stone: stoneWall, on: rnd() < .7 });
for (const z of [3, 7.2]) P.window(W, scene, 18.02, 4.4, z, 'W', .9, 1.6, { stone: stoneWall, on: rnd() < .8 });
// the Dining Hall alcove: a round, domed bay with one arched window, set into the north wall
{
  const al = new T.Group(); al.position.set(13.9, 0, .02); scene.add(al);
  const frame = new T.Mesh(new T.TorusBufferGeometry(.85, .13, 8, 22, Math.PI), stoneWall); frame.position.set(0, 2.1, .06); al.add(frame);
  for (const s of [-1, 1]) { const j = box(.26, 2.1, .24, stoneWall, s * .85, 1.05, .08, al, 1); }
  const glow = new T.MeshStandardMaterial({ color: 0x1a1210, emissive: new T.Color(0xff9238), emissiveIntensity: 0, roughness: .8 });
  const gl = new T.Mesh(new T.PlaneBufferGeometry(1.6, 2.1), glow); gl.position.set(0, 1.05, .05); al.add(gl); const gl2 = new T.Mesh(new T.CircleBufferGeometry(.8, 20, 0, Math.PI), glow); gl2.position.set(0, 2.1, .05); al.add(gl2);
  for (const x of [-.4, .4]) { const m = box(.03, 3.0, .05, cedar, x, 1.3, .08, al, 1); }
  W.onFrame(() => { glow.emissiveIntensity = .03 + W.cur.lamp * .9; });
  const wl = new T.PointLight(0xffa850, 0, 12, 2); wl.position.set(8.2, 2.4, 1.6); scene.add(wl); W.onFrame(() => { wl.intensity = W.cur.lamp * 38; wl.visible = wl.intensity > .1; });
}
P.ivy(scene, 12.5, 0, 'S', 5, 3.6, 7.0, 380); P.ivy(scene, 3.5, 0, 'S', 4, 3.0, 6.6, 300); P.ivy(scene, 17.98, 7.5, 'W', 5, 0.2, 6.5, 360);
P.ivy(scene, 3.0, 11, 'N', 5, .2, 6.2, 340); P.ivy(scene, 14, 11, 'N', 6, .2, 6.5, 340); P.ivy(scene, 0, 8.4, 'E', 5, .2, 3.3, 300); P.ivy(scene, 0, 1.6, 'E', 3, .2, 3.3, 200);
// the west wing door (south) and the garden gate (west)
{
  const arch = new T.Group(); arch.position.set(8.55, 0, 11.0); scene.add(arch);
  for (const s of [-1, 1]) box(.45, 2.7, .5, stoneWall, s * 1.0, 1.35, -.05, arch, 1);
  const top = new T.Mesh(new T.TorusBufferGeometry(.8, .2, 8, 22, Math.PI), stoneWall); top.position.set(0, 2.55, -.05); arch.add(top);
  box(1.6, 2.5, .12, oak, 0, 1.25, -.1, arch, 1.2); const lun = new T.Mesh(new T.CircleBufferGeometry(.8, 20, 0, Math.PI), oak); lun.position.set(0, 2.5, -.05); arch.add(lun);
  for (const y of [.5, 1.2, 1.9]) { const h = new T.Mesh(new T.BoxBufferGeometry(1.5, .08, .03), ironM); h.position.set(0, y, -.17); arch.add(h); }
  const gate = new T.Group(); gate.position.set(.05, 0, 4.5); scene.add(gate);
  for (const s of [-1, 1]) box(.5, 2.6, .5, rustic, .0, 1.3, s * .95, gate, 1);
  const gt = new T.Mesh(new T.TorusBufferGeometry(.8, .2, 8, 22, Math.PI), rustic); gt.rotation.y = Math.PI / 2; gt.position.set(0, 2.5, 0); gate.add(gt);
  box(.1, 2.4, 1.6, oak, .12, 1.2, 0, gate, 1.2); const lun2 = new T.Mesh(new T.CircleBufferGeometry(.8, 20, 0, Math.PI), oak); lun2.rotation.y = Math.PI / 2; lun2.position.set(.18, 2.4, 0); gate.add(lun2);
  P.lantern(W, scene, 8.55 + 1.3, 2.4, 10.85, { power: 36, light: true }); P.lantern(W, scene, .75, 2.4, 4.5 + 1.3, { power: 36, light: true });
}
W.addInteract({ pos: new T.Vector3(8.55, 1.3, 10.9), radius: 2.0, cone: .4, label: 'Go in by the west wing door', use: () => window.Wrenhaven && Wrenhaven.polish ? Wrenhaven.polish.go('../dining-hall/index.html?from=tree-court', 'The west wing door is stuck. Damp has swollen it into its frame.') : W.say('The west wing door is stuck.', 'Damp has swollen it into its frame.') });
W.addInteract({ pos: new T.Vector3(.3, 1.3, 4.5), radius: 1.9, cone: .4, label: 'Go through the garden gate', use: () => window.Wrenhaven && Wrenhaven.polish ? Wrenhaven.polish.go('../garden/index.html?from=tree-court', 'The garden gate is stuck. Roots have grown through the hinges.') : W.say('The garden gate is stuck.', 'Roots have grown through the hinges.') });

// the arch back to the Fountain Court (east)
P.arch(W, scene, 17.98, 3, Math.PI / 2, rustic, 'fountain');
W.addInteract({ pos: new T.Vector3(17.6, 1.3, 3), radius: 2.0, cone: .4, label: 'Walk through the arch to the Fountain Court', use: () => window.Wrenhaven && Wrenhaven.polish ? Wrenhaven.polish.go('../fountain-court/index.html?from=tree-court', 'The arch is choked with ivy tonight. The Fountain Court will have to wait.') : W.say('The arch is choked with ivy tonight.', 'The Fountain Court will have to wait.') });

// ------------------------------------------------------------------ the ancient maple
const barkTex = (() => {
  const h = K.canvasTex(256, 512, (g, w, hh) => { g.fillStyle = '#808080'; g.fillRect(0, 0, w, hh);
    for (let i = 0; i < 90; i++) { const x = rnd() * w; g.strokeStyle = `rgba(0,0,0,${rr(.25, .6)})`; g.lineWidth = rr(2, 6); g.beginPath(); g.moveTo(x, 0); let xx = x; for (let y = 0; y < hh; y += 32) { xx += rr(-6, 6); g.lineTo(xx, y); } g.stroke(); }
    for (let i = 0; i < 600; i++) { g.fillStyle = `rgba(${rnd() < .5 ? 255 : 0},${rnd() < .5 ? 255 : 0},${rnd() < .5 ? 255 : 0},.04)`; g.fillRect(rnd() * w, rnd() * hh, rr(2, 10), rr(4, 22)); } });
  const normal = normalFromCanvas(h.image);
  const albedo = K.canvasTex(256, 512, (g, w, hh) => { g.fillStyle = '#5b4a3c'; g.fillRect(0, 0, w, hh);
    for (let i = 0; i < 90; i++) { const x = rnd() * w; g.strokeStyle = `rgba(20,14,10,${rr(.3, .7)})`; g.lineWidth = rr(2, 6); g.beginPath(); g.moveTo(x, 0); let xx = x; for (let y = 0; y < hh; y += 32) { xx += rr(-6, 6); g.lineTo(xx, y); } g.stroke(); }
    for (let i = 0; i < 380; i++) { const px = rnd() * w, py = rnd() * hh, r = rr(8, 38), gr = g.createRadialGradient(px, py, 0, px, py, r); const mo = rnd() < .62; gr.addColorStop(0, mo ? `rgba(${Math.floor(rr(60, 90))},${Math.floor(rr(100, 130))},${Math.floor(rr(40, 60))},${rr(.35, .75)})` : `rgba(${Math.floor(rr(140, 170))},${Math.floor(rr(150, 175))},${Math.floor(rr(130, 150))},${rr(.15, .35)})`); gr.addColorStop(1, 'rgba(80,110,50,0)'); g.fillStyle = gr; g.beginPath(); g.arc(px, py, r, 0, 7); g.fill(); }
    for (let i = 0; i < 500; i++) { g.fillStyle = `rgba(${rnd() < .5 ? '255,240,220' : '0,0,0'},.05)`; g.fillRect(rnd() * w, rnd() * hh, rr(2, 8), rr(4, 20)); } });
  albedo.wrapS = albedo.wrapT = T.RepeatWrapping; return { albedo, normal };
})();
function normalFromCanvas(c) { const t = K.normalFromHeight(c, 3.0); return t; }
const barkMat = new T.MeshStandardMaterial({ map: barkTex.albedo, normalMap: barkTex.normal, roughness: .96, envMapIntensity: .4 }); barkMat.userData.baseRough = .96; barkMat.userData.baseColor = barkMat.color.clone(); K.wetMats.push(barkMat);
function limb(points, r0, r1, o) {
  o = o || {};
  const curve = new T.CatmullRomCurve3(points.map(p => new T.Vector3(p[0], p[1], p[2]))); const segs = o.segs || 14, rad = o.radial || 10;
  const g = new T.TubeBufferGeometry(curve, segs, 1, rad, false); const pos = g.attributes.position, uv = g.attributes.uv;
  const per = rad + 1, len = curve.getLength();
  for (let i = 0; i <= segs; i++) { const t = i / segs, c = curve.getPointAt(t), r = lerp(r0, r1, Math.pow(t, o.taper || 1)) * (1 + (o.flare || 0) * Math.exp(-t * 12));
    for (let j = 0; j < per; j++) { const k = i * per + j; pos.setXYZ(k, c.x + (pos.getX(k) - c.x) * r, c.y + (pos.getY(k) - c.y) * r, c.z + (pos.getZ(k) - c.z) * r); uv.setXY(k, uv.getX(k) * Math.max(1, Math.round(r0 * 4)), uv.getY(k) * len / 2.2); } }
  g.computeVertexNormals();
  const m = new T.Mesh(g, barkMat); m.castShadow = m.receiveShadow = true; tree.add(m);
  return { curve, r0, r1, len };
}
const tree = new T.Group(); tree.position.set(TX, 0, TZ); scene.add(tree);
const anchors = [];      // where leaves grow (tree-local)
const topSpots = [];     // places for moss and ferns on top of limbs
const dir0 = new T.Vector2(3, 2.4).normalize();      // toward the swing
// trunk: flared at the base, a slight lean, forking near 3 m
limb([[0, -.2, 0], [.04, 1.1, .03], [-.06, 2.2, -.04], [0, 3.0, .02]], .86, .56, { segs: 18, radial: 16, flare: 1.15, taper: .8 });
// roots
for (let i = 0; i < 7; i++) { const a = i / 7 * 6.28 + rr(-.2, .2), L = rr(1.8, 2.8); limb([[Math.cos(a) * .4, .6, Math.sin(a) * .4], [Math.cos(a) * (.4 + L * .45), .25, Math.sin(a) * (.4 + L * .45)], [Math.cos(a) * (.4 + L), -.05, Math.sin(a) * (.4 + L)]], .36, .06, { segs: 8, radial: 8 }); }
// the lowest limb carries the swing: it reaches out toward (10.1, 7.5)
const swingLimb = limb([[0, 2.55, 0], [dir0.x * 1.3, 3.15, dir0.y * 1.3], [dir0.x * 2.6, 3.5, dir0.y * 2.6], [dir0.x * 3.8, 3.5, dir0.y * 3.8], [dir0.x * 4.7, 3.25, dir0.y * 4.7]], .42, .09, { segs: 18, radial: 12, taper: .9 });
function branchPoints(curve, t0, t1, n) { const a = []; for (let i = 0; i < n; i++) a.push(curve.getPointAt(lerp(t0, t1, i / Math.max(1, n - 1)))); return a; }
function grow(parent, depth, nChild, seedAng) {
  // children sprout from a limb: returns child curves
  const out = [];
  for (let i = 0; i < nChild; i++) {
    const t = rr(.3, .85), p = parent.curve.getPointAt(t), tan = parent.curve.getTangentAt(t), side = (i % 2 ? 1 : -1);
    const ax = new T.Vector3(-tan.z, 0, tan.x).normalize(); const L = rr(1.6, 2.7) * (depth === 1 ? 1 : .55);
    const d = tan.clone().multiplyScalar(.55).addScaledVector(ax, side * rr(.55, .9)); d.y += rr(-.15, .45); d.normalize();
    const pts = [[p.x, p.y, p.z], [p.x + d.x * L * .35, p.y + d.y * L * .35 + .15, p.z + d.z * L * .35], [p.x + d.x * L * .7, p.y + d.y * L * .7 + .2, p.z + d.z * L * .7], [p.x + d.x * L, p.y + d.y * L - .05, p.z + d.z * L]];
    const r0 = Math.max(.03, parent.r1 * 0 + lerp(parent.r0, parent.r1, t) * .6);
    out.push(limb(pts, r0, Math.max(.015, r0 * .22), { segs: 8, radial: 6, taper: .9 }));
  }
  return out;
}
const limbs = [swingLimb];
for (let i = 0; i < 8; i++) {
  const a = 1.0 + i * 0.78 + rr(-.2, .2), dx = Math.cos(a), dz = Math.sin(a), L = rr(3.6, 5.2), y0 = rr(2.7, 3.4), up = rr(.8, 2.2);
  if (Math.abs(a % 6.283 - Math.atan2(dir0.y, dir0.x)) < .4) continue;
  limbs.push(limb([[0, y0, 0], [dx * L * .3, y0 + up * .45, dz * L * .3], [dx * L * .65, y0 + up * .9, dz * L * .65], [dx * L, y0 + up * 1.1 + rr(-.3, .3), dz * L]], rr(.34, .42), .08, { segs: 14, radial: 10 }));
}
// two upright leaders for the crown
for (const [dx, dz] of [[-.4, .3], [.5, -.2]]) limbs.push(limb([[0, 2.9, 0], [dx * .6, 4.8, dz * .6], [dx * 1.3, 6.8, dz * 1.3], [dx * 1.8, 8.6, dz * 1.8]], .34, .07, { segs: 14, radial: 10 }));
const kids = [];
limbs.forEach(l => { const ks = grow(l, 1, 4); kids.push(...ks); ks.forEach(k => { const g2 = grow(k, 2, 3); kids.push(...g2); }); });
// leaf anchors along limb ends, children and twigs
limbs.forEach(l => anchors.push(...branchPoints(l.curve, .5, 1, 8))); kids.forEach(k => anchors.push(...branchPoints(k.curve, .25, 1, 5)));
limbs.forEach(l => { for (let i = 0; i < 4; i++) { const p = l.curve.getPointAt(rr(.12, .85)); topSpots.push(p); } });

// moss on the limbs (soft clumps on top) and licorice ferns
{
  const mossMat = new T.MeshStandardMaterial({ color: 0x3f5d26, roughness: 1, envMapIntensity: .3 }); mossMat.userData.baseRough = 1; mossMat.userData.baseColor = mossMat.color.clone(); K.wetMats.push(mossMat);
  const n = 650, im = new T.InstancedMesh(new T.IcosahedronBufferGeometry(1, 1), mossMat, n), m4 = new T.Matrix4(), q = new T.Quaternion(), s = new T.Vector3(), v = new T.Vector3(), col = new T.Color();
  for (let i = 0; i < n; i++) { const l = i < 240 ? limbs[i % limbs.length] : kids[i % kids.length], t = rr(.05, .95), p = l.curve.getPointAt(t), r = lerp(l.r0, l.r1, t);
    const f = rr(.04, .11) * (1 + r * 1.0); s.set(f * rr(1, 2.2), f * .5, f * rr(1, 2.2)); v.set(p.x + rr(-.05, .05), p.y + r * .85, p.z + rr(-.05, .05)); q.setFromEuler(new T.Euler(0, rnd() * 6, 0)); m4.compose(v, q, s); im.setMatrixAt(i, m4); col.setHSL(rr(.22, .3), rr(.3, .45), rr(.14, .24)); im.setColorAt(i, col); }
  im.instanceMatrix.needsUpdate = true; im.instanceColor.needsUpdate = true; im.castShadow = true; tree.add(im);
  const spots = topSpots.map(p => ({ x: p.x, y: p.y + .1, z: p.z, s: .55 })); P.ferns(tree, spots, { per: 7, scale: .5 });
}
// the maple leaf: five lobes, drawn grey so the shader can turn it green or gold
const leafTex = K.canvasTex(256, 256, (g, w, h) => {
  g.clearRect(0, 0, w, h); const cx = 128, cy = 150; g.beginPath();
  for (let i = 0; i <= 120; i++) { const th = -Math.PI * .86 + i / 120 * Math.PI * 1.72, rr0 = 108 * (.4 + .6 * Math.pow(Math.abs(Math.cos(th * 2.5)), .55)) * (1 + .05 * Math.sin(th * 28)); const x = cx + Math.sin(th) * rr0, y = cy - Math.cos(th) * rr0; if (i === 0) g.moveTo(x, y); else g.lineTo(x, y); }
  g.closePath(); g.fillStyle = '#d8d8d8'; g.fill();
  g.strokeStyle = 'rgba(70,70,70,.75)'; g.lineWidth = 3; for (const a of [0, 1.26, -1.26, 2.5, -2.5]) { g.beginPath(); g.moveTo(cx, cy); g.lineTo(cx + Math.sin(a) * 92, cy - Math.cos(a) * 92); g.stroke(); }
  g.lineWidth = 5; g.beginPath(); g.moveTo(cx, cy); g.lineTo(cx, 248); g.stroke();
});
leafTex.encoding = T.sRGBEncoding;
function leafMaterial() {
  const m = new T.MeshStandardMaterial({ map: leafTex, alphaTest: .5, side: T.DoubleSide, roughness: .62, envMapIntensity: .5 });
  m.onBeforeCompile = sh => {
    sh.uniforms.uSeason = seasonU; sh.uniforms.uT = P.uT; sh.uniforms.uWind = P.uWind;
    sh.vertexShader = sh.vertexShader.replace('#include <common>', '#include <common>\nattribute vec2 aRnd; varying vec2 vRnd; uniform float uT, uWind;')
      .replace('#include <begin_vertex>', `#include <begin_vertex>
      vRnd = aRnd; vec3 ip = vec3(instanceMatrix[3][0],instanceMatrix[3][1],instanceMatrix[3][2]);
      float fl = sin(uT*(1.6+aRnd.x*1.4)+ip.x*2.1+ip.z*1.7)*uWind*.09 + sin(uT*3.7+aRnd.y*40.)*uWind*.03;
      transformed.x += fl; transformed.y += fl*.6;`);
    sh.fragmentShader = sh.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec2 vRnd; uniform float uSeason;')
      .replace('#include <map_fragment>', `#include <map_fragment>
      float turn = smoothstep(vRnd.x - .15, vRnd.x + .15, uSeason*1.35 - .15);
      vec3 summer = vec3(.20,.36,.10) * (.7 + .8*vRnd.y);
      vec3 autumn = mix(vec3(.95,.62,.08), vec3(.80,.28,.06), vRnd.y*vRnd.y) * (.8 + .5*vRnd.x);
      float lum = dot(diffuseColor.rgb, vec3(.33));
      diffuseColor.rgb = mix(summer, autumn, turn) * (.55 + .9*lum);`);
  };
  m.customProgramCacheKey = () => 'mapleleaf';
  return m;
}
{
  const N = 15500, geo = new T.PlaneBufferGeometry(.4, .4);
  geo.translate(0, .12, 0);
  const rnds = new Float32Array(N * 2); for (let i = 0; i < N * 2; i++) rnds[i] = rnd();
  geo.setAttribute('aRnd', new T.InstancedBufferAttribute(rnds, 2));
  const im = new T.InstancedMesh(geo, leafMaterial(), N); im.castShadow = true; im.receiveShadow = true;
  const m4 = new T.Matrix4(), q = new T.Quaternion(), s = new T.Vector3(), v = new T.Vector3(), e = new T.Euler();
  for (let i = 0; i < N; i++) {
    const a = anchors[i % anchors.length]; const r = rr(.1, .95), th = rnd() * 6.28, ph = Math.acos(rr(-.8, 1));
    v.set(a.x + Math.sin(ph) * Math.cos(th) * r, a.y + Math.cos(ph) * r * .7 - .1, a.z + Math.sin(ph) * Math.sin(th) * r);
    e.set(rr(-1.4, 1.4) + (rnd() < .6 ? -Math.PI / 2 * .0 : 0), rnd() * 6.28, rr(-1.2, 1.2)); q.setFromEuler(new T.Euler(-Math.PI / 2 + rr(-.9, .9), rnd() * 6.28, rr(-.8, .8), 'YXZ'));
    const f = rr(.6, 1.15); s.set(f, f, f); m4.compose(v, q, s); im.setMatrixAt(i, m4);
  }
  im.instanceMatrix.needsUpdate = true; im.frustumCulled = false; tree.add(im);
}
// the swing for two: seat board along the limb, ropes up to the limb, swinging across it
const swing = new T.Group(); scene.add(swing);
const pivotLocal = swingLimb.curve.getPointAt(.8), perp = new T.Vector3(-dir0.y, 0, dir0.x);
const ropeLen = pivotLocal.y - .48;
swing.position.set(TX + pivotLocal.x, pivotLocal.y, TZ + pivotLocal.z);
const seatG = new T.Group(); seatG.position.y = -ropeLen; swing.add(seatG);
{
  const board = new T.Mesh(K.worldUV(new T.BoxBufferGeometry(1.5, .05, .34), .6), cedar); board.castShadow = true; board.receiveShadow = true; seatG.add(board);
  const ropeM = K.std(0x7a6544, { roughness: 1 });
  for (const s of [-1, 1]) { const r = new T.Mesh(new T.CylinderBufferGeometry(.012, .012, ropeLen, 6), ropeM); r.position.set(s * .65, ropeLen / 2, 0); r.castShadow = true; seatG.add(r); const knot = new T.Mesh(new T.SphereBufferGeometry(.028, 8, 6), ropeM); knot.position.set(s * .65, .04, 0); seatG.add(knot); }
  const cushion = new T.Mesh(new T.BoxBufferGeometry(1.2, .05, .3), K.std(0x4b6b3c, { roughness: 1 })); cushion.position.y = .05; seatG.add(cushion);
  const swingAlign = Math.atan2(dir0.y, dir0.x);       // seat long axis lies along the limb
  swing.rotation.order = 'YXZ'; swing.rotation.y = -swingAlign;
}
let swAmp = .06, swPhase = 0, swSit = false;
const swW = Math.sqrt(9.8 / ropeLen);
W.onFrame((dt, t) => {
  swPhase += dt * swW; const idle = .035 + P.uWind.value * .06; swAmp += ((swSit ? .22 : idle) - swAmp) * (1 - Math.exp(-(swSit ? .12 : .25) * dt));
  swing.rotation.x = Math.sin(swPhase) * swAmp;      // swing about the limb axis
});
// the swing's own frame: rotation about local x moves the seat across the limb because local z is the limb-perpendicular after the yaw
const seatWorld = new T.Vector3();
W.addInteract({ pos: new T.Vector3(TX + pivotLocal.x, .6, TZ + pivotLocal.z), radius: 2.4, cone: .45, enabled: () => !swSit && Math.hypot(W.player.x - (TX + pivotLocal.x), W.player.z - (TZ + pivotLocal.z)) > 1.35, label: 'Push the swing', use: () => { swAmp = Math.min(.5, swAmp + .22); W.say('The swing sways out from under the limb.', null, 2600); W.discover('swing', 'A swing for two', 'The wooden swing hangs from the lowest limb. It has room for two if they sit close, and the board is worn smooth in two places.'); } });
W.addInteract({ pos: new T.Vector3(TX + pivotLocal.x, .6, TZ + pivotLocal.z), radius: 1.5, cone: .2, enabled: () => !swSit, label: 'Sit on the swing',
  use: () => { swSit = true; W.player.pitch = .0; const yawSwing = Math.atan2(-perp.x, -perp.z);
    W.sit({ pos: () => { seatG.getWorldPosition(seatWorld); return { x: seatWorld.x, y: seatWorld.y + .62, z: seatWorld.z }; }, yawLock: yawSwing, exit: { x: TX + pivotLocal.x - perp.x * 1.8, z: TZ + pivotLocal.z - perp.z * 1.8 }, onExit: () => { swSit = false; },
      roll: t => Math.sin(swPhase) * swAmp * .25 });
    W.player.yaw = yawSwing; swAmp = Math.max(swAmp, .12); W.say('Sit still and the swing does the rest.', null, 3200); } });

// ------------------------------------------------------------------ the curved bench round the trunk
const benchSegs = [];
{
  const R = 1.95, a0 = Math.PI * .75, a1 = Math.PI * 2.35, n = 15;       // open toward the south-east (toward the swing and the south path)
  for (let i = 0; i < n; i++) {
    const a = lerp(a0, a1, i / (n - 1)), cx = TX + Math.cos(a) * R, cz = TZ + Math.sin(a) * R, chord = 2 * R * Math.sin((a1 - a0) / (n - 1) / 2) + .06;
    const g = new T.Group(); g.position.set(cx, 0, cz); g.rotation.y = -a; scene.add(g);      // local z along the tangent
    const seat = box(.52, .06, chord, cedar, 0, .46, 0, g, .5); const back = box(.05, .5, chord, cedar, -.28 * 0 - .27 * 0 + (-.26), .74, 0, g, .5); back.rotation.z = .1;
    box(.06, .46, .08, cedar, 0, .22, chord * .38, g, .5);
    W.addCircle(cx, cz, .28); benchSegs.push({ a, cx, cz });
  }
}
W.addCircle(TX, TZ, 1.1);
W.addInteract({ pos: new T.Vector3(TX, .6, TZ), radius: 3.5, cone: .15, enabled: () => !W.state.sit && Math.hypot(W.player.x - TX, W.player.z - TZ) > 1.6, label: 'Sit on the bench',
  use: () => { const a = Math.atan2(W.player.z - TZ, W.player.x - TX); let ang = a; if (ang < Math.PI * .75 - .3 + 0) ang += Math.PI * 2; ang = clamp(ang, Math.PI * .75 + .1, Math.PI * 2.35 - .1);
    const x = TX + Math.cos(ang) * 1.82, z = TZ + Math.sin(ang) * 1.82, yaw = Math.atan2(-(x - TX), -(z - TZ)) + Math.PI;
    benchSit = { t0: performance.now() }; W.player.yaw = yaw; W.player.pitch = .05;
    W.sit({ pos: t => ({ x, y: 1.1 + Math.sin(t * 1.0) * .004, z }), yawLock: yaw, exit: { x: TX + Math.cos(ang) * 2.6, z: TZ + Math.sin(ang) * 2.6 }, onExit: () => { benchSit = null; } });
    W.say('Under the leaves, the world gets quiet.', null, 3200); } });
let benchSit = null;

// ------------------------------------------------------------------ the tree itself: bark, knothole, whispers
W.addInteract({ pos: new T.Vector3(TX, 1.4, TZ + 1.2), radius: 2.4, cone: .5, enabled: () => Math.hypot(W.player.x - TX, W.player.z - TZ) < 3.0, label: 'Look closer at the bark',
  use: () => { W.discover('bark', 'Names in the bark', 'Six hundred years of students have scratched their initials into the maple, high and low, and the tree has healed over them all. Some of the names are only a hand\'s width from the ground, left by people who were small.'); W.say('Initials, hundreds of them, healed over into the grain.', 'There is a knothole at the height of a hand.'); } });
W.addInteract({ pos: new T.Vector3(TX - .9, 1.0, TZ + .6), radius: 1.5, cone: .4, enabled: () => W.found('bark'), label: 'Reach into the knothole',
  use: () => { W.discover('hollow', 'A note in the hollow', 'Someone has left a folded note in the knothole: "If you can read this, the tree likes you. Leave a button for the jays." The paper is dry, even in the rain.'); W.say('"If you can read this, the tree likes you."', 'The paper stays dry inside the hollow.', 6500); } });
const whispers = ['...ssshh... the tide is coming in early...', '...the new one, the one with the teacup...', '...six hundred rings and not one of them in a hurry...', '...mind the roots, the roots mind you...', '...leave a crumb for the jays...'];
let wi = 0;
W.addInteract({ pos: new T.Vector3(TX + 1.2, 1.5, TZ - .4), radius: 2.0, cone: .3, enabled: () => !W.state.sit && Math.hypot(W.player.x - TX, W.player.z - TZ) < 2.7, label: 'Press your ear to the tree',
  use: () => { W.say(whispers[wi++ % whispers.length], 'The leaves overhead hush like a crowd.', 5200); W.discover('whisper', 'The tree whispers', 'Put your ear to the maple and it talks, very low, in the voice of wind through a great many leaves. It remembers more than it says, and it says it all sideways.'); } });

// ------------------------------------------------------------------ leaves that fall, and the pile you can flop into
const fallN = 160, fallGeo = new T.PlaneBufferGeometry(.34, .34);
const fallMat = (() => { const m = leafMaterial(); return m; })();
{ const rnds = new Float32Array(fallN * 2); for (let i = 0; i < fallN * 2; i++) rnds[i] = rnd(); fallGeo.setAttribute('aRnd', new T.InstancedBufferAttribute(rnds, 2)); }
const falling = new T.InstancedMesh(fallGeo, fallMat, fallN); falling.castShadow = false; falling.frustumCulled = false; scene.add(falling);
const fl = []; for (let i = 0; i < fallN; i++) fl.push({ ph: rnd() * 6.28, t: rnd(), sp: rr(.05, .11), r: rr(.5, 3.6), a: rnd() * 6.28, h0: rr(5, 8.5), tum: rr(.8, 2.4), x0: 0, z0: 0, fresh: true });
const m4f = new T.Matrix4(), qf = new T.Quaternion(), ef = new T.Euler(), vf = new T.Vector3(), sf = new T.Vector3();
let burst = 0;
W.onFrame((dt, t) => {
  const aut = seasonU.value; const active = Math.floor(8 + aut * (fallN - 8) * (.5 + .5 * P.uWind.value / .6)); falling.count = Math.min(fallN, active + (burst > 0 ? 60 : 0));
  burst = Math.max(0, burst - dt);
  for (let i = 0; i < falling.count; i++) { const f = fl[i]; f.t += dt * f.sp * (1 + P.uWind.value * .5);
    if (f.t > 1) { f.t = 0; f.a = rnd() * 6.28; f.r = rr(.5, 3.8); f.h0 = rr(5, 8.5); }
    const k = f.t, y = f.h0 * (1 - k) + .05, ang = f.a + k * 5 * f.tum, drift = P.uWind.value * 2.2 * k;
    vf.set(TX + Math.cos(ang) * f.r * (.5 + .5 * (1 - k)) + drift, Math.max(.05, y), TZ + Math.sin(ang) * f.r * (.5 + .5 * (1 - k)) + drift * .5);
    const flat = k > .96 ? 1 : 0; ef.set(flat ? -Math.PI / 2 : Math.sin(t * 3 * f.tum + f.ph) * 1.1 - 1.0, ang * 1.7, Math.cos(t * 2.4 * f.tum + f.ph) * .9); qf.setFromEuler(ef); sf.setScalar(1); m4f.compose(vf, qf, sf); falling.setMatrixAt(i, m4f); }
  falling.instanceMatrix.needsUpdate = true;
});
// the pile (autumn): deep leaves in the open space south-west of the trunk
const pile = new T.Group(); scene.add(pile);
{
  const N = 900, geo = new T.PlaneBufferGeometry(.3, .3); const rnds = new Float32Array(N * 2); for (let i = 0; i < N * 2; i++) rnds[i] = rnd(); geo.setAttribute('aRnd', new T.InstancedBufferAttribute(rnds, 2));
  const im = new T.InstancedMesh(geo, leafMaterial(), N); im.receiveShadow = true; im.castShadow = true;
  const m4 = new T.Matrix4(), q = new T.Quaternion(), s = new T.Vector3(), v = new T.Vector3();
  for (let i = 0; i < N; i++) { const a = rnd() * 6.28, r = Math.sqrt(rnd()) * 1.9, x = 5.0 + Math.cos(a) * r * 1.15, z = 8.6 + Math.sin(a) * r * .8, h = .02 + (1 - r / 1.9) * .22 * rr(.5, 1.1);
    v.set(x, h, z); q.setFromEuler(new T.Euler(-Math.PI / 2 + rr(-.35, .35), rnd() * 6.28, rr(-.3, .3), 'YXZ')); const f = rr(.7, 1.3); s.set(f, f, f); m4.compose(v, q, s); im.setMatrixAt(i, m4); }
  im.instanceMatrix.needsUpdate = true; pile.add(im);
  W.onFrame(() => { pile.visible = seasonU.value > .55; });
}
W.addInteract({ pos: new T.Vector3(5.0, .4, 8.6), radius: 1.9, cone: .35, enabled: () => seasonU.value > .55 && !W.state.sit, label: 'Flop into the leaves',
  use: () => { W.discover('leaves', 'The leaf pile', 'In autumn the maple drops enough leaves to fall into. They are cold and dry on top and smell of rain underneath. Staying a while is not discouraged.'); burst = 5; W.player.pitch = -.9;
    W.sit({ pos: () => ({ x: 5.0, y: .55, z: 8.6 }), yawLock: 0, exit: { x: 5.0, z: 10.0 } }); W.player.pitch = -1.1; W.say('Crunch.', 'Lie back and watch the leaves come down.', 4200); } });

// ------------------------------------------------------------------ jays: sit still on the bench and one comes to see you
const jayMat = n => K.std(n, { roughness: .8 });
function jay() {
  const g = new T.Group(); const blue = jayMat(0x2447a8), dark = jayMat(0x15161c), cream = jayMat(0xe9e2d0);
  const b = new T.Mesh(new T.SphereBufferGeometry(1, 10, 8), blue); b.scale.set(.07, .07, .14); g.add(b);
  const h = new T.Mesh(new T.SphereBufferGeometry(1, 10, 8), dark); h.scale.set(.055, .055, .06); h.position.set(0, .06, -.12); g.add(h);
  const crest = new T.Mesh(new T.ConeBufferGeometry(.03, .09, 6), dark); crest.position.set(0, .13, -.1); crest.rotation.x = -.5; g.add(crest);
  const beak = new T.Mesh(new T.ConeBufferGeometry(.015, .06, 6), dark); beak.rotation.x = -Math.PI / 2; beak.position.set(0, .05, -.19); g.add(beak);
  const tail = new T.Mesh(new T.BoxBufferGeometry(.05, .01, .16), blue); tail.position.set(0, -.01, .2); tail.rotation.x = .2; g.add(tail);
  for (const s of [-1, 1]) { const w = new T.Mesh(new T.SphereBufferGeometry(1, 8, 6), blue); w.scale.set(.012, .05, .12); w.position.set(s * .07, .01, .02); g.add(w); }
  g.traverse(o => { o.castShadow = true; }); return g;
}
const jayM = jay(); scene.add(jayM); jayM.position.set(TX + 2.8, 4.1, TZ - 1.2);
let jayState = { s: 'perch', t: 0, from: new T.Vector3(), to: new T.Vector3() };
const perch = new T.Vector3(TX + 2.8, 4.1, TZ - 1.2);
const button = new T.Mesh(new T.CylinderBufferGeometry(.022, .022, .008, 14), K.std(0xd6b04a, { roughness: .25, metalness: 1 })); button.visible = false; scene.add(button);
const btnInteract = W.addInteract({ pos: new T.Vector3(), radius: 2.0, cone: .25, enabled: () => button.visible, label: 'Pick up the shiny button',
  use: () => { button.visible = false; W.discover('jay', 'A gift from a jay', 'A Steller\'s jay left a brass button on the bench, which is the highest compliment a jay can pay. It has an anchor on it. Nobody on the staff is missing one.'); } });
let stillT = 0;
W.onFrame((dt, t) => {
  const sitting = !!benchSit; stillT = sitting ? stillT + dt : 0;
  const j = jayState; j.t += dt;
  if (j.s === 'perch') { jayM.position.copy(perch); jayM.position.y += Math.sin(t * 2) * .004; jayM.rotation.y = Math.sin(t * .3) * .8;
    if (stillT > 9 && !W.found('jay')) { j.s = 'fly'; j.t = 0; j.from.copy(perch); const p = W.player; j.to.set(p.x + Math.sin(p.yaw) * -.9, 1.05, p.z + Math.cos(p.yaw) * -.9); } }
  else if (j.s === 'fly') { const k = Math.min(1, j.t / 2.2), e = k * k * (3 - 2 * k); jayM.position.lerpVectors(j.from, j.to, e); jayM.position.y += Math.sin(k * Math.PI) * .9; jayM.lookAt(j.to.x, jayM.position.y, j.to.z); jayM.rotation.y += Math.PI; jayM.rotation.z = Math.sin(t * 30) * .2 * (1 - k); if (k >= 1) { j.s = 'land'; j.t = 0; button.position.copy(j.to).setY(.5); } }
  else if (j.s === 'land') { jayM.position.y = j.to.y + Math.abs(Math.sin(t * 4)) * .03; jayM.rotation.x = Math.sin(t * 6) * .12; if (j.t > 2.6) { button.visible = true; button.rotation.x = Math.PI / 2; btnInteract.pos.copy(button.position).setY(1.0); W.say('A jay has landed.', 'It looks at you with one eye, then the other.'); j.s = 'leave'; j.t = 0; j.from.copy(jayM.position); } }
  else if (j.s === 'leave') { const k = Math.min(1, j.t / 2.4), e = k * k * (3 - 2 * k); jayM.position.lerpVectors(j.from, perch, e); jayM.position.y += Math.sin(k * Math.PI) * .6; if (k >= 1) { j.s = 'rest'; j.t = 0; } }
  else if (j.s === 'rest') { jayM.position.copy(perch); if (j.t > 30) { j.s = 'perch'; stillT = 0; } }
  jayM.visible = true;
});

// ------------------------------------------------------------------ rain shelter feel, sound, and a few puddles
const puddleMat = W.water({ deep: 0x1d2327, alpha: 0, flow: 0, ripple: 1.3, edge: true });
const puddles = [];
for (const [x, z, sx, sz] of [[2.6, 5.0, 1.0, .7], [13.2, 8.2, 1.7, 1.0], [15.6, 3.8, 1.2, .9], [9.2, 9.2, .9, 1.3], [11.8, 4.2, 1.1, .9]]) { const m = new T.Mesh(new T.PlaneBufferGeometry(sx * 2, sz * 2), puddleMat); m.rotation.x = -Math.PI / 2; m.rotation.z = rr(0, 3); m.position.set(x, .075, z); scene.add(m); puddles.push(m); }
W.onFrame(() => { puddleMat.uniforms.uAlpha.value = clamp(cur.wet * 1.1 - .2, 0, .8); for (const p of puddles) p.visible = cur.wet > .12; });
let rustle = null;
W.onAudioStart = (ctx, master) => {
  const len = ctx.sampleRate * 3, buf = ctx.createBuffer(1, len, ctx.sampleRate), d = buf.getChannelData(0); for (let i = 0; i < len; i++) d[i] = Math.random() * 2 - 1;
  const s = ctx.createBufferSource(); s.buffer = buf; s.loop = true; const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = 2600; f.Q.value = .5; const g = ctx.createGain(); g.gain.value = 0; s.connect(f); f.connect(g); g.connect(master); s.start(); rustle = { g, f };
};
W.onFrame((dt, t) => {
  if (rustle && W.audio.ctx) { const d = Math.hypot(W.player.x - TX, W.player.z - TZ), near = clamp(1 - d / 7, 0, 1); const lvl = (P.uWind.value * .6 + .06 * (.5 + .5 * Math.sin(t * .6))) * (.35 + near * .9) * (W.state.sound ? 1 : 0); rustle.g.gain.setTargetAtTime(lvl * .09, W.audio.ctx.currentTime, .25); rustle.f.frequency.setTargetAtTime(1800 + 1200 * (.5 + .5 * Math.sin(t * .35)), W.audio.ctx.currentTime, .4); }
  const under = Math.hypot(W.player.x - TX, W.player.z - TZ) < 4.0; W.setAudioWalls(under ? 'thick' : 'thin');
});

// ------------------------------------------------------------------ dressing: ferns along the walls, a bush or two, the forest beyond, mist, fireflies
{ const spots = []; for (let i = 0; i < 22; i++) spots.push({ x: rr(13, 17.4), z: rr(.8, 4.2), s: rr(.9, 1.5) });
  for (let i = 0; i < 12; i++) spots.push({ x: rr(.6, 3.2), z: rr(.7, 2.6), s: rr(.8, 1.3) }); for (let i = 0; i < 12; i++) spots.push({ x: rr(.7, 4), z: rr(9.6, 10.6), s: rr(.8, 1.2) }); for (let i = 0; i < 14; i++) spots.push({ x: rr(11, 17.4), z: rr(9.6, 10.6), s: rr(.8, 1.2) });
  for (let i = 0; i < 10; i++) { const a = rnd() * 6.28, r = rr(1.3, 3.8); spots.push({ x: TX + Math.cos(a) * r, z: TZ + Math.sin(a) * r, s: rr(.7, 1.1) }); }
  P.ferns(scene, spots, { per: 10, scale: 1.0 }); }
P.treeline(scene, 9, 5.5, 120, 46, 0x0d1713, 0); P.treeline(scene, 9, 5.5, 85, 34, 0x14211b, 1.7); P.treeline(scene, 9, 5.5, 58, 24, 0x1b2c23, 3.1);
P.mist(W, scene, 1, 1, 17, 10);
P.motes(W, scene, 1, .5, 1, 17, 4, 10, 70, 0xf4e6a0);
// lamplit swing: a lantern on a chain from the swing limb
P.lantern(W, scene, TX + swingLimb.curve.getPointAt(.52).x, 3.0, TZ + swingLimb.curve.getPointAt(.52).z, { chain: .5, power: 40, light: true });
W.addArea(.35, .35, 17.65, 10.65);

// ------------------------------------------------------------------ season control
function setSeason(s) { W.state.season = s; seasonTarget = s === 'autumn' ? 1 : 0; btnSeason.textContent = s === 'autumn' ? 'autumn' : 'summer'; W.say(s === 'autumn' ? 'The maple turns gold, a few leaves at a time.' : 'Summer: the maple is a green roof.', null, 3600); }
let seasonTarget = seasonU.value;
const btnSeason = W.addCtl(W.state.season === 'autumn' ? 'autumn' : 'summer', () => setSeason(W.state.season === 'autumn' ? 'summer' : 'autumn'), 'season');
W.onFrame((dt) => { seasonU.value += (seasonTarget - seasonU.value) * (1 - Math.exp(-.55 * dt)); });
W.addCtl('reset journal', () => { W.forgetAll(); W.say('The journal is blank again.'); });
W.onEnter = () => { W.say('The Tree Court', 'Inside the west wing', 4200); };
W.start();
})();
