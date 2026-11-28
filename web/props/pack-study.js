/* Study and scholar pack: books, scrolls, writing things and instruments for Wrenhaven.
 * Classic script. Load it after prop-kit.js (window.Props, three.js r128 or newer). Adds window.PackStudy.
 *   const P = Props.create(THREE, { textureBase: '../../assets/textures/' });
 *   const S = PackStudy.install(P);
 *   const atlas = S.map({ framed: true });          // THREE.Group, origin on the floor, y up, metres
 *
 * Built the same way as the kit: real profiles (lathe, swept tubes, rounded boxes), parts merged per material,
 * full PBR materials from the kit (photo sets where they exist, procedural maps otherwise).
 * Nothing here touches a room page. Each function returns a Group and takes an options object.
 */
(function () {
'use strict';
const TAU = Math.PI * 2, HP = Math.PI / 2;

/* binding name -> kit material + optional tint. Tints multiply the material colour, so one leather can read as three. */
const BINDINGS = {
  leather: { mat: 'leather', tint: 0x7a4a2a },
  red: { mat: 'redleather' },
  cloth: { mat: 'linen', tint: 0x3b5a46 },
  velvet: { mat: 'velvet', tint: 0x2c3e5a },
  vellum: { mat: 'parchment' }
};
const BIND_KEYS = Object.keys(BINDINGS);

let _s = 9001;
const rnd = () => { _s = (_s * 1664525 + 1013904223) >>> 0; return _s / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd();
/* points on a circle of radius R, mapped by fn(x, z) or fn(x, y) */
const ring = (R, n, fn) => { const pts = []; for (let i = 0; i < n; i++) { const a = i / n * TAU; pts.push(fn(Math.cos(a) * R, Math.sin(a) * R)); } return pts; };

function install(P) {
  const G = P.geo;
  const B = () => new P.Builder();
  const S = {};

  /* ------------------------------------------------------------ books */
  /* one book in the builder's current frame. Local: x = width (spine on -x), y = thickness (0 at the bottom board), z = height, centred on z. */
  function bookInto(b, o) {
    const w = o.w || .15, h = o.h || .22, t = o.t || .035, cv = .0042, sp = .012;
    const bd = BINDINGS[o.binding] || BINDINGS.leather, tint = bd.tint !== undefined ? { tint: bd.tint } : {};
    /* up: stand the book on its spine, thickness across x and height up y (Rx(-90) . Rz(-90)) */
    const r = o.up ? [-HP, 0, -HP] : [0, o.ry || 0, 0];
    b.push({ p: [o.x || 0, o.y || 0, o.z || 0], r });
    b.add(G.rbox(w - sp - .002, t - cv * 2, h - .006, .0012, 1), 'paper', { p: [sp / 2 - .001, t / 2, 0] });        // page block
    b.add(G.rbox(w, cv, h, .0018, 2), bd.mat, Object.assign({ p: [0, cv / 2, 0] }, tint));                              // front board
    b.add(G.rbox(w, cv, h, .0018, 2), bd.mat, Object.assign({ p: [0, t - cv / 2, 0] }, tint));                         // back board
    b.add(G.rbox(sp, t, h, .004, 2), bd.mat, Object.assign({ p: [-w / 2 + sp / 2, t / 2, 0] }, tint));                 // spine
    b.add(G.rbox(.002, t * .5, h * .45, .0008, 1), 'brass', { p: [-w / 2 - .0005, t / 2, 0] });                        // gilt spine bands
    b.add(G.rbox(w * .42, .0009, h * .16, .0004, 1), 'parchment', { p: [sp / 2 + w * .06, t + .0003, -h * .14] });     // title label
    b.add(G.rbox(.006, .0012, .05, .0004, 1), 'redleather', { p: [w * .2, .0008, -h / 2 - .02] });                     // ribbon marker
    b.pop();
  }
  /* open book on a flat surface: two half-pages lifted off the boards, ink lines on each */
  function openInto(b, o) {
    const w = o.w || .3, h = o.h || .22, bd = BINDINGS[o.binding] || BINDINGS.leather, tint = bd.tint !== undefined ? { tint: bd.tint } : {};
    b.push({ p: [o.x || 0, o.y || 0, o.z || 0], r: [0, o.ry || 0, 0] });
    b.add(G.rbox(w + .012, .006, h + .012, .003, 2), bd.mat, Object.assign({ p: [0, .003, 0] }, tint));
    [-1, 1].forEach(s => {
      b.push({ p: [s * (w / 4 - .002), .0145, 0], r: [0, 0, -s * .055] });
      b.add(G.rbox(w / 2 - .006, .0075, h - .01, .0012, 1), 'paper');
      for (let k = 0; k < 9; k++) b.add(G.rbox(w / 2 * .74, .0004, .0009, .0002, 1), 'black', { p: [0, .0042, -h / 2 + .03 + k * .02] });
      b.pop();
    });
    b.pop();
  }
  /* a book: flat and closed by default. open:true lays it open. binding: leather | red | cloth | velvet | vellum */
  S.book = function (o) {
    o = o || {}; const b = B();
    if (o.open) openInto(b, Object.assign({ w: .3, h: .22 }, o)); else bookInto(b, o);
    const g = b.build('book'); g.userData.size = o.open ? [.3, .02, .22] : [o.w || .15, o.t || .035, o.h || .22]; return g;
  };
  /* a pile of books, each a little askew. n = count, seed for variety */
  S.bookStack = function (o) {
    o = o || {}; const n = o.n || 4, b = B(); _s = 3000 + (o.seed || 1) * 31; let y = 0;
    for (let i = 0; i < n; i++) {
      const t = rr(.022, .042);
      bookInto(b, { w: rr(.13, .17), h: rr(.18, .24), t, binding: BIND_KEYS[Math.floor(rnd() * BIND_KEYS.length)], x: rr(-.012, .012), y, z: rr(-.01, .01), ry: rr(-.14, .14) });
      y += t;
    }
    return b.build('bookStack');
  };

  /* ------------------------------------------------------------ scrolls and maps */
  /* a rolled sheet lying on the floor along +x, with a tie band. mat = paper | parchment */
  function scrollInto(b, o) {
    const L = o.len || .32, R = o.r || .022, mat = o.mat || 'paper', tieAt = o.tie === undefined ? .5 : o.tie;
    b.push({ p: [o.x || 0, R, o.z || 0], r: [0, 0, -HP] });
    b.add(G.lathe(G.fillet([[0, 0], [R, 0, .003], [R, L, .003], [0, L]], 4), 18), mat);
    b.add(G.lathe([[0, 0], [R * .84, 0], [R * .84, .0012], [0, .0012]], 16), 'parchment', { p: [0, 0, 0] });
    b.add(G.lathe([[0, 0], [R * .84, 0], [R * .84, .0012], [0, .0012]], 16), 'parchment', { p: [0, L - .0012, 0] });
    if (tieAt !== false) b.add(G.sweep(G.curve(ring(R * 1.06, 18, (x, z) => [x, L * tieAt, z]), true), .0022, 6, 36), 'redleather');
    b.pop();
  }
  S.scroll = function (o) {
    o = o || {}; const b = B(); scrollInto(b, o); return b.build('scroll');
  };
  /* a rack with three shelves of rolled scrolls, walnut frame */
  S.scrollRack = function (o) {
    o = o || {}; const W = .5, H = .48, D = .26, b = B(), n = o.scrolls || 4;
    b.add(G.rbox(.024, H, D, .004, 2), 'walnut', { p: [-W / 2 + .012, H / 2, 0] });
    b.add(G.rbox(.024, H, D, .004, 2), 'walnut', { p: [W / 2 - .012, H / 2, 0] });
    b.add(G.rbox(W, .024, D, .004, 2), 'walnut', { p: [0, H - .012, 0] });
    b.add(G.rbox(W, .03, D, .004, 2), 'walnut', { p: [0, .015, 0] });
    b.add(G.rbox(W, H, .014, .003, 2), 'darkwood', { p: [0, H / 2, -D / 2 + .007] });
    [.14, .28, .42].forEach(y => b.add(G.rbox(W - .048, .018, D - .02, .003, 2), 'walnut', { p: [0, y, 0] }));
    _s = 77; const shelves = [.156, .296, .436];
    shelves.forEach(sy => {
      for (let j = 0; j < n; j++) {
        const x = -W / 2 + .07 + j * (W - .14) / (n - 1), r = rr(.017, .025), L = D - .05;
        b.push({ p: [x, sy + .009 + r, -L / 2], r: [HP, 0, rr(-.05, .05)] });
        b.add(G.lathe(G.fillet([[0, 0], [r, 0, .003], [r, L, .003], [0, L]], 4), 16), j % 3 === 2 ? 'parchment' : 'paper');
        b.pop();
      }
    });
    return b.build('scrollRack');
  };
  /* a map: rolled (default) on the floor, or framed and standing against a wall-less floor. framed: true */
  S.map = function (o) {
    o = o || {}; const b = B();
    if (!o.framed) { scrollInto(b, { len: o.len || .5, r: o.r || .03, mat: 'parchment' }); return b.build('map'); }
    const W = o.w || .36, H = o.h || .46, bar = .022, d = .018;
    b.add(G.rbox(bar, H, d, .004, 2), 'walnut', { p: [-W / 2 + bar / 2, H / 2, 0] });
    b.add(G.rbox(bar, H, d, .004, 2), 'walnut', { p: [W / 2 - bar / 2, H / 2, 0] });
    b.add(G.rbox(W, bar, d, .004, 2), 'walnut', { p: [0, bar / 2, 0] });
    b.add(G.rbox(W, bar, d, .004, 2), 'walnut', { p: [0, H - bar / 2, 0] });
    b.add(G.rbox(W - bar * 1.6, H - bar * 1.6, .002, .0006, 1), 'parchment', { p: [0, H / 2, .002] });
    b.add(G.rbox(.02, .006, .012, .002, 1), 'brass', { p: [0, .0, .013] });
    return b.build('framedMap');
  };

  /* ------------------------------------------------------------ writing things */
  /* inkwell: a blue glazed pot, black ink inside, a quill with a vane */
  S.inkwell = function (o) {
    o = o || {}; const b = B();
    const outer = G.fillet([[0, 0], [.036, 0, .004], [.043, .02], [.045, .05, .01], [.04, .07, .008], [.034, .085, .004], [.031, .093]], 4);
    const inner = [[.029, .093], [.032, .05], [.03, .02], [0, .016]];
    b.add(G.lathe(outer.concat(inner), 28), 'glazeBlue');
    b.add(G.lathe([[0, .02], [.03, .02], [.032, .05], [.03, .078], [0, .078]], 24), 'black');
    const q = G.curve([[0, .074, 0], [.02, .1, 0], [.07, .16, .02], [.13, .19, .04]]);
    b.add(G.sweep(q, t => .0028 - .0021 * t, 6, 16), 'featherPale');
    b.add(G.sweep(q, t => t < .15 ? .0001 : .0075 * Math.sin(Math.PI * Math.min(1, (t - .15) / .85)), 6, 24, { ry: .0006 }), 'feather');
    return b.build('inkwell');
  };
  /* a pen tray: walnut, four lacquered pens with brass nibs */
  S.penTray = function (o) {
    o = o || {}; const W = .3, D = .13, H = .026, b = B();
    b.add(G.rbox(W, .012, D, .003, 2), 'walnut', { p: [0, .006, 0] });
    b.add(G.rbox(W, H, .01, .003, 2), 'walnut', { p: [0, H / 2, D / 2 - .005] });
    b.add(G.rbox(W, H, .01, .003, 2), 'walnut', { p: [0, H / 2, -D / 2 + .005] });
    b.add(G.rbox(.01, H, D, .003, 2), 'walnut', { p: [W / 2 - .005, H / 2, 0] });
    b.add(G.rbox(.01, H, D, .003, 2), 'walnut', { p: [-W / 2 + .005, H / 2, 0] });
    [-.042, -.014, .014, .042].forEach((z, i) => {
      const L = .19 - (i % 2) * .02, x0 = -L / 2 + (i % 2) * .02, y = .012 + .0065;
      const pen = G.curve([[x0, y, z], [x0 + L / 2, y + .0003, z], [x0 + L, y, z]]);
      b.add(G.sweep(pen, t => .0065 * (1 - .02 * Math.sin(Math.PI * t)), 10, 12), 'black');
      b.add(G.sweep(G.curve([[x0 + L - .022, y, z], [x0 + L - .011, y, z], [x0 + L, y, z]]), .0018, 6, 6), 'brass');
    });
    return b.build('penTray');
  };
  /* letters: three sheets, the top one inked and sealed with red wax */
  S.letters = function (o) {
    o = o || {}; const b = B();
    b.add(G.rbox(.23, .0008, .3, .0005, 1), 'paper', { p: [0, .0004, 0], r: [0, .2, 0] });
    b.add(G.rbox(.21, .0008, .297, .0005, 1), 'paper', { p: [.01, .0012, -.005], r: [0, -.35, 0] });
    b.push({ p: [-.008, .0016, .01], r: [0, .12, 0] });
    b.add(G.rbox(.2, .0008, .29, .0005, 1), 'paper');
    for (let k = 0; k < 7; k++) b.add(G.rbox(.15, .0003, .0008, .0002, 1), 'black', { p: [.005, .0006, -.12 + k * .035] });
    b.pop();
    b.add(G.lathe([[0, 0], [.017, 0, .002], [.019, .002], [.016, .0045, .001], [.009, .0058], [0, .006]], 18), 'wax', { p: [-.006, .0028, .0] });
    return b.build('letters');
  };

  /* ------------------------------------------------------------ instruments */
  /* a globe on a walnut-and-brass stand, axis tilted 23.5 degrees. ocean is glazed, the rings are brass */
  S.globe = function (o) {
    o = o || {}; const R = o.r || .11, b = B(), cy = .27 + R * .95, tilt = .41;
    b.add(G.lathe(G.fillet([[0, 0], [.1, 0, .008], [.1, .012], [.07, .022, .006], [.025, .03, .01], [0, .03]], 4), 24), 'walnut');
    b.add(G.lathe(G.fillet([[0, .03], [.02, .03], [.012, .05], [.012, .22], [.022, .25, .004], [.03, .27], [0, .27]], 4), 16), 'brass');
    b.push({ p: [0, cy, 0], r: [0, 0, tilt] });
    b.add(G.ellipsoid(R, R, R, 32, 20), 'glazeBlue');
    b.add(G.sweep(G.curve(ring(R + .003, 40, (x, z) => [x, z, 0]), true), .0026, 6, 80), 'brass');
    b.add(G.sweep(G.curve(ring(R + .003, 40, (x, z) => [x, 0, z]), true), .0026, 6, 80), 'brass');
    b.add(G.sweep(G.curve([[0, -R - .02, 0], [0, 0, 0], [0, R + .02, 0]]), .0035, 6, 12), 'brass');
    b.pop();
    return b.build('globe');
  };
  /* a brass telescope on a three-legged walnut tripod, tube tilted up */
  S.telescope = function (o) {
    o = o || {}; const b = B();
    b.add(G.rbox(.09, .02, .09, .004, 2), 'brass', { p: [0, .5, 0] });
    for (let i = 0; i < 3; i++) {
      const a = i * TAU / 3 + .3, fx = Math.cos(a) * .17, fz = Math.sin(a) * .17;
      b.add(G.sweep(G.curve([[0, .49, 0], [fx * .5, .25, fz * .5], [fx, .01, fz]]), t => .011 - .005 * t, 8, 16), 'walnut');
    }
    b.push({ p: [0, .52, 0], r: [0, 0, 1.0] });
    b.add(G.lathe(G.fillet([[0, -.12], [.012, -.12, .002], [.016, -.11], [.016, -.04], [.02, -.03], [.02, .05], [.024, .06, .002], [.024, .12], [.03, .13, .004], [.03, .17], [.034, .18, .002], [.034, .2], [0, .2]], 4), 22), 'brass', { p: [0, 0, 0] });
    b.pop();
    return b.build('telescope');
  };
  /* an hourglass: two glass bulbs, sand in the lower one, four turned walnut posts and plates */
  S.hourglass = function (o) {
    o = o || {}; const H = o.h || .3, b = B();
    const bulb = [[0, H * .9], [.03, H * .893], [.05, H * .867], [.055, H * .8], [.045, H * .667], [.012, H * .5], [.045, H * .333], [.055, H * .2], [.05, H * .133], [.03, H * .107], [0, H * .1]];
    b.add(G.lathe(bulb, 26), 'glass');
    b.add(G.lathe([[0, H * .1 + .002], [.04, H * .1 + .008], [.05, H * .15], [.028, H * .133], [0, H * .13]], 22), 'parchment');
    b.add(G.sweep(G.curve([[0, H * .5, 0], [0, H * .4, 0], [0, H * .3, 0]]), .0016, 5, 10), 'parchment');
    [[-1, -1], [1, -1], [-1, 1], [1, 1]].forEach(([sx, sz]) => b.add(G.lathe(G.fillet([[0, 0], [.014, 0, .003], [.009, .03], [.009, H - .03], [.014, H, .003], [0, H]], 4), 14), 'walnut', { p: [sx * .08, 0, sz * .08] }));
    b.add(G.rbox(.2, .02, .2, .006, 2), 'walnut', { p: [0, .01, 0] });
    b.add(G.rbox(.2, .02, .2, .006, 2), 'walnut', { p: [0, H - .01, 0] });
    return b.build('hourglass');
  };
  /* reading spectacles lying open on a surface: two brass rims with glass lenses, a bridge and temples */
  S.spectacles = function (o) {
    o = o || {}; const R = o.lens || .0215, y = .0035, gap = .0125, b = B();
    [-1, 1].forEach(s => {
      const cx = s * (R + gap);
      b.add(G.sweep(G.curve(ring(R, 24, (x, z) => [cx + x, y, z]), true), .0017, 6, 48), 'brass');
      b.add(G.ellipsoid(R * .98, .0009, R * .98, 24, 12), 'glass', { p: [cx, y, 0] });
      b.add(G.sweep(G.curve([[s * (2 * R + gap), y, 0], [s * (2 * R + gap + .002), y, .07], [s * (2 * R + gap), y, .14]]), .0011, 5, 14), 'brass');
    });
    b.add(G.sweep(G.curve([[-gap - .001, y, 0], [0, y + .0016, 0], [gap + .001, y, 0]]), .0011, 5, 12), 'brass');
    return b.build('spectacles');
  };
  /* a reading magnifier: walnut handle, brass rim, glass lens tilted on the handle's end */
  S.magnifier = function (o) {
    o = o || {}; const R = o.r || .045, b = B();
    b.add(G.lathe(G.fillet([[0, 0], [.014, 0, .004], [.016, .03], [.014, .07], [.01, .1, .004], [0, .1]], 4), 16), 'walnut');
    b.push({ p: [0, .1, 0], r: [.9, 0, 0] });
    b.add(G.sweep(G.curve([[0, -.03, 0], [0, 0, 0], [0, .05, 0]]), .0055, 6, 6), 'brass');
    b.add(G.sweep(G.curve(ring(R, 36, (x, z) => [x, .05, z]), true), .0035, 6, 60), 'brass');
    b.add(G.ellipsoid(R * .98, .0015, R * .98, 28, 12), 'glass', { p: [0, .05, 0] });
    b.pop();
    return b.build('magnifier');
  };
  /* a pair of bookends (brass-trimmed iron) holding three upright books */
  S.bookends = function (o) {
    o = o || {}; const b = B();
    [-1, 1].forEach(s => {
      const xu = s * .0565;
      b.add(G.rbox(.008, .13, .13, .003, 2), 'iron', { p: [xu, .065, 0] });
      b.add(G.rbox(.053, .006, .13, .002, 2), 'iron', { p: [s * .03, .003, 0] });
      b.add(G.rbox(.012, .012, .13, .004, 2), 'brass', { p: [xu, .006, 0] });
    });
    [[-.035, 'leather', .15, .22], [0, 'velvet', .15, .21], [.035, 'red', .15, .22]].forEach(([x, bind, w, h]) => {
      bookInto(b, { x, y: .006, z: 0, w, h, t: .035, binding: bind, up: true });
    });
    return b.build('bookends');
  };
  /* a sloping reading lectern: walnut column and foot, a tilted desk with a brass rail and an open book */
  S.lectern = function (o) {
    o = o || {}; const b = B();
    b.add(G.lathe(G.fillet([[0, 0], [.18, 0, .012], [.18, .025, .01], [.07, .07, .02], [.04, .12], [.04, .82, .01], [.06, .86, .01], [.06, .92], [0, .92]], 4), 22), 'walnut');
    b.push({ p: [0, .92, 0], r: [.5, 0, 0] });
    b.add(G.rbox(.46, .02, .36, .004, 2), 'walnut', { p: [0, .01, 0] });
    b.add(G.rbox(.46, .03, .02, .004, 2), 'walnut', { p: [0, -.005, .18] });
    b.add(G.rbox(.46, .008, .012, .003, 1), 'brass', { p: [0, .024, .19] });
    openInto(b, { w: .28, h: .2, x: 0, y: .02, z: -.02 });
    b.pop();
    return b.build('lectern');
  };

  return S;
}

window.PackStudy = { install };
})();
