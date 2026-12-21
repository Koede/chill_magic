/* The Study (design bible 5.2): 6.4 x 7 m (the bible's 6 x 7), 3.6 m ceiling, second floor south. Rebuilt roomy (21 Dec 2026): the work corner (shelves, desk, cabinet) keeps its place in the north-west; the hearth wall, the sea window and the Rain Room door each got their own room to breathe, with a round compass rug between them.
 * Plan coordinates: x east, z south (the sea window is on the south wall). North is -z.
 */
(async function () {
'use strict';
const A = Cozy.create({
  title: 'The Study',
  intro: 'Your sanctum over the sea. Walnut shelves with a rolling ladder, a partners’ desk that opens for two, armchairs that swivel between the fire and the window, and rain on the glass. Everything that looks like it moves, does.',
  where: 'The Study · second floor, south',
  start: { x: 0.95, z: 0.7, yaw: -2.2 }, bounds: [0, 0, 6.4, 7], soundRoom: 'study', ambienceRoom: 'study',
});
if (!A) return;
Cozy.props(A);
const T = A.T, scene = A.scene, rnd = A.rnd, rr = A.rr, lerp = A.lerp;
await A.loadModels(['stub1', 'stub2', 'stub3', 'inkwell', 'letter', 'journal', 'piperack', 'tin', 'pipe', 'kettle', 'teapot', 'teacup', 'carafe', 'chamberstick', 'oillamp', 'postcards', 'bookstack']);
A.makeEnv(0xffa860, 0x8fa6c8);

const W = 6.4, D = 7, H = 3.6, HX = W - 5, WX = W / 2;   // HX: how far the hearth wall moved east; WX: the sea window's middle
const S = A.state; // everything that can change
Object.assign(S, { mode: 'work', fire: .5, fireKick: 0, ladderEnd: 0, desk: false, chair2: false, hammock: false, cart: false, cabinet: false, gramo: false, plays: 0, lamp: true, panel: false, hidden: false, rainDoor: false });

/* ---------- materials ---------- */
const floorM = A.mat('old_wood_floor', { tile: 1.5, color: 0xd2bba0 });
const plaster = A.mat('limewash_plaster', { tile: 1.8, color: 0x9fb8b0 });   // a bold pick: dusk verdigris limewash, not the usual ivory
const walnut = A.mat('walnut_veneer', { tile: 1.0, color: 0x8a6a52 });
const darkwood = A.mat('dark_wood', { tile: 1.0, color: 0x9a7a62 });
const beamM = A.mat('cedar_rafter', { tile: 1.2, color: 0x4a3426 });
const slate = A.mat('castle_wall_slates', { tile: 1.1, color: 0x808690 });
const oxblood = A.mat('leather_red_02', { tile: .5, color: 0xe8b8a8, rough: .5 });
const brass = A.mat('brass_aged', { tile: .3, metal: .9, rough: .36 });
const teal = A.mat('moss_velvet', { tile: .4, color: 0x5f9a98, rough: .95 });
const greenLeather = A.mat('brown_leather', { tile: .35, color: 0x4f7a58, rough: .6 });
const rugM = A.mat('wool_rug', { tile: 1.3, color: 0x7a5648 });
const black = A.mat(0x1a1612, { rough: .5 });

/* ---------- shell ---------- */
A.box(W, .1, D, floorM, W / 2, -.05, D / 2);
A.box(W + .6, .12, D + .6, plaster, W / 2, H + .06, D / 2);
const wallM = plaster;
// the north door and the window. Everything else is solid.
A.wall({ ax: 'x', at: -.15, a: -.3, b: W + .3, h: H, t: .3, mat: wallM, ops: [{ at: .5, w: .9, y0: 0, y1: 2.15 }] });
A.wall({ ax: 'x', at: D + .15, a: -.3, b: W + .3, h: H, t: .3, mat: wallM, ops: [{ at: WX - .9, w: 1.8, skip: true }] });
A.archWindow({ ax: 'x', at: D + .15, a: WX - .9, b: WX + .9, h: H, t: .3, mat: wallM, pointed: true, hole: { x0: WX - .78, x1: WX + .78, y0: .5, ySpring: 2.35, yTop: 3.2 } });
A.wall({ ax: 'z', at: W + .15, a: -.3, b: D + .3, h: H, t: .3, mat: wallM });
A.wall({ ax: 'z', at: -.15, a: -.3, b: D + .3, h: H, t: .3, mat: wallM, ops: [{ at: 4.35, w: .75, y0: 0, y1: 2.15 }] });
// walnut panelling to waist height
function panel(ax, at, a, b, dir, gaps) {
  let cur = a; (gaps || []).concat([[b, b]]).forEach(g => { const s = cur, e = g[0]; if (e - s > .02) {
    if (ax === 'x') { A.box(e - s, 1.1, .05, walnut, (s + e) / 2, .55, at + dir * .025); A.box(e - s, .06, .08, darkwood, (s + e) / 2, 1.13, at + dir * .04); }
    else { A.box(.05, 1.1, e - s, walnut, at + dir * .025, .55, (s + e) / 2); A.box(.08, .06, e - s, darkwood, at + dir * .04, 1.13, (s + e) / 2); } } cur = g[1]; });
}
panel('x', 0, 0, W, 1, [[.5, 1.4]]);
panel('x', D, 0, W, -1, [[WX - .9, WX + .9]]);
panel('z', W, 0, D, -1, [[1.65, 3.3]]);
panel('z', 0, 0, D, 1, [[4.35, 5.1]]);
// beams, along z. Brass hooks at x = 1.0 and 3.4 for the hammock.
[1.0, 2.2, 3.4, 4.6, 5.8].forEach(x => A.box(.22, .28, D, beamM, x, H - .14, D / 2));
[1.0, 3.4].forEach(x => { A.cyl(.02, .02, .08, brass, x, H - .32, 1.5, 8); A.sph(.03, brass, x, H - .38, 1.5); });

/* ---------- doors ---------- */
function door(o) { // leaf with a pivot at its hinge edge; ax 'x': wall along x at z=at
  const g = A.grp(0, 0, 0), leaf = A.grp(0, 0, 0, g); const mid = A.box(o.w - .06, o.h - .04, .05, o.mat, (o.w - .06) / 2 + .02, o.h / 2, 0, leaf);
  [.35, 1.1, 1.8].forEach(y => A.box(o.w - .1, .02, .055, A.mat(o.trim || 0x2a1f16), (o.w - .06) / 2 + .02, y, 0, leaf));
  A.sph(.035, brass, o.w - .12, 1.0, .06, leaf); A.sph(.035, brass, o.w - .12, 1.0, -.06, leaf);
  g.position.set(o.hx, 0, o.hz); if (o.ax === 'z') g.rotation.y = -Math.PI / 2 * (o.sign || 1);
  return { g, leaf, mid };
}
const northDoor = door({ ax: 'x', hx: .5, hz: -.15, w: .9, h: 2.15, mat: A.mat('wooden_panels', { tile: .8, color: 0x9a8070 }) });
const nd = A.solid(.5, -.3, 1.4, 0);
let ndOpen = false;
A.use({ id: 'door-gallery', obj: northDoor.g, label: 'open the door to the gallery', act() {
  if (ndOpen) return; ndOpen = true; A.sfx('foley/door_creak_open', .6);
  A.to(northDoor.leaf, { rotation: { y: -1.25 } }, .9, null);
  A.go('../library/index.html?from=study', 'The gallery door sticks. Past it the library gallery isn’t finished yet.', 1200);
  setTimeout(() => { if (!A.busy) { A.to(northDoor.leaf, { rotation: { y: 0 } }, .9, () => { ndOpen = false; }); } else ndOpen = false; }, 3600);
} });

/* ---------- walnut shelves and the rolling ladder (west wall) ---------- */
A.box(.42, 3.4, .06, walnut, .21, 1.7, .3);   // end panel north
A.box(.42, 3.4, .06, walnut, .21, 1.7, 4.0);  // end panel south
A.box(.03, 3.4, 3.7, darkwood, .035, 1.7, 2.15); // back
const rows = [.35, .8, 1.25, 1.7, 2.15, 2.6, 3.05];
rows.forEach(y => A.box(.4, .035, 3.7, walnut, .21, y, 2.15));
[0, 1, 2, 3, 4, 5].forEach(i => { // half empty: books fill about two thirds of each shelf
  const y = rows[i] + .0175, n = [[.38, 1.5], [1.9, 1.1], [3.2, .72]]; const spans = i % 2 ? [[.4, 1.9], [2.6, 1.2]] : [[.4, 1.0], [1.8, 1.3], [3.3, .65]];
  spans.forEach(s => A.bookRow({ x: .06, y, z: s[0], len: s[1], axis: 'z', face: 1, hMax: .36 }));
});
A.flushBooks();
A.solid(0, .25, .42, 4.05);
// the ladder rolls on a brass rail at the top
A.box(.04, .04, 3.6, brass, .46, 3.12, 2.15);
const ladder = A.grp(0, 0, .5);
[-.22, .22].forEach(dz => { const r = A.box(.035, 3.2, .035, A.mat('walnut_veneer', { tile: .5, color: 0x8a6a52 }), .62, 1.55, dz, ladder); r.rotation.z = -.1; });
for (let i = 0; i < 8; i++) { const y = .4 + i * .36; const b = A.cyl(.014, .014, .46, brass, .62 - (y / 3.1) * .31 + .02, y, 0, 8, ladder); b.rotation.x = Math.PI / 2; }
A.cyl(.04, .04, .05, brass, .46, 3.12, -.22, 10, ladder).rotation.x = Math.PI / 2; A.cyl(.04, .04, .05, brass, .46, 3.12, .22, 10, ladder).rotation.x = Math.PI / 2;
A.proxy(.8, 3.2, .6, .6, 1.6, 0, ladder);
A.use({ id: 'ladder', obj: ladder, label: () => S.ladderEnd ? 'roll the ladder back north' : 'roll the ladder along the shelves', act() {
  S.ladderEnd = S.ladderEnd ? 0 : 1; A.sfx('castle/beam_creak_1', .35); A.to(ladder, { position: { z: S.ladderEnd ? 3.5 : .5 } }, 2.1, null);
  A.note('The ladder runs smoothly on its brass rail.', 'Half the shelves are empty on purpose: they are waiting for the books you bring.'); } });

/* ---------- the hearth (east wall) ---------- */
const fireL = A.pt(0xff8a3c, 1.5, 8, (4.4 + HX), .6, 2.45, true);
A.flicker(fireL, .18, 9);
A.box(.5, .1, 1.5, slate, (4.75 + HX), .05, 2.45);                 // hearthstone slab
A.box(.45, 1.2, .35, slate, (4.775 + HX), .6, 1.775);            // left pillar
A.box(.45, 1.2, .35, slate, (4.775 + HX), .6, 3.125);            // right pillar
A.box(.45, 2.4, 1.4, slate, (4.775 + HX), 2.4, 2.45);            // breast over the opening up to the ceiling
A.box(.05, 1.2, .95, A.mat(0x14100d), (4.97 + HX), .6, 2.45);   // soot-dark back
A.box(.55, .06, 1.7, A.mat('dark_wood', { tile: .8, color: 0xa88868 }), (4.72 + HX), 1.24, 2.45); // oak mantel
A.solid(4.3 + HX, 1.6, W, 3.3);
const logM = A.mat(0x3a2a1c, { rough: .95 });
[[2.3, .22], [2.6, .22], [2.45, .34]].forEach(([z, y], i) => { const l = A.cyl(.06, .065, .8, logM, (4.78 + HX), y, z, 8); l.rotation.x = Math.PI / 2; l.rotation.z = (i - 1) * .06; });
const embers = A.box(.5, .05, .8, A.mat(0xff5a1a, { emissive: 0xff4a10, eI: 1.6, rough: .9 }), (4.78 + HX), .1, 2.45);
const flames = [2.2, 2.45, 2.7].map((z, i) => A.flame((4.8 + HX), .18, z, .42 - i % 2 * .06, .6, scene));
const fireGlow = A.glow((4.7 + HX), .45, 2.45, 1.2, 0xff8a3c);
A.cyl(.012, .012, .5, black, (4.72 + HX), 1.0, 2.9, 8).rotation.x = Math.PI / 2; // crane arm for the kettle
let kettle = A.mdl('kettle', { h: .2 }, (4.62 + HX), .72, 2.9, 0);
if (!kettle) { kettle = A.grp((4.62 + HX), .72, 2.9); A.lathe([[0, 0], [.09, 0], [.11, .08], [.07, .17], [0, .17]], A.mat('copper_hammered', { tile: .3, metal: .9, rough: .4 }), 0, 0, 0, 16, kettle); }
A.cyl(.004, .004, .3, black, (4.62 + HX), .9, 2.9, 5);
// candle stubs on the mantel
[[(4.62 + HX), 1.27, 1.95], [(4.7 + HX), 1.27, 2.2], [(4.66 + HX), 1.27, 3.0]].forEach(([x, y, z], i) => A.candle(x, y, z, { h: .06 + i * .02 }));
// poker and tongs
A.cyl(.008, .008, .7, black, (4.45 + HX), .35, 3.18, 6); A.cyl(.008, .008, .7, black, (4.45 + HX), .35, 3.26, 6);
A.use({ id: 'fire', obj: [embers, flames[1]], dist: 3, label: () => S.fire > 1 ? 'the fire is roaring' : 'stoke the fire', act() {
  S.fireKick = 6; A.sfx('fire/fire_ignite_whoosh', .5); A.sfx('fire/log_settle', .4);
  A.note('You turn the logs with the poker. Sparks go up the flue.', 'The hearth is smaller than the library’s, but it was built to be sat beside.'); } });
// the kettle can be used too
A.use({ id: 'kettle', obj: kettle, label: 'listen to the copper kettle', act() { A.sfx('tea/kettle_boil_whistle', .4); A.note('The kettle on its hook is just on the boil.'); } });

/* ---------- wingback armchairs (swivel between the window and the fire) ---------- */
const KIT = (function () { try { return window.Props ? window.Props.create(T, {}) : null; } catch (e) { return null; } })();
function wingback(burn) {
  if (KIT) { const g = A.grp(0, 0, 0); g.add(KIT.wingback({ fabric: 'velvet', tint: 0x7a2e34, wood: 'darkwood' }));
    if (burn) { const m = A.plane(.12, .09, A.mat(0x1c1410, { rough: 1 }), -.335, .562, .05, 0, g); m.rotation.x = -Math.PI / 2; }
    return g; }
  const g = A.grp(0, 0, 0), leg = A.mat('dark_wood', { tile: .4, color: 0x6a4a36 });
  [[-.3, -.28], [.3, -.28], [-.3, .28], [.3, .28]].forEach(([x, z]) => A.cyl(.03, .02, .16, leg, x, .08, z, 8, g));
  A.box(.7, .22, .66, oxblood, 0, .27, 0, g);                          // frame
  A.cushion(.56, .14, .54, oxblood, 0, .45, .05, g);                    // seat cushion
  A.box(.74, .92, .14, oxblood, 0, .82, -.29, g);                       // back
  [-.36, .36].forEach(sx => { A.box(.12, .5, .64, oxblood, sx, .55, 0, g); A.box(.1, .72, .16, oxblood, sx * .97, .9, -.24, g); }); // arms and wings
  [-.36, .36].forEach(sx => { for (let i = 0; i < 9; i++) A.sph(.012, brass, sx * (1.02), .35, .3 - i * .075, g, 6, 4); });
  if (burn) { const b = A.plane(.12, .09, A.mat(0x1c1410, { rough: 1 }), -.425, .81, .1, -Math.PI / 2, g); b.rotation.x = -Math.PI / 2; b.rotation.set(-Math.PI / 2, 0, 0); b.position.set(-.36, .811, .12); b.rotation.order = 'YXZ'; }
  return g;
}
const chairA = wingback(true), chairB = wingback(false); scene.add(chairA, chairB);
const solA = A.solidC(4.6, 1.6, .8, .8), solB = A.solidC(4.6, 3.15, .8, .8);   // the chairs sit nearer the hearth now
function chairPose(mode, instant) {
  const poses = mode === 'fire'
    ? { A: { x: 5.0, z: 1.6, yaw: Math.PI / 2 }, B: { x: 5.0, z: 3.15, yaw: Math.PI / 2 } }
    : { A: { x: 4.6, z: 1.6, yaw: -.31 }, B: { x: 4.6, z: 3.15, yaw: -.49 } };
  [['A', chairA, solA], ['B', chairB, solB]].forEach(([k, c, sol]) => { const p = poses[k];
    if (instant) { c.position.set(p.x, 0, p.z); c.rotation.y = p.yaw; sol.x0 = p.x - .4; sol.x1 = p.x + .4; return; }
    A.to(c, { position: { x: p.x, z: p.z }, rotation: { y: p.yaw } }, 1.4, () => { sol.x0 = p.x - .4; sol.x1 = p.x + .4; sol.z0 = p.z - .4; sol.z1 = p.z + .4; }); });
}
chairPose('window', true);
S.chairs = 'window';
function swivel() { S.chairs = S.chairs === 'window' ? 'fire' : 'window'; chairPose(S.chairs); A.sfx('foley/rocking_chair_creak_', .3, 3);
  A.note(S.chairs === 'fire' ? 'Both chairs swivel round to face the hearth.' : 'The chairs turn back to the sea window.', 'The left chair has a burn on its arm from a spell lesson gone wrong.'); }
A.use({ id: 'chairs', obj: [chairA, chairB], label: () => S.chairs === 'window' ? 'swivel the armchairs to the fire' : 'swivel the armchairs to the window', act: swivel });

/* ---------- brass drinks cart ---------- */
const CART_HOME = { x: 5.6, z: 6.15 };
const cart = A.grp(CART_HOME.x, 0, CART_HOME.z);
[-.18, .18].forEach(x => [-.28, .28].forEach(z => { const w = A.cyl(.045, .045, .03, black, x, .045, z, 14, cart); w.rotation.z = Math.PI / 2; }));
[[-.22, -.3], [.22, -.3], [-.22, .3], [.22, .3]].forEach(([x, z]) => A.cyl(.012, .012, .8, brass, x, .45, z, 8, cart));
A.box(.5, .02, .7, brass, 0, .14, 0, cart); A.box(.5, .02, .7, brass, 0, .6, 0, cart);
A.box(.5, .025, .02, brass, 0, .84, .31, cart);
A.box(.02, .24, .02, brass, -.24, .72, .32, cart); A.box(.02, .24, .02, brass, .24, .72, .32, cart);
const dec = [0xc07a2a, 0x8a2a2a, 0x9a8a60].map((c, i) => { const g = A.grp(-.12 + i * .12, .62, -.15, cart);
  A.lathe([[0, 0], [.04, 0], [.045, .05], [.02, .14], [.018, .2], [.024, .21], [0, .21]], new T.MeshStandardMaterial({ color: c, transparent: true, opacity: .55, roughness: .08, metalness: .1 }), 0, 0, 0, 12, g); return g; });
A.cup(.12, .62, .12, 0xeee6d8, cart); A.cup(.02, .62, .2, 0xe8e0d0, cart);
const cartKettle = A.grp(-.1, .62, .12, cart); /* on the top shelf, where you can see it to pour */ A.lathe([[0, 0], [.06, 0], [.075, .05], [.04, .11], [0, .11]], A.mat('copper_hammered', { tile: .3, metal: .9, rough: .4 }), 0, 0, 0, 14, cartKettle);
const cartSol = A.solidC(CART_HOME.x, CART_HOME.z, .6, .8);
A.use({ id: 'cart', obj: cart, label: () => S.cart ? 'push the cart back to its corner' : 'roll the drinks cart to the fire', act() {
  S.cart = !S.cart; A.sfx('foley/cloth_sheets_1', .12); A.sfx('tea/cup_clink_1', .4);
  const goal = S.cart ? { x: 5.0, z: 2.45, ry: Math.PI / 2 } : { x: CART_HOME.x, z: CART_HOME.z, ry: 0 };
  A.to(cart, { position: { x: goal.x, z: goal.z }, rotation: { y: goal.ry } }, 1.8, () => { cartSol.x0 = goal.x - (S.cart ? .4 : .3); cartSol.x1 = goal.x + (S.cart ? .4 : .3); cartSol.z0 = goal.z - (S.cart ? .3 : .4); cartSol.z1 = goal.z + (S.cart ? .3 : .4); });
  A.note(S.cart ? 'The cart rolls out between the armchairs, glasses chiming.' : 'The cart settles back by the window seat.', 'Decanters of something amber, and a spirit-lamp kettle.'); } });
A.use({ id: 'cart-tea', obj: cartKettle, label: 'pour a cup of tea', dist: 2.6, act() { A.sfx('tea/tea_pour', .6); setTimeout(() => A.sfx('tea/cup_clink_2', .4), 900);
  A.note('You pour a cup of tea, still hot.', 'Elenwë says it is never the cart’s fault when it is cold.'); } });

/* ---------- the partners' desk ---------- */
const desk = A.grp(2.2, 0, 3.675);
A.box(1.7, .05, .85, A.mat('walnut_veneer', { tile: .6, color: 0x84624a }), 0, .75, 0, desk);
A.box(1.5, .006, .66, greenLeather, 0, .776, 0, desk);
[-.62, .62].forEach(x => { A.box(.46, .72, .78, A.mat('walnut_veneer', { tile: .7, color: 0x7a5a44 }), x, .36, 0, desk);
  [.12, .36, .6].forEach(y => [-1, 1].forEach(s => { A.box(.4, .21, .018, A.mat('walnut_veneer', { tile: .5, color: 0x8a6a52 }), x, y, s * .4, desk); A.box(.1, .012, .018, brass, x, y + .02, s * .418, desk); })); });
const leaves = [-1, 1].map(s => { const l = A.box(.32, .04, .8, A.mat('walnut_veneer', { tile: .5, color: 0x84624a }), s * .62, .715, 0, desk); l.userData.side = s; return l; });
const deskSol = A.solid(1.35, 3.25, 3.05, 4.1);
const hiddenDrawer = A.box(.6, .07, .45, A.mat('walnut_veneer', { tile: .5, color: 0x7a5a44 }), 0, .64, .4, desk);
A.box(.58, .004, .43, A.mat(0xe6dcc0), 0, .676, .4, desk).visible = false;
const hiddenLetter = A.mdl('letter', { w: .22 }, 2.2, .72, 4.05, .2); if (hiddenLetter) hiddenLetter.visible = false;
// things on the desk
const lampG = A.grp(1.7, .78, 3.5);
A.cyl(.08, .09, .03, brass, 0, .015, 0, 16, lampG); A.cyl(.012, .012, .3, brass, 0, .18, 0, 8, lampG);
const shade = new T.Mesh(new T.CylinderGeometry(.07, .12, .1, 18, 1, true), new T.MeshStandardMaterial({ color: 0x2f7d4f, emissive: 0x2f9d5f, emissiveIntensity: .8, side: T.DoubleSide, roughness: .4 }));
shade.position.y = .34; lampG.add(shade);
const lampL = A.pt(0x9fe0a8, .9, 4.2, 1.7, 1.2, 3.5, false); A.flicker(lampL, .02, 3);
A.cyl(.004, .004, .1, brass, .08, .2, 0, 6, lampG);
A.use({ id: 'lamp', obj: lampG, label: () => S.lamp ? 'pull the lamp chain (off)' : 'pull the lamp chain (on)', act() { S.lamp = !S.lamp; A.sfx('candle/wick_catch', .25); } });
const ink = A.mdl('inkwell', { h: .1 }, 2.75, .78, 3.5, .4);
const letterD = A.mdl('letter', { w: .24 }, 2.35, .782, 3.55, -.3);
if (letterD) A.use({ id: 'letter', obj: letterD, label: 'read the unfinished letter', act() { A.page('<h2>A letter to no one in particular</h2><p>Dear —</p><p>I have started this four times and each time the rain starts before I finish the first line. The sea has gone the colour of a pewter plate. I think that is what you would have wanted me to tell you.</p><p>I don’t know who you are yet. But the fire is lit, and there is a chair by it, and if you are reading this then you came in out of the weather, which is the best thing anyone can do in</p><small>The letter stops here. The paper has a cup ring on it.</small>'); } });
const ring = A.plane(.09, .09, new T.MeshBasicMaterial({ color: 0x3a2a1c, transparent: true, opacity: .35 }), 2.95, .783, 3.9, 0); ring.rotation.x = -Math.PI / 2;
ring.material = new T.MeshBasicMaterial({ map: A.canvasTex(64, 64, (g) => { g.strokeStyle = 'rgba(60,35,20,.5)'; g.lineWidth = 5; g.beginPath(); g.arc(32, 32, 24, 0, 7); g.stroke(); }), transparent: true, depthWrite: false });
const quills = A.grp(1.5, .78, 3.55); A.cyl(.03, .035, .09, A.mat(0x5a3a2a, { rough: .7 }), 0, .045, 0, 10, quills);
for (let i = 0; i < 3; i++) { const q = A.cyl(.004, .004, .22, A.mat(0xe9dcc0), (i - 1) * .012, .17, 0, 5, quills); q.rotation.z = (i - 1) * .18; }
A.use({ id: 'quills', obj: quills, label: 'look at the quills', dist: 1.8, act() { A.note('A jar of quills, one from a Steller’s jay. There is an ink stain on the blotter the exact shape of Ireland.', 'Writing is free text in the full game.'); } });
const deskLore = [leaves[0], leaves[1], ring]; // handled by the desk use below
// desk leaves, and the second chair
const chair1 = A.grp(2.22, 0, 2.88), chair2 = A.grp(2.22, 0, 4.2);
function deskChair(g) { const wd = A.mat('walnut_veneer', { tile: .5, color: 0x7a5a44 }); A.box(.46, .05, .44, wd, 0, .48, 0, g); A.box(.44, .5, .04, wd, 0, .76, -.2, g);
  [[-.2, -.18], [.2, -.18], [-.2, .18], [.2, .18]].forEach(([x, z]) => A.cyl(.02, .015, .46, wd, x, .23, z, 6, g)); A.cushion(.4, .05, .38, oxblood, 0, .53, 0, g); }
deskChair(chair1); deskChair(chair2); chair1.rotation.y = 0; chair2.rotation.y = Math.PI; scene.add(chair1, chair2);
chair2.scale.set(1, 1, .16); chair2.position.z = 4.1; chair2.visible = true;   // folded flat against the desk front, standing, so it can be seen
const sol2 = A.solid(0, 0, 0, 0); sol2.on = false; const sol1 = A.solidC(2.22, 2.88, .5, .5);
A.use({ id: 'desk', obj: [desk, ...leaves.slice(0, 0)], label: () => S.desk ? 'push the desk leaves in' : 'pull out the desk leaves', act() {
  S.desk = !S.desk; A.sfx('foley/drawer_open', .5);
  leaves.forEach(l => A.to(l, { position: { x: l.userData.side * (S.desk ? 1.0 : .62), y: S.desk ? .772 : .715 } }, 1.1, null));
  A.to(deskSol, { x0: S.desk ? 1.05 : 1.35, x1: S.desk ? 3.35 : 3.05 }, 1.1, null);
  A.note(S.desk ? 'Two leaves slide out. The desk can seat two, facing each other.' : 'The leaves slide back under the top.', 'Two headmasters shared this desk and argued across it for thirty years.'); } });
A.use({ id: 'chair2', obj: chair2, label: () => S.chair2 ? 'fold the second chair away' : 'unfold the second chair', act() {
  S.chair2 = !S.chair2; A.sfx('foley/cloth_blanket_1', .2);
  A.to(chair2.scale, { y: 1, z: S.chair2 ? 1 : .16 }, .9, null, null); A.to(chair2.position, { z: S.chair2 ? 4.45 : 4.1 }, .9, () => { sol2.on = S.chair2; if (S.chair2) { sol2.x0 = 1.96; sol2.x1 = 2.48; sol2.z0 = 4.2; sol2.z1 = 4.7; } });
  A.note(S.chair2 ? 'A second chair unfolds from the side of the desk.' : 'The chair folds flat against the desk.'); } });
// a plain drawer that sticks
const stickyDrawer = A.box(.4, .21, .02, A.mat(0xb89070, { rough: .7 }), 2.2 + .62, .6, 3.675 - .39, scene); stickyDrawer.visible = false;
A.use({ id: 'drawer', obj: A.box(.39, .2, .03, A.mat('walnut_veneer', { tile: .5, color: 0x8a6a52 }), 2.2 + .62, .6, 3.675 - .402), label: 'try the right-hand drawer', dist: 1.9, act() { A.sfx('foley/drawer_open', .5);
  A.note('The drawer sticks, as it has since a slam in the fourth year of the argument.', S.hidden ? '' : 'Something else in this desk answers to a quiet word.'); } });
// the hidden drawer answers to the spell
A.use({ id: 'hidden-drawer', obj: hiddenDrawer, hidden: () => !S.hidden, label: 'read what is in the hidden drawer', dist: 2, act() { A.page('<h2>A founder’s letter</h2><p>To whoever sits here after me,</p><p>The fire will want feeding at four. The kettle is forgiving. The window is the only honest thing in the castle, so look out of it when you are lost.</p><p>I have left a pipe blend in the tin: two parts cherry bark, one part dried sea-pink, a pinch of lavender. It makes a smoke the colour of an evening you wanted to last.</p><small>— W. (the wren is under the fourth beam)</small>'); } });
function whisper() {
  A.page('<h2>Speak to the room</h2><p>Say something, quietly.</p><div class="row"><input id="say" placeholder="a spell, perhaps" autocomplete="off"><button id="saygo" type="button">Whisper</button></div>');
  const f = () => { const v = document.getElementById('say').value.trim(); A.closePage(); heard(v); };
  document.getElementById('saygo').onclick = f; document.getElementById('say').addEventListener('keydown', e => { if (e.key === 'Enter') f(); });
}
function heard(v) {
  const nearDesk = Math.hypot(A.P.x - 2.2, A.P.z - 3.7) < 3.2;
  if (/aperi/i.test(v) && /quiet/i.test(v)) {
    if (!nearDesk) return A.note('The words fade. The desk is too far to hear you.');
    if (S.hidden) return A.note('The hidden drawer is already open.');
    S.hidden = true; A.sfx('foley/drawer_open', .6); A.to(hiddenDrawer, { position: { z: .74 } }, 1.0, null);
    if (hiddenLetter) { hiddenLetter.visible = true; }
    A.note('A sliver of walnut slides out of the desk front.', 'Aperi, quietly. A founder’s letter and a pipe blend.'); }
  else if (v) A.note('Nothing happens. The fire crackles, as if listening.', 'Try to be quiet about it.');
}
A.addControl('whisper', whisper);
A.onKey = e => { if (e.code === 'KeyT') whisper(); };

/* ---------- the window seat, the chaise and the teal velvet ---------- */
A.box(2.0, .4, .55, A.mat('walnut_veneer', { tile: .6, color: 0x7a5a44 }), WX, .2, D - .275);
A.cushion(1.94, .1, .5, teal, WX, .45, D - .28);
const stitch = A.plane(1.2, .22, new T.MeshBasicMaterial({ transparent: true, map: A.canvasTex(512, 96, (g, w, h) => { g.clearRect(0, 0, w, h); g.strokeStyle = 'rgba(230,220,190,.85)'; g.lineWidth = 3;
  for (let x = 0; x < w; x += 24) { g.beginPath(); g.arc(x + 12, 20, 12, Math.PI, 0); g.stroke(); } g.fillStyle = 'rgba(235,225,195,.9)'; g.font = '44px CozyHand, cursive'; g.textAlign = 'center'; g.fillText('stay a while', w / 2, 76); }) }), WX, .505, D - .42, 0);
stitch.rotation.x = -Math.PI / 2; stitch.material.depthWrite = false;
A.solid(WX - 1, D - .55, WX + 1, D);
A.use({ id: 'windowseat', obj: stitch, label: 'look at the cushion', dist: 2.6, act() { A.note('"stay a while", in tiny waves.', 'A student embroidered it long ago. Its cushion was never replaced.'); } });
const chaise = A.grp(.95, 0, 5.95);   // moved south, clear of the Rain Room door A.box(.7, .3, 1.25, teal, 0, .15, 0, chaise); A.cushion(.62, .12, 1.1, teal, 0, .36, .05, chaise); A.cushion(.6, .3, .2, teal, 0, .55, -.6, chaise).rotation.x = .3;
[[-.3, -.58], [.3, -.58], [-.3, .58], [.3, .58]].forEach(([x, z]) => A.cyl(.025, .02, .12, A.mat(0x4a3424), x, .06, z, 6, chaise));
const yarn = A.sph(.06, A.mat(0x9a5a68, { rough: 1 }), -.1, .5, .35, chaise, 12, 8); A.cyl(.005, .005, .3, A.mat(0xd8c8a8), -.22, .5, .3, 6, chaise).rotation.z = 1.2; A.cyl(.005, .005, .3, A.mat(0xd8c8a8), -.04, .5, .24, 6, chaise).rotation.z = 1.1;
A.plane(.22, .16, A.mat('wool_rug', { tile: .25, color: 0xc88a98 }), -.1, .46, .38, 0, chaise).rotation.x = -Math.PI / 2;
A.solid(.55, 5.3, 1.35, 6.6);
A.use({ id: 'knitting', obj: chaise, label: 'look at the knitting on the chaise', dist: 2.4, act() { A.note('Elenwë’s knitting, left mid-row on the chaise. A scarf, perhaps; it has been perhaps a scarf for some time.', 'She sits here knitting while you read.'); } });
// rug
A.box(2.6, .02, 3.0, rugM, 4.7, .01, 2.4);   // under the chairs and the hearth
// a bold pick: a round compass-rose rug in the open floor between the desk and the sea window
const compass = A.plane(3.0, 3.0, new T.MeshStandardMaterial({ roughness: 1, transparent: true, map: A.canvasTex(512, 512, (g, w, h) => {
  g.clearRect(0, 0, w, h); const c = w / 2; g.fillStyle = '#23424a'; g.beginPath(); g.arc(c, c, c - 4, 0, 7); g.fill();
  g.strokeStyle = '#d6b36a'; g.lineWidth = 6; [c - 14, c - 44, c - 150].forEach(r => { g.beginPath(); g.arc(c, c, r, 0, 7); g.stroke(); });
  for (let i = 0; i < 16; i++) { const a = i / 16 * Math.PI * 2, long = i % 4 === 0, r = long ? c - 30 : (i % 2 === 0 ? c * .62 : c * .46); g.fillStyle = i % 4 === 0 ? '#d6b36a' : (i % 2 === 0 ? '#9a3a30' : '#c9d6cf');
    g.beginPath(); g.moveTo(c + Math.cos(a - .09) * 30, c + Math.sin(a - .09) * 30); g.lineTo(c + Math.cos(a) * r, c + Math.sin(a) * r); g.lineTo(c + Math.cos(a + .09) * 30, c + Math.sin(a + .09) * 30); g.closePath(); g.fill(); }
  g.fillStyle = '#d6b36a'; g.beginPath(); g.arc(c, c, 16, 0, 7); g.fill(); }) }), WX, .012, 5.45, 0);
compass.rotation.x = -Math.PI / 2; compass.material.depthWrite = false;

/* ---------- gramophone + the loose panel ---------- */
const gramo = A.grp(W - .4, 0, .52);
A.box(.55, .95, .55, A.mat('walnut_veneer', { tile: .6, color: 0x6a4634 }), 0, .475, 0, gramo);
A.box(.5, .03, .5, A.mat('walnut_veneer', { tile: .5, color: 0x5a3a2c }), 0, .965, 0, gramo);
for (let i = 0; i < 12; i++) A.box(.3, .26, .012, A.mat(0x14100d), 0, .3, .28 + .001 - i * .001 + 0, gramo).position.x = -.2 + i * .036;
const platter = A.cyl(.17, .17, .012, black, 0, 1.0, 0, 28, gramo); const label = A.cyl(.05, .05, .014, A.mat(0xb0443a), 0, 1.002, 0, 20, gramo);
const arm = A.box(.16, .01, .01, brass, .1, 1.04, .02, gramo);
const horn = A.lathe([[.03, 0], [.05, .12], [.11, .26], [.2, .38], [.26, .44]].map(p => [p[0], p[1]]), brass, 0, 1.08, 0, 24, gramo); horn.rotation.z = Math.PI / 2 + .6; horn.rotation.y = 0; horn.position.set(-.15, 1.25, 0);
A.solid(W - .7, .2, W, .85);
A.use({ id: 'gramophone', obj: gramo, label: () => S.gramo ? 'lift the needle' : 'wind the gramophone and play a record', act() {
  S.gramo = !S.gramo;
  if (S.gramo) { S.plays++; gramoSound = A.sfx('music/gramophone_crackle', .45); A.note(S.plays < 3 ? 'The record crackles, then something old and slow begins.' : 'Under the crackle, someone is humming. Very softly. It is unmistakably Elenwë.', S.plays < 3 ? 'Forty records on the shelf, and one of them is not what it says on the label.' : 'She will deny it. Ninety years of gramophone, and one record of her singing.'); }
  else { try { gramoSound && gramoSound.pause(); } catch (e) {} A.note('The needle lifts. The silence has rain in it.'); } } });
let gramoSound = null;
A.tickers.push(dt => { if (S.gramo) platter.rotation.y += dt * 3.5; });
const panelDoor = A.grp(W - .02, 1.2, .98); const panelBoard = A.box(.02, .5, .4, A.mat('walnut_veneer', { tile: .5, color: 0x84624a }), 0, 0, 0, panelDoor);
panelBoard.rotation.y = 0; panelDoor.position.set(W - .03, 1.2, 1.05); const letters = A.grp(W - .05, 1.1, .95); A.box(.1, .06, .15, A.mat(0xe6d8bc), 0, 0, 0, letters); A.box(.11, .012, .15, A.mat(0xb04a4a), 0, 0, 0, letters); letters.visible = false;
A.use({ id: 'panel', obj: [panelDoor, letters], label: () => S.panel ? 'read the love letters' : 'press the loose panel', dist: 2.2, act() {
  if (!S.panel) { S.panel = true; A.sfx('foley/wardrobe_door', .4); A.to(panelDoor.rotation, { y: -1.5 }, .6, null); letters.visible = true; A.note('The panel gives under your thumb. Behind it, a bundle of old letters tied with ribbon.'); }
  else A.page('<h2>Letters from the fourth form</h2><p><i>M. —</i> I left a bun under your window seat. Do not tell Mother Hesketh. I kept thinking of the way you laughed in charms and lost the whole spell.</p><p><i>R. —</i> Your bun was terrible. I ate all of it. Meet me by the second lantern after prayers and I will pretend it was wonderful.</p><p><i>M. —</i> Then I shall bring two.</p><small>Dated eleven winters ago. Gentle and a little silly, as first letters are.</small>'); } });
panelDoor.rotation.y = 0;

/* ---------- curiosity cabinet (north wall) ---------- */
const cab = A.grp(2.3, 0, .21), mahog = A.mat('sapele_veneer', { tile: .6, color: 0x8a5a48 }) ;
A.box(1.4, 2.0, .38, A.mat('dark_wood', { tile: .6, color: 0x8a5a44 }), 0, 1.0, 0, cab);
A.box(1.28, 1.8, .02, A.mat(0x241812), 0, 1.0, -.17, cab);
[.4, .9, 1.4].forEach(y => A.box(1.28, .02, .34, A.mat('dark_wood', { tile: .5, color: 0xa87858 }), 0, y, 0, cab));
const glassM = new T.MeshStandardMaterial({ color: 0xcfe0e4, transparent: true, opacity: .16, roughness: .05, metalness: .2, depthWrite: false });
const cabDoors = [-1, 1].map(s => { const pv = A.grp(s * .66, 0, .2, cab); const pane = new T.Mesh(new T.BoxGeometry(.64, 1.76, .015), glassM); pane.position.set(-s * .32, 1.0, 0); pv.add(pane);
  A.box(.64, .03, .02, brass, -s * .32, 1.89, 0, pv); A.box(.64, .03, .02, brass, -s * .32, .11, 0, pv); A.box(.03, 1.76, .02, brass, -s * .63, 1.0, 0, pv); A.box(.03, 1.76, .02, brass, -s * .01, 1.0, 0, pv); pv.userData.s = s; return pv; });
A.solid(1.6, 0, 3.0, .45);
A.use({ id: 'cabinet', obj: cabDoors, through: () => S.cabinet, label: () => S.cabinet ? 'close the cabinet doors' : 'open the curiosity cabinet', act() {
  S.cabinet = !S.cabinet; A.sfx('foley/wardrobe_door', .4); cabDoors.forEach(d => A.to(d.rotation, { y: S.cabinet ? d.userData.s * -2.0 : 0 }, .8, null)); } });
A.use({ id: 'cabinet-close', obj: A.box(1.3, .35, .02, A.mat(0x241812), 0, .2, .18, cab), dist: 2.4, hidden: () => !S.cabinet, label: 'close the cabinet doors', act() { A.useById('cabinet'); } });
const puffin = A.grp(-.45, .9, .02, cab); A.sph(.07, A.mat(0x14181c, { rough: .6 }), 0, .09, 0, puffin, 12, 8).scale.set(1, 1.3, .9); A.sph(.05, A.mat(0xf3efe6, { rough: .7 }), 0, .09, .03, puffin, 10, 8).scale.set(1, 1.2, .8);
A.sph(.05, A.mat(0x14181c, { rough: .6 }), 0, .2, .02, puffin, 10, 8); A.box(.05, .035, .045, A.mat(0xe8742a, { rough: .5 }), 0, .2, .075, puffin); A.box(.02, .02, .02, A.mat(0xf3efe6), .025, .22, .06, puffin);
A.use({ id: 'puffin', obj: puffin, label: 'look at the puffin', dist: 2.2, act() { A.note('Admiral, the stuffed puffin. Students saluted him for luck before exams.', 'His left eye is fractionally larger than the right, which lends him authority.'); } });
const opener = A.cyl(.008, .02, .5, A.mat(0xefe9d8, { rough: .5 }), .15, .93, .04, 8, cab); opener.rotation.z = Math.PI / 2 + .05;
A.use({ id: 'opener', obj: opener, label: 'look at the narwhal letter opener', dist: 2.2, act() { A.note('A narwhal-tooth letter opener, given by a whaler who swore off whaling after studying here.'); } });
const seaglass = A.jar(.45, .42, .05, .08, .16, null, cab); [0x3aa28a, 0x2a6aa0, 0xd8a04a, 0x8a3a7a, 0x9ed0d0].forEach((c, i) => A.sph(.022, new T.MeshStandardMaterial({ color: c, roughness: .2, transparent: true, opacity: .85 }), (i - 2) * .02, .03 + i * .02 % .06, (i % 2 - .5) * .04, seaglass, 8, 6));
A.use({ id: 'seaglass', obj: seaglass, label: 'look at the sea glass jar', dist: 2.2, act() { A.note('Sea glass, collected over decades. Each colour has a tiny label in a different hand.'); } });
const astro = A.grp(-.15, .9, .03, cab); A.cyl(.1, .1, .008, brass, 0, .1, 0, 24, astro).rotation.x = Math.PI / 2; const ring2 = new T.Mesh(new T.TorusGeometry(.1, .008, 6, 24), brass); ring2.position.y = .1; astro.add(ring2); A.box(.004, .1, .004, brass, 0, .12, .006, astro).rotation.z = .5;
A.use({ id: 'astrolabe', obj: astro, label: 'look at the brass astrolabe', dist: 2.2, act() { A.note('The astrolabe still keeps perfect time, if wound.'); } });
A.cyl(.1, .1, .06, A.mat(0x9a9080, { rough: .9 }), .4, 1.43 + .03, .03, 12, cab); // a fossil

/* ---------- pipes and tins ---------- */
let pipeRack = A.mdl('piperack', { w: .5 }, 3.45, 1.12, .12, 0);
if (!pipeRack) { pipeRack = A.grp(3.45, 1.12, .12); A.box(.5, .25, .03, A.mat('dark_wood', { tile: .5 }), 0, .15, -.02, pipeRack); for (let i = 0; i < 6; i++) A.cyl(.008, .012, .16, A.mat(0x3a2a1c), -.2 + i * .08, .1, .03, 6, pipeRack); }
A.box(.55, .03, .22, A.mat('dark_wood', { tile: .5, color: 0xa88868 }), 3.45, 1.1, .12);
A.box(.04, 1.1, .04, darkwood, 3.2, .55, .05); A.box(.04, 1.1, .04, darkwood, 3.7, .55, .05);
for (let i = 0; i < 4; i++) { const t = A.mdl('tin', { h: .08 }, 3.25 + i * .12, 1.13, .1, 0); if (!t) A.cyl(.04, .04, .08, brass, 3.25 + i * .12, 1.17, .1, 10); }
A.solid(3.15, 0, 3.75, .3);
let puffIdx = 0; const smokeCols = [0xb89aff, 0x8affd8, 0xffd078];
A.use({ id: 'pipes', obj: pipeRack, label: 'take a puff from a pipe', dist: 2.6, act() {
  A.sfx('pipe/pipe_puff', .5); const c = smokeCols[puffIdx++ % 3];
  for (let i = 0; i < 9; i++) setTimeout(() => A.puff(A.P.x - Math.sin(A.P.yaw) * .5, 1.45, A.P.z - Math.cos(A.P.yaw) * .5, c, .12, 3.2, .2, { grow: .5, alpha: .55 }), i * 160);
  A.note('The smoke curls up in a colour that wasn’t in the tobacco.', 'One pipe, a meerschaum wren, belonged to a founder.'); } });

/* ---------- the hammock ---------- */
const ham = A.grp(0, 0, 0), hamLen = 2.4, hamSeg = 24;
const hg = new T.PlaneGeometry(hamLen, .75, hamSeg, 4), hp = hg.attributes.position;
for (let i = 0; i < hp.count; i++) { const u = (hp.getX(i) / hamLen) * 2; hp.setZ(i, -(1 - u * u) * .0); hp.setY(i, hp.getY(i)); }
hg.rotateX(-Math.PI / 2); const hp2 = hg.attributes.position; for (let i = 0; i < hp2.count; i++) { const u = (hp2.getX(i) / hamLen) * 2, v = hp2.getZ(i) / .375; hp2.setY(i, -(1 - u * u) * .62 - (1 - v * v) * .06 + .04 * (1 - u * u)); }
hg.computeVertexNormals();
const hamMesh = new T.Mesh(hg, new T.MeshStandardMaterial({ map: A.mat('linen', { tile: .4 }).map, color: 0x9ab0c8, roughness: 1, side: T.DoubleSide })); hamMesh.castShadow = true; ham.add(hamMesh); hamMesh.position.y = 2.4;
[-1, 1].forEach(s => [-.34, .34].forEach(z => { const r = A.cyl(.007, .007, 1, A.mat(0xb8a078, { rough: 1 }), s * 1.18, 2.9, z, 5, ham); r.userData.rope = [s, z]; }));
ham.position.set(2.2, 0, 1.5); ham.rotation.y = -.2; scene.add(ham);
const ropes = ham.children.filter(c => c.userData.rope);
function ropeFit() { ropes.forEach(r => { const hookY = H - .38, endY = 2.4 - .0; const len = hookY - endY - .08; r.scale.y = len; r.position.y = endY + len / 2 + .08; const s = r.userData.rope[0]; r.position.x = s * 1.18; r.rotation.z = 0; }); }
ropeFit();
ham.scale.set(.06, .06, .06); ham.position.y = 1.65; ham.visible = false; const hamSol = A.solid(1.2, 1.3, 3.2, 1.7); hamSol.on = false;
// when stowed we show a rolled bundle under the beam to click on
const roll = A.grp(2.2, 0, 1.5); const bundle = A.cyl(.07, .07, 2.3, A.mat('linen', { tile: .3, color: 0x9ab0c8 }), 0, H - .52, 0, 10, roll); bundle.rotation.z = Math.PI / 2;
A.use({ id: 'hammock', obj: [bundle, hamMesh], label: () => S.hammock ? 'unsling the hammock' : 'unhook the hammock', dist: 3.4, act() { toggleHammock(); } });   // one thing: the rolled bundle, then the slung hammock
function toggleHammock() {
  S.hammock = !S.hammock; A.sfx('foley/cloth_blanket_2', .35);
  if (S.hammock) { ham.visible = true; bundle.visible = false; A.to(ham.scale, { x: 1, y: 1, z: 1 }, 1.2, () => { hamSol.on = true; }); A.to(ham.position, { y: 0 }, 1.2, null); A.note('The hammock unhooks from the beams and slings low over the rug.', 'Found at last: the hooks in the beams were not for decoration.'); }
  else { hamSol.on = false; A.to(ham.scale, { x: .06, y: .06, z: .06 }, 1.0, () => { ham.visible = false; bundle.visible = true; }); A.to(ham.position, { y: 1.65 }, 1.0, null); A.note('You hook the hammock up out of the way.'); } }

/* ---------- the Rain Room door (only in the rain) ---------- */
const rainDoor = door({ ax: 'z', hx: -.15, hz: 4.35, w: .75, h: 2.1, sign: -1, mat: A.mat(0x2e6e6a, { rough: .45 }), trim: 0x174744 });
rainDoor.g.rotation.y = Math.PI / 2; rainDoor.g.position.set(.0, 0, 4.35);
const runeRing = new T.Mesh(new T.TorusGeometry(.2, .01, 6, 36), new T.MeshBasicMaterial({ color: 0x8affee, transparent: true, opacity: .8, fog: false })); runeRing.position.set(.375, 1.45, .045); rainDoor.leaf.add(runeRing);
const rainGlow = A.pt(0x6fe8d8, .0, 3, .5, 1.3, 4.7, false);
const plug = A.box(.2, 2.15, .75, plaster, .0, 1.075, 4.725); const plugSol = A.solid(-.3, 4.35, 0, 5.1);
rainDoor.g.visible = false;
let rdOpen = false;
A.use({ id: 'rain-door', obj: rainDoor.g, hidden: () => A.rain === 'off', label: 'open the blue-green door', act() { if (rdOpen) return; rdOpen = true; A.sfx('foley/door_creak_open', .5);
  A.to(rainDoor.leaf, { rotation: { y: 1.3 } }, .8, null); rainGlow.intensity = 1.6;
  A.go('../rain-room/index.html?from=study', 'Behind the door it is dim and blue, with a smell of wet stone. The Rain Room isn’t finished yet, so the door closes again.', 1000);
  setTimeout(() => { A.to(rainDoor.leaf, { rotation: { y: 0 } }, .8, () => { rdOpen = false; rainGlow.intensity = .5; }); }, 3000); } });
function syncRainDoor() { const on = A.rain !== 'off'; rainDoor.g.visible = on; plug.visible = !on; plugSol.on = true; if (on && !S.rainDoor) { S.rainDoor = true; A.note('A blue-green door has appeared beside the shelves.', 'It only turns up when it rains.'); } if (!on) S.rainDoor = false; rainGlow.intensity = on ? .5 : 0; }
A.tickers.push((dt, t) => { runeRing.material.opacity = .55 + Math.sin(t * 2) * .25; });

/* ---------- the window view and the weather beyond it ---------- */
const viewC = document.createElement('canvas'); viewC.width = 1024; viewC.height = 640; const vg = viewC.getContext('2d');
const viewTex = new T.CanvasTexture(viewC); viewTex.encoding = T.sRGBEncoding; viewTex.minFilter = T.LinearFilter;
A.view(WX, 5, 26, 40, 28, Math.PI, viewTex);
A.glass(WX, 1.75, D + .05, 1.56, 2.7, Math.PI, scene);
A.glass(WX, 1.75, D + .06, 1.56, 2.7, Math.PI, scene).userData.noPick = true;
// window frame: mullions and a transom, brass catches
const fr = A.mat('dark_wood', { tile: .5, color: 0x6a4a36 });
A.box(.05, 2.7, .06, fr, WX, 1.85, D - .0); A.box(1.56, .05, .06, fr, WX, 1.55, D - .0); A.box(1.56, .05, .06, fr, WX, 2.3, D); A.box(1.62, .06, .24, A.mat('stone_wall', { tile: .8, color: 0xb0a8a0 }), WX, .5, D - .02);
const look = { sky: new T.Color(0x9aa7b3), sea: new T.Color(0x56707e), dir: .9, hemi: .5, fire: .6, lamp: .55, exp: .95, fog: new T.Color(0x2a2622) };
const target = { sky: new T.Color(), sea: new T.Color(), dir: 0, hemi: 0, fire: 0, lamp: 0, exp: 1, fog: new T.Color() };
const hemi = new T.HemisphereLight(0xaab8c8, 0x4a3322, .8); scene.add(hemi);
const sun = new T.DirectionalLight(0xdfe8f2, .8); sun.position.set(WX, 6, 12.5); sun.target.position.set(WX, 0, 3.5); scene.add(sun, sun.target);
if (!A.touch && new URLSearchParams(location.search).get('q') !== 'low') { sun.castShadow = true; sun.shadow.mapSize.set(1024, 1024); const c = sun.shadow.camera; c.left = -4; c.right = 4; c.top = 4; c.bottom = -4; c.near = 2; c.far = 20; sun.shadow.bias = -.0004; }
function setTargets() {
  const rain = A.rainAmt[A.rain], night = S.mode === 'fire';
  const dim = 1 - rain * .35;
  if (!night) { target.sky.setHex(rain > .6 ? 0x8d9aa5 : 0xb6c6d2); target.sea.setHex(0x56707e); target.dir = .72 * dim; target.hemi = .3 * dim + .04; target.fire = .6; target.lamp = .55; target.exp = .92; sun.color.setHex(0xdfe8f2); }
  else { target.sky.setHex(rain > .6 ? 0x1c2230 : 0x28344f); target.sea.setHex(0x1a2a3a); target.dir = .18 * dim; target.hemi = .1; target.fire = 1.5; target.lamp = 1.0; target.exp = 1.05; sun.color.setHex(0x6f86b0); }
  hemi.color.copy(target.sky); target.fog.setHex(night ? 0x15110e : 0x2a2622);
}
function paintView(t) {
  const night = S.mode === 'fire', rain = A.rainAmt[A.rain], w = 1024, h = 640, hz = h * .618, g = vg;
  const top = night ? '#0d1424' : (rain > .6 ? '#7c8895' : '#aebdc9'), mid = night ? '#26354f' : (rain > .6 ? '#a4b0ba' : '#d3dfe6');
  let gr = g.createLinearGradient(0, 0, 0, hz); gr.addColorStop(0, top); gr.addColorStop(1, mid); g.fillStyle = gr; g.fillRect(0, 0, w, hz);
  if (night) { for (let i = 0; i < 120; i++) { g.fillStyle = `rgba(255,255,255,${.2 + (i * 7 % 10) / 14 * (1 - rain)})`; g.fillRect((i * 97) % w, (i * 53) % (hz * .8), 1.4, 1.4); }
    g.fillStyle = `rgba(235,240,255,${.85 - rain * .6})`; g.beginPath(); g.arc(760, 120, 20, 0, 7); g.fill(); }
  else { gr = g.createRadialGradient(780, 120, 10, 780, 120, 300); gr.addColorStop(0, `rgba(255,255,245,${.5 - rain * .35})`); gr.addColorStop(1, 'rgba(255,255,245,0)'); g.fillStyle = gr; g.fillRect(0, 0, w, hz); }
  // sea
  gr = g.createLinearGradient(0, hz, 0, h); gr.addColorStop(0, night ? '#243650' : '#6d8794'); gr.addColorStop(1, night ? '#0c1520' : '#2f4856'); g.fillStyle = gr; g.fillRect(0, hz, w, h - hz);
  if (night) { const mg = g.createLinearGradient(0, hz, 0, h); mg.addColorStop(0, `rgba(220,230,255,${.5 * (1 - rain)})`); mg.addColorStop(1, 'rgba(220,230,255,0)'); g.fillStyle = mg; g.fillRect(740, hz, 40, h - hz); }
  for (let i = 0; i < 70; i++) { const y = hz + 4 + ((i * 41) % (h - hz - 6)), x = ((i * 131) + t * (14 + i % 5 * 4)) % (w + 80) - 40, l = 14 + (i * 7) % 40;
    g.strokeStyle = `rgba(${night ? '170,190,230' : '235,245,250'},${(.12 + rain * .2) * (y - hz) / (h - hz) + .06})`; g.lineWidth = 1 + (y - hz) / 60; g.beginPath(); g.moveTo(x, y); g.lineTo(x + l, y); g.stroke(); }
  // sea stacks
  g.fillStyle = night ? '#0b121c' : '#4a5a62'; [[150, 95, 70], [236, 60, 46], [880, 80, 54]].forEach(([x, hh, ww]) => { g.beginPath(); g.moveTo(x - ww, hz + 4); g.lineTo(x - ww * .5, hz - hh); g.lineTo(x - ww * .1, hz - hh * .86); g.lineTo(x + ww * .3, hz - hh * .96); g.lineTo(x + ww * .7, hz + 4); g.fill(); });
  // lighthouse and its beam
  if (night) { g.fillStyle = '#0b121c'; g.fillRect(480, hz - 66, 12, 66); g.fillStyle = '#ffe9a8'; g.fillRect(480, hz - 74, 12, 8);
    const a = t * .8, bl = Math.max(0, Math.cos(a)); const bg = g.createLinearGradient(486, hz - 70, 486 + Math.sin(a) * 700, hz - 70); bg.addColorStop(0, `rgba(255,236,170,${.5 * bl * (1 - rain * .5)})`); bg.addColorStop(1, 'rgba(255,236,170,0)');
    g.fillStyle = bg; g.beginPath(); g.moveTo(486, hz - 72); g.lineTo(486 + Math.sin(a) * 800, hz - 100 - bl * 40); g.lineTo(486 + Math.sin(a) * 800, hz - 20 + bl * 30); g.closePath(); g.fill(); }
  else { g.strokeStyle = 'rgba(40,50,58,.8)'; g.lineWidth = 2; for (let i = 0; i < 3; i++) { const x = (t * 40 + i * 330) % (w + 80) - 40, y = 140 + i * 40 + Math.sin(t + i) * 8; g.beginPath(); g.moveTo(x - 10, y + 4); g.quadraticCurveTo(x, y - 6, x + 10, y + 4); g.stroke(); } }
  // rain haze
  g.fillStyle = `rgba(${night ? '40,55,80' : '170,185,195'},${rain * .4})`; g.fillRect(0, 0, w, h);
  viewTex.needsUpdate = true;
}
let paintT = 0;
A.tickers.push((dt, t) => { paintT += dt; if (paintT > .16) { paintT = 0; paintView(t); }
  const e = 1 - Math.exp(-2.2 * dt);
  look.dir = lerp(look.dir, target.dir, e); look.hemi = lerp(look.hemi, target.hemi, e); look.fire = lerp(look.fire, target.fire, e); look.lamp = lerp(look.lamp, target.lamp, e); look.exp = lerp(look.exp, target.exp, e); look.fog.lerp(target.fog, e);
  sun.intensity = look.dir; hemi.intensity = look.hemi; A.renderer.toneMappingExposure = look.exp; A.scene.fog.color.copy(look.fog);
  // fire: S.fire drifts to the mode's level; a stoke adds a kick that settles
  S.fireKick = Math.max(0, S.fireKick - dt); const lvl = look.fire + (S.fireKick > 0 ? S.fireKick / 6 * 1.2 : 0); S.fire = lvl;
  fireL.userData.base = lvl; const fl = A.flick.find(f => f.l === fireL); fl.base = lvl * 1.5; flames.forEach(f => { f.userData.s = .55 + lvl * .6; }); fireGlow.material.opacity = Math.min(1, .35 + lvl * .4); fireGlow.scale.setScalar(.8 + lvl * .6);
  embers.material.emissiveIntensity = .8 + lvl;
  const lamp = S.lamp ? look.lamp : 0; lampL.intensity = lamp * 1.1; shade.material.emissiveIntensity = S.lamp ? .5 + look.lamp * .6 : .05;
  A.loop('fire/fire_hearth', Math.min(.7, lvl * .35));
});
A.tickers.push(() => { A.envSet(.06 + look.hemi * .55); });
A.onRain = () => { setTargets(); syncRainDoor(); };
function setMode(m) { S.mode = m; setTargets(); A.refreshCtl(); }
function applyMode(m) {
  setMode(m);
  if (m === 'fire') { if (S.chairs !== 'fire') swivel(); if (!S.cart) A.useById('cart'); if (S.desk) A.useById('desk'); if (!S.hammock) toggleHammock(); }
  else { if (S.chairs !== 'window') swivel(); if (S.cart) A.useById('cart'); if (!S.desk) A.useById('desk'); if (S.hammock) toggleHammock(); }
}
A.addControl('work', () => applyMode('work'), () => S.mode === 'work', 'sep'); A.addControl('fireside', () => applyMode('fire'), () => S.mode === 'fire');
A.sep(); ['off', 'drizzle', 'rain', 'storm'].forEach((n, i) => A.addControl(n, () => A.setRain(['off', 'drizzle', 'steady', 'storm'][i]), () => A.rain === ['off', 'drizzle', 'steady', 'storm'][i]));
A.sep(); A.addControl('sound', () => A.toggleSound(), () => A.soundOn);
A.onLightning = s => { look.exp = 1.8; setTimeout(() => {}, 0); };
setTargets(); Object.assign(look, { dir: target.dir, hemi: target.hemi, fire: target.fire, lamp: target.lamp, exp: target.exp }); look.sky.copy(target.sky); look.fog.copy(target.fog);
syncRainDoor();
if (new URLSearchParams(location.search).get('mode') === 'fire') { S.mode = 'fire'; setTargets(); look.dir = target.dir; look.hemi = target.hemi; look.fire = target.fire; look.lamp = target.lamp; look.exp = target.exp; look.fog.copy(target.fog); chairPose('fire', true); S.chairs = 'fire'; }
A.start();
window.__room = { A, S };
})();
