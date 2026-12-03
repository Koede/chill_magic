/* The Wine Cellar (design bible 5.12): below the kitchen, a low brick barrel vault, candlelight and dusty bottles.
 * 8 x 5 m. North: stone steps up to the pantry. East: a low arch to the spiral stair down to the Dungeon Archive.
 * Plan coordinates: x east 0..8, z south 0..5. */
(function () {
const T = UG.T;
const from = new URLSearchParams(location.search).get('from');
// coming up from the archive you step off the stair on its cellar side: there is no way round the stairwell in its alcove
const start = from === 'archive' ? { x: 7.2, z: 2.0, yaw: Math.PI / 2 } : { x: 1.1, z: 0.9, yaw: Math.PI + 0.25, pitch: -0.05 };

UG.boot({
  id: 'wine-cellar', title: 'The Wine Cellar', where: 'Wine Cellar, below the kitchen',
  intro: 'Down the pantry steps, under a low brick vault. Racks of dusty bottles, a row of iron-hooped casks, a little table made from a cask head, and the faraway hush of the storm somewhere above.',
  aria: 'The Wine Cellar, a low brick vault lit by candles',
  start, eye: 1.6, room: 'cellar', rain: 'steady', exposure: 1.1, lights: 6, shadows: 1,
  fog: { color: 0x0a0807, density: 0.045 }, hemiSky: 0x6a4e38, hemiGround: 0x1a120c, hemi: 0.3,
  envLights: [[1, 1.8, 2], [5.8, 1.6, 2], [-2, 1.4, -2]],
  built: ['wine-cellar', 'dungeon-archive'], stepRate: 0.62,
  buttons: [],
  build: build, onStart: s => { UG.note('It smells of cool brick, oak and old grapes.', 4800); }
});

function build(UG) {
  const J = UG.journalDefs;
  J.knock = 'The knocking cask: one cask is hollow, and a tiny vintage room sleeps behind it';
  J.yes = 'A bottle labelled "for when she says yes"';
  J.founding = 'The founding vintage, four hundred years old and never opened';
  J.dorothea = 'Dorothea the spider, who has lived in the cellar for decades';
  J.moon = 'A sip of moonwine';
  J.face = 'The cask with the painted face';
  J.dates = 'Dates carved into the tasting table';

  /* ---- materials ---- */
  const brickMat = UG.proc(UG.brickSet({ seed: 11, tone: [108, 70, 58] }), { tile: 0.95, color: 0x9c8e84 });
  const floorMat = UG.proc(UG.brickSet({ seed: 3, tone: [92, 66, 56], mortar: '#4a443e', rows: 10, cols: 5 }), { tile: 1.1, color: 0x8c8078 });
  const oak = UG.mat('oak', { tile: 1.1, color: 0x6a5440 }), dark = UG.mat('dark', { color: 0x9a8a78 }), iron = UG.mat('iron', { tile: 1 }), brass = UG.mat('brass', { tile: 1 });
  const plank = UG.mat('plank', { color: 0xa89078 });
  const springY = 1.9, rise = 0.75, W = 8, D = 5, TH = 0.4;

  /* ---- shell ---- */
  UG.floorPlane(W + 0.8, D + 0.8, floorMat, W / 2, 0, D / 2);
  UG.vault('x', 0, W, 0, D, springY, rise, brickMat, 40);
  UG.tympanum('x', 0, 0, D, springY, rise, TH, brickMat, -1);   // west gable
  UG.tympanum('x', W, 0, D, springY, rise, TH, brickMat, 1);    // east gable
  // north wall: steps arch at x .6-1.6, high grate at x 4.8-5.5
  UG.wallRun('x', 0, -TH, W + TH, TH, springY, [{ a: 0.6, b: 1.6, top: 1.9 }, { a: 4.8, b: 5.5, top: 1.85, sill: 1.45 }], brickMat, -1);
  UG.wallRun('x', D, -TH, W + TH, TH, springY, [{ a: 1.9, b: 3.02, top: 1.5 }], brickMat, 1);   // south wall, hole behind cask 2
  UG.wallRun('z', 0, 0, D, TH, springY, [], brickMat, -1);
  UG.wallRun('z', W, 0, D, TH, springY, [{ a: 1.5, b: 2.5, top: 1.85 }], brickMat, 1);
  UG.walkRect(0.3, 0.3, W - 0.3, D - 0.3);
  // brick pier posts either side of the east arch, a stone sill
  UG.box(0.5, 1.9, 0.16, UG.mat('stone', { color: 0x8a8278 }), 7.7, 0.95, 1.44, { cast: false });
  UG.box(0.5, 1.9, 0.16, UG.mat('stone', { color: 0x8a8278 }), 7.7, 0.95, 2.56, { cast: false });
  UG.box(1.3, 0.1, 0.6, UG.mat('stone', { color: 0x8a8278 }), 8.2, 1.9, 2.0, { cast: false });
  // low stone ribs across the vault
  for (let i = 1; i < 4; i++) { const x = i * 2; UG.box(0.3, 0.1, D, UG.mat('stone', { color: 0x7c746a }), x, springY + rise * 0.99, D / 2, { cast: false, rz: 0 }); }

  /* ---- the steps up to the pantry (north) ---- */
  const steps = UG.group(0, 0, 0);
  for (let i = 0; i < 13; i++) UG.box(1.0, 0.2 * (i + 1), 0.28, UG.mat('stone', { color: 0x8c847a }), 1.1, 0.1 * (i + 1), -0.14 - i * 0.28, { parent: steps, cast: false });
  UG.boxAt(0.55, 0, -4.0, 0.62, 3.2, 0.0, brickMat, { cast: false }); UG.boxAt(1.58, 0, -4.0, 1.65, 3.2, 0.0, brickMat, { cast: false });
  const ceilS = UG.box(1.1, 0.12, 4.2, brickMat, 1.1, 2.1, -1.8, { cast: false, rx: -0.5 });
  const door = UG.box(1.0, 1.9, 0.08, plank, 1.1, 3.0, -3.95, { cast: false });
  UG.box(1.1, 2.0, 0.04, UG.flat(0xffd9a0, 0.4, 0, { emissive: 0xffc070, ei: 1.0 }), 1.1, 3.05, -3.88, { cast: false, receive: false });  // light round the door edge
  UG.walkRect(0.65, -0.3, 1.55, 0.35);
  const stepLamp = UG.lantern(1.45, 1.55, 0.18, { lit: true, intensity: 1.1, s: 1.0 }); UG.cyl(.008, .008, .3, 6, iron, 1.45, 1.78, 0.18, { cast: false });

  /* ---- east: low arch to the spiral stair chamber ---- */
  UG.floorPlane(2.4, 2.4, floorMat, 9.55, 0, 2.0);
  UG.wallRun('x', 0.85, 8, 10.8, TH, 2.3, [], brickMat, -1); UG.wallRun('x', 3.15, 8, 10.8, TH, 2.3, [], brickMat, 1); UG.wallRun('z', 10.75, 0.85, 3.15, TH, 2.3, [], brickMat, 1);
  UG.box(2.6, 0.1, 2.6, brickMat, 9.6, 2.35, 2.0, { cast: false });
  UG.walkRect(7.5, 1.5, 8.5, 2.5); UG.walkRect(8.3, 1.05, 10.45, 2.95);
  const holeX = 9.4, holeZ = 2.0;
  for (const [x0, z0, x1, z1] of [[8.35, 1.05, 10.5, 1.4], [8.35, 2.6, 10.5, 2.95], [8.35, 1.4, 8.8, 2.6], [10.0, 1.4, 10.5, 2.6]]) UG.boxAt(x0, -0.02, z0, x1, 0.04, z1, floorMat, { cast: false });
  UG.colliderRound(holeX, holeZ, 0.55);
  const spiral = UG.group(holeX, 0, holeZ); UG.cyl(.08, .08, 4, 10, iron, 0, -1.6, 0, { parent: spiral, cast: false });
  for (let i = 0; i < 14; i++) { const a = i * 0.5, st = UG.box(0.5, 0.05, 0.26, UG.mat('stone', { color: 0x7e776e }), Math.cos(a) * 0.32, -0.2 - i * 0.2, Math.sin(a) * 0.32, { parent: spiral, cast: false, ry: -a }); st.position.set(Math.cos(a) * 0.33, -0.2 - i * 0.2, Math.sin(a) * 0.33); }
  const below = new T.Sprite(new T.SpriteMaterial({ map: UG.glowTex(), color: 0x6a8cff, blending: T.AdditiveBlending, transparent: true, opacity: 0.5, depthWrite: false })); below.scale.setScalar(1.8); below.position.set(holeX, -2.6, holeZ); UG.scene.add(below);
  for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4; UG.cyl(.012, .012, .85, 5, iron, holeX + Math.cos(a) * 0.62, 0.42, holeZ + Math.sin(a) * 0.62, { cast: false }); }
  const rail = new T.Mesh(new T.TorusGeometry(0.62, 0.014, 6, 24), iron); rail.rotation.x = Math.PI / 2; rail.position.set(holeX, 0.86, holeZ); UG.scene.add(rail);
  UG.lantern(8.45, 1.9, 1.15, { lit: true, intensity: 0.9, s: 0.9 });

  /* ---- racks ---- */
  const bottleGeoV = new T.LatheGeometry([[0, 0], [.036, 0], [.038, .02], [.038, .19], [.032, .225], [.017, .265], [.017, .31], [.021, .316], [.021, .33], [0, .33]].map(p => new T.Vector2(p[0], p[1])), 10);
  const bottleMat = new T.MeshStandardMaterial({ color: 0xffffff, roughness: 0.38, metalness: 0.1 }); bottleMat.envMapIntensity = 0.5;
  const bcolors = [0x1c3a24, 0x2a2a1a, 0x3a2410, 0x14301c, 0x241418, 0x30401c, 0x403018].map(c => new T.Color(c));
  function rackBottles(n, place, geoRot) {
    const g = bottleGeoV.clone(); g.applyMatrix4(geoRot); const im = new T.InstancedMesh(g, bottleMat, n); const m = new T.Matrix4(), col = new T.Color();
    for (let i = 0; i < n; i++) { place(i, m); im.setMatrixAt(i, m); col.copy(bcolors[(Math.random() * bcolors.length) | 0]).multiplyScalar(0.55 + Math.random() * 0.7).convertSRGBToLinear(); im.setColorAt(i, col); }
    im.castShadow = true; im.receiveShadow = true; UG.scene.add(im); return im;
  }
  // north rack: x 1.9..4.5, bottles point south (+z)
  const rotZ = new T.Matrix4().makeRotationX(Math.PI / 2);
  UG.boxAt(1.9, 0, 0.0, 4.5, 2.0, 0.04, oak, { cast: false });
  for (let r = 0; r <= 14; r++) UG.boxAt(1.9, 0.04 + r * 0.135, 0.04, 4.5, 0.06 + r * 0.135, 0.42, oak);
  for (let c = 0; c <= 5; c++) UG.boxAt(1.9 + c * 0.52 - (c === 5 ? 0.03 : 0), 0.04, 0.04, 1.93 + c * 0.52 - (c === 5 ? 0.03 : 0), 1.95, 0.42, oak);
  let k = 0; const cells = []; for (let r = 0; r < 14; r++) for (let c = 0; c < 20; c++) cells.push([c, r]);
  rackBottles(cells.length, (i, m) => { const [c, r] = cells[i]; m.makeTranslation(1.97 + c * 0.128, 0.1 + r * 0.135 + 0.038, 0.06 + (Math.random() < 0.15 ? 0.04 : 0)); }, rotZ);
  // west rack: x 0..0.5, z 1.8..3.4, bottles point east (+x)
  const rotX = new T.Matrix4().makeRotationZ(-Math.PI / 2);
  for (let r = 0; r <= 13; r++) UG.boxAt(0.04, 0.04 + r * 0.135, 1.8, 0.42, 0.06 + r * 0.135, 3.4, oak);
  for (let c = 0; c <= 3; c++) UG.boxAt(0.04, 0.04, 1.8 + c * 0.53, 0.42, 1.9, 1.83 + c * 0.53, oak);
  const wc = []; for (let r = 0; r < 13; r++) for (let c = 0; c < 12; c++) wc.push([c, r]);
  rackBottles(wc.length, (i, m) => { const [c, r] = wc[i]; m.makeTranslation(0.06, 0.1 + r * 0.135 + 0.038, 1.87 + c * 0.128); }, rotX);
  UG.boxAt(0.04, 1.9, 1.8, 0.42, 1.96, 3.4, oak);

  /* ---- casks ---- */
  function caskGeo() { const pts = []; const L = 1.05, R = 0.54, r0 = 0.46; for (let i = 0; i <= 12; i++) { const t = i / 12, y = (t - .5) * L, rr = r0 + (R - r0) * (1 - Math.pow((t - .5) * 2, 2)); pts.push(new T.Vector2(rr, y)); } const g = new T.LatheGeometry(pts, 24); g.rotateX(Math.PI / 2); return g; }
  const cg = caskGeo(), caskMat = UG.mat('dark', { color: 0x9a7a58, tile: 0.8 });
  const caskX = [1.17, 2.47, 3.77, 5.07], casks = [];
  function chalk(txt, w) { const c = UG.canvas(256, 256), x = c.getContext('2d'); x.fillStyle = '#6a4c30'; x.fillRect(0, 0, 256, 256); for (let i = 0; i < 24; i++) { x.fillStyle = `rgba(30,18,8,${Math.random() * .3})`; x.fillRect(0, i * 11, 256, 3 + Math.random() * 3); } x.fillStyle = 'rgba(240,235,220,.85)'; x.font = '32px "Hand","Segoe Script",cursive'; x.textAlign = 'center'; txt.forEach((l, i) => x.fillText(l, 128, 120 + i * 40)); return UG.canvasTex(c); }
  const heads = [['FOG', "'47"], ['MOON', 'HALF'], null, ['SLOE', 'NEW']];
  caskX.forEach((cx, i) => {
    const grp = UG.group(cx, 0, 4.2); const cask = new T.Mesh(cg, caskMat); cask.position.y = 0.58; cask.castShadow = cask.receiveShadow = true; grp.add(cask);
    // heads and hoops (axis is z, head facing north at -z)
    const head = new T.Mesh(new T.CircleGeometry(0.46, 24), new T.MeshStandardMaterial({ map: heads[i] ? chalk(heads[i]) : null, color: heads[i] ? 0xffffff : 0x8a6c4a, roughness: .9 })); head.position.set(0, 0.58, -0.53); head.rotation.y = Math.PI; head.name = 'head'; grp.add(head);
    for (const z of [-0.4, -0.22, 0.22, 0.4]) { const h = new T.Mesh(new T.TorusGeometry(0.5 + (0.54 - 0.46) * (1 - Math.pow(z / 0.525, 2)) - 0.012, 0.016, 6, 28), iron); h.position.set(0, 0.58, z); grp.add(h); }
    UG.box(0.9, 0.12, 0.14, oak, 0, 0.06, -0.3, { parent: grp }); UG.box(0.9, 0.12, 0.14, oak, 0, 0.06, 0.3, { parent: grp });
    const tap = UG.cyl(0.02, 0.02, 0.14, 6, brass, 0.12, 0.38, -0.56, { parent: grp, rx: Math.PI / 2 }); casks[i] = grp;
    if (i !== 1) UG.colliderRound(cx, 4.2, 0.55);
  });
  // cask 3 has a painted face
  const faceCanvas = UG.canvas(256, 256), fx = faceCanvas.getContext('2d'); fx.fillStyle = '#7a5c3c'; fx.fillRect(0, 0, 256, 256); fx.fillStyle = '#e8dcc4'; fx.beginPath(); fx.arc(128, 128, 90, 0, 7); fx.fill(); fx.fillStyle = '#2a1d14'; fx.beginPath(); fx.arc(98, 108, 9, 0, 7); fx.arc(158, 108, 9, 0, 7); fx.fill(); fx.lineWidth = 7; fx.strokeStyle = '#2a1d14'; fx.beginPath(); fx.arc(128, 142, 40, .2, Math.PI - .2); fx.stroke(); fx.fillStyle = '#b84a3a'; fx.beginPath(); fx.arc(78, 138, 13, 0, 7); fx.arc(178, 138, 13, 0, 7); fx.fill(); fx.fillStyle = '#4a3020'; fx.beginPath(); fx.moveTo(88, 92); fx.quadraticCurveTo(128, 70, 168, 92); fx.lineTo(168, 98); fx.quadraticCurveTo(128, 80, 88, 98); fx.fill();
  casks[2].getObjectByName('head').material.map = UG.canvasTex(faceCanvas);
  casks[2].getObjectByName('head').material.needsUpdate = true;
  UG.act({ id: 'face', pos: [3.77, 1.1, 3.62], label: 'Look at the cask with the painted face', reach: 2.4, fn: () => { UG.found('face', 'Somebody painted a cheerful face on this cask, long ago, with a very small moustache.'); UG.note('It looks pleased to see you.', 3800); } });
  // an iron hook with a lantern and a few candle stubs on the casks
  UG.candle(1.17, 1.12, 4.0, { h: 0.09, intensity: 0.9 }); UG.candle(5.07, 1.12, 4.0, { h: 0.06, intensity: 0.8 });
  UG.cyl(0.05, 0.05, 0.02, 10, brass, 1.17, 1.108, 4.0, { cast: false }); UG.cyl(0.05, 0.05, 0.02, 10, brass, 5.07, 1.108, 4.0, { cast: false });

  /* ---- the knocking cask (cask 2) and the little vintage alcove behind it ---- */
  const knock = { n: 0, open: false };
  const al = { x0: 1.92, x1: 3.0, z1: 6.5 };
  UG.boxAt(al.x0 - 0.35, 0, 5.0, al.x0, 2.0, al.z1 + 0.35, brickMat, { cast: false }); UG.boxAt(al.x1, 0, 5.0, al.x1 + 0.35, 2.0, al.z1 + 0.35, brickMat, { cast: false }); UG.boxAt(al.x0 - 0.35, 0, al.z1, al.x1 + 0.35, 2.0, al.z1 + 0.35, brickMat, { cast: false });
  UG.boxAt(al.x0 - 0.35, 1.5, 4.95, al.x1 + 0.35, 2.0, al.z1 + 0.35, brickMat, { cast: false });
  UG.floorPlane(1.1, 1.5, floorMat, 2.46, 0.0, 5.75);
  const alc = UG.group(0, 0, 0);
  for (let s = 0; s < 3; s++) { UG.boxAt(al.x0 + 0.03, 0.55 + s * 0.38, 5.9, al.x0 + 0.3, 0.58 + s * 0.38, al.z1 - 0.02, oak, { parent: alc }); UG.boxAt(al.x1 - 0.3, 0.55 + s * 0.38, 5.9, al.x1 - 0.03, 0.58 + s * 0.38, al.z1 - 0.02, oak, { parent: alc }); }
  const tinyGeo = new T.LatheGeometry([[0, 0], [.022, 0], [.024, .01], [.024, .11], [.018, .13], [.01, .15], [.01, .18], [0, .18]].map(p => new T.Vector2(p[0], p[1])), 8); tinyGeo.rotateZ(-Math.PI / 2);
  const tiny = new T.InstancedMesh(tinyGeo, bottleMat, 36), mm = new T.Matrix4(), cc = new T.Color(); let ti = 0;
  for (let s = 0; s < 3; s++) for (let j = 0; j < 6; j++) { for (const side of [0, 1]) { mm.makeTranslation(side ? al.x1 - 0.28 : al.x0 + 0.05, 0.58 + s * 0.38 + 0.024, 5.95 + j * 0.09); if (side) mm.multiply(new T.Matrix4().makeRotationY(Math.PI)); tiny.setMatrixAt(ti, mm); cc.copy(bcolors[(Math.random() * 7) | 0]).multiplyScalar(0.9 + Math.random() * .8).convertSRGBToLinear(); tiny.setColorAt(ti++, cc); } }
  UG.scene.add(tiny);
  UG.box(0.42, 0.78, 0.42, UG.mat('stone', { color: 0x938a7e }), 2.46, 0.39, 6.1, { parent: alc });
  const founding = new T.Group(); founding.position.set(2.46, 0.78, 6.1); const fb = new T.Mesh(new T.LatheGeometry([[0, 0], [.06, 0], [.065, .03], [.065, .26], [.05, .31], [.026, .37], [.026, .44], [0, .44]].map(p => new T.Vector2(p[0], p[1])), 14), new T.MeshStandardMaterial({ color: 0x14100c, roughness: .35, metalness: .2 })); fb.castShadow = true; founding.add(fb);
  const wax = new T.Mesh(new T.CylinderGeometry(.03, .026, .08, 10), UG.flat(0x7a1e1e, .5)); wax.position.y = .42; founding.add(wax);
  // thick dust on the shoulders
  const dustc = new T.Mesh(new T.CylinderGeometry(.062, .066, .02, 14), UG.flat(0x8c8678, 1)); dustc.position.y = .285; founding.add(dustc); UG.scene.add(founding);
  const alcCandle = UG.candle(2.7, 0.78, 6.15, { h: 0.1, intensity: 0.9, on: false });
  const alcLight = UG.source({ p: new T.Vector3(2.46, 1.4, 5.8), color: 0xffa860, intensity: 0.0, dist: 3, on: false });
  const alcCol = UG.collider(al.x0, 5.0, al.x1, 5.2); alcCol.on = false;
  UG.act({ id: 'founding', pos: [2.46, 1.1, 6.1], label: 'Look at the old bottle', reach: 1.8, enabled: false, fn: () => {
    UG.found('founding', 'Four hundred years old, and still sealed. Somebody has been dusting around it, never on it.');
    UG.page('<p class="date">A label, hand-lettered, the ink gone brown</p><p><i>The Founding Vintage.</i></p><p>Pressed the first autumn, before there was a roof. To be opened when the last of the three comes home, and not before.</p><p class="date">Underneath, in a newer hand: "Not yet. — H.F." and, newer still, in pencil, "Soon?"</p>'); } });
  const kcask = casks[1];
  const kmoth = UG.moth(2.47, 1.25, 4.05, 0.28);
  const hollow = UG.act({ id: 'cask-knock', pos: [2.47, 0.8, 3.65], label: 'Knock on the cask', reach: 2.3, fn: () => {
    if (knock.open) return;
    knock.n++; UG.synth.knock(330, 0.5); kmoth.scare = 1.2;
    setTimeout(() => { UG.synth.knock(520, 0.18); }, 560);
    UG.note('<i>knock knock</i>… something knocks back, very softly.', 3600);
    if (knock.n >= 2) { knock.open = true; hollow.enabled = false; openAlcove(); }
  } });
  [1.17, 3.77, 5.07].forEach((cx, i) => UG.act({ id: 'cask-knock-' + i, pos: [cx, 0.8, 3.65], label: 'Knock on the cask', reach: 2.2, fn: () => { UG.synth.knock(120 + i * 12, 0.55); UG.note('<i>thud</i>. Full, and glad of it.', 2600); } }));
  function openAlcove() {
    UG.synth.scrape(1.6, 90, 180, 0.4); setTimeout(() => UG.sfx('castle/beam_creak_1', { volume: .5 }), 300);
    UG.anim(2.8, 'io2', t => { kcask.position.z = 4.2 - t * 1.3; kcask.rotation.y = t * 0.35; }, () => {
      UG.colliderRound(2.47 + 0.1, 2.9, 0.55); const c = alcCol; c.on = false; UG.walkRect(2.0, 4.6, 2.95, 6.3); UG.found('knock', 'The cask rolls aside on hidden runners. Behind it, a tiny room of bottles, lit by a single candle.');
      alcCandle.set(true); alcLight.kt = 1; alcLight.intensity = 1.0; alcLight.on = true;
      UG.acts.find(a => a.id === 'founding').enabled = true;
    });
  }
  UG.act({ id: 'tiny-vintages', pos: [2.46, 1.0, 5.8], label: 'Read the tiny labels', reach: 1.6, enabled: true, show: () => knock.open, fn: () => {
    UG.page('<p class="date">The little shelves</p><ul><li>Hearth, the summer after the long frost</li><li>First snow, bottled warm</li><li>A rather good Tuesday</li><li>Whatever Mother Hesketh was humming that year</li><li>Rain on the roof, nineteen pages in</li></ul><p>None of them is labelled with a price. Each has a tiny cork, and a smaller note: <i>for sharing</i>.</p>'); } });

  /* ---- the cask-head table, stools, things on it ---- */
  const tx = 5.8, tz = 2.0;
  const tg = UG.group(tx, 0, tz);
  UG.cyl(0.5, 0.5, 0.06, 28, dark, 0, 0.74, 0, { parent: tg }); UG.cyl(0.36, 0.4, 0.7, 20, caskMat, 0, 0.35, 0, { parent: tg });
  const rim = new T.Mesh(new T.TorusGeometry(0.5, 0.012, 6, 36), iron); rim.rotation.x = Math.PI / 2; rim.position.y = 0.74; tg.add(rim);
  UG.colliderRound(tx, tz, 0.62);
  // tabletop things: two glasses, fused candle stubs, corks, the tasting note, the cellar book
  const glassMat = UG.glass(0x9ab0a8, 0.4);
  const glass = [];
  for (let i = 0; i < 2; i++) { const gg = new T.Mesh(new T.LatheGeometry([[0, 0], [.03, 0], [.005, .01], [.005, .07], [.04, .1], [.042, .17], [.038, .17], [.036, .105], [.0, .1]].map(p => new T.Vector2(p[0], p[1])), 14), glassMat); gg.position.set(tx + (i ? .18 : -.2), 0.77, tz + (i ? -.12 : .1)); UG.scene.add(gg); glass.push(gg); }
  const wine = new T.Mesh(new T.CylinderGeometry(0.034, 0.03, 0.04, 12), UG.flat(0x601020, 0.15, 0, { emissive: 0x000000 })); wine.position.set(tx - .2, 0.84, tz + .1); wine.visible = false; UG.scene.add(wine);
  const stubA = UG.candle(tx + 0.02, 0.77, tz - 0.02, { h: 0.045, intensity: 0.9, on: true, r: 0.02 }); UG.candle(tx - 0.05, 0.77, tz + 0.04, { h: 0.025, r: 0.016, on: false });
  stubA.set(true, true);
  const corkG = new T.CylinderGeometry(0.009, 0.008, 0.024, 6), corkM = UG.flat(0xb89870, .9), corks = new T.InstancedMesh(corkG, corkM, 40);
  for (let i = 0; i < 40; i++) { const a = Math.random() * 6.28, r = i < 10 ? Math.random() * .4 : 0.4 + Math.random() * 2.6, x = i < 10 ? tx + Math.cos(a) * r : 4.4 + Math.random() * 3, z = i < 10 ? tz + Math.sin(a) * r : 1.2 + Math.random() * 3; mm.makeRotationFromEuler(new T.Euler(Math.PI / 2, Math.random() * 3, 0)); mm.setPosition(x, i < 10 ? 0.775 : 0.012, z); if (i < 10 && Math.hypot(x - tx, z - tz) > .45) mm.setPosition(x, .012, z); corks.setMatrixAt(i, mm); }
  UG.scene.add(corks);
  const noteTex = UG.textTex(['TASTING NOTE', 'nose: rain on warm slate', 'palate: pears, a little', 'regret, then— '], 256, 256, { bg: '#e6d8b8', color: '#2a1d14' });
  const note = UG.box(0.17, 0.004, 0.22, new T.MeshStandardMaterial({ map: noteTex, roughness: .9 }), tx - 0.05, 0.775, tz + 0.27, { ry: 0.4, cast: false });
  UG.act({ id: 'tasting-note', pos: [tx - .05, .8, tz + .27], label: 'Read the half-finished tasting note', reach: 2.0, cone: 0.97, weight: 1.8, fn: () => UG.page('<p class="date">A tasting note, one corner stained with something purple</p><p>Nose: rain on warm slate. Palate: pears, a little woodsmoke, the feeling of being forgiven. Finish: long, and slightly embarrassed.</p><p>Verdict: I would drink this at the end of the world and be grateful to be asked, and also</p><p class="date">It stops there, as if a cask knocked.</p>') });
  const book = UG.box(0.19, 0.04, 0.25, UG.mat('leather', { color: 0x6a3a22 }), tx + 0.28, 0.795, tz + 0.18, { ry: -0.3, cast: false }); UG.box(0.01, 0.042, 0.25, UG.mat('brass'), tx + 0.205, 0.795, tz + .18, { ry: -0.3, cast: false });
  UG.act({ id: 'cellar-book', pos: [tx + .28, .8, tz + .18], label: 'Open the ink-stained cellar book', reach: 2.0, cone: 0.97, weight: 1.8, fn: () => UG.page('<p class="date">The Cellar Book, every bottle since the first, an ink stain across the cover</p><ul><li>Moonwine, third shelf. Do <i>not</i> drink during a storm. (We did.)</li><li>Fogberry cordial, left of the casks. Smells like a Tuesday morning.</li><li>"A wine that tastes like your best memory" — nobody agrees what it tastes like. That is the point.</li><li>One bottle, high on the west rack, is marked "for when she says yes". Nobody will tell me who wrote it.</li><li>Dorothea (spider): please do not disturb.</li></ul>') });
  UG.act({ id: 'dates', pos: [tx, .76, tz - .3], label: 'Read what is carved in the table', reach: 2.0, fn: () => { UG.found('dates', 'Dates, carved around the rim of the table, each with a pair of initials.'); UG.page('<p class="date">Carved round the rim of the cask head</p><ul><li>12 Thaw — R. &amp; S. (a good year)</li><li>The first snow of 311 — T.</li><li>"We came down here to talk and stayed all night" — A.W.</li><li>last Michaelmas — E. (very small, newest)</li></ul>'); } });
  // two stools, pushed aside; pull them up
  const stools = [0, 1].map(i => { const s = UG.group(i ? 6.9 : 6.7, 0, i ? 3.9 : 0.6); UG.cyl(0.19, 0.17, 0.06, 16, dark, 0, 0.52, 0, { parent: s }); [0, 1, 2].forEach(j => { const a = j * 2.1; UG.cyl(.018, .014, .5, 6, oak, Math.cos(a) * .11, .25, Math.sin(a) * .11, { parent: s, rz: Math.cos(a) * .12, rx: -Math.sin(a) * .12 }); }); return s; });
  stools[0].rotation.y = 0.5;
  const stoolPos = [[tx, tz - 0.78], [tx + 0.1, tz + 0.78]], stoolHome = stools.map(s => s.position.clone()); let pulled = false;
  const stoolAct = UG.act({ id: 'stools', pos: [tx, 0.9, tz + 0.5], label: () => pulled ? 'Push the stools back' : 'Pull up the stools for two', reach: 2.0, cone: 0.5, weight: 1.2, fn: () => {
    pulled = !pulled; UG.synth.scrape(0.8, 200, 320, 0.2);
    stools.forEach((s, i) => { const a = s.position.clone(), b = pulled ? new T.Vector3(stoolPos[i][0], 0, stoolPos[i][1]) : stoolHome[i]; UG.anim(1.1, 'io2', t => { s.position.lerpVectors(a, b, t); s.rotation.y += 0.01; }); });
    if (pulled) UG.note('Two stools, one table, one candle. It looks much better this way.', 4200); } });

  /* ---- chandelier (iron, from a ship): lower on its rope, light it ---- */
  const chan = UG.group(tx, 2.05, tz), cand = [], ringG = new T.Mesh(new T.TorusGeometry(0.34, 0.018, 8, 28), iron); ringG.rotation.x = Math.PI / 2; chan.add(ringG);
  const ring2 = new T.Mesh(new T.TorusGeometry(0.16, 0.012, 6, 20), iron); ring2.rotation.x = Math.PI / 2; ring2.position.y = 0.05; chan.add(ring2);
  for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + 0.4; UG.cyl(.006, .006, .55, 4, iron, Math.cos(a) * .17, .27, Math.sin(a) * .17, { parent: chan, cast: false, rz: Math.cos(a) * .55, rx: -Math.sin(a) * .55 }); }
  for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3; const c = UG.candle(Math.cos(a) * 0.34, 0.018, Math.sin(a) * 0.34, { parent: chan, h: 0.14, intensity: 0.9, on: false }); cand.push(c); UG.cyl(.026, .02, .02, 8, iron, Math.cos(a) * .34, .01, Math.sin(a) * .34, { parent: chan, cast: false }); }
  const rope = UG.cyl(0.011, 0.011, 1, 6, UG.flat(0x6a5238, 1), tx, 2.3, tz, { cast: false });
  UG.cyl(0.03, 0.03, 0.04, 10, iron, tx, springY + rise * 0.98, tz, { cast: false });
  const chanState = { y: 2.0, lowered: false, lit: false };
  function setChan(y) { chanState.y = y; chan.position.y = y; const top = springY + rise * 0.97; rope.scale.y = top - y - .05; rope.position.y = (top + y) / 2; rope.scale.y = Math.max(0.05, top - y - 0.05); rope.geometry.dispose(); rope.geometry = new T.CylinderGeometry(0.011, 0.011, 1, 6); }
  setChan(2.0); rope.geometry = new T.CylinderGeometry(0.011, 0.011, 1, 6);
  UG.tick(() => { chan.rotation.y = Math.sin(UG.S.time * 0.4) * 0.02; });
  UG.act({ id: 'chandelier-rope', obj: chan, dy: -0.3, label: () => chanState.lowered ? 'Haul the chandelier back up' : 'Lower the chandelier on its rope', reach: 3.2, cone: 0.6, weight: 1.5, fn: () => {
    chanState.lowered = !chanState.lowered; UG.sfx('castle/beam_creak_2', { volume: .35 }); UG.synth.scrape(1.4, 80, 140, 0.18);
    const y0 = chanState.y, y1 = chanState.lowered ? 1.25 : 2.0; UG.anim(1.7, 'io2', t => setChan(lerp(y0, y1, t))); } });
  UG.act({ id: 'chandelier-candles', obj: chan, dy: 0.1, label: () => chanState.lit ? 'Snuff the chandelier candles' : 'Light the chandelier candles', reach: 2.4, show: () => chanState.lowered, weight: 1.3, fn: () => {
    chanState.lit = !chanState.lit; cand.forEach((c, i) => setTimeout(() => c.set(chanState.lit), i * 260)); if (chanState.lit) { UG.sfx('candle/match_strike', { volume: .5 }); UG.note('The whole cellar turns gold, and the bottles start to glitter.', 4200); } } });
  const lerp = UG.lerp;

  /* ---- little shelf of magical vintages ---- */
  const shelf = UG.group(6.9, 0, 4.55);
  UG.boxAt(6.35, 0.95, 4.3, 7.65, 0.99, 4.85, oak); UG.boxAt(6.35, 0.0, 4.3, 6.42, 0.95, 4.85, oak); UG.boxAt(7.58, 0.0, 4.3, 7.65, 0.95, 4.85, oak);
  UG.boxAt(6.35, 0.45, 4.3, 7.65, 0.49, 4.85, oak);
  function special(id, x, y, z, color, label, glow, text, tasteLine) {
    const g = new T.Group(); g.position.set(x, y, z); const b = new T.Mesh(bottleGeoV, new T.MeshStandardMaterial({ color, roughness: .2, metalness: .1, emissive: glow || 0x000000, emissiveIntensity: glow ? 0.55 : 0 })); b.scale.set(1.15, 1.15, 1.15); b.castShadow = true; g.add(b);
    const lab = new T.Mesh(new T.PlaneGeometry(0.075, 0.1), new T.MeshStandardMaterial({ map: UG.textTex(label, 128, 160, { bg: '#e6d8b8', font: '24px "Hand","Segoe Script",cursive' }), roughness: 1 })); lab.position.set(0, 0.14, 0.049); g.add(lab); UG.scene.add(g);
    UG.act({ id: 'bottle-' + id, obj: g, dy: 0.2, label: 'Look at the ' + label[0].toLowerCase() + ' bottle', reach: 2.0, fn: () => {
      UG.page(text, { buttons: tasteLine ? [{ label: 'Pour a very small glass', fn: () => taste(id, glow, tasteLine) }] : [] }); } });
    return g;
  }
  function taste(id, glow, line) { UG.sfx('tea/tea_pour', { volume: .5 }); setTimeout(() => UG.sfx('tea/cup_clink_1', { volume: .5 }), 900); wine.visible = true; wine.material.color.setHex(glow || 0x601020); wine.material.emissive.setHex(glow || 0); wine.material.emissiveIntensity = glow ? 1 : 0.1; UG.synth.chime([392, 523, 659], 0.08, 3); setTimeout(() => { if (id === 'moon') UG.found('moon', line); else UG.note(line, 7000); }, 800); }
  special('moon', 6.6, 0.99, 4.58, 0x4060a0, ['Moon-', 'wine'], 0x6a90ff, '<p class="date">A label that is slightly brighter than the room</p><p><b>Moonwine.</b> Made, the cellar book says, "from grapes that only ripen on the nights you were not supposed to be awake".</p><p>The bottle gives off a faint blue glow, enough to read by if you do not need to read very much.</p>', 'It tastes like standing on a cold hill and being very glad someone is waiting at the bottom.');
  special('fog', 7.0, 0.99, 4.58, 0x4a2858, ['Fogberry', 'cordial'], 0x7a3a90, '<p class="date">The label is damp, though the bottle is dry</p><p><b>Fogberry cordial.</b> Smells like a Tuesday morning when the world is quiet. Drink slowly. It is better at the end of a grey week.</p>', 'Blackcurrant, salt, and the first warm minute of a bath. You sigh without meaning to.');
  special('memory', 7.4, 0.99, 4.58, 0x8a5a20, ['Best', 'memory'], 0xffb040, '<p class="date">No label at all, until you look closely</p><p><b>"A wine that tastes like your best memory."</b> Nobody agrees what it tastes like. The cellar book has forty-one different guesses, all crossed out.</p>', 'You can taste it before you work out what it is: someone laughing in a doorway, and the light behind them.');
  special('yes', 6.9, 0.49, 4.55, 0x1e2a1a, ['for when', 'she says', 'yes'], 0, '<p class="date">A small card, tied on with kitchen string</p><p><i>for when she says yes</i></p><p>The ink is old. The bottle is very clean. Whoever bought it has been bringing it down here for years to make sure it is still good, and then putting it back.</p>', null);
  UG.act({ id: 'yes-found', pos: [6.9, 0.7, 4.55], label: 'Read the card on the green bottle', reach: 2.0, show: () => false, fn: () => {} });
  const yes = UG.acts.find(a => a.id === 'bottle-yes'); const yesFn = yes.fn; yes.fn = () => { UG.found('yes', 'A bottle waiting, patient and clean, for a particular answer.'); yesFn(); };

  /* ---- the grate: stormlight and a drip ---- */
  const sky = UG.box(0.7, 0.4, 0.04, UG.flat(0xaabbd0, 1, 0, { emissive: 0xaabbd0, ei: 0.7 }), 5.15, 1.65, -0.5, { cast: false, receive: false });
  for (let i = 0; i < 5; i++) UG.cyl(.008, .008, .4, 5, iron, 4.9 + i * 0.12, 1.65, 0.04, { cast: false });
  UG.box(0.9, 0.04, 0.4, UG.mat('stone', { color: 0x7a7268 }), 5.15, 1.45, -0.15, { cast: false });
  const grateLight = new T.SpotLight(0xb8c8e8, 0, 8, 0.7, 0.6, 1); grateLight.position.set(5.15, 1.7, 0.1); grateLight.target.position.set(5.5, 0, 2.2); UG.scene.add(grateLight, grateLight.target);
  UG.shaft(5.15, 1.7, 0.1, 5.7, 0.05, 2.3, 0.3, 0.7, 0xb8c8e8, 0.12);
  UG.tick((dt, t) => { const gust = Math.max(0, Math.sin(t * 0.37) * Math.sin(t * 0.91 + 2)); const fl = 0.35 + 0.25 * gust + (Math.random() < 0.01 ? 1.2 : 0); grateLight.intensity += (fl - grateLight.intensity) * Math.min(1, dt * 8); sky.material.emissiveIntensity = 0.4 + grateLight.intensity * 0.6; });
  UG.drip(5.15, 1.44, 0.3, { every: 3.8, floorY: 0.02, vol: 0.15 });
  const puddle = new T.Mesh(new T.CircleGeometry(0.26, 20), new T.MeshStandardMaterial({ color: 0x0a0e12, roughness: 0.04, metalness: 0.5 })); puddle.rotation.x = -Math.PI / 2; puddle.position.set(5.15, 0.012, 0.3); UG.scene.add(puddle);
  UG.drip(3.6, 2.5, 3.05, { every: 6.5, floorY: 0.01, vol: 0.1 });

  /* ---- Dorothea ---- */
  const spider = UG.group(4.45, 2.0, 3.35), body = UG.sphere(0.014, UG.flat(0x15110e, .6), 0, 0, 0, { parent: spider, cast: false }); UG.sphere(0.009, UG.flat(0x15110e, .6), 0, 0.006, 0.015, { parent: spider, cast: false });
  for (let i = 0; i < 8; i++) { const s = i < 4 ? 1 : -1, a = (i % 4) * 0.5 - 0.7; const l = UG.cyl(.0012, .0012, .045, 3, UG.flat(0x15110e), s * .03, -.004, Math.sin(a) * .02, { parent: spider, cast: false }); l.rotation.z = s * 1.0; l.rotation.y = a * .5; }
  const thread = UG.cyl(0.0008, 0.0008, 1, 3, UG.flat(0xdad6cc, .5, 0, { opacity: .5 }), 4.45, 2.4, 3.35, { cast: false });
  const sp = { y: 2.0 }; UG.tick((dt, t) => { const y = sp.y + Math.sin(t * 0.5) * 0.04; spider.position.y = y; thread.scale.y = 2.52 - y - 0.0; thread.position.y = (2.52 + y) / 2; spider.rotation.y = t * 0.2; });
  UG.act({ id: 'dorothea', obj: spider, label: 'Say hello to the spider', reach: 3.0, cone: 0.9, weight: 1.4, fn: () => {
    UG.found('dorothea', 'Dorothea has lived here for decades. She is harmless, and she is named, and she is a little shy.');
    UG.to(sp, 'y', 1.55, 1.8, 'io2'); setTimeout(() => UG.to(sp, 'y', 2.0, 3, 'io2'), 5200);
    UG.note('She lowers a hand\'s breadth, which is very polite, and waits to see what you will say.', 5600); } });

  /* ---- smaller things and mood ---- */
  UG.dust(0.5, 0.2, 0.5, 7.5, 2.4, 4.6, 120, { size: 0.03, opacity: 0.4 });
  UG.moth(5.8, 1.5, 2.0, 0.5); UG.moth(1.2, 1.8, 1.0, 0.3);
  const puddles = [[3.0, 0.012, 2.5]]; // a dark wet patch in the brick
  const wet = new T.Mesh(new T.CircleGeometry(0.4, 20), new T.MeshStandardMaterial({ color: 0x080a0c, roughness: 0.05, metalness: 0.4, transparent: true, opacity: 0.8 })); wet.rotation.x = -Math.PI / 2; wet.position.set(3.6, 0.011, 3.1); UG.scene.add(wet);
  // an old lantern hook and a coil of rope on the east pier; an iron-banded chest
  UG.box(0.9, 0.5, 0.55, UG.mat('plank', { color: 0x7a6048 }), 7.2, 0.25, 0.45, { ry: 0.05 }); UG.box(0.92, 0.04, 0.56, iron, 7.2, 0.5, 0.45); UG.box(0.04, 0.5, 0.56, iron, 6.9, 0.25, 0.45); UG.box(0.04, 0.5, 0.56, iron, 7.5, 0.25, 0.45);
  UG.collider(6.7, 0.1, 7.7, 0.8);
  UG.act({ id: 'chest', pos: [7.2, 0.5, 0.45], label: 'Try the chest', reach: 1.8, fn: () => UG.note('Locked, and warm to the touch, like a sleeping animal. The key is probably not in the cellar.', 4800) });
  // the north steps: climb / and the spiral stair down
  UG.act({ id: 'steps-up', pos: [1.1, 1.0, -0.4], label: 'Climb the steps to the pantry', reach: 2.4, cone: 0.4, fn: () => UG.leaveTo('../kitchen/index.html?from=cellar', 'The pantry door at the top will not budge. Something heavy is sitting against it on the other side; the kitchen must not be open yet.') });
  UG.act({ id: 'spiral-down', pos: [holeX, 0.4, holeZ], label: 'Go down the spiral stair to the archive', reach: 2.0, cone: 0.2, fn: () => UG.leaveTo('../dungeon-archive/index.html?from=cellar', 'The stair down is blocked by a pile of fallen scrolls.') });
  UG.act({ id: 'lintel', pos: [8.2, 1.8, 2.0], label: 'Duck under the low arch', reach: 0.1, show: () => false, fn: () => {} });
}
})();
