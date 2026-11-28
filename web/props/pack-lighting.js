/* Lighting and metalwork prop pack: 15 props for Wrenhaven, built on the prop kit (web/shared/prop-kit.js).
 *
 * Classic script (works from disk, three.js r128 or newer). Load after prop-kit.js, then install onto the kit's object:
 *   const P = Props.create(THREE, { textureBase: '../../assets/textures/' });
 *   PropsLighting.install(P);                                   // adds the functions below to P
 *   const lamp = P.hangingLantern({ style: 'paper', len: .6 }); // THREE.Group, metres, y up
 *
 * Same conventions as the kit: each prop is a THREE.Group built with the kit's Builder (merged per material, full PBR).
 * Origin: props that stand use the floor; hanging props (lanterns, chandelier, candle wheel, fairy lights) hang from their
 * origin, which is the ceiling hook; wall props (sconce, knocker, latch, hinge, coat rail) use the wall point at the fixing
 * and stick out along +z.
 * Lit props list their light points in g.userData.flames (local [x, y, z]) so a room can drop a point light there.
 * Candles come from the kit's P.candle, which returns a group, so they are attached rather than merged.
 */
(function () {
'use strict';
const TAU = Math.PI * 2, HALF = Math.PI / 2;

function install(P) {
  const T = P.T, B = () => new P.Builder();
  const { lathe, fillet, rbox, sweep, curve, ellipsoid } = P.geo;
  const L = (pts, seg) => lathe(fillet(pts), seg || 24);          // profile bottom to top, outside surface
  const tube = (pts, r, seg) => sweep(curve(pts), r, 8, seg || 12); // rod along points
  const cyl = (rt, rb, h, seg, open) => new T.CylinderGeometry(rt, rb, h, seg || 12, 1, !!open);
  const tor = (R, r, seg) => new T.TorusGeometry(R, r, 8, seg || 24);
  const flame = { color: 0xffd58a, emissive: 0xff9a2a, emissiveIntensity: 2.2, rough: .5 };
  const bulb = { color: 0xfff1cc, emissive: 0xffb247, emissiveIntensity: 1.8, rough: .35 };
  const paper = { color: 0xf1e2b6, rough: .92, emissive: 0x7a4a18, emissiveIntensity: .55 };
  const wicker = { color: 0x9c7a4e, rough: .92, nrm: .6, tile: .25 };
  const lineAt = (i, n) => n === 1 ? 0 : i / (n - 1);

  /* ---- hanging lantern: cage (iron bars), brass (four posts), or paper (ribbed paper drum). origin = hook ---- */
  P.hangingLantern = function (o) {
    o = o || {}; const style = o.style || 'brass', len = o.len === undefined ? .45 : o.len, H = .26, R = style === 'paper' ? .1 : .085;
    const b = B(), yc = -len - H / 2;
    for (let i = 0, y = -.02; y > -len + .01; i++, y -= .028) b.add(tor(.0095, .0022, 8), 'iron', { p: [0, y, 0], r: [0, i % 2 ? HALF : 0, 0] });
    b.add(tor(.011, .0028, 12), 'iron', { p: [0, .004, 0] });
    b.push({ p: [0, yc, 0] });
    b.add(L([[R * 1.22, H / 2 - .012], [R * 1.12, H / 2 + .005], [R * .7, H / 2 + .035], [R * .35, H / 2 + .05], [0, H / 2 + .055]]), style === 'cage' ? 'iron' : 'brass');
    b.add(L([[0, -H / 2 - .02], [R * .35, -H / 2 - .014], [R * .9, -H / 2 - .004], [R * 1.12, -H / 2 + .006]]), style === 'cage' ? 'iron' : 'brass');
    if (style === 'paper') {
      b.add(L([[R * .62, -H / 2], [R * .92, -H * .22], [R, 0], [R * .92, H * .22], [R * .62, H / 2]], 28), paper);
      for (const y of [-H / 2, H / 2]) b.add(tor(R * .66, .0035, 20), 'brass', { p: [0, y, 0], r: [HALF, 0, 0] });
      for (let i = 0; i < 6; i++) { const a = i / 6 * TAU, pts = [];
        for (let k = 0; k <= 4; k++) { const t = k / 4, rad = R * 1.02 * (.62 + .38 * Math.sin(Math.PI * t)); pts.push([Math.cos(a) * rad, -H / 2 + t * H, Math.sin(a) * rad]); }
        b.add(tube(pts, .0022, 6), 'brass'); }
    } else {
      const bars = style === 'cage' ? 6 : 4, rb = style === 'cage' ? .0036 : .0062, mat = style === 'cage' ? 'iron' : 'brass';
      for (let i = 0; i < bars; i++) { const a = i / bars * TAU + .3; b.add(cyl(rb, rb, H, 6), mat, { p: [Math.cos(a) * R, 0, Math.sin(a) * R] }); }
      b.add(cyl(R * .97, R * .97, H, 24, true), 'amber', { p: [0, 0, 0] });
      for (const y of [-H / 2, H / 2]) b.add(tor(R, .0045, 24), mat, { p: [0, y, 0], r: [HALF, 0, 0] });
    }
    b.add(ellipsoid(.024, .036, .024, 16, 12), flame, { p: [0, -.012, 0] });
    b.pop();
    const g = b.build('hanging lantern'); g.userData.flames = [[0, yc - .012, 0]]; g.userData.style = style; return g;
  };

  /* ---- wall sconce: brass back plate, a curled arm and a drip cup holding a candle. origin = plate centre, faces +z ---- */
  P.wallSconce = function (o) {
    o = o || {}; const b = B(), len = o.arm || .13, candle = P.candle({ h: .12, r: .013, seed: o.seed || 3 });
    b.add(rbox(.1, .16, .012, .004, 3), 'brass', { p: [0, 0, .006] });
    b.add(tube([[0, .02, .012], [0, .02, .05], [0, .0, .1], [0, -.04, len]], .0075, 14), 'brass');
    b.add(L([[0, 0], [.022, 0], [.028, .01], [.03, .03], [.024, .05]], 20), 'brass', { p: [0, -.04, len] });
    b.add(ellipsoid(.012, .008, .012, 10, 8), 'brass', { p: [0, -.068, len] });
    candle.position.set(0, -.01, len); b.attach(candle);
    const g = b.build('wall sconce'); const fa = candle.userData.flameAt || [0, .12, 0];
    g.userData.flames = [[fa[0], fa[1] - .01, len + fa[2]]]; return g;
  };

  /* ---- three-light candelabra on a stepped brass foot. origin = floor ---- */
  P.candelabra = function (o) {
    o = o || {}; const b = B(), arm = .16, top = .4, lights = [];
    b.add(L([[0, 0], [.1, 0], [.115, .008], [.1, .02], [.05, .032], [.03, .05], [0, .055]], 28), 'brass');
    b.add(L([[0, .05], [.024, .06], [.012, .1], [.009, .15], [.02, .18], [.01, .21], [.008, .26], [.017, .3], [.009, .34], [.012, .37], [0, .38]], 18), 'brass');
    const cupAt = (x, y, z) => { b.add(L([[0, 0], [.02, 0], [.024, .012], [.02, .03], [.014, .036]], 18), 'brass', { p: [x, y, z] }); };
    b.add(tube([[0, .3, 0], [.05, .33, 0], [.11, .38, 0], [arm, .42, 0]], .0075, 14), 'brass');
    b.add(tube([[0, .3, 0], [-.05, .33, 0], [-.11, .38, 0], [-arm, .42, 0]], .0075, 14), 'brass');
    cupAt(0, top, 0); cupAt(arm, .42, 0); cupAt(-arm, .42, 0);
    [[0, top + .02], [arm, .42 + .02], [-arm, .42 + .02]].forEach(([x, y], i) => { const c = P.candle({ h: .14, r: .012, seed: 20 + i }); c.position.set(x, y, 0); b.attach(c); lights.push([x + (c.userData.flameAt || [0, .14, 0])[0], y + (c.userData.flameAt || [0, .14, 0])[1], 0]); });
    const g = b.build('candelabra'); g.userData.flames = lights; return g;
  };

  /* ---- small chandelier: six arms with candles and glass drops on a brass hub, hung on a chain. origin = hook ---- */
  P.chandelier = function (o) {
    o = o || {}; const len = o.len === undefined ? .6 : o.len, R = .2, y0 = -len, b = B(), flames = [];
    for (let i = 0, y = -.02; y > y0 + .01; i++, y -= .028) b.add(tor(.0095, .0022, 8), 'iron', { p: [0, y, 0], r: [0, i % 2 ? HALF : 0, 0] });
    b.add(L([[0, -.03], [.03, -.02], [.045, 0], [.035, .02], [.02, .05], [.01, .06], [0, .065]], 22), 'brass', { p: [0, y0 - .01, 0] });
    b.add(tor(R, .0055, 40), 'brass', { p: [0, y0 - .03, 0], r: [HALF, 0, 0] });
    for (let i = 0; i < 6; i++) {
      const a = i / 6 * TAU + .2, c = Math.cos(a), s = Math.sin(a), tip = [c * R, y0 - .03, s * R];
      b.add(tube([[c * .03, y0 - .02, s * .03], [c * .12, y0 - .005, s * .12], tip], .0055, 10), 'brass');
      b.add(L([[0, 0], [.02, 0], [.024, .01], [.02, .03], [.014, .036]], 18), 'brass', { p: [tip[0], tip[1] - .002, tip[2]] });
      b.add(ellipsoid(.012, .024, .012, 10, 8), 'glass', { p: [c * R, y0 - .05, s * R] });
      const cd = P.candle({ h: .12, r: .011, seed: 40 + i }); cd.position.set(tip[0], tip[1] + .012, tip[2]); b.attach(cd);
      const fa = cd.userData.flameAt || [0, .12, 0]; flames.push([tip[0] + fa[0], tip[1] + .012 + fa[1], tip[2] + fa[2]]);
    }
    const g = b.build('chandelier'); g.userData.flames = flames; return g;
  };

  /* ---- wrought-iron candle wheel: a flat iron ring with spokes, three chains and eight candles on the rim. origin = hook ---- */
  P.candleWheel = function (o) {
    o = o || {}; const len = o.len === undefined ? .5 : o.len, R = o.r || .28, n = 8, y = -len, b = B(), flames = [];
    for (let i = 0; i < 3; i++) { const a = i / 3 * TAU + .5, c = Math.cos(a), s = Math.sin(a); b.add(tube([[0, 0, 0], [c * R * .5, -len * .5, s * R * .5], [c * R, y, s * R]], .0035, 8), 'iron'); }
    b.add(tor(R, .007, 48), 'iron', { p: [0, y, 0], r: [HALF, 0, 0] });
    b.add(cyl(.03, .03, .04, 12), 'iron', { p: [0, y, 0] });
    for (let i = 0; i < 4; i++) { const a = i / 4 * Math.PI; b.add(rbox(R * 2 - .02, .008, .008, .002, 2), 'iron', { p: [0, y, 0], r: [0, -a, 0] }); }
    for (let i = 0; i < n; i++) { const a = i / n * TAU, c = Math.cos(a), s = Math.sin(a);
      b.add(cyl(.016, .016, .012, 10), 'iron', { p: [c * R, y + .002, s * R] });
      const cd = P.candle({ h: .09, r: .011, seed: 60 + i }); cd.position.set(c * R, y + .012, s * R); b.attach(cd);
      const fa = cd.userData.flameAt || [0, .09, 0]; flames.push([c * R + fa[0], y + .012 + fa[1], s * R + fa[2]]); }
    const g = b.build('candle wheel'); g.userData.flames = flames; return g;
  };

  /* ---- fire-iron stand with a poker, tongs and shovel hung on a top bar. origin = floor, tools lean toward +z ---- */
  P.pokerSet = function (o) {
    o = o || {}; const b = B(), top = .6;
    b.add(rbox(.2, .02, .12, .006, 2), 'iron', { p: [0, .01, 0] });
    [-.08, .08].forEach(x => { b.add(cyl(.008, .008, top, 10), 'iron', { p: [x, top / 2 + .01, 0] }); b.add(ellipsoid(.013, .013, .013, 10, 8), 'brass', { p: [x, top + .03, 0] }); });
    b.add(rbox(.2, .02, .02, .008, 2), 'iron', { p: [0, top, 0] });
    b.add(tube([[-.045, top, 0], [-.04, .35, .07], [-.03, .04, .13]], .0068, 10), 'iron');
    b.add(ellipsoid(.011, .016, .011, 10, 8), 'brass', { p: [-.045, top + .012, 0] });
    b.add(tube([[-.003, top, -.004], [.0, .36, .06], [.012, .1, .12]], .0036, 8), 'iron');
    b.add(tube([[.003, top, .004], [.006, .36, .064], [.02, .1, .124]], .0036, 8), 'iron');
    b.add(ellipsoid(.009, .014, .009, 8, 6), 'brass', { p: [0, top + .016, 0] });
    b.add(tube([[.05, top, 0], [.06, .3, .08], [.07, .2, .14]], .0062, 10), 'iron');
    b.add(rbox(.07, .006, .09, .003, 2), 'iron', { p: [.075, .14, .17], r: [-.45, 0, 0] });
    b.add(ellipsoid(.011, .016, .011, 10, 8), 'brass', { p: [.05, top + .014, 0] });
    const g = b.build('poker set'); return g;
  };

  /* ---- log basket: wicker weave with a handle and seven logs. origin = floor ---- */
  P.logBasket = function (o) {
    o = o || {}; const b = B(), rad = y => .14 + .065 * (y / .3);
    b.add(L([[.12, 0], [.14, .02], [.18, .14], [.2, .26], [.205, .3]], 28), wicker);
    b.add(L([[.11, .012], [.13, .02], [.17, .14], [.19, .26], [.195, .3]], 28), wicker, { r: [0, 0, 0] });
    [.05, .11, .17, .23, .28].forEach(y => b.add(tor(rad(y) + .004, .0055, 36), wicker, { p: [0, y, 0], r: [HALF, 0, 0] }));
    for (let i = 0; i < 12; i++) { const a = i / 12 * TAU; b.add(tube([0, .0, .1, .2, .3].map(y => [Math.cos(a) * (rad(y) + .002), y, Math.sin(a) * (rad(y) + .002)]), .0042, 6), wicker); }
    b.add(tor(.205, .008, 36), wicker, { p: [0, .3, 0], r: [HALF, 0, 0] });
    b.add(tube([[-.205, .29, 0], [-.2, .42, 0], [0, .5, 0], [.2, .42, 0], [.205, .29, 0]], .0085, 12), 'darkwood');
    const logs = [[-.06, .06, .03], [.05, .06, -.02], [0, .1, .0], [-.03, .14, .04], [.04, .14, -.01], [-.06, .19, .0], [.02, .19, .03]];
    logs.forEach(([x, y, z], i) => { const yaw = i * 1.7 + .3, lenL = .24 + (i % 3) * .02; b.add(cyl(.035, .035, lenL, 12), 'bark', { p: [x, y, z], r: [0, yaw, HALF] }); });
    return b.build('log basket');
  };

  /* ---- brass hand bell with a clapper and a loop handle. origin = floor, mouth down ---- */
  P.brassBell = function (o) {
    o = o || {}; const b = B();
    b.add(L([[.072, 0], [.07, .012], [.055, .06], [.035, .1], [.02, .13], [.012, .145], [0, .152]], 32), 'brass');
    b.add(tor(.072, .0042, 32), 'brass', { p: [0, .003, 0], r: [HALF, 0, 0] });
    b.add(tube([[0, .036, 0], [0, .055, 0]], .0035, 6), 'iron');
    b.add(ellipsoid(.012, .012, .012, 12, 10), 'iron', { p: [0, .03, 0] });
    b.add(ellipsoid(.009, .009, .009, 12, 10), 'brass', { p: [0, .152, 0] });
    b.add(tor(.018, .0045, 16), 'brass', { p: [0, .172, 0] });
    return b.build('brass bell');
  };

  /* ---- coat hook rail: a walnut rail on a board with five brass hooks. origin = floor at the wall ---- */
  P.coatRack = function (o) {
    o = o || {}; const b = B(), y = 1.7, hooks = o.hooks || 5;
    b.add(rbox(1.2, .3, .02, .008, 3), 'walnut', { p: [0, y - .04, .01] });
    b.add(rbox(1.1, .03, .03, .01, 3), 'walnut', { p: [0, y + .04, .035] });
    for (let i = 0; i < hooks; i++) { const x = -.45 + .9 * lineAt(i, hooks);
      b.add(sph(.014), 'brass', { p: [x, y + .04, .035] });
      b.add(tube([[x, y + .04, .05], [x, y + .04, .12], [x, y + .005, .14], [x, y - .02, .12]], .0065, 10), 'brass'); }
    return b.build('coat rail');
  };
  function sph(r) { return new T.SphereGeometry(r, 12, 10); }

  /* ---- door knocker: a brass plate with a boss, a ring that drops onto a strike plate. origin = plate centre ---- */
  P.doorKnocker = function (o) {
    o = o || {}; const b = B();
    b.add(rbox(.1, .14, .008, .003, 3), 'brass', { p: [0, 0, .004] });
    b.add(L([[0, 0], [.014, 0], [.016, .004], [.01, .012], [0, .014]], 18), 'brass', { p: [0, .02, .008], r: [HALF, 0, 0] });
    b.add(tor(.034, .0045, 28), 'brass', { p: [0, -.01, .03] });
    b.add(rbox(.04, .012, .006, .002, 2), 'brass', { p: [0, -.058, .006] });
    return b.build('door knocker');
  };

  /* ---- butt hinge: two leaves, five knuckles and a pin, screwed on. origin = centre of the pin, leaves face +z ---- */
  P.hinge = function (o) {
    o = o || {}; const fin = o.finish === 'brass' ? 'brass' : 'iron', b = B();
    for (let i = 0; i < 5; i++) b.add(cyl(.0045, .0045, .025, 8), fin, { p: [0, -.05 + i * .025, 0] });
    b.add(rbox(.045, .12, .0016, .0006, 2), fin, { p: [-.0225, 0, 0] });
    b.add(rbox(.045, .12, .0016, .0006, 2), fin, { p: [.0225, 0, 0] });
    b.add(cyl(.0018, .0018, .15, 6), 'iron', { p: [0, 0, 0] });
    [[-.03, .04], [-.03, -.04], [.03, .04], [.03, -.04]].forEach(([x, y]) => b.add(cyl(.0034, .0034, .002, 6), 'brass', { p: [x, y, .0009], r: [HALF, 0, 0] }));
    return b.build('hinge');
  };

  /* ---- thumb latch: an iron back plate, pivot boss and a thumb lever with a pad. origin = plate centre, faces +z ---- */
  P.latch = function (o) {
    o = o || {}; const b = B();
    b.add(rbox(.07, .2, .008, .003, 3), 'iron', { p: [0, 0, .004] });
    b.add(cyl(.01, .01, .006, 14), 'iron', { p: [0, .04, .012], r: [HALF, 0, 0] });
    b.add(tube([[-.005, .04, .014], [.01, .04, .04], [.02, .03, .075], [.02, .012, .092]], .0048, 12), 'iron');
    b.add(rbox(.04, .02, .012, .004, 2), 'iron', { p: [.02, .0, .094] });
    b.add(rbox(.012, .09, .006, .002, 2), 'iron', { p: [0, -.05, .011] });
    return b.build('thumb latch');
  };

  /* ---- key ring with three keys lying flat on the table. origin = centre of the ring ---- */
  P.keyRing = function (o) {
    o = o || {}; const b = B();
    b.add(tor(.024, .0026, 10, 40), 'brass', { p: [0, .0026, 0], r: [HALF, 0, 0] });
    [[.4, 0], [2.2, 1], [4.0, 2]].forEach(([yaw, k]) => {
      b.push({ p: [0, .0018, 0], r: [0, yaw, 0] });
      b.add(tor(.0065, .0014, 8, 16), 'brass', { p: [.03, 0, 0], r: [HALF, 0, 0] });
      b.add(cyl(.0014, .0014, .05, 6), 'brass', { p: [.06 + k * .002, 0, 0], r: [0, 0, HALF] });
      b.add(rbox(.018, .0028, .0055, .0009, 1), 'brass', { p: [.094 + k * .002, 0, 0] });
      b.add(rbox(.003, .0025, .0022, .0006, 1), 'brass', { p: [.086 + k * .002, .0028, .0015] });
      b.add(rbox(.003, .0025, .0022, .0006, 1), 'brass', { p: [.1 + k * .002, .0028, -.0015] });
      b.pop();
    });
    return b.build('key ring');
  };

  /* ---- horseshoe charm: an iron shoe with six nail holes and a brass loop, hung upright. origin = centre of the shoe ---- */
  P.horseshoe = function (o) {
    o = o || {}; const R = .026, a0 = HALF + .45, a1 = HALF - .45 + TAU, pts = [], b = B();
    for (let k = 0; k <= 24; k++) { const t = a0 + (a1 - a0) * k / 24; pts.push([Math.cos(t) * R, Math.sin(t) * R * .92, 0]); }
    b.add(sweep(curve(pts), .0036, 8, 60), 'iron');
    [3, 6, 9, 15, 18, 21].forEach(k => { const t = a0 + (a1 - a0) * k / 24; b.add(cyl(.0011, .0011, .002, 6), 'black', { p: [Math.cos(t) * R, Math.sin(t) * R * .92, .0034], r: [HALF, 0, 0] }); });
    b.add(tor(.005, .0016, 14), 'brass', { p: [0, R * .92 + .009, 0] });
    return b.build('horseshoe');
  };

  /* ---- hanging fairy lights: a sagging wire with bulbs and a socket on each, between two hooks. origin = left hook ---- */
  P.fairyLights = function (o) {
    o = o || {}; const span = o.span || 2.4, sag = o.sag === undefined ? .18 : o.sag, n = o.n || 14, b = B(), pts = [], flames = [];
    const drop = t => -sag * 4 * t * (1 - t);
    for (let k = 0; k <= 30; k++) { const t = k / 30; pts.push([t * span, drop(t), 0]); }
    b.add(sweep(curve(pts), .0022, 6, 40), 'black');
    for (let i = 0; i < n; i++) { const t = (i + .5) / n, x = t * span, y = drop(t) - .03;
      b.add(ellipsoid(.009, .013, .009, 8, 6), bulb, { p: [x, y, 0] });
      b.add(cyl(.004, .004, .008, 6), 'black', { p: [x, y + .012, 0] });
      flames.push([x, y, 0]); }
    b.add(tor(.008, .002, 10), 'iron', { p: [0, 0, 0] });
    b.add(tor(.008, .002, 10), 'iron', { p: [span, 0, 0] });
    const g = b.build('fairy lights'); g.userData.flames = flames; return g;
  };

  return ['hangingLantern', 'wallSconce', 'candelabra', 'chandelier', 'candleWheel', 'pokerSet', 'logBasket',
    'brassBell', 'coatRack', 'doorKnocker', 'hinge', 'latch', 'keyRing', 'horseshoe', 'fairyLights'].filter(k => typeof P[k] === 'function');
}

window.PropsLighting = { install };
})();
