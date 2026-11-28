// The Lantern Bath: a small secret bathhouse behind the Baths. Cedar, lanterns, a soaking tub, a wash stool.
// Elenwe and Juniper (both adults, see bible section 20 rows 26 to 29 and 38) wait here (Elenwe in a plain sporty swimsuit, Juniper in a linen bath wrap over her clothes) and wash you:
// warm water, soap in your hair, a scrub for arms, back and feet, a rinse, a towel, tea, and your pipe if you ask.
// Cozy and silly, never sexual: nobody is undressed, bubbles are never clothing, and the scene looks at hands, water and bubbles.
// Plan (metres, x east, z south): 5.6 x 4.6, ceiling 2.8. Hatch north (back to the Baths), round window south, tub north-east.
(function () {
'use strict';
const W = 5.6, D = 4.6, H = 2.8, WALL = 0.4;
const SEAT = { x: 2.2, z: 2.9 };                       // the wash stool; seated, you face south (+z), your left is +x
const lerp = (a, b, t) => a + (b - a) * t, clamp = (v, a, b) => Math.max(a, Math.min(b, v));

Wing.boot({
  id: 'bathhouse', title: 'The Lantern Bath',
  intro: 'A little cedar bathhouse nobody put on the plans. Paper lanterns, a soaking tub, a wash stool, and two people who were clearly expecting you.',
  bounds: { x0: 0.15, z0: 0.15, x1: W - 0.15, z1: D - 0.15 }, start: { x: 1.15, z: 0.85, yaw: Math.PI - 0.5 },
  soundRoom: { roof: 'none', windows: 1, fire: 'none', walls: 'thick', sea: 0.05 },
  focus: [2.8, 0, 2.3], shadowBox: 7, weather: 'rain',
  env: { top: '#6a5a48', mid: '#c69a62', bot: '#3a2a1c', spots: [[60, 60, 30, 40, '#ffd9a0'], [200, 60, 30, 40, '#ffd9a0'], [340, 60, 30, 40, '#ffd9a0'], [440, 90, 26, 50, '#cfe0ff']] },
  moods: {
    lanterns: { label: 'lanterns', sky0: 0x1b2438, sky1: 0x45465a, skyGrey: 0x2c303c, sun: 0x93a8d8, sunI: 0.5, sunPos: [1, 7, 14], hemi: [0xb89a78, 0x3a2418, 0.55], exp: 1.15, env: 0.45, fog: 0x2e2620, fogD: 0.03, rainColor: 0x8899bb, glass: 0.3, lamps: { night: 1.1, niche: 1 }, steam: 1, time: 'night' },
    morning: { label: 'grey morning', sky0: 0x9db4c9, sky1: 0xf1cdb9, skyGrey: 0x8d98a2, sun: 0xffc896, sunI: 1.6, sunPos: [1, 6, 14], hemi: [0xf2e4d2, 0x9a7a58, 0.7], exp: 1.0, env: 0.8, fog: 0xd8c4ae, fogD: 0.022, rainColor: 0xc8d4de, glass: 1, lamps: { night: 0.45, niche: 1 }, steam: 0.6, time: 'day' },
  },
  build(E) {
    const T = E.T, scene = E.scene, P = E.player;
    const cedar = E.mat('japanese_cedar_planks', { size: 1.1, c: 0xa8794b, rough: 0.75, tint: [0.78, 0.62, 0.48] });
    const cedarDark = E.mat('japanese_cedar_planks', { size: 1.1, c: 0x7a5535, tint: 0xb89a80, rough: 0.7 });
    const stone = E.mat('flagstone_floor', { size: 1.4, c: 0x8f8778, rough: 0.6, tint: [1.2, 1.1, 0.95] });
    const basalt = E.mat('volcanic_rock_tiles', { size: 1.0, c: 0x4a4a4e, rough: 0.8 });
    const linen = E.mat('rough_linen', { size: 0.5, c: 0xefe6d4, rough: 1 });
    const linenSage = E.mat('rough_linen', { size: 0.5, c: 0xb9c9b2, tint: 0xb9c9b2, rough: 1 });
    const linenRose = E.mat('rough_linen', { size: 0.5, c: 0xe2c3b6, tint: 0xe2c3b6, rough: 1 });
    const brass = E.flat(0xb88a3a, { metal: 1, rough: 0.35, env: 1.2 });
    const copper = E.flat(0xb06a3c, { metal: 1, rough: 0.4, env: 1.2 });
    const dark = E.flat(0x15120f, { rough: 1 });
    const invisible = () => new T.MeshBasicMaterial({ visible: false });
    const hitBox = (w, h, d, x, y, z) => { const m = E.box(w, h, d, dark, x, y, z); m.material = invisible(); m.castShadow = m.receiveShadow = false; return m; };

    // ---------- shell
    const fl = E.slab(0, 0, W, D, -0.1, 0, stone); fl.castShadow = false;
    E.slab(-WALL, -WALL, W + WALL, D + WALL, H, H + 0.12, cedarDark);
    for (let i = 0; i < 5; i++) E.box(0.14, 0.16, D, cedarDark, 0.6 + i * 1.1, H - 0.08, D / 2);
    E.roomWalls(W, D, H, WALL, cedar, { N: [{ at: 0.7, w: 0.9, y0: 0, y1: 1.5 }], S: [{ at: 1.7, w: 1.0, y0: 1.35, y1: 2.35, arch: true }] });
    // basalt skirting, and cedar duckboards under the wash place
    E.slab(0, 0, W, 0.05, 0, 0.5, basalt); E.slab(0, D - 0.05, W, D, 0, 0.5, basalt); E.slab(0, 0, 0.05, D, 0, 0.5, basalt); E.slab(W - 0.05, 0, W, D, 0, 0.5, basalt);
    for (let i = 0; i < 9; i++) E.box(0.17, 0.03, 1.9, cedar, 1.4 + i * 0.2, 0.015, 3.1).castShadow = false;
    // the hatch back to the Baths (low: you duck)
    E.box(0.9, 1.5, 0.3, dark, 1.15, 0.75, -0.25);
    const hatch = E.box(0.86, 1.46, 0.05, cedarDark, 1.15, 0.73, -0.06); E.box(0.05, 0.05, 0.05, brass, 1.45, 0.8, -0.02);
    E.use1(hatch, 'duck back through to the Baths', () => { E.sfx('foley/drawer_open', { volume: 0.5 }); E.go('../baths/index.html?from=bathhouse', 'The panel sticks. Try again in a moment.'); }, { range: 2.4 });
    // round-topped window, rain beyond
    E.glass(1.0, 1.0, 2.2, 1.85, D + 0.2, 0, { tint: 0xc3d5d8 });
    E.box(0.04, 1.0, 0.04, dark, 2.2, 1.85, D + 0.2); E.box(1.0, 0.04, 0.04, dark, 2.2, 1.85, D + 0.2);
    E.rainField(0.2, 4.2, -1, 5, D + 0.8, D + 7, 600);
    E.box(1.2, 0.05, 0.3, cedarDark, 2.2, 1.32, D - 0.12);

    // ---------- water
    const waterMat = new T.MeshStandardMaterial({ color: 0x4f8f92, roughness: 0.05, metalness: 0, transparent: true, opacity: 0.85, envMapIntensity: 1.6, depthWrite: false });
    // the soaking tub: cedar staves, copper hoops
    const TUB = { x: 4.25, z: 1.35, r: 0.85, h: 0.66 };
    const tubM = E.mat('japanese_cedar_planks', { size: 0.6, c: 0xa8794b, tint: [0.8, 0.64, 0.5], side: T.DoubleSide });
    const tubWall = E.mesh(new T.CylinderGeometry(TUB.r, TUB.r, TUB.h, 40, 1, true), tubM, TUB.x, TUB.h / 2, TUB.z);
    const tubRim = E.mesh(new T.TorusGeometry(TUB.r, 0.035, 8, 40), cedarDark, TUB.x, TUB.h, TUB.z); tubRim.rotation.x = Math.PI / 2;
    for (const y of [0.14, 0.5]) { const hp = E.mesh(new T.TorusGeometry(TUB.r + 0.005, 0.012, 6, 40), copper, TUB.x, y, TUB.z); hp.rotation.x = Math.PI / 2; }
    const tubWater = new T.Mesh(new T.CircleGeometry(TUB.r - 0.01, 40), waterMat); tubWater.rotation.x = -Math.PI / 2; tubWater.position.set(TUB.x, TUB.h - 0.09, TUB.z); tubWater.renderOrder = 2; scene.add(tubWater);
    E.collideCircle(TUB.x, TUB.z, TUB.r + 0.05);
    E.box(0.5, 0.2, 0.34, cedar, TUB.x - 1.0, 0.1, TUB.z + 0.5); E.collideBox(TUB.x - 1.25, TUB.z + 0.33, TUB.x - 0.75, TUB.z + 0.67);
    E.use1(hitBox(1.5, 0.3, 1.5, TUB.x, TUB.h, TUB.z), 'trail a hand in the tub', () => { E.note('Exactly as hot as you hoped. Somebody has floated three cedar shavings and a single rose petal on it, with intent.', 'the soak comes after the scrub; those are the rules'); E.sfx('tea/tea_pour', { volume: 0.25 }); });
    E.particles({ count: 46, size: 1.3, opacity: 0.13, region: [TUB.x - 0.7, TUB.x + 0.7, TUB.h, 2.6, TUB.z - 0.7, TUB.z + 0.7], speed: 0.08, color: 0xf6efe4 });
    E.lamp(TUB.x, 1.2, TUB.z, { color: 0xffb878, i: 1.2, dist: 5, group: 'night', glow: 0 });

    // ---------- paper lanterns
    const paperM = new T.MeshStandardMaterial({ color: 0xf2dcae, emissive: 0xffa64d, emissiveIntensity: 0.9, roughness: 0.9 });
    const lanterns = [];
    for (const [x, z, y] of [[1.3, 1.6, 2.15], [3.1, 1.2, 2.25], [1.2, 3.7, 2.2], [3.3, 3.5, 2.1], [4.9, 3.2, 2.2]]) {
      const g = E.group(x, y, z); const body = new T.Mesh(new T.SphereGeometry(0.16, 16, 12), paperM); body.scale.set(1, 1.25, 1); g.add(body);
      E.cyl(0.07, 0.07, 0.03, dark, 0, 0.19, 0, 12, g); E.cyl(0.07, 0.07, 0.03, dark, 0, -0.22, 0, 12, g); E.cyl(0.004, 0.004, H - y - 0.2, dark, 0, 0.2, 0, 4, g);
      E.lamp(x, y, z, { color: 0xffb060, i: 1.25, dist: 5.5, group: 'niche', size: 0.7, glow: 0.5, flicker: 0.05 }); lanterns.push(g);
    }
    for (const [x, z] of [[5.2, 0.5], [3.2, 0.45]]) { const g = E.group(x, 0, z); E.box(0.2, 0.3, 0.2, paperM, 0, 0.19, 0, g); E.box(0.24, 0.04, 0.24, dark, 0, 0.02, 0, g); E.box(0.24, 0.03, 0.24, dark, 0, 0.35, 0, g); E.lamp(x, 0.25, z, { color: 0xffa858, i: 0.7, dist: 3, group: 'niche', size: 0.4, glow: 0.4, flicker: 0.08 }); }

    // ---------- small things that nobody walks through: one culling zone each (shared/view-stream.js)
    const decor = E.group(0, 0, 0);
    { // towel shelf on the west wall
      const g = E.group(0, 0, 0, decor); E.box(0.4, 0.04, 1.4, cedar, 0.25, 0.9, 2.6, g); E.box(0.4, 0.04, 1.4, cedar, 0.25, 1.4, 2.6, g); E.box(0.04, 1.5, 0.04, cedarDark, 0.42, 0.75, 1.92, g); E.box(0.04, 1.5, 0.04, cedarDark, 0.42, 0.75, 3.28, g);
      for (let s = 0; s < 3; s++) for (let k = 0; k < 3; k++) E.box(0.32, 0.07, 0.38, [linen, linenSage, linenRose][(s + k) % 3], 0.25, 0.955 + k * 0.075 + (s > 1 ? 0.5 : 0), 2.15 + s * 0.45, g);
    }
    { // oils and soaps on the window sill
      const g = E.group(0, 0, 0, decor);
      [0x9a86c2, 0xd48b98, 0x86b36a, 0xd5a446].forEach((c, i) => { const gm = new T.MeshStandardMaterial({ color: c, roughness: 0.05, transparent: true, opacity: 0.78, envMapIntensity: 1.4 }); E.mesh(new T.CylinderGeometry(0.035, 0.04, 0.14 + (i % 2) * 0.04, 12), gm, 1.75 + i * 0.13, 1.42 + (i % 2) * 0.02, D - 0.14, g); });
      E.box(0.09, 0.035, 0.06, E.flat(0xe9d9b0, { rough: 0.5 }), 2.5, 1.365, D - 0.14, g); E.box(0.09, 0.035, 0.06, E.flat(0xc7d6b0, { rough: 0.5 }), 2.62, 1.365, D - 0.12, g);
    }
    { // spare stools and buckets by the south-west corner; a clothes basket
      const g = E.group(0, 0, 0, decor);
      for (const [x, z] of [[0.6, 4.0], [1.0, 4.15]]) { E.cyl(0.16, 0.16, 0.04, cedar, x, 0.3, z, 16, g); for (let k = 0; k < 3; k++) E.cyl(0.02, 0.02, 0.3, cedarDark, x + Math.cos(k * 2.1) * 0.11, 0, z + Math.sin(k * 2.1) * 0.11, 6, g); }
      E.mesh(new T.CylinderGeometry(0.2, 0.16, 0.3, 16, 1, true), E.mat('japanese_cedar_planks', { size: 0.5, c: 0x9a7a52, side: T.DoubleSide }), 4.9, 0.15, 4.0, g);
      E.box(0.3, 0.1, 0.3, linen, 4.9, 0.28, 4.0, g);
    }
    { // a framed notice
      const g = E.group(0, 0, 0, decor);
      const tx = E.canvasTex(256, 320, (c, w, h) => { c.fillStyle = '#e9dcc0'; c.fillRect(0, 0, w, h); c.fillStyle = '#2a1d14'; c.textAlign = 'center'; c.font = 'italic 26px Georgia'; c.fillText('House Rules', w / 2, 50); c.font = '17px Georgia';
        ['1. Scrub first, soak second.', '2. Everyone stays decent.', '3. Bubbles are not optional.', '4. Tea afterwards. Always.', '5. No counting the minutes.'].forEach((s, i) => c.fillText(s, w / 2, 100 + i * 40)); });
      const fr = E.box(0.5, 0.62, 0.03, cedarDark, W - 0.03, 1.6, 3.4, g); fr.rotation.y = Math.PI / 2;
      const pg = new T.Mesh(new T.PlaneGeometry(0.42, 0.54), new T.MeshStandardMaterial({ map: tx, roughness: 1 })); pg.rotation.y = -Math.PI / 2; pg.position.set(W - 0.05, 1.6, 3.4); g.add(pg);
      E.use1(hitBox(0.1, 0.7, 0.6, W - 0.08, 1.6, 3.4), 'read the house rules', () => E.note('House Rules: scrub first, soak second. Everyone stays decent. Bubbles are not optional. Tea afterwards, always.', 'in Juniper\'s handwriting, countersigned by Elenwë'));
    }
    decor.traverse(o => { if (o.isMesh) o.castShadow = false; });
    const vs = window.ViewStream ? window.ViewStream.attach(T, { camera: E.camera, root: decor }) : null;

    // ---------- the wash place: stool, copper basin on a stand, bucket
    E.cyl(0.19, 0.19, 0.045, cedar, SEAT.x, 0.38, SEAT.z, 20); for (let k = 0; k < 3; k++) E.cyl(0.022, 0.022, 0.38, cedarDark, SEAT.x + Math.cos(k * 2.1) * 0.13, 0, SEAT.z + Math.sin(k * 2.1 ) * 0.13, 6);
    const BAS = { x: SEAT.x, z: SEAT.z + 0.95, y: 0.34 };
    E.cyl(0.2, 0.16, 0.3, cedarDark, BAS.x, 0, BAS.z, 16); E.mesh(new T.CylinderGeometry(0.3, 0.2, 0.12, 28, 1, true), E.flat(0xb06a3c, { metal: 1, rough: 0.4, env: 1.2, side: T.DoubleSide }), BAS.x, BAS.y + 0.02, BAS.z);
    const basWater = new T.Mesh(new T.CircleGeometry(0.27, 28), waterMat); basWater.rotation.x = -Math.PI / 2; basWater.position.set(BAS.x, BAS.y + 0.05, BAS.z); basWater.renderOrder = 2; scene.add(basWater);
    E.collideCircle(BAS.x, BAS.z, 0.2);
    E.particles({ count: 16, size: 0.6, opacity: 0.12, region: [BAS.x - 0.2, BAS.x + 0.2, BAS.y, 1.3, BAS.z - 0.2, BAS.z + 0.2], speed: 0.12, color: 0xf6efe4 });

    // ---------- you: arms and legs in a linen bathing wrap (seen when you look down on the stool)
    const skinYou = new T.MeshStandardMaterial({ color: 0xd9a98a, roughness: 0.65 });
    const you = E.group(SEAT.x, 0, SEAT.z); you.visible = false;
    const limb = (a, b, r0, r1, m) => { const A = new T.Vector3(...a), B = new T.Vector3(...b), d = B.clone().sub(A), L = d.length();
      const c = new T.Mesh(new T.CylinderGeometry(r1, r0, L, 14), m); c.position.copy(A).addScaledVector(d, 0.5); c.quaternion.setFromUnitVectors(new T.Vector3(0, 1, 0), d.normalize()); c.castShadow = false; you.add(c);
      for (const [p, r] of [[A, r0], [B, r1]]) { const s = new T.Mesh(new T.SphereGeometry(r, 12, 10), m); s.position.copy(p); s.castShadow = false; you.add(s); } };
    const YOU = { elbow: s => [s * 0.25, 0.7, 0.1], wrist: s => [s * 0.15, 0.56, 0.36], knee: s => [s * 0.12, 0.5, 0.42], ankle: s => [s * 0.13, 0.09, 0.5], toe: s => [s * 0.14, 0.04, 0.68] };
    for (const s of [-1, 1]) {
      limb([s * 0.2, 0.98, -0.02], YOU.elbow(s), 0.05, 0.042, skinYou); limb(YOU.elbow(s), YOU.wrist(s), 0.042, 0.032, skinYou);
      const hand = new T.Mesh(new T.SphereGeometry(0.045, 12, 10), skinYou); hand.scale.set(0.9, 0.45, 1.3); hand.position.set(s * 0.13, 0.555, 0.42); you.add(hand);
      limb(YOU.knee(s), YOU.ankle(s), 0.058, 0.04, skinYou); limb(YOU.ankle(s), YOU.toe(s), 0.04, 0.035, skinYou);
    }
    { const lap = new T.Mesh(new T.CylinderGeometry(0.2, 0.19, 0.5, 20), linen); lap.rotation.x = Math.PI / 2; lap.scale.set(1.25, 1, 0.62); lap.position.set(0, 0.47, 0.16); lap.castShadow = false; you.add(lap);
      const chest = new T.Mesh(new T.CylinderGeometry(0.17, 0.2, 0.52, 20), linen); chest.scale.set(1.15, 1, 0.8); chest.position.set(0, 0.7, -0.04); chest.castShadow = false; you.add(chest);
      const hem = new T.Mesh(new T.TorusGeometry(0.16, 0.03, 8, 20), linen); hem.scale.set(1.5, 0.72, 1); hem.position.set(0, 0.49, 0.41); hem.castShadow = false; you.add(hem); }
    const towelYou = new T.Mesh(new T.CylinderGeometry(0.24, 0.27, 0.3, 20, 1, true), linenSage); towelYou.material = linenSage.clone(); towelYou.material.side = T.DoubleSide; towelYou.scale.set(1.15, 1, 0.9); towelYou.position.set(0, 0.86, -0.02); towelYou.visible = false; towelYou.castShadow = false; you.add(towelYou);

    // ---------- soap: foam on you that pops away bubble by bubble, and bubbles in the air that pop on their own
    const foamM = new T.MeshStandardMaterial({ color: 0xffffff, roughness: 0.35, emissive: 0x8a8f96, emissiveIntensity: 0.45 });
    const foamG = new T.SphereGeometry(1, 10, 8), foam = [];
    const foamOn = (pts, n, r) => { for (let i = 0; i < n; i++) { const [a, b] = pts[i % pts.length], t = Math.random();
      const m = new T.Mesh(foamG, foamM); m.position.set(lerp(a[0], b[0], t) + E.rr(-0.035, 0.035), lerp(a[1], b[1], t) + E.rr(0.01, 0.05), lerp(a[2], b[2], t) + E.rr(-0.035, 0.035));
      m.castShadow = false; m.userData = { r: r * E.rr(0.6, 1.3), k: 0, goal: 0, ph: Math.random() * 6 }; m.scale.setScalar(0.0001); you.add(m); foam.push(m); } };
    const segs = { arms: [-1, 1].map(s => [YOU.elbow(s), YOU.wrist(s)]).concat([-1, 1].map(s => [[s * 0.2, 0.96, 0], YOU.elbow(s)])), legs: [-1, 1].map(s => [YOU.knee(s), YOU.ankle(s)]), feet: [-1, 1].map(s => [YOU.ankle(s), YOU.toe(s)]), lap: [[[-0.2, 0.52, 0.1], [0.2, 0.52, 0.4]], [[0.2, 0.52, 0.1], [-0.2, 0.52, 0.4]]] };
    const foamAt = {}; for (const k in segs) { const i0 = foam.length; foamOn(segs[k], { arms: 46, legs: 30, feet: 22, lap: 26 }[k], k === 'feet' ? 0.04 : 0.03); foamAt[k] = [i0, foam.length]; }
    const lather = (k, on) => { const [a, b] = foamAt[k]; for (let i = a; i < b; i++) foam[i].userData.goal = on ? 1 : 0; };
    const bubbleTex = E.canvasTex(64, 64, (g) => { const gr = g.createRadialGradient(32, 32, 20, 32, 32, 31); gr.addColorStop(0, 'rgba(255,255,255,0.03)'); gr.addColorStop(0.75, 'rgba(190,225,255,0.28)'); gr.addColorStop(0.92, 'rgba(255,220,250,0.75)'); gr.addColorStop(1, 'rgba(255,255,255,0)');
      g.fillStyle = gr; g.fillRect(0, 0, 64, 64); g.fillStyle = 'rgba(255,255,255,0.9)'; g.beginPath(); g.ellipse(22, 20, 7, 4, -0.7, 0, 7); g.fill(); g.fillStyle = 'rgba(255,255,255,0.4)'; g.beginPath(); g.ellipse(43, 45, 4, 2, -0.7, 0, 7); g.fill(); });
    const bubbles = []; let bubbleRate = 0, bubbleAcc = 0, popped = 0;
    for (let i = 0; i < 70; i++) { const s = new T.Sprite(new T.SpriteMaterial({ map: bubbleTex, transparent: true, depthWrite: false, opacity: 0 })); s.visible = false; s.renderOrder = 5; scene.add(s); bubbles.push({ s, life: 0, age: 0, pop: 0, v: new T.Vector3(), r: 0.05 }); }
    const blow = (x, y, z, spread) => { const b = bubbles.find(q => !q.s.visible); if (!b) return; b.s.visible = true; b.s.position.set(x + E.rr(-spread, spread), y + E.rr(-0.1, 0.1), z + E.rr(-spread, spread));
      b.r = E.rr(0.03, 0.09); b.age = 0; b.pop = 0; b.life = E.rr(2.5, 9); b.v.set(E.rr(-0.05, 0.05), E.rr(0.05, 0.16), E.rr(-0.05, 0.05)); b.s.material.opacity = 0.9; b.s.scale.setScalar(b.r * 2); };
    // tiny synthesised sounds: a bubble pop, and a giggle (bible: small non-verbal vocal sounds, no voice acting)
    let ac = null; const audio = () => { if (!(E.amb && E.amb.started)) return null; try { ac = ac || new (window.AudioContext || window.webkitAudioContext)(); } catch (e) { return null; } return ac; };
    const blip = (f0, f1, t0, dur, vol, type) => { const a = audio(); if (!a) return; const o = a.createOscillator(), g = a.createGain(); o.type = type || 'sine'; const t = a.currentTime + t0;
      o.frequency.setValueAtTime(f0, t); o.frequency.exponentialRampToValueAtTime(f1, t + dur); g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(vol, t + dur * 0.2); g.gain.exponentialRampToValueAtTime(0.0001, t + dur); o.connect(g); g.connect(a.destination); o.start(t); o.stop(t + dur + 0.02); };
    const popSound = () => blip(E.rr(900, 1500), 300, 0, 0.05, 0.03);
    const giggle = who => { const base = who === 'juniper' ? 620 : 470, n = who === 'juniper' ? 5 : 3; for (let i = 0; i < n; i++) blip(base * (1.25 - i * 0.06), base * (0.95 - i * 0.05), i * (who === 'juniper' ? 0.085 : 0.12), 0.09, 0.035, 'triangle'); };

    // falling rinse water just in front of your eyes, and pipe smoke
    const rinse = E.particles({ count: 110, size: 0.05, opacity: 0.6, region: [SEAT.x - 0.32, SEAT.x + 0.32, 1.75, 0.45, SEAT.z + 0.16, SEAT.z + 0.36], speed: 1.7, color: 0xcfe6f2, drift: 0.001, amount: 0 });
    const smoke = E.particles({ count: 26, size: 0.5, opacity: 0.2, region: [SEAT.x - 0.15, SEAT.x + 0.25, 1.05, 2.5, SEAT.z + 0.3, SEAT.z + 0.6], speed: 0.16, color: 0xb9a0e8, drift: 0.12, amount: 0 });
    const ringM = new T.MeshBasicMaterial({ color: 0xc8b0ff, transparent: true, opacity: 0, depthWrite: false, fog: false });
    const ring = new T.Mesh(new T.TorusGeometry(0.1, 0.012, 8, 28), ringM); ring.visible = false; scene.add(ring); let ringT = -1;

    // ---------- things held in hands
    const prop = {};
    { const g = prop.bucket = E.group(0, 0, 0); E.mesh(new T.CylinderGeometry(0.14, 0.11, 0.2, 18, 1, true), E.mat('japanese_cedar_planks', { size: 0.4, c: 0xa8794b, side: T.DoubleSide }), 0, 0, 0, g); E.cyl(0.11, 0.11, 0.01, cedarDark, 0, -0.1, 0, 18, g);
      const hp = E.mesh(new T.TorusGeometry(0.128, 0.008, 6, 20), copper, 0, 0.04, 0, g); hp.rotation.x = Math.PI / 2; }
    prop.cloth = E.mesh(new T.SphereGeometry(0.055, 12, 8), linenRose, 0, 0, 0); prop.cloth.scale.set(1.2, 0.6, 1);
    prop.sponge = E.mesh(new T.SphereGeometry(0.06, 10, 8), E.flat(0xe6c66e, { rough: 1 }), 0, 0, 0); prop.sponge.scale.set(1.15, 0.75, 0.95);
    { const g = prop.brush = E.group(0, 0, 0); E.cyl(0.012, 0.012, 0.8, cedar, 0, 0, 0, 8, g); E.box(0.07, 0.05, 0.16, cedarDark, 0, 0.82, 0, g); E.box(0.06, 0.03, 0.15, E.flat(0xe9dcc0, { rough: 1 }), 0, 0.86, 0, g); }
    { const g = prop.cup = E.group(0, 0, 0); E.mesh(new T.CylinderGeometry(0.04, 0.03, 0.06, 16, 1, true), E.flat(0xeae4d6, { rough: 0.3, side: T.DoubleSide }), 0, 0.03, 0, g); E.cyl(0.03, 0.03, 0.006, E.flat(0xeae4d6, { rough: 0.3 }), 0, 0, 0, 16, g); E.cyl(0.036, 0.036, 0.002, E.flat(0x9a5a22, { rough: 0.1 }), 0, 0.05, 0, 16, g); E.cyl(0.065, 0.05, 0.008, E.flat(0xeae4d6, { rough: 0.3 }), 0, -0.01, 0, 18, g); }
    prop.towel = E.box(0.34, 0.07, 0.26, linenSage, 0, 0, 0);
    { const g = prop.pipe = E.group(0, 0, 0); const briar = E.flat(0x5a3220, { rough: 0.45 }); E.cyl(0.022, 0.018, 0.045, briar, 0, 0, 0.09, 12, g); const stem = E.cyl(0.007, 0.006, 0.17, dark, 0, 0, 0, 8, g); stem.rotation.x = Math.PI / 2; stem.position.set(0, 0.012, 0);
      const ember = new T.Mesh(new T.CircleGeometry(0.016, 12), new T.MeshBasicMaterial({ color: 0x9a6cff })); ember.rotation.x = -Math.PI / 2; ember.position.set(0, 0.046, 0.09); g.add(ember); }
    for (const k in prop) { prop[k].visible = false; prop[k].traverse(o => { o.castShadow = false; }); }

    // ---------- Elenwe and Juniper: the bedroom's two figures, Elenwe in a plain two-piece swimsuit, Juniper in a linen bath wrap over her own clothes
    const FOLK = {}, UP = new T.Vector3(0, 1, 0);
    const parseGLB = b64 => new Promise((ok, no) => new T.GLTFLoader().parse(Uint8Array.from(atob(b64), ch => ch.charCodeAt(0)).buffer, '', ok, no));
    function attendant(o) {
      return Promise.all([parseGLB(window.BEDFOLK[o.name + '-body']), parseGLB(window.BEDFOLK[o.name + '-head'])]).then(([B, Hd]) => {
        const bone = {}, faces = [], skinned = [];
        B.scene.traverse(x => { if (x.isBone) bone[x.name] = x; });
        const extra = []; Hd.scene.traverse(x => { if (x.isBone && !bone[x.name] && x.parent && bone[x.parent.name]) extra.push(x); });
        for (const x of extra) { bone[x.parent.name].add(x); x.traverse(c => { if (c.isBone) bone[c.name] = c; }); }
        Hd.scene.traverse(x => { if (x.isSkinnedMesh) skinned.push(x); });
        for (const m of skinned) { B.scene.add(m); m.bind(new T.Skeleton(m.skeleton.bones.map(b => bone[b.name] || b), m.skeleton.boneInverses), m.bindMatrix); }
        B.scene.traverse(x => { if (!x.isMesh) return; x.frustumCulled = false; x.castShadow = !x.material.transparent; x.receiveShadow = true;
          const m = x.material, n = m.name; m.metalness = 0; m.roughness = /HAIR/.test(n) ? 0.5 : /CLOTH/.test(n) ? 0.95 : 0.7;
          if (/SKIN|Mouth/.test(n)) { m.emissive = new T.Color(0x3a1a12); m.emissiveIntensity = 0.2; }
          if (x.morphTargetDictionary) faces.push(x); });
        const me0 = {}; const face = (k, v) => { for (const m of faces) { const i = m.morphTargetDictionary[k]; if (i !== undefined) m.morphTargetInfluences[i] = v; } };
        const root = new T.Group(); root.add(B.scene); scene.add(root);
        if (o.height) { B.scene.updateMatrixWorld(true); B.scene.scale.setScalar(o.height / new T.Box3().setFromObject(B.scene).max.y); }
        if (o.bust) for (const s of 'LR') { const b = bone['J_Sec_' + s + '_Bust1']; if (b) b.scale.setScalar(o.bust); }
        root.updateMatrixWorld(true);
        const wp = n => bone['J_Bip_' + n].getWorldPosition(new T.Vector3());
        const s0 = B.scene.scale.x;
        if (o.suit) {
          // Elenwe only: an ordinary sporty two-piece (a tank top and swim shorts), cut from her own body mesh so it fits and moves with her.
          // Her dress is hidden. The suit is opaque and always fully visible; foam never stands in for it. Juniper keeps her clothes and a wrap.
          const sh = wp('L_UpperArm').divideScalar(s0), leg = wp('L_UpperLeg').divideScalar(s0), bustB = bone.J_Sec_L_Bust1, bustY = bustB ? bustB.getWorldPosition(new T.Vector3()).y / s0 : sh.y - 0.12, shX = Math.abs(sh.x);
          let body = null; B.scene.traverse(x => { if (!x.isSkinnedMesh) return; if (/CLOTH/.test(x.material.name)) x.visible = false; if (/Body_00_SKIN/.test(x.material.name)) body = x; });
          if (!body) throw new Error('no body mesh for ' + o.name);
          const g0 = body.geometry, pos = g0.attributes.position, nor = g0.attributes.normal, si = g0.attributes.skinIndex, sw = g0.attributes.skinWeight, ix = g0.index.array, keep = [];
          const G4 = ['getX', 'getY', 'getZ', 'getW'], limb = v => { let b = 0, w = -1; for (let k = 0; k < 4; k++) { const ww = sw[G4[k]](v); if (ww > w) { w = ww; b = si[G4[k]](v); } } const bn = body.skeleton.bones[b]; return !!bn && /Arm|Hand|Thumb|Index|Middle|Ring|Little/.test(bn.name); };
          const inSuit = v => { const cx = Math.abs(pos.getX(v)), cy = pos.getY(v); return (cy > bustY - 0.11 && cy < sh.y - 0.025 && cx < shX * 1.25) || (cy >= sh.y - 0.025 && cy < sh.y + 0.06 && cx > shX * 0.4 && cx < shX * 0.85) || (cy > leg.y - 0.14 && cy < leg.y + 0.1); };
          for (let t = 0; t < ix.length; t += 3) { const a = ix[t], b = ix[t + 1], c = ix[t + 2]; if (limb(a) && limb(b) && limb(c)) continue; if (inSuit(a) || inSuit(b) || inSuit(c)) keep.push(a, b, c); }
          const g = new T.BufferGeometry(), p2 = new Float32Array(pos.count * 3); for (let v = 0; v < pos.count; v++) { p2[v * 3] = pos.getX(v) + nor.getX(v) * 0.005; p2[v * 3 + 1] = pos.getY(v) + nor.getY(v) * 0.005; p2[v * 3 + 2] = pos.getZ(v) + nor.getZ(v) * 0.005; }
          g.setAttribute('position', new T.BufferAttribute(p2, 3)); g.setAttribute('normal', nor); g.setAttribute('skinIndex', si); g.setAttribute('skinWeight', sw); g.setIndex(keep);
          const suit = new T.SkinnedMesh(g, new T.MeshStandardMaterial({ color: o.suit, roughness: 0.85, skinning: true })); suit.bind(body.skeleton, body.bindMatrix); suit.frustumCulled = false; suit.castShadow = suit.receiveShadow = true; body.parent.add(suit);
        } else {
          // the wrap: a tube from under her arms to her hips (rides with her spine) and a skirt to mid-calf (rides with her hips), a rolled top edge and a tuck.
          // It goes over her own clothes, which stay on underneath.
          const sh = wp('L_UpperArm'), hips = wp('C_Hips'), knee = wp('L_LowerLeg'), half = Math.abs(sh.x - hips.x);
          const topY = sh.y - half * 0.75, rx = half * 1.3, wm = o.wrap.clone(); wm.side = T.DoubleSide;
          const up = new T.Mesh(new T.CylinderGeometry(rx, rx * 1.02, topY - hips.y + 0.04, 28, 1, true), wm); up.scale.z = 1.05; up.position.set(hips.x, (topY + hips.y - 0.04) / 2, hips.z - half * 0.12);
          const roll = new T.Mesh(new T.TorusGeometry(rx, half * 0.14, 8, 28), wm); roll.rotation.x = Math.PI / 2; roll.scale.y = 1.05; roll.position.set(hips.x, topY, hips.z - half * 0.12);
          const tuck = new T.Mesh(new T.SphereGeometry(half * 0.24, 10, 8), wm); tuck.position.set(hips.x + rx * 0.55, topY - half * 0.1, hips.z - half * 0.12 - rx * 0.92);
          const lowY = knee.y * 0.62, sk = new T.Mesh(new T.CylinderGeometry(rx * 1.04, rx * 1.38, hips.y + 0.07 - lowY, 28, 1, true), wm); sk.scale.z = 1.08; sk.position.set(hips.x, (hips.y + 0.07 + lowY) / 2, hips.z - half * 0.08);
          for (const m of [up, roll, tuck, sk]) { m.castShadow = m.receiveShadow = true; root.add(m); }
          root.updateMatrixWorld(true); for (const m of [up, roll, tuck]) bone.J_Bip_C_Spine.attach(m); bone.J_Bip_C_Hips.attach(sk);
        }
        // a little foam that lands on her forearms and shoulders while she scrubs, and pops away afterwards
        const suds = []; for (const [bn, n] of [['L_LowerArm', 5], ['R_LowerArm', 5], ['L_UpperArm', 3], ['R_UpperArm', 3]]) { const b = bone['J_Bip_' + bn], ch = b.children.find(x => x.isBone && /^J_Bip/.test(x.name));
          for (let i = 0; i < n; i++) { const m = new T.Mesh(foamG, foamM); m.position.copy(ch.position).multiplyScalar(E.rr(0.2, 0.9)); m.position.y += 0.03; m.position.z += E.rr(-0.02, 0.02); m.userData = { r: E.rr(0.014, 0.026), k: 0 }; m.scale.setScalar(0.0001); m.castShadow = false; b.add(m); suds.push(m); } }
        me0.suds = suds;
        if (o.ears) { const skin = new T.MeshStandardMaterial({ color: 0xf6dfd2, roughness: 0.7, emissive: 0x3a1a12, emissiveIntensity: 0.2 });
          for (const s of [-1, 1]) { const ear = new T.Mesh(new T.ConeGeometry(0.03, 0.16, 14), skin); ear.position.set(s * 0.115, 0.08, 0.022); ear.scale.set(1, 1, 0.4); ear.quaternion.setFromUnitVectors(UP, new T.Vector3(s * 0.8, 0.38, 0.46).normalize()); bone.J_Bip_C_Head.add(ear); } }
        const rest = Object.keys(bone).map(k => [bone[k], bone[k].quaternion.clone()]);
        const pw = new T.Quaternion(), bw = new T.Quaternion(), q = new T.Quaternion(), A = new T.Vector3(), Bv = new T.Vector3(), Cv = new T.Vector3();
        const turn = (b, from, to) => { q.setFromUnitVectors(from, to); b.parent.getWorldQuaternion(pw); b.getWorldQuaternion(bw); b.quaternion.copy(pw.invert().multiply(q).multiply(bw)); b.updateMatrixWorld(true); };
        // two-bone reach: put a hand at a point in the room, elbow toward the hint
        const reach = (side, target, hint) => { const U = bone['J_Bip_' + side + '_UpperArm'], Lo = bone['J_Bip_' + side + '_LowerArm'], Hn = bone['J_Bip_' + side + '_Hand'];
          U.getWorldPosition(A); Lo.getWorldPosition(Bv); Hn.getWorldPosition(Cv); const a = A.distanceTo(Bv), b = Bv.distanceTo(Cv);
          const d = target.clone().sub(A), dist = clamp(d.length(), 0.05, a + b - 0.002); d.normalize();
          const cosA = clamp((a * a + dist * dist - b * b) / (2 * a * dist), -1, 1), perp = hint.clone().addScaledVector(d, -hint.dot(d)).normalize();
          const elbow = A.clone().addScaledVector(d, a * cosA).addScaledVector(perp, a * Math.sqrt(1 - cosA * cosA));
          turn(U, Bv.sub(A).normalize(), elbow.sub(A).normalize());
          Lo.getWorldPosition(Bv); Hn.getWorldPosition(Cv); turn(Lo, Cv.sub(Bv).normalize(), A.copy(target).sub(Bv).normalize()); };
        const me = { suds: me0.suds, sudsGoal: 0, name: o.name, root, bone, face, x: o.at[0], z: o.at[1], yaw: 0, yawGoal: 0, lean: 0, leanGoal: 0, L: null, R: null, goalL: null, goalR: null, scrub: 0, blink: 2, smile: 0.25, smileGoal: 0.25, hand: { L: new T.Vector3(), R: new T.Vector3() } };
        const fingers = Object.keys(bone).filter(k => /^J_Bip_[LR]_(Index|Middle|Ring|Little)\d/.test(k)).map(k => [bone[k], k[6] === 'L' ? 1 : -1]);
        me.update = (dt, t) => {
          const k = 1 - Math.exp(-3.2 * dt); me.yaw = lerp(me.yaw, me.yawGoal, k); me.lean = lerp(me.lean, me.leanGoal, k); me.smile = lerp(me.smile, me.smileGoal, k);
          for (const [b, q0] of rest) b.quaternion.copy(q0);
          root.position.set(me.x, 0, me.z); root.rotation.y = me.yaw; root.updateMatrixWorld(true);
          bone.J_Bip_C_Spine.rotation.x -= me.lean; bone.J_Bip_C_Neck.rotation.x -= me.lean * 0.3 + Math.sin(t * 0.6 + me.x) * 0.02; bone.J_Bip_C_Head.rotation.y += Math.sin(t * 0.4 + me.x * 3) * 0.05;
          bone.J_Bip_C_Spine.rotation.z += Math.sin(t * 0.8 + me.x) * 0.008; root.updateMatrixWorld(true);
          const F = new T.Vector3(0, 0, -1).applyAxisAngle(UP, me.yaw), Lf = new T.Vector3(-1, 0, 0).applyAxisAngle(UP, me.yaw), hp = bone.J_Bip_C_Hips.getWorldPosition(new T.Vector3());
          for (const s of 'LR') { const sg = s === 'L' ? 1 : -1, home = hp.clone().addScaledVector(F, 0.17).addScaledVector(Lf, sg * 0.05); home.y += 0.02 + (s === 'L' ? 0.02 : 0);
            const goal = me['goal' + s] || home; me[s] = me[s] || goal.clone(); me[s].lerp(goal, k);
            const tg = me[s].clone(); if (me['goal' + s] && me.scrub) { tg.x += Math.sin(t * 7 + sg) * 0.035 * me.scrub; tg.z += Math.cos(t * 5.3 + sg * 2) * 0.05 * me.scrub; tg.y += Math.sin(t * 9) * 0.008 * me.scrub; }
            reach(s, tg, new T.Vector3(0, -0.8, 0).addScaledVector(Lf, sg * 0.7).addScaledVector(F, -0.3)); bone['J_Bip_' + s + '_Hand'].getWorldPosition(me.hand[s]); }
          for (const [b, sgn] of fingers) b.rotation.z += sgn * 0.22;
          for (const m of me.suds) { const u = m.userData; if (me.sudsGoal > u.k) u.k = Math.min(1, u.k + dt * E.rr(0.05, 0.5)); else if (me.sudsGoal < u.k && Math.random() < dt * 0.9) u.k = 0; m.scale.setScalar(Math.max(0.0001, u.r * u.k / s0)); }
          me.blink -= dt; const bl = me.blink < 0.12 ? 1 : 0; if (me.blink < 0) me.blink = E.rr(2.5, 6);
          face('Fcl_EYE_Close', Math.max(bl, me.smile > 0.7 ? 0 : 0)); face('Fcl_EYE_Joy', bl ? 0 : clamp((me.smile - 0.55) * 2, 0, 0.8)); face('Fcl_MTH_Fun', clamp(me.smile, 0, 1));
        };
        const hit = hitBox(0.5, 1.7, 0.5, me.x, 0.95, me.z); me.hit = hit; me.block = E.collideCircle(me.x, me.z, 0.2);
        FOLK[o.name] = me; return me;
      });
    }
    const AT = { elenwe: [SEAT.x + 0.6, SEAT.z - 0.12], juniper: [SEAT.x - 0.58, SEAT.z - 0.1] };
    const CHAT = {
      elenwe: ['The lanterns have been lit for an hour, dear. I was beginning to think you preferred being dusty.', 'Sit, when you are ready. There is warm water, and there is no hurry at all.', '[soft laugh] Yes, a bathing costume. Sensible, green, and older than the Headmaster. Juniper calls it "spa formal."', 'A hundred and twenty years in this castle and I only found this room because the wall hiccupped.'],
      juniper: ['Welcome to the Lantern Bath! Est. whenever we found it. I\'m head of bubbles. It\'s an elected position.', '[giggles] Sit, sit, sit! The stool! The water\'s perfect and the soap is rosemary and I made it myself.', 'House rule three: bubbles are not optional. I wrote the rules. Elenwë only signed them because I held the tea hostage.', 'I tested the tub. For science. It\'s very good science.'],
    };
    let folkReady = false, chatN = 0;
    if (window.BEDFOLK && T.GLTFLoader) {
      Promise.all([attendant({ name: 'elenwe', at: AT.elenwe, height: 1.83, bust: 1.2, ears: true, suit: 0x4f8573 }), attendant({ name: 'juniper', at: AT.juniper, wrap: linenRose })]).then(() => {
        folkReady = true;
        for (const n of ['elenwe', 'juniper']) E.use1(FOLK[n].hit, () => 'talk to ' + (n === 'elenwe' ? 'Elenwë' : 'Juniper'), () => { const l = CHAT[n][chatN++ % CHAT[n].length]; say(n, l); }, { enabled: () => !sc.on, range: 2.6 });
      }).catch(e => { console.warn('The figures did not load; the bathhouse is empty tonight.', e); });
    }
    const say = (who, line, small) => { const nm = who === 'elenwe' ? 'Elenwë' : who === 'juniper' ? 'Juniper' : ''; E.note((nm ? '<b>' + nm + ':</b> ' : '') + line, small);
      if (/\[giggl|\[laugh|\[soft laugh|\[snort/.test(line) && who !== 'you') giggle(who); if (FOLK[who]) { FOLK[who].smileGoal = 0.9; E.wait(3.5, () => { FOLK[who].smileGoal = sc.on ? 0.5 : 0.25; }); } };

    // ---------- the wash, one step per press of E (step by step, never tedious: bible section 4)
    const sc = { on: false, step: -1, busy: false, yaw: Math.PI, pitch: -0.35, wob: 0, pour: 0, hold: null, held: {}, pipe: false };
    const V = (x, y, z) => new T.Vector3(SEAT.x + x, y, SEAT.z + z);         // a point relative to the stool: x toward your left (Elenwe's side), z ahead of you
    const hands = (who, L, R, lean, scrub) => { const f = FOLK[who]; if (!f) return; f.goalL = L || null; f.goalR = R || null; f.leanGoal = lean || 0; f.scrub = scrub || 0; };
    const hold = (who, name, mode) => { sc.held[who] = name ? { name, mode: mode || 'both' } : null; };
    const look = (yaw, pitch) => { const y0 = sc.yaw, p0 = sc.pitch; E.tween(1.2, k => { sc.yaw = lerp(y0, Math.PI + yaw, k); sc.pitch = lerp(p0, pitch, k); P.yaw = sc.yaw; P.pitch = sc.pitch; }); };
    const STEPS = [
      { label: 'let Elenwë pour the warm water', run() { look(0, 0.12); hands('elenwe', V(0.2, 1.36, 0.52), V(-0.04, 1.4, 0.5), 0.18); hold('elenwe', 'bucket'); hands('juniper', null, null, 0.05);
          say('elenwe', 'Eyes shut, dear. I have rinsed a hundred and twenty years of candle soot out of chandeliers. You will be far less trouble.');
          E.wait(1.3, () => { sc.pour = 1; E.sfx('tea/tea_pour', { volume: 0.6 }); }); E.wait(4.2, () => { sc.pour = 0; }); return 5; } },
      { label: 'let Juniper soap your hair', run() { look(-0.15, -0.1); hold('elenwe', null); hands('elenwe', V(0.1, 1.3, -0.06), V(-0.02, 1.32, -0.1), 0.12, 0.6); hands('juniper', V(0.02, 1.32, -0.1), V(-0.1, 1.3, -0.06), 0.1, 1);
          bubbleRate = 5; sc.wob = 1;
          say('juniper', '[giggles] Rosemary soap! Hold still. You have SO much head. I\'m giving you a little soap hat. Elenwë, look, a hat.');
          E.wait(3.4, () => say('elenwe', '[soft laugh] Very distinguished. Leave it on for the portrait.')); return 6; } },
      { label: 'hold out your arms for a scrub', run() { look(0, -0.78); sc.wob = 0.25; hands('elenwe', null, V(0.2, 0.66, 0.24), 0.5, 1); hold('elenwe', 'cloth', 'R'); hands('juniper', V(-0.2, 0.66, 0.24), null, 0.42, 1); hold('juniper', 'sponge', 'L');
          lather('arms', true); lather('lap', true); bubbleRate = 9; for (const n in FOLK) FOLK[n].sudsGoal = 1;
          say('juniper', 'Arms out! Scrub, scrub, scrub. This is ink. This is jam? Why is there jam. [giggles] Don\'t answer, I respect it.');
          E.wait(3.6, () => say('elenwe', 'She scrubs like she whisks. Tell me if I am too gentle by comparison, dear.')); return 6.5; } },
      { label: 'lean forward: shoulders and back', run() { look(0, -0.3); sc.wob = 0.8; hold('juniper', null); hands('elenwe', V(0.12, 0.98, -0.2), V(-0.02, 1.0, -0.22), 0.3, 1); hold('elenwe', null); hands('juniper', V(0.0, 1.0, -0.22), V(-0.24, 1.12, 0.42), 0.25, 0.3);
          bubbleRate = 12; E.wait(1.6, () => { for (let i = 0; i < 14; i++) blow(SEAT.x - 0.24, 1.15, SEAT.z + 0.45, 0.08); giggle('juniper'); });
          say('elenwe', 'Shoulders down. There. You carry half the castle up here, and it is not yours to carry tonight.');
          E.wait(3.8, () => say('juniper', '[giggles] I blew one right at your nose! It landed! That\'s ten points. I keep score. You\'re losing.')); return 6.5; } },
      { label: 'stick out your feet (it will tickle)', run() { look(0.1, -0.95); sc.wob = 0.5; hands('elenwe', null, null, 0.1); hands('juniper', V(-0.34, 0.86, 0.3), V(-0.3, 0.7, 0.42), 0.35, 0.8); hold('juniper', 'brush', 'brush');
          lather('legs', true); lather('feet', true); bubbleRate = 8;
          say('juniper', 'The long brush! For feet! It tickles. It\'s SUPPOSED to tickle, that\'s how you know it\'s working. [giggles]');
          E.wait(3.4, () => { say('elenwe', '[laughs] You kicked the bucket, dear. Literally. No, no, leave it, I shall fetch it.'); }); return 6; } },
      { label: 'let them rinse the bubbles away', run() { look(0, 0.1); sc.wob = 0; hold('juniper', null); hands('juniper', null, null, 0.05); hands('elenwe', V(0.2, 1.36, 0.52), V(-0.04, 1.4, 0.5), 0.18); hold('elenwe', 'bucket'); bubbleRate = 0;
          say('juniper', 'Three! Two! [giggles] I never say one. It\'s funnier.');
          E.wait(0.9, () => { sc.pour = 1; E.sfx('tea/tea_pour', { volume: 0.7 }); for (const k in foamAt) lather(k, false); for (const n in FOLK) FOLK[n].sudsGoal = 0; }); E.wait(4.4, () => { sc.pour = 0; }); return 5.5; } },
      { label: 'take the warm towel, and the tea', run() { look(-0.12, -0.42); hold('elenwe', 'towel'); hands('elenwe', V(0.22, 0.98, 0.1), V(0.06, 1.0, -0.14), 0.25); hands('juniper', V(-0.1, 0.8, 0.46), V(-0.2, 0.8, 0.44), 0.3); hold('juniper', 'cup');
          E.wait(1.5, () => { towelYou.visible = true; hold('elenwe', null); hands('elenwe', null, null, 0.05); E.sfx('foley/cloth_blanket_', { variants: 2, volume: 0.5 }); });
          say('elenwe', 'A warm towel, off the stove pipe. Arms in. There: you are officially a very clean parcel.');
          E.wait(3.6, () => say('juniper', 'And tea! Barley and honey. Drink it while it\'s too hot. That\'s a rule I just made up. [giggles]')); return 6; } },
    ];
    const afterLabel = () => sc.pipe ? 'stand up, clean and warm' : 'ask for your pipe';
    function next() {
      if (sc.busy) return;
      if (sc.step < STEPS.length - 1) { sc.step++; sc.busy = true; const d = STEPS[sc.step].run(); E.wait(d, () => { sc.busy = false; }); return; }
      // HOOK for the pipe ritual (built in its own module): if window.PipeRitual.start exists it takes over here.
      // It gets the engine, the two figures, hands()/hold()/say()/look(), V() (points relative to the stool) and done() to hand control back.
      if (!sc.pipe && window.PipeRitual && window.PipeRitual.start) { sc.pipe = true; sc.busy = true; window.PipeRitual.start({ E, FOLK, sc, hands, hold, say, look, V, prop, you, seat: SEAT, done() { sc.busy = false; } }); return; }
      if (!sc.pipe) { sc.pipe = true; sc.busy = true; look(0.15, -0.3); hold('juniper', null); hands('juniper', null, null, 0.05); hold('elenwe', 'pipe', 'R'); hands('elenwe', null, V(0.14, 0.92, 0.42), 0.3);
        say('elenwe', 'Your pipe, dear. Moonmint and starflower, the blend that smokes in little lilac rings. Mind the towel.');
        E.wait(2.2, () => { smoke.amount = 1; E.sfx('pipe/pipe_puff', { volume: 0.6 }); ringT = 0; });
        E.wait(5, () => { E.sfx('pipe/pipe_puff', { volume: 0.5 }); ringT = 0; say('elenwe', '[coughs] ...Every time. [laughs] Do not look at me like that. Take it back, it is yours.'); });
        E.wait(8.5, () => { say('juniper', '[giggles] She coughs EVERY time. It\'s my favourite thing. That and the bubbles. And you. In some order.'); sc.busy = false; }); return; }
      standUp();
    }
    function sit() {
      if (!folkReady) { E.note('You sit on the cedar stool. The water is warm, but whoever lit the lanterns has stepped out.', 'the figures did not load'); return; }
      sc.on = true; sc.step = -1; sc.busy = true; sc.pipe = false; towelYou.visible = false; you.visible = true; smoke.amount = 0;
      P.yaw = Math.PI + Math.atan2(Math.sin(P.yaw - Math.PI), Math.cos(P.yaw - Math.PI)); const y0 = P.yaw, p0 = P.pitch, x0 = P.x, z0 = P.z; sc.yaw = Math.PI; sc.pitch = -0.35;
      for (const n in FOLK) { FOLK[n].block.on = false; FOLK[n].yawGoal = Math.PI + (n === 'elenwe' ? 0.5 : -0.5); FOLK[n].smileGoal = 0.5; }
      E.tween(1.3, k => { P.x = lerp(x0, SEAT.x, k); P.z = lerp(z0, SEAT.z, k); P.yaw = lerp(y0, Math.PI, k); P.pitch = lerp(p0, -0.35, k); sc.eye = lerp(1.62, 1.14, k); }, () => { sc.busy = false; });
      E.sfx('foley/cloth_blanket_', { variants: 2, volume: 0.4 });
      E.note('You sit on the cedar stool in your linen bathing wrap. Elenwë takes your left, Juniper your right.', 'look down: those are your own knees');
    }
    function standUp() {
      sc.busy = true; for (const n in FOLK) { hands(n, null, null, 0); hold(n, null); FOLK[n].yawGoal = 0; FOLK[n].smileGoal = 0.25; } smoke.amount = 0; bubbleRate = 0; sc.wob = 0;
      E.tween(1.2, k => { sc.eye = lerp(1.14, 1.62, k); P.pitch = lerp(sc.pitch, 0, k); }, () => { sc.on = false; sc.busy = false; you.visible = false; P.eye = 1.62; P.z = SEAT.z - 0.55; P.x = SEAT.x; for (const n in FOLK) FOLK[n].block.on = true; });
      if (!E.found('washed')) E.secret('washed', 'Scrubbed, rinsed, towelled, and full of tea. You have never been this clean.', 'the Lantern Bath, and ' + popped + ' bubbles popped');
      else E.note('Clean again. Juniper says the bubble count stands at ' + popped + '.', 'the tub is still hot, whenever you like');
    }
    const stoolHit = hitBox(0.5, 0.5, 0.5, SEAT.x, 0.35, SEAT.z);
    E.use1(stoolHit, 'sit on the wash stool', sit, { enabled: () => !sc.on && !sc.busy, range: 2.2 });
    const stepHit = hitBox(2.6, 2.6, 0.05, SEAT.x, 1.0, SEAT.z + 0.75);
    E.use1(stepHit, () => sc.step < STEPS.length - 1 ? STEPS[sc.step + 1].label : afterLabel(), next, { enabled: () => sc.on && !sc.busy, range: 3 });
    const leaveHit = hitBox(0.9, 0.5, 0.05, SEAT.x, 2.3, SEAT.z + 0.74);   // look up to get off the stool early
    E.use1(leaveHit, 'stand up', standUp, { enabled: () => sc.on && !sc.busy && sc.step < STEPS.length - 1, range: 3 });

    E.onMood = name => { E.glassSteam(name === 'lanterns' ? 0.5 : 0.2); };
    E.onWeather = () => {};
    window.__bathhouse = { sc, FOLK, next, sit, standUp, bubbles, foam, vs };
    const tmpA = new T.Vector3(), tmpB = new T.Vector3();
    return {
      update(dt, t) {
        if (vs) vs.tick(dt);
        lanterns.forEach((g, i) => { g.rotation.z = Math.sin(t * 0.6 + i * 1.7) * 0.02; });
        waterMat.opacity = 0.84 + Math.sin(t * 1.3) * 0.02;
        // you, on the stool
        if (sc.on) { if (!sc.busy || sc.step >= 0) { P.x = SEAT.x; P.z = SEAT.z; } P.vx = P.vz = 0; P.eye = sc.eye || 1.14;
          P.yaw = clamp(P.yaw, sc.yaw - 0.5, sc.yaw + 0.5); P.pitch = clamp(P.pitch, sc.pitch - 0.4, sc.pitch + 0.4);
          E.camera.position.x += Math.sin(t * 6.1) * 0.006 * sc.wob; E.camera.rotation.z = Math.sin(t * 5.2) * 0.02 * sc.wob; }
        rinse.amount = lerp(rinse.amount, sc.pour, 1 - Math.exp(-5 * dt));
        // the two of them, and what they hold
        for (const n in FOLK) { const f = FOLK[n]; f.update(dt, t); const h = sc.held[n];
          for (const k in prop) if (!Object.values(sc.held).some(q => q && q.name === k)) prop[k].visible = false;
          if (!h) continue; const o = prop[h.name]; o.visible = true;
          if (h.mode === 'both') { o.position.copy(f.hand.L).add(f.hand.R).multiplyScalar(0.5); o.position.y += h.name === 'cup' ? 0.02 : 0; o.rotation.set(0, 0, 0);
            if (h.name === 'bucket') { o.rotation.x = -(0.25 + rinse.amount * 1.25); o.position.y += 0.02; } }
          else if (h.mode === 'brush') { tmpA.copy(f.hand.R); tmpB.set(SEAT.x + Math.sin(t * 6) * 0.1, 0.12, SEAT.z + 0.58).sub(tmpA); const L = tmpB.length(); o.position.copy(tmpA); o.quaternion.setFromUnitVectors(UP, tmpB.normalize()); o.scale.set(1, L / 0.86, 1); }
          else { o.position.copy(f.hand[h.mode]); o.position.y -= 0.03; if (h.name === 'pipe') { o.rotation.set(0, Math.PI, 0); o.position.y += 0.05; } } }
        // foam grows where it is scrubbed, then pops away a bubble at a time
        for (const m of foam) { const u = m.userData; if (u.goal > u.k) u.k = Math.min(1, u.k + dt * E.rr(0.1, 0.9)); else if (u.goal < u.k && Math.random() < dt * 1.6) { u.k = 0; if (sc.on && Math.random() < 0.15) popSound(); }
          if (u.goal && u.k >= 1 && Math.random() < dt * 0.05) { u.k = 0; popped++; if (Math.random() < 0.3) popSound(); }       // a few pop early and grow back
          m.scale.setScalar(Math.max(0.0001, u.r * u.k * (1 + Math.sin(t * 2 + u.ph) * 0.05))); }
        // bubbles in the air: rise, wobble, and pop when their time is up or they touch something
        bubbleAcc += bubbleRate * dt; while (bubbleAcc > 1) { bubbleAcc -= 1; blow(SEAT.x + E.rr(-0.5, 0.5), E.rr(0.5, 1.2), SEAT.z + E.rr(0.1, 0.8), 0.1); }
        for (const b of bubbles) { if (!b.s.visible) continue; const p = b.s.position;
          if (b.pop > 0) { b.pop += dt; const k = b.pop / 0.12; b.s.scale.setScalar(b.r * 2 * (1 + k * 0.5)); b.s.material.opacity = 0.9 * (1 - k); if (k >= 1) b.s.visible = false; continue; }
          b.age += dt; p.addScaledVector(b.v, dt); p.x += Math.sin(t * 1.7 + b.life * 9) * dt * 0.05; b.v.y = lerp(b.v.y, 0.03, dt * 0.3);
          if (b.age > b.life || p.y > H - 0.25 || p.z > D - 0.3 || p.x < 0.2 || p.x > W - 0.2) { b.pop = 0.0001; popped++; if (sc.on && Math.random() < 0.5) popSound(); } }
        // a smoke ring from the pipe
        if (ringT >= 0) { ringT += dt; const k = ringT / 3.2; ring.visible = true; ring.position.set(SEAT.x + 0.1, 1.05 + k * 0.5, SEAT.z + 0.5 + k * 0.5); ring.rotation.y = 0.2; ring.scale.setScalar(1 + k * 2.2); ringM.opacity = 0.55 * (1 - k); ringM.color.setHSL(0.72 + k * 0.2, 0.7, 0.75); if (k >= 1) { ringT = -1; ring.visible = false; } }
      },
    };
  },
});
})();
