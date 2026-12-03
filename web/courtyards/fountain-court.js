// The Fountain Court (design bible section 6, blueprint "fount"): a 14 x 14 m square court ringed by the cloister arcade.
// x runs east, z runs south, y up. The fountain stands at (7, 7). The Entrance Hall arch is in the west wall (x = 0).
(function () {
'use strict';
const K = CourtKit, T = K.T, P = K.props, rnd = K.rnd, rr = K.rr, clamp = K.clamp, lerp = K.lerp;
if (!window.THREE) { document.body.innerHTML = '<p style="color:#ffb4a8;font:16px Georgia;padding:20px">The 3D library did not load. Check your connection and reload.</p>'; return; }

const W = K.create({
  id: 'fountain', title: 'The Fountain Court', aria: 'The Fountain Court: a cloister arcade around a bronze heron fountain',
  intro: ['East of the Entrance Hall, a square of flagstones and moss ringed by a cloister of basalt columns and cedar beams. A bronze heron has stood in the middle of the fountain for longer than anyone has kept count.',
          'Four old students keep an eye on the court. They never seem to stand quite the way you left them.'],
  enter: 'Step outside',
  start: K.query.get('from') === 'tree-court' ? { x: 8.25, z: 12.7, yaw: 0, pitch: .04 } : { x: 1.5, z: 5.75, yaw: -1.35, pitch: -.04 }, center: [7, 7], shadow: { size: 15, far: 70 },
  time: 'golden', rain: 'off',
  ringShelter: { outer: [0, 0, 14, 14], inner: [2.1, 2.1, 11.9, 11.9], h: 5.0 },
  sound: { roof: 'none', windows: 0, fire: 'none', walls: 'thin', sea: .28 }
});
if (!W) return;
const scene = W.scene, cur = W.cur;
P.tick(W);

// ------------------------------------------------------------------ materials
const stoneWall = K.pbr('castle_wall_slates', { color: 0xd8d2c8, normal: 1.1, desat: .55 });
const rustic = K.pbr('rustic_stone_wall', { color: 0xc8c2b8, normal: 1, desat: .5 });
const basalt = K.pbr('basalt_wall', { color: 0xffffff, normal: 1.2, rough: 1, env: 1, desat: .6 });
const flags = K.pbr('flagstone_floor', { color: 0xffffff, normal: 1.1, desat: .5 }); flags.color.setRGB(1.5, 1.45, 1.35); flags.userData.baseColor.copy(flags.color); basalt.color.setRGB(1.35, 1.35, 1.4); basalt.userData.baseColor.copy(basalt.color);
const cedar = K.pbr('cedar_rafter', { color: 0xc9b9a4, normal: .9, desat: .72 });
const slate = K.pbr('roof_slates_02', { color: 0xa5a8ae, normal: 1.2 });
const oak = K.pbr('rough_pine_door', { color: 0x8a6a4a, normal: 1 });
const timber = K.pbr('dark_wood', { color: 0x9a7a5a, normal: .9 });
const wall = (w, h, d, mat, x, y, z) => { const g = K.worldUV(new T.BoxBufferGeometry(w, h, d), 2.4); const m = new T.Mesh(g, mat); m.position.set(x, y, z); m.castShadow = m.receiveShadow = true; scene.add(m); return m; };
const box = (w, h, d, mat, x, y, z, parent, tile) => { const g = K.worldUV(new T.BoxBufferGeometry(w, h, d), tile || 1.2); const m = new T.Mesh(g, mat); m.position.set(x, y, z); m.castShadow = m.receiveShadow = true; (parent || scene).add(m); return m; };

// ------------------------------------------------------------------ ground
{
  const g = K.worldUV(new T.PlaneBufferGeometry(15, 15), 2.0); g.rotateX(-Math.PI / 2); // after rotateX normals face up; recompute UVs
  const geo = new T.PlaneBufferGeometry(15, 15); geo.rotateX(-Math.PI / 2); K.worldUV(geo, 2.2);
  const m = new T.Mesh(geo, flags); m.position.set(7, 0, 7); m.receiveShadow = true; scene.add(m);
  // wide grass surround outside the walls so the sky does not meet a void
  const out = new T.Mesh(new T.PlaneBufferGeometry(400, 400), K.std(0x2a3a26, { roughness: 1, wet: true })); out.rotation.x = -Math.PI / 2; out.position.set(7, -.05, 7); out.receiveShadow = true; scene.add(out);
}
// moss and tufts along joints, around the plinths and corners
for (let i = 0; i < 26; i++) P.mossDecal(scene, rr(1, 13), rr(1, 13), rr(1.4, 3.2), rr(1.2, 2.6), .008 + i * .0002, rr(.4, .9));
{ const spots = []; for (let i = 0; i < 90; i++) { const edge = rnd() < .5; spots.push({ x: edge ? (rnd() < .5 ? rr(.2, 1.8) : rr(12.2, 13.8)) : rr(.3, 13.7), z: edge ? rr(.3, 13.7) : (rnd() < .5 ? rr(.2, 1.8) : rr(12.2, 13.8)) }); }
  for (let i = 0; i < 60; i++) { const a = rnd() * 6.28, r = rr(2.0, 2.4); spots.push({ x: 7 + Math.cos(a) * r, z: 7 + Math.sin(a) * r }); }
  P.tufts(scene, spots); }

// ------------------------------------------------------------------ outer walls, with roofs, windows and ivy
const WH = { N: 10.2, W: 7.4, S: 5.9, E: 5.9 };
wall(15.4, WH.N, .7, stoneWall, 7, WH.N / 2, -.35);
wall(.7, WH.W, 14, stoneWall, -.35, WH.W / 2, 7);
wall(15.4, WH.S, .7, stoneWall, 7, WH.S / 2, 14.35);
wall(.7, WH.E, 14, stoneWall, 14.35, WH.E / 2, 7);
// the east wall also acts as the garden wall: a thin cap and the moonlit door's frame are added below
// cornice and roofs above the walls (so the skyline reads as a castle, not a fence)
function roofAbove(x0, z0, x1, z1, y, dirX, dirZ, rise) {
  const len = Math.hypot(x1 - x0, z1 - z0), ang = Math.atan2(rise, 3.4);
  const g = K.worldUV(new T.BoxBufferGeometry(dirX ? 3.8 : len + .6, .16, dirX ? len + .6 : 3.8), 1.4);
  const m = new T.Mesh(g, slate); m.position.set((x0 + x1) / 2 + dirX * 1.7, y + rise / 2, (z0 + z1) / 2 + dirZ * 1.7);
  if (dirZ) m.rotation.x = -dirZ * ang; if (dirX) m.rotation.z = dirX * ang; m.castShadow = true; scene.add(m);
  const cor = new T.Mesh(K.worldUV(new T.BoxBufferGeometry(dirX ? .4 : len + .8, .22, dirX ? len + .8 : .4), 1.2), stoneWall); cor.position.set((x0 + x1) / 2 - dirX * .0, y - .05, (z0 + z1) / 2 - dirZ * .0); cor.castShadow = true; scene.add(cor);
}
roofAbove(0, -.6, 14, -.6, WH.N, 0, -1, 3.2); roofAbove(-.6, 0, -.6, 14, WH.W, -1, 0, 2.6);
roofAbove(0, 14.6, 14, 14.6, WH.S, 0, 1, 1.4); roofAbove(14.6, 0, 14.6, 14, WH.E, 1, 0, 1.4);
// chimneys on the north range
for (const x of [3, 9.5]) box(.9, 3.2, .9, stoneWall, x, WH.N + 2.4, -2.2);

// windows (headmaster side, north range) and the hall side
for (const x of [2.2, 5.1, 8.9]) P.window(W, scene, x, 8.1, .02, 'S', 1.0, 1.7, { stone: stoneWall, on: true });
for (const x of [2.2, 5.1, 8.9]) P.window(W, scene, x, 5.55 + 4.9 * 0, .02, 'S', 0.01, .01, { on: false, cols: 1, rows: 1 });
for (const z of [2.6, 11.4]) P.window(W, scene, .02, 6.2, z, 'E', .9, 1.5, { stone: stoneWall, on: rnd() < .7 || z > 10 });
// the Headmaster's octagonal bay, high on the north wall, looking down on the court
{
  const bay = new T.Group(); bay.position.set(11.6, 7.7, -.02);
  const frame = K.std(0x2e2118, { roughness: .8 });
  const panes = new T.MeshStandardMaterial({ color: 0x151c26, emissive: new T.Color(0xffb866), emissiveIntensity: 0, roughness: .15, envMapIntensity: 1.4 });
  const seg = [[-.9, .0, .55, .6], [-.45, .55, 1.0, .4], [.45, .55, 1.0, -.4], [.9, .0, .55, -.6]];
  // five-sided bay: front plus two angled sides each side
  for (const [px, pz, w, ry] of [[0, .95, 1.0, 0], [-.85, .6, .85, .8], [.85, .6, .85, -.8], [-1.1, -.05, .4, 1.57], [1.1, -.05, .4, -1.57]]) {
    const pane = new T.Mesh(new T.PlaneBufferGeometry(w, 1.8), panes); pane.position.set(px, 0, pz); pane.rotation.y = ry; pane.position.z = pz; bay.add(pane);
    const mull = new T.Mesh(new T.BoxBufferGeometry(.03, 1.8, .05), frame); mull.position.set(px, 0, pz + .02); mull.rotation.y = ry; bay.add(mull);
    const rail = new T.Mesh(new T.BoxBufferGeometry(w, .03, .05), frame); rail.position.set(px, .1, pz + .02); rail.rotation.y = ry; bay.add(rail);
  }
  const sill = new T.Mesh(new T.BoxBufferGeometry(2.8, .2, 2.0), stoneWall); sill.position.set(0, -1.0, .55); sill.castShadow = true; bay.add(sill);
  const hood = new T.Mesh(new T.ConeBufferGeometry(1.7, .9, 5), slate); hood.position.set(0, 1.35, .55); hood.rotation.y = .3; hood.castShadow = true; bay.add(hood);
  scene.add(bay); W.onFrame(() => { panes.emissiveIntensity = .04 + W.cur.lamp * 2.0; });
}
// ivy over the north and east walls, drifting down from the roofline
P.ivy(scene, 4.5, .0, 'S', 5, 5.3, 9.6, 520); P.ivy(scene, 12.5, .0, 'S', 3, 5.3, 9.0, 260);
P.ivy(scene, .0, 11, 'E', 5, 5.3, 7.2, 220); P.ivy(scene, 14, 3, 'W', 5, 3.5, 5.7, 200); P.ivy(scene, 14, 11.5, 'W', 4, 3.0, 5.7, 200);

// ------------------------------------------------------------------ the cloister arcade
const cols = [], colPos = [];
for (let i = 0; i <= 4; i++) { const p = 2 + i * 2.5; colPos.push([p, 2], [p, 12]); if (i > 0 && i < 4) colPos.push([2, p], [12, p]); }
function column(x, z) {
  const g = new T.Group(); g.position.set(x, 0, z);
  const shaft = new T.Mesh(K.worldUV(new T.CylinderBufferGeometry(.17, .2, 3.15, 18), 2.2), basalt); shaft.position.y = .35 + 1.575; shaft.castShadow = shaft.receiveShadow = true; g.add(shaft);
  const plinth = new T.Mesh(K.worldUV(new T.BoxBufferGeometry(.5, .35, .5), 2.2), basalt); plinth.position.y = .175; plinth.castShadow = plinth.receiveShadow = true; g.add(plinth);
  const cap = new T.Mesh(K.worldUV(new T.CylinderBufferGeometry(.29, .18, .26, 18), 2.2), basalt); cap.position.y = 3.62; cap.castShadow = true; g.add(cap);
  const aba = new T.Mesh(K.worldUV(new T.BoxBufferGeometry(.58, .14, .58), 2.2), basalt); aba.position.y = 3.82; aba.castShadow = true; g.add(aba);
  scene.add(g); W.addCircle(x, z, .24);
}
colPos.forEach(([x, z]) => column(x, z));
// architrave beams along the column lines
for (const z of [2, 12]) box(14.4, .3, .3, cedar, 7, 3.97, z, null, .8);
for (const x of [2, 12]) box(.3, .3, 10.2, cedar, x, 3.97, 7, null, .8);
// lean-to roofs: slate above, tongue-and-groove cedar below, rafters between
function arcadeRoof(side) {
  const run = 2.3, rise = 1.25, ang = Math.atan2(rise, run), len = Math.hypot(run, rise) + .5;
  const horiz = side === 'N' || side === 'S', span = horiz ? 14.8 : 10.2;
  const grp = new T.Group();
  const top = new T.Mesh(K.worldUV(new T.BoxBufferGeometry(span, .13, len), 1.5), slate); top.position.y = .08; top.castShadow = top.receiveShadow = true; grp.add(top);
  const under = new T.Mesh(K.worldUV(new T.BoxBufferGeometry(span, .05, len - .1), .8), cedar); under.position.y = -.02; under.receiveShadow = true; grp.add(under);
  const n = Math.round(span / 1.25);
  for (let i = 0; i <= n; i++) { const r = new T.Mesh(K.worldUV(new T.BoxBufferGeometry(.1, .17, len - .05), .8), cedar); r.position.set(-span / 2 + span * i / n, -.1, 0); r.castShadow = true; grp.add(r); }
  // gutter along the court edge
  const gut = new T.Mesh(new T.CylinderBufferGeometry(.05, .05, span, 8, 1, true, 0, Math.PI), K.std(0x3a3a38, { roughness: .5, metalness: .7 })); gut.rotation.z = Math.PI / 2; gut.rotation.x = Math.PI; gut.position.set(0, .0, len / 2 - .02); grp.add(gut);
  const wrap = new T.Group(); wrap.add(grp); grp.rotation.x = -ang;           // slope up toward -z in local space
  const midY = 3.9 + rise / 2 + .06;
  if (side === 'N') { wrap.position.set(7, midY, 1.15 - .0); wrap.rotation.y = 0; }
  else if (side === 'S') { wrap.position.set(7, midY, 12.85); wrap.rotation.y = Math.PI; }
  else if (side === 'W') { wrap.position.set(1.15, midY, 7); wrap.rotation.y = Math.PI / 2; }
  else { wrap.position.set(12.85, midY, 7); wrap.rotation.y = -Math.PI / 2; }
  // local -z should point toward the outer wall: wrap.rotation.y=0 on N means -z (north, the wall). ok
  scene.add(wrap);
}
arcadeRoof('N'); arcadeRoof('S'); arcadeRoof('W'); arcadeRoof('E');
// the two column lines also carry small hanging lanterns on iron brackets; the rest are on the outer walls
const lanternSpots = [[4.5, 3.3, 2.18], [9.5, 3.3, 2.18], [4.5, 3.3, 11.82], [9.5, 3.3, 11.82], [2.18, 3.3, 4.5], [11.82, 3.3, 9.5]];
lanternSpots.forEach(([x, y, z], i) => P.lantern(W, scene, x, y, z, { chain: .32, power: 46, light: true }));
for (const [x, z] of [[1.6, .25], [12.4, .25], [.25, 12.4], [13.7, 2.0]]) P.lantern(W, scene, x, 2.7, z, { power: 30, light: false });
// doors: the Entrance Hall's arch and an oak double door
{
  const arch = new T.Group(); arch.position.set(0, 0, 7);
  const jamb = K.std(0x7d776d, { roughness: .95 });
  for (const s of [-1, 1]) { const j = new T.Mesh(K.worldUV(new T.BoxBufferGeometry(.5, 2.7, .42), 1), basalt); j.position.set(.2, 1.35, s * 1.15); j.castShadow = true; arch.add(j); }
  const top = new T.Mesh(new T.TorusBufferGeometry(1.0, .22, 8, 24, Math.PI), basalt); top.rotation.y = Math.PI / 2; top.rotation.z = 0; top.position.set(.2, 2.55, 0); arch.add(top);
  const doorGeo = K.worldUV(new T.BoxBufferGeometry(.12, 2.45, 2.0), 1.2); const door = new T.Mesh(doorGeo, oak); door.position.set(.12, 1.25, 0); door.castShadow = true; arch.add(door);
  const lunette = new T.Mesh(new T.CircleBufferGeometry(1.0, 24, 0, Math.PI), oak); lunette.rotation.y = Math.PI / 2; lunette.position.set(.17, 2.5, 0); arch.add(lunette);
  const ironM = K.std(0x1c1a18, { roughness: .45, metalness: .85 });
  for (const y of [.5, 1.2, 1.9]) { const hnge = new T.Mesh(new T.BoxBufferGeometry(.03, .08, 1.9), ironM); hnge.position.set(.2, y, 0); arch.add(hnge); }
  const ring = new T.Mesh(new T.TorusBufferGeometry(.09, .016, 8, 18), ironM); ring.rotation.y = Math.PI / 2; ring.position.set(.21, 1.15, .11); arch.add(ring);
  scene.add(arch);
}
// the arch through to the Tree Court, in the south wall between two columns
P.arch(W, scene, 8.25, 13.98, 0, basalt, 'tree');
W.addInteract({ pos: new T.Vector3(8.25, 1.3, 13.6), radius: 2.0, cone: .4, label: 'Walk through the arch to the Tree Court', use: () => window.Wrenhaven && Wrenhaven.polish ? Wrenhaven.polish.go('../tree-court/index.html?from=fountain', 'The arch is choked with ivy tonight. The Tree Court will have to wait.') : W.say('The arch is choked with ivy tonight.', 'The Tree Court will have to wait.') });
// benches under the west and east walks (Elenwe's cushions come out when the weather is kind)
const cushions = [];
function bench(cx, cz, along, depth, facingYaw) {
  const g = new T.Group(); g.position.set(cx, 0, cz); g.rotation.y = facingYaw;
  const L = along; const seat = box(.52, .06, L, cedar, 0, .45, 0, g, .5); const back = box(.05, .45, L, cedar, -.26, .72, 0, g, .5); back.rotation.z = -.12;
  for (const s of [-1, 1]) { box(.05, .45, .45, cedar, 0, .22, s * (L / 2 - .12), g, .5); }
  box(.04, .04, L - .1, cedar, .0, .2, 0, g, .5);
  const cushion = new T.Mesh(new T.BoxBufferGeometry(.46, .09, 1.0), K.std(0x4b6b3c, { roughness: 1 }));
  for (const s of [-1, 1]) { const c = cushion.clone(); c.position.set(.02, .53, s * .62); c.castShadow = true; g.add(c); cushions.push(c); }
  scene.add(g); return g;
}
bench(.62, 4.75, 2.5, .5, Math.PI / 2 * 0 + 0); W.addRect(.3, 3.4, .95, 6.1);
bench(13.38, 9.25, 2.5, .5, Math.PI); W.addRect(13.05, 7.95, 13.7, 10.55);
W.onFrame(() => { const kind = (W.state.time === 'day' || W.state.time === 'golden' || W.state.time === 'dawn') && cur.rain < .5; for (const c of cushions) c.visible = kind; });

// ------------------------------------------------------------------ the fountain
const FX = 7, FZ = 7;
const fgrp = new T.Group(); fgrp.position.set(FX, 0, FZ); scene.add(fgrp);
const lathe = (pts, mat, seg) => { const g = new T.LatheBufferGeometry(pts.map(p => new T.Vector2(p[0], p[1])), seg || 56); K.worldUV(g, 2.4); const m = new T.Mesh(g, mat); m.castShadow = m.receiveShadow = true; fgrp.add(m); return m; };
// lower basin (hollow bowl, thick rim) with a moulded foot
lathe([[0, .0], [1.75, .0], [1.84, .06], [1.84, .18], [1.78, .24], [1.80, .55], [1.86, .62], [1.86, .70], [1.66, .70], [1.62, .64], [1.55, .5], [1.5, .22], [0, .22]], basalt);
// stem and mid bowl
lathe([[0, .22], [.45, .22], [.4, .36], [.3, .5], [.26, .7], [.3, 1.05], [.34, 1.3], [.5, 1.34], [.9, 1.4], [1.02, 1.5], [1.02, 1.56], [.88, 1.56], [.82, 1.5], [.5, 1.46], [0, 1.46]], basalt, 48);
// small stem and top bowl
lathe([[0, 1.46], [.22, 1.5], [.14, 1.7], [.13, 2.0], [.2, 2.08], [.4, 2.12], [.55, 2.2], [.58, 2.28], [.5, 2.28], [.44, 2.22], [.3, 2.18], [0, 2.18]], basalt, 36);
// pedestal for the heron
{ const ped = new T.Mesh(K.worldUV(new T.CylinderBufferGeometry(.2, .28, .22, 12), .8), basalt); ped.position.y = 2.3; ped.castShadow = true; fgrp.add(ped); }
// water surfaces
const waterLow = W.water({ deep: 0x16312f, glowCol: 0x59e6d8, alpha: .86, flow: .02 });
const waterMid = W.water({ deep: 0x19393a, glowCol: 0x59e6d8, alpha: .86, flow: .03 });
const waterTop = W.water({ deep: 0x1a3d3c, glowCol: 0x59e6d8, alpha: .86, flow: .03 });
const wl = new T.Mesh(new T.CircleBufferGeometry(1.58, 56), waterLow); wl.rotation.x = -Math.PI / 2; wl.position.y = .5; fgrp.add(wl);
const wm = new T.Mesh(new T.CircleBufferGeometry(.86, 40), waterMid); wm.rotation.x = -Math.PI / 2; wm.position.y = 1.53; fgrp.add(wm);
const wt = new T.Mesh(new T.CircleBufferGeometry(.47, 32), waterTop); wt.rotation.x = -Math.PI / 2; wt.position.y = 2.26; fgrp.add(wt);
[waterLow, waterMid, waterTop].forEach(m => { m.uniforms.uSrcN.value = 4; });
{ const sl = waterLow.uniforms.uSrc.value; for (let i = 0; i < 3; i++) { const a = i / 3 * 6.283 + .4; sl[i].set(FX + Math.cos(a) * 1.02, FZ + Math.sin(a) * 1.02, .9); } sl[3].set(0, 0, 0);
  const sm = waterMid.uniforms.uSrc.value; for (let i = 0; i < 2; i++) { const a = i * 3.14 + .7; sm[i].set(FX + Math.cos(a) * .52, FZ + Math.sin(a) * .52, .8); } sm[2].set(0, 0, 0); sm[3].set(0, 0, 0);
  waterTop.uniforms.uSrc.value[0].set(FX - .3, FZ, 1.0); waterTop.uniforms.uSrcN.value = 1; }
// falling sheets of water from rim to rim
const sheetMat = new T.ShaderMaterial({ transparent: true, depthWrite: false, side: T.DoubleSide, uniforms: { uT: { value: 0 }, uCol: { value: new T.Vector3(.8, .9, 1) }, uAmt: { value: 1 } },
  vertexShader: 'varying vec2 vUv; void main(){ vUv = uv; gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.); }',
  fragmentShader: `varying vec2 vUv; uniform float uT, uAmt; uniform vec3 uCol; ${'' + `float h(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y);} float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}`}
    void main(){ float s = n(vec2(vUv.x*52., vUv.y*3.2 + uT*3.4)); float s2 = n(vec2(vUv.x*130.+9., vUv.y*7. + uT*5.));
      float a = (.18 + .5*s*s2*1.6) * smoothstep(0.,.08,1.-vUv.y) * smoothstep(0.,.14,vUv.y); gl_FragColor = vec4(uCol, a*uAmt*.75); }` });
