/* Kitchen and tea ware pack: fifteen more meshes for the kitchen, pantry, tea table and dining hall.
 *
 * Classic script, loads after web/shared/prop-kit.js (adds window.KitchenPack). Same builder API as the kit:
 *   const P = Props.create(THREE, { textureBase: '../../assets/textures/' });
 *   KitchenPack.install(P);                 // adds P.pan, P.pot, ... to this instance
 *   const pan = P.pan({ size: 1 });         // THREE.Group, origin on the floor, y up, metres
 *
 * Built from the kit's own primitives (lathe, fillet, sweep, rbox, ellipsoid) so the same rules hold: real profiles,
 * UVs in metres, parts merged per material, full PBR from the kit's material names. Where the kit has no name for a
 * surface, the part takes an inline spec ({ color, rough, metal }). Nothing here touches a room page.
 *
 * Props: pan, pot, ladleRail, breadBoard, teaTins, spiceJars, wickerBasket, bottleRack, mortarPestle, rollingPin,
 *        teaStrainer, teaCosy, sugarBowl, cakeStand, garlicOnionString.
 */
(function () {
'use strict';

const NAMES = [
  'pan', 'pot', 'ladleRail', 'breadBoard', 'teaTins', 'spiceJars', 'wickerBasket', 'bottleRack',
  'mortarPestle', 'rollingPin', 'teaStrainer', 'teaCosy', 'sugarBowl', 'cakeStand', 'garlicOnionString'
];

function install(P) {
  if (!P || !P.geo || !P.Builder) throw new Error('KitchenPack.install needs a Props instance from prop-kit.js');
  const { lathe, fillet, rbox, sweep, ellipsoid, curve } = P.geo;
  const B = () => new P.Builder();

  /* ---- copper frying pan: shallow flared bowl, rolled rim, iron neck and a walnut grip ---- */
  P.pan = function (o) {
    o = o || {}; const k = o.size || 1, b = B(), R = .14 * k, H = .05 * k, t = .0035 * k;
    b.add(lathe(fillet([
      [0, .006 * k], [R * .55, 0, .006 * k], [R * .94, .004 * k, .03 * k], [R, H * .7, .004 * k],
      [R + .002 * k, H, .002 * k], [R - t, H * .97, .002 * k], [R - t * 1.5, .014 * k, .03 * k], [0, .01 * k]
    ], 4), 40), 'copper');
    b.add(sweep(curve([[R * .98, H * .8, 0], [R * 1.5, H * .78, 0], [R * 2.1, H * .74, 0]]), .0085 * k, 10, 16), 'iron');
    b.add(sweep(curve([[R * 2.0, H * .75, 0], [R * 2.5, H * .72, 0], [R * 3.0, H * .72, 0]]), t2 => (.0145 - .0015 * t2) * k, 12, 12), 'walnut');
    return b.build('pan');
  };

  /* ---- copper stock pot: rolled rim, domed lid with a walnut knob, two iron loop handles ---- */
  P.pot = function (o) {
    o = o || {}; const k = o.size || 1, b = B(), R = .12 * k, H = .2 * k;
    b.add(lathe(fillet([
      [0, .01 * k], [R * .86, 0, .008 * k], [R, .02 * k, .02 * k], [R, H * .85], [R * 1.02, H, .004 * k],
      [R * .97, H * .995], [R * .95, .03 * k, .02 * k], [0, .024 * k]
    ], 4), 40), 'copper');
    b.add(lathe(fillet([
      [R * 1.02, H], [R * 1.05, H * 1.03, .01 * k], [R * .9, H * 1.12, .02 * k], [R * .45, H * 1.19, .03 * k], [0, H * 1.21]
    ], 4), 40), 'copper');
    b.add(ellipsoid(.024 * k, .02 * k, .024 * k, 18, 12), 'walnut', { p: [0, H * 1.21 + .02 * k, 0] });
    [1, -1].forEach(s => b.add(sweep(curve([
      [s * R * .98, H * .82, 0], [s * R * 1.25, H * .9, 0], [s * R * 1.32, H * .72, 0], [s * R * 1.12, H * .6, 0], [s * R * .98, H * .66, 0]
    ]), .0075 * k, 8, 22), 'iron'));
    return b.build('pot');
  };

  /* ---- ladle, wooden spoon and slotted spoon hanging from a standing iron rail ---- */
  P.ladleRail = function (o) {
    o = o || {}; const k = o.size || 1, b = B(), h = o.h || 1.4, L = o.length || .6, rr = .0065 * k;
    [-L / 2, L / 2].forEach(x => b.add(sweep(curve([[x, 0, 0], [x, h * .5, 0], [x, h, 0]]), .011 * k, 10, 10), 'iron'));
    b.add(sweep(curve([[-L / 2 - .03, h, 0], [0, h, 0], [L / 2 + .03, h, 0]]), rr, 10, 12), 'iron');
    const hang = (x, len, head) => {
      b.push({ p: [x, h, 0] });
      b.add(sweep(curve([[0, 0, 0], [0, -len * .5, 0], [0, -len, 0]]), .008 * k, 8, 10), 'walnut');
      head(-len); b.pop();
    };
    hang(-L * .33, .3 * k, y => b.add(ellipsoid(.05 * k, .034 * k, .05 * k, 20, 12), 'copper', { p: [0, y - .03 * k, 0] }));   // ladle
    hang(0, .34 * k, y => b.add(ellipsoid(.03 * k, .05 * k, .009 * k, 16, 10), 'walnut', { p: [0, y - .05 * k, 0] }));      // wooden spoon
    hang(L * .33, .3 * k, y => b.add(ellipsoid(.04 * k, .045 * k, .007 * k, 16, 10), 'iron', { p: [0, y - .05 * k, 0] }));   // slotted spoon
    return b.build('ladle rail');
  };

  /* ---- oak bread board with a round loaf and a scored top ---- */
  P.breadBoard = function (o) {
    o = o || {}; const k = o.size || 1, b = B(), W = .42 * k, D = .26 * k, T = .025 * k;
    b.add(rbox(W, T, D, .008 * k), 'oak', { p: [0, T / 2, 0] });
    const LX = .17 * k, LY = .085 * k, LZ = .1 * k, cy = T + LY * .92, crust = { color: 0xb07838, rough: .9 };
    b.add(ellipsoid(LX, LY, LZ, 28, 18), crust, { p: [0, cy, 0] });
    b.add(sweep(curve([[-LX * .5, cy + LY * .85, -LZ * .35], [0, cy + LY * .99, 0], [LX * .5, cy + LY * .85, LZ * .35]]), .0035 * k, 6, 14),
      { color: 0xd6a060, rough: .9 });
    return b.build('bread board');
  };

  /* ---- three painted tea tins of different sizes, each with a cream label band ---- */
  P.teaTins = function (o) {
    o = o || {}; const k = o.size || 1, b = B();
    const tin = (x, R, H, paint) => {
      b.add(lathe(fillet([
        [0, 0], [R * .94, 0, .004 * k], [R, .006 * k, .004 * k], [R, H - .006 * k, .004 * k], [R * .97, H, .003 * k], [0, H]
      ], 3), 30), { color: paint, rough: .45, metal: .2 }, { p: [x, 0, 0] });
      b.add(lathe([[R * 1.005, H * .3], [R * 1.03, H * .3], [R * 1.03, H * .7], [R * 1.005, H * .7]], 30),
        { color: 0xe9dcc0, rough: .7 }, { p: [x, 0, 0] });
    };
    tin(-.12 * k, .05 * k, .12 * k, 0x3e5a48);
    tin(0, .045 * k, .09 * k, 0x8a2f2a);
    tin(.12 * k, .055 * k, .16 * k, 0x2e3f5c);
    return b.build('tea tins');
  };

  /* ---- four spice jars with glass shells, coloured contents and walnut lids ---- */
  P.spiceJars = function (o) {
    o = o || {}; const k = o.size || 1, b = B(), R = .04 * k, H = .11 * k;
    const glass = { color: 0xdfe8e6, rough: .04, metal: .05, opacity: .28, noShadow: true };
    const spices = [0x7a4a22, 0xa8321e, 0xb8924e, 0x1d1814];
    spices.forEach((c, i) => {
      const x = (i - 1.5) * R * 2.4;
      b.add(lathe(fillet([[0, 0], [R * .9, 0, .004 * k], [R, .012 * k, .005 * k], [R, H * .92], [R * .9, H * .98], [0, H * .98]], 3), 24), glass, { p: [x, 0, 0] });
      b.add(lathe([[0, .004 * k], [R * .84, .004 * k], [R * .84, H * .75], [0, H * .75]], 22), { color: c, rough: .9 }, { p: [x, 0, 0] });
      b.add(lathe(fillet([[0, H * .9], [R * 1.05, H * .9, .002 * k], [R * 1.05, H * 1.02, .004 * k], [0, H * 1.02]], 3), 22), 'walnut', { p: [x, 0, 0] });
    });
    return b.build('spice jars');
  };

  /* ---- flared wicker basket: banded weave, two tones, arched pine handle ---- */
  P.wickerBasket = function (o) {
    o = o || {}; const k = o.size || 1, b = B(), R = .17 * k, H = .14 * k, N = 8, bands = 7;
    const wall = y => R * (.62 + .38 * Math.pow(y / H, .6));
    const profile = [[0, .003 * k], [wall(0), 0]];
    for (let i = 1; i <= N; i++) { const y = H * i / N; profile.push([wall(y), y]); }
    for (let i = N; i >= 0; i--) { const y = H * i / N; profile.push([wall(y) * .93, Math.max(y, .012 * k)]); }
    profile.push([0, .012 * k]);
    b.add(lathe(fillet(profile, 3), 36), { color: 0xa98654, rough: .95 });
    for (let i = 0; i < bands; i++) {
      const y = H * (i + .5) / bands, r = wall(y) + .002 * k;
      b.add(lathe([[r, y - .008 * k], [r + .006 * k, y - .004 * k], [r + .007 * k, y + .004 * k], [r, y + .008 * k]], 36),
        i % 2 ? { color: 0x8a6a40, rough: .95 } : { color: 0xb8945c, rough: .95 });
    }
    b.add(sweep(curve([[-R * .98, H * 1.0, 0], [-R * .7, H * 1.18, 0], [0, H * 1.25, 0], [R * .7, H * 1.18, 0], [R * .98, H * 1.0, 0]]), .0085 * k, 8, 28), 'pine');
    return b.build('wicker basket');
  };

  /* ---- oak bottle rack: walnut side panels, three shelves, six dark wine bottles ---- */
  P.bottleRack = function (o) {
    o = o || {}; const k = o.size || 1, b = B(), W = .6 * k, D = .24 * k, H = .66 * k, shelfT = .018 * k;
    [-W / 2 + .012 * k, W / 2 - .012 * k].forEach(x => b.add(rbox(.024 * k, H, D, .006 * k), 'walnut', { p: [x, H / 2, 0] }));
    const shelves = [.1, .31, .52].map(v => v * k);
    shelves.forEach(y => b.add(rbox(W - .048 * k, shelfT, D, .004 * k), 'oak', { p: [0, y + shelfT / 2, 0] }));
    const bottle = fillet([[0, 0], [.036 * k, 0, .004 * k], [.042 * k, .03 * k, .012 * k], [.042 * k, .12 * k],
      [.02 * k, .19 * k, .02 * k], [.014 * k, .215 * k, .003 * k], [.013 * k, .23 * k], [0, .23 * k]], 4);
    const bottleGeo = lathe(bottle, 18), glassWine = { color: 0x23402e, rough: .08, metal: .02 };
    shelves.forEach(y => [-W * .2, W * .2].forEach(x => b.add(bottleGeo, glassWine, { p: [x, y + shelfT, 0] })));
    return b.build('bottle rack');
  };

  /* ---- stone mortar with a walnut pestle resting in it ---- */
  P.mortarPestle = function (o) {
    o = o || {}; const k = o.size || 1, b = B(), R = .09 * k, H = .07 * k;
    b.add(lathe(fillet([
      [0, .004 * k], [R * .5, 0, .004 * k], [R * .9, H * .25, .012 * k], [R, H * .7, .006 * k], [R * 1.04, H, .004 * k],
      [R * .96, H * .98, .003 * k], [R * .8, H * .45, .03 * k], [0, H * .2]
    ], 4), 36), 'stone');
    b.add(sweep(curve([[R * .42, H * 2.1, 0], [R * .3, H * 1.2, 0], [R * .18, H * .55, 0]]), t => (.012 - .003 * t) * k, 10, 16), 'walnut');
    b.add(ellipsoid(.02 * k, .02 * k, .02 * k, 14, 10), 'walnut', { p: [R * .18, H * .5, 0] });
    return b.build('mortar and pestle');
  };

  /* ---- rolling pin lying on the floor: barrel with tapered ends, walnut ---- */
  P.rollingPin = function (o) {
    o = o || {}; const k = o.size || 1, b = B(), L = .42 * k, R = .028 * k;
    const pts = [[0, 0], [.015 * k, 0, .003 * k], [.018 * k, .008 * k], [R, .04 * k, .012 * k], [R, L - .04 * k, .012 * k],
      [.018 * k, L - .008 * k], [.015 * k, L, .003 * k], [0, L]];
    b.add(lathe(fillet(pts, 4), 28), 'walnut', { p: [L / 2, R, 0], r: [0, 0, Math.PI / 2] });
    return b.build('rolling pin');
  };

  /* ---- tea strainer: silver bowl with a dark mesh base, hooked handle and walnut grip ---- */
  P.teaStrainer = function (o) {
    o = o || {}; const k = o.size || 1, b = B(), R = .04 * k, H = .05 * k, silver = { color: 0xcfd2d6, metal: 1, rough: .32 };
    b.add(lathe(fillet([
      [0, .004 * k], [R * .6, 0, .003 * k], [R * .95, H * .25, .008 * k], [R, H * .7, .004 * k], [R * 1.02, H, .003 * k],
      [R * .94, H * .98], [R * .88, H * .4, .01 * k], [0, H * .25]
    ], 4), 32), silver);
    b.add(lathe([[0, H * .26], [R * .85, H * .26], [R * .85, H * .28], [0, H * .28]], 24), { color: 0x2a2622, rough: .8 });
    b.add(sweep(curve([[R * .98, H * .8, 0], [R * 1.5, H * .85, 0], [R * 2.1, H * .75, 0], [R * 2.4, H * .5, 0]]), .0045 * k, 8, 18), silver);
    b.add(sweep(curve([[R * 2.2, H * .6, 0], [R * 2.45, H * .55, 0]]), .006 * k, 10, 4), 'walnut');
    return b.build('tea strainer');
  };

  /* ---- knitted tea cosy: rounded pot shape, open underneath, cream band, pom-pom top ---- */
  P.teaCosy = function (o) {
    o = o || {}; const k = o.size || 1, b = B(), R = .12 * k, H = .2 * k;
    const knit = { tex: 'wool_knit', tile: .25, color: 0xc0583e, rough: .95, nrm: .6 };
    b.add(lathe(fillet([
      [R * 1.08, 0], [R * 1.12, H * .5, .02 * k], [R * .95, H * .9, .03 * k], [R * .55, H * 1.02, .03 * k], [0, H * 1.05]
    ], 4), 36), knit);
    b.add(lathe([[R * 1.12, H * .22], [R * 1.16, H * .22], [R * 1.16, H * .3], [R * 1.12, H * .3]], 36),
      { tex: 'wool_knit', tile: .25, color: 0xe8d6b0, rough: .95, nrm: .6 });
    b.add(ellipsoid(.03 * k, .028 * k, .03 * k, 14, 10), { tex: 'wool_knit', tile: .15, color: 0xe8d6b0, rough: .95, nrm: .6 }, { p: [0, H * 1.05 + .02 * k, 0] });
    return b.build('tea cosy');
  };

  /* ---- glazed sugar bowl with two handles ---- */
  P.sugarBowl = function (o) {
    o = o || {}; const k = o.size || 1, b = B(), gl = o.glaze || 'glaze', R = .055 * k, H = .075 * k;
    b.add(lathe(fillet([
      [0, .004 * k], [R * .55, 0, .004 * k], [R * .9, H * .3, .012 * k], [R, H * .7, .01 * k], [R * 1.04, H, .004 * k],
      [R * .96, H * .98, .003 * k], [R * .9, H * .7, .01 * k], [R * .8, H * .3, .02 * k], [0, H * .18]
    ], 4), 32), gl);
    [1, -1].forEach(s => b.add(sweep(curve([[s * R * .98, H * .8, 0], [s * R * 1.55, H * .8, 0], [s * R * 1.5, H * .35, 0], [s * R * 1.0, H * .3, 0]]), .0065 * k, 8, 18), gl));
    return b.build('sugar bowl');
  };

  /* ---- three-tier cake stand (brass stems, glazed plates) with a sponge cake and two cupcakes ---- */
  P.cakeStand = function (o) {
    o = o || {}; const k = o.size || 1, b = B(), gl = o.glaze || 'glaze';
    const plate = (R, y) => b.add(lathe(fillet([
      [0, y], [R * .6, y, .004 * k], [R * .98, y + .006 * k, .006 * k], [R, y + .014 * k, .003 * k], [R * .97, y + .02 * k], [0, y + .02 * k]
    ], 3), 36), gl);
    const stem = (y0, y1) => b.add(lathe([[0, y0], [.012 * k, y0], [.012 * k, y1], [0, y1]], 14), 'brass');
    plate(.2 * k, 0); stem(.02 * k, .22 * k); plate(.13 * k, .22 * k); stem(.24 * k, .36 * k); plate(.075 * k, .36 * k);
    // sponge cake on the bottom tier
    const cakeR = .1 * k, cakeH = .08 * k, y0 = .02 * k;
    b.add(lathe([[0, y0], [cakeR, y0], [cakeR, y0 + cakeH], [0, y0 + cakeH]], 30), { color: 0xd8a86a, rough: .9 });
    b.add(lathe([[0, y0 + cakeH], [cakeR * 1.02, y0 + cakeH], [cakeR * 1.02, y0 + cakeH + .012 * k], [0, y0 + cakeH + .012 * k]], 30),
      { color: 0xf6eee0, rough: .6 });
    // two cupcakes on the middle tier
    [-.05, .05].forEach(x => {
      b.add(lathe([[0, 0], [.028 * k, 0], [.034 * k, .04 * k], [.03 * k, .045 * k], [0, .045 * k]], 16), { color: 0xd8cdb8, rough: .9 }, { p: [x * k, .22 * k, 0] });
      b.add(ellipsoid(.03 * k, .022 * k, .03 * k, 14, 10), { color: 0xf6eee0, rough: .6 }, { p: [x * k, .22 * k + .045 * k + .01 * k, 0] });
    });
    return b.build('cake stand');
  };

  /* ---- garlic and onion hung on two jute strings from a hook ---- */
  P.garlicOnionString = function (o) {
    o = o || {}; const k = o.size || 1, b = B(), h = o.h || 1.9, L = o.length || .6;
    const jute = { color: 0xb29a6c, rough: 1 }, garlic = { color: 0xece4d0, rough: .7 }, onion = { color: 0xb8783c, rough: .7 };
    [-.06, .06].forEach((x, si) => {
      b.add(sweep(curve([[x * k, h, 0], [x * k, h - L * .5, 0], [x * k, h - L, 0]]), .0022 * k, 6, 8), jute);
      for (let i = 0; i < 4; i++) {
        const y = h - L * (.22 + i * .2), isGarlic = (si + i) % 2 === 0;
        b.add(ellipsoid(.028 * k, .034 * k, .028 * k, 14, 10), isGarlic ? garlic : onion, { p: [x * k, y, 0] });
      }
    });
    return b.build('garlic and onion');
  };

  return NAMES.slice();
}

window.KitchenPack = { install, names: NAMES.slice() };
})();
