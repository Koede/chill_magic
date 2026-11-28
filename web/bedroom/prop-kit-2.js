/* Prop kit, part 2: the things a person leaves lying about. Boots, slippers, a cloak, a scarf, an umbrella, spectacles, a sword in its scabbard,
 * a telescope, a globe, a trunk, a crate, rolled charts, bundles of drying herbs, an hourglass, tea tins, fire irons, a copper pan, a pot plant,
 * an ivy strand, a wall clock's case. Load after prop-kit.js; it adds to the same window.Props.create(...) result.
 * Every prop stands on y = 0 in metres, merged per material. "Front" (toes, labels, faces) is +z unless a prop says otherwise.
 */
(window.PropsExt = window.PropsExt || []).push(function (P, T) {
'use strict';
const { lathe, fillet, rbox, sweep, ellipsoid, curve, extrude } = P.geo, B = () => new P.Builder(), TAU = Math.PI * 2;
let _s = 977; const rnd = () => { _s = (_s * 1664525 + 1013904223) >>> 0; return _s / 4294967296; }, rr = (a, b) => a + (b - a) * rnd();
const V = (x, y, z) => new T.Vector3(x, y, z), lerp = (a, b, t) => a + (b - a) * t;

P.addMaterial('suede', { tex: 'leather_tan', tile: .35, rough: 1, tint: 0xd8b890 });
P.addMaterial('fleece', { tex: 'curly_teddy_natural', tile: .22, rough: 1 });
P.addMaterial('sole', { color: 0x1d130c, rough: .75 });
P.addMaterial('pinewood', { tex: 'rough_pine_door', tile: .5, rough: 1 });
P.addMaterial('ashwood', { tex: 'white_oak_veneer', tile: .6, tint: 0xd8b88c });
P.addMaterial('foliageD', { color: 0xffffff, rough: .65, vertexColors: true });
P.addMaterial('lens', { color: 0xdbe9e6, rough: .03, metal: .05, opacity: .22, noShadow: true });
P.addMaterial('steel', { color: 0xb9bcc2, rough: .28, metal: .85 });
P.addMaterial('rope', { color: 0xb39a6a, rough: 1 });
P.addMaterial('sand', { color: 0xdcbc7c, rough: 1 });
P.addMaterial('pot', { proc: 'glaze', color: 0xb4623e, rough: .8, tile: .3, nrm: .6 });

const dblCache = new Map();
const dbl = (name, mo) => { const m = P.material(name, mo); if (!dblCache.has(m)) { const c = m.clone(); c.side = T.DoubleSide; c.userData = Object.assign({}, m.userData); dblCache.set(m, c); } return dblCache.get(m); };

/* a surface through rings of 3D points (same count in each ring, ring[0] is not repeated). caps: close the two ends with fans */
function loft(rings, o) {
  o = o || {}; const n = rings[0].length, pos = [], uv = [], idx = [], nr = rings.length; let v = 0;
  for (let i = 0; i < nr; i++) { const r = rings[i]; if (i) { const a = rings[i - 1]; let dx = 0, dy = 0, dz = 0; for (const q of r) { dx += q[0]; dy += q[1]; dz += q[2]; } for (const q of a) { dx -= q[0]; dy -= q[1]; dz -= q[2]; } v += Math.hypot(dx, dy, dz) / n; }
    let per = 0; for (let j = 0; j < n; j++) { const a = r[j], b = r[(j + 1) % n]; per += Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]); }
    let u = 0; for (let j = 0; j <= n; j++) { const a = r[j % n]; pos.push(a[0], a[1], a[2]); uv.push(u, v); const b = r[(j + 1) % n]; u += Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]); } }
  const w = n + 1;
  for (let i = 0; i < nr - 1; i++) for (let j = 0; j < n; j++) { const a = i * w + j, b = a + 1, c = a + w, d = c + 1; if (o.flip) idx.push(a, b, c, b, d, c); else idx.push(a, c, b, b, c, d); }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals();
  const nm = g.attributes.normal; for (let i = 0; i < nr; i++) { const a = i * w, b = a + n, x = nm.getX(a) + nm.getX(b), y = nm.getY(a) + nm.getY(b), z = nm.getZ(a) + nm.getZ(b), l = Math.hypot(x, y, z) || 1; nm.setXYZ(a, x / l, y / l, z / l); nm.setXYZ(b, x / l, y / l, z / l); }
  return g;
}
/* a flat or curved sheet from a function of (u, v) both 0..1: fn returns [x, y, z]; uv is in metres from sw x sh */
function sheet(nx, ny, fn, sw, sh, flip) {
  const pos = [], uv = [], idx = [];
  for (let j = 0; j <= ny; j++) for (let i = 0; i <= nx; i++) { const p = fn(i / nx, j / ny); pos.push(p[0], p[1], p[2]); uv.push(i / nx * sw, j / ny * sh); }
  for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) { const a = j * (nx + 1) + i, b = a + 1, c = a + nx + 1, d = c + 1; if (flip) idx.push(a, b, c, b, d, c); else idx.push(a, c, b, b, c, d); }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals(); return g;
}
/* a leaf blade pointing along +y from the origin: len, widest width, how far it curls over, saw-tooth edge */
function leaf(len, wid, curl, saw) {
  return sheet(4, 9, (u, v) => { const x0 = u * 2 - 1, pr = Math.sin(Math.PI * Math.pow(v, .72)) * (1 - .25 * v), sw = saw ? 1 - saw * (.5 + .5 * Math.cos(v * 26)) : 1, x = x0 * wid * .5 * pr * sw;
    return [x, v * len * (1 - .12 * v * v), -curl * len * v * v + Math.abs(x) * .55 - .0]; }, wid, len);
}
/* a lobed ivy leaf, flat, base at the origin pointing +y */
function ivyLeaf(s) {
  const sh = new T.Shape(); sh.moveTo(0, 0); sh.bezierCurveTo(.5, -.05, .9, .25, .62, .5); sh.bezierCurveTo(.9, .55, .8, .85, .38, .75); sh.bezierCurveTo(.4, .95, .2, 1.1, 0, 1.3);
  sh.bezierCurveTo(-.2, 1.1, -.4, .95, -.38, .75); sh.bezierCurveTo(-.8, .85, -.9, .55, -.62, .5); sh.bezierCurveTo(-.9, .25, -.5, -.05, 0, 0);
  const g = new T.ShapeGeometry(sh, 4), p = g.attributes.position, uv = g.attributes.uv; for (let i = 0; i < p.count; i++) { const x = p.getX(i) * s * .5, y = p.getY(i) * s * .5; p.setXYZ(i, x, y, -Math.abs(x) * .35); uv.setXY(i, x, y); }
  g.computeVertexNormals(); return g;
}
/* a smooth closed outline from rough corner points (x, z): a THREE.Shape whose y is -z, ready to extrude and lay flat with rotateX(-PI/2) */
const outline = pts => { const c = new T.CatmullRomCurve3(pts.map(p => V(p[0], -p[1], 0)), true, 'catmullrom', .5), q = c.getPoints(56).map(v => new T.Vector2(v.x, v.y)); return new T.Shape(q); };
const LM = { tile: .17, nrm: .3 };
const tintOf = (c, k) => { const o = new T.Color(c); o.multiplyScalar(k); return o.getHex(); };

