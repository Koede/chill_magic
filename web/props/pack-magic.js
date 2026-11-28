/* Magic and curiosities pack: sixteen props for the study, library, tower, lab and cabinet displays.
 *
 * Classic script (works from disk, three.js r128 or newer). Needs prop-kit.js first. Adds window.MagicProps.
 *   const P = Props.create(THREE, { textureBase: '../../assets/textures/' });
 *   const M = MagicProps.create(P);
 *   scene.add(M.potionBottle({ shape: 'flask', tint: 0x7fd18a }));   // THREE.Group, origin on the table, y up, metres
 *
 * Same builder as the prop kit: curved parts are lathes, sweeps and extrusions, boxes are rounded, parts merge per
 * material, and materials are full PBR. Exceptions, noted on each prop: the wand lies on the floor, the mobile hangs
 * from its origin, the starred chart stands on its foot.
 */
(function () {
'use strict';
const TAU = Math.PI * 2;
let _s = 9001;
const rnd = () => { _s = (_s * 1664525 + 1013904223) >>> 0; return _s / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd();

window.MagicProps = { create };

function create(P) {
  const T = P.T;
  const B = () => new P.Builder();
  const { lathe, fillet, rbox, sweep, ellipsoid, curve, extrude } = P.geo;
  const M = {};

  /* small helpers */
  const NEW_COLOR = 'colorSpace' in new T.Texture();
  const srgbCanvas = c => { const t = new T.CanvasTexture(c); if (NEW_COLOR) t.colorSpace = 'srgb'; else t.encoding = T.sRGBEncoding; t.anisotropy = 4; return t; };
  const circle = (R, n) => { const a = []; for (let i = 0; i < n; i++) { const t = i / n * TAU; a.push([Math.cos(t) * R, 0, Math.sin(t) * R]); } return a; };
  const ring = (R, tubeR, n) => sweep(curve(circle(R, n), true), tubeR, 6, n);                 // closed loop in the XZ plane
  const tube = (pts, rad, segs, radial) => sweep(curve(pts), rad, radial || 8, segs || 8);     // constant-radius tube
  /* radius of a corner profile at height y (profile points are [r, y]) */
  const rAt = (pts, y) => {
    for (let i = 0; i < pts.length - 1; i++) { const a = pts[i], c = pts[i + 1]; if (y >= a[1] && y <= c[1]) { const t = (y - a[1]) / ((c[1] - a[1]) || 1); return a[0] + (c[0] - a[0]) * t; } }
    return 0;
  };

  /* ------------------------------------------------------------------ potion bottle (any shape, filled, corked) */
  const BOTTLE = {
    round: [[0, 0], [.04, 0, .012], [.05, .03, .02], [.058, .07], [.05, .105, .02], [.02, .13, .008], [.018, .16]],
    tall: [[0, 0], [.03, 0, .008], [.032, .1], [.028, .15, .01], [.016, .18, .008], [.016, .22]],
    flask: [[0, 0], [.05, 0, .01], [.055, .05], [.02, .12, .02], [.014, .14, .004], [.014, .18]],
    gourd: [[0, 0], [.03, 0, .01], [.045, .04, .03], [.06, .09, .03], [.04, .13, .02], [.022, .15, .01], [.02, .18]],
    squat: [[0, 0], [.06, 0, .01], [.07, .05, .03], [.066, .09, .02], [.04, .11, .01], [.03, .12]]
  };
  const LIQUID = { round: 0xb8382a, tall: 0x3f8fd0, flask: 0x7fd18a, gourd: 0xd9a23a, squat: 0x8a4fb0 };
  function potionInto(b, o) {
    o = o || {};
    const shape = BOTTLE[o.shape] ? o.shape : 'round', pts = BOTTLE[shape], top = pts[pts.length - 1][1], nr = pts[pts.length - 1][0];
    const liquid = o.tint !== undefined ? o.tint : LIQUID[shape], fill = top * (o.fill || .5);
    b.add(lathe(fillet(pts), 26), 'glass');
    const ys = [.005, fill * .35, fill * .7, fill];
    b.add(lathe([[0, ys[0]]].concat(ys.map(y => [rAt(pts, y) * .86, y]), [[0, fill]]), 24), { color: liquid, rough: .08, emissive: liquid, emissiveIntensity: .12 });
    const cr = nr * 1.15;
    b.add(lathe(fillet([[0, top - .004], [cr, top - .004, .003], [cr, top + .02, .004], [0, top + .024]]), 16), { color: 0xb58a58, rough: .95 });
  }
  M.potionBottle = o => { const b = B(); potionInto(b, o); return b.build('potion bottle'); };

  /* ------------------------------------------------------------------ crystals (hex prisms with pointed tips) */
  function crystalsInto(b, o) {
    o = o || {}; const n = o.n || 7, sc = o.scale || 1, cols = o.colors || [0x9a6ad0, 0x7d5cc0, 0xb88ae0];
    for (let i = 0; i < n; i++) {
      const h = rr(.07, .16) * sc, r = rr(.012, .02) * sc, a = rnd() * TAU, d = rnd() * .035 * sc, col = cols[i % cols.length];
      b.add(lathe([[0, 0], [r, 0], [r, h * .7], [r * .5, h * .9], [0, h]], 6), { color: col, rough: .08, opacity: .9, emissive: col, emissiveIntensity: .06 },
        { p: [Math.cos(a) * d, .01 * sc, Math.sin(a) * d], r: [rr(-.3, .3), rnd() * TAU, rr(-.3, .3)] });
    }
  }
  M.crystalCluster = o => {
    o = o || {}; const b = B();
    b.add(rbox(.2, .03, .17, .012, 2), 'slate', { p: [0, .015, 0] });
    crystalsInto(b, { n: o.n || 7, colors: o.colors });
    return b.build('crystal cluster');
  };

  /* ------------------------------------------------------------------ orrery: sun, four planets on tilted orbits */
  M.orrery = () => {
    const b = B(), C = .34;
    b.add(lathe(fillet([[0, 0], [.26, 0, .02], [.27, .03, .01], [.27, .05], [0, .06]]), 40), 'walnut');
    b.add(tube([[0, .06, 0], [0, C, 0]], .008, 4, 8), 'brass');
    b.add(ellipsoid(.035, .035, .035, 20, 14), { color: 0xffc070, emissive: 0xff9a30, emissiveIntensity: .7, rough: .3 }, { p: [0, C, 0] });
    [[.075, 0x9c8e7a], [.12, 0x7aa0b8], [.17, 0xd07a4a], [.22, 0x9b7acd]].forEach(([R, col], i) => {
      b.push({ p: [0, C, 0], r: [.12 + i * .18, 0, 0] });
      b.add(ring(R, .0025, 64), 'brass');
      const s = .011 + i * .002, a = .4 + i * 1.3;
      b.add(ellipsoid(s, s, s, 14, 10), { color: col, rough: .6 }, { p: [Math.cos(a) * R, 0, Math.sin(a) * R] });
      b.pop();
    });
    return b.build('orrery');
  };

  /* ------------------------------------------------------------------ armillary sphere: rings on a walnut foot, tilted axis */
  M.armillary = () => {
    const b = B(), R = .2, cy = .5;
    b.add(lathe(fillet([[0, 0], [.15, 0, .02], [.16, .02, .01], [.12, .04, .01], [.03, .05], [0, .05]]), 36), 'walnut');
    b.add(tube([[0, .05, 0], [0, cy - R, 0]], .012, 6, 10), 'brass');
    b.push({ p: [0, cy, 0] });
    b.add(ring(R, .006, 64), 'brass');                                              // equator
    b.add(ring(R, .006, 64), 'brass', { r: [Math.PI / 2, 0, 0] });                  // meridians
    b.add(ring(R, .006, 64), 'brass', { r: [Math.PI / 2, Math.PI / 2, 0] });
    b.add(ring(R * .78, .005, 64), 'brass', { r: [Math.PI / 4, 0, 0] });
    b.push({ r: [0, 0, .41] });                                                     // the earth's tilt, about 23.5 degrees
    b.add(tube([[0, -R - .03, 0], [0, R + .03, 0]], .004, 2, 6), 'brass');
    b.add(ring(R * .82, .005, 64), 'brass');
    b.add(ellipsoid(.04, .04, .04, 20, 14), 'glazeBlue');
    b.pop(); b.pop();
    return b.build('armillary sphere');
  };

  /* ------------------------------------------------------------------ wand: lies on the floor, centred on its origin */
  M.wand = o => {
    o = o || {}; const b = B(), L = o.length || .34;
    b.add(sweep(curve([[0, 0, 0], [0, L * .5, .002], [0, L, 0]]), t => .0135 - .0085 * t, 10, 16), 'darkwood');
    b.add(lathe(fillet([[0, 0], [.0145, 0, .002], [.0145, .02], [0, .02]]), 12), 'brass');
    b.add(lathe(fillet([[0, 0], [.0175, 0, .003], [.0175, .03, .003], [0, .03]]), 14), 'leather', { p: [0, L * .26, 0] });
    b.add(ellipsoid(.0105, .0105, .0105, 14, 10), { color: 0xffd27a, emissive: 0xffa630, emissiveIntensity: .6, rough: .2 }, { p: [0, L + .006, 0] });
    const g = b.build('wand');
    g.rotation.z = Math.PI / 2; g.position.set(L / 2, .0145, 0);
    return g;
  };

  /* ------------------------------------------------------------------ staff in a stand: a copper-wrapped staff in a brass collar with a claw head */
  M.staffStand = o => {
    o = o || {}; const b = B(), H = o.h || 1.5, base = .07;
    b.add(lathe(fillet([[0, 0], [.2, 0, .02], [.21, .03, .01], [.12, .05, .01], [.05, base], [0, base]]), 40), 'walnut');
    b.add(lathe(fillet([[.02, 0], [.03, .006, .004], [.03, .02], [.02, .026]]), 20), 'brass', { p: [0, base, 0] });
    b.add(sweep(curve([[0, base, 0], [.004, .8, 0], [0, H, 0]]), t => .02 - .0085 * t, 10, 24), 'darkwood');
    const helix = []; for (let i = 0; i <= 80; i++) { const t = i / 80, a = t * TAU * 6, rad = .0215 - .0085 * t * .98, y = base + .03 + t * (H - base - .25);
      helix.push([Math.cos(a) * rad, y, Math.sin(a) * rad]); }
    b.add(sweep(curve(helix), .0028, 4, 160), 'copper');
    b.add(ellipsoid(.03, .045, .03, 20, 14), { color: 0xffb040, emissive: 0xff9a20, emissiveIntensity: .45, rough: .15, opacity: .85 }, { p: [0, H + .05, 0] });
    for (let i = 0; i < 3; i++) { const a = i / 3 * TAU;
      b.add(tube([[Math.cos(a) * .012, H - .02, Math.sin(a) * .012], [Math.cos(a) * .04, H + .03, Math.sin(a) * .04], [Math.cos(a) * .02, H + .08, Math.sin(a) * .02]], .0035, 8, 5), 'copper'); }
    return b.build('staff with stand');
  };

  /* ------------------------------------------------------------------ tarot: a card deck, or three cards fanned on velvet */
  M.tarot = o => {
    o = o || {}; const b = B();
    if (o.spread) {
      b.add(rbox(.62, .004, .46, .002, 2), 'velvet', { p: [0, .002, 0], mo: { color: 0x6e1f36 } });
      [-1, 0, 1].forEach((k, i) => {
        b.push({ p: [k * .09, .007, 0], r: [0, -k * .25, 0] });
        b.add(rbox(.07, .002, .12, .0008, 1), 'paper', { mo: { color: i === 1 ? 0xd9c79c : 0xe9dcb8 } });
        b.add(rbox(.028, .0015, .004, .0003, 1), 'redleather', { p: [0, .0012, 0] });
        b.add(rbox(.004, .0015, .028, .0003, 1), 'redleather', { p: [0, .0012, 0] });
        b.pop();
      });
      return b.build('tarot spread');
    }
    b.add(rbox(.07, .045, .12, .003, 2), 'paper', { p: [0, .0225, 0], mo: { color: 0x3b2a4d } });
    b.push({ p: [0, .046, 0], r: [0, .2, 0] });
    b.add(rbox(.068, .002, .118, .0008, 1), 'paper', { mo: { color: 0xe9dcb8 } });
    b.add(rbox(.028, .0015, .004, .0003, 1), 'redleather', { p: [0, .0012, 0] });
    b.add(rbox(.004, .0015, .028, .0003, 1), 'redleather', { p: [0, .0012, 0] });
    b.pop();
    return b.build('tarot deck');
  };

  /* ------------------------------------------------------------------ crystal ball on a claw stand */
  M.crystalBall = o => {
    o = o || {}; const b = B(), R = o.r || .1, cy = .07 + R;
    b.add(lathe(fillet([[0, 0], [.11, 0, .02], [.12, .02, .012], [.08, .04, .01], [.06, .06], [0, .06]]), 40), 'darkwood');
    b.add(lathe(fillet([[.04, .05], [.07, .07, .01], [.06, .085, .005], [.05, .095], [0, .095]]), 28), 'iron');
    for (let i = 0; i < 3; i++) { const a = i / 3 * TAU + .5;
      b.add(tube([[Math.cos(a) * .07, .09, Math.sin(a) * .07], [Math.cos(a) * (R * .8 + .008), cy - R * .6, Math.sin(a) * (R * .8 + .008)], [Math.cos(a) * (R * .92 + .006), cy + R * .4, Math.sin(a) * (R * .92 + .006)]], .005, 10, 6), 'brass'); }
    b.add(ellipsoid(R, R, R, 40, 28), 'glass', { p: [0, cy, 0] });
    b.add(ellipsoid(R * .86, R * .86, R * .86, 28, 20), { color: 0x9fd0ff, emissive: 0x5aa0ff, emissiveIntensity: .35, rough: .9, opacity: .22, noShadow: true }, { p: [0, cy, 0] });
    b.add(ellipsoid(.018, .012, .012, 10, 8), { color: 0xffffff, emissive: 0xffffff, emissiveIntensity: .6, rough: .2 }, { p: [-R * .35, cy + R * .5, R * .6] });
    return b.build('crystal ball');
  };

  /* ------------------------------------------------------------------ rune stones (shared with the cabinet) */
  function stoneInto(b, x, y0, z, o) {
    o = o || {}; const s = o.s || 1, rx = .045 * s, ry = .022 * s, rz = .036 * s;
    b.push({ p: [x, y0 + ry * .7, z], r: [0, o.rot !== undefined ? o.rot : rnd() * TAU, 0] });
    b.add(ellipsoid(rx, ry, rz, 14, 10), 'slate', { mo: { color: o.color || 0xc9c0b0 } });
    for (let k = 0; k < (o.marks || 2); k++) {
      b.add(rbox(rr(.012, .02) * s, .0015, .0035 * s, .0008, 1), 'black', { p: [rr(-.3, .3) * rx, ry * .96 + .0015, rr(-.3, .3) * rz], r: [0, rr(-1.2, 1.2), 0] });
    }
    b.pop();
  }
  M.runeStones = o => {
    o = o || {}; const b = B(), tints = [0xd8d0c0, 0xa89e90, 0x8c8478]; _s = (o.seed || 3) * 211;
    for (let i = 0; i < (o.n || 9); i++) {
      const x = (i % 3 - 1) * .12 + rr(-.012, .012), z = (Math.floor(i / 3) - 1) * .11 + rr(-.012, .012);
      stoneInto(b, x, 0, z, { s: rr(.85, 1.1), color: tints[i % 3], marks: 2 + (i % 2), rot: rnd() * TAU });
    }
    return b.build('rune stones');
  };

  /* ------------------------------------------------------------------ curio cabinet: walnut vitrine, glazed front, potions, crystals, books, stones (no skulls) */
  M.curioCabinet = o => {
    o = o || {}; const b = B(), w = o.w || .7, h = o.h || 1.3, d = o.d || .3, t = .022, base = .09, H = h - base, wood = o.wood || 'walnut';
    [-1, 1].forEach(sx => [-1, 1].forEach(sz => b.add(rbox(.04, .05, .04, .01, 1), 'darkwood', { p: [sx * (w / 2 - .05), .025, sz * (d / 2 - .05)] })));
    b.add(rbox(w, .04, d, .008, 2), wood, { p: [0, .07, 0] });
    b.add(rbox(t, H, d, .006, 2), wood, { p: [-(w / 2 - t / 2), base + H / 2, 0] });
    b.add(rbox(t, H, d, .006, 2), wood, { p: [w / 2 - t / 2, base + H / 2, 0] });
    b.add(rbox(w + .02, .03, d + .02, .008, 2), wood, { p: [0, h - .015, 0] });
    b.add(rbox(w - 2 * t, H, .014, .004, 2), wood, { p: [0, base + H / 2, -d / 2 + .007] });
    const shelves = [.36, .68].map(f => base + H * f);
    shelves.forEach(y => b.add(rbox(w - 2 * t, .018, d - .02, .004, 2), wood, { p: [0, y, 0] }));
    b.add(rbox(w - 2 * t, H, .004, .0015, 1), 'glass', { p: [0, base + H / 2, d / 2 - .008] });
    b.add(rbox(w - 2 * t, .016, .02, .004, 1), 'darkwood', { p: [0, base + .008, d / 2 - .01] });
    b.add(rbox(w - 2 * t, .02, .02, .004, 1), 'darkwood', { p: [0, h - .03, d / 2 - .01] });
    [-1, 1].forEach(sx => b.add(rbox(.016, H, .02, .004, 1), 'darkwood', { p: [sx * (w / 2 - t - .008), base + H / 2, d / 2 - .01] }));
    const s0 = shelves[0] + .009, s1 = shelves[1] + .009;
    b.push({ p: [-.19, s0, 0] }); potionInto(b, { shape: 'flask' }); b.pop();
    b.push({ p: [-.04, s0, 0] }); potionInto(b, { shape: 'round', tint: 0x3f8fd0 }); b.pop();
    b.push({ p: [.12, s0, 0] }); crystalsInto(b, { n: 4, scale: .6 }); b.pop();
    [['leather', 0], ['redleather', .024], ['leather', .048]].forEach(([mat, dy], k) => b.add(rbox(.13 - k * .01, .024, .09, .003, 1), mat, { p: [-.12, s1 + .012 + dy, 0], r: [0, k === 2 ? .1 : 0, 0] }));
    b.add(lathe(fillet([[0, 0], [.05, 0, .01], [.055, .06, .01], [.05, .09], [0, .09]]), 24), 'glazeGreen', { p: [.14, s1, 0] });
    stoneInto(b, -.1, base, .05, { s: .6, marks: 1 });
    stoneInto(b, .02, base, -.03, { s: .5, marks: 2 });
    return b.build('curio cabinet');
  };

  /* ------------------------------------------------------------------ brass compass: pocket compass with a glass lid, lies on the floor */
  M.brassCompass = () => {
    const b = B();
    b.add(lathe(fillet([[0, 0], [.05, 0, .01], [.052, .012], [.05, .02, .006], [0, .022]]), 40), 'brass');
    b.add(lathe([[0, .017], [.042, .017], [.042, .018], [0, .018]], 40), 'parchment');
    for (let i = 0; i < 16; i++) { const a = i / 16 * TAU;
      b.add(rbox(.002, .001, .006 + (i % 4 === 0 ? .004 : 0), .0003, 1), 'black', { p: [Math.cos(a) * .036, .0185, Math.sin(a) * .036], r: [0, Math.PI / 2 - a, 0] }); }
    b.push({ p: [0, .0195, 0], r: [0, .6, 0] });
    b.add(rbox(.005, .0015, .034, .0005, 1), { color: 0xb8402e, rough: .4, metal: .6 }, { p: [0, 0, .017] });
    b.add(rbox(.005, .0015, .034, .0005, 1), { color: 0xd9dde2, rough: .3, metal: 1 }, { p: [0, 0, -.017] });
    b.pop();
    b.add(lathe(fillet([[0, 0], [.004, 0, .001], [.004, .004], [0, .004]]), 10), 'brass', { p: [0, .0195, 0] });
    b.add(lathe([[0, .024], [.044, .024], [.044, .026], [0, .026]], 40), 'glass');
    return b.build('brass compass');
  };

  /* ------------------------------------------------------------------ star chart on a walnut frame, painted canvas */
  M.starChart = () => {
    const b = B(), W = .5, H = .38, fw = .024, fd = .022, base = .02, yc = base + H / 2 + fw;
    const cw = 800, ch = 608, cv = document.createElement('canvas'); cv.width = cw; cv.height = ch;
    const g = cv.getContext('2d');
    g.fillStyle = '#0d1a2e'; g.fillRect(0, 0, cw, ch);
    g.strokeStyle = 'rgba(214,190,130,.28)'; g.lineWidth = 2;
    [120, 220, 320].forEach(r => { g.beginPath(); g.arc(cw / 2, ch / 2, r, 0, TAU); g.stroke(); });
    for (let i = 0; i < 300; i++) { const x = rnd() * cw, y = rnd() * ch, r = rnd() < .06 ? 2.2 : .4 + rnd() * 1.2;
      g.fillStyle = `rgba(255,246,220,${.45 + rnd() * .5})`; g.beginPath(); g.arc(x, y, r, 0, TAU); g.fill(); }
    for (let k = 0; k < 3; k++) {
      const cx = cw / 2 + rr(-220, 220), cy = ch / 2 + rr(-170, 170), pts = [];
      for (let i = 0; i < 5; i++) pts.push([cx + rr(-90, 90), cy + rr(-70, 70)]);
      g.strokeStyle = 'rgba(170,200,255,.55)'; g.lineWidth = 1.5; g.beginPath();
      pts.forEach((p, i) => (i ? g.lineTo : g.moveTo).call(g, p[0], p[1])); g.stroke();
      g.fillStyle = '#fff6dc'; pts.forEach(p => { g.beginPath(); g.arc(p[0], p[1], 3, 0, TAU); g.fill(); });
    }
    g.strokeStyle = '#c9a46a'; g.lineWidth = 10; g.strokeRect(5, 5, cw - 10, ch - 10);
    const mat = new T.MeshStandardMaterial({ map: srgbCanvas(cv), roughness: .75, metalness: 0 });
    mat.userData.tile = 1; mat.userData.noShadow = false;
    b.add(new T.PlaneGeometry(W, H), mat, { p: [0, yc, .001] });
    b.add(rbox(W + 2 * fw, fw, fd, .004, 2), 'darkwood', { p: [0, yc + H / 2 + fw / 2, 0] });
    b.add(rbox(W + 2 * fw, fw, fd, .004, 2), 'darkwood', { p: [0, yc - H / 2 - fw / 2, 0] });
    [-1, 1].forEach(s => b.add(rbox(fw, H, fd, .004, 2), 'darkwood', { p: [s * (W / 2 + fw / 2), yc, 0] }));
    b.add(rbox(W, H, .006, .002, 1), 'darkwood', { p: [0, yc, -.004] });                  // backing board
    b.add(rbox(.2, base, .1, .004, 1), 'darkwood', { p: [0, base / 2, 0] });
    return b.build('star chart');
  };

  /* ------------------------------------------------------------------ bottle with a tiny ship */
  M.shipInBottle = () => {
    const b = B();
    b.add(lathe(fillet([[0, 0], [.035, 0, .01], [.04, .04, .02], [.04, .09, .02], [.03, .115], [.012, .13, .006], [.012, .15]]), 30), 'glass');
    b.add(lathe([[0, .002], [.034, .002], [.034, .03], [0, .03]], 30), 'water');
    b.add(lathe(fillet([[0, .14], [.016, .14, .003], [.016, .165, .004], [0, .168]]), 14), { color: 0xb58a58, rough: .95 });
    b.push({ p: [0, .02, 0] });
    b.add(rbox(.05, .014, .016, .004, 2), 'darkwood', { p: [0, .012, 0] });
    b.add(rbox(.014, .01, .012, .003, 1), 'darkwood', { p: [-.012, .024, 0] });
    b.add(tube([[.004, .019, 0], [.004, .075, 0]], .0012, 2, 4), 'darkwood');
    b.add(new T.PlaneGeometry(.026, .03), 'parchment', { p: [.017, .048, 0] });
    b.pop();
    return b.build('ship in bottle');
  };

  /* ------------------------------------------------------------------ hanging moon-and-star mobile: origin is the hook */
  M.moonMobile = () => {
    const b = B(), wire = { color: 0x2a2a2a, rough: .9 };
    const crescent = R => {                                                   // outer arc on the left, inner arc cut back through it
      const r = R * .85, d = R * .45, x = (R * R - r * r + d * d) / (2 * d), y = Math.sqrt(R * R - x * x), th = Math.atan2(y, x);
      const s = new T.Shape(); s.absarc(0, 0, R, th, TAU - th, false); s.absarc(d, 0, r, Math.atan2(-y, x - d), Math.atan2(y, x - d), true); return s; };
    const star = R => { const s = new T.Shape(); for (let i = 0; i < 10; i++) { const rad = i % 2 ? R * .45 : R, a = i / 10 * TAU + Math.PI / 2, x = Math.cos(a) * rad, y = Math.sin(a) * rad; if (i) s.lineTo(x, y); else s.moveTo(x, y); } s.closePath(); return s; };
    b.add(tube([[0, 0, 0], [0, -.3, 0]], .002, 2, 6), wire);
    b.add(tube([[-.25, -.3, 0], [0, -.3, 0], [.25, -.3, 0]], .0035, 8, 6), 'brass');
    [-.2, .06, .22].forEach(x => b.add(tube([[x, -.3, 0], [x, -.36, 0]], .0008, 2, 4), wire));
    b.add(extrude(crescent(.07), .012, .003, 20), { color: 0xf2e6c4, rough: .35, tile: .3 }, { p: [-.2, -.43, 0] });
    b.add(extrude(star(.06), .01, .003, 10), 'brass', { p: [.06, -.42, 0] });
    b.add(extrude(star(.036), .008, .002, 10), 'brass', { p: [.22, -.396, 0] });
    return b.build('moon and star mobile');
  };

  /* ------------------------------------------------------------------ mortar of glowing powder */
  M.mortar = () => {
    const b = B(), glow = { color: 0x9fe8ff, rough: .9, emissive: 0x3fd0ff, emissiveIntensity: 1.1 };
    b.add(lathe(fillet([[0, 0], [.07, 0, .02], [.11, .05, .04], [.122, .09, .01], [.124, .1]]).concat([[.1, .1], [.1, .088], [.07, .04, .03], [0, .03]]), 36), 'basalt');
    b.add(ellipsoid(.085, .03, .085, 24, 14), glow, { p: [0, .075, 0] });
    for (let i = 0; i < 6; i++) b.add(ellipsoid(.006, .005, .006, 8, 6), glow, { p: [rr(-.05, .05), .09 + rr(0, .01), rr(-.05, .05)] });
    b.add(sweep(curve([[.03, .2, .02], [.04, .13, .012], [.03, .09, .005]]), t => .016 - .007 * t, 10, 16), 'darkwood');
    b.add(ellipsoid(.016, .016, .016, 14, 10), 'darkwood', { p: [.03, .2, .02] });
    return b.build('mortar of glowing powder');
  };

  /* ------------------------------------------------------------------ bell jar with a flower on a walnut plinth */
  M.bellJar = o => {
    o = o || {}; const b = B(), petal = o.color || 0xb8364e;
    b.add(rbox(.26, .03, .26, .01, 2), 'walnut', { p: [0, .015, 0] });
    b.add(lathe(fillet([[.1, .03], [.116, .03, .02], [.12, .06], [.115, .12, .03], [.09, .18, .03], [.04, .21], [0, .215]]), 40), 'glass');
    b.add(tube([[0, .03, 0], [.005, .09, .01], [.02, .13, 0], [.03, .155, 0]], .0035, 10, 5), { color: 0x4f7a3a, rough: .8 });
    b.add(ellipsoid(.022, .006, .011, 14, 8), { color: 0x5e8c44, rough: .7 }, { p: [.012, .085, .008], r: [0, 0, .5] });
    b.add(ellipsoid(.022, .006, .011, 14, 8), { color: 0x5e8c44, rough: .7 }, { p: [.018, .12, -.01], r: [0, 1.2, -.4] });
    for (let i = 0; i < 6; i++) { const a = i / 6 * TAU;
      b.add(ellipsoid(.017, .008, .011, 12, 8), { color: petal, rough: .5 }, { p: [.03 + Math.cos(a) * .012, .158, Math.sin(a) * .012], r: [0, -a, .3] }); }
    b.add(ellipsoid(.007, .007, .007, 10, 8), { color: 0xe8c04a, rough: .4 }, { p: [.03, .162, 0] });
    return b.build('bell jar with flower');
  };

  return M;
}
})();
