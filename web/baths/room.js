// The Baths: a calm, steamy room of stone and water. Nobody else is here.
// Plan (metres, x east, z south): 9 x 7, vaulted to 5.5. Warm pool NW, round pool SE, windows west and north, door east.
(function () {
'use strict';
const W = 9, D = 7, WALL = 0.5, SPRING = 3.8, RISE = 1.7;

Wing.boot({
  id: 'baths', title: 'The Baths',
  intro: 'Two stone pools fed by a warm spring, candles in the walls, tall windows over the garden and the rain. Nobody is here. Take your time.',
  bounds: { x0: 0.15, z0: 0.15, x1: W - 0.15, z1: D - 0.15 }, start: { x: 7.7, z: 3.1, yaw: Math.PI / 2 + 0.25 },
  soundRoom: { roof: 'none', windows: 1, fire: 'none', walls: 'thick', sea: 0.12 },
  focus: [4.5, 0, 3.5], shadowBox: 9, weather: 'rain',
  env: { top: '#9aa8b8', mid: '#c6b9a6', bot: '#4a3e34', spots: [[20, 70, 26, 90, '#e8f0ff'], [60, 70, 26, 90, '#e8f0ff'], [100, 70, 26, 90, '#e8f0ff']] },
  moods: {
    morning: { label: 'morning', sky0: 0x9db4c9, sky1: 0xf1cdb9, skyGrey: 0x8d98a2, sun: 0xffc896, sunI: 2.4, sunPos: [-14, 5, 3.5], hemi: [0xf2e4d2, 0x9a7a58, 0.55], exp: 1.0, env: 0.9, fog: 0xe8d2bc, fogD: 0.02, rainColor: 0xc8d4de, glass: 1, lamps: { night: 0.2, niche: 1 }, steam: 0.3, time: 'day' },
    hot: { label: 'hot baths', sky0: 0x1b2438, sky1: 0x45465a, skyGrey: 0x2c303c, sun: 0x93a8d8, sunI: 0.9, sunPos: [-14, 7, 3.5], hemi: [0x8a7a6a, 0x3a2418, 0.35], exp: 1.15, env: 0.3, fog: 0x2a2a31, fogD: 0.034, rainColor: 0x8899bb, glass: 0.22, lamps: { night: 1.15, niche: 1 }, steam: 1, time: 'night' },
  },
  extraControls: [{ id: 'oilbtn', label: 'next oil', fn: () => window.__baths && window.__baths.nextOil() }],
  build(E) {
    const T = E.T, scene = E.scene;
    const stone = E.mat('flagstone_floor', { size: 1.6, c: 0xb9ad9a, rough: 0.7, tint: [1.7, 1.45, 1.1] });
    const wainM = E.mat('stone_wall', { size: 1.5, c: 0xcbbf9f, rough: 0.9, tint: [1.15, 1.0, 0.82] });
    const plaster = E.mat('limewash_plaster', { size: 1.8, c: 0xd8cdb8, rough: 1, ns: 0.6, tint: [0.95, 0.82, 0.68] });
    const basalt = E.mat('volcanic_rock_tiles', { size: 1.0, c: 0x4a4a4e, rough: 0.8 });
    const cedar = E.mat('japanese_cedar_planks', { size: 1.1, c: 0xa8794b, rough: 0.75, tint: [0.7, 0.58, 0.46] });
    const cedarDark = E.mat('japanese_cedar_planks', { size: 1.1, c: 0x7a5535, tint: 0xb89a80, rough: 0.7 });
    const linen = E.mat('rough_linen', { size: 0.5, c: 0xe8e0d0, rough: 1 });
    const brass = E.flat(0xb88a3a, { metal: 1, rough: 0.35, env: 1.2 });
    const copper = E.flat(0xb06a3c, { metal: 1, rough: 0.4, env: 1.2 });
    const dark = E.flat(0x15120f, { rough: 1 });

    // ---------- shell: floor with the two pools cut out, vault, walls
    const poolA = { x0: 1.0, z0: 1.1, x1: 4.4, z1: 3.5, depth: 0.9 };
    const poolB = { cx: 6.25, cz: 4.85, r: 1.15, depth: 0.7 };
    const fs = new T.Shape(); fs.moveTo(0, 0); fs.lineTo(W, 0); fs.lineTo(W, -D); fs.lineTo(0, -D); fs.lineTo(0, 0);
    const hA = new T.Path(); hA.moveTo(poolA.x0, -poolA.z0); hA.lineTo(poolA.x0, -poolA.z1); hA.lineTo(poolA.x1, -poolA.z1); hA.lineTo(poolA.x1, -poolA.z0); hA.lineTo(poolA.x0, -poolA.z0);
    const hB = new T.Path(); hB.absarc(poolB.cx, -poolB.cz, poolB.r, 0, Math.PI * 2, true);
    fs.holes.push(hA, hB);
    const fg = new T.ShapeGeometry(fs, 40); fg.rotateX(-Math.PI / 2);
    E.worldUV(fg, 1.4);
    const floor = new T.Mesh(fg, stone); floor.receiveShadow = true; scene.add(floor);

    // wall holes: arched windows west, one north, door east
    const winArch = (at, y1) => ({ at, w: 1.3, y0: 1.5, y1, arch: true });
    const holes = { W: [winArch(1.0, 4.45), winArch(2.9, 4.45), winArch(4.8, 4.3), { at: 5.4, w: 0.75, y0: 0, y1: 0.9 }], N: [winArch(4.4, 3.6)], S: [{ at: 1.15, w: 0.9, y0: 0, y1: 1.5 }], E: [{ at: 2.5, w: 1.1, y0: 0, y1: 2.4, door: true }] };
    E.roomWalls(W, D, SPRING, WALL, plaster, holes, null, { W: RISE, E: RISE });
    // N/S walls only reach the springing; the vault closes over them
    // vault: segment of a circle spanning the 7 m width
    const R = (D * D / 4 + RISE * RISE) / (2 * RISE), cy = SPRING + RISE - R, th = Math.asin((D / 2) / R);
    const NV = 40, NX = 12, vp = [], vn = [], vu = [], vi = [];
    for (let i = 0; i <= NV; i++) { const ph = -th + (2 * th) * i / NV; const z = D / 2 + R * Math.sin(ph), y = cy + R * Math.cos(ph);
      for (let j = 0; j <= NX; j++) { const x = W * j / NX; vp.push(x, y, z); const nz = -Math.sin(ph), ny = -Math.cos(ph); vn.push(0, ny, nz); vu.push(x / 1.8, (ph * R) / 1.8); } }
    for (let i = 0; i < NV; i++) for (let j = 0; j < NX; j++) { const a = i * (NX + 1) + j, b = a + 1, c = a + NX + 1, d = c + 1; vi.push(a, c, b, b, c, d); }
    const vg = new T.BufferGeometry(); vg.setAttribute('position', new T.Float32BufferAttribute(vp, 3)); vg.setAttribute('normal', new T.Float32BufferAttribute(vn, 3)); vg.setAttribute('uv', new T.Float32BufferAttribute(vu, 2)); vg.setIndex(vi);
    const vault = new T.Mesh(vg, E.mat('limewash_plaster', { size: 1.8, c: 0xd4c9b4, rough: 1, side: T.DoubleSide, tint: [0.92, 0.8, 0.66] })); vault.receiveShadow = true; scene.add(vault);
    // vault ribs: stone arches every 1.8 m
    for (let i = 0; i <= 5; i++) {
      const x = 0.15 + i * (W - 0.3) / 5, sh = new T.Shape();
      sh.absarc(D / 2, cy, R + 0.12, Math.PI / 2 - th, Math.PI / 2 + th, false); sh.absarc(D / 2, cy, R - 0.02, Math.PI / 2 + th, Math.PI / 2 - th, true);
      const rg = new T.ExtrudeGeometry(sh, { depth: 0.22, bevelEnabled: false, curveSegments: 24 }); rg.rotateY(-Math.PI / 2); E.worldUV(rg, 1.4);
      const rib = new T.Mesh(rg, stone); rib.position.set(x + 0.11, 0, 0); rib.castShadow = rib.receiveShadow = true; scene.add(rib);
    }
    // stone coping rims round both pools
    const rimH = 0.07;
    E.slab(poolA.x0 - 0.2, poolA.z0 - 0.2, poolA.x1 + 0.2, poolA.z0, 0, rimH, basalt); E.slab(poolA.x0 - 0.2, poolA.z1, poolA.x1 + 0.2, poolA.z1 + 0.2, 0, rimH, basalt);
    E.slab(poolA.x0 - 0.2, poolA.z0, poolA.x0, poolA.z1, 0, rimH, basalt); E.slab(poolA.x1, poolA.z0, poolA.x1 + 0.2, poolA.z1, 0, rimH, basalt);
    const rimB = new T.Mesh(new T.RingGeometry(poolB.r, poolB.r + 0.2, 48), basalt); rimB.rotation.x = -Math.PI / 2; rimB.position.set(poolB.cx, rimH, poolB.cz); E.worldUV(rimB.geometry, 1); rimB.receiveShadow = true; scene.add(rimB);
    // basins
    const basin = (x0, z0, x1, z1, d) => { // four sides and a bottom, inside faces
      E.slab(x0 - 0.1, z0 - 0.1, x1 + 0.1, z0, -d, 0, basalt); E.slab(x0 - 0.1, z1, x1 + 0.1, z1 + 0.1, -d, 0, basalt);
      E.slab(x0 - 0.1, z0, x0, z1, -d, 0, basalt); E.slab(x1, z0, x1 + 0.1, z1, -d, 0, basalt);
    };
    basin(poolA.x0, poolA.z0, poolA.x1, poolA.z1, poolA.depth);
    const cylB = new T.Mesh(new T.CylinderGeometry(poolB.r + 0.01, poolB.r + 0.01, poolB.depth, 48, 1, true), E.mat('volcanic_rock_tiles', { size: 1, c: 0x4a4a4e, side: T.BackSide })); E.worldUV(cylB.geometry, 1);
    cylB.position.set(poolB.cx, -poolB.depth / 2, poolB.cz); scene.add(cylB);
    // pool floors: warm pool gets the wren mosaic
    const mosaic = E.canvasTex(512, 384, (g, w, h) => {
      for (let y = 0; y < h; y += 16) for (let x = 0; x < w; x += 16) { const n = Math.random() * 14; g.fillStyle = `rgb(${72 + n},${104 + n},${112 + n})`; g.fillRect(x, y, 15, 15); }
      g.fillStyle = '#e9e1cd'; g.beginPath(); g.ellipse(256, 200, 62, 36, -0.2, 0, 7); g.fill();            // the wren: body
      g.beginPath(); g.arc(318, 172, 24, 0, 7); g.fill(); g.fillStyle = '#c99a5a'; g.beginPath(); g.moveTo(340, 168); g.lineTo(374, 176); g.lineTo(340, 182); g.fill();
      g.fillStyle = '#e9e1cd'; g.beginPath(); g.moveTo(196, 188); g.lineTo(150, 130); g.lineTo(222, 168); g.fill();                                   // tail
      g.strokeStyle = '#3b2e24'; g.lineWidth = 8; g.beginPath(); g.moveTo(240, 232); g.lineTo(236, 262); g.moveTo(268, 232); g.lineTo(272, 262); g.stroke();
      g.fillStyle = '#20180f'; g.beginPath(); g.arc(326, 168, 4, 0, 7); g.fill();
      for (let y = 0; y < h; y += 16) { g.fillStyle = 'rgba(20,28,30,.16)'; g.fillRect(0, y, w, 1); } for (let x = 0; x < w; x += 16) g.fillRect(x, 0, 1, h);
    });
    const bedA = new T.Mesh(new T.PlaneGeometry(poolA.x1 - poolA.x0, poolA.z1 - poolA.z0), new T.MeshStandardMaterial({ map: mosaic, roughness: 0.55 }));
    bedA.rotation.x = -Math.PI / 2; bedA.position.set((poolA.x0 + poolA.x1) / 2, -poolA.depth, (poolA.z0 + poolA.z1) / 2); bedA.receiveShadow = true; scene.add(bedA);
    const bedB = new T.Mesh(new T.CircleGeometry(poolB.r, 48), E.mat('volcanic_rock_tiles', { size: 0.6, c: 0x59595e })); E.worldUV(bedB.geometry, 0.6);
    bedB.rotation.x = -Math.PI / 2; bedB.position.set(poolB.cx, -poolB.depth, poolB.cz); scene.add(bedB);

    // ---------- the water: one normal map that drifts, one colour that the oils change
    const nTex = E.canvasTex(256, 256, (g, w, h) => {
      const im = g.createImageData(w, h);
      for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const u = x / w * 6.2832, v = y / h * 6.2832;
        const dx = 0.5 * Math.cos(2 * u + v) * 2 + 0.35 * Math.cos(u - 3 * v) + 0.25 * Math.cos(4 * u + 2 * v) * 4 + 0.2 * Math.cos(7 * u - 5 * v) * 7;
        const dy = 0.5 * Math.cos(2 * u + v) + 0.35 * Math.cos(u - 3 * v) * -3 + 0.25 * Math.cos(4 * u + 2 * v) * 2 + 0.2 * Math.cos(7 * u - 5 * v) * -5;
        const k = 0.06, nx = -dx * k, ny = -dy * k, nl = Math.hypot(nx, ny, 1), i = (y * w + x) * 4;
        im.data[i] = (nx / nl * 0.5 + 0.5) * 255; im.data[i + 1] = (ny / nl * 0.5 + 0.5) * 255; im.data[i + 2] = (1 / nl * 0.5 + 0.5) * 255; im.data[i + 3] = 255; }
      g.putImageData(im, 0, 0);
    }, { repeat: [3, 2] });
    nTex.encoding = T.LinearEncoding;
    const waterMat = new T.MeshStandardMaterial({ color: 0x5fa9b0, roughness: 0.04, metalness: 0.0, transparent: true, opacity: 0.86, normalMap: nTex, normalScale: new T.Vector2(0.5, 0.5), envMapIntensity: 1.6, depthWrite: false });
    const waterA = new T.Mesh(new T.PlaneGeometry(poolA.x1 - poolA.x0, poolA.z1 - poolA.z0), waterMat); waterA.rotation.x = -Math.PI / 2; waterA.position.set((poolA.x0 + poolA.x1) / 2, -0.12, (poolA.z0 + poolA.z1) / 2); waterA.renderOrder = 2; scene.add(waterA);
    const waterB = new T.Mesh(new T.CircleGeometry(poolB.r, 48), waterMat); waterB.rotation.x = -Math.PI / 2; waterB.position.set(poolB.cx, -0.1, poolB.cz); waterB.renderOrder = 2; scene.add(waterB);
    const OILS = [
      { n: 'spring water', c: 0x5fa9b0, s: 'Plain spring water, exactly as warm as the air wants it to be.' },
      { n: 'lavender and oat', c: 0x9a86c2, s: 'Lavender and oat. The water turns the colour of a late dusk.' },
      { n: 'rose and honey', c: 0xd48b98, s: 'Rose and honey. The steam smells like somebody\'s kitchen garden.' },
      { n: 'pine and lemon peel', c: 0x86b36a, s: 'Pine and lemon peel. Green, sharp, awake.' },
      { n: 'sea salt and amber', c: 0xd5a446, s: 'Sea salt and amber, the colour of strong tea held up to a window.' },
      { n: 'midnight iris', c: 0x2f3f8e, s: 'Midnight iris. The pool goes deep blue and very quiet.' },
    ];
    const RARE = { n: 'moonmilk', c: 0xc9d4e6, s: 'Moonmilk, from the pencilled recipe. The water goes silver and a little bit shy.' };
    let oil = 0, target = new T.Color(OILS[0].c); const wcol = new T.Color(OILS[0].c);

    // ---------- candle niches (the north-east one never goes dark)
    const niches = [];
    function niche(x, z, face, never) { // face: wall normal pointing into the room as (nx,nz)
      const g = E.group(x, 0, z); g.rotation.y = Math.atan2(face[0], face[1]);
      const glowM = new T.MeshStandardMaterial({ color: 0x8a6a48, emissive: 0xff9a4a, emissiveIntensity: 0.35, roughness: 1 });
      E.box(0.54, 0.06, 0.3, wainM, 0, 1.55, 0.15, g); E.box(0.44, 0.62, 0.04, glowM, 0, 1.87, 0.04, g);
      E.box(0.07, 0.7, 0.3, wainM, -0.255, 1.86, 0.15, g); E.box(0.07, 0.7, 0.3, wainM, 0.255, 1.86, 0.15, g); E.box(0.6, 0.07, 0.3, wainM, 0, 2.23, 0.15, g);
      E.cyl(0.028, 0.03, 0.15, E.flat(0xf0e6cc, { rough: 0.6 }), 0, 1.58, 0.13, 10, g);
      const gp = g.localToWorld(new T.Vector3(0, 1.76, 0.13));
      const lamp = E.flame(gp.x, gp.y - 0.03, gp.z, { color: 0xffb870, i: never ? 1.3 : 1, dist: 5.5, group: never ? 'niche' : 'night', size: 0.34 });
      niches.push({ g, lamp, never });
      const hit = E.box(0.5, 0.7, 0.34, E.flat(0), 0, 1.85, 0.15, g); hit.material = new T.MeshBasicMaterial({ visible: false });
      E.use1(hit, () => (never ? 'the candle that never goes dark' : (lamp.user ? 'blow out the candle' : 'light the candle')), () => {
        if (never) { E.note('It gutters, looks surprised, and comes right back.', 'the niche that never goes dark'); return; }
        E.lampOn(lamp, !lamp.user); E.sfx(lamp.user ? 'candle/match_strike' : 'candle/candle_blow_out', { volume: 0.5 });
      });
    }
    niche(2.2, 0.04, [0, 1]); niche(6.4, 0.04, [0, 1], true); niche(2.6, D - 0.04, [0, -1]); niche(7.4, D - 0.04, [0, -1]); niche(0.04, 3.5, [1, 0]);

    // ---------- wainscot tiles up to 1.5 m, with a ledge
    const wains = (x0, z0, x1, z1) => { E.slab(x0, z0, x1, z1, 0, 1.5, wainM); const ox = x1 - x0, oz = z1 - z0; E.slab(x0 - (oz > ox ? 0.03 : 0), z0 - (oz > ox ? 0 : 0.03), x1 + (oz > ox ? 0.03 : 0), z1 + (oz > ox ? 0 : 0.03), 1.5, 1.56, basalt); };
    wains(0, 0, 0.06, 5.4); wains(0, 6.15, 0.06, D); E.slab(0, 5.4, 0.06, 6.15, 0.9, 1.5, wainM); wains(0, 0, W, 0.06); wains(0, D - 0.06, 1.15, D); wains(2.05, D - 0.06, W, D); E.slab(1.15, D - 0.09, 2.05, D, 1.5, 1.56, basalt);
    wains(W - 0.06, 0, W, 2.5); wains(W - 0.06, 3.6, W, D);
    // door on the east wall
    const doorM = E.mat('rough_pine_door', { size: 1.2, c: 0x6a4a2a });
    const doorG = E.group(W + 0.18, 0, 3.05); const door = E.box(0.09, 2.3, 1.06, doorM, 0, 1.15, 0, doorG);
    E.box(0.12, 0.05, 0.12, brass, -0.05, 1.05, 0.38, doorG);
    E.use1(door, 'go out to the west wing', () => { E.sfx('foley/door_creak_open', { volume: 0.4 }); E.go('../herbology/index.html?from=baths', 'The corridor door sticks. Try again in a moment.'); }, { range: 2.4 });

    // ---------- windows: glass, sky, garden
    const outside = E.group(0, 0, 0);
    const glassY = [[0, 1.0], [0, 2.9], [0, 4.8]];
    for (const [, z] of glassY) { E.glass(1.3, 2.95, -0.25, 2.97, z + 0.65, Math.PI / 2, { tint: 0xc3d5d8 }); }
    E.glass(1.3, 2.1, 5.05, 2.55, -0.25, 0, {});
    // mullion bars across each window
    for (const [, z] of glassY) { E.box(0.06, 2.95, 0.04, dark, -0.25, 2.97, z + 0.65, null); E.box(0.05, 0.04, 1.3, dark, -0.25, 2.5, z + 0.65, null); E.box(0.05, 0.04, 1.3, dark, -0.25, 3.5, z + 0.65, null); }
    // garden beyond the west windows: grass, hedges, trees, the glass tower, far sea
    const grass = E.canvasTex(256, 256, (g, w, h) => { g.fillStyle = '#2f4a2c'; g.fillRect(0, 0, w, h); for (let i = 0; i < 2500; i++) { g.fillStyle = `rgba(${40 + Math.random() * 40},${70 + Math.random() * 50},${30 + Math.random() * 30},.4)`; g.fillRect(Math.random() * w, Math.random() * h, 2, 4); } }, { repeat: [60, 60] });
    const gr = new T.Mesh(new T.PlaneGeometry(240, 240), new T.MeshStandardMaterial({ map: grass, roughness: 1 })); gr.rotation.x = -Math.PI / 2; gr.position.set(-90, -1.4, 20); gr.receiveShadow = true; scene.add(gr);
    const leaf = [0x2d4a2a, 0x355230, 0x294226, 0x3c5a34];
    for (let i = 0; i < 46; i++) { const x = -E.rr(5, 60), z = E.rr(-30, 50), h = E.rr(3, 9); const tr = E.group(x, -1.4, z, outside);
      E.cyl(0.18, 0.28, h * 0.4, E.flat(0x3b2d22), 0, 0, 0, 7, tr); const c = E.flat(leaf[i % 4], { rough: 1 });
      E.mesh(new T.ConeGeometry(h * 0.28, h * 0.8, 9), c, 0, h * 0.4 + h * 0.3, 0, tr); E.mesh(new T.ConeGeometry(h * 0.22, h * 0.6, 9), c, 0, h * 0.4 + h * 0.65, 0, tr); }
    for (let i = 0; i < 14; i++) E.sphere(E.rr(0.5, 0.9), E.flat(0x2b4a2a, { rough: 1 }), -E.rr(2.5, 9), -1.0, E.rr(-2, 9), outside);
    // the West Tower, glass-topped, far off to the south-west
    const tw = E.group(-20, -1.4, 20, outside); E.cyl(2.6, 3, 15, E.mat('castle_wall_slates', { size: 2, c: 0x6c6a64 }), 0, 0, 0, 20, tw);
    E.mesh(new T.SphereGeometry(2.7, 24, 12, 0, 6.3, 0, 1.4), E.flat(0xa8c8cc, { transparent: true, opacity: 0.45, rough: 0.1, metal: 0.2 }), 0, 15, 0, tw);
    const tlamp = E.lamp(-20, 15.5, 20, { color: 0xffd9a0, i: 1.2, dist: 14, group: 'night', size: 2.2 });
    for (const z of [1.65, 3.55, 5.45]) E.shaft(-0.3, 4.2, z, 4.5, 0.0, z + 0.9, 1.0, 0xfff0d8);
    E.rainField(-14, -0.7, -1.5, 8, -3, 10, 1600);
    E.rainField(2, 8, -1.5, 8, -9, -0.7, 700);

    // ---------- furniture
    // cedar bench with a half-read book and Elenwe's hair ribbon
    E.box(2.8, 0.06, 0.45, cedar, 2.4, 0.45, 4.62); for (const x of [1.15, 3.65]) E.box(0.07, 0.43, 0.4, cedarDark, x, 0.22, 4.62);
    E.collideBox(1.0, 4.4, 3.8, 4.85);
    const bookG = E.group(2.9, 0.48, 4.6); bookG.rotation.y = 0.35;
    E.box(0.17, 0.025, 0.24, E.flat(0x5a2e2c, { rough: 0.8 }), 0, 0.013, 0, bookG); E.box(0.16, 0.02, 0.23, E.flat(0xe6dcc3, { rough: 1 }), 0.005, 0.035, 0, bookG);
    const bookCover = E.box(0.17, 0.008, 0.24, E.flat(0x5a2e2c, { rough: 0.8 }), 0.0, 0.054, 0, bookG); bookCover.rotation.z = 0.5; bookCover.position.set(-0.07, 0.07, 0);
    const ribbon = E.group(1.7, 0.49, 4.64); ribbon.rotation.y = -0.4;
    E.mesh(new T.TorusGeometry(0.035, 0.008, 6, 14, 4.8), E.flat(0xc7525d, { rough: 0.6 }), 0, 0.01, 0, ribbon).rotation.x = Math.PI / 2;
    E.box(0.14, 0.004, 0.012, E.flat(0xc7525d), 0.09, 0.006, 0.01, ribbon).rotation.y = 0.3;
    const bookHit = E.box(0.3, 0.12, 0.34, E.flat(0), 2.9, 0.54, 4.6); bookHit.material = new T.MeshBasicMaterial({ visible: false });
    let readCount = 0;
    E.use1(bookHit, 'read the oil recipe book', () => {
      readCount++;
      let extra = '';
      if (readCount >= 2 && !E.found('moonmilk')) { E.secret('moonmilk', 'A pencilled recipe in the margin: moonmilk.', 'a new blend is on the shelf'); }
      extra = E.found('moonmilk') ? '<p><i>Pencilled in the margin: "Moonmilk. Three drops iris, one of oat, none of anything else. Only on a night the steam is thick. Do not tell the Headmaster, he will want a bath of it."</i></p>' : '';
      E.page(`<h2>An Oil Recipe Book</h2><p><b>Lavender and oat</b> for a heavy head. <b>Rose and honey</b> for a good cry. <b>Pine and lemon peel</b> for Mondays. <b>Sea salt and amber</b> when the weather has been unkind. <b>Midnight iris</b> for thinking, and for not thinking.</p><p>Keep the bottles by the south wall. The water remembers whatever it is told, so tell it kind things.</p>${extra}<small>The book is warm from the steam. Somebody left it here, half-read, with a hair ribbon for a bookmark.</small>`);
      E.sfx('paper/page_turn_', { variants: 3, volume: 0.5 });
    });
    const ribbonHit = E.box(0.3, 0.1, 0.12, E.flat(0), 1.7, 0.52, 4.64); ribbonHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(ribbonHit, 'pick up the red hair ribbon', () => E.note('A red hair ribbon, still faintly warm. Elenwë\'s, you think. You put it back where she\'ll look for it.', 'clutter, and a small kindness'));
    // towels on the east shelf, robes on fish hooks
    E.collideBox(W - 0.5, 4.3, W, 6.0);
    E.box(0.5, 0.04, 1.7, cedar, W - 0.25, 0.9, 5.15); E.box(0.5, 0.04, 1.7, cedar, W - 0.25, 1.4, 5.15);
    E.box(0.04, 1.6, 1.7, cedarDark, W - 0.03, 0.8, 5.15); E.box(0.5, 0.8, 0.04, cedarDark, W - 0.25, 0.4, 4.3); E.box(0.5, 0.8, 0.04, cedarDark, W - 0.25, 0.4, 6.0);
    const towelStacks = [];
    for (let s = 0; s < 3; s++) for (let k = 0; k < 4; k++) { const c = [0xf1ead8, 0xe6d7c0, 0xd9e0d6][(s + k) % 3]; towelStacks.push(E.box(0.4, 0.07, 0.46, E.mat('rough_linen', { size: 0.4, c, tint: c }), W - 0.28, 0.95 + k * 0.075 + (s > 1 ? 0.5 : 0), 4.62 + s * 0.52)); }
    const towelHit = E.box(0.5, 0.6, 1.6, E.flat(0), W - 0.28, 1.2, 5.15); towelHit.material = new T.MeshBasicMaterial({ visible: false });
    let towels = 3; E.use1(towelHit, () => 'take a warm towel', () => { E.note('A warm towel, folded with some pride. It smells of cedar and clean linen.', 'you put it back, it is more fun to know it is there'); E.sfx('foley/cloth_blanket_', { variants: 2, volume: 0.4 }); });
    const robeCols = [0xd9cdb4, 0x9bb09a, 0xb9a98a];
    const hooks = []; for (let i = 0; i < 3; i++) {
      const z = 0.7 + i * 0.6; const rg = E.group(W - 0.05, 0, z);
      E.box(0.1, 0.05, 0.1, brass, -0.03, 1.75, 0, rg);
      const fish = E.mesh(new T.SphereGeometry(0.045, 10, 8), brass, -0.05, 1.75, 0, rg); fish.scale.set(1, 0.7, 1.7);
      const rb = E.flat(robeCols[i], { rough: 1 });
      E.box(0.07, 1.25, 0.46, rb, -0.06, 1.1, 0, rg); E.box(0.1, 0.1, 0.28, rb, -0.06, 1.74, 0, rg);
      E.box(0.07, 0.7, 0.14, rb, -0.06, 1.25, 0.28, rg).rotation.x = 0.08; E.box(0.07, 0.7, 0.14, rb, -0.06, 1.25, -0.28, rg).rotation.x = -0.08;
      E.box(0.025, 1.0, 0.04, E.flat(0xc9b88a), -0.1, 1.15, 0.06, rg);
      hooks.push(rg); const hit = E.box(0.3, 1.6, 0.56, E.flat(0), -0.12, 1.1, 0, rg); hit.material = new T.MeshBasicMaterial({ visible: false });
      E.use1(hit, 'touch the robe', () => E.note(['A linen robe on a hook carved as a fish. The fish looks smug.', 'The hooks are carved fish, every one, though nobody remembers why.', 'Softer than it has any right to be.'][i], 'object history'));
    }
    // scented oils on the south shelf
    E.box(2.4, 0.05, 0.36, cedar, 5.1, 1.6, D - 0.2); E.box(0.05, 0.4, 0.34, cedarDark, 3.95, 1.4, D - 0.2); E.box(0.05, 0.4, 0.34, cedarDark, 6.25, 1.4, D - 0.2);
    const bottles = [];
    const addBottle = (c, x, h, r) => { const g = E.group(x, 1.625, D - 0.2);
      const gm = new T.MeshStandardMaterial({ color: c, roughness: 0.05, metalness: 0, transparent: true, opacity: 0.78, envMapIntensity: 1.4 });
      E.mesh(new T.CylinderGeometry(r, r, h, 16), gm, 0, h / 2, 0, g).castShadow = false; E.mesh(new T.CylinderGeometry(0.018, 0.022, 0.07, 10), gm, 0, h + 0.035, 0, g).castShadow = false;
      E.cyl(0.02, 0.02, 0.025, E.flat(0xb89a6a, { rough: 0.6 }), 0, h + 0.07, 0, 8, g); bottles.push({ g, h }); return g; };
    [0x5fa9b0, 0x9a86c2, 0xd48b98, 0x86b36a, 0xd5a446, 0x2f3f8e].forEach((c, i) => addBottle(c, 4.2 + i * 0.35, 0.16 + (i % 3) * 0.03, 0.045 + (i % 2) * 0.01));
    const rareBottle = addBottle(0xc9d4e6, 4.2 + 6 * 0.35, 0.18, 0.05); rareBottle.visible = false;
    E.collideBox(3.9, D - 0.4, 6.3, D);
    const shelfHit = E.box(2.5, 0.4, 0.45, E.flat(0), 5.1, 1.82, D - 0.25); shelfHit.material = new T.MeshBasicMaterial({ visible: false });
    function nextOil(ev) {
      const list = OILS.concat(E.found('moonmilk') ? [RARE] : []); oil = (oil + 1) % list.length; const o = list[oil];
      target = new T.Color(o.c); E.note('Three drops of <b>' + o.n + '</b>.', o.s); E.sfx('tea/tea_pour', { volume: 0.35 });
    }
    E.use1(shelfHit, () => 'add a few drops of oil to the water', () => nextOil());
    window.__baths = { nextOil };

    // warm glow over each pool, so the steam and water read as lamplit
    E.lamp(2.7, 1.1, 2.3, { color: 0xffb070, i: 1.9, dist: 7, group: 'night', size: 1.2, glow: 0.5 }); E.lamp(6.25, 1.0, 4.85, { color: 0xffb878, i: 1.5, dist: 6, group: 'night', size: 1.0, glow: 0.5 });
    E.lamp(4.5, 3.2, 3.5, { color: 0xffd0a0, i: 1.6, dist: 9, group: 'night', size: 0.1, glow: 0 });
    // ---------- the pool cover: slats that roll back
    const slats = []; const NS = 14, slatW = (poolA.x1 - poolA.x0 + 0.1) / NS;
    for (let i = 0; i < NS; i++) { const sl = E.box(slatW - 0.012, 0.035, poolA.z1 - poolA.z0 + 0.1, cedar, poolA.x0 - 0.05 + slatW * (i + 0.5), 0.1, (poolA.z0 + poolA.z1) / 2); slats.push(sl); sl.userData.x0 = sl.position.x; }
    let coverOpen = false, coverBusy = false;
    function setCover(open, instant) {
      coverOpen = open;
      slats.forEach((sl, i) => { const delay = open ? (NS - 1 - i) * 0.03 : i * 0.03; const x0 = sl.position.x, y0 = sl.position.y;
        const tx = open ? poolA.x1 + 0.2 + (NS - 1 - i) * 0.012 : sl.userData.x0, ty = open ? 0.1 + (NS - 1 - i) * 0.036 : 0.1;
        if (instant) { sl.position.x = tx; sl.position.y = ty; return; }
        let started = 0; coverBusy = true; E.wait(delay, () => E.tween(1.1, k => { sl.position.x = lerp(x0, tx, k); sl.position.y = lerp(y0, ty, k) + Math.sin(k * Math.PI) * 0.05; }, () => { if (i === NS - 1 || (!open && i === NS - 1)) coverBusy = false; })); });
      if (!instant) { E.sfx('foley/drawer_open', { volume: 0.5 }); coverBusy = true; E.wait(2.1, () => { coverBusy = false; }); }
    }
    function lerp(a, b, t) { return a + (b - a) * t; }
    setCover(false, true);
    const coverHit = E.box(poolA.x1 - poolA.x0, 0.3, poolA.z1 - poolA.z0, E.flat(0), (poolA.x0 + poolA.x1) / 2, 0.2, (poolA.z0 + poolA.z1) / 2); coverHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(coverHit, () => coverOpen ? 'draw the cedar cover over the pool' : 'roll back the cedar cover', () => { if (!coverBusy) setCover(!coverOpen); }, { enabled: () => !coverBusy });
    E.ground = (x, z) => {
      let d = 0;                       // wading depth: a smooth ramp from the pool edge
      const inA = x > poolA.x0 && x < poolA.x1 && z > poolA.z0 && z < poolA.z1;
      if (inA && !coverOpen) return 0.1;   // walking on the closed cover
      if (inA) { const e = Math.min(x - poolA.x0, poolA.x1 - x, z - poolA.z0, poolA.z1 - z); d = Math.min(1, e / 0.5) * 0.62; }
      const rb = poolB.r - Math.hypot(x - poolB.cx, z - poolB.cz); if (rb > 0) d = Math.max(d, Math.min(1, rb / 0.4) * 0.52);
      return -d;
    };
    E.slow = () => (E.ground(E.player.x, E.player.z) < -0.2 ? 0.55 : 1);

    // ---------- the folding screen between the pools
    const screen = { open: false, ang: 0.0, a: 0 };
    const panels = []; const hinge = E.group(5.0, 0, 0.5);
    const frameM = cedarDark, paper = E.canvasTex(128, 256, (g, w, h) => { g.fillStyle = '#e6dcc2'; g.fillRect(0, 0, w, h); g.strokeStyle = '#4b6b5a'; g.lineWidth = 3; // a heron among reeds
      for (let i = 0; i < 9; i++) { g.beginPath(); g.moveTo(10 + i * 13, h); g.quadraticCurveTo(14 + i * 13, h * 0.5, 22 + i * 13 + (i % 3) * 5, h * (0.35 + (i % 4) * 0.05)); g.stroke(); }
      g.fillStyle = '#35433c'; g.beginPath(); g.ellipse(64, 80, 11, 8, 0, 0, 7); g.fill(); g.lineWidth = 2; g.beginPath(); g.moveTo(64, 85); g.lineTo(60, 150); g.stroke(); });
    const pm = new T.MeshStandardMaterial({ map: paper, roughness: 0.9, side: T.DoubleSide });
    for (let i = 0; i < 3; i++) { const p = E.group(0, 0, 0, hinge); E.mesh(new T.PlaneGeometry(0.8, 1.8), pm, 0, 0.9, 0.0, p).rotation.y = Math.PI / 2; p.children[0].position.z = 0.4;
      E.box(0.04, 1.84, 0.04, frameM, 0, 0.92, 0, p); E.box(0.04, 1.84, 0.04, frameM, 0, 0.92, 0.8, p); E.box(0.04, 0.05, 0.8, frameM, 0, 1.8, 0.4, p); E.box(0.04, 0.05, 0.8, frameM, 0, 0.1, 0.4, p); panels.push(p); }
    function layoutScreen(a) { // a: 0 folded, 1 open
      const ang = lerp(1.45, 0.62, a); let x = 0, z = 0;
      panels.forEach((p, i) => { const r = (i % 2 ? -1 : 1) * ang; p.rotation.y = Math.PI / 2 * 0 + r; p.position.set(x, 0, z);
        // panel extends along +z in its own frame; rotate about y
        z += Math.cos(r) * 0.8; x += Math.sin(r) * 0.8; });
    }
    layoutScreen(0);
    const screenHit = E.box(0.9, 1.8, 1.0, E.flat(0), 5.1, 0.9, 0.9); screenHit.material = new T.MeshBasicMaterial({ visible: false });
    let screenBusy = false;
    E.use1(screenHit, () => screen.open ? 'fold the screen away' : 'open out the folding screen', () => { if (screenBusy) return; screenBusy = true; const from = screen.a, to = screen.open ? 0 : 1; screen.open = !screen.open;
      E.tween(1.2, k => { screen.a = lerp(from, to, k); layoutScreen(screen.a); }, () => { screenBusy = false; }); E.sfx('foley/wardrobe_door', { volume: 0.4 }); });
    screenHit.position.set(5.0, 0.9, 0.9);

    // ---------- steam
    const steamA = E.particles({ count: 70, size: 1.6, opacity: 0.14, region: [poolA.x0, poolA.x1, -0.1, 2.6, poolA.z0, poolA.z1], speed: 0.08, color: 0xf2f0ec });
    const steamB = E.particles({ count: 40, size: 1.4, opacity: 0.14, region: [poolB.cx - 0.9, poolB.cx + 0.9, -0.1, 2.4, poolB.cz - 0.9, poolB.cz + 0.9], speed: 0.08, color: 0xf2f0ec });
    const motes = E.particles({ count: 70, size: 0.05, opacity: 0.5, add: true, region: [0.4, 3.2, 0.4, 3.6, 0.5, 6.5], speed: 0.01, color: 0xfff0d0, drift: 0.2 });

    // ---------- the steam handprint and the crawlway behind the tile
    const hp = E.canvasTex(256, 256, (g, w, h) => {
      g.fillStyle = 'rgba(255,255,255,0)'; g.fillRect(0, 0, w, h); g.fillStyle = 'rgba(30,40,46,0.55)';
      g.beginPath(); g.ellipse(128, 168, 52, 62, 0, 0, 7); g.fill();
      [[70, 108, -0.28, 62, 17], [104, 76, -0.1, 74, 17], [138, 70, 0.04, 78, 17], [172, 90, 0.2, 68, 16]].forEach(([x, y, a, l, wd]) => { g.save(); g.translate(x, y + l / 2); g.rotate(a); g.beginPath(); g.ellipse(0, 0, wd, l, 0, 0, 7); g.fill(); g.restore(); });
      g.save(); g.translate(60, 170); g.rotate(-1.05); g.beginPath(); g.ellipse(0, 0, 18, 46, 0, 0, 7); g.fill(); g.restore();
    });
    const hand = new T.Mesh(new T.PlaneGeometry(0.46, 0.46), new T.MeshBasicMaterial({ map: hp, transparent: true, opacity: 0, depthWrite: false, fog: false }));
    hand.rotation.y = Math.PI / 2; hand.position.set(0.075, 0.5, 5.775); hand.renderOrder = 4; scene.add(hand);
    // the loose tile panel and the tunnel behind it (wall hole is cut in the west wall: z 5.4 to 6.15, up to 0.9)
    const tile = E.group(0.03, 0, 5.775); const tilePanel = E.box(0.06, 0.9, 0.75, wainM, 0, 0.45, 0, tile);
    E.box(0.5, 0.9, 0.75, dark, -0.25, 0.45, 5.775);   // the dark of the crawlway, filling the hole in the wall
    const tl = E.lamp(0.25, 0.4, 5.775, { color: 0x8fb0c8, i: 0.9, dist: 2.5, group: 'niche', glow: 0 }); tl.user = 0;
    let crawl = false, crawlHit;
    const handHit = E.box(0.12, 0.8, 0.8, E.flat(0), 0.1, 0.45, 5.78); handHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(handHit, () => crawl ? 'crawl into the dark' : 'press the handprint', () => {
      if (!crawl) { crawl = true; E.sfx('foley/drawer_open', { volume: 0.7 });
        E.tween(1.4, k => { tilePanel.position.y = 0.45 - k * 0.88; tilePanel.position.z = k * 0.2; });
        E.secret('crawlway', 'The tile gives way. A crawlway, and cool air from far below.', 'a secret, steam and a handprint');
        tl.user = 1;
      } else { E.note('The crawlway runs on into the dark, cool and smelling of leaves. You crawl.', 'the way to the Greenhouse'); setTimeout(() => E.go('../greenhouse/index.html?from=baths', 'The crawlway is too narrow tonight. You back out.'), 900); }
    }, { enabled: () => handAlpha > 0.4 || crawl });
    let handAlpha = 0;

    // ---------- the brass fish in the south wainscot, and the Lantern Bath behind the panel (wall hole: x 1.15 to 2.05, up to 1.5)
    const fishPanel = E.box(0.9, 1.5, 0.06, wainM, 1.6, 0.75, D - 0.03);
    E.box(0.9, 1.5, 0.3, dark, 1.6, 0.75, D + 0.3);
    const fish = E.mesh(new T.SphereGeometry(0.035, 10, 8), brass, 1.6, 1.12, D - 0.07); fish.scale.set(1.8, 0.75, 0.5);
    const fishGlow = E.lamp(1.6, 0.8, D + 0.1, { color: 0xffb060, i: 1.4, dist: 3.5, group: 'niche', glow: 0 }); fishGlow.user = 0;
    let lantern = false;
    const fishHit = E.box(0.9, 1.5, 0.14, E.flat(0), 1.6, 0.75, D - 0.08); fishHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(fishHit, () => lantern ? 'duck through to the lantern light' : 'press the little brass fish', () => {
      if (!lantern) { lantern = true; fishGlow.user = 1; E.sfx('foley/drawer_open', { volume: 0.7 });
        E.tween(1.4, k => { fishPanel.position.y = 0.75 - k * 1.46; fish.position.y = 1.12 - k * 1.46; });
        E.secret('lanternbath', 'The fish clicks. A panel of the wainscot sinks into the floor, and warm lantern light spills out.', 'a secret: somebody is humming in there');
      } else { E.note('You duck under the lintel. Marble, steam, a lion\'s trickle, and two voices that stop and then start again, delighted.', 'the Lantern Bath'); setTimeout(() => E.go('../bathhouse/index.html?from=baths', 'The panel has stuck halfway. Try again in a moment.'), 900); }
    });

    // ---------- small details: etched initials, the mosaic wren, the copper rain chain
    const winHit = E.box(1.0, 0.35, 0.1, E.flat(0), 0.15, 2.2, 3.55); winHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(winHit, 'look at the etched corner', () => E.note('In one corner of the glass, scratched small: "M.T. was here, wet". The rest of the window is still raining.', 'a student, a long time ago'));
    // with the cover rolled back, the wren's pick box sits just proud of the cover's own, which would swallow every look at the pool
    const wrenHit = E.box(1.6, 0.3, 1.0, E.flat(0), 2.2, 0.22, 2.3); wrenHit.material = new T.MeshBasicMaterial({ visible: false });
    E.use1(wrenHit, 'look down at the mosaic', () => E.note('A wren, in blue and cream tile, on the bottom of the pool. Wrenhaven\'s one proper crest, where only the bathers will ever see it.', 'object history'), { range: 3, enabled: () => coverOpen });
    // copper rain chain outside the middle window
    const chain = E.group(-0.4, 0, 3.3, outside); for (let i = 0; i < 18; i++) E.mesh(new T.TorusGeometry(0.05, 0.012, 6, 10), copper, 0, 4.0 - i * 0.11, 0).rotation.y = i % 2 ? 1.57 : 0;

    // water slap and ripples are in update; the room's mood-driven bits too
    let oilsAvail = 6;
    E.onMood = (name, m) => {
      E.glassSteam(name === 'hot' ? 0.55 : 0.18);
    };
    E.onWeather = () => {};
    const WHITE = new T.Color(0xffe6c8);
    return {
      update(dt, t) {
        nTex.offset.set(t * 0.012, t * 0.008);
        wcol.lerp(target, 1 - Math.exp(-1.8 * dt)); waterMat.color.copy(wcol).multiplyScalar(0.62);
        const stm = E.mood ? E.mood.steam : 0.3; for (const s of [steamA, steamB]) s.amount = E.lerp(s.amount, stm, 1 - Math.exp(-1.2 * dt));
        steamA.m.color.copy(wcol).lerp(WHITE, 0.8); steamB.m.color.copy(steamA.m.color);
        handAlpha = E.lerp(handAlpha, stm > 0.8 ? 1 : 0, 1 - Math.exp(-0.7 * dt)); hand.material.opacity = crawl ? 0 : handAlpha * 0.7;
        const rare = E.found('moonmilk'); rareBottle.visible = rare;
        const nm = OILS.length; if (document.getElementById('oilbtn')) document.getElementById('oilbtn').hidden = false;
        // a gentle sway in the robes
        hooks.forEach((h, i) => { h.rotation.z = Math.sin(t * 0.7 + i) * 0.012; });
        if (E.windowDist) {}
      },
    };
  },
});
})();