/* ---------------------------------------------------------------- footwear */
/* an ankle or knee boot standing on its sole, toes to +z. o: h shaft height (.2), color, lace (true), strap (false), mat */
P.boot = function (o) {
  o = o || {}; const b = B(), H = o.h || .22, c = o.color !== undefined ? o.color : 0x4a3024, mat = o.mat || 'leather', lace = o.lace !== false; _s = 41;
  const foot = [[.158, .032, .008, .016], [.14, .036, .027, .026], [.11, .041, .043, .034], [.07, .046, .05, .041], [.02, .053, .051, .048], [-.03, .065, .05, .061], [-.07, .076, .048, .066]];
  const sh = outline([[0, .168], [.032, .158], [.054, .12], [.06, .05], [.052, -.02], [.044, -.07], [.04, -.115], [0, -.13], [-.04, -.115], [-.044, -.07], [-.052, -.02], [-.06, .05], [-.054, .12], [-.032, .158]]);
  const sole = extrude(sh, .02, .004, 6); sole.rotateX(-Math.PI / 2);
  b.add(sole, 'sole', { p: [0, .012, 0] });
  b.add(rbox(.078, .026, .07, .006, 2), 'sole', { p: [0, .033, -.082] });
  const ring = (z, cy, rx, ry) => { const r = []; for (let j = 0; j < 20; j++) { const a = j / 20 * TAU; r.push([Math.cos(a) * rx, Math.max(.026, cy + Math.sin(a) * ry), z]); } return r; };
  b.add(loft(foot.map(f => ring(f[0], f[1], f[2], f[3])), { caps: true }), mat, { tint: c, mo: LM });
  const shaft = [], steps = 10; for (let i = 0; i <= steps; i++) { const t = i / steps, y = lerp(.05, H, t), cz = lerp(-.04, -.036, t), rx = lerp(.047, o.knee ? .052 : .045, t) * (1 + .03 * Math.sin(t * 7)), rz = lerp(.05, .047, t), r = [];
    for (let j = 0; j < 20; j++) { const a = j / 20 * TAU; r.push([Math.cos(a) * rx, y, cz + Math.sin(a) * rz]); } shaft.push(r); }
  b.add(loft(shaft), mat, { tint: c, mo: LM });
  const cap = new T.CircleGeometry(.04, 16); cap.rotateX(-Math.PI / 2); b.add(cap, { color: 0x2a1c14, rough: 1 }, { p: [0, H - .015, -.036] });
  const cuff = lathe(fillet([[.043, 0], [.049, .002, .004], [.0505, .016], [.047, .026, .006], [.043, .026]]), 24); b.add(cuff, mat, { p: [0, H - .012, -.036], s: [1, 1, 1.07], tint: tintOf(c, 1.12), mo: LM });
  const tab = sweep(curve([[0, H - .014, -.086], [0, H + .02, -.092], [0, H + .03, -.075], [0, H - .005, -.082]]), .004, 6, 10, { ry: .0075 }); b.add(tab, mat, { tint: tintOf(c, .8), mo: LM });
  const toe = ellipsoid(.047, .03, .06, 16, 10); b.add(toe, mat, { p: [0, .036, .098], tint: tintOf(c, 1.05), s: [1, 1, .9], mo: LM });
  if (lace) { const eyes = []; for (let i = 0; i < 6; i++) { const z = lerp(.05, -.012, i / 5), y = lerp(.074, .094, i / 5); eyes.push([z, y]); }
    eyes.forEach(([z, y]) => [-1, 1].forEach(s => b.add(ellipsoid(.0038, .0038, .0038, 6, 4), 'brass', { p: [s * .014, y + .002, z] })));
    for (let i = 0; i < 5; i++) { const [z0, y0] = eyes[i], [z1, y1] = eyes[i + 1]; b.add(sweep(curve([[-.014, y0 + .004, z0], [0, (y0 + y1) / 2 + .008, (z0 + z1) / 2], [.014, y1 + .004, z1]]), .0016, 5, 6), { color: 0xd9cdb0, rough: 1 });
      b.add(sweep(curve([[.014, y0 + .004, z0], [0, (y0 + y1) / 2 + .008, (z0 + z1) / 2], [-.014, y1 + .004, z1]]), .0016, 5, 6), { color: 0xd9cdb0, rough: 1 }); }
    b.add(sweep(curve([[-.014, .099, -.012], [-.02, .12, -.03], [-.01, .122, -.04]]), .0016, 5, 6), { color: 0xd9cdb0, rough: 1 }); b.add(sweep(curve([[.014, .099, -.012], [.02, .12, -.03], [.012, .122, -.044]]), .0016, 5, 6), { color: 0xd9cdb0, rough: 1 });
    const tongue = rbox(.04, .008, .09, .003, 2); b.add(tongue, mat, { p: [0, .082, .02], r: [-.42, 0, 0], tint: tintOf(c, .9), mo: LM }); }
  if (o.strap) for (const y of [H * .42, H * .72]) { const r = lathe([[.0475, 0], [.0495, .003], [.0495, .014], [.0475, .017]], 24); b.add(r, mat, { p: [0, y, -.036], s: [1, 1, 1.07], tint: tintOf(c, .85), mo: LM }); b.add(rbox(.016, .02, .006, .002, 1), 'brass', { p: [.0, y + .008, .021] }); }
  const g = b.build('boot'); g.userData.height = H; return g;
};
/* a sheepskin-trimmed mule slipper, toes to +z */
P.slipper = function (o) {
  o = o || {}; const b = B(), c = o.color !== undefined ? o.color : 0xb88858; _s = 53;
  const sh = outline([[0, .128], [.032, .12], [.049, .08], [.052, .02], [.044, -.04], [.04, -.085], [0, -.102], [-.04, -.085], [-.044, -.04], [-.052, .02], [-.049, .08], [-.032, .12]]);
  const sole = extrude(sh, .014, .003, 6); sole.rotateX(-Math.PI / 2); b.add(sole, 'sole', { p: [0, .007, 0] });
  const bed = extrude(sh, .008, .002, 6); bed.rotateX(-Math.PI / 2); b.add(bed, 'fleece', { p: [0, .018, 0], s: [.9, 1, .9] });
  const vamp = ellipsoid(.048, .042, .082, 20, 12); b.add(vamp, 'suede', { p: [0, .018, .046], tint: c, mo: { tile: .09, nrm: .35 } });
  const arc = (r, a0, a1, y, sc) => { const pts = []; for (let i = 0; i <= 12; i++) { const a = lerp(a0, a1, i / 12); pts.push([Math.cos(a) * r * sc[0], y, Math.sin(a) * r * sc[1]]); } return curve(pts); };
  b.add(sweep(arc(1, Math.PI * .12, Math.PI * .88, .026, [.046, .026]), .0095, 8, 16), 'fleece', { p: [0, 0, -.034] });          // the rolled collar across the opening
  b.add(sweep(arc(1, Math.PI * 1.04, Math.PI * 1.96, .028, [.043, .08]), .0075, 8, 16), 'fleece', { p: [0, 0, -.02] });     // a low rim round the heel (the open back)
  b.add(ellipsoid(.034, .014, .04, 12, 8), 'fleece', { p: [0, .028, -.04] });
  return b.build('slipper');
};

