/* The Dungeon Archive (design bible 5.13): a long vaulted cellar under the west wing, 20 x 6 m.
 * East end: the spiral stair up to the Wine Cellar. West end: a scroll rack that hides a door to the Catacomb Reading Chamber.
 * Plan coordinates: x east 0..20, z south 0..6. Wynn the ghost keeps it safe. */
(function () {
const T = THREE;
UG.boot({
  id: 'dungeon-archive', title: 'The Dungeon Archive', where: 'Dungeon Archive, under the west wing',
  intro: 'The deepest, oldest room in the castle: iron shelves of scrolls and ledgers going back four hundred years, wet stone, a long reading desk with a single lamp, and the quiet of a place that has been well looked after by someone who is no longer quite alive. It is a little eerie. It is never unkind.',
  aria: 'The Dungeon Archive, a long dim vault of shelves',
  start: { x: 18.2, z: 4.3, yaw: Math.PI / 2 + 0.2, pitch: -0.02 }, eye: 1.6, room: 'cellar', rain: 'steady', exposure: 1.15, lights: 6, shadows: 1,
  fog: { color: 0x07090d, density: 0.05 }, hemiSky: 0x384860, hemiGround: 0x0c0e12, hemi: 0.38, envColor: 0x0c1018, envWall: 0x1c2430,
  envLights: [[18, 1.5, 3], [10, 1.8, 3], [2, 1, 3]],
  candleCarry: { intensity: 1.7, dist: 6.5 }, built: ['wine-cellar', 'dungeon-archive', 'catacomb'], stepRate: 0.6,
  build, onStart: () => { UG.note('The air is cold and still. Somewhere a drop of water is counting.', 5200); }
});

function build(UG) {
  const J = UG.journalDefs; J.rune = 'A rune on the scroll rack that shows only by candlelight, and the door behind it'; J.map = 'The castle map with a room that is not there'; J.ledger = 'The staff ledger, with a familiar arrival in it';
  J.door = 'A magic door behind the ledger shelf'; J.pranks = 'The box of confiscated pranks'; J.ink = 'The jar of ink that never dries'; J.wynn = 'Wynn the archivist, who is polite and a little transparent'; J.rails = 'The shelf rows that roll on iron rails';
  const stone = UG.mat('basalt', { color: 0x8c8c90, tile: 1.4 }), flag = UG.mat('flag', { color: 0x8a8884, tile: 1.4 }), iron = UG.mat('iron', { tile: 1 }), brass = UG.mat('brass', { tile: 1 });
  const dark = UG.mat('dark', { color: 0x7a6a5a }), cedar = UG.mat('cedar', { color: 0xa88c70 }), oak = UG.mat('oak', { color: 0x6a5440 });
  const springY = 2.35, rise = 0.85, W = 20, D = 6, TH = 0.5;

  /* ---- shell ---- */
  UG.floorPlane(W + 1, D + 1, flag, W / 2, 0, D / 2);
  UG.vault('x', 0, W, 0, D, springY, rise, stone, 48);
  UG.tympanum('x', 0, 0, D, springY, rise, TH, stone, -1); UG.tympanum('x', W, 0, D, springY, rise, TH, stone, 1);
  UG.wallRun('x', 0, -TH, W + TH, TH, springY, [], stone, -1); UG.wallRun('x', D, -TH, W + TH, TH, springY, [], stone, 1);
  UG.wallRun('z', W, 0, D, TH, springY, [], stone, 1);
  UG.wallRun('z', 0, 0, D, TH, springY, [{ a: 2.3, b: 3.5, top: 2.2 }], stone, -1);   // the hidden doorway, behind the rack
  UG.walkRect(0.3, 0.3, W - 0.3, D - 0.3);
  // groin ribs: stone arches across the vault every 3.33 m
  const ribMat = UG.mat('stone', { color: 0x70706e });
  for (let i = 1; i < 6; i++) { const x = i * (W / 6); const pts = []; for (let j = 0; j <= 24; j++) { const a = Math.PI * j / 24; pts.push(new T.Vector3(x, springY + Math.sin(a) * (rise - 0.03), D / 2 - Math.cos(a) * (D / 2 - 0.03))); }
    const rib = new T.Mesh(new T.TubeGeometry(new T.CatmullRomCurve3(pts), 40, 0.12, 6), ribMat); rib.castShadow = true; UG.scene.add(rib);
    UG.box(0.28, springY, 0.28, ribMat, x, springY / 2, 0.14, { cast: false }); UG.box(0.28, springY, 0.28, ribMat, x, springY / 2, D - 0.14, { cast: false }); }
  // wet patches on the floor
  [[6.0, 4.0, 0.55], [14.3, 1.8, 0.4], [2.5, 3.2, 0.35]].forEach(p => { const m = new T.Mesh(new T.CircleGeometry(p[2], 24), new T.MeshStandardMaterial({ color: 0x050709, roughness: 0.04, metalness: 0.55, transparent: true, opacity: 0.85 })); m.rotation.x = -Math.PI / 2; m.position.set(p[0], 0.012, p[1]); UG.scene.add(m); });

  /* ---- iron shelving: stacks standing across the room, with scroll cases and ledgers ---- */
  const stacks = [], caseGeo = new T.CylinderGeometry(0.034, 0.034, 0.4, 8); caseGeo.rotateZ(Math.PI / 2);
  const caseMat = new T.MeshStandardMaterial({ color: 0xffffff, roughness: 0.85 }), ledgerGeo = new T.BoxGeometry(0.34, 0.24, 0.06), ledgerMat = new T.MeshStandardMaterial({ color: 0xffffff, roughness: 0.8 });
  const ccols = [0x8a6a48, 0x7a5a3c, 0x9a7a54, 0x6a4c34, 0xb08a60].map(c => new T.Color(c)), lcols = [0x3a2418, 0x2a2a30, 0x4a2a20, 0x28302a, 0x502a2a].map(c => new T.Color(c));
  function stack(sx, z0, z1, i) {
    const g = UG.group(sx, 0, 0), len = z1 - z0, shelfY = [0.12, 0.62, 1.12, 1.62, 2.1];
    shelfY.forEach(y => UG.boxAt(-0.22, y, z0, 0.22, y + 0.03, z1, iron, { parent: g, cast: false }));
    for (let k = 0; k <= 5; k++) { const z = z0 + k * len / 5; UG.boxAt(-0.22, 0, z - 0.02, -0.19, 2.2, z + 0.02, iron, { parent: g, cast: false }); UG.boxAt(0.19, 0, z - 0.02, 0.22, 2.2, z + 0.02, iron, { parent: g, cast: false }); }
    UG.boxAt(-0.22, 2.2, z0, 0.22, 2.23, z1, iron, { parent: g, cast: false });
    const cases = new T.InstancedMesh(caseGeo, caseMat, 5 * 21), leds = new T.InstancedMesh(ledgerGeo, ledgerMat, 5 * 21), m = new T.Matrix4(), c = new T.Color(); let ci = 0, li = 0;
    shelfY.forEach((y, r) => { for (let j = 0; j < 21; j++) { const z = z0 + 0.06 + j * (len - 0.1) / 21 + 0.04, roll = Math.random();
      if (roll < 0.62 + (r === 4 ? 0.1 : 0)) { m.makeTranslation(Math.random() * 0.04 - 0.02, y + 0.065 + (Math.random() < 0.2 ? 0.0 : 0), z + (r % 2) * 0.01); cases.setMatrixAt(ci, m); cases.setColorAt(ci++, c.copy(ccols[(Math.random() * 5) | 0]).multiplyScalar(0.6 + Math.random() * 0.5).convertSRGBToLinear()); }
      else if (roll < 0.9) { m.makeRotationZ((Math.random() - 0.5) * 0.12); m.setPosition(0, y + 0.03 + 0.12, z); leds.setMatrixAt(li, m); leds.setColorAt(li++, c.copy(lcols[(Math.random() * 5) | 0]).multiplyScalar(0.7 + Math.random() * 0.6).convertSRGBToLinear()); } } });
    cases.count = ci; leds.count = li; cases.castShadow = cases.receiveShadow = leds.castShadow = true; g.add(cases, leds); return g;
  }
  const NS = [], SS = [], CN = [], CS = [];
  for (let i = 0; i < 7; i++) { const sx = 2.2 + i * 2.1; NS.push(stack(sx, 0.2, 2.1, i)); SS.push(stack(sx, 3.9, 5.8, i)); CN[i] = UG.collider(sx - 0.28, 0.15, sx + 0.28, 2.15); CS[i] = UG.collider(sx - 0.28, 3.85, sx + 0.28, 5.85); }
  // the rows 2..4 roll on floor rails: a crank at the north wall moves them
  const colls = []; // gather the colliders by stack index for rolling
  // note: UG.collider objects were created above; find them again through a small registry
  const regs = {}; let rolled = false;
  // rails
  for (let i = 2; i <= 4; i++) { const sx = 2.2 + i * 2.1; [[0.3, 2.0], [4.0, 5.7]].forEach(r => { UG.boxAt(sx - 0.12, 0.0, r[0], sx + 1.2, 0.025, r[0] + 0.05, iron, { cast: false }); UG.boxAt(sx - 0.12, 0.0, r[1], sx + 1.2, 0.025, r[1] + 0.05, iron, { cast: false }); }); }
  // crank wheel on the north wall by the stacks
  const crank = UG.group(7.7, 1.15, 0.12); const wheel = new T.Mesh(new T.TorusGeometry(0.17, 0.018, 8, 20), iron); crank.add(wheel); for (let k = 0; k < 6; k++) { const a = k * Math.PI / 3; const sp = UG.cyl(.008, .008, .34, 4, iron, 0, 0, 0, { parent: crank, cast: false }); sp.rotation.z = a; }
  UG.cyl(0.04, 0.04, 0.1, 8, iron, 0, 0, 0.0, { parent: crank, rx: Math.PI / 2, cast: false });
  UG.act({ id: 'crank', pos: [7.7, 1.15, 0.2], label: () => rolled ? 'Turn the crank back' : 'Turn the iron crank', reach: 2.2, fn: () => {
    rolled = !rolled; UG.synth.scrape(3.2, 70, 130, 0.35); UG.found('rails', 'Three whole rows of shelves roll away on their rails with a long iron groan, and a new aisle opens.');
    const d = rolled ? 0.95 : 0; const fromX = NS[2].position.x - (2.2 + 2 * 2.1); UG.anim(3.2, 'io2', t => { const o = fromX + (d - fromX) * t; [2, 3, 4].forEach(i => { const nx = 2.2 + i * 2.1 + o; NS[i].position.x = nx; SS[i].position.x = nx; CN[i].x0 = nx - 0.28; CN[i].x1 = nx + 0.28; CS[i].x0 = nx - 0.28; CS[i].x1 = nx + 0.28; }); wheel.rotation.z = -t * 9 * (rolled ? 1 : -1); });
    UG.colliders && 0; setTimeout(() => { UG.sfx('castle/beam_creak_2', { volume: .4 }); }, 2800); } });

  /* ---- sconces with candle stubs: you light them one by one with the candle you carry ---- */
  const sconces = [];
  function sconce(x, y, z, face, lit, id) { const g = UG.group(x, y, z); g.rotation.y = face; UG.box(0.05, 0.14, 0.08, iron, 0, 0, 0.04, { parent: g, cast: false }); UG.cyl(0.045, 0.04, 0.02, 10, iron, 0, 0.0, 0.11, { parent: g, cast: false });
    const c = UG.candle(0, 0.01, 0.11, { parent: g, h: 0.05 + Math.random() * 0.06, intensity: 0.9, on: !!lit, dist: 6 }); sconces.push(c);
    UG.act({ id: id, obj: g, label: () => c.on ? 'Snuff the candle' : (UG.held.on ? 'Light it from your candle' : 'A cold candle stub (you need a flame)'), reach: 2.0, dy: 0.1, fn: () => { if (c.on) c.set(false); else if (UG.held.on) c.set(true); else UG.note('It would light very nicely, if you had a flame.', 3200); } }); return c; }
  const xs = [3.4, 6.7, 10.0, 13.3, 16.6];
  xs.forEach((x, i) => { sconce(x, 1.45, 0.02, 0, i === 4, 'sc-n' + i); sconce(x + 1.2, 1.45, D - 0.02, Math.PI, i === 3 || i === 4, 'sc-s' + i); });
  sconce(0.02, 1.4, 5.3, Math.PI / 2, false, 'sc-w0'); sconce(0.02, 1.4, 0.7, Math.PI / 2, false, 'sc-w1');
  // the carried candle starts in a sconce near the stair
  const stairCandle = sconce(W - 0.02, 1.4, 3.3, -Math.PI / 2, true, 'sc-take'); stairCandle.set(true, true);
  const takeAct = UG.acts.find(a => a.id === 'sc-take'); takeAct.label = () => UG.held.has ? (stairCandle.on ? 'Snuff the candle' : 'Light it again') : 'Take the little candle from its sconce'; takeAct.fn = () => { if (!UG.held.has) { stairCandle.set(false, true); UG.giveCandle(); UG.note('A candle in a brass dish, still warm. <small>C puts it out or relights it</small>', 5200); } else if (stairCandle.on) stairCandle.set(false); else if (UG.held.on) stairCandle.set(true); };
  // iron lanterns on chains
  [[5, 0], [14.2, 1]].forEach(([x, i]) => { const L = UG.lantern(x, 1.95, 3.0, { lit: false, cord: 0.4, intensity: 1.3, s: 1.3 }); UG.act({ id: 'lantern-' + i, obj: L.group, dy: 0.1, label: () => L.on ? 'Snuff the iron lantern' : (UG.held.on ? 'Light the iron lantern' : 'An iron lantern, unlit'), reach: 2.4, fn: () => { if (L.on) L.set(false); else if (UG.held.on) L.set(true); else UG.note('You would need a flame for that.', 2800); } }); });

  /* ---- the long reading desk, the ceiling-track lamp, Wynn's chair ---- */
  const deskX = 8, deskLen = 4.0;
  UG.box(deskLen, 0.07, 0.7, dark, deskX + deskLen / 2, 0.78, 3.0); for (const x of [8.2, 11.8]) { UG.box(0.1, 0.75, 0.55, dark, x, 0.375, 3.0); } UG.box(deskLen - 0.4, 0.04, 0.5, dark, deskX + deskLen / 2, 0.3, 3.0);
  UG.collider(deskX, 2.65, deskX + deskLen, 3.35);
  const rail = UG.box(6.4, 0.05, 0.06, iron, 10, 2.78, 3.0, { cast: false });  // ceiling track
  const lamp = UG.lantern(8.4, 2.05, 3.0, { lit: true, cord: 0.5, intensity: 1.5, s: 1.2, glow: 0xffb060 }); let lampEnd = false;
  UG.act({ id: 'track-lamp', obj: lamp.group, dy: 0.1, label: 'Glide the lamp along its track', reach: 3.4, cone: 0.7, weight: 1.3, fn: () => { lampEnd = !lampEnd; UG.synth.scrape(1.8, 220, 340, 0.18); const a = lamp.group.position.x, b = lampEnd ? 11.4 : 8.4; UG.anim(2.2, 'io2', t => { lamp.group.position.x = a + (b - a) * t; }); } });
  // things on the desk: half-finished catalogue, inkwell jar, quill, books, Wynn's spectral teacup
  UG.box(0.3, 0.012, 0.4, new T.MeshStandardMaterial({ map: UG.textTex(['CATALOGUE of', 'Unclaimed Umbrellas', '1. black, tall', '2. black, short', '3. —'], 256, 340, { bg: '#d8ccaa' }), roughness: 1 }), 9.0, 0.82, 3.05, { ry: 0.3, cast: false });
  UG.act({ id: 'catalogue', pos: [9.0, 0.9, 3.05], label: 'Read the half-finished catalogue', reach: 2.0, fn: () => UG.page('<p class="date">A catalogue in faded ink, abandoned, a ruler still lying across the page</p><p><b>CATALOGUE OF UNCLAIMED UMBRELLAS, Volume Nine.</b></p><p>1. Black, tall, one rib missing. Left in the vestibule, year of the long fog.<br>2. Black, short. Possibly the same umbrella as above, after an argument.<br>3. A lady\'s umbrella, painted with wrens. Claimed, and claimed again, and then</p><p class="date">The entry ends. The ruler has not moved in two hundred years.</p>') });
  const jar = UG.group(10.1, 0.815, 2.85); UG.cyl(0.05, 0.05, 0.1, 12, UG.glass(0x302030, 0.55), 0, 0.05, 0, { parent: jar, cast: false }); UG.cyl(0.045, 0.045, 0.07, 12, UG.flat(0x0a0818, 0.1, 0.3), 0, 0.04, 0, { parent: jar, cast: false });
  UG.act({ id: 'ink', obj: jar, dy: 0.1, label: 'Dip a finger in the jar of ink', reach: 2.0, fn: () => { UG.found('ink', 'The ink never dries. You write nothing, but your fingertip stays blue-black for the whole afternoon.'); UG.page('<p class="date">A jar of ink, the label long gone</p><p>It is as wet as the day it was made. Your fingertip comes away dark, and for a moment, on the desk, one wet letter appears in the grain of the wood: <i>"thank you for visiting."</i> Then it dries, as if politely.</p>'); } });
  const quill = UG.cyl(0.004, 0.004, 0.28, 4, UG.flat(0xe0d8c0, .8), 9.7, 0.83, 3.2, { rz: Math.PI / 2, ry: 0.5, cast: false });
  const bookStack = UG.group(11.3, 0.815, 2.9); [0, 1, 2].forEach(i => UG.box(0.26 - i * 0.02, 0.05, 0.19, UG.flat([0x3a2418, 0x2a3a30, 0x4a2a2a][i], .8), 0, 0.025 + i * 0.05, 0, { parent: bookStack, ry: i * 0.3 - 0.2, cast: false }));
  // Wynn's spectral teacup
  const tea = new T.Mesh(new T.LatheGeometry([[0, 0], [.03, 0], [.045, .02], [.05, .06], [.047, .062], [.04, .02], [0, .014]].map(p => new T.Vector2(p[0], p[1])), 14), new T.MeshBasicMaterial({ color: 0x9ac4ff, transparent: true, opacity: 0.55, blending: T.AdditiveBlending, depthWrite: false })); tea.position.set(11.0, 0.82, 3.2); UG.scene.add(tea);
  UG.act({ id: 'ghost-tea', obj: tea, dy: 0.05, label: "Tap Wynn's spectral teacup", reach: 2.0, fn: () => { UG.sfx('tea/cup_clink_1', { volume: .35, rate: 1.6 }); UG.synth.chime([880, 1318], 0.05, 1.6); UG.note('<i>tink.</i> It rings like a tiny bell, and nothing spills.', 3000); } });

  /* ---- Wynn: the archivist, gentle, blue-white, a little transparent ---- */
  const wy = UG.group(12.6, 0, 3.0), body = [];
  const gm = new T.MeshBasicMaterial({ color: 0x8eb4ff, transparent: true, opacity: 0.3, blending: T.AdditiveBlending, depthWrite: false, side: T.FrontSide });
  const robe = new T.Mesh(new T.LatheGeometry([[0, 0.05], [0.12, 0.05], [0.2, 0.35], [0.24, 0.7], [0.2, 1.0], [0.13, 1.25], [0.08, 1.38], [0, 1.4]].map(p => new T.Vector2(p[0], p[1])), 16), gm); wy.add(robe);
  const head = new T.Mesh(new T.SphereGeometry(0.1, 14, 10), gm); head.position.y = 1.52; wy.add(head);
  const bun = new T.Mesh(new T.SphereGeometry(0.055, 10, 8), gm); bun.position.set(0, 1.62, -0.07); wy.add(bun);
  const arm1 = new T.Mesh(new T.CylinderGeometry(0.035, 0.03, 0.4, 8), gm); arm1.position.set(0.17, 1.05, 0.12); arm1.rotation.x = -1.0; arm1.rotation.z = -0.3; wy.add(arm1); const arm2 = arm1.clone(); arm2.position.x = -0.17; arm2.rotation.z = 0.3; wy.add(arm2);
  const spectBook = new T.Mesh(new T.BoxGeometry(0.22, 0.03, 0.16), new T.MeshBasicMaterial({ color: 0xb8d4ff, transparent: true, opacity: 0.5, blending: T.AdditiveBlending, depthWrite: false })); spectBook.position.set(0, 0.95, 0.28); wy.add(spectBook);
  const aura = new T.Sprite(new T.SpriteMaterial({ map: UG.glowTex(), color: 0x7aa4ff, blending: T.AdditiveBlending, transparent: true, opacity: 0.35, depthWrite: false })); aura.scale.setScalar(2.2); aura.position.y = 1.0; wy.add(aura);
  const wsrc = UG.source({ obj: aura, color: 0x7aa4ff, intensity: 0.8, dist: 5, on: true });
  const chair = UG.group(12.55, 0, 3.0); const cm = new T.MeshBasicMaterial({ color: 0x8eb4ff, transparent: true, opacity: 0.22, blending: T.AdditiveBlending, depthWrite: false }); [[0, 0.42, 0, .42, .04, .4], [0, .85, -.2, .42, .8, .04]].forEach(b => { const m = new T.Mesh(new T.BoxGeometry(b[3], b[4], b[5]), cm); m.position.set(b[0], b[1], b[2]); chair.add(m); });
  const wynn = { pos: new T.Vector3(12.6, 0, 3.0), goal: new T.Vector3(12.6, 0, 3.0), t: 0, seat: true };
  const spots = [[12.6, 3.0, 'desk'], [17.0, 1.2, 'ledgers'], [4.3, 3.0, 'aisle'], [14.8, 4.6, 'south bay']];
  UG.tick((dt, t) => {
    wynn.t += dt; if (wynn.t > 26) { wynn.t = 0; const s = spots[(Math.random() * spots.length) | 0]; wynn.goal.set(s[0], 0, s[1]); wynn.seat = s[2] === 'desk'; }
    wynn.pos.lerp(wynn.goal, Math.min(1, dt * 0.35)); wy.position.set(wynn.pos.x, 0.06 + Math.sin(t * 0.9) * 0.05 + (wynn.seat ? 0 : 0.35), wynn.pos.z);
    const dx = P.x - wynn.pos.x, dz = P.z - wynn.pos.z, ty = Math.atan2(dx, dz); let d = ty - wy.rotation.y; d = Math.atan2(Math.sin(d), Math.cos(d)); wy.rotation.y += d * Math.min(1, dt * 1.5);
    const near = Math.hypot(dx, dz); gm.opacity = 0.22 + 0.1 * Math.sin(t * 1.1) + (near < 3 ? 0.05 : 0); chair.position.x = lerpTo(chair.position.x, wynn.seat ? 12.55 : 11.6, dt * 0.8); chair.position.z = 3.0 + (wynn.seat ? 0 : 0.0);
    arm1.rotation.x = -1.0 + Math.sin(t * 0.7) * 0.05; });
  function lerpTo(a, b, k) { return a + (b - a) * Math.min(1, k); }
  const P = UG.P;
  const wynnLines = {
    olddays: '<p class="date">Wynn, softly, looking up from a book that is not quite there</p><p>"Oh. A visitor. How lovely. Do sit, if you like, though I am told the chair is a little drafty these days.</p><p>I was the archivist, you know, in the years when the corridors still had gaslight. Four hundred years of records, and I knew where every page lived. I think that is why I stayed. Someone ought to know where things are."</p>',
    ledger: '<p class="date">Wynn, brightening</p><p>"The staff ledger? End of the north wall, among the old arrivals. I had a look the morning she came. Such a tall person, with such a very small bag. She wrote her own name in the book, and then sat down on the floor of the entry hall and looked at the rain for an hour, like someone setting something heavy down. I think she liked it here immediately. She would never say so."</p>',
    rain: '<p class="date">Wynn, lowering her voice, as if the shelves might hear</p><p>"There is a map of the castle on the wall, over by the roll-away shelves. It has a room on it that is not there. I looked for it for forty years. I think it only exists when it is raining, and only for someone who is looking for somewhere quiet. Take a candle to the map. The ink is shy."</p>',
    hint: '<p class="date">Wynn, humming a little</p><p>"Things in this room like to be seen by candlelight. The walls have notes written on them in a hand that is not meant for lamps. I never could carry a candle without humming, so the runes always knew when I was coming. Perhaps they will be shyer with you. Try the west end, where the old scroll rack stands. It has always been rather… heavy."</p>',
    chat: '<p class="date">Wynn, with great politeness</p><p>"I do hope you are not frightened. Nobody ever has been, but one does like to check. Elenwë tells me I am the least frightening thing in the castle, which I take as a very high compliment. She reads to me sometimes, from the end of the long desk. She does the voices badly, and I would not trade it for anything."</p>'
  };
  UG.act({ id: 'wynn', obj: wy, dy: 1.3, label: 'Talk to Wynn', reach: 3.6, cone: 0.8, weight: 1.4, fn: () => {
    UG.found('wynn', 'Wynn looks up from her book with great courtesy. She is a little see-through. She does not mind you noticing.'); UG.synth.whisper(1.8, 0.07);
    const ask = k => () => { UG.synth.whisper(2.2, .06); UG.page(wynnLines[k], { buttons: [{ label: 'Ask something else', fn: () => setTimeout(() => UG.trigger('wynn'), 60) }] }); };
    UG.page('<p class="date">Wynn the archivist, who has been dead for two hundred years and has never once been rude about it</p><p>"Good evening. Is there something I can find for you?"</p>', { buttons: [{ label: 'About the old days', fn: ask('olddays') }, { label: 'The staff ledger', fn: ask('ledger') }, { label: 'Is there somewhere quiet?', fn: ask('rain') }, { label: 'Anything I should look at?', fn: ask('hint') }, { label: 'Are you lonely?', fn: ask('chat') }] }); } });

  /* ---- the staff ledger shelf, and the magic door behind it ---- */
  const ls = UG.group(17.5, 0, 0.3), shelfBox = UG.box(2.0, 2.0, 0.4, oak, 0, 1.0, 0.0, { parent: ls });
  const doorGlow = UG.group(17.5, 0, 0.05), dframe = UG.box(1.1, 2.1, 0.1, UG.flat(0x0a4a44, .4, 0, { emissive: 0x0f877b, ei: .7 }), 0, 1.05, 0.02, { parent: doorGlow, cast: false });
  const dview = UG.box(0.9, 1.9, 0.03, UG.flat(0x7ad0c8, .3, 0, { emissive: 0x8ee6dc, ei: 1.0 }), 0, 1.05, 0.0, { parent: doorGlow, cast: false, receive: false }); doorGlow.visible = false;
  const dsrc = UG.source({ p: new T.Vector3(17.5, 1.2, 0.5), color: 0x4fd3c2, intensity: 1.2, dist: 4, on: false });
  for (let k = 0; k < 14; k++) { const lc = [0x3a2418, 0x2a2a30, 0x4a2a20, 0x28302a, 0x502a2a][k % 5]; UG.box(0.1, 0.34, 0.26, UG.flat(lc, .8), -0.86 + k * 0.125, 1.5 + (k % 3) * 0.0, 0.17, { parent: ls, cast: false }); UG.box(0.1, 0.34, 0.26, UG.flat(lc, .8), -0.86 + k * 0.125, 0.9, 0.17, { parent: ls, cast: false }); }
  const specialLed = UG.box(0.1, 0.36, 0.3, UG.flat(0x0a4a44, .5, 0.2, { emissive: 0x0a2a28, ei: .3 }), 0.09, 1.1, 0.19, { parent: ls, cast: false });
  UG.act({ id: 'staff-ledger', pos: [16.9, 1.5, 0.55], label: 'Take down the staff ledger', reach: 2.2, fn: () => { UG.found('ledger', 'The staff ledger has an entry you recognise, in a very upright hand.'); UG.page('<p class="date">The Staff Ledger, a long run of arrivals and departures</p><ul><li>…Mother Hesketh, cook. Arrived by the coast road, with a pot, and a ladle, and opinions.</li><li>…Bartleby, owl (staff, at his own insistence).</li><li><b>Elenwë.</b> Arrived in rain, carrying one small bag and an extraordinary amount of composure. Position: <i>to be decided</i>. (Entered in a second hand: <i>she has already fixed the east stair.</i>)</li><li>…and, last entry, in the Headmaster\'s round handwriting: <i>Do not let her work too hard. Do not tell her I said so.</i></li></ul>'); } });
  let doorOpen = false;
  UG.act({ id: 'odd-ledger', pos: [17.6, 1.1, 0.55], label: 'Pull the odd-looking ledger', reach: 2.0, show: () => !doorOpen, fn: () => {
    doorOpen = true; UG.synth.scrape(2.2, 90, 160, 0.4); UG.sfx('castle/beam_creak_1', { volume: .5 });
    UG.anim(2.6, 'io2', t => { ls.position.x = 17.5 - t * 1.9; }); doorGlow.visible = true; dsrc.on = true; dsrc.kt = 1; setTimeout(() => { UG.found('door', 'The whole shelf slides aside. Behind it, a door the colour of rain on moss, and a smell of cold water and night air.'); UG.synth.chime([392, 494, 587], 0.07, 3); }, 1200);
    UG.act({ id: 'magic-door', pos: [17.5, 1.2, 0.6], label: 'Open the green-blue door', reach: 2.2, cone: 0.4, fn: () => UG.leaveTo('../fountain-court/index.html?from=archive', 'The door opens on moonlit water and cold night air… and then the court seems to be somewhere else for the moment. It swings shut on its own. Not today.') }); } });
  UG.collider(16.4, 0.1, 18.6, 0.6);

  /* ---- the confiscated pranks box ---- */
  const bx = UG.group(15.6, 0, 3.3); UG.box(0.7, 0.4, 0.5, UG.mat('plank', { color: 0x806850 }), 0, 0.2, 0, { parent: bx }); const lid = UG.group(-0.35, 0.4, 0, bx); UG.box(0.7, 0.05, 0.5, UG.mat('plank', { color: 0x806850 }), 0.35, 0.02, 0, { parent: lid });
  UG.box(0.04, 0.4, 0.5, iron, -0.2, 0.2, 0, { parent: bx, cast: false }); UG.box(0.04, 0.4, 0.5, iron, 0.2, 0.2, 0, { parent: bx, cast: false });
  UG.box(0.5, 0.012, 0.3, new T.MeshStandardMaterial({ map: UG.textTex(['CONFISCATED', 'do not return'], 256, 128, { bg: '#d8ccaa', color: '#702020' }), roughness: 1 }), 0, 0.406, 0, { parent: bx, cast: false });
  const jack = UG.group(0, 0.38, 0, bx), spring = UG.cyl(0.03, 0.03, 1, 8, iron, 0, 0.0, 0, { parent: jack, cast: false }); const jh = UG.sphere(0.08, UG.flat(0xe8d0b0, .7), 0, 0.0, 0, { parent: jack, cast: false }); const hat = UG.cyl(0.0, 0.07, 0.17, 10, UG.flat(0xb83a3a, .6), 0, 0.12, 0, { parent: jack, cast: false }); jack.visible = false;
  let pranks = false; UG.collider(15.2, 3.0, 16.0, 3.6);
  UG.act({ id: 'pranks', pos: [15.6, 0.4, 3.3], label: 'Open the box of confiscated pranks', reach: 2.0, show: () => !pranks, fn: () => { pranks = true; UG.sfx('foley/drawer_open', { volume: .6 }); UG.anim(0.6, 'out', t => { lid.rotation.z = t * 1.9; }, () => { jack.visible = true; UG.synth.pop(0.5); UG.anim(0.7, 'back', t => { spring.scale.y = 0.01 + t * 0.55; spring.position.y = t * 0.27; jh.position.y = t * 0.58; hat.position.y = t * 0.58 + 0.12; jack.rotation.y = t * 6; }); UG.found('pranks', 'A rubber-necked jack leaps out of the box, grinning, wearing a very small hat. Underneath: a whoopee cushion, a quill that writes "kick me", and one sock that screams.'); UG.page('<p class="date">The box, rummaged</p><ul><li>One jack-in-the-box. (Bounced. Still bouncing.)</li><li>A self-inking quill that writes "kick me" on whatever it likes.</li><li>Three whoopee cushions, one of them enchanted to play the headmaster\'s hum.</li><li>A sock that screams, quietly, forever.</li><li>A note: "Confiscated from Hollis, Year Four. Returned to Hollis, Year Four. Confiscated again."</li></ul>'); }); } });

  /* ---- the castle map, with a room that is not there ---- */
  const mc = UG.canvas(512, 384), mx = mc.getContext('2d'); mx.fillStyle = '#d8c9a2'; mx.fillRect(0, 0, 512, 384); for (let i = 0; i < 70; i++) { mx.fillStyle = `rgba(90,60,30,${Math.random() * .06})`; mx.fillRect(Math.random() * 512, Math.random() * 384, 40, 30); }
  mx.strokeStyle = '#3a2a1a'; mx.lineWidth = 3; mx.strokeRect(24, 24, 464, 336); mx.lineWidth = 2; mx.beginPath(); mx.moveTo(60, 300); mx.lineTo(60, 80); mx.lineTo(260, 80); mx.lineTo(260, 190); mx.lineTo(450, 190); mx.lineTo(450, 300); mx.closePath(); mx.stroke();
  [[100, 130, 'Library'], [210, 250, 'Hall'], [350, 250, 'Court'], [120, 270, 'Kitchen'], [380, 130, '?']].forEach(r => { mx.fillStyle = '#3a2a1a'; mx.font = '20px "Hand","Segoe Script",cursive'; mx.textAlign = 'center'; mx.fillText(r[2], r[0], r[1]); });
  mx.setLineDash([5, 5]); mx.strokeStyle = 'rgba(58,42,26,.35)'; mx.strokeRect(330, 100, 100, 60); mx.setLineDash([]);
  const mapMesh = UG.box(1.1, 0.8, 0.02, new T.MeshStandardMaterial({ map: UG.canvasTex(mc), roughness: .95 }), 7.55, 1.5, 0.06, { cast: false }); UG.box(1.16, 0.86, 0.02, dark, 7.55, 1.5, 0.04, { cast: false });
  // the shy ink: only in candlelight
  const sc = UG.canvas(512, 384), sx = sc.getContext('2d'); sx.fillStyle = '#17508f'; sx.font = '28px "Hand","Segoe Script",cursive'; sx.textAlign = 'center'; sx.fillText('Rain Room', 380, 126); sx.font = '17px "Hand","Segoe Script",cursive'; sx.fillText('(appears when it rains)', 380, 150); sx.strokeStyle = '#17508f'; sx.lineWidth = 3; sx.strokeRect(330, 100, 100, 60);
  const shy = new T.Mesh(new T.PlaneGeometry(1.1, 0.8), new T.MeshBasicMaterial({ map: UG.canvasTex(sc), transparent: true, opacity: 0, depthWrite: false })); shy.position.set(7.55, 1.5, 0.075); UG.scene.add(shy); const shyR = UG.reveal(shy, { radius: 1.8 });
  UG.act({ id: 'map', pos: [7.55, 1.5, 0.4], label: () => shyR.k > 0.5 ? 'Read the map (the ink is showing)' : 'Look at the castle map', reach: 2.4, fn: () => {
    if (shyR.k > 0.5) { UG.found('map', 'In candlelight, a faint blue room appears on the map where there was nothing: the Rain Room, which only exists when it rains.'); UG.page('<p class="date">Map of the castle as it stands, in a careful hand</p><p>Every room is labelled, except one: a dotted box above the Court, with nothing in it. Bring a flame close and blue ink creeps across the paper: <b>Rain Room</b> — <i>appears when it rains</i>.</p><p>Someone has added, in pencil, very small: "Found it. Don\'t tell anyone. It\'s lovely."</p>'); }
    else UG.page('<p class="date">A map of the castle, hand-drawn</p><p>Every room is named, in a very tidy hand. Above the Court there is a dotted box with nothing in it at all. It looks as if something was written there, once, and then politely withdrawn.</p>', {}); } });

  /* ---- chains, hooks, ropes (decorative) ---- */
  function chain(x, y, z, n, face) { const g = UG.group(x, y, z); g.rotation.y = face; for (let i = 0; i < n; i++) { const l = new T.Mesh(new T.TorusGeometry(0.025, 0.006, 5, 8), iron); l.position.set(Math.sin(i * 0.3) * 0.04, -i * 0.045, 0.05 + i * 0.002); l.rotation.y = i % 2 ? Math.PI / 2 : 0; g.add(l); } UG.cyl(0.012, 0.012, 0.12, 5, iron, 0, 0, 0.04, { parent: g, rx: Math.PI / 2, cast: false }); }
  chain(11.5, 2.0, 0.04, 14, 0); chain(12.1, 2.0, 0.04, 9, 0); chain(5.1, 2.0, D - 0.04, 12, Math.PI); chain(1.0, 1.9, 0.04, 8, 0);

  /* ---- the scroll rack at the west end, with a rune only candlelight shows ---- */
  const rackG = UG.group(0.0, 0, 0);
  [[0.3, 2.3], [3.5, 5.7]].forEach(([a, b]) => { UG.boxAt(0.04, 0, a, 0.5, 2.3, b, cedar, { parent: rackG }); for (let r = 0; r < 6; r++) for (let j = 0; j < Math.floor((b - a) / 0.11); j++) UG.cyl(0.04, 0.04, 0.4, 7, UG.flat([0x9a7a54, 0x7a5a3c, 0xb08a60][(r + j) % 3], .85), 0.3, 0.2 + r * 0.38, a + 0.07 + j * 0.11, { parent: rackG, rz: Math.PI / 2, cast: false }); });
  // the door-rack: swings on a hinge at z = 3.9 into the room
  const hinge = UG.group(0.0, 0, 3.55); const leaf = UG.group(0, 0, 0, hinge);
  UG.boxAt(0.05, 0, -1.25, 0.5, 2.3, 0.0, cedar, { parent: leaf }); for (let r = 0; r < 6; r++) for (let j = 0; j < 10; j++) UG.cyl(0.04, 0.04, 0.4, 7, UG.flat([0x9a7a54, 0x7a5a3c, 0xb08a60][(r + j) % 3], .85), 0.3, 0.2 + r * 0.38, -1.15 + j * 0.11, { parent: leaf, rz: Math.PI / 2, cast: false });
  UG.box(0.04, 2.2, 1.2, UG.flat(0x6a5238, 1), 0.52, 1.1, -0.6, { parent: leaf, cast: false });
  const runeC = UG.runeSheet(256, 256, 1, 1, 9), rc = runeC.getContext('2d'); rc.clearRect(0, 0, 256, 256); rc.strokeStyle = '#fff'; rc.lineWidth = 12; rc.lineCap = 'round'; rc.beginPath(); rc.moveTo(128, 30); rc.lineTo(128, 226); rc.moveTo(60, 80); rc.lineTo(128, 140); rc.lineTo(196, 80); rc.moveTo(70, 190); rc.lineTo(186, 190); rc.stroke(); rc.beginPath(); rc.arc(128, 128, 104, 0, 7); rc.lineWidth = 6; rc.stroke();
  const rune = new T.Mesh(new T.PlaneGeometry(0.55, 0.55), new T.MeshBasicMaterial({ map: UG.canvasTex(runeC), color: 0x8ecbff, transparent: true, opacity: 0, blending: T.AdditiveBlending, depthWrite: false })); rune.rotation.y = Math.PI / 2; rune.position.set(0.545, 1.35, -0.62); leaf.add(rune);
  const runeR = UG.reveal(rune, { radius: 1.7 });
  let rackOpen = false; UG.collider(0.0, 0.2, 0.55, 2.35); UG.collider(0.0, 3.5, 0.55, 5.8); const doorCol = UG.collider(0.0, 2.35, 0.6, 3.55);
  UG.act({ id: 'rune', pos: [0.6, 1.35, 2.95], label: () => runeR.k > 0.55 ? 'Press the glowing rune' : 'The scroll rack (something about it is shy)', reach: 2.0, cone: 0.7, show: () => !rackOpen, fn: () => {
    if (runeR.k < 0.55) { UG.note('Just old scrolls, as far as you can tell in this light. A lamp might not be the right sort of light.', 4200); return; }
    rackOpen = true; runeR.forced = true; UG.synth.chime([392, 523, 659, 784], 0.08, 3.2); UG.synth.scrape(2.6, 80, 150, 0.4);
    UG.anim(2.8, 'io2', t => { hinge.rotation.y = -t * 1.62; }, () => { doorCol.on = false; UG.walkRect(-2.4, 2.45, 0.8, 3.35); UG.found('rune', 'The rune blazes, the whole rack swings out like a door, and behind it a narrow passage goes down into the dark.');
      UG.act({ id: 'to-catacomb', pos: [-1.9, 1.2, 2.9], label: 'Go through to the chamber beyond', reach: 2.4, cone: 0.3, fn: () => UG.leaveTo('../catacomb/index.html?from=archive', 'The passage ends in rubble. The chamber beyond is not ready to be seen yet.') }); }); } });
  // the tunnel beyond: a short stone corridor
  UG.floorPlane(2.6, 1.3, flag, -1.3, 0, 2.9); UG.boxAt(-2.6, 0, 2.2, 0.0, 2.3, 2.3, stone, { cast: false }); UG.boxAt(-2.6, 0, 3.5, 0.0, 2.3, 3.6, stone, { cast: false }); UG.boxAt(-2.7, 0, 2.2, -2.6, 2.3, 3.6, stone, { cast: false }); UG.boxAt(-2.7, 2.3, 2.2, 0, 2.4, 3.6, stone, { cast: false });
  const tunnelGlow = new T.Sprite(new T.SpriteMaterial({ map: UG.glowTex(), color: 0xcfa86a, blending: T.AdditiveBlending, transparent: true, opacity: 0.35, depthWrite: false })); tunnelGlow.scale.setScalar(2.6); tunnelGlow.position.set(-2.4, 1.2, 2.9); UG.scene.add(tunnelGlow);

  /* ---- more candle-only writing on the walls (a whisper of old notes) ---- */
  const notes = ['mind the third step', 'the ink forgives', 'wynn was here', 'ask the lamp', 'remember to remember', 'warm hands keep books alive'];
  notes.forEach((txt, i) => { const c = UG.canvas(256, 64), x = c.getContext('2d'); x.fillStyle = '#9ac8ff'; x.font = '30px "Hand","Segoe Script",cursive'; x.textAlign = 'center'; x.fillText(txt, 128, 40);
    const m = new T.Mesh(new T.PlaneGeometry(0.9, 0.22), new T.MeshBasicMaterial({ map: UG.canvasTex(c), transparent: true, opacity: 0, blending: T.AdditiveBlending, depthWrite: false })); const onN = i % 2 === 0, xx = 3 + i * 2.6; m.position.set(xx, 1.0 + (i % 3) * 0.3, onN ? 0.03 : D - 0.03); if (!onN) m.rotation.y = Math.PI; UG.scene.add(m); UG.reveal(m, { radius: 1.5, max: 0.8 }); });

  /* ---- the spiral stair back up to the Wine Cellar ---- */
  const spx = 19.3, spz = 5.2, sg = UG.group(spx, 0, spz); UG.cyl(0.06, 0.06, 3.0, 8, iron, 0, 1.5, 0, { parent: sg, cast: false });
  for (let i = 0; i < 12; i++) { const a = i * 0.5; UG.box(0.5, 0.05, 0.24, UG.mat('stone', { color: 0x7e7a74 }), Math.cos(a) * 0.3, 0.12 + i * 0.22, Math.sin(a) * 0.3, { parent: sg, ry: -a, cast: false }); }
  UG.colliderRound(spx, spz, 0.55);
  UG.act({ id: 'spiral-up', pos: [spx, 0.8, spz], label: 'Climb the spiral stair to the wine cellar', reach: 2.3, cone: 0.3, fn: () => UG.leaveTo('../wine-cellar/index.html?from=archive', 'The stair up is blocked by a fallen cask. (Not true. But it will not let you through.)') });

  /* ---- atmosphere: drips, dust, tremors ---- */
  UG.drip(6.0, 3.15, 4.0, { every: 3.2, floorY: 0.02, vol: 0.2 }); UG.drip(14.3, 3.2, 1.8, { every: 5.1, floorY: 0.02, vol: 0.16 }); UG.drip(2.5, 3.1, 3.2, { every: 7.7, floorY: 0.02, vol: 0.14 });
  UG.dust(0.5, 0.3, 0.5, 19.5, 2.8, 5.5, 220, { size: 0.03, opacity: 0.35, color: 0xcfe0ff });
  let tremor = 20 + Math.random() * 15;
  UG.tick(dt => { tremor -= dt; if (tremor <= 0) { tremor = 28 + Math.random() * 25; UG.shake = 2.2; UG.sfx('castle/beam_creak_' + (1 + (Math.random() * 2 | 0)), { volume: .4 }); UG.sfx('weather/thunder_far', { volume: .35 }); sconces.forEach(c => { c.src.flicker = 0.5; setTimeout(() => c.src.flicker = 0, 1800); }); UG.note('<i>A faint tremor, from a long way above. Dust sifts down.</i>', 3800); } });
  const wynnMoth = null;
  // a few iron bars across a bricked-up window slot, for atmosphere
  UG.box(0.9, 1.2, 0.2, UG.mat('stone', { color: 0x606064 }), 9.3, 1.5, D - 0.1, { cast: false });
}
})();
