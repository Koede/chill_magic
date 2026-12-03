/* The Lantern Nook (design bible 5.17): a tiny golden hideaway for two, behind a library bookcase on the second balcony.
 * 3 x 2.5 m, low curved ceiling, dozens of hanging lanterns, a round window onto the library atrium.
 * Plan coordinates: x east 0..3, z south 0..2.5. The bookcase door is in the south wall. */
(function () {
const T = UG.T;
UG.boot({
  id: 'lantern-nook', title: 'The Lantern Nook', where: 'Lantern Nook, behind the library',
  intro: 'Behind the bookcase there is a room the size of a large cupboard, and every inch of its ceiling is lanterns. A cushioned bench, a shelf of favourite books, a tea tray that is somehow always warm, and a small round window that looks out onto the library but cannot be seen from it.',
  aria: 'A tiny golden room full of hanging lanterns',
  start: { x: 1.35, z: 1.92, yaw: 0.0, pitch: 0.02 }, eye: 1.5, room: 'cellar', rain: 'drizzle', exposure: 1.0, lights: 6, shadows: 1, speed: 0.7,
  fog: { color: 0x120c06, density: 0.05 }, hemiSky: 0x7a5a30, hemiGround: 0x24180c, hemi: 0.4, envColor: 0x24180c, envWall: 0x5a4020, envLights: [[1.5, 1.4, 1.2], [0.5, 1.6, 1], [2.5, 1.6, 1]],
  built: ['lantern-nook'], stepRate: 0.9, stepVol: 0.25,
  build,
  onAudio: amb => { amb.setRoom({ roof: 'none', windows: 0.25, fire: 'none', walls: 'thick', sea: 0 }); },
  onStart: () => { UG.note('Warm. Quiet. The rain is only a hush, far off beyond the little round window.', 5600); }
});

function build(UG) {
  const J = UG.journalDefs; J.lid = 'Initials carved inside the bench lid, a pair for every lantern'; J.key = 'A small brass key hidden behind the books (for the restricted section)'; J.poem = 'A half-finished poem on the bench'; J.waiting = 'The lantern that waits for two'; J.ribbon = 'A blue hair ribbon on a lantern cord'; J.flower = 'A pressed flower in a favourite book'; J.notebook = 'An ink-stained notebook'; J.tea = 'The tea tray, always warm';
  const P = UG.P;
  const panel = UG.mat('panel', { color: 0xb8956a, tile: 1.0 }), floor = UG.mat('floor', { color: 0xa88868 }), cedar = UG.mat('cedar', { color: 0xc8a078 }), brass = UG.mat('brass', { tile: 1 }), oak = UG.mat('oak', { color: 0x9a7e5a });
  const velvet = UG.mat('moss', { color: 0xa8b890, tile: 0.5 }), quilt = UG.mat('quilt', { color: 0xd8c4a0 }), fleece = UG.mat('fleece', { color: 0xe0d0b0 }), boucle = UG.mat('boucle', { color: 0xcdb090 });
  const springY = 1.7, rise = 0.5, W = 3, D = 2.5, TH = 0.25;

  /* ---- shell: panelled walls, a low barrel ceiling of cedar ---- */
  UG.floorPlane(W + 0.4, D + 0.4, floor, W / 2, 0, D / 2);
  UG.vault('x', 0, W, 0, D, springY, rise, cedar, 24); UG.tympanum('x', 0, 0, D, springY, rise, TH, panel, -1); UG.tympanum('x', W, 0, D, springY, rise, TH, panel, 1);
  UG.wallRun('x', 0, -TH, W + TH, TH, springY, [], panel, -1);
  UG.wallRun('x', D, -TH, W + TH, TH, springY, [{ a: 0.9, b: 1.8, top: 1.95 }], panel, 1);
  UG.wallRun('z', 0, 0, D, TH, springY, [], panel, -1);
  UG.wallRun('z', W, 0, D, TH, springY, [{ a: 0.95, b: 1.55, top: 1.7, sill: 1.1 }], panel, 1);   // the round window, cut square, filled by a brass ring
  UG.walkRect(0.35, 0.3, W - 0.25, D - 0.3);
  // ceiling beams
  for (const x of [0.5, 1.5, 2.5]) UG.box(0.08, 0.08, D, UG.mat('dark', { color: 0x8a7050 }), x, springY + rise * 0.96, D / 2, { cast: false });

  /* ---- the bench along the north wall, piled with pillows ---- */
  const benchBody = UG.box(2.95, 0.4, 0.62, oak, 1.5, 0.2, 0.34), lidG = UG.group(0.02, 0.4, 0.03); const lid = UG.box(2.9, 0.08, 0.6, oak, 1.45, 0.04, 0.3, { parent: lidG });
  const cush = UG.box(2.85, 0.14, 0.58, quilt, 1.45, 0.15, 0.3, { parent: lidG, cast: false });
  UG.collider(0.05, 0.0, 2.95, 0.72);
  const pill = [], pc = [[0.4, 0xb89a6a], [0.8, 0x9a2a2a], [1.25, 0xd8c8a8], [1.85, 0x5a7a58], [2.3, 0xd8b050], [2.65, 0x7a3a58]];
  pc.forEach(([x, c], i) => { const g = UG.group(x, 0.62, 0.3), p = UG.sphere(0.2, UG.flat(c, 0.95, 0, {}), 0, 0, 0, { parent: g, sy: 0.55 }); p.scale.set(1, 0.55, 0.9); p.rotation.set(0, (i - 2) * 0.3, 0.2 - i * 0.07); pill.push(g);
    UG.act({ id: 'pillow' + i, obj: g, label: 'Plump the pillow', reach: 1.8, weight: 0.8, fn: () => { UG.sfx('foley/cloth_pillow_' + (1 + (i % 2)), { volume: .6 }); UG.anim(0.5, 'out', t => { p.scale.set(1 + Math.sin(t * 3.14) * 0.2, 0.55 - Math.sin(t * 3.14) * 0.2, 0.9); }); } }); });
  // sitting: you can sit in the middle of the bench
  let sat = 0, waitingLit = false;
  UG.act({ id: 'sit', pos: [1.5, 0.6, 0.7], label: () => UG.sitting ? 'Stand up (or walk)' : 'Sit on the bench', reach: 2.0, cone: 0.4, weight: 0.9, fn: () => { if (UG.sitting) UG.stand(); else { UG.sit(1.5, 0.82, 1.05, 0, 0.02); sat = 0; UG.note('The cushions take you in. The lanterns turn slowly. It is very easy to stay.', 5200); } } });
  // bench lid: lift to see carved initials
  let lidOpen = false;
  UG.act({ id: 'bench-lid', pos: [0.5, 0.5, 0.7], label: () => lidOpen ? 'Close the bench lid' : 'Lift the bench lid', reach: 1.9, cone: 0.5, fn: () => { lidOpen = !lidOpen; UG.sfx('foley/wardrobe_door', { volume: 0.4, rate: 1.3 }); UG.anim(0.9, 'io2', t => { lidG.rotation.x = -(lidOpen ? t : 1 - t) * 1.35; }, () => { if (lidOpen) { UG.found('lid', 'Inside the lid, tiny carved lanterns, and under each one a pair of initials. As many pairs as there are lanterns overhead.'); UG.page('<p class="date">Carved inside the lid of the bench, each pair under a tiny carved lantern</p><ul><li>A.W. for I.W., the first lantern</li><li>R. and S., the winter of 211</li><li>Tobias and Marigold, in the rain</li><li>H.L. + P.L., we came back</li><li>a quiet pair, only "M &amp; me"</li><li>…and a space, clean and smooth, as if it were being kept for someone.</li></ul><p class="date">The bench was built by the founder-carpenter for his wife. The lid has been oiled, year on year, by someone who loves it.</p>'); } }); } });

  /* ---- the round window onto the library atrium ---- */
  const wc = UG.canvas(256, 256), wx = wc.getContext('2d'), winTex = UG.canvasTex(wc);
  function paintWindow(t) { const g = wx.createLinearGradient(0, 0, 0, 256); g.addColorStop(0, '#1a1410'); g.addColorStop(1, '#2a1e14'); wx.fillStyle = g; wx.fillRect(0, 0, 256, 256);
    for (let i = 0; i < 5; i++) { wx.fillStyle = '#0c0806'; wx.fillRect(i * 52 + 4, 30, 44, 200); for (let j = 0; j < 5; j++) { wx.fillStyle = ['#4a2a1c', '#2a3a30', '#3a2a40', '#503a1c'][(i + j) % 4]; wx.fillRect(i * 52 + 8, 36 + j * 38, 36, 30); } }
    const fl = 0.5 + 0.5 * Math.sin(t * 1.3) * Math.sin(t * 0.7); const rg = wx.createRadialGradient(60, 200, 4, 60, 200, 150); rg.addColorStop(0, `rgba(255,170,70,${0.55 + fl * 0.2})`); rg.addColorStop(1, 'rgba(255,170,70,0)'); wx.fillStyle = rg; wx.fillRect(0, 0, 256, 256);
    [[200, 60], [30, 70], [230, 190]].forEach(p => { const lg = wx.createRadialGradient(p[0], p[1], 0, p[0], p[1], 28); lg.addColorStop(0, 'rgba(255,220,150,.9)'); lg.addColorStop(1, 'rgba(255,200,100,0)'); wx.fillStyle = lg; wx.fillRect(p[0] - 30, p[1] - 30, 60, 60); });
    wx.fillStyle = 'rgba(160,190,220,.12)'; for (let i = 0; i < 18; i++) wx.fillRect((i * 37 + t * 40) % 256, (i * 71 + t * 90) % 256, 1, 14); winTex.needsUpdate = true; }
  paintWindow(0); let wt = 0; UG.tick((dt, t) => { wt -= dt; if (wt < 0) { wt = 0.5; paintWindow(t); } });
  const disc = new T.Mesh(new T.CircleGeometry(0.31, 28), new T.MeshBasicMaterial({ map: winTex })); disc.rotation.y = -Math.PI / 2; disc.position.set(W + 0.01, 1.4, 1.25); UG.scene.add(disc);
  const ring = new T.Mesh(new T.TorusGeometry(0.33, 0.035, 8, 28), brass); ring.rotation.y = Math.PI / 2; ring.position.set(W - 0.12, 1.4, 1.25); UG.scene.add(ring); UG.box(0.18, 0.8, 0.8, panel, W - 0.07, 1.4, 1.25, { cast: false }); // reveal around the ring
  const wcut = new T.Mesh(new T.CircleGeometry(0.31, 28), new T.MeshBasicMaterial({ map: winTex })); wcut.rotation.y = -Math.PI / 2; wcut.position.set(W - 0.0, 1.4, 1.25); UG.scene.add(wcut);
  UG.act({ id: 'window', pos: [W - 0.2, 1.4, 1.25], label: 'Look through the round window', reach: 2.2, cone: 0.7, fn: () => { UG.found('window', 'The round window shows the library: the fire, the tall windows, the shelves going up. Nobody down there can tell it is a window at all.'); UG.note('You can see the library fire from here, and nobody in the library can see you.', 5200); } });
  J.window = 'The round window, which shows the library but cannot be seen from it';

  /* ---- shelf of favourite books; one hides a key; one holds a pressed flower ---- */
  UG.boxAt(0.0, 0.0, 0.8, 0.3, 1.9, 2.3, oak, { cast: false }); for (let s = 0; s < 5; s++) UG.boxAt(0.0, 0.25 + s * 0.35, 0.8, 0.3, 0.28 + s * 0.35, 2.3, panel, { cast: false });
  const bg = new T.BoxGeometry(0.2, 0.28, 0.045), bim = new T.InstancedMesh(bg, new T.MeshStandardMaterial({ color: 0xffffff, roughness: 0.8 }), 5 * 22), mm = new T.Matrix4(), cc = new T.Color(); let bn = 0;
  const bcols = [0x7a2a2a, 0x2a4a3a, 0x4a3a6a, 0x8a6a2a, 0x3a3a3a, 0x6a3a1a].map(c => new T.Color(c).convertSRGBToLinear());
  for (let s = 0; s < 5; s++) for (let j = 0; j < 22; j++) { if (s === 2 && j >= 8 && j <= 10) continue; if (Math.random() < 0.1) continue; mm.makeRotationY(-Math.PI / 2); mm.setPosition(0.13, 0.28 + s * 0.35 + 0.14, 0.86 + j * 0.065); bim.setMatrixAt(bn, mm); bim.setColorAt(bn++, cc.copy(bcols[(Math.random() * 6) | 0]).multiplyScalar(0.8 + Math.random() * 0.6)); }
  bim.count = bn; UG.scene.add(bim);
  function special(id, y, z, color, label, onUse) { const m = UG.box(0.2, 0.3, 0.05, UG.flat(color, 0.7), 0.15, y, z, { ry: 0, cast: false }); m.rotation.y = -Math.PI / 2; UG.act({ id, obj: m, label, reach: 1.9, fn: () => onUse(m) }); return m; }
  special('book-almanac', 0.28 + 2 * 0.35 + 0.15, 1.34, 0x5a2a1a, 'Pull the almanac that sticks out', m => { if (m.userData.out) return; m.userData.out = true; UG.sfx('paper/paper_handle', { volume: .6 }); UG.anim(0.5, 'out', t => { m.position.x = 0.15 + t * 0.07; m.rotation.z = t * 0.5; }, () => { UG.found('key', 'Behind the almanac, in the dark of the shelf, a small brass key on a faded ribbon.'); UG.page('<p class="date">The Almanac of Small Storms, a book with something behind it</p><p>A brass key, no longer than your finger, tied to a ribbon that was blue once. It has a tag in tiny script: <i>restricted section, east wall</i>. Whoever hid it did not hide it very hard. They just wanted it to be found by someone curious.</p>', { buttons: [{ label: 'Take it', fn: () => { UG.note('The key goes into your pocket. It is warm.', 3600); } }] }); }); });
  special('book-flower', 0.28 + 1 * 0.35 + 0.15, 1.62, 0x2a4a3a, 'Open the well-thumbed green book', m => { UG.found('flower', 'Pressed between the pages, a violet, flat and dry and still a little blue.'); UG.page('<p class="date">Poems for a Wet Week, dog-eared at the same page</p><p>A pressed violet lies between the pages, still faintly blue. On the facing page, a verse is underlined twice: <i>\"What the rain gives, the lamp keeps.\"</i></p>'); });
  special('notebook', 0.28 + 3 * 0.35 + 0.15, 1.0, 0x1a1a24, 'Look at the ink-stained notebook', m => { UG.found('notebook', 'A notebook of tiny observations, every page smudged with ink.'); UG.page('<p class="date">A notebook, one corner stained dark</p><p><i>Things the nook is good for:</i><br>1. Not being found.<br>2. Being found, by the right person, exactly when you wanted to be.<br>3. Tea.<br>4. Listening to the library breathe.</p><p class="date">The last line is just the start of a word.</p>'); });

  /* ---- 28 lanterns hang from the ceiling at different heights ---- */
  const lanterns = [], ribbonOn = 11; let litCount = 0;
  const pts = []; for (let i = 0; i < 28; i++) pts.push([0.35 + Math.random() * (W - 0.7), 0.35 + Math.random() * (D - 0.7)]);
  // relax so they spread out a little
  for (let k = 0; k < 40; k++) for (let i = 0; i < 28; i++) for (let j = 0; j < 28; j++) { if (i === j) continue; const dx = pts[i][0] - pts[j][0], dz = pts[i][1] - pts[j][1], d = Math.hypot(dx, dz); if (d < 0.35 && d > 0.001) { pts[i][0] += dx / d * 0.01; pts[i][1] += dz / d * 0.01; } pts[i][0] = Math.min(W - 0.3, Math.max(0.3, pts[i][0])); pts[i][1] = Math.min(D - 0.3, Math.max(0.3, pts[i][1])); }
  pts.forEach((p, i) => { const crown = springY + rise * Math.sin(Math.PI * (p[1] / D)) - 0.04; const h = 1.62 + Math.random() * 0.35; const lit = i % 5 === 0 && i !== 24; const L = UG.lantern(p[0], Math.min(h, crown - 0.2), p[1], { lit, cord: Math.max(0.1, crown - Math.min(h, crown - 0.2) - 0.28), intensity: 0.8, dist: 5, s: 0.5 + Math.random() * 0.2, glow: 0xffb050 }); lanterns.push(L); if (lit) litCount++;
    const act = UG.act({ id: 'lantern' + i, obj: L.group, dy: 0.1, label: () => i === 24 ? (waitingLit ? 'A lantern, warm and golden' : 'This lantern will not light') : (L.on ? 'Snuff the lantern' : 'Light the lantern'), reach: 2.1, weight: 1.1, fn: () => {
      if (i === 24) { if (!waitingLit) { UG.note('The wick is dry and the glass is clean. It is waiting for something, perhaps for two people to be in the room at once.', 5600); } return; }
      L.set(!L.on); if (L.on) { litCount++; if (litCount % 8 === 0) UG.synth.chime([523, 659], 0.04, 2.5); } else litCount--; } });
    if (i === ribbonOn) { const rb = UG.box(0.02, 0.2, 0.01, UG.flat(0x3a6ad8, 0.6), p[0] + 0.05, Math.min(h, crown - 0.2) + 0.38, p[1], { cast: false }); rb.rotation.z = 0.2;
      UG.act({ id: 'ribbon', pos: [p[0] + 0.05, Math.min(h, crown - 0.2) + 0.38, p[1]], label: 'Look at the blue ribbon', reach: 2.2, cone: 0.992, weight: 2, fn: () => { UG.found('ribbon', 'A blue hair ribbon is tied round one lantern cord, knotted in a neat bow. Somebody was here before you, and wanted to come back.'); UG.note('A blue ribbon, neatly bowed. She has been here before. She never mentioned it.', 6000); } }); } });
  // the waiting lantern lights itself after you have sat a while (or when ?guest=1 says someone is with you)
  const guest = UG.q.get('guest') === '1';
  UG.tick(dt => { if (UG.sitting) { sat += dt; if ((sat > 22 || guest) && !waitingLit) { waitingLit = true; lanterns[24].set(true); UG.found('waiting', 'The lantern that would not light has caught by itself, gently. Perhaps, for a moment, it felt like there were two of you.'); UG.synth.chime([392, 494, 587, 740], 0.07, 4); UG.note('It lights as if someone has just sat down beside you. The cushion is warm. Perhaps next time, bring someone.', 8000); } } });
  const lanternSet = UG.cyl(0, 0, 0, 3, panel, 0, -5, 0, { cast: false });

  /* ---- fold-down table, tea tray that is always warm, a half-finished poem ---- */
  const tabG = UG.group(W - 0.04, 0.78, 0.9), tabTop = UG.box(0.55, 0.04, 0.8, oak, -0.28, 0, 0.0, { parent: tabG }); tabG.rotation.z = 1.5; // folded against the wall
  const tabSupport = UG.box(0.04, 0.78, 0.04, oak, -0.5, -0.39, 0.38, { parent: tabG, cast: false }); tabSupport.visible = false;
  let tabDown = false, tabCol = null;
  UG.act({ id: 'fold-table', pos: [W - 0.1, 0.85, 0.9], label: () => tabDown ? 'Fold the table back up' : 'Fold the little table down', reach: 2.0, cone: 0.4, fn: () => { tabDown = !tabDown; UG.sfx('foley/drawer_open', { volume: .5 }); const a0 = tabG.rotation.z, a1 = tabDown ? 0 : 1.5; UG.anim(0.8, 'io2', t => { tabG.rotation.z = a0 + (a1 - a0) * t; }, () => { tabSupport.visible = tabDown; if (tabDown && !tabCol) tabCol = UG.collider(W - 0.6, 0.6, W - 0.04, 1.4); else if (tabCol) { tabCol.on = tabDown; } }); } });
  const trayG = UG.group(1.45, 0.38, 1.35), tbl = UG.cyl(0.26, 0.26, 0.03, 20, oak, 0, 0, 0, { parent: trayG }); UG.cyl(0.04, 0.06, 0.36, 8, oak, 0, -0.19, 0, { parent: trayG }); const tray = UG.cyl(0.2, 0.2, 0.012, 20, brass, 0, 0.022, 0, { parent: trayG, cast: false });
  UG.colliderRound(1.45, 1.35, 0.32);
  const pot = UG.lathe([[0, 0], [.05, 0], [.075, .05], [.075, .1], [.05, .14], [.02, .15], [0, .15]], UG.flat(0xe8e0d0, 0.35), 0, 0.028, 0, { parent: trayG }); const cup = UG.lathe([[0, 0], [.025, 0], [.04, .04], [.045, .06], [.042, .062], [.036, .04], [0, .008]], UG.flat(0xe8e0d0, 0.35), 0.14, 0.028, 0.03, { parent: trayG });
  const steam = []; for (let i = 0; i < 6; i++) { const s = new T.Sprite(new T.SpriteMaterial({ map: UG.glowTex(), color: 0xffe8c8, transparent: true, opacity: 0.0, depthWrite: false })); s.scale.setScalar(0.1); UG.scene.add(s); steam.push(s); }
  UG.tick((dt, t) => steam.forEach((s, i) => { const k = ((t * 0.3 + i / 6) % 1); s.position.set(1.45 + 0.0 + Math.sin(t + i) * 0.015 + (i % 2 ? 0.14 : 0), 0.7 + k * 0.4, 1.35 + (i % 2 ? 0.03 : 0)); s.scale.setScalar(0.06 + k * 0.14); s.material.opacity = (1 - k) * 0.22; }));
  UG.act({ id: 'tea', pos: [1.45, 0.55, 1.35], label: 'Pour a cup of tea', reach: 1.9, fn: () => { UG.sfx('tea/tea_pour', { volume: .6 }); setTimeout(() => UG.sfx('tea/cup_clink_1', { volume: .5 }), 900); UG.found('tea', 'The tea is always warm, no matter how long the pot has sat. It tastes like honey, and like being told it is all right to stop for a bit.'); } });
  const poem = UG.box(0.2, 0.004, 0.28, new T.MeshStandardMaterial({ map: UG.textTex(['A lamp for every', 'window, a cup', 'for every guest…'], 256, 340, { bg: '#e6d8b8', color: '#2a1d14' }), roughness: 1 }), 0.95, 0.62, 0.3, { ry: 0.5, cast: false });
  UG.act({ id: 'poem', pos: [0.95, 0.68, 0.3], label: 'Read the half-finished poem', reach: 2.0, fn: () => { UG.found('poem', 'A poem in a looping hand, left unfinished on the cushion, with a sprig of lavender to mark the place.'); UG.page('<p class="date">On the bench, half finished, in a looping hand</p><p>A lamp for every window,<br>a cup for every guest,<br>and one small room at the heart of things<br>where two can come to rest.</p><p>The rain can have the rooftops,<br>the sea can have the</p><p class="date">and then nothing. A sprig of dried lavender marks the place.</p>'); } });
  // a rug of fleece
  UG.box(1.7, 0.02, 1.3, fleece, 1.4, 0.012, 1.45, { cast: false, receive: true });

  /* ---- the bookcase door ---- */
  const door = UG.box(0.9, 1.95, 0.08, UG.mat('dark', { color: 0x6a5038 }), 1.35, 0.975, D + 0.04, { cast: false });
  const shelfRow = []; for (let s = 0; s < 4; s++) UG.box(0.86, 0.02, 0.1, panel, 1.35, 0.4 + s * 0.45, D + 0.01, { cast: false });
  UG.act({ id: 'leave', pos: [1.35, 1.1, D - 0.2], label: 'Push the bookcase door open and go back to the library', reach: 2.0, cone: 0.4, fn: () => UG.leaveTo('../library/index.html?from=nook', 'The bookcase is stuck: the library on the other side is not ready for visitors yet.') });
  UG.dust(0.3, 0.3, 0.3, 2.7, 2.0, 2.2, 90, { size: 0.025, opacity: 0.5, color: 0xffd9a0 });
}
})();
