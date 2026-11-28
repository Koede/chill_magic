// Herbology and Alchemy: a bright, earthy working classroom where plants meet chemistry.
// Plan (metres, x east, z south): 10 x 7, 5 high. Garden windows west, north windows, door south (x 7.0 to 8.2).
(function () {
'use strict';
const W = 10, D = 7, H = 5, WALL = 0.5;

Wing.boot({
  id: 'herbology', title: 'Herbology and Alchemy',
  intro: 'Slate benches, a furnace that has not been cold in four hundred years, terrariums, and rain on the tall garden windows. The class has left in a hurry. Nobody has erased the board.',
  bounds: { x0: 0.15, z0: 0.15, x1: W - 0.15, z1: D - 0.15 }, start: { x: 7.6, z: 6.0, yaw: 0.6 },
  soundRoom: { roof: 'none', windows: 1, fire: 'hearth', walls: 'thick', sea: 0.1 },
  focus: [5, 0, 3.5], shadowBox: 10, weather: 'rain', stepSound: 'foley/footstep_fir_',
  env: { top: '#9db0a6', mid: '#b9b08e', bot: '#4a4030', spots: [[10, 80, 30, 80, '#eaf4e8'], [60, 80, 30, 80, '#eaf4e8']] },
  moods: {
    lesson: { label: 'lesson', sky0: 0x9bbad0, sky1: 0xdfe8dc, skyGrey: 0x8d9a98, sun: 0xf6ffd8, sunI: 3.0, sunPos: [-13, 9, 4], hemi: [0xe3efe6, 0x8a7a5a, 0.55], exp: 1.0, env: 0.9, glass: 1, fog: 0xc9d6cb, fogD: 0.014, rainColor: 0xcad8d6, lamps: { night: 0.0, athanor: 0.7 }, time: 'day' },
    late: { label: 'late experiment', sky0: 0x0e1626, sky1: 0x2a3340, skyGrey: 0x20262e, sun: 0x8da4d4, sunI: 0.7, sunPos: [-13, 8, 4], hemi: [0x5f7094, 0x2a2014, 0.18], exp: 1.0, env: 0.25, glass: 0.2, fog: 0x1b2229, fogD: 0.03, rainColor: 0x8899bb, lamps: { night: 1.2, athanor: 1.6 }, time: 'night' },
  },
  extraControls: [{ id: 'humbtn', label: 'hum', fn: () => window.__herb && window.__herb.hum() }, { id: 'seasonbtn', label: 'season', fn: () => window.__herb && window.__herb.nextSeason() }],
  build(E) {
    const T = E.T, scene = E.scene;
    const floorM = E.mat('flagstone_floor', { size: 1.7, c: 0x8a8c80, rough: 0.8, tint: [1.15, 1.2, 1.05] });
    const plaster = E.mat('limewash_plaster', { size: 1.8, c: 0xcfd2bd, rough: 1, ns: 0.6, tint: [0.66, 0.86, 0.6] });
    const slate = E.mat('slate_floor', { size: 1.2, c: 0x35383a, rough: 0.55, tint: [1.5, 1.5, 1.5], env: 1 });
    const fir = E.mat('old_wood_floor', { size: 1.0, c: 0x9a7a52, rough: 0.8, tint: [0.78, 0.66, 0.5] });
    const walnut = E.mat('walnut_veneer', { size: 0.9, c: 0x5a3a24, rough: 0.6 });
    const beamM = E.mat('dark_wood', { size: 1.2, c: 0x4a3322, rough: 0.8, tint: [0.8, 0.7, 0.62] });
    const brass = E.flat(0xb88a3a, { metal: 1, rough: 0.3, env: 1.3 });
    const iron = E.flat(0x2a2a2d, { metal: 0.8, rough: 0.5, env: 1 });
    const brick = E.mat('rustic_stone_wall', { size: 0.9, c: 0x8a4a34, rough: 0.95, tint: [1.0, 0.62, 0.5] });
    const dark = E.flat(0x14110e, { rough: 1 });
    const terracotta = E.flat(0xb5613c, { rough: 0.9 });
    const soilM = E.flat(0x2d2018, { rough: 1 });
    const glassM = new T.MeshStandardMaterial({ color: 0xc8e6e0, roughness: 0.05, transparent: true, opacity: 0.22, envMapIntensity: 1.6, depthWrite: false });

    // ---------- shell
    const fg = new T.PlaneGeometry(W, D); fg.rotateX(-Math.PI / 2); E.worldUV(fg, 1.7);
    const fl = new T.Mesh(fg, floorM); fl.position.set(W / 2, 0, D / 2); fl.receiveShadow = true; scene.add(fl);
    // drainage channels
    for (const x of [1.6, 5.2, 8.6]) E.slab(x - 0.04, 0.1, x + 0.04, D - 0.1, 0.001, 0.006, dark);
    E.slab(0.1, 3.5 - 0.04, W - 0.1, 3.5 + 0.04, 0.001, 0.006, dark);
    const holes = {
      W: [{ at: 1.2, w: 1.6, y0: 0.95, y1: 4.2 }, { at: 4.0, w: 1.6, y0: 0.95, y1: 4.2 }],
      N: [{ at: 2.8, w: 1.4, y0: 1.6, y1: 4.0 }, { at: 5.8, w: 1.4, y0: 1.6, y1: 4.0 }],
      S: [{ at: 7.0, w: 1.2, y0: 0, y1: 2.5, door: true }],
    };
    E.roomWalls(W, D, H, WALL, plaster, holes);
    // green painted dado
    const dado = E.mat('limewash_plaster', { size: 1.6, c: 0x6c8a6a, rough: 0.9, tint: [0.3, 0.6, 0.34] });
    const dadoRun = (x0, z0, x1, z1) => E.slab(x0, z0, x1, z1, 0, 1.05, dado);
    dadoRun(0, 0, 0.04, D); dadoRun(0, 0, W, 0.04); dadoRun(0, D - 0.04, 7.0, D); dadoRun(8.2, D - 0.04, W, D); dadoRun(W - 0.04, 0, W, D);
    // ceiling and beams
    E.slab(0, 0, W, D, H, H + 0.1, E.mat('roof_planks', { size: 1.4, c: 0x6a5a48, tint: [0.7, 0.62, 0.55] }));
    for (let i = 0; i < 6; i++) E.box(0.28, 0.34, D, beamM, 0.9 + i * 1.7, H - 0.17, D / 2);
    for (const z of [1.2, 3.5, 5.8]) E.box(W, 0.26, 0.26, beamM, W / 2, H - 0.4, z);
    // door (south wall) in a plank leaf
    const doorG = E.group(7.6, 0, D + 0.2); const doorLeaf = E.box(1.1, 2.4, 0.08, E.mat('rough_pine_door', { size: 1.2, c: 0x5a4028 }), 0, 1.2, 0, doorG);
    E.box(0.1, 0.05, 0.1, brass, 0.4, 1.05, -0.06, doorG);
    E.use1(doorLeaf, 'go out to the west wing corridor', () => { E.sfx('foley/door_creak_open', { volume: 0.4 }); E.go('../entrance-hall/index.html?from=herbology', 'The corridor door sticks. Try again in a moment.'); }, { range: 2.4 });

    // ---------- windows: glass, mullions and the garden
    const outside = E.group(0, 0, 0);
    for (const z of [1.2, 4.0]) { E.glass(1.6, 3.25, -0.25, 2.575, z + 0.8, Math.PI / 2, { tint: 0xc3d8d0 });
      E.box(0.05, 3.25, 0.04, dark, -0.25, 2.575, z + 0.8); E.box(0.05, 0.04, 1.6, dark, -0.25, 2.4, z + 0.8); E.box(0.05, 0.04, 1.6, dark, -0.25, 3.5, z + 0.8); }
    for (const x of [2.8, 5.8]) { E.glass(1.4, 2.4, x + 0.7, 2.8, -0.25, 0, {}); E.box(0.04, 2.4, 0.05, dark, x + 0.7, 2.8, -0.25); E.box(1.4, 0.04, 0.05, dark, x + 0.7, 2.8, -0.25); }
    // the garden: overgrown, ruins swallowed by vines, a gazebo roof, and a rain barrel under the gutter
    const grass = E.canvasTex(256, 256, (g, w, h) => { g.fillStyle = '#35552f'; g.fillRect(0, 0, w, h); for (let i = 0; i < 3500; i++) { g.fillStyle = `rgba(${40 + Math.random() * 50},${80 + Math.random() * 60},${30 + Math.random() * 30},.4)`; g.fillRect(Math.random() * w, Math.random() * h, 2, 5); } }, { repeat: [70, 70] });
    const gr = new T.Mesh(new T.PlaneGeometry(260, 260), new T.MeshStandardMaterial({ map: grass, roughness: 1 })); gr.rotation.x = -Math.PI / 2; gr.position.set(-100, -0.15, 20); gr.receiveShadow = true; scene.add(gr);
    const grN = gr.clone(); grN.position.set(40, -0.15, -110); scene.add(grN);
    const greens = [0x2f5a2a, 0x3a6a32, 0x2a4f27, 0x4a7a3a, 0x35602f];
    for (let i = 0; i < 90; i++) { const x = -E.rr(2, 26), z = E.rr(-14, 30), s = E.rr(0.5, 1.7); E.sphere(s, E.flat(greens[i % 5], { rough: 1 }), x, s * 0.5 - 0.1, z, outside, 8, 6).scale.y = 0.8; }
    for (let i = 0; i < 26; i++) { const x = -E.rr(7, 45), z = E.rr(-18, 40), h = E.rr(4, 11); const tr = E.group(x, -0.15, z, outside); E.cyl(0.2, 0.32, h * 0.5, E.flat(0x3a2d22), 0, 0, 0, 7, tr); const c = E.flat(greens[i % 5], { rough: 1 }); E.mesh(new T.SphereGeometry(h * 0.28, 9, 7), c, 0, h * 0.62, 0, tr); }
    for (let i = 0; i < 8; i++) { const x = -E.rr(5, 12), z = E.rr(-6, 14); const h = E.rr(1.5, 3.4); E.box(0.7, h, 0.7, E.mat('stone_wall', { size: 1, c: 0x8a8576, tint: [0.7, 0.72, 0.62] }), x, h / 2 - 0.1, z, outside); E.mesh(new T.SphereGeometry(0.55, 7, 5), E.flat(0x3b6a33, { rough: 1 }), x, h - 0.1, z, outside).scale.set(1, 0.7, 1); }
    const gz = E.group(-17, -0.15, 8, outside); for (let i = 0; i < 6; i++) E.cyl(0.07, 0.07, 2.4, E.flat(0xd9d4c4), Math.cos(i * 1.047) * 1.6, 0, Math.sin(i * 1.047) * 1.6, 8, gz);
    E.mesh(new T.ConeGeometry(2.3, 1.4, 6), E.flat(0x4a7a66, { metal: 0.5, rough: 0.5 }), 0, 3.1, 0, gz);
    // gutter and barrel on the west wall near z 5.8
    E.box(0.14, 0.12, 4.2, E.flat(0x6a5a4a, { metal: 0.4, rough: 0.6 }), -0.65, 4.95, 4.1, outside); E.cyl(0.05, 0.05, 4.9, E.flat(0x6a5a4a, { metal: 0.4 }), -0.7, 0, 6.15, 8, outside);
    const barrel = E.cyl(0.46, 0.4, 0.95, E.mat('rough_pine_door', { size: 0.6, c: 0x5a4028 }), -1.15, -0.1, 6.15, 18, outside);
    for (const y of [0.1, 0.55]) E.mesh(new T.TorusGeometry(0.47, 0.018, 6, 24), iron, -1.15, y, 6.15, outside).rotation.x = Math.PI / 2;
    E.particles({ count: 14, size: 0.07, opacity: 0.8, region: [-0.72, -0.68, 0.9, 5.0, 4.09, 4.12], speed: 0.9, color: 0xdfeaf2, drift: 0 });
    for (const z of [2.0, 4.8]) E.shaft(-0.3, 4.0, z, 4.8, 0.0, z + 0.6, 1.3, 0xfff4d8);
    E.rainField(-14, -0.75, -0.2, 8, -3, 10, 1600); E.rainField(1, 9, -0.2, 8, -9, -0.75, 800);

    // ---------- potting bench (west wall)
    E.collideBox(0.2, 0.6, 0.95, 6.4);
    E.box(0.75, 0.07, 5.8, fir, 0.575, 0.88, 3.5); for (const z of [0.7, 2.1, 3.5, 4.9, 6.3]) E.box(0.7, 0.85, 0.07, beamM, 0.575, 0.43, z);
    E.box(0.7, 0.04, 5.7, beamM, 0.575, 0.3, 3.5);
    // pots with soil on the bench
    function pot(x, y, z, r, parent) { const g = E.group(x, y, z, parent); E.mesh(new T.CylinderGeometry(r, r * 0.7, r * 1.2, 16), terracotta, 0, r * 0.6, 0, g); E.mesh(new T.TorusGeometry(r, r * 0.09, 6, 18), terracotta, 0, r * 1.2, 0, g).rotation.x = Math.PI / 2; E.cyl(r * 0.92, r * 0.92, 0.01, soilM, 0, r * 1.14, 0, 14, g); return g; }
    function leaves(g, y, n, size, col, lean) { for (let i = 0; i < n; i++) { const a = i / n * 6.283 + i, l = E.mesh(new T.SphereGeometry(size, 8, 6), E.flat(col, { rough: 0.6 }), Math.cos(a) * size * 0.9, y + size * 0.4 + (i % 3) * size * 0.25, Math.sin(a) * size * 0.9, g); l.scale.set(1.6, 0.18, 0.8); l.rotation.y = -a; l.rotation.z = lean * (0.3 + (i % 3) * 0.1); } }
    const growPots = []; // the three pots you can plant and water
    for (let i = 0; i < 3; i++) { const g = pot(0.55, 0.92, 1.0 + i * 0.7, 0.14); const pl = E.group(0, 0.17, 0, g); pl.scale.setScalar(0.001); leaves(pl, 0, 7 + i * 2, 0.07 + i * 0.015, [0x4f8a3c, 0x6a9a44, 0x3f7a4a][i], 0.7); const stem = E.cyl(0.006, 0.01, 0.14, E.flat(0x3a6a2c), 0, 0, 0, 6, pl);
      const bloom = E.mesh(new T.SphereGeometry(0.035, 10, 8), E.flat([0xe6c24a, 0xd878a0, 0xb8a0ff][i], { rough: 0.5 }), 0, 0.16, 0, pl); bloom.visible = false;
      const hit = E.box(0.4, 0.45, 0.4, E.flat(0), 0.55, 1.1, 1.0 + i * 0.7); hit.material = new T.MeshBasicMaterial({ visible: false });
      const st = { g, pl, bloom, stage: 0, hit, grow: 0 }; growPots.push(st);
      E.use1(hit, () => ['plant a seed in the pot', 'water the seed', 'it has a leaf or two: water it again', 'dig the plant up'][st.stage], () => {
        st.stage = (st.stage + 1) % 4; E.sfx(st.stage === 0 ? 'foley/cloth_blanket_1' : 'tea/tea_pour', { volume: 0.35 });
        if (st.stage === 0) { st.pl.scale.setScalar(0.001); st.bloom.visible = false; E.note('You tip the plant out, shake the soil and start again.'); }
        if (st.stage === 1) { E.note('A seed, pressed in with one finger. Seeds always look so sure of themselves.'); }
        if (st.stage === 2) { st.target = 0.5; E.note('Water. The soil goes dark and a pale green loop pushes up.'); }
        if (st.stage === 3) { st.target = 1; st.bloom.visible = true; E.note('It grows while you watch, which is rude of it. A flower opens.', E.found('hummed') ? 'it likes being hummed to' : 'try humming near it'); }
      }); st.target = 0; }
    // microscope, gloves, ink-stained workbooks, seed jar, trowel, candle stubs
    const mic = E.group(0.6, 0.92, 4.6); E.cyl(0.08, 0.1, 0.02, brass, 0, 0, 0, 14, mic); E.cyl(0.015, 0.015, 0.3, brass, 0, 0.02, -0.03, 8, mic); const tube = E.cyl(0.025, 0.025, 0.24, brass, 0, 0.12, 0.05, 10, mic); tube.rotation.x = -0.4; E.box(0.1, 0.01, 0.1, iron, 0, 0.08, 0.1, mic);
    const micHit = E.box(0.3, 0.4, 0.3, E.flat(0), 0.6, 1.1, 4.6); micHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(micHit, 'look through the microscope', () => {
      const cells = [...Array(24)].map((_, i) => { const x = 40 + E.rr(0, 220), y = 40 + E.rr(0, 220), r = E.rr(14, 30); return `<circle cx="${x}" cy="${y}" r="${r}" fill="none" stroke="#9fd68a" stroke-width="2"/><circle cx="${x + E.rr(-5, 5)}" cy="${y + E.rr(-5, 5)}" r="${r * 0.35}" fill="#4f8a3c" opacity=".8"/>`; }).join('');
      E.page(`<h2 style="text-align:center">Slide 14: mint, leaf, much magnified</h2><svg viewBox="0 0 300 300" style="display:block;margin:0 auto;width:min(70vw,52vh);border-radius:50%;background:radial-gradient(circle,#f1f6d8,#c8d9a0)">${cells}</svg><p style="text-align:center;margin-top:.6em">Each green room has a smaller green room in it. The label on the slide says, in a student's hand: "do not tell the mint".</p>`, 'dark');
    });
    const gloves = E.group(0.6, 0.93, 5.6); gloves.rotation.y = 0.5; for (const o of [-0.07, 0.07]) { E.box(0.1, 0.03, 0.16, E.flat(0xb8985e, { rough: 0.9 }), o, 0.015, 0, gloves); for (let k = 0; k < 4; k++) E.box(0.018, 0.022, 0.08, E.flat(0xb8985e, { rough: 0.9 }), o - 0.035 + k * 0.024, 0.016, -0.12, gloves); }
    const glovesHit = E.box(0.4, 0.15, 0.4, E.flat(0), 0.6, 1.0, 5.6); glovesHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(glovesHit, 'pick up the gardening gloves', () => E.note('Elenwë\'s gardening gloves, soft and green at the fingertips. She left a small note tucked in one: "Do not water the mint again."', 'clutter, with a voice'));
    const seedJar = E.group(0.6, 0.93, 6.1); E.mesh(new T.CylinderGeometry(0.06, 0.06, 0.14, 14), new T.MeshStandardMaterial({ color: 0xd0e0dc, transparent: true, opacity: 0.4, roughness: 0.05, envMapIntensity: 1.5 }), 0, 0.07, 0, seedJar).castShadow = false; E.cyl(0.058, 0.058, 0.07, E.flat(0x6a4a2a), 0, 0.0, 0, 12, seedJar).position.y = 0.035;
    E.box(0.07, 0.05, 0.002, E.flat(0xeee3c3), 0, 0.07, 0.062, seedJar);
    const sjHit = E.box(0.3, 0.3, 0.3, E.flat(0), 0.6, 1.05, 6.1); sjHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(sjHit, 'read the seed jar label', () => E.note('The label says: "Do not plant (seriously)". Underneath, in someone else\'s hand: "we did".', 'object history'));
    const books = E.group(0.6, 0.93, 2.9); [0x3a5a4a, 0x5a3a3a, 0x3a4a6a].forEach((c, i) => E.box(0.2, 0.03, 0.26, E.flat(c, { rough: 0.8 }), 0.01 * i, 0.015 + i * 0.032, 0, books).rotation.y = i * 0.25);
    const bkHit = E.box(0.4, 0.2, 0.4, E.flat(0), 0.6, 1.0, 2.9); bkHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(bkHit, 'leaf through the ink-stained workbooks', () => E.page('<h2>Workbook, Year 2</h2><p><i>Q. Name three plants that prefer the dark.</i></p><p>Mushrooms, probably. The ghost on the second landing. Mr. Pell.</p><p><i>Q. Describe a use of rosemary.</i></p><p>Roast potatoes. (I know, I know.)</p><p style="color:#8a2a1a">A+ for honesty, B- for botany. Fenwright</p>'));
    for (const [x, z] of [[0.45, 1.6], [0.7, 3.6], [0.5, 5.2]]) { E.cyl(0.03, 0.03, 0.04, E.flat(0xf0e6cc), x, 0.92, z, 8); E.flame(x, 0.97, z, { color: 0xffb870, i: 0.35, dist: 3, group: 'night', size: 0.18 }); }
    E.box(0.1, 0.02, 0.03, E.flat(0x8a8a8c, { metal: 1, rough: 0.4 }), 0.7, 0.93, 4.05).rotation.y = 0.5; E.box(0.04, 0.01, 0.07, brass, 0.7, 0.93, 4.14).rotation.y = 0.5;   // trowel

    // ---------- slate benches with brass taps, and the lids that flip into soil trays
    const benches = [];
    for (const [z0, z1] of [[2.2, 3.1], [4.1, 5.0]]) {
      E.collideBox(2.2, z0, 6.7, z1); const zc = (z0 + z1) / 2;
      E.slab(2.2, z0, 6.7, z1, 0.8, 0.88, slate);
      for (const x of [2.45, 4.45, 6.45]) E.box(0.07, 0.8, 0.8, beamM, x, 0.4, zc); E.box(4.4, 0.05, 0.05, beamM, 4.45, 0.35, z0 + 0.12); E.box(4.4, 0.05, 0.05, beamM, 4.45, 0.35, z1 - 0.12);
      // soil tray under a lid on a hinge at the back edge
      const trayG = E.group(0, 0.88, 0); E.slab(2.45, z0 + 0.08, 6.45, z1 - 0.08, 0, 0.02, soilM); const lid = E.group(0, 0, z0 + 0.04, trayG); E.slab(2.3, 0, 6.6, z1 - z0 - 0.04, 0, 0.06, slate, lid).position.y = 0;
      lid.userData.open = 0; benches.push({ lid, z0, z1 });
      // brass gas taps and a basin
      for (const x of [3.0, 5.6]) { E.cyl(0.015, 0.015, 0.14, brass, x, 0.88, z0 + 0.08, 8); E.mesh(new T.CylinderGeometry(0.012, 0.012, 0.1, 8), brass, x, 1.03, z0 + 0.12, undefined).rotation.x = Math.PI / 2; E.mesh(new T.SphereGeometry(0.02, 8, 6), brass, x, 0.97, z0 + 0.08, undefined); }
      const hit = E.box(4.5, 0.2, 0.9, E.flat(0), 4.45, 1.0, zc); hit.material = new T.MeshBasicMaterial({ visible: false });
      const b = benches[benches.length - 1]; b.hit = hit;
      E.use1(hit, () => b.lid.userData.open ? 'flip the slate top back over' : 'flip the slate top into a soil tray', () => {
        const from = b.lid.userData.open, to = from ? 0 : 1; b.lid.userData.open = to;
        E.tween(1.0, k => { b.lid.rotation.x = -(from + (to - from) * k) * Math.PI * 0.95; b.lid.position.y = Math.sin(k * Math.PI) * 0.04; }); E.sfx('foley/drawer_open', { volume: 0.5 });
      }, { range: 2.8 });
    }
    // scorched end of the near bench: the famous mishap
    E.slab(6.0, 4.1, 6.7, 5.0, 0.881, 0.884, E.flat(0x0d0b0a, { rough: 1 }));
    const burnHit = E.box(0.7, 0.12, 0.9, E.flat(0), 6.35, 1.17, 4.55); burnHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(burnHit, 'look at the scorched end of the bench', () => E.note('A burned patch the shape of a startled cat. The famous mishap of the year nobody mentions.', 'object history'));
    // on the far bench: ingredients and the crucible
    const ingredients = [
      { id: 'lavender', label: 'dried lavender', x: 3.0, col: 0x8a6ac8 }, { id: 'nail', label: 'rusted nail', x: 3.5, col: 0x7a4a2a }, { id: 'glass', label: 'sea-glass shard', x: 4.0, col: 0x5ac0b4 },
    ];
    const inCrucible = new Set();
    for (const ing of ingredients) {
      const g = E.group(ing.x, 0.88, 4.45); E.cyl(0.07, 0.06, 0.025, E.flat(0xd8d2c0, { rough: 0.5 }), 0, 0, 0, 14, g);
      if (ing.id === 'lavender') for (let i = 0; i < 9; i++) E.mesh(new T.SphereGeometry(0.012, 5, 4), E.flat(ing.col, { rough: 1 }), (i % 3 - 1) * 0.025, 0.035, (Math.floor(i / 3) - 1) * 0.025, g);
      if (ing.id === 'nail') { E.cyl(0.004, 0.004, 0.09, E.flat(ing.col, { metal: 0.4, rough: 0.9 }), 0, 0.028, 0, 6, g).rotation.z = 1.4; }
      if (ing.id === 'glass') E.mesh(new T.OctahedronGeometry(0.03), new T.MeshStandardMaterial({ color: ing.col, transparent: true, opacity: 0.7, roughness: 0.15, envMapIntensity: 1.2 }), 0, 0.045, 0, g).scale.set(1, 0.5, 0.8);
      const h = E.box(0.2, 0.2, 0.2, E.flat(0), ing.x, 1.12, 4.45); h.material = new T.MeshBasicMaterial({ visible: false });
      E.use1(h, () => (inCrucible.has(ing.id) ? 'take the ' + ing.label + ' back out' : 'add the ' + ing.label + ' to the crucible'), () => { if (inCrucible.has(ing.id)) inCrucible.delete(ing.id); else inCrucible.add(ing.id); refreshCrucible(); E.sfx('foley/cloth_pillow_1', { volume: 0.25 }); });
    }
    const cru = E.group(5.4, 0.88, 4.55); E.mesh(new T.CylinderGeometry(0.1, 0.06, 0.1, 16), E.flat(0x8a5a3a, { rough: 0.7 }), 0, 0.05, 0, cru); const cruFill = E.cyl(0.085, 0.085, 0.01, E.flat(0x333), 0, 0.085, 0, 14, cru);
    function refreshCrucible() { const cols = ingredients.filter(i => inCrucible.has(i.id)).map(i => i.col); cruFill.visible = cols.length > 0; if (cols.length) { const c = new T.Color(0); cols.forEach(x => c.add(new T.Color(x).multiplyScalar(1 / cols.length))); cruFill.material = E.flat(c.getHex(), { rough: 0.9, emissive: c.getHex(), ei: 0.2 }); } }
    refreshCrucible();

    // ---------- drying racks that lower on ropes
    const rack = E.group(4.45, 0, 1.22); const rackBar = E.box(4.5, 0.05, 0.45, beamM, 0, 0, 0, rack);
    for (const x of [-2.2, 2.2]) for (const z of [-0.2, 0.2]) E.cyl(0.006, 0.006, 3, E.flat(0x8a7a5a), x, 0, z, 4, rack).position.y = 1.5;
    const bunches = []; for (let i = 0; i < 14; i++) { const g = E.group(-2.0 + i * 0.31, -0.02, (i % 2 ? 0.1 : -0.1), rack); E.cyl(0.005, 0.005, 0.12, E.flat(0x7a6a4a), 0, -0.1, 0, 4, g); const col = [0x7a8a52, 0x9a8a4a, 0x6a4a6a, 0x8a6a3a][i % 4];
      const lv = E.mesh(new T.ConeGeometry(0.06, 0.3, 7), E.flat(col, { rough: 1 }), 0, -0.25, 0, g); lv.rotation.x = Math.PI; bunches.push(lv); }
    let rackLow = false; const RACK_Y = [3.7, 2.15];
    rack.position.y = RACK_Y[0];
    const rackHit = E.box(4.6, 1.0, 0.8, E.flat(0), 4.45, 3.3, 1.22); rackHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(rackHit, () => rackLow ? 'raise the drying racks' : 'lower the drying racks', () => { const f = rack.position.y, t = rackLow ? RACK_Y[0] : RACK_Y[1]; rackLow = !rackLow; E.tween(1.6, k => { rack.position.y = f + (t - f) * k; rackHit.position.y = rack.position.y - 0.4; }); E.sfx('foley/drawer_open', { volume: 0.4 }); E.note(rackLow ? 'The racks come down on their ropes, bunches swinging, and smell like a whole summer.' : 'The racks creak back up into the dark of the beams.'); }, { range: 5, enabled: () => true });

    // ---------- terrariums with 200-year ferns that glow
    const terraGlows = [];
    E.collideBox(7.5, 0.3, 9.6, 1.0);
    E.box(2.1, 0.06, 0.6, fir, 8.55, 0.88, 0.62); for (const x of [7.6, 9.5]) E.box(0.07, 0.86, 0.55, beamM, x, 0.43, 0.62);
    for (let i = 0; i < 3; i++) { const x = 7.85 + i * 0.7; const g = E.group(x, 0.91, 0.62);
      E.mesh(new T.BoxGeometry(0.6, 0.5, 0.5), glassM, 0, 0.25, 0, g).castShadow = false; E.box(0.62, 0.03, 0.52, dark, 0, 0.015, 0, g); E.box(0.62, 0.02, 0.52, brass, 0, 0.51, 0, g);
      E.box(0.56, 0.04, 0.46, soilM, 0, 0.05, 0, g);
      const fr = E.group(0, 0.07, 0, g); for (let k = 0; k < 9; k++) { const a = k * 0.7; const fd = E.mesh(new T.SphereGeometry(0.1, 8, 6), new T.MeshStandardMaterial({ color: 0x5ac88a, emissive: 0x2ad07a, emissiveIntensity: 0.7, roughness: 0.6 }), Math.cos(a) * 0.1, 0.08 + (k % 3) * 0.06, Math.sin(a) * 0.1, fr); fd.scale.set(1.5, 0.12, 0.5); fd.rotation.y = -a; fd.rotation.z = 0.5; }
      const lamp = E.lamp(x, 1.25, 0.62, { color: 0x6ae8a0, i: 0.3, dist: 2.4, group: 'always', glow: 0.6, size: 0.4 }); terraGlows.push({ fr, lamp, mats: fr.children.map(c => c.material) });
      const h = E.box(0.62, 0.55, 0.52, E.flat(0), x, 1.15, 0.62); h.material = new T.MeshBasicMaterial({ visible: false });
      E.use1(h, 'peer into the terrarium', () => E.note(['A fern that has been alive in this glass for two hundred years. It glows a little when it is looked at kindly.', 'Moss, a snail the size of a coin, and a very small bridge. Somebody built the bridge.', 'The glass is warm. Something in there is humming back.'][i], 'object history'));
    }
    // ---------- blackboard
    const board = E.canvasTex(1024, 512, (g, w, h) => {
      g.fillStyle = '#26332c'; g.fillRect(0, 0, w, h); for (let i = 0; i < 700; i++) { g.fillStyle = `rgba(230,240,230,${Math.random() * 0.05})`; g.fillRect(Math.random() * w, Math.random() * h, Math.random() * 90, 2); }
      g.fillStyle = 'rgba(235,238,225,.92)'; g.font = '46px Hand, cursive'; g.fillText('LESSON 14  -  On why mint will take over', 40, 70);
      g.font = '38px Hand, cursive'; ['1. Mint is not your friend.', '2. Water the root, never the leaf.', '3. Hum. Gently. They are listening.', '4. Seeds keep their own calendar.'].forEach((t, i) => g.fillText(t, 60, 150 + i * 60));
      g.font = '30px Hand, cursive'; g.fillText('Homework: find a plant that does not want to be found.', 40, 440); g.font = '26px Hand, cursive'; g.fillStyle = 'rgba(235,200,160,.8)'; g.fillText('(Mr. Pell, PLEASE do not erase this.)', 560, 480);
      g.strokeStyle = 'rgba(240,230,160,.85)'; g.lineWidth = 3; g.beginPath(); g.arc(850, 170, 40, 0, 7); g.stroke(); for (let i = 0; i < 12; i++) { const a = i / 12 * 6.283; g.beginPath(); g.moveTo(850 + Math.cos(a) * 46, 170 + Math.sin(a) * 46); g.lineTo(850 + Math.cos(a) * 70, 170 + Math.sin(a) * 70); g.stroke(); }
    });
    const bm = new T.Mesh(new T.PlaneGeometry(2.9, 1.45), new T.MeshStandardMaterial({ map: board, roughness: 0.9 })); bm.rotation.y = -Math.PI / 2; bm.position.set(W - 0.06, 1.55, 3.0); scene.add(bm);
    E.box(0.06, 1.55, 3.0, beamM, W - 0.03, 1.55, 3.0).position.x = W - 0.03; bm.position.x = W - 0.065;
    for (const [dy, c] of [[-0.74, 0xd9d2b8]]) E.box(0.1, 0.04, 2.9, beamM, W - 0.08, 0.76, 3.0);
    E.use1(bm, 'read the blackboard', () => E.page('<h2>Lesson 14: On why mint will take over</h2><p>1. Mint is not your friend.<br>2. Water the root, never the leaf.<br>3. Hum. Gently. They are listening.<br>4. Seeds keep their own calendar.</p><p><i>Homework: find a plant that does not want to be found.</i></p><p style="color:#7a4a2a">(Mr. Pell, PLEASE do not erase this.)</p><small>The lesson nobody erased. The date on the board is two hundred and eleven years old.</small>'));
    // sunflower contest height chart on the south-east post
    const chartPost = E.box(0.3, 3.5, 0.3, beamM, 9.55, 1.75, 6.25); E.collideBox(9.4, 6.1, 9.7, 6.4);
    const chartHit = E.box(0.5, 1.6, 0.5, E.flat(0), 9.55, 1.1, 6.25); chartHit.material = new T.MeshBasicMaterial({ visible: false });
    for (let i = 0; i < 12; i++) E.box(0.02, 0.012, 0.12, E.flat(0xe9d9b0), 9.4, 0.4 + i * 0.13, 6.25);
    E.use1(chartHit, 'read the carved height chart', () => E.note('Carved notches up the post: "Pell, Y2: 1.9 m. Aldous F., Y9: 2.4 m (cheated). Wren, Y3: 3.1 m, still the record."', 'a sunflower contest, long ago'));

    // ---------- specimen jars (south wall) and the seed drawers
    E.collideBox(2.6, 6.55, 6.4, 7.0);
    E.box(3.8, 0.05, 0.4, walnut, 4.5, 1.2, 6.78); E.box(3.8, 0.05, 0.4, walnut, 4.5, 1.7, 6.78); E.box(3.8, 0.05, 0.4, walnut, 4.5, 2.2, 6.78);
    const jarMat = new T.MeshStandardMaterial({ color: 0xd8ece6, transparent: true, opacity: 0.32, roughness: 0.05, envMapIntensity: 1.5, depthWrite: false });
    const jarTexts = ['A pickled slug in a thimble. Label: "Gerald, died of old age".', 'Dried sea-lavender. It still smells of the cliff in March.', 'Three acorns, one of them clearly something else.', 'A moth that had nothing to do with plants and is here anyway.', 'Moonflower seeds. Label: "only on the night of the first frost".', 'Nothing. The label says: "Nothing (rare)".'];
    for (let r = 0; r < 3; r++) for (let i = 0; i < 6; i++) { const g = E.group(2.9 + i * 0.62, 1.22 + r * 0.5, 6.78); const h = 0.2 + ((i + r) % 3) * 0.04;
      E.mesh(new T.CylinderGeometry(0.075, 0.075, h, 14), jarMat, 0, h / 2, 0, g).castShadow = false; E.cyl(0.07, 0.07, 0.03, E.flat(0x7a5a3a), 0, h, 0, 10, g);
      E.cyl(0.05, 0.05, h * 0.6, E.flat([0x6a8a4a, 0xb8a860, 0x8a5a4a, 0x8a8a9a, 0x3a5a3a, 0x9a7a5a][(i + r) % 6], { rough: 0.9 }), 0, 0.02, 0, 10, g); }
    const jarHit = E.box(3.8, 1.3, 0.5, E.flat(0), 4.5, 1.7, 6.7); jarHit.material = new T.MeshBasicMaterial({ visible: false }); let jarN = 0;
    E.use1(jarHit, 'read a specimen label', () => { E.note(jarTexts[jarN++ % jarTexts.length], 'specimen jar'); });
    // seed drawers: the spring one is stuck until it is spring
    const drawers = E.group(9.0, 0, 6.8); E.box(1.2, 1.2, 0.45, walnut, 0, 0.6, 0.0, drawers); E.collideBox(8.4, 6.55, 9.6, 7.0);
    const dFronts = []; for (let r = 0; r < 4; r++) for (let c = 0; c < 3; c++) { const f = E.box(0.36, 0.26, 0.04, E.mat('walnut_veneer', { size: 0.5, c: 0x6a4a30, tint: [1.1, 0.95, 0.85] }), -0.4 + c * 0.4, 0.15 + r * 0.3, -0.24, drawers); E.cyl(0.012, 0.012, 0.03, brass, -0.4 + c * 0.4, 0.15 + r * 0.3, -0.26, 8, drawers).rotation.x = Math.PI / 2; dFronts.push(f); }
    const springDrawer = dFronts[7]; // r=2, c=1
    const sdHit = E.box(0.36, 0.26, 0.2, E.flat(0), 9.0, 0.75, 6.52); sdHit.material = new T.MeshBasicMaterial({ visible: false });
    let drawerOpen = false;
    E.use1(sdHit, () => drawerOpen ? 'read the recipe card' : 'try the stiff drawer', () => {
      if (season !== 0) { E.sfx('foley/drawer_open', { volume: 0.3 }); E.note('Stuck fast. It smells of damp earth and, very faintly, of spring.'); return; }
      if (!drawerOpen) { drawerOpen = true; E.tween(0.8, k => { springDrawer.position.z = -0.24 - k * 0.28; }); E.sfx('foley/drawer_open', { volume: 0.6 }); E.secret('drawer', 'The drawer slides open for the first time in a year.', 'a drawer that only opens in spring'); }
      else E.page('<h2>A card, in faded green ink</h2><p><b>The Athanor\'s Own Recipe</b></p><p>Lavender, for the leaf.<br>An iron nail, for the root.<br>Sea-glass, for the sea in everything.</p><p>All three, on a good day, and the flame will do the rest.</p><small>Pinned to the card: a pressed spring flower, still blue.</small>');
    });
    const SEASONS = ['spring', 'summer', 'autumn', 'winter']; let season = 2;
    // season props on the potting bench: spring trays of seedlings, summer sunflower, autumn gourds
    const seasonProps = [E.group(0.58, 0.92, 1.75), E.group(0.58, 0.92, 5.9), E.group(0.58, 0.92, 4.3)];
    for (let i = 0; i < 6; i++) E.mesh(new T.SphereGeometry(0.03, 6, 5), E.flat(0x6fb04a, { rough: 0.7 }), 0.0 + (i % 3) * 0.1 - 0.1, 0.04, (Math.floor(i / 3)) * 0.1, seasonProps[0]).scale.set(1, 0.6, 1);
    E.box(0.34, 0.03, 0.22, soilM, 0, 0.015, 0.05, seasonProps[0]);
    E.cyl(0.015, 0.015, 0.7, E.flat(0x4a7a30), 0, 0.0, 0, 6, seasonProps[1]); E.mesh(new T.CylinderGeometry(0.1, 0.1, 0.03, 16), E.flat(0xe6b830, { rough: 0.6 }), 0, 0.72, 0, seasonProps[1]).rotation.z = 1.2;
    for (let i = 0; i < 3; i++) E.sphere(0.08 + i * 0.02, E.flat([0xd8731c, 0xc66a22, 0xe08a30][i], { rough: 0.7 }), (i - 1) * 0.12, 0.09, (i % 2) * 0.08, seasonProps[2]).scale.y = 0.75;
    function applySeason() {
      seasonProps[0].visible = season === 0; seasonProps[1].visible = season === 1; seasonProps[2].visible = season === 2 || season === 3;
      bunches.forEach((b, i) => { b.visible = season !== 3 || i % 3 === 0; b.material.color.setHex([0x7a8a52, 0x9a8a4a, 0x6a4a6a, 0x8a6a3a][i % 4]); });
      window.__season = SEASONS[season];
      const b = document.getElementById('seasonbtn'); if (b) b.textContent = 'season: ' + SEASONS[season];
    }
    function nextSeason() { season = (season + 1) % 4; applySeason(); E.note('It is ' + SEASONS[season] + ' in here now.', ['the seed trays are out', 'the sunflower is up', 'gourds on the bench, bunches on the rack', 'bare, with a lantern for company'][season]); }
    applySeason();

    // ---------- the athanor: a furnace of firebrick and iron that has never gone cold
    const ax = 8.9, az = 5.5; E.collideCircle(ax, az, 0.72);
    const ath = E.group(ax, 0, az); E.cyl(0.7, 0.75, 1.0, brick, 0, 0, 0, 24, ath); const domeG = new T.SphereGeometry(0.7, 24, 12, 0, 6.3, 0, 1.45); E.worldUV(domeG, 0.9);
    const dome = new T.Mesh(domeG, brick); dome.position.y = 1.0; dome.castShadow = dome.receiveShadow = true; ath.add(dome);
    for (const y of [0.25, 0.75]) E.mesh(new T.TorusGeometry(0.73 - y * 0.03, 0.025, 6, 32), iron, 0, y, 0, ath).rotation.x = Math.PI / 2;
    E.cyl(0.18, 0.2, 2.6, iron, 0, 1.6, 0, 12, ath);       // flue through the ceiling
    const mouthDir = Math.atan2(W / 2 - ax, D / 2 - az) + Math.PI * 0; // faces the room
    const mouth = E.group(0, 0.4, 0, ath); mouth.rotation.y = Math.atan2(-0.9, -0.6);
    const glowMat = new T.MeshStandardMaterial({ color: 0x331400, emissive: 0xff6a1a, emissiveIntensity: 2.0, roughness: 0.8 });
    E.box(0.34, 0.3, 0.06, glowMat, 0, 0.0, 0.72, mouth); E.box(0.42, 0.06, 0.1, iron, 0, 0.18, 0.72, mouth); E.box(0.42, 0.06, 0.1, iron, 0, -0.18, 0.72, mouth); E.box(0.06, 0.4, 0.1, iron, 0.2, 0, 0.72, mouth); E.box(0.06, 0.4, 0.1, iron, -0.2, 0, 0.72, mouth);
    const athLamp = E.lamp(ax - 0.9, 0.75, az - 0.6, { color: 0xff7a2a, i: 3.0, dist: 9, group: 'athanor', flicker: 0.18, glow: 0.9, size: 1.0 }); E.setFireSound(0.4);
    const sparks = E.particles({ count: 26, size: 0.05, opacity: 0.9, add: true, region: [ax - 1.0, ax - 0.6, 0.6, 2.2, az - 0.8, az - 0.4], speed: 0.45, color: 0xffb060, drift: 0.2 });
    let stoke = 0, flameCol = new T.Color(0xff6a1a), flameTarget = new T.Color(0xff6a1a), flameHold = 0;
    const athHit = E.box(1.6, 1.8, 1.6, E.flat(0), ax, 0.9, az); athHit.material = new T.MeshBasicMaterial({ visible: false });
    const RESULTS = {
      lavender: [0x9a5aff, 'Lavender smoke. The room smells like a drawer of good handkerchiefs.'],
      nail: [0xff8a2a, 'Rust and sparks. Mostly sparks.'],
      glass: [0x2affc8, 'The glass sings one thin turquoise note and then thinks better of it.'],
      'lavender+nail': [0xa04a9a, 'A dull violet flame that smells of old cupboards. Not a compliment.'],
      'glass+lavender': [0x5adf6a, 'A soft green flame, and the smell of freshly cut grass indoors.'],
      'glass+nail': [0xcfe8ff, 'A cold white flame that gives no heat. You feel watched by a very small star.'],
      'glass+lavender+nail': [0xffd24a, 'The flame goes gold and leaves warm gold dust on the bench. It smells exactly like a good summer afternoon.'],
    };
    E.use1(athHit, () => inCrucible.size ? 'put the crucible in the athanor' : 'stoke the athanor', () => {
      E.sfx('fire/fire_ignite_whoosh', { volume: 0.5 }); stoke = 1;
      if (!inCrucible.size) { E.note('You stoke it. It was never going to go out.', 'four hundred years and counting'); return; }
      const key = [...inCrucible].sort().join('+'); const r = RESULTS[key] || RESULTS.lavender;
      flameTarget.setHex(r[0]); flameHold = 9; E.note(r[1]);
      if (key === 'glass+lavender+nail') E.secret('recipe', 'The athanor\'s own recipe: the flame turned gold.', 'a secret, found by a good guess');
      inCrucible.clear(); refreshCrucible();
    }, { range: 3 });
    // rain on the vent, steam out of the vents
    const vent = E.group(4.6, 4.7, 0.2); const ventFlap = E.group(0, -0.2, 0, vent); E.box(3.8, 0.4, 0.04, beamM, 0, 0, 0, ventFlap).position.y = -0.2; ventFlap.position.y = 0;
    E.box(3.9, 0.46, 0.18, beamM, 0, 0, -0.1, vent).visible = false;
    let ventOpen = false;
    const ventHit = E.box(3.9, 0.5, 0.5, E.flat(0), 4.6, 4.45, 0.4); ventHit.material = new T.MeshBasicMaterial({ visible: false });
    const crank = E.group(7.0, 1.6, 0.06); E.cyl(0.02, 0.02, 0.12, iron, 0, 0, 0, 8, crank).rotation.x = Math.PI / 2; E.box(0.2, 0.03, 0.03, iron, 0, 0, 0.08, crank); E.sphere(0.03, iron, 0.1, 0, 0.08, crank);
    const crankHit = E.box(0.4, 0.4, 0.3, E.flat(0), 7.0, 1.6, 0.25); crankHit.material = new T.MeshBasicMaterial({ visible: false });
    const venting = E.particles({ count: 30, size: 1.0, opacity: 0.12, region: [2.8, 6.2, 3.0, 4.6, 0.2, 1.0], speed: 0.18, color: 0xe8efe6 }); venting.amount = 0;
    E.use1(crankHit, () => ventOpen ? 'crank the high vents shut' : 'crank the high vents open', () => { ventOpen = !ventOpen; const f = ventFlap.rotation.x, t = ventOpen ? -0.9 : 0; E.tween(1.8, k => { ventFlap.rotation.x = f + (t - f) * k; crank.rotation.z = k * 6; }); E.sfx('foley/wardrobe_door', { volume: 0.35 }); E.note(ventOpen ? 'The vents grind open. Steam and rain-smell drift out and the room breathes.' : 'The vents ease shut.'); });
    // lamps
    for (const [x, z] of [[3.0, 3.6], [6.0, 3.6]]) { E.cyl(0.006, 0.006, 1.2, E.flat(0x3a3a3a), x, 3.6, z, 4); const o = E.mesh(new T.SphereGeometry(0.1, 12, 10), new T.MeshStandardMaterial({ color: 0xffd9a0, emissive: 0xffa850, emissiveIntensity: 0.7, transparent: true, opacity: 0.85 }), x, 3.5, z); E.lamp(x, 3.5, z, { color: 0xffbf80, i: 2.2, dist: 8, group: 'night', size: 0.9 }); }

    // ---------- green and alive: big floor planters, vines up the window frames, hanging baskets
    const leafCols = [0x3f8a3a, 0x4f9a42, 0x2f7a3c, 0x5faa46, 0x3a8a4c];
    function planter(x, z, s, n) { const g = E.group(x, 0, z); pot(0, 0, 0, 0.26 * s, g); E.collideCircle(x, z, 0.3 * s);
      for (let i = 0; i < n; i++) { const a = i / n * 6.283 + i * 0.5, L = (0.28 + (i % 3) * 0.09) * s; const l = E.mesh(new T.SphereGeometry(0.18 * s, 10, 6), E.flat(leafCols[i % 5], { rough: 0.55 }), Math.cos(a) * L * 0.8, 0.4 * s + (i % 4) * 0.12 * s + L * 0.5, Math.sin(a) * L * 0.8, g); l.scale.set(0.2, 1.8, 0.8); l.rotation.y = -a; l.rotation.z = 0.0; l.rotation.x = 0.0; l.lookAt(g.position.x + Math.cos(a) * 3, l.position.y - 0.3 + L * 1.6, g.position.z + Math.sin(a) * 3); }
      const hit = E.box(0.7 * s, 1.2 * s, 0.7 * s, E.flat(0), x, 0.6 * s, z); hit.material = new T.MeshBasicMaterial({ visible: false }); return { g, hit }; }
    const planterNotes = ['A rubber plant the size of a small opinion. It has outgrown three pots and is being kind about it.', 'Something with big leaves that droop a little more when you walk past, as if it wants company.', 'A fern in a pot, very proud of itself. The leaves are wet, so someone watered it recently.', 'Leaves like green hands. They turn slowly toward whoever is in the room.', 'A lemon tree, in a pot, in a country where lemons are mostly a rumour.'];
    [[9.3, 1.9, 1.15, 14], [1.4, 6.6, 1.0, 12], [6.9, 6.35, 0.9, 11], [9.3, 4.35, 1.05, 13], [1.6, 0.45, 1.0, 12]].forEach(([x, z, s, n], i) => { const p = planter(x, z, s, n); E.use1(p.hit, 'touch the leaves', () => E.note(planterNotes[i], 'one of the room\'s many plants')); });
    function vineAt(x, y, z, face) { const g = E.group(x, y, z); for (let k = 0; k < 3; k++) { const l = E.mesh(new T.SphereGeometry(0.1, 8, 6), E.flat(leafCols[(k + (y * 7 | 0)) % 5], { rough: 0.6 }), 0, 0, 0, g); l.scale.set(1.3, 0.12, 0.7); l.rotation.set(Math.random() * 0.8, face + Math.random() * 1.5, Math.random() * 0.8); l.position.set((Math.random() - 0.5) * 0.18, (Math.random() - 0.5) * 0.1, (Math.random() - 0.5) * 0.18); } }
    for (const z0 of [1.2, 4.0]) for (const z of [z0 - 0.05, z0 + 1.65]) for (let y = 0.95; y < 4.2; y += 0.16 + (Math.random() * 0.08)) vineAt(0.12, y, z + (Math.random() - 0.5) * 0.14, 0);
    for (let i = 0; i < 12; i++) vineAt(0.14, 4.2 + Math.random() * 0.2, 1.2 + i * 0.5, 0);
    for (const [x, z] of [[2.4, 0.4], [4.6, 0.4], [6.8, 0.4], [8.9, 3.0]]) { const hb = E.group(x, 3.0, z); E.cyl(0.003, 0.003, 2.0, E.flat(0x6a5a3a), 0, 0, 0, 3, hb).position.y = 1.0; E.mesh(new T.SphereGeometry(0.2, 12, 8, 0, 6.3, 1.6, 1.5), E.flat(0x6a4a2a, { rough: 1 }), 0, 0, 0, hb); for (let k = 0; k < 9; k++) { const a = k * 0.7, L = 0.3 + (k % 3) * 0.2; const t = E.mesh(new T.ConeGeometry(0.035, L, 6), E.flat(leafCols[k % 5], { rough: 0.6 }), Math.cos(a) * 0.15, 0.0 - L / 2 + 0.05, Math.sin(a) * 0.15, hb); t.rotation.z = Math.cos(a) * 0.3; t.rotation.x = Math.sin(a) * 0.3; } for (let k = 0; k < 6; k++) { const l = E.mesh(new T.SphereGeometry(0.1, 8, 6), E.flat(leafCols[k % 5], { rough: 0.5 }), Math.cos(k) * 0.14, 0.1, Math.sin(k) * 0.14, hb); l.scale.set(1.4, 0.2, 0.6); l.rotation.y = k; } }
    // ---------- hum: the ferns glow and the potted plants lean and grow
    let humT = 0;
    function hum() { humT = 4; E.secret('hummed', 'You hum something low and vague. Every plant in the room leans a little closer.', 'try it near the plants'); growPots.forEach(p => { if (p.stage >= 2) p.target = 1; }); }
    window.__herb = { hum, nextSeason };
    E.onKey = code => { if (code === 'KeyH') hum(); };
    E.onMood = () => {};
    return {
      update(dt, t) {
        stoke = Math.max(0, stoke - dt * 0.6);
        flameHold = Math.max(0, flameHold - dt); if (flameHold <= 0) flameTarget.setHex(0xff6a1a);
        flameCol.lerp(flameTarget, 1 - Math.exp(-2 * dt)); athLamp.light.color.copy(flameCol); athLamp.spr.material.color.copy(flameCol); glowMat.emissive.copy(flameCol); glowMat.emissiveIntensity = 1.6 + stoke * 2; athLamp.base = 3.0 + stoke * 3; sparks.m.color.copy(flameCol); sparks.amount = 0.4 + stoke + (flameHold > 0 ? 1 : 0);
        humT = Math.max(0, humT - dt);
        terraGlows.forEach((g, i) => { const k = 0.3 + 0.2 * Math.sin(t * 1.3 + i) + (humT > 0 ? 0.9 : 0); g.lamp.base = 0.3 + k * 0.5; g.mats.forEach(m => { m.emissiveIntensity = 0.5 + k; }); g.fr.rotation.y = Math.sin(t * 0.6 + i) * 0.05; });
        growPots.forEach((p, i) => { const s = p.pl.scale.x; const ns = s + (p.target - s) * (1 - Math.exp(-(humT > 0 ? 1.5 : 0.7) * dt)); p.pl.scale.setScalar(Math.max(0.001, p.stage === 0 ? 0.001 : ns)); p.pl.rotation.z = humT > 0 ? Math.sin(t * 3 + i) * 0.08 : 0; });
        venting.amount = E.lerp(venting.amount, ventOpen ? 1 : 0, 1 - Math.exp(-1.5 * dt));
        bunches.forEach((b, i) => { b.rotation.z = Math.sin(t * 0.9 + i) * 0.03; });
      },
    };
  },
});
})();
