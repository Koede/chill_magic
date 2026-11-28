/* Walk-in closet pack: fourteen pieces for the 1.6 m by 1.6 m closet that replaces the bedroom wardrobe.
 *
 * Classic script. Load it after prop-kit.js (it uses window.Props). Adds window.PropsCloset.
 *   const P = Props.create(THREE, { textureBase: '../../assets/textures/' });
 *   const K = PropsCloset.install(P);                     // once per P
 *   const rail = K.hangingRail({ len: 1.2 });             // THREE.Group, metres, y up
 *
 * Pieces: hangingRail, shoeRack, closetBench, fullMirror, hatBoxes, trunk, shelvesFolded, dressForm, laundryBasket,
 * beltScarfRack, drawerUnit, closetLantern, stepStool, atticHatch.
 * Clothing that is already in pack-clothing (boots, cloak, coat on stand, folded clothes, scarf, gloves) is not repeated here.
 *
 * Conventions (same as the prop kit and the clothing pack):
 *   - origin on the floor, y up, +z is the front (what you face when you use it), the back sits on the wall at z = 0 or z = -d/2
 *     (hangingRail, beltScarfRack, shelvesFolded, drawerUnit, shoeRack, atticHatch have their back plane at z = 0; the others are centred);
 *   - every part is a rounded box, lathe, swept tube, ellipsoid or extrusion, merged per material, full PBR from the kit's photo sets;
 *   - garments are two-shell sheets with folds, so either side shows without a double-sided material.
 * Nothing here touches a room page. Free packs: checked, nothing CC0 fits better than what the repo already has (see the PR).
 */