/* ---------------------------------------------------------------- cloth that hangs */
/* a hooded cloak on a peg: the origin is the hook at the neck, it hangs down (-y) and out (+z). o: color, h (.95), w hem width (.85), folds */
P.cloak = function (o) {
  o = o || {}; const b = B(), h = o.h || .95, w = o.w || .85, nk = .2, folds = o.folds || 7, ph = rr(0, 6), c = o.color !== undefined ? o.color : 0x4f6238; _s = 17;
  const body = sheet(folds * 8, 18, (u, v) => { const t = u - .5, vv = Math.pow(v, .85), half = lerp(nk, w, Math.pow(v, .7)) * .5, amp = (.012 + .05 * v) * (v < .04 ? v / .04 : 1), x = t * 2 * half;
    const shoulder = -.055 * Math.pow(Math.abs(t) * 2, 2) * (1 - v) ; const bulge = .09 * Math.sin(Math.PI * Math.min(1, v * 2.2)) * (1 - Math.abs(t) * 1.2);
    return [x, -vv * h + shoulder, .035 + bulge * .35 + amp * (Math.sin(t * TAU * folds + ph + v * 1.4) * .7 + Math.sin(t * TAU * folds * 1.7 + ph * 2 - v) * .3) + (Math.abs(t) * 2) * .06 * (1 - v) * -1]; }, w, h);
  b.add(body, dbl('wool'), { tint: c });
  b.add(sweep(curve([[-.11, -.02, .012], [-.07, -.06, .1], [0, -.075, .12], [.07, -.06, .1], [.11, -.02, .012]]), .028, 10, 16), 'wool', { tint: tintOf(c, 1.08) });            // the rolled collar
  b.add(ellipsoid(.1, .13, .045, 16, 10), 'wool', { p: [0, -.15, -.015], tint: tintOf(c, .85), r: [.1, 0, 0] });                                                          // the hood, bunched behind the neck
  b.add(lathe([[0, 0], [.018, 0], [.02, .002], [.02, .004], [0, .004]], 14), 'brass', { p: [0, -.085, .127], r: [Math.PI / 2, 0, 0] }); b.add(ellipsoid(.006, .006, .004, 8, 6), 'brass', { p: [0, -.085, .133] });
  b.add(sweep(curve([[-.042, -.07, .105], [-.025, -.095, .125], [0, -.1, .13], [.025, -.095, .125], [.042, -.07, .105]]), .0014, 4, 10), 'brass');
  b.add(sweep(curve([[-.055, 0, .0], [-.055, .02, -.01], [0, .035, -.02], [.055, .02, -.01], [.055, 0, .0]]), .004, 6, 12), 'leather', { tint: 0x5a3a22 });
  return b.build('cloak');
};
/* a knitted scarf draped from a peg, origin at the peg. Two ends of different length, a knot, fringe. */
P.scarf = function (o) {
  o = o || {}; const b = B(), c = o.color !== undefined ? o.color : 0xb5653a, w = .065; _s = 23;
  const strip = (len, x0, twist, z0) => sheet(4, 20, (u, v) => { const a = (u - .5) * w, y = -v * len, tw = Math.sin(v * 3 + twist) * .22 * v; return [x0 + a * Math.cos(tw) + Math.sin(v * 2 + twist) * .012, y, z0 + a * Math.sin(tw) + .006 * Math.sin(v * 9 + twist)]; }, w, len);
  b.add(strip(.62, -.03, 0, .01), dbl('wool'), { tint: c }); b.add(strip(.46, .02, 1.7, .02), dbl('wool'), { tint: c });
  b.add(sweep(curve([[-.05, .01, .0], [0, .035, -.004], [.05, .01, .0]]), .018, 8, 10), 'wool', { tint: tintOf(c, 1.06) });
  for (const [x, len, z] of [[-.03, .62, .01], [.02, .46, .02]]) for (let i = 0; i < 9; i++) { const xx = x + (i / 8 - .5) * w * .9, l = rr(.022, .034); b.add(sweep(curve([[xx, -len, z], [xx + rr(-.003, .003), -len - l * .5, z + .002], [xx + rr(-.006, .006), -len - l, z + .004]]), .0016, 4, 5), 'wool', { tint: tintOf(c, .9) }); }
  for (let k = 0; k < 2; k++) for (const [x, len, z] of [[-.03, .62, .01], [.02, .46, .02]]) b.add(rbox(w * .95, .007, .004, .002, 1), 'wool', { p: [x, -len * (.3 + k * .12), z], tint: tintOf(c, .55 + k * .5) });
  return b.build('scarf');
};
/* a furled umbrella hung by its crook: the origin is the tip, the crook is at y = .98 */
P.umbrella = function (o) {
  o = o || {}; const b = B(), c = o.color !== undefined ? o.color : 0x232c3e;
  const can = sheet(48, 18, (u, v) => { const a = u * TAU, y = .1 + v * .5, base = .012 + .034 * Math.sin(Math.PI * Math.pow(v, .8)) * (1 - .1 * v), r = Math.max(.008, base) * (1 + .3 * Math.pow(Math.max(0, Math.cos(a * 8)), .6) * (v > .06 ? 1 : v / .06));
    return [Math.cos(a) * r * 1.05, y, Math.sin(a) * r]; }, .22, .5, true);
  b.add(can, 'linen', { tint: c });
  b.add(lathe(fillet([[0, 0], [.006, 0, .003], [.008, .06], [.004, .1]]), 10), 'brass'); b.add(lathe([[0, .1], [.005, .1], [.003, .64], [0, .64]], 8), 'iron');
  b.add(sweep(curve([[0, .6, 0], [0, .64, 0], [0, .9, 0], [0, .96, .02], [0, .98, .06], [0, .95, .1], [0, .9, .1]]), .011, 10, 24), 'ashwood');
  b.add(lathe(fillet([[.011, .6], [.016, .6, .003], [.016, .61], [.011, .62]]), 14), 'brass');
  b.add(rbox(.03, .004, .006, .001, 1), 'leather', { p: [0, .46, .0], r: [0, 0, 0], tint: 0x6a4630 }); b.add(sweep(curve([[-.018, .458, .0], [0, .457, .02], [.018, .458, .0]]), .0022, 5, 8), 'leather', { tint: 0x6a4630 });
  return b.build('umbrella');
};