function sheet(rTop, rBot, yTop, yBot) { const m = new T.Mesh(new T.CylinderBufferGeometry(rTop, rBot, yTop - yBot, 56, 1, true), sheetMat); m.position.y = (yTop + yBot) / 2; fgrp.add(m); return m; }
sheet(.56, .62, 2.2, 1.55); sheet(1.0, 1.06, 1.48, .5);
// lamp under the water for the night glow
const glowLight = new T.PointLight(0x58e0d0, 0, 9, 2); glowLight.position.set(0, 1.0, 0); fgrp.add(glowLight);
// droplets: a stream from the heron's beak and splash sprays where the sheets land
function droplets(origin, count, life, vel, spread, o) {
  o = o || {};
  const g = new T.BufferGeometry(), pos = new Float32Array(count * 3), v = new Float32Array(count * 3), ph = new Float32Array(count);
  for (let i = 0; i < count; i++) { const vv = vel(i); v[i * 3] = vv[0]; v[i * 3 + 1] = vv[1]; v[i * 3 + 2] = vv[2]; ph[i] = rnd(); const o2 = o.pos ? o.pos(i) : [0, 0, 0]; pos[i * 3] = o2[0]; pos[i * 3 + 1] = o2[1]; pos[i * 3 + 2] = o2[2]; }
  g.setAttribute('position', new T.BufferAttribute(pos, 3)); g.setAttribute('aV', new T.BufferAttribute(v, 3)); g.setAttribute('aPh', new T.BufferAttribute(ph, 1));
  const m = new T.ShaderMaterial({ transparent: true, depthWrite: false, uniforms: { uT: { value: 0 }, uLife: { value: life }, uSize: { value: o.size || 5 }, uScale: { value: 500 }, uCol: { value: new T.Vector3(.85, .93, 1) }, uFloor: { value: o.floor != null ? o.floor : -9 }, uAmt: { value: 1 } },
    vertexShader: `attribute vec3 aV; attribute float aPh; uniform float uT, uLife, uSize, uScale, uFloor; varying float vA;
      void main(){ float t = fract(uT/uLife + aPh)*uLife; vec3 p = position + aV*t + vec3(0.,-4.9*t*t,0.); vA = 1. - smoothstep(.65,1.,t/uLife);
        if (p.y < uFloor) vA = 0.; vec4 mv = modelViewMatrix*vec4(p,1.); gl_Position = projectionMatrix*mv; gl_PointSize = uSize*uScale/ max(-mv.z,.2) * .01; }`,
    fragmentShader: `uniform vec3 uCol; uniform float uAmt; varying float vA; void main(){ float d = length(gl_PointCoord-.5)*2.; float a = smoothstep(1.,.2,d)*vA*uAmt; gl_FragColor = vec4(uCol, a*.8); }` });
  const pts = new T.Points(g, m); pts.position.copy(origin); pts.frustumCulled = false; fgrp.add(pts); return pts;
}
const streamO = new T.Vector3(-.66, 3.7, 0);   // beak tip; heron faces -x (toward the hall)
const stream = droplets(streamO, 140, .62, () => [-.1 - rnd() * .1, .12 + rnd() * .05, (rnd() - .5) * .02], 0, { size: 4.2, floor: 2.28 });
const spray1 = droplets(new T.Vector3(0, 0, 0), 140, .5, i => { const a = rnd() * 6.283, s = rr(.3, .85); return [Math.cos(a) * .12, s * 1.4, Math.sin(a) * .12]; }, 0, { size: 3.6, floor: .5,
  pos: i => { const a = rnd() * 6.283; return [Math.cos(a) * 1.0, .52, Math.sin(a) * 1.0]; } });
