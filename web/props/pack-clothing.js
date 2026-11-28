/* Clothing and footwear pack: thirteen pieces for Wrenhaven's wardrobe, hall pegs, the boot corner and the bedroom.
 *
 * Classic script. Load it after prop-kit.js (it uses window.Props). Adds window.PropsClothing.
 *   const P = Props.create(THREE, { textureBase: '../../assets/textures/' });
 *   const C = PropsClothing.install(P);                  // once per P
 *   const boots = C.ankleBoots({ tint: 0x5a3520 });      // THREE.Group, origin on the floor, y up, metres
 *
 * Pieces: ankleBoots, ridingBoots, slippers, sandals, cloakOnHook, wizardHat, scarf, gloves, beltAndPouch,
 * satchel, coatOnStand, foldedClothes, umbrellaStand. Each is about life size and returns one Group.
 *
 * How they are built (same rules as the prop kit):
 *   - every part is a rounded box, lathe, swept tube, ellipsoid or torus, placed with the Builder and merged per material;
 *   - cloth and leather use the kit's photo sets (wool, linen, velvet, leather, ...) with full PBR; `tint` recolours a set;
 *   - sheets (the cloak, the coat's skirt) are grids built as two shells, so either side shows without a double-sided material;
 *   - ribbons (scarf, belt) are swept tubes whose width lies in the plane they lie in, so they do not twist.
 * Forward is +z: toes, the front of a satchel, the open front of a coat. Nothing here touches a room page.
 */
