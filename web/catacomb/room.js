/* The Catacomb Reading Chamber (design bible 5.19): the founders' secret study, a small carved dome behind the Dungeon Archive.
 * Round, about 4.6 m across, book alcoves all round (books, not bones), a stone reading table at the centre.
 * Centre of the room is (0, 0); the doorway faces east. Rain cannot reach it: the one silent room in the castle. */
(function () {
const T = UG.T, R = 2.3;
UG.boot({
  id: 'catacomb', title: 'The Catacomb Reading Chamber', where: 'Catacomb Reading Chamber, below the archive',
  intro: 'A small round room, older than the school, cut from black stone by three people who wanted somewhere quiet to be clever. Alcoves of books all round, a stone table, a garnet inkwell. It is perfectly silent. Even the storm cannot find it.',
  aria: 'A small round chamber of carved black stone with book alcoves',
  start: { x: 3.3, z: 0, yaw: Math.PI / 2, pitch: -0.02 }, eye: 1.6, room: 'cellar', rain: 'off', exposure: 1.55, lights: 6, shadows: 1,
  fog: { color: 0x07080c, density: 0.045 }, hemiSky: 0x3a4660, hemiGround: 0x10101a, hemi: 0.6, envColor: 0x080a10, envWall: 0x1a1e28, envLights: [[0, 1.5, 0], [2, 1, 0], [-2, 1, 0]],
  candleCarry: { intensity: 1.8, dist: 6.5 }, built: ['catacomb', 'dungeon-archive'], stepRate: 0.58, stepVol: 0.28,
  build,
  onAudio: amb => { amb.setRain('off'); },
  onStart: () => { UG.note('Not one drop of the rain gets in here. You can hear your own breathing.', 5600); }
});

function build(UG) {
  const J = UG.journalDefs; J.tablets = 'The rune tablets, and a word that mends'; J.chair = 'A second founder\'s chair, risen from the floor'; J.riddle = 'The riddle on the wall, and the cache behind it'; J.wren = 'A carved wren above the door'; J.garnet = 'The inkwell cut from a single garnet'; J.journal = 'The founders\' joint journal'; J.map = 'The castle as it was first built, in relief'; J.letter = 'The founders\' last letter';
  const P = UG.P;
  const stone = UG.mat('basalt', { color: 0x7c7c82, tile: 1.3 }), slate = UG.mat('slatefl', { color: 0x6a6a70, tile: 1.3 }), iron = UG.mat('iron', { tile: 1 }), dark = UG.mat('dark', { color: 0x7a6a5a }), oak = UG.mat('oak', { color: 0x6a5440 }), brass = UG.mat('brass', { tile: 1 });
  const springY = 1.95, rise = 1.65;

  /* ---- shell: a ring of wall, a dome, a doorway to the east ---- */
  const circ = new T.Mesh(new T.CircleGeometry(R + 0.6, 40), slate); circ.rotation.x = -Math.PI / 2; UG.scene.add(circ); circ.receiveShadow = true;
  const uvp = circ.geometry.attributes.uv, pp = circ.geometry.attributes.position; for (let i = 0; i < pp.count; i++) uvp.setXY(i, pp.getX(i) / 1.3, pp.getY(i) / 1.3);
  const N = 28, segW = 2 * (R + 0.25) * Math.sin(Math.PI / N) + 0.02;
  for (let i = 0; i < N; i++) { const a = (i / N) * Math.PI * 2; if (Math.abs(Math.atan2(Math.sin(a), Math.cos(a))) < 0.27) continue; const b = UG.box(segW, springY, 0.5, stone, Math.cos(a) * (R + 0.25), springY / 2, Math.sin(a) * (R + 0.25), { cast: false }); b.rotation.y = -a + Math.PI / 2 + Math.PI; b.rotation.y = Math.PI / 2 - a; }
  UG.box(0.5, 0.3, 1.5, stone, R + 0.25, springY - 0.15, 0, { cast: false });   // lintel over the door
  const dome = new T.Mesh(new T.SphereGeometry(R + 0.03, 40, 18, 0, Math.PI * 2, 0, Math.PI / 2), stone); dome.scale.set(1, rise / R, 1); dome.position.y = springY; dome.material.side = T.DoubleSide; dome.geometry.rotateX(Math.PI); dome.geometry.rotateX(Math.PI);
  const dp = dome.geometry.attributes.position, du = dome.geometry.attributes.uv; for (let i = 0; i < dp.count; i++) du.setXY(i, Math.atan2(dp.getX(i), dp.getZ(i)) * 1.2, dp.getY(i) * 0.9); UG.scene.add(dome); dome.receiveShadow = true;
  UG.walkCircle(0, 0, R - 0.05); UG.walkRect(R - 0.4, -0.7, R + 2.2, 0.7);
  // a short stone passage east, back toward the archive
  UG.boxAt(R, 0, -0.78, R + 2.4, springY, -0.7, stone, { cast: false }); UG.boxAt(R, 0, 0.7, R + 2.4, springY, 0.78, stone, { cast: false }); UG.boxAt(R, springY, -0.78, R + 2.4, springY + 0.1, 0.78, stone, { cast: false });
  UG.floorPlane(2.4, 1.5, slate, R + 1.2, 0, 0); UG.boxAt(R + 2.4, 0, -0.78, R + 2.5, springY, 0.78, stone, { cast: false });
  UG.act({ id: 'to-archive', pos: [R + 2.0, 1.2, 0], label: 'Go back up the passage to the archive', reach: 2.2, cone: 0.3, fn: () => UG.leaveTo('../dungeon-archive/index.html?from=catacomb', 'The passage back is full of fallen scrolls. (It is not. You just are not ready to leave.)') });
  // a sconce with a candle by the door: take it
  const sg = UG.group(R + 0.45, 1.3, -0.72); UG.box(0.06, 0.16, 0.06, iron, 0, 0, 0, { parent: sg, cast: false }); UG.cyl(0.045, 0.04, 0.02, 10, iron, 0, 0.0, 0.08, { parent: sg, cast: false });
  const doorCandle = UG.candle(0, 0.01, 0.08, { parent: sg, h: 0.09, intensity: 1.0, on: true }); doorCandle.set(true, true);
  UG.act({ id: 'sc-take', obj: sg, label: () => UG.held.has ? (doorCandle.on ? 'Snuff the candle' : 'Light it again') : 'Take the little candle from its sconce', reach: 2.2, cone: 0.5, fn: () => { if (!UG.held.has) { doorCandle.set(false, true); UG.giveCandle(); UG.note('A candle in a brass dish, warm in your hand. <small>C puts it out or relights it</small>', 5200); } else if (doorCandle.on) doorCandle.set(false); else if (UG.held.on) doorCandle.set(true); } });

  /* ---- carved runes round the wall: only a faint trace, brighter in candlelight, blazing when the room wakes ---- */
  const runeC = UG.runeSheet(1024, 256, 14, 3, 21), runeTex = UG.canvasTex(runeC);
  runeTex.wrapS = T.RepeatWrapping; runeTex.repeat.set(1, 1);
  const ringGeo = new T.CylinderGeometry(R - 0.01, R - 0.01, 1.7, 40, 1, true, Math.PI * 0.18, Math.PI * 2 - Math.PI * 0.36);
  const runeMat = new T.MeshBasicMaterial({ map: runeTex, color: 0x7ab4ff, transparent: true, opacity: 0.1, blending: T.AdditiveBlending, depthWrite: false, side: T.BackSide });
  const runeRing = new T.Mesh(ringGeo, runeMat); runeRing.position.y = 1.0; UG.scene.add(runeRing);
  const wake = { k: 0, on: false };
  UG.tick(dt => { let want = wake.on ? 1 : 0; if (!wake.on && UG.held.on) want = 0.18; wake.k += (want - wake.k) * Math.min(1, dt * 1.4); runeMat.opacity = 0.08 + wake.k * 0.9 + (wake.on ? Math.sin(UG.S.time * 1.7) * 0.06 : 0); });
  const runeSrc = UG.source({ p: new T.Vector3(0, 1.4, 0), color: 0x6a9cff, intensity: 0, dist: 5, on: false });

  /* ---- book alcoves round the wall ---- */
  const spineCols = [0x3a2418, 0x28302a, 0x4a2a20, 0x2a2a38, 0x503a1c, 0x1c2a3a].map(c => new T.Color(c).convertSRGBToLinear());
  const bgeo = new T.BoxGeometry(0.05, 0.28, 0.2), alcAngles = [];
  for (let i = 0; i < 8; i++) alcAngles.push(150 + i * 29);
  alcAngles.forEach((deg, ai) => { const a = deg * Math.PI / 180, g = UG.group(Math.cos(a) * (R - 0.08), 0, Math.sin(a) * (R - 0.08)); g.rotation.y = Math.PI / 2 - a + Math.PI;
    UG.box(0.64, 1.7, 0.04, UG.flat(0x0e0c0a, 1), 0, 0.88, -0.03, { parent: g, cast: false });   // the dark back of the recess
    for (let s = 0; s < 4; s++) UG.box(0.6, 0.03, 0.3, oak, 0, 0.3 + s * 0.4, 0.04, { parent: g, cast: false });
    const im = new T.InstancedMesh(bgeo, new T.MeshStandardMaterial({ color: 0xffffff, roughness: 0.8 }), 4 * 9), m = new T.Matrix4(), c = new T.Color(); let n = 0;
    for (let s = 0; s < 4; s++) for (let j = 0; j < 9; j++) { if (Math.random() < 0.15) continue; m.makeRotationZ((Math.random() - 0.5) * (j === 8 ? 0.3 : 0.05)); m.setPosition(-0.25 + j * 0.062, 0.3 + s * 0.4 + 0.15, 0.1); im.setMatrixAt(n, m); im.setColorAt(n++, c.copy(spineCols[(Math.random() * 6) | 0]).multiplyScalar(0.8 + Math.random() * 0.8)); }
    im.count = n; g.add(im); UG.scene.add(g);
    const arch = new T.Mesh(new T.TorusGeometry(0.34, 0.05, 6, 12, Math.PI), stone); arch.position.set(0, 1.75, 0.13); g.add(arch); });

  /* ---- the stone table, the one founder's chair that remains, the candelabra ---- */
  const tab = UG.box(1.4, 0.12, 0.9, stone, 0, 0.8, 0), tleg1 = UG.box(0.14, 0.76, 0.8, stone, -0.52, 0.38, 0), tleg2 = UG.box(0.14, 0.76, 0.8, stone, 0.52, 0.38, 0); UG.colliderRound(0, 0, 0.78); UG.collider(-0.72, -0.48, 0.72, 0.48);
  const chair = UG.group(-1.05, 0, 0); UG.box(0.5, 0.08, 0.5, stone, 0, 0.5, 0, { parent: chair }); UG.box(0.5, 0.3, 0.5, stone, 0, 0.3, 0, { parent: chair }); UG.box(0.08, 0.7, 0.5, stone, -0.25, 0.9, 0, { parent: chair }); chair.rotation.y = 0;
  UG.collider(-1.35, -0.3, -0.75, 0.3);
  // candelabra: five arms, each candle lit separately with the candle you carry
  const cand = UG.group(0.0, 0.86, -0.05), cands = []; UG.cyl(0.07, 0.09, 0.04, 12, iron, 0, 0.02, 0, { parent: cand, cast: false }); UG.cyl(0.02, 0.02, 0.4, 8, iron, 0, 0.22, 0, { parent: cand, cast: false });
  for (let i = 0; i < 5; i++) { const a = (i / 5) * Math.PI * 2, x = Math.cos(a) * 0.17, z = Math.sin(a) * 0.17; UG.cyl(0.006, 0.006, 0.2, 4, iron, x / 2, 0.36, z / 2, { parent: cand, cast: false, rz: Math.cos(a) * 1.0, rx: -Math.sin(a) * 1.0 }); UG.cyl(0.03, 0.025, 0.016, 8, iron, x, 0.4, z, { parent: cand, cast: false }); const c = UG.candle(x, 0.41, z, { parent: cand, h: 0.12, intensity: 1.0, on: false }); cands.push(c);
    UG.act({ id: 'cc' + i, obj: c.group, dy: 0.1, label: () => c.on ? 'Snuff the candle' : (UG.held.on ? 'Light it from yours' : 'Candle (no flame to light it with)'), reach: 2.0, weight: 1.3, fn: () => { if (c.on) c.set(false); else if (UG.held.on) c.set(true); else UG.note('You need a flame to light it.', 2800); } }); }
  // things on the table: joint journal, garnet inkwell, quills
  const jr = UG.box(0.3, 0.05, 0.22, UG.mat('leather', { color: 0x5a2a1e }), -0.38, 0.885, 0.12, { ry: 0.3, cast: false });
  UG.act({ id: 'journal', pos: [-0.38, 0.95, 0.12], label: 'Open the founders\' joint journal', reach: 2.0, fn: () => { UG.found('journal', 'Three people wrote in this one book, in three hands, taking turns, for forty years.'); UG.page('<p class="date">The Founders\' Journal, three hands, in turns</p><p><b>Ash:</b> Third week of the roof. It has stopped raining on us at last. I wish it had not. I had got used to the sound.</p><p><b>Maren:</b> Then we shall teach the castle to keep the sound for us. Wrenhaven shall have rain whenever someone needs it.</p><p><b>Wick:</b> Meanwhile I have carved the room beneath, where we shall be cleverest. No rain can reach it. We will make our noise in the quiet.</p><p><b>Ash:</b> If a stranger finds the tablets and wants to mend what has fallen, the old word for that is the one a carpenter whispers to a cracked beam. I shall not write it twice. A good secret should be said, not read.</p><p class="date">In the margin, in all three hands: <i>Renovare, but gently.</i></p>'); } });
  const garnet = new T.Mesh(new T.IcosahedronGeometry(0.06, 1), new T.MeshStandardMaterial({ color: 0x8a0a1c, roughness: 0.12, metalness: 0.2, emissive: 0x3a0510, emissiveIntensity: 0.5, transparent: true, opacity: 0.92 })); garnet.scale.set(1.1, 0.9, 1.1); garnet.position.set(0.35, 0.92, 0.15); garnet.castShadow = true; UG.scene.add(garnet);
  UG.act({ id: 'garnet', obj: garnet, label: 'Look at the garnet inkwell', reach: 2.0, fn: () => { UG.found('garnet', 'A single piece of garnet, hollowed into an inkwell. The ink inside is, apparently, still wet.'); UG.page('<p class="date">An inkwell cut from one garnet</p><p>It is the colour of the inside of a cherry, and when a candle is near, a small warm star lives at its heart. There are three nicks on the rim, one for each founder. The ink inside is red-black and has not dried in four hundred years.</p>'); } });
  UG.cyl(0.004, 0.004, 0.28, 4, UG.flat(0xe0d8c0, .8), 0.45, 0.862, 0.1, { rz: Math.PI / 2, ry: 0.7, cast: false }); UG.cyl(0.004, 0.004, 0.26, 4, UG.flat(0xc8c0a8, .8), 0.5, 0.862, 0.2, { rz: Math.PI / 2, ry: -0.2, cast: false });
  // two pale marks on the floor where the other two chairs stood
  [[-0.2, 1.2], [0.9, 1.05]].forEach((p, i) => { const m = new T.Mesh(new T.CircleGeometry(0.28, 20), new T.MeshBasicMaterial({ color: 0x8a8a90, transparent: true, opacity: 0.18, depthWrite: false })); m.rotation.x = -Math.PI / 2; m.position.set(p[0], 0.012, p[1]); UG.scene.add(m);
    UG.act({ id: 'mark' + i, pos: [p[0], 0.1, p[1]], label: 'Look at the pale mark on the floor', reach: 1.8, cone: 0.3, fn: () => UG.note(i ? '<i>A newer, fainter mark. The stone here is slightly warm.</i>' : '<i>A pale circle, worn smooth, where a chair stood for forty years.</i>', 4200) }); });

  /* ---- the wall of rune tablets: speak the old word and they slide out ---- */
  const tabletG = UG.group(0, 0, 0), tablets = [], tabAng = 188;
  for (let i = 0; i < 5; i++) { const a = (tabAng + (i - 2) * 9) * Math.PI / 180, g = UG.group(Math.cos(a) * (R - 0.06), 0.65 + 0.0, Math.sin(a) * (R - 0.06), tabletG); g.rotation.y = Math.PI / 2 - a + Math.PI;
    const slab = UG.box(0.38, 0.55, 0.12, stone, 0, 0.0, 0, { parent: g, cast: false }); const tc = UG.runeSheet(128, 128, 3, 3, 30 + i); const tm = new T.Mesh(new T.PlaneGeometry(0.34, 0.5), new T.MeshBasicMaterial({ map: UG.canvasTex(tc), color: 0x8ec0ff, transparent: true, opacity: 0.25, blending: T.AdditiveBlending, depthWrite: false })); tm.position.z = 0.062; g.add(tm); tablets.push({ g, tm, base: g.position.clone(), ang: a }); }
  UG.box(1.9, 1.5, 0.25, UG.flat(0x0a0a0c, 1), Math.cos(tabAng * Math.PI / 180) * (R + 0.0), 0.8, Math.sin(tabAng * Math.PI / 180) * (R + 0.0), { cast: false, ry: Math.PI / 2 - tabAng * Math.PI / 180 + Math.PI });
  let tabState = 'asleep', tries = 0;
  const tabAct = UG.act({ id: 'tablets', pos: [Math.cos(tabAng * Math.PI / 180) * (R - 0.4), 1.0, Math.sin(tabAng * Math.PI / 180) * (R - 0.4)], label: () => tabState === 'asleep' ? 'Speak to the rune tablets' : 'Read a rune tablet', reach: 2.3, cone: 0.6, fn: () => {
    if (tabState === 'awake') { UG.page('<p class="date">The rune tablets, drawn out like drawers, still faintly humming</p><ul><li><b>Renovare.</b> To mend what time has worn: a cracked cup, a faded page, a room that has fallen asleep. Say it with a hand flat on the thing, and mean it kindly.</li><li><b>Lux, follow.</b> Wake a small light to walk beside you in the dark.</li><li><b>Pluvia, come.</b> Call a gentle rain. (Rooms below ground must ask very politely.)</li></ul><p class="date">Below, in all three hands: "Use gently. They are old, and so are we."</p>'); return; }
    UG.page('<p class="date">Five slabs of black stone in the wall, carved with runes like small hands. A breath of old magic, waiting for the right word.</p><p>What do you say to them?</p>', { input: { placeholder: 'say a word…', label: 'Whisper it', fn: v => {
      const w = v.toLowerCase().replace(/[^a-z]/g, ''); if (w === 'renovare') { awake(); return true; }
      tries++; UG.synth.chime([220, 261], 0.05, 1.5); UG.note(w === 'lux' || w === 'aperi' ? '<i>The runes brighten for a moment, politely, and fade. Not that one.</i>' : '<i>The nearest rune flickers, as if it did not catch that.</i>' + (tries >= 2 ? '<small>The journal on the table mentioned a word for mending.</small>' : ''), 5200); return true; } } }); } });
  function awake() {
    tabState = 'awake'; wake.on = true; runeSrc.on = true; runeSrc.kt = 1; runeSrc.intensity = 1.2; UG.synth.chime([392, 494, 587, 784], 0.1, 4);
    tablets.forEach((t, i) => setTimeout(() => { UG.synth.scrape(1.0, 90, 160, 0.3); const z0 = t.g.position.clone(); const dir = new T.Vector3(-Math.cos(t.ang), 0, -Math.sin(t.ang)); UG.anim(1.4, 'io2', k => { t.g.position.copy(z0).addScaledVector(dir, k * 0.4); t.tm.material.opacity = 0.25 + k * 0.7; }); }, 500 + i * 380));
    setTimeout(() => { UG.found('tablets', 'Every rune in the room wakes at once, soft and blue. The five slabs slide out of the wall like drawers, each one covered in small, careful writing.'); riseChair(); }, 2600);
  }
  // the second founder's chair rises from the floor
  const chair2 = UG.group(0.0, -0.62, 1.3); UG.box(0.5, 0.08, 0.5, stone, 0, 0.5, 0, { parent: chair2 }); UG.box(0.5, 0.3, 0.5, stone, 0, 0.3, 0, { parent: chair2 }); UG.box(0.08, 0.7, 0.5, stone, 0.25, 0.9, 0, { parent: chair2 }); chair2.rotation.y = Math.PI; chair2.position.set(0.9, -1.2, 1.05); chair2.visible = false;
  function riseChair() { chair2.visible = true; UG.synth.scrape(2.4, 60, 110, 0.3); UG.anim(3.2, 'io2', t => { chair2.position.y = -1.2 + t * 1.2; }, () => { UG.found('chair', 'With a long grinding sigh, a second stone chair rises out of the floor, beside the table. Somebody has been saving it.'); UG.colliderRound(0.9, 1.05, 0.34); UG.act({ id: 'chair2', obj: chair2, dy: 0.7, label: 'Sit in the second founder\'s chair', reach: 2.2, fn: () => { UG.sit(0.9, 1.05, 1.15, Math.PI + 0.1, -0.15); UG.note('Cool stone, worn smooth by someone else\'s years. From here, the room feels like it was built for two.', 5200); } }); }); }

  /* ---- the riddle on the wall opposite the door, and a small cache behind it ---- */
  const rAng = Math.PI * 0.0 + Math.PI, rx = -(R - 0.04), cacheG = UG.group(-R + 0.02, 0.5, 0.55), cacheDoor = UG.box(0.04, 0.3, 0.35, stone, 0, 0, 0, { parent: cacheG });
  const rt = UG.canvas(512, 256), rtx = rt.getContext('2d'); rtx.fillStyle = '#3a3a40'; rtx.fillRect(0, 0, 512, 256); for (let i = 0; i < 400; i++) { rtx.fillStyle = `rgba(0,0,0,${Math.random() * 0.12})`; rtx.fillRect(Math.random() * 512, Math.random() * 256, 6, 3); } rtx.fillStyle = '#16161a'; rtx.font = '30px "Fell","Palatino Linotype",Georgia,serif'; rtx.textAlign = 'center';
  ['I am heard on every roof,', 'and in every window;', 'I have kept three founders company', 'and never been invited in.', 'Say what I am.'].forEach((l, i) => rtx.fillText(l, 256, 50 + i * 44));
  const rm = new T.Mesh(new T.PlaneGeometry(1.1, 0.55), new T.MeshStandardMaterial({ map: UG.canvasTex(rt), roughness: 0.95, normalScale: new T.Vector2(1, 1) })); rm.position.set(-(R - 0.05), 1.2, -0.0); rm.rotation.y = Math.PI / 2; UG.scene.add(rm);
  let riddleDone = false;
  UG.act({ id: 'riddle', pos: [-(R - 0.5), 1.2, 0], label: 'Read the carved riddle', reach: 2.2, cone: 0.7, show: () => !riddleDone, fn: () => {
    UG.page('<p class="date">Carved into the stone, in letters a hand deep</p><p><i>I am heard on every roof,<br>and in every window;<br>I have kept three founders company<br>and never been invited in.</i></p><p><b>Say what I am.</b></p>', { input: { placeholder: 'the answer…', label: 'Answer', fn: v => {
      const w = v.toLowerCase().replace(/[^a-z ]/g, '').replace(/^(the|a) /, ''); if (w === 'rain' || w === 'rainfall' || w === 'the rain') { riddleDone = true; cacheOpen(); return true; }
      UG.synth.chime([196, 233], 0.05, 1.5); UG.note('<i>The stone stays shut, politely.</i>', 3200); return true; } } }); } });
  function cacheOpen() { UG.synth.scrape(1.8, 70, 120, 0.35); UG.found('riddle', 'A small square of the wall slides inward. Behind it, a hollow, and a folded letter with three wax seals.'); UG.anim(1.8, 'io2', t => { cacheDoor.position.x = t * 0.28; });
    UG.act({ id: 'letter', pos: [-(R - 0.3), 0.6, 0.55], label: 'Take out the founders\' last letter', reach: 1.9, fn: () => { UG.found('letter', 'The last letter the founders wrote together, left for whoever needed it.'); UG.page('<p class="date">A letter, three seals, the last page of the last book</p><p>To whoever is reading this in the dark: well done.</p><p>We built this castle for people who needed somewhere to rest, and we hid our best room under the oldest one because we thought the quiet should have to be earned a little. If you have found it, you have already been kind to a stranger, or curious about a riddle, or patient with a stuck door. All three are good enough for us.</p><p>The rain is yours. The books are yours. Mend whatever you can. Leave the rest warmer than you found it.</p><p>— A., M. and W.<br><i>P.S. There was never a ghost down here. If you meet one upstairs, be kind. She is lonelier than she lets on.</i></p>'); } }); }

  /* ---- the carved wren, the castle map in relief, and a few extra histories ---- */
  const wren = UG.group(R - 0.06, 1.75, 0.0); wren.rotation.y = -Math.PI / 2;
  UG.sphere(0.07, stone, 0, 0, 0, { parent: wren, sy: 0.8 }); UG.sphere(0.045, stone, 0.06, 0.04, 0, { parent: wren }); UG.cyl(0.0, 0.012, 0.05, 6, stone, 0.1, 0.04, 0, { parent: wren, rz: -Math.PI / 2 + 0.2 }); UG.cyl(0.0, 0.03, 0.12, 6, stone, -0.1, 0.05, 0, { parent: wren, rz: Math.PI / 2 - 0.6 });
  UG.act({ id: 'wren', obj: wren, label: 'Look at the carved wren', reach: 2.8, cone: 0.85, fn: () => { UG.found('wren', 'A tiny wren, carved above the door, tail up. Somebody has rubbed its head smooth with their thumb over four hundred years.'); UG.note('Its head is worn smooth. You rub it, very lightly, for luck.', 4800); } });
  const mapG = UG.group(0, 1.2, -(R - 0.05)); mapG.rotation.y = 0; UG.box(1.0, 0.7, 0.05, stone, 0, 0, 0, { parent: mapG, cast: false });
  [[-0.2, 0.0, 0.5, 0.2], [0.1, -0.1, 0.3, 0.4], [0.3, 0.1, 0.25, 0.15]].forEach(b => UG.box(b[2], b[3] * 0.4, 0.04, stone, b[0], b[1], 0.04, { parent: mapG, cast: false }));
  UG.act({ id: 'castle-relief', pos: [0, 1.2, -(R - 0.5)], label: 'Look at the carved map', reach: 2.2, cone: 0.7, fn: () => { UG.found('map', 'The castle as it was first built: a long low hall, two towers, a courtyard, and a dotted line leading to a room that is drawn as a small round dome. This one.'); UG.page('<p class="date">A carved map, hand-high, in the black stone</p><p>It shows the castle as it was first built: much smaller, with one tower where there are now two. A single dotted line runs down from the long hall, through the cellars, to a small round dome, drawn with great care. Beside it someone has carved a single word: <i>here</i>.</p>'); } });

  UG.dust(-2.0, 0.3, -2.0, 2.0, 2.8, 2.0, 80, { size: 0.025, opacity: 0.3, color: 0xcfe0ff });
  UG.moth(1.0, 1.7, -0.3, 0.2);
}
})();
