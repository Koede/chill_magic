// Charms and Divination: half bright classroom, half fortune parlour, split by a velvet curtain.
// Plan (metres, x east, z south): 10 x 6, 4 high. Divination west (x < 4.85), charms east. Door east at z 2.4. Windows north and south, east half only.
(function () {
'use strict';
const W = 10, D = 6, H = 4, WALL = 0.5, CX = 4.85;

Wing.boot({
  id: 'charms', title: 'Charms and Divination',
  intro: 'Tiered desks and a lectern that hums, bright windows over the garden, and past the velvet curtain a round table, a crystal ball and a great many candles. The class has just left. Somebody spilled the ink.',
  bounds: { x0: 0.15, z0: 0.15, x1: W - 0.15, z1: D - 0.15 }, start: { x: 9.3, z: 3.0, yaw: Math.PI / 2 + 0.15 },
  soundRoom: { roof: 'none', windows: 0.6, fire: 'none', walls: 'thick', sea: 0.05 },
  focus: [5, 0, 3], shadowBox: 9, weather: 'rain', stepSound: 'foley/footstep_fir_',
  env: { top: '#8c97a8', mid: '#b09a7a', bot: '#3a2c24', spots: [[300, 80, 30, 80, '#eaf0ff'], [370, 80, 30, 80, '#eaf0ff'], [60, 110, 14, 14, '#ffb870']] },
  moods: {
    lesson: { label: 'lesson', sky0: 0x9bb4cc, sky1: 0xe0e4e0, skyGrey: 0x8e98a0, sun: 0xfff0d8, sunI: 3.0, sunPos: [6, 9, 14], hemi: [0xe4ecf2, 0x8a7a64, 0.5], exp: 1.0, env: 0.85, glass: 1, fog: 0xc9d2d4, fogD: 0.014, rainColor: 0xcdd8dc, lamps: { night: 0, div: 0.5 }, time: 'day' },
    night: { label: 'divination night', sky0: 0x0c1222, sky1: 0x262c40, skyGrey: 0x1c2230, sun: 0x8da0d8, sunI: 0.8, sunPos: [6, 8, 14], hemi: [0x5a6a92, 0x24180f, 0.16], exp: 1.05, env: 0.22, glass: 0.2, fog: 0x161c2a, fogD: 0.03, rainColor: 0x8899bb, lamps: { night: 0.9, div: 1.6 }, time: 'night' },
  },
  extraControls: [{ id: 'curtainbtn', label: 'curtain', fn: () => window.__charms && window.__charms.curtain() }, { id: 'deskbtn', label: 'desks', fn: () => window.__charms && window.__charms.desks() }],
  build(E) {
    const T = E.T, scene = E.scene, base = E.base;
    const oakFloor = E.mat('old_wood_floor', { size: 1.1, c: 0x9a7a52, rough: 0.7, tint: [0.85, 0.7, 0.55] });
    const darkFloor = E.mat('old_wood_floor', { size: 1.1, c: 0x4a3626, rough: 0.7, tint: [0.45, 0.36, 0.32] });
    const plaster = E.mat('limewash_plaster', { size: 1.8, c: 0xd8cdb4, rough: 1, ns: 0.6, tint: [0.82, 0.78, 0.7] });
    const oak = E.mat('oak', { size: 0.9, c: 0x9a7040, rough: 0.55, tint: [0.9, 0.78, 0.62] });
    const walnut = E.mat('walnut_veneer', { size: 0.8, c: 0x5a3a24, rough: 0.55 });
    const beamM = E.mat('dark_wood', { size: 1.2, c: 0x4a3322, rough: 0.8, tint: [0.8, 0.7, 0.62] });
    const velvet = E.mat('velour_velvet', { size: 0.5, c: 0x6a1a2a, rough: 1, tint: [0.62, 0.1, 0.2], env: 0.2 });
    const indigo = E.mat('velour_velvet', { size: 0.5, c: 0x1c1a3a, rough: 1, tint: [0.16, 0.14, 0.34], env: 0.2 });
    const brass = E.flat(0xb88a3a, { metal: 1, rough: 0.3, env: 1.3 });
    const dark = E.flat(0x14110e, { rough: 1 });
    const wool = E.mat('wool_rug', { size: 1.0, c: 0x3a2a5a, rough: 1, tint: [0.4, 0.3, 0.6], env: 0.2 });

    // ---------- shell: oak on the charms side, dark boards and a rug on the divination side
    E.slab(CX, 0, W, D, 0, 0.01, oakFloor).receiveShadow = true; E.slab(0, 0, CX, D, 0, 0.01, darkFloor);
    const rug = E.mesh(new T.CircleGeometry(2.0, 40), wool, 2.5, 0.015, 3.0); rug.rotation.x = -Math.PI / 2; rug.castShadow = false; E.worldUV(rug.geometry, 1.0);
    const holes = { N: [{ at: 6.3, w: 1.2, y0: 0.8, y1: 3.5 }, { at: 8.3, w: 1.2, y0: 0.8, y1: 3.5 }], S: [{ at: 6.3, w: 1.2, y0: 0.8, y1: 3.5 }, { at: 8.3, w: 1.2, y0: 0.8, y1: 3.5 }], E: [{ at: 2.4, w: 1.2, y0: 0, y1: 2.4, door: true }] };
    E.roomWalls(W, D, H, WALL, plaster, holes);
    // dark hangings on the divination walls, wainscot on the charms side
    E.slab(0, 0, 0.05, D, 0, 3.7, indigo); E.slab(0, 0, CX, 0.05, 0, 3.7, indigo); E.slab(0, D - 0.05, CX, D, 0, 3.7, indigo);
    E.slab(CX, 0, W, 0.05, 0, 1.0, walnut); E.slab(CX, D - 0.05, W, D, 0, 1.0, walnut); E.slab(W - 0.05, 0, W, 2.4, 0, 1.0, walnut); E.slab(W - 0.05, 3.6, W, D, 0, 1.0, walnut);
    // ceiling, beams, a scorch from a levitation lesson
    E.slab(0, 0, W, D, H, H + 0.1, E.mat('roof_planks', { size: 1.4, c: 0x6a5a48, tint: [0.7, 0.62, 0.55] }));
    for (let i = 0; i < 6; i++) E.box(0.26, 0.3, D, beamM, 0.8 + i * 1.7, H - 0.15, D / 2);
    const scorch = E.canvasTex(256, 256, (g, w, h) => { const gr = g.createRadialGradient(128, 128, 5, 128, 128, 120); gr.addColorStop(0, 'rgba(10,6,4,.95)'); gr.addColorStop(.5, 'rgba(20,12,8,.6)'); gr.addColorStop(1, 'rgba(20,12,8,0)'); g.fillStyle = gr; g.fillRect(0, 0, w, h); });
    const sc = new T.Mesh(new T.PlaneGeometry(1.4, 1.4), new T.MeshBasicMaterial({ map: scorch, transparent: true, depthWrite: false })); sc.rotation.x = Math.PI / 2; sc.position.set(7.3, H - 0.01, 3.3); scene.add(sc);
    E.use1(sc, 'look at the scorch on the ceiling', () => E.note('A scorch the shape of a startled hat. A levitation lesson went one lesson too high, long ago. Nobody has dared to paint over it.', 'object history'), { range: 5 });
    // door
    const doorG = E.group(W + 0.2, 0, 3.0); const doorLeaf = E.box(0.08, 2.4, 1.1, E.mat('rough_pine_door', { size: 1.2, c: 0x5a4028 }), 0, 1.2, 0, doorG); E.box(0.1, 0.05, 0.1, brass, -0.06, 1.05, 0.4, doorG);
    E.use1(doorLeaf, 'go out to the library gallery', () => { E.sfx('foley/door_creak_open', { volume: 0.4 }); E.go('../library/index.html?from=charms', 'The gallery door sticks. Try again in a moment.'); }, { range: 2.4 });

    // ---------- windows and the grounds beyond
    const outside = E.group(0, 0, 0);
    for (const x of [6.3, 8.3]) {
      E.glass(1.2, 2.7, x + 0.6, 2.15, -0.25, 0, {}); E.glass(1.2, 2.7, x + 0.6, 2.15, D + 0.25, Math.PI, {});
      for (const z of [-0.25, D + 0.25]) { E.box(0.04, 2.7, 0.05, dark, x + 0.6, 2.15, z); E.box(1.2, 0.04, 0.05, dark, x + 0.6, 2.4, z); }
    }
    const grass = E.canvasTex(256, 256, (g, w, h) => { g.fillStyle = '#304f2c'; g.fillRect(0, 0, w, h); for (let i = 0; i < 3000; i++) { g.fillStyle = `rgba(${40 + Math.random() * 40},${70 + Math.random() * 50},${30 + Math.random() * 30},.4)`; g.fillRect(Math.random() * w, Math.random() * h, 2, 5); } }, { repeat: [70, 70] });
    const gr = new T.Mesh(new T.PlaneGeometry(300, 300), new T.MeshStandardMaterial({ map: grass, roughness: 1 })); gr.rotation.x = -Math.PI / 2; gr.position.set(0, -2.2, 3); gr.receiveShadow = true; scene.add(gr);
    const greens = [0x2d4a2a, 0x355230, 0x294226, 0x3c5a34];
    for (let i = 0; i < 80; i++) { const side = i % 2 ? 1 : -1, x = E.rr(-10, 30), z = side > 0 ? D + E.rr(5, 45) : -E.rr(5, 45), h = E.rr(4, 11); const tr = E.group(x, -2.2, z, outside); E.cyl(0.2, 0.3, h * 0.4, E.flat(0x3b2d22), 0, 0, 0, 7, tr); const c = E.flat(greens[i % 4], { rough: 1 }); E.mesh(new T.ConeGeometry(h * 0.28, h * 0.8, 9), c, 0, h * 0.7, 0, tr); E.mesh(new T.ConeGeometry(h * 0.22, h * 0.6, 9), c, 0, h * 1.0, 0, tr); }
    for (const x of [6.9, 8.9]) E.shaft(x, 3.2, D + 0.3, x - 0.9, 0.0, D - 3.6, 0.9, 0xfff0d8);
    E.rainField(4, 11, -2.2, 8, -10, -0.75, 900); E.rainField(4, 11, -2.2, 8, D + 0.75, D + 10, 900);

    // ---------- the curtain (a row of velvet folds that gathers to the north wall)
    const curtain = E.group(CX, 0, 0); const folds = [];
    for (let i = 0; i < 40; i++) { const f = E.box(0.3, 3.65, 0.07, velvet, Math.sin(i * 1.3) * 0.07, 3.65 / 2 + 0.05, 0.08 + i * (D / 40), curtain); f.rotation.y = Math.sin(i * 0.8) * 0.14; f.castShadow = false; folds.push(f); }
    E.box(0.04, 3.65, D, velvet, 0, 1.875, D / 2, curtain).castShadow = false; E.box(0.1, 0.08, D, brass, 0, 3.74, D / 2, curtain);
    let curtainOpen = false, curtainBusy = false;
    function setCurtain(open) { if (curtainBusy) return; curtainBusy = true; curtainOpen = open; const f = curtain.scale.z, t = open ? 0.17 : 1; E.tween(1.6, k => { const s = f + (t - f) * k; curtain.scale.z = s; curtain.scale.x = 1 + (1 - s) * 2.2; }, () => { curtainBusy = false; }); E.sfx('foley/cloth_blanket_', { variants: 2, volume: 0.5 }); }
    for (const z of [1.0, 3.0, 5.0]) { const h = E.box(0.5, 3.4, 1.8, E.flat(0), CX, 1.9, z); h.material = new T.MeshBasicMaterial({ visible: false }); E.use1(h, () => curtainOpen ? 'draw the velvet curtain closed' : 'gather the velvet curtain back', () => setCurtain(!curtainOpen), { range: 2.6 }); }

    // ---------- tiered desks that fold flat
    const desks = []; let desksFolded = false, desksBusy = false;
    for (let i = 0; i < 3; i++) {
      const x = 6.0 + i * 0.9; const g = E.group(x, 0, 3.0);
      E.slab(-0.3, -2.2, 0.3, 2.2, 0.76, 0.82, oak, g); E.slab(-0.3, -2.2, -0.24, 2.2, 0.82, 1.0, oak, g);
      for (const z of [-2.1, 0, 2.1]) E.box(0.5, 0.76, 0.06, beamM, 0, 0.38, z, g);
      for (let k = 0; k < 4; k++) { E.cyl(0.03, 0.025, 0.045, E.flat(0x1a1a1a, { rough: 0.5 }), 0.15, 0.82, -1.6 + k * 1.05, 10, g); }
      const bk = E.box(0.2, 0.025, 0.26, E.flat([0x3a4a6a, 0x6a3a3a, 0x3a5a4a][i], { rough: 0.8 }), -0.05, 0.835, -0.6 + i * 0.5, g); bk.rotation.y = 0.3 + i;
      const col = E.collideBox(x - 0.3, 0.8, x + 0.3, 5.2); desks.push({ g, col, x });
      const h = E.box(0.7, 0.3, 4.4, E.flat(0), x, 0.9, 3.0); h.material = new T.MeshBasicMaterial({ visible: false });
      E.use1(h, () => desksFolded ? 'unfold the desks' : 'fold the desks flat', () => setDesks(!desksFolded), { range: 2.6 });
    }
    function setDesks(fold) { if (desksBusy) return; desksBusy = true; desksFolded = fold; const f = desks[0].g.scale.y, t = fold ? 0.1 : 1; desks.forEach(d => { d.col.on = !fold; });
      E.tween(1.4, k => { desks.forEach(d => { d.g.scale.y = f + (t - f) * k; }); }, () => { desksBusy = false; dummyGoal(); }); E.sfx('foley/wardrobe_door', { volume: 0.4 }); }
    // the carved wren on the last desk, and the compartment under it
    const wrenG = E.group(7.8 + 0.1, 0.835, 5.0, desks[2].g); wrenG.position.set(0.1, 0.835, 2.0);
    const wren = E.sphere(0.03, E.flat(0x8a5a30, { rough: 0.7 }), 0, 0.03, 0, wrenG, 10, 8); wren.scale.set(1.5, 1, 1); E.sphere(0.02, E.flat(0x8a5a30, { rough: 0.7 }), 0.04, 0.05, 0, wrenG, 8, 6); E.box(0.03, 0.01, 0.005, E.flat(0x8a5a30), -0.05, 0.05, 0, wrenG).rotation.z = 0.5;
    const wrenGlow = E.lamp(7.9, 1.0, 5.0, { color: 0xffd98a, i: 0, dist: 1.8, group: 'always', glow: 1, size: 0.3 }); wrenGlow.user = 0;
    const cardCompart = E.box(0.14, 0.015, 0.2, E.flat(0x3a2a1a), 0.1, 0.75, 2.0, desks[2].g); cardCompart.visible = false;
    let lostFound = false, vision = false;
    const wrenHit = E.box(0.3, 0.2, 0.3, E.flat(0), 7.9, 1.0, 5.0); wrenHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(wrenHit, () => lostFound ? 'look at the little drawer again' : 'run a finger over the carved wren', () => {
      if (desksFolded) { E.note('The desks are folded flat. Unfold them to get at the wren.'); return; }
      if (!lostFound) { lostFound = true; wrenGlow.user = 0; cardCompart.visible = true; E.sfx('foley/drawer_open', { volume: 0.5 }); E.secret('lostcard', 'The carved wren has a catch beneath it, and a card behind the catch.', 'the lost tarot card');
        E.wait(1.2, () => showCard(LOST, false)); }
      else showCard(LOST, false);
    }, { range: 2.6 });
    const LOST = { n: 'The Wren', a: 'minor', s: 'wands', u: 'Small things, kept safe; a promise carried a long way.', r: 'A promise forgotten at the bottom of a drawer.', eu: 'The Wren. It lives here, you know. It always did.', er: 'Put it back, and it will be waiting.' };

    // ---------- Sir Stuffington, the straw practice dummy
    const dummy = E.group(8.88, 0, 0.72); const burlap = E.mat('rough_linen', { size: 0.4, c: 0xb89a62, tint: [0.85, 0.7, 0.45] });
    E.cyl(0.18, 0.2, 0.9, burlap, 0, 0.5, 0, 12, dummy); E.cyl(0.04, 0.06, 0.5, beamM, 0, 0.0, 0, 8, dummy).position.y = 0.25; E.sphere(0.17, burlap, 0, 1.62, 0, dummy, 14, 10); E.cyl(0.03, 0.03, 0.6, beamM, 0, 1.15, 0, 6, dummy).rotation.z = Math.PI / 2;
    for (let i = 0; i < 10; i++) E.box(0.01, 0.2, 0.01, E.flat(0xe0c36a), (i - 5) * 0.06, 0.75, 0.2, dummy).rotation.z = (i - 5) * 0.2;
    E.cyl(0.12, 0.18, 0.18, E.flat(0x2a2a5a, { rough: 0.9 }), 0, 1.72, 0, 12, dummy); E.cyl(0.2, 0.2, 0.02, E.flat(0x2a2a5a, { rough: 0.9 }), 0, 1.72, 0, 14, dummy);
    E.cyl(0.015, 0.015, 0.01, dark, -0.06, 1.65, 0.15, 6, dummy); E.cyl(0.015, 0.015, 0.01, dark, 0.06, 1.65, 0.15, 6, dummy);
    const dcol = E.collideCircle(8.88, 0.72, 0.3); let dPos = new T.Vector2(8.88, 0.72), dGoal = null, dAtMiddle = false;
    function dummyGoal() { /* keep the dummy where it is until called */ }
    const dHit = E.box(0.6, 1.9, 0.6, E.flat(0), 0, 0.95, 0, dummy); dHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(dHit, () => dAtMiddle ? 'send Sir Stuffington back to his corner' : 'ask Sir Stuffington to come and help with practice', () => { dAtMiddle = !dAtMiddle; dGoal = dAtMiddle ? (desksFolded ? new T.Vector2(6.9, 2.75) : new T.Vector2(8.5, 4.2)) : new T.Vector2(8.88, 0.72); E.note(dAtMiddle ? 'Sir Stuffington sways out into the room, one wobbly step at a time.' : 'Sir Stuffington shuffles home, looking proud.', 'he does have a name'); });

    // ---------- the lectern: humming runes, a spilled inkpot, and two charms
    const lec = E.group(9.4, 0, 3.0); E.collideBox(9.05, 2.6, 9.75, 3.4); E.box(0.6, 1.0, 0.8, walnut, 0, 0.5, 0, lec); const slope = E.box(0.7, 0.05, 0.9, walnut, 0, 1.07, 0, lec); slope.rotation.z = 0.25;
    const runeTex = new T.TextureLoader().load(base + 'runes/rune_veni_fetch.png'); runeTex.encoding = T.sRGBEncoding;
    const runeMat = new T.MeshBasicMaterial({ map: runeTex, transparent: true, color: 0xffe6a8, opacity: 0.9, depthWrite: false, blending: T.AdditiveBlending });
    const rp = new T.Mesh(new T.PlaneGeometry(0.34, 0.34), runeMat); rp.position.set(-0.31, 0.62, 0); rp.rotation.y = -Math.PI / 2; lec.add(rp);
    const ink = E.cyl(0.18, 0.18, 0.004, E.flat(0x0a0a22, { rough: 0.15, env: 1 }), 0.03, 1.11, 0.1, 18, lec); ink.scale.set(1, 1, 0.7); ink.rotation.z = 0.25; E.cyl(0.04, 0.045, 0.07, E.flat(0x203050, { rough: 0.2 }), 0.12, 1.14, -0.2, 10, lec).rotation.z = 1.2;
    const lamp1 = E.mesh(new T.CylinderGeometry(0.05, 0.06, 0.1, 12), new T.MeshStandardMaterial({ color: 0xffd9a0, emissive: 0xffb050, emissiveIntensity: 0.0, transparent: true, opacity: 0.85 }), 9.4, 1.18, 3.3);
    const lumaLamp = E.lamp(9.4, 1.3, 3.3, { color: 0xffc080, i: 1.2, dist: 4, group: 'always', size: 0.5 }); lumaLamp.user = 0;
    let lumaOn = false;
    const lecHit = E.box(0.8, 0.9, 1.1, E.flat(0), 9.4, 0.9, 3.0); lecHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(lecHit, () => lumaOn ? 'send the little light away (Nox)' : 'cast Luma on the lectern lamp', () => { lumaOn = !lumaOn; lumaLamp.user = lumaOn ? 1 : 0; lamp1.material.emissiveIntensity = lumaOn ? 1.6 : 0; E.sfx(lumaOn ? 'candle/wick_catch' : 'candle/candle_blow_out', { volume: 0.5 }); E.note(lumaOn ? 'A small warm light wakes in the glass. The lectern runes hum a little louder.' : 'The little light goes out like a held breath.'); }, { range: 2.6 });
    // practice feather: Veni brings it to your hand
    const feather = E.group(6.0, 0.84, 1.0); E.mesh(new T.SphereGeometry(0.08, 10, 6), E.flat(0xf4eee0, { rough: 0.9 }), 0, 0, 0, feather).scale.set(0.12, 0.1, 1.2); E.cyl(0.003, 0.003, 0.2, E.flat(0xe8e0cc), 0, 0, 0, 5, feather).rotation.x = Math.PI / 2;
    const featherRest = new T.Vector3(6.0, 0.86, 1.0); let featherFloat = 0;
    const fHit = E.box(0.5, 0.4, 0.5, E.flat(0), 6.0, 1.0, 1.0); fHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(fHit, () => featherFloat ? 'let go of the feather' : 'cast Veni on the practice feather', () => { featherFloat = featherFloat ? 0 : 1; E.sfx('foley/cloth_pillow_2', { volume: 0.3 }); E.note(featherFloat ? '<i>Veni, gently.</i> The feather rises and drifts to your hand.' : 'The feather drifts back to its desk and lies down.'); }, { range: 5 });

    // ---------- the divination half: table, crystal ball, deck, tea cup, cushions, robe, shelf, lamps
    const tbl = E.group(2.5, 0, 3.0); E.collideCircle(2.5, 3.0, 0.9);
    const cloth = E.mat('velour_velvet', { size: 0.6, c: 0x14204a, rough: 1, tint: [0.12, 0.16, 0.4], env: 0.2 });
    E.cyl(0.78, 0.9, 0.75, cloth, 0, 0, 0, 36, tbl); E.cyl(0.8, 0.8, 0.03, cloth, 0, 0.75, 0, 36, tbl);
    for (let i = 0; i < 16; i++) { const a = i / 16 * 6.283; E.mesh(new T.SphereGeometry(0.02, 6, 5), brass, Math.cos(a) * 0.78, 0.75, Math.sin(a) * 0.78, tbl); }
    E.cyl(0.1, 0.12, 0.04, brass, 0, 0.78, 0, 16, tbl); E.cyl(0.04, 0.06, 0.1, brass, 0, 0.8, 0, 12, tbl);
    const ballMat = new T.ShaderMaterial({ transparent: true, uniforms: { time: { value: 0 }, storm: { value: 0 }, vision: { value: 0 }, lum: { value: 1 } },
      vertexShader: 'varying vec3 vN; varying vec3 vP; void main(){ vN=normalize(normalMatrix*normal); vP=position; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
      fragmentShader: `varying vec3 vN; varying vec3 vP; uniform float time,storm,vision,lum;
        float h(vec3 p){return fract(sin(dot(p,vec3(12.9,78.2,37.7)))*43758.5);} float n(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);}
        void main(){ vec3 p=vP*12.+vec3(time*.3,time*.2,0.); float c=n(p)*.6+n(p*2.1)*.3+n(p*4.3)*.1; vec3 calm=mix(vec3(.35,.45,.62),vec3(.85,.9,.95),c); vec3 st=mix(vec3(.05,.07,.15),vec3(.5,.55,.8),c*c)+vec3(.6,.7,1.)*step(.93,n(p*1.5+time))*storm;
          vec3 col=mix(calm,st,storm); col=mix(col,vec3(1.,.82,.45),vision*(.35+.35*sin(time*3.))); float fr=pow(1.-abs(dot(normalize(vN),vec3(0,0,1.))),2.); col+=fr*.35; gl_FragColor=vec4(col*lum,.93); }` });
    const ball = new T.Mesh(new T.SphereGeometry(0.16, 32, 24), ballMat); ball.position.set(2.5, 0.96, 3.0); scene.add(ball);
    const ballLamp = E.lamp(2.5, 1.1, 3.0, { color: 0x9ab8ff, i: 0.5, dist: 3, group: 'always', glow: 0.7, size: 0.7 });
    E.use1(ball, 'ask the crystal ball', () => {
      if (E.weather === 'storm') {
        vision = true; wrenGlow.user = lostFound ? 0 : 1;
        E.secret('vision', 'The ball clears. A small carved wren, a brass catch under it.', 'asked in a storm');
        E.page('<h2>The crystal ball, in a storm</h2><p>The weather in the glass thins, like cream stirred into tea. Beneath it: the far end of the room, the last of the tiered desks, a little wren carved into its top. Underneath the wren, a brass catch. Something small is behind the catch, and it is waiting.</p><small>The ball shows only weather, it says. This is the weather inside the desk.</small>', 'dark');
      } else E.page('<h2>The crystal ball</h2><p>' + ({ off: 'A clear, dry evening. Stars over the garden, if you wait.', drizzle: 'Drizzle over the garden until about midnight, then a little less drizzle.', rain: 'Steady rain over the forest edge. Tomorrow, rain with a good book.' })[E.weather] + '</p><small>The ball shows only weather. It is never wrong about weather.</small>', 'dark');
    }, { range: 2.8 });
    // the deck (Elenwë's own, hand-painted), and the tea cup with a permanent heart
    const deck = E.group(2.05, 0.78, 3.4); deck.rotation.y = 0.4; const frameTex = new T.TextureLoader().load(base + 'tarot/tarot_card_frame_600x1000.png'); frameTex.encoding = T.sRGBEncoding;
    E.box(0.12, 0.05, 0.2, E.flat(0xe8dcc0, { rough: 0.8 }), 0, 0.025, 0, deck); const dtop = new T.Mesh(new T.PlaneGeometry(0.11, 0.19), new T.MeshStandardMaterial({ map: frameTex, roughness: 0.8 })); dtop.rotation.x = -Math.PI / 2; dtop.position.y = 0.0505; deck.add(dtop);
    let drawn = 0;
    const deckHit = E.box(0.3, 0.15, 0.3, E.flat(0), 2.05, 0.86, 3.4); deckHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(deckHit, "draw a card from Elenwë's deck", () => { let c; if (lostFound && Math.random() < 0.12) c = LOST; else c = window.TAROT[Math.floor(Math.random() * window.TAROT.length)]; showCard(c, Math.random() < 0.3); }, { range: 2.8 });
    function showCard(c, rev) {
      const suit = c.a === 'major' ? 'Major Arcana' : (c.s || 'minor').replace(/^./, x => x.toUpperCase());
      const line = rev ? c.er : c.eu, mean = rev ? c.r : c.u;
      E.page(`<div style="margin:0 auto;width:min(60vw,260px);aspect-ratio:.6;background:url(${base}tarot/tarot_card_frame_600x1000.png) center/100% 100% no-repeat,#0a0e1a;display:flex;flex-direction:column;align-items:center;justify-content:center;padding:18% 14%;box-sizing:border-box;text-align:center;${rev ? 'transform:rotate(180deg)' : ''}"><div style="font-size:21px;line-height:1.2">${c.n}</div><div style="font-size:12px;opacity:.7;margin-top:.5em">${suit}</div></div>
        <p style="margin-top:1em"><b>${rev ? 'Reversed: ' : ''}${mean}.</b></p><p style="font-style:italic">${line}</p><small>${E.found('lostcard') && c === LOST ? 'The card from under the wren. It is in her handwriting.' : 'Her margin note, pencilled in the guidebook.'}</small>`, 'dark');
      E.sfx('paper/page_turn_', { variants: 3, volume: 0.5 });
    }
    const cup = E.group(3.05, 0.78, 2.6); E.mesh(new T.CylinderGeometry(0.05, 0.035, 0.05, 16), E.flat(0xf0ead8, { rough: 0.3, env: 1 }), 0, 0.025, 0, cup);
    const heart = E.canvasTex(64, 64, (g, w, h) => { g.fillStyle = '#e8dcc4'; g.fillRect(0, 0, 64, 64); g.fillStyle = '#4a2a1a'; g.beginPath(); g.moveTo(32, 50); g.bezierCurveTo(8, 30, 14, 8, 32, 22); g.bezierCurveTo(50, 8, 56, 30, 32, 50); g.fill(); });
    const cupIn = new T.Mesh(new T.CircleGeometry(0.044, 20), new T.MeshStandardMaterial({ map: heart, roughness: 0.5 })); cupIn.rotation.x = -Math.PI / 2; cupIn.position.y = 0.051; cup.add(cupIn);
    const LEAVES = ['The leaves make the same heart they always do. The cup is very sure about it.', 'A bird, or possibly a boat. Either way, someone arrives.', 'A small ladder. Something you have been avoiding is much easier than it looks.', 'A star, off to one side. Someone is thinking of you, and being careful about it.', 'A long line, like a road in rain. Take the umbrella, take the road.', 'A teapot. Which is not really a prophecy, but it is a very good idea.'];
    let leafN = 0;
    const cupHit = E.box(0.2, 0.15, 0.2, E.flat(0), 3.05, 0.85, 2.6); cupHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(cupHit, 'read the tea leaves', () => E.note(LEAVES[leafN++ % LEAVES.length], 'tea-leaf reading'), { range: 2.8 });
    // candles on the table, floor cushions, robe on a stand, tarot shelf, coloured glass lamps
    for (const [x, z, h] of [[1.9, 2.5, 0.14], [3.0, 3.4, 0.2], [2.2, 2.2, 0.1]]) { E.cyl(0.03, 0.035, h, E.flat(0xf0e4c8, { rough: 0.6 }), x, 0.78, z, 10); E.flame(x, 0.78 + h + 0.01, z, { color: 0xffb06a, i: 0.5, dist: 4, group: 'div', size: 0.2 }); }
    [0x7a2a4a, 0x2a4a6a, 0x4a6a3a, 0x8a5a2a, 0x5a2a6a].forEach((c, i) => { const a = i / 5 * 6.283 + 0.5, x = 2.5 + Math.cos(a) * 1.6, z = 3.0 + Math.sin(a) * 1.6; const cu = E.sphere(0.3, E.mat('velour_velvet', { size: 0.4, c, tint: new T.Color(c).getHex(), env: 0.2 }), x, 0.12, z, undefined, 16, 10); cu.scale.set(1, 0.35, 1); });
    E.collideCircle(4.3, 5.2, 0.4);
    const robe = E.group(4.3, 0, 5.2); E.cyl(0.02, 0.02, 1.8, beamM, 0, 0, 0, 6, robe); E.box(0.7, 0.03, 0.03, beamM, 0, 1.5, 0, robe);
    const robeM = E.mat('wool_knit', { size: 0.5, c: 0x3a1a4a, tint: [0.35, 0.18, 0.45] }); E.box(0.5, 1.2, 0.12, robeM, 0, 0.9, 0, robe); E.box(0.7, 0.25, 0.1, robeM, 0, 1.45, 0, robe); for (const s of [-1, 1]) E.box(0.14, 0.7, 0.1, robeM, s * 0.38, 1.1, 0, robe).rotation.z = s * 0.15;
    for (let i = 0; i < 6; i++) E.cyl(0.02, 0.02, 0.01, E.flat(0x0c0810), -0.15 + (i % 3) * 0.14, 0.6 + Math.floor(i / 3) * 0.3 + (i % 2) * 0.1, 0.07, 8, robe).rotation.x = Math.PI / 2;
    const robeHit = E.box(0.9, 1.9, 0.5, E.flat(0), 4.3, 1.0, 5.2); robeHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(robeHit, 'look at the moth-eaten robe', () => E.note('A divination robe, so moth-eaten it is mostly constellation now. In one pocket: a boiled sweet, still wrapped.', 'object history'));
    E.box(1.8, 0.04, 0.35, walnut, 1.1, 1.6, 0.25); for (const x of [0.3, 1.9]) E.box(0.04, 1.6, 0.33, walnut, x, 0.8, 0.25);
    for (let i = 0; i < 6; i++) E.box(0.1, 0.18, 0.04, E.flat([0xe8dcc0, 0x2a2a5a, 0x6a2a3a][i % 3], { rough: 0.8 }), 0.45 + i * 0.22, 1.7, 0.25).rotation.y = 0.15 * (i % 2 ? 1 : -1);
    const shelfHit = E.box(1.9, 0.5, 0.5, E.flat(0), 1.1, 1.75, 0.3); shelfHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(shelfHit, 'look over the tarot shelf', () => E.note('Spare decks, tied in ribbon. One has "Elenwë, do NOT touch" on the ribbon, in Elenwë\'s hand. The ribbon is untied.', 'clutter'));
    [[0.5, 1.45, 5.5, 0xff5a8a], [4.3, 1.1, 0.7, 0x4ad0c8], [0.45, 1.0, 1.3, 0xffa84a], [4.4, 1.2, 3.5, 0xb06aff]].forEach(([x, y, z, col]) => { E.cyl(0.02, 0.025, y - 0.05, brass, x, 0, z, 6).visible = false; E.sphere(0.1, new T.MeshStandardMaterial({ color: col, emissive: col, emissiveIntensity: 0.6, transparent: true, opacity: 0.8, roughness: 0.2 }), x, y, z, undefined, 14, 10); E.lamp(x, y, z, { color: col, i: 1.2, dist: 5, group: 'div', size: 0.7 }); });
    // unbuilt dust: motes in the window light and incense over the table
    E.particles({ count: 40, size: 1.0, opacity: 0.08, region: [2.2, 2.8, 0.85, 2.8, 2.7, 3.3], speed: 0.1, color: 0xd8c8e8 });
    E.particles({ count: 60, size: 0.05, opacity: 0.5, add: true, region: [5.2, 9.6, 0.4, 3.4, 0.5, 5.5], speed: 0.01, color: 0xfff0d0, drift: 0.2 });
    // spilled homework on the first desk
    E.box(0.3, 0.02, 0.4, E.flat(0xe8dcc0, { rough: 1 }), 6.0, 0.84, 4.1); const hwHit = E.box(0.4, 0.14, 0.5, E.flat(0), 6.0, 1.12, 4.1); hwHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(hwHit, 'read the half-finished homework', () => E.page('<h2>Charms essay, unfinished</h2><p><i>"Explain, in your own words, why Veni works better when you are not trying so hard."</i></p><p>Because the thing you are fetching can tell when you are being polite. It would rather be asked like a friend. It would rather be asked like you do not mind if it says no. And then it comes, I think, because it was going to anyway, and</p><small>(The sentence stops here. There is a drawing of a cat, quite a good one.)</small>'), { range: 3 });

    window.__charms = { curtain: () => setCurtain(!curtainOpen), desks: () => setDesks(!desksFolded) };
    E.onMood = name => { if (name === 'night' && !curtainOpen && E.time > 1) { /* leave the curtain to the player */ } };
    const fwd = new T.Vector3();
    return {
      update(dt, t) {
        ballMat.uniforms.time.value = t; ballMat.uniforms.storm.value = E.lerp(ballMat.uniforms.storm.value, E.weather === 'storm' ? 1 : (E.weather === 'rain' ? 0.35 : 0), 1 - Math.exp(-2 * dt)); ballMat.uniforms.vision.value = vision && !lostFound ? 1 : 0; ballMat.uniforms.lum.value = E.lerp(ballMat.uniforms.lum.value, E.moodName === 'night' ? 0.9 : 0.75, 0.05);
        runeMat.opacity = 0.55 + 0.35 * Math.sin(t * 2.2) + (lumaOn ? 0.2 : 0);
        wrenGlow.base = 0.8 + 0.5 * Math.sin(t * 3);
        // feather
        if (featherFloat) { fwd.set(0, 0, -1).applyEuler(E.camera.rotation); const tx = E.camera.position.x + fwd.x * 0.75, ty = E.camera.position.y - 0.18 + Math.sin(t * 2) * 0.03, tz = E.camera.position.z + fwd.z * 0.75; feather.position.x = E.lerp(feather.position.x, tx, 1 - Math.exp(-3 * dt)); feather.position.y = E.lerp(feather.position.y, ty, 1 - Math.exp(-3 * dt)); feather.position.z = E.lerp(feather.position.z, tz, 1 - Math.exp(-3 * dt)); feather.rotation.y += dt * 1.2; feather.rotation.z = Math.sin(t * 2) * 0.2; }
        else { feather.position.x = E.lerp(feather.position.x, featherRest.x, 1 - Math.exp(-2 * dt)); feather.position.y = E.lerp(feather.position.y, featherRest.y, 1 - Math.exp(-2 * dt)); feather.position.z = E.lerp(feather.position.z, featherRest.z, 1 - Math.exp(-2 * dt)); feather.rotation.z *= 0.95; }
        // dummy walks
        if (dGoal) { const dx = dGoal.x - dPos.x, dz = dGoal.y - dPos.y, d = Math.hypot(dx, dz); if (d < 0.05) dGoal = null; else { const s = Math.min(d, 0.8 * dt); dPos.x += dx / d * s; dPos.y += dz / d * s; dummy.rotation.y = Math.atan2(dx, dz); dummy.rotation.z = Math.sin(t * 7) * 0.07; } } else dummy.rotation.z *= 0.9;
        dummy.position.set(dPos.x, Math.abs(Math.sin(t * 7)) * (dGoal ? 0.03 : 0), dPos.y); dcol.x = dPos.x; dcol.z = dPos.y;
        folds.forEach((f, i) => { f.rotation.y = Math.sin(i * 0.8 + Math.sin(t * 0.4) * 0.3) * 0.14; });
      },
    };
  },
});
})();
