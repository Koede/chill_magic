/* Closet pack: fourteen pieces for Wrenhaven's walk-in closet (the bedroom wardrobe is becoming a small walk-in).
 *
 * Classic script. Load it after prop-kit.js (it uses window.Props). Adds window.PropsCloset.
 *   const P = Props.create(THREE, { textureBase: '../../assets/textures/' });
 *   const C = PropsCloset.install(P);                    // once per P
 *   const rail = C.hangingRail({ w: 1.3 });              // THREE.Group, origin on the floor, y up, metres
 *
 * Pieces (C.names lists them): hangingRail (with hangers, a robe, a dress, a tunic), shoeRack (three tiers, six pairs),
 * closetBench, fullLengthMirror, hatBoxes (three stacked), trunk, shelvesWithFolds, dressForm, laundryBasket,
 * beltScarfRack, drawerUnit, smallLamp, stepStool, ladderHatch (attic hatch with its door open and a fold-down ladder).
 *
 * Built the same way as the prop kit: rounded boxes, lathes, swept tubes and extruded profiles, placed with the Builder and
 * merged per material; cloth and wood use the kit's photo sets with full PBR. Forward is +z. Nothing here touches a room page.
 * Cloth pieces are two-shell sheets so both faces show without a double-sided material.
 * The pack does not repeat the clothing pack (PR 39): no boots, hats, coats, satchels or cloaks; its belt and scarf
 * rack holds plain straps and panels, and its shelves hold simple stacks of folds.
 */