(function () {
'use strict';
const TAU = Math.PI * 2, PI = Math.PI;
window.PropsCloset = { install };

function install(P) {
  const T = P.T, G = P.geo, B = () => new P.Builder(), curve = G.curve;
  const V = (x, y, z) => new T.Vector3(x, y, z);
  const pick = (o, k, d) => (o && o[k] !== undefined ? o[k] : d);
  P.addMaterial('mirrorGlass', { color: 0xcdd8da, rough: .03, metal: .95, emissive: 0x141c20, noShadow: false });
  P.addMaterial('wicker', { tex: 'rough_linen', tile: .22, tint: 0xb98f58 });
  P.addMaterial('cord', { tex: 'rough_linen', tile: .1, tint: 0xd8c8a0 });
  P.addMaterial('darkvoid', { color: 0x050403, rough: 1 });
  P.addMaterial('cardboard', { tex: 'paper005', tile: .2 });

  /* a straight rod between two points */
  function rod(b, a, c, r, mat, o) { b.add(G.sweep(curve([a, c]), r, 8, 2), mat, o); }
  /* a sheet f(u, v) -> [x, y, z], two shells so both faces show; uv in metres through su, sv */
  function sheet(b, nu, nv, f, mat, o) {
    o = o || {}; const pos = [], uv = [];
    for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) { const u = i / nu, v = j / nv, p = f(u, v); pos.push(p[0], p[1], p[2]); uv.push(u * (o.su || 1), v * (o.sv || 1)); }
    const fr = [], bk = [];
    for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) { const a = j * (nu + 1) + i, b1 = a + 1, c = a + nu + 1, d = c + 1; fr.push(a, c, b1, b1, c, d); bk.push(a, b1, c, c, b1, d); }
    [fr, bk].forEach(idx => { const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals(); b.add(g, mat, { tint: o.tint }); });
  }
  /* a turned leg or foot: bun, ring, taper */
  const leg = (h, r) => G.lathe(G.fillet([[0, 0], [r * .8, 0, .004], [r * 1.05, h * .12, .01], [r * .7, h * .3], [r * .62, h * .7], [r * .85, h * .86, .006], [r * .8, h], [0, h]], 3), 18);

  /* ------------------------------------------------------------------ garments */
  /* one wooden hanger with a garment, hung at (x, yTop) on a rail along x. kind: robe | dress | tunic | cloak | shirt */
  function hanger(b, x, y, z, ry) {
    b.push({ p: [x, y, z], r: [0, ry || 0, 0] });
    b.add(G.sweep(curve([[-.2, -.075, 0], [-.1, -.026, 0], [0, 0, 0], [.1, -.026, 0], [.2, -.075, 0]]), .0055, 6, 14, { ry: .012 }), 'walnut');
    b.add(G.sweep(curve([[0, 0, 0], [0, .022, 0], [.012, .04, 0], [0, .058, 0], [-.012, .048, 0], [-.006, .036, 0]]), .0022, 5, 14), 'brass');
    b.add(G.rbox(.4, .008, .012, .004, 2), 'walnut', { p: [0, -.105, 0] });
    b.pop();
  }
  function garment(b, kind, tint, x, y, z, ry, mat) {
    hanger(b, x, y, z, ry);
    b.push({ p: [x, y, z], r: [0, ry || 0, 0] });
    const top = -.045, f = { robe: [.9, .2, .34], dress: [1.05, .17, .4], tunic: [.68, .2, .27], cloak: [1.0, .21, .4], shirt: [.62, .19, .24] }[kind], len = f[0], hs = f[1], hh = f[2];
    const phase = x * 17.3;
    sheet(b, 18, 20, (u, v) => {
      const s = (u - .5) * 2, y0 = top - v * len;
      let hw;
      if (kind === 'dress') hw = v < .08 ? hs * (1 - v * 4) + .02 : v < .32 ? .1 + (.32 - v) * .1 + .02 * (v - .08) : .1 + (v - .32) * (hh - .1) / .68 * 1.15;
      else if (kind === 'robe') hw = hs * (1 - Math.min(v, .12) * 2) + (hh - hs) * Math.pow(v, 1.15);
      else if (kind === 'cloak') hw = hs + (hh - hs) * Math.pow(v, 1.0);
      else hw = hs * (v < .1 ? 1 - v * 1.6 : .84 + (v - .1) * (hh / hs - .84) * .6);
      const fold = Math.sin(s * 6.3 + phase) * .014 * v * (kind === 'shirt' ? .6 : 1.4) + Math.sin(s * 11 + phase * .7) * .006 * v;
      const drape = kind === 'shirt' || kind === 'tunic' ? .008 : .012;
      return [s * hw, y0, fold + drape * (1 - Math.abs(s)) - .01 * v * Math.abs(s)];
    }, mat, { tint, su: .5, sv: 1 });
    /* sleeves: tubes from the shoulder down the side */
    if (kind !== 'cloak') [-1, 1].forEach(s => {
      const sl = kind === 'dress' ? .3 : kind === 'shirt' ? .36 : .5;
      b.add(G.sweep(curve([[s * (hs - .02), top - .02, 0], [s * (hs + .035), top - sl * .45, .012], [s * (hs + .05), top - sl, .02]]), t => .034 - .011 * t + (kind === 'robe' ? .012 * t : 0), 9, 10), mat, { tint });
    });
    /* collar / neckline detail */
    b.add(G.sweep(curve([[-.05, top + .002, .012], [0, top - .05, .014], [.05, top + .002, .012]]), .007, 6, 10), mat, { tint: kind === 'dress' ? 0xe8dcc0 : tint });
    if (kind === 'robe') b.add(G.sweep(curve([[-.17, top - .28, .02], [-.02, top - .3, .03], [.12, top - .29, .02], [.2, top - .36, .02]]), .012, 6, 12), 'linen', { tint: 0xd8c9a0 }); /* sash */
    if (kind === 'dress') [.2, .3, .4].forEach(v => b.add(G.ellipsoid(.006, .006, .004, 6, 5), 'brass', { p: [0, top - v * len * .55, .02] }));
    b.pop();
  }

  /* ------------------------------------------------------------------ 1. hanging rail with garments */
  /* a brass-capped oak rail on two wall brackets, 1.75 m up, hung with robes, dresses, tunics and a cloak.
   * Back plane z = 0, rail at z = .3, garments face +z. o.len = rail length in metres (default 1.4). */
  function hangingRail(o) {
    const L = pick(o, 'len', 1.4), H = 1.75, rz = .3, b = B();
    rod(b, [-L / 2, H, rz], [L / 2, H, rz], .016, 'oak');
    [-1, 1].forEach(s => {
      const x = s * (L / 2 - .02);
      b.add(G.rbox(.05, .13, .014, .004, 2), 'iron', { p: [x, H + .02, .007] });                         /* wall plate */
      rod(b, [x, H + .03, .014], [x, H + .03, rz], .009, 'iron');                                          /* arm */
      b.add(G.lathe([[.021, 0], [.025, .01, 'h'], [.02, .04], [0, .04]], 14), 'brass', { p: [x, H - .02, rz], r: [0, 0, 0] }); /* cup */
      [0, 1].forEach(k => b.add(G.ellipsoid(.018, .018, .018, 10, 8), 'brass', { p: [s * L / 2, H, rz] }));
    });
    const kinds = ['robe', 'dress', 'tunic', 'dress', 'cloak', 'robe', 'shirt', 'tunic', 'dress', 'robe'], cols = [0x3d3b63, 0x8a2f3c, 0xc9b48a, 0x4c6b52, 0x2d3245, 0x6a3a5a, 0xe4dcc8, 0x6b5a3a, 0xa05a3a, 0x30484f];
    const mats = ['wool', 'velvet', 'linen', 'damask', 'wool', 'velvet', 'linen', 'wool', 'wool', 'velvet'];
    const n = Math.max(3, Math.floor((L - .12) / .125));
    for (let i = 0; i < n; i++) { const k = i % kinds.length; garment(b, kinds[k], cols[k], -L / 2 + .08 + i * (L - .16) / (n - 1), H - .015, rz + (i % 2) * .012, ((i % 3) - 1) * .07, mats[k]); }
    return b.build('hanging rail');
  }

  /* ------------------------------------------------------------------ 2. shoe rack */
  function shoe(b, tint, x, y, z, ry, heel) {
    b.push({ p: [x, y, z], r: [0, ry || 0, 0] });
    b.add(G.rbox(.075, .014, .24, .006, 2), 'leather', { p: [0, .007, 0], tint: 0x241810 });
    b.add(G.ellipsoid(.04, .036, .1, 14, 9), 'leather', { p: [0, .03, .06], tint });
    b.add(G.rbox(.07, .05 + (heel || 0), .08, .02, 3), 'leather', { p: [0, .04, -.07], tint });
    b.add(G.rbox(.06, .016 + (heel || 0), .05, .006, 2), 'leather', { p: [0, .02 + (heel || 0) / 2, -.1], tint: 0x241810 });
    b.add(G.rbox(.05, .005, .06, .002, 2), 'leather', { p: [0, .062, .0], r: [.3, 0, 0], tint: 0x1a1008 });
    b.add(G.sweep(curve([[-.03, .06, .04], [0, .074, .05], [.03, .06, .04]]), .004, 5, 8), 'linen', { tint: 0x1a1008 });
    b.pop();
  }
  /* a three-tier walnut shoe rack, 0.8 m wide, with seven pairs. Back at z = 0. */
  function shoeRack(o) {
    const W = pick(o, 'w', .8), D = .28, H = .78, b = B(), tiers = [.1, .36, .62];
    [-1, 1].forEach(s => { b.add(G.rbox(.03, H, D, .008, 2), 'walnut', { p: [s * (W / 2 - .015), H / 2, D / 2] }); b.add(G.rbox(.04, .03, D + .02, .01, 2), 'walnut', { p: [s * (W / 2 - .015), .015, D / 2] }); });
    tiers.forEach((y, ti) => {
      for (let k = 0; k < 6; k++) b.add(G.rbox(W - .06, .012, .032, .005, 2), 'walnut', { p: [0, y, .03 + k * .044], r: [ti === 2 ? 0 : .05, 0, 0] });
      b.add(G.rbox(W - .03, .02, .02, .006, 2), 'walnut', { p: [0, y - .01, .01] });
    });
    b.add(G.rbox(W, .035, D + .02, .01, 2), 'walnut', { p: [0, H + .0175, D / 2] });
    const cols = [0x4a2a18, 0x1f1812, 0x7a3b2a, 0x3b3a55, 0x2a3a2a, 0xb89060, 0x5a2030];
    let ci = 0;
    [[.08, .12, 0], [.08, .13, 0], [.0, .27, 0], [.0, .12, .0]].forEach(() => 0);
    tiers.slice(0, 3).forEach((y, ti) => {
      const pairs = ti === 2 ? 2 : 3; for (let p = 0; p < pairs; p++) { const cx = -W / 2 + .13 + p * ((W - .26) / Math.max(1, pairs - 1)); const c = cols[ci++ % cols.length], hl = ti === 2 ? .03 : 0;
        shoe(b, c, cx - .045, y + .006 + (ti === 2 ? 0 : .005), .12, ti === 2 ? .04 : .03, hl); shoe(b, c, cx + .045, y + .006 + (ti === 2 ? 0 : .005), .12, ti === 2 ? -.03 : -.04, hl); }
    });
    return b.build('shoe rack');
  }

  /* ------------------------------------------------------------------ 3. closet bench with cushion */
  function closetBench(o) {
    const W = pick(o, 'w', .8), D = .38, H = .44, b = B(), cl = pick(o, 'tint', 0x6a3036);
    [[-1, -1], [-1, 1], [1, -1], [1, 1]].forEach(([sx, sz]) => b.add(leg(H - .08, .028), 'walnut', { p: [sx * (W / 2 - .04), 0, sz * (D / 2 - .04)] }));
    b.add(G.rbox(W, .075, D, .014, 3), 'walnut', { p: [0, H - .0375, 0] });
    b.add(G.rbox(W - .1, .03, .02, .008, 2), 'walnut', { p: [0, .16, D / 2 - .04] }); b.add(G.rbox(W - .1, .03, .02, .008, 2), 'walnut', { p: [0, .16, -D / 2 + .04] });
    b.add(G.rbox(W - .1, .022, D - .1, .008, 2), 'walnut', { p: [0, .15, 0] });                    /* lower shelf */
    b.add(G.rbox(W - .06, .07, D - .06, .032, 4), 'velvet', { p: [0, H + .035, 0], tint: cl });     /* cushion */
    for (let i = 0; i < 3; i++) for (let j = 0; j < 2; j++) b.add(G.ellipsoid(.01, .007, .01, 8, 6), 'brass', { p: [-W * .25 + i * W * .25, H + .066, -D * .14 + j * D * .28] });
    b.add(G.rbox(.3, .02, .2, .008, 2), 'wool', { p: [-W * .2, .172, .0], r: [0, .1, 0], tint: 0xc9b48a }); /* folded blanket on the shelf */
    return b.build('closet bench');
  }

  /* ------------------------------------------------------------------ 4. full-length (cheval) mirror */
  function archShape(w, h, r) {
    const s = new T.Shape(), x = w / 2; s.moveTo(-x, 0); s.lineTo(x, 0); s.lineTo(x, h - r); s.absarc(0, h - r, x, 0, PI, false); s.lineTo(-x, 0); return s;
  }
  /* a standing cheval mirror, 1.78 m tall, on two turned posts with a tilting arched frame. Centred on z = 0, glass faces +z. */
  function fullMirror() {
    const b = B(), W = .56, Hh = 1.46, fw = .045;
    [-1, 1].forEach(s => {
      b.add(G.rbox(.04, .06, .46, .012, 3), 'walnut', { p: [s * (W / 2 + .06), .03, 0] });          /* foot */
      b.add(G.lathe(G.fillet([[0, .06], [.028, .06], [.02, .1, .006], [.02, 1.4], [.03, 1.46, .008], [.012, 1.55], [0, 1.56]], 3), 14), 'walnut', { p: [s * (W / 2 + .06), 0, 0] });
      b.add(G.ellipsoid(.024, .024, .024, 10, 8), 'brass', { p: [s * (W / 2 + .06), 1.6, 0] });
      b.add(G.ellipsoid(.018, .018, .018, 10, 8), 'brass', { p: [s * (W / 2 + .035), 1.02, 0], r: [0, 0, 0] });  /* tilt knob */
    });
    rod(b, [-W / 2 - .06, .22, 0], [W / 2 + .06, .22, 0], .013, 'walnut');                           /* stretcher */
    b.push({ p: [0, .2, 0], r: [-.1, 0, 0] });
    const outer = archShape(W + fw * 2, Hh + fw, W / 2 + fw), inner = archShape(W, Hh, W / 2);
    outer.holes.push(new T.Path(inner.getPoints(16).reverse()));
    b.add(G.extrude(outer, .035, .008, 14), 'walnut', { p: [0, .0, 0], uvo: [0, 0] });
    const gl = new T.ShapeGeometry(inner, 16); gl.computeVertexNormals();
    b.add(gl, 'mirrorGlass', { p: [0, 0, .02] });
    b.pop();
    return b.build('full-length mirror');
  }

  /* ------------------------------------------------------------------ 5. stacked hat boxes */
  function hatBox(b, r, h, tint, y, rot, ribbon) {
    b.push({ p: [0, y, 0], r: [0, rot, 0] });
    b.add(G.lathe(G.fillet([[0, 0], [r, 0, .004], [r, h * .86, .002], [r * 1.02, h * .86], [r * 1.02, h - .004, .004], [r * .98, h], [0, h]], 3), 36), 'cardboard', { tint });
    b.add(G.lathe([[r * 1.025, h * .86], [r * 1.025, h * .86 + .004, 'h'], [r * 1.025, h - .004]], 36), 'cardboard', { tint: 0xe8dcc0 });
    b.add(G.sweep(curve([[r * 1.03, h * .3, 0], [0, h * .3, r * 1.03], [-r * 1.03, h * .3, 0], [0, h * .3, -r * 1.03], [r * 1.03, h * .3, 0]], true), .006, 4, 60, { ry: .016 }), 'velvet', { tint: ribbon });
    b.add(G.sweep(curve([[0, h + .002, 0], [r * .5, h + .006, 0], [r * .8, h + .004, r * .1]]), .004, 5, 6), 'velvet', { tint: ribbon });
    b.pop();
  }
  function hatBoxes() {
    const b = B();
    hatBox(b, .19, .15, 0xb8434e, 0, .2, 0xe8dcc0);
    hatBox(b, .16, .14, 0x3f5e6a, .15, 1.0, 0xc9a24a);
    hatBox(b, .13, .12, 0xc9b48a, .29, 2.1, 0x7a2a3a);
    hatBox(b, .1, .1, 0x6a4a78, .41, .5, 0xe8dcc0);
    b.add(G.sweep(curve([[.02, .51, 0], [.04, .55, .02], [.0, .58, .03]]), .004, 5, 8), 'cord');   /* hanging string */
    return b.build('hat boxes');
  }

  /* ------------------------------------------------------------------ 6. trunk */
  /* a travelling trunk: walnut-and-leather body, domed lid, iron bands, brass corners, lock. 0.8 x 0.45 x 0.52. Centred on z = 0. */
  function trunk(o) {
    const W = .8, D = .45, H = .3, b = B(), lid = new T.Shape();
    lid.absellipse(0, 0, D / 2, .12, 0, PI, false); lid.closePath();
    b.add(G.rbox(W, H, D, .02, 3), 'leather', { p: [0, H / 2 + .04, 0], tint: pick(o, 'tint', 0x5a3a24) });
    b.add(G.extrude(lid, W - .01, .012, 22), 'leather', { p: [0, H + .04, 0], r: [0, PI / 2, 0], tint: pick(o, 'tint', 0x5a3a24) });
    [-1, 1].forEach(s => b.add(G.rbox(.06, .04, D + .02, .012, 2), 'walnut', { p: [s * (W / 2 - .05), .02, 0] }));
    [-.28, 0, .28].forEach(x => {
      b.add(G.rbox(.035, H + .02, D + .014, .008, 2), 'iron', { p: [x, H / 2 + .04, 0] });
      const band = new T.Shape(); band.absellipse(0, 0, D / 2 + .01, .13, 0, PI, false); band.closePath();
      b.add(G.extrude(band, .035, .004, 18), 'iron', { p: [x, H + .04, 0], r: [0, PI / 2, 0] });
    });
    [-1, 1].forEach(sx => [-1, 1].forEach(sz => b.add(G.rbox(.05, .05, .05, .012, 2), 'brass', { p: [sx * (W / 2 - .01), .065, sz * (D / 2 - .01)] })));
    b.add(G.rbox(.07, .08, .012, .004, 2), 'brass', { p: [0, H + .02, D / 2 + .01] });
    b.add(G.ellipsoid(.008, .008, .004, 6, 5), 'darkvoid', { p: [0, H + .012, D / 2 + .017] });
    [-1, 1].forEach(s => b.add(G.sweep(curve([[s * (W / 2), H * .8, -.03], [s * (W / 2 + .03), H * .78, 0], [s * (W / 2), H * .72, .03]]), .006, 6, 10), 'iron')); /* side handles */
    return b.build('trunk');
  }

  /* ------------------------------------------------------------------ 7. shelves with folded clothes */
  function foldStack(b, x, y, z, w, d, cols, mats, ry) {
    let yy = y;
    cols.forEach((c, i) => { const h = .034 + (i % 2) * .012; b.add(G.rbox(w - (i % 2) * .01, h, d, .012, 2), mats[i % mats.length], { p: [x + (i % 2) * .004, yy + h / 2, z + (i % 2) * .004], r: [0, (ry || 0) + (i - 1) * .025, 0], tint: c }); yy += h; });
    return yy;
  }
  /* a walnut open shelving unit, 0.9 wide, 0.36 deep, 1.85 high, five shelves loaded with folded linen, wool and velvet. Back at z = 0. */
  function shelvesFolded(o) {
    const W = pick(o, 'w', .9), D = .36, H = 1.85, b = B(), ys = [.12, .48, .84, 1.2, 1.56];
    [-1, 1].forEach(s => b.add(G.rbox(.03, H, D, .008, 2), 'walnut', { p: [s * (W / 2 - .015), H / 2, D / 2] }));
    b.add(G.rbox(W - .04, H, .012, .004, 2), 'walnut', { p: [0, H / 2, .006], uvo: [.3, 0] });
    ys.forEach(y => b.add(G.rbox(W, .025, D, .008, 2), 'walnut', { p: [0, y, D / 2] }));
    b.add(G.rbox(W + .02, .03, D + .02, .01, 2), 'walnut', { p: [0, H + .015, D / 2] });
    b.add(G.rbox(W, .1, .02, .008, 2), 'walnut', { p: [0, .06, D - .01] });
    const pal = [0xe8dcc8, 0x7a2f3c, 0x3d4a63, 0xc9b48a, 0x4c6b52, 0x8a6a8a, 0xb0523a, 0xd8cfb8, 0x2f3b4a];
    let k = 0; const wm = ['wool', 'linen', 'velvet', 'wool', 'linen'];
    ys.forEach((y, si) => {
      const cnt = si === 0 ? 2 : 3; const w1 = (W - .1) / cnt;
      for (let i = 0; i < cnt; i++) {
        const x = -W / 2 + .05 + w1 * (i + .5), n = 3 + ((si + i) % 3), cs = [], ms = [];
        for (let j = 0; j < n; j++) { cs.push(pal[(k++) % pal.length]); ms.push(wm[(si + j) % wm.length]); }
        foldStack(b, x, y + .0125, D / 2 + .02, w1 - .035, D - .1, cs, ms, (si - i) * .03);
      }
    });
    b.add(G.ellipsoid(.055, .05, .055, 12, 8), 'wool', { p: [-W * .3, ys[4] + .0125 + .35 * 0 + .04, .1], tint: 0xe8dcc8 });     /* a rolled shawl */
    return b.build('shelves with folded clothes');
  }

  /* ------------------------------------------------------------------ 8. dress form */
  /* a linen-covered dress form (1.58 m): shaped torso, shoulder cap, turned pole, brass finial, three-legged foot, a half-pinned wool shawl. Centred. */
  function dressForm(o) {
    const b = B(), cover = pick(o, 'tint', 0xd8cdb0);
    const prof = G.fillet([[0, .92], [.14, .92, .02], [.165, 1.0, .06], [.128, 1.1, .08], [.15, 1.22, .08], [.158, 1.32, .06], [.12, 1.4, .05], [.05, 1.45, .02], [.04, 1.5], [0, 1.51]], 5);
    b.add(G.lathe(prof, 36), 'linen', { s: [1.18, 1, .78], tint: cover });
    [-1, 1].forEach(s => b.add(G.ellipsoid(.045, .035, .045, 12, 8), 'linen', { p: [s * .14, 1.38, 0], tint: cover }));
    b.add(G.ellipsoid(.035, .05, .035, 12, 9), 'brass', { p: [0, 1.56, 0] });
    b.add(G.lathe([[.03, 1.508], [.02, 1.52], [.018, 1.54]], 14), 'brass');
    b.add(G.lathe(G.fillet([[0, .6], [.02, .6], [.016, .9], [.026, .93, .01], [.0, .93]], 3), 16), 'walnut');
    b.add(G.lathe([[0, .93], [.1, .92], [.14, .905, 'h'], [.0, .9]], 24), 'linen', { tint: cover });
    b.add(G.lathe(G.fillet([[0, .6], [.034, .6, .01], [.034, .66], [.02, .72], [0, .72]], 3), 14), 'walnut');
    [0, 1, 2].forEach(i => { const a = i / 3 * TAU + .5, c = Math.cos(a), s = Math.sin(a);
      b.add(G.sweep(curve([[0, .62, 0], [c * .12, .3, s * .12], [c * .24, .035, s * .24]]), .014, 8, 12), 'walnut');
      b.add(G.ellipsoid(.024, .014, .024, 10, 6), 'brass', { p: [c * .24, .014, s * .24] }); });
    /* a tape measure over the shoulder and a pin cushion at the base */
    b.add(G.sweep(curve([[-.12, 1.4, .0], [-.06, 1.43, .075], [.05, 1.42, .09], [.13, 1.37, .03], [.15, 1.2, .09]]), .006, 4, 20, { ry: .002 }), 'linen', { tint: 0xe8d8a8 });
    b.add(G.ellipsoid(.05, .03, .05, 12, 8), 'velvet', { p: [.2, .03, .08], tint: 0x8a2f3c });
    return b.build('dress form');
  }

  /* ------------------------------------------------------------------ 9. laundry basket */
  /* an oval wicker basket with a lid ajar, rope handles and a pile of linens spilling over. 0.5 x 0.38 x 0.6 (with the pile). Centred. */
  function laundryBasket() {
    const b = B(), prof = G.fillet([[0, 0], [.16, 0, .01], [.2, .03], [.24, .3, .04], [.255, .52, .02], [.25, .54], [.235, .54], [.235, .52]], 4);
    b.add(G.lathe(prof, 40), 'wicker', { s: [1, 1, .78] });
    for (let i = 0; i < 6; i++) b.add(G.sweep(curve([[0, .0, 0], [.1, .0, 0]]), .001, 3, 2), 'wicker', { p: [0, .2, 0] });  /* (placeholder weave seam, hidden) */
    [.1, .24, .4].forEach(y => b.add(new T.TorusGeometry(.215 + y * .06, .008, 6, 40), 'wicker', { p: [0, y, 0], r: [PI / 2, 0, 0], s: [1, .78, 1] }));
    b.add(new T.TorusGeometry(.252, .014, 8, 44), 'wicker', { p: [0, .54, 0], r: [PI / 2, 0, 0], s: [1, .78, 1] });
    [-1, 1].forEach(s => b.add(G.sweep(curve([[s * .255, .46, 0], [s * .3, .43, 0], [s * .3, .38, 0], [s * .255, .36, 0]]), .008, 6, 12), 'cord'));
    b.add(G.ellipsoid(.2, .09, .15, 18, 10), 'linen', { p: [-.03, .54, 0], tint: 0xe4dcc8 });
    b.add(G.ellipsoid(.12, .07, .1, 14, 9), 'wool', { p: [.07, .6, .02], tint: 0x3d4a63 });
    b.add(G.sweep(curve([[.12, .58, .08], [.22, .5, .16], [.27, .38, .2], [.28, .22, .22]]), t => .03 - .01 * t, 8, 12, { ry: .05 }), 'linen', { tint: 0xc9b48a });   /* a sleeve hanging out */
    return b.build('laundry basket');
  }

  /* ------------------------------------------------------------------ 10. belt and scarf rack */
  /* a wall board with eight brass-capped pegs, hung with belts, a braided cord and scarves. 0.7 wide, centre at 1.25 m. Back at z = 0. */
  function beltScarfRack() {
    const b = B(), Y = 1.25, W = .7;
    b.add(G.rbox(W, .14, .024, .008, 3), 'walnut', { p: [0, Y, .012] });
    b.add(G.rbox(W + .04, .02, .03, .008, 2), 'walnut', { p: [0, Y + .08, .015] });
    const xs = []; for (let i = 0; i < 6; i++) xs.push(-W / 2 + .07 + i * (W - .14) / 5);
    xs.forEach(x => { rod(b, [x, Y - .02, .02], [x, Y - .02, .1], .008, 'walnut'); b.add(G.ellipsoid(.015, .015, .012, 10, 8), 'brass', { p: [x, Y - .02, .105] }); });
    const belt = (x, len, tint, w) => {
      b.add(G.sweep(curve([[x - .004, Y - .02, .1], [x - .004, Y - .07, .105], [x - .004, Y - .02 - len, .1]]), .0035, 6, 16, { ry: w }), 'leather', { tint });
      b.add(G.sweep(curve([[x + .004, Y - .02, .1], [x + .008, Y - .08, .103], [x + .006, Y - .02 - len * .9, .1]]), .0035, 6, 16, { ry: w }), 'leather', { tint });
      const bk = G.rbox(w * 2 + .008, .03, .008, .003, 2); b.add(bk, 'brass', { p: [x, Y - .02 - len - .015, .1] });
    };
    belt(xs[0], .32, 0x4a2c18, .012); belt(xs[1], .26, 0x2a1a10, .01);
    belt(xs[5], .3, 0x7a4a2a, .013);
    const scarfAt = (x, len, tint, w, k) => sheet(b, 4, 18, (u, v) => { const s = (u - .5) * 2;
      return [x + s * w * (1 - v * .12) + Math.sin(v * 6 + k) * .012 * v, Y - .03 - v * len, .105 + .025 * Math.sin(s * 1.5) + .02 * Math.sin(v * 5 + k) * v]; }, 'wool', { tint, su: .1, sv: .5 });
    scarfAt(xs[2], .5, 0x9c3b2e, .042, 0); scarfAt(xs[3], .42, 0x4a5c4e, .04, 2); scarfAt(xs[4], .55, 0xc9b48a, .045, 4);
    [xs[2], xs[3], xs[4]].forEach((x, i) => b.add(G.sweep(curve([[x - .05, Y - .03, .112], [x, Y - .01, .125], [x + .05, Y - .03, .112]]), .012, 7, 10), 'wool', { tint: [0x9c3b2e, 0x4a5c4e, 0xc9b48a][i] }));
    return b.build('belt and scarf rack');
  }

  /* ------------------------------------------------------------------ 11. drawer unit */
  /* a walnut chest of three drawers on bun feet, brass ring pulls, one drawer ajar with a cloth showing. 0.7 x 0.45 x 0.88. Back at z = 0. */
  function drawerUnit(o) {
    const W = pick(o, 'w', .7), D = .45, H = .88, fh = .08, b = B(), ch = H - fh - .03, dh = ch / 3;
    [-1, 1].forEach(sx => [0, 1].forEach(sz => b.add(leg(fh + .01, .032), 'walnut', { p: [sx * (W / 2 - .04), 0, .04 + sz * (D - .08)] })));
    b.add(G.rbox(W, ch, D - .02, .01, 3), 'walnut', { p: [0, fh + ch / 2, (D - .02) / 2] });
    b.add(G.rbox(W + .03, .03, D + .02, .012, 3), 'walnut', { p: [0, H - .015, D / 2 + .005] });
    b.add(G.rbox(W + .01, .03, D - .02, .01, 2), 'walnut', { p: [0, fh + .01, (D - .02) / 2] });
    for (let i = 0; i < 3; i++) {
      const y = fh + .03 + dh * (i + .5), ajar = i === 1 ? .14 : 0, z = D - .02 + .004 + ajar;
      if (ajar) { b.add(G.rbox(W - .08, dh - .06, .3, .008, 2), 'walnut', { p: [0, y - .01, D - .1 + ajar - .15 + .12] }); b.add(G.rbox(W - .1, .03, .24, .012, 2), 'linen', { p: [0, y + .02, D + ajar - .1], r: [.05, 0, 0], tint: 0xe8dcc8 }); b.add(G.rbox(W - .14, .025, .2, .012, 2), 'wool', { p: [.01, y + .045, D + ajar - .12], r: [.04, .06, 0], tint: 0x7a2f3c }); }
      b.add(G.rbox(W - .03, dh - .012, .024, .008, 3), 'walnut', { p: [0, y, z - .004], uvo: [i * .2, 0] });
      b.add(G.rbox(W - .09, dh - .07, .004, .002, 2), 'walnut', { p: [0, y, z + .01], uvo: [.5, i * .1] });
      b.add(G.rbox(.05, .03, .006, .003, 2), 'brass', { p: [0, y, z + .012] });
      b.add(new T.TorusGeometry(.017, .0035, 6, 18), 'brass', { p: [0, y - .012, z + .022], r: [-.18, 0, 0] });
    }
    return b.build('drawer unit');
  }

  /* ------------------------------------------------------------------ 12. small lantern */
  /* a brass closet lantern: hexagonal glass, a real candle inside, a ring handle. 0.3 m. userData.flameAt gives the candle's flame. */
  function closetLantern() {
    const b = B(), R = .062;
    b.add(G.lathe(G.fillet([[0, 0], [R * 1.25, 0, .006], [R * 1.3, .012, .004], [R * 1.05, .028, .006], [0, .028]], 3), 6), 'brass');
    for (let i = 0; i < 6; i++) { const a = i / 6 * TAU, x = Math.cos(a) * R * 1.02, z = Math.sin(a) * R * 1.02; rod(b, [x, .028, z], [x * .86, .19, z * .86], .0045, 'brass'); }
    b.add(G.lathe(G.fillet([[R * .98, .19], [R * .7, .21, .006], [R * .3, .236, .01], [R * .2, .25], [0, .25]], 3), 6), 'brass');
    b.add(G.lathe([[R * .86, .03], [R * 1.0, .03], [R * 1.0, .19], [R * .86, .19]], 6, { flip: false }), 'glass');
    b.add(new T.TorusGeometry(.03, .004, 6, 24), 'brass', { p: [0, .275, 0], r: [0, 0, 0] });
    b.add(G.ellipsoid(.008, .008, .008, 6, 5), 'brass', { p: [0, .253, 0] });
    const c = P.candle({ h: .085, r: .014, drips: 2 }); c.position.y = .028; b.attach(c);
    const g = b.build('closet lantern'); g.userData.flameAt = [0, .028 + .085 + .014, 0]; return g;
  }

  /* ------------------------------------------------------------------ 13. step stool */
  /* a two-step oak stool, 0.4 x 0.36 x 0.46, splayed legs, cut handhold in the top, a hand-painted band on the riser. Centred. */
  function stepStool() {
    const b = B(), H = .46, W = .4, D = .36;
    b.add(G.rbox(W, .03, D * .62, .01, 3), 'oak', { p: [0, H - .015, -D * .19] });
    b.add(G.rbox(W - .02, .028, D * .5, .01, 3), 'oak', { p: [0, .26, D * .25], uvo: [.4, .2] });
    b.add(G.rbox(.12, .004, .02, .002, 2), 'darkvoid', { p: [0, H + .001, -D * .19] });
    [-1, 1].forEach(s => {
      rod(b, [s * (W / 2 - .03), H - .03, -D * .26], [s * (W / 2 + .01), 0, -D * .38], .017, 'oak');
      rod(b, [s * (W / 2 - .05), .26, D * .38], [s * (W / 2 - .02), 0, D * .42], .015, 'oak');
      rod(b, [s * (W / 2 - .03), H - .03, -D * .16], [s * (W / 2 - .04), .26, D * .2], .013, 'oak');
      b.add(G.rbox(.03, .07, D * .6, .01, 2), 'oak', { p: [s * (W / 2 - .02), .22, .0], r: [0, 0, s * .05] });
    });
    b.add(G.rbox(W - .06, .11, .016, .006, 2), 'oak', { p: [0, .205, D * .02] });
    b.add(G.rbox(W - .1, .012, .018, .004, 2), 'brass', { p: [0, .2, D * .02 + .004], tint: 0x8a5a3a });
    [-1, 1].forEach(s => b.add(G.ellipsoid(.014, .012, .014, 8, 6), 'iron', { p: [s * (W / 2 - .04), .26 - .014, D * .25 - .12] }));
    return b.build('step stool');
  }

  /* ------------------------------------------------------------------ 14. attic hatch frame in the back wall */
  /* the way to the attic: a framed opening 0.7 x 1.05 in the wall (bottom at 0.12 m), its plank door swung open on iron hinges
   * to the left, a rope pull, and the foot of a ladder showing in the dark. Back plane z = 0, the door is proud of the wall by .06. */
  function atticHatch() {
    const b = B(), W = .7, H = 1.05, y0 = .12, t = .07;
    const c = y0 + H / 2;
    b.add(G.rbox(.07, H + .14, .06, .012, 2), 'oak', { p: [-W / 2 - .03, c, .03] }); b.add(G.rbox(.07, H + .14, .06, .012, 2), 'oak', { p: [W / 2 + .03, c, .03] });
    b.add(G.rbox(W + .14, .08, .06, .012, 2), 'oak', { p: [0, y0 + H + .03, .03] }); b.add(G.rbox(W + .14, .06, .06, .012, 2), 'oak', { p: [0, y0 - .02, .03] });
    b.add(G.rbox(W, H, .004, .001, 1), 'darkvoid', { p: [0, c, .004] });
    /* the ladder inside, rising into the dark */
    [-1, 1].forEach(s => b.add(G.rbox(.04, H - .02, .03, .008, 2), 'oak', { p: [s * .2, c, .05] }));
    for (let i = 0; i < 5; i++) rod(b, [-.2, y0 + .12 + i * .22, .05], [.2, y0 + .12 + i * .22, .05], .013, 'oak');
    /* the door: three planks and two battens, hinged at the left side, open about 100 degrees so it stands out into the closet */
    b.push({ p: [-W / 2 - .005, y0, .06], r: [0, -1.75, 0] });
    for (let i = 0; i < 4; i++) b.add(G.rbox(W / 4 - .004, H - .01, .022, .004, 2), 'pine', { p: [(i + .5) * W / 4, H / 2, 0], uvo: [i * .13, 0] });
    [.22, .78].forEach(f => b.add(G.rbox(W - .04, .08, .02, .006, 2), 'darkwood', { p: [W / 2, H * f, -.02] }));
    [.15, .85].forEach(f => { b.add(G.rbox(.3, .035, .008, .003, 2), 'iron', { p: [.15, H * f, .015] }); b.add(G.ellipsoid(.018, .018, .01, 8, 6), 'iron', { p: [0, H * f, .015] }); });
    b.add(G.rbox(.03, .09, .02, .006, 2), 'brass', { p: [W - .08, H * .5, .02] });             /* latch plate */
    b.pop();
    b.add(G.sweep(curve([[W / 2 - .05, y0 + H - .06, .06], [W / 2 - .045, y0 + H - .3, .075], [W / 2 - .05, y0 + H - .5, .07]]), .0065, 6, 14), 'cord');   /* rope pull */
    b.add(G.ellipsoid(.016, .02, .016, 8, 6), 'walnut', { p: [W / 2 - .05, y0 + H - .52, .07] });
    return b.build('attic hatch');
  }

  const names = ['hangingRail', 'shoeRack', 'closetBench', 'fullMirror', 'hatBoxes', 'trunk', 'shelvesFolded', 'dressForm', 'laundryBasket', 'beltScarfRack', 'drawerUnit', 'closetLantern', 'stepStool', 'atticHatch'];
  return { hangingRail, shoeRack, closetBench, fullMirror, hatBoxes, trunk, shelvesFolded, dressForm, laundryBasket, beltScarfRack, drawerUnit, closetLantern, stepStool, atticHatch, names };
}
})();
