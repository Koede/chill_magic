/* The Entrance Hall (design bible 5.6, 14 x 11 m since 3 Dec 2026; it was 10 x 8). x runs west to east (0..W), z north to south (0..D).
 * North: arch to the Library, with the founders' portrait beside it. West: arch to the Dining Hall. East: arch to the cloister.
 * South: the great doors and two tall windows onto the sea terrace. The oak stair climbs the east side to the gallery. */
(function () {
'use strict';
const H = window.Halls, T = H.T, $ = H.$, mat = H.mat, plain = H.plain, box = H.box, put = H.put, cyl = H.cyl;
H.fontFaces();
H.loadModels(['lantern']).then(build);
function build() {
const R = H.room, Q = H.Q;
const W = 14, D = 11, CX = W / 2, CZ = D / 2;   // the hall's width (x) and depth (z), and its middle
const WH = 7.2, GY = 3.4, TH = .6;     // wall height, gallery floor height, wall thickness
const S = H.S;

// ---------------------------------------------------------------- materials
const M = {
  wall: mat('plaster', 2.4, { color: 0xc4bcae, rough: .95 }),
  floor: mat('slate', 1.6, { rough: .38, color: 0xbdb6ae, normal: 1.2 }),
  cedar: mat('oak', 1.0, { color: 0x6f5339, rough: .75 }),
  oak: mat('oak', 1.2, { color: 0x7d6040, rough: .6 }),
  dark: mat('oak', 1.2, { color: 0x4d3828, rough: .5 }),
  panel: mat('panel', 1.1, { color: 0x8a7664 }),
  door: mat('door', 1.2, { color: 0x9a8670 }),
  iron: mat('iron', 1, { color: 0x6f6a66, metal: .85, rough: .45 }),
  brass: mat('brass', .6, { metal: .9, rough: .3, color: 0xe2c58a }),
  stone: mat('stone', 1.8, { color: 0xb7b0a6 }),
  leather: mat('leather', .8, { color: 0xb08868 }),
  linen: mat('linen', .5, { color: 0xd8d0c2 }),
};
H.bakeEnv(0x3a3128);

// ---------------------------------------------------------------- floor with the brass compass rose
const floorMain = H.plane(W, D, M.floor, CX, 0, CZ, 0, R, -Math.PI / 2); floorMain.receiveShadow = true;
// floor mat UVs: PlaneGeometry uv 0..1; scale it to metres
(function () { const uv = floorMain.geometry.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * W, uv.getY(i) * D); uv.needsUpdate = true; })();
const roseTex = H.canvasTex(1024, 1024, (g, w, h) => {
  g.clearRect(0, 0, w, h); const c = w / 2; g.translate(c, c);
  const ring = (r, lw, col) => { g.strokeStyle = col; g.lineWidth = lw; g.beginPath(); g.arc(0, 0, r, 0, 7); g.stroke(); };
  const gold = '#cdaa66', dk = '#5d4720';
  ring(486, 10, gold); ring(462, 4, gold); ring(380, 6, gold); ring(360, 3, gold);
  for (let i = 0; i < 72; i++) { const a = i / 72 * 6.283, L = i % 6 === 0 ? 40 : 18; g.strokeStyle = gold; g.lineWidth = i % 6 === 0 ? 4 : 2; g.beginPath(); g.moveTo(Math.cos(a) * 380, Math.sin(a) * 380); g.lineTo(Math.cos(a) * (380 + L), Math.sin(a) * (380 + L)); g.stroke(); }
  const star = (n, R1, R2, fill, edge, off) => { g.beginPath(); for (let i = 0; i < n * 2; i++) { const a = i / (n * 2) * 6.283 + off, r = i % 2 ? R2 : R1; g.lineTo(Math.sin(a) * r, -Math.cos(a) * r); } g.closePath(); g.fillStyle = fill; g.fill(); g.strokeStyle = edge; g.lineWidth = 3; g.stroke(); };
  star(16, 340, 120, '#8c7340', dk, Math.PI / 16); star(8, 440, 70, '#cdaa66', dk, Math.PI / 8); star(4, 480, 60, '#e4c47c', dk, 0);
  ring(52, 8, gold); g.fillStyle = '#cdaa66'; g.beginPath(); g.arc(0, 0, 30, 0, 7); g.fill();
  g.fillStyle = '#4a381a'; g.font = 'bold 54px "Fell", serif'; g.textAlign = 'center'; g.textBaseline = 'middle';
  g.fillText('N', 0, -410); g.save(); g.fillStyle = '#4a381a'; g.fillText('S', 0, 410); g.fillText('E', 410, 0); g.fillText('W', -410, 0); g.restore();
  g.fillStyle = '#e8d49a'; g.beginPath(); g.moveTo(0, -500); g.lineTo(16, -440); g.lineTo(-16, -440); g.fill();
}, true);
const rose = new T.Mesh(new T.CircleGeometry(1.5, 64), new T.MeshStandardMaterial({ map: roseTex, transparent: true, metalness: .75, roughness: .32, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2 }));
rose.rotation.x = -Math.PI / 2; rose.position.set(CX, .006, CZ); rose.receiveShadow = true; R.add(rose);
// the needle: set so that it points to where the founders landed
const needle = new T.Group(); needle.position.set(CX, .03, CZ); needle.scale.setScalar(1.35); R.add(needle);
const nd = new T.Mesh(new T.ConeGeometry(.045, .9, 4), M.brass); nd.rotation.x = Math.PI / 2; nd.position.z = -.35; needle.add(nd);
const nd2 = new T.Mesh(new T.ConeGeometry(.045, .6, 4), M.iron); nd2.rotation.x = -Math.PI / 2; nd2.position.z = .25; needle.add(nd2);
const needleHub = cyl(.09, .09, .03, 16, M.brass, CX, .03, CZ);
let needleTarget = .4, needleAng = .4;

// ---------------------------------------------------------------- walls
const winH = [{ at: 3.2, w: 1.4 }, { at: 9.4, w: 1.4 }], WINH = 3.95;   // the two tall windows; their glass is WINH high
const sO = [{ at: CX - 1.2 + TH, w: 2.4, h1: 3.7, arch: true }].concat(winH.map(w => ({ at: w.at + TH, w: w.w, h0: 1.05, h1: 1.05 + WINH, arch: true })));
H.wall('x', -TH, W + TH, D, TH, WH, M.wall, sO.sort((a, b) => a.at - b.at));          // south
H.wall('x', -TH, W + TH, 0, -TH, WH, M.wall, [{ at: CX - 1.1 + TH, w: 2.2, h1: 3.0, arch: true }]); // north (library arch)
H.wall('z', 0, D, 0, -TH, WH, M.wall, [{ at: CZ - .9, w: 1.8, h1: 3.1, arch: true }, { at: .35, w: .9, h0: GY, h1: GY + 2.1 }]);   // west (dining arch, gallery door)
const EZ = 7.5;   // the cloister arch's middle, south of the stair's foot
H.wall('z', 0, D, W, TH, WH, M.wall, [{ at: EZ - .9, w: 1.8, h1: 3.1, arch: true }]);       // east (cloister arch)
const PX = 4.0, PW = 2.0, PH = 2.7, PY = .3;   // the founders' portrait, west of the library arch
// gable ends are the same plaster; stone plinth and wainscot
const wainRail = (x0, x1, y, z0, z1) => box(x0, x1, y, y + .07, z0, z1, M.dark);
function wainscot(axis, a, b, fixed, dir, gaps) {   // oak panelling 1.25 m high on the inside face; dir +1 means the room is on the + side of `fixed`
  let cur = a; const segs = []; gaps.sort((p, q) => p[0] - q[0]).forEach(g => { if (g[0] > cur) segs.push([cur, g[0]]); cur = Math.max(cur, g[1]); }); if (cur < b) segs.push([cur, b]);
  segs.forEach(([s0, s1]) => {
    if (axis === 'x') { const z0 = dir > 0 ? fixed : fixed - .06, z1 = z0 + .06; box(s0, s1, 0, 1.25, z0, z1, M.panel); box(s0, s1, 1.25, 1.31, dir > 0 ? fixed : fixed - .09, dir > 0 ? fixed + .09 : fixed, M.dark); box(s0, s1, 0, .12, dir > 0 ? fixed : fixed - .08, dir > 0 ? fixed + .08 : fixed, M.dark); }
    else { const x0 = dir > 0 ? fixed : fixed - .06; box(x0, x0 + .06, 0, 1.25, s0, s1, M.panel); box(dir > 0 ? fixed : fixed - .09, dir > 0 ? fixed + .09 : fixed, 1.25, 1.31, s0, s1, M.dark); box(dir > 0 ? fixed : fixed - .08, dir > 0 ? fixed + .08 : fixed, 0, .12, s0, s1, M.dark); }
  });
}
wainscot('x', 0, W, 0, 1, [[CX - 1.1, CX + 1.1], [PX - PW / 2 - .1, PX + PW / 2 + .1]]);            // north (the portrait hangs in the gap)
wainscot('x', 0, W, D, -1, [[CX - 1.2, CX + 1.2]].concat(winH.map(w => [w.at, w.at + w.w])));
wainscot('z', 0, D, 0, 1, [[CZ - .9, CZ + .9], [D - 2.8, D - .5]]);           // west (the settle stands where the gap is; panelling sits behind it)
wainscot('z', 0, D, W, -1, [[EZ - .9, EZ + .9], [.0, 4.9]]);
// stone door surrounds for the arches
function archSurround(axis, fixed, dir, at, w, h1, mat_) {
  const r = w / 2, sp = h1 - r, depth = .12;
  const g = new T.Shape(); g.moveTo(-r - .18, 0); g.lineTo(-r - .18, sp); g.absarc(0, sp, r + .18, Math.PI, 0, true); g.lineTo(r + .18, 0); g.lineTo(r, 0); g.lineTo(r, sp); g.absarc(0, sp, r, 0, Math.PI, false); g.lineTo(-r, 0); g.lineTo(-r - .18, 0);
  const geo = H.worldUV(new T.ExtrudeGeometry(g, { depth, bevelEnabled: false, curveSegments: 24 })); const m = new T.Mesh(geo, mat_ || M.stone); m.castShadow = m.receiveShadow = true;
  if (axis === 'x') { m.position.set(at + r, 0, fixed + (dir > 0 ? 0 : -depth)); } else { m.rotation.y = -Math.PI / 2; m.position.set(fixed + (dir > 0 ? depth : 0), 0, at + r); }
  R.add(m);
}
archSurround('x', 0, 1, CX - 1.1, 2.2, 3.0); archSurround('z', 0, 1, CZ - .9, 1.8, 3.1); archSurround('z', W, -1, EZ - .9, 1.8, 3.1);

// ---------------------------------------------------------------- hammerbeam roof (from a single giant cedar)
(function () {
  const v = (x, y, z) => new T.Vector3(x, y, z); const bm = (a, b, w, d) => H.beam(a, b, w, d, M.cedar);
  const RIDGE = 10.6, HB = WH - .45, HX = 3.5, TOP = 8.95;   // ridge, hammer beam height, hammer post x, collar height
  [1.4, 4.2, 6.9, 9.6].forEach(z => {
    const half = (s, x0) => {   // s = +1 left side, -1 right side (mirrored)
      const X = x => s > 0 ? x : W - x;
      bm(v(X(0), WH, z), v(X(CX), RIDGE, z), .34, .34);                  // principal rafter
      bm(v(X(0), HB, z), v(X(HX), HB, z), .36, .32);                     // hammer beam
      bm(v(X(HX), HB, z), v(X(HX), TOP, z), .28, .28);                   // hammer post
      bm(v(X(0), HB - 1.05, z), v(X(HX - .2), HB - .05, z), .24, .26);   // wall brace
      bm(v(X(HX), HB, z), v(X(CX - 1.0), TOP - .15, z), .22, .24);       // arch brace to the collar
      H.put(new T.SphereGeometry(.18, 12, 8), M.cedar, X(HX), HB - .15, z);   // carved pendant
    };
    half(1); half(-1); bm(v(HX, TOP, z), v(W - HX, TOP, z), .3, .3);    // collar
    box(-.1, .5, HB - 1.3, HB - 1.0, z - .15, z + .15, M.stone);  box(W - .5, W + .1, HB - 1.3, HB - 1.0, z - .15, z + .15, M.stone);   // corbels
  });
  // purlins, ridge, and the deck boards between
  [.35, .66].forEach(k => { const xx = CX * k, yy = WH + (RIDGE - WH) * k; box(xx - .09, xx + .09, yy - .1, yy + .1, .1, D - .1, M.cedar); box(W - xx - .09, W - xx + .09, yy - .1, yy + .1, .1, D - .1, M.cedar); });
  box(CX - .1, CX + .1, RIDGE - .22, RIDGE, .1, D - .1, M.cedar);
  box(CX - .1, CX + .1, TOP - .1, TOP + .12, 4.2, 6.9, M.cedar);   // the beam between two collars that the lantern's pulley hangs from
  const deckLen = Math.hypot(CX, RIDGE - WH), ang = Math.atan2(RIDGE - WH, CX);
  [1, -1].forEach(s => { const g = H.worldUV(new T.BoxGeometry(deckLen, .08, D)); const m = new T.Mesh(g, M.cedar); m.position.set(s > 0 ? CX / 2 : W - CX / 2, (WH + RIDGE) / 2 + .1, CZ); m.rotation.z = s > 0 ? ang : -ang; m.receiveShadow = true; m.castShadow = false; R.add(m); });
  // the wall plates overlap the walls' tops and the gables' feet, so no crack of sky shows along the seam
  box(-TH, .18, WH - .12, WH + .32, -TH, D + TH, M.cedar); box(W - .18, W + TH, WH - .12, WH + .32, -TH, D + TH, M.cedar); box(-TH, W + TH, WH - .12, WH + .32, -TH, .18, M.cedar); box(-TH, W + TH, WH - .12, WH + .32, D - .18, D + TH, M.cedar);   // cedar wall plates the trusses sit on
  // gable infill above the wall plate (the long walls already reach WH; fill the triangles at the ends with plaster)
  [-TH, D].forEach(zz => { const s = new T.Shape(); s.moveTo(-TH, WH - .1); s.lineTo(W + TH, WH - .1); s.lineTo(W + TH, WH); s.lineTo(CX, RIDGE + .1); s.lineTo(-TH, WH); s.lineTo(-TH, WH - .1); const gg = new T.ExtrudeGeometry(s, { depth: TH, bevelEnabled: false }); const m = new T.Mesh(gg, M.wall); m.position.set(0, 0, zz); m.castShadow = m.receiveShadow = true; R.add(m); });
  // the long walls need a triangle of roof boards over them too (deck planes already cover x 0..W), so the hall is closed.
})();

// ---------------------------------------------------------------- gallery along the north wall + the oak stair
const GALW = 1.4;
box(0, W, GY - .28, GY, 0, GALW, M.dark);                                         // gallery floor slab
const galFloor = H.plane(W, GALW, mat('oak', 1.2, { color: 0x9a7a54, rough: .5 }), CX, GY + .002, GALW / 2, 0, R, -Math.PI / 2);
for (let i = 0; i < 11; i++) box(.6 + i * 1.3, .8 + i * 1.3, GY - .6, GY - .28, .05, .3, M.dark);   // corbels
// balustrade with turned balusters
function railRun(x0, x1, z, y) { box(x0, x1, y + .95, y + 1.02, z - .07, z + .07, M.dark); box(x0, x1, y + .08, y + .14, z - .05, z + .05, M.dark);
  const n = Math.round((x1 - x0) / .13); for (let i = 0; i <= n; i++) { const x = x0 + (x1 - x0) * i / n; cyl(.022, .026, .84, 8, M.dark, x, y + .53, z); } }
// the stair: bottom at z=5.0, top at z=GALW, along the east wall
const SX0 = W - 2.1, SX1 = W - .3, SZB = 5.0, SZT = GALW + .1;
railRun(0, SX0 - .12, GALW, GY); [0.05, SX0 - .12].forEach(x => box(x - .06, x + .06, GY, GY + 1.02, GALW - .06, GALW + .06, M.dark));

(function () {
  const n = 18, run = (SZB - SZT) / n, rise = GY / n;
  for (let i = 0; i < n; i++) { const zf = SZB - i * run; box(SX0, SX1, i * rise, (i + 1) * rise, zf - run, zf, i % 1 ? M.oak : mat('oak', 1.2, { color: 0xa07f58, rough: .55 })); }
  [SX0 - .07, SX1].forEach(x => { // stringers, climbing with the stair
    const a = new T.Vector3(x + .035, 0, SZB), b = new T.Vector3(x + .035, GY, SZT); const len = Math.hypot(SZB - SZT, GY), ang = Math.atan2(GY, SZB - SZT);
    const m = new T.Mesh(H.worldUV(new T.BoxGeometry(.07, .3, len)), M.dark); m.position.set(x + .035, GY / 2 - .12, (SZB + SZT) / 2); m.rotation.x = Math.atan2(GY, SZB - SZT) * -1 + 0; m.rotation.x = -(Math.PI / 2 - Math.atan2(GY, SZB - SZT)) * 0 - Math.atan2(GY, SZB - SZT) * -1; m.rotation.x = Math.atan2(GY, SZB - SZT); m.castShadow = m.receiveShadow = true; R.add(m);
  });
  // handrail on the open (west) side, climbing
  const a = new T.Vector3(SX0 - .03, .95, SZB), b = new T.Vector3(SX0 - .03, GY + .95, SZT);
  const hr = new T.Mesh(new T.BoxGeometry(.07, .07, a.distanceTo(b)), M.dark); hr.position.copy(a).add(b).multiplyScalar(.5); hr.rotation.x = Math.atan2(GY, SZB - SZT); hr.castShadow = true; R.add(hr);
  for (let i = 0; i <= 12; i++) { const k = i / 12; cyl(.022, .026, .9, 8, M.dark, SX0 - .03, GY * k + .5, SZB + (SZT - SZB) * k); }
})();
// newel post with the wren (students rub its head for luck)
const newel = new T.Group(); newel.position.set(SX0 - .03, 0, SZB + .06); R.add(newel);
cyl(.08, .09, 1.3, 14, M.dark, 0, .65, 0, newel); cyl(.11, .11, .06, 14, M.dark, 0, 1.31, 0, newel);
const wrenM = plain(0x6b4a2c, .35, 0, { emissive: 0x2a1c0a, emissiveIntensity: 0 });
const wren = new T.Group(); wren.position.y = 1.34; newel.add(wren);
const wb = new T.Mesh(new T.SphereGeometry(.07, 14, 10), wrenM); wb.scale.set(1.25, 1, 1); wb.castShadow = true; wren.add(wb);
const wh = new T.Mesh(new T.SphereGeometry(.045, 12, 8), wrenM); wh.position.set(.09, .045, 0); wh.name = 'wrenhead'; wren.add(wh);
const wt = new T.Mesh(new T.ConeGeometry(.03, .1, 6), wrenM); wt.rotation.z = -Math.PI / 2 - .6; wt.position.set(-.12, .06, 0); wren.add(wt);
const wbk = new T.Mesh(new T.ConeGeometry(.012, .04, 5), plain(0x2a1a0c)); wbk.rotation.z = -Math.PI / 2; wbk.position.set(.15, .045, 0); wren.add(wbk);
wren.rotation.y = -.4;
H.blob(SX0 + 1.0, 4.0, 2.3, 4.4, .0, 0);

// ---------------------------------------------------------------- windows (south) and the sea behind them
function paintSea(g, w, h, sky) {
  const L = sky.light, rain = sky.rain; const col = c => '#' + c.getHexString();
  const grd = g.createLinearGradient(0, 0, 0, h * .62); grd.addColorStop(0, col(sky.top)); grd.addColorStop(1, col(sky.bottom)); g.fillStyle = grd; g.fillRect(0, 0, w, h);
  if (sky.tod === 'night') { for (let i = 0; i < 40; i++) { g.fillStyle = 'rgba(255,255,255,' + (.2 + rnd() * .5) * (1 - rain * .7) + ')'; g.fillRect(rnd() * w, rnd() * h * .4, 1.5, 1.5); } g.fillStyle = 'rgba(230,235,255,' + (.55 - rain * .3) + ')'; g.beginPath(); g.arc(w * .76, h * .16, w * .035, 0, 7); g.fill(); }
  // clouds
  for (let i = 0; i < 9; i++) { const cx = rnd() * w, cy = h * (.05 + rnd() * .35), cw = w * (.35 + rnd() * .5); const gr = g.createRadialGradient(cx, cy, 2, cx, cy, cw * .5); const c = rain > .5 || sky.tod !== 'gold' ? [90, 100, 112] : [250, 190, 140]; gr.addColorStop(0, 'rgba(' + c.map(v => v * (.35 + L * .7) | 0).join(',') + ',' + (.25 + rain * .3) + ')'); gr.addColorStop(1, 'rgba(0,0,0,0)'); g.fillStyle = gr; g.save(); g.translate(cx, cy); g.scale(1, .28); g.translate(-cx, -cy); g.fillRect(cx - cw, cy - cw, cw * 2, cw * 2); g.restore(); }
  // far headland and the sea
  const hy = h * .6; g.fillStyle = col(sky.bottom.clone().multiplyScalar(.55)); g.beginPath(); g.moveTo(0, hy); g.lineTo(w * .08, hy - 6); g.lineTo(w * .3, hy - 14); g.lineTo(w * .5, hy - 4); g.lineTo(w * .8, hy - 20); g.lineTo(w, hy - 4); g.lineTo(w, hy + 4); g.lineTo(0, hy + 4); g.fill();
  const sg = g.createLinearGradient(0, hy, 0, h); const s0 = sky.bottom.clone().multiplyScalar(.7).lerp(new T.Color(0x23343e), .5), s1 = new T.Color(0x16222a).multiplyScalar(.5 + L * .8); sg.addColorStop(0, col(s0)); sg.addColorStop(1, col(s1)); g.fillStyle = sg; g.fillRect(0, hy, w, h - hy);
  for (let i = 0; i < 70; i++) { const y = hy + 4 + Math.pow(rnd(), 1.5) * (h - hy - 4), len = 6 + (y - hy) * .35 * rnd(); g.strokeStyle = 'rgba(' + (sky.tod === 'gold' ? '255,200,140' : '190,205,215') + ',' + (.08 + .2 * L) + ')'; g.lineWidth = 1; g.beginPath(); g.moveTo(rnd() * w, y); g.lineTo(rnd() * w * 0 + 0, y); g.stroke(); const x = rnd() * w; g.beginPath(); g.moveTo(x, y); g.lineTo(x + len, y); g.stroke(); }
  if (sky.tod === 'gold') { const sg2 = g.createLinearGradient(w * .5, hy, w * .5, h); sg2.addColorStop(0, 'rgba(255,190,110,.55)'); sg2.addColorStop(1, 'rgba(255,190,110,0)'); g.fillStyle = sg2; g.fillRect(w * .35, hy, w * .3, h - hy); }
  // the lighthouse on the far point, its lamp turning
  const lx = w * .8, ly = hy - 24; g.fillStyle = '#2a2d33'; g.fillRect(lx - 4, ly, 8, 24); g.fillStyle = 'rgba(255,230,160,' + (.35 + .65 * (1 - L)) + ')'; g.beginPath(); g.arc(lx, ly - 2, 5 + (1 - L) * 7, 0, 7); g.fill();
  // terrace balustrade in the foreground, and rain
  g.fillStyle = col(new T.Color(0x3b3b3e).multiplyScalar(.3 + L)); g.fillRect(0, h * .9, w, h * .1); for (let x = 0; x < w; x += w / 18) g.fillRect(x, h * .8, 8, h * .12);
  g.fillRect(0, h * .78, w, 7);
  if (rain > 0) { g.strokeStyle = 'rgba(200,215,230,' + (.18 + rain * .18) + ')'; g.lineWidth = 1; const n = 40 + rain * 160; for (let i = 0; i < n; i++) { const x = rnd() * w, y = rnd() * h; g.beginPath(); g.moveTo(x, y); g.lineTo(x - 5 * rain, y + 22 + rain * 14); g.stroke(); } }
  g.fillStyle = 'rgba(8,10,14,' + (.55 * (1 - L)) + ')'; g.fillRect(0, 0, w, h);
}
const rnd = H.rnd;
winH.forEach(wd => {
  const cx = wd.at + wd.w / 2, y0 = 1.05, hh = WINH;
  H.windowView(wd.w, hh + .6, cx, y0 + (hh + .6) / 2, D + .5, Math.PI, paintSea, { px: 110 });
  // frame, mullions and transom
  box(wd.at - .05, wd.at + wd.w + .05, y0 - .06, y0 + .06, D - .1, D + .6, M.stone); box(wd.at, wd.at + wd.w, y0 + 1.8, y0 + 1.86, D + .2, D + .3, M.iron);
  box(cx - .025, cx + .025, y0 + .08, y0 + hh + .25, D + .2, D + .3, M.iron);
  [.6, 1.2, 2.4, 3.0, 3.6].forEach(dy => box(wd.at, wd.at + wd.w, y0 + dy, y0 + dy + .025, D + .22, D + .28, M.iron));
  box(wd.at - .03, wd.at + .03, y0, y0 + hh + .15, D + .2, D + .3, M.iron); box(wd.at + wd.w - .03, wd.at + wd.w + .03, y0, y0 + hh + .15, D + .2, D + .3, M.iron);
  // sill with a candle stub
  H.candle(cx - .25, y0 + .06, D + .1, .07, { lit: false, color: 0xcfc2a6, flame: .045 });
});

// ---------------------------------------------------------------- the great doors (doors to the sea terrace)
const doorL = new T.Group(), doorR = new T.Group(); doorL.position.set(CX - 1.2, 0, D + .04); doorR.position.set(CX + 1.2, 0, D + .04); R.add(doorL, doorR);
function leaf(g, dir) {
  const w = 1.2, h = 3.1; const body = new T.Mesh(H.worldUV(new T.BoxGeometry(w, h, .1)), M.door); body.position.set(dir * w / 2, h / 2, 0); body.castShadow = body.receiveShadow = true; g.add(body);
  [.55, 1.55, 2.55].forEach(y => { const st = new T.Mesh(new T.BoxGeometry(w * .86, .09, .03), M.iron); st.position.set(dir * w * .46, y, .065); g.add(st); const st2 = st.clone(); st2.position.z = -.065; g.add(st2); [.14, .5, .8].forEach(rv => { const rb = new T.Mesh(new T.SphereGeometry(.02, 6, 6), M.iron); rb.position.set(dir * w * (rv + .1), y, .085); g.add(rb); }); });
  const ring = new T.Mesh(new T.TorusGeometry(.09, .014, 8, 20), M.brass); ring.position.set(dir * (w - .14), 1.35, -.075); ring.castShadow = true; g.add(ring);
  const ring2 = ring.clone(); ring2.position.z = .075; g.add(ring2);
}
leaf(doorL, 1); leaf(doorR, -1);
// a dent from a storm-driven log, a century ago
(function () { const d = new T.Mesh(new T.SphereGeometry(.3, 14, 8), plain(0x2a1b10, .9)); d.scale.set(1, .6, .12); d.position.set(-.55, 1.8, -.06); doorR.add(d); })();
// the half-finished note, pinned to the inside of the door
const noteTex = H.canvasTex(256, 192, (g, w, h) => { g.fillStyle = '#e8dcc0'; g.fillRect(0, 0, w, h); for (let i = 0; i < 400; i++) { g.fillStyle = 'rgba(120,90,50,' + rnd() * .06 + ')'; g.fillRect(rnd() * w, rnd() * h, 2, 2); } g.fillStyle = '#3a2a1a'; g.font = '30px "Hand", cursive'; g.fillText('Gone to the beach —', 18, 62); g.fillText('back by tea.  T.', 26, 108); g.font = '22px "Hand", cursive'; g.fillStyle = 'rgba(58,42,26,.6)'; g.fillText('(do not let the cat out)', 24, 154); });
const noteM = new T.Mesh(new T.PlaneGeometry(.26, .2), new T.MeshStandardMaterial({ map: noteTex, roughness: .9 })); noteM.position.set(-.5, 1.62, -.056); noteM.rotation.set(0, Math.PI, .03); doorR.add(noteM);
const pin = new T.Mesh(new T.SphereGeometry(.012, 8, 8), plain(0xa02a2a, .4)); pin.position.set(-.5, 1.7, -.062); doorR.add(pin);
// a wreath of dried hops and maple (autumn)
(function () { const w = new T.Group(); w.position.set(.6, 2.6, -.075); w.rotation.y = Math.PI; doorL.add(w); const n = 26;
  for (let i = 0; i < n; i++) { const a = i / n * 6.283; const leaf = new T.Mesh(new T.SphereGeometry(.055, 6, 5), plain(i % 3 ? 0xa65a22 : (i % 3 === 0 ? 0x8d3a1c : 0xc98a2e), .8)); leaf.scale.set(1.4, 1, .45); leaf.position.set(Math.cos(a) * .24, Math.sin(a) * .24, 0); leaf.rotation.z = a + 1.4; w.add(leaf); }
  for (let i = 0; i < 14; i++) { const a = i / 14 * 6.283 + .2; const hop = new T.Mesh(new T.ConeGeometry(.03, .08, 6), plain(0xb7b36a, .8)); hop.position.set(Math.cos(a) * .24, Math.sin(a) * .24, .03); hop.rotation.z = a + 1.57; w.add(hop); }
  const rb = new T.Mesh(new T.TorusGeometry(.24, .01, 6, 24), plain(0x6a4a2a)); w.add(rb); })();
// the fanlight above the doors and the sea terrace beyond
H.windowView(2.4, 1.0, CX, 3.52, D + .32, Math.PI, paintSea, { px: 90 });
const terrace = H.windowView(9, 6, CX, 2.4, D + 4.5, Math.PI, paintSea, { px: 70, bare: true });
const porchMat = mat('stone', 1.4, { color: 0x888078 });
box(CX - 2.4, CX + 2.4, -.02, .01, D, D + 2.6, porchMat);   // the sea terrace stone, one step out
box(CX - 2.4, CX - 2.25, 0, 1.05, D + .1, D + 2.6, porchMat); box(CX + 2.25, CX + 2.4, 0, 1.05, D + .1, D + 2.6, porchMat); box(CX - 2.4, CX + 2.4, 0, 1.05, D + 2.45, D + 2.6, porchMat);
// beyond the threshold: rain falling on the terrace
const rainGeo = new T.BufferGeometry(); const RN = 420; const rp = new Float32Array(RN * 6); const rv = []; for (let i = 0; i < RN; i++) { const x = rnd() * 5 + CX - 2.5, z = D + .1 + rnd() * 2.6, y = rnd() * 5; rp.set([x, y, z, x, y - .5, z + .04], i * 6); rv.push(6 + rnd() * 4); }
rainGeo.setAttribute('position', new T.BufferAttribute(rp, 3)); const rainFx = new T.LineSegments(rainGeo, new T.LineBasicMaterial({ color: 0xaec0d4, transparent: true, opacity: .45, depthWrite: false })); rainFx.frustumCulled = false; R.add(rainFx);
// puddle blowing in under the doors in storms
const puddle = new T.Mesh(new T.CircleGeometry(1.4, 32), new T.MeshStandardMaterial({ color: 0x0a0c10, roughness: .04, metalness: .3, transparent: true, opacity: 0, depthWrite: false })); puddle.rotation.x = -Math.PI / 2; puddle.scale.set(1.6, .5, 1); puddle.position.set(CX, .012, D - .45); R.add(puddle);
let doorOpen = 0, doorTarget = 0;
const doorsThing = { pos: new T.Vector3(CX, 1.4, D - .1), r: 2.6, cone: .55, label: () => doorTarget ? 'close the great doors' : 'open the great doors', act: () => {
  doorTarget = doorTarget ? 0 : 1; H.sfx('door', .6); setTimeout(() => H.sfx('creak', .4), 400);
  H.note(doorTarget ? (S.rain === 3 ? 'The wind takes the doors and bangs them back. Rain blows in across the flags.' : 'The doors swing out onto the terrace, the sea and the cold salt air.') : 'You lean on the doors until the latch drops.', 4200);
  if (doorTarget) { H.found('doors', 'A dent in the left door, a hand deep, the size of a log.', 'Great doors: a dent from a storm-driven log, a century ago.'); setTimeout(showBoots, 1400); }
} };

// ---------------------------------------------------------------- the arches: dark recesses to the Library, the Dining Hall and the cloister
function archView(axis, x, z, w, h, col, glow) {
  const m = new T.Mesh(new T.PlaneGeometry(w + .1, h), new T.MeshBasicMaterial({ color: col })); R.add(m);
  if (axis === 'x') { m.position.set(x, h / 2, z); } else { m.position.set(x, h / 2, z); m.rotation.y = Math.PI / 2; } return m;
}
archView('x', CX, -TH + .05, 2.4, 3.0, 0x070504);   // library: dim
archView('z', -TH + .05, CZ, 2, 3.1, 0x070504);   // dining
archView('z', W + TH - .05, EZ, 2, 3.1, 0x050807); // cloister
// a warm glow spilling from the library arch and the dining arch (they are lit rooms, with fires)
const archLight = new T.PointLight(0xffa458, 0, 9, 2); archLight.position.set(CX, 1.5, 1.2); R.add(archLight);

const TOP_ = 8.95;   // the collar beams' height (the roof's TOP)
// ---------------------------------------------------------------- the lantern, winched on its chain
const LANTY = { up: 4.85, down: 1.75 }, CTOP = TOP_ - .15; let lanY = LANTY.up, lanTarget = LANTY.up;
const lan = new T.Group(); lan.position.set(CX, lanY, CZ); R.add(lan);
const lanModel = H.model('lantern', 0, 0, 0, { size: 1.0, lift: -.5, cast: false, parent: lan });
const chain = cyl(.014, .014, 1, 6, M.iron, CX, 6.5, CZ); const pulley = cyl(.11, .11, .06, 16, M.iron, CX, CTOP, CZ); pulley.rotation.x = Math.PI / 2;
const lanFlame = H.flame(CX, lanY - .15, CZ, .26, { light: true, li: 30, dist: 16, shadow: true });
const lanFlame2 = H.flame(CX, lanY - .12, CZ + .05, .18, {});
const lanGlow = new T.PointLight(0xffc27a, 0, 7, 2); R.add(lanGlow);
let lanLit = true; const lanBeam = new T.Mesh(new T.SphereGeometry(.12, 12, 8), new T.MeshBasicMaterial({ color: 0xffd9a0, transparent: true, opacity: .0 })); lan.add(lanBeam);
if (!lanModel) { const lbody = new T.Mesh(new T.CylinderGeometry(.14, .12, .4, 6), M.iron); lan.add(lbody); }
H.things.push(); // (populated below)

// ---------------------------------------------------------------- furniture
// oak settle with iron strapwork (west wall, south end) where generations waited for the supply boat
(function () {
  const g = new T.Group(); g.position.set(.42, 0, D - 1.65); R.add(g);
  box(-.2, .22, .42, .5, -.95, .95, M.oak, g); box(-.2, -.12, .5, 1.15, -.95, .95, M.oak, g);
  [-.92, .92].forEach(z => { box(-.2, .22, .12, 1.0, z - .04, z + .04, M.oak, g); }); box(-.2, .2, .12, .42, -.9, .9, M.dark, g);
  [-.5, 0, .5].forEach(z => box(-.13, -.1, .55, 1.1, z - .025, z + .025, M.iron, g));
  [.62, .85].forEach(y => box(-.13, -.1, y, y + .03, -.9, .9, M.iron, g));
  const cush = H.rbox(.4, .07, 1.7, .03, plain(0x5a2a26, .95), .02, .535, 0, g);
  H.blob(.55, D - 1.65, .9, 2.1, .5);
})();
// hall stand of bentwood ash with oilskin coats and wool scarves
const coats = new T.Group(); coats.position.set(2.2, 0, D - .6); R.add(coats);
cyl(.035, .05, 2.1, 10, M.dark, 0, 1.05, 0, coats); cyl(.2, .22, .06, 18, M.dark, 0, .03, 0, coats);
for (let i = 0; i < 6; i++) { const a = i / 6 * 6.283; const h = new T.Mesh(new T.CylinderGeometry(.012, .012, .24, 6), M.brass); h.position.set(Math.cos(a) * .12, 1.8 + (i % 2) * .1, Math.sin(a) * .12); h.rotation.set(Math.sin(a) * 1.0, 0, -Math.cos(a) * 1.0); coats.add(h); }
const coatCols = [0xb8902a, 0x3f5a3a, 0x2f3b4d];
const coatMeshes = coatCols.map((c, i) => { const a = i / 3 * 6.283 + .4; const m = new T.Mesh(new T.ConeGeometry(.28, 1.15, 12, 1, true), new T.MeshStandardMaterial({ color: c, roughness: .55, metalness: 0, side: T.DoubleSide })); m.position.set(Math.cos(a) * .22, 1.15, Math.sin(a) * .22); m.castShadow = true; m.rotation.y = -a; m.scale.set(.55, 1, 1); coats.add(m); return m; });
const scarf = new T.Mesh(new T.TorusGeometry(.12, .035, 8, 16), plain(0x8a2f2a, 1)); scarf.position.set(.1, 1.72, -.1); scarf.rotation.x = 1.2; coats.add(scarf);
H.blob(2.2, D - .6, .9, .9, .5);
const UX = CX + 1.95;   // the umbrella stand's x, right of the doors
// brass umbrella stand made from a salvaged ship's speaking tube, with umbrellas
const ums = new T.Group(); ums.position.set(UX, 0, D - .6); R.add(ums);
cyl(.15, .17, .75, 20, M.brass, 0, .375, 0, ums); const flare = cyl(.1, .15, .12, 20, M.brass, 0, .78, 0, ums);
[-.05, .04, 0].forEach((o, i) => { const u = new T.Group(); u.position.set(o * 2, .78, i * .05 - .03); u.rotation.set(i * .12 - .1, 0, o * 1.4); ums.add(u); cyl(.012, .012, .95, 6, M.dark, 0, .4, 0, u); const furl = new T.Mesh(new T.CylinderGeometry(.015, .05, .7, 8), plain([0x1f2a38, 0x3a1f26, 0x2c3a2a][i], .8)); furl.position.y = .55; u.add(furl); const hk = new T.Mesh(new T.TorusGeometry(.04, .012, 6, 12, Math.PI), M.dark); hk.position.set(.04, .9, 0); u.add(hk); });
H.blob(UX, D - .6, .6, .6, .5);
// boots and a dropped glove by the door, when someone comes in
const boots = new T.Group(); boots.position.set(CX + 1.1, 0, D - 1.5); boots.visible = false; R.add(boots);
[[-.1, 0], [.12, .22]].forEach(([x, z], i) => { const b = new T.Group(); b.position.set(x, 0, z); b.rotation.y = .4 + i * .4; boots.add(b); const mt = plain(0x1d2a1d, .5); const foot = new T.Mesh(new T.CapsuleGeometry(.07, .22, 4, 8), mt); foot.rotation.x = Math.PI / 2; foot.position.set(0, .08, .05); foot.castShadow = true; b.add(foot); const leg = new T.Mesh(new T.CylinderGeometry(.065, .075, .32, 10), mt); leg.position.set(0, .2, -.06); leg.castShadow = true; b.add(leg); const mud = new T.Mesh(new T.CylinderGeometry(.078, .078, .02, 10), plain(0x4a3822, 1)); mud.position.set(0, .06, .05); mud.scale.set(1.1, 1, 2.6); b.add(mud); });
const glove = new T.Mesh(new T.CapsuleGeometry(.03, .1, 4, 8), plain(0x7a4f2a, .95)); glove.rotation.set(Math.PI / 2, 0, .6); glove.position.set(CX + .6, .04, D - 1.3); glove.castShadow = true; glove.visible = false; R.add(glove);
const wetT = H.blob(CX + 1.1, D - 1.4, 1.4, 1, 0, 0);
let bootsShown = false; function showBoots() { if (bootsShown) return; bootsShown = true; boots.visible = true; glove.visible = true; wetT.material.opacity = .45; H.sfx('cloth', .3); H.note('Muddy boots and a dropped glove turn up by the door: someone has come in.', 4000); }
// guest book on a long oak console, with the sea-glass bowl (west wall, north end)
const cons = new T.Group(); cons.position.set(.38, 0, 1.9); R.add(cons);
box(-.2, .22, .78, .84, -.85, .85, M.oak, cons); [-.8, .8].forEach(z => { box(-.15, .17, 0, .78, z - .05, z + .05, M.dark, cons); }); box(-.17, .19, .22, .27, -.8, .8, M.dark, cons); box(-.19, .21, .78 - .12, .78, -.85, .85, M.dark, cons);
const book = new T.Group(); book.position.set(0, .84, -.35); book.rotation.y = .3; cons.add(book);
const cov = new T.Mesh(new T.BoxGeometry(.3, .045, .4), plain(0x4a2a22, .7)); cov.position.y = .022; cov.castShadow = true; book.add(cov); const pages = new T.Mesh(new T.BoxGeometry(.27, .03, .37), plain(0xe4d8bb, .9)); pages.position.y = .04; book.add(pages);
const quill = new T.Mesh(new T.CylinderGeometry(.004, .006, .26, 5), plain(0xe8e4dc, .5)); quill.rotation.set(0, .7, 1.4); quill.position.set(.22, .87, -.3); cons.add(quill);
// the sea-glass bowl
const bowl = new T.Group(); bowl.position.set(0, .84, .4); cons.add(bowl);
const bowlBody = new T.Mesh(new T.SphereGeometry(.16, 20, 12, 0, 6.283, Math.PI / 2, Math.PI / 2), plain(0x7a8f86, .15, 0, { transparent: true, opacity: .55, side: T.DoubleSide })); bowlBody.rotation.x = Math.PI; bowlBody.position.y = .15; bowl.add(bowlBody);
const sgc = [0x6fa89a, 0xa6c8b8, 0x4d7f8a, 0xe0d6a8, 0x8fb7c8, 0xb7d0c0]; for (let i = 0; i < 18; i++) { const a = rnd() * 6.28, r = rnd() * .11; const gem = new T.Mesh(new T.IcosahedronGeometry(.02 + rnd() * .014, 0), new T.MeshPhysicalMaterial({ color: sgc[i % 6], roughness: .35, transmission: 0, transparent: true, opacity: .85 })); gem.position.set(Math.cos(a) * r, .04 + rnd() * .04, Math.sin(a) * r); bowl.add(gem); }
H.blob(.4, 1.9, .7, 1.9, .4);
// sconces beside the arches
function sconce(x, y, z, ry) { const g = new T.Group(); g.position.set(x, y, z); g.rotation.y = ry; R.add(g); const arm = new T.Mesh(new T.BoxGeometry(.04, .04, .22), M.iron); arm.position.z = .1; g.add(arm); const cup = new T.Mesh(new T.CylinderGeometry(.05, .035, .04, 12), M.brass); cup.position.set(0, 0, .2); g.add(cup); const plate = new T.Mesh(new T.CylinderGeometry(.07, .07, .015, 14), M.brass); plate.rotation.x = Math.PI / 2; g.add(plate);
  const wx = x + Math.sin(ry) * .2, wz = z + Math.cos(ry) * .2; return H.candle(wx, y + .02, wz, .16, { light: true, li: 2.6, dist: 6, flame: .08 }); }
const sconces = [sconce(CX - 1.6, 2.2, .04, 0), sconce(CX + 1.6, 2.2, .04, 0), sconce(.04, 2.0, 2.4, Math.PI / 2)];

// ---------------------------------------------------------------- the founders' portrait (sleepy), and the passage behind it
function paintFounders(g, w, h, st) {   // st: 0 asleep, 1 eyes open, 2 yawning
  const bg = g.createLinearGradient(0, 0, 0, h); bg.addColorStop(0, '#2c2a26'); bg.addColorStop(1, '#14100c'); g.fillStyle = bg; g.fillRect(0, 0, w, h);
  const win = g.createLinearGradient(0, 0, w, 0); win.addColorStop(0, 'rgba(120,150,170,.0)'); win.addColorStop(.8, 'rgba(120,150,170,.35)'); win.addColorStop(1, 'rgba(120,150,170,.1)'); g.fillStyle = win; g.fillRect(0, 0, w, h * .55);
  g.fillStyle = 'rgba(40,60,70,.5)'; g.beginPath(); g.moveTo(w * .62, h * .5); g.lineTo(w * .7, h * .22); g.lineTo(w * .86, h * .25); g.lineTo(w * .92, h * .5); g.fill();
  const fig = (cx, top, rw, robe, skin, hair, kind) => {
    g.fillStyle = robe; g.beginPath(); g.moveTo(cx - rw, h); g.lineTo(cx - rw * .75, top + 170); g.quadraticCurveTo(cx, top + 120, cx + rw * .75, top + 170); g.lineTo(cx + rw, h); g.fill();
    const rg = g.createLinearGradient(cx - rw, 0, cx + rw, 0); rg.addColorStop(0, 'rgba(0,0,0,.45)'); rg.addColorStop(.5, 'rgba(255,255,255,.08)'); rg.addColorStop(1, 'rgba(0,0,0,.35)'); g.fillStyle = rg; g.fillRect(cx - rw, top + 150, rw * 2, h);
    g.fillStyle = skin; g.beginPath(); g.ellipse(cx, top + 70, 44, 56, 0, 0, 7); g.fill(); g.fillStyle = skin; g.fillRect(cx - 16, top + 110, 32, 30);
    const sh = g.createRadialGradient(cx + 14, top + 60, 6, cx, top + 70, 60); sh.addColorStop(0, 'rgba(255,230,190,.25)'); sh.addColorStop(1, 'rgba(30,10,0,.35)'); g.fillStyle = sh; g.beginPath(); g.ellipse(cx, top + 70, 44, 56, 0, 0, 7); g.fill();
    g.fillStyle = hair; g.beginPath(); g.ellipse(cx, top + 34, 48, 30, 0, Math.PI, 0); g.fill();
    if (kind === 'beard') { g.beginPath(); g.moveTo(cx - 40, top + 80); g.quadraticCurveTo(cx, top + 170, cx + 40, top + 80); g.quadraticCurveTo(cx, top + 100, cx - 40, top + 80); g.fill(); }
    if (kind === 'braid') { g.fillRect(cx + 38, top + 40, 16, 120); }
    if (kind === 'cap') { g.fillStyle = '#2d3a5a'; g.beginPath(); g.moveTo(cx - 52, top + 40); g.quadraticCurveTo(cx, top - 40, cx + 52, top + 40); g.fill(); }
    // eyes: open, or drowsy lids
    g.fillStyle = '#e8e0d0'; const ey = top + 66;
    [-18, 18].forEach(dx => { if (st === 1) { g.beginPath(); g.ellipse(cx + dx, ey, 8, 5, 0, 0, 7); g.fill(); g.fillStyle = '#2a1f14'; g.beginPath(); g.arc(cx + dx, ey, 3.2, 0, 7); g.fill(); g.fillStyle = '#e8e0d0'; } else { g.strokeStyle = '#2a1a0e'; g.lineWidth = 3; g.beginPath(); g.arc(cx + dx, ey - 2, 8, .2, Math.PI - .2); g.stroke(); } });
    g.strokeStyle = '#2a1a0e'; g.lineWidth = 3; g.beginPath(); g.moveTo(cx - 8, top + 92); if (st === 2) { g.fillStyle = '#4a1a14'; g.beginPath(); g.ellipse(cx, top + 94, 8, 11, 0, 0, 7); g.fill(); } else { g.quadraticCurveTo(cx, top + 96, cx + 8, top + 92); g.stroke(); }
  };
  fig(w * .5, h * .18, 150, '#3b2a2a', '#c99a76', '#e6e1d6', 'beard');   // Ansel Wren, the carpenter, with his plane
  fig(w * .2, h * .3, 120, '#2b3b3a', '#d2a888', '#2a1a12', 'braid');      // Ingrid Marrow, who carved the runes
  fig(w * .8, h * .3, 120, '#2a3350', '#b88e6c', '#8c8a86', 'cap');        // Corin Sallow, the star-reader
  g.fillStyle = '#c9a050'; g.fillRect(w * .43, h * .55, 52, 6); g.fillStyle = '#6a4a2a'; g.fillRect(w * .43, h * .55 + 6, 52, 10);
  g.strokeStyle = 'rgba(255,255,255,.15)'; g.lineWidth = 2; g.strokeRect(6, 6, w - 12, h - 12);
  g.fillStyle = '#c9a050'; g.font = '26px "Fell", serif'; g.textAlign = 'center'; g.fillText('A.W.        I.M.        C.S.', w / 2, h - 30);
  // old varnish: faint craquelure
  g.strokeStyle = 'rgba(0,0,0,.12)'; g.lineWidth = 1; for (let i = 0; i < 60; i++) { let x = rnd() * w, y = rnd() * h; g.beginPath(); g.moveTo(x, y); for (let j = 0; j < 4; j++) { x += rr(-18, 18); y += rr(-18, 18); g.lineTo(x, y); } g.stroke(); }
}
const rr = H.rr;
const portraitTex = H.canvasTex(512, 692, (g, w, h) => paintFounders(g, w, h, 0)); let portraitState = 0;
const repaint = st => { if (st === portraitState) return; portraitState = st; paintFounders(portraitTex.userData.canvas.getContext('2d'), 512, 692, st); portraitTex.needsUpdate = true; };
const portrait = new T.Group(); portrait.position.set(PX - PW / 2, PY, .06); R.add(portrait);   // pivots about its left edge
const pcanvas = new T.Mesh(new T.PlaneGeometry(PW, PH), new T.MeshStandardMaterial({ map: portraitTex, roughness: .5, metalness: 0 })); pcanvas.position.set(PW / 2, PH / 2, .0); pcanvas.castShadow = true; portrait.add(pcanvas);
const fr = (x0, x1, y0, y1) => { const m = new T.Mesh(H.worldUV(new T.BoxGeometry(x1 - x0, y1 - y0, .1)), M.brass); m.position.set((x0 + x1) / 2, (y0 + y1) / 2, .0); m.castShadow = true; portrait.add(m); };
fr(-.1, 0, -.1, PH + .1); fr(PW, PW + .1, -.1, PH + .1); fr(0, PW, PH, PH + .1); fr(0, PW, -.1, 0);
const gloss = new T.Mesh(new T.PlaneGeometry(PW, PH), new T.MeshPhysicalMaterial({ transparent: true, opacity: .05, roughness: .1, clearcoat: 1, depthWrite: false })); gloss.position.set(PW / 2, PH / 2, .03); portrait.add(gloss);
// the passage: a dark stair going down behind it
const pass = new T.Group(); R.add(pass); const hole = box(PX - PW / 2, PX + PW / 2, 0, PH + .3, -TH + .02, .0, plain(0x0b0907, 1), pass, { noCast: true });
for (let i = 0; i < 6; i++) box(PX - .8, PX + .8, -.18 * i, -.18 * i + .0, -.2 - i * .28, -.0 - i * .28 + 0, M.stone, pass);
const passLight = new T.PointLight(0xff9a4a, 0, 5, 2); passLight.position.set(PX, 1.2, -.3); R.add(passLight);
let passOpen = 0, passTarget = 0, portraitYawn = 0, portraitBlink = 0;
function speak(txt) {
  const t = txt.toLowerCase();
  const ok = (/ansel/.test(t) && /ingrid/.test(t) && /corin/.test(t)) || (/wren/.test(t) && /marrow/.test(t) && /sallow/.test(t)) || (/a\.?\s*w/.test(t) && /i\.?\s*m/.test(t) && /c\.?\s*s/.test(t));
  H.closeSay();
  if (ok) { passTarget = 1; repaint(1); H.sfx('creak', .6); H.sfx('door', .4); H.found('passage', 'The founders open their eyes and, with a sigh, swing aside on a hidden hinge. Behind them, a stair goes down.', 'Portrait passage: say the founders\' names (carved on the library hearth). A stair down to the courtyard.'); }
  else if (t.trim()) { repaint(2); H.note('“Mmm?” The portrait yawns. “Not quite. Try… all three. Gently.”', 4800); setTimeout(() => repaint(0), 2600); }
}
const portraitThing = { pos: new T.Vector3(PX, 1.6, .4), r: 3.4, cone: .6, label: () => passTarget ? 'look at the founders' : 'speak to the founders', on: () => H.player.y < 2, act: () => {
  if (passTarget) { H.note('“Mind the steps,” murmurs Ingrid, without opening her eyes.', 3800); return; }
  if (!H.S.askedP) { H.S.askedP = true; repaint(1); setTimeout(() => repaint(0), 2400); H.note('One eye opens. “Names,” the portrait mumbles. “If you’re asking politely… all of them.”', 5200); }
  H.openSay('Say the three founders’ names…', speak);
} };
const passThing = { pos: new T.Vector3(PX, .5, .0), r: 2.2, cone: .6, label: 'go down the hidden stair', on: () => passOpen > .8 && H.player.y < 2, act: () => H.leaveTo('../fountain-court/index.html' + H.carry('&from=hall'), 'The stair is dark and the door at the bottom is stuck fast. (The courtyard isn’t built yet.)') };

// ---------------------------------------------------------------- the first-floor gallery: a doorway to the wings (stuck for now)
const galDoor = { pos: new T.Vector3(.5, GY + 1.3, .8), r: 2.4, cone: .5, label: 'try the gallery door', on: () => H.player.y > 2, act: () => H.leaveTo('../headmaster/index.html?from=hall', 'The gallery door is stuck fast, swollen with damp. Try again in a moment.') };
// a few things on the gallery: a runner and an old bench
H.plane(1.0, W - 1, plain(0x5b2e2a, .95), CX, GY + .006, .75, 0, R, -Math.PI / 2).rotation.z = Math.PI / 2;
H.plane(W - 1, .9, plain(0x5b2e2a, .95), CX, GY + .006, .7, 0, R, -Math.PI / 2);
{ const gd = box(0, .06, GY, GY + 2.1, .35, 1.25, M.door); gd.position.x = .03; }

// ---------------------------------------------------------------- doors between rooms
const things = [
  doorsThing, portraitThing, passThing, galDoor,
  { pos: new T.Vector3(CX, 1.2, .1), r: 2.4, cone: .62, label: 'walk through to the Library', on: () => H.player.y < 2, act: () => H.leaveTo('../library/index.html' + H.carry('&from=hall'), 'The library doors are stuck: they hold fast against you. (The library isn’t linked yet.)') },
  { pos: new T.Vector3(.1, 1.2, CZ), r: 2.4, cone: .62, label: 'go west to the Dining Hall', on: () => H.player.y < 2, act: () => H.leaveTo('../dining-hall/index.html' + H.carry('&from=hall'), 'The dining hall door is stuck. (Not built yet.)') },
  { pos: new T.Vector3(W - .1, 1.2, EZ), r: 2.4, cone: .62, label: 'go east to the cloister', on: () => H.player.y < 2, act: () => H.leaveTo('../fountain-court/index.html' + H.carry('&from=hall'), 'The cloister door is stuck, swollen with damp. Try again in a moment.') },
  { pos: () => lan.position.clone().add(new T.Vector3(0, -.1, 0)), r: 3.4, cone: .55, label: () => lanTarget === LANTY.up ? 'lower the lantern on its chain' : 'raise the lantern', on: () => H.player.y < 2, act: () => { lanTarget = lanTarget === LANTY.up ? LANTY.down : LANTY.up; H.sfx('creak', .5, 1.4); H.found('lantern', 'The great hall lantern winches down on its chain, so it can be lit by hand.', 'The great lantern: it winches down on its chain. Candle stubs lie in the bottom of it, all of them the same height. It is never allowed to go out.'); } },
  { pos: () => new T.Vector3(CX, LANTY.down - .1, CZ), r: 2.2, cone: .5, label: () => lanLit ? 'snuff the lantern' : 'light the lantern', on: () => lanTarget === LANTY.down && Math.abs(lanY - LANTY.down) < .1, act: () => { lanLit = !lanLit; H.setFlame(lanFlame, lanLit); H.setFlame(lanFlame2, lanLit); H.sfx(lanLit ? 'wick' : 'blow', .6); if (!lanLit) H.note('The hall goes dim. (Someone will be cross if it stays dark.)', 3600); } },
  { pos: new T.Vector3(CX, .1, CZ), r: 2.0, cone: .0, label: 'stand on the compass rose', on: () => H.player.y < 2, act: () => { needleTarget = needleTarget > 0 ? -1.15 : .4; H.sfx('clink', .4, .7); H.found('rose', 'The brass needle swings round and settles: it points where the founders first landed.', 'The compass rose: set so its needle points to where the founders landed. It swings, whichever way you stand.'); } },
  { pos: new T.Vector3(SX0 - .03, 1.42, SZB + .06), r: 1.7, cone: .65, label: 'rub the wren’s head for luck', on: () => H.player.y < 2, act: () => { wrenM.emissiveIntensity = .6; H.sfx('cloth', .3, 1.5); H.found('wren', 'The wren’s head is worn smooth and shiny: generations of students have rubbed it for luck.', 'The newel wren: students have rubbed its head for luck until it shone.'); } },
  { pos: new T.Vector3(2.2, 1.3, D - .8), r: 2.0, cone: .6, label: () => S.coat ? 'hang the oilskin back up' : 'put on an oilskin', on: () => H.player.y < 2, act: () => { S.coat = !S.coat; coatMeshes[0].visible = !S.coat; H.sfx('cloth', .5); H.note(S.coat ? 'You shrug on the heavy yellow oilskin. It smells of salt and rope. Ready for the terrace.' : 'You hang the oilskin back on its hook, still dripping a little.', 4000); } },
  { pos: new T.Vector3(UX, .85, D - .7), r: 1.9, cone: .6, label: 'look at the umbrella stand', on: () => H.player.y < 2, act: () => { H.sfx('clink', .4, .6); H.found('speaking-tube', 'The umbrella stand is a brass ship’s speaking tube. Salvaged from a wreck. If you put your ear to the flare, you can hear the sea.', 'The umbrella stand: a ship’s speaking tube salvaged from a wreck.'); } },
  { pos: () => cons.position.clone().add(new T.Vector3(0, .95, -.35)), r: 1.9, cone: .6, label: 'open the guest book', on: () => H.player.y < 2, act: () => { openGuestBook(); } },
  { pos: () => cons.position.clone().add(new T.Vector3(0, .95, .4)), r: 1.9, cone: .6, label: 'take a piece of sea glass', on: () => H.player.y < 2, act: () => { S.glass = (S.glass || 0) + 1; H.sfx('clink', .35, 1.8); H.note(S.glass < 3 ? 'You pick out a piece of green sea glass, as smooth as a river stone. The bowl looks exactly as full as before.' : 'The bowl is still exactly as full. It never empties.', 4400); H.found('glass', 'The sea-glass bowl never empties, however many pieces you take.', 'The sea-glass bowl: it never empties.'); } },
  { pos: new T.Vector3(.7, .8, D - 1.7), r: 1.9, cone: .6, label: 'sit a moment on the settle', on: () => H.player.y < 2, act: () => { H.note('You sit where generations waited for the supply boat. The oak is worn to the shape of waiting.', 4400); H.found('settle', 'The settle, where generations waited for the supply boat.', 'The oak settle: the seat is worn to the shape of waiting.'); } },
];
function openGuestBook() {
  let signed = []; try { signed = JSON.parse(localStorage.getItem('wrenhaven.guestbook') || '[]'); } catch (e) {}
  const rows = [['1824, 3rd Oct', 'Landed in a gale. Lost one trunk and most of my pride. — M. Calloway, Bristol'], ['1851, 19th Mar', 'The tea was wonderful and the stair is steeper than it looks. — Ensign P. Dray'], ['1903, 2nd Jul', 'Three hours waiting on the settle for the boat. Nobody minded.'], ['1947, 14th Nov', 'Came for a week. Stayed for forty years. — H.'], ['1988, 22nd Jan', 'The wren says hello. (He did not say anything.)'], ['Last week', 'Mud on the boots. Mud on the floor. Sorry. — T.']];
  const mine = signed.map(s => ['You, ' + s, 'Here, and glad of it.']);
  const done = signed.length > 0;
  H.S.sign = () => { signed.push(new Date().toDateString().slice(4)); try { localStorage.setItem('wrenhaven.guestbook', JSON.stringify(signed)); } catch (e) {} };
  const html = '<p class="date">The guest book, two hundred years of it</p><ul>' + rows.concat(mine).map(r => '<li><i>' + r[0] + '</i><br>' + r[1] + '</li>').join('') + '</ul>' + (done ? '' : '<p><u>E signs it and closes it.</u></p>');
  H.readPage(html); H.S.onceSign = !done;
  H.found('guestbook', 'The guest book goes back two hundred years.', 'The guest book: signatures back two hundred years. The oldest are brown and the ink has gone to rust.');
  H.onClosePage = () => { if (H.S.onceSign) { H.S.onceSign = false; H.S.sign(); H.note('You write your name under the last entry and blot it with your sleeve.', 3600); } H.onClosePage = null; };
}

// ---------------------------------------------------------------- lights, sun and per-frame
H.setSun(new T.Vector3(-.55, .36, 1), CX, CZ, 11, 2);
const lanLightBase = lanFlame.light;
H.cfg = null;
let idle = 3 + Math.random() * 4, yawnT = 0, shafts = [];
function frame(dt, t) {
  // door
  doorOpen = H.ease(doorOpen, doorTarget, 2.2, dt); const ang = H.smooth(doorOpen) * 1.75;
  doorL.rotation.y = ang; doorR.rotation.y = -ang; doorL.position.z = doorR.position.z = D + .04;
  rainFx.visible = S.rain > 0 && (doorOpen > .02 || H.player.z > D - .8); rainFx.material.opacity = .25 + S.rain * .1;
  { const p = rainFx.geometry.attributes.position; for (let i = 0; i < RN; i++) { const k = i * 6, d = rv[i] * dt * (.7 + S.rain * .35); p.array[k + 1] -= d; p.array[k + 4] -= d; if (p.array[k + 1] < 0) { p.array[k + 1] += 5; p.array[k + 4] += 5; } } p.needsUpdate = true; }
  puddle.material.opacity = H.H_p = H.ease(puddle.material.opacity, (doorOpen > .6 && S.rain === 3) || bootsShown ? .55 : 0, 1, dt);
  // winch
  lanY = H.ease(lanY, lanTarget, 1.4, dt); lan.position.y = lanY + Math.sin(t * .6) * .006; lan.rotation.z = Math.sin(t * .7) * .012 * (lanY > 3 ? 1 : .3); lan.rotation.x = Math.cos(t * .5) * .008;
  const ctop = CTOP; chain.scale.y = Math.max(.01, ctop - lanY - .4); chain.position.y = lanY + .4 + (ctop - lanY - .4) / 2; chain.position.x = CX; chain.position.z = CZ;
  [lanFlame, lanFlame2].forEach((f, i) => { f.sp.position.set(CX, lan.position.y - .12 + i * .01, CZ + (i ? .03 : 0)); });
  lanFlame.light.position.set(CX, lan.position.y - .1, CZ);
  lanGlow.position.set(CX, lan.position.y - .1, CZ); lanGlow.intensity = 0; lanBeam.material.opacity = 0;
  // storm rattles
  if (S.rain === 3 && doorOpen < .1) { const r = Math.sin(t * 29) * Math.sin(t * 3.1) * Math.max(0, Math.sin(t * .4)); doorL.rotation.y = r * .004; doorR.rotation.y = -r * .004; }
  // fan the portrait: blink / doze
  idle -= dt; if (idle < 0 && !passTarget && portraitState === 0) { repaint(1); setTimeout(() => repaint(0), 900); idle = 7 + Math.random() * 12; if (Math.random() < .3) H.note('One of the founders shifts in the frame and mumbles something about tea.', 3000); }
  passOpen = H.ease(passOpen, passTarget, 1.6, dt); portrait.rotation.y = -H.smooth(passOpen) * 1.9; passLight.intensity = passOpen * 4;
  // compass needle
  needleAng = H.ease(needleAng, needleTarget, 1.1, dt); needle.rotation.y = needleAng + Math.sin(t * .8) * .01;
  wrenM.emissiveIntensity = H.ease(wrenM.emissiveIntensity, 0, .15, dt);
  // time-of-day dependent: library glow, candles
  archLight.intensity = 1.6;
  const c = H.cur; const bright = c.light;
  const sh = H.clamp(c.sun / 4, 0, 1) * (H.S.tod === 'night' ? 0 : 1); shafts.forEach(m => { m.visible = sh > .05; m.material.uniforms.intensity.value = .22 * sh * (1 - S.rain * .12); });
  H.dim = 1;   // lamps keep their strength in the day; the room just reads brighter
}
function where() { const p = H.player; return p.y > 2 ? 'the gallery' : (Math.hypot(p.x - CX, p.z - CZ) < 1.6 ? 'on the compass rose' : p.z > D ? 'the sea terrace' : 'the Entrance Hall'); }
function walkable(x, z) {
  const p = H.player;
  const inS = (xx, zz) => xx > SX0 - .08 && xx < SX1 + .08 && zz > SZT && zz < SZB + .45;
  if (p.y > 1.7) return (x > .3 && x < W - .3 && z > .25 && z < GALW - .22) || (x > SX0 && x < SX1 && z >= GALW - .3 && z < SZB + .3);
  if (inS(x, z)) { const was = inS(p.x, p.z); if (!was && z < SZB - .1) return false; return x > SX0 && x < SX1; }
  if (x < .35 || x > W - .35 || z < .3) return false;
  if (z > D - .25) { const open = doorOpen > .6 && x > CX - 1.1 && x < CX + 1.1; if (!open) return false; return z < D + 2.1 && x > CX - 2.0 && x < CX + 2.0; }
  if (x < 1.05 && z > D - 2.7 && z < D - .6) return false;           // the settle
  if (x < .85 && z > 1.0 && z < 2.8) return false;            // console
  if (Math.hypot(x - 2.2, z - (D - .6)) < .3) return false;        // hall stand
  if (Math.hypot(x - UX, z - (D - .6)) < .28) return false;
  if (Math.hypot(x - SX0, z - (SZB + .06)) < .16) return false;
  if (x > SX0 - .08 && z > 1.0 && z < 1.4 + .0) return false;    // under the stair's top landing
  if (x > SX0 - .12 && z < GALW) return false;
  if (x < .25 && z < 2) return false;
  return true;
}
function floorY(x, z) {
  const p = H.player;
  if (x > SX0 && x < SX1 && z < SZB + .35 && z > GALW - .3) { const k = H.clamp((SZB - z) / (SZB - SZT), 0, 1); return GY * k; }
  return p.y > 1.7 && z < GALW ? GY : 0;
}
H.run({
  spawn: { x: CX, z: D - 1.4, yaw: 0, pitch: .02 }, walkable, floorY, frame, where, things,
  journalIntro: '<p>Entrance Hall.</p>',
  room: 'entrance', probeAt: [CX, 2.4, CZ + .2],
  audioFrame(A, dt) { A.window(Math.max(.3, D - H.player.z)); },
  onKit(kit) { shafts = [[3.9, [6.7, .1, 6.2]], [10.1, [13.3, .2, 6.6]]].map(([wx, to]) => kit.addShaft({ from: new T.Vector3(wx, 3.2, D + .2), to: new T.Vector3(...to), size: [1.1, 2.4], intensity: 0 })); shafts.forEach(m => { m.visible = false; }); kit.addDust({ box: new T.Box3(new T.Vector3(.5, .2, .5), new T.Vector3(W - .5, 5.5, D - .5)), count: 380, axis: { from: new T.Vector3(3.9, 3.2, D + .2), to: new T.Vector3(6.7, .1, 6.2), radius: 1.4 } }); },
  onBegin() { H.note('The doors are barred, the lantern is lit, and rain is on all the windows.', 4800); }
});
}
})();
