/* Furniture variants pack: fifteen pieces of furniture for Wrenhaven's rooms, to sit beside the kit's own chair, desk, table and bookcase.
 *
 * Classic script. Load it after prop-kit.js (it uses window.Props). Adds window.PropsFurniture.
 *   const P = Props.create(THREE, { textureBase: '../../assets/textures/' });
 *   const F = PropsFurniture.install(P);                 // once per P
 *   const stool = F.threeLegStool({ wood: 'oak' });      // THREE.Group, origin on the floor, y up, metres
 *
 * Pieces: stool (a bar stool with a foot ring and a leather pad), threeLegStool (a milking stool with wedged tenons), bench (a trestle bench,
 * `back: true` makes it a settle), chest (iron-banded, domed lid), trunk (a travelling trunk with leather, slats and brass), dresser (four
 * drawers on bracket feet), nightstand, sideTable (small, round, tripod), ladder (a library ladder with iron hooks), barCart (two trays, casters,
 * bottles and glasses), hatStand (turned pole with pegs and a bowler), coatTree (iron scrollwork with an umbrella ring), screen (a three-panel
 * dressing screen), rockingChair, wallShelf (a hanging two-tier shelf on scroll brackets).
 *
 * Options: every piece takes `wood` (a kit material name: walnut, oak, darkwood, cherry, pine, whiteoak, veneer) and `tint` (recolours it);
 * some take a size (`w`, `h`, `d`) and a fabric or metal. Forward is +z: the drawer fronts, the sitter's knees, the open side of a screen.
 * The ladder leans toward -z. wallShelf and the wall hooks are made to hang on a wall: the back of the board is at z = 0, the bottom edge at y = 0.
 *
 * How they are built (same rules as the prop kit):
 *   - every curved part is a lathe or a swept tube with a real profile (turned legs with vases and rings, rockers, scroll hooks, bail pulls);
 *   - boxes are rounded boxes, panels and frames are extrusions with bevels, so edges catch the light;
 *   - parts are merged per material: a piece is two to eight draw calls however detailed it is;
 *   - wood, leather, iron, brass and cloth use the kit's photo sets with full PBR (albedo, normal, roughness); glass and glaze get generated maps.
 * Nothing here touches a room page or the kit.
 */
