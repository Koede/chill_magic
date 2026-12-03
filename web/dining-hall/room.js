/* The Grand Dining Hall and its candlelit alcove (design bible 5.7, blueprint "Grand Dining Hall and alcove", 16 x 8 m).
 * x runs west to east (0..16), z north to south (0..8). North wall: three leaded windows onto the Tree Court and the arch to the alcove (z < 0).
 * East: arch to the Entrance Hall, with the minstrel's gallery above it. West: the kitchen door and the serving hatch. South: the side hearth. */
(function () {
'use strict';
const H = window.Halls, T = H.T, $ = H.$, mat = H.mat, plain = H.plain, box = H.box, put = H.put, cyl = H.cyl;
H.fontFaces();
H.loadModels(['carafe', 'teaset', 'vase', 'jug']).then(build);
function build() {
const R = H.room, S = H.S, rnd = H.rnd, rr = H.rr;
const WH = 4.6, TH = .6, GY = 3.3;

// ---------------------------------------------------------------- materials
const M = {
  wall: mat('plaster', 2.6, { color: 0xbdb3a2, rough: .95 }),
  floor: mat('floor', 1.6, { color: 0xb0987c, rough: .42, normal: 1.2 }),
  oak: mat('oak', 1.2, { color: 0x86694a, rough: .5 }),
  dark: mat('oak', 1.2, { color: 0x4d3828, rough: .5 }),
  beam: mat('oak', 1.0, { color: 0x6a5036, rough: .7 }),
  board: mat('oak', 1.0, { color: 0x806448, rough: .7 }),
  panel: mat('panel', 1.1, { color: 0x8a7664 }),
  stone: mat('stone', 1.8, { color: 0xb2aba0 }),
  iron: mat('iron', 1, { color: 0x6f6a66, metal: .85, rough: .45 }),
  silver: plain(0xc9ced4, .22, 1),
  brass: mat('brass', .6, { metal: .9, rough: .3, color: 0xe2c58a }),
  walnut: mat('walnut', .8, { color: 0xb08a68, rough: .4 }),
  velvet: mat('velvet', .5, { color: 0x6a2236, rough: 1 }),
  moss: mat('velvet', .5, { color: 0x3a5a3c, rough: 1 }),
  linen: mat('linen', .5, { color: 0xe8e0cf }),
  china: plain(0xece6d8, .3),
};
H.bakeEnv(0x3a3228);

// ---------------------------------------------------------------- floor and walls
const fl = H.plane(16, 8, M.floor, 8, 0, 4, 0, R, -Math.PI / 2); { const uv = fl.geometry.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * 16, uv.getY(i) * 8); uv.needsUpdate = true; }
const wins = [5.2, 8.2, 11.2], WW = 1.3;
H.wall('x', -TH, 16 + TH, 0, -TH, WH, M.wall, [{ at: .9 + TH, w: 1.6, h1: 2.9, arch: true }].concat(wins.map(x => ({ at: x + TH, w: WW, h0: 1.15, h1: 4.2, arch: true }))));   // north
H.wall('x', -TH, 16 + TH, 8, TH, WH, M.wall, []);                                         // south
H.wall('z', 0, 8, 0, -TH, WH, M.wall, [{ at: 2.3, w: 1.4, h1: 2.2 }, { at: 4.6, w: 1.2, h0: 1.0, h1: 2.0 }]);   // west
H.wall('z', 0, 8, 16, TH, WH, M.wall, [{ at: 3.1, w: 1.8, h1: 3.0, arch: true }]);        // east
// panelling to 1.2 m, and a stone surround to the alcove arch
function wain(axis, a, b, fixed, dir, gaps) {
  let cur = a; const segs = []; gaps.sort((p, q) => p[0] - q[0]).forEach(g => { if (g[0] > cur) segs.push([cur, g[0]]); cur = Math.max(cur, g[1]); }); if (cur < b) segs.push([cur, b]);
  segs.forEach(([s0, s1]) => {
    if (axis === 'x') { const z0 = dir > 0 ? fixed : fixed - .06; box(s0, s1, 0, 1.2, z0, z0 + .06, M.panel); box(s0, s1, 1.2, 1.26, dir > 0 ? fixed : fixed - .09, dir > 0 ? fixed + .09 : fixed, M.dark); box(s0, s1, 0, .12, dir > 0 ? fixed : fixed - .08, dir > 0 ? fixed + .08 : fixed, M.dark); }
    else { const x0 = dir > 0 ? fixed : fixed - .06; box(x0, x0 + .06, 0, 1.2, s0, s1, M.panel); box(dir > 0 ? fixed : fixed - .09, dir > 0 ? fixed + .09 : fixed, 1.2, 1.26, s0, s1, M.dark); box(dir > 0 ? fixed : fixed - .08, dir > 0 ? fixed + .08 : fixed, 0, .12, s0, s1, M.dark); }
  });
}
wain('x', 0, 16, 0, 1, [[.9, 2.5]]); wain('x', 0, 16, 8, -1, [[7.0, 9.4]]); wain('z', 0, 8, 0, 1, [[2.3, 3.7], [4.6, 5.8]]); wain('z', 0, 8, 16, -1, [[3.1, 4.9]]);
(function () { const r = .8, sp = 2.9 - r, d = .12; const g = new T.Shape(); g.moveTo(-r - .2, 0); g.lineTo(-r - .2, sp); g.absarc(0, sp, r + .2, Math.PI, 0, true); g.lineTo(r + .2, 0); g.lineTo(r, 0); g.lineTo(r, sp); g.absarc(0, sp, r, 0, Math.PI, false); g.lineTo(-r, 0); g.lineTo(-r - .2, 0);
  const m = new T.Mesh(H.worldUV(new T.ExtrudeGeometry(g, { depth: d, bevelEnabled: false, curveSegments: 24 })), M.stone); m.position.set(1.7, 0, 0); m.castShadow = m.receiveShadow = true; R.add(m); })();
(function () { const r = .9, sp = 3.0 - r, d = .12; const g = new T.Shape(); g.moveTo(-r - .2, 0); g.lineTo(-r - .2, sp); g.absarc(0, sp, r + .2, Math.PI, 0, true); g.lineTo(r + .2, 0); g.lineTo(r, 0); g.lineTo(r, sp); g.absarc(0, sp, r, 0, Math.PI, false); g.lineTo(-r, 0); g.lineTo(-r - .2, 0);
  const m = new T.Mesh(H.worldUV(new T.ExtrudeGeometry(g, { depth: d, bevelEnabled: false, curveSegments: 24 })), M.stone); m.rotation.y = -Math.PI / 2; m.position.set(16, 0, 4.0); R.add(m); })();

// ---------------------------------------------------------------- the timber barrel ceiling
const VR = (16 + 5.76) / 4.8 * 0 + (4 * 4 + 2.4 * 2.4) / (2 * 2.4), VYC = WH + 2.4 - VR, VA = Math.asin(4 / VR);
const arcPt = (phi, r) => [4 + r * Math.sin(phi), VYC + r * Math.cos(phi)];
(function () {
  const N = 40, pos = [], uv = [], idx = [], nor = [];
  for (let i = 0; i <= N; i++) { const phi = -VA + 2 * VA * i / N; const [z, y] = arcPt(phi, VR); [0, 16].forEach(x => { pos.push(x, y, z); nor.push(0, -Math.cos(phi), -Math.sin(phi)); uv.push(x, i / N * VR * 2 * VA); }); }
  for (let i = 0; i < N; i++) { const a = i * 2, b = a + 1, c = a + 2, d = a + 3; idx.push(a, b, c, b, d, c); }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new T.Float32BufferAttribute(nor, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(uv, 2)); g.setIndex(idx);
  const m = new T.Mesh(g, M.board); m.receiveShadow = true; m.castShadow = false; R.add(m);
  // ribs, every two metres, and a ridge board
  for (let k = 0; k <= 8; k++) {
    const x = k * 2; const s = new T.Shape(); const outer = [], inner = [];
    for (let i = 0; i <= 24; i++) { const phi = -VA + 2 * VA * i / 24; outer.push(arcPt(phi, VR - .0)); inner.push(arcPt(phi, VR - .28)); }
    s.moveTo(outer[0][0], outer[0][1]); outer.forEach(p => s.lineTo(p[0], p[1])); for (let i = inner.length - 1; i >= 0; i--) s.lineTo(inner[i][0], inner[i][1]); s.lineTo(outer[0][0], outer[0][1]);
    const rib = new T.Mesh(H.worldUV(new T.ExtrudeGeometry(s, { depth: .28, bevelEnabled: false })), M.beam); rib.rotation.y = -Math.PI / 2; rib.position.set(Math.min(16, x + .14), 0, 0); rib.castShadow = rib.receiveShadow = true; R.add(rib);
    // curved brace knees where the rib meets the wall
    [0, 8].forEach(zw => box(Math.max(0, x - .14), Math.min(16, x + .14), WH - .5, WH, zw === 0 ? 0 : 7.75, zw === 0 ? .25 : 8, M.dark));
  }
  box(0, 16, VYC + VR - .35, VYC + VR - .05, 3.85, 4.15, M.beam);
  [-.5, .5].forEach(k => { const [z, y] = arcPt(k, VR - .15); box(0, 16, y - .09, y + .09, z - .09, z + .09, M.beam); });
  // wall plates and the gable ends above the walls
  [-TH, 8].forEach(zz => { const s = new T.Shape(); s.moveTo(-TH, 0); [...Array(41)].forEach((_, i) => { const phi = -VA + 2 * VA * i / 40; }); });
  [0, 16].forEach(xx => { const s = new T.Shape(); s.moveTo(0, WH); for (let i = 0; i <= 40; i++) { const phi = -VA + 2 * VA * i / 40; const [z, y] = arcPt(phi, VR); s.lineTo(z, y); } s.lineTo(8, WH); s.lineTo(0, WH); const g = new T.ExtrudeGeometry(s, { depth: TH, bevelEnabled: false }); const m = new T.Mesh(g, M.wall); m.rotation.y = -Math.PI / 2; m.position.set(xx === 0 ? 0 : 16 + TH, 0, 0); m.receiveShadow = true; R.add(m); });
  box(-TH, 16 + TH, WH, WH + .05, -TH, 0, M.wall); box(-TH, 16 + TH, WH, WH + .05, 8, 8 + TH, M.wall);
})();

// ---------------------------------------------------------------- windows onto the Tree Court (leaded diamonds)
function paintCourt(g, w, h, sky) {
  const L = sky.light, rain = sky.rain, col = c => '#' + c.getHexString();
  const grd = g.createLinearGradient(0, 0, 0, h); grd.addColorStop(0, col(sky.top)); grd.addColorStop(1, col(sky.bottom)); g.fillStyle = grd; g.fillRect(0, 0, w, h);
  if (sky.tod === 'night') { for (let i = 0; i < 20; i++) { g.fillStyle = 'rgba(255,255,255,' + rnd() * .5 * (1 - rain * .7) + ')'; g.fillRect(rnd() * w, rnd() * h * .4, 1.5, 1.5); } }
  // the cloister arcade across the court
  g.fillStyle = col(new T.Color(0x4a4640).multiplyScalar(.25 + L * .9)); g.fillRect(0, h * .55, w, h * .45);
  for (let i = 0; i < 5; i++) { const x = i * w / 4.2 - 10; g.fillStyle = col(new T.Color(0x2a2824).multiplyScalar(.3 + L * .8)); g.beginPath(); g.moveTo(x + 6, h * .85); g.lineTo(x + 6, h * .62); g.arc(x + w / 8.4, h * .62, w / 8.4 - 6, Math.PI, 0); g.lineTo(x + w / 4.2 - 6, h * .85); g.fill(); }
  g.fillStyle = col(new T.Color(0x3c5236).multiplyScalar(.2 + L * .9)); g.fillRect(0, h * .85, w, h * .15);
  // the old maple, in autumn colours
  const mx = w * .52, my = h * .46; const crown = (cx, cy, r, c, a) => { const gr = g.createRadialGradient(cx, cy, 2, cx, cy, r); gr.addColorStop(0, 'rgba(' + c.join(',') + ',' + a + ')'); gr.addColorStop(1, 'rgba(' + c.join(',') + ',0)'); g.fillStyle = gr; g.beginPath(); g.arc(cx, cy, r, 0, 7); g.fill(); };
  g.fillStyle = col(new T.Color(0x2a1c10).multiplyScalar(.4 + L * .6)); g.beginPath(); g.moveTo(mx - 10, h); g.lineTo(mx - 6, my + 20); g.lineTo(mx + 6, my + 20); g.lineTo(mx + 12, h); g.fill();
  [[0, 0, 150, [190, 70, 20]], [-90, 30, 100, [214, 120, 30]], [100, 20, 110, [168, 46, 22]], [20, -70, 90, [226, 160, 40]], [-40, 60, 90, [180, 60, 20]], [60, 50, 80, [230, 130, 40]]].forEach(a => crown(mx + a[0], my + a[1], a[2] * w / 400, a[3].map(v => v * (.3 + L * .75) | 0), .85));
  for (let i = 0; i < 40; i++) { g.fillStyle = 'rgba(' + [200, 100, 30].map(v => v * (.3 + L * .7) | 0).join(',') + ',.8)'; g.fillRect(mx + rr(-120, 120) * w / 400, h * .6 + rnd() * h * .35, 4, 3); }
  // the fountain
  const fx = w * .2, fy = h * .88; g.fillStyle = col(new T.Color(0x666660).multiplyScalar(.3 + L)); g.fillRect(fx - 24, fy - 12, 48, 14); g.fillRect(fx - 4, fy - 34, 8, 24);
  if (rain > 0) { g.strokeStyle = 'rgba(200,215,230,' + (.18 + rain * .18) + ')'; g.lineWidth = 1; const n = 30 + rain * 140; for (let i = 0; i < n; i++) { const x = rnd() * w, y = rnd() * h; g.beginPath(); g.moveTo(x, y); g.lineTo(x - 4 * rain, y + 22 + rain * 14); g.stroke(); } }
  g.fillStyle = 'rgba(8,10,14,' + (.55 * (1 - L)) + ')'; g.fillRect(0, 0, w, h);
}
const leadTex = H.canvasTex(256, 256, (g, w, h) => { g.clearRect(0, 0, w, h); g.strokeStyle = 'rgba(30,30,34,.95)'; g.lineWidth = 3; const n = 6; for (let i = -n; i <= n * 2; i++) { g.beginPath(); g.moveTo(i * w / n, 0); g.lineTo(i * w / n + w, h); g.stroke(); g.beginPath(); g.moveTo(i * w / n, h); g.lineTo(i * w / n + w, 0); g.stroke(); } }, true);
wins.forEach(x => {
  const cx = x + WW / 2, y0 = 1.15, hh = 3.05;
  H.windowView(WW, hh, cx, y0 + hh / 2, -.3, 0, paintCourt, { px: 110 });
  const t = leadTex.clone(); t.needsUpdate = true; t.wrapS = t.wrapT = T.RepeatWrapping; t.repeat.set(WW / 1.1, hh / 1.1);
  const lead = new T.Mesh(new T.PlaneGeometry(WW, hh), new T.MeshBasicMaterial({ map: t, transparent: true, depthWrite: false })); lead.position.set(cx, y0 + hh / 2, -.26); lead.rotation.y = 0; lead.renderOrder = 4; R.add(lead);
  box(x - .05, x + WW + .05, y0 - .06, y0 + .06, -.4, .1, M.stone);   // sill
  box(cx - .02, cx + .02, y0, y0 + 2.6, -.28, -.24, M.iron); [.8, 1.7, 2.5].forEach(dy => box(x, x + WW, y0 + dy, y0 + dy + .03, -.28, -.24, M.iron));
  H.candle(x + .2, y0 + .06, -.1, .1, { lit: false, color: 0xd9ceb2, flame: .05 });
});

// ---------------------------------------------------------------- the refectory table (7 m, quarter-sawn oak), chairs, and the laid places
const TX0 = 4.5, TX1 = 11.5, TZ0 = 3.4, TZ1 = 4.6, TY = .78;
box(TX0, TX1, TY - .1, TY, TZ0, TZ1, M.oak);
box(TX0 - .02, TX1 + .02, TY - .02, TY + .0, TZ0 - .02, TZ1 + .02, M.dark);
const lathe = (() => { const pts = [[.07, 0], [.07, .06], [.045, .1], [.06, .2], [.04, .3], [.065, .42], [.045, .54], [.05, .64], [.07, .7]].map(p => new T.Vector2(p[0], p[1])); return new T.LatheGeometry(pts, 14); })();
[5.0, 8.0, 11.0].forEach(x => [TZ0 + .12, TZ1 - .12].forEach(z => { const leg = new T.Mesh(lathe, M.dark); leg.position.set(x, 0, z); leg.castShadow = true; R.add(leg); }));
[5.0, 8.0, 11.0].forEach(x => box(x - .035, x + .035, .22, .3, TZ0 + .1, TZ1 - .1, M.dark));
box(5.0, 11.0, .24, .3, 3.97, 4.03, M.dark);
for (let i = 0; i < 6; i++) { const x = [5.0, 8.0, 11.0][i % 3]; cyl(.012, .012, .09, 6, M.oak, x, .27, i < 3 ? TZ0 + .12 : TZ1 - .12, R).rotation.x = Math.PI / 2; }
H.blob(8, 4, 8, 2.4, .5);
// the burn mark from the dragon-pepper incident
(function () { const t = H.canvasTex(128, 128, (g, w, h) => { const gr = g.createRadialGradient(64, 64, 4, 64, 64, 60); gr.addColorStop(0, 'rgba(8,4,2,.95)'); gr.addColorStop(.55, 'rgba(18,10,4,.7)'); gr.addColorStop(1, 'rgba(18,10,4,0)'); g.fillStyle = gr; g.beginPath(); g.ellipse(64, 64, 58, 44, .5, 0, 7); g.fill(); }, true);
  const m = new T.Mesh(new T.PlaneGeometry(.5, .4), new T.MeshBasicMaterial({ map: t, transparent: true, depthWrite: false })); m.rotation.x = -Math.PI / 2; m.position.set(9.4, TY + .004, 4.05); m.renderOrder = 2; R.add(m); })();

// ladder-back chair
const chairMat = M.dark;
const KIT = (function () { try { return window.Props ? window.Props.create(T, { textureBase: '../../assets/textures/' }) : null; } catch (e) { return null; } })();
function makeChair() {
  if (KIT) { const kc = KIT.chair({ wood: 'darkwood' }), g = new T.Group(); kc.traverse(o => { if (o.isMesh) { o.castShadow = true; o.receiveShadow = true; } }); g.add(kc); return g; }
  const g = new T.Group();
  [[-.2, -.2], [.2, -.2], [-.2, .2], [.2, .2]].forEach(([x, z]) => box(x - .018, x + .018, 0, .45, z - .018, z + .018, chairMat, g, { noCast: false }));
  box(-.22, .22, .45, .49, -.22, .22, M.oak, g);                       // seat
  [-.2, .2].forEach(x => box(x - .02, x + .02, .49, 1.02, -.2 - .01, -.2 + .02, chairMat, g));   // back posts (at the -z edge)
  [.62, .76, .9].forEach((y, i) => box(-.2, .2, y, y + .045, -.205, -.18, chairMat, g));
  [-.17, .17].forEach(z => box(-.2, .2, .15, .17, z - .01, z + .01, chairMat, g));
  [-.2, .2].forEach(x => box(x - .01, x + .01, .15, .17, -.2, .2, chairMat, g));
  return g;
}
const chairProto = makeChair(); const chairs = [];
for (let i = 0; i < 12; i++) {
  const x = 4.55 + i * .58 + .22;
  [[2.82, 0], [4.78, Math.PI]].forEach(([z, ry], side) => {
    const c = chairProto.clone(true); c.position.set(x, 0, z); c.rotation.y = ry + rr(-.05, .05); c.position.z += (side ? 1 : -1) * rr(0, .12); R.add(c); chairs.push({ x, z: c.position.z, side, g: c, i });
    if (i === 7 && side === 0) { const heart = new T.Mesh(new T.CircleGeometry(.03, 12), plain(0x2a1a0e, 1)); heart.position.set(0, KIT ? .832 : .83, KIT ? -.244 : -.17); heart.rotation.y = Math.PI; c.add(heart); c.userData.heart = true; }
  });
}
// the place settings, with Elenwë's swan napkins, and candles on silver sticks
function swan() {
  const g = new T.Group(); const w = plain(0xf6f2ea, .7);
  const body = new T.Mesh(new T.SphereGeometry(.05, 12, 8), w); body.scale.set(1, .6, 1.8); body.position.y = .03; g.add(body);
  const neck = new T.Mesh(new T.TorusGeometry(.045, .01, 6, 12, Math.PI * .95), w); neck.position.set(0, .075, .07); neck.rotation.set(0, Math.PI / 2, Math.PI * .1); g.add(neck);
  const head = new T.Mesh(new T.SphereGeometry(.014, 8, 6), w); head.position.set(0, .122, .11); g.add(head); const beak = new T.Mesh(new T.ConeGeometry(.006, .02, 5), plain(0xd8741e, .6)); beak.rotation.x = Math.PI / 2; beak.position.set(0, .118, .13); g.add(beak);
  g.traverse(m => { if (m.isMesh) m.castShadow = true; }); return g;
}
const swanProto = swan();
for (let i = 0; i < 12; i++) {
  const x = 4.55 + i * .58 + .22;
  [[3.62, 0], [4.38, Math.PI]].forEach(([z, ry], side) => {
    cyl(.125, .1, .018, 24, M.china, x, TY + .009, z); cyl(.07, .07, .006, 20, M.china, x, TY + .021, z, R);
    const cup = cyl(.03, .024, .07, 14, M.silver, x + .17, TY + .035, z + (side ? -.06 : .06));
    if (i % 2 === 0) { const sw = swanProto.clone(true); sw.position.set(x - .02, TY + .015, z + (side ? .14 : -.14)); sw.rotation.y = ry + .3; R.add(sw); }
    box(x - .22, x - .19, TY, TY + .004, z - .05, z + .05, M.silver);
  });
}
// silver candlesticks with melted stubs (they burn at night)
const tableCandles = [];
[4.9, 6.2, 7.6, 9.0, 10.3, 11.2].forEach((x, i) => { const z = 4.0 + (i % 2 ? .12 : -.12); const g = new T.Group(); g.position.set(x, TY, z); R.add(g);
  cyl(.04, .05, .02, 14, M.silver, 0, .01, 0, g); cyl(.012, .016, .26, 8, M.silver, 0, .15, 0, g); cyl(.032, .018, .03, 12, M.silver, 0, .29, 0, g); cyl(.012, .012, .09, 10, plain(0xe9dfc6, .6), 0, .35 + 0, 0, g);
  const f = H.flame(x, TY + .40, z, .07, { lit: true, light: i % 2 === 0, li: 1.6, dist: 5 }); tableCandles.push(f); });
// harvest centrepiece (it is autumn): pumpkins, apples, maple leaves, a bowl
(function () { const g = new T.Group(); g.position.set(8.0, TY, 4.0); R.add(g);
  [[0, 0, .15, 0xd8761e], [.22, .08, .1, 0xc4621a], [-.2, -.06, .11, 0xe0892a]].forEach(([x, z, r, c]) => { const p = new T.Mesh(new T.SphereGeometry(r, 14, 10), plain(c, .6)); p.scale.y = .78; p.position.set(x, r * .78, z); p.castShadow = true; g.add(p); const st = new T.Mesh(new T.CylinderGeometry(.01, .015, .04, 6), plain(0x4a3a1a)); st.position.set(x, r * 1.56, z); g.add(st); });
  for (let i = 0; i < 9; i++) { const a = new T.Mesh(new T.SphereGeometry(.035, 10, 8), plain([0xa83228, 0xc24a2a, 0xc7a232][i % 3], .45)); a.position.set(rr(-.3, .3), .035, rr(-.25, .25)); a.castShadow = true; g.add(a); }
  for (let i = 0; i < 18; i++) { const l = new T.Mesh(new T.CircleGeometry(.05, 5), new T.MeshStandardMaterial({ color: [0xb8431a, 0xd9852a, 0x9a3018, 0xe0a030][i % 4], roughness: .8, side: T.DoubleSide })); l.rotation.x = -Math.PI / 2 + rr(-.2, .2); l.position.set(rr(-.5, .5), .006 + rnd() * .01, rr(-.3, .3)); l.rotation.z = rnd() * 6; g.add(l); }
  const loaf = new T.Mesh(new T.SphereGeometry(.12, 14, 8), plain(0xb77b3a, .8)); loaf.scale.set(1.4, .6, .8); loaf.position.set(-.55, .06, .1); loaf.castShadow = true; g.add(loaf);
  box(-.7, -.4, 0, .02, -.08, .28, M.oak, g); })();
// the carafe and teaware
if (H.models.carafe) H.model('carafe', 6.8, TY, 3.75, { size: .28 });
if (H.models.teaset) H.model('teaset', 10.2, TY, 3.7, { size: .17 });
if (H.models.vase) H.model('vase', 5.6, TY, 4.1, { size: .22 });
// half-finished seating chart and an ink-stained menu card, at the east end
const chartTex = H.canvasTex(256, 192, (g, w, h) => { g.fillStyle = '#e6dac0'; g.fillRect(0, 0, w, h); g.strokeStyle = '#3a2a1a'; g.lineWidth = 1.5; g.strokeRect(24, 40, 208, 60); for (let i = 1; i < 8; i++) { g.beginPath(); g.moveTo(24 + i * 26, 40); g.lineTo(24 + i * 26, 100); g.stroke(); } g.fillStyle = '#3a2a1a'; g.font = '22px "Hand", cursive'; g.fillText('Midwinter Feast — seating', 18, 28); g.font = '15px "Hand", cursive'; ['Hesk.', 'Tobiah', 'Wren?', 'Elen.', 'Pip!', '??', '', ''].forEach((n, i) => g.fillText(n, 28 + i * 26, 74)); g.fillStyle = 'rgba(40,60,120,.55)'; g.beginPath(); g.arc(190, 130, 22, 0, 7); g.fill(); g.fillStyle = '#3a2a1a'; g.font = '17px "Hand", cursive'; g.fillText('(not Pip next to the soup)', 24, 160); });
const chart = new T.Mesh(new T.PlaneGeometry(.3, .22), new T.MeshStandardMaterial({ map: chartTex, roughness: .9 })); chart.rotation.x = -Math.PI / 2; chart.rotation.z = .25; chart.position.set(11.2, TY + .004, 3.7); R.add(chart);
const menu = new T.Mesh(new T.BoxGeometry(.1, .003, .14), plain(0xe6dcc3, .9)); menu.position.set(11.0, TY + .004, 4.3); menu.rotation.y = .4; R.add(menu); H.put(new T.SphereGeometry(.03, 8, 6), plain(0x15202c, .5), 11.04, TY + .008, 4.32).scale.y = .1;

// ---------------------------------------------------------------- the side hearth (south wall), a fire for the hall
const HX = 8.2;
box(HX - 1.25, HX - .65, 0, 3.4, 7.45, 8, M.stone); box(HX + .65, HX + 1.25, 0, 3.4, 7.45, 8, M.stone); box(HX - 1.25, HX + 1.25, 2.1, 3.4, 7.45, 8, M.stone);
box(HX - .65, HX + .65, 0, 2.1, 7.95, 8, plain(0x14100c, 1)); box(HX - .65, HX + .65, .0, .1, 7.5, 8, plain(0x2a241f, 1));
box(HX - 1.45, HX + 1.45, 1.45, 1.58, 7.35, 8, M.beam);  // oak mantel
box(HX - 1.5, HX + 1.5, 0, .05, 7.0, 8, M.stone);  // hearthstone
const logs = new T.Group(); R.add(logs); [[-.3, .15, .1], [.2, .12, -.15], [0, .26, 0]].forEach(([x, y, a], i) => { const l = new T.Mesh(new T.CylinderGeometry(.07, .08, .85, 8), plain(i === 2 ? 0x2a1a10 : 0x3a2616, .9)); l.rotation.set(0, a, Math.PI / 2); l.position.set(HX + x, .1 + y, 7.78); logs.add(l); });
const embers = new T.Mesh(new T.PlaneGeometry(1.0, .4), new T.MeshBasicMaterial({ color: 0xff6a20, transparent: true, opacity: .8 })); embers.rotation.x = -Math.PI / 2; embers.position.set(HX, .09, 7.8); R.add(embers);
const hearthFlames = [[-.28, .5], [-.1, .65], [.1, .6], [.28, .45], [0, .75]].map(([x, s]) => H.flame(HX + x, .14, 7.78, s, { lit: true }));
const hearthLight = new T.PointLight(0xff8a3a, 0, 14, 2); hearthLight.position.set(HX, .8, 7.1); R.add(hearthLight);
let hearthOn = true;
// a pair of brass fire dogs and a basket of logs
cyl(.03, .03, .45, 8, M.brass, HX - .55, .28, 7.7, R); cyl(.03, .03, .45, 8, M.brass, HX + .55, .28, 7.7, R);

// ---------------------------------------------------------------- the minstrel's gallery over the east door, with the self-playing lute
box(14.0, 16, GY - .28, GY, 0, 8, M.dark);
H.plane(1.9, 8, mat('oak', 1.2, { color: 0x8f7352, rough: .5 }), 15.05, GY + .002, 4, 0, R, -Math.PI / 2);
for (let i = 0; i < 6; i++) box(13.7, 14.0, GY - .6, GY - .28, .3 + i * 1.5, .5 + i * 1.5, M.dark);
function rail(x, z0, z1, y) { box(x - .05, x + .05, y + .95, y + 1.02, z0, z1, M.dark); box(x - .04, x + .04, y + .08, y + .14, z0, z1, M.dark); const n = Math.round((z1 - z0) / .14); for (let i = 0; i <= n; i++) cyl(.02, .024, .84, 8, M.dark, x, y + .53, z0 + (z1 - z0) * i / n); }
rail(14.04, .05, 6.55, GY);
// stair along the south wall, rising east to the gallery
const ST = { x0: 9.9, x1: 14.0, z0: 6.7, z1: 7.8 };
(function () { const n = 17, run = (ST.x1 - ST.x0) / n, rise = GY / n;
  for (let i = 0; i < n; i++) box(ST.x0 + i * run, ST.x0 + (i + 1) * run, 0, (i + 1) * rise, ST.z0, ST.z1, i % 2 ? M.oak : mat('oak', 1.2, { color: 0x947755, rough: .5 }));
  const len = Math.hypot(ST.x1 - ST.x0, GY); const hr = new T.Mesh(new T.BoxGeometry(len, .07, .07), M.dark); hr.position.set((ST.x0 + ST.x1) / 2, GY / 2 + .95, ST.z0 - .03); hr.rotation.z = Math.atan2(GY, ST.x1 - ST.x0); hr.castShadow = true; R.add(hr);
  for (let i = 0; i <= 12; i++) { const k = i / 12; cyl(.02, .024, .9, 8, M.dark, ST.x0 + (ST.x1 - ST.x0) * k, GY * k + .5, ST.z0 - .03); }
  const str = new T.Mesh(H.worldUV(new T.BoxGeometry(len, .3, .07)), M.dark); str.position.set((ST.x0 + ST.x1) / 2, GY / 2 - .12, ST.z0 - .03); str.rotation.z = Math.atan2(GY, ST.x1 - ST.x0); R.add(str); })();
// the lute, on a stand, strings humming
const lute = new T.Group(); lute.position.set(15.0, GY, 2.5); lute.rotation.y = -Math.PI / 2 - .3; R.add(lute);
box(-.25, .25, .42, .46, -.25, .25, M.dark, lute); [[-.2, -.2], [.2, -.2], [-.2, .2], [.2, .2]].forEach(([x, z]) => box(x - .02, x + .02, 0, .42, z - .02, z + .02, M.dark, lute));   // stool
const lutebody = new T.Mesh(new T.SphereGeometry(.2, 20, 14, 0, 6.283, 0, Math.PI), plain(0x8a5a2a, .35)); lutebody.scale.set(.55, 1, .9); lutebody.position.set(0, .88, 0); lutebody.rotation.set(-.3, 0, .15); lutebody.castShadow = true; lute.add(lutebody);
const luteneck = new T.Mesh(new T.BoxGeometry(.05, .55, .035), plain(0x2f1c10, .5)); luteneck.position.set(-.05, 1.25, -.06); luteneck.rotation.z = .15; luteneck.rotation.x = -.3; lute.add(luteneck);
const luteHead = new T.Mesh(new T.BoxGeometry(.07, .18, .04), plain(0x2f1c10, .5)); luteHead.position.set(-.11, 1.58, -.15); luteHead.rotation.set(-1.0, 0, .15); lute.add(luteHead);
const strings = [-.015, -.005, .005, .015].map(dx => { const s = new T.Mesh(new T.CylinderGeometry(.0015, .0015, .75, 4), plain(0xe6e0cc, .3)); s.position.set(dx - .04, 1.15, -.04); s.rotation.set(-.3, 0, .15); lute.add(s); return s; });
const luteGlow = new T.PointLight(0xffd9a0, 0, 3, 2); luteGlow.position.set(0, 1.3, .3); lute.add(luteGlow);
box(14.2, 14.35, GY, GY + .5, 7.2, 7.6, M.dark);  // a chest of music
// ---------------------------------------------------------------- the serving hatch and the kitchen door (west wall)
const hatchLeaf = new T.Group(); hatchLeaf.position.set(.04, 1.0, 5.2); R.add(hatchLeaf);
{ const m = new T.Mesh(H.worldUV(new T.BoxGeometry(.05, 1.0, 1.2)), M.oak); m.position.y = .5; m.castShadow = true; hatchLeaf.add(m); const kn = new T.Mesh(new T.SphereGeometry(.025, 8, 6), M.brass); kn.position.set(.04, .25, 0); hatchLeaf.add(kn); }
const kitchenGlow = new T.Mesh(new T.PlaneGeometry(1.2, 1.0), new T.MeshBasicMaterial({ color: 0x6a3a18 })); kitchenGlow.position.set(-.5, 1.5, 5.2); kitchenGlow.rotation.y = Math.PI / 2; R.add(kitchenGlow);
const kitchenLight = new T.PointLight(0xffa04a, 0, 5, 2); kitchenLight.position.set(.4, 1.5, 5.2); R.add(kitchenLight);
box(0, .08, 1.0 - .07, 1.0, 4.6, 5.8, M.dark); box(0, .08, 2.0, 2.07, 4.6, 5.8, M.dark);
{ const d = H.box(0, .09, 0, 2.2, 2.3, 3.7, M.panel); d.material = mat('door', 1.1, { color: 0x8a7660 }); const knob = H.put(new T.SphereGeometry(.035, 10, 8), M.brass, .13, 1.0, 3.4); }
let hatchOpen = 0, hatchTarget = 0;

// ---------------------------------------------------------------- the alcove: a small round room off the north wall
const AC = { x: 1.7, z: -2.4, r: 1.7, h: 2.7 };
const wallMatA = mat('plaster', 1.6, { color: 0xb5a590, rough: .95, side: T.BackSide });
function arcWall(a0, len, y0, y1) { const g = new T.CylinderGeometry(AC.r, AC.r, y1 - y0, 40, 1, true, a0, len); const m = new T.Mesh(g, wallMatA); m.position.set(AC.x, (y0 + y1) / 2, AC.z); m.receiveShadow = true; R.add(m); return m; }
// angle theta: x = sin(theta), z = cos(theta) about the centre; south is theta 0 (towards +z), north is PI.
const gapS = .55, gapN = .5;                     // half-widths (radians) of the arch and the window
arcWall(gapS, Math.PI - gapS - gapN, 0, AC.h);   // west... through to the north gap (theta from gapS to PI-gapN) is the +x side
arcWall(Math.PI + gapN, Math.PI - gapS - gapN, 0, AC.h);
arcWall(Math.PI - gapN, gapN * 2, 2.45, AC.h);   // lintel above the window
arcWall(-gapS, gapS * 2, 2.45, AC.h);            // (above the arch the hall wall carries it)
// the floor, and a velvet rug under the table
const af = new T.Mesh(new T.CircleGeometry(AC.r + .05, 40), M.floor); af.rotation.x = -Math.PI / 2; af.position.set(AC.x, .001, AC.z); af.receiveShadow = true; R.add(af); { const uv = af.geometry.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setXY(i, (uv.getX(i) - .5) * 3.5, (uv.getY(i) - .5) * 3.5); uv.needsUpdate = true; }
const rug = new T.Mesh(new T.CircleGeometry(1.0, 36), M.velvet); rug.rotation.x = -Math.PI / 2; rug.position.set(AC.x, .006, AC.z); rug.receiveShadow = true; R.add(rug);
// the dome painted with the stars as seen on the founding night
const domeTex = (() => { const t = H.mat('stars', 1).map; return t; })();
const dome = new T.Mesh(new T.SphereGeometry(AC.r, 40, 20, 0, 6.283, 0, Math.PI / 2), new T.MeshStandardMaterial({ map: domeTex, emissiveMap: domeTex, emissive: 0xffffff, emissiveIntensity: .55, side: T.BackSide, roughness: 1 })); dome.scale.y = 1.15; dome.position.set(AC.x, AC.h, AC.z); R.add(dome);
// an arched window onto the maple, in the north of the alcove
const aw = { w: 1.0, y0: .9, h: 1.55 }; const wz = AC.z - AC.r + .06;
H.windowView(aw.w, aw.h, AC.x, aw.y0 + aw.h / 2, AC.z - AC.r - .15, 0, paintCourt, { px: 100 });
box(AC.x - aw.w / 2 - .06, AC.x + aw.w / 2 + .06, aw.y0 - .06, aw.y0, AC.z - AC.r - .2, AC.z - AC.r + .35, M.stone);
box(AC.x - .015, AC.x + .015, aw.y0, aw.y0 + aw.h, AC.z - AC.r - .02, AC.z - AC.r + .02, M.iron);
// the walnut table for two, velvet chairs, candelabra of driftwood and silver
const AT = { x: AC.x, z: AC.z + .1 };
const atop = cyl(.5, .5, .04, 32, M.walnut, AT.x, .76, AT.z); cyl(.07, .1, .74, 14, M.walnut, AT.x, .37, AT.z); cyl(.3, .32, .04, 22, M.walnut, AT.x, .02, AT.z);
cyl(.52, .52, .006, 32, M.linen, AT.x, .785, AT.z);
function velvetChair(x, z, ry) { const g = new T.Group(); g.position.set(x, 0, z); g.rotation.y = ry; R.add(g); [[-.19, -.19], [.19, -.19], [-.19, .19], [.19, .19]].forEach(([a, b]) => cyl(.016, .012, .45, 8, M.walnut, a, .22, b, g)); H.rbox(.46, .09, .46, .04, M.velvet, 0, .49, 0, g); H.rbox(.44, .5, .08, .04, M.velvet, 0, .8, -.2, g); return g; }
const aChairs = [velvetChair(AT.x - .78, AT.z, Math.PI / 2), velvetChair(AT.x + .78, AT.z, -Math.PI / 2)];
const cand = new T.Group(); cand.position.set(AT.x, .785, AT.z); R.add(cand);
cyl(.07, .09, .03, 14, M.silver, 0, .015, 0, cand); cyl(.014, .02, .26, 8, plain(0x8a7a66, .9), 0, .15, 0, cand);
[[-.12, .22], [.12, .22], [0, .3]].forEach(([x, y], i) => { const arm = new T.Mesh(new T.TorusGeometry(.12, .008, 6, 14, Math.PI * .5), M.silver); arm.position.set(x * .5, y * .5 + .1, 0); arm.rotation.z = i === 0 ? Math.PI * .5 : i === 1 ? 0 : Math.PI * .25; cand.add(arm); });
const aCandles = [[-.14, .3, 0xe9dfc6, false], [.14, .3, 0xe9dfc6, false], [0, .36, 0x8fb0ff, true]].map(([x, y, c, blue]) => { cyl(.012, .012, .1, 10, plain(c, .6, 0, blue ? { emissive: 0x3050a0, emissiveIntensity: .35 } : {}), AT.x + x, .785 + y, AT.z, R); return H.flame(AT.x + x, .785 + y + .05, AT.z, .075, { lit: !blue, blue, light: true, li: blue ? 0 : 1.6, dist: 5 }); });
aCandles[2].light.color.set(0x6f9bff); aCandles[2].light.position.set(AT.x - .1, 1.15, AT.z - .05); aCandles[2].on = false; aCandles[2].k = 0;
// two plates, glasses and a swan
[-.2, .2].forEach((o, i) => { cyl(.11, .09, .015, 22, M.china, AT.x + (i ? .27 : -.27), .8, AT.z, R); cyl(.025, .02, .09, 12, plain(0xdde8ee, .1, 0, { transparent: true, opacity: .5 }), AT.x + (i ? .27 : -.27), .85, AT.z - .15, R); });
{ const sw = swanProto.clone(true); sw.position.set(AT.x - .3, .8, AT.z + .22); sw.rotation.y = .8; R.add(sw); }
// the alcove panel: silver writing that only blue candlelight shows
const panelTex = H.canvasTex(512, 256, (g, w, h) => { g.fillStyle = '#000'; g.fillRect(0, 0, w, h); g.fillStyle = '#fff'; g.font = '34px "Fell", serif'; g.textAlign = 'center'; ['Where the maple’s roots go down', 'and the old wren sleeps in stone,', 'the cold keeps what the warm forgot', 'and waits to be called its own.'].forEach((l, i) => g.fillText(l, w / 2, 70 + i * 48)); g.strokeStyle = '#fff'; g.lineWidth = 3; g.strokeRect(14, 14, w - 28, h - 28); g.beginPath(); g.moveTo(w / 2 - 40, 232); g.lineTo(w / 2 + 40, 232); g.stroke(); }, false);
const panelMat = new T.MeshStandardMaterial({ color: 0x6a5338, roughness: .6, emissive: 0xaec8ff, emissiveMap: panelTex, emissiveIntensity: 0 });
const panelAng = Math.PI * 1.5 + .05;   // the west side of the alcove (theta, x = sin)
const panelM = new T.Mesh(new T.PlaneGeometry(1.0, .55), panelMat); panelM.position.set(AC.x + Math.sin(panelAng) * (AC.r - .075), 1.25, AC.z + Math.cos(panelAng) * (AC.r - .075)); panelM.rotation.y = panelAng + Math.PI; R.add(panelM);
const panelFrame = new T.Mesh(new T.PlaneGeometry(1.12, .67), M.dark); panelFrame.position.set(AC.x + Math.sin(panelAng) * (AC.r - .06), 1.25, AC.z + Math.cos(panelAng) * (AC.r - .06)); panelFrame.rotation.y = panelM.rotation.y; R.add(panelFrame);
let blueLit = 0, blueTarget = 0;
const aLight = new T.PointLight(0xffb067, 0, 9, 2); aLight.position.set(AT.x, 1.9, AT.z); R.add(aLight);
// the velvet curtain across the arch
const curt = [-1, 1].map(s => { const m = new T.Mesh(new T.BoxGeometry(.85, 2.8, .1), M.velvet); m.position.set(1.7 + s * .43, 1.4, .12); m.castShadow = true; R.add(m); return m; });
box(.85, 2.55, 2.84, 2.9, .08, .2, M.dark); cyl(.02, .02, 1.8, 8, M.brass, 1.7, 2.84, .14, R).rotation.z = Math.PI / 2;
let curtainOpen = 0, curtainTarget = 0;

// ---------------------------------------------------------------- floating candles: they hang near the ceiling after sunset, drift, and come when called
const floaters = [];
(function () { const rows = [[3.2, 1.6], [3.2, 3.2], [3.2, 4.8], [3.2, 6.4]]; let k = 0;
  for (let ix = 0; ix < 10; ix++) for (let iz = 0; iz < 3; iz++) { const x = 3.6 + ix * 1.12 + rr(-.3, .3), z = 1.8 + iz * 2.2 + rr(-.4, .4), y = 5.2 + rr(-.25, .6);
    const g = new T.Group(); g.position.set(x, y, z); R.add(g); const h = .22 + rnd() * .12; const wax = plain(0xefe4c8, .55); const c = new T.Mesh(new T.CylinderGeometry(.018, .02, h, 10), wax); c.position.y = h / 2; g.add(c); const dr = new T.Mesh(new T.SphereGeometry(.02, 8, 6), wax); dr.scale.y = .5; dr.position.set(.01, h, .004); g.add(dr);
    const f = H.flame(x, y + h, z, .2, { lit: false });
    floaters.push({ g, f, h, home: new T.Vector3(x, y, z), cur: new T.Vector3(x, y, z), ph: rnd() * 6, a: k++ , job: 0 }); } })();
const hallLights = [[4.2, 5.3, 4], [8, 5.4, 4], [11.8, 5.3, 4], [6, 5.2, 1.8], [10, 5.2, 6.2]].map(p => { const L = new T.PointLight(0xffb868, 0, 13, 2); L.position.set(...p); R.add(L); return L; });
let gather = 0, gatherTarget = 0, beckoned = null;
function fcLit() { return H.S.tod === 'night' || H.S.tod === 'dawn' || S.candlesOn; }

// ---------------------------------------------------------------- things to do
// the garden door in the north wall, between the alcove arch and the first window: an oak door out to the Tree Court
(function () {
  box(3.3, 4.3, 0, 2.3, .0, .1, M.dark, R); box(3.4, 4.2, 0, 2.2, .02, .14, M.oak, R);
  [.5, 1.1, 1.7].forEach(y => box(3.4, 4.2, y - .03, y + .03, .13, .16, M.iron, R));
  box(4.05, 4.1, 1.0, 1.2, .15, .2, M.brass, R);
})();
const spawnHall = new T.Vector3(15.3, 0, 4);
function nearestChair() { const p = H.player; let best = null, d = 1e9; chairs.forEach(c => { const dd = Math.hypot(c.x - p.x, c.z - p.z); if (dd < d) { d = dd; best = c; } }); return best; }
function readChart() { H.readPage('<p class="date">Midwinter Feast, seating (unfinished)</p><ul><li>Mother Hesketh, at the head, near the kitchen door</li><li>Tobiah, beside her “so he stops sulking”</li><li>Wren? (crossed out, then written again, then crossed out)</li><li>Elenwë: “as far from the soup as I can arrange it”</li><li>Pip: “beside the fire, not beside the soup”</li><li>and a gap, where the pen was put down, and a ring from a cup</li></ul>'); H.found('chart', 'The half-finished seating chart is from a feast long past, and the ink is still wet at the bottom, somehow.', 'The seating chart: half-finished, from a feast long past. Pip is not to sit beside the soup.'); }
function readMenu() { H.readPage('<p class="date">Menu card, in a hand that has spilled ink on it</p><p><b>First</b><br>Leek and barley broth<br><b>Then</b><br>Roast squash with sage butter; salt cod and potatoes; the good bread<br><b>Then</b><br>Baked apples with cream, if the cream arrives<br><br><i>Kept, with all the others, for three hundred years of feasts.</i></p>'); H.found('menu', 'An ink-stained menu card. There are three hundred years of them, kept in a drawer.', 'The menu cards: kept for three hundred years of feasts.'); }
function playLute() {
  if (!H.A || !H.S.sound) { H.note('The lute’s strings stir, but the sound is off. (Press M.)', 3600); return; }
  if (S.lutePlaying) { S.lutePlaying = false; H.note('The lute settles with a last soft string.', 3200); return; }
  S.lutePlaying = true; S.luteStart = performance.now() / 1000; scheduleTune(); if (H.ss && H.ss.music && H.ss.music.duck) H.ss.music.duck(true);
  H.found('lute', 'The lute wakes and plays a folk tune by itself, unaided, with a faint buzz from the strings.', 'The self-playing lute in the minstrel’s gallery: it plays folk tunes at supper. (Songs heard: Wren’s Reel.)');
}
const D = (n) => 293.66 * Math.pow(2, n / 12);
const TUNE = [[0, .5], [3, .5], [7, .5], [3, .5], [5, .5], [7, .5], [10, 1], [7, .5], [5, .5], [3, .5], [0, 1], [-2, .5], [0, .5], [3, .5], [7, .5], [5, .5], [3, .5], [0, 1], [-2, .5], [-5, .5], [0, 1.5], [3, .5], [7, .5], [10, .5], [12, .5], [10, .5], [7, .5], [5, 1], [3, .5], [5, .5], [7, 1], [0, 2]];
function pluck(freq, when, vol) {
  const ctx = H.A.ctx, sr = ctx.sampleRate, n = Math.floor(sr * 1.4), buf = ctx.createBuffer(1, n, sr), d = buf.getChannelData(0), P = Math.max(2, Math.round(sr / freq));
  const ring = new Float32Array(P); for (let i = 0; i < P; i++) ring[i] = Math.random() * 2 - 1;
  let prev = 0; for (let i = 0; i < n; i++) { const j = i % P, v = ring[j]; d[i] = v; ring[j] = (v + prev) * .497; prev = v; }
  const s = ctx.createBufferSource(); s.buffer = buf; const g = ctx.createGain(); g.gain.value = vol; const lp = ctx.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 3200; s.connect(lp); lp.connect(g); g.connect(H.A.master); s.start(when);
}
function scheduleTune() { const ctx = H.A.ctx; let t = ctx.currentTime + .1; const beat = .38; TUNE.forEach(([n, d], i) => { pluck(D(n), t, .24); if (i % 4 === 0) pluck(D(n - 12), t, .18); t += d * beat; }); S.luteEnd = performance.now() / 1000 + (t - ctx.currentTime); }
function sitAt(c) { const sx = c.x, sz = c.z + (c.side ? .02 : -.02), face = c.side ? 0 : Math.PI; H.sit(sx, c.side ? c.z - .05 : c.z + .05, face, { x: sx, z: c.side ? 5.8 : 2.1 }, .52); H.sfx('cloth', .3, 1.6); H.note('You sit. The table runs away from you in candlelight. (W A S D to stand.)', 3800); }
const things = [
  // west: kitchen, east: hall
  { pos: new T.Vector3(.1, 1.2, 3.0), r: 2.4, cone: .62, label: 'go west to the Kitchen', on: () => H.player.y < 2, act: () => H.leaveTo('../kitchen/index.html' + H.carry('&from=dining'), 'The kitchen door is stuck: swollen with damp, or locked by someone with flour on their hands. (Not built yet.)') },
  { pos: new T.Vector3(15.9, 1.2, 4.0), r: 2.4, cone: .62, label: 'go east to the Entrance Hall', on: () => H.player.y < 2, act: () => H.leaveTo('../entrance-hall/index.html' + H.carry('&from=dining'), 'The door to the hall is stuck. (The Entrance Hall isn’t linked here.)') },
  { pos: new T.Vector3(3.85, 1.2, .2), r: 2.4, cone: .62, label: 'go out to the Tree Court', on: () => H.player.y < 2 && H.player.z > .1, act: () => H.leaveTo('../tree-court/index.html?from=dining', 'The garden door is stuck: damp has swollen it into its frame. Try again in a moment.') },
  { pos: new T.Vector3(.1, 1.5, 5.2), r: 2.3, cone: .6, label: () => hatchTarget ? 'slide the serving hatch shut' : 'slide the serving hatch up', on: () => H.player.y < 2, act: () => { hatchTarget = hatchTarget ? 0 : 1; H.sfx('drawer', .5, .9); if (hatchTarget) H.note('The hatch slides up on a smell of bread and woodsmoke, and a clatter of pans. “Not YET!” calls someone, kindly.', 5000); H.found('hatch', 'The serving hatch slides up onto the kitchen: warm light, and a voice telling you supper is not yet.', 'The serving hatch: it opens onto the kitchen, where supper is never quite ready.'); } },
  { pos: () => { const c = nearestChair(); return new T.Vector3(c.x, .8, c.z); }, r: 1.7, cone: .55, label: () => { const c = nearestChair(); return c.g.userData.heart ? 'sit in the chair with the carved heart' : 'sit at the table'; }, on: () => H.player.y < 2 && !H.S.seat, act: () => { const c = nearestChair(); sitAt(c); if (c.g.userData.heart) H.found('heart', 'Someone carved a small heart into the back of this chair, long ago.', 'The ladder-back chair with a carved heart.'); } },
  { pos: new T.Vector3(8.0, 1.2, 4.0), r: 3.4, cone: .3, label: () => S.food ? 'take another piece of bread' : 'take a piece of bread', on: () => H.player.y < 2, act: () => { S.food = (S.food || 0) + 1; H.sfx('cloth', .3, 1.2); H.note(S.food === 1 ? 'The bread is still warm, which is impossible, since no one is here. You eat it anyway.' : 'It’s very good bread.', 4000); } },
  { pos: new T.Vector3(9.4, TY, 4.05), r: 2.8, cone: .5, label: 'look at the scorch on the table', on: () => H.player.y < 2, act: () => { H.found('scorch', 'A scorch mark in the oak from the dragon-pepper incident.', 'The refectory table: seated forty students once. The burn near the middle is from the dragon-pepper incident.'); H.note('A scorch mark in the oak, the size of a dinner plate. Beside it, in very small letters: “NEVER AGAIN”.', 5200); } },
  { pos: new T.Vector3(11.2, TY, 3.7), r: 2.4, cone: .55, label: 'read the seating chart', on: () => H.player.y < 2, act: readChart },
  { pos: new T.Vector3(11.0, TY, 4.3), r: 2.2, cone: .55, label: 'read the menu card', on: () => H.player.y < 2, act: readMenu },
  { pos: new T.Vector3(8.2, .6, 7.7), r: 3.0, cone: .6, label: () => hearthOn ? 'bank down the hearth' : 'stoke the hearth', on: () => H.player.y < 2, act: () => { hearthOn = !hearthOn; hearthFlames.forEach(f => H.setFlame(f, hearthOn)); H.sfx(hearthOn ? 'wick' : 'blow', .5); H.note(hearthOn ? 'The side hearth catches, and the whole end of the room goes gold.' : 'The fire sinks to embers.', 3600); } },
  { pos: new T.Vector3(1.7, 1.3, .2), r: 2.8, cone: .55, label: () => curtainTarget ? 'draw the curtain across the alcove' : 'draw back the alcove curtain', on: () => H.player.y < 2 && H.player.z > .1, act: () => { curtainTarget = curtainTarget ? 0 : 1; H.sfx('cloth', .5, .8); if (curtainTarget) { H.note('The velvet draws back from the arch. Beyond it: a round room, painted stars, a table laid for two.', 4600); H.found('alcove', 'The velvet curtain draws back to show the alcove: round, small, and starry.', 'The alcove: a round room for dinners for two, behind a velvet curtain.'); } } },
  { pos: new T.Vector3(1.7, 1.2, -.4), r: 2.8, cone: .55, label: () => curtainTarget ? 'draw the curtain closed behind you' : 'draw the curtain closed', on: () => H.player.z < -.3 && H.player.z > -1.3, act: () => { curtainTarget = curtainTarget ? 0 : 1; H.sfx('cloth', .5, .8); } },
  { pos: () => nearestChair().g.position.clone().add(new T.Vector3(0, .8, 0)), r: 0, cone: 2, label: '', on: () => false, act: () => {} },
  { pos: () => new T.Vector3(AT.x, 1.2, AT.z), r: 2.3, cone: .35, label: () => gatherTarget ? 'send the candles back up' : 'invite the candles in for dinner', on: () => H.player.z < -.4, act: () => { gatherTarget = gatherTarget ? 0 : 1; S.candlesOn = true; H.setSun && 0; if (gatherTarget) { H.note('The floating candles come drifting down the hall, one after another, and gather over the little table.', 5200); H.found('candles', 'You call, and the floating candles gather over the alcove table.', 'The floating candles come when called, and gather over the alcove table. (A charm that only works after sunset... mostly.)'); } else H.note('The candles drift back up into the dark under the roof.', 3600); } },
  { pos: () => new T.Vector3(AT.x - .1, 1.15, AT.z - .05), r: 2.4, cone: .45, label: () => blueTarget ? 'snuff the blue candle' : 'light the blue moonwax candle', on: () => H.player.z < -.4, act: () => { blueTarget = blueTarget ? 0 : 1; H.setFlame(aCandles[2], !!blueTarget); H.sfx(blueTarget ? 'match' : 'blow', .6); if (blueTarget) setTimeout(() => { H.note('In the blue light the plain panel on the wall fills with silver writing: a little verse about roots and cold. A wine, hidden. Where the maple’s roots go down.', 7600); H.found('panel', 'Silver writing on the alcove panel: a verse that sounds like a cellar under the maple.', 'The alcove panel: blue candlelight shows silver writing, a riddle: “Where the maple’s roots go down / and the old wren sleeps in stone / the cold keeps what the warm forgot / and waits to be called its own.” (A hidden wine, in the cellar.)'); }, 1200); } },
  { pos: () => new T.Vector3(AT.x + (H.player.x < AT.x ? -.78 : .78), .8, AT.z), r: 1.8, cone: .55, label: 'sit down to dinner for two', on: () => H.player.z < -.4 && !H.S.seat, act: () => { const left = H.player.x < AT.x; H.sit(AT.x + (left ? -.68 : .68), AT.z, left ? -Math.PI / 2 : Math.PI / 2, { x: AT.x + (left ? -.4 : .4), z: AT.z + .95 }, .5); H.note('The alcove closes round you like a hand. Rain taps close on the one window.', 4600); } },
  { pos: new T.Vector3(AC.x, 2.4, AC.z), r: 4.5, cone: .78, label: 'look up at the stars', on: () => H.player.z < -.4, act: () => { H.found('dome', 'The painted dome shows the constellations as they stood on the founding night.', 'The alcove dome: painted with the stars as seen on the founding night.'); H.note('The founders painted the sky as it was the night they arrived. There is one star too many, low on the west side. Someone added it later.', 6000); } },
  { pos: new T.Vector3(15.1, GY + 1.0, 2.5), r: 2.5, cone: .5, label: () => S.lutePlaying ? 'quiet the lute' : 'wake the lute', on: () => H.player.y > 2, act: playLute },
  { pos: new T.Vector3(14.8, GY + 1.4, 7.2), r: 2.6, cone: .4, label: 'open the chest of music', on: () => H.player.y > 2, act: () => H.readPage('<p class="date">The lute’s song list</p><ul><li>Wren’s Reel <i>(heard)</i></li><li>The Supply Boat Is Late Again</li><li>Seven Candles, Eight Stairs</li><li>A Waltz for the Last Chair</li><li>The Dragon-Pepper Polka <i>(banned)</i></li></ul><p>It plays what it likes, according to the weather and who is eating.</p>') },
];
function wake() { H.found('table', 'The refectory table once seated all forty students.', 'The refectory table: oak, seven metres, once seated all forty students.'); }
things.push({ pos: new T.Vector3(8, TY, 4), r: 3.8, cone: .3, label: 'run a hand along the table', on: () => H.player.y < 2 && H.player.x > 4 && H.player.x < 12 && (H.player.z < 2.6 || H.player.z > 5.4), act: () => { wake(); H.sfx('cloth', .2, 1.3); H.note('Seven metres of oak, worn pale where forty elbows used to rest.', 4200); } });

// ---------------------------------------------------------------- frame, walkable, floor
H.setSun(new T.Vector3(-.5, .42, -1), 8, 4, 11, 2);
let lastFl = null, shafts = [];
function frame(dt, t) {
  // door-less things: hatch, curtain, gather
  hatchOpen = H.ease(hatchOpen, hatchTarget, 3, dt); hatchLeaf.position.y = 1.0 + H.smooth(hatchOpen) * 1.0; kitchenLight.intensity = hatchOpen * 3; kitchenGlow.material.color.setRGB(.6 + .1 * Math.sin(t * 4), .32, .12);
  curtainOpen = H.ease(curtainOpen, curtainTarget, 2.2, dt); const co = H.smooth(curtainOpen); curt[0].position.x = 1.7 - .43 - co * .6; curt[1].position.x = 1.7 + .43 + co * .6; curt[0].scale.x = curt[1].scale.x = 1 - co * .6;
  gather = H.ease(gather, gatherTarget, .8, dt);
  const lit = fcLit();
  floaters.forEach((f, i) => {
    const stagger = H.smooth(H.clamp((gather * 1.4 - (f.a % 8) * .06), 0, 1));
    const ax = AT.x + Math.cos(f.a * 2.4) * (.25 + (f.a % 5) * .09), az = AT.z + Math.sin(f.a * 2.4) * (.25 + (f.a % 5) * .09), ay = 2.15 + (f.a % 4) * .22;
    const hx = f.home.x + Math.sin(t * .35 + f.ph) * .22, hy = f.home.y + Math.sin(t * .5 + f.ph * 2) * .1, hz = f.home.z + Math.cos(t * .3 + f.ph) * .2;
    // when drifting from the hall to the alcove, go via the arch height
    f.cur.x = hx + (ax - hx) * stagger; f.cur.z = hz + (az - hz) * stagger; f.cur.y = hy + (ay - hy) * stagger + Math.sin(stagger * Math.PI) * .3;
    f.g.position.copy(f.cur); const sp = f.f.sp; sp.position.set(f.cur.x, f.cur.y + f.h, f.cur.z); H.setFlame(f.f, lit);
  });
  hallLights.forEach((L, i) => { const hx = [4.2, 8, 11.8, 6, 10][i], hz = [4, 4, 4, 1.8, 6.2][i]; const gx = AT.x + (i - 2) * .1, gz = AT.z + (i % 2) * .1; L.position.x = hx + (gx - hx) * gather; L.position.z = hz + (gz - hz) * gather; L.position.y = 5.3 - gather * 3; const g = H.smooth(gather); L.intensity = (lit ? 1 : 0) * (14 * (1 - g * .92) + (i === 0 ? 5 * g : 0)) * (.94 + .06 * Math.sin(t * 7 + i)); });
  aLight.intensity = (lit || gatherTarget ? 3.2 : 3.6) * (.95 + .05 * Math.sin(t * 6)); aCandles[0].on = aCandles[1].on = true;
  blueLit = H.ease(blueLit, blueTarget, 1.6, dt); panelMat.emissiveIntensity = blueLit * 1.1; aCandles[2].light.intensity = aCandles[2].k * 5;
  hearthLight.intensity = hearthOn ? 16 * (.9 + .1 * Math.sin(t * 9) * Math.sin(t * 5.3)) : .6; embers.material.opacity = hearthOn ? .85 : .25; embers.material.color.set(hearthOn ? 0xff6a20 : 0x7a2a10);
  tableCandles.forEach(f => { if (f.light) f.li = (lit || true) ? 1.6 : 0; });
  { const sh = H.clamp(H.cur.sun / 4, 0, 1) * (H.S.tod === 'night' ? 0 : 1); shafts.forEach(m => { m.visible = sh > .05; m.material.uniforms.intensity.value = .2 * sh; }); }
  // lute
  const now = performance.now() / 1000; const playing = S.lutePlaying && now < S.luteEnd; if (S.lutePlaying && !playing) { S.lutePlaying = false; if (H.ss && H.ss.music && H.ss.music.duck) H.ss.music.duck(false); }
  luteGlow.intensity = playing ? 1.4 + Math.sin(t * 14) * .4 : 0; strings.forEach((s, i) => { s.position.x = -.055 + (i - 1.5) * .01 + (playing ? Math.sin(t * 90 + i * 2) * .0016 : 0); });
}
function where() { const p = H.player; return p.y > 2 ? 'the minstrel’s gallery' : p.z < -.4 ? 'the alcove' : 'the Grand Dining Hall'; }
function inStair(x, z) { return x > ST.x0 - .05 && x < ST.x1 + .05 && z > ST.z0 && z < ST.z1; }
function walkable(x, z) {
  const p = H.player;
  if (H.S.seat) return false;
  if (p.y > 1.7) { if (inStair(x, z)) return true; return (x > 14.2 && x < 15.7 && z > .3 && z < 7.7) || (x > 13.9 && x < 15.7 && z > 6.7 && z < 7.7); }
  if (inStair(x, z)) { const was = inStair(p.x, p.z); if (!was && x > ST.x0 + .6) return false; return z > ST.z0 + .05 && z < ST.z1 - .05; }
  // the alcove
  if (z < .45) {
    if (z > -.7) return x > .95 && x < 2.45 && curtainOpen > .6 || (z > .2 && x > .3 && x < 15.7);
    const dx = x - AC.x, dz = z - AC.z; if (Math.hypot(dx, dz) > AC.r - .2) return false; if (Math.hypot(x - AT.x, z - AT.z) < .62) return false; return true;
  }
  if (x < .3 || x > 15.7 || z > 7.7) return false;
  if (x > 7.0 && x < 9.4 && z > 7.0) return false;         // hearth
  if (x > 4.1 && x < 11.9 && z > 2.25 && z < 5.55) return false;   // table and chairs
  if (x > ST.x0 - .05 && x < 14.0 && z > 6.5) return false;
  if (x < .6 && z > 4.5 && z < 5.9) return false;
  return true;
}
function floorY(x, z) {
  const p = H.player;
  if (inStair(x, z)) { const k = H.clamp((x - ST.x0) / (ST.x1 - ST.x0), 0, 1); return p.y > 1.7 && x > ST.x1 - .3 ? GY : GY * k; }
  return p.y > 1.7 && x > 14.0 ? GY : 0;
}
H.run({
  spawn: Q_spawn(), walkable, floorY, frame, where, things,
  journalIntro: '<p>Grand Dining Hall.</p>',
  room: 'dining', probeAt: [8, 2.6, 4],
  audioFrame(A, dt) { const p = H.player; const d = Math.hypot(p.x - HX, p.z - 7.8); A.set('fire', hearthOn ? .12 + .8 / (1 + d * d * .1) : .02); A.room(p.z < -.6 ? 'alcove' : 'dining'); A.window(p.z < -.6 ? Math.max(.3, p.z + 4) * 1 : Math.max(.3, p.z)); },
  onKit(kit) { shafts = [[2.4, [4.2, .1, 6.0]], [5.4, [7.4, .1, 6.2]], [8.4, [10.4, .1, 6.2]]].map(([dx, to]) => kit.addShaft({ from: new T.Vector3(dx + 3.4, 2.8, -.2), to: new T.Vector3(to[0] + 3.4, to[1], to[2]), size: [1.1, 2.6], intensity: 0 })); shafts.forEach(m => { m.visible = false; }); kit.addDust({ box: new T.Box3(new T.Vector3(3, .3, .3), new T.Vector3(14, 4.2, 7)), count: 320, axis: { from: new T.Vector3(8, 2.8, -.2), to: new T.Vector3(10.4, .1, 6.2), radius: 3.5 } }); },
  onBegin() { H.note(fcLit() ? 'Candles hang in the dark under the beams, and the hearth is lit. Nobody is eating.' : 'The hall is quiet. After sunset the candles would wake.', 4800); }
});
function Q_spawn() { const q = H.Q.get('at'); if (q === 'alcove') { return { x: 1.7, z: -.2, yaw: Math.PI, pitch: .0 }; } if (q === 'gallery') { return { x: 14.8, z: 4, yaw: Math.PI / 2, pitch: -.1 }; } if (H.Q.get('from') === 'tree-court') return { x: 3.85, z: 1.0, yaw: Math.PI, pitch: 0 }; if (H.Q.get('from') === 'kitchen') return { x: .9, z: 3.0, yaw: -Math.PI / 2, pitch: 0 }; return { x: 15.1, z: 4, yaw: Math.PI / 2, pitch: -.02 }; }
}
})();
