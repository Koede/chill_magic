// The Headmaster's Office: Aldous Fenwright's kindly, crowded den. He has stepped out to look for his spectacles.
// Plan (metres, x east, z south): 6 x 5.2, plus an octagonal bay to z 6.05 facing the sea. 3.8 high. Doors: west (gallery, z 2.0) and east (tower stair, z 0.6).
(function () {
'use strict';
const W = 6, D = 5.2, H = 3.8, WALL = 0.5;

Wing.boot({
  id: 'headmaster', title: "The Headmaster's Office",
  intro: 'A yew desk, fourteen sleepy portraits, brass instruments and an owl on a perch. The tide clock ticks over the rain. Aldous Fenwright has left a note on the blotter.',
  bounds: { x0: 0.15, z0: 0.15, x1: W - 0.15, z1: 5.95 }, start: { x: 0.9, z: 2.6, yaw: -Math.PI / 2 + 0.3 },
  soundRoom: { roof: 'none', windows: 1, fire: 'hearth', walls: 'thick', sea: 0.5 },
  focus: [3, 0, 3], shadowBox: 8, weather: 'rain', stepSound: 'foley/footstep_rug_',
  env: { top: '#8c98a8', mid: '#a8946e', bot: '#34281e', spots: [[200, 80, 90, 80, '#e8f0ff'], [30, 110, 14, 14, '#ffb870']] },
  moods: {
    office: { label: 'office hours', sky0: 0x97b0c8, sky1: 0xdfe3e0, skyGrey: 0x8d98a0, sun: 0xfff0d8, sunI: 2.8, sunPos: [3, 7, 16], hemi: [0xe0e8ee, 0x8a7a62, 0.45], exp: 1.0, env: 0.85, glass: 1, fog: 0xc6ced0, fogD: 0.012, rainColor: 0xcbd6da, lamps: { night: 0.0, fire: 0.7 }, time: 'day' },
    tea: { label: 'fireside tea', sky0: 0x1a2236, sky1: 0x4a4a5c, skyGrey: 0x2a2e3a, sun: 0x9db0e0, sunI: 0.7, sunPos: [3, 7, 16], hemi: [0x5a6a92, 0x24180f, 0.16], exp: 1.05, env: 0.22, glass: 0.25, fog: 0x1c2230, fogD: 0.028, rainColor: 0x8899bb, lamps: { night: 1.1, fire: 1.5 }, time: 'dusk' },
  },
  extraControls: [],
  build(E) {
    const T = E.T, scene = E.scene;
    const floorM = E.mat('old_wood_floor', { size: 1.1, c: 0x6a4a30, rough: 0.55, tint: [0.62, 0.5, 0.42] });
    const plaster = E.mat('limewash_plaster', { size: 1.8, c: 0x9aa68a, rough: 1, ns: 0.6, tint: [0.55, 0.62, 0.5] });
    const panel = E.mat('wooden_panels', { size: 1.4, c: 0x5a3a24, rough: 0.55, tint: [0.9, 0.78, 0.68] });
    const yew = E.mat('rosewood_veneer1', { size: 0.9, c: 0x6a3a22, rough: 0.45, tint: [0.85, 0.75, 0.7], env: 1 });
    const beamM = E.mat('dark_wood', { size: 1.2, c: 0x4a3322, rough: 0.7, tint: [0.75, 0.65, 0.58] });
    const brass = E.flat(0xb88a3a, { metal: 1, rough: 0.28, env: 1.4 });
    const dark = E.flat(0x14110e, { rough: 1 });
    const green = E.mat('moss_velvet', { size: 0.5, c: 0x4a5a3a, rough: 1, tint: [0.6, 0.72, 0.5], env: 0.2 });
    const stone = E.mat('stone_wall', { size: 1.4, c: 0xaaa090, rough: 0.9, tint: [0.8, 0.76, 0.7] });

    // ---------- shell: main room and the three-sided bay
    const fg = new T.PlaneGeometry(W, D + 1.0); fg.rotateX(-Math.PI / 2); E.worldUV(fg, 1.1); const fl = new T.Mesh(fg, floorM); fl.position.set(W / 2, 0, (D + 1.0) / 2); fl.receiveShadow = true; scene.add(fl);
    const holes = { W: [{ at: 2.0, w: 1.0, y0: 0, y1: 2.3, door: true }], E: [{ at: 0.6, w: 0.9, y0: 0, y1: 2.2, door: true }], S: [{ at: 1.7, w: 2.6, y0: 0, y1: 3.4, door: true }] };
    E.roomWalls(W, D, H, WALL, plaster, holes);
    // panelling to 1.3 m
    const pan = (x0, z0, x1, z1) => { E.slab(x0, z0, x1, z1, 0, 1.3, panel); const bw = Math.abs(x1 - x0) > Math.abs(z1 - z0); E.slab(x0 - (bw ? 0 : 0.03), z0 - (bw ? 0.03 : 0), x1 + (bw ? 0 : 0.03), z1 + (bw ? 0.03 : 0), 1.3, 1.36, beamM); };
    pan(0, 0, 0.06, 2.0); pan(0, 3.0, 0.06, D); pan(0, 0, W, 0.06); pan(W - 0.06, 1.5, W, D); pan(0, D - 0.06, 1.7, D); pan(4.3, D - 0.06, W, D);
    // bay walls: left and right diagonals and the centre face, with their windows
    const bayPts = [[1.7, 5.15], [2.3, 6.05], [3.7, 6.05], [4.3, 5.15]];
    for (let i = 0; i < 3; i++) {
      const [x0, z0] = bayPts[i], [x1, z1] = bayPts[i + 1]; const L = Math.hypot(x1 - x0, z1 - z0), ang = Math.atan2(-(z1 - z0), x1 - x0);
      const mid = [(x0 + x1) / 2, (z0 + z1) / 2]; const g = new T.Group(); g.position.set(x0, 0, z0); g.rotation.y = ang; scene.add(g);
      E.box(L, 0.9, 0.12, panel, L / 2, 0.45, 0, g); E.box(L, 0.4, 0.12, plaster, L / 2, 3.6, 0, g);
      E.box(0.12, 3.8, 0.14, beamM, 0, 1.9, 0, g); E.box(0.12, 3.8, 0.14, beamM, L, 1.9, 0, g);
      E.box(L, 0.05, 0.1, dark, L / 2, 1.9, 0, g); E.box(0.05, 2.3, 0.1, dark, L / 2, 2.05, 0, g);
      const nx = -(z1 - z0), nz = (x1 - x0); // glass faces into the room
      const n = new T.Vector2(-(z1 - z0), x1 - x0).normalize(); const ry = Math.atan2(-n.x * -1, -n.y * -1);
      const toRoom = [(3.0 - mid[0]), (3.0 - mid[1])]; const nn = (n.x * toRoom[0] + n.y * toRoom[1]) > 0 ? n : n.clone().negate();
      E.glass(L - 0.12, 2.5, mid[0], 2.15, mid[1], Math.atan2(nn.x, nn.y), {});
    }
    // bay collision approximating the diagonals
    E.collideBox(1.7, 5.15, 2.0, 5.65); E.collideBox(2.0, 5.65, 2.3, 6.1); E.collideBox(4.0, 5.15, 4.3, 5.65); E.collideBox(3.7, 5.65, 4.0, 6.1);
    // ceiling: coffered
    E.slab(0, 0, W, D + 1.0, H, H + 0.1, E.mat('roof_planks', { size: 1.2, c: 0x6a5a48, tint: [0.6, 0.55, 0.5] }));
    for (let i = 0; i <= 5; i++) E.box(0.16, 0.2, D + 1.0, beamM, i * W / 5, H - 0.1, (D + 1.0) / 2); for (let j = 0; j <= 4; j++) E.box(W, 0.2, 0.16, beamM, W / 2, H - 0.1, j * (D + 1.0) / 4);
    // doors
    const dW = E.group(-0.2, 0, 2.5); const doorW = E.box(0.08, 2.3, 0.96, E.mat('rough_pine_door', { size: 1.2, c: 0x5a4028 }), 0, 1.15, 0, dW); E.box(0.1, 0.05, 0.1, brass, 0.06, 1.05, 0.35, dW);
    E.use1(doorW, 'go out to the gallery stair', () => { E.sfx('foley/door_creak_open', { volume: 0.4 }); E.go('../entrance-hall/index.html?from=headmaster', 'The gallery door sticks in the damp. Try again in a moment.'); }, { range: 2.4 });
    const dE = E.group(W + 0.2, 0, 1.05); const doorE = E.box(0.08, 2.2, 0.86, E.mat('rough_pine_door', { size: 1.2, c: 0x5a4028 }), 0, 1.1, 0, dE); E.box(0.1, 0.05, 0.1, brass, -0.06, 1.0, -0.3, dE);
    E.use1(doorE, 'climb the Star Tower stair', () => { E.sfx('foley/door_creak_open', { volume: 0.4 }); E.go('../observatory/index.html?from=headmaster', 'The stair door sticks in the damp. Try again in a moment.'); }, { range: 2.4 });

    // ---------- the world beyond the bay: courtyards, cloister roofs, cliff and sea
    const outside = E.group(0, 0, 0);
    const court = new T.Mesh(new T.PlaneGeometry(120, 80), E.mat('monastery_stone_floor', { size: 2, c: 0x6a6a60, tint: [0.9, 0.9, 0.85] })); E.worldUV(court.geometry, 2); court.rotation.x = -Math.PI / 2; court.position.set(3, -6.5, 38); scene.add(court);
    for (let i = 0; i < 4; i++) { const g = E.group(-8 + i * 7, -6.5, 14 + (i % 2) * 7, outside); E.box(5, 3.2, 3, E.mat('castle_wall_slates', { size: 1.5, c: 0x6a6a64 }), 0, 1.6, 0, g); const rf = E.box(5.4, 0.2, 3.4, E.mat('roof_slates_02', { size: 1.2, c: 0x4a4a50 }), 0, 3.3, 0, g); rf.rotation.z = 0; for (let k = 0; k < 6; k++) E.cyl(0.14, 0.16, 3.0, E.flat(0xb8b0a0), -2.2 + k * 0.9, 0, 1.7, 8, g); }
    for (let i = 0; i < 10; i++) E.cone = E.mesh(new T.SphereGeometry(E.rr(0.8, 1.6), 8, 6), E.flat(0x2e4a2c, { rough: 1 }), E.rr(-14, 22), -6.0, E.rr(8, 28), outside);
    const sea = new T.Mesh(new T.PlaneGeometry(400, 300, 1, 1), new T.MeshStandardMaterial({ color: 0x3a5668, roughness: 0.25, metalness: 0.2, envMapIntensity: 1.2 })); sea.rotation.x = -Math.PI / 2; sea.position.set(3, -12, 190); scene.add(sea);
    const wavesTex = E.canvasTex(256, 256, (g, w, h) => { g.fillStyle = 'rgba(0,0,0,0)'; g.clearRect(0, 0, w, h); for (let i = 0; i < 160; i++) { g.fillStyle = `rgba(235,245,250,${0.2 + Math.random() * 0.5})`; g.fillRect(Math.random() * w, Math.random() * h, 8 + Math.random() * 26, 2); } }, { repeat: [24, 16] });
    const waves = new T.Mesh(new T.PlaneGeometry(400, 300), new T.MeshBasicMaterial({ map: wavesTex, transparent: true, opacity: 0.45, depthWrite: false })); waves.rotation.x = -Math.PI / 2; waves.position.set(3, -11.9, 190); scene.add(waves);
    E.shaft(3.0, 3.0, 6.2, 3.0, 0.0, 3.4, 1.6, 0xfff0d8);
    E.rainField(0, 7, -6, 9, 5.4, 16, 1300);

    // ---------- carpet with a worn path from the pacing
    const carpetTex = E.canvasTex(512, 448, (g, w, h) => { g.fillStyle = '#6a1c26'; g.fillRect(0, 0, w, h); g.strokeStyle = '#d8b878'; g.lineWidth = 8; g.strokeRect(24, 24, w - 48, h - 48); g.lineWidth = 3; g.strokeRect(44, 44, w - 88, h - 88);
      for (let i = 0; i < 5; i++) for (let j = 0; j < 4; j++) { g.save(); g.translate(110 + i * 72, 110 + j * 80); g.rotate(Math.PI / 4); g.strokeStyle = '#c8a860'; g.strokeRect(-18, -18, 36, 36); g.fillStyle = (i + j) % 2 ? '#2a3a5a' : '#4a2a3a'; g.fillRect(-12, -12, 24, 24); g.restore(); }
      g.fillStyle = 'rgba(30,20,20,.22)'; g.beginPath(); g.ellipse(256, 224, 160, 40, 0.5, 0, 7); g.fill(); g.beginPath(); g.ellipse(256, 224, 40, 110, -0.3, 0, 7); g.fill(); for (let i = 0; i < 4000; i++) { g.fillStyle = `rgba(0,0,0,${Math.random() * 0.06})`; g.fillRect(Math.random() * w, Math.random() * h, 2, 2); } });
    const carpet = new T.Mesh(new T.PlaneGeometry(3.4, 3.0), new T.MeshStandardMaterial({ map: carpetTex, roughness: 1, envMapIntensity: 0.2 })); carpet.rotation.x = -Math.PI / 2; carpet.position.set(3.0, 0.012, 3.0); carpet.receiveShadow = true; scene.add(carpet);

    // ---------- the hearth, the settee, the tea table
    E.box(1.6, 1.4, 0.5, stone, 3.0, 0.7, 0.25); E.box(1.9, 0.12, 0.6, panel, 3.0, 1.46, 0.28); E.box(1.1, 0.9, 0.12, E.flat(0x0a0806), 3.0, 0.5, 0.42); E.box(1.3, 0.1, 0.5, stone, 3.0, 0.05, 0.5);
    E.collideBox(2.1, 0.0, 3.9, 0.55);
    const flames = []; const fireMat = new T.MeshBasicMaterial({ color: 0xffa040, transparent: true, opacity: 0.85, blending: T.AdditiveBlending, depthWrite: false });
    for (let i = 0; i < 6; i++) { const f = E.mesh(new T.ConeGeometry(0.1 - i * 0.005, 0.45, 8), fireMat, 2.7 + i * 0.12, 0.3, 0.46, undefined); f.castShadow = false; flames.push(f); }
    for (let i = 0; i < 3; i++) E.cyl(0.06, 0.06, 0.8, E.flat(0x2a1a10), 3.0, 0.14 + i * 0.01, 0.47, 8).rotation.z = Math.PI / 2;
    const fireLamp = E.lamp(3.0, 0.5, 0.9, { color: 0xff8a40, i: 2.6, dist: 9, group: 'fire', flicker: 0.2, glow: 1, size: 1.1 }); E.setFireSound(0.5);
    const settee = E.group(3.0, 0, 1.15); E.box(1.7, 0.4, 0.62, green, 0, 0.3, 0, settee); E.box(1.7, 0.5, 0.18, green, 0, 0.62, -0.22, settee); for (const s of [-1, 1]) E.box(0.16, 0.5, 0.6, green, s * 0.85, 0.45, 0, settee); for (const x of [-0.7, 0.7]) E.cyl(0.04, 0.03, 0.14, beamM, x, 0, 0.25, 6, settee);
    E.collideBox(2.1, 0.8, 3.9, 1.5);
    const cushion = E.sphere(0.2, E.flat(0xa8884a, { rough: 1 }), -0.5, 0.58, 0.08, settee, 12, 8); cushion.scale.set(1, 0.4, 1);
    const teaTable = E.group(4.9, 0, 4.4); const tcol = E.collideCircle(4.9, 4.4, 0.4);
    E.cyl(0.3, 0.3, 0.04, yew, 0, 0.58, 0, 24, teaTable); E.cyl(0.03, 0.03, 0.58, brass, 0, 0, 0, 8, teaTable); E.cyl(0.18, 0.2, 0.03, brass, 0, 0, 0, 16, teaTable);
    E.mesh(new T.CylinderGeometry(0.05, 0.065, 0.1, 14), E.flat(0xf0ead8, { rough: 0.3, env: 1 }), 0, 0.67, 0, teaTable); E.mesh(new T.CylinderGeometry(0.035, 0.03, 0.05, 12), E.flat(0xf0ead8, { rough: 0.3, env: 1 }), 0.17, 0.645, 0.08, teaTable); E.mesh(new T.CylinderGeometry(0.035, 0.03, 0.05, 12), E.flat(0xf0ead8, { rough: 0.3, env: 1 }), -0.15, 0.645, -0.1, teaTable);
    let teaAtFire = false, teaAnim = null;
    function moveTea(toFire) { if (teaAnim) return; teaAtFire = toFire; const from = new T.Vector2(teaTable.position.x, teaTable.position.z), to = toFire ? new T.Vector2(3.0, 1.9) : new T.Vector2(4.9, 4.4);
      teaAnim = E.tween(2.2, k => { teaTable.position.x = from.x + (to.x - from.x) * k; teaTable.position.z = from.y + (to.y - from.y) * k; teaTable.rotation.y = k * 3; tcol.x = teaTable.position.x; tcol.z = teaTable.position.z; }, () => { teaAnim = null; }); E.sfx('foley/footstep_rug_', { variants: 4, volume: 0.2 }); }
    const ttHit = E.box(0.7, 0.8, 0.7, E.flat(0), 0, 0.4, 0, teaTable); ttHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(ttHit, () => teaAtFire ? 'roll the tea table back to the window' : 'roll the tea table over to the settee', () => moveTea(!teaAtFire), { range: 3 });
    E.onMood = name => { if (E.time > 1) moveTea(name === 'tea'); };

    // ---------- the yew desk: lamp, blotter with the fish stain, letters, scone, spectacles quest
    const desk = E.group(3.0, 0, 3.2); E.collideBox(2.0, 2.72, 4.0, 3.68);
    E.box(2.0, 0.07, 0.95, yew, 0, 0.78, 0, desk); for (const sx of [-1, 1]) { E.box(0.6, 0.74, 0.88, yew, sx * 0.68, 0.37, 0, desk); for (let k = 0; k < 3; k++) E.box(0.5, 0.2, 0.03, E.mat('rosewood_veneer1', { size: 0.5, c: 0x6a3a22 }), sx * 0.68, 0.14 + k * 0.23, 0.45, desk).userData.k = k; E.cyl(0.015, 0.015, 0.05, brass, sx * 0.68, 0.14 + 0.23, 0.48, 8, desk).rotation.x = Math.PI / 2; }
    for (const sx of [-1, 1]) for (const sz of [-1, 1]) E.box(0.1, 0.06, 0.1, brass, sx * 0.98, 0.8, sz * 0.46, desk);
    E.box(0.6, 0.012, 0.42, E.flat(0x2a4a2a, { rough: 0.9 }), -0.2, 0.822, 0.05, desk);
    const stain = E.canvasTex(128, 128, (g, w, h) => { g.fillStyle = 'rgba(10,10,40,.8)'; g.beginPath(); g.ellipse(64, 64, 40, 16, 0, 0, 7); g.fill(); g.beginPath(); g.moveTo(104, 64); g.lineTo(124, 46); g.lineTo(124, 82); g.fill(); });
    const sm = new T.Mesh(new T.PlaneGeometry(0.2, 0.2), new T.MeshBasicMaterial({ map: stain, transparent: true, depthWrite: false })); sm.rotation.x = -Math.PI / 2; sm.position.set(-0.18, 0.829, 0.08); desk.add(sm);
    // banker's lamp
    E.box(0.2, 0.03, 0.14, brass, 0.5, 0.835, -0.2, desk); E.cyl(0.015, 0.015, 0.28, brass, 0.5, 0.85, -0.2, 8, desk); E.mesh(new T.CylinderGeometry(0.1, 0.12, 0.12, 14, 1, true, 0, 3.4), new T.MeshStandardMaterial({ color: 0x1e7a4a, emissive: 0x0a4a28, emissiveIntensity: 0.6, side: T.DoubleSide, roughness: 0.3 }), 0.5, 1.19, -0.2, desk);
    const bankLamp = E.lamp(3.5, 1.1, 3.0, { color: 0xa0ffc0, i: 1.5, dist: 5, group: 'night', size: 0.35 }); let bankOn = true;
    const blHit = E.box(0.3, 0.45, 0.3, E.flat(0), 0.5, 1.05, -0.2, desk); blHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(blHit, () => bankOn ? 'switch off the green lamp' : 'switch on the green lamp', () => { bankOn = !bankOn; bankLamp.user = bankOn ? 1 : 0; E.sfx('candle/wick_catch', { volume: 0.3 }); });
    // chair
    const chair = E.group(3.0, 0, 4.15); chair.rotation.y = Math.PI; E.box(0.55, 0.08, 0.55, green, 0, 0.5, 0, chair); E.box(0.55, 1.1, 0.08, yew, 0, 1.0, -0.26, chair); for (const x of [-0.24, 0.24]) { E.cyl(0.03, 0.03, 0.5, yew, x, 0, 0.24, 6, chair); E.cyl(0.03, 0.03, 0.5, yew, x, 0, -0.24, 6, chair); E.sphere(0.04, brass, x, 1.58, -0.26, chair); } E.collideCircle(3.0, 4.15, 0.3);
    // letters, note, scone, marbles
    const noteTex = (title, lines) => E.canvasTex(256, 256, (g, w, h) => { g.fillStyle = '#eadfc3'; g.fillRect(0, 0, w, h); g.fillStyle = '#3a2a3a'; g.font = '19px Hand, cursive'; g.fillText(title, 16, 34); g.font = '16px Hand, cursive'; lines.forEach((t, i) => g.fillText(t, 16, 66 + i * 22)); });
    const noteM = new T.Mesh(new T.PlaneGeometry(0.2, 0.2), new T.MeshStandardMaterial({ map: noteTex('Back in a moment!', ['Gone to find my', 'spectacles. They are', 'never where I leave', 'them. If you find them', 'do say. Tea in the pot.', '        A.F.']), roughness: 1 })); noteM.rotation.x = -Math.PI / 2; noteM.rotation.z = 0.3; noteM.position.set(0.0, 0.832, 0.05); noteM.castShadow = false; desk.add(noteM);
    E.use1(noteM, 'read the note on the blotter', () => E.page('<h2>Back in a moment!</h2><p>Gone to find my spectacles. They are never where I leave them. They are, I have begun to suspect, going somewhere without me.</p><p>If you find them, do say. Tea in the pot. The scone is only a little bit eaten.</p><p style="text-align:right">A.F.</p><small>His handwriting is spidery and in a hurry. There is a small ink fish in the corner.</small>'));
    const letters = E.box(0.24, 0.012, 0.32, E.flat(0xe8dcc0, { rough: 1 }), -0.65, 0.832, 0.0, desk); letters.rotation.y = -0.2;
    E.use1(letters, 'read the half-finished letter', () => E.page('<h2>Dear Ithil,</h2><p>(It is crossed out. Underneath, in his hand: )</p><p>My dear Ithil: your sister is well and has begun, I think, to be happy. I am not to say so. She is too sharp for me by half and would deny it, so I am saying so to the paper, and the paper may keep it. The owl is tired of carrying notes that begin "I am not to say"</p><small>The sentence stops here. The pen is lying across it, still a little wet.</small>'));
    const scone = E.group(0.2, 0.83, 0.2, desk); E.cyl(0.1, 0.1, 0.012, E.flat(0xf0ead8, { rough: 0.4, env: 1 }), 0, 0, 0, 16, scone); const sc = E.sphere(0.055, E.flat(0xc89a52, { rough: 0.9 }), 0, 0.04, 0, scone, 12, 8); sc.scale.y = 0.6; E.mesh(new T.SphereGeometry(0.05, 8, 6, 0, 1.2), E.flat(0xe8d49a, { rough: 1 }), 0.02, 0.04, 0.02, scone).scale.y = 0.55;
    E.use1(sc, 'look at the scone', () => E.note('A half-eaten scone, replaced every day. Nobody remembers who replaces it.', 'object history'));
    const jar = E.group(-0.55, 0.82, -0.3, desk); E.mesh(new T.CylinderGeometry(0.07, 0.07, 0.14, 14), new T.MeshStandardMaterial({ color: 0xd8ece6, transparent: true, opacity: 0.35, roughness: 0.05, envMapIntensity: 1.5, depthWrite: false }), 0, 0.07, 0, jar).castShadow = false;
    for (let i = 0; i < 22; i++) E.sphere(0.014, new T.MeshStandardMaterial({ color: [0x4ac0b0, 0x7ad0a0, 0x3a90a8, 0xb0e0d8][i % 4], roughness: 0.15, transparent: true, opacity: 0.85, envMapIntensity: 1.3 }), (Math.random() - 0.5) * 0.09, 0.02 + Math.random() * 0.05, (Math.random() - 0.5) * 0.09, jar, 8, 6);
    const jarHit = E.box(0.2, 0.2, 0.2, E.flat(0), -0.55, 0.95, -0.3, desk); jarHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(jarHit, 'take a sea-glass marble', () => { E.sfx('tea/cup_clink_', { variants: 2, volume: 0.5 }); E.note('You roll a marble between your fingers. It clicks, soft green, like a small piece of the sea. You put it back for him.', 'a jar of sea-glass marbles for thinking'); });

    // ---------- the owl on its perch: Bartleby, a barn owl, who watches
    const perch = E.group(5.45, 0, 4.0); E.cyl(0.18, 0.22, 0.04, beamM, 0, 0, 0, 14, perch); E.cyl(0.025, 0.03, 1.35, beamM, 0, 0.02, 0, 8, perch); E.cyl(0.02, 0.02, 0.34, beamM, 0, 1.36, 0, 8, perch).rotation.z = Math.PI / 2; E.collideCircle(5.45, 4.0, 0.25);
    const owl = E.group(0, 1.38, 0, perch); owl.rotation.y = 0;
    const plume = (back) => E.canvasTex(256, 256, (g, w, h) => { g.fillStyle = back ? '#b88a4c' : '#efe2c6'; g.fillRect(0, 0, w, h);
      for (let i = 0; i < 700; i++) { g.fillStyle = back ? `rgba(${90 + Math.random() * 60},${80 + Math.random() * 50},${70 + Math.random() * 40},${0.15 + Math.random() * 0.4})` : `rgba(90,70,50,${0.1 + Math.random() * 0.35})`; const x = Math.random() * w, y = Math.random() * h; if (back) g.fillRect(x, y, 2 + Math.random() * 3, 5 + Math.random() * 10); else { g.beginPath(); g.arc(x, y, 1.2 + Math.random() * 1.8, 0, 7); g.fill(); } }
      if (back) for (let y = 0; y < h; y += 22) { g.fillStyle = 'rgba(70,50,30,.18)'; g.fillRect(0, y, w, 4); } });
    const backM = new T.MeshStandardMaterial({ map: plume(true), roughness: 1, envMapIntensity: 0.3 }), breastM = new T.MeshStandardMaterial({ map: plume(false), roughness: 1, envMapIntensity: 0.3 }), discM = E.flat(0xf6ecd6, { rough: 1, env: 0.2 });
    E.sphere(0.12, backM, 0, 0.2, -0.015, owl, 24, 16).scale.set(1, 1.55, 0.95);
    E.sphere(0.1, breastM, 0, 0.19, 0.04, owl, 24, 16).scale.set(1, 1.5, 0.7);
    for (const s of [-1, 1]) { const w = E.sphere(0.075, backM, s * 0.105, 0.17, -0.03, owl, 14, 10); w.scale.set(0.45, 1.9, 0.75); w.rotation.z = -s * 0.07; w.rotation.x = 0.05;
      for (let k = 0; k < 4; k++) { const f = E.box(0.02, 0.14, 0.004, E.flat(0x6a4a2a, { rough: 1 }), s * (0.1 + k * 0.004), 0.02 - k * 0.002, -0.05 - k * 0.012, owl); f.rotation.z = -s * 0.07; } }
    for (let k = 0; k < 5; k++) { const t = E.box(0.03, 0.2, 0.006, k % 2 ? backM : breastM, (k - 2) * 0.027, 0.0, -0.1, owl); t.rotation.x = 0.35; t.rotation.z = (k - 2) * 0.08; t.position.y = 0.0; }
    for (const s of [-1, 1]) { E.cyl(0.018, 0.02, 0.1, breastM, s * 0.04, 0.02, 0.0, 8, owl);
      for (let k = -1; k <= 1; k++) { const c = E.mesh(new T.ConeGeometry(0.006, 0.04, 5), E.flat(0x6a6a6a, { rough: 0.5 }), s * 0.04 + k * 0.012, -0.018, 0.045, owl); c.rotation.x = 2.5; } }
    const head = E.group(0, 0.43, 0.005, owl); E.sphere(0.115, E.flat(0xd8b878, { rough: 1, env: 0.2 }), 0, 0, 0, head, 20, 14).scale.set(1.12, 0.95, 0.95);
    for (const s of [-1, 1]) { const lobe = E.sphere(0.075, discM, s * 0.05, -0.005, 0.055, head, 18, 12); lobe.scale.set(1, 1.05, 0.38); E.mesh(new T.TorusGeometry(0.073, 0.007, 6, 28), E.flat(0xa87c48, { rough: 1, env: 0.2 }), s * 0.05, -0.005, 0.066, head).scale.set(1, 1.05, 1); }
    E.sphere(0.04, discM, 0, 0.055, 0.075, head, 10, 8).scale.set(1.2, 0.5, 0.5);
    const lids = []; for (const s of [-1, 1]) { const ex = s * 0.04, ey = 0.012, ez = 0.098;
      E.sphere(0.026, E.flat(0x08060a, { rough: 0.15, env: 1.4 }), ex, ey, ez, head, 12, 10); E.sphere(0.006, E.flat(0xffffff, { rough: 0.1 }), ex + 0.008, ey + 0.01, ez + 0.022, head, 6, 5);
      const lid = E.sphere(0.0285, E.flat(0xd8b878, { rough: 1 }), ex, ey, ez + 0.002, head, 12, 10); lid.scale.y = 0.0; lids.push(lid); }
    const beak = E.mesh(new T.ConeGeometry(0.014, 0.05, 8), E.flat(0xe6d4ac, { rough: 0.5 }), 0, -0.025, 0.117, head); beak.rotation.x = Math.PI / 2 + 0.55;
    E.sphere(0.005, dark, 0, 0, 0, owl); // anchor
    let owlHoot = 0, owlTilt = 0;
    const owlHit = E.box(0.5, 0.6, 0.5, E.flat(0), 0, 1.7, 0, perch); owlHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(owlHit, 'say good evening to Bartleby', () => { owlHoot = 1.2; owlTilt = 1; E.sfx('creatures/owl_hoot_distant', { volume: 0.6 }); E.note('Bartleby opens one eye, the other, and says something that sounds exactly like "hm".', 'a barn owl, the Headmaster\'s familiar'); });

    // ---------- instruments: barometer, tide clock, orrery
    const instr = E.group(W - 0.05, 0, 2.5);
    E.box(0.06, 1.8, 1.7, panel, -0.02, 1.55, 0, instr).visible = false; E.collideBox(5.75, 1.7, 6.0, 3.3);
    // barometer (dial with a needle that follows the weather)
    const baro = E.group(-0.05, 1.9, -0.45, instr); baro.rotation.y = -Math.PI / 2; E.cyl(0.14, 0.14, 0.04, brass, 0, 0, 0, 24, baro).rotation.x = Math.PI / 2; baro.children[0].position.y = 0;
    const baroFace = E.canvasTex(256, 256, (g, w, h) => { g.fillStyle = '#f0e8d0'; g.beginPath(); g.arc(128, 128, 120, 0, 7); g.fill(); g.strokeStyle = '#3a2a1a'; g.lineWidth = 3; g.beginPath(); g.arc(128, 128, 118, 0, 7); g.stroke(); g.fillStyle = '#3a2a1a'; g.font = '20px Fell, serif'; g.textAlign = 'center'; g.fillText('STORM', 70, 170); g.fillText('RAIN', 128, 60); g.fillText('FAIR', 190, 170); for (let i = 0; i < 24; i++) { const a = (i / 24) * 4.6 - 0.65 + Math.PI / 2 * 0; g.beginPath(); g.moveTo(128 + Math.cos(a + 2.4) * 100, 128 + Math.sin(a + 2.4) * 100); g.lineTo(128 + Math.cos(a + 2.4) * 112, 128 + Math.sin(a + 2.4) * 112); g.stroke(); } });
    const bf = new T.Mesh(new T.CircleGeometry(0.125, 28), new T.MeshStandardMaterial({ map: baroFace, roughness: 0.6 })); bf.position.set(0, 0, 0.022); baro.add(bf);
    const needle = E.group(0, 0, 0.03, baro); E.box(0.012, 0.11, 0.004, E.flat(0x1a1a1a), 0, 0.045, 0, needle);
    // winter scarf, if it is winter in the world's calendar (late November counts)
    const mth = new Date().getMonth(); if (mth >= 10 || mth <= 1) { const sc = E.mesh(new T.TorusGeometry(0.14, 0.022, 8, 24), E.flat(0xc0405a, { rough: 1 }), 0, 0, 0.0, baro); E.box(0.03, 0.12, 0.02, E.flat(0xc0405a, { rough: 1 }), 0.1, -0.15, 0.02, baro).rotation.z = 0.2; }
    const baroHit = E.box(0.3, 0.3, 0.3, E.flat(0), W - 0.2, 1.9, 2.05); baroHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(baroHit, 'tap the barometer', () => E.note('The needle sinks a little, then a little more. It predicts tomorrow, not today. Today it is only a day. There is a tiny knitted scarf around it.'.replace('There is a tiny knitted scarf around it.', mth >= 10 || mth <= 1 ? 'There is a tiny knitted scarf round it. Elenwë\'s doing.' : ''), 'object history'));
    // tide clock
    const tc = E.group(-0.05, 1.5, 0.35, instr); tc.rotation.y = -Math.PI / 2; E.cyl(0.2, 0.2, 0.05, brass, 0, 0, 0, 32, tc).rotation.x = Math.PI / 2;
    const tcFace = E.canvasTex(256, 256, (g, w, h) => { g.fillStyle = '#e8dcc0'; g.beginPath(); g.arc(128, 128, 122, 0, 7); g.fill(); g.fillStyle = '#2a4a6a'; g.beginPath(); g.arc(128, 128, 92, Math.PI, 0); g.fill(); g.strokeStyle = '#3a2a1a'; g.lineWidth = 3; g.beginPath(); g.arc(128, 128, 120, 0, 7); g.stroke(); g.fillStyle = '#3a2a1a'; g.font = '22px Fell, serif'; g.textAlign = 'center'; g.fillText('HIGH', 128, 60); g.fillText('LOW', 128, 214); for (let i = 0; i < 12; i++) { const a = i / 12 * 6.283; g.fillRect(128 + Math.cos(a) * 108 - 2, 128 + Math.sin(a) * 108 - 2, 4, 4); } });
    const tf = new T.Mesh(new T.CircleGeometry(0.19, 32), new T.MeshStandardMaterial({ map: tcFace, roughness: 0.6 })); tf.position.z = 0.03; tc.add(tf);
    const tideHand = E.group(0, 0, 0.04, tc); E.box(0.014, 0.15, 0.004, E.flat(0x1a1a1a), 0, 0.07, 0, tideHand); const tideHand2 = E.group(0, 0, 0.045, tc); E.box(0.01, 0.17, 0.004, E.flat(0x8a2a1a), 0, 0.08, 0, tideHand2);
    const pend = E.group(0, 0.9, 0.35, instr); pend.rotation.y = -Math.PI / 2; const pendArm = E.group(0, 0, 0.02, pend); E.cyl(0.004, 0.004, 0.5, brass, 0, -0.5, 0, 6, pendArm); E.cyl(0.07, 0.07, 0.02, brass, 0, -0.55, 0, 18, pendArm).rotation.x = Math.PI / 2;
    E.box(0.2, 0.6, 0.12, panel, -0.02, 1.2, 0.35, instr).visible = false;
    const tcHit = E.box(0.4, 1.1, 0.5, E.flat(0), W - 0.2, 1.3, 2.85); tcHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(tcHit, 'listen to the tide clock', () => { E.sfx('castle/clock_tick', { volume: 0.5 }); const h = new Date().getHours() % 12; E.note('The tide clock is never wrong. It says the tide is ' + (h < 3 || h >= 9 ? 'high and thinking of turning' : 'low and in no hurry') + '.', 'object history'); }, { range: 3 });
    // orrery in the bay: wind it and the planets turn
    const orr = E.group(3.0, 0, 5.4); E.collideCircle(3.0, 5.4, 0.35); E.cyl(0.18, 0.22, 0.04, brass, 0, 0, 0, 16, orr); E.cyl(0.02, 0.02, 1.0, brass, 0, 0.02, 0, 8, orr); E.cyl(0.18, 0.18, 0.03, yew, 0, 0.99, 0, 18, orr).visible = false;
    const orrArm = E.group(0, 1.05, 0, orr); E.sphere(0.06, E.flat(0xf0b840, { metal: 0.6, rough: 0.3, env: 1.2 }), 0, 0, 0, orrArm);
    const planets = []; [[0.18, 0.025, 0x6a8ab8, 1.4], [0.28, 0.035, 0xb8584a, 0.9], [0.4, 0.045, 0x58a888, 0.6], [0.5, 0.03, 0xc8c0a0, 0.35]].forEach(([r, s, c, sp], i) => { const a = E.group(0, 0, 0, orrArm); E.cyl(0.003, 0.003, r, brass, r / 2, 0, 0, 4, a).rotation.z = Math.PI / 2; const sm = E.sphere(s, E.flat(c, { metal: 0.3, rough: 0.35, env: 1 }), r, 0, 0, a, 10, 8); planets.push({ a, sp }); a.rotation.y = i * 1.7; });
    let orrSpin = 0.2; const orrHit = E.box(0.6, 1.3, 0.6, E.flat(0), 3.0, 0.7, 5.4); orrHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(orrHit, 'wind the little orrery', () => { orrSpin = 3; E.sfx('foley/drawer_open', { volume: 0.2 }); E.note('Click, click, whirr. The planets wind round, and the brass sun gives you a very small gleam.', 'the orrery in the bay'); });

    // ---------- fourteen sleepy portraits of past headmasters
    const SEEDS = ['Ambrose Wren', 'Calista Thorne', 'Hob Fenwright', 'Ida Marsh', 'Osric Lund', 'Perpetua Ash', 'Quill Fenwright', 'Rowan Pike', 'Sabine Hart', 'Tobias Vale', 'Una Brook', 'Viggo Frost', 'Winifred Oake', 'Yusuf Reed'];
    const MURMURS = ['"...the blue candles... always the blue candles..."', '"...no, no, it was a Tuesday..."', '"...do mind the third stair, dear, it bites..."', '"...mmm. tea. mm."', '"...I never did finish the Orrery..."', '"...is it raining? It is always raining. Lovely."', '"...Aldous will lose them again..."', '"...someone has moved my scone..."'];
    function paintPortrait(g, w, h, i, open) {
      const r = (k) => { const x = Math.sin((i + 1) * 91.7 + k * 17.3) * 43758.5; return x - Math.floor(x); };
      const bgs = ['#2a2a22', '#22282c', '#2c2420', '#232a24']; g.fillStyle = bgs[i % 4]; g.fillRect(0, 0, w, h);
      const gr = g.createRadialGradient(w / 2, h * 0.4, 10, w / 2, h * 0.4, w * 0.8); gr.addColorStop(0, 'rgba(120,100,70,.35)'); gr.addColorStop(1, 'rgba(0,0,0,.4)'); g.fillStyle = gr; g.fillRect(0, 0, w, h);
      const robe = ['#3a2430', '#24303a', '#303a24', '#3a3024', '#2a2438'][i % 5]; g.fillStyle = robe; g.beginPath(); g.moveTo(10, h); g.quadraticCurveTo(w / 2, h * 0.55, w - 10, h); g.fill(); g.fillStyle = '#d8d0b8'; g.beginPath(); g.moveTo(w * 0.38, h * 0.72); g.lineTo(w * 0.5, h * 0.85); g.lineTo(w * 0.62, h * 0.72); g.lineTo(w * 0.5, h * 0.66); g.fill();
      const skin = ['#d8b496', '#c89c80', '#e0bea0', '#b88a70'][Math.floor(r(1) * 4)]; g.fillStyle = skin; g.beginPath(); g.ellipse(w / 2, h * 0.43, w * 0.17, h * 0.2, 0, 0, 7); g.fill();
      const hair = ['#d8d4d0', '#8a8a8a', '#4a3a2a', '#c8c0b0'][Math.floor(r(2) * 4)]; g.fillStyle = hair; g.beginPath(); g.ellipse(w / 2, h * 0.27, w * 0.19, h * 0.1, 0, Math.PI, 0); g.fill(); if (r(3) > 0.35) { g.beginPath(); g.moveTo(w * 0.36, h * 0.5); g.quadraticCurveTo(w / 2, h * (0.78 + r(4) * 0.1), w * 0.64, h * 0.5); g.quadraticCurveTo(w / 2, h * 0.55, w * 0.36, h * 0.5); g.fill(); }
      g.strokeStyle = '#3a2a22'; g.lineWidth = 2.5; g.lineCap = 'round'; for (const sx of [-1, 1]) { g.beginPath(); const ex = w / 2 + sx * w * 0.075, ey = h * 0.42; if (open) { g.fillStyle = '#f4f0e4'; g.beginPath(); g.ellipse(ex, ey, 7, 5, 0, 0, 7); g.fill(); g.fillStyle = '#2a2a3a'; g.beginPath(); g.arc(ex, ey, 3, 0, 7); g.fill(); } else { g.beginPath(); g.moveTo(ex - 7, ey); g.quadraticCurveTo(ex, ey + 4, ex + 7, ey); g.stroke(); } g.beginPath(); g.moveTo(ex - 8, ey - 9); g.lineTo(ex + 8, ey - 10); g.stroke(); }
      g.strokeStyle = '#7a4a3a'; g.lineWidth = 2.5; g.beginPath(); if (open === 2) { g.fillStyle = '#4a1a1a'; g.ellipse(w / 2, h * 0.55, 8, 11, 0, 0, 7); g.fill(); } else { g.moveTo(w / 2 - 9, h * 0.55); g.quadraticCurveTo(w / 2, h * 0.57, w / 2 + 9, h * 0.55); g.stroke(); }
      g.fillStyle = 'rgba(0,0,0,.12)'; for (let k = 0; k < 40; k++) g.fillRect(Math.random() * w, Math.random() * h, 1, 3);
    }
    const portraits = [];
    const frameM = E.mat('rosewood_veneer1', { size: 0.4, c: 0x7a5a22, tint: [1.2, 0.95, 0.5], rough: 0.4, metal: 0.4, env: 1 });
    const slots = [[0.07, 0.5, 'W'], [0.07, 1.3, 'W'], [0.07, 2.0, 'W', 'skip'], [0.07, 3.4, 'W'], [0.07, 4.0, 'W', 'secret'], [0.07, 4.7, 'W'], [0.7, 0.07, 'N'], [1.4, 0.07, 'N'], [4.6, 0.07, 'N'], [5.3, 0.07, 'N'], [5.93, 3.8, 'E'], [5.93, 4.6, 'E'], [1.25, 5.1, 'S'], [4.75, 5.1, 'S']];
    const pw = 0.5, ph = 0.64; let pIdx = 0; let secretP = null;
    for (const s of slots) { if (s[3] === 'skip') continue; const i = pIdx++; const c0 = document.createElement('canvas'); c0.width = 200; c0.height = 256; const c1 = document.createElement('canvas'); c1.width = 200; c1.height = 256; const c2 = document.createElement('canvas'); c2.width = 200; c2.height = 256;
      paintPortrait(c0.getContext('2d'), 200, 256, i, 0); paintPortrait(c1.getContext('2d'), 200, 256, i, 1); paintPortrait(c2.getContext('2d'), 200, 256, i, 2);
      const tx = [c0, c1, c2].map(c => { const t = new T.CanvasTexture(c); t.encoding = T.sRGBEncoding; return t; });
      const g = E.group(s[0], 1.9, s[1]); g.rotation.y = s[2] === 'W' ? Math.PI / 2 : s[2] === 'E' ? -Math.PI / 2 : s[2] === 'N' ? 0 : Math.PI;
      const canvasM = new T.Mesh(new T.PlaneGeometry(pw, ph), new T.MeshStandardMaterial({ map: tx[0], roughness: 0.8 })); canvasM.position.z = 0.01; g.add(canvasM);
      E.box(pw + 0.1, 0.05, 0.05, frameM, 0, ph / 2 + 0.02, 0.02, g); E.box(pw + 0.1, 0.05, 0.05, frameM, 0, -ph / 2 - 0.02, 0.02, g); E.box(0.05, ph + 0.1, 0.05, frameM, pw / 2 + 0.02, 0, 0.02, g); E.box(0.05, ph + 0.1, 0.05, frameM, -pw / 2 - 0.02, 0, 0.02, g);
      const p = { g, canvasM, tx, name: SEEDS[i], state: 0, next: 1 + Math.random() * 8, i, secret: s[3] === 'secret', home: g.position.z }; portraits.push(p); if (p.secret) secretP = p;
      E.use1(canvasM, () => p.secret && spectaclesFound && !bookOpen ? 'ask the portrait to move' : 'wake ' + p.name.split(' ')[0] + ' (gently)', () => {
        p.state = 2; p.next = 2;
        if (p.secret && spectaclesFound && !bookOpen) { bookOpen = true; E.note('"...behind me, dear... behind me..."', p.name); slidePortrait(); return; }
        if (p.secret && !spectaclesFound) { E.note('"...the blue... mmm... find his spectacles, would you, dear, I can\'t sleep for the muttering..."', p.name + ', half asleep'); return; }
        E.note(MURMURS[(p.i * 3 + (E.time | 0)) % MURMURS.length], p.name + ', headmaster');
      }, { range: 2.8 });
    }
    // the secret: the portrait slides aside along the west wall and reveals a niche with a spell book of small comforts
    const niche = E.group(0.06, 1.9, 4.0); niche.rotation.y = Math.PI / 2; E.box(0.62, 0.78, 0.02, dark, 0, 0, 0.0, niche);
    const bookG = E.group(0, 0, 0.05, niche); E.box(0.32, 0.08, 0.24, E.flat(0x3a5a4a, { rough: 0.7 }), 0, -0.2, 0.04, bookG); E.box(0.3, 0.07, 0.22, E.flat(0xe8dcc0, { rough: 1 }), 0.01, -0.2, 0.04, bookG).scale.set(0.97, 0.9, 0.97); niche.visible = false;
    const nicheLamp = E.lamp(0.4, 1.7, 4.0, { color: 0xffe0a0, i: 0, dist: 2, group: 'always', glow: 0.6, size: 0.4 });
    let bookOpen = false;
    function slidePortrait() { if (!secretP) return; niche.visible = true; const z0 = secretP.g.position.z; E.tween(1.6, k => { secretP.g.position.z = z0 + k * 0.7; nicheLamp.base = k * 0.9; }); E.sfx('foley/drawer_open', { volume: 0.6 }); E.secret('portrait', 'The portrait slides aside. Behind it: a small green book.', 'a secret'); }
    const bookHit = E.box(0.5, 0.4, 0.5, E.flat(0), 0.3, 1.7, 4.0); bookHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(bookHit, 'read the small green book', () => { if (!bookOpen) return; E.page('<h2>Small Comforts</h2><p><i>Spells for the days when nothing is wrong exactly.</i></p><p><b>Calefacio parvum.</b> A mug, kept warm. (Hold it with both hands.)<br><b>Pluvia lenis.</b> Rain on a roof, soft. (Do not use during exams.)<br><b>Quiesce, aenum.</b> To settle a kettle that is thinking of boiling over.<br><b>Lumen tenue.</b> One small light, in the shape of a small kindness.<br><b>Sarcire.</b> Mend, gently. This is the one you will want most.</p><small>The cover is warm to the touch, and inside it, in her hand: "A.F., thank you for the ones I couldn\'t ask for. E."</small>'); }, { range: 2.6, enabled: () => bookOpen });

    // ---------- the spectacles: they move every day
    const SPOTS = [
      { n: 'on the tea table, under a napkin', p: () => [teaTable.position.x + 0.1, 0.62, teaTable.position.z - 0.12], story: 'The spectacles are folded under the napkin like a tiny sleeping bird. Aldous found these in the third year of his headmastership, on a tide table, in the dark. He says they saved his life once, from a very bad book.' },
      { n: 'in the settee cushion', p: () => [2.55, 0.64, 1.25], story: 'They are in the settee, with the cushion over them, as if tucked in. The Headmaster used to read to Elenwë here on her first winter, one lens at a time when he couldn\'t find the other. She says the stories were wrong, and she remembers every one.' },
      { n: 'on the owl\'s perch base', p: () => [5.5, 0.06, 4.15], story: 'Bartleby has been sitting on them. He is not sorry. Barn owls, the Headmaster says, believe that anything on the floor is a gift, and that gifts should be guarded. Some days it is a mouse. Some days it is a pair of glasses.' },
      { n: 'on a frame ledge', p: () => [0.12, 1.55, 3.45], story: 'Hung on the corner of a headmaster\'s frame, like a halo that slipped. Ambrose Wren, whose portrait it is, sleeps through all of it and has never once been wrong about the weather.' },
      { n: 'on the bay windowsill', p: () => [3.9, 0.92, 5.55], story: 'Resting on the sill of the bay, lenses toward the sea. The Headmaster likes to leave them there to watch the tide for him. He says they are better at it than he is, and that they have never once mentioned it.' },
    ];
    const day = new Date().getDate(); const spot = SPOTS[day % SPOTS.length];
    const sp = E.group(0, 0, 0); const lensM = new T.MeshStandardMaterial({ color: 0xd8ece6, transparent: true, opacity: 0.35, roughness: 0.02, envMapIntensity: 2 }); const wire = E.flat(0xb89a52, { metal: 1, rough: 0.3, env: 1.4 });
    for (const sx of [-1, 1]) { E.mesh(new T.TorusGeometry(0.022, 0.0025, 6, 16), wire, sx * 0.032, 0.02, 0, sp); E.mesh(new T.CircleGeometry(0.021, 14), lensM, sx * 0.032, 0.02, 0, sp).castShadow = false; E.cyl(0.0015, 0.0015, 0.09, wire, sx * 0.058, 0.02, -0.045, 4, sp).rotation.x = Math.PI / 2; }
    E.cyl(0.0015, 0.0015, 0.02, wire, 0, 0.026, 0, 4, sp).rotation.z = Math.PI / 2; sp.rotation.x = -Math.PI / 2 + 0.2; sp.scale.setScalar(1.15);
    const glint = E.lamp(0, 0, 0, { color: 0xfff0d0, i: 0.0, dist: 0.8, group: 'always', glow: 0.9, size: 0.1 });
    let spectaclesFound = E.found('spectacles'); const spHit = E.box(0.16, 0.12, 0.16, E.flat(0), 0, 0, 0); spHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(spHit, 'pick up the spectacles', () => {
      if (spectaclesFound && sp.visible === false) return; spectaclesFound = true; sp.visible = false; glint.user = 0; spHit.userData.ix.on = false; E.sfx('foley/cloth_pillow_1', { volume: 0.2 });
      E.secret('spectacles', 'Found them: ' + spot.n + '.', 'they move every day');
      E.wait(0.8, () => E.page('<h2>The spectacles</h2><p>' + spot.story + '</p><small>You set them on the blotter, where he will not look. Every portrait on the west wall sighs, very faintly, in relief.</small>'));
    }, { range: 2.6 });
    function placeSpectacles() { const q = spot.p(); sp.position.set(q[0], q[1], q[2]); spHit.position.set(q[0], q[1] + 0.05, q[2]); glint.light.position.set(q[0], q[1] + 0.1, q[2]); glint.spr.position.copy(glint.light.position); }
    placeSpectacles(); if (spectaclesFound && false) sp.visible = false;
    // after being found once in this world, a later visit starts with them lost again (they move every day); only the secret stays
    window.__spot = spot.n;
    E.each(() => { if (spot.p && !spectaclesFound) placeSpectacles(); });
    E.each((dt, t) => { if (!spectaclesFound) { glint.base = 0.04 + 0.03 * Math.sin(t * 2); } });
    // the secret persists: if already found on an earlier visit, the portrait still answers
    window.__headmaster = { moveTea };

    // keep time with the tide clock; the owl watches
    const fwd = new T.Vector3(); let tickT = 0;
    return {
      update(dt, t) {
        flames.forEach((f, i) => { const s = 0.8 + 0.3 * Math.sin(t * 9 + i * 1.7) + 0.2 * Math.sin(t * 17 + i); f.scale.set(1, s, 1); f.position.y = 0.22 + s * 0.12; f.rotation.z = Math.sin(t * 6 + i) * 0.1; });
        fireMat.opacity = 0.55 + 0.25 * Math.sin(t * 12);
        // portraits: sleepy breathing, a rare yawn or open eye
        portraits.forEach(p => { p.next -= dt; if (p.next <= 0) { if (p.state === 0) { p.state = Math.random() < 0.3 ? 2 : 1; p.next = 0.7 + Math.random() * 0.8; } else { p.state = 0; p.next = 4 + Math.random() * 10; } p.canvasM.material.map = p.tx[p.state]; p.canvasM.material.needsUpdate = true; } else if (p.canvasM.material.map !== p.tx[p.state]) { p.canvasM.material.map = p.tx[p.state]; p.canvasM.material.needsUpdate = true; } });
        // barometer follows the weather; clock hands follow the real time; pendulum swings
        const wt = { off: 0.8, drizzle: 0.15, rain: -0.2, storm: -0.95 }[E.weather]; needle.rotation.z = E.lerp(needle.rotation.z, -wt * 1.3, 1 - Math.exp(-0.8 * dt));
        const now = new Date(); tideHand.rotation.z = -((now.getHours() % 12) + now.getMinutes() / 60) / 12 * 6.283; tideHand2.rotation.z = -(now.getMinutes() / 60) * 6.283;
        pendArm.rotation.z = Math.sin(t * 3.14) * 0.22; tickT -= dt; if (tickT <= 0 && Math.hypot(E.player.x - 5.8, E.player.z - 2.8) < 4) { tickT = 1; E.sfx('castle/clock_tick', { volume: 0.12 }); } else if (tickT <= 0) tickT = 1;
        // orrery
        orrSpin = E.lerp(orrSpin, 0.25, 1 - Math.exp(-0.5 * dt)); planets.forEach(p => { p.a.rotation.y += dt * p.sp * orrSpin; });
        // Bartleby: head follows the player, blinks, tilts when greeted
        const wp = new T.Vector3(); perch.getWorldPosition(wp); const ang = Math.atan2(E.player.x - wp.x, E.player.z - wp.z); let rel = ang - 0; rel = Math.max(-1.7, Math.min(1.7, rel)); head.rotation.y = E.lerp(head.rotation.y, rel * 0.7 + Math.sin(t * 0.5) * 0.04, 1 - Math.exp(-3 * dt));
        owlTilt = Math.max(0, owlTilt - dt * 0.7); head.rotation.z = Math.sin(owlTilt * 3.14) * 0.5; owlHoot = Math.max(0, owlHoot - dt); owl.scale.y = 1 + Math.sin(t * 1.2) * 0.012 + (owlHoot > 0 ? 0.06 : 0);
        const bl = (t % 5.5) < 0.18 ? 1 : 0; lids.forEach(l => { l.scale.y = E.lerp(l.scale.y, bl ? 1.1 : (owlHoot > 0 ? 0.0 : 0.3), 0.4); });
      },
    };
  },
});
})();