const spray2 = droplets(new T.Vector3(0, 0, 0), 70, .45, () => [(rnd() - .5) * .3, rr(.8, 1.5), (rnd() - .5) * .3], 0, { size: 3, floor: 1.5,
  pos: () => { const a = rnd() * 6.283; return [Math.cos(a) * .55, 1.54, Math.sin(a) * .55]; } });
// the droplets sit in the fountain's frame, so their uniforms update here
W.onFrame((dt, t) => { sheetMat.uniforms.uT.value = t; const L = W.cur.hor; sheetMat.uniforms.uCol.value.set(.7 + L[0] * .3, .8 + L[1] * .2, .9 + L[2] * .1);
  for (const p of [stream, spray1, spray2]) { p.material.uniforms.uT.value = t; p.material.uniforms.uScale.value = innerHeight; p.material.uniforms.uCol.value.copy(sheetMat.uniforms.uCol.value); }
  const glow = clamp((W.cur.lamp - .3) * 1.5, 0, 1); for (const m of [waterLow, waterMid, waterTop]) m.uniforms.uGlow.value = glow * .55;
  glowLight.intensity = glow * 18; glowLight.visible = glow > .02; });
W.addCircle(FX, FZ, 1.98);

// the bronze heron, green with verdigris
const verd = (function () {
  const map = K.canvasTex(512, 512, (g, w, h) => {
    g.fillStyle = '#6a4a26'; g.fillRect(0, 0, w, h);
    for (let i = 0; i < 520; i++) { const px = rnd() * w, py = rnd() * h, r = rr(6, 46), gr = g.createRadialGradient(px, py, 0, px, py, r);
      const gv = rnd() < .5; gr.addColorStop(0, gv ? `rgba(70,140,118,${rr(.2, .55)})` : `rgba(130,95,50,${rr(.15, .4)})`); gr.addColorStop(1, 'rgba(70,140,118,0)'); g.fillStyle = gr; g.beginPath(); g.arc(px, py, r, 0, 7); g.fill(); }
    for (let i = 0; i < 40; i++) { const x = rnd() * w; g.strokeStyle = `rgba(90,170,140,${rr(.1, .35)})`; g.lineWidth = rr(1, 4); g.beginPath(); g.moveTo(x, rnd() * h * .4); g.lineTo(x + rr(-6, 6), h * rr(.5, 1)); g.stroke(); }
  }, { repeat: [1, 1] });
  return new T.MeshStandardMaterial({ map, color: 0xffffff, roughness: .52, metalness: .72, envMapIntensity: 1.3 });
})();
const heron = new T.Group(); heron.position.set(FX + .2, 2.4, FZ); heron.scale.setScalar(1.3); fgrp.parent.add(heron);
{
  const part = (geo, x, y, z, sx, sy, sz) => { const m = new T.Mesh(geo, verd); m.position.set(x, y, z); if (sx) m.scale.set(sx, sy, sz); m.castShadow = true; heron.add(m); return m; };
  for (const s of [-1, 1]) { part(new T.CylinderBufferGeometry(.02, .026, .72, 7), s * .07, .36, .03); part(new T.SphereBufferGeometry(.032, 8, 6), s * .07, .44, .03);
    for (const a of [-.5, 0, .5]) { const toe = part(new T.CylinderBufferGeometry(.008, .01, .12, 4), s * .07 + Math.sin(a) * .05, .012, .03 - Math.cos(a) * .05); toe.rotation.x = Math.PI / 2; toe.rotation.z = -a; } }
  part(new T.SphereBufferGeometry(1, 24, 18), 0, .86, .03, .14, .13, .32).rotation.x = -.28;                       // body
  part(new T.SphereBufferGeometry(1, 14, 10), 0, .76, .34, .06, .04, .2).rotation.x = .5;                       // tail
  for (const s of [-1, 1]) { const wing = part(new T.SphereBufferGeometry(1, 16, 12), s * .14, .88, .08, .04, .12, .3); wing.rotation.z = s * -.1; wing.rotation.x = -.3; }
  const neckC = new T.CatmullRomCurve3([new T.Vector3(0, .92, -.14), new T.Vector3(0, 1.02, -.25), new T.Vector3(0, 1.2, -.18), new T.Vector3(0, 1.4, -.2), new T.Vector3(0, 1.56, -.26), new T.Vector3(0, 1.64, -.3)]);
  part(new T.TubeBufferGeometry(neckC, 28, .042, 10, false), 0, 0, 0);
  part(new T.SphereBufferGeometry(1, 14, 10), 0, 1.66, -.32, .06, .06, .1);                                       // head
  const beak = part(new T.ConeBufferGeometry(.026, .34, 8), 0, 1.62, -.5); beak.rotation.x = -Math.PI / 2 - .2;
  const crest = part(new T.ConeBufferGeometry(.012, .28, 5), 0, 1.72, -.22); crest.rotation.x = 1.15;
  heron.rotation.y = Math.PI / 2;
}
streamO.set(.2 - .62 * 1.3, 2.4 + 1.58 * 1.3, 0); stream.position.copy(streamO);

