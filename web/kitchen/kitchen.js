/* The Kitchen and Pantry (design bible 5.5), from the blueprint: 9 x 7 m, vaulted stone ceiling, ground floor west.
 * Plan coordinates: x east, z south. Hearth, bread oven and range on the north wall; dining hall to the east; garden to the west.
 * The pantry is a walled corner (south-west) with the cellar steps and the magic door to the greenhouse.
 */
(async function () {
'use strict';
const A = Cozy.create({
  title: 'The Kitchen',
  intro: 'The warm, busy heart of Wrenhaven. A great hearth with an iron crane, copper, herbs, bread and steam. A sycamore table that grows on feast days, spoons that stir by themselves, a cat who sleeps everywhere, and a pantry with a few doors that don’t go where you’d expect.',
  where: 'The Kitchen · ground floor, west',
  start: { x: 8.1, z: 3.0, yaw: 1.9 }, bounds: [0, 0, 9, 7], soundRoom: 'kitchen', ambienceRoom: 'library', rainVol: .3,
});
if (!A) return;
Cozy.props(A);
const T = A.T, scene = A.scene, rnd = A.rnd, rr = A.rr, lerp = A.lerp;
const QS = new URLSearchParams(location.search);
await A.loadModels(['kettle', 'grinder', 'teapot', 'teacup', 'mug', 'carafe', 'stub1', 'stub2', 'jug', 'bookstack', 'oillamp', 'violets', 'tin', 'fern', 'pot']);
A.makeEnv(0xffa860, 0xb8c8d0);
const W = 9, D = 7, WH = 3.1, S = A.state;
Object.assign(S, { mode: 'morning', crane: false, table: false, herbs: false, hatch: false, dresser: false, oven: false, book: false, stair: false, spoons: true, kettle: false, tap: false, pet: 0 });

/* ---------- materials ---------- */
const flag = A.mat('flagstone_floor', { tile: 1.6, color: 0xc89a88 });
const white = A.mat('limewash_plaster', { tile: 1.8, color: 0xdcd2bc });
const stoneM = A.mat('castle_wall_slates', { tile: 1.1, color: 0x8a8c92 });
const ribM = A.mat('stone_wall', { tile: 1.0, color: 0xa8a090 });
const copper = A.mat('copper_hammered', { tile: .4, metal: .9, rough: .38, color: 0xe0a080 });
const iron = A.mat('cast_iron', { tile: .5, metal: .7, rough: .55, color: 0x707070 });
const nickel = A.mat(0xc8ccd0, { metal: 1, rough: .25 });
const brass = A.mat('brass_aged', { tile: .3, metal: .9, rough: .36 });
const sycamore = A.mat('white_oak_veneer', { tile: .8, color: 0xe0cfa8 });
const pine = A.mat('white_oak_veneer', { tile: .8, color: 0xb89c70 });
const oak = A.mat('dark_wood', { tile: .9, color: 0x8a6a52 });
const beam = A.mat('cedar_rafter', { tile: 1.2, color: 0x4a3426 });
const black = A.mat(0x16120e, { rough: .6 });

/* ---------- shell: floor, walls with doors, barrel vault ---------- */
A.box(W, .1, D, flag, W / 2, -.05, D / 2);
const R = 5.1, cy = 4.5 - R, span = Math.asin(3.5 / R);
const vg = new T.CylinderGeometry(R, R, W + .6, 40, 1, true, Math.PI / 2 - span, span * 2); vg.rotateZ(Math.PI / 2);
const vm = A.mat('limewash_plaster', { tile: 1.8, color: 0xcfc6b0 }); vm.side = T.DoubleSide;
const vault = new T.Mesh(vg, vm); vault.position.set(W / 2, cy, D / 2); vault.receiveShadow = true; vault.userData.noPick = true; scene.add(vault);
for (let i = 0; i < 6; i++) { const tg = new T.TorusGeometry(R - .02, .1, 8, 40, span * 2); tg.rotateZ(Math.PI / 2 - span); tg.rotateY(Math.PI / 2); const rib = new T.Mesh(tg, ribM); rib.position.set(.5 + i * 1.6, cy, D / 2); rib.castShadow = true; rib.userData.noPick = true; scene.add(rib); }
A.box(W + .6, .12, D + .6, A.mat(0x2a2622), W / 2, 4.62, D / 2); // above the vault, hides the sky
// north wall: solid (hearth wall)
A.wall({ ax: 'x', at: -.15, a: -.3, b: W + .3, h: WH + 1.4, t: .3, mat: white });
// south wall: servants' stair doorway behind the dresser
A.wall({ ax: 'x', at: D + .15, a: -.3, b: W + .3, h: WH + 1.4, t: .3, mat: white, ops: [{ at: 5.5, w: .9, y0: 0, y1: 2.1 }] });
// east wall: arch to the dining hall (2.3..3.7), serving hatch (4.6..5.8)
A.wall({ ax: 'z', at: W + .15, a: -.3, b: D + .3, h: WH + 1.4, t: .3, mat: white, ops: [{ at: 2.3, w: 1.4, y0: 0, y1: 2.4 }, { at: 4.6, w: 1.2, y0: .9, y1: 2.0 }] });
// west wall: garden door (.9..1.9), sink window (2.6..4.3, arched), greenhouse magic door in the pantry (5.4..6.2)
A.wall({ ax: 'z', at: -.15, a: -.3, b: D + .3, h: WH + 1.4, t: .3, mat: white, ops: [{ at: .9, w: 1.0, y0: 0, y1: 2.2 }, { at: 2.6, w: 1.7, skip: true }, { at: 5.4, w: .8, y0: 0, y1: 2.2 }] });
A.archWindow({ ax: 'z', at: -.15, a: 2.6, b: 4.3, h: WH + 1.4, t: .3, mat: white, hole: { x0: 2.72, x1: 4.18, y0: 1.05, ySpring: 2.6, yTop: 3.4 } });
// the room is contained (bounds), walls give the look; door leaf helper
function door(o) { const g = A.grp(o.hx, 0, o.hz); if (o.ax === 'z') g.rotation.y = Math.PI / 2 * (o.rot || 1); const leaf = A.grp(0, 0, 0, g);
  A.box(o.w - .04, o.h - .02, .06, o.mat, (o.w - .04) / 2, o.h / 2, 0, leaf); [.4, 1.2, o.h - .4].forEach(y => A.box(o.w - .1, .03, .07, A.mat(0x241a12), (o.w - .04) / 2, y, 0, leaf));
  A.sph(.035, brass, o.w - .12, 1.0, .06, leaf); A.sph(.035, brass, o.w - .12, 1.0, -.06, leaf); return { g, leaf }; }
function swingDoor(id, d, label, url, msg, openAng, solidRect) {
  let busy = false;
  A.use({ id, obj: d.g, label, act() { if (busy) return; busy = true; A.sfx('foley/door_creak_open', .55); A.to(d.leaf.rotation, { y: openAng }, .9, null);
    A.go(url, msg, 1200); setTimeout(() => { A.to(d.leaf.rotation, { y: 0 }, .9, () => { busy = false; }); }, 3600); } });
  if (solidRect) A.solid(...solidRect);
}
// garden door, west
const gdoor = door({ ax: 'z', hx: -.02, hz: .9, w: 1.0, h: 2.2, rot: -1, mat: A.mat('rough_pine_door', { tile: .8, color: 0xa8907a }) }); gdoor.g.rotation.y = -Math.PI / 2; gdoor.g.position.set(.0, 0, .9);
swingDoor('door-garden', gdoor, 'open the garden door', '../kitchen-garden/index.html?from=kitchen', 'Cold air and the smell of wet apple leaves, then the door sticks. The kitchen garden isn’t finished yet.', -1.3, [-.3, .9, 0, 1.9]);
// the dining hall arch (east): an open arch with a heavy curtain-less opening; "go" through it
const arch = A.proxy(.5, 2.4, 1.4, 8.9, 1.2, 3.0);
A.use({ id: 'arch-dining', obj: arch, label: 'walk through to the dining hall', dist: 3.2, act() { A.go('../dining-hall/index.html?from=kitchen', 'The arch opens on a dark, long hall with candles waiting to be lit. The Dining Hall isn’t finished yet.', 900); } });
A.solid(8.95, 2.3, 9.3, 3.7); // closed off physically until the hall exists
A.box(.14, 2.4, .2, stoneM, 8.98, 1.2, 2.25); A.box(.14, 2.4, .2, stoneM, 8.98, 1.2, 3.75); A.box(.14, .25, 1.6, stoneM, 8.98, 2.45, 3.0);
const dk = A.mat(0x14100c); A.box(.05, 2.3, 1.4, dk, 9.1, 1.15, 3.0);
// serving hatch to the dining hall (east): a shutter that slides up
const shutter = A.box(.05, 1.1, 1.2, pine, 8.95, 1.45, 5.2); const hatchFrame = A.mat('dark_wood', { tile: .5, color: 0x7a5a42 });
A.box(.12, .06, 1.3, hatchFrame, 8.93, .88, 5.2); A.box(.12, .06, 1.3, hatchFrame, 8.93, 2.02, 5.2); A.box(.4, .04, 1.3, A.mat('dark_wood', { tile: .5, color: 0x8a6a52 }), 8.8, .9, 5.2);
A.box(.05, 1.1, 1.2, dk, 9.05, 1.45, 5.2);
A.use({ id: 'hatch', obj: shutter, label: () => S.hatch ? 'slide the serving hatch shut' : 'slide the serving hatch up', dist: 3, act() { S.hatch = !S.hatch; A.sfx('foley/drawer_open', .5); A.to(shutter.position, { y: S.hatch ? 2.45 : 1.45 }, 1.0, null);
  A.note(S.hatch ? 'The hatch slides up. Beyond it, a long dark table and the echo of the dining hall.' : 'The hatch slides shut.', 'Everything for a feast goes through here.'); } });

/* ---------- the great hearth with its crane and Big Agnes ---------- */
const fireL = A.pt(0xff8a3c, 2.2, 9, 4.3, 1.0, .5, true); A.flicker(fireL, .18, 8);
A.box(.4, 3.0, 1.0, stoneM, 2.8, 1.5, .5); A.box(.4, 3.0, 1.0, stoneM, 5.8, 1.5, .5);
A.box(3.0, 1.2, 1.0, stoneM, 4.3, 3.1 + .0, .5); A.box(3.4, .24, 1.1, oak, 4.3, 2.25, .55); // lintel beam
A.box(3.4, .12, .12, oak, 4.3, 3.05, 1.0); A.box(2.2, 1.4, .9, stoneM, 4.3, 3.85, .45);
A.box(3.0, .2, 1.0, stoneM, 4.3, .1, .5); A.box(2.8, 1.9, .06, A.mat(0x14100d), 4.3, 1.15, .03);
A.solid(2.6, 0, 6.0, 1.05);
const logs = [[3.6, .25], [4.0, .25], [4.4, .28], [3.8, .38], [4.2, .4]].map(([x, y], i) => { const l = A.cyl(.07, .075, .9, A.mat(0x3a2a1c, { rough: .95 }), x, y, .5, 8); l.rotation.z = Math.PI / 2 + (i - 2) * .04; l.rotation.y = (i - 2) * .15; return l; });
const embers = A.box(2.0, .06, .6, A.mat(0xff5a1a, { emissive: 0xff4a10, eI: 1.6, rough: .9 }), 4.3, .22, .5);
const flames = [3.5, 4.0, 4.5, 5.0].map((x, i) => A.flame(x, .3, .5, .5 - i % 2 * .1, .8, scene));
const fireGlow = A.glow(4.3, .6, .6, 2.4, 0xff8a3c);
const crane = A.grp(3.15, 0, .75); A.cyl(.04, .04, 2.2, iron, 0, 1.1, 0, 8, crane); const arm = A.grp(0, 1.9, 0, crane);
A.box(1.35, .05, .05, iron, .68, 0, 0, arm); A.box(.05, .05, .05, iron, 1.3, -.02, 0, arm); A.cyl(.01, .01, .8, iron, 1.1, -.4, 0, 5, arm);
const agnes = A.copperPot(.3, .34, 1.1, -1.55, 0, arm, true); agnes.scale.set(1, 1, 1);
const brace = A.box(.9, .05, .05, iron, .45, -.35, 0, arm); brace.rotation.z = .7;
A.steamer(4.2, 1.1, .55, () => !S.crane || S.mode === 'morning', 1.6, 0xffffff, .12);
A.use({ id: 'crane', obj: [crane], label: () => S.crane ? 'swing the pot back over the fire' : 'swing the big pot out of the fire', dist: 3.2, act() {
  S.crane = !S.crane; A.sfx('fire/log_settle', .4); A.sfx('castle/beam_creak_1', .3); A.to(crane.rotation, { y: S.crane ? -.95 : 0 }, 1.6, null);
  A.note(S.crane ? 'The iron crane swings the big pot out into the room.' : 'The pot swings back over the flames.', '"Big Agnes". Large enough to bathe in; she once fed forty students through a two-week storm.'); } });
A.use({ id: 'fire', obj: [embers, flames[1]], label: 'poke the fire', dist: 3.4, act() { S.kick = 6; A.sfx('fire/fire_ignite_whoosh', .5); A.note('You turn the logs with the poker. The vault throws the shadows up.'); } });
// pots and ladles hung on the hearth wall
[[6.4, 2.1, .15], [6.7, 1.9, .15]].forEach(([x, y, z], i) => { A.cyl(.012, .012, .08, iron, x, y + .1, z, 5); A.copperPot(.1 + i * .03, .12 + i * .04, x, y - .12, z, scene).rotation.z = 0; });

/* ---------- bread oven (and the cookbook behind it) ---------- */
const oven = A.grp(6.5, 0, .4); A.box(.9, 1.2, .8, stoneM, 0, .6, 0, oven); const dome = A.sph(.5, stoneM, 0, 1.2, 0, oven, 18, 10); dome.scale.set(.9, .5, .7);
const ovenDoor = A.grp(-.3, .65, .4, oven); const od = A.box(.5, .45, .04, iron, .25, 0, 0, ovenDoor); A.sph(.03, brass, .45, 0, .04, ovenDoor, 8, 6);
const ovenGlow = A.box(.5, .44, .02, A.mat(0xff7a2a, { emissive: 0xff5a10, eI: 0, rough: 1 }), .25, 0, -.03, ovenDoor);
A.plane(.3, .1, new T.MeshBasicMaterial({ map: A.canvasTex(128, 48, (g) => { g.fillStyle = '#707070'; g.fillRect(0, 0, 128, 48); g.fillStyle = '#222'; g.font = '30px serif'; g.textAlign = 'center'; g.fillText('MCCXXIV', 64, 34); }) }), .25, .12, .025, 0, ovenDoor);
A.solid(6.05, 0, 7.0, .85);
const cookbook = A.grp(6.95, .75, .1); A.box(.22, .05, .16, A.mat(0x6a2a40, { rough: .6 }), 0, 0, 0, cookbook); A.box(.2, .012, .15, A.mat(0xe6dcc0), .005, .035, 0, cookbook); cookbook.visible = false;
A.use({ id: 'oven', obj: [oven], label: () => S.oven ? 'close the bread oven door' : 'open the bread oven door', dist: 3, act() {
  S.oven = !S.oven; A.sfx('foley/wardrobe_door', .35); A.to(ovenDoor.rotation, { y: S.oven ? -1.6 : 0 }, .7, null); ovenGlow.material.emissiveIntensity = S.oven ? 1.6 : 0;
  if (S.oven) { A.note('Warm air and the smell of rye. The door is stamped with the founding date.', 'There is something wedged in the gap behind the oven.'); cookbook.visible = true; } } });
A.use({ id: 'cookbook', obj: cookbook, hidden: () => !S.book && !S.oven, label: 'read the cookbook behind the oven', dist: 2.6, act() { S.book = true; A.sfx('paper/page_turn_1', .5);
  A.page('<h2>Enchanted Desserts</h2><p><b>Cloudberry fool.</b> Fold the cream until it forgets which way is down. Serve quickly, before it floats off the plate.</p><p><b>Moonlit honey cake.</b> Bake at the hour of the dark moon. Leave one slice on the sill for whoever is up late.</p><p><b>Singing-pea custard.</b> Do not use the peas if they are still humming. (Elenwë: <i>they were only humming.</i>)</p><small>In three hands, the last a child’s: "also add more sugar".</small>'); } });

/* ---------- the iron range, kettle, and tea and coffee ---------- */
const range = A.grp(7.85, 0, .38); A.box(1.5, .88, .72, iron, 0, .44, 0, range); A.box(1.5, .04, .74, iron, 0, .9, 0, range); A.box(1.52, .012, .04, nickel, 0, .93, .37, range);
[-.45, -.15, .15, .45].forEach((x, i) => A.cyl(.1, .1, .01, black, x, .925, -.05, 14, range)); [-.3, .3].forEach(x => A.box(.5, .4, .02, black, x, .45, .37, range)); A.box(.04, .04, .6, nickel, 0, .78, .4, range);
A.cyl(.1, .1, 3.0, iron, .5, 2.4, -.2, 10, range);
const rangeGlow = A.pt(0xff7a30, 0, 3.4, 7.85, .6, 1.1, false);
const rKettle = A.mdl('kettle', { h: .22 }, 7.6, .94, .35, .4); if (!rKettle) A.cyl(.08, .1, .18, copper, 7.6, 1.03, .35, 12); const rk = rKettle || scene.children[scene.children.length - 1];
A.steamer(7.62, 1.2, .4, () => S.kettle, 3, 0xffffff, .09);
let kTimer = 0;
A.use({ id: 'kettle', obj: [rk], label: () => S.kettle ? 'take the kettle off the range' : 'put the kettle on', dist: 3, act() { S.kettle = !S.kettle; if (S.kettle) { A.sfx('tea/kettle_boil_whistle', .4); A.note('The kettle comes to the boil on the cast-iron range.', 'About a hundred and fifty years old, and still the best at it.'); } else A.note('You lift it off the heat.'); } });
// pans on the wall by the range and Elenwë's apron
A.cyl(.14, .14, .03, iron, 8.0, 1.8, .06, 14).rotation.x = Math.PI / 2; A.box(.3, .03, .03, iron, 8.25, 1.8, .06);
const apron = A.plane(.42, .6, new T.MeshStandardMaterial({ color: 0xd8c8b0, roughness: 1, side: T.DoubleSide }), 8.55, 1.55, .08, 0); A.box(.16, .02, .02, brass, 8.55, 1.88, .06);
const apronUse = A.use({ id: 'apron', obj: apron, label: 'look at the apron on the hook', dist: 2.8, act() { A.note('Elenwë’s apron, floured to the elbows on one side. A smear of jam on the pocket.', 'She bakes with you, sneaks dough, and flicks flour at you when you are not looking.'); } });
// tea and coffee station, east wall
const station = A.grp(8.7, 0, 1.5); A.box(.6, .9, 1.3, oak, 0, .45, 0, station); A.box(.64, .04, 1.34, A.mat('lacquered_cherry_wood', { tile: .6, color: 0xc8a888 }), 0, .92, 0, station);
A.box(.4, .04, 1.2, oak, .1, 1.6, 0, station); A.box(.4, .04, 1.2, oak, .1, 1.95, 0, station);
for (let i = 0; i < 9; i++) { const t = A.mdl('tin', { h: .1 }, 8.7 + .05, 1.62, .9 + i * .11 + .0, 0); if (t) t.position.set(8.82, 1.62, .95 + i * .12); else A.cyl(.04, .04, .1, A.mat([0x8a2a2a, 0x2a5a4a, 0x3a3a6a][i % 3]), 8.82, 1.67, .95 + i * .12, 8); }
const grinder = A.mdl('grinder', { h: .26 }, 8.75, .94, 1.0, -1.57); if (!grinder) A.box(.15, .22, .15, brass, 8.75, 1.05, 1.0);
const stTea = A.mdl('teapot', { h: .2 }, 8.7, .94, 1.9, 0);
A.solid(8.4, .85, 9, 2.15);
A.use({ id: 'grinder', obj: grinder || scene, hidden: () => !grinder, label: 'grind some coffee', dist: 2.6, act() { A.sfx('foley/drawer_open', .3); for (let i = 0; i < 6; i++) setTimeout(() => A.puff(8.75, 1.25, 1.0, 0x8a6040, .08, 2.4, .15, { alpha: .35 }), i * 200);
  A.note('The brass grinder crunches, and the whole kitchen smells of coffee.', 'It has ground coffee every morning for seventy years. A wedding gift to a former cook.'); } });
A.use({ id: 'teapot', obj: stTea || A.proxy(.2, .2, .2, 8.7, 1.04, 1.9), label: 'pour a cup of tea', dist: 2.6, act() { A.sfx('tea/tea_pour', .6); setTimeout(() => A.sfx('tea/cup_clink_1', .4), 900); A.puff(8.7, 1.15, 1.9, 0xffffff, .1, 2.4, .2);
  A.note('Hot tea, the colour of the evening. You have a cup and nowhere to be.', 'A shelf of tea tins, all labelled in different hands.'); } });

/* ---------- the sycamore table, benches, and the spoons ---------- */
const tableRoot = A.grp(4.8, 0, 3.175);
A.box(3.8, .08, 1.05, sycamore, 0, .76, 0, tableRoot); [-1.7, 1.7].forEach(x => [-.4, .4].forEach(z => A.box(.1, .72, .08, oak, x, .36, z, tableRoot))); A.box(3.4, .06, .08, oak, 0, .3, 0, tableRoot);
const leaves = [-1, 1].map(s => { const l = A.box(.62, .06, 1.0, sycamore, s * 1.45, .72, 0, tableRoot); l.userData.s = s; return l; });
const benches = [-.95, .95].map(z => { const b = A.box(3.6, .05, .35, A.mat('white_oak_veneer', { tile: .6, color: 0xc8aa80 }), 0, .45, z, tableRoot); [-1.6, 1.6].forEach(x => A.box(.08, .43, .3, oak, x, .22, z, tableRoot)); return b; });
const tSol = A.solid(2.9, 2.2, 6.7, 4.15);
// sit on the benches: three places each, facing the table; a step away stands you up outside the table's edge
[[-.95, Math.PI, 1.75], [.95, 0, 4.6]].forEach(([bz, yaw, sz]) => [-1.2, 0, 1.2].forEach(bx => {
  const wx = 4.8 + bx, wz = 3.175 + bz, hit = A.proxy(1.0, .12, .4, bx, .5, bz, tableRoot);
  A.use({ obj: hit, dist: 2.6, label: () => A.seat ? 'get up from the bench' : 'sit on the bench', act() { if (A.seat) { A.standUp(); return; } A.sit(wx, wz + (bz < 0 ? .05 : -.05), yaw, { eye: 1.12, pitch: -.22, stand: { x: wx, z: sz } }); A.sfx('foley/wardrobe_door', .2); } });
}));
// table things: loaves (morning), bowls, jam-jar candles (night)
const loaves = []; for (let i = 0; i < 4; i++) { const l = A.sph(.13, A.mat(0xb8803a, { rough: .8 }), -.8 + i * .32, .85, -.05 + (i % 2) * .15, tableRoot, 12, 8); l.scale.set(1.5, .7, 1); l.rotation.y = i * .5; loaves.push(l); }
const bowl = A.grp(0, .8, .1, tableRoot); A.lathe([[0, 0], [.1, .02], [.18, .12], [.16, .12], [.08, .04], [0, .03]], A.mat(0xe8e2d4, { rough: .3 }), 0, 0, 0, 16, bowl);
const candles = [-1.2, -.4, .4, 1.2].map((x, i) => { const g = A.grp(x, .8, -.3 + (i % 2) * .5, tableRoot); A.jar(0, 0, 0, .04, .09, null, g); const c = A.candle(0, .0, 0, { h: .06 }, g); const lt = c.flameG; if (lt) lt.visible = false; if (c.glowS) c.glowS.visible = false; g.userData.c = c; return g; });
// enchanted spoons that wander the table
const spoons = [0, 1, 2, 3, 4].map(i => { const g = A.grp(-.9 + i * .3, .81, 0, tableRoot); const hd = A.box(.02, .012, .22, A.mat(0x9a7a50, { rough: .7 }), 0, 0, .0, g); const cp = A.sph(.035, A.mat(0x9a7a50, { rough: .7 }), 0, 0, -.12, g, 10, 6); cp.scale.y = .4; g.userData = { t: rnd() * 9, bx: g.position.x, bz: (i - 2) * .12, sp: .4 + rnd() * .5 }; return g; });
A.tickers.push((dt, t) => { spoons.forEach((g, i) => { if (!S.spoons) { g.position.y = lerp(g.position.y, .81, .2); return; } const u = g.userData; u.t += dt * u.sp;
  const x = 4.8 - 4.8 + Math.sin(u.t * .6 + i) * 1.3 + (i - 2) * .15, z = Math.sin(u.t * .9 + i * 2) * .35; g.position.set(x, .81 + Math.abs(Math.sin(u.t * 3)) * .02, z); g.rotation.y = Math.atan2(Math.cos(u.t * .6 + i) * .6, Math.cos(u.t * .9 + i * 2) * .3) + Math.sin(u.t * 3) * .2; }); });
A.use({ id: 'spoons', obj: spoons, label: () => S.spoons ? 'tell the spoons to rest' : 'charm the spoons', dist: 3, act() { S.spoons = !S.spoons; A.sfx('tea/spoon_stir', .5);
  A.note(S.spoons ? 'The spoons and whisks wake and start to stir and wander the table.' : 'The spoons lie still, a little sulky.', 'They sulk if you use metal spoons instead.'); } });
A.use({ id: 'table', obj: [tableRoot.children[0], ...leaves], label: () => S.table ? 'push the table leaves in' : 'pull out the table leaves for a feast', dist: 3, act() {
  S.table = !S.table; A.sfx('foley/drawer_open', .5); leaves.forEach(l => A.to(l.position, { x: l.userData.s * (S.table ? 2.35 : 1.45), y: S.table ? .76 : .72 }, 1.4, null));
  A.to(tSol, { x0: S.table ? 2.3 : 2.9, x1: S.table ? 7.3 : 6.7 }, 1.4, null); A.to(tableRoot.children[1], {}, .1, null);
  A.note(S.table ? 'The end leaves pull out on feast days.' : 'The leaves slide back under.', 'The hollows in the top were worn by four hundred years of kneading.'); } });

/* ---------- herb rack on a pulley ---------- */
const herbs = A.grp(4.8, 3.3, 1.7); A.box(3.6, .05, .06, oak, 0, 0, 0, herbs);
const hcols = [0x5a7a3a, 0x7a8a5a, 0x8a7ab0, 0x4a6a3a, 0x9a9a6a, 0x6a8a5a, 0x7a5a8a];
for (let i = 0; i < 14; i++) { const c = A.cyl(.0, .05 + rnd() * .02, .3, A.mat(hcols[i % hcols.length], { rough: 1 }), -1.6 + i * .25, -.18, 0, 6, herbs); c.rotation.z = (rnd() - .5) * .2; A.cyl(.004, .004, .1, A.mat(0xb8a078), -1.6 + i * .25, -.02, 0, 4, herbs); }
const ropes = [-1.7, 1.7].map(x => A.cyl(.008, .008, 1.2, A.mat(0xb8a078, { rough: 1 }), x, 1.2, 0, 4, herbs));
A.box(3.6, .05, .08, brass, 4.8, 4.05, 1.7);
function ropeFix() { ropes.forEach(r => { const top = 4.05, len = top - herbs.position.y; r.scale.y = len; r.position.y = len / 2; }); }
A.tickers.push(ropeFix);
A.use({ id: 'herbs', obj: herbs, label: () => S.herbs ? 'haul the herb rack back up' : 'lower the herb rack on its pulley', dist: 4, act() { S.herbs = !S.herbs; A.sfx('castle/beam_creak_2', .3); A.to(herbs.position, { y: S.herbs ? 1.9 : 3.3 }, 1.6, null);
  if (S.herbs) A.note('Rosemary, thyme, sage, lavender and sea fennel. It smells like a summer you haven’t had yet.'); } });

/* ---------- sink, window ledge, view ---------- */
A.box(.7, .9, 1.4, stoneM, .35, .45, 3.45); A.box(.5, .08, 1.0, A.mat(0x2a2e34, { rough: .7 }), .4, .92, 3.45); A.solid(0, 2.75, .75, 4.15);
const tap = A.grp(.1, .95, 3.45); A.cyl(.02, .02, .3, brass, 0, .15, 0, 8, tap); A.box(.2, .03, .03, brass, .1, .3, 0, tap);
const stream = A.cyl(.008, .008, .3, A.mat(0xbcd8e8, { rough: .1 }), .2, .17 + .95, 3.45, 5); stream.visible = false; stream.userData.noPick = true;
A.use({ id: 'tap', obj: tap, label: () => S.tap ? 'stop the pump' : 'work the sink pump', dist: 2.4, act() { S.tap = !S.tap; stream.visible = S.tap; if (S.tap) { A.sfx('tea/tea_pour', .55); setTimeout(() => { S.tap = false; stream.visible = false; }, 2400); A.note('Cold water from the well, into a stone sink worn smooth.'); } } });
A.box(1.8, .06, .26, stoneM, .1, 1.04, 3.45).rotation.y = Math.PI / 2; // window ledge
const pie = A.grp(.15, 1.07, 3.45); A.cyl(.12, .1, .04, A.mat(0xc8903a, { rough: .8 }), 0, .02, 0, 14, pie); A.cyl(.1, .1, .01, A.mat(0xe0b060, { rough: .8 }), 0, .045, 0, 14, pie); pie.visible = true;
A.use({ id: 'pie', obj: pie, label: 'look at the pie on the ledge', dist: 2.6, act() { A.note('A pie, cooling. Every pie in Wrenhaven’s history has cooled on this ledge.', 'The cooks insist it is what makes them taste of weather.'); } });
const viewC = document.createElement('canvas'); viewC.width = 1024; viewC.height = 640; const vgc = viewC.getContext('2d');
const viewTex = new T.CanvasTexture(viewC); viewTex.encoding = T.sRGBEncoding; viewTex.minFilter = T.LinearFilter;
A.view(-24, 5, 3.45, 28, 40, Math.PI / 2, viewTex);
A.glass(-.05, 2.2, 3.45, 1.45, 2.2, Math.PI / 2, scene);
A.box(.05, 2.4, .05, A.mat('dark_wood', { tile: .5, color: 0xe8e0c8 }), -.02, 2.3, 3.45); A.box(.05, .05, 1.5, A.mat('dark_wood', { tile: .5, color: 0xe8e0c8 }), -.02, 2.0, 3.45);
A.box(.07, .05, .07, nickel, .3, 1.6, 3.45); // a copper rain chain by the garden door is suggested by a green line
const rainChain = A.cyl(.008, .008, 2.2, copper, -.06, 1.1, 1.95, 5);

/* ---------- Pip's bed, and Pip ---------- */
const pip = A.grp(7.88, 0, 1.28); A.lathe([[.0, .0], [.25, .0], [.29, .08], [.27, .14], [.22, .14], [.2, .06], [0, .04]], A.mat('wool_boucle', { tile: .4, color: 0xa08a70, rough: 1 }), 0, 0, 0, 20, pip);
const cat = A.grp(0, .1, 0, pip), catM = A.mat(0x6a5a4a, { rough: 1 }); const cbody = A.sph(.13, catM, 0, .08, 0, cat, 12, 8); cbody.scale.set(1.5, .8, 1);
A.sph(.07, catM, .16, .09, .05, cat, 10, 8); A.box(.03, .05, .02, catM, .19, .16, .08, cat); A.box(.03, .05, .02, catM, .19, .16, .02, cat); A.cyl(.02, .015, .22, catM, -.2, .06, .0, 6, cat).rotation.z = 1.4;
cat.rotation.y = .5;
A.tickers.push((dt, t) => { cat.scale.y = 1 + Math.sin(t * 1.6) * .03 + (S.pet > 0 ? Math.sin(t * 8) * .01 : 0); S.pet = Math.max(0, S.pet - dt); });
A.use({ id: 'pip', obj: pip, label: 'stroke Pip', dist: 2.6, act() { S.pet = 4; A.sfx('creatures/cat_purr', .5); A.note('Pip purrs without opening an eye.', 'He sleeps in the cat bed, and also everywhere else.'); } });

/* ---------- dresser (secret servants' stair) ---------- */
const dresserPivot = A.grp(7.4, 0, 6.77);
const dres = A.grp(-1.1, 0, 0, dresserPivot);
A.box(2.2, 1.3, .2, pine, 0, 1.65, -.13, dres); [-.55, .55].forEach(x => A.box(1.0, .9, .02, A.mat(0x14100c), x, 1.6, -.02, dres));   // the hutch stands at the back of the cupboard, so what is on the cupboard is in front of it
A.box(2.2, 1.0, .46, A.mat('white_oak_veneer', { tile: .6, color: 0xa88c60 }), 0, .5, 0, dres);
for (let i = 0; i < 7; i++) { const g = A.grp(-.9 + i * .3, 1.45 + (i % 2) * .6, .01, dres); const p = new T.Mesh(new T.CircleGeometry(.12, 20), new T.MeshStandardMaterial({ map: A.canvasTex(64, 64, (c) => { c.fillStyle = '#f2f0ea'; c.fillRect(0, 0, 64, 64); c.strokeStyle = '#2a4a8a'; c.lineWidth = 3; for (let r = 8; r < 32; r += 8) { c.beginPath(); c.arc(32, 32, r, 0, 7); c.stroke(); } }), roughness: .3 })); g.add(p); }
const dcups = [0xeee8dc, 0xd8e0d0, 0xe8d0c8, 0xd0d8e8, 0xf0e8c8].map((c, i) => A.cup(.05 + i * .2, 1.0, .12, c, dres)); dcups.forEach(c => c.position.y = 1.02);
const chipped = dcups[2];
for (let i = 0; i < 3; i++) A.copperPot(.07, .07, -.85 + i * .23, 1.0, .12, dres, false).position.y = 1.02;
dres.rotation.y = Math.PI; // its face looks north into the room
const dSol = A.solid(5.2, 6.55, 7.4, 7.0);
// the doorway behind it: a dark stair going up
A.box(.9, .06, .45, A.mat(0x0c0a08), 5.95, 2.17, 7.02); const stairDark = A.box(.9, 2.1, .3, A.mat(0x0b0907), 5.95, 1.05, 7.15);
for (let i = 0; i < 5; i++) A.box(.8, .08, .26, A.mat(0x4a3a2a), 5.95, .1 + i * .35, 6.92 + i * .05, scene).castShadow = false;
const stairLamp = A.pt(0xffb060, 0, 3.8, 5.95, 1.4, 6.6, false);
A.use({ id: 'dresser', obj: dres, label: () => S.dresser ? (S.stair ? 'go up the servants’ stair' : 'look behind the dresser') : 'pull the dresser out from the wall', dist: 3, act() {
  if (!S.dresser) { S.dresser = true; A.sfx('castle/beam_creak_1', .5); A.to(dresserPivot.rotation, { y: -1.15 }, 1.6, () => { dSol.on = false; stairLamp.intensity = 1.0; }); A.note('The dresser swings out on a hidden hinge. Behind it: a narrow door and a stair, going up.', 'The servants’ stair, straight to Elenwë’s room. Pip knew all along.'); }
  else { S.stair = true; A.go('../elenwes-room/index.html?from=stair', 'The stair is steep and dark.', 900); } } });
A.use({ id: 'teacup', obj: chipped, label: 'look at the chipped teacup', dist: 2.4, act() { A.note('The dresser’s chipped teacup. Elenwë’s favourite. She’ll offer it to you when you’re close.', 'There is a tiny chip on the rim, exactly lip-sized.'); } });
A.use({ id: 'recipe-cards', obj: A.box(.28, .02, .2, A.mat(0xe8dcc0, { rough: 1 }), -.17, 1.01, .1, dres), label: 'read the recipe cards', dist: 2.6, act() { A.sfx('paper/paper_handle', .4); A.page('<h2>Recipe cards</h2><p><b>Rainy-Day Buns.</b> Flour, butter, patience, a pinch of the sea. Three hands have written on it: <i>less sugar · more sugar · MORE.</i></p><p><b>Shopping list (unfinished):</b> eggs, salt, candles, jam jars, something for the cat, —</p><small>Splattered with batter, in three generations of handwriting.</small>'); } });

/* ---------- the pantry: walled corner, shelves, cellar steps, the magic door ---------- */
A.wall({ ax: 'x', at: 4.5, a: 0, b: 2.1, h: 2.6, t: .18, mat: white });
A.wall({ ax: 'z', at: 3.0, a: 4.5, b: 7, h: 2.6, t: .18, mat: white });
A.box(3.1, .1, 2.6, oak, 1.55, 2.65, 5.75); // pantry ceiling
A.box(.12, 2.6, .2, oak, 2.1, 1.3, 4.5); A.box(.12, 2.6, .2, oak, 3.0, 1.3, 4.5);
const pantryL = A.pt(0xffc890, .8, 5, 1.6, 2.3, 5.5, false); A.flicker(pantryL, .06, 3);
// shelves along the south wall, jars, sacks
A.box(2.6, 2.0, .04, pine, 1.55, 1.0, 6.98); [.27, 2.83].forEach(x => A.box(.04, 2.0, .44, pine, x, 1.0, 6.78));   // open shelving: the jars stand on the shelves [.45, .9, 1.35, 1.8].forEach(y => A.box(2.6, .03, .44, oak, 1.55, y, 6.78));
const jarCols = [0xb8302a, 0xd8a24a, 0x6a2a50, 0x8a3a2a, 0x3a6a3a, 0xd8c070, 0x9a2a3a];
for (let r = 0; r < 4; r++) for (let i = 0; i < 6; i++) { if (r === 2 && i >= 3) continue;   // the honey, the peas and the salt have those places
  const j = A.jar(.55 + i * .4 + (r % 2) * .1, [.46, .91, 1.36, 1.81][r], 6.74, .07, .16 + (i % 2) * .04, jarCols[(i + r) % jarCols.length]); if (r === 2 && i === 1) j.userData.honey = true; }
const honey = A.jar(1.75, 1.36, 6.74, .08, .2, null); A.cyl(.075, .07, .14, A.mat(0xffe08a, { emissive: 0xffc860, eI: .8, rough: .3 }), 1.75, 1.43, 6.74, 12);
const peas = A.jar(2.15, 1.36, 6.74, .08, .2, 0x7aa850); const saltJar = A.jar(2.55, 1.36, 6.74, .07, .16, 0xe8eef0);
A.use({ id: 'honey', obj: honey, label: 'look at the moonlit honey', dist: 2.4, act() { A.note('Moonlit honey. It glows faintly, even at noon.', 'Spread it on anything. Eat it when the moon is dark.'); } });
A.use({ id: 'peas', obj: peas, label: 'listen to the singing peas', dist: 2.4, act() { A.sfx('music/music_box_lullaby', .2); A.note('The peas in the jar are humming. Very softly. Almost in tune.', '"They were only humming," says Elenwë.'); } });
A.use({ id: 'salt', obj: saltJar, label: 'look at the fog-salt', dist: 2.4, act() { A.note('Fog-salt, grey as a morning and cool to the touch. A pinch puts the day into a soup.'); } });
[[2.6, 6.3], [2.35, 6.45], [.5, 6.4]].forEach(([x, z], i) => { const f = A.cushion(.4, .2, .3, A.mat('linen', { tile: .3, color: 0xf0e8d8, rough: 1 }), x, .1, z); f.rotation.y = i; });
A.solid(.25, 6.56, 2.85, 7);
// cellar steps (down to the Wine Cellar): a dark opening in the floor with steps
const hole = A.box(1.1, .06, 1.0, A.mat(0x0a0806), 1.55, .005, 5.3);   // with floor round it: the shelves and the magic door are reached past it hole.userData.block = false;
const stepsG = A.grp(0, 0, 0); for (let i = 0; i < 5; i++) A.box(1.0, .06, .2, A.mat(0x6a6460), 1.55, -.06 - i * .15, 4.9 + i * .2, stepsG);
A.box(.04, .9, 1.0, oak, 1.0, .45, 5.3); A.box(1.1, .04, .04, oak, 1.55, .9, 4.8);
A.use({ id: 'cellar', obj: [hole, stepsG], label: 'go down the cellar steps', dist: 2.6, act() { A.go('../wine-cellar/index.html?from=pantry', 'Cool air and the smell of oak and old wine. The steps go on down into dark. The Wine Cellar isn’t finished yet.', 900); } });
A.solid(1.0, 4.8, 2.1, 5.8);
// the magic door to the greenhouse, west wall of the pantry
const gh = door({ ax: 'z', hx: -.02, hz: 5.4, w: .8, h: 2.2, rot: -1, mat: A.mat(0x3a7a4a, { rough: .45 }) }); gh.g.rotation.y = -Math.PI / 2; gh.g.position.set(.0, 0, 5.4);
const ghRing = new T.Mesh(new T.TorusGeometry(.18, .01, 6, 30), new T.MeshBasicMaterial({ color: 0x9aff8a, transparent: true, opacity: .8, fog: false })); ghRing.position.set(.4, 1.4, .05); gh.leaf.add(ghRing);
const ghLight = A.pt(0x8aff90, .5, 3, .4, 1.3, 5.8, false);
A.tickers.push((dt, t) => { ghRing.material.opacity = .5 + Math.sin(t * 2) * .3; });
swingDoor('door-greenhouse', gh, 'open the green magic door', '../greenhouse/index.html?from=kitchen', 'Warm green air and the drip of leaves, then the door shivers shut. The Greenhouse isn’t finished yet.', -1.3, [-.3, 5.4, 0, 6.2]);

/* ---------- lamp, light and mode ---------- */
let lampG = A.grp(4.8, 0, 3.2); const chain = A.cyl(.008, .008, 1.1, iron, 0, 3.8, 0, 4, lampG); const lampBody = A.grp(0, 3.0, 0, lampG);
A.cyl(.12, .16, .2, A.mat(0x2a2a20, { rough: .5, metal: .6 }), 0, .1, 0, 12, lampBody); const lampGlass = A.cyl(.1, .1, .22, new T.MeshStandardMaterial({ color: 0xffd890, emissive: 0xffa850, emissiveIntensity: 0, transparent: true, opacity: .8 }), 0, .0, 0, 12, lampBody); lampGlass.position.y = -.05;
const lampL = A.pt(0xffc080, 0, 8, 4.8, 2.9, 3.2, true); A.flicker(lampL, .04, 3);
A.use({ id: 'lamp', obj: lampBody, label: () => S.lamp ? 'turn the oil lamp down' : 'turn the oil lamp up', dist: 4, act() { S.lamp = !S.lamp; A.sfx('candle/match_strike', .3); } });
const look = { dir: .8, hemi: .6, exp: 1.05, fire: .5, range: .3 }; look.fog = new T.Color(0x2a2622);
const hemi = new T.HemisphereLight(0xcfd8e0, 0x4a3828, .6); scene.add(hemi);
const sun = new T.DirectionalLight(0xfff0d0, .8); sun.position.set(-8, 7, 3.4); sun.target.position.set(2, 0, 3.4); scene.add(sun, sun.target);
if (!A.touch && QS.get('q') !== 'low') { sun.castShadow = true; sun.shadow.mapSize.set(1024, 1024); const c = sun.shadow.camera; c.left = -6; c.right = 6; c.top = 6; c.bottom = -6; c.near = 2; c.far = 24; sun.shadow.bias = -.0004; }
const tgt = { dir: 0, hemi: 0, exp: 1, fire: 0, range: 0, lamp: 0, cand: 0 }; tgt.fog = new T.Color();
function setTargets() { const rain = A.rainAmt[A.rain], night = S.mode === 'night', dim = 1 - rain * .4;
  if (!night) { Object.assign(tgt, { dir: .95 * dim, hemi: .38 * dim + .06, exp: .93, fire: 1.0, range: 1.0, lamp: 0, cand: 0 }); sun.color.setHex(0xfff0d0); hemi.color.setHex(0xcfd8e0); tgt.fog.setHex(0x2a2622); }
  else { Object.assign(tgt, { dir: .12, hemi: .1, exp: 1.05, fire: .4, range: .25, lamp: 1, cand: 1 }); sun.color.setHex(0x6f86b0); hemi.color.setHex(0x30384a); tgt.fog.setHex(0x120e0c); } }
function paintView(t) { const night = S.mode === 'night', rain = A.rainAmt[A.rain], w = 1024, h = 640, g = vgc, hz = h * .62;
  let gr = g.createLinearGradient(0, 0, 0, hz); gr.addColorStop(0, night ? '#0e1522' : '#b8c8d4'); gr.addColorStop(1, night ? '#1e2a30' : '#d8e0d8'); g.fillStyle = gr; g.fillRect(0, 0, w, hz);
  g.fillStyle = night ? '#0b1a14' : '#3f5a3a'; g.beginPath(); g.moveTo(0, hz - 10); for (let x = 0; x <= w; x += 32) g.lineTo(x, hz - 40 - Math.abs(Math.sin(x * .02)) * 50); g.lineTo(w, hz); g.lineTo(0, hz); g.fill(); // forest edge
  gr = g.createLinearGradient(0, hz, 0, h); gr.addColorStop(0, night ? '#14301a' : '#6a8a4a'); gr.addColorStop(1, night ? '#0a1a0c' : '#3e5a30'); g.fillStyle = gr; g.fillRect(0, hz, w, h - hz);
  g.fillStyle = night ? '#1a1410' : '#5a4430'; [[120, 450, 260], [420, 460, 260], [720, 470, 240]].forEach(([x, y, ww]) => g.fillRect(x, y, ww, 40)); // raised beds
  g.fillStyle = night ? '#16301a' : '#4f8a3a'; for (let i = 0; i < 60; i++) g.fillRect(130 + (i * 37) % 800, 440 + (i % 3) * 8, 10, 12);
  g.fillStyle = night ? '#0a1008' : '#4a3a28'; g.fillRect(860, hz - 90, 16, 100); g.fillStyle = night ? '#0e2410' : '#4a7a3a'; g.beginPath(); g.arc(868, hz - 120, 80, 0, 7); g.fill(); if (!night) { g.fillStyle = '#c84a3a'; for (let i = 0; i < 8; i++) g.fillRect(820 + i * 14, hz - 150 + (i * 13) % 60, 6, 6); } // apple tree
  g.strokeStyle = '#2a2018'; g.lineWidth = 3; g.beginPath(); g.moveTo(40, hz - 120); g.lineTo(300, hz - 128 + Math.sin(t) * 3); g.stroke(); g.fillStyle = night ? '#a0a0b0' : '#f0eee8'; for (let i = 0; i < 4; i++) g.fillRect(70 + i * 55, hz - 118 + Math.sin(t + i) * 4, 34, 46); // washing line
  g.fillStyle = `rgba(${night ? '40,55,80' : '170,185,190'},${rain * .4})`; g.fillRect(0, 0, w, h); viewTex.needsUpdate = true; }
let pt_ = 0; S.kick = 0;
A.tickers.push((dt, t) => { pt_ += dt; if (pt_ > .25) { pt_ = 0; paintView(t); }
  const e = 1 - Math.exp(-2.2 * dt); ['dir', 'hemi', 'exp', 'fire', 'range'].forEach(k => look[k] = lerp(look[k], tgt[k], e)); look.fog.lerp(tgt.fog, e);
  sun.intensity = look.dir; hemi.intensity = look.hemi; A.renderer.toneMappingExposure = look.exp; scene.fog.color.copy(look.fog);
  S.kick = Math.max(0, S.kick - dt); const lvl = look.fire + S.kick / 6 * .8; fireL.intensity = 2.2 * lvl; A.flick.find(f => f.l === fireL).base = 2.2 * lvl; flames.forEach(f => f.userData.s = .4 + lvl * .7); fireGlow.material.opacity = Math.min(1, .3 + lvl * .5); embers.material.emissiveIntensity = .6 + lvl;
  rangeGlow.intensity = look.range * .9; const lampT = S.lamp ? 1.8 : tgt.lamp * 1.8; lampL.intensity = lerp(lampL.intensity, lampT, e * 2); A.flick.find(f => f.l === lampL).base = lampL.intensity; lampGlass.material.emissiveIntensity = lampL.intensity * .5;
  candles.forEach(g => { const c = g.userData.c, on = S.mode === 'night'; if (c.flameG) c.flameG.visible = on; if (c.glowS) c.glowS.visible = on; });
  loaves.forEach(l => l.visible = S.mode === 'morning'); pie.visible = S.mode === 'morning';
  A.loop('fire/fire_hearth', Math.min(.6, lvl * .3));
  apron.rotation.y = Math.sin(t * 1.2) * .02; });
A.tickers.push(() => { A.envSet(.06 + look.hemi * .55); });
A.onRain = setTargets;
function setMode(m) { S.mode = m; setTargets(); if (m === 'night' && !S.lamp) S.lamp = true; if (m === 'morning' && S.lamp) S.lamp = false; A.refreshCtl(); }
A.addControl('morning bake', () => setMode('morning'), () => S.mode === 'morning', 'sep'); A.addControl('night embers', () => setMode('night'), () => S.mode === 'night');
A.sep(); ['off', 'drizzle', 'rain', 'storm'].forEach((n, i) => A.addControl(n, () => A.setRain(['off', 'drizzle', 'steady', 'storm'][i]), () => A.rain === ['off', 'drizzle', 'steady', 'storm'][i]));
A.sep(); A.addControl('sound', () => A.toggleSound(), () => A.soundOn);
setTargets(); Object.assign(look, { dir: tgt.dir, hemi: tgt.hemi, exp: tgt.exp, fire: tgt.fire, range: tgt.range }); look.fog.copy(tgt.fog);
if (QS.get('mode') === 'night') { S.mode = 'night'; S.lamp = true; setTargets(); Object.assign(look, { dir: tgt.dir, hemi: tgt.hemi, exp: tgt.exp, fire: tgt.fire, range: tgt.range }); look.fog.copy(tgt.fog); lampL.intensity = 1.8; }
if (QS.get('from') === 'stair') { A.teleport(5.95, 6.4, 0, 0); S.dresser = true; dresserPivot.rotation.y = -1.15; dSol.on = false; stairLamp.intensity = 1; }
if (QS.get('from') === 'greenhouse') A.teleport(.6, 5.3, 0, 0);   // out of the magic door, looking up the pantry (the cellar hole is in front of the door)
A.start();
window.__room = { A, S };
})();