/* ---------------------------------------------------------------- small things */
/* round wire spectacles lying open on a table, lenses flat: origin is the middle of the bridge on the table */
P.spectacles = function (o) {
  o = o || {}; const b = B(), wire = { color: 0x8a6a3a, rough: .35, metal: .8 }, R = .019;
  for (const s of [-1, 1]) { b.add(sweep(curve(Array.from({ length: 17 }, (_, i) => { const a = i / 16 * TAU; return [s * (R + .005) + Math.cos(a) * R, .002, Math.sin(a) * R]; }), true), .0011, 5, 32), wire);
    b.add(new T.CircleGeometry(R, 20).rotateX(-Math.PI / 2), 'lens', { p: [s * (R + .005), .0015, 0] });
    b.add(sweep(curve([[s * (2 * R + .005), .002, -.002], [s * (2 * R + .01), .0024, -.003], [s * (2 * R + .012), .0035, -.012], [s * (2 * R + .012), .004, -.06], [s * (2 * R + .012), .004, -.092], [s * (2 * R + .01), .002, -.108]]), .0009, 4, 14), wire); }
  b.add(sweep(curve([[-.006, .002, 0], [-.002, .0045, 0], [.002, .0045, 0], [.006, .002, 0]]), .0011, 5, 8), wire);
  return b.build('spectacles');
};
/* a sword in its scabbard standing on its tip: the origin is the tip, the hilt is at the top (about y = .88) */
P.sword = function (o) {
  o = o || {}; const b = B(), len = o.len || .68, lt = o.color !== undefined ? o.color : 0x4a3024, acc = o.accent !== undefined ? o.accent : 0x7a3a30;
  const scab = lathe(fillet([[0, 0], [.012, .004, .006], [.022, .05], [.03, len * .6], [.032, len - .03], [.03, len]]), 14); b.add(scab, 'leather', { s: [1, 1, .42], tint: lt });
  b.add(lathe(fillet([[0, 0], [.014, .006, .006], [.02, .05], [.014, .075], [0, .075]]), 14), 'brass', { s: [1, 1, .46], p: [0, 0, 0] });            // the chape on the tip
  b.add(lathe([[.0305, 0], [.0335, .002], [.0335, .06], [.0305, .062]], 14), 'brass', { s: [1, 1, .46], p: [0, len - .06, 0] });                    // the locket at the mouth
  for (const y of [len * .35, len * .68]) b.add(lathe([[.0275, 0], [.0285, .002], [.0285, .01], [.0275, .012]], 14), 'leather', { s: [1, 1, .43], p: [0, y, 0], tint: acc });
  b.add(rbox(.2, .016, .026, .005, 2), 'steel', { p: [0, len + .008, 0] }); for (const s of [-1, 1]) b.add(ellipsoid(.013, .012, .013, 10, 8), 'steel', { p: [s * .1, len + .008, 0] });
  b.add(lathe(fillet([[.012, 0], [.016, .004, .004], [.016, .12, .004], [.011, .13]]), 14), 'leather', { p: [0, len + .016, 0], tint: acc });
  for (let i = 0; i < 6; i++) b.add(lathe([[.0158, 0], [.0172, .002], [.0158, .004]], 12), 'leather', { p: [0, len + .03 + i * .017, 0], tint: tintOf(acc, .55) });
  b.add(ellipsoid(.022, .018, .02, 14, 10), 'steel', { p: [0, len + .15, 0] }); b.add(ellipsoid(.008, .006, .008, 8, 6), 'brass', { p: [0, len + .168, 0] });
  b.add(sweep(curve([[0, len * .68, .024], [.02, len * .64, .03], [.05, len * .62, .028], [.06, len * .58, .022]]), .004, 5, 10), 'leather', { tint: acc });
  return b.build('sword');
};
/* a brass telescope on a wooden tripod, tube raised to o.tilt radians; origin on the floor under the head (height about .95) */
P.telescope = function (o) {
  o = o || {}; const b = B(), tilt = o.tilt !== undefined ? o.tilt : .62, hy = .9;
  for (let i = 0; i < 3; i++) { const a = i * TAU / 3 + .5, t = .26; b.add(sweep(curve([[Math.cos(a) * .015, hy - .02, Math.sin(a) * .015], [Math.cos(a) * t * .5, hy * .5, Math.sin(a) * t * .5], [Math.cos(a) * t, .02, Math.sin(a) * t]]), s => .011 - .004 * s, 8, 12), 'ashwood');
    b.add(lathe(fillet([[.007, 0], [.011, .002, .002], [.011, .026], [.006, .03]]), 8), 'brass', { p: [Math.cos(a) * t, 0, Math.sin(a) * t] }); }
  b.add(lathe(fillet([[0, hy - .06], [.034, hy - .06, .004], [.034, hy - .035], [.022, hy - .02], [.02, hy + .01], [0, hy + .01]]), 14), 'brass');
  b.push({ p: [0, hy + .03, 0], r: [-tilt, 0, 0] });
  const tube = (r0, r1, z0, z1) => { const g = lathe([[r0, 0], [r1, z1 - z0]], 22); g.rotateX(Math.PI / 2); return [g, z0]; };
  [[.034, .034, -.3, .04], [.027, .027, .04, .3], [.021, .021, .3, .45]].forEach(([r0, r1, z0, z1]) => { const [g, zz] = tube(r0, r1, z0, z1); b.add(g, 'brass', { p: [0, 0, zz] }); });
  for (const z of [-.3, .04, .3]) b.add(lathe(fillet([[.0, 0], [.036, 0, .002], [.036, .012, .002], [0, .012]]).slice(0, -1).concat([[.0, .012]]), 22).rotateX(Math.PI / 2), 'brass', { p: [0, 0, z - .006], s: [1, 1, 1] });
  b.add(lathe(fillet([[.036, 0], [.041, .0, .003], [.041, .07], [.038, .07]]), 22).rotateX(-Math.PI / 2), 'brass', { p: [0, 0, -.31] });
  b.add(lathe([[.017, 0], [.02, .0], [.022, .02], [.017, .02]], 16).rotateX(-Math.PI / 2), 'black', { p: [0, 0, .46] });
  b.add(sweep(curve([[0, .034, .12], [0, .075, .12]]), .006, 6, 2), 'brass'); b.add(lathe([[.0, 0], [.012, 0], [.011, .1], [0, .1]], 10).rotateX(Math.PI / 2), 'brass', { p: [0, .08, .13] });
  b.pop(); return b.build('telescope');
};
/* a table globe on a turned stand, tilted on its cradle; o.map = a THREE texture (else a painted one). origin on the table, top about y = .5 */
P.globe = function (o) {
  o = o || {}; const b = B(), R = o.r || .13; let map = o.map;
  if (!map) { const c = document.createElement('canvas'); c.width = 512; c.height = 256; const g = c.getContext('2d'); g.fillStyle = '#6f8f94'; g.fillRect(0, 0, 512, 256); _s = 9;
    for (let k = 0; k < 9; k++) { const x = rr(40, 470), y = rr(50, 200); for (let i = 0; i < 16; i++) { g.fillStyle = `rgba(${rr(170, 205) | 0},${rr(150, 175) | 0},${rr(95, 120) | 0},.9)`; g.beginPath(); g.ellipse(x + rr(-34, 34), y + rr(-24, 24), rr(10, 30), rr(7, 18), rr(0, 3), 0, 7); g.fill(); } }
    g.fillStyle = '#e8e6dc'; g.fillRect(0, 0, 512, 12); g.fillRect(0, 244, 512, 12); g.strokeStyle = 'rgba(40,40,40,.25)'; g.lineWidth = 1; for (let i = 0; i <= 12; i++) { g.beginPath(); g.moveTo(i * 512 / 12, 0); g.lineTo(i * 512 / 12, 256); g.stroke(); } for (let i = 1; i < 6; i++) { g.beginPath(); g.moveTo(0, i * 256 / 6); g.lineTo(512, i * 256 / 6); g.stroke(); }
    map = new T.CanvasTexture(c); if (T.sRGBEncoding) map.encoding = T.sRGBEncoding; }
  const gm = new T.MeshStandardMaterial({ map, roughness: .5, metalness: 0 }); gm.userData.tile = 1;
  b.add(lathe(fillet([[0, 0], [.105, 0, .004], [.12, .012, .006], [.1, .02, .008], [.05, .03, .01], [.02, .06, .01], [.016, .3, .012], [.026, .36, .008], [.032, .372], [0, .372]]), 28), 'walnut');
  b.push({ p: [0, .5, 0], r: [0, 0, .41] });
  b.add(new T.SphereGeometry(R, 40, 26), gm); b.add(sweep(curve(Array.from({ length: 33 }, (_, i) => { const a = i / 32 * TAU; return [Math.sin(a) * (R + .012), Math.cos(a) * (R + .012), 0]; }), true), .0042, 6, 64), 'brass');
  b.add(lathe([[0, 0], [.012, 0], [.012, .04], [0, .04]], 10), 'brass', { p: [0, R + .008, 0] }); b.add(lathe([[0, 0], [.012, 0], [.012, -.04], [0, -.04]], 10), 'brass', { p: [0, -R - .008, 0] });
  b.pop(); b.add(sweep(curve([[0, .372, 0], [-.07, .4, 0], [-.12, .48, 0], [-.11, .56, 0]]), .005, 6, 14), 'brass');
  return b.build('globe');
};
/* a leather-covered trunk with a domed lid, brass corners and a hasp: front is +z, origin under the middle */
P.trunk = function (o) {
  o = o || {}; const b = B(), w = o.w || .42, d = o.d || .24, h = o.h || .17, c = o.color !== undefined ? o.color : 0x6a4630;
  b.add(rbox(w, h, d, .008, 2), 'leather', { p: [0, h / 2, 0], tint: c, mo: LM });
  const lid = new T.CylinderGeometry(d / 2, d / 2, w, 28, 1, false, 0, Math.PI); lid.rotateZ(Math.PI / 2); const lu = lid.attributes.uv; for (let i = 0; i < lu.count; i++) lu.setXY(i, lu.getX(i) * w, lu.getY(i) * d);
  lid.scale(1, .5, 1); b.add(lid, 'leather', { p: [0, h, 0], tint: tintOf(c, 1.06), mo: LM });
  b.add(new T.CircleGeometry(d / 2, 28, 0, Math.PI).scale(1, .5, 1).rotateY(Math.PI / 2), 'leather', { p: [w / 2, h, 0], r: [0, 0, 0], tint: tintOf(c, .9), mo: LM }); b.add(new T.CircleGeometry(d / 2, 28, 0, Math.PI).scale(1, .5, 1).rotateY(-Math.PI / 2), 'leather', { p: [-w / 2, h, 0], tint: tintOf(c, .9), mo: LM });
  const lidA = new T.CylinderGeometry(d / 2, d / 2, w, 28, 1, false, 0, Math.PI); // not used: kept simple
  b.add(rbox(w + .004, .014, d + .004, .004, 1), 'brass', { p: [0, h * .02, 0] });
  for (const x of [-w * .3, w * .3]) { b.add(rbox(.024, h + .006, d + .006, .004, 1), 'leather', { p: [x, h / 2, 0], tint: tintOf(c, .62), mo: LM }); b.add(sweep(curve(Array.from({ length: 11 }, (_, i) => { const a = i / 10 * Math.PI; return [x, h + .5 * (d / 2 + .004) * Math.sin(a) + .001, (d / 2 + .004) * Math.cos(a)]; })), .0042, 6, 20, { ry: .012 }), 'leather', { tint: tintOf(c, .62), mo: LM }); }
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) for (const sy of [0, 1]) b.add(rbox(.03, .03, .03, .006, 1), 'brass', { p: [sx * (w / 2 - .008), sy ? h - .01 : .015, sz * (d / 2 - .008)] });
  b.add(rbox(.032, .05, .008, .002, 1), 'brass', { p: [0, h - .02, d / 2 + .002] }); b.add(ellipsoid(.006, .006, .004, 8, 6), 'black', { p: [0, h - .034, d / 2 + .007] });
  for (const s of [-1, 1]) b.add(sweep(curve([[s * (w / 2 + .002), h * .62, -.03], [s * (w / 2 + .02), h * .6, -.02], [s * (w / 2 + .02), h * .6, .02], [s * (w / 2 + .002), h * .62, .03]]), .0032, 5, 10), 'iron');
  return b.build('trunk');
};
/* a slatted wooden crate, front +z */
P.crate = function (o) {
  o = o || {}; const b = B(), w = o.w || .36, h = o.h || .26, d = o.d || .3, n = 3, sl = (h - .02) / n, t = .014;
  const face = (len, sx, rz) => { for (let i = 0; i < n; i++) { const y = .01 + sl * (i + .5); b.add(rbox(len, sl - .006, t, .003, 2), 'ashwood', { p: [sx[0], y, sx[1]], r: [0, rz, 0], tint: tintOf(0xe8d0a8, rr(.8, 1.05)) }); } };
  face(w, [0, d / 2 - t / 2], 0); face(w, [0, -d / 2 + t / 2], 0); face(d - 2 * t, [w / 2 - t / 2, 0], Math.PI / 2); face(d - 2 * t, [-w / 2 + t / 2, 0], Math.PI / 2);
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) b.add(rbox(.032, h, .032, .004, 1), 'ashwood', { p: [sx * (w / 2 - .016), h / 2, sz * (d / 2 - .016)] });
  for (const y of [.012, h - .012]) b.add(rbox(w - .06, .02, d - .06, .002, 1), { color: 0x3a2a1c, rough: 1 }, { p: [0, y, 0] });
  b.add(rbox(.015, h - .02, .006, .002, 1), 'ashwood', { p: [0, h / 2, d / 2 + .004], r: [0, 0, .78] });
  for (const [x, y] of [[-.12, .08], [.12, .08], [-.12, .2], [.12, .2]]) b.add(ellipsoid(.0035, .0035, .002, 6, 4), 'iron', { p: [x, y, d / 2 + .009] });
  return b.build('crate');
};
/* a rolled chart or scroll, lying along x, with a ribbon. origin the middle, on the floor of its own radius */
P.scroll = function (o) {
  o = o || {}; const b = B(), L = o.len || .5, r = o.r || .02, c = document.createElement('canvas'); c.width = 128; c.height = 128; const g = c.getContext('2d'); g.fillStyle = '#e6d9b8'; g.fillRect(0, 0, 128, 128);
  g.strokeStyle = 'rgba(110,80,40,.55)'; g.lineWidth = 2; g.beginPath(); for (let a = 0; a < 38; a += .2) { const rad = 6 + a * 1.5; g.lineTo(64 + Math.cos(a) * rad, 64 + Math.sin(a) * rad); } g.stroke();
  const em = new T.MeshStandardMaterial({ map: new T.CanvasTexture(c), roughness: 1 }); if (T.sRGBEncoding) em.map.encoding = T.sRGBEncoding; em.userData.tile = 1;
  const cyl = new T.CylinderGeometry(r, r, L, 20, 1, true); cyl.rotateZ(Math.PI / 2); const u = cyl.attributes.uv; for (let i = 0; i < u.count; i++) u.setXY(i, u.getX(i) * r * TAU, u.getY(i) * L);
  b.push({ p: [0, r, 0] }); b.add(cyl, dbl('parchment', { tint: o.tint !== undefined ? o.tint : 0xd8c498 }));
  for (const s of [-1, 1]) { const cap = new T.CircleGeometry(r * .98, 20); cap.rotateY(s * Math.PI / 2); b.add(cap, em, { p: [s * L / 2, 0, 0] }); }
  for (const s of [-.3, .3]) { const ring = lathe([[r, -.005], [r + .0025, -.005], [r + .0025, .005], [r, .005]], 14); ring.rotateZ(Math.PI / 2); b.add(ring, { color: o.ribbon !== undefined ? o.ribbon : 0x8a3040, rough: .8 }, { p: [s * L * .5, 0, 0] }); }
  b.add(sweep(curve([[L * .15, r + .002, 0], [L * .15 + .02, r + .012, .015], [L * .15 + .035, r - .004, .03]]), .0022, 4, 6), { color: 0x8a3040, rough: .8 });
  b.pop(); return b.build('scroll');
};
/* a bunch of herbs tied at the top and hung head-down: the origin is the knot. kind: lavender sage rosemary wheat */
P.herbBundle = function (o) {
  o = o || {}; const b = B(), kind = o.kind || 'sage', L = o.len || .2, n = o.n || 12; _s = (o.seed || 1) * 37 + 5;
  const green = { sage: 0x7a8a62, lavender: 0x7e8f6a, rosemary: 0x4a5e3a, wheat: 0xb89a52 }[kind] || 0x6a7a4a, bloom = { sage: 0x8a98a0, lavender: 0x8a68b0, rosemary: 0x7a82c0, wheat: 0xd0aa58 }[kind];
  for (let i = 0; i < n; i++) { const a = rnd() * TAU, sp = rr(.04, .22), l = L * rr(.75, 1.05), tx = Math.cos(a) * sp * l, tz = Math.sin(a) * sp * l, c = curve([[0, 0, 0], [tx * .3, -l * .3, tz * .3], [tx * .75, -l * .7, tz * .75], [tx, -l, tz]]);
    b.add(sweep(c, .0016, 4, 8), { color: 0xffffff, rough: 1, vertexColors: true }, { tint: tintOf(green, rr(.55, .8)) });
    if (kind === 'sage') for (let k = 0; k < 4; k++) { const t = rr(.35, .95), p = c.getPoint(t), lf = leaf(rr(.028, .042), rr(.014, .02), .3, 0); b.add(lf, 'foliageD', { p: [p.x, p.y, p.z], r: [rr(1.6, 2.4), a + rr(-.6, .6), rr(-.4, .4)], tint: tintOf(green, rr(.75, 1.1)) }); }
    else if (kind === 'rosemary') for (let k = 0; k < 7; k++) { const t = rr(.3, 1), p = c.getPoint(t); b.add(ellipsoid(.0016, .014, .0016, 4, 4), 'foliageD', { p: [p.x, p.y, p.z], r: [rr(.6, 1.2), a, rr(-.5, .5)], tint: tintOf(green, rr(.7, 1)) }); }
    else if (kind === 'wheat') { b.add(ellipsoid(.004, .026, .004, 6, 6), 'foliageD', { p: [tx, -l - .012, tz], tint: tintOf(bloom, rr(.8, 1)) }); }
    else for (let k = 0; k < 8; k++) { const t = 1 - k * .028, p = c.getPoint(Math.max(.6, t)); b.add(ellipsoid(.0045, .0035, .0045, 6, 4), 'foliageD', { p: [p.x, p.y - .006, p.z], tint: tintOf(bloom, rr(.8, 1.1)) }); }
    if (kind === 'sage') b.add(ellipsoid(.003, .006, .003, 4, 4), 'foliageD', { p: [tx, -l - .003, tz], tint: bloom }); }
  b.add(lathe([[.012, -.014], [.016, -.012], [.016, .004], [.012, .006]], 10), 'rope', { p: [0, -.014, 0] }); b.add(lathe([[.0125, 0], [.0165, .002], [.0125, .004]], 10), 'rope', { p: [0, -.004, 0] });
  b.add(sweep(curve([[0, .004, 0], [.012, .024, 0], [0, .04, 0], [-.012, .024, 0], [0, .004, 0]]), .0013, 4, 12), 'rope');
  return b.build('herbs');
};
/* an hourglass: turned wood ends, three posts, glass, sand */
P.hourglass = function (o) {
  o = o || {}; const b = B(), h = o.h || .104;
  for (const y of [0, h]) b.add(lathe(fillet([[0, 0], [.03, 0, .002], [.031, .004], [.027, .007], [0, .007]]), 18), 'walnut', { p: [0, y - (y ? 0 : 0), 0], s: [1, y ? -1 : 1, 1] });
  for (let k = 0; k < 3; k++) { const a = k * 2.094 + .3; b.add(sweep(curve([[Math.cos(a) * .023, .006, Math.sin(a) * .023], [Math.cos(a) * .023, h - .006, Math.sin(a) * .023]]), .0028, 6, 2), 'walnut'); }
  b.add(lathe(fillet([[0, .008], [.019, .008, .004], [.02, .02], [.014, .036, .01], [.004, .05, .01], [.0035, .054], [.004, .058, .01], [.014, .072, .01], [.02, .088], [.019, h - .008, .004], [0, h - .008]]), 22), 'glass');
  b.add(lathe(fillet([[0, .009], [.0175, .009], [.0185, .018], [.012, .028], [0, .036]]), 16), 'sand'); b.add(sweep(curve([[0, .05, 0], [0, .03, 0]]), .0007, 3, 2), 'sand');
  b.add(lathe(fillet([[0, .088], [.012, .088], [.0185, .092], [.012, .097], [0, .097]]), 14), 'sand', { s: [1, .5, 1], p: [0, .045, 0] });
  return b.build('hourglass');
};
/* an apothecary tin with a lid; o.label = a THREE material for a printed label on the +z side */
P.tin = function (o) {
  o = o || {}; const b = B(), r = o.r || .037, h = o.h || .09, c = o.color !== undefined ? o.color : 0x3d5a48;
  b.add(lathe(fillet([[0, 0], [r - .003, 0, .002], [r, .004], [r, h - .004], [r + .002, h - .002]]), 22), { color: c, rough: .42, metal: .35 });
  b.add(lathe(fillet([[0, h - .004], [r + .003, h - .004, .002], [r + .004, h + .01], [r - .002, h + .013, .003], [0, h + .013]]), 22), { color: c, rough: .38, metal: .45 });
  b.add(lathe([[r - .001, h * .1], [r + .0008, h * .1], [r + .0008, h * .12], [r - .001, h * .12]], 22), { color: tintOf(c, 1.4), rough: .35, metal: .5 });
  const g = b.build('tin'); if (o.label) { const lab = new T.Mesh(new T.CylinderGeometry(r + .0012, r + .0012, h * .5, 16, 1, true, -.95, 1.9), o.label); lab.position.y = h * .5; g.add(lab); } return g;
};
/* fire irons on a stand: poker, tongs, shovel, brush */
P.fireIrons = function (o) {
  o = o || {}; const b = B();
  b.add(lathe(fillet([[0, 0], [.07, 0, .004], [.075, .012, .004], [.03, .02], [.01, .03]]), 24), 'iron'); b.add(lathe([[.0075, .02], [.0075, .6]], 8), 'iron');
  b.add(sweep(curve(Array.from({ length: 17 }, (_, i) => { const a = i / 16 * TAU; return [Math.cos(a) * .03, .63, Math.sin(a) * .03]; }), true), .004, 6, 32), 'iron'); b.add(sweep(curve([[.0075, .56, 0], [.03, .62, 0], [.03, .63, 0]]), .005, 6, 6), 'iron');
  b.add(rbox(.1, .008, .008, .002, 1), 'iron', { p: [0, .5, -.012] });
  const poker = sweep(curve([[0, .12, -.04], [0, .5, -.045]]), .004, 6, 2); b.add(poker, 'iron'); b.add(sweep(curve(Array.from({ length: 13 }, (_, i) => { const a = i / 12 * TAU; return [Math.cos(a) * .014 + .0, .52, -.045 + Math.sin(a) * .014]; }), true), .0035, 5, 20), 'iron', { p: [0, .0, 0] });
  b.add(lathe([[0, 0], [.004, 0], [.0015, .06], [0, .06]], 8), 'iron', { p: [0, .06, -.04], s: [1, 1, 1] });
  for (const s of [-1, 1]) b.add(sweep(curve([[s * .003, .5, .0], [s * .006, .3, -.0], [s * .003, .12, 0], [s * .012, .09, 0]]), .003, 5, 10), 'iron', { p: [.045, 0, -.012] });
  b.add(rbox(.07, .08, .004, .002, 1), 'iron', { p: [-.04, .1, -.04], r: [0, 0, 0] }); b.add(sweep(curve([[-.04, .14, -.04], [-.04, .5, -.04]]), .004, 5, 2), 'iron');
  b.add(lathe(fillet([[.012, 0], [.02, 0, .003], [.024, .06], [.012, .12]]), 10), { color: 0x3a2c1c, rough: 1 }, { p: [.045, .03, -.03] });
  return b.build('fireirons');
};
/* a copper pan for a wall: the pan faces +z, the handle runs up (+y); origin the middle of the pan */
P.pan = function (o) {
  o = o || {}; const b = B(), r = o.r || .085;
  b.add(lathe(fillet([[0, -.018], [r * .9, -.018, .005], [r, .018, .008], [r * 1.02, .02], [r * 1.02, .024]]), 28).rotateX(Math.PI / 2), 'copper');
  b.add(lathe([[r * .97, .0205], [r * .96, .016], [r * .86, -.013], [0, -.013]], 28).rotateX(Math.PI / 2), { color: 0xd9a47a, rough: .3, metal: .9 });
  b.add(rbox(.02, .22, .004, .0015, 1), 'iron', { p: [0, r + .1, .015] }); b.add(rbox(.04, .04, .004, .002, 1), 'iron', { p: [0, r + .0, .015] });
  b.add(new T.CircleGeometry(.0045, 12), { color: 0x0a0a0a, rough: 1 }, { p: [0, r + .2, .0172] });
  for (const dx of [-.01, .01]) b.add(ellipsoid(.0035, .0035, .0025, 6, 4), 'brass', { p: [dx, r + .0, .018] });
  return b.build('pan');
};
/* a potted plant: kind fern | broad | succulent | herb. Terracotta pot, soil, leaves. */
P.plant = function (o) {
  o = o || {}; const b = B(), kind = o.kind || 'broad', k = o.size || 1; _s = (o.seed || 1) * 61;
  b.add(lathe(fillet([[0, 0], [.07 * k, 0, .006], [.095 * k, .1 * k, .01], [.105 * k, .13 * k, .005], [.105 * k, .15 * k], [.1 * k, .153 * k, .003], [.092 * k, .15 * k, .003]]), 26), 'pot');
  b.add(lathe([[0, .135 * k], [.095 * k, .135 * k], [.095 * k, .1405 * k], [0, .1405 * k]], 20), { color: 0x2a1c12, rough: 1 });
  const G = [0x2f5a2a, 0x3a6a34, 0x244a22, 0x4a7a3a], y0 = .14 * k;
  if (kind === 'fern') for (let i = 0; i < 12; i++) { const a = i / 12 * TAU + rr(-.2, .2), lean = rr(.55, 1.05), len = rr(.22, .36) * k; b.add(leaf(len, .09 * k, .35, .45), 'foliageD', { p: [Math.cos(a) * .015, y0, Math.sin(a) * .015], r: [lean, -a + Math.PI / 2, 0], tint: G[i % 4] }); }
  else if (kind === 'succulent') for (let i = 0; i < 18; i++) { const ring = i < 8 ? 0 : 1, a = i * 2.4 + ring, lean = ring ? .35 : .85, len = (ring ? .075 : .1) * k; b.add(leaf(len, .036 * k, -.25, 0), 'foliageD', { p: [Math.cos(a) * .012, y0 + ring * .01, Math.sin(a) * .012], r: [lean, -a + Math.PI / 2, 0], tint: tintOf(0x6f9a6a, rr(.85, 1.1)) }); }
  else if (kind === 'pot') { /* the pot alone */ }
  else if (kind === 'herb') for (let i = 0; i < 7; i++) { const a = rr(0, TAU), sp = rr(.01, .04) * k, hh = rr(.14, .22) * k; b.add(sweep(curve([[Math.cos(a) * sp, y0, Math.sin(a) * sp], [Math.cos(a) * sp * 2, y0 + hh * .6, Math.sin(a) * sp * 2], [Math.cos(a) * sp * 3, y0 + hh, Math.sin(a) * sp * 3]]), .0018, 4, 6), { color: 0xffffff, rough: 1, vertexColors: true }, { tint: 0x4a6a38 });
    for (let j = 0; j < 8; j++) { const t = .3 + j * .09, a2 = j * 2.4 + i; b.add(leaf(.05 * k, .03 * k, .3, 0), 'foliageD', { p: [Math.cos(a) * sp * (1 + 2 * t), y0 + hh * t, Math.sin(a) * sp * (1 + 2 * t)], r: [1.0, a2, 0], tint: G[(i + j) % 4] }); } }
  else for (let i = 0; i < 7; i++) { const a = i / 7 * TAU + rr(-.3, .3), sp = rr(.02, .05) * k, hh = rr(.12, .24) * k, tx = Math.cos(a) * sp * 3, tz = Math.sin(a) * sp * 3, c = curve([[Math.cos(a) * .01, y0, Math.sin(a) * .01], [tx * .5, y0 + hh * .6, tz * .5], [tx, y0 + hh, tz]]);
    b.add(sweep(c, .0028 * k, 5, 8), { color: 0xffffff, rough: 1, vertexColors: true }, { tint: 0x4a5a30 }); b.add(leaf(.17 * k, .09 * k, .25, 0), 'foliageD', { p: [tx, y0 + hh, tz], r: [.9 + rr(-.3, .3), -a + Math.PI / 2, 0], tint: G[i % 4] }); }
  return b.build('plant');
};
/* an ivy strand following the points [[x,y,z],...]: stem and flat lobed leaves */
P.ivy = function (pts, o) {
  o = o || {}; const b = B(), c = curve(pts), n = o.leaves || 16; _s = (o.seed || 3) * 29; const G = [0x2f5227, 0x41683a, 0x25421f, 0x4f7a3a];
  b.add(sweep(c, .0025, 4, Math.max(6, pts.length * 3)), { color: 0xffffff, rough: 1, vertexColors: true }, { tint: 0x5a4a2e });
  for (let i = 0; i < n; i++) { const t = .06 + i / n * .94, p = c.getPoint(t); b.add(ivyLeaf(rr(.03, .052)), 'foliageD', { p: [p.x + rr(-.012, .012), p.y + rr(-.01, .01), p.z + rr(-.012, .012)], r: [rr(-1.4, -.2), rr(0, TAU), rr(-.6, .6)], tint: G[i % 4] }); }
  return b.build('ivy');
};
/* the carved walnut case of a round wall clock with a pendulum box under it. front is +z; origin the clock's centre; the dial (r .094) is left to the page */
P.clockCase = function (o) {
  o = o || {}; const b = B(), R = .125;
  b.add(lathe(fillet([[.094, .012], [.094, .0], [.108, -.002, .004], [.122, .006, .006], [R, .022], [.122, .04, .004], [.11, .05, .008], [.1, .052]]), 40).rotateX(Math.PI / 2), 'walnut', { p: [0, 0, -.02] });
  b.add(lathe(fillet([[0, 0], [R - .002, 0], [R - .004, .014]]), 40).rotateX(Math.PI / 2), 'walnut', { p: [0, 0, -.02], r: [0, Math.PI, 0] });
  b.add(lathe([[.094, .0], [.098, .0], [.098, .012], [.094, .012]], 40).rotateX(Math.PI / 2), 'brass', { p: [0, 0, .016] });
  b.add(rbox(.108, .13, .04, .008, 2), 'walnut', { p: [0, -.19, -.005] }); b.add(rbox(.12, .016, .046, .005, 2), 'walnut', { p: [0, -.115, -.003] }); b.add(rbox(.12, .016, .046, .005, 2), 'walnut', { p: [0, -.266, -.003] });
  b.add(rbox(.08, .092, .004, .003, 1), { color: 0x120c08, rough: .9 }, { p: [0, -.19, .017] });
  b.add(lathe(fillet([[0, 0], [.028, 0, .004], [.03, .01], [.014, .03], [.012, .06], [.006, .075], [0, .085]]), 14), 'walnut', { p: [0, R - .004, -.005] });
  return b.build('clockcase');
};