// ------------------------------------------------------------------ puddles (appear when it rains)
const puddleMat = W.water({ deep: 0x1d2327, alpha: .0, flow: .0, ripple: 1.3, edge: true, scale: 1 });
const puddles = [];
for (const [x, z, sx, sz] of [[4.2, 8.6, 1.6, 1.1], [9.6, 5.2, 1.9, 1.3], [7, 10.4, 2.2, 1.0], [3, 4.2, 1.0, 1.0], [11.2, 8.8, 1.3, 1.0], [1.0, 9.8, .8, 1.0], [5.6, 3.3, 1.4, .9], [7.4, 1.0, 1.5, .8]]) {
  const m = new T.Mesh(new T.PlaneBufferGeometry(sx * 2, sz * 2), puddleMat); m.rotation.x = -Math.PI / 2; m.rotation.z = rr(0, 3); m.position.set(x, .022, z); scene.add(m); puddles.push(m); }
W.onFrame(() => { puddleMat.uniforms.uAlpha.value = clamp(cur.wet * 1.1 - .2, 0, .8); for (const p of puddles) p.visible = cur.wet > .12; });

// ------------------------------------------------------------------ statues of old students
const stoneS = (function () {
  const map = K.canvasTex(256, 512, (g, w, h) => { g.fillStyle = '#6d6f69'; g.fillRect(0, 0, w, h);
    for (let i = 0; i < 700; i++) { g.fillStyle = `rgba(${rnd() < .5 ? '60,60,58' : '210,208,200'},${rr(.03, .12)})`; g.fillRect(rnd() * w, rnd() * h, rr(1, 8), rr(1, 5)); }
    for (let i = 0; i < 260; i++) { const px = rnd() * w, py = h - Math.pow(rnd(), 2.2) * h * .8 - 8, r = rr(5, 24), gr = g.createRadialGradient(px, py, 0, px, py, r); gr.addColorStop(0, `rgba(${Math.floor(rr(70, 100))},${Math.floor(rr(110, 140))},${Math.floor(rr(50, 70))},${rr(.35, .8)})`); gr.addColorStop(1, 'rgba(80,120,60,0)'); g.fillStyle = gr; g.beginPath(); g.arc(px, py, r, 0, 7); g.fill(); }
  }, { repeat: [1, 1] });
  const m = new T.MeshStandardMaterial({ map, roughness: .92, metalness: 0, envMapIntensity: .6 }); m.userData.baseRough = .92; m.userData.baseColor = m.color.clone(); K.wetMats.push(m); return m; })();