(function () {
'use strict';
const TAU = Math.PI * 2;
let _s = 2207;
const rnd = () => { _s = (_s * 1664525 + 1013904223) >>> 0; return _s / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd();

window.PropsClothing = { install };

function install(P) {
  const T = P.T, G = P.geo, B = () => new P.Builder();
  const curve = G.curve;
  const pick = (o, d) => (o && o.tint !== undefined ? o.tint : d);

  /* a flat or curved sheet from f(u, v) -> [x, y, z]; u runs across (0..1), v runs down the length (0..1).
   * Two shells with opposite winding, so each face shows from either side. o.su / o.sv scale the uv in metres. */
  function sheet(b, nu, nv, f, mat, o) {
    o = o || {};
    const pos = [], uv = [];
    for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) {
      const u = i / nu, v = j / nv, p = f(u, v); pos.push(p[0], p[1], p[2]); uv.push(u * (o.su || 1), v * (o.sv || 1));
    }
    const front = [], back = [];
    for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) {
      const a = j * (nu + 1) + i, b1 = a + 1, c = a + nu + 1, d = c + 1;
      front.push(a, c, b1, b1, c, d); back.push(a, b1, c, c, b1, d);
    }
    [front, back].forEach(idx => {
      const g = new T.BufferGeometry();
      g.setAttribute('position', new T.Float32BufferAttribute(pos, 3));
      g.setAttribute('uv', new T.Float32BufferAttribute(uv, 2));
      g.setIndex(idx); g.computeVertexNormals();
      b.add(g, mat, { tint: o.tint, p: o.p, r: o.r });
    });
  }

  /* a ribbon lying flat on the floor along an arc in the XZ plane: width horizontal, thickness vertical */
  function flatRibbon(b, pts, thick, width, mat, tint) {
    const c = curve(pts);
    b.add(G.sweep(c, thick, 6, 70, { ry: width }), mat, { tint });
    return c;
  }

  /* ------------------------------------------------------------------ footwear */
  function oneBoot(b, tint, tall) {
    const upper = tint, sole = 0x2a1c14, H = tall ? .44 : .16, sw = tall ? .12 : .1;
    b.add(G.rbox(.09, .026, .28, .01, 2), 'leather', { p: [0, .013, 0], tint: sole });           /* sole */
    b.add(G.rbox(.075, .036, .066, .01, 2), 'leather', { p: [0, .043, -.1], tint: sole });      /* heel */
    b.add(G.rbox(.085, .07, .17, .03, 3), 'leather', { p: [0, .06, .04], tint: upper });          /* toe box */
    b.add(G.rbox(sw, H - .025, sw === .1 ? .1 : .11, .025, 3), 'leather', { p: [0, .025 + (H - .025) / 2, -.07], tint: upper }); /* shaft */
    b.add(G.rbox(sw + .014, tall ? .05 : .022, (sw === .1 ? .1 : .11) + .018, .01, 2), 'leather', { p: [0, H - (tall ? .03 : .012), -.07], tint: 0x7a4a2a }); /* folded cuff */
    for (let i = 0; i < 3; i++) { const z = .05 + i * .025; b.add(G.sweep(curve([[-.04, .098, z], [0, .106, z + .004], [.04, .098, z]]), .0045, 6, 8), 'linen', { tint: 0x2a1a10 }); }
    b.add(G.rbox(.03, .024, .012, .005, 2), 'leather', { p: [0, H - .07, -.14], tint: upper });  /* pull tab */
    if (tall) b.add(G.rbox(.03, .03, .008, .004, 2), 'brass', { p: [0, .3, -.012] });             /* strap buckle */
  }
  function bootPair(o, tall, name) {
    const b = B(), tint = pick(o, tall ? 0x4a2a18 : 0x5a3520);
    [-1, 1].forEach(s => { b.push({ p: [s * .1, 0, 0], r: [0, s * .06, 0] }); oneBoot(b, tint, tall); b.pop(); });
    return b.build(name);
  }
  /* ankle boots: a pair, laced, with a folded cuff */
  function ankleBoots(o) { return bootPair(o, false, 'ankle boots'); }
  /* riding boots: a pair, tall, with a buckled strap */
  function ridingBoots(o) { return bootPair(o, true, 'riding boots'); }

  /* slippers: a pair of felt slippers, round toe, pompom */
  function slipperPair(o) {
    const b = B(), tint = pick(o, 0x6a5f58);
    [-1, 1].forEach(s => {
      b.push({ p: [s * .11, 0, 0], r: [0, s * .1, 0] });
      b.add(G.rbox(.1, .018, .24, .008, 2), 'wool', { p: [0, .009, 0], tint: 0x3a352f });               /* sole */
      b.add(G.ellipsoid(.05, .045, .13, 20, 12), 'wool', { p: [0, .04, .0], tint });                   /* upper */
      b.add(G.ellipsoid(.05, .035, .05, 16, 10), 'wool', { p: [0, .036, -.12], tint });                 /* heel */
      b.add(G.ellipsoid(.024, .024, .024, 10, 8), 'wool', { p: [0, .062, .135], tint: 0xf1ead8 });     /* pompom */
      b.pop();
    });
    return b.build('slippers');
  }
  function slippers(o) { return slipperPair(o || {}); }

  /* sandals: a pair of cork-soled sandals with two straps and a toe thong */
  function sandalPair(o) {
    const b = B(), leather = pick(o, 0x6a4028);
    [-1, 1].forEach(s => {
      b.push({ p: [s * .1, 0, 0], r: [0, s * .05, 0] });
      b.add(G.rbox(.085, .012, .25, .005, 2), 'leather', { p: [0, .006, 0], tint: 0x9a6a40 });            /* cork sole */
      [.05, -.03].forEach(z => b.add(G.sweep(curve([[-.043, .014, z], [0, .028, z + .004], [.043, .014, z]]), .0045, 8, 12), 'leather', { tint: leather }));
      b.add(G.sweep(curve([[-.04, .02, -.09], [0, .024, -.1], [.04, .02, -.09]]), .0045, 8, 12), 'leather', { tint: leather }); /* heel strap */
      b.add(G.sweep(curve([[0, .012, .085], [0, .026, .1], [.0, .02, .13]]), .0045, 8, 10), 'leather', { tint: leather }); /* toe thong */
      b.pop();
    });
    return b.build('sandals');
  }
  function sandals(o) { return sandalPair(o || {}); }

  /* ------------------------------------------------------------------ outerwear and hanging */
  /* a cloak on a wall hook: an oak post on a foot, one iron hook, the cloak falls in folds to the floor */
  function cloakOnHook(o) {
    const b = B(), cloth = pick(o, 0x3f3b5a);
    b.add(G.rbox(.26, .03, .2, .01, 2), 'walnut', { p: [0, .015, 0] });                                  /* foot */
    b.add(G.sweep(curve([[0, .03, 0], [0, 1.5, 0]]), .018, 8, 4), 'walnut');                              /* post */
    b.add(G.sweep(curve([[0, 1.5, 0], [0, 1.56, .03], [0, 1.54, .13], [0, 1.47, .15]]), .008, 6, 12), 'iron'); /* hook arm */
    b.add(G.ellipsoid(.018, .018, .018, 8, 6), 'iron', { p: [0, 1.5, 0] });                              /* hook knob */
    sheet(b, 26, 26, (u, v) => {
      const hw = .16 + .26 * Math.pow(v, 1.15);
      const x = (u - .5) * 2 * hw;
      const z = .13 - .07 * v + .035 * Math.sin(u * TAU * 3) * v;
      const y = 1.48 - v * 1.42 + .02 * Math.sin(u * TAU * 2) * (1 - v);
      return [x, y, z];
    }, 'wool', { tint: cloth, su: .6, sv: 1.6 });
    b.add(new T.TorusGeometry(.011, .003, 6, 12), 'brass', { p: [0, 1.4, .18] });                        /* clasp */
    return b.build('cloak on hook');
  }

  /* a wizard's hat: a felt cone with a bent tip, a flat brim, a band */
  function wizardHat(o) {
    const b = B(), felt = pick(o, 0x2a2140);
    b.add(G.lathe([[.13, .0], [.122, .1], [.098, .2], [.064, .3], [.024, .36], [0, .37]], 28), 'wool', { tint: felt });
    b.add(G.sweep(curve([[0, .34, 0], [.03, .4, .02], [.09, .4, .04], [.13, .33, .03]]), t => .028 * (1 - t) + .006, 8, 14), 'wool', { tint: felt });
    const brim = new T.TorusGeometry(.25, .018, 8, 40); brim.rotateX(Math.PI / 2);
    b.add(brim, 'wool', { tint: felt, p: [0, .016, 0] });
    b.add(G.lathe([[0, .012], [.23, .012], [.25, .016]], 40), 'wool', { tint: felt });
    b.add(G.lathe([[.128, .03], [.124, .055], [.13, .058]], 28), 'leather', { tint: 0x6a4a2a });       /* band */
    return b.build('wizard hat');
  }

  /* a wool scarf lying on the floor in a loose C, with fringed ends */
  function scarf(o) {
    const b = B(), wool = pick(o, 0x9c3b2e);
    const pts = []; for (let i = 0; i <= 6; i++) { const a = .3 + i / 6 * 2.4; pts.push([Math.cos(a) * .5, .009, Math.sin(a) * .5 - .1]); }
    const c = flatRibbon(b, pts, .008, .07, 'wool', wool);
    [0, 1].forEach(k => {
      const p = c.getPoint(k), t = c.getTangent(k).multiplyScalar(k ? 1 : -1);
      for (let i = -1; i <= 1; i++) {
        const side = new T.Vector3(-t.z, 0, t.x).multiplyScalar(i * .02);
        const e = p.clone().add(side).add(t.clone().multiplyScalar(.06));
        b.add(G.sweep(curve([[p.x + side.x, .01, p.z + side.z], [e.x, .006, e.z]]), .003, 4, 4), 'wool', { tint: wool });
      }
    });
    return b.build('scarf');
  }

  /* a pair of knitted gloves lying flat: palm, cuff, four fingers, a thumb */
  function gloves(o) {
    const b = B(), knit = pick(o, 0x4a5c4e);
    [-1, 1].forEach(s => {
      b.push({ p: [s * .13, 0, 0], r: [0, s * .3, 0] });
      b.add(G.rbox(.09, .022, .09, .02, 3), 'wool', { p: [0, .011, 0], tint: knit });                      /* palm */
      b.add(G.rbox(.092, .02, .05, .008, 2), 'wool', { p: [0, .011, -.08], tint: knit });                   /* cuff */
      [[-.03, .06], [-.01, .075], [.011, .072], [.03, .06]].forEach(([x, len]) =>
        b.add(G.sweep(curve([[x, .012, .035], [x, .016, .035 + len * .6], [x, .008, .035 + len]]), .0095, 6, 8), 'wool', { tint: knit }));
      b.add(G.sweep(curve([[.045, .012, -.005], [.07, .014, .02], [.085, .01, .05]]), .011, 6, 8), 'wool', { tint: knit }); /* thumb */
      b.pop();
    });
    return b.build('gloves');
  }

  /* a belt laid in a loose arc with a brass buckle, and a leather pouch with a flap */
  function beltAndPouch(o) {
    const b = B(), leather = pick(o, 0x4a2c18);
    const pts = []; for (let i = 0; i <= 6; i++) { const a = .2 + i / 6 * 2.2; pts.push([Math.cos(a) * .22, .004, Math.sin(a) * .22]); }
    const c = flatRibbon(b, pts, .0035, .02, 'leather', leather);
    const p0 = c.getPoint(0);
    b.add(new T.TorusGeometry(.02, .0035, 6, 14), 'brass', { p: [p0.x, .01, p0.z] });                     /* buckle */
    const ang = 1.3, px = Math.cos(ang) * .31, pz = Math.sin(ang) * .31;
    b.add(G.rbox(.12, .03, .09, .012, 2), 'leather', { p: [px, .015, pz], r: [0, -ang + Math.PI / 2, 0], tint: leather });
    b.add(G.rbox(.125, .012, .05, .005, 2), 'leather', { p: [px + .01, .036, pz + .02], r: [0, -ang + Math.PI / 2, 0], tint: 0x3a2010 });
    return b.build('belt and pouch');
  }

  /* a leather satchel standing on the floor: body, front flap, buckle, carrying strap over the top */
  function satchel(o) {
    const b = B(), leather = pick(o, 0x6b3f22);
    b.add(G.rbox(.3, .22, .1, .02, 3), 'leather', { p: [0, .13, 0], tint: leather });
    b.add(G.rbox(.31, .1, .025, .012, 3), 'leather', { p: [0, .19, .06], tint: 0x5a3519 });
    b.add(G.rbox(.03, .03, .012, .005, 2), 'brass', { p: [0, .19, .078] });
    b.add(G.sweep(curve([[-.1, .24, 0], [-.08, .36, 0], [.08, .36, 0], [.1, .24, 0]]), .011, 8, 20), 'leather', { tint: leather });
    return b.build('satchel');
  }

  /* a coat on a stand: a walnut dress form with a crossbar, the coat hung on it, two sleeves, a collar, brass buttons */
  function coatOnStand(o) {
    const b = B(), wool = pick(o, 0x3b3a34);
    b.add(G.rbox(.36, .03, .36, .012, 2), 'walnut', { p: [0, .015, 0] });                              /* base */
    b.add(G.sweep(curve([[0, .03, 0], [0, 1.52, 0]]), .018, 8, 4), 'walnut');                          /* pole */
    b.add(G.sweep(curve([[-.22, 1.5, 0], [0, 1.52, 0], [.22, 1.5, 0]]), .012, 6, 8), 'walnut');       /* crossbar */
    b.add(G.lathe([[.2, .5], [.19, .72], [.155, .98], [.17, 1.2], [.195, 1.33], [.12, 1.42], [.06, 1.47]], 28), 'wool', { tint: wool }); /* body */
    [-1, 1].forEach(s => b.add(G.sweep(curve([[s * .17, 1.33, 0], [s * .23, 1.15, .02], [s * .26, .9, .04], [s * .27, .7, .04]]), t => .055 - .012 * t, 10, 16), 'wool', { tint: wool }));
    b.add(G.lathe([[.075, 1.43], [.09, 1.47, 'h'], [.075, 1.5]], 24), 'wool', { tint: wool });        /* collar */
    [.7, .85, 1.0].forEach(y => b.add(G.ellipsoid(.012, .012, .006, 8, 6), 'brass', { p: [0, y, .175] })); /* buttons */
    return b.build('coat on stand');
  }

  /* folded clothes on the floor: a linen shirt, a wool jumper, a patterned shirt, a scarf on top */
  function foldedClothes(o) {
    const b = B();
    b.add(G.rbox(.36, .04, .27, .012, 2), 'linen', { p: [0, .02, 0], r: [0, .05, 0], tint: 0xf1ead8 });
    b.add(G.rbox(.3, .05, .22, .012, 2), 'wool', { p: [.02, .065, .01], r: [0, -.08, 0], tint: pick(o, 0x3e4a5c) });
    b.add(G.rbox(.34, .035, .25, .012, 2), 'linen', { p: [-.01, .1075, -.01], r: [0, .12, 0], tint: 0xc9a78a });
    b.add(G.rbox(.2, .02, .14, .008, 2), 'wool', { p: [0, .135, 0], r: [0, .02, 0], tint: 0x9c3b2e });
    return b.build('folded clothes');
  }

  /* an umbrella stand: an iron barrel with a furled umbrella and a crook handle */
  function umbrellaStand(o) {
    const b = B(), cloth = pick(o, 0x2b3a4a);
    b.add(G.lathe([[.075, 0], [.088, .012, 'h'], [.088, .4], [.082, .42], [.078, .42]], 28), 'iron', { tint: 0x9a8a78 });
    b.add(G.sweep(curve([[0, .02, 0], [0, .82, 0]]), .006, 6, 8), 'iron');
    b.add(G.lathe([[.012, .2], [.02, .5], [.018, .7], [.006, .82]], 16), 'wool', { tint: cloth });
    b.add(G.sweep(curve([[0, .82, 0], [0, .84, .02], [.03, .86, .04], [.05, .84, .05]]), .008, 6, 10), 'walnut');
    return b.build('umbrella stand');
  }

  return {
    ankleBoots, ridingBoots, slippers, sandals,
    cloakOnHook, wizardHat, scarf, gloves, beltAndPouch,
    satchel, coatOnStand, foldedClothes, umbrellaStand,
    names: ['ankleBoots', 'ridingBoots', 'slippers', 'sandals', 'cloakOnHook', 'wizardHat', 'scarf', 'gloves', 'beltAndPouch', 'satchel', 'coatOnStand', 'foldedClothes', 'umbrellaStand']
  };
}
})();
