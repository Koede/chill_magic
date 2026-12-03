/* Elenwë's Room (design bible 5.4), from the blueprint: 4.2 x 4.4 m, 2.7 m ceiling, second floor north, sage walls, cedars outside.
 * Plan coordinates: x east, z south (the arched window is on the NORTH wall, z = 0; the gallery door is south).
 * She is not in the room: the tea on the window seat is still warm, and that is enough.
 */
(async function () {
'use strict';
const A = Cozy.create({
  title: 'Elenwë’s Room',
  intro: 'Her small sage-green room in the cedars. Everything folds: the bureau opens into a desk, a tea tray swings out of the window seat, the stool slides from the vanity, and something is hiding behind the wardrobe. She has stepped out. The tea is still warm.',
  where: 'Elenwë’s Room · second floor, north',
  start: { x: .95, z: 4.0, yaw: -.75 }, bounds: [0, 0, 4.2, 4.4], soundRoom: 'elenwe', ambienceRoom: 'study', rainVol: .3,
});
if (!A) return;
Cozy.props(A);
const T = A.T, scene = A.scene, rnd = A.rnd, rr = A.rr, lerp = A.lerp;
const QS = new URLSearchParams(location.search);
await A.loadModels(['oillamp', 'mirror', 'fern', 'pot', 'hairpin', 'jug', 'postcards', 'stub1', 'stub2', 'stub3', 'teapot', 'teacup', 'journal', 'violets', 'bookstack']);
A.makeEnv(0xffc890, 0xa8c8b0);
const W = 4.2, D = 4.4, H = 2.7, S = A.state;
Object.assign(S, { mode: 'morning', tray: false, stool: false, bureau: false, curtain: false, wardrobe: false, stair: false, stone: true, lamp: false, compartment: false, books: 0 });

/* ---------- materials ---------- */
const floorM = A.mat('old_wood_floor', { tile: 1.4, color: 0xe6cca8 });
const sage = A.mat('limewash_plaster', { tile: 1.6, color: 0x7f9f7c });
const cream = A.mat(0xe8e0c8, { rough: .45 });
const ironM = A.mat(0xe4dcc0, { rough: .4, metal: .5 });
const birch = A.mat('white_oak_veneer', { tile: .7, color: 0xd8b890 });
const pine = A.mat('white_oak_veneer', { tile: .8, color: 0xb89c76 });
const mapleM = A.mat('walnut_veneer', { tile: .6, color: 0xb88a5c });
const paintedPine = A.mat('limewash_plaster', { tile: 1.0, color: 0xa8b898, rough: .7 });
const beamM = A.mat('cedar_rafter', { tile: 1.2, color: 0x6a4a36 });
const brass = A.mat('brass_aged', { tile: .3, metal: .9, rough: .36 });
const lavender = A.mat('knitted_fleece', { tile: .5, color: 0xb9a2d6, rough: 1 });
const eyelet = A.mat('linen', { tile: .5, color: 0xf2eee0, rough: 1 });
const velvet = A.mat('moss_velvet', { tile: .4, color: 0x7fa88c, rough: 1 });
const rugM = A.mat('wool_boucle', { tile: .6, color: 0xc7a98a, rough: 1 });

/* ---------- shell ---------- */
A.box(W, .1, D, floorM, W / 2, -.05, D / 2);
A.box(W + .6, .12, D + .6, A.mat('limewash_plaster', { tile: 1.6, color: 0xcfc5ac }), W / 2, H + .06, D / 2);
A.wall({ ax: 'x', at: -.15, a: -.3, b: W + .3, h: H, t: .3, mat: sage, ops: [{ at: 1.45, w: 1.3, skip: true }] });
A.archWindow({ ax: 'x', at: -.15, a: 1.45, b: 2.75, h: H, t: .3, mat: sage, pointed: true, hole: { x0: 1.55, x1: 2.65, y0: .6, ySpring: 1.75, yTop: 2.3 } });
A.wall({ ax: 'x', at: D + .15, a: -.3, b: W + .3, h: H, t: .3, mat: sage, ops: [{ at: .35, w: .85, y0: 0, y1: 2.05 }] });
A.wall({ ax: 'z', at: W + .15, a: -.3, b: D + .3, h: H, t: .3, mat: sage });
A.wall({ ax: 'z', at: -.15, a: -.3, b: D + .3, h: H, t: .3, mat: sage, ops: [{ at: 2.7, w: .9, y0: 0, y1: 2.0 }] });
A.box(.3, 2.0, .9, A.mat(0x0b0906), -.15, 1.0, 3.15);
for (let i = 0; i < 5; i++) A.box(.28, .05, .86, A.mat(0x3a2e22), -.15, 1.7 - i * .3, 3.15);
A.plane(.4, .4, new T.MeshBasicMaterial({ color: 0xffa050, transparent: true, opacity: .0 }), 0, 0, 0, 0).visible = false;
// low cedar-beamed ceiling
[.6, 1.7, 2.8, 3.9].forEach(z => A.box(W, .18, .18, beamM, W / 2, H - .09, z));
// skirting
[[W / 2, 0, W, .1, 1, 0], [W / 2, D, W, .1, -1, 0]].forEach(([x, z, w, h, dir]) => A.box(w, .1, .03, A.mat(0xe8e0c8, { rough: .6 }), x, .05, z + dir * .015));
A.box(.03, .1, D, A.mat(0xe8e0c8, { rough: .6 }), .015, .05, D / 2); A.box(.03, .1, D, A.mat(0xe8e0c8, { rough: .6 }), W - .015, .05, D / 2);

/* ---------- gallery door ---------- */
const doorG = A.grp(.35, 0, D + .15), leaf = A.grp(0, 0, 0, doorG);
A.box(.82, 2.0, .05, A.mat('wooden_panels', { tile: .8, color: 0xa88c70 }), .41, 1.0, 0, leaf); A.sph(.03, brass, .72, 1.0, .05, leaf); A.sph(.03, brass, .72, 1.0, -.05, leaf);
const dsol = A.solid(.35, D, 1.2, D + .3); let dOpen = false;
A.use({ id: 'door-gallery', obj: doorG, label: 'open the door to the gallery', act() { if (dOpen) return; dOpen = true; A.sfx('foley/door_creak_open', .6); A.to(leaf, { rotation: { y: 1.3 } }, .9, null);
  A.go('../library/index.html?from=elenwe', 'The gallery door sticks. The library gallery beyond it isn’t finished yet.', 1200);
  setTimeout(() => { A.to(leaf, { rotation: { y: 0 } }, .9, () => { dOpen = false; }); }, 3600); } });

/* ---------- rag rug ---------- */
const rug = A.cyl(.95, .95, .02, rugM, 1.7, .01, 2.15, 40); rug.receiveShadow = true;
[.9, .72, .55, .38].forEach((r, i) => { const m = A.cyl(r, r, .004, A.mat([0x8a6a58, 0xd8c4a0, 0x7a8e6a, 0xc8a8a0][i], { rough: 1 }), 1.7, .021 + i * .001, 2.15, 40); m.receiveShadow = true; });

/* ---------- window seat and the tea tray ---------- */
A.box(1.6, .42, .55, pine, 2.1, .21, .275);
A.cushion(1.54, .1, .5, velvet, 2.1, .47, .28);
[[1.55, .35], [2.65, .35]].forEach(([x, z], i) => A.cushion(.36, .12, .3, A.mat(['rose_damask', 'linen'][i], { tile: .3, color: i ? 0xf0e8d8 : 0xffffff, rough: 1 }), x, .58, z).rotation.z = (i - .5) * .3);
A.solid(1.3, 0, 2.9, .58);
const tray = A.grp(2.1, .0, .6), trayArm = A.grp(0, .38, -.2, tray); // pivot at the seat front, folded in under the cushion
A.box(.5, .02, .3, A.mat(0xb0a078, { rough: .5, metal: .4 }), 0, 0, .15, trayArm);
const trayTeapot = A.mdl('teapot', { h: .14 }, -.1, .01, .15, 0, trayArm), trayCup = A.mdl('teacup', { h: .05 }, .12, .01, .12, 0, trayArm);
if (!trayTeapot) A.sph(.06, A.mat(0xe0dccb, { rough: .3 }), -.1, .07, .15, trayArm); if (!trayCup) A.cup(.12, .01, .12, 0xeee8dc, trayArm);
const trayRoot = tray; tray.position.set(2.1, 0, .58); trayArm.position.set(0, .3, -.12); trayArm.scale.set(.2, .2, .2); tray.visible = true;
A.steamer(2.22, .5, .72, () => S.tray || S.mode === 'morning', 1.2, 0xffffff, .09);
A.use({ id: 'tray', obj: [trayArm], label: () => S.tray ? 'slide the tea tray back' : 'swing out the tea tray', dist: 2.6, act() {
  S.tray = !S.tray; A.sfx(S.tray ? 'tea/cup_clink_1' : 'foley/drawer_open', .5);
  A.to(trayArm.scale, { x: S.tray ? 1 : .2, y: S.tray ? 1 : .2, z: S.tray ? 1 : .2 }, .9, null); A.to(trayArm.position, { z: S.tray ? .22 : -.12, y: S.tray ? .52 : .3 }, .9, null);
  if (S.tray) A.note('A tea tray swings out from under the window seat, a pot and one cup still warm.', 'She leaves it out when she is expecting you.'); } });
// the seat's pick box stops short of the embroidery hoop at its left end, with a strip under it along the front
A.use({ id: 'windowseat', obj: [A.proxy(1.05, .3, .55, 2.375, .6, .28), A.proxy(.55, .12, .55, 1.575, .38, .28)], label: 'look at the window seat', dist: 2.4, act() { A.note('Her window seat, with pillows and a little dent where she reads.', 'She reads aloud here, and sometimes falls asleep with the book on her face.'); } });
// embroidery hoop (castle), jay feather quill, shells and candle stubs on the sill
const hoop = A.grp(1.65, .53, .42); const hr = new T.Mesh(new T.TorusGeometry(.09, .008, 6, 24), A.mat(0xb08a58, { rough: .6 })); hr.rotation.x = -Math.PI / 2 + .3; hr.position.y = .05; hoop.add(hr);
const hc = A.plane(.17, .17, new T.MeshBasicMaterial({ map: A.canvasTex(128, 128, (g) => { g.fillStyle = '#e8dcc0'; g.fillRect(0, 0, 128, 128); g.fillStyle = '#7a8a6a'; g.fillRect(24, 70, 80, 36); g.fillStyle = '#8a7a6a'; g.fillRect(34, 40, 18, 34); g.fillRect(76, 34, 18, 40); g.fillStyle = '#b89a6a'; g.fillRect(52, 54, 24, 22); g.strokeStyle = '#d06a6a'; g.beginPath(); g.moveTo(64, 20); g.lineTo(64, 34); g.stroke(); }) }), 0, .05, 0, 0, hoop); hc.rotation.x = -Math.PI / 2 + .3;
A.use({ id: 'embroidery', obj: hoop, label: 'look at the embroidery', dist: 2.6, act() { A.note('A half-finished embroidery of the castle. She adds a stitch whenever something happy happens.', 'Begun forty years ago. There are a lot of stitches in the tower window.'); } });
A.cyl(.004, .004, .2, A.mat(0x3a7ac8), 2.55, .52, .6, 5).rotation.z = Math.PI / 2 - .2;
[[1.35, .62, .08, 0], [1.55, .62, .1, 1], [2.88, .62, .09, 2]].forEach(([x, y, z, i]) => { const c = A.mdl('stub' + (i + 1), { h: .05 + i * .01 }, x, y - .07, z, i); if (!c) A.candle(x, y - .06, z, { h: .05 }); });

/* ---------- lace curtains ---------- */
const lace = new T.MeshStandardMaterial({ color: 0xf4f0e6, transparent: true, opacity: .55, side: T.DoubleSide, roughness: 1 });
const curtains = [-1, 1].map(s => { const g = A.grp(2.1 + s * .38, 1.15, .1); const m = new T.Mesh(new T.PlaneGeometry(.78, 1.7, 8, 1), lace); m.position.y = 0; g.add(m); g.userData.s = s; m.castShadow = true; return g; });
curtains.forEach(g => { g.children[0].userData.noPick = false; });
A.box(1.9, .02, .02, brass, 2.1, 2.05, .1);
A.use({ id: 'curtain', obj: curtains, label: () => S.curtain ? 'draw the lace curtains' : 'draw the lace curtains back', dist: 2.6, act() {
  S.curtain = !S.curtain; A.sfx('foley/cloth_sheets_2', .3);
  curtains.forEach(g => A.to(g.scale, { x: S.curtain ? .22 : 1 }, .9, null) && A.to(g.position, { x: 2.1 + g.userData.s * (S.curtain ? .86 : .38) }, .9, null)); } });

/* ---------- iron bed, coverlet, throw, gift shelf ---------- */
const bed = A.grp(3.62, 0, 1.35);
[[-.47, -1], [.47, -1], [-.47, 1], [.47, 1]].forEach(([x, z]) => { A.cyl(.018, .018, z < 0 ? 1.1 : .7, ironM, x, z < 0 ? .55 : .35, z, 8, bed); A.sph(.03, brass, x, (z < 0 ? 1.1 : .7) + .02, z, bed, 8, 6); });
A.box(.94, .04, .04, ironM, 0, .95, -1, bed); A.box(.94, .04, .04, ironM, 0, .55, -1, bed);
for (let i = 0; i < 9; i++) A.cyl(.006, .006, .45, ironM, -.4 + i * .1, .75, -1, 5, bed);
A.box(.94, .03, .03, ironM, 0, .45, 1, bed); A.box(.03, .03, 2.0, ironM, -.47, .3, 0, bed); A.box(.03, .03, 2.0, ironM, .47, .3, 0, bed);
A.box(.88, .16, 1.9, A.mat('rough_linen', { tile: .6, color: 0xe8e4d4, rough: 1 }), 0, .38, 0, bed);
A.cushion(.9, .12, 1.45, eyelet, 0, .5, .2, bed);
A.cushion(.9, .02, .6, lavender, 0, .575, .55, bed);
[-.2, .2].forEach(x => A.cushion(.36, .1, .26, eyelet, x, .56, -.7, bed));
A.solid(3.12, .35, 4.1, 2.36);
A.use({ id: 'bed', obj: bed, label: 'look at the iron bed', dist: 2.6, act() { A.note('A narrow iron bed painted cream, a white eyelet coverlet and a lavender throw.', 'She has slept in it since she arrived, 120 years ago.'); } });
const shelf = A.grp(4.08, 1.4, 1.35); A.box(.18, .03, 2.0, pine, 0, 0, 0, shelf); [-.9, .9].forEach(z => A.box(.1, .12, .03, pine, -.02, -.07, z, shelf));
const giftBox = A.proxy(.2, .3, 2.0, 0, .12, 0, shelf);
A.use({ id: 'gifts', obj: shelf, label: 'look at the gift shelf', dist: 2.8, act() { A.note('An empty pine shelf above her bed. She cleared it for your gifts and has been very casual about it.', 'Nothing here yet. The full game fills it as you bring things.'); } });

/* ---------- vanity and stool ---------- */
A.box(.45, .78, 1.0, birch, .225, .39, 1.3); A.box(.47, .03, 1.02, birch, .235, .795, 1.3);
[[.35, .9], [.35, 1.7]].forEach(([x, z]) => A.cyl(.025, .02, .78, birch, .04, .39, z, 6));
A.solid(0, .75, .5, 1.85);
let vm = A.mdl('mirror', { h: .75 }, .08, .8, 1.3, Math.PI / 2);
if (!vm) { vm = A.box(.03, .6, .8, A.mat(0xc8d8d8, { metal: 1, rough: .08 }), .1, 1.2, 1.3); }
const brush = A.grp(.25, .81, 1.0); A.box(.06, .015, .17, A.mat(0xc8c8c8, { metal: .9, rough: .3 }), 0, .01, 0, brush); A.cyl(.012, .012, .1, A.mat(0xc8c8c8, { metal: .9, rough: .3 }), 0, .01, .13, 6, brush).rotation.x = Math.PI / 2;
A.use({ id: 'brush', obj: brush, label: 'look at the silver hairbrush', dist: 2.3, act() { A.note('A silver-backed hairbrush. It was her mother’s, from her homeland.', 'A few pale hairs are still caught in it.'); } });
[0xd8686a, 0x5a8aa8, 0xe0c060].forEach((c, i) => { const r = A.box(.15, .004, .02, A.mat(c, { rough: .6 }), .22, .812, 1.4 + i * .06, scene); r.rotation.y = i * .5; });
const hp = A.mdl('hairpin', { w: .08 }, .22, .81, 1.7, 1);
const stool = A.grp(.7, 0, 1.3); A.cyl(.17, .17, .05, A.mat('moss_velvet', { tile: .25, color: 0x8ab098, rough: 1 }), 0, .44, 0, 16, stool); A.cyl(.15, .15, .03, birch, 0, .4, 0, 16, stool);
[[-.1, -.1], [.1, -.1], [-.1, .1], [.1, .1]].forEach(([x, z]) => A.cyl(.014, .01, .4, birch, x, .2, z, 6, stool));
stool.position.x = .5; const stSol = A.solidC(.5, 1.3, .36, .36);
A.use({ id: 'stool', obj: stool, label: () => S.stool ? 'slide the stool back' : 'slide the stool out', dist: 2.4, act() {
  S.stool = !S.stool; A.sfx('foley/cloth_pillow_1', .2); A.to(stool, { position: { x: S.stool ? .85 : .5 } }, .7, () => { stSol.x0 = stool.position.x - .18; stSol.x1 = stool.position.x + .18; });
  if (S.stool) A.note('The stool slides out from under the vanity.', 'She re-braids her hair here, and hums when she thinks the room is empty.'); } });
// diary
const diary = A.mdl('journal', { w: .15 }, .25, .81, 1.55, .3);
A.use({ id: 'diary', obj: diary ? diary : A.box(.12, .03, .16, A.mat(0x4a2a2a), .25, .83, 1.55), label: 'try the diary', dist: 2.3, act() { A.sfx('paper/paper_handle', .4);
  A.note('The diary is locked, with a very small brass lock.', 'She will let you read one page when your relationship is deep enough.'); } });

/* ---------- wardrobe with the servants' stair behind it ---------- */
const ward = A.grp(.31, 0, 3.12); // against the west wall, front faces +x
A.box(.6, 2.1, 1.25, paintedPine, 0, 1.05, 0, ward);
A.box(.04, 2.12, 1.27, A.mat(0xe8e0c8, { rough: .6 }), .3, 1.06, 0, ward); // frame hint
const wdoors = [-1, 1].map(s => { const pv = A.grp(.31, 1.05, s * .6, ward); A.box(.03, 2.0, .6, A.mat('limewash_plaster', { tile: .8, color: 0xb4c4a4, rough: .65 }), 0, 0, -s * .3, pv);
  A.box(.034, 1.6, .46, A.mat(0xb8c4a8, { rough: .7 }), .005, 0, -s * .3, pv); A.sph(.02, brass, .03, 0, -s * .06, pv, 8, 6); pv.userData.s = s; return pv; });
// inside: dresses and a winter cloak, and the back panel
const innerBack = A.box(.02, 2.0, 1.15, A.mat(0x6a5a46, { rough: .9 }), -.27, 1.05, 0, ward);
[0xb8c8e0, 0xd89a9a, 0x8aa88a, 0xe0d098, 0x8a6a58].forEach((c, i) => { const d = A.box(.04, 1.1 + (i % 2) * .15, .07 + (i % 3) * .02, A.mat(c, { rough: 1 }), -.12, 1.15 - (i % 2) * .08, -.45 + i * .22, ward); d.rotation.z = (i - 2) * .02; });
A.box(.04, 1.4, .3, A.mat(0x6a2a2a, { rough: 1 }), -.12, 1.0, .5, ward);
A.solid(0, 2.5, .6, 3.75);
const stairLight = A.pt(0xffb060, 0, 3.5, .15, 1.2, 3.12, false);
A.use({ id: 'wardrobe', obj: wdoors, label: () => S.wardrobe ? 'close the wardrobe' : 'open the wardrobe', dist: 2.6, act() {
  S.wardrobe = !S.wardrobe; A.sfx('foley/wardrobe_door', .5); wdoors.forEach(d => A.to(d.rotation, { y: S.wardrobe ? d.userData.s * 2.0 : 0 }, .8, null));
  if (S.wardrobe) A.note('Pale pine, her spare uniforms, a winter cloak and a seasonal dress or two.', 'The back of it looks a little thinner than it should.'); } });
const backUse = A.use({ id: 'back-panel', obj: innerBack, hidden: () => !S.wardrobe, label: () => S.stair ? 'go down the servants’ stair' : 'push the back panel', dist: 2.2, act() {
  if (!S.stair) { S.stair = true; A.sfx('foley/wardrobe_door', .6); A.to(innerBack.position, { z: 1.0 }, 1.0, null); stairLight.intensity = 1.1; A.note('The back panel slides aside. Cold air and a little lamplight: a stair, going down.', 'The servants’ stair, straight to the kitchen.'); }
  else A.go('../kitchen/index.html?from=stair', 'The stair goes down into the dark.', 900); } });

/* ---------- bookshelf and the romance novels ---------- */
A.box(.34, 1.5, 1.5, pine, 4.03, .75, 3.35); [.4, .8, 1.2, 1.55].forEach(y => A.box(.36, .025, 1.5, pine, 4.02, y, 3.35));
[.03, .43, .83, 1.23].forEach((y, i) => A.bookRow({ x: 3.88, y: y + .02 + (i === 0 ? .4 : 0) - (i === 0 ? .4 : 0), z: 2.62, len: 1.46, axis: 'z', face: 1, hMax: .3 }));
// a full row of romance novels with white spines, one shelf up
const romance = A.grp(3.98, 1.0, 3.35);
for (let i = 0; i < 20; i++) { const h = .24 + rnd() * .04; const b = A.box(.15, h, .035, A.mat(0xe8e2d0, { rough: .9 }), 0, h / 2, -.65 + i * .066, romance); b.rotation.x = (rnd() - .5) * .04; A.box(.152, .02, .036, A.mat([0xc86a7a, 0xa8506a, 0xd89aa8][i % 3], { rough: .8 }), 0, h * .7, -.65 + i * .066, romance); }
A.flushBooks();
A.solid(3.7, 2.55, 4.2, 4.15);
const romUse = A.use({ id: 'romance', obj: romance, label: 'look at the well-read novels', dist: 2.6, act() { S.books++; A.sfx('paper/page_riffle', .4);
  A.note(S.books < 2 ? 'A full row of romance novels, the spines gone white from being read so often.' : 'You can almost hear her: "Those are… not mine."', S.books < 2 ? 'She pretends they aren’t hers.' : 'She is out. It is only your imagination. Probably.'); } });

/* ---------- bureau that folds into a desk ---------- */
const bureau = A.grp(2.1, 0, 4.12);
A.box(1.1, .75, .55, mapleM, 0, .375, 0, bureau); A.box(1.1, .03, .6, mapleM, 0, .765, .0, bureau);
A.box(1.1, .22, .5, mapleM, 0, 1.2, -.02, bureau);
for (let i = 0; i < 6; i++) { A.box(.15, .1, .02, A.mat(0x6a4a30), -.45 + i * .18, 1.28, .22, bureau); A.box(.14, .02, .02, brass, -.45 + i * .18, 1.28, .235, bureau); }
bureau.rotation.y = Math.PI; // its front faces north, into the room
const flap = A.grp(0, .78, .3, bureau), flapBoard = A.box(1.0, .5, .03, mapleM, 0, .25, 0, flap); flap.rotation.x = -.35;
const letterBits = [0xe8dcc0, 0xf0e8d0, 0xd8c8a0].map((c, i) => A.box(.1, .12, .01, A.mat(c, { rough: .9 }), -.35 + i * .35, 1.27, .23, bureau));
const pressed = A.box(.06, .06, .006, A.mat(0xd890a0, { rough: 1 }), .35, 1.1, .235, bureau);
A.solid(1.55, 3.82, 2.65, D);
A.use({ id: 'bureau', obj: [flapBoard], label: () => S.bureau ? 'fold the bureau closed' : 'fold the bureau down into a desk', dist: 2.6, act() {
  S.bureau = !S.bureau; A.sfx('foley/drawer_open', .5); A.to(flap.rotation, { x: S.bureau ? Math.PI / 2 : -.35 }, 1.0, null);
  if (S.bureau) A.note('The slant top folds down into a writing desk. Pigeonholes full of letters and pressed flowers.', 'Maple. A letter on the blotter begins: "Dear Sister, it has rained for nine days."'); } });
A.use({ id: 'letters', obj: letterBits, label: 'read the sister letters', dist: 2.4, act() { A.page('<h2>Dear Sister</h2><p>It has rained for nine days and the cedars are enjoying themselves. The castle has a new person in it. I will not say more, because I know you, and you will write back with questions.</p><p>I am well. The kettle is always on. There is a chair by the fire now that was not empty last month, if you take my meaning, and I would rather you did not.</p><p>I write this on your birthday, as I do each year.</p><small>Written, folded, and not sent. There is a drawer full of them.</small>'); } });
A.use({ id: 'pressedflower', obj: pressed, label: 'look at the pressed sea-pink', dist: 2.4, act() { A.note('A pressed sea-pink, from her first walk on the beach below Wren’s Point.'); } });
const compart = A.box(.3, .12, .04, mapleM, -.3, .55, .28, bureau);
const cUse = A.use({ id: 'compartment', obj: compart, label: () => S.compartment ? 'look at the sketch' : 'press the pigeonhole latch', dist: 2.4, act() {
  if (S.compartment) return sketch();
  if (QS.get('stage') === 'late') { S.compartment = true; A.sfx('foley/drawer_open', .4); A.to(compart.position, { z: .42 }, .8, null); A.note('A hidden compartment clicks open.', 'Inside: a folded sketch.'); }
  else A.note('Something shifts behind the pigeonholes, but the latch won’t give.', 'Not yet. It knows you haven’t earned it. (Open with ?stage=late)'); } });
function sketch() { A.page('<h2>A pencil sketch</h2><p>Somebody sitting in the armchair by a fire, asleep, one boot half off, a book sliding off their knee. It is very carefully drawn. In the corner, small: <i>the evening you stayed.</i></p><small>It is you. She drew it, and then hid it, and is not going to mention it.</small>'); }

/* ---------- warming stone, the oil lamp, plants ---------- */
const stone = A.grp(3.0, 0, 3.3); A.sph(.12, A.mat(0xd8d0c0, { rough: .5 }), 0, .1, 0, stone, 14, 10).scale.y = .55;
const stoneMat = stone.children[0].material = new T.MeshStandardMaterial({ color: 0xc8b8a0, emissive: 0xff7a30, emissiveIntensity: .8, roughness: .5 });
A.cyl(.18, .2, .02, A.mat(0x6a5038), 0, .01, 0, 16, stone);
const stoneL = A.pt(0xff8a40, .5, 2.2, 3.0, .35, 3.3, false);
A.use({ id: 'stone', obj: stone, label: 'hold the warming stone', dist: 2.4, act() { S.stone = !S.stone; A.sfx('foley/cloth_pillow_1', .15);
  A.note(S.stone ? 'It is warm as a hand. Faintly orange.' : 'You set it down on its plate.', 'A gift from the old headmaster on her hundredth winter here.'); } });
let lampM = A.mdl('oillamp', { h: .3 }, 2.45, 1.31, 4.1, 0);
if (!lampM) { lampM = A.grp(2.45, 1.31, 4.1); A.cyl(.05, .06, .2, brass, 0, .1, 0, 10, lampM); }
const shadeM = new T.MeshStandardMaterial({ color: 0xf0a0b0, emissive: 0xff6a80, emissiveIntensity: 0, transparent: true, opacity: .75, roughness: .2, side: T.DoubleSide });
const lshade = new T.Mesh(new T.SphereGeometry(.07, 14, 10), shadeM); lshade.position.set(2.45, 1.31 + .26, 4.1); scene.add(lshade);
const lampL = A.pt(0xff9a8a, 0, 5, 2.45, 1.55, 4.0, true); A.flicker(lampL, .03, 4);
A.use({ id: 'lamp', obj: [lampM, lshade], label: () => S.lamp ? 'blow out the rose lamp' : 'light the rose-glass lamp', dist: 2.6, act() { S.lamp = !S.lamp; A.sfx(S.lamp ? 'candle/match_strike' : 'candle/candle_blow_out', .4); } });
const fern = A.mdl('fern', { h: .45 }, 1.05, .0, 3.9, 0.4); const potM = A.mdl('pot', { h: .3 }, 1.05, 0, 3.9, 0);
if (!potM) A.cyl(.1, .08, .2, A.mat(0xb06a48), 1.05, .1, 3.9, 10);
A.use({ id: 'fern', obj: [fern || A.sph(.15, 0x4a7a4a, 1.05, .4, 3.9), potM].filter(Boolean), label: 'look at the fern', dist: 2.4, act() { A.note('A fern in a clay pot. It leans toward the window and, when the door opens, toward you.'); } });
const jug = A.mdl('jug', { h: .22 }, 3.65, .0, 3.05, 0);
if (A.mdl('violets', { h: .1 }, 3.6, .0, 2.8, 0)) {}

/* ---------- the view: old-growth cedars, ferns, fog ---------- */
const viewC = document.createElement('canvas'); viewC.width = 1024; viewC.height = 700; const vg = viewC.getContext('2d');
const viewTex = new T.CanvasTexture(viewC); viewTex.encoding = T.sRGBEncoding; viewTex.minFilter = T.LinearFilter;
A.view(2.1, 5, -24, 44, 30, 0, viewTex);
A.glass(2.1, 1.45, -.02, 1.1, 1.75, 0, scene);
const frM = A.mat('dark_wood', { tile: .5, color: 0xe8e0c8, rough: .5 });
A.box(.04, 1.75, .05, frM, 2.1, 1.5, -.03); A.box(1.1, .04, .05, frM, 2.1, 1.2, -.03); A.box(1.16, .05, .2, A.mat(0xe8e0c8, { rough: .5 }), 2.1, .58, .0);
const look = { dir: .5, hemi: .5, lamp: 0, stone: .3, exp: 1 }, target = { dir: .5, hemi: .5, lamp: 0, stone: .3, exp: 1, fog: new T.Color(0x2a3020) }; look.fog = new T.Color(0x2a3020);
const hemi = new T.HemisphereLight(0xb8d0b0, 0x4a3a28, .5); scene.add(hemi);
const sun = new T.DirectionalLight(0xe0f0c8, .6); sun.position.set(2, 6, -11); sun.target.position.set(2, 0, 2); scene.add(sun, sun.target);
if (!A.touch && QS.get('q') !== 'low') { sun.castShadow = true; sun.shadow.mapSize.set(1024, 1024); const c = sun.shadow.camera; c.left = -3.5; c.right = 3.5; c.top = 3.5; c.bottom = -3.5; c.near = 2; c.far = 20; sun.shadow.bias = -.0005; }
function setTargets() {
  const rain = A.rainAmt[A.rain], night = S.mode === 'lamplight';
  if (!night) { target.dir = .7 * (1 - rain * .5); target.hemi = .32; target.exp = .95; sun.color.setHex(0xe0f0c8); hemi.color.setHex(0xb8d0b0); target.fog.setHex(0x2a3020); }
  else { target.dir = .12; target.hemi = .07; target.exp = 1.1; sun.color.setHex(0x7a90c0); hemi.color.setHex(0x40506a); target.fog.setHex(0x10120e); }
}
function paintView(t) {
  const night = S.mode === 'lamplight', rain = A.rainAmt[A.rain], w = 1024, h = 700, g = vg;
  let gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, night ? '#0d1520' : '#b9c8b0'); gr.addColorStop(.6, night ? '#1a2a2c' : '#8fa88a'); gr.addColorStop(1, night ? '#0a1210' : '#4a6a48'); g.fillStyle = gr; g.fillRect(0, 0, w, h);
  // far trunks, then fog, then near trunks
  const trunk = (x, wd, col, top) => { g.fillStyle = col; g.fillRect(x - wd / 2, top, wd, h); g.fillStyle = 'rgba(0,0,0,.12)'; g.fillRect(x + wd * .15, top, wd * .25, h); };
  for (let i = 0; i < 14; i++) trunk((i * 163 + 40) % w, 34 + i % 3 * 10, night ? '#12201c' : '#6a7e62', 0);
  g.fillStyle = `rgba(${night ? '40,60,70' : '200,215,200'},${.18 + rain * .08})`; g.fillRect(0, 0, w, h);
  for (let i = 0; i < 8; i++) trunk((i * 233 + 90 + Math.sin(i) * 30) % w, 70 + i % 3 * 26, night ? '#0a1612' : '#4a5a42', 0);
  g.fillStyle = `rgba(${night ? '30,50,60' : '190,210,190'},.25)`; g.fillRect(0, h * .3, w, h * .3);
  trunk(110, 190, night ? '#06100c' : '#3a4634', 0); trunk(930, 220, night ? '#06100c' : '#3a4634', 0);
  // nurse log and ferns at the bottom
  g.fillStyle = night ? '#0a1a10' : '#2f4a2a'; g.fillRect(0, h * .84, w, h * .2);
  for (let i = 0; i < 70; i++) { const x = (i * 71) % w, y = h * .8 + (i % 9) * 10; g.strokeStyle = night ? '#16301a' : '#4f7a3a'; g.lineWidth = 2; g.beginPath(); g.moveTo(x, y + 30); g.quadraticCurveTo(x + 20, y - 20, x + 46, y + 8 + Math.sin(t + i) * 3); g.stroke(); }
  // a deer at dawn
  if (!night && S.deer) { const dx = (t * 18) % (w + 200) - 100; g.fillStyle = 'rgba(70,52,38,.85)'; g.fillRect(dx, h * .72, 54, 24); g.fillRect(dx + 44, h * .68, 14, 14); g.fillRect(dx + 4, h * .72 + 22, 4, 28); g.fillRect(dx + 46, h * .72 + 22, 4, 28); }
  // rain drip and fog
  g.fillStyle = `rgba(${night ? '50,70,90' : '160,190,170'},${rain * .3})`; g.fillRect(0, 0, w, h);
  if (night) { gr = g.createRadialGradient(780, 90, 6, 780, 90, 260); gr.addColorStop(0, `rgba(200,220,255,${.5 - rain * .3})`); gr.addColorStop(1, 'rgba(200,220,255,0)'); g.fillStyle = gr; g.fillRect(0, 0, w, h); }
  viewTex.needsUpdate = true;
}
S.deer = true;
// dappled leaf light on the floor and rug in the morning: soft moving patches
const dap = A.canvasTex(256, 256, (g) => { g.clearRect(0, 0, 256, 256); for (let i = 0; i < 26; i++) { const r = g.createRadialGradient(0, 0, 0, 0, 0, 1); const x = Math.random() * 256, y = Math.random() * 256, s = 14 + Math.random() * 30; g.save(); g.translate(x, y); g.scale(s, s * .7); g.rotate(Math.random() * 3); const gg = g.createRadialGradient(0, 0, 0, 0, 0, 1); gg.addColorStop(0, 'rgba(255,250,200,.55)'); gg.addColorStop(1, 'rgba(255,250,200,0)'); g.fillStyle = gg; g.beginPath(); g.arc(0, 0, 1, 0, 7); g.fill(); g.restore(); } }, [1, 1]);
const dapMat = new T.MeshBasicMaterial({ map: dap, transparent: true, opacity: .0, blending: T.AdditiveBlending, depthWrite: false, fog: false });
const dapPlane = new T.Mesh(new T.PlaneGeometry(2.4, 3.0), dapMat); dapPlane.rotation.x = -Math.PI / 2; dapPlane.position.set(1.9, .035, 1.8); dapPlane.userData.noPick = true; scene.add(dapPlane);
let paintT = 0;
A.tickers.push((dt, t) => { paintT += dt; if (paintT > .2) { paintT = 0; paintView(t); }
  const e = 1 - Math.exp(-2.2 * dt); ['dir', 'hemi', 'exp'].forEach(k => look[k] = lerp(look[k], target[k], e)); look.fog.lerp(target.fog, e);
  sun.intensity = look.dir; hemi.intensity = look.hemi; A.renderer.toneMappingExposure = look.exp; A.scene.fog.color.copy(look.fog);
  const night = S.mode === 'lamplight'; const lampOn = S.lamp || (night && S.lampAuto);
  lampL.intensity = lerp(lampL.intensity, S.lamp ? 1.3 : 0, e * 2); shadeM.emissiveIntensity = lerp(shadeM.emissiveIntensity, S.lamp ? 1.2 : 0, e * 2);
  const stoneT = S.stone ? (night ? .9 : .35) : 0; stoneL.intensity = lerp(stoneL.intensity, stoneT, e); stoneMat.emissiveIntensity = lerp(stoneMat.emissiveIntensity, S.stone ? (night ? 1.3 : .6) : .02, e);
  dapMat.opacity = lerp(dapMat.opacity, (!night && A.rain !== 'storm') ? .5 * (1 - A.rainAmt[A.rain] * .6) : 0, e); dap.offset.x = Math.sin(t * .25) * .05; dap.offset.y = Math.cos(t * .21) * .05;
  curtains.forEach(g => { g.children[0].rotation.y = Math.sin(t * .8 + g.userData.s) * .02; });
});
A.tickers.push(() => { A.envSet(.06 + look.hemi * .55); });
A.onRain = setTargets;
function setMode(m) { S.mode = m; setTargets(); if (m === 'lamplight' && !S.lamp) A.useById('lamp'); if (m === 'morning' && S.lamp) A.useById('lamp'); A.refreshCtl(); }
A.addControl('morning', () => setMode('morning'), () => S.mode === 'morning', 'sep'); A.addControl('lamplight', () => setMode('lamplight'), () => S.mode === 'lamplight');
A.sep(); ['off', 'drizzle', 'rain', 'storm'].forEach((n, i) => A.addControl(n, () => A.setRain(['off', 'drizzle', 'steady', 'storm'][i]), () => A.rain === ['off', 'drizzle', 'steady', 'storm'][i]));
A.sep(); A.addControl('sound', () => A.toggleSound(), () => A.soundOn);
setTargets(); Object.assign(look, { dir: target.dir, hemi: target.hemi, exp: target.exp }); look.fog.copy(target.fog);
if (QS.get('mode') === 'lamplight') { S.mode = 'lamplight'; S.lamp = true; setTargets(); Object.assign(look, { dir: target.dir, hemi: target.hemi, exp: target.exp }); look.fog.copy(target.fog); }
if (QS.get('from') === 'stair') { A.teleport(.9, 3.12, -Math.PI / 2 - .1, 0); S.wardrobe = true; wdoors.forEach(d => d.rotation.y = d.userData.s * 2.0); S.stair = true; innerBack.position.z = 1.0; stairLight.intensity = 1.1; }
A.start();
window.__room = { A, S };
})();