const bookM = K.std(0x6b2f27, { roughness: .8 }), paperM = K.std(0xdcd0b4, { roughness: 1 }), flowerM = K.std(0xd96c8a, { roughness: .9 }), stemM = K.std(0x4c7a3a, { roughness: 1 }), strawM = K.std(0xc7a35a, { roughness: 1 }), copperM = K.std(0x9a5a35, { roughness: .45, metalness: .8 });
function statue(kind, px, pz, faceYaw, alt) {
  const root = new T.Group(); root.position.set(px, 0, pz); scene.add(root);
  const ped = new T.Mesh(K.worldUV(new T.BoxBufferGeometry(.85, .6, .85), 1.8), basalt); ped.position.y = .3; ped.castShadow = ped.receiveShadow = true; root.add(ped);
  const cap = new T.Mesh(K.worldUV(new T.BoxBufferGeometry(.95, .08, .95), 1.8), basalt); cap.position.y = .64; cap.castShadow = true; root.add(cap);
  const fig = new T.Group(); fig.position.y = .68; fig.rotation.y = faceYaw; root.add(fig);
  const lean = new T.Group(); fig.add(lean);
  const bodyGeo = new T.CylinderBufferGeometry(.13, .26, 1.18, 20, 8); const bp = bodyGeo.attributes.position;      // robe with pleats
  for (let i = 0; i < bp.count; i++) { const x = bp.getX(i), z = bp.getZ(i), a = Math.atan2(z, x), y = bp.getY(i), f = 1 + .07 * Math.sin(a * 9) * (1 - (y + .64) / 1.28 * .5); bp.setX(i, x * f); bp.setZ(i, z * f); }
  bodyGeo.computeVertexNormals(); const body = new T.Mesh(bodyGeo, stoneS); body.position.y = .59; body.castShadow = body.receiveShadow = true; lean.add(body);
  const shoulders = new T.Mesh(new T.SphereBufferGeometry(.17, 14, 10), stoneS); shoulders.scale.set(1.3, .55, .85); shoulders.position.y = 1.2; shoulders.castShadow = true; lean.add(shoulders);
  const neck = new T.Mesh(new T.CylinderBufferGeometry(.045, .055, .12, 8), stoneS); neck.position.y = 1.3; lean.add(neck);
  const head = new T.Group(); head.position.y = 1.43; lean.add(head);
  const skull = new T.Mesh(new T.SphereBufferGeometry(.125, 16, 12), stoneS); skull.scale.y = 1.1; skull.castShadow = true; head.add(skull);
  const nose = new T.Mesh(new T.ConeBufferGeometry(.02, .05, 6), stoneS); nose.rotation.x = Math.PI / 2; nose.position.set(0, -.01, .115); head.add(nose);
  // hats and hair say who each student was
  if (kind === 'reader') { const bun = new T.Mesh(new T.SphereBufferGeometry(.06, 10, 8), stoneS); bun.position.set(0, .1, -.07); head.add(bun); for (const s of [-1, 1]) { const rim = new T.Mesh(new T.TorusBufferGeometry(.03, .004, 6, 14), stoneS); rim.position.set(s * .045, .02, .11); head.add(rim); } }
  if (kind === 'gardener') { const hat = new T.Mesh(new T.CylinderBufferGeometry(.07, .26, .05, 20), stoneS); hat.position.y = .1; head.add(hat); const crown = new T.Mesh(new T.CylinderBufferGeometry(.08, .1, .09, 14), stoneS); crown.position.y = .15; head.add(crown); }
  if (kind === 'stargazer') { const hat = new T.Mesh(new T.ConeBufferGeometry(.13, .38, 14), stoneS); hat.position.y = .27; hat.rotation.z = .2; head.add(hat); const brim = new T.Mesh(new T.CylinderBufferGeometry(.2, .2, .02, 18), stoneS); brim.position.y = .09; head.add(brim); }
  if (kind === 'sleeper') { const cap2 = new T.Mesh(new T.ConeBufferGeometry(.12, .3, 12), stoneS); cap2.position.set(-.07, .17, -.05); cap2.rotation.z = .9; cap2.rotation.x = -.3; head.add(cap2); const pom = new T.Mesh(new T.SphereBufferGeometry(.03, 8, 6), stoneS); pom.position.set(-.2, .24, -.1); head.add(pom); }
  // arms: shoulder pivot -> upper arm -> elbow pivot -> forearm and hand
  function arm(side) {
    const sh = new T.Group(); sh.position.set(side * .245, 1.22, 0); lean.add(sh);
    const up = new T.Mesh(new T.CylinderBufferGeometry(.048, .042, .3, 8), stoneS); up.position.y = -.15; up.castShadow = true; sh.add(up);
    const el = new T.Group(); el.position.y = -.3; sh.add(el);
    const fo = new T.Mesh(new T.CylinderBufferGeometry(.04, .034, .27, 8), stoneS); fo.position.y = -.135; fo.castShadow = true; el.add(fo);
    const hand = new T.Mesh(new T.SphereBufferGeometry(.04, 8, 6), stoneS); hand.position.y = -.29; el.add(hand);
    const hold = new T.Group(); hold.position.y = -.3; el.add(hold);
    return { sh, el, hold };
  }
  const L = arm(1), R = arm(-1);
  // props
  const props = {};
  const book = new T.Group(); { const b = new T.Mesh(new T.BoxBufferGeometry(.22, .035, .16), bookM); book.add(b); const pgs = new T.Mesh(new T.BoxBufferGeometry(.2, .025, .145), paperM); pgs.position.y = .004; book.add(pgs); } props.book = book;
  const flower = new T.Group(); { const st = new T.Mesh(new T.CylinderBufferGeometry(.006, .006, .3, 5), stemM); st.position.y = .12; flower.add(st); for (let i = 0; i < 6; i++) { const pt = new T.Mesh(new T.SphereBufferGeometry(.03, 8, 6), flowerM); pt.scale.y = .5; pt.position.set(Math.cos(i) * .028, .28, Math.sin(i) * .028); flower.add(pt); } } props.flower = flower;
  const can = new T.Group(); { const body2 = new T.Mesh(new T.CylinderBufferGeometry(.07, .08, .14, 12), copperM); can.add(body2); const sp = new T.Mesh(new T.CylinderBufferGeometry(.012, .018, .22, 6), copperM); sp.position.set(.13, .06, 0); sp.rotation.z = -1.0; can.add(sp); const hd = new T.Mesh(new T.TorusBufferGeometry(.055, .008, 6, 12, Math.PI), copperM); hd.position.y = .08; can.add(hd); } props.can = can;
  const brokenStar = new T.Mesh(new T.OctahedronBufferGeometry(.04), K.std(0xcdd6e8, { roughness: .4, metalness: .6 })); props.star = brokenStar;
  for (const k in props) { props[k].visible = false; props[k].traverse(o => { o.castShadow = true; }); }
  // book rides in front of the chest, flower/can ride in a hand
  props.book.position.set(0, 1.0, .26); lean.add(props.book);
  L.hold.add(props.can); props.can.position.set(0, -.02, .02); R.hold.add(props.flower); props.flower.position.set(0, 0, .02); props.flower.rotation.x = -.2;
  props.star.position.set(0, 1.36, .34); lean.add(props.star);
  // poses: arm {x: forward(-)/back(+) swing, z: outward, e: elbow bend (negative bends forearm forward)}
  const arms = (lx, lz, le, rx, rz, re) => ({ L: { x: lx, z: lz, e: le }, R: { x: rx, z: rz, e: re } });
  const POSES = {
    reader: [
      { name: 'reading', ...arms(-.95, .12, -1.35, -.95, -.12, -1.35), head: [.5, 0], lean: .05, props: ['book'], line: 'The reader holds a book open in both hands. The words wore off long ago.' },
      { name: 'waving', ...arms(-.1, .05, -.3, -.3, -2.3, -.6), head: [-.05, -.3], lean: 0, props: [], line: 'The reader is waving at nobody in particular, and looks pleased about it.' },
      { name: 'sitting on the plinth', ...arms(-.3, .1, -1.0, -.3, -.1, -1.0), head: [.2, .5], lean: .12, props: ['book'], line: 'The reader has tucked the book under an arm and is watching the clouds.' }],
    gardener: [
      { name: 'holding a flower', ...arms(-.1, .15, -.4, -.9, -.2, -1.5), head: [.3, 0], lean: .03, props: ['flower'], line: 'The gardener is holding out a small stone flower, as if for you.' },
      { name: 'hands on hips', ...arms(-.1, .75, -1.35, -.1, -.75, -1.35), head: [-.05, 0], lean: -.02, props: [], line: 'The gardener has their hands on their hips and an opinion about the moss.' },
      { name: 'watering', ...arms(-1.0, .25, -1.0, -.1, -.1, -.3), head: [.45, .2], lean: .1, props: ['can'], line: 'The gardener is tipping a stone watering can over the flagstones.' }],
    stargazer: [
      { name: 'pointing', ...arms(-.05, .1, -.3, -.2, -2.7, -.1), head: [-.7, 0], lean: -.08, props: [], line: 'The stargazer points straight up. There is nothing there but weather.' },
      { name: 'hands behind', ...arms(.5, .15, -.2, .5, -.15, -.2), head: [-.55, .25], lean: -.1, props: [], line: 'The stargazer stands with hands behind their back, chin up, quite lost to the sky.' },
      { name: 'shading eyes', ...arms(-.1, .1, -.2, -1.9, -.35, -2.0), head: [-.35, -.35], lean: -.04, props: [], line: 'The stargazer is shading their eyes against a sun that is not there.' }],
    sleeper: [
      { name: 'dozing', ...arms(-.7, .2, -2.0, -.7, -.2, -2.0), head: [.6, .35], lean: .16, props: [], line: 'The sleeper is dozing on their feet, arms folded, nightcap askew.' },
      { name: 'holding a flower', ...arms(-.2, .1, -.3, -1.0, -.2, -1.6), head: [.4, -.2], lean: .1, props: ['flower'], line: 'The sleeper has found a flower from somewhere and is dreaming about it.' },
      { name: 'cheek on hand', ...arms(-.1, .1, -.3, -1.0, -.4, -2.4), head: [.3, .6], lean: .08, props: [], line: 'The sleeper rests a cheek in one hand, eyes closed, mouth slightly open.' }]
  };
  const poses = POSES[kind];
  const st = { kind, root, fig, poses, idx: 0, cur: null, nextChange: rr(8, 22), seenIdx: 0, pos0: new T.Vector3(px, 0, pz), pos1: new T.Vector3(alt[0], 0, alt[1]), at: 0, targetAt: 0, px, pz, name: { reader: 'the reader', gardener: 'the gardener', stargazer: 'the stargazer', sleeper: 'the sleeper' }[kind] };
  const pose0 = poses[0];
  st.cur = { Lx: pose0.L.x, Lz: pose0.L.z, Le: pose0.L.e, Rx: pose0.R.x, Rz: pose0.R.z, Re: pose0.R.e, hx: pose0.head[0], hy: pose0.head[1], lean: pose0.lean };
  st.parts = { L, R, head, lean };
  st.props = props; st.collider = { x: px, z: pz, r: .55 };
  W.addCircle(px, pz, .55);
  st.setPose = i => { st.idx = i; const ps = poses[i]; for (const k in props) props[k].visible = ps.props.indexOf(k) >= 0; };
  st.setPose(0);
  return st;
}
const statues = [
  statue('reader', 3.75, 3.75, Math.PI * .25, [3.2, 4.4]),
  statue('gardener', 10.25, 3.75, -Math.PI * .25, [10.8, 4.4]),
  statue('stargazer', 3.75, 10.25, Math.PI * .75, [3.2, 9.6]),
  statue('sleeper', 10.25, 10.25, -Math.PI * .75, [10.8, 9.6])
];
// face each statue toward the fountain
statues.forEach(s => { s.fig.rotation.y = Math.atan2(FX - s.px, FZ - s.pz); });
const camDir = new T.Vector3(), tmpV = new T.Vector3();
function statueSeen(s) {
  W.camera.getWorldDirection(camDir); tmpV.set(s.root.position.x - W.camera.position.x, 1.3 - W.camera.position.y, s.root.position.z - W.camera.position.z); const d = tmpV.length(); tmpV.normalize();
  return camDir.dot(tmpV) > .42 && d < 22;      // in view: roughly the middle of the screen
}
W.onFrame((dt, t) => {
  for (const s of statues) {
    const seen = statueSeen(s), c = s.cur, ps = s.poses[s.idx];
    s.seen = seen;
    if (seen) {
      // the first look after a change: notice it
      if (s.unseenChange) { s.unseenChange = false; if (W.entered()) { W.say(s.poses[s.idx].line, 'You are sure it was different a moment ago.', 6500); W.discover('statues', 'Statues that move', 'The four old students on their plinths change pose when nobody is watching. They were holding something else the last time you looked. None of them has ever done anything unkind.'); } }
    } else {
      s.nextChange -= dt;
      if (s.nextChange <= 0 && W.entered()) {
        s.nextChange = rr(14, 40);
        const n = (s.idx + 1 + Math.floor(rnd() * (s.poses.length - 1))) % s.poses.length; s.setPose(n); s.unseenChange = true;
        if (rnd() < .5) { s.targetAt = s.targetAt ? 0 : 1; }
      }
    }
    const tp = s.poses[s.idx], k = 1 - Math.exp(-3.2 * dt);
    c.Lx += (tp.L.x - c.Lx) * k; c.Lz += (tp.L.z - c.Lz) * k; c.Le += (tp.L.e - c.Le) * k; c.Rx += (tp.R.x - c.Rx) * k; c.Rz += (tp.R.z - c.Rz) * k; c.Re += (tp.R.e - c.Re) * k;
    c.hx += (tp.head[0] - c.hx) * k; c.hy += (tp.head[1] - c.hy) * k; c.lean += (tp.lean - c.lean) * k;
    s.parts.L.sh.rotation.set(c.Lx, 0, c.Lz); s.parts.L.el.rotation.x = c.Le; s.parts.R.sh.rotation.set(c.Rx, 0, c.Rz); s.parts.R.el.rotation.x = c.Re;
    s.parts.head.rotation.set(c.hx, c.hy, 0); s.parts.lean.rotation.x = c.lean;
    // a step to the side, only when no one is near the new spot
    if (s.targetAt !== s.at) { const dest = s.targetAt ? s.pos1 : s.pos0; if (Math.hypot(W.player.x - dest.x, W.player.z - dest.z) > 1.4 && !seen) { s.at = s.targetAt; s.root.position.set(dest.x, 0, dest.z); W.removeColliderAt(s.collider.x, s.collider.z); s.collider.x = dest.x; s.collider.z = dest.z; W.addCircle(dest.x, dest.z, .55); } else if (seen) s.targetAt = s.at; }
  }
});
statues.forEach(s => {
  W.addInteract({ pos: new T.Vector3(s.px, 1.4, s.pz), radius: 2.3, cone: .5, label: 'Look closer at ' + s.name, use: () => { W.say(s.poses[s.idx].line); } });
});