(function () {
'use strict';
const PI = Math.PI, TAU = Math.PI * 2;
let _s = 6151;
const rnd = () => { _s = (_s * 1664525 + 1013904223) >>> 0; return _s / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd();
const lerp = (a, b, t) => a + (b - a) * t;

window.PropsCloset = { install, names: [] };

function install(P) {
  const T = P.T, G = P.geo, B = () => new P.Builder();
  const { lathe, fillet, rbox, sweep, ellipsoid, extrude, curve } = G;
  const RAIL = 1.8;                                   // height of the hanging rail above the floor
  P.addMaterial('closetMirror', { color: 0xdfe8ec, rough: .04, metal: .3 });

  /* ---------------------------------------------------------------- shared cloth and hanger helpers */
  /* a cloth sheet hanging from its top edge (y = 0), W(v) wide, L long, bulging by depth and gathered by fold. Two shells. */
  function hangSheet(b, o, mat, tint) {
    const nu = o.nu || 16, nv = o.nv || 22;
    const f = (u, v) => [(u - .5) * o.W(v), -v * o.L, o.depth * Math.sin(PI * u) * (1 - .25 * v) + o.fold * Math.sin(u * TAU * o.folds) * (.25 + .75 * v)];
    [false, true].forEach(flip => {
      const pos = [], uv = [], idx = [];
      for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) { const p = f(i / nu, j / nv); pos.push(p[0], p[1], p[2]); uv.push(p[0], -p[1]); }
      for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) {
        const a = j * (nu + 1) + i, b1 = a + 1, c = a + nu + 1, d = c + 1;
        if (flip) idx.push(a, b1, c, c, b1, d); else idx.push(a, c, b1, b1, c, d);
      }
      const g = new T.BufferGeometry();
      g.setAttribute('position', new T.Float32BufferAttribute(pos, 3));
      g.setAttribute('uv', new T.Float32BufferAttribute(uv, 2));
      g.setIndex(idx); g.computeVertexNormals();
      b.add(g, mat, { tint, p: o.p });
    });
  }
  /* a wooden hanger on the rail at x. The hook top sits on the rail; returns the height of the garment top. */
  function hanger(b, x) {
    const y = RAIL - .106;
    b.add(sweep(curve([[-.2, -.05, 0], [0, .03, 0], [.2, -.05, 0]]), .006, 8, 24), 'walnut', { p: [x, y, 0] });
    b.add(sweep(curve([[0, .03, 0], [0, .06, 0], [.02, .088, 0], [0, .106, 0]]), .004, 8, 16), 'iron', { p: [x, y, 0] });
    return y - .02;
  }

  /* ---------------------------------------------------------------- 1 hanging rail */
  function hangingRail(o) {
    o = o || {}; const w = o.w || 1.3, b = B(), wood = o.wood || 'walnut';
    [-1, 1].forEach(sd => {
      const x = sd * (w / 2 + .03);
      b.add(rbox(.05, RAIL + .02, .05, .014, 2), wood, { p: [x, (RAIL + .02) / 2, 0] });
      b.add(rbox(.22, .025, .2, .01, 2), wood, { p: [x, .0125, 0] });
    });
    const L = w / 2 + .03;
    b.add(lathe([[0, -L], [.017, -L], [.017, L], [0, L]], 16), 'brass', { p: [0, RAIL, 0], r: [0, 0, PI / 2] });

    const top1 = hanger(b, -.42);                      // a robe, velvet, full length
    hangSheet(b, { W: v => lerp(.4, .56, Math.pow(v, 1.1)), L: 1.12, depth: .05, fold: .012, folds: 9, p: [-.42, top1, 0] }, 'velvet', o.robeTint !== undefined ? o.robeTint : 0x3a4a6a);
    const top2 = hanger(b, 0);                         // a dress, damask, fitted at the waist then flared
    hangSheet(b, { W: v => v < .4 ? lerp(.34, .27, v / .4) : lerp(.27, .52, Math.pow((v - .4) / .6, 1.3)), L: .9, depth: .03, fold: .01, folds: 7, p: [0, top2, 0] }, 'damask', o.dressTint !== undefined ? o.dressTint : 0x7a2e3a);
    const top3 = hanger(b, .42);                       // a linen tunic with two short sleeves
    hangSheet(b, { W: v => lerp(.42, .4, v), L: .62, depth: .02, fold: .008, folds: 6, p: [.42, top3, 0] }, 'linen', 0xd8c8a0);
    [-1, 1].forEach(sd => b.add(sweep(curve([[sd * .2, -.02, 0], [sd * .25, -.14, .01], [sd * .27, -.3, .02], [sd * .28, -.42, .03]]), t => .046 - .012 * t, 10, 14),
      'linen', { tint: 0xd8c8a0, p: [.42, top3, 0] }));
    return b.build('hanging rail with garments');
  }

  /* ---------------------------------------------------------------- 2 shoe rack */
  function shoe(b, x, y, z, yaw, tint) {
    b.push({ p: [x, y, z], r: [0, yaw, 0] });
    b.add(rbox(.095, .022, .25, .01, 2), 'black', { p: [0, .011, 0] });            // sole
    b.add(ellipsoid(.042, .05, .11, 16, 10), 'leather', { p: [0, .045, 0], tint }); // upper
    b.add(rbox(.03, .04, .05, .01, 1), 'black', { p: [0, .02, -.1] });              // heel
    b.pop();
  }
  function shoeRack(o) {
    o = o || {}; const w = o.w || .9, d = .32, h = .84, wood = o.wood || 'pine', b = B();
    const shelves = [.03, .31, .59], cols = [0x4a2c1a, 0x1e1a18, 0x7a4a2a, 0x2c3a4a, 0x5a3a2a, 0x2a2a2e];
    [-1, 1].forEach(sd => b.add(rbox(.024, h, d, .008, 2), wood, { p: [sd * (w / 2 - .012), h / 2, 0] }));
    b.add(rbox(w, h, .012, .004, 1), wood, { p: [0, h / 2, -d / 2 + .006] });
    shelves.forEach(y => b.add(rbox(w, .024, d, .006, 2), wood, { p: [0, y, 0] }));
    let k = 0;
    shelves.forEach(y => [-.22, .22].forEach(xc => [-.055, .055].forEach(dx => {
      shoe(b, xc + dx, y + .012, rr(-.02, .02), rr(-.12, .12), cols[k++ % cols.length]);
    })));
    return b.build('shoe rack');
  }

  /* ---------------------------------------------------------------- 3 closet bench */
  function closetBench(o) {
    o = o || {}; const w = o.w || 1.1, d = .42, h = .46, wood = o.wood || 'walnut', b = B();
    const tint = o.tint !== undefined ? o.tint : 0x5a6a4a;
    [[-1, -1], [1, -1], [-1, 1], [1, 1]].forEach(([sx, sz]) => b.add(lathe(fillet([[0, 0], [.03, 0, .004], [.027, .03], [.017, .1], [.024, .16], [.017, .24], [.023, .33], [.031, .39, .01], [.026, .42], [0, .43]]), 12),
      wood, { p: [sx * (w / 2 - .05), 0, sz * (d / 2 - .05)] }));
    b.add(rbox(w, .03, d, .008, 2), wood, { p: [0, h - .015, 0] });
    [-1, 1].forEach(sz => b.add(rbox(w - .12, .07, .02, .006, 1), wood, { p: [0, h - .065, sz * (d / 2 - .05)] }));
    b.add(rbox(w - .04, .09, d - .04, .04, 4), 'velvet', { tint, p: [0, h + .045, 0] });
    [-.3, 0, .3].forEach(x => [-.1, .1].forEach(z => b.add(ellipsoid(.008, .008, .008, 6, 4), 'brass', { p: [x, h + .09, z] })));
    return b.build('closet bench');
  }

  /* ---------------------------------------------------------------- 4 full-length mirror */
  function fullLengthMirror(o) {
    o = o || {}; const w = o.w || .62, top = o.h || 1.96, bot = .1, fw = .05, wood = o.wood || 'walnut', b = B();
    const outer = new T.Shape();
    outer.moveTo(-w / 2, bot); outer.lineTo(w / 2, bot); outer.lineTo(w / 2, top); outer.lineTo(-w / 2, top); outer.closePath();
    const hole = new T.Path(), iw = w / 2 - fw;
    hole.moveTo(-iw, bot + fw); hole.lineTo(iw, bot + fw); hole.lineTo(iw, top - fw); hole.lineTo(-iw, top - fw); hole.closePath();
    outer.holes.push(hole);
    b.add(extrude(outer, .05, .008, 1), wood, { p: [0, 0, 0] });
    b.add(rbox(iw * 2, top - bot - 2 * fw, .012, .004, 1), 'closetMirror', { p: [0, (top + bot) / 2, 0] });
    [-1, 1].forEach(sd => b.add(rbox(.05, bot, .26, .014, 2), wood, { p: [sd * (w / 2 - .06), bot / 2, 0] }));
    return b.build('full-length mirror');
  }

  /* ---------------------------------------------------------------- 5 hat boxes, stacked */
  function hatBoxes(o) {
    o = o || {}; const b = B(), tints = o.tints || [0x8a3a3a, 0x3d5a6e, 0xc9b48a], mats = ['damask', 'velvet', 'linen'];
    const specs = [[.22, .24], [.18, .2], [.14, .18]];
    let y = 0;
    specs.forEach(([r, h], i) => {
      const rl = r + .004, tint = tints[i], mat = mats[i];
      b.add(lathe([[0, 0], [r, 0], [r, h], [0, h]], 32), mat, { tint, p: [0, y, 0] });
      b.add(lathe([[0, h], [rl * .96, h], [rl, h + .012], [rl, h + .034], [rl * .94, h + .044], [0, h + .044]], 32), mat, { tint, p: [0, y, 0] });
      b.add(lathe([[r + .001, h * .5], [r + .003, h * .5], [r + .003, h * .5 + .024], [r + .001, h * .5 + .024]], 32), 'black', { p: [0, y, 0] });
      y += h + .044;
    });
    return b.build('hat boxes');
  }

  /* ---------------------------------------------------------------- 6 trunk with a barrel lid */
  function trunk(o) {
    o = o || {}; const w = o.w || .8, d = .44, h = .34, R = d / 2 - .005, b = B();
    const leather = o.leather || 'leather', tint = o.tint !== undefined ? o.tint : 0x6a3a22;
    b.add(rbox(w, h, d, .03, 3), leather, { tint, p: [0, h / 2, 0] });
    const arch = new T.Shape(); arch.moveTo(R, 0);
    for (let i = 1; i <= 24; i++) { const a = i / 24 * PI; arch.lineTo(R * Math.cos(a), R * Math.sin(a)); }
    arch.closePath();
    b.add(extrude(arch, w, .008, 24), leather, { tint, p: [0, h, 0], r: [0, PI / 2, 0] });
    [-1, 1].forEach(sx => [-1, 1].forEach(sz => b.add(rbox(.035, h + .01, .035, .01, 1), 'brass', { p: [sx * (w / 2 + .002), h / 2, sz * (d / 2 + .002)] })));
    b.add(rbox(.1, .08, .01, .005, 1), 'brass', { p: [0, h * .6, d / 2 + .004] });
    return b.build('trunk');
  }

  /* ---------------------------------------------------------------- 7 open shelves with folded clothes */
  function shelvesWithFolds(o) {
    o = o || {}; const w = o.w || .9, d = .36, h = 1.6, wood = o.wood || 'pine', b = B();
    const shelves = [.012, .43, .85, 1.27], mats = ['wool', 'linen', 'velvet', 'boucle'], tints = [0x7a8a9a, 0x9a4a3a, 0xe8dcc4, 0x4a5a3a, 0x5a3a6a, 0xc8a04a];
    [-1, 1].forEach(sd => b.add(rbox(.024, h, d, .008, 2), wood, { p: [sd * (w / 2 - .012), h / 2, 0] }));
    b.add(rbox(w, h, .012, .004, 1), wood, { p: [0, h / 2, -d / 2 + .006] });
    shelves.forEach(y => b.add(rbox(w - .02, .024, d, .006, 2), wood, { p: [0, y, 0] }));
    b.add(rbox(w, .024, d, .006, 2), wood, { p: [0, h - .012, 0] });
    shelves.forEach(y => [-.2, .18].forEach(sx => {
      let top = y + .012; const n = 2 + Math.floor(rnd() * 2);
      for (let k = 0; k < n; k++) {
        const fw = rr(.26, .34), fh = rr(.035, .06), fd = rr(.26, .3);
        b.push({ p: [sx + rr(-.02, .02), top + fh / 2, 0], r: [0, rr(-.06, .06), 0] });
        b.add(rbox(fw, fh, fd, fh * .45, 2), mats[Math.floor(rnd() * mats.length)], { tint: tints[Math.floor(rnd() * tints.length)] });
        b.pop();
        top += fh;
      }
    }));
    return b.build('shelves with folded clothes');
  }

  /* ---------------------------------------------------------------- 8 dress form */
  function dressForm(o) {
    o = o || {}; const b = B(), tint = o.tint !== undefined ? o.tint : 0xefe6d2;
    const torso = fillet([[0, .8], [.12, .8, .03], [.14, .84], [.13, .95, .02], [.155, 1.05, .02], [.15, 1.15], [.19, 1.3, .03], [.17, 1.36, .02], [.09, 1.44, .02], [.05, 1.5], [0, 1.52]], 6);
    b.add(lathe(torso, 32), 'linen', { tint, p: [0, 0, 0], s: [1.12, 1, .8] });
    b.add(lathe(fillet([[0, 0], [.22, 0, .02], [.22, .03], [.2, .05], [0, .05]]), 36), 'walnut', { p: [0, 0, 0] });
    b.add(lathe([[0, .05], [.018, .05], [.016, .4], [.022, .42], [.016, .78], [.02, .8], [0, .8]], 14), 'iron', { p: [0, 0, 0] });
    return b.build('dress form');
  }

  /* ---------------------------------------------------------------- 9 laundry basket with linen */
  function laundryBasket(o) {
    o = o || {}; const b = B(), wicker = o.wicker || 'pine', tint = o.tint !== undefined ? o.tint : 0xb08a58, H = .44;
    b.add(lathe(fillet([[0, 0], [.18, 0], [.2, .02], [.245, H - .02], [.255, H]], 4), 32), wicker, { tint });
    b.add(lathe([[.25, H], [.235, H - .02], [.19, .02], [0, .01]], 32), wicker, { tint });
    const ring = []; for (let k = 0; k < 24; k++) { const a = k / 24 * TAU; ring.push([.252 * Math.cos(a), H, .252 * Math.sin(a)]); }
    b.add(sweep(curve(ring, true), .012, 8, 48), wicker, { tint });
    b.add(sweep(curve([[-.2, H - .02, 0], [-.19, H + .12, 0], [0, H + .2, 0], [.19, H + .12, 0], [.2, H - .02, 0]]), .011, 8, 30), wicker, { tint });
    b.add(ellipsoid(.16, .05, .12, 16, 10), 'linen', { tint: 0xe8e0d0, p: [.03, .22, 0] });
    b.add(ellipsoid(.13, .04, .1, 14, 8), 'linen', { tint: 0xc8b8d8, p: [-.05, .27, .04] });
    return b.build('laundry basket');
  }

  /* ---------------------------------------------------------------- 10 belt and scarf rack */
  function beltScarfRack(o) {
    o = o || {}; const b = B(), wood = o.wood || 'walnut', H = 1.5;
    b.add(lathe([[0, 0], [.18, 0], [.18, .03], [0, .03]], 36), wood, { p: [0, 0, 0] });
    b.add(rbox(.035, H, .035, .01, 2), wood, { p: [0, H / 2, 0] });
    b.add(rbox(.56, .03, .04, .01, 2), wood, { p: [0, H - .03, 0] });
    [-.2, -.067, .067, .2].forEach(x => b.add(rbox(.025, .025, .1, .008, 1), wood, { p: [x, H - .07, .05] }));
    [-.2, .2].forEach(x => b.add(rbox(.036, .5, .008, .003, 1), 'leather', { tint: 0x6a3a22, p: [x, H - .335, .1] }));
    [-.2, .2].forEach(x => b.add(ellipsoid(.02, .02, .005, 10, 6), 'brass', { p: [x, H - .5, .1] }));
    [-.067, .067].forEach(x => b.add(rbox(.14, .7, .012, .004, 1), 'wool', { tint: x < 0 ? 0xa04040 : 0x3a6a7a, p: [x, H - .1 - .35, .1] }));
    return b.build('belt and scarf rack');
  }

  /* ---------------------------------------------------------------- 11 drawer unit */
  function drawerUnit(o) {
    o = o || {}; const w = o.w || .8, d = .42, h = .9, feet = .08, wood = o.wood || 'walnut', b = B();
    const bodyBot = feet, bodyTop = h - .03, bodyH = bodyTop - bodyBot, rowH = bodyH / 4;
    [-1, 1].forEach(sd => b.add(rbox(.02, bodyH, d, .006, 1), wood, { p: [sd * (w / 2 - .01), bodyBot + bodyH / 2, 0] }));
    b.add(rbox(w, bodyH, .012, .004, 1), wood, { p: [0, bodyBot + bodyH / 2, -d / 2 + .006] });
    b.add(rbox(w, .02, d, .006, 1), wood, { p: [0, bodyBot + .01, 0] });
    b.add(rbox(w + .03, .03, d + .03, .01, 2), wood, { p: [0, h - .015, 0] });
    [-1, 1].forEach(sx => [-1, 1].forEach(sz => b.add(rbox(.05, feet, .05, .01, 1), wood, { p: [sx * (w / 2 - .06), feet / 2, sz * (d / 2 - .06)] })));
    for (let i = 0; i < 4; i++) {
      const y = bodyBot + rowH * (i + .5);
      b.add(rbox(w - .03, rowH - .015, .025, .008, 2), wood, { p: [0, y, d / 2 - .0125] });
      b.push({ p: [0, y, d / 2 + .012] });
      b.add(sweep(curve([[-.035, -.003, 0], [-.03, .012, .018], [.03, .012, .018], [.035, -.003, 0]]), .004, 6, 16), 'brass');
      b.pop();
    }
    return b.build('drawer unit');
  }

  /* ---------------------------------------------------------------- 12 small lamp */
  function smallLamp(o) {
    o = o || {}; const b = B(), shade = o.shade !== undefined ? o.shade : 0xf0e2c4;
    b.add(lathe(fillet([[0, 0], [.1, 0, .012], [.11, .02], [.07, .05, .01], [0, .05]], 4), 32), 'brass', { p: [0, 0, 0] });
    b.add(lathe(fillet([[0, .04], [.03, .04], [.02, .1], [.035, .16, .01], [.016, .26], [.03, .3, .01], [.014, .36], [.018, .4], [0, .42]], 4), 16), 'brass', { p: [0, 0, 0] });
    b.add(lathe([[.17, .44], [.075, .6]], 32), 'linen', { tint: shade, p: [0, 0, 0] });
    b.add(ellipsoid(.035, .04, .035, 12, 8), { color: 0xffe9b0, rough: .4, emissive: 0x9a6a20 }, { p: [0, .41, 0] });
    return b.build('small lamp');
  }

  /* ---------------------------------------------------------------- 13 step stool */
  function stepStool(o) {
    o = o || {}; const b = B(), wood = o.wood || 'pine';
    const side = [[-.22, 0], [.2, 0], [.2, .22], [-.02, .22], [-.02, .44], [-.22, .44]];   // (z, y) profile of one side
    const shape = new T.Shape();
    side.forEach(([z, y], i) => i ? shape.lineTo(-z, y) : shape.moveTo(-z, y));
    shape.closePath();
    const sideGeo = extrude(shape, .025, .004, 1);
    [-.21, .21].forEach(x => b.add(sideGeo, wood, { p: [x, 0, 0], r: [0, PI / 2, 0] }));
    b.add(rbox(.44, .03, .22, .008, 2), wood, { p: [0, .235, .09] });
    b.add(rbox(.44, .03, .2, .008, 2), wood, { p: [0, .455, -.12] });
    return b.build('step stool');
  }

  /* ---------------------------------------------------------------- 14 ladder-hatch frame */
  function ladderHatch(o) {
    o = o || {}; const b = B(), wood = o.wood || 'pine', H = o.h || 2.3, open = .8, t = .05;
    b.add(rbox(t, .04, open + 2 * t, .01, 1), wood, { p: [-(open / 2 + t / 2), H, 0] });
    b.add(rbox(t, .04, open + 2 * t, .01, 1), wood, { p: [open / 2 + t / 2, H, 0] });
    b.add(rbox(open, .04, t, .01, 1), wood, { p: [0, H, -(open / 2 + t / 2)] });
    b.add(rbox(open, .04, t, .01, 1), wood, { p: [0, H, open / 2 + t / 2] });
    b.push({ p: [0, H, -open / 2], r: [-1.25, 0, 0] });           // the trapdoor, hinged at the back, propped open into the attic
    b.add(rbox(open, .03, open, .008, 2), 'darkwood', { p: [0, 0, open / 2] });
    b.pop();
    const top = [H, .45], bot = [0, 1.25], dy = top[0] - bot[0], dz = bot[1] - top[1], L = Math.hypot(dy, dz);
    const phi = -Math.atan2(dz, dy);                              // tilt of the ladder plane about x
    [-.3, .3].forEach(x => b.add(rbox(.036, L, .03, .008, 1), wood, { p: [x, (top[0] + bot[0]) / 2, (top[1] + bot[1]) / 2], r: [phi, 0, 0] }));
    for (let i = 1; i <= 7; i++) {
      const u = i / 8;
      b.add(rbox(.66, .03, .03, .006, 1), wood, { p: [0, H * (1 - u), lerp(top[1], bot[1], u)], r: [phi, 0, 0] });
    }
    return b.build('ladder hatch');
  }

  return {
    hangingRail, shoeRack, closetBench, fullLengthMirror, hatBoxes, trunk, shelvesWithFolds,
    dressForm, laundryBasket, beltScarfRack, drawerUnit, smallLamp, stepStool, ladderHatch,
    names: ['hangingRail', 'shoeRack', 'closetBench', 'fullLengthMirror', 'hatBoxes', 'trunk', 'shelvesWithFolds',
      'dressForm', 'laundryBasket', 'beltScarfRack', 'drawerUnit', 'smallLamp', 'stepStool', 'ladderHatch']
  };
}
})();
