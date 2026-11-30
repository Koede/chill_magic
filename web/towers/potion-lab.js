/* The Potion Lab: round, 8 m across, at the foot of the Glass Tower. Three cauldrons, alembics,
 * a curved wall of apothecary drawers with a ladder on a rail, and a spiral stair up to the Greenhouse. */
(function () {
const K = window.Kit, T = THREE, D2R = K.D2R;
const R = 4, WALL_H = 3.6, H = 5.5, THICK = .6;

const INGREDIENTS = ['dried moth wing', 'powdered regret', 'pickled thunder', 'three sleepy bees (humane)', 'a thimble of fog', 'sugared nettle', 'last Tuesday, bottled',
  'fennel, aggressively fresh', 'mouse-whisker thread', 'crushed moonstone', 'mild dragon (shed scales)', 'dandelion clocks', 'ginger, the angry kind', 'salt from a polite sea',
  'borrowed courage (please return)', 'tea of no particular year', 'candied violets', 'owl-feather quills', 'honeycomb, slightly haunted', 'lavender', 'bat-ear lichen', 'one (1) button',
  'elderflower', 'raven-glass beads', 'a very small thunderstorm', 'liquorice root', 'cloud wool', 'toad-stool dust (the nice one)'];
const RECIPES = [
  ['Tea for Courage', 'Three leaves of mint, a pinch of ginger, one honest sentence said aloud. <i>Do not drink during duels. The courage lasts exactly until the cup is empty.</i>'],
  ['Draught of Gentle Sleep', 'Lavender, cloud wool, a spoon of warm milk. Stir clockwise until the cauldron yawns. <i>Old Bubbles likes a lullaby.</i>'],
  ['Rainy-Day Cordial', 'Elderflower, violets, one small thunderstorm (the mild kind). Bottle while it still sparkles. <i>Tastes like a good book by the window.</i>'],
  ['Remedy for the Hiccups of Dragons', 'Do not attempt. Ask Headmaster Fennick. Ask him from the other side of a door.'],
  ['Margin note, in Juniper’s hand', '“If the silver pot ever sings back to you, you’ve done it right. Hum something kind.”']
];
const NOTE_COLORS = ['#ff8a7a', '#ffc16a', '#fff08a', '#8ae8a0', '#7ad6ff', '#a79bff', '#ff9bd8'];
const SCALE = [0, 2, 4, 7, 9, 12, 14];
let seatPosX = 0, seatPosZ = 0;   // a pentatonic-ish ladder so any hum sounds friendly

K.start({
  id: 'potion', R,
  title: 'The Potion Lab', where: 'Glass Tower · stone base',
  intro: ['A warm, bubbly round workshop with three cauldrons, alembics and a curved wall of little drawers. It smells of mint and something faintly burnt.'],
  spawn: { x: -2.3, z: 0.6, yaw: -70, pitch: -4 },
  nav: [{ href: '../greenhouse/', label: '↑ Greenhouse' }, { href: '../towers/', label: 'Towers' }],
  moods: [
    { id: 'brewing', label: 'Brewing', audio(a) { a.setWeather('drizzle'); a.setTime('night'); a.setFire(.8); } },
    { id: 'cooling', label: 'Cooling off', audio(a) { a.setWeather('steady'); a.setTime('dusk'); a.setFire(.2); } }
  ],
  soundRoom: 'potionlab',
  env: ['#7b8aa0', '#d8a96a', '#3a2a1c'],

  build(ctx) {
    const { scene, mat, flat } = ctx;
    const S = ctx.state = { silverUp: false, ladderAt: 28, brew: 1, heat: 1, alembic: false, stir: 0, notes: [], playing: false, hum: null };
    const ironM = mat('cast_iron', { repeat: [2, 2], metal: .75, color: '#9a9a9a', rough: .55 });
    const copperM = mat('copper_hammered', { repeat: [1.5, 1.5], metal: .9, color: '#e8b08a', rough: .4 });
    const brassM = mat('brass_aged', { repeat: [1, 1], metal: .9, rough: .45 });
    const oakM = mat('oak', { repeat: [1, 1], rough: .75, color: '#d9c0a0' });
    const darkM = mat('dark_wood', { repeat: [1, 1], rough: .7 });
    const silverM = flat('#d4d8de', { metal: 1, rough: .22 });

    // ---------- shell ----------
    const slits = [160, 200, 245, 300];
    const ops = slits.map(a => ({ a, w: .35, sill: 1.6, head: 3.0 })).concat([{ a: 90, w: 1.3, sill: 0, head: 2.3 }]);
    const wallIn = mat('basalt_wall', { repeat: [1, 1], rough: .95, normal: 1 }), wallOut = mat('castle_wall_slates', { rough: .95 });
    scene.add(K.roundWall(R, WALL_H, THICK, ops, wallIn, wallOut, .5));
    scene.add(K.disc(R + THICK, 0, mat('flagstone_floor', { repeat: [(R + THICK) , (R + THICK)], rough: .9 })));
    // the dome overhead: plaster between cedar ribs
    const sr = (R * R + (H - WALL_H) ** 2) / (2 * (H - WALL_H)), th = Math.asin(R / sr);
    const dome = new T.Mesh(new T.SphereGeometry(sr, 56, 18, 0, Math.PI * 2, 0, th), mat('plaster_limewash', { repeat: [6, 3], side: T.BackSide, color: '#bba98c' }));
    dome.position.y = H - sr; scene.add(dome);
    for (let i = 0; i < 14; i++) {
      const rib = new T.Mesh(new T.TubeGeometry(new T.CatmullRomCurve3(Array.from({ length: 9 }, (_, j) => { const t = th * j / 8 * .985; return new T.Vector3(Math.sin(t) * sr * Math.cos(i / 14 * Math.PI * 2) * .985, H - sr + Math.cos(t) * sr * .985, Math.sin(t) * sr * Math.sin(i / 14 * Math.PI * 2) * .985); })), 16, .055, 6), mat('cedar_rafter', { repeat: [4, 1] }));
      rib.castShadow = true; scene.add(rib);
    }
    const ring = new T.Mesh(new T.TorusGeometry(R - .04, .09, 8, 64), mat('cedar_rafter', { repeat: [10, 1] })); ring.rotation.x = Math.PI / 2; ring.position.y = WALL_H; scene.add(ring);
    // skirting
    const skirt = new T.Mesh(K.curved(R - .02, 0, 359.9, 0, .22, { uScale: .5, vScale: .5 }), mat('dark_wood', { repeat: [4, 1] })); scene.add(skirt);

    // slit windows: a dusky sky behind each, and a deep sill
    const skyM = new T.MeshBasicMaterial({ color: '#080c16', toneMapped: false }); ctx.skyM = skyM;
    slits.forEach(a => {
      const [x, z] = ctx.polar(a, R + THICK + 3.2); const p = new T.Mesh(new T.PlaneGeometry(9, 8), skyM); p.position.set(x, 3.0, z); p.rotation.y = -a * D2R; scene.add(p);
      const [sx, sz] = ctx.polar(a, R + .3); const sill = new T.Mesh(new T.BoxGeometry(.7, .08, .6), mat('basalt_wall', { repeat: [.4, .3] })); sill.position.set(sx, 1.58, sz); sill.rotation.y = -a * D2R; scene.add(sill);
    });

    // the door to the corridor (east): sticks, like everything else beyond this room
    const door = new T.Group(); { const [x, z] = ctx.polar(90, R + .12); door.position.set(x, 0, z); door.rotation.y = -90 * D2R;
      const leaf = new T.Mesh(new T.BoxGeometry(1.34, 2.3, .12), mat('rough_pine_door', { repeat: [1, 1.5], color: '#caa77a' })); leaf.position.y = 1.15; leaf.castShadow = true; door.add(leaf);
      [.5, 1.7].forEach(y => { const s = new T.Mesh(new T.BoxGeometry(1.36, .12, .16), ironM); s.position.y = y; door.add(s); });
      const knob = new T.Mesh(new T.SphereGeometry(.07, 12, 8), brassM); knob.position.set(.5, 1.1, .12); door.add(knob);
      const arch = new T.Mesh(new T.TorusGeometry(.67, .07, 8, 16, Math.PI), mat('basalt_wall', { repeat: [.3, .3] })); arch.position.set(0, 2.3, 0); door.add(arch);
      scene.add(door); ctx.interact(door, { label: 'Door to the corridor', range: 3.2, fn: c => { c.sfx('foley/door_creak_open', { volume: .3 }); c.go('../herbology/index.html?from=potion-lab'); } }); }

    // ---------- placement helper: back to the wall, front toward the room centre ----------
    const place = (g, a, r, y) => { const [x, z] = ctx.polar(a, r); g.position.set(x, y || 0, z); g.rotation.y = -a * D2R; scene.add(g); return g; };
    ctx.place = place;

    // ---------- the furnace: a low round hearth in the middle, three pots on it ----------
    const furnace = new T.Group(); furnace.position.set(.1, 0, .15); scene.add(furnace);
    { const base = new T.Mesh(new T.CylinderGeometry(1.45, 1.55, .3, 40), mat('basalt_wall', { repeat: [3, .4], rough: .9 })); base.position.y = .15; base.castShadow = base.receiveShadow = true; furnace.add(base);
      const top = new T.Mesh(new T.CylinderGeometry(1.4, 1.45, .05, 40), mat('slate_floor', { repeat: [2, 2] })); top.position.y = .32; furnace.add(top);
      // glowing embers slot in the front
      const emb = new T.Mesh(new T.PlaneGeometry(.9, .14), new T.MeshBasicMaterial({ color: '#ff6a1a' })); emb.position.set(0, .13, 1.52); furnace.add(emb); ctx.ember = emb;
      ctx.furnaceLight = new T.PointLight('#ff8a3a', 1.5, 9, 1.6); ctx.furnaceLight.position.set(.1, 1.0, .15); scene.add(ctx.furnaceLight);
      ctx.flame = K.puffs(ctx, 22, { size: .32, rise: .5, color: '#ffa040', opacity: .55, additive: true, spread: .25, speed: .9 }); ctx.flame.userData.base.set(.1, .45, .15); scene.add(ctx.flame);
    }
    ctx.collide(.1, .15, 1.5);

    function cauldron(r, h, liquid, bodyMat) {
      const g = new T.Group(); bodyMat = bodyMat.clone(); bodyMat.side = T.DoubleSide;
      const body = K.lathe([[.001, .12], [r * .55, 0.03], [r * .95, h * .3], [r, h * .62], [r * .9, h * .95], [r * .96, h], [r * .84, h], [r * .78, h * .94], [r * .86, h * .62], [r * .82, h * .3], [r * .5, .08], [.001, .1]], bodyMat, 32); body.castShadow = true; g.add(body);
      for (let i = 0; i < 3; i++) { const leg = new T.Mesh(new T.CylinderGeometry(.04, .03, .16, 6), ironM); const a = i / 3 * Math.PI * 2; leg.position.set(Math.cos(a) * r * .55, .07, Math.sin(a) * r * .55); g.add(leg); }
      const liq = new T.Mesh(new T.CircleGeometry(r * .86, 32), new T.MeshBasicMaterial({ color: new T.Color(liquid).convertSRGBToLinear().multiplyScalar(.75) })); liq.rotation.x = -Math.PI / 2; liq.position.y = h * .92; g.add(liq); g.userData.liq = liq; g.userData.liqBase = liq.material.color.clone();
      const spoon = new T.Group(); const st = new T.Mesh(new T.CylinderGeometry(.018, .018, h * 1.3, 6), oakM); st.position.y = h * .65; st.rotation.z = .25; spoon.add(st); spoon.position.set(r * .2, h * .3, 0); g.add(spoon); g.userData.spoon = spoon;
      g.userData.bub = K.puffs(ctx, 14, { size: .07, rise: .22, color: '#d9ffd0', opacity: .7, spread: r * .5, speed: .5 }); g.userData.bub.userData.base.set(0, h * .83, 0); g.add(g.userData.bub);
      g.userData.steam = K.puffs(ctx, 14, { size: .45, rise: 1.6, color: '#eef2f0', opacity: .09, spread: .25, speed: .16 }); g.userData.steam.userData.base.set(0, h + .12, 0); g.add(g.userData.steam);
      return g;
    }
    const bubbles = cauldron(.55, .95, '#5ed36a', ironM); bubbles.position.set(-.53 - .1, .35, -.43 - .15); furnace.add(bubbles); ctx.old = bubbles;
    const iron = cauldron(.48, .85, '#7a63e8', ironM); iron.position.set(.85 - .1, .35, .05 - .15); furnace.add(iron); ctx.iron = iron;
    const silver = cauldron(.3, .7, '#f4c25a', silverM); silver.position.set(-.1 - .1, .35, .9 - .15); furnace.add(silver); ctx.silver = silver;
    ctx.collide(-.63, -.28, .55); ctx.collide(.85, .05, .45);

    // chain hoist for the silver pot: a rail across the dome and a chain to the pot
    const rail = new T.Mesh(new T.BoxGeometry(.12, .14, 4.2), darkM); rail.position.set(0, 4.15, 0.8); rail.castShadow = true; scene.add(rail);
    const trolley = new T.Mesh(new T.BoxGeometry(.24, .2, .3), ironM); scene.add(trolley);
    const chain = new T.Mesh(new T.CylinderGeometry(.012, .012, 1, 6), ironM); scene.add(chain);
    const potWorld = new T.Group(); scene.add(potWorld); // silver moves out of the furnace group when hoisted
    scene.add(silver); silver.position.set(0, .35, 1.05);
    let hoist = 0;  // 0 down on furnace, 1 hoisted away
    ctx.hoistK = () => hoist;
    function placeSilver(k) {
      const e = ctx.ease(k);
      silver.position.set(ctx.lerp(0, .35, e), ctx.lerp(.35, 1.45, e) + Math.sin(e * Math.PI) * .12, ctx.lerp(1.05, 2.2, e));
      trolley.position.set(silver.position.x, 4.15, Math.min(2.3, Math.max(-1.2, silver.position.z)) - .0);
      const top = 4.07, bot = silver.position.y + .72; chain.scale.y = Math.max(.1, top - bot); chain.position.set(silver.position.x, (top + bot) / 2, silver.position.z);
    }
    placeSilver(0);
    ctx.interact(silver, { label: () => S.silverUp ? 'Lower the silver pot back onto the furnace' : 'Hoist the silver pot off the furnace', fn: c => {
      S.silverUp = !S.silverUp; const from = hoist, to = S.silverUp ? 1 : 0; c.sfx('foley/drawer_open', { volume: .5, rate: .7 });
      c.anim(2.2, k => { hoist = c.lerp(from, to, k); placeSilver(hoist); }); c.toast(S.silverUp ? 'The chain rattles and the silver pot swings clear of the fire to cool.' : 'You lower the silver pot onto the furnace. It sighs.'); } });
    ctx.collide(silver.position.x, silver.position.z, .0);
    ctx.interact(iron, { label: 'Lift the lid of the iron cauldron', fn: c => { S.puff = 1.6; c.sfx('foley/wardrobe_door', { volume: .35, rate: 1.4 }); c.toast('A violet cloud rolls out, smells of wet slate, and goes politely back in.'); } });

    // ---------- the drawer wall: 12 columns x 6 rows on a curve, NE of the room ----------
    const drawers = []; const rnd = ctx.rng(7);
    const drawerM = mat('oak', { repeat: [.35, .35], rough: .7, color: '#cfb48d' }), drawerM2 = mat('dark_wood', { repeat: [.35, .35], rough: .65, color: '#caa47a' });
    const labelTex = [];
    for (let row = 0; row < 6; row++) for (let col = 0; col < 12; col++) {
      const a = 8 + col * 5.2 + 2.6, y = .5 + row * .42, r = R - .27;
      const g = new T.Group(); const [x, z] = ctx.polar(a, r); g.position.set(x, y, z); g.rotation.y = -a * D2R;
      const front = new T.Mesh(new T.BoxGeometry(.31, .38, .46), (row + col) % 3 ? drawerM : drawerM2); front.position.z = -.01; front.castShadow = false; front.receiveShadow = true; g.add(front);
      const knob = new T.Mesh(new T.SphereGeometry(.022, 8, 6), brassM); knob.position.set(0, .03, .235); g.add(knob);
      const plate = new T.Mesh(new T.PlaneGeometry(.12, .045), new T.MeshStandardMaterial({ color: '#e4d3a8', roughness: .8 })); plate.position.set(0, .12, .236); g.add(plate);
      const name = INGREDIENTS[(row * 12 + col + ((rnd() * 5) | 0)) % INGREDIENTS.length];
      const rec = { g, open: 0, name, base: g.position.clone(), dir: new T.Vector3(-Math.sin(a * D2R), 0, Math.cos(a * D2R)) }; drawers.push(rec);
      ctx.interact(g, { label: () => rec.open ? 'Close the drawer' : 'Open a drawer', range: 3.6, fn: c => {
        const to = rec.open ? 0 : 1, from = rec.open; rec.open = to; c.sfx('foley/drawer_open', { volume: .45, rate: .9 + Math.random() * .3 });
        c.anim(.5, k => { const e = c.ease(k), v = c.lerp(from, to, e); g.position.copy(rec.base).addScaledVector(rec.dir, v * .3); });
        if (to) c.toast('“' + rec.name + '” — written in a very tidy hand. The label has been crossed out twice.'); } });
      scene.add(g);
    }
    // a rail around the drawer wall and a rolling ladder
    const railGeo = new T.TorusGeometry(R - .12, .02, 6, 40, 70 * D2R); railGeo.rotateX(Math.PI / 2);
    const railArc = new T.Mesh(railGeo, brassM); railArc.rotation.y = 85 * D2R; railArc.position.y = 3.0; scene.add(railArc);
    const ladder = new T.Group(); {
      const mk = (x) => { const s = new T.Mesh(new T.BoxGeometry(.05, 2.9, .05), darkM); s.position.set(x, 1.3, .12); ladder.add(s); }; mk(-.22); mk(.22);
      for (let i = 0; i < 8; i++) { const rg = new T.Mesh(new T.CylinderGeometry(.018, .018, .44, 6), oakM); rg.rotation.z = Math.PI / 2; rg.position.set(0, .2 + i * .34, .12); ladder.add(rg); }
      const hook = new T.Mesh(new T.BoxGeometry(.5, .05, .12), brassM); hook.position.set(0, 2.72, .02); ladder.add(hook);
      ladder.rotation.x = .12;
    }
    const ladderRig = new T.Group(); ladderRig.add(ladder); scene.add(ladderRig);
    ladder.position.set(0, 0, R - .5); ladder.rotation.set(-.1, Math.PI, 0);
    // the rig pivots about the room centre: rotation (180 - a) puts +z at compass angle a
    const setLadderA = a => { ladderRig.rotation.y = (180 - a) * D2R; };
    setLadderA(S.ladderAt);
    ctx.interact(ladder, { label: 'Roll the ladder along the rail', range: 4, fn: c => {
      const from = S.ladderAt, to = from < 40 ? 66 : 28; c.sfx('foley/rocking_chair_creak_', { variants: 3, volume: .5 });
      c.anim(1.6, k => { S.ladderAt = c.lerp(from, to, c.ease(k)); setLadderA(S.ladderAt); }); c.toast('The ladder trundles along its brass rail, clicking over every joint.'); } });

    // ---------- alembics (WNW shelf) ----------
    const al = new T.Group(); {
      const table = new T.Mesh(new T.BoxGeometry(1.1, .85, .55), mat('basalt_wall', { repeat: [.5, .4], color: '#bdb5a5' })); table.position.y = .425; table.castShadow = table.receiveShadow = true; al.add(table);
      const flask = K.lathe([[.001, 0], [.16, .02], [.2, .13], [.1, .26], [.05, .36], [.05, .44], [.08, .46]], K.glassMat('#d8f0e8', .3), 20); flask.position.set(-.3, .85, 0); al.add(flask);
      const liq = K.lathe([[.001, .01], [.15, .03], [.18, .12], [.001, .13]], new T.MeshStandardMaterial({ color: '#7be3b8', emissive: '#2c8f68', emissiveIntensity: .6, transparent: true, opacity: .9 }), 20); liq.position.copy(flask.position); al.add(liq); al.userData.liq = liq;
      const neck = new T.Mesh(new T.TorusGeometry(.18, .017, 8, 24, Math.PI * .9), K.glassMat('#d8f0e8', .4)); neck.rotation.set(0, 0, 0); neck.position.set(-.18, 1.28, 0); neck.rotation.z = -.2; al.add(neck);
      const coil = new T.Mesh(new T.TorusKnotGeometry(.09, .012, 80, 6, 2, 7), copperM); coil.position.set(.12, 1.12, 0); al.add(coil);
      const recv = K.lathe([[.001, 0], [.1, .01], [.12, .09], [.07, .2], [.04, .24]], K.glassMat('#e8f6ff', .3), 16); recv.position.set(.38, .85, 0); al.add(recv);
      const rl = K.lathe([[.001, .01], [.1, .02], [.001, .02]], new T.MeshStandardMaterial({ color: '#7be3b8', emissive: '#2c8f68', emissiveIntensity: .5 }), 14); rl.position.set(.38, .85, 0); rl.scale.y = 1; al.add(rl); al.userData.recv = rl;
      const burner = new T.Mesh(new T.CylinderGeometry(.06, .08, .1, 10), brassM); burner.position.set(-.3, .9, 0); burner.visible = false; al.add(burner);
      const fl = new T.Mesh(new T.SphereGeometry(.05, 10, 8), new T.MeshBasicMaterial({ color: '#7ad0ff' })); fl.scale.y = 1.8; fl.position.set(-.3, .98, 0); fl.visible = false; al.add(fl);
      al.userData.flame = fl; al.userData.burner = burner;
      al.userData.drip = K.puffs(ctx, 6, { size: .05, rise: -.18, color: '#bff5df', opacity: .9, spread: .005, speed: .7 }); al.userData.drip.userData.base.set(.38, 1.08, 0); al.add(al.userData.drip);
      al.userData.bub = K.puffs(ctx, 10, { size: .07, rise: .12, color: '#e8fff6', opacity: .7, spread: .08, speed: .5 }); al.userData.bub.userData.base.set(-.3, .98, 0); al.add(al.userData.bub);
    }
    place(al, 302, R - .5, 0); ctx.al = al;
    ctx.interact(al, { label: () => S.alembic ? 'Put out the alembic burner' : 'Light the alembic burner', fn: c => { S.alembic = !S.alembic; al.userData.flame.visible = al.userData.burner.visible = S.alembic; c.sfx(S.alembic ? 'candle/match_strike' : 'candle/candle_blow_out', { volume: .6 });
      c.toast(S.alembic ? 'A blue flame wakes. The retort starts to simmer, then drip, drip, drips.' : 'The flame goes out; the last drop falls with a tiny ting.'); } });
    ctx.collide(...ctx.polar(302, R - .75), .6);

    // ---------- workbench (SW) with mortar, scales and bottles ----------
    const wb = new T.Group(); {
      const top = new T.Mesh(new T.BoxGeometry(2.3, .07, .75), oakM); top.position.y = .9; top.castShadow = top.receiveShadow = true; wb.add(top);
      [[-1.05, -.3], [1.05, -.3], [-1.05, .3], [1.05, .3]].forEach(([x, z]) => { const l = new T.Mesh(new T.BoxGeometry(.09, .9, .09), darkM); l.position.set(x, .45, z); wb.add(l); });
      const shelf = new T.Mesh(new T.BoxGeometry(2.1, .04, .6), darkM); shelf.position.y = .25; wb.add(shelf);
      const mortar = K.lathe([[.001, 0], [.08, .01], [.1, .09], [.08, .1], [.07, .09], [.001, .03]], mat('basalt_wall', { repeat: [.2, .2], color: '#aaa' }), 16); mortar.position.set(-.5, .935, 0); wb.add(mortar);
      const pestle = new T.Mesh(new T.CylinderGeometry(.018, .028, .22, 8), mat('basalt_wall', { repeat: [.1, .1] })); pestle.position.set(-.5, 1.07, 0); pestle.rotation.z = .25; wb.add(pestle); wb.userData.pestle = pestle;
      const bars = new T.Mesh(new T.BoxGeometry(.5, .02, .04), brassM); bars.position.set(.15, 1.16, 0); wb.add(bars);
      [-.1, .4].forEach(x => { const pan = new T.Mesh(new T.CylinderGeometry(.09, .09, .01, 14), brassM); pan.position.set(.15 + x * .5, 1.01, 0); wb.add(pan); });
      const st = new T.Mesh(new T.CylinderGeometry(.01, .01, .24, 6), brassM); st.position.set(.15, 1.04, 0); wb.add(st);
      ['#e86a8a', '#6bd48a', '#6aa8f0', '#f4c25a', '#b57af0'].forEach((c, i) => { const b = K.bottle(c, .16 + (i % 3) * .05, .04 + (i % 2) * .01); b.position.set(.55 + i * .17, .935, .08 * (i % 2 ? 1 : -1)); wb.add(b); });
      ['#6bd48a', '#e86a8a', '#f4c25a'].forEach((c, i) => { const b = K.bottle(c, .2, .05); b.position.set(-.8 + i * .45, .27, 0); wb.add(b); });
    }
    place(wb, 222, R - .6, 0); ctx.interact(wb, { label: 'Grind something in the mortar', fn: c => { c.sfx('paper/paper_handle', { volume: .6, rate: .5 }); c.anim(1.2, k => { wb.userData.pestle.rotation.z = .25 + Math.sin(k * 20) * .18; wb.userData.pestle.position.x = -.5 + Math.sin(k * 20) * .03; }, () => { wb.userData.pestle.rotation.z = .25; });
      c.toast(['It makes a gravelly, satisfying noise and a pinch of silver dust.', 'The scales wobble and settle on exactly one (1) button.', 'The mortar smells of mint. The pestle is faintly warm.'][(Math.random() * 3) | 0]); } });
    ctx.collide(...ctx.polar(222, R - .9), .9);

    // ---------- recipe book on a lectern (ESE) ----------
    const lect = new T.Group(); {
      const post = new T.Mesh(new T.CylinderGeometry(.06, .1, 1.05, 10), darkM); post.position.y = .52; lect.add(post);
      const foot = new T.Mesh(new T.CylinderGeometry(.24, .26, .06, 14), darkM); foot.position.y = .03; lect.add(foot);
      const slope = new T.Mesh(new T.BoxGeometry(.6, .04, .44), oakM); slope.position.y = 1.08; slope.rotation.x = -.45; lect.add(slope);
      const pages = new T.Mesh(new T.BoxGeometry(.5, .05, .34), mat('parchment', { repeat: [1.5, 1] })); pages.position.set(0, 1.12, .02); pages.rotation.x = -.45; lect.add(pages);
      const ribbon = new T.Mesh(new T.PlaneGeometry(.025, .22), new T.MeshStandardMaterial({ color: '#b3302c', side: T.DoubleSide })); ribbon.position.set(.1, 1.1, .17); ribbon.rotation.x = -.45; lect.add(ribbon);
    }
    place(lect, 127, R - 1.35, 0); ctx.interact(lect, { label: 'Read the recipe book', fn: c => { c.sfx('paper/page_turn_', { variants: 3 }); c.read('Wrenhaven Potions — the Recipe Book', RECIPES.map(r => `<p><b>${r[0]}</b><br>${r[1]}</p>`).join('') + '<hr><p><b>Brewed by you</b></p>' + (S.book.length ? S.book.map(r => `<p><b style="color:${r.col}">${r.name}</b><br>Gives ${r.fx}. <i>Written in automatically.</i></p>`).join('') : '<p><i>Blank so far. Measure herbs from the jars on the brewing table, pour them into Old Bubbles, and the page fills itself.</i></p>')); } });
    ctx.collide(...ctx.polar(127, R - 1.35), .35);

    // ---------- spiral stair up (north) ----------
    const spiral = new T.Group(); {
      const cx = 0, cz = -3.0; spiral.position.set(cx, 0, cz);
      const col = new T.Mesh(new T.CylinderGeometry(.12, .12, 3.95, 10), darkM); col.position.y = 1.97; spiral.add(col);
      const n = 24; for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2 * 1.5 + 4.5; const s = new T.Mesh(new T.BoxGeometry(.62, .05, .26), oakM); s.position.set(Math.cos(a) * .42, .18 + i * .156, Math.sin(a) * .42); s.rotation.y = -a; s.castShadow = true; spiral.add(s); }
      const rl = new T.Mesh(new T.TubeGeometry(new T.CatmullRomCurve3(Array.from({ length: 28 }, (_, i) => { const a = i / 27 * Math.PI * 2 * 1.5 + 4.5; return new T.Vector3(Math.cos(a) * .72, .95 + i / 27 * 3.4 - .18 * 0, Math.sin(a) * .72); })), 80, .018, 6), brassM); spiral.add(rl);
      const hatch = new T.Mesh(new T.CircleGeometry(.7, 20), new T.MeshBasicMaterial({ color: '#07090d' })); hatch.rotation.x = Math.PI / 2; hatch.position.y = 3.98; spiral.add(hatch);
      scene.add(spiral);
    }
    ctx.interact(spiral, { label: 'Climb the spiral stair to the Greenhouse', fn: c => c.go('../greenhouse/?from=potion') });
    ctx.collide(0, -3.0, .85);

    // ---------- hanging things: herb bundles, lanterns ----------
    const lamps = [];
    [[-1.6, -1.2], [1.8, 1.3], [-.6, 2.0]].forEach(([x, z], i) => {
      const g = new T.Group(); const ch = new T.Mesh(new T.CylinderGeometry(.008, .008, 1.2, 4), ironM); ch.position.y = .7; g.add(ch);
      const cage = new T.Mesh(new T.CylinderGeometry(.13, .1, .28, 8, 1, true), brassM); g.add(cage);
      const flameM = new T.MeshBasicMaterial({ color: '#ffd28a' }); const fl = new T.Mesh(new T.SphereGeometry(.07, 8, 6), flameM); g.add(fl);
      g.position.set(x, 3.0, z); scene.add(g);
      const li = new T.PointLight('#ffc27a', .9, 7, 1.7); li.position.set(x, 3.0, z); scene.add(li); lamps.push({ li, base: .9, ph: i * 2.1 });
    });
    const rnd2 = ctx.rng(11);
    for (let i = 0; i < 16; i++) {
      const a = i / 16 * 360, [x, z] = ctx.polar(a, R - .9 + rnd2() * .3); const g = new T.Group();
      const s = new T.Mesh(new T.CylinderGeometry(.01, .01, .4 + rnd2() * .5, 4), flat('#6a5a3a')); s.position.y = .2; g.add(s);
      const b = new T.Mesh(new T.ConeGeometry(.06, .26, 7), flat(['#4f6a38', '#6b7238', '#5a4a78', '#7a5a34'][i % 4], { rough: 1 })); b.position.y = -.12 - rnd2() * .1; b.rotation.x = Math.PI; g.add(b);
      g.position.set(x, 3.35 - rnd2() * .35, z); scene.add(g);
    }

    // ---------- rain outside the slit windows, a bucket that catches the drip ----------
    const RAIN_N = 360, rainPos = new Float32Array(RAIN_N * 6), rainSeed = [];
    for (let i = 0; i < RAIN_N; i++) rainSeed.push({ a: slits[i % 4], u: (Math.random() - .5) * 2.6, d: .3 + Math.random() * 2.4, y: Math.random() * 6, v: 7 + Math.random() * 3 });
    const rainGeo = new T.BufferGeometry(); rainGeo.setAttribute('position', new T.BufferAttribute(rainPos, 3));
    const rainLines = new T.LineSegments(rainGeo, new T.LineBasicMaterial({ color: '#cfe0f4', transparent: true, opacity: .85, toneMapped: false })); rainLines.frustumCulled = false; scene.add(rainLines);
    ctx.rainTick = dt => {
      for (let i = 0; i < RAIN_N; i++) {
        const s = rainSeed[i]; s.y -= s.v * dt; if (s.y < -.2) { s.y = 5.5 + Math.random(); s.u = (Math.random() - .5) * 2.6; }
        const [x, z] = ctx.polar(s.a, R + THICK + s.d), tx = Math.cos(s.a * D2R), tz = Math.sin(s.a * D2R);
        const px = x + tx * s.u, pz = z + tz * s.u; rainPos.set([px, s.y, pz, px, s.y + .45, pz], i * 6);
      }
      rainGeo.attributes.position.needsUpdate = true;
    };
    ctx.rainTick(0);
    const bucket = new T.Group(); {
      const b = new T.Mesh(new T.CylinderGeometry(.2, .16, .26, 14, 1, true), mat('cast_iron', { repeat: [1, 1], metal: .6, color: '#8a8a8a', rough: .6 })); b.material.side = T.DoubleSide; b.position.y = .13; bucket.add(b);
      const wat = new T.Mesh(new T.CircleGeometry(.18, 14), new T.MeshBasicMaterial({ color: '#6f8fae' })); wat.rotation.x = -Math.PI / 2; wat.position.y = .19; bucket.add(wat);
      const ring = new T.Mesh(new T.RingGeometry(.02, .035, 16), new T.MeshBasicMaterial({ color: '#cfe0f0', transparent: true, opacity: .6, side: T.DoubleSide })); ring.rotation.x = -Math.PI / 2; ring.position.y = .195; bucket.add(ring); bucket.userData.ring = ring;
      const drop = new T.Mesh(new T.SphereGeometry(.014, 6, 5), new T.MeshBasicMaterial({ color: '#cfe0f0' })); bucket.add(drop); bucket.userData.drop = drop;
    }
    place(bucket, 200, R - .45, 0); ctx.bucket = bucket; ctx.collide(...ctx.polar(200, R - .45), .22);
    ctx.interact(bucket, { label: 'Listen to the drip in the bucket', range: 2.6, fn: c => { c.toast('Plink. Plink. The bucket has been catching this same leak for a hundred years and is quietly proud of it.'); } });

    // ---------- the brewing table (west): six jars of garden herbs, a mixing dish and a row of finished bottles ----------
    const INGS = [
      { id: 'chamomile', name: 'chamomile', col: '#f2e08a', fx: 'calm' }, { id: 'peppermint', name: 'peppermint', col: '#7be3b8', fx: 'a clear head' },
      { id: 'lavender', name: 'lavender', col: '#b79bff', fx: 'sleepiness' }, { id: 'borage', name: 'borage', col: '#7ab0ff', fx: 'courage' },
      { id: 'elderflower', name: 'elderflower', col: '#f3ecd0', fx: 'a spring brightness' }, { id: 'ginger', name: 'ginger', col: '#ffa05a', fx: 'warmth' }];
    const KNOWN = { 'chamomile+lavender': ['Sleep-Easy Draught', '#b9a6ff'], 'ginger+peppermint': ['Clear-Head Morning Draught', '#8ee8c0'], 'borage+elderflower': ['Courage Cordial', '#8fb8ff'], 'elderflower': ['Spring Cordial', '#f3ecd0'], 'chamomile': ['Calm Draught', '#f2e08a'] };
    S.mix = []; S.book = []; try { S.book = JSON.parse(localStorage.getItem('wren-potion-book') || '[]') || []; } catch (e) { S.book = []; }
    const bt = new T.Group(); {
      const top = new T.Mesh(new T.BoxGeometry(2.0, .07, .7), oakM); top.position.y = .88; top.castShadow = top.receiveShadow = true; bt.add(top);
      [[-.9, -.28], [.9, -.28], [-.9, .28], [.9, .28]].forEach(([x, z]) => { const l = new T.Mesh(new T.BoxGeometry(.08, .88, .08), darkM); l.position.set(x, .44, z); bt.add(l); });
      const dish = K.lathe([[.001, 0], [.1, .01], [.14, .06], [.001, .04]], copperM, 18); dish.material.side = T.DoubleSide; dish.position.set(0, .915, .12); bt.add(dish); bt.userData.dish = dish;
      const shelfTop = new T.Mesh(new T.BoxGeometry(2.0, .04, .22), oakM); shelfTop.position.set(0, 1.42, -.3); bt.add(shelfTop);
      const bk = new T.Mesh(new T.BoxGeometry(2.0, .5, .03), darkM); bk.position.set(0, 1.62, -.34); bt.add(bk);
    }
    place(bt, 268, R - .95, 0); ctx.collide(...ctx.polar(268, R - 1.0), .85);
    INGS.forEach((g, i) => {
      const jar = new T.Group(), gl = K.glassMat('#dbeee8', .3);
      const body = K.lathe([[.001, 0], [.07, .01], [.08, .06], [.08, .17], [.05, .2], [.001, .2]], gl, 14); body.material.side = T.DoubleSide; jar.add(body);
      const herb = new T.Mesh(new T.SphereGeometry(.06, 8, 6), new T.MeshStandardMaterial({ color: g.col, roughness: .9 })); herb.scale.y = 1.2; herb.position.y = .1; jar.add(herb);
      const cork = new T.Mesh(new T.CylinderGeometry(.04, .035, .04, 8), new T.MeshStandardMaterial({ color: '#8a6a45', roughness: .9 })); cork.position.y = .21; jar.add(cork);
      jar.position.set(-.8 + i * .32, 1.44, -.3); bt.add(jar);
      ctx.interact(jar, { label: () => 'Measure some ' + g.name + ' into the dish (' + S.mix.length + '/3)', range: 3.0, fn: c => {
        if (S.mix.length >= 3) { c.toast('The dish is full. Pour it into Old Bubbles first.'); return; }
        S.mix.push(g.id); c.sfx('paper/paper_handle', { volume: .5, rate: .7 });
        const dc = bt.userData.dish; dc.material = dc.material.clone(); dc.material.color.set(g.col);
        c.toast('A pinch of ' + g.name + ' in the dish (' + S.mix.length + '/3). Now add more, or pour it into Old Bubbles.'); } });
    });
    scene.add(bt);
    const bottles = []; ctx.bottles = bottles;
    ctx.interact(bt, { label: () => S.mix.length ? 'Tip out the mixing dish' : 'The brewing table: jars of herbs and a mixing dish', range: 3.0, fn: c => {
      if (S.mix.length) { S.mix = []; c.toast('You tip the dish back into its jars, more or less.'); } else c.toast('Measure up to three herbs into the dish, then pour them into Old Bubbles.'); } });
    function brewIt(c) {
      const ids = S.mix.slice().sort(), key = ids.join('+'), picks = ids.map(id => INGS.find(g => g.id === id));
      S.mix = []; S.stir = 4; c.sfx('tea/spoon_stir', { volume: .8 });
      const col = new T.Color(0, 0, 0); picks.forEach(p => col.add(new T.Color(p.col))); col.multiplyScalar(1 / picks.length);
      const same = ids.length === 3 && ids[0] === ids[2], known = KNOWN[key];
      const u = c.old.userData; S.liqFrom = u.liqBase.clone(); const tgt = known ? new T.Color(known[1]) : col; S.liqTo = tgt.clone().convertSRGBToLinear().multiplyScalar(.8);
      c.toast('You pour the dish in and stir. Old Bubbles thinks it over…');
      c.anim(2.6, k => { u.liqBase.copy(S.liqFrom).lerp(S.liqTo, c.ease(k)); }, () => {
        if (same) { ctx.burst(new T.Vector3(-.63 + .1, 1.6, -.28 + .15), '#ff7ad8', 22); c.sfx('foley/wardrobe_door', { volume: .4, rate: 1.6 }); c.toast('Three of the same? Old Bubbles hiccups a cloud of pink smoke and your hair glows faintly for a moment. Harmless. Quite pretty.'); S.resetAt = c.time + 6; return; }
        const name = known ? known[0] : picks.map(p => p.name).join(' and ') + ' Brew';
        const fx = picks.map(p => p.fx).filter((v, i, a) => a.indexOf(v) === i).join(' and ');
        const isNew = !S.book.some(b => b.key === key); if (isNew) { S.book.push({ key, name, fx, col: '#' + tgt.getHexString() }); try { localStorage.setItem('wren-potion-book', JSON.stringify(S.book)); } catch (e) {} }
        const bo = K.bottle('#' + tgt.getHexString(), .2, .05); const n = bottles.length % 8; bo.position.set(-.85 + n * .24, .955, .1); bt.add(bo); bottles.push(bo); if (bottles.length > 8) bt.remove(bottles.shift());
        ctx.burst(new T.Vector3(-.63 + .1, 1.6, -.28 + .15), '#' + tgt.getHexString(), 14); c.sfx('candle/wick_catch', { volume: .5 });
        c.toast('✦ Brewed: ' + name + ' (' + fx + '). ' + (isNew ? 'Written into your recipe book.' : 'Already in your recipe book.') + ' A bottle joins the row on the table.'); S.resetAt = c.time + 25; });
    }
    ctx.interact(bubbles, { label: () => S.mix.length ? 'Pour the dish into Old Bubbles and brew' : 'Stir Old Bubbles', fn: c => {
      if (S.mix.length) { brewIt(c); return; }
      S.stir = 2.5; c.sfx('tea/spoon_stir', { volume: .8 }); c.toast(['Old Bubbles burbles contentedly.', 'Old Bubbles blows a green bubble the size of your head. It pops with a small apologetic noise.', 'Old Bubbles hums along. Slightly off key.'][(Math.random() * 3) | 0]); } });

    // ---------- the armchair by the furnace, with a window and a drip to listen to ----------
    const chair = new T.Group(); {
      const fab = mat('oak', { repeat: [1, 1], color: '#7a5a8a', rough: .95 });
      const mk = (w, h, d, x, y, z, m) => { const q = new T.Mesh(new T.BoxGeometry(w, h, d), m || fab); q.position.set(x, y, z); q.castShadow = true; chair.add(q); return q; };
      mk(.8, .22, .75, 0, .32, 0); mk(.8, .62, .16, 0, .62, -.3); mk(.16, .4, .75, -.4, .45, 0); mk(.16, .4, .75, .4, .45, 0);
      [[-.34, -.3], [.34, -.3], [-.34, .3], [.34, .3]].forEach(([x, z]) => mk(.07, .2, .07, x, .1, z, darkM));
      const cush = new T.Mesh(new T.SphereGeometry(.2, 10, 8), mat('oak', { repeat: [1, 1], color: '#d89a5a', rough: 1 })); cush.scale.set(1, .4, 1); cush.position.set(.15, .5, .05); chair.add(cush);
    }
    place(chair, 180, R - 1.15, 0); ctx.collide(...ctx.polar(180, R - 1.15), .5);
    const seatPos = ctx.polar(180, R - 1.15 - .05); S.sitting = false; seatPosX = seatPos[0]; seatPosZ = seatPos[1];
    ctx.interact(chair, { label: () => S.sitting ? 'Get up' : 'Sit in the armchair', range: 3.0, fn: c => {
      if (S.sitting) { c.standUp(); return; }
      S.sitting = true; S.settled = false; c.player.lock = { eye: .95, look: true }; const f = { x: c.player.x, z: c.player.z };
      c.anim(.9, k => { c.player.x = c.lerp(f.x, seatPos[0], k); c.player.z = c.lerp(f.z, seatPos[1], k); c.player.yaw += (0 - c.player.yaw) * .05; c.player.pitch += (-.05 - c.player.pitch) * .08; }, () => { S.settled = true; });
      c.sfx('foley/cloth_blanket_', { variants: 2, volume: .6 }); c.toast('The armchair is warm from the furnace. Rain at the slit, the pots muttering. Move to stand up.'); } });
    ctx.standUp = () => { S.sitting = false; ctx.player.lock = null; };

    // ---------- key light and mood bookkeeping ----------
    ctx.keyLight.color.set('#ffd9a8'); ctx.keyLight.intensity = .0;
    const spot = new T.SpotLight('#ffe2b8', 1.2, 14, 1.0, .6, 1.2); spot.position.set(0, 5.0, 0); spot.target.position.set(0, 0, 0); spot.castShadow = true; spot.shadow.mapSize.set(1024, 1024); spot.shadow.bias = -.0004; scene.add(spot, spot.target); ctx.spot = spot;
    ctx.hemi.intensity = .42;
    ctx.lamps = lamps;

    // ---------- bursts of coloured steam (for the secret) ----------
    const sprites = []; ctx.sprites = sprites;
    ctx.burst = (pos, color, n) => { for (let i = 0; i < (n || 14); i++) { const sp = new T.Sprite(new T.SpriteMaterial({ map: ctx.softDot, color, transparent: true, opacity: .8, depthWrite: false, blending: T.AdditiveBlending })); sp.position.copy(pos); sp.scale.setScalar(.35); sp.userData = { v: new T.Vector3((Math.random() - .5) * .5, .7 + Math.random() * .7, (Math.random() - .5) * .5), life: 0, max: 1.6 + Math.random() * .9 }; scene.add(sp); sprites.push(sp); } };

    // ---------- humming: press H (or the Hum button); a few notes near the silver pot and it sings them back ----------
    function actx() { if (!S.ac) { const AC = window.AudioContext || window.webkitAudioContext; if (AC) S.ac = new AC(); } if (S.ac && S.ac.state === 'suspended') S.ac.resume(); return S.ac; }
    function tone(freq, dur, vol, type) {
      const ac = actx(); if (!ac) return; const o = ac.createOscillator(), g = ac.createGain(), lfo = ac.createOscillator(), lg = ac.createGain();
      o.type = type || 'sine'; o.frequency.value = freq; lfo.frequency.value = 5.5; lg.gain.value = freq * .012; lfo.connect(lg).connect(o.frequency);
      g.gain.setValueAtTime(0, ac.currentTime); g.gain.linearRampToValueAtTime(vol || .12, ac.currentTime + .08); g.gain.linearRampToValueAtTime(0, ac.currentTime + dur);
      o.connect(g).connect(ac.destination); o.start(); lfo.start(); o.stop(ac.currentTime + dur + .05); lfo.stop(ac.currentTime + dur + .05);
    }
    const noteFor = pitch => Math.round(ctx.clamp((pitch + .8) / 1.6, 0, .999) * SCALE.length - .5);   // looking up hums higher
    ctx.hum = function () {
      const idx = Math.max(0, Math.min(SCALE.length - 1, noteFor(ctx.player.pitch))); const freq = 196 * Math.pow(2, SCALE[idx] / 12);
      tone(freq, .7, .14, 'sine'); tone(freq * 2, .5, .03, 'triangle');
      const near = Math.hypot(ctx.player.x - silver.position.x, ctx.player.z - silver.position.z) < 2.6;
      ctx.toast(near ? '♪ you hum a note…' : '♪ you hum a little tune to yourself.');
      if (!near) { S.notes = []; return; }
      if (S.playing) return;
      S.notes.push(idx); if (S.notes.length > 8) S.notes.shift();
      clearTimeout(S.noteTimer);
      S.noteTimer = setTimeout(() => { if (S.notes.length >= 3) playBack(); else S.notes = []; }, 1700);
    };
    function playBack() {
      S.playing = true; const notes = S.notes.slice(); S.notes = [];
      notes.forEach((n, i) => setTimeout(() => {
        tone(392 * Math.pow(2, SCALE[n] / 12), .8, .1, 'triangle'); tone(784 * Math.pow(2, SCALE[n] / 12), .6, .03, 'sine');
        ctx.burst(new T.Vector3(silver.position.x, silver.position.y + .8, silver.position.z), NOTE_COLORS[n], 16);
        if (i === notes.length - 1) setTimeout(() => { S.playing = false; ctx.secret('silver-song', 'the silver pot sang your tune back in coloured steam.'); }, 900);
      }, 500 + i * 650));
    }
    const nav = document.getElementById('nav'); const hb = document.createElement('button'); hb.className = 'btn'; hb.textContent = '♪ Hum'; hb.onclick = e => { e.stopPropagation(); ctx.hum(); }; nav.insertBefore(hb, nav.firstChild);
    ctx.ix.length;   // (the hum button is intentionally unlabelled: it is a gentle mystery, not a quest marker)
    hb.title = 'Hum (H)';
  },

  onKey(k, down, ctx) { if (down && k === 'h') ctx.hum(); },

  onMood(id, ctx) {
    const S = ctx.state; S.brew = id === 'brewing' ? 1 : 0;
    ctx.skyM.color.set(id === 'brewing' ? '#080c16' : '#2c2236');
    ctx.spot.intensity = id === 'brewing' ? 1.0 : 1.3;
    ctx.hemi.color.set(id === 'brewing' ? '#9fb2d4' : '#d8b8a0');
    ctx.renderer.toneMappingExposure = id === 'brewing' ? 1.05 : 1.15;
    ctx.toast(id === 'brewing' ? 'Fires up. Everything bubbles.' : 'Cooling off: the embers sink low and the steam thins.');
  },

  update(dt, t, ctx) {
    const S = ctx.state; if (!S) return;
    const goal = S.brew ? 1 : .22; S.heat += (goal - S.heat) * Math.min(1, dt * 1.2);
    ctx.furnaceLight.intensity = (.5 + S.heat * 2.4) * (1 + Math.sin(t * 13) * .05 + Math.sin(t * 7.3) * .06);
    ctx.ember.material.color.setRGB(.45 + S.heat * .55, .12 + S.heat * .25, .05);
    ctx.flame.userData.base.set(.1, .45, .15); ctx.flame.update(t, S.heat); ctx.flame.material.opacity = .55 * S.heat;
    S.stir = Math.max(0, S.stir - dt); S.puff = Math.max(0, (S.puff || 0) - dt);
    [ctx.old, ctx.iron, ctx.silver].forEach((p, i) => {
      const u = p.userData; if (u.baseY == null) u.baseY = u.liq.position.y;
      const onFire = !(p === ctx.silver && ctx.hoistK() > .6);
      const power = (onFire ? S.heat : Math.max(.12, 1 - ctx.hoistK() * .9) * .3) * (p === ctx.old ? 1 : .8);
      u.bub.update(t * 1.4 + i, power); u.steam.update(t, power * (S.stir > 0 && p === ctx.old ? 2 : 1) * (S.puff > 0 && p === ctx.iron ? 3 : 1));
      u.liq.material.color.copy(u.liqBase).multiplyScalar(.7 + power * .5 + (S.stir > 0 && p === ctx.old ? .3 : 0));
      u.liq.position.y = u.baseY + Math.sin(t * 3 + i) * .006 * power;
      u.spoon.rotation.y += dt * (S.stir > 0 && p === ctx.old ? 5 : .3 * power);
    });
    ctx.rainTick(dt);
    { const b = ctx.bucket.userData, k = (t * .9) % 1; b.drop.position.set(0, 1.35 - k * k * 1.15, 0); b.drop.visible = k < .98; const r = (t * .9 + .02) % 1; b.ring.scale.setScalar(.4 + r * 3); b.ring.material.opacity = .6 * (1 - r) * (k > .9 || k < .3 ? 1 : 0); }
    if (S.resetAt && ctx.time > S.resetAt) { S.resetAt = 0; const u0 = ctx.old.userData; S.liqFrom = u0.liqBase.clone(); const g0 = new T.Color('#5ed36a').convertSRGBToLinear().multiplyScalar(.75); ctx.anim(3, k => u0.liqBase.copy(S.liqFrom).lerp(g0, ctx.ease(k))); }
    if (S.sitting && S.settled && Math.hypot(ctx.player.x - seatPosX, ctx.player.z - seatPosZ) > .6) ctx.standUp();
    ctx.lamps.forEach(l => { l.li.intensity = l.base * (1 + Math.sin(t * 9 + l.ph) * .04 + Math.sin(t * 5.1 + l.ph) * .05); });
    // alembic
    const a = ctx.al.userData; if (S.alembic) { a.bub.update(t, 1); a.drip.update(t, 1); a.drip.visible = a.bub.visible = true; a.liq.scale.y = 1 + Math.sin(t * 4) * .02; a.recv.scale.y = Math.min(6, a.recv.scale.y + dt * .6); a.flame.scale.y = 1.8 + Math.sin(t * 20) * .3; } else { a.drip.visible = a.bub.visible = false; }
    // coloured steam sprites
    for (let i = ctx.sprites.length - 1; i >= 0; i--) { const s = ctx.sprites[i], u = s.userData; u.life += dt; s.position.addScaledVector(u.v, dt); u.v.multiplyScalar(1 - dt * .4); const k = u.life / u.max; s.scale.setScalar(.35 + k * 1.1); s.material.opacity = .8 * (1 - k); if (k >= 1) { ctx.scene.remove(s); s.material.dispose(); ctx.sprites.splice(i, 1); } }
    // the nearest drawer-wall / window distance feeds the rain at the slits
    let best = 9; [160, 200, 245, 300].forEach(an => { const [x, z] = ctx.polar(an, 4); best = Math.min(best, Math.hypot(ctx.player.x - x, ctx.player.z - z)); });
    ctx.amb && ctx.amb.setWindowDistance && ctx.amb.setWindowDistance(best);
  }
});
})();