// ------------------------------------------------------------------ the awnings (they unroll when it rains)
const awnMat = new T.MeshStandardMaterial({ map: K.canvasTex(256, 64, (g, w, h) => { for (let i = 0; i < 12; i++) { g.fillStyle = i % 2 ? '#d8cdb0' : '#a8473a'; g.fillRect(i * w / 12, 0, w / 12 + 1, h); } }), roughness: 1, side: T.DoubleSide });
const awns = [];
for (const x0 of [2.6, 5.2, 7.8]) {
  const g = new T.Group(); g.position.set(x0 + 1.2, 3.8, 12.0);
  const m = new T.Mesh(new T.PlaneBufferGeometry(2.3, 1.9), awnMat); m.rotation.x = -Math.PI / 2 + .35; m.position.set(0, -.15, -.9); m.castShadow = true; g.add(m); awns.push({ g, m });
  scene.add(g);
}
W.onFrame((dt) => { const open = cur.rain > .05 ? 1 : 0; for (const a of awns) { a.open = (a.open || 0) + (open - (a.open || 0)) * (1 - Math.exp(-1.2 * dt)); a.g.scale.z = Math.max(.001, a.open); a.g.visible = a.open > .01; } });

// ------------------------------------------------------------------ planting: fern corners, a few pots
{ const spots = []; for (const [cx, cz] of [[1.4, 1.4], [12.6, 1.4], [1.3, 12.6], [12.7, 12.6]]) for (let i = 0; i < 4; i++) spots.push({ x: cx + rr(-.3, .3), z: cz + rr(-.3, .3), s: rr(.8, 1.3) });
  for (const [x, z] of [[2.7, 6.2], [2.8, 8], [11.2, 5.8], [11.3, 7.8]]) spots.push({ x, z, s: .6 });
  P.ferns(scene, spots, { per: 10, scale: .8 }); }
// forest edge beyond the walls
P.treeline(scene, 7, 7, 120, 46, 0x0d1713, 0); P.treeline(scene, 7, 7, 85, 34, 0x14211b, 1.7); P.treeline(scene, 7, 7, 58, 24, 0x1b2c23, 3.1);
P.mist(W, scene, 1.2, 1.2, 12.8, 12.8);
P.motes(W, scene, 1, .4, 1, 13, 2.6, 13, 60, 0xf4e6a0);

// ------------------------------------------------------------------ the alcove on the north wall (Wynn's, on foggy nights)
const alcove = new T.Group(); alcove.position.set(7, 0, .02); scene.add(alcove);
{
  const frame = new T.Mesh(new T.TorusBufferGeometry(.8, .12, 8, 20, Math.PI), basalt); frame.position.set(0, 2.2, .06); alcove.add(frame);
  for (const s of [-1, 1]) { const j = new T.Mesh(K.worldUV(new T.BoxBufferGeometry(.24, 2.2, .22), .8), basalt); j.position.set(s * .8, 1.1, .08); j.castShadow = true; alcove.add(j); }
  const back = new T.Mesh(new T.PlaneBufferGeometry(1.5, 2.2), K.std(0x1f1d1b, { roughness: 1 })); back.position.set(0, 1.1, .04); alcove.add(back);
  const top = new T.Mesh(new T.CircleBufferGeometry(.8, 20, 0, Math.PI), K.std(0x1f1d1b, { roughness: 1 })); top.position.set(0, 2.2, .04); alcove.add(top);
  const stoneSeat = box(1.5, .12, .4, basalt, 0, .45, .3, alcove, .6);
}
// the magic door: runes on the back wall, only awake on foggy nights
const runeTex = K.canvasTex(256, 384, (g, w, h) => { g.clearRect(0, 0, w, h); g.strokeStyle = '#8fe8ff'; g.lineWidth = 3; g.shadowColor = '#8fe8ff'; g.shadowBlur = 12;
  g.beginPath(); g.moveTo(40, h - 10); g.lineTo(40, 140); g.arc(w / 2, 140, w / 2 - 40, Math.PI, 0); g.lineTo(w - 40, h - 10); g.stroke();
  for (let i = 0; i < 9; i++) { const y = 150 + i * 22, x = 70 + (i % 3) * 52; g.beginPath(); g.moveTo(x, y); g.lineTo(x + rr(10, 26), y + rr(-10, 8)); g.lineTo(x + rr(-6, 20), y + rr(10, 20)); g.stroke(); } });
const runeMat = new T.MeshBasicMaterial({ map: runeTex, transparent: true, blending: T.AdditiveBlending, depthWrite: false, opacity: 0, fog: false });
const runeDoor = new T.Mesh(new T.PlaneBufferGeometry(1.25, 1.9), runeMat); runeDoor.position.set(0, 1.0, .06); alcove.add(runeDoor);
// Wynn: a gentle ghost, a former archivist
const wynn = new T.Group(); wynn.position.set(7, 0, 1.0); scene.add(wynn);
const ghostMat = new T.MeshBasicMaterial({ color: 0xbfe6ff, transparent: true, opacity: 0, depthWrite: false, fog: false, blending: T.AdditiveBlending });
{
  const robe = new T.Mesh(new T.ConeBufferGeometry(.38, 1.5, 14, 6, true), ghostMat); robe.position.y = .8; robe.rotation.x = Math.PI; wynn.add(robe);
  const robeB = new T.Mesh(new T.CylinderBufferGeometry(.2, .36, 1.3, 14, 1, true), ghostMat); robeB.position.y = .75; wynn.add(robeB);
  const head = new T.Mesh(new T.SphereBufferGeometry(.13, 14, 10), ghostMat); head.position.y = 1.55; wynn.add(head);
  const spec = new T.Mesh(new T.TorusBufferGeometry(.035, .004, 6, 12), ghostMat); spec.position.set(-.05, 1.57, .12); wynn.add(spec); const spec2 = spec.clone(); spec2.position.x = .05; wynn.add(spec2);
  const lamp = new T.PointLight(0x9fd8ff, 0, 7, 2); lamp.position.y = 1.2; wynn.add(lamp); wynn.userData.lamp = lamp;
}
const ghostOn = () => (W.state.time === 'night' || W.state.time === 'moon') && W.state.rain === 'fog';
let ghostA = 0;
W.onFrame((dt, t) => { const tgt = ghostOn() ? 1 : 0; ghostA += (tgt - ghostA) * (1 - Math.exp(-.8 * dt)); ghostMat.opacity = ghostA * (.16 + .05 * Math.sin(t * 1.3)); wynn.visible = ghostA > .02; wynn.userData.lamp.intensity = ghostA * 6;
  wynn.position.set(7 + Math.sin(t * .23) * 2.2 * ghostA, .1 + Math.sin(t * .7) * .06, 1.0 + 1.2 * (.5 + .5 * Math.sin(t * .17))); wynn.rotation.y = Math.sin(t * .23 + 1) * .4 + Math.PI * .1 * Math.cos(t * .17);
  runeMat.opacity = ghostA * (.55 + .2 * Math.sin(t * 2)); });
