// Wrenhaven pipe ritual: pick a magical plant, grind it, pack the pipe, strike a match, light it, then lie back and smoke.
// A self-contained classic script any three.js room can call (r128 global build, also fine under the 0.170 shim).
//
//   const ritual = PipeRitual.create(THREE, { scene, camera, dom: renderer.domElement, at: { x, y, z, yaw } });
//   ritual.update(dt)        // once per frame, after the room has placed the camera and before renderer.render
//   ritual.start()           // sit down to the tray; ritual.stop() sets everything down again
//   PipeRitual.forWing(E, { at: {...} })   // Wing kit rooms: wires update, the "sit down" prompt, notes and sound
//
// What it builds: ritual.group (the still set: table, tray, six potted plants; safe to hand to ViewStream as a zone)
// and ritual.live (everything that moves or glows; flagged userData.noStream). Options, hooks and the plant table are
// described in PIPE-RITUAL.md. The herb is a fictional magical one; the helpers (Elenwë and Wynn the ghost) are adults and the scene stays cozy.
(function (root) {
'use strict';

// ---------------------------------------------------------------------------------------------- plants and blends
// Blend names, colours, shapes and moods follow design bible section "The pipe".
const HERBS = {
  moth_orchid: { leaf: 0x55704a,  name: 'Moth orchid', blend: 'Lavender-moss', mood: 'Calm', color: 0xb48cff, glow: 0xe2d2ff, shape: 'moth',
    effect: 'Violet moths. The smoke lingers and the room slows down.', model: ['periwinkle_plant', 'periwinkle_plant_03_LOD0'],
    notes: [220, 277.2, 329.6], draws: 10, linger: 1.8, lung: 1, drift: 0.55 },
  hearthroot: { leaf: 0x6f7a3a,  name: 'Hearthroot', blend: 'Sage-and-ember', mood: 'Warmth', color: 0xffc04a, glow: 0xffe2a0, shape: 'flame',
    effect: 'Gold flames and stars. The bowl burns longer and the room glows warm.', model: ['flower_gazania', 'flower_gazania_c_LOD0'],
    notes: [196, 246.9, 293.7], draws: 14, linger: 1, lung: 1, drift: 1, warm: 1 },
  cloudmint: { leaf: 0x7fae8c,  name: 'Cloudmint', blend: 'Cloudmint', mood: 'Refreshing', color: 0xbfe6ff, glow: 0xf0faff, shape: 'cloud',
    effect: 'Little clouds that drizzle, and bubbles. Deeper breaths, never a cough.', model: ['nettle_plant', 'nettle_plant_tall_a_LOD0'],
    notes: [261.6, 392, 523.3], draws: 10, linger: 1.2, lung: 1.6, drift: 1, bubbles: 1, noCough: 1 },
  firefly_fern: { leaf: 0x3f6b35,  name: 'Firefly fern', blend: 'Firefly', mood: 'Joy', color: 0xffa83c, glow: 0xffe9a8, shape: 'firefly',
    effect: 'Amber smoke full of fireflies. Tap one and it sings.', model: ['fern_02', 'fern_02_d'],
    notes: [293.7, 370, 440], draws: 10, linger: 1, lung: 1, drift: 1.1 },
  duskrose: { leaf: 0x4e5f3a,  name: 'Duskrose', blend: 'Duskrose', mood: 'Romantic', color: 0xff6f9c, glow: 0xffc6d8, shape: 'heart',
    effect: 'Rose smoke, hearts and falling petals.', model: ['flower_ursinia', 'flower_ursinia_c_LOD0'], tint: [1.25, 0.5, 0.72],
    notes: [233.1, 293.7, 349.2], draws: 10, linger: 1.3, lung: 1, drift: 0.8 },
  starthistle: { leaf: 0x5a7068,  name: 'Starthistle', blend: 'Starthistle', mood: 'Wonder', color: 0x4f7dff, glow: 0xd4e2ff, shape: 'constellation',
    effect: 'Deep blue smoke that draws constellations. The room dims to watch.', model: ['flower_empodium', 'flower_empodium_a_LOD0'], tint: [0.7, 0.85, 1.5],
    notes: [174.6, 261.6, 392], draws: 10, linger: 1.4, lung: 1, drift: 0.7, dim: 1 },
};
const ORDER = ['moth_orchid', 'hearthroot', 'cloudmint', 'firefly_fern', 'duskrose', 'starthistle'];

const LINES = {
  elenwe: {
    grind: ['Give it here, dear. A small turning spell, and no one need know I cheated.', 'Allow me. The mill and I have an understanding.'],
    match: ['Hold still. I have lit ten thousand candles in this house.'],
    hold: ['Lie back. I shall mind the pipe, and you may mind the ceiling.', 'There. I have it. Breathe when you are ready.'],
    cough: ['[cough] It is stronger than it looks. [small laugh] It is always stronger than it looks.', '[cough] Every time. One would think two centuries taught a person something.', '[cough] Do not say a word.'],
    shape: ['Oh, look at that one. Let it stay a moment.', 'That one I should like to keep.'],
    done: ['Spent, and well spent. I shall tap it out.'],
    buzz: ['Mm. The ceiling has become very interesting. Has it always had that crack? [giggle]', 'I feel like a warm cat. Do not make me move.', '[giggle] Everything is slightly funny. Even the kettle. Especially the kettle.', 'I have quite forgotten what I was going to be dignified about.'],
    giggle: ['[snort] Oh no, I snorted. Nobody saw that.', '[giggle] Stop it, you are making it worse.'],
  },
  wynn: {                     // the gentle ghost archivist: polite, nostalgic, melancholy-sweet
    grind: ['May I? I ground ink for the archive for forty years. Herbs are kinder to the wrists.', 'Let me turn it. It is pleasant to be useful with one\'s hands again.'],
    match: ['Allow me. I have not held a flame in two hundred years, and I do miss it.'],
    hold: ['Rest your arms. I shall hold it steady. I have nowhere else to be.', 'I have it. It weighs nothing at all, to me.'],
    puff: ['I cannot truly draw on it, you know. But I may borrow a little of the smoke. There.', 'We made rings like that behind the scroll racks, once.'],
    tease: ['A hundred and twenty years, and not once without coughing.', 'She did precisely that the first time, too. I was there.'],
    shape: ['Oh. How lovely. Let it drift.', 'We had nothing like that in my day.'],
    done: ['All ash now. It was a good bowl.'],
    buzz: ['Oh. Oh, I am floating. More than usual, I mean. [giggle]', 'My hands are very funny. Look at them. There are two of them.', 'Two hundred years and I have never been this comfortable. Do not tell the archive.', '[giggle] I forgot what I was saying. It was a lovely thing.'],
    giggle: ['[giggle] I am sorry, I cannot stop. It is the hands. It is always the hands.', '[soft snort] How undignified. I adore it.'],
  },
  juniper: {
    grind: ['Ooh, let me! I grind tea leaves all day, this is nothing!', 'Mine! I love the crunchy part!'],
    match: ['One match, coming up! Mind your eyebrows!', 'I\'ll strike it! Stand back, well, lie back!'],
    hold: ['Hands behind your head, go on! I\'ve got it.', 'My turn to hold it! Say when!'],
    puff: ['See? A perfect ring! Elenwë, did you see?', 'Tiny puff, tidy ring. That\'s how it\'s done!'],
    tease: ['Every single time!', 'She never learns! I love it!'],
    shape: ['Make another! A bigger one!', 'Oh, that\'s the best one yet!'],
    done: ['All gone! That was a good bowl.'],
    buzz: ['Hee. Everything is soft and my nose is tingly!', 'I could nap on a teapot right now. Do not test me.', '[giggle] Why is the steam so funny?'],
    giggle: ['[giggle] Stop, my cheeks hurt!'],
  },
};

// ---------------------------------------------------------------------------------------------- small helpers
const clamp = (v, a, b) => Math.max(a, Math.min(b, v)), lerp = (a, b, k) => a + (b - a) * k;
const smooth = k => k * k * (3 - 2 * k), rr = (a, b) => a + Math.random() * (b - a), pick = a => a[(Math.random() * a.length) | 0];
const TAU = Math.PI * 2;
function angLerp(a, b, k) { let d = (b - a) % TAU; if (d > Math.PI) d -= TAU; if (d < -Math.PI) d += TAU; return a + d * k; }

// outline points for the smoke shapes, in a unit square (x right, y up). b marks a bright glint.
function shapePts(kind) {
  const p = [];
  if (kind === 'heart') for (let i = 0; i < 44; i++) { const t = i / 44 * TAU; p.push({ x: 16 * Math.pow(Math.sin(t), 3) / 17, y: (13 * Math.cos(t) - 5 * Math.cos(2 * t) - 2 * Math.cos(3 * t) - Math.cos(4 * t)) / 17 + 0.15, b: i % 6 === 0 }); }
  else if (kind === 'star') for (let i = 0; i < 40; i++) { const s = i / 4, k = Math.floor(s), f = s - k, a0 = k * TAU / 10 + Math.PI / 2, a1 = (k + 1) * TAU / 10 + Math.PI / 2, r0 = k % 2 ? 0.42 : 1, r1 = k % 2 ? 1 : 0.42;
    p.push({ x: lerp(Math.cos(a0) * r0, Math.cos(a1) * r1, f), y: lerp(Math.sin(a0) * r0, Math.sin(a1) * r1, f), b: f === 0 && k % 2 === 0 }); }
  else if (kind === 'moth') for (let i = 0; i < 44; i++) { const t = i / 44 * TAU, r = Math.exp(Math.cos(t)) - 2 * Math.cos(4 * t); p.push({ x: Math.sin(t) * r / 3.2, y: Math.cos(t) * r / 3.2, b: i % 9 === 0, wing: 1 }); }
  else if (kind === 'flame') for (let i = 0; i < 38; i++) { const t = i / 38 * TAU; p.push({ x: 0.75 * Math.sin(t) * Math.pow(Math.sin(t / 2), 1.5), y: Math.cos(t) * 0.95, b: i % 7 === 0, lick: 1 }); }
  else if (kind === 'cloud') { const cs = [[-0.55, -0.05, 0.38], [-0.1, 0.18, 0.52], [0.45, 0.02, 0.42], [0, -0.12, 0.45]];
    for (const c of cs) for (let i = 0; i < 16; i++) { const a = i / 16 * TAU, x = c[0] + Math.cos(a) * c[2], y = Math.max(-0.42, c[1] + Math.sin(a) * c[2]);
      if (!cs.some(o => o !== c && Math.hypot(x - o[0], y - o[1]) < o[2] * 0.93)) p.push({ x, y: y * 0.8, b: false }); }
    for (let i = 0; i < 10; i++) p.push({ x: rr(-0.5, 0.5), y: rr(-0.2, 0.2), b: false, fill: 1 }); }
  else if (kind === 'ring') for (let i = 0; i < 36; i++) { const a = i / 36 * TAU; p.push({ x: Math.cos(a), y: Math.sin(a), b: false }); }
  else if (kind === 'firefly') for (let i = 0; i < 11; i++) p.push({ x: 0, y: 0, b: true, fly: [rr(0.5, 1.4), rr(0.5, 1.4), rr(0, TAU), rr(0, TAU), rr(0.4, 1)] });
  else if (kind === 'constellation') { const n = 6, nodes = []; for (let i = 0; i < n; i++) nodes.push([rr(-1, 1), rr(-0.7, 0.7)]); nodes.sort((a, b) => a[0] - b[0]);
    for (let i = 0; i < n; i++) { p.push({ x: nodes[i][0], y: nodes[i][1], b: true, node: 1 }); if (i < n - 1) for (let j = 1; j < 8; j++) p.push({ x: lerp(nodes[i][0], nodes[i + 1][0], j / 8), y: lerp(nodes[i][1], nodes[i + 1][1], j / 8), b: false, line: 1 }); } }
  return p;
}

// ---------------------------------------------------------------------------------------------- create
function create(T, o) {
  o = o || {};
  const scene = o.scene, camera = o.camera, dom = o.dom || document.body;
  const assets = o.assets || '../../assets/', web = o.web || '../';
  const at = Object.assign({ x: 0, y: 0.42, z: 0, yaw: 0 }, o.at || {});
  const coarse = typeof matchMedia === 'function' && matchMedia('(pointer:coarse)').matches;
  const companions = (o.companions || [{ id: 'elenwe', name: 'Elenwë', side: -1, color: 0xbfe8a8, helps: 'grind' }, { id: 'wynn', name: 'Wynn', side: 1, color: 0x9fd0ff, helps: 'match' }]).slice(0, 2);
  const V = (x, y, z) => new T.Vector3(x, y, z);
  const col = hex => new T.Color(hex).convertSRGBToLinear();
  const std = (c, p) => new T.MeshStandardMaterial(Object.assign({ color: c, roughness: 0.7, metalness: 0 }, p || {}));
  const mesh = (g, m, x, y, z, parent) => { const me = new T.Mesh(g, m); me.position.set(x || 0, y || 0, z || 0); me.receiveShadow = true; if (parent) parent.add(me); return me; };

  // ------------------------------------------------------------------ groups
  const G = new T.Group(), L = new T.Group(), H = new T.Group(), FX = new T.Group();
  G.name = 'pipe-ritual-set'; L.name = 'pipe-ritual-live'; FX.name = 'pipe-ritual-fx'; H.name = 'pipe-ritual-head';
  for (const g of [G, L]) { g.position.set(at.x, at.y, at.z); g.rotation.y = at.yaw; }
  L.userData.noStream = FX.userData.noStream = H.userData.noStream = true;
  (o.parent || scene).add(G); scene.add(L, FX, H);

  const mats = {
    walnut: std(0x3b2414, { roughness: 0.55 }), brass: std(0xb88a3a, { metalness: 1, roughness: 0.32 }), brassDark: std(0x8a6426, { metalness: 1, roughness: 0.45 }),
    terra: std(0xb5673f, { roughness: 0.9 }), soil: std(0x2a1d14, { roughness: 1 }), linen: std(0xe6dccb, { roughness: 1 }),
    matchWood: std(0xe0c9a0, { roughness: 0.9 }), matchHead: std(0x7a1f1a, { roughness: 0.8 }), dark: std(0x151210, { roughness: 1 }),
  };
  if (o.woodMaterial) mats.walnut = o.woodMaterial;
  if (o.clothMaterial) mats.linen = o.clothMaterial;

  // ------------------------------------------------------------------ the still set: table, tray, pots, plants
  const softTex = (() => { const c = document.createElement('canvas'); c.width = c.height = 64; const g = c.getContext('2d'), gr = g.createRadialGradient(32, 32, 0, 32, 32, 32);
    gr.addColorStop(0, 'rgba(255,255,255,1)'); gr.addColorStop(0.5, 'rgba(255,255,255,.35)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.fillRect(0, 0, 64, 64); return new T.CanvasTexture(c); })();
  const shadowMat = new T.MeshBasicMaterial({ map: softTex, color: 0x000000, transparent: true, opacity: 0.5, depthWrite: false });
  const blob = (w, d, x, y, z, parent, op) => { const m = mesh(new T.PlaneGeometry(w, d), op ? Object.assign(shadowMat.clone(), { opacity: op }) : shadowMat, x, y, z, parent); m.rotation.x = -Math.PI / 2; m.renderOrder = 1; return m; };
  const TW = 0.86, TD = 0.52;
  if (o.table !== false && at.y > 0.08) {
    mesh(new T.BoxGeometry(TW + 0.1, 0.035, TD + 0.1), mats.walnut, 0, -0.035, 0, G);
    for (const sx of [-1, 1]) for (const sz of [-1, 1]) mesh(new T.BoxGeometry(0.05, at.y - 0.05, 0.05), mats.walnut, sx * (TW / 2 - 0.02), -0.05 - (at.y - 0.05) / 2, sz * (TD / 2 - 0.02), G);
    blob(TW + 0.5, TD + 0.45, 0, -at.y + 0.004, 0, G, 0.55);
  }
  mesh(new T.BoxGeometry(TW, 0.014, TD), mats.walnut, 0, -0.007, 0, G);
  for (const s of [-1, 1]) { mesh(new T.BoxGeometry(TW, 0.022, 0.012), mats.walnut, 0, 0.011, s * (TD / 2 - 0.006), G); mesh(new T.BoxGeometry(0.012, 0.022, TD), mats.walnut, s * (TW / 2 - 0.006), 0.011, 0, G);
    const h = mesh(new T.TorusGeometry(0.035, 0.005, 8, 16, Math.PI), mats.brass, s * (TW / 2 + 0.002), 0.012, 0, G); h.rotation.set(Math.PI / 2, 0, s * Math.PI / 2 + Math.PI / 2); }
  const cloth = mesh(new T.PlaneGeometry(0.5, 0.26), mats.linen, 0.02, 0.0012, 0.09, G); cloth.rotation.x = -Math.PI / 2;

  const potProfile = [[0.001, 0], [0.03, 0], [0.034, 0.004], [0.046, 0.064], [0.05, 0.066], [0.05, 0.074], [0.044, 0.074], [0.042, 0.066]].map(p => new T.Vector2(p[0], p[1]));
  const potGeo = new T.LatheGeometry(potProfile, 20), soilGeo = new T.CircleGeometry(0.042, 16); soilGeo.rotateX(-Math.PI / 2);
  const pots = [];
  let loader = null;
  function loadGLB(url, ok, fail) {
    if (o.loadModel) return o.loadModel(url, ok, fail);
    if (!T.GLTFLoader) return fail();
    loader = loader || new T.GLTFLoader(); loader.load(url, gl => ok(gl.scene), undefined, fail);
  }
  // each plant has its own built shape, so the six pots never look alike, even when the scanned models cannot load (opened from disk, offline, slow)
  function fallbackSprig(herb) {
    const g = new T.Group(), DS = T.DoubleSide, leafM = std(herb.leaf || 0x4f7a45, { side: DS, roughness: 0.8 }), stemM = std(0x5d7a3e, { roughness: 0.9 });
    const glowM = std(herb.color, { side: DS, emissive: herb.color, emissiveIntensity: 0.3, roughness: 0.6 });
    const leaf = (r, x, y, z, rx, ry, sx, sy, m) => { const l = mesh(new T.CircleGeometry(r, 7), m || leafM, x, y, z, g); l.scale.set(sx || 1, sy || 0.5, 1); l.rotation.set(rx, ry, 0); return l; };
    const stem = (h, x, z, lean, ry) => { const st = mesh(new T.CylinderGeometry(0.0018, 0.0026, h, 5), stemM, x, h / 2, z, g); st.rotation.set(0, ry || 0, lean || 0); return st; };
    const tip = (x, y, z, r, m) => mesh(new T.SphereGeometry(r, 8, 6), m || glowM, x, y, z, g);
    switch (herb.shape) {
      case 'moth': for (let k = 0; k < 3; k++) { const a = k * 2.1, x = Math.cos(a) * 0.015, z = Math.sin(a) * 0.015, h = 0.1 + k * 0.025; stem(h, x, z, Math.cos(a) * 0.15);    // arching orchid stems with paired violet wings
          for (let j = 0; j < 2; j++) for (const sd of [-1, 1]) leaf(0.012, x + sd * 0.009, h - j * 0.022, z, -0.2, a + sd * 0.9, 1, 0.75, glowM); }
        for (let i = 0; i < 4; i++) leaf(0.03, 0, 0.008, 0, -1.35, i * 1.6, 0.45, 1); break;
      case 'flame': for (let i = 0; i < 9; i++) leaf(0.034, 0, 0.012, 0, -0.75, i * 0.7, 0.32, 1); for (let k = 0; k < 4; k++) { const a = k * 1.6; tip(Math.cos(a) * 0.018, 0.05 + k * 0.004, Math.sin(a) * 0.018, 0.009); }   // low rosette with ember buds
        tip(0, 0.012, 0, 0.018, std(0x9a2d1c, { roughness: 0.7 })); break;
      case 'cloud': stem(0.13, 0, 0); for (let i = 0; i < 6; i++) { const y = 0.03 + i * 0.019; for (const sd of [0, Math.PI]) leaf(0.016, 0, y, 0, -0.5, i * 1.57 + sd, 1, 0.9).translateZ(0.014); }   // paired round mint leaves
        for (let i = 0; i < 4; i++) tip(rr(-0.02, 0.02), 0.13 + rr(0, 0.02), rr(-0.02, 0.02), 0.008, std(0xe8f6ff, { transparent: true, opacity: 0.55, emissive: 0xbfe6ff, emissiveIntensity: 0.4 })); break;
      case 'firefly': for (let i = 0; i < 6; i++) { const a = i * 1.05, f = new T.Group(); f.rotation.y = a; g.add(f);   // fern fronds, a spark at each tip
          for (let j = 0; j < 7; j++) { const l = mesh(new T.CircleGeometry(0.009 - j * 0.0008, 5), leafM, 0, 0.02 + j * 0.012, 0.01 + j * 0.008, f); l.scale.set(1.6, 0.5, 1); l.rotation.x = -0.6; }
          tip(Math.sin(a) * 0.07, 0.1, Math.cos(a) * 0.07, 0.006); } break;
      case 'heart': for (let k = 0; k < 3; k++) { const a = k * 2.2 + 0.4, x = Math.cos(a) * 0.02, z = Math.sin(a) * 0.02, h = 0.09 + k * 0.018; stem(h, x, z);   // rose stems, layered heart-shaped petals
          for (let j = 0; j < 5; j++) leaf(0.009, x, h + 0.004, z, -0.4 - j * 0.12, j * 1.26, 1, 1, glowM).translateZ(0.004); leaf(0.014, x, h - 0.03, z, -0.6, a, 1, 0.45); } break;
      case 'constellation': for (let k = 0; k < 5; k++) { const a = k * 1.25, x = Math.cos(a) * 0.012, z = Math.sin(a) * 0.012, h = 0.11 + (k % 2) * 0.03; stem(h, x, z, Math.cos(a) * 0.25, a);   // thistle spikes with blue star heads
          const hd = tip(x + Math.cos(a) * 0.02, h, z + Math.sin(a) * 0.02, 0.009); for (let j = 0; j < 6; j++) { const sp = mesh(new T.ConeGeometry(0.0015, 0.014, 4), glowM, 0, 0, 0, hd); sp.rotation.set(j * 1.05, 0, 1.2); sp.translateY(0.009); } }
        for (let i = 0; i < 5; i++) leaf(0.03, 0, 0.01, 0, -1.2, i * 1.26, 0.22, 1, std(0x6f8a8f, { side: DS })); break;
      default: stem(0.12, 0, 0); for (let i = 0; i < 7; i++) leaf(0.02, 0, 0.03 + i * 0.014, 0, -0.9, i * 2.4, 1, 0.5, i > 4 ? glowM : leafM).translateZ(0.016);
    }
    return g;
  }
  function fitPlant(obj, herb) {             // stand it on y = 0, centred, about 14 cm tall, tinted where the bible asks for another colour
    const holder = new T.Group(); obj.updateMatrixWorld(true);
    const bb = new T.Box3().setFromObject(obj), sz = bb.getSize(V()), c = bb.getCenter(V());
    const k = Math.min(0.15 / Math.max(sz.y, 0.01), 0.15 / Math.max(sz.x, sz.z, 0.01));
    obj.position.sub(V(c.x, bb.min.y, c.z)); holder.add(obj); holder.scale.setScalar(k);
    obj.traverse(m => { if (!m.isMesh) return; m.castShadow = false; m.material = m.material.clone();
      if (herb.tint) m.material.color.setRGB(herb.tint[0], herb.tint[1], herb.tint[2]);
      m.material.emissive = col(herb.color); m.material.emissiveIntensity = 0.07; });
    return holder;
  }
  ORDER.forEach((id, i) => {
    const herb = HERBS[id], x = -0.31 + i * 0.124, z = -0.155, pot = new T.Group(); pot.position.set(x, 0, z); G.add(pot);
    mesh(potGeo, mats.terra, 0, 0, 0, pot); mesh(soilGeo, mats.soil, 0, 0.066, 0, pot); blob(0.16, 0.16, 0, 0.002, 0, pot, 0.45);
    const plant = new T.Group(); plant.position.y = 0.066; pot.add(plant); plant.add(fallbackSprig(herb));
    const halo = new T.Sprite(new T.SpriteMaterial({ map: softTex, color: herb.color, transparent: true, opacity: 0.16, depthWrite: false, blending: T.AdditiveBlending })); halo.scale.set(0.2, 0.2, 1); halo.position.y = 0.15; pot.add(halo);
    const P = { id, herb, pot, plant, halo, top: V(x, 0.15, z), sprigSrc: null };
    if (o.models !== false) loadGLB(web + 'assets/bulk-nature/flowers-ferns-and-plants/' + herb.model[0] + '.glb', sc => {
      const m = sc.getObjectByName(herb.model[1]) || sc.children[0]; if (!m) return;
      const fit = fitPlant(m, herb); while (plant.children.length) plant.remove(plant.children[0]); plant.add(fit); P.sprigSrc = fit;
    }, () => {});
    pots.push(P);
  });

  // ------------------------------------------------------------------ the live set: grinder, pipe, matchbox, hands
  // grinder: a little walnut and brass herb mill with a crank lid
  const GR = V(-0.25, 0, 0.02), grinder = new T.Group(); grinder.position.copy(GR); L.add(grinder);
  mesh(new T.CylinderGeometry(0.04, 0.043, 0.04, 28), mats.walnut, 0, 0.02, 0, grinder);
  mesh(new T.CylinderGeometry(0.0435, 0.0435, 0.006, 28), mats.brass, 0, 0.006, 0, grinder); mesh(new T.CylinderGeometry(0.041, 0.041, 0.005, 28), mats.brass, 0, 0.0395, 0, grinder);
  mesh(new T.CylinderGeometry(0.035, 0.035, 0.002, 24), mats.dark, 0, 0.0428, 0, grinder);
  const ground = mesh(new T.SphereGeometry(0.03, 16, 8, 0, TAU, 0, Math.PI / 2), std(0x55703a, { roughness: 1 }), 0, 0.0435, 0, grinder); ground.scale.set(1, 0.35, 1); ground.visible = false;
  const lid = new T.Group(); lid.position.y = 0.042; grinder.add(lid);
  mesh(new T.CylinderGeometry(0.042, 0.042, 0.02, 36), mats.brass, 0, 0.01, 0, lid);
  for (let i = 0; i < 18; i++) { const a = i / 18 * TAU; mesh(new T.BoxGeometry(0.003, 0.016, 0.003), mats.brassDark, Math.cos(a) * 0.042, 0.01, Math.sin(a) * 0.042, lid).rotation.y = -a; }
  mesh(new T.BoxGeometry(0.06, 0.004, 0.01), mats.brassDark, 0.022, 0.022, 0, lid); mesh(new T.CylinderGeometry(0.004, 0.004, 0.02, 8), mats.brass, 0.048, 0.032, 0, lid); mesh(new T.SphereGeometry(0.009, 12, 8), mats.walnut, 0.048, 0.046, 0, lid);
  blob(0.2, 0.2, GR.x, 0.003, GR.z, L, 0.5);
  const inGrinder = new T.Group(); inGrinder.position.y = 0.043; grinder.add(inGrinder);

  // pipe: the briar pipe prop on a small cradle; bowl at the pipe's origin, stem along -x
  const STAND = V(0.03, 0.012, 0.1), STAND_YAW = 0.5, BOWL_TOP = 0.044, TIP = V(-0.144, 0.03, 0);
  mesh(new T.BoxGeometry(0.05, 0.012, 0.03), mats.walnut, STAND.x, 0.006, STAND.z, L).rotation.y = STAND_YAW;
  const tipRest = mesh(new T.BoxGeometry(0.016, 0.03, 0.02), mats.walnut, STAND.x - Math.cos(STAND_YAW) * 0.11, 0.015, STAND.z + Math.sin(STAND_YAW) * 0.11, L); tipRest.rotation.y = STAND_YAW;
  blob(0.3, 0.16, STAND.x - 0.05, 0.003, STAND.z + 0.03, L, 0.4).rotation.z = -STAND_YAW;
  const pipe = new T.Group(); pipe.position.copy(STAND); pipe.rotation.y = STAND_YAW; L.add(pipe);
  const pipeBody = new T.Group(); pipe.add(pipeBody);
  (function () {                              // simple stand-in until the prop arrives
    const briar = std(0x5b2f1c, { roughness: 0.4 }), vul = std(0x111111, { roughness: 0.35 });
    const prof = [[0.001, 0.002], [0.014, 0.004], [0.019, 0.018], [0.019, 0.04], [0.017, 0.044], [0.013, 0.044], [0.012, 0.02]].map(p => new T.Vector2(p[0], p[1]));
    mesh(new T.LatheGeometry(prof, 20), briar, 0, 0, 0, pipeBody);
    const sh = mesh(new T.CylinderGeometry(0.006, 0.008, 0.06, 10), briar, -0.04, 0.02, 0, pipeBody); sh.rotation.z = Math.PI / 2 - 0.15;
    const st = mesh(new T.CylinderGeometry(0.0035, 0.0055, 0.085, 10), vul, -0.105, 0.028, 0, pipeBody); st.rotation.z = Math.PI / 2 - 0.08;
  })();
  if (o.models !== false) loadGLB(assets + 'props/pipe_briar.glb', sc => { while (pipeBody.children.length) pipeBody.remove(pipeBody.children[0]); sc.traverse(m => { if (m.isMesh) m.receiveShadow = true; }); pipeBody.add(sc); }, () => {});
  const fill = mesh(new T.SphereGeometry(0.0128, 14, 8), std(0x55703a, { roughness: 1 }), 0, 0.03, 0, pipe); fill.visible = false;
  const emberMat = new T.MeshBasicMaterial({ color: 0xff7a2a, transparent: true, opacity: 0, toneMapped: false });
  const ember = mesh(new T.CircleGeometry(0.0118, 16), emberMat, 0, BOWL_TOP - 0.002, 0, pipe); ember.rotation.x = -Math.PI / 2;
  const emberGlow = new T.Sprite(new T.SpriteMaterial({ map: softTex, color: 0xff8a3a, transparent: true, opacity: 0, depthWrite: false, blending: T.AdditiveBlending })); emberGlow.position.y = BOWL_TOP + 0.004; pipe.add(emberGlow);

  // matchbox prop (tray slid half open toward +x), with a plain box until it loads
  const MB = V(0.27, 0, 0.1), matchbox = new T.Group(); matchbox.position.copy(MB); matchbox.rotation.y = 0.35; L.add(matchbox);
  const mbBody = new T.Group(); matchbox.add(mbBody); mesh(new T.BoxGeometry(0.054, 0.016, 0.036), std(0x8a2d22), 0, 0.008, 0, mbBody);
  if (o.models !== false) loadGLB(assets + 'props/matchbox.glb', sc => { mbBody.remove(mbBody.children[0]); mbBody.add(sc); }, () => {});
  blob(0.14, 0.11, MB.x, 0.003, MB.z, L, 0.4);
  matchbox.scale.setScalar(1.25);

  function makeMatch() {
    const g = new T.Group(); g.userData.stick = mesh(new T.BoxGeometry(0.058, 0.0026, 0.0026), mats.matchWood.clone(), -0.029, 0, 0, g);
    g.userData.head = mesh(new T.SphereGeometry(0.0034, 8, 6), mats.matchHead.clone(), 0.001, 0, 0, g); g.userData.head.scale.set(1.5, 1, 1);
    return g;
  }
  const flameTex = (() => { const c = document.createElement('canvas'); c.width = 64; c.height = 128; const g = c.getContext('2d');
    const gr = g.createRadialGradient(32, 92, 2, 32, 80, 46); gr.addColorStop(0, 'rgba(255,255,235,1)'); gr.addColorStop(0.25, 'rgba(255,214,120,.95)'); gr.addColorStop(0.6, 'rgba(255,120,30,.5)'); gr.addColorStop(1, 'rgba(255,60,0,0)');
    g.fillStyle = gr; g.beginPath(); g.moveTo(32, 4); g.bezierCurveTo(58, 60, 60, 96, 32, 124); g.bezierCurveTo(4, 96, 6, 60, 32, 4); g.fill(); return new T.CanvasTexture(c); })();
  const flame = new T.Sprite(new T.SpriteMaterial({ map: flameTex, transparent: true, depthWrite: false, blending: T.AdditiveBlending, toneMapped: false })); flame.center.set(0.5, 0.12); flame.visible = false; L.add(flame);
  const flameLight = new T.PointLight(0xffb060, 0, 1.6, 2); FX.add(flameLight);
  const moodLight = new T.PointLight(0xffffff, 0, 5, 2); FX.add(moodLight);

  // the player's thumb for packing (a simple form). Companions' arms are not drawn; see the smoke step.
  function sausage(r, len, m, parent) { const g = new T.Group(); mesh(new T.CylinderGeometry(r, r * 1.08, len, 10), m, 0, len / 2, 0, g); mesh(new T.SphereGeometry(r, 10, 8), m, 0, len, 0, g); mesh(new T.SphereGeometry(r * 1.08, 10, 8), m, 0, 0, 0, g); if (parent) parent.add(g); return g; }
  function makeThumb(skinHex) {              // tip at the origin pointing down; a loose fist and wrist trail back toward the player (+z) and up
    const g = new T.Group(), skin = std(skinHex, { roughness: 0.6 }), nail = std(0xe8c4b4, { roughness: 0.3 });
    const d = sausage(0.0095, 0.026, skin, g); d.rotation.x = Math.PI - 0.45; d.position.set(0, 0.031, 0.013); d.scale.z = 0.82;
    const n = mesh(new T.SphereGeometry(0.0072, 10, 8), nail, 0, 0.017, -0.0035, g); n.scale.set(0.95, 1.3, 0.3); n.rotation.x = 0.45;
    const p = sausage(0.0108, 0.04, skin, g); p.position.set(0, 0.031, 0.013); p.rotation.x = 1.0;
    const palm = mesh(new T.SphereGeometry(0.04, 16, 12), skin, 0.028, 0.062, 0.085, g); palm.scale.set(1, 0.62, 1.05);
    for (let i = 0; i < 4; i++) { const k = sausage(0.0085, 0.03, skin, g); k.position.set(0.004 + i * 0.017, 0.05, 0.05 + i * 0.004); k.rotation.x = 2.5; const k2 = sausage(0.008, 0.024, skin, k); k2.position.y = 0.03; k2.rotation.x = 1.7; }
    const prof = [[0.024, 0], [0.026, 0.05], [0.033, 0.2], [0.037, 0.42]].map(q => new T.Vector2(q[0], q[1]));
    const arm = mesh(new T.LatheGeometry(prof, 14), skin, 0.03, 0.068, 0.11, g); arm.rotation.set(1.3, 0, -0.25); arm.scale.z = 0.72;
    return g;
  }
  const thumb = makeThumb(o.playerSkin || 0xa9714f); thumb.visible = false; L.add(thumb);

  // ------------------------------------------------------------------ smoke and glints: two pooled point clouds
  const enc = +T.REVISION >= 154 ? 'colorspace_fragment' : 'encodings_fragment';
  function Pool(max, additive) {
    const pos = new Float32Array(max * 3), colr = new Float32Array(max * 3), al = new Float32Array(max), sz = new Float32Array(max);
    const v = new Float32Array(max * 3), tg = new Float32Array(max * 3), hasT = new Uint8Array(max), age = new Float32Array(max), ttl = new Float32Array(max), a0 = new Float32Array(max), s0 = new Float32Array(max), s1 = new Float32Array(max), drag = new Float32Array(max), rise = new Float32Array(max), gen = new Uint32Array(max), tw = new Float32Array(max);
    const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(pos, 3)); g.setAttribute('aColor', new T.BufferAttribute(colr, 3)); g.setAttribute('aAlpha', new T.BufferAttribute(al, 1)); g.setAttribute('aSize', new T.BufferAttribute(sz, 1));
    const m = new T.ShaderMaterial({ transparent: true, depthWrite: false, blending: additive ? T.AdditiveBlending : T.NormalBlending, uniforms: { uScale: { value: 500 } },
      vertexShader: 'attribute vec3 aColor; attribute float aAlpha; attribute float aSize; uniform float uScale; varying vec3 vC; varying float vA;\nvoid main(){ vec4 mv = modelViewMatrix * vec4(position, 1.0); gl_Position = projectionMatrix * mv; float d = max(-mv.z, 0.05); gl_PointSize = min(aSize * uScale / d, 480.0); vA = aAlpha * smoothstep(0.1, 0.55, d); vC = aColor; }',
      fragmentShader: 'varying vec3 vC; varying float vA;\nvoid main(){ float r = length(gl_PointCoord - 0.5) * 2.0; float f = smoothstep(1.0, ' + (additive ? '0.0' : '0.15') + ', r); ' + (additive ? 'f = f * f * f;' : 'f *= f;') + ' if (vA * f < 0.003) discard; gl_FragColor = vec4(vC, vA * f);\n#include <' + enc + '>\n}' });
    const pts = new T.Points(g, m); pts.frustumCulled = false; pts.renderOrder = additive ? 6 : 5; FX.add(pts);
    let next = 0, live = 0;
    const tc = new T.Color();
    return { pos, v, tg, hasT, age, ttl, gen, max, pts, m, sz, al, a0, tw,
      spawn(q) { const i = next; next = (next + 1) % max; gen[i]++; const j = i * 3;
        pos[j] = q.p.x; pos[j + 1] = q.p.y; pos[j + 2] = q.p.z; v[j] = q.v ? q.v.x : 0; v[j + 1] = q.v ? q.v.y : 0; v[j + 2] = q.v ? q.v.z : 0;
        tc.copy(q.color); colr[j] = tc.r; colr[j + 1] = tc.g; colr[j + 2] = tc.b; age[i] = 0; ttl[i] = q.ttl || 4; a0[i] = q.alpha === undefined ? 0.2 : q.alpha; s0[i] = q.size || 0.05; s1[i] = q.grow === undefined ? s0[i] : q.grow;
        drag[i] = q.drag === undefined ? 1.4 : q.drag; rise[i] = q.rise || 0; hasT[i] = q.target ? 1 : 0; tw[i] = q.twinkle || 0; if (q.target) { tg[j] = q.p.x; tg[j + 1] = q.p.y; tg[j + 2] = q.p.z; } return i; },
      free(i, fade) { hasT[i] = 0; if (fade !== undefined) { ttl[i] = Math.min(ttl[i], age[i] + fade); } },
      update(dt, time, slow) { live = 0; const sdt = dt * slow;
        for (let i = 0; i < max; i++) { if (ttl[i] <= 0) continue; age[i] += dt; if (age[i] >= ttl[i]) { ttl[i] = 0; sz[i] = 0; al[i] = 0; hasT[i] = 0; continue; } live++; const j = i * 3;
          if (hasT[i]) { for (let k = 0; k < 3; k++) { v[j + k] += (tg[j + k] - pos[j + k]) * 14 * dt; v[j + k] *= Math.exp(-5 * dt); pos[j + k] += v[j + k] * dt; } }
          else { const dk = Math.exp(-drag[i] * dt); v[j] *= dk; v[j + 1] *= dk; v[j + 2] *= dk;
            pos[j] += (v[j] + Math.sin(time * 0.7 + i * 1.3) * 0.02) * sdt; pos[j + 1] += (v[j + 1] + rise[i]) * sdt; pos[j + 2] += (v[j + 2] + Math.cos(time * 0.6 + i * 2.1) * 0.02) * sdt; }
          const k = age[i] / ttl[i]; sz[i] = lerp(s0[i], s1[i], Math.min(1, age[i] / (ttl[i] * 0.6)));
          al[i] = a0[i] * Math.min(1, age[i] / 0.35) * Math.min(1, (1 - k) / 0.4) * (tw[i] ? 0.55 + 0.45 * Math.sin(time * tw[i] + i) : 1); }
        g.attributes.position.needsUpdate = g.attributes.aAlpha.needsUpdate = g.attributes.aSize.needsUpdate = g.attributes.aColor.needsUpdate = true; },
      clear() { ttl.fill(0); sz.fill(0); al.fill(0); hasT.fill(0); }, get live() { return live; } };
  }
  const smoke = Pool(o.maxSmoke || 900, false), glint = Pool(360, true);

  // bubbles (cloudmint): a few sprites that rise, wobble and pop
  const bubbleTex = (() => { const c = document.createElement('canvas'); c.width = c.height = 96; const g = c.getContext('2d');
    const gr = g.createRadialGradient(48, 48, 28, 48, 48, 46); gr.addColorStop(0, 'rgba(255,255,255,0.03)'); gr.addColorStop(0.8, 'rgba(210,235,255,0.22)'); gr.addColorStop(0.95, 'rgba(255,255,255,0.75)'); gr.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = gr; g.fillRect(0, 0, 96, 96); g.fillStyle = 'rgba(255,255,255,.85)'; g.beginPath(); g.ellipse(34, 30, 9, 5, -0.6, 0, TAU); g.fill(); return new T.CanvasTexture(c); })();
  const bubbles = [];
  for (let i = 0; i < 14; i++) { const s = new T.Sprite(new T.SpriteMaterial({ map: bubbleTex, transparent: true, depthWrite: false, opacity: 0.9 })); s.visible = false; s.renderOrder = 7; FX.add(s); bubbles.push({ s, t: 0, ttl: 0, v: V(), r: 0.03, ph: 0 }); }
  function spawnBubble(p, v, herbColor) { const b = bubbles.find(b => b.ttl <= 0); if (!b) return; b.s.position.copy(p); b.v.copy(v); b.t = 0; b.ttl = rr(5, 9); b.r = rr(0.025, 0.06); b.ph = rr(0, TAU); b.s.material.color.set(herbColor).lerp(new T.Color(0xffffff), 0.6); b.s.visible = true; }

  // ------------------------------------------------------------------ sound: recorded one-shots through the host, soft synth for the rest
  const soundOn = () => (o.soundOn ? o.soundOn() : true);
  const sfx = (name, opt) => { if (!soundOn()) return; if (o.sfx) return o.sfx(name, opt); try { const a = new Audio(assets + 'audio/' + name + '.ogg'); a.volume = (opt && opt.volume) || 0.5; a.play().catch(() => {}); } catch (e) {} };
  const au = { ctx: null, noise: null, breath: null, breathF: null, drone: null, droneG: null };
  function audio() {
    if (au.ctx || au.dead) return au.ctx; const AC = root.AudioContext || root.webkitAudioContext; if (!AC) { au.dead = true; return null; }
    try { const c = au.ctx = new AC(); const b = c.createBuffer(1, c.sampleRate * 2, c.sampleRate), d = b.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1; au.noise = b;
      au.master = c.createGain(); au.master.gain.value = o.volume === undefined ? 0.5 : o.volume; au.master.connect(c.destination);
      const src = c.createBufferSource(); src.buffer = b; src.loop = true; au.breathF = c.createBiquadFilter(); au.breathF.type = 'bandpass'; au.breathF.frequency.value = 900; au.breathF.Q.value = 0.7; au.breath = c.createGain(); au.breath.gain.value = 0; src.connect(au.breathF); au.breathF.connect(au.breath); au.breath.connect(au.master); src.start();
      au.droneG = c.createGain(); au.droneG.gain.value = 0; au.droneG.connect(au.master); au.drone = [0, 1, 2].map(() => { const os = c.createOscillator(); os.type = 'sine'; os.frequency.value = 220; os.connect(au.droneG); os.start(); return os; });
    } catch (e) { au.dead = true; au.ctx = null; } return au.ctx; }
  function burst(freq, dur, gain, q) { const c = audio(); if (!c || !soundOn()) return; const s = c.createBufferSource(); s.buffer = au.noise; const f = c.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = freq; f.Q.value = q || 1.2; const g = c.createGain();
    g.gain.setValueAtTime(gain, c.currentTime); g.gain.exponentialRampToValueAtTime(0.0008, c.currentTime + dur); s.connect(f); f.connect(g); g.connect(au.master); s.start(c.currentTime, Math.random()); s.stop(c.currentTime + dur + 0.02); }
  function bell(freq, gain, dur) { const c = audio(); if (!c || !soundOn()) return; for (const [m, gk] of [[1, 1], [2.01, 0.35], [3.02, 0.12]]) { const os = c.createOscillator(), g = c.createGain(); os.type = 'sine'; os.frequency.value = freq * m;
    g.gain.setValueAtTime(0.0001, c.currentTime); g.gain.linearRampToValueAtTime((gain || 0.12) * gk, c.currentTime + 0.01); g.gain.exponentialRampToValueAtTime(0.0005, c.currentTime + (dur || 1.6)); os.connect(g); g.connect(au.master); os.start(); os.stop(c.currentTime + (dur || 1.6) + 0.05); } }
  function coughSound(pitch) { for (let i = 0; i < 3; i++) setTimeout(() => burst(pitch || 700, 0.16, 0.5, 0.8), i * 190 + (i ? rr(0, 40) : 0)); }
  function setBreath(gain, freq) { if (!au.ctx) return; const g = soundOn() ? gain : 0; au.breath.gain.setTargetAtTime(g, au.ctx.currentTime, 0.06); au.breathF.frequency.setTargetAtTime(freq, au.ctx.currentTime, 0.08); }

  // ------------------------------------------------------------------ interface: one quiet layer over the canvas
  const ui = document.createElement('div'); ui.className = 'pr-ui'; ui.hidden = true;
  ui.innerHTML = '<style>.pr-ui{position:fixed;inset:0;z-index:40;touch-action:none;user-select:none;-webkit-user-select:none;cursor:grab;font-family:Georgia,"EB Garamond",serif;color:#f3ead6}' +
    '.pr-ui[hidden]{display:none}.pr-tint{position:absolute;inset:0;pointer-events:none;opacity:0;transition:opacity 1.2s}' +
    '.pr-hint{position:absolute;left:50%;bottom:calc(11vh + env(safe-area-inset-bottom,0px));transform:translateX(-50%);text-align:center;font:italic 19px/1.35 Georgia,serif;text-shadow:0 1px 6px #000,0 0 18px #000;pointer-events:none;max-width:min(34em,92vw)}' +
    '.pr-hint small{display:block;font-size:14px;opacity:.75;margin-top:3px}' +
    '.pr-pills{position:absolute;left:50%;bottom:calc(19vh + env(safe-area-inset-bottom,0px));transform:translateX(-50%);display:flex;gap:8px;flex-wrap:wrap;justify-content:center;max-width:94vw}' +
    '.pr-pills button,.pr-leave{font:16px Georgia,serif;color:#f3ead6;background:rgba(22,18,14,.72);border:1px solid rgba(242,183,101,.55);border-radius:999px;padding:9px 16px;min-height:40px;cursor:pointer;backdrop-filter:blur(3px)}' +
    '.pr-pills button:hover,.pr-pills button:focus-visible,.pr-leave:hover,.pr-leave:focus-visible{background:rgba(60,44,24,.85);outline:none;border-color:#f2b765}' +
    '.pr-leave{position:absolute;left:max(14px,env(safe-area-inset-left,0px));bottom:calc(11vh + env(safe-area-inset-bottom,0px));font-size:14px;padding:7px 13px;min-height:36px;opacity:.8}' +
    '.pr-card{position:absolute;pointer-events:none;transform:translate(-50%,-115%);background:rgba(22,18,14,.84);border-left:3px solid #f2b765;padding:9px 13px;border-radius:2px;max-width:17em;font:15px/1.35 Georgia,serif;opacity:0;transition:opacity .2s}' +
    '.pr-card.on{opacity:1}.pr-card b{display:block;font-weight:400;font-size:18px}.pr-card i{display:block;opacity:.75;font-size:13px;margin-bottom:3px}' +
    '.pr-meter{position:absolute;left:50%;bottom:calc(8.2vh + env(safe-area-inset-bottom,0px));transform:translateX(-50%);width:190px;height:5px;border-radius:3px;background:rgba(255,255,255,.16);opacity:0;transition:opacity .4s;pointer-events:none}' +
    '.pr-meter.on{opacity:1}.pr-meter span{display:block;height:100%;width:0;border-radius:3px;background:#e8dcc0}.pr-meter em{position:absolute;left:70%;top:-3px;width:1px;height:11px;background:rgba(255,255,255,.6)}' +
    '.pr-dots{letter-spacing:.3em;font-style:normal}@media (prefers-reduced-motion:reduce){.pr-tint,.pr-card,.pr-meter{transition:none}}</style>' +
    '<div class="pr-tint"></div><div class="pr-card" role="status"></div><div class="pr-pills"></div><div class="pr-hint" aria-live="polite"></div><div class="pr-meter"><span></span><em></em></div><button type="button" class="pr-leave">set it down</button>';
  document.body.appendChild(ui);
  const $ = c => ui.querySelector(c), tintEl = $('.pr-tint'), cardEl = $('.pr-card'), pillsEl = $('.pr-pills'), hintEl = $('.pr-hint'), meterEl = $('.pr-meter'), meterFill = $('.pr-meter span');
  let lastHint = '';
  function hint(text, small) { const h = text + (small ? '<small>' + small + '</small>' : ''); if (h !== lastHint) { lastHint = h; hintEl.innerHTML = h; } }
  function pills(list) { pillsEl.innerHTML = ''; for (const p of list) { const b = document.createElement('button'); b.type = 'button'; b.textContent = p[0];
    b.addEventListener('pointerdown', e => e.stopPropagation()); b.addEventListener('pointerup', e => e.stopPropagation()); b.addEventListener('click', e => { e.stopPropagation(); b.blur(); p[1](); }); pillsEl.appendChild(b); } }
  const note = (t, s) => { if (o.note) o.note(t, s); else hint(lastHint.split('<small>')[0], t); };
  const say = (c, key) => { const pool = (LINES[c.id] || {})[key]; if (!pool) return; const text = pick(pool); if (o.say) o.say(c, text, key); else note(c.name + ': “' + text.replace(/\[[^\]]*\]\s*/g, '') + '”'); };
  const hold = coarse ? 'Hold' : 'Hold the mouse button', tap = coarse ? 'Tap' : 'Click';

  // ------------------------------------------------------------------ state
  const S = { active: false, step: 'idle', herbs: [], helped: null, holder: 0, primary: false, key: false, held: null, t: 0,
    grind: 0, grindAng: null, pinches: 0, presses: 0, pressT: 0, pressDone: false, match: null, lit: false, burn: 0, lightP: 0, strikes: 0,
    breath: 0, inhaling: false, over: 0, exhale: 0, exhaleK: 0, draws: 0, maxDraws: 10, ember: 0, level: 0, drawPose: 0, busy: false, bowls: 0 };
  const ptr = { x: 0, y: 0, px: 0, py: 0, vx: 0, vy: 0, has: false }, ray = new T.Raycaster(), plane = new T.Plane(), hit = V(), loc = V(0, 0.12, 0.1), tmp = V(), tmp2 = V(), tmp3 = V();
  const view = { from: null, to: null, k: 1, dur: 1, cur: { pos: V(), yaw: 0, pitch: 0 }, saved: null, aimYaw: 0, aimPitch: 0, release: false };
  const shapes = [], aim = V(), bowlW = V();
  let time = 0, emitAcc = 0, hoverPot = -1, effectSent = -1;

  function localToWorld(v, out) { return (out || V()).copy(v).applyAxisAngle(T.Object3D.DefaultUp || V(0, 1, 0), at.yaw).add(tmp3.set(at.x, at.y, at.z)); }
  const seat = { pos: localToWorld(V(0, 0.5, 0.5)), yaw: at.yaw, pitch: -0.74 };
  if (o.seat) { seat.pos.fromArray(o.seat.pos); if (o.seat.yaw !== undefined) seat.yaw = o.seat.yaw; if (o.seat.pitch !== undefined) seat.pitch = o.seat.pitch; }
  const lie = { pos: localToWorld(V(0, Math.max(0.08, 0.5 - at.y), 1.0)), yaw: at.yaw, pitch: 0.42 };
  if (o.lie) { lie.pos.fromArray(o.lie.pos); if (o.lie.yaw !== undefined) lie.yaw = o.lie.yaw; if (o.lie.pitch !== undefined) lie.pitch = o.lie.pitch; }
  const MOUTH = V(0, -0.075, -0.04);

  function goView(to, dur, release) { view.from = { pos: view.cur.pos.clone(), yaw: view.cur.yaw, pitch: view.cur.pitch }; view.to = to; view.k = 0; view.dur = dur; view.release = !!release; }
  function readCamera() { const e = new T.Euler().setFromQuaternion(camera.quaternion, 'YXZ'); return { pos: camera.position.clone(), yaw: e.y, pitch: e.x }; }

  // screen helpers
  function screenOf(world, out) { out = out || {}; tmp.copy(world).project(camera); const r = dom.getBoundingClientRect(); out.x = (tmp.x * 0.5 + 0.5) * r.width + r.left; out.y = (-tmp.y * 0.5 + 0.5) * r.height + r.top; out.h = r.height; out.front = tmp.z < 1; return out; }
  const sc = {};
  function near(localPoint, frac) { screenOf(localToWorld(localPoint, tmp2), sc); return sc.front && Math.hypot(ptr.px - sc.x, ptr.py - sc.y) < sc.h * (frac || 0.075); }
  const bowlLocal = () => tmp2.set(0, BOWL_TOP, 0).applyAxisAngle(V(0, 1, 0), STAND_YAW).add(STAND);
  const BOWL = bowlLocal().clone(), GR_TOP = V(GR.x, 0.07, GR.z), MB_TOP = V(MB.x, 0.02, MB.z);

  // ------------------------------------------------------------------ steps
  function setStep(s) {
    S.step = s; S.t = 0; if (o.onStep) o.onStep(s, api); cardEl.classList.remove('on'); meterEl.classList.toggle('on', s === 'smoke');
    const helper = k => S.helped ? null : companions.find(c => c.helps === k);
    if (s === 'pick') { hint(S.herbs.length ? 'Add a second plant, or grind this one' : 'Drag a sprig into the grinder', S.herbs.length ? '' : 'Six plants, six kinds of smoke.'); pills(S.herbs.length ? [['Grind it', () => closeGrinder()]] : []); }
    else if (s === 'grind') { const h = helper('grind'); hint('Drag in circles to turn the grinder'); pills(h ? [['Let ' + h.name + ' grind it', () => helpGrind(h)]] : []); }
    else if (s === 'scoop') { hint('Drag a pinch of ground herb to the pipe bowl'); pills([]); }
    else if (s === 'tamp') { hint(hold + ' on the bowl to pack it with your thumb', '<span class="pr-dots">○○○</span>'); pills([]); thumb.visible = true; }
    else if (s === 'match') { const h = helper('match'); hint(tap + ' the matchbox to take a match'); pills(h ? [['Let ' + h.name + ' strike one', () => helpMatch(h)]] : []); }
    else if (s === 'strike') { hint('Swipe the match along the box to strike it'); pills([]); }
    else if (s === 'light') { liftPipe(); hint('Bring the flame to the bowl and draw', coarse ? 'Hold to draw.' : 'Hold the mouse button to draw.'); pills([]); }
    else if (s === 'smoke') smokePills();
    else { hint(''); pills([]); }
    if (s !== 'tamp') thumb.visible = false;
  }
  function liftPipe() { if (pipe.parent === H) return; pipe.updateMatrixWorld(true); H.updateMatrixWorld(true); H.attach(pipe); burst(700, 0.08, 0.2, 1.2); }   // the pipe comes up to your mouth to be lit
  function smokePills() {
    if (S.step !== 'smoke') return;
    const holder = companions[S.holder], list = [];
    if (S.draws >= S.maxDraws) { hint('The bowl is spent'); list.push(['Pack another bowl', () => again()], ['Set the pipe down', () => api.stop()]); pills(list); return; }
    hint(coarse ? 'Hold to draw, let go to breathe out' : 'Hold the mouse button to draw, let go to breathe out', 'A deep breath makes a shape. A quick puff makes a ring. ' + tap + ' a shape to pop it.');
    for (const c of companions) list.push(['Offer it to ' + c.name, () => offer(c)]);
    const nextHolder = (S.holder + 1) % (companions.length + 1), nh = companions[nextHolder];
    list.push([nh ? 'Let ' + nh.name + ' hold it' : 'Hold it yourself', () => setHolder(nextHolder)]);
    list.push(['Set the pipe down', () => api.stop()]); pills(list);
  }

  function heldHalo(c, size, y) { const h = new T.Sprite(new T.SpriteMaterial({ map: softTex, color: c, transparent: true, opacity: 0.4, depthWrite: false, blending: T.AdditiveBlending })); h.scale.set(size, size, 1); h.position.y = y; return h; }
  function grabSprig(P) {
    const sp = new T.Group(); const src = P.sprigSrc ? P.sprigSrc.clone() : fallbackSprig(P.herb); src.scale.multiplyScalar(P.sprigSrc ? 0.85 : 0.9); sp.add(src); sp.rotation.z = 0.35; sp.add(heldHalo(P.herb.color, 0.16, 0.07));
    L.add(sp); sp.position.copy(P.top); S.held = { kind: 'sprig', obj: sp, herb: P.id }; loc.copy(P.top); burst(2400, 0.08, 0.25, 2); P.plant.scale.setScalar(0.94);
  }
  function dropSprig() {
    const h = S.held; S.held = null; S.herbs.push(h.herb); L.remove(h.obj); inGrinder.add(h.obj); h.obj.position.set(rr(-0.012, 0.012), 0.004, rr(-0.012, 0.012)); h.obj.rotation.set(1.3, rr(0, TAU), 0); h.obj.scale.setScalar(0.4); h.obj.remove(h.obj.children[1]);
    burst(900, 0.1, 0.3, 1.5); const herb = HERBS[h.herb]; bell(herb.notes[0] * 2, 0.07, 1.2); note(herb.name + ' for the ' + herb.blend + ' blend.', herb.mood + '. ' + herb.effect);
    if (S.herbs.length >= 2) closeGrinder(); else setStep('pick');
  }
  function blendColor(k) { const a = HERBS[S.herbs[0]], b = HERBS[S.herbs[1] || S.herbs[0]]; return new T.Color(a.color).lerp(new T.Color(b.color), k === undefined ? 0.5 : k); }
  function closeGrinder() { if (S.step !== 'pick' || !S.herbs.length) return; if (S.held) { L.remove(S.held.obj); S.held = null; } lid.visible = true; S.grind = 0; S.grindAng = null; setStep('grind'); burst(500, 0.12, 0.3, 1); }
  function grindBy(dAng) {
    const before = S.grind; S.grind = clamp(S.grind + Math.abs(dAng) / (TAU * 3), 0, 1); lid.rotation.y -= dAng;
    if (Math.floor(before * 40) !== Math.floor(S.grind * 40)) { burst(rr(1500, 2600), 0.07, 0.22, 3); const w = localToWorld(GR_TOP, tmp2); glint.spawn({ p: w, v: V(rr(-0.15, 0.15), rr(0.1, 0.3), rr(-0.15, 0.15)), ttl: 0.9, size: 0.012, color: col(blendColor(Math.random()).getHex()), alpha: 0.7, drag: 2, rise: -0.25 }); }
    inGrinder.scale.setScalar(1 - S.grind * 0.8);
    if (S.grind >= 1 && S.step === 'grind') openGrinder();
  }
  function openGrinder() {
    setStep('busy'); inGrinder.visible = false; ground.visible = true; ground.material.color.copy(blendColor()).multiplyScalar(0.6).lerp(new T.Color(0x4c5a2c), 0.3); ground.material.emissive.copy(blendColor()); ground.material.emissiveIntensity = 0.12; fill.material.color.copy(ground.material.color); ground.scale.set(1, 0.35, 1);
    const y0 = lid.position.y, x0 = lid.position.x; tween(0.7, k => { lid.position.y = y0 + Math.sin(k * Math.PI) * 0.05 - k * 0.04; lid.position.x = x0 + k * -0.1; lid.position.z = k * 0.06; }, () => { S.pinches = 0; setStep('scoop'); });
    bell(HERBS[S.herbs[0]].notes[1] * 2, 0.06, 1.4);
  }
  function grabPinch() { const g = new T.Group(); for (let i = 0; i < 5; i++) mesh(new T.SphereGeometry(rr(0.005, 0.009), 6, 5), ground.material, rr(-0.009, 0.009), rr(-0.004, 0.005), rr(-0.009, 0.009), g); g.add(heldHalo(blendColor().getHex(), 0.09, 0)); L.add(g); g.position.copy(GR_TOP); loc.copy(GR_TOP); S.held = { kind: 'pinch', obj: g }; burst(3000, 0.06, 0.18, 2); ground.scale.y = Math.max(0.1, ground.scale.y - 0.11); }
  function dropPinch() { L.remove(S.held.obj); S.held = null; S.pinches++; fill.visible = true; setFill(); burst(1200, 0.08, 0.22, 1.5); if (S.pinches >= 2) { S.presses = 0; S.pressT = 0; setStep('tamp'); } }
  function setFill() { const loose = 0.026 + S.pinches * 0.0085, packed = S.presses * 0.0022 + Math.min(1, S.pressT / 0.5) * 0.0022 * (S.presses < 3 ? 1 : 0); fill.position.y = loose - packed; fill.scale.set(1, 0.75 - S.presses * 0.12, 1); }
  function takeMatch() { const m = makeMatch(); L.add(m); m.position.copy(MB_TOP); loc.copy(MB_TOP); loc.y = 0.1; S.held = { kind: 'match', obj: m }; S.lit = false; S.burn = 0; S.lightP = 0; burst(2000, 0.05, 0.2, 2); setStep('strike'); }
  function strike() { if (S.lit || !S.held || S.held.kind !== 'match') return; S.lit = true; S.burn = 0; flame.visible = true; sfx('candle/match_strike', { volume: 0.6 }); burst(3500, 0.25, 0.3, 0.8); setStep('light'); }
  function matchOut(quiet) { if (S.held && S.held.kind === 'match') { const w = S.held.obj.getWorldPosition(V()); for (let i = 0; i < 6; i++) smoke.spawn({ p: w, v: V(rr(-0.03, 0.03), rr(0.1, 0.25), rr(-0.03, 0.03)), ttl: 2, size: 0.02, grow: 0.09, color: col(0xcfcfcf), alpha: 0.18 }); L.remove(S.held.obj); S.held = null; }
    S.lit = false; flame.visible = false; if (!quiet) { note('The match gutters out. There are plenty more.'); setStep('match'); } }
  function pipeLit() {
    S.ember = 1; sfx('candle/wick_catch', { volume: 0.5 }); matchOut(true); const hs = S.herbs.map(h => HERBS[h]);
    S.maxDraws = Math.max.apply(null, hs.map(h => h.draws)); S.draws = 0; S.level = 0.15; hs.forEach((h, i) => setTimeout(() => bell(h.notes[2] * 2, 0.08, 2), i * 220));
    setStep('busy'); pills([]); hint('');
    const holder = companions[S.holder]; if (holder) say(holder, 'hold'); else note('You lie back with the pipe.');
    later(0.7, () => { if (!S.active) return; liftPipe(); goView({ pos: lie.pos, yaw: lie.yaw, pitch: lie.pitch }, 2.4); S.breath = 0; S.exhale = 0; S.drawPose = 0; setStep('smoke'); });
  }
  function helpGrind(c) { if (S.step !== 'grind' || S.helped) return; S.helped = c.id; say(c, 'grind'); if (o.onHelp) o.onHelp(c, 'grind', api); setStep('busy'); hint(c.name + ' turns the grinder for you'); const from = S.grind;
    tween(2.6, k => { const target = from + (1 - from) * k; grindBy((target - S.grind) * TAU * 3 + 0.0001); if (Math.random() < 0.3) { const w = localToWorld(GR_TOP, tmp2); glint.spawn({ p: w.clone().add(V(rr(-0.05, 0.05), rr(0, 0.06), rr(-0.05, 0.05))), ttl: 0.8, size: 0.014, color: col(c.color || 0xffe2a0), alpha: 0.8, rise: 0.15, twinkle: 14 }); } }, () => { if (S.step === 'busy' && S.grind < 1) { S.grind = 1; } if (ground.visible === false) openGrinder(); }); }
  function helpMatch(c) { if (S.step !== 'match' || S.helped) return; S.helped = c.id; say(c, 'match'); if (o.onHelp) o.onHelp(c, 'match', api); const m = makeMatch(); L.add(m); m.position.copy(MB_TOP); S.held = { kind: 'match', obj: m, auto: true }; S.lit = false; setStep('busy'); hint(c.name + ' strikes a match for you');
    const a = MB_TOP.clone(), b = V(MB.x - 0.02, 0.09, MB.z - 0.04), e = V(BOWL.x + 0.1, 0.12, BOWL.z + 0.02);
    tween(0.5, k => m.position.lerpVectors(a, b, k), () => tween(0.22, k => { m.position.set(b.x + k * 0.07, b.y - Math.sin(k * Math.PI) * 0.05, b.z + k * 0.02); }, () => { strike(); setStep('busy'); const p0 = m.position.clone(); tween(0.7, k => m.position.lerpVectors(p0, e, k), () => { if (!S.held) return; loc.copy(e); S.held.auto = false; setStep('light'); }); })); }
  function setHolder(i) { S.holder = i; const c = companions[i]; if (c) say(c, 'hold'); else note('You take the pipe yourself.'); smokePills(); }
  // a companion takes a real puff: her hand brings the stem to her lips, the ember brightens while she draws, then she breathes the smoke out
  function guestMouth(c, out) { if (c.mouth && c.mouth(out)) return out; return H.localToWorld(out.set((c.side || -1) * 0.5, 0.02, -0.5)); }
  function offer(c) {
    if (S.busy || S.step !== 'smoke' || S.inhaling || S.exhale > 0) return; S.busy = true; pills([]); hint(c.name + ' takes a puff');
    const herb = HERBS[pick(S.herbs)], g = S.guest = { c, phase: 'reach' };
    if (o.onPuff) o.onPuff(c, 'reach', api);
    later(1.5, () => { if (S.guest !== g) return; g.phase = 'draw'; setBreath(0.12, 700); if (o.onPuff) o.onPuff(c, 'draw', api); });
    later(3.1, () => { if (S.guest !== g) return; g.phase = 'out'; setBreath(0, 600); sfx('pipe/pipe_puff', { volume: 0.4 }); if (o.onPuff) o.onPuff(c, 'out', api); });
    later(3.6, () => { if (S.guest !== g) return; const from = guestMouth(c, V()), dir = H.localToWorld(V(0, 0.3, -1.3)).sub(from).normalize(); from.addScaledVector(dir, 0.06);
      if (c.id === 'elenwe') { coughSound(820); say(c, 'cough'); puffFrom(from, dir, herb, 22, 0.55, true); later(0.25, () => S.guest === g && puffFrom(guestMouth(c, V()), dir, herb, 16, 0.5, true)); later(0.5, () => S.guest === g && puffFrom(guestMouth(c, V()), dir, herb, 12, 0.4, true));
        const j = companions.find(x => x !== c && LINES[x.id] && LINES[x.id].tease); if (j) later(2.6, () => S.active && say(j, 'tease')); if (o.onPuff) o.onPuff(c, 'cough', api); }
      else { say(c, 'puff'); puffFrom(from, dir, herb, 10, 0.35, false); spawnShape('ring', herb, from.clone().addScaledVector(dir, 0.12), dir, 0.05, from); bell(herb.notes[1] * 2, 0.08, 1.5); }
      S.level = Math.min(1, S.level + 0.06); if (o.onOffer) o.onOffer(c, herb); });
    later(5, () => S.active && say(c, 'buzz'));      // the afterglow: goofy and loose, a giggle from the other
    later(7.6, () => { const j = companions.find(x => x !== c && LINES[x.id] && LINES[x.id].giggle); if (j && S.active) say(j, 'giggle'); });
    later(6, () => { if (S.guest !== g) return; S.guest = null; S.busy = false; if (o.onPuff) o.onPuff(c, 'done', api); smokePills(); });
  }
  function again() { if (S.busy) return; S.bowls++; resetProps(); goView(seat, 1.8); setStep('pick'); }

  // ------------------------------------------------------------------ smoke making
  function basis() { const f = camera.getWorldDirection(V()), r = V().crossVectors(f, V(0, 1, 0)).normalize(), u = V().crossVectors(r, f); return { f, r, u }; }
  function puffFrom(p, dir, herb, n, speed, messy) {
    const c = col(herb.color).lerp(col(0xffffff), 0.3);
    for (let i = 0; i < n; i++) smoke.spawn({ p: tmp.copy(p).addScaledVector(dir, rr(0, 0.08)), v: V(dir.x * speed * rr(0.5, 1.4) + rr(-1, 1) * (messy ? 0.25 : 0.1), dir.y * speed * rr(0.5, 1.4) + rr(-1, 1) * (messy ? 0.25 : 0.1), dir.z * speed * rr(0.5, 1.4) + rr(-1, 1) * (messy ? 0.25 : 0.1)), ttl: rr(3.5, 6) * herb.linger, size: rr(0.04, 0.07), grow: rr(0.28, 0.5), color: c, alpha: rr(0.1, 0.2), drag: 1.5, rise: 0.05 });
  }
  function spawnShape(kind, herb, center, fwd, scale, from) {
    const b = basis(), pts = shapePts(kind), c = col(herb.color).lerp(col(0xffffff), 0.18), gc = col(herb.glow);
    const sh = { kind, herb, c: center.clone(), r: b.r, u: b.u, f: fwd.clone(), scale, t: 0, ttl: (kind === 'ring' ? 5 : kind === 'firefly' ? 16 : 9) * herb.linger, items: [], seed: rr(0, 100), vel: fwd.clone().multiplyScalar(kind === 'ring' ? 0.55 : 0.22), popped: false, acc: 0 };
    for (const q of pts) {
      const isSmoke = !(q.node || q.fly);
      if (isSmoke) { const i = smoke.spawn({ p: tmp.copy(from).add(tmp2.set(rr(-0.03, 0.03), rr(-0.03, 0.03), rr(-0.03, 0.03))), target: true, ttl: sh.ttl + 3, size: q.line ? 0.028 : q.fill ? 0.12 : 0.04, grow: q.line ? 0.034 : q.fill ? 0.16 : 0.058, color: c, alpha: q.line ? 0.6 : q.fill ? 0.16 : 0.6 }); sh.items.push({ pool: smoke, i, g: smoke.gen[i], q }); }
      if (q.b) { const i = glint.spawn({ p: from, target: true, ttl: sh.ttl + 3, size: q.node || q.fly ? 0.05 : 0.028, color: gc, alpha: q.fly ? 0.95 : 0.8, twinkle: q.fly ? rr(2, 5) : rr(5, 9) }); sh.items.push({ pool: glint, i, g: glint.gen[i], q }); }
    }
    shapes.push(sh); return sh;
  }
  function shapeFor(herb, from, dir, deep) {
    const b = basis(), c = from.clone().addScaledVector(dir, rr(1.25, 1.5)).addScaledVector(b.u, 0.16), off = (x, y) => c.clone().addScaledVector(b.r, x).addScaledVector(b.u, y);
    const k = 1.2 + deep * 0.6;
    switch (herb.shape) {
      case 'moth': spawnShape('moth', herb, off(-0.22, 0.02), dir, 0.1 * k, from); spawnShape('moth', herb, off(0.2, 0.14), dir, 0.075 * k, from); spawnShape('moth', herb, off(0.03, -0.14), dir, 0.06 * k, from); break;
      case 'flame': spawnShape('flame', herb, off(0, 0), dir, 0.16 * k, from); spawnShape('star', herb, off(-0.26, 0.16), dir, 0.06 * k, from); spawnShape('star', herb, off(0.27, 0.06), dir, 0.045 * k, from); break;
      case 'cloud': spawnShape('cloud', herb, off(0, 0.08), dir, 0.2 * k, from); break;
      case 'firefly': spawnShape('firefly', herb, off(0, 0), dir, 0.34 * k, from); break;
      case 'heart': spawnShape('heart', herb, off(-0.08, 0), dir, 0.15 * k, from); spawnShape('heart', herb, off(0.2, 0.14), dir, 0.07 * k, from); break;
      case 'constellation': spawnShape('constellation', herb, off(0, 0.05), dir, 0.3 * k, from); break;
    }
  }
  function releaseShape(sh, pop) {
    if (sh.popped) return; sh.popped = true;
    for (const it of sh.items) { if (it.pool.gen[it.i] !== it.g) continue; const j = it.i * 3, P = it.pool;
      if (pop) { tmp.set(P.pos[j] - sh.c.x, P.pos[j + 1] - sh.c.y, P.pos[j + 2] - sh.c.z).normalize().multiplyScalar(rr(0.2, 0.6)); P.v[j] = tmp.x; P.v[j + 1] = tmp.y; P.v[j + 2] = tmp.z; }
      const stars = sh.herb.dim && it.pool === glint && !pop; if (stars) { P.v[j + 1] = rr(0.15, 0.35); }
      P.free(it.i, pop ? rr(0.5, 1.1) : stars ? rr(14, 22) : rr(1.5, 3) * sh.herb.linger); }
    if (pop) { const gc = col(sh.herb.glow); for (let i = 0; i < 22; i++) glint.spawn({ p: sh.c, v: V(rr(-1, 1), rr(-1, 1), rr(-1, 1)).normalize().multiplyScalar(rr(0.25, 0.8)), ttl: rr(0.6, 1.3), size: rr(0.012, 0.03), color: gc, alpha: 0.95, drag: 2.4, rise: -0.12, twinkle: 18 });
      const n = sh.herb.notes; bell(n[(Math.random() * 3) | 0] * (sh.kind === 'firefly' ? 4 : 2), 0.1, 1.6); if (o.onPop) o.onPop(sh.kind, sh.herb); }
  }
  function updateShapes(dt) {
    for (let s = shapes.length - 1; s >= 0; s--) {
      const sh = shapes[s]; if (sh.popped) { shapes.splice(s, 1); continue; }
      const slow = sh.herb.drift; sh.t += dt; sh.vel.multiplyScalar(Math.exp(-1.1 * dt)); sh.c.addScaledVector(sh.vel, dt); sh.c.y += 0.035 * dt * slow;
      sh.c.addScaledVector(sh.r, Math.sin(time * 0.6 + sh.seed) * 0.03 * dt * slow);
      let sx = sh.scale, sy = sh.scale;
      if (sh.kind === 'ring') sx = sy = sh.scale * (1 + sh.t * 1.3);
      if (sh.kind === 'moth') { sx *= 0.35 + 0.65 * Math.abs(Math.sin(time * 5 * slow + sh.seed)); sh.c.addScaledVector(sh.r, Math.sin(time * 1.3 + sh.seed) * 0.12 * dt).addScaledVector(sh.u, Math.cos(time * 1.7 + sh.seed) * 0.1 * dt); }
      if (sh.kind === 'flame') sy *= 1 + 0.12 * Math.sin(time * 9 + sh.seed);
      if (sh.kind === 'heart') { const beat = 1 + 0.07 * Math.max(0, Math.sin(time * 4.2 + sh.seed)); sx *= beat; sy *= beat; }
      for (const it of sh.items) { if (it.pool.gen[it.i] !== it.g) continue; const q = it.q, j = it.i * 3; let x = q.x, y = q.y;
        if (q.fly) { x = Math.sin(time * q.fly[0] + q.fly[2]) * q.fly[4]; y = Math.cos(time * q.fly[1] + q.fly[3]) * q.fly[4] * 0.7; }
        if (q.lick) x += Math.sin(time * 7 + y * 4 + sh.seed) * 0.08 * (y + 1);
        if (sh.kind === 'ring') { tmp.copy(sh.c).addScaledVector(sh.r, x * sx).addScaledVector(sh.u, y * sy); }
        else tmp.copy(sh.c).addScaledVector(sh.r, x * sx).addScaledVector(sh.u, y * sy);
        it.pool.tg[j] = tmp.x; it.pool.tg[j + 1] = tmp.y; it.pool.tg[j + 2] = tmp.z; }
      sh.acc += dt;
      if (sh.kind === 'cloud' && sh.acc > 0.09 && sh.t > 1.2) { sh.acc = 0; glint.spawn({ p: tmp.copy(sh.c).addScaledVector(sh.r, rr(-0.6, 0.6) * sx).addScaledVector(sh.u, -0.3 * sy), v: V(0, -0.45, 0), ttl: 0.9, size: 0.012, color: col(0xcfeaff), alpha: 0.8, drag: 0 }); }
      if (sh.kind === 'heart' && sh.acc > 0.5 && sh.t > 1) { sh.acc = 0; glint.spawn({ p: tmp.copy(sh.c).addScaledVector(sh.r, rr(-1, 1) * sx).addScaledVector(sh.u, rr(-0.5, 0.8) * sy), v: V(rr(-0.05, 0.05), -0.12, rr(-0.05, 0.05)), ttl: 3, size: 0.022, color: col(0xff9dbb), alpha: 0.7, drag: 0.3, twinkle: 3 }); }
      if (sh.t > sh.ttl) releaseShape(sh, false);
    }
  }
  function popAt() { let best = null, bd = 1e9; for (const sh of shapes) { if (sh.t < 0.8) continue; screenOf(sh.c, sc); if (!sc.front) continue; const d = Math.hypot(ptr.px - sc.x, ptr.py - sc.y), lim = sc.h * clamp(sh.scale * (sh.kind === 'ring' ? 1 + sh.t : 1) * 0.9, 0.05, 0.22); if (d < lim && d < bd) { bd = d; best = sh; } }
    if (best) { releaseShape(best, true); return true; }
    for (const b of bubbles) { if (b.ttl <= 0) continue; screenOf(b.s.position, sc); if (sc.front && Math.hypot(ptr.px - sc.x, ptr.py - sc.y) < sc.h * 0.05) { popBubble(b); return true; } }
    return false; }
  function popBubble(b) { b.ttl = 0; b.s.visible = false; for (let i = 0; i < 8; i++) glint.spawn({ p: b.s.position, v: V(rr(-1, 1), rr(-1, 1), rr(-1, 1)).multiplyScalar(0.3), ttl: 0.5, size: 0.012, color: col(0xe8f6ff), alpha: 0.9, drag: 2 }); burst(4200, 0.05, 0.2, 4); bell(rr(900, 1500), 0.04, 0.5); }

  function startInhale() { if (S.step !== 'smoke' || S.busy || S.draws >= S.maxDraws || S.exhale > 0) return; S.inhaling = true; S.over = 0; audio(); }
  function endInhale() {
    if (!S.inhaling) return; S.inhaling = false; setBreath(0, 600); if (S.breath < 0.04) { S.breath = 0; return; }
    S.exhaleK = S.breath; S.exhale = 0.45 + S.breath * 2.1; S.exhaleT = S.exhale; S.draws++; S.level = Math.min(1, S.level + 0.1 + S.breath * 0.14); sfx('pipe/pipe_puff', { volume: 0.25 + S.breath * 0.3 }); emitAcc = 0;
    S.exHerb = HERBS[S.herbs[S.draws % S.herbs.length]];
    if (S.exhaleK < 0.3) { const b = basis(), from = mouthWorld(); spawnShape('ring', S.exHerb, from.clone().addScaledVector(b.f, 0.3), b.f, 0.045, from); S.exhale = 0.3; }
    if (S.draws >= S.maxDraws) { const c = companions[S.holder] || companions[0]; later(2.5, () => { if (S.active && S.step === 'smoke') { if (c) say(c, 'done'); smokePills(); } }); }
  }
  const mouthWorld = () => H.localToWorld(MOUTH.clone());
  function cough() { S.inhaling = false; S.breath = 0; setBreath(0, 600); coughSound(520); S.shake = 0.6; const b = basis(); puffFrom(mouthWorld().addScaledVector(b.f, 0.25), b.f, HERBS[S.herbs[0]], 30, 0.6, true); note('A bit deep, that one. No harm done.', '[You, coughing]'); S.draws++; smokePills(); }

  // ------------------------------------------------------------------ tweens
  const tweens = [];
  function tween(dur, fn, done) { tweens.push({ t: 0, dur, fn, done }); }
  const nothing = () => {}, later = (sec, fn) => tween(sec, nothing, fn);       // frame time, so a paused room pauses the ritual too

  // ------------------------------------------------------------------ pointer and keys
  function setPtr(e) { const r = dom.getBoundingClientRect(); const nx = ((e.clientX - r.left) / r.width) * 2 - 1, ny = -((e.clientY - r.top) / r.height) * 2 + 1; ptr.vx = e.clientX - ptr.px; ptr.vy = e.clientY - ptr.py; ptr.x = nx; ptr.y = ny; ptr.px = e.clientX; ptr.py = e.clientY; ptr.has = true; }
  function planeLocal(y) { ray.setFromCamera(ptr, camera); plane.set(tmp.set(0, 1, 0), -(at.y + y)); if (!ray.ray.intersectPlane(plane, hit)) return null; hit.sub(tmp.set(at.x, at.y, at.z)).applyAxisAngle(tmp.set(0, 1, 0), -at.yaw); return hit; }
  function primaryDown(fromKey) {
    audio(); if (au.ctx && au.ctx.state === 'suspended') au.ctx.resume();
    const s = S.step;
    if (s === 'pick') { if (S.held) { if (near(GR_TOP, 0.1)) dropSprig(); return; } if (fromKey) return; const i = pots.findIndex(P => near(P.top, 0.07)); if (i >= 0) grabSprig(pots[i]); }
    else if (s === 'grind') { S.grindAng = null; }
    else if (s === 'scoop') { if (fromKey) { if (!S.held) grabPinch(); dropPinch(); return; } if (S.held) { if (near(BOWL, 0.09)) dropPinch(); } else if (near(GR_TOP, 0.1)) grabPinch(); }
    else if (s === 'tamp') { if (fromKey || near(BOWL, 0.1)) { S.pressing = true; S.pressT = 0; S.pressDone = false; } }
    else if (s === 'match') { if (fromKey || near(MB_TOP, 0.09)) takeMatch(); }
    else if (s === 'strike') { if (fromKey || near(MB_TOP, 0.1)) autoStrike(); }
    else if (s === 'light') { /* held: handled each frame */ }
    else if (s === 'smoke') { if (!fromKey && popAt()) return; startInhale(); }
  }
  function primaryUp() {
    const s = S.step;
    if (s === 'pick' && S.held && near(GR_TOP, 0.1)) dropSprig();
    else if (s === 'scoop' && S.held && near(BOWL, 0.09)) dropPinch();
    else if (s === 'tamp') { S.pressing = false; if (!S.pressDone) { S.pressT = 0; setFill(); } }
    else if (s === 'smoke') endInhale();
  }
  function autoStrike() { if (!S.held || S.held.auto || S.lit) return; S.held.auto = true; const m = S.held.obj, a = m.position.clone(), b = V(MB.x - 0.03, 0.045, MB.z + 0.03);
    tween(0.18, k => m.position.lerpVectors(a, b, k), () => tween(0.16, k => m.position.set(b.x + k * 0.07, b.y, b.z - k * 0.025), () => { if (S.held) { S.held.auto = false; loc.copy(m.position); loc.y = 0.1; } strike(); })); }
  ui.addEventListener('pointerdown', e => { if (!S.active) return; setPtr(e); try { ui.setPointerCapture(e.pointerId); } catch (x) {} S.primary = true; primaryDown(false); e.preventDefault(); });
  ui.addEventListener('pointermove', e => { if (S.active) setPtr(e); });
  const up = e => { if (!S.active) return; setPtr(e); if (S.primary) { S.primary = false; primaryUp(); } };
  ui.addEventListener('pointerup', up); ui.addEventListener('pointercancel', up);
  ui.addEventListener('contextmenu', e => e.preventDefault());
  $('.pr-leave').addEventListener('pointerdown', e => e.stopPropagation()); $('.pr-leave').addEventListener('click', e => { e.stopPropagation(); api.stop(); });
  function onKey(e) {
    if (!S.active) return; const down = e.type === 'keydown';
    if (e.code === 'Escape') { if (down) api.stop(); e.stopPropagation(); return; }
    if (e.code === 'Space' || e.code === 'KeyE' || e.code === 'Enter') { e.preventDefault(); e.stopPropagation(); if (down && !e.repeat) { if (e.code === 'Enter' && S.step === 'pick') return closeGrinder(); S.key = true; primaryDown(true); } else if (!down) { S.key = false; primaryUp(); } return; }
    if (down && S.step === 'pick' && /^Digit[1-6]$/.test(e.code)) { e.stopPropagation(); if (S.held) return; grabSprig(pots[+e.code.slice(5) - 1]); dropSprig(); return; }
    if (/^(Key[WASDQ]|Arrow.*|Shift.*)$/.test(e.code)) e.stopPropagation();      // the room should not walk off while we sit
  }
  root.addEventListener('keydown', onKey, true); root.addEventListener('keyup', onKey, true);

  // ------------------------------------------------------------------ reset
  function resetProps() {
    if (S.held) { L.remove(S.held.obj); S.held = null; } while (inGrinder.children.length) inGrinder.remove(inGrinder.children[0]);
    inGrinder.visible = true; inGrinder.scale.setScalar(1); ground.visible = false; lid.position.set(0, 0.042, 0); lid.visible = false; fill.visible = false; flame.visible = false; thumb.visible = false;
    if (pipe.parent !== L) { L.attach(pipe); } pipe.position.copy(STAND); pipe.rotation.set(0, STAND_YAW, 0); pipe.scale.setScalar(1);
    for (const P of pots) P.plant.scale.setScalar(1);
    Object.assign(S, { herbs: [], helped: S.helped, grind: 0, pinches: 0, presses: 0, pressT: 0, pressing: false, lit: false, lightP: 0, breath: 0, inhaling: false, exhale: 0, draws: 0, ember: 0, busy: false, guest: null, drawPose: 0 });
    setBreath(0, 600);
  }
  lid.visible = true;

  // ------------------------------------------------------------------ per-frame
  function update(dt) {
    if (S.dead) return;
    dt = Math.min(dt || 0.016, 0.05); time += dt;
    for (let i = tweens.length - 1; i >= 0; i--) { const tw = tweens[i]; tw.t += dt; const k = clamp(tw.t / tw.dur, 0, 1); tw.fn(smooth(k)); if (k >= 1) { tweens.splice(i, 1); if (tw.done) tw.done(); } }
    for (const P of pots) P.halo.material.opacity = 0.12 + 0.07 * Math.sin(time * 1.4 + P.top.x * 20) + (S.active && S.step === 'pick' && pots[hoverPot] === P ? 0.2 : 0);
    const slowAll = S.herbs.length ? Math.min.apply(null, S.herbs.map(h => HERBS[h].drift)) : 1;
    const anyFx = smoke.live || glint.live || shapes.length || S.active;
    if (anyFx || !update.idle) { const uS = (dom.height || dom.clientHeight || 800) * 0.5 / Math.tan(camera.fov * Math.PI / 360); smoke.m.uniforms.uScale.value = glint.m.uniforms.uScale.value = uS;
      updateShapes(dt); smoke.update(dt, time, slowAll); glint.update(dt, time, 1); update.idle = !anyFx; }
    for (const b of bubbles) { if (b.ttl <= 0) continue; b.t += dt; if (b.t > b.ttl) { popBubble(b); continue; } b.v.multiplyScalar(Math.exp(-1.2 * dt)); b.s.position.addScaledVector(b.v, dt); b.s.position.y += 0.06 * dt; b.s.position.x += Math.sin(time * 1.3 + b.ph) * 0.02 * dt; const r = b.r * Math.min(1, b.t / 0.4) * (1 + 0.05 * Math.sin(time * 5 + b.ph)); b.s.scale.set(r * 2, r * 2, 1); }
    // mood: level fades when you stop, and drives tint, light, drone and the host hook
    S.level = Math.max(0, S.level - dt * (S.active && S.step === 'smoke' ? 0.012 : 0.05));
    const lv = S.level, mc = S.herbs.length ? blendColor(0.5 + 0.5 * Math.sin(time * 0.3)) : null;
    if (mc) { moodLight.color.copy(mc); moodLight.intensity = lv * (HERBS[S.herbs[0]].warm ? 1.3 : 0.7) * (o.lightScale || 1); moodLight.position.copy(camera.position).addScaledVector(camera.getWorldDirection(tmp), 1.1);
      const cs = '#' + mc.getHexString(), dim = S.herbs.some(h => HERBS[h].dim) ? lv * 0.35 : 0; tintEl.style.background = 'radial-gradient(ellipse at 50% 55%, rgba(0,0,0,' + dim.toFixed(2) + ') 0%, ' + cs + '55 70%, ' + cs + '99 100%)'; tintEl.style.opacity = (lv * 0.55).toFixed(2);
      if (au.ctx) { const hs = HERBS[S.herbs[0]]; au.drone.forEach((os, i) => os.frequency.setTargetAtTime(hs.notes[i] * (i === 2 ? 1.003 : 1), au.ctx.currentTime, 0.5)); au.droneG.gain.setTargetAtTime(soundOn() ? lv * 0.035 : 0, au.ctx.currentTime, 0.6); } }
    else { moodLight.intensity = 0; tintEl.style.opacity = 0; if (au.ctx) au.droneG.gain.setTargetAtTime(0, au.ctx.currentTime, 0.4); }
    const lvR = Math.round(lv * 20); if (lvR !== effectSent) { effectSent = lvR; if (o.onEffect) o.onEffect({ level: lv, herbs: S.herbs.slice(), color: mc ? mc.getHex() : 0xffffff, dim: S.herbs.some(h => HERBS[h].dim) ? lv : 0, warm: S.herbs.some(h => HERBS[h].warm) ? lv : 0, bubbles: S.herbs.some(h => HERBS[h].bubbles) }); }
    // ember
    const eg = S.ember * (0.25 + 0.2 * Math.sin(time * 3) * 0.3 + (S.inhaling ? 0.75 * Math.min(1, S.breath * 2 + 0.3) : 0) + (S.guest && S.guest.phase === 'draw' ? 0.8 : 0) + (S.step === 'light' ? S.lightP : 0));
    emberMat.opacity = clamp(eg * 1.4, 0, 1); emberGlow.material.opacity = clamp(eg, 0, 1) * 0.9; const es = 0.05 + eg * 0.09; emberGlow.scale.set(es, es, 1);
    if (S.ember > 0 && Math.random() < dt * (S.inhaling || (S.guest && S.guest.phase === 'draw') ? 5 : 0.8)) { const w = pipe.localToWorld(V(0, BOWL_TOP, 0)); smoke.spawn({ p: w, v: V(rr(-0.02, 0.02), rr(0.06, 0.14), rr(-0.02, 0.02)), ttl: rr(2, 3.5), size: 0.012, grow: 0.07, color: S.herbs.length ? col(blendColor(Math.random()).getHex()).lerp(col(0xffffff), 0.4) : col(0xdddddd), alpha: 0.16, drag: 0.6, rise: 0.04 }); }
    if (!S.active && view.k >= 1) return;

    // camera
    if (view.k < 1) { view.k = Math.min(1, view.k + dt / view.dur); const k = smooth(view.k); view.cur.pos.lerpVectors(view.from.pos, view.to.pos, k); view.cur.yaw = angLerp(view.from.yaw, view.to.yaw, k); view.cur.pitch = lerp(view.from.pitch, view.to.pitch, k);
      if (view.k >= 1 && view.release) { S.active = false; ui.hidden = true; if (o.onEnd) o.onEnd(); return; } }
    let yaw = view.cur.yaw, pitch = view.cur.pitch, sway = 0;
    if (S.step === 'smoke') { const dp = S.inhaling ? 1 : 0; S.drawPose += (dp - S.drawPose) * Math.min(1, dt * (dp ? 3 : 2.2)); const free = 1 - S.drawPose * 0.75;
      view.aimYaw += ((ptr.has ? -ptr.x * 0.5 : 0) * free - view.aimYaw) * Math.min(1, dt * 3); view.aimPitch += ((ptr.has ? ptr.y * 0.3 : 0) * free - S.drawPose * (lie.pitch + 0.42) - view.aimPitch) * Math.min(1, dt * 3);
      sway = Math.sin(time * 0.8) * 0.006 * (1 + lv * 2); yaw += view.aimYaw * smooth(view.k) + sway; pitch += view.aimPitch * smooth(view.k) + Math.sin(time * 0.55) * 0.008 * (1 + lv * 2); }
    else { view.aimYaw *= 0.9; view.aimPitch *= 0.9; if (ptr.has && view.k >= 1 && !view.release) { yaw += -ptr.x * 0.05; pitch += ptr.y * 0.03; } }
    if (S.shake > 0) { S.shake -= dt; yaw += Math.sin(time * 40) * 0.012 * S.shake; pitch -= Math.abs(Math.sin(time * 14)) * 0.05 * S.shake; }
    camera.position.copy(view.cur.pos); camera.rotation.set(pitch, yaw, 0, 'YXZ'); camera.updateMatrixWorld();
    H.position.copy(view.cur.pos); H.rotation.set(0, view.cur.yaw, 0); H.updateMatrixWorld(true);       // the head frame: where your mouth is, sitting or lying back
    if (!S.active) return;
    S.t += dt; const prim = S.primary || S.key;

    // what is in the hand follows the pointer over the tray
    const atMouth = pipe.parent === H && S.step !== 'smoke';
    if (atMouth) { pipe.position.lerp(tmp.set(0, -0.118, -0.185), Math.min(1, dt * 6)); pipe.rotation.set(0, angLerp(pipe.rotation.y, Math.atan2(MOUTH.z - pipe.position.z, -(MOUTH.x - pipe.position.x)), Math.min(1, dt * 6)), 0);
      pipe.updateMatrixWorld(true); pipe.localToWorld(bowlW.set(0.006, BOWL_TOP + 0.01, 0)); }
    if (S.held && !S.held.auto && S.held.kind === 'match' && S.step === 'light' && atMouth) {       // the lit match is carried up to the bowl at your mouth
      ray.setFromCamera(ptr, camera); plane.setFromNormalAndCoplanarPoint(camera.getWorldDirection(tmp), bowlW);
      if (ray.ray.intersectPlane(plane, hit)) { if (S.key || !ptr.has) hit.copy(bowlW); else if (hit.distanceTo(bowlW) < 0.04) hit.lerp(bowlW, 0.7); loc.copy(L.worldToLocal(hit)); }
      const ob = S.held.obj; ob.position.lerp(loc, Math.min(1, dt * 14)); ob.rotation.set(0, 0.5, 0.35); }
    else if (S.held && !S.held.auto) { const h = planeLocal(S.held.kind === 'match' ? 0.075 : 0.13); if (h) { loc.x = clamp(h.x, -0.48, 0.48); loc.z = clamp(h.z, -0.28, 0.32); loc.y = S.held.kind === 'match' ? 0.075 : 0.13; }
      const magnet = S.held.kind === 'sprig' ? GR_TOP : S.held.kind === 'pinch' ? BOWL : null; if (magnet && near(magnet, 0.07)) { loc.x = lerp(loc.x, magnet.x, 0.5); loc.z = lerp(loc.z, magnet.z, 0.5); loc.y = magnet.y + 0.05; }
      const ob = S.held.obj, pv = tmp2.copy(ob.position); ob.position.lerp(loc, Math.min(1, dt * 18));
      if (S.held.kind === 'match') { ob.rotation.set(0, 0.5, S.lit ? 0.35 : 0.1);
        if (S.step === 'strike' && !S.lit) { const sp = pv.distanceTo(ob.position) / dt, d = Math.hypot(ob.position.x - MB.x, ob.position.z - MB.z); if (S.t > 0.45 && d < 0.075 && sp > 0.45 && Math.hypot(ptr.vx, ptr.vy) > 3) { S.strikes++; strike(); } } } }
    if (S.step === 'pick') { hoverPot = S.held ? -1 : pots.findIndex(P => near(P.top, 0.07)); if (hoverPot >= 0) { const P = pots[hoverPot], hb = P.herb; screenOf(localToWorld(tmp2.copy(P.top).setY(0.24), tmp2), sc);
        const html = '<b>' + hb.name + '</b><i>' + hb.blend + ' blend · ' + hb.mood + '</i>' + hb.effect; if (cardEl._h !== html) { cardEl._h = html; cardEl.innerHTML = html; } cardEl.style.left = clamp(sc.x, 150, innerWidth - 150) + 'px'; cardEl.style.top = Math.max(110, sc.y) + 'px'; cardEl.classList.add('on'); } else cardEl.classList.remove('on');
      ui.style.cursor = hoverPot >= 0 ? 'grab' : S.held ? 'grabbing' : 'default'; }
    else if (S.step === 'grind') { if (S.key) grindBy(dt * 5.5); else if (S.primary) { screenOf(localToWorld(GR_TOP, tmp2), sc); const a = Math.atan2(ptr.py - sc.y, ptr.px - sc.x), d = Math.hypot(ptr.py - sc.y, ptr.px - sc.x);
        if (S.grindAng !== null && d > 8 && d < sc.h * 0.45) { let da = a - S.grindAng; if (da > Math.PI) da -= TAU; if (da < -Math.PI) da += TAU; if (Math.abs(da) < 1.2) grindBy(da); } S.grindAng = a; } else S.grindAng = null; }
    else if (S.step === 'tamp') { const h = planeLocal(0.06); if (h) { tmp.set(clamp(h.x, -0.45, 0.45), 0.1, clamp(h.z, -0.25, 0.3)); if (S.pressing || near(BOWL, 0.06)) tmp.set(BOWL.x, S.pressing ? fill.position.y + STAND.y + 0.014 : BOWL.y + 0.035, BOWL.z); thumb.position.lerp(tmp, Math.min(1, dt * 14)); }
      if (S.pressing && !S.pressDone) { S.pressT += dt; setFill(); if (S.pressT >= 0.5) { S.pressDone = true; S.presses++; S.pressT = 0; setFill(); burst(260, 0.12, 0.4, 1); const d = '●'.repeat(S.presses) + '○'.repeat(3 - S.presses); hint(hold + ' on the bowl to pack it with your thumb', '<span class="pr-dots">' + d + '</span>');
          if (S.presses >= 3) { S.pressing = false; setStep('busy'); hint('Packed snug'); later(0.65, () => S.active && S.step === 'busy' && setStep('match')); } } } }
    else if (S.step === 'light') {
      const m = S.held && S.held.obj, over = m && atMouth && m.position.distanceTo(L.worldToLocal(tmp.copy(bowlW))) < 0.03;
      if (over && prim && S.lit) { S.lightP += dt / 1.5; setBreath(0.1, 800); S.ember = Math.max(S.ember, S.lightP); if (S.lightP >= 1) { setBreath(0, 600); pipeLit(); } } else { setBreath(0, 600); S.lightP = Math.max(0, S.lightP - dt * 0.3); }
      S.dip = lerp(S.dip || 0, over && prim ? 1 : 0, Math.min(1, dt * 8)); }
    // the match flame and its burn
    if (S.held && S.held.kind === 'match' && S.lit) { S.burn += dt; const m = S.held.obj, k = clamp(S.burn / 14, 0, 1); m.userData.head.material.color.setHex(0x1a1512); m.userData.stick.material.color.setRGB(lerp(0.88, 0.12, k), lerp(0.79, 0.1, k), lerp(0.63, 0.08, k));
      m.updateMatrixWorld(true); flame.position.copy(L.worldToLocal(m.localToWorld(tmp.set(0.002, 0.001, 0)))); const fs = (0.03 - 0.008 * k) * (1 + 0.12 * Math.sin(time * 23) + 0.08 * Math.sin(time * 37)) * (1 - (S.dip || 0) * 0.3); flame.scale.set(fs * 0.55, fs * 1.6, 1); flame.material.rotation = -(S.dip || 0) * 0.5;
      flameLight.position.copy(flame.getWorldPosition(tmp)); flameLight.intensity = (0.55 + 0.1 * Math.sin(time * 19)) * (o.lightScale || 1); if (S.burn > 14 && S.step === 'light') matchOut(false); }
    else flameLight.intensity = 0;

    // lying back: the pipe rests in a companion's hand and comes to your mouth when you draw
    if (S.step === 'smoke') {
      const herbs = S.herbs.map(h => HERBS[h]), lung = Math.max.apply(null, herbs.map(h => h.lung)), noCough = herbs.some(h => h.noCough);
      if (S.inhaling) { if (!prim) endInhale(); else { S.breath = Math.min(1, S.breath + dt / (2.3 * lung)); setBreath(0.06 + S.breath * 0.1, 500 + S.breath * 900); if (Math.random() < dt * 9) burst(rr(2500, 5000), 0.03, 0.05, 6);
          if (S.breath >= 1) { S.over += dt; if (S.over > (noCough ? 1e9 : 1.1)) cough(); } } }
      else if (S.exhale > 0) { S.exhale -= dt; const b = basis(), from = mouthWorld().addScaledVector(b.f, 0.12), k = S.exhale / S.exhaleT; setBreath(0.05 * k + 0.02, 380);
        emitAcc += dt * (22 + 44 * S.exhaleK); while (emitAcc > 1) { emitAcc -= 1; const sp = (0.7 + 0.9 * S.exhaleK) * (0.4 + 0.6 * k); const hb = herbs[(Math.random() * herbs.length) | 0], c = col(hb.color).lerp(col(0xffffff), 0.3);
          smoke.spawn({ p: from, v: V(b.f.x * sp + rr(-1, 1) * 0.16, b.f.y * sp + rr(-1, 1) * 0.16, b.f.z * sp + rr(-1, 1) * 0.16), ttl: rr(3, 5.5) * hb.linger, size: rr(0.03, 0.05), grow: rr(0.16, 0.36), color: c, alpha: rr(0.02, 0.05), drag: 1.1, rise: 0.07 });
          if (hb.shape === 'firefly' && Math.random() < 0.12) glint.spawn({ p: from, v: V(b.f.x * sp + rr(-0.2, 0.2), b.f.y * sp + rr(-0.2, 0.2), b.f.z * sp + rr(-0.2, 0.2)), ttl: rr(2, 5), size: 0.016, color: col(hb.glow), alpha: 0.9, drag: 1.2, rise: 0.05, twinkle: rr(4, 9) });
          if (hb.bubbles && Math.random() < 0.035) spawnBubble(from.clone().addScaledVector(b.f, 0.2), V(b.f.x * sp * 0.6 + rr(-0.1, 0.1), b.f.y * sp * 0.6 + rr(-0.05, 0.15), b.f.z * sp * 0.6 + rr(-0.1, 0.1)), hb.color); }
        if (S.exhale <= 0) { setBreath(0, 600); if (S.exhaleK >= 0.7) { shapeFor(S.exHerb, from, b.f, (S.exhaleK - 0.7) / 0.3); const c = companions[(Math.random() * companions.length) | 0]; if (c && Math.random() < 0.45) later(1.5, () => S.active && say(c, 'shape')); } S.breath = 0; } }
      meterFill.style.width = (S.breath * 100).toFixed(0) + '%'; meterFill.style.background = S.breath >= 0.7 ? '#f2b765' : '#e8dcc0';
      // wave through the smoke to scatter it
      if (!prim && ptr.has && Math.hypot(ptr.vx, ptr.vy) > 6) { const b = basis(), r = dom.getBoundingClientRect(), pv = ptr.vx / r.height * 3, pu = -ptr.vy / r.height * 3; let n = 0;
        for (let i = 0; i < smoke.max && n < 400; i++) { if (smoke.ttl[i] <= 0 || smoke.hasT[i]) continue; n++; const j = i * 3; tmp.set(smoke.pos[j], smoke.pos[j + 1], smoke.pos[j + 2]).project(camera); if (tmp.z > 1) continue;
          const dx = (tmp.x - ptr.x) * r.width / r.height, dy = tmp.y - ptr.y; if (dx * dx + dy * dy < 0.03) { smoke.v[j] += (b.r.x * pv + b.u.x * pu) * 0.5; smoke.v[j + 1] += (b.r.y * pv + b.u.y * pu) * 0.5; smoke.v[j + 2] += (b.r.z * pv + b.u.z * pu) * 0.5; } } }
      ptr.vx = ptr.vy = 0;
      const c = companions[S.holder], side = c ? c.side || -1 : 0, dp = smooth(S.drawPose), g = S.guest;
      const rest = c ? tmp.set(side * 0.24, 0.0 + Math.sin(time * 1.1) * 0.006, -0.42) : tmp.set(0.05, -0.3, -0.2); if (c && c.anchor) H.worldToLocal(c.anchor.getWorldPosition(rest));
      const draw = tmp2.set(0, -0.118, -0.185); let target = rest.lerp(draw, dp), ax = MOUTH.x, az = MOUTH.z;
      if (g) { const gm = H.worldToLocal(guestMouth(g.c, aim)), hl = Math.hypot(gm.x, gm.z) || 1, out = g.phase === 'out' ? 0.3 : 0.152;      // stem to her lips: the bowl sits a stem's length toward you
        target = tmp.set(gm.x - gm.x / hl * out, gm.y - (g.phase === 'out' ? 0.12 : 0.045), gm.z - gm.z / hl * out); ax = gm.x; az = gm.z; }
      pipe.position.lerp(target, Math.min(1, dt * (g ? 3.2 : 5))); const dx = ax - pipe.position.x, dz = az - pipe.position.z; pipe.rotation.set(0, angLerp(pipe.rotation.y, Math.atan2(dz, -dx), Math.min(1, dt * 6)), g ? 0 : (1 - dp) * 0.12 * (side || 1));
      // no arms are drawn here: in a companion's keeping the pipe rides a small hover charm in her colour, or her own hand if the room has figures
      const keeper = g ? g.c : c;
      if (o.onHold) o.onHold(keeper || null, H.localToWorld(tmp3.copy(target)), dp, api);
      if (keeper && o.charm !== false && Math.random() < dt * 7) { pipe.localToWorld(tmp.set(rr(-0.11, 0.01), rr(-0.02, 0.03), rr(-0.02, 0.02))); glint.spawn({ p: tmp, v: V(0, -0.03, 0), ttl: rr(0.6, 1.2), size: 0.009, color: col(keeper.color || 0xffe2a0), alpha: 0.75, drag: 1, twinkle: rr(10, 18) }); }
    }
  }

  // ------------------------------------------------------------------ public
  const api = {
    group: G, live: L, fx: FX, HERBS, companions, update, toWorld: v => localToWorld(v, V()), spots: { grinder: GR_TOP, bowl: BOWL, matchbox: MB_TOP },
    get active() { return S.active; }, get step() { return S.step; },
    state: () => ({ active: S.active, step: S.step, herbs: S.herbs.slice(), grind: S.grind, pinches: S.pinches, presses: S.presses, lit: S.lit, lightP: S.lightP, ember: S.ember, breath: S.breath, draws: S.draws, maxDraws: S.maxDraws, level: S.level, helped: S.helped, holder: companions[S.holder] ? companions[S.holder].id : 'self', guest: S.guest ? S.guest.c.id + ':' + S.guest.phase : null, pipeAtMouth: pipe.parent === H, shapes: shapes.map(s => s.kind), smoke: smoke.live, glints: glint.live, bubbles: bubbles.filter(b => b.ttl > 0).length }),
    start() {
      if (S.active) return; S.active = true; tweens.length = 0; S.helped = null; S.holder = 0; resetProps(); smoke.clear(); glint.clear(); shapes.length = 0;
      if (document.pointerLockElement && document.exitPointerLock) document.exitPointerLock();
      view.saved = readCamera(); view.cur = { pos: view.saved.pos.clone(), yaw: view.saved.yaw, pitch: view.saved.pitch }; goView(seat, 1.4); ptr.has = false;
      ui.hidden = false; lid.visible = false; setStep('pick'); if (o.onStart) o.onStart(); audio();
    },
    stop() {
      if (!S.active || view.release) return; for (const sh of shapes) releaseShape(sh, false); tweens.length = 0; S.inhaling = false; resetProps(); lid.visible = true; S.step = 'idle'; hint(''); pills([]); cardEl.classList.remove('on'); meterEl.classList.remove('on');
      goView(view.saved, 1.4, true);
    },
    // QA: where a target sits on screen (pot0..pot5, grinder, bowl, matchbox), in client pixels
    where(name) { const v = name === 'grinder' ? GR_TOP : name === 'bowl' ? BOWL : name === 'matchbox' ? MB_TOP : pots[+name.slice(3)].top; const s = screenOf(localToWorld(v, V()), {}); return { x: s.x, y: s.y }; },
    // test and accessibility helpers: do the current step's action without the pointer
    act: { pick: i => { grabSprig(pots[i]); dropSprig(); }, close: closeGrinder, grind: k => grindBy(TAU * 3 * (k === undefined ? 1 : k)), pinch: () => { grabPinch(); dropPinch(); }, takeMatch, strike, helpGrind: () => helpGrind(companions.find(c => c.helps === 'grind')), helpMatch: () => helpMatch(companions.find(c => c.helps === 'match')), offer: i => offer(companions[i]), setHolder, key: on => { if (on) { S.key = true; primaryDown(true); } else { S.key = false; primaryUp(); } } },
    dispose() { S.dead = true; S.active = false; root.removeEventListener('keydown', onKey, true); root.removeEventListener('keyup', onKey, true); ui.remove(); for (const g of [G, L, FX, H]) if (g.parent) g.parent.remove(g); if (au.ctx) au.ctx.close(); },
  };
  return api;
}

// Wing kit rooms: one call wires the frame hook, the prompt on the tray, notes, recorded sounds and the walk lock.
function forWing(E, o) {
  o = Object.assign({}, o || {});
  const snd = () => { const b = document.getElementById('snd'); return !b || b.getAttribute('aria-pressed') !== 'false'; };
  const userStart = o.onStart, userEnd = o.onEnd; let prevSlow;
  const r = create(E.T, Object.assign({ scene: E.scene, camera: E.camera, dom: E.renderer.domElement, assets: E.base || '../../assets/', note: E.note, sfx: E.sfx, soundOn: snd,
    woodMaterial: E.mat('walnut', { size: 0.7, c: 0x5a3a22, rough: 0.5 }), clothMaterial: E.mat('linen', { size: 0.3, c: 0xe6dccb, rough: 1 }) }, o, {
    onStart() { prevSlow = E.slow; E.slow = () => 0; const h = document.getElementById('hint'); if (h) h.style.visibility = 'hidden'; if (userStart) userStart(); },
    onEnd() { E.slow = prevSlow; const h = document.getElementById('hint'); if (h) h.style.visibility = ''; if (userEnd) userEnd(); },
  }));
  const proxy = new E.T.Mesh(new E.T.BoxGeometry(0.9, 0.3, 0.56), new E.T.MeshBasicMaterial({ visible: false })); proxy.position.y = 0.12; r.live.add(proxy);
  if (o.prompt !== false) r.prompt = E.use1(proxy, o.label || 'sit down to the herb tray', () => r.start(), { range: o.range || 2.2, enabled: () => !r.active });
  E.each(dt => r.update(dt));
  return r;
}

// Rooms that hand over mid-scene (the Lantern Bath): PipeRitual.start({ E, FOLK, hands, hold, say, V, seat, sc, you, done }).
// The tray is set down in front of the stool, the companions' real hands do the helping and the holding, and done() hands control back.
let hosted = null;
function start(ctx) {
  const E = ctx.E, T = E.T, seat = ctx.seat, F = ctx.FOLK || {}, hands = ctx.hands || (() => {}), hold = ctx.hold || (() => {});
  const sig = Object.keys(F).join();
  if (hosted && (hosted.E !== E || hosted.sig !== sig)) { if (hosted.E === E) hosted.r.dispose(); hosted = null; }
  if (!hosted) {
    const holder = E.group(0, 0, 0);
    // Elenwë plus one more helper: whoever else the room has on its other stool (Wynn the ghost; Juniper in older builds)
    const KNOWN = { wynn: ['Wynn', 0x9fd0ff], juniper: ['Juniper', 0xffd27a] }, other = Object.keys(F).find(k => k !== 'elenwe'), comps = [];
    if (F.elenwe) comps.push({ id: 'elenwe', name: 'Elenwë', side: -1, color: 0xbfe8a8, helps: 'grind', hand: 'R' });
    if (other) comps.push({ id: other, name: (KNOWN[other] || [other.charAt(0).toUpperCase() + other.slice(1)])[0], side: comps.length ? 1 : -1, color: (KNOWN[other] || [0, 0xffe2a0])[1], helps: comps.length ? 'match' : 'grind', hand: comps.length ? 'L' : 'R' });
    const up = new T.Vector3(), hp = new T.Vector3();
    for (const c of comps) c.mouth = out => { const e = (h.ctx.FOLK || F)[c.id], b = e && e.bone && (e.bone.C_Head || e.bone.J_Bip_C_Head); if (!b) return null;      // her lips: a little above and in front of the head bone, toward you
      b.getWorldPosition(hp); up.copy(E.camera.position).sub(hp).setY(0).normalize(); return out.copy(hp).addScaledVector(up, 0.09).setY(hp.y - 0.005); };
    const rest = () => { for (const c of comps) { hands(c.id, null, null, 0.08); hold(c.id, null); } };
    const reach = (c, p, lean, scrub) => hands(c.id, c.hand === 'L' ? p : null, c.hand === 'R' ? p : null, lean, scrub);
    const h = hosted = { E, ctx, comps, sig };
    h.r = forWing(E, { at: { x: seat.x, y: 0.5, z: seat.z + 0.76, yaw: Math.PI }, parent: holder, prompt: false, companions: comps.length ? comps : undefined, charm: !comps.length,
      lie: { pos: [seat.x, 0.86, seat.z - 0.28], yaw: Math.PI, pitch: 0.42 },
      say: ctx.say ? (c, text) => h.ctx.say(c.id, text) : undefined,
      onStep(step) { if (step !== 'busy' && step !== 'smoke') rest(); if (h.ctx.you) h.ctx.you.visible = step !== 'smoke' && !(step === 'busy' && h.r && h.r.state().ember >= 1); },
      onHelp(c, kind, r) { reach(c, r.toWorld(kind === 'grind' ? r.spots.grinder : r.spots.matchbox).add(new T.Vector3(0, 0.05, 0)), 0.45, kind === 'grind' ? 0.5 : 0); },
      onHold(c, p, dp, r) { const puffing = r.state().guest; for (const x of comps) { if (x === c) reach(x, p.clone(), puffing ? 0.05 : 0.32, 0); else hands(x.id, null, null, 0.08); } },
      onPuff(c, phase) { const LBx = h.ctx.LB; if (!LBx) return; try { if (LBx.face) { LBx.face(c.id, 'shut', phase === 'draw' ? 0.7 : 0); LBx.face(c.id, 'surprise', phase === 'cough' ? 0.8 : 0); if (phase === 'done') { LBx.face(c.id, 'smile', 1); LBx.face(c.id, 'shut', 0.4); hands(c.id, null, null, 0.22); if (LBx.talk) { LBx.talk(c.id, 0.9); setTimeout(() => LBx.talk(c.id, 0.7), 1500); }      // afterglow: sleepy-eyed grin, slumped and giggly
          setTimeout(() => { if (h.r && h.r.state().active) { LBx.face(c.id, 'shut', 0.15); LBx.face(c.id, 'smile', 0.7); } }, 6000); } } if (LBx.talk && (phase === 'out' || phase === 'cough')) LBx.talk(c.id, phase === 'cough' ? 1.2 : 0.6); } catch (e) {} },
      onEnd() { rest(); holder.visible = h.r.live.visible = false; if (h.ctx.you) h.ctx.you.visible = true; if (h.ctx.done) h.ctx.done(); },
    });
    if (root.ViewStream) { const vs = root.ViewStream.attach(T, { camera: E.camera, root: holder }); E.each(dt => vs.tick(dt)); h.vs = vs; }
    h.holder = holder;
  }
  hosted.ctx = ctx; hosted.holder.visible = hosted.r.live.visible = true; hosted.r.group.visible = true; if (ctx.sc) ctx.sc.wob = 0;
  hosted.r.start(); return hosted.r;
}

root.PipeRitual = { create, forWing, start, HERBS, ORDER, LINES, get hosted() { return hosted; } };
})(typeof window !== 'undefined' ? window : globalThis);