/* a ball of wound yarn lying on its base (origin: the floor under its middle) */
P.yarn = function (o) {
  o = o || {}; const r = o.r || .05, c = document.createElement('canvas'); c.width = c.height = 256; const g = c.getContext('2d'); g.fillStyle = '#d8d0c4'; g.fillRect(0, 0, 256, 256); _s = (o.seed || 1) * 13;
  for (let i = 0; i < 90; i++) { g.strokeStyle = `rgba(${40 + rr(0, 60) | 0},${30 + rr(0, 50) | 0},${20 + rr(0, 40) | 0},${rr(.25, .6)})`; g.lineWidth = rr(1.5, 3.2); g.beginPath(); const x = rr(-40, 296), a = rr(-.9, .9); g.moveTo(x, -10); g.bezierCurveTo(x + a * 90, 70, x - a * 90, 180, x + a * 60, 270); g.stroke(); }
  const t = new T.CanvasTexture(c); t.wrapS = t.wrapT = T.RepeatWrapping; if (T.sRGBEncoding) t.encoding = T.sRGBEncoding;
  const m = new T.MeshStandardMaterial({ map: t, bumpMap: t, bumpScale: 1.2, roughness: 1 }); m.color.set(o.color !== undefined ? o.color : 0xb5653a); if (T.Color.prototype.convertSRGBToLinear && !('colorSpace' in new T.Texture())) m.color.convertSRGBToLinear(); m.userData.tile = 1;
  const sp = new T.SphereGeometry(r, 28, 20); const grp = new T.Group(), me = new T.Mesh(sp, m); me.castShadow = me.receiveShadow = true; me.scale.set(1, .92, 1); me.position.y = r * .92; grp.add(me);
  const tail = new T.Mesh(sweep(curve([[r * .9, r * .5, 0], [r * 1.4, r * .1, r * .4], [r * 1.9, .002, r * .5]]), .0035, 5, 10), m); tail.castShadow = true; grp.add(tail); return grp;
};
/* one knitting needle, centred, along y (about .3 long), with a knob */
P.needle = function (o) { o = o || {}; const b = B(), L = o.len || .3; b.add(sweep(curve([[0, -L / 2, 0], [0, L / 2, 0]]), s => .0024 - .0016 * Math.pow(1 - s, 6), 6, 2), 'ashwood'); b.add(ellipsoid(.0055, .0055, .0055, 8, 6), 'ashwood', { p: [0, L / 2 + .002, 0] }); return b.build('needle'); };
});