W.addInteract({ pos: new T.Vector3(7, 1.2, .8), radius: 2.6, cone: .0, enabled: () => ghostA > .6, label: 'Say good evening to Wynn',
  use: () => { W.discover('wynn', 'Wynn takes the air', 'On foggy nights the old archivist drifts up out of the wall to take the air. He asked after the weather two hundred years ago and has not got over it. The door behind him is the back way to the Dungeon Archive.'); W.say('"Good evening, my dear. Do mind the damp."', 'Wynn tips his spectacles to you. A cold stair breathes behind him; the archive below is not ready for visitors yet.', 7200); } });

// ------------------------------------------------------------------ the heron, the hall door, coins and sea glass
W.addInteract({ pos: new T.Vector3(.5, 1.3, 7), radius: 1.9, cone: .4, label: 'Try the hall door', use: () => window.Wrenhaven && Wrenhaven.polish ? Wrenhaven.polish.go('../entrance-hall/index.html?from=fountain', 'The door to the Entrance Hall is stuck. Damp has swollen it shut.') : W.say('The door to the Entrance Hall is stuck.', 'Damp has swollen it shut. The hall will have to wait.') });
// Coins
const coinKey = 'wrenhaven.fountain.tossed'; let pending = 0; try { pending = +localStorage.getItem(coinKey) || 0; } catch (e) {}
const glassPieces = []; W.glassPieces = glassPieces;
function savePending() { try { localStorage.setItem(coinKey, String(pending)); } catch (e) {} }
const glassMat = new T.MeshStandardMaterial({ color: 0x9be3cf, emissive: new T.Color(0x3ec9a6), emissiveIntensity: .25, roughness: .12, metalness: .05, transparent: true, opacity: .82, envMapIntensity: 1.6 });
function placeGlass(n) {
  for (let i = 0; i < n && glassPieces.length < 4; i++) {
    const a = rnd() * 6.283, r = 1.76, m = new T.Mesh(new T.IcosahedronBufferGeometry(.05, 1), glassMat); m.scale.set(1.2, .5, 1); m.rotation.set(rnd(), rnd(), rnd());
    m.position.set(FX + Math.cos(a) * r, .73, FZ + Math.sin(a) * r); m.castShadow = true; scene.add(m);
    const it = W.addInteract({ pos: m.position.clone().setY(1.0), radius: 2.0, cone: .55, label: 'Pick up the sea glass', use: () => { scene.remove(m); const k = glassPieces.indexOf(m); if (k >= 0) glassPieces.splice(k, 1); it.enabled = () => false;
      W.discover('glass', 'Sea glass for a copper', 'A coin goes into the fountain at night, and by dawn there is a piece of cold green sea glass on the rim in its place. It is smooth as a pebble and still wet.'); W.playOnce('foley/cloth_pillow_1', { volume: .2 }); } });
    glassPieces.push(m);
  }
}
if (pending > 0) setTimeout(() => { if (W.state.time === 'dawn') { placeGlass(pending); pending = 0; savePending(); } }, 400);
W.onTime = name => { if (name === 'dawn' && pending > 0) { placeGlass(pending); pending = 0; savePending(); W.say('The fountain left something on the rim.', null, 4200); } };
// coin flight
const coinMat = K.std(0xc07a3a, { roughness: .35, metalness: .9 });
let coinFly = null, coinSrcT = 0;
// looking up at the heron (pitch over .3) hands the prompt to the heron
W.addInteract({ pos: new T.Vector3(FX, 1.1, FZ), radius: 3.3, cone: .55, enabled: () => !coinFly && W.player.pitch < .3, label: 'Toss a coin into the fountain',
  use: () => {
    const c = new T.Mesh(new T.CylinderBufferGeometry(.016, .016, .003, 14), coinMat); c.rotation.x = Math.PI / 2; scene.add(c);
    const a = Math.random() * 6.283, r = Math.random() * .9;
    coinFly = { m: c, t: 0, from: W.camera.position.clone().add(new T.Vector3(0, -.15, 0)), to: new T.Vector3(FX + Math.cos(a) * r, .52, FZ + Math.sin(a) * r) };
    pending++; savePending();
    W.discover('coins', 'A coin in the heron\'s fountain', 'Toss a copper in and make a wish. Whatever the fountain keeps, it pays back the next morning in sea glass.');
  } });
W.onFrame((dt, t) => {
  if (coinFly) { const f = coinFly; f.t += dt / .75; const k = Math.min(1, f.t); f.m.position.lerpVectors(f.from, f.to, k); f.m.position.y += Math.sin(k * Math.PI) * 1.4; f.m.rotation.z += dt * 24;
    if (k >= 1) { scene.remove(f.m); coinSrcT = 3; const s = waterLow.uniforms.uSrc.value[3]; s.set(f.to.x, f.to.z, 1.2); coinFly = null; plink(); } }
  if (coinSrcT > 0) { coinSrcT -= dt; waterLow.uniforms.uSrc.value[3].z = Math.max(0, coinSrcT / 3 * 1.2); }
});
// ------------------------------------------------------------------ sound: the fountain itself
let fountainGain = null, plinkCtx = null;
W.onAudioStart = (ctx, master) => {
  plinkCtx = { ctx, master };
  const len = ctx.sampleRate * 3, buf = ctx.createBuffer(1, len, ctx.sampleRate), d = buf.getChannelData(0); let b0 = 0, b1 = 0;
  for (let i = 0; i < len; i++) { const w = Math.random() * 2 - 1; b0 = .985 * b0 + .015 * w; b1 = .9 * b1 + .1 * w; d[i] = (w * .35 + b1 * .5 - b0 * 1.2); }
  const mk = (freq, q, gain) => { const s = ctx.createBufferSource(); s.buffer = buf; s.loop = true; const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = freq; f.Q.value = q; const g = ctx.createGain(); g.gain.value = gain; s.connect(f); f.connect(g); g.connect(master); s.start(); return g; };
  fountainGain = [mk(1800, .6, 0), mk(700, .8, 0), mk(3400, 1.2, 0)];
};
function plink() { if (!plinkCtx || !W.state.sound) return; const { ctx, master } = plinkCtx; const t0 = ctx.currentTime;
  for (const [f, v, d] of [[2349, .12, .5], [3136, .07, .35], [1568, .05, .7]]) { const o = ctx.createOscillator(); o.type = 'sine'; o.frequency.value = f * (.98 + Math.random() * .04); const g = ctx.createGain(); g.gain.setValueAtTime(0, t0); g.gain.linearRampToValueAtTime(v, t0 + .004); g.gain.exponentialRampToValueAtTime(.0001, t0 + d); o.connect(g); g.connect(master); o.start(t0); o.stop(t0 + d + .05); } }
W.onFrame(() => {
  if (fountainGain && W.audio.ctx) { const d = Math.hypot(W.player.x - FX, W.player.z - FZ), vol = W.state.sound ? .75 / (1 + d * d * .09) : 0; const ctx = W.audio.ctx, tt = ctx.currentTime;
    const gs = [vol * .32, vol * .26, vol * .16]; fountainGain.forEach((g, i) => g.gain.setTargetAtTime(gs[i], tt, .2)); }
  // under the cloister roof the rain is much quieter than in the open court
  const p = W.player, inWalk = p.x < 2.1 || p.x > 11.9 || p.z < 2.1 || p.z > 11.9; W.setAudioWalls(inWalk ? 'thick' : 'thin');
});

// ------------------------------------------------------------------ benches: sit and watch the water
W.addInteract({ pos: new T.Vector3(.7, .7, 4.75), radius: 2.0, cone: .3, label: 'Sit on the bench', use: () => sitAt(.9, 4.75, -Math.PI / 2, { x: 2.0, z: 4.75 }) });
W.addInteract({ pos: new T.Vector3(13.3, .7, 9.25), radius: 2.0, cone: .3, label: 'Sit on the bench', use: () => sitAt(13.1, 9.25, Math.PI / 2, { x: 12.2, z: 9.25 }) });
function sitAt(x, z, yaw, exit) { W.player.yaw = yaw; W.player.pitch = .0; W.sit({ pos: t => ({ x, y: 1.08 + Math.sin(t * 1.1) * .004, z }), yawLock: yaw, exit }); W.say('The water talks to itself. Take your time.', null, 3600); }

// ------------------------------------------------------------------ the moonlit door and the little garden behind it
const doorTex = K.canvasTex(256, 512, (g, w, h) => {
  g.clearRect(0, 0, w, h); g.strokeStyle = '#cfe4ff'; g.shadowColor = '#9fc2ff'; g.shadowBlur = 14; g.lineWidth = 5;
  g.beginPath(); g.moveTo(32, h - 6); g.lineTo(32, 190); g.quadraticCurveTo(32, 36, w / 2, 14); g.quadraticCurveTo(w - 32, 36, w - 32, 190); g.lineTo(w - 32, h - 6); g.stroke();
  g.lineWidth = 2.5; for (let i = 1; i < 4; i++) { g.beginPath(); g.moveTo(32 + i * (w - 64) / 4, 40 + (i === 2 ? 0 : 40)); g.lineTo(32 + i * (w - 64) / 4, h - 6); g.stroke(); }
  g.beginPath(); g.arc(w - 66, 300, 10, 0, 7); g.stroke();
  for (let i = 0; i < 30; i++) { g.beginPath(); g.arc(rr(40, w - 40), rr(30, h - 20), rr(1, 3), 0, 7); g.fillStyle = 'rgba(207,228,255,.7)'; g.fill(); } });