(function () {
'use strict';
const TAU = Math.PI * 2, PI = Math.PI;
let _s = 3109;
const rnd = () => { _s = (_s * 1664525 + 1013904223) >>> 0; return _s / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd();

window.PropsFurniture = { install };

function install(P) {
  const T = P.T, G = P.geo, B = () => new P.Builder();
  const curve = G.curve, rbox = G.rbox, lathe = G.lathe, fillet = G.fillet, sweep = G.sweep, ell = G.ellipsoid, extrude = G.extrude;
  const wd = o => (o && o.wood) || 'walnut';
  const wtint = o => (o && o.tint !== undefined ? { tint: o.tint } : {});
  const at = (base, extra) => Object.assign({}, base, extra);

  /* ------------------------------------------------------------------ small parts */
  /* a torus lying flat (axis y), uv in metres */
  function torus(R, r, seg, tube) {
    const g = new T.TorusGeometry(R, r, tube || 8, seg || 32); g.rotateX(PI / 2);
    const uv = g.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * TAU * R, uv.getY(i) * TAU * r); return g;
  }
  /* a turned leg: foot, vase, ring, long taper. h metres, r the thickest radius */
  function turned(h, r, style) {
    const s = Math.min(1, h / .45);
    if (style === 'taper') return lathe(fillet([[0, 0], [r * .5, 0, .002], [r * .52, .004], [r * .62, .03], [r * .95, h * .92], [r * 1.05, h * .93, .004], [r * 1.05, h - .004], [r * 1.0, h], [0, h]]), 12);
    if (style === 'spindle') return lathe(fillet([[0, 0], [r * .7, 0, .002], [r * .8, .006], [r * .6, .04 * s, .012], [r * .95, .09 * s, .012], [r * .6, .14 * s, .012], [r * .6, h * .5], [r * .85, h * .56, .01], [r * .6, h * .64, .01], [r * .66, h * .8], [r * .9, h * .88, .01], [r * .9, h - .004], [0, h]]), 14);
    return lathe(fillet([[0, 0], [r * .7, 0, .003], [r * .8, .01], [r * .6, .055 * s, .02], [r * .95, .11 * s, .012], [r * .62, .16 * s, .015], [r * .66, h * .55], [r * .9, h * .62, .01], [r * .86, h * .72], [r * .78, h - .006], [r * .78, h], [0, h]]), 14);
  }
  /* a leg leaning inward: stands at angle phi (about y), its foot at radius Rb, top leaning `tilt` radians toward the axis */
  function splay(b, mat, wt, L, r, phi, Rb, tilt, style) {
    b.push({ r: [0, phi, 0] }); b.add(turned(L / Math.cos(tilt), r, style), mat, at(wt, { p: [0, 0, Rb], r: [-tilt, 0, 0] })); b.pop();
  }
  /* shape helpers */
  function rrShape(w, h, r) {
    const s = new T.Shape(), x = -w / 2, y = -h / 2; r = Math.min(r, w / 2, h / 2);
    s.moveTo(x + r, y); s.lineTo(x + w - r, y); s.quadraticCurveTo(x + w, y, x + w, y + r); s.lineTo(x + w, y + h - r); s.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
    s.lineTo(x + r, y + h); s.quadraticCurveTo(x, y + h, x, y + h - r); s.lineTo(x, y + r); s.quadraticCurveTo(x, y, x + r, y); return s;
  }
  /* an arched panel outline from (-w/2, 0) to (w/2, h), the top a shallow arch rising `rise` over the shoulders; inset in metres shrinks it */
  function archPath(w, h, rise, inset, P0) {
    const s = P0 || new T.Shape(), x0 = -w / 2 + inset, x1 = w / 2 - inset, y0 = inset, ys = h - rise - inset * .6;
    s.moveTo(x0, y0); s.lineTo(x1, y0); s.lineTo(x1, ys); s.quadraticCurveTo(0, ys + rise * 2 - inset * .4, x0, ys); s.lineTo(x0, y0); return s;
  }
  /* brass bail pull on a drawer front at (x, y), the front face at z */
  function bail(b, x, y, z, span) {
    span = span || .05;
    b.add(lathe(fillet([[0, 0], [.012, 0, .002], [.012, .003], [.0085, .006, .002], [0, .0065]]), 12), 'brass', { p: [x - span / 2, y, z], r: [PI / 2, 0, 0] });
    b.add(lathe(fillet([[0, 0], [.012, 0, .002], [.012, .003], [.0085, .006, .002], [0, .0065]]), 12), 'brass', { p: [x + span / 2, y, z], r: [PI / 2, 0, 0] });
    b.add(sweep(curve([[x - span / 2, y, z + .004], [x - span / 2 - .002, y - .014, z + .014], [x - span * .25, y - .02, z + .016], [x + span * .25, y - .02, z + .016], [x + span / 2 + .002, y - .014, z + .014], [x + span / 2, y, z + .004]]), .0035, 8, 18), 'brass');
    b.add(lathe(fillet([[0, 0], [.018, 0, .004], [.019, .0012], [0, .0018]]), 14), 'brass', { p: [x, y + .006, z - .002], r: [PI / 2, 0, 0] });
  }
  function knob(b, x, y, z, r, mat, tint) {
    b.add(lathe(fillet([[0, 0], [r * 1.3, 0, .002], [r * 1.3, .003], [r * .45, .007], [r * .5, .012, .003], [r, .02, .005], [r * .95, .028, .006], [0, .031]]), 16), mat || 'brass', at(tint ? { tint } : {}, { p: [x, y, z - .002], r: [PI / 2, 0, 0] }));
  }
  /* an iron rivet head */
  const rivet = (b, x, y, z, rot, r) => b.add(ell(r || .006, r ? r * .5 : .003, r || .006, 8, 5), 'iron', { p: [x, y, z], r: rot || [PI / 2, 0, 0] });
  /* iron ring handle on a staple */
  function ringPull(b, x, y, z, rot, R) {
    R = R || .03; b.push({ p: [x, y, z], r: rot || [0, 0, 0] });
    b.add(torus(R, .0055, 24, 7), 'iron', { p: [0, -R * .86, .012], r: [0, 0, 0], s: [1, 1, 1] });
    b.add(rbox(.028, .018, .004, .002, 1), 'iron', { p: [0, 0, .002] }); b.add(sweep(curve([[-.009, .0, .002], [0, .014, .015], [.009, .0, .002]]), .003, 6, 6), 'iron');
    b.pop();
  }

  /* ================================================================== 1. bar stool */
  function stool(o) {
    o = o || {}; const h = o.h || .62, r = .165, w = wd(o), wt = wtint(o), b = B();
    /* seat board: a dished disc with a rolled edge */
    b.add(lathe(fillet([[0, h - .042], [.12, h - .042, .004], [.15, h - .036, .008], [r, h - .028, .006], [r, h - .012, .004], [r - .008, h, .006], [.13, h - .004], [0, h - .013]]), 40), w, wt);
    const tilt = .1, Rb = .205, L = h - .035;
    for (let k = 0; k < 4; k++) splay(b, w, wt, L, .0215, PI / 4 + k * PI / 2, Rb, tilt, 'turned');
    /* foot ring, hooped round the legs, with the legs' lean worked out */
    const yr = .24, Rr = Rb - yr * Math.tan(tilt);
    b.add(torus(Rr, .0135, 36, 10), w, at(wt, { p: [0, yr, 0], s: [1, 1.25, 1] }));
    for (let k = 0; k < 4; k++) { const a = PI / 4 + k * PI / 2; b.add(lathe([[0, -.015], [.0185, -.015], [.0215, 0], [.0185, .015], [0, .015]], 10), w, at(wt, { p: [Math.sin(a) * Rr, yr, Math.cos(a) * Rr], r: [0, 0, 0] })); }
    /* the pad: leather over foam, piped round, with a button */
    if (o.pad !== false) {
      const lm = o.leather || 'leather', lt = o.padTint !== undefined ? o.padTint : 0x6a3a22;
      b.add(ell(r - .006, .03, r - .006, 32, 10), lm, { p: [0, h + .004, 0], tint: lt });
      b.add(torus(r - .008, .0055, 40, 6), lm, { p: [0, h - .007, 0], tint: 0x4a2814 });
      b.add(lathe([[0, 0], [.009, 0], [.007, .006], [0, .008]], 10), 'brass', { p: [0, h + .0335, 0] });
    }
    return b.build('stool');
  }

  /* ================================================================== 2. three-legged stool */
  function threeLegStool(o) {
    o = o || {}; const h = o.h || .44, r = .15, w = wd(o), wt = wtint(o), b = B();
    /* a thick seat, scooped, with a hand-hole */
    b.add(lathe(fillet([[.034, h - .05], [.07, h - .05, .004], [.12, h - .046], [r - .008, h - .04, .008], [r, h - .036], [r + .002, h - .018, .006], [r - .006, h - .005, .008], [.11, h - .013], [.064, h - .014, .006], [.04, h - .008, .006], [.03, h - .026], [.034, h - .05]]), 40), w, wt);
    const tilt = .27, Rb = .2, L = h - .045;
    for (let k = 0; k < 3; k++) {
      const phi = k * TAU / 3 + .35;
      splay(b, w, wt, L, .024, phi, Rb, tilt, 'taper');
      /* the tenon shows through the seat, split by a wedge of darker wood */
      const Rt = Rb - (h - .005) * Math.tan(tilt) / 1.0; const px = Math.sin(phi) * Rt, pz = Math.cos(phi) * Rt;
      b.add(lathe([[0, 0], [.02, 0], [.019, .005], [.018, .01], [0, .0105]], 12), w, at(wt, { p: [px, h - .012, pz] }));
      b.add(rbox(.006, .006, .04, .0015, 1), 'darkwood', { p: [px, h - .0075, pz], r: [0, phi + .6, 0] });
    }
    /* worn rim and a little carved bead under the seat */
    b.add(torus(.118, .004, 32, 5), w, at(wt, { p: [0, h - .054, 0] }));
    return b.build('three-legged stool');
  }

  /* ================================================================== 3. bench (trestle bench, or a settle with a back) */
  function bench(o) {
    o = o || {}; const L = o.w || 1.1, D = .3, h = o.h || .46, w = wd(o), wt = wtint(o), b = B(), back = !!o.back;
    b.add(rbox(L, .042, D, .012, 2), w, at(wt, { p: [0, h - .021, 0] }));
    b.add(rbox(L - .12, .026, .018, .006, 1), w, at(wt, { p: [0, h - .055, D / 2 - .05] })); b.add(rbox(L - .12, .026, .018, .006, 1), w, at(wt, { p: [0, h - .055, -D / 2 + .05] }));
    /* trestle ends: an extruded plank with an arched cut-out and bracket feet */
    const eh = h - .042, ew = D * .86, f = .06;
    const sh = new T.Shape(); sh.moveTo(-ew / 2, 0); sh.lineTo(-ew / 2 + .05, 0); sh.lineTo(-ew / 2 + .05, .045); sh.quadraticCurveTo(0, .13, ew / 2 - .05, .045); sh.lineTo(ew / 2 - .05, 0); sh.lineTo(ew / 2, 0);
    sh.lineTo(ew / 2, eh); sh.lineTo(-ew / 2, eh); sh.lineTo(-ew / 2, 0);
    [-1, 1].forEach(sd => {
      b.add(extrude(sh, .034, .004, 14), w, at(wt, { p: [sd * (L / 2 - .12), eh / 2 - eh / 2, 0], r: [0, PI / 2, 0], uvo: [0, 0] }));
      b.add(rbox(.05, .034, ew + .01, .008, 2), w, at(wt, { p: [sd * (L / 2 - .12), eh - .012, 0] }));
    });
    /* stretcher through both ends, with its wedged tenons */
    b.add(rbox(L - .12, .045, .026, .008, 2), w, at(wt, { p: [0, .2, 0] }));
    [-1, 1].forEach(sd => { b.add(rbox(.02, .052, .034, .004, 1), 'darkwood', { p: [sd * (L / 2 - .118 - .02), .2, 0] }); });
    if (back) {
      const bh = .5; b.add(rbox(.04, bh, .034, .01, 2), w, at(wt, { p: [-L / 2 + .06, h + bh / 2 - .02, -D / 2 + .02], r: [-.08, 0, 0] })); b.add(rbox(.04, bh, .034, .01, 2), w, at(wt, { p: [L / 2 - .06, h + bh / 2 - .02, -D / 2 + .02], r: [-.08, 0, 0] }));
      b.add(rbox(L - .08, .1, .028, .01, 2), w, at(wt, { p: [0, h + .04, -D / 2 + .03], r: [-.08, 0, 0] }));
      b.add(sweep(curve([[-L / 2 + .06, h + bh - .01, -D / 2 - .02], [-L / 4, h + bh + .02, -D / 2 - .027], [L / 4, h + bh + .02, -D / 2 - .027], [L / 2 - .06, h + bh - .01, -D / 2 - .02]]), .015, 10, 14, { ry: .035 }), w, wt);
      for (let i = 0; i < 6; i++) { const x = -L / 2 + .15 + i * (L - .3) / 5; b.add(lathe(fillet([[0, 0], [.011, 0], [.0135, .02], [.01, .1], [.012, .22], [.009, .3], [0, .3]]), 8), w, at(wt, { p: [x, h + .02, -D / 2 + .03], r: [-.08, 0, 0] })); }
    }
    return b.build(back ? 'settle' : 'bench');
  }

  /* ================================================================== 4. chest (iron-banded, domed lid) */
  function chest(o) {
    o = o || {}; const W = o.w || .9, D = o.d || .48, H = .42, LH = .17, w = wd(o), wt = wtint(o), b = B(), y0 = .06;
    /* body: four boards high on the front, with a seam shown */
    const nb = 4, bh = (H - y0) / nb;
    for (let i = 0; i < nb; i++) { b.add(rbox(W, bh - .002, D, .007, 1), w, at(wt, { p: [0, y0 + bh * (i + .5), 0], uvo: [rnd(), rnd()] })); }
    [-1, 1].forEach(sd => b.add(rbox(.06, y0 + .02, D - .02, .008, 2), w, at(wt, { p: [sd * (W / 2 - .06), (y0 + .02) / 2, 0] })));
    b.add(rbox(W - .1, .03, .018, .006, 1), w, at(wt, { p: [0, .015, D / 2 - .03] }));
    /* lid: a segment of a barrel, extruded along x */
    const lid = new T.Shape(), rise = LH, hd = D / 2 + .012;
    lid.moveTo(-hd, 0); lid.quadraticCurveTo(-hd, rise * 1.05, 0, rise * 1.05 + .004); lid.quadraticCurveTo(hd, rise * 1.05, hd, 0); lid.lineTo(-hd, 0);
    b.add(extrude(lid, W + .024, .006, 16), w, at(wt, { p: [0, H, 0], r: [0, PI / 2, 0], uvo: [.3, .2] }));
    b.add(rbox(W + .02, .016, D + .024, .006, 1), w, at(wt, { p: [0, H + .004, 0] }));
    /* iron: arched straps over the lid and down the front, rivets, a hasp and a lock */
    const bandX = [-W * .36, W * .36];
    bandX.forEach(x => {
      const pts = []; for (let i = 0; i <= 12; i++) { const a = -1 + i / 6; /* parametrise across the lid */ const u = -1 + i / 6, z = u * (hd + .008), t = 1 - u * u; pts.push([x, H + .005 + (rise * 1.05 + .004) * Math.pow(t, .9) * .985 + .003, z]); }
      b.add(sweep(curve(pts), .028, 10, 28, { ry: .0042 }), 'iron');
      b.add(rbox(.056, H - .02 + .02, .007, .003, 1), 'iron', { p: [x, (H - .02) / 2 + .02 + .0, D / 2 + .0035] });
      b.add(rbox(.056, H - .02 + .02, .007, .003, 1), 'iron', { p: [x, (H - .02) / 2 + .02, -D / 2 - .0035] });
      for (let j = 0; j < 5; j++) { rivet(b, x - .0, .1 + j * .075, D / 2 + .007, [PI / 2, 0, 0], .0075); }
      [-1, 1].forEach(sd => b.add(rbox(.056, .007, D + .014, .003, 1), 'iron', { p: [x, y0 + .12, 0] }));
    });
    [-1, 1].forEach(sd => {
      b.add(rbox(.007, H - .02, .06, .003, 1), 'iron', { p: [sd * (W / 2 + .0035), (H - .02) / 2 + .02, D / 2 - .05] });
      b.add(rbox(.007, H - .02, .06, .003, 1), 'iron', { p: [sd * (W / 2 + .0035), (H - .02) / 2 + .02, -D / 2 + .05] });
      b.add(rbox(.006, .06, .06, .004, 2), 'iron', { p: [sd * (W / 2 + .003), H + .02, D / 2 - .05] });
      b.add(rbox(.006, .06, .06, .004, 2), 'iron', { p: [sd * (W / 2 + .003), H + .02, -D / 2 + .05] });
      /* side carry rings */
      ringPull(b, sd * (W / 2 + .005), H * .72, 0, [0, sd * PI / 2, 0], .032);
    });
    /* the hasp and lock plate */
    b.add(rbox(.045, .1, .006, .002, 1), 'iron', { p: [0, H + .02 + .0, D / 2 + .0145] });
    b.add(rbox(.07, .065, .008, .004, 2), 'iron', { p: [0, H - .055, D / 2 + .008] });
    b.add(lathe(fillet([[0, 0], [.009, 0], [.009, .0015], [.0035, .003], [0, .003]]), 10), 'brass', { p: [0, H - .055, D / 2 + .0125], r: [PI / 2, 0, 0] });
    b.add(rbox(.0035, .014, .002, .001, 1), 'black', { p: [0, H - .0615, D / 2 + .0145] });
    for (let i = 0; i < 4; i++) rivet(b, (i % 2 ? .028 : -.028), H - .055 + (i < 2 ? .022 : -.022), D / 2 + .0125, [PI / 2, 0, 0], .0045);
    /* front plank-edge groove lines */
    return b.build('chest');
  }

  /* ================================================================== 5. trunk (travelling trunk) */
  function trunk(o) {
    o = o || {}; const W = o.w || .92, D = .52, H = .56, w = wd(o), wt = wtint(o), b = B(), lt = o.leatherTint !== undefined ? o.leatherTint : 0x7a4a2a, y0 = .05, lidH = .18;
    /* the body: leather over a box, the lid on top of it with a flat dome */
    b.add(rbox(W, H - lidH - y0, D, .012, 3), 'leather', { p: [0, y0 + (H - lidH - y0) / 2, 0], tint: lt });
    const lid = new T.Shape(), hd = D / 2; lid.moveTo(-hd, 0); lid.lineTo(-hd, lidH * .55); lid.quadraticCurveTo(-hd, lidH, 0, lidH + .01); lid.quadraticCurveTo(hd, lidH, hd, lidH * .55); lid.lineTo(hd, 0); lid.lineTo(-hd, 0);
    b.add(extrude(lid, W, .008, 12), 'leather', { p: [0, H - lidH, 0], r: [0, PI / 2, 0], tint: lt });
    /* wooden slats: horizontal battens across the front, back and over the lid */
    const sl = [.14, .27, .4]; sl.forEach(y => { [-1, 1].forEach(sd => b.add(rbox(W + .006, .028, .012, .004, 1), w, at(wt, { p: [0, y, sd * (D / 2 + .004)] }))); });
    for (let i = -3; i <= 3; i++) { const zz = i / 3 * hd * .84; const t = 1 - (i / 3) * (i / 3) * .6; b.add(rbox(W + .006, .012, .026, .004, 1), w, at(wt, { p: [0, H - lidH + (lidH + .005) * (1 - Math.pow(Math.abs(i) / 3.2, 2.2)), zz], r: [-Math.atan2(i / 3 * .5, 1) * .0, 0, 0] })); }
    /* the lid band and the bottom band: brass-edged iron */
    b.add(rbox(W + .016, .02, D + .016, .006, 1), 'brass', { p: [0, H - lidH - .002, 0], tint: 0xe6c88a });
    b.add(rbox(W + .02, .022, D + .02, .006, 1), 'iron', { p: [0, y0 + .005, 0] });
    /* corners: brass-capped */
    [-1, 1].forEach(sx => [-1, 1].forEach(sz => {
      const x = sx * (W / 2), z = sz * (D / 2);
      b.add(rbox(.07, .085, .07, .014, 2), 'brass', { p: [x - sx * .0, y0 + .035, z - sz * 0], tint: 0xdcc088 });
      b.add(rbox(.07, .07, .07, .016, 2), 'brass', { p: [x, H - lidH + .028, z], tint: 0xdcc088 });
      b.add(lathe(fillet([[0, 0], [.03, 0, .004], [.034, .02, .01], [.026, .04, .01], [0, .045]]), 12), 'brass', { p: [x - sx * .02, 0, z - sz * .02] });
    }));
    /* two straps and buckles on the lid and body */
    [-1, 1].forEach(sd => {
      const x = sd * W * .3;
      b.add(rbox(.046, H - lidH - y0 + .02, .012, .004, 1), 'leather', { p: [x, y0 + (H - lidH - y0 + .02) / 2 - .01, D / 2 + .008], tint: 0x4a2a12 });
      for (let k = 0; k < 6; k++) rivet(b, x, .1 + k * .06, D / 2 + .016, [PI / 2, 0, 0], .004);
      b.add(rbox(.05, .045, .008, .004, 1), 'brass', { p: [x, H - lidH - .035, D / 2 + .018] });
      b.add(rbox(.032, .026, .004, .002, 1), 'black', { p: [x, H - lidH - .035, D / 2 + .0225] });
    });
    /* hasp and lock */
    b.add(rbox(.07, .07, .01, .006, 2), 'brass', { p: [0, H - lidH - .04, D / 2 + .012] });
    b.add(lathe([[0, 0], [.008, 0], [.008, .0015], [0, .0015]], 10), 'black', { p: [0, H - lidH - .045, D / 2 + .018], r: [PI / 2, 0, 0] }); b.add(rbox(.003, .014, .002, .001, 1), 'black', { p: [0, H - lidH - .0505, D / 2 + .0175] });
    /* leather end handles on brass staples */
    [-1, 1].forEach(sd => {
      b.add(sweep(curve([[sd * (W / 2), .3, -.1], [sd * (W / 2 + .035), .3, -.1], [sd * (W / 2 + .05), .3, 0], [sd * (W / 2 + .035), .3, .1], [sd * (W / 2), .3, .1]]), .013, 8, 16, { ry: .0045 }), 'leather', { tint: 0x3a1f0e });
      [-1, 1].forEach(sz => b.add(rbox(.01, .02, .03, .004, 1), 'brass', { p: [sd * (W / 2 + .004), .3, sz * .1] }));
    });
    /* a stamped label, as if travelled */
    b.add(rbox(.1, .055, .003, .001, 1), 'parchment', { p: [-W * .13, .23, D / 2 + .0065], r: [0, 0, .04] });
    return b.build('trunk');
  }

  /* ================================================================== 6. dresser (four drawers) */
  function dresser(o) {
    o = o || {}; const W = o.w || .96, D = o.d || .5, H = o.h || 1.0, w = wd(o), wt = wtint(o), b = B(), ph = .1, tp = .042, ca = H - ph - tp;
    /* carcase: sides, back, plinth, top with a moulded overhang */
    [-1, 1].forEach(sd => b.add(rbox(.024, ca, D - .02, .007, 1), w, at(wt, { p: [sd * (W / 2 - .012), ph + ca / 2, -.005] })));
    b.add(rbox(W - .04, ca, .014, .004, 1), w, at(wt, { p: [0, ph + ca / 2, -D / 2 + .016], tint: 0x90887c }));
    b.add(rbox(W + .01, .06, D - .006, .01, 2), w, at(wt, { p: [0, ph - .03 + .06 * .5 - .02 + .0, 0] }));
    b.add(rbox(W + .06, .028, D + .05, .012, 3), w, at(wt, { p: [0, H - .014, .014] }));
    b.add(rbox(W + .02, .02, D + .02, .007, 2), w, at(wt, { p: [0, H - .038, .006] }));
    /* bracket feet */
    const ft = new T.Shape(); ft.moveTo(0, 0); ft.lineTo(.07, 0); ft.quadraticCurveTo(.065, .035, .055, .055); ft.lineTo(.05, ph + .01); ft.lineTo(0, ph + .01); ft.lineTo(0, 0);
    [-1, 1].forEach(sx => [-1, 1].forEach(sz => {
      const x = sx * (W / 2 - .045), z = sz * (D / 2 - .05);
      b.add(extrude(ft, .05, .004, 8), w, at(wt, { p: [x - .0, 0, z - sz * .0 + .0], r: [0, sx > 0 ? -PI / 2 : PI / 2, 0], uvo: [0, 0] }));
    }));
    /* four graduated drawers, each a front with a raised panel, a bead and a pull; the top two are narrow */
    const hs = [.14, .17, .2, .22], gap = .006, total = hs.reduce((a, c) => a + c, 0) + gap * 3, k = (ca - .02) / total;
    let y = ph + .005; const fw = W - .06;
    for (let i = hs.length - 1; i >= 0; i--) {
      const dh = hs[i] * k; const open = o.open === i ? .13 : 0;
      b.push({ p: [0, 0, open] });
      b.add(rbox(fw, dh, .024, .007, 2), w, at(wt, { p: [0, y + dh / 2, D / 2 - .002], uvo: [rnd() * 2, rnd() * 2] }));
      b.add(rbox(fw - .09, dh - .06, .008, .004, 2), w, at(wt, { p: [0, y + dh / 2, D / 2 + .01], tint: wt.tint !== undefined ? wt.tint : 0xe0cdb4 }));
      b.add(rbox(fw - .06, dh - .03, .004, .0015, 1), w, at(wt, { p: [0, y + dh / 2, D / 2 + .01 - .006] }));
      bail(b, 0, y + dh * .5 + .006, D / 2 + .016, .08 + (i > 1 ? .03 : 0));
      if (open) { b.add(rbox(fw - .03, dh - .03, .004, .002, 1), w, at(wt, { p: [0, y + dh / 2 - .005, D / 2 - .15 + .13 - .0] })); b.add(rbox(.012, dh - .05, D * .6, .004, 1), w, { p: [-fw / 2 + .02, y + dh / 2, D / 2 - D * .3 - .004], tint: 0xb0a090 }); b.add(rbox(.012, dh - .05, D * .6, .004, 1), w, { p: [fw / 2 - .02, y + dh / 2, D / 2 - D * .3 - .004], tint: 0xb0a090 }); }
      b.pop(); y += dh + gap * (i > 0 ? 1 : 0);
    }
    /* escutcheon keyholes on the second drawer */
    return b.build('dresser');
  }

  /* ================================================================== 7. nightstand */
  function nightstand(o) {
    o = o || {}; const W = .42, D = .36, H = o.h || .6, w = wd(o), wt = wtint(o), b = B();
    b.add(rbox(W, .028, D, .01, 2), w, at(wt, { p: [0, H - .014, 0] }));
    b.add(rbox(W - .03, .016, D - .03, .005, 1), w, at(wt, { p: [0, H - .036, 0] }));
    /* gallery rail round the top: a small turned bead at each corner and a low rail on three sides */
    [-1, 1].forEach(sx => [-1, 1].forEach(sz => {
      b.add(lathe(fillet([[0, 0], [.011, 0, .002], [.009, .008], [.012, .015, .004], [.0085, .028], [.006, .036], [0, .037]]), 8), w, at(wt, { p: [sx * (W / 2 - .012), H, sz * (D / 2 - .012)] }));
    }));
    b.add(rbox(W - .04, .012, .008, .003, 1), w, at(wt, { p: [0, H + .026, -D / 2 + .012] })); [-1, 1].forEach(sx => b.add(rbox(.008, .012, D - .04, .003, 1), w, at(wt, { p: [sx * (W / 2 - .012), H + .026, 0] })));
    const lh = H - .045;
    [-1, 1].forEach(sx => [-1, 1].forEach(sz => {
      const x = sx * (W / 2 - .03), z = sz * (D / 2 - .03);
      b.add(lathe(fillet([[0, 0], [.012, 0, .002], [.012, .01], [.018, .028, .01], [.017, lh * .5], [.02, lh * .56, .008], [.022, lh * .6], [.02, lh - .006], [.021, lh], [0, lh]]), 12), w, at(wt, { p: [x, 0, z] }));
    }));
    /* a drawer and an open shelf below, with a back panel */
    const dr = .115, dy = H - .045 - dr / 2 - .008;
    b.add(rbox(W - .06, dr, .02, .006, 2), w, at(wt, { p: [0, dy, D / 2 - .03] }));
    b.add(rbox(W - .12, dr - .045, .006, .003, 1), w, at(wt, { p: [0, dy, D / 2 - .018], tint: wt.tint !== undefined ? wt.tint : 0xd8c4a8 }));
    knob(b, 0, dy, D / 2 - .016, .014, 'brass'); b.add(rbox(.02, .012, .004, .001, 1), 'brass', { p: [0, dy - .036, D / 2 - .0185] });
    b.add(rbox(W - .06, .018, D - .08, .005, 1), w, at(wt, { p: [0, .2, -.005] }));
    b.add(rbox(W - .06, .1, .014, .004, 1), w, at(wt, { p: [0, H * .5 + .1, -D / 2 + .03] }));
    b.add(rbox(W - .05, .012, .014, .003, 1), w, at(wt, { p: [0, .205 + .04, D / 2 - .03] })); // shelf lip
    [-1, 1].forEach(sd => { b.add(rbox(.012, .24, D - .08, .003, 1), w, at(wt, { p: [sd * (W / 2 - .03), .3, -.005] })); });
    b.add(rbox(W - .06, .014, .014, .004, 1), w, at(wt, { p: [0, .2 - .013, D / 2 - .03] }));
    return b.build('nightstand');
  }

  /* ================================================================== 8. small round side table (tripod) */
  function sideTable(o) {
    o = o || {}; const r = o.r || .27, h = o.h || .56, w = wd(o), wt = wtint(o), b = B();
    b.add(lathe(fillet([[0, h - .05], [r * .5, h - .05, .004], [r - .02, h - .043, .01], [r, h - .03, .006], [r, h - .01, .004], [r - .008, h, .006], [r - .04, h - .004], [r - .052, h - .012, .004], [r - .06, h - .004], [0, h - .004]]), 44), w, wt);
    /* a turned stem with a block under the top, and three cabriole-ish legs leaving it */
    b.add(lathe(fillet([[0, h - .05], [.05, h - .05, .01], [.04, h - .09, .02], [.025, h - .13], [.034, h - .18, .01], [.02, h - .24], [.024, h * .5, .004], [.034, h * .38, .012], [.03, h * .3, .01], [.042, h * .26, .012], [.036, h * .22], [0, h * .22]]), 22), w, wt);
    for (let k = 0; k < 3; k++) {
      const a = k * TAU / 3 + .5, c1 = Math.cos(a), s1 = Math.sin(a);
      const pts = [[c1 * .03, h * .3, s1 * .03], [c1 * .1, h * .27, s1 * .1], [c1 * .19, h * .17, s1 * .19], [c1 * .22, h * .06, s1 * .22], [c1 * .21, .012, s1 * .21]];
      b.add(sweep(curve(pts), t => .0225 - .008 * t * t - .002 * t, 10, 16), w, wt);
      b.add(lathe(fillet([[0, 0], [.018, 0, .003], [.02, .008], [.014, .016], [0, .016]]), 10), w, at(wt, { p: [c1 * .21, 0, s1 * .21] }));
    }
    /* a brass cap at the tripod joint */
    b.add(lathe(fillet([[0, h * .24 - .002], [.045, h * .24 - .002, .003], [.047, h * .24 + .006], [.03, h * .24 + .012], [0, h * .24 + .014]]), 20), 'brass');
    return b.build('side table');
  }

  /* ================================================================== 9. library ladder */
  function ladder(o) {
    o = o || {}; const hh = o.h || 2.3, lean = o.lean !== undefined ? o.lean : .2, w = wd(o), wt = wtint(o), b = B(), ww = .38, L = hh / Math.cos(lean), nR = 8;
    b.push({ r: [-lean, 0, 0] });
    /* two stiles, rounded on the face, narrowing a touch toward the top; each end shod in brass */
    [-1, 1].forEach(sd => {
      b.add(rbox(.04, L, .034, .012, 2), w, at(wt, { p: [sd * ww / 2, L / 2, 0] }));
      b.add(lathe(fillet([[0, 0], [.023, 0, .003], [.024, .03], [.019, .036], [0, .036]]), 12), 'brass', { p: [sd * ww / 2, -.0, 0] });
    });
    /* rungs: round, turned at the ends, wedged through the stiles */
    for (let i = 0; i < nR; i++) {
      const y = .28 + i * (L - .55) / (nR - 1);
      b.add(lathe(fillet([[-.0, -ww / 2 - .016], [.0, ww / 2 + .016]]), 4), w, wt);
      const g = lathe(fillet([[0, 0], [.0145, 0, .002], [.0145, ww + .032 - .004], [0, ww + .032]]), 10); g.rotateZ(PI / 2); g.translate(-ww / 2 - .016, 0, 0);
      b.add(g, w, at(wt, { p: [0, y, .0] }));
      [-1, 1].forEach(sd => b.add(rbox(.004, .012, .02, .001, 1), 'darkwood', { p: [sd * (ww / 2 + .0205), y, 0] }));
    }
    /* a top rail and a toe board near the foot */
    b.add(rbox(ww + .04, .06, .022, .008, 2), w, at(wt, { p: [0, L - .1, -.002] }));
    /* iron hooks: a pair of cast hooks that ride the rail, each with a small roller */
    [-1, 1].forEach(sd => {
      const x = sd * ww / 2;
      b.add(rbox(.01, .1, .04, .003, 1), 'iron', { p: [x, L - .06, -.026] });
      b.add(sweep(curve([[x, L + .0, -.02], [x, L + .06, -.025], [x, L + .1, -.06], [x, L + .09, -.1], [x, L + .05, -.115]]), .008, 8, 18, { ry: .014 }), 'iron');
      b.add(lathe(fillet([[0, -.013], [.032, -.013, .003], [.034, -.006], [.034, .006], [.032, .013, .003], [0, .013]]), 18), 'iron', { p: [x, L + .075, -.07], r: [0, 0, PI / 2] });
      b.add(lathe([[0, -.02], [.008, -.02], [.008, .02], [0, .02]], 8), 'brass', { p: [x, L + .075, -.07], r: [0, 0, PI / 2] });
    });
    b.pop();
    /* the rail it hangs from, as a short brass tube on two brackets, so it reads in a demo; off with { rail: false } */
    if (o.rail !== false) {
      const ty = hh + .04 * 0 + 0, ry = Math.cos(lean) * (L + .075) - Math.sin(lean) * 0, rz = -Math.sin(lean) * (L + .075) - Math.cos(lean) * .07 - 0.0 * 0;
      const rail = lathe([[0, -.5], [.012, -.5], [.012, .5], [0, .5]], 10); rail.rotateZ(PI / 2);
      b.add(rail, 'brass', { p: [0, ry, rz] });
      [-.4, .4].forEach(x => b.add(rbox(.02, .1, .1, .004, 1), 'brass', { p: [x, ry - .02, rz - .05] }));
    }
    return b.build('library ladder');
  }

  /* ================================================================== 10. bar cart */
  function barCart(o) {
    o = o || {}; const W = .72, D = .42, H = .8, w = wd(o), wt = wtint(o), b = B(), metal = o.metal || 'brass';
    const tiers = [.27, .62];
    /* four posts, a little turned at each end */
    [-1, 1].forEach(sx => [-1, 1].forEach(sz => {
      const x = sx * (W / 2 - .02), z = sz * (D / 2 - .02);
      b.add(lathe(fillet([[0, .06], [.012, .06], [.012, H - .06], [.016, H - .05, .004], [.014, H - .02], [.008, H], [0, H]]), 12), metal, { p: [x, 0, z] });
      b.add(lathe(fillet([[0, 0], [.02, 0, .003], [.022, .01], [.013, .06], [0, .06]]), 12), metal, { p: [x, 0, z] });
      b.add(ell(.017, .017, .017, 10, 8), metal, { p: [x, H + .004, z] });
    }));
    tiers.forEach((y, i) => {
      /* tray: a wooden bed with a gallery rail, as a rim of four flat strips and turned spindles */
      b.add(rbox(W, .02, D, .006, 2), w, at(wt, { p: [0, y, 0] }));
      b.add(rbox(W - .03, .01, D - .03, .003, 1), 'leather', { p: [0, y + .012, 0], tint: 0x2a3a30 });
      [-1, 1].forEach(sz => b.add(rbox(W - .014, .008, .008, .003, 1), metal, { p: [0, y + .06, sz * (D / 2 - .004)] }));
      [-1, 1].forEach(sx => b.add(rbox(.008, .008, D - .014, .003, 1), metal, { p: [sx * (W / 2 - .004), y + .06, 0] }));
      for (let k = 1; k < 9; k++) { const x = -W / 2 + k * W / 9; b.add(sweep(curve([[x, y + .02, D / 2 - .004], [x, y + .06, D / 2 - .004]]), .0028, 5, 2), metal); b.add(sweep(curve([[x, y + .02, -D / 2 + .004], [x, y + .06, -D / 2 + .004]]), .0028, 5, 2), metal); }
      for (let k = 1; k < 5; k++) { const z = -D / 2 + k * D / 5; [-1, 1].forEach(sx => b.add(sweep(curve([[sx * (W / 2 - .004), y + .02, z], [sx * (W / 2 - .004), y + .06, z]]), .0028, 5, 2), metal)); }
      b.add(rbox(W + .02, .012, D + .02, .005, 1), metal, { p: [0, y - .012, 0] });
    });
    /* push handle on the left end: a bar on two arms */
    const hx = -W / 2 - .025;
    b.add(sweep(curve([[-W / 2 + .01, H - .02, .13], [hx, H + .01, .13], [hx - .01, H + .03, .11], [hx - .01, H + .03, -.11], [hx, H + .01, -.13], [-W / 2 + .01, H - .02, -.13]]), .009, 8, 28), metal);
    /* casters: wheel on a fork, one pair swivel, one pair fixed */
    [-1, 1].forEach(sx => [-1, 1].forEach(sz => {
      const x = sx * (W / 2 - .02), z = sz * (D / 2 - .02);
      b.add(lathe(fillet([[0, -.01], [.036, -.01, .003], [.04, -.006], [.04, .006], [.036, .01, .003], [0, .01]]), 20), 'black', { p: [x + sx * .0, .044, z], r: [0, 0, PI / 2] });
      b.add(lathe([[0, -.012], [.026, -.012], [.026, .012], [0, .012]], 14), metal, { p: [x, .044, z], r: [0, 0, PI / 2] });
      b.add(rbox(.04, .006, .04, .002, 1), metal, { p: [x, .08, z] });
      [-1, 1].forEach(sd => b.add(rbox(.004, .05, .018, .0015, 1), metal, { p: [x + sd * .017, .056, z] }));
    }));
    /* on the trays: bottles of three kinds, a decanter, glasses, an ice bucket */
    const bottle = (x, y, z, h, r, col, neck) => {
      const m = { color: col, rough: .06, metal: .1, opacity: .82, noShadow: true };
      b.add(lathe(fillet([[0, 0], [r * .9, 0, .004], [r, .006], [r, h * .5], [r * .9, h * .62, .03], [r * .32, h * .73, .03], [r * .3, h * .94], [r * .36, h], [0, h]]), 20), m, { p: [x, y, z] });
      b.add(lathe(fillet([[0, 0], [r * .33, 0], [r * .36, .026, .003], [0, .028]]), 12), 'black', { p: [x, y + h, z] });
      b.add(rbox(r * 1.6, h * .3, r * 1.6, .002, 1), { color: 0xe8dcc0, rough: .7 }, { p: [x, y + h * .28, z], s: [1.0, 1, 1], r: [0, 0, 0] });
      b.add(lathe(fillet([[0, 0], [r * 1.04, 0], [r * 1.04, h * .27], [0, h * .27]]), 16), { color: 0xe6d8b8, rough: .75 }, { p: [x, y + h * .15, z], s: [1, 1, 1] });
    };
    const ty = tiers[1] + .017;
    bottle(-.24, ty, .0, .27, .036, 0x2a5a36, 1); bottle(-.15, ty, -.05, .24, .034, 0x7a3a18, 1); bottle(-.17, ty, .08, .2, .03, 0x3a5a7a, 1);
    /* the decanter: a faceted ball with a stopper */
    const dec = { color: 0xd89a3a, rough: .05, metal: .05, opacity: .72, noShadow: true };
    b.add(lathe(fillet([[0, 0], [.045, 0, .004], [.06, .03, .02], [.057, .07, .03], [.02, .13, .04], [.019, .17], [.026, .182, .004], [.026, .186], [.016, .186], [.016, .17], [0, .17]]), 24), dec, { p: [.08, ty, -.02] });
    b.add(lathe(fillet([[0, 0], [.012, .002], [.016, .012, .004], [.012, .026], [.003, .038], [0, .04]]), 14), { color: 0xe4eeee, rough: .04, opacity: .6, noShadow: true }, { p: [.08, ty + .176, -.02] });
    const glass = { color: 0xe6f0ee, rough: .03, metal: .05, opacity: .38, noShadow: true };
    for (let i = 0; i < 3; i++) b.add(lathe(fillet([[0, 0], [.022, 0, .002], [.021, .003], [.003, .008], [.003, .056], [.03, .064, .01], [.034, .108, .008], [.0325, .108], [.0295, .064, .006], [.0, .064]]), 18), glass, { p: [.22 - i * .07, ty, .1 - i * .01] });
    b.add(lathe(fillet([[0, 0], [.07, 0, .004], [.078, .01, .01], [.082, .16, .008], [.08, .164], [.074, .16, .006], [.072, .02, .01], [0, .014]]), 24), 'copper', { p: [.17, ty, -.09] });
    b.add(torus(.077, .004, 24, 6), 'copper', { p: [.17, ty + .162, -.09] });
    /* a tray below: a tea set's worth of cups on the lower tier, and a book */
    const by = tiers[0] + .017;
    for (let i = 0; i < 3; i++) { b.add(lathe(fillet([[0, .003], [.018, 0, .003], [.032, .028, .018], [.034, .05, .004], [.031, .05], [.028, .028, .012], [0, .01]]), 16), 'glaze', { p: [-.22 + i * .08, by, .08] }); }
    b.add(rbox(.2, .034, .14, .004, 1), { color: 0x4a2a2a, rough: .7 }, { p: [.12, by + .017, -.06], r: [0, .2, 0] });
    b.add(rbox(.19, .026, .13, .003, 1), 'paper', { p: [.12 + .006, by + .017, -.06 + .0], r: [0, .2, 0] });
    return b.build('bar cart');
  }

  /* ================================================================== 11. hat stand (turned wood, pegs) */
  function hatStand(o) {
    o = o || {}; const H = o.h || 1.75, w = wd(o), wt = wtint(o), b = B();
    b.add(lathe(fillet([[0, 0], [.17, 0, .004], [.19, .014, .01], [.17, .03], [.11, .05, .02], [.05, .09, .02], [.036, .13], [.03, .2], [.04, .26, .012], [.028, .32, .008], [.03, .5], [.042, .6, .012], [.03, .66, .008], [.026, .8], [.034, .86, .01], [.024, .92], [.022, H * .8],
      [.03, H * .86, .008], [.02, H * .9], [.034, H * .94, .012], [.03, H * .97], [.016, H - .03], [.026, H - .018, .004], [.02, H - .005], [0, H]]), 28), w, wt);
    /* two ranks of pegs: curved, with a knob at the end */
    const peg = (y, a, len, up) => {
      b.push({ p: [0, y, 0], r: [0, a, 0] });
      const c = curve([[0, 0, .02], [0, up * .3, len * .45], [0, up, len * .75], [0, up * 1.55, len]]);
      b.add(sweep(c, t => .013 - .004 * t, 9, 14), w, wt); b.add(ell(.022, .022, .022, 10, 8), w, at(wt, { p: [0, up * 1.55 + .006, len + .004] })); b.pop();
    };
    for (let k = 0; k < 4; k++) peg(H * .86, k * PI / 2 + .3, .2, .06);
    for (let k = 0; k < 4; k++) peg(H * .74, k * PI / 2 + PI / 4 + .3, .16, .05);
    /* a bowler hat on one peg, tilted */
    if (o.hat !== false) {
      b.push({ p: [Math.sin(.3) * .2, H * .86 + .06 * 1.55 + .028, Math.cos(.3) * .2], r: [.15, .3, .18] });
      b.add(lathe(fillet([[0, 0], [.09, 0, .003], [.098, .006], [.075, .02, .004], [.07, .028], [.067, .1, .018], [.062, .115, .03], [.04, .124, .02], [0, .124]]), 26), 'wool', { tint: 0x2c2a2c, p: [0, -.0, 0], s: [1, 1, 1.12] });
      b.add(lathe(fillet([[.0, 0], [.104, 0, .004], [.12, .01, .008], [.112, .016, .003], [.072, .014], [0, .014]]), 28), 'wool', { tint: 0x2c2a2c, p: [0, -.002, 0], s: [1, 1, 1.12] });
      b.add(lathe([[.066, .026], [.0705, .026], [.0705, .05], [.066, .05]], 22), 'leather', { tint: 0x181210, s: [1, 1, 1.12] });
      b.pop();
    }
    return b.build('hat stand');
  }

  /* ================================================================== 12. coat tree (iron scrollwork, umbrella ring) */
  function coatTree(o) {
    o = o || {}; const H = o.h || 1.85, b = B(), im = 'iron', tn = { tint: 0x2e2a28 };
    /* cast foot: a flat-topped dome with four scroll feet */
    b.add(lathe(fillet([[0, 0], [.14, 0, .004], [.15, .012], [.12, .03, .015], [.06, .06, .012], [.032, .12], [0, .12]]), 28), im, tn);
    for (let k = 0; k < 4; k++) {
      const a = k * PI / 2 + PI / 4, c = Math.cos(a), s = Math.sin(a);
      b.add(sweep(curve([[c * .1, .03, s * .1], [c * .2, .04, s * .2], [c * .26, .024, s * .26], [c * .29, .012, s * .29]]), t => .011 - .003 * t, 8, 12), im, tn);
      /* a scroll at the end */
      b.add(sweep(curve([[c * .29, .012, s * .29], [c * .3, .03, s * .3], [c * .285, .042, s * .285], [c * .27, .03, s * .27]]), .0065, 6, 10), im, tn);
    }
    /* the pole, with swelling collars and a brass finial */
    b.add(lathe(fillet([[0, .06], [.021, .06], [.019, .3], [.028, .34, .006], [.02, .38], [.0185, H * .5], [.028, H * .52, .006], [.019, H * .55], [.0175, H - .22], [.026, H - .2, .006], [.018, H - .17], [.015, H - .08], [.012, H - .04], [0, H - .03]]), 18), im, tn);
    b.add(lathe(fillet([[0, 0], [.012, 0], [.026, .012, .006], [.03, .03, .01], [.016, .052], [.004, .072], [0, .09]]), 18), 'brass', { p: [0, H - .04, 0] });
    /* umbrella ring: a hoop of iron with a drip tray below */
    b.add(torus(.1, .0075, 32, 6), im, { p: [0, .44, 0], tint: 0x2e2a28 });
    for (let k = 0; k < 4; k++) { const a = k * PI / 2; b.add(sweep(curve([[0, .38, 0], [Math.cos(a) * .05, .41, Math.sin(a) * .05], [Math.cos(a) * .1, .44, Math.sin(a) * .1]]), .0055, 6, 8), im, tn); }
    b.add(lathe(fillet([[0, .1], [.11, .1, .004], [.13, .13, .02], [.126, .134], [.107, .113, .01], [0, .108]]), 30), 'brass', { tint: 0xd8be88 });
    /* two ranks of scroll hooks: each leaves the pole, rises, curls back down */
    const hook = (y, a, rr_, up) => {
      b.push({ p: [0, y, 0], r: [0, a, 0] });
      const c = curve([[0, 0, .01], [0, .015, rr_ * .45], [0, .05, rr_ * .8], [0, .09, rr_], [0, .115, rr_ + .035], [0, .105, rr_ + .06], [0, .08, rr_ + .06], [0, .066, rr_ + .045]]);
      b.add(sweep(c, t => .0095 - .003 * t, 8, 28), im, tn);
      b.add(ell(.014, .014, .014, 10, 8), 'brass', { p: [0, .066, rr_ + .045] });
      /* a leaf where the hook leaves the pole */
      b.add(ell(.012, .03, .008, 8, 6), im, { p: [0, 0.0, .016], tint: 0x2e2a28 });
      b.pop();
    };
    for (let k = 0; k < 4; k++) hook(H - .26, k * PI / 2 + .2, .15, 0);
    for (let k = 0; k < 4; k++) hook(H - .46, k * PI / 2 + PI / 4 + .2, .12, 0);
    return b.build('coat tree');
  }

  /* ================================================================== 13. dressing screen (three panels) */
  function screen(o) {
    o = o || {}; const pw = o.panel || .52, ph = o.h || 1.7, w = wd(o), wt = wtint(o), b = B(), fold = o.fold !== undefined ? o.fold : .5, fab = o.fabric || 'damask', ft = o.fabricTint, fr = .05, th = .03;
    const panel = (cx) => {
      /* the frame: an arch-topped outline with a hole, extruded and bevelled */
      const out = archPath(pw, ph, .08, 0); const hole = new T.Path(); archPath(pw, ph, .08, fr, hole);
      /* shapes drawn from y=0, so lift the frame to the floor */
      out.holes.push(hole);
      b.add(extrude(out, th, .006, 16), w, at(wt, { p: [cx, .0, 0], uvo: [0, 0] }));
      /* the fabric inset: a slab a little inside, textured */
      const inset = archPath(pw, ph, .08, fr - .004);
      b.add(extrude(inset, .008, .002, 14), fab, at(ft !== undefined ? { tint: ft } : {}, { p: [cx, 0, 0], uvo: [rnd(), rnd()] }));
      /* a bead along the inside of the frame and a lower rail, so the panel reads as made of parts */
      b.add(rbox(pw - fr * 2 + .01, .03, th + .008, .006, 1), w, at(wt, { p: [cx, .34, 0] }));
      b.add(rbox(pw - fr * 2 + .01, .022, th + .006, .005, 1), w, at(wt, { p: [cx, ph - .3, 0] }));
      /* cap each stile with a small turned finial */
      [-1, 1].forEach(sd => b.add(lathe(fillet([[0, 0], [.012, 0], [.011, .008], [.0185, .02, .006], [.014, .036], [.006, .048], [0, .052]]), 12), w, at(wt, { p: [cx + sd * (pw / 2 - fr / 2), ph - .08 - .03, 0] })));
      /* two little brass feet */
      [-1, 1].forEach(sd => b.add(lathe(fillet([[0, 0], [.015, 0, .002], [.02, .01, .006], [.013, .022], [0, .022]]), 10), 'brass', { p: [cx + sd * (pw / 2 - fr / 2), -.0, 0], tint: 0xdcc088 }));
    };
    const zig = o.zigzag !== false;
    b.push({ p: [0, 0, 0] }); panel(0); b.pop();
    [-1, 1].forEach(sd => {
      b.push({ p: [sd * pw / 2 + (sd * Math.cos(fold) * 0), 0, 0], r: [0, -(zig ? 1 : sd) * fold, 0] });
      panel(sd * (pw / 2 + .0)); b.pop();
    });
    /* hinges on the seams */
    [-1, 1].forEach(sd => { [.3, ph * .5, ph - .3].forEach(y => { b.add(lathe(fillet([[0, -.02], [.005, -.02], [.005, .02], [0, .02]]), 8), 'brass', { p: [sd * pw / 2, y, .0] }); b.add(rbox(.02, .05, .004, .001, 1), 'brass', { p: [sd * pw / 2, y, th / 2 + .002] }); }); });
    return b.build('dressing screen');
  }

  /* ================================================================== 14. rocking chair */
  function rockingChair(o) {
    o = o || {}; const w = wd(o), wt = wtint(o), b = B(), sh = .44, sw = .5, sd = .46, ct = o.cushion !== false;
    const SX = sw / 2 - .035, RZ = .34;
    /* rockers: a plank on edge, curved, with the tips turned up; legs sit on top */
    const rk = k => { const pts = []; for (let i = 0; i <= 10; i++) { const u = -1 + i / 5, z = u * RZ * 1.02; pts.push([0, .04 + .09 * u * u + (Math.abs(u) > .88 ? .012 : 0), z]); } return curve(pts); };
    const rockY = z => .04 + .09 * (z / (RZ * 1.02)) * (z / (RZ * 1.02));
    [-1, 1].forEach(s => { b.add(sweep(rk(), .01, 8, 34, { ry: .018 }), w, at(wt, { p: [s * (sw / 2 + .0 - .005), 0, 0] })); });
    /* four legs: turned, passing into the rockers */
    [[-1, -1], [1, -1], [-1, 1], [1, 1]].forEach(([sx, sz]) => {
      const z = sz * (sz > 0 ? .205 : .2), y0 = rockY(z) + .012, len = sh - y0 - .02;
      b.add(turned(len, .0205, 'spindle'), w, at(wt, { p: [sx * SX, y0, z] }));
    });
    /* stretchers: front, side and back, turned ends */
    b.add(sweep(curve([[-SX, .22, .2], [SX, .22, .2]]), .0125, 8, 4), w, wt); b.add(sweep(curve([[-SX, .27, -.2], [SX, .27, -.2]]), .0125, 8, 4), w, wt);
    [-1, 1].forEach(s => b.add(sweep(curve([[s * SX, .25, -.2], [s * SX, .24, .2]]), .0115, 8, 4), w, wt));
    /* saddle seat: a board dished in the middle, built from a scooped slab and the front roll */
    const seat = new T.Shape(); seat.moveTo(-sw / 2, -sd / 2 + .04); seat.quadraticCurveTo(-sw / 2, -sd / 2, -sw / 2 + .05, -sd / 2); seat.lineTo(sw / 2 - .05, -sd / 2); seat.quadraticCurveTo(sw / 2, -sd / 2, sw / 2, -sd / 2 + .04);
    seat.lineTo(sw / 2 + .0, sd / 2 - .06); seat.quadraticCurveTo(sw / 2, sd / 2, sw / 2 - .1, sd / 2 + .0); seat.lineTo(-sw / 2 + .1, sd / 2); seat.quadraticCurveTo(-sw / 2, sd / 2, -sw / 2, sd / 2 - .06); seat.lineTo(-sw / 2, -sd / 2 + .04);
    const sg = extrude(seat, .036, .008, 10); sg.rotateX(-PI / 2); sg.translate(0, 0, 0);
    b.add(sg, w, at(wt, { p: [0, sh - .018 - .018 + .018 * 0, 0], uvo: [.2, .1] }));
    b.add(ell(.17, .02, .15, 18, 8), w, at(wt, { p: [0, sh - .005, .0], r: [0, 0, 0] })); /* the hollow's rim built up */
    if (ct) b.add(rbox(sw - .08, .05, sd - .08, .02, 3), o.fabric || 'wool', at(o.cushionTint !== undefined ? { tint: o.cushionTint } : { tint: 0x9a6a5a }, { p: [0, sh + .045, .0] }));
    /* the back: two posts bent back, a curved crest rail with a shaped top, a mid rail and seven spindles */
    const rp = [[0, sh, -.2], [0, sh + .22, -.225], [0, sh + .45, -.26], [0, sh + .62, -.295]];
    [-1, 1].forEach(s => { const c = curve(rp.map(p => [s * (SX - .005), p[1], p[2]])); b.add(sweep(c, t => .0215 - .004 * t, 10, 14), w, wt); b.add(ell(.017, .017, .017, 10, 8), w, at(wt, { p: [s * (SX - .005), sh + .645, -.3] })); });
    const crest = [[-SX + .005, sh + .6, -.285], [-.16, sh + .636, -.296], [0, sh + .66, -.3], [.16, sh + .636, -.296], [SX - .005, sh + .6, -.285]];
    b.add(sweep(curve(crest), .012, 10, 22, { ry: .04 }), w, wt);
    b.add(sweep(curve([[-SX + .005, sh + .52, -.259], [0, sh + .54, -.268], [SX - .005, sh + .52, -.259]]), .01, 8, 10, { ry: .018 }), w, wt);
    for (let i = 0; i < 7; i++) { const x = -SX + .05 + i * (2 * SX - .1) / 6, u = (i - 3) / 3; b.add(lathe(fillet([[0, 0], [.0085, 0], [.0105, .04], [.009, .1], [.0098, .17], [.0075, .22], [0, .22]]), 8), w, at(wt, { p: [x, sh + .22 + Math.abs(u) * -.0, -.215 - .0 + 0], r: [-.2, 0, 0] })); }
    /* arms: bent, flat-topped, on turned posts */
    [-1, 1].forEach(s => {
      const x = s * (SX + .002);
      b.add(sweep(curve([[x, sh + .22, -.2], [x, sh + .24, -.1], [x, sh + .245, .05], [x, sh + .24, .19]]), .0155, 10, 14, { ry: .02 }), w, wt);
      b.add(sweep(curve([[x, sh + .2, -.2], [x, sh + .22, -.2]]), .02, 8, 2), w, wt);
      b.add(lathe(fillet([[0, 0], [.013, 0], [.0105, .06], [.016, .1, .006], [.0105, .14], [.012, .2], [0, .205]]), 10), w, at(wt, { p: [x, sh, .19] }));
      b.add(ell(.022, .016, .033, 10, 6), w, at(wt, { p: [x, sh + .24 + .01, .2] }));
    });
    return b.build('rocking chair');
  }

  /* ================================================================== 15. hanging wall shelf */
  function wallShelf(o) {
    o = o || {}; const W = o.w || .8, D = .17, H = o.h || .62, w = wd(o), wt = wtint(o), b = B();
    /* back board with a scalloped crest and a pair of hanging holes */
    const bs = new T.Shape(); bs.moveTo(-W / 2, 0); bs.lineTo(W / 2, 0); bs.lineTo(W / 2, H - .06); bs.quadraticCurveTo(W / 2 - .03, H + .0, W / 2 - .11, H - .035); bs.quadraticCurveTo(W / 4, H - .1, .1, H - .04);
    bs.quadraticCurveTo(.03, H + .02, 0, H + .04); bs.quadraticCurveTo(-.03, H + .02, -.1, H - .04); bs.quadraticCurveTo(-W / 4, H - .1, -W / 2 + .11, H - .035); bs.quadraticCurveTo(-W / 2 + .03, H, -W / 2, H - .06); bs.lineTo(-W / 2, 0);
    const hl = new T.Path(); hl.absarc(0, H - .08, .014, 0, TAU, true); bs.holes.push(hl);
    b.add(extrude(bs, .018, .004, 14), w, at(wt, { p: [0, .0, .009] }));
    /* two shelves with a moulded front and a plate groove */
    [.12, .38].forEach((y, i) => {
      b.add(rbox(W + .04, .024, D, .008, 2), w, at(wt, { p: [0, y, D / 2], uvo: [i, 0] }));
      b.add(rbox(W + .045, .012, D + .012, .005, 1), w, at(wt, { p: [0, y - .002, D / 2 + .006] }));
      b.add(rbox(W - .04, .006, .01, .002, 1), w, at(wt, { p: [0, y + .015, D - .02] }));
      b.add(rbox(W - .06, .008, .016, .002, 1), w, at(wt, { p: [0, y + .0155, .04], tint: 0x6a5a48 }));
      /* a lip rail on the upper shelf */
      if (i === 1) { b.add(rbox(.006, .04, D - .03, .002, 1), w, at(wt, { p: [-W / 2 - .011, y + .03, D / 2 - .005] })); b.add(rbox(.006, .04, D - .03, .002, 1), w, at(wt, { p: [W / 2 + .011, y + .03, D / 2 - .005] })); }
    });
    /* scroll brackets under each shelf, extruded and pierced */
    [-1, 1].forEach(s => [.12, .38].forEach((y, i) => {
      const br = new T.Shape(); br.moveTo(0, 0); br.lineTo(0, -.12); br.quadraticCurveTo(.015, -.04, D - .03, -.015); br.lineTo(D - .02, 0); br.lineTo(0, 0);
      const bh = new T.Path(); bh.absarc(.04, -.042, .014, 0, TAU, true); br.holes.push(bh);
      const g = extrude(br, .016, .003, 10);
      b.add(g, w, at(wt, { p: [s * (W / 2 - .06), y - .012, 0 + .0], r: [0, PI / 2, 0], uvo: [0, 0] }));
    }));
    /* a small brass hook rail under the lower shelf: three hooks */
    b.add(rbox(W * .6, .028, .014, .004, 1), w, at(wt, { p: [0, .12 - .152 + .01, .017] }));
    for (let i = -1; i <= 1; i++) {
      const x = i * W * .2, y = .12 - .152 + .01;
      b.add(lathe(fillet([[0, 0], [.011, 0, .002], [.01, .004], [0, .005]]), 10), 'brass', { p: [x, y, .024], r: [PI / 2, 0, 0] });
      b.add(sweep(curve([[x, y, .028], [x, y - .002, .05], [x, y + .014, .064], [x, y + .036, .058]]), .0045, 6, 12), 'brass');
    }
    return b.build('wall shelf');
  }

  const names = ['stool', 'threeLegStool', 'bench', 'chest', 'trunk', 'dresser', 'nightstand', 'sideTable', 'ladder', 'barCart', 'hatStand', 'coatTree', 'screen', 'rockingChair', 'wallShelf'];
  return { stool, threeLegStool, bench, chest, trunk, dresser, nightstand, sideTable, ladder, barCart, hatStand, coatTree, screen, rockingChair, wallShelf, names };
}
})();