const doorMat = new T.MeshBasicMaterial({ map: doorTex, transparent: true, blending: T.AdditiveBlending, depthWrite: false, opacity: 0, fog: false });
const moonDoor = new T.Mesh(new T.PlaneBufferGeometry(1.35, 2.7), doorMat); moonDoor.position.set(13.99, 1.4, 7); moonDoor.rotation.y = -Math.PI / 2; scene.add(moonDoor);
const doorOn = () => cur.moonVis > .86 && cur.rain < .4;
W.onFrame(() => { doorMat.opacity = clamp((cur.moonVis - .6) / .35, 0, 1) * (1 - cur.rain * 1.4 > 0 ? 1 : 0) * .85; });
const GX = 14.4;
W.addInteract({ pos: new T.Vector3(13.8, 1.2, 7), radius: 2.2, cone: .45, enabled: doorOn, label: 'Push the moonlit door',
  use: () => { W.discover('moondoor', 'A door only the moon can see', 'On a night of full moon, a door shows in the east wall that is not there by day. It opens on a small garden that someone has kept for a long time.');
    W.fade(() => { W.teleport(GX + .9, 7, -Math.PI / 2, 0); W.addArea(GX + .35, 3.6, GX + 7.4, 10.5); W.say('The garden is smaller than the court and much quieter.', null, 5200); }); } });
// garden group
const gg = new T.Group(); scene.add(gg);
{
  const gx0 = GX, gx1 = GX + 7.5, gz0 = 3.5, gz1 = 10.5;
  const grass = new T.Mesh(new T.PlaneBufferGeometry(gx1 - gx0, gz1 - gz0), new T.MeshStandardMaterial({ map: K.canvasTex(256, 256, (g, w, h) => { g.fillStyle = '#35552d'; g.fillRect(0, 0, w, h); for (let i = 0; i < 4000; i++) { g.fillStyle = `hsla(${rr(75, 110)},${rr(30, 55)}%,${rr(14, 34)}%,${rr(.2, .7)})`; g.fillRect(rnd() * w, rnd() * h, rr(1, 3), rr(2, 7)); } }, { repeat: [3, 3] }), roughness: 1 }));
  grass.rotation.x = -Math.PI / 2; grass.position.set((gx0 + gx1) / 2, .005, (gz0 + gz1) / 2); grass.receiveShadow = true; gg.add(grass);
  for (const [x, z, w, d, h] of [[(gx0 + gx1) / 2, gz0 - .3, gx1 - gx0 + 1.2, .6, 3.6], [(gx0 + gx1) / 2, gz1 + .3, gx1 - gx0 + 1.2, .6, 3.6], [gx1 + .3, (gz0 + gz1) / 2, .6, gz1 - gz0, 3.6]]) { const m = new T.Mesh(K.worldUV(new T.BoxBufferGeometry(w, h, d), 2.2), rustic); m.position.set(x, h / 2, z); m.castShadow = m.receiveShadow = true; gg.add(m); }
  const pond = new T.Mesh(new T.CircleBufferGeometry(1.5, 40), W.water({ deep: 0x0d2230, glowCol: 0x6fd3ff, alpha: .92, flow: .01 })); pond.rotation.x = -Math.PI / 2; pond.position.set(GX + 4.4, .1, 7); gg.add(pond);
  pond.material.uniforms.uGlow.value = .7; K.waterMats.push(pond.material);
  const rim = new T.Mesh(K.worldUV(new T.TorusBufferGeometry(1.55, .13, 8, 40), .6), basalt); rim.rotation.x = Math.PI / 2; rim.position.set(GX + 4.4, .1, 7); rim.castShadow = true; gg.add(rim);
  W.addCircle(GX + 4.4, 7, 1.7);
  // moonkoi: glowing fish that circle and gather
  const fishMat = new T.MeshBasicMaterial({ color: 0xffe9a8, transparent: true, opacity: .9, fog: false }); const fish = [];
  for (let i = 0; i < 7; i++) { const f = new T.Group(); const b = new T.Mesh(new T.SphereBufferGeometry(.5, 8, 6), new T.MeshBasicMaterial({ color: i % 2 ? 0xffe9a8 : 0x9ad7ff, fog: false })); b.scale.set(.06, .025, .16); f.add(b); const tl = new T.Mesh(new T.ConeBufferGeometry(.04, .1, 4), b.material); tl.rotation.x = -Math.PI / 2; tl.position.z = -.14; f.add(tl); f.userData = { r: rr(.35, 1.1), s: rr(.25, .5) * (rnd() < .5 ? -1 : 1), ph: rnd() * 6, y: .06 + rnd() * .02 }; gg.add(f); fish.push(f); }
  W.onFrame((dt, t) => { const g = clamp((cur.lamp - .5) * 2, 0, 1); for (const f of fish) { const u = f.userData, a = t * u.s + u.ph; f.position.set(GX + 4.4 + Math.cos(a) * u.r, u.y, 7 + Math.sin(a) * u.r); f.rotation.y = -a + (u.s > 0 ? Math.PI : 0) + Math.PI / 2 * (u.s > 0 ? -1 : 1); f.visible = g > .05 || cur.moonVis > .5; f.children.forEach(c => c.material.opacity = .5 + .5 * g); } });
  // moon lilies and glowing flowers
  const lil = []; for (let i = 0; i < 26; i++) { const a = rnd() * 6.28, r = rr(1.9, 3.1); const m = new T.Mesh(new T.SphereBufferGeometry(.07, 8, 6), new T.MeshStandardMaterial({ color: 0xcfe8ff, emissive: new T.Color(0x8fc4ff), emissiveIntensity: 0, roughness: .6 })); m.scale.y = 1.4; m.position.set(GX + 4.4 + Math.cos(a) * r, .22 + rnd() * .1, 7 + Math.sin(a) * r * .9); gg.add(m); lil.push(m); }
  W.onFrame(() => { for (const m of lil) m.material.emissiveIntensity = clamp((cur.lamp - .2), 0, 1) * 2.2 + .15; });
  P.ferns(gg, [[GX + 1.1, 4.2], [GX + 6.8, 4.4], [GX + 6.9, 9.8], [GX + 1.2, 9.8], [GX + 4.4, 4.0], [GX + 4.4, 10.1]].map(a => ({ x: a[0], z: a[1], s: 1 })), { per: 12 });
  P.tufts(gg, Array.from({ length: 70 }, () => ({ x: rr(gx0 + .3, gx1 - .3), z: rr(gz0 + .3, gz1 - .3), s: rr(.8, 1.6) })));
  P.ivy(gg, gx1 - .0, 7, 'W', 6, .3, 3.4, 220); P.ivy(gg, (gx0 + gx1) / 2, gz0 + .0, 'S', 7, .3, 3.4, 260); P.ivy(gg, (gx0 + gx1) / 2, gz1, 'N', 7, .3, 3.4, 260);
  const bch = bench(GX + 6.6, 8.4, 2.0, .5, Math.PI); W.addRect(GX + 6.2, 7.3, GX + 6.95, 9.5);
  const ptl = new T.PointLight(0x9ac4ff, 0, 10, 2); ptl.position.set(GX + 4.4, .9, 7); gg.add(ptl); W.onFrame(() => { ptl.intensity = clamp((cur.lamp - .3) * 1.4, 0, 1) * 16; ptl.visible = ptl.intensity > .1; });
  // the door from the inside
  const innerDoor = new T.Mesh(K.worldUV(new T.BoxBufferGeometry(.1, 2.2, 1.2), 1.2), oak); innerDoor.position.set(GX + .05, 1.1, 7); gg.add(innerDoor);
  W.addInteract({ pos: new T.Vector3(GX + .6, 1.2, 7), radius: 2.0, cone: .35, enabled: () => W.player.x > GX, label: 'Go back to the court', use: () => W.fade(() => { W.teleport(13.1, 7, Math.PI / 2, 0); }) });
  W.addInteract({ pos: new T.Vector3(GX + 4.4, .6, 7), radius: 3.0, cone: .3, label: 'Kneel by the pond', use: () => { W.discover('garden', 'Moonkoi', 'Kneel at the edge of the pond and the fish come in close and lie still, blue and gold, like coins someone forgot to spend.'); W.say('The moonkoi gather where you kneel.'); W.sit({ pos: () => ({ x: GX + 2.5, y: .75, z: 7 }), yawLock: -Math.PI / 2, exit: { x: GX + 1.9, z: 7 } }); W.player.yaw = -Math.PI / 2; W.player.pitch = -.5; } });
}
// the court walks: the walls bound the court, the garden is its own area
W.addArea(.35, .35, 13.65, 13.65);

// ------------------------------------------------------------------ the heron looks back (a touch)
W.addInteract({ pos: new T.Vector3(FX, 3.3, FZ), radius: 4.2, cone: .75, label: 'Look up at the heron', use: () => { W.player.pitch = .55; W.say('A bronze heron, green with weather.', 'Its eye catches the light like it just noticed you.'); } });
W.onFrame((dt) => { const d = Math.atan2(W.player.x - FX, W.player.z - FZ); const near = Math.hypot(W.player.x - FX, W.player.z - FZ) < 6; const base = Math.PI / 2; const tgt = base + (near ? clamp(angDiff(d + Math.PI, base) * .35, -.4, .4) : 0); heron.rotation.y += (tgt - heron.rotation.y) * (1 - Math.exp(-1.4 * dt)); });
function angDiff(a, b) { let d = a - b; while (d > Math.PI) d -= Math.PI * 2; while (d < -Math.PI) d += Math.PI * 2; return d; }

// ------------------------------------------------------------------ controls extras
W.addCtl('reset journal', () => { W.forgetAll(); W.say('The journal is blank again.'); });
W.onEnter = () => { W.say('The Fountain Court', 'East of the Entrance Hall', 4200); };
W.start();
})();
