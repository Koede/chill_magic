/* The Greenhouse interior (design bible 5.15): raised herb beds you can water and gather from, the brass misting system,
 * an iron bench to sit on and watch the rain, Tobiah's clutter, rain running down the glass, and a forest, garden and sea
 * outside the dome. Loaded before greenhouse.js, which calls GreenhouseInterior(ctx, parts) at the end of its build and
 * ctx.interior.update(...) every frame. Angles are blueprint compass degrees (0 north, 90 east); K.polar turns them into x, z. */
(function () {
const T = THREE, K = window.Kit, D2R = Math.PI / 180;

window.GreenhouseInterior = function (ctx, h) {
  const { scene, mat, flat, polar, lerp } = ctx, S = ctx.state;
  const { ironM, brassM, oakM, darkM, clayM, R, DWARF, EAVE, sr, cy, th, leafMesh, pot } = h;
  const rnd = ctx.rng(11), P = ctx.player, cam = ctx.camera;
  const dbl = (name, o) => mat(name, Object.assign({ side: T.DoubleSide }, o));
  const frameM = dbl('oak', { repeat: [1, 1], rough: .8, color: '#b89a74' });
  scene.add(cam);   // so the watering can and the stand-up target can ride on the camera

  /* ---------- the satchel ---------- */
  const bag = { moonmint: 0, sunsage: 0, thornthyme: 0, snapdragon: 0 };
  const bagTotal = () => bag.moonmint + bag.sunsage + bag.thornthyme + bag.snapdragon;
  const NAME = { moonmint: 'moonmint', sunsage: 'sunsage', thornthyme: 'thornthyme', snapdragon: 'snapdragon petals' };

  /* ---------- herbs ---------- */
  const DEF = {
    moonmint: { leaf: '#5f9a9a', flower: '#cdeeff', glow: '#7ac8ff', n: 8 },
    sunsage: { leaf: '#8a9a4c', flower: '#ffd35a', glow: '#ffb020', n: 7 },
    thornthyme: { leaf: '#3f6446', flower: '#b070d8', glow: '#8a40c0', n: 9 },
    snapdragon: { leaf: '#3a6a3a', flower: '#e8506a', glow: '#c02040', n: 5 }
  };
  function herb(kind) {
    const d = DEF[kind], g = new T.Group(), fl = new T.Group(); g.userData.flowers = fl;
    for (let i = 0; i < d.n; i++) {
      const a = i / d.n * Math.PI * 2 + rnd() * .5, pv = new T.Group(), l = leafMesh(kind === 'snapdragon' ? .09 : .2 + rnd() * .1, kind === 'thornthyme' ? .025 : .07, d.leaf);
      l.position.z = kind === 'snapdragon' ? .03 : .1; l.rotation.x = kind === 'snapdragon' ? -1.35 : -(.5 + rnd() * .5); pv.add(l); pv.rotation.y = a; pv.position.y = .02; g.add(pv);
    }
    const fm = flat(d.flower, { rough: .5, emissive: d.glow, ei: .22 });
    const nf = kind === 'snapdragon' ? 4 : 3;
    for (let i = 0; i < nf; i++) {
      const st = new T.Mesh(new T.CylinderGeometry(.006, .008, .3 + rnd() * .12, 4), flat(d.leaf)), a = i * 2.1 + rnd();
      st.position.set(Math.cos(a) * .05, .17, Math.sin(a) * .05); fl.add(st);
      const f = kind === 'snapdragon' ? new T.Mesh(new T.ConeGeometry(.035, .1, 6), fm) : new T.Mesh(new T.SphereGeometry(kind === 'thornthyme' ? .028 : .04, 8, 6), fm);
      f.position.set(st.position.x, .34 + rnd() * .08, st.position.z); if (kind === 'snapdragon') f.rotation.z = Math.PI; fl.add(f);
    }
    g.add(fl); return g;
  }

  /* ---------- raised beds: curved frames following the dome wall ---------- */
  function sector(a0, a1, r0, r1, hh, m) {
    const sh = new T.Shape(), N = 14, p = (a, r) => [Math.sin(a * D2R) * r, Math.cos(a * D2R) * r];
    sh.moveTo(...p(a0, r1)); for (let i = 1; i <= N; i++) sh.lineTo(...p(lerp(a0, a1, i / N), r1)); for (let i = N; i >= 0; i--) sh.lineTo(...p(lerp(a0, a1, i / N), r0));
    const g = new T.ExtrudeGeometry(sh, { depth: hh, bevelEnabled: false }); g.rotateX(-Math.PI / 2);
    const me = new T.Mesh(g, m); me.castShadow = me.receiveShadow = true; return me;
  }
  const beds = [];
  [
    { kind: 'moonmint', a0: 232, a1: 258, name: 'moonmint bed', sign: 'MOONMINT\nHums when happy' },
    { kind: 'sunsage', a0: 296, a1: 322, name: 'sunsage bed', sign: 'SUNSAGE\nDo not sniff before noon' },
    { kind: 'thornthyme', a0: 72, a1: 108, name: 'thornthyme bed', sign: 'THORNTHYME\nGloves. Not optional.' },
    { kind: 'snapdragon', a0: 156, a1: 188, name: 'snapdragon bed', sign: 'SNAPDRAGONS\nThey bite. Gloves.' }
  ].forEach((def, bi) => {
    const g = new T.Group(), soilM = flat('#5a4128', { rough: 1 });
    g.add(sector(def.a0 + .6, def.a1 - .6, 3.45, 4.35, .45, frameM));
    const soil = sector(def.a0 + 1.6, def.a1 - 1.6, 3.52, 4.28, .03, soilM); soil.position.y = .43; soil.castShadow = false; g.add(soil);
    const plots = [], n = 5, am = (def.a0 + def.a1) / 2;
    for (let i = 0; i < n; i++) {
      const a = lerp(def.a0 + 4, def.a1 - 4, (i + .5) / n), [x, z] = polar(a, 3.9 + (i % 2 ? .12 : -.12)), pl = herb(def.kind); pl.position.set(x, .46, z); pl.rotation.y = rnd() * 6; g.add(pl); plots.push(pl);
      if (i % 2 === 0) ctx.collide(x, z, .42);
    }
    const [sx, sz] = polar(am, 3.38), sg = K.sign(def.sign, { w: .4, px: 256, py: 128, font: 'bold 25px Georgia', lh: 32 }); sg.position.set(sx, .62, sz); sg.rotation.set(-.35, -am * D2R, 0); g.add(sg);
    scene.add(g);
    const b = { def, g, soil, soilM, plots, wet: bi === 0 ? .3 : 0, ripe: [], am };
    for (let i = 0; i < n; i++) b.ripe.push(i < 3 ? .9 : .3 + rnd() * .3);
    beds.push(b);
    ctx.interact(g, { range: 3.6, label: () => label(b), fn: c => use(b) });
  });
  const holding = { can: false }, bedDry = b => b.wet < .55;
  function label(b) {
    const nm = b.def.name;
    if (holding.can) return b.wet > .8 ? `The ${nm} is already soaked` : `Water the ${nm}`;
    const ripe = b.ripe.filter(r => r > .7).length;
    return ripe ? `Gather ${NAME[b.def.kind]} from the ${nm}` : `The ${nm}: nothing ripe yet (it wants water)`;
  }
  function use(b) {
    if (holding.can) return water(b);
    const idx = b.ripe.map((r, i) => r > .7 ? i : -1).filter(i => i >= 0);
    if (!idx.length) { ctx.toast(bedDry(b) ? 'The soil is pale and thirsty. A watering can would help.' : 'Still growing. Give it a minute and some patience.'); return; }
    if (b.def.kind === 'snapdragon' && !S.gloves) { b.nipped = (b.nipped || 0) + 1; ctx.toast(['A snapdragon snaps at your fingers and misses by a whisker. Gloves, perhaps.', 'Nip! A tiny set of petal teeth, a tiny huffy noise. Tobiah’s sign did say gloves.'][b.nipped % 2]); ctx.sfx('foley/cloth_blanket_', { variants: 2, volume: .25, rate: 2 }); return; }
    const take = Math.min(idx.length, 2 + (rnd() * 2 | 0)), k = b.def.kind;
    idx.slice(0, take).forEach(i => { b.ripe[i] = .12; }); bag[k] += take; ctx.sfx('paper/paper_handle', { volume: .5, rate: 1.4 });
    ctx.toast(`You gather ${take} ${take === 1 ? 'sprig' : 'sprigs'} of ${NAME[k]}. ${bagTotal()} in the satchel. ` + ({ moonmint: 'It smells like cold air and peppermint.', sunsage: 'Your fingers smell of summer afternoons.', thornthyme: 'It scratches politely through the gloves.', snapdragon: 'It grumbles in your fist, then goes quiet.' })[k]);
    if (bagTotal() >= 12) ctx.secret('green-thumb', 'twelve herbs gathered. Tobiah will notice the empty beds and pretend not to.');
  }

  /* ---------- the watering can, held in view when picked up ---------- */
  function canMesh() {
    const g = new T.Group(), cm = mat('copper_hammered', { repeat: [.5, .5], metal: .9 });
    const body = new T.Mesh(new T.CylinderGeometry(.1, .11, .2, 14), cm); body.position.y = .1; g.add(body);
    const spout = new T.Mesh(new T.CylinderGeometry(.014, .02, .3, 6), cm); spout.position.set(.19, .17, 0); spout.rotation.z = -1.0; g.add(spout);
    const rose = new T.Mesh(new T.ConeGeometry(.04, .05, 8), cm); rose.position.set(.33, .29, 0); rose.rotation.z = -1.57; g.add(rose);
    const hd = new T.Mesh(new T.TorusGeometry(.085, .01, 5, 14, Math.PI), cm); hd.position.set(-.11, .15, 0); hd.rotation.z = Math.PI / 2 + .5; g.add(hd);
    const lip = new T.Mesh(new T.CylinderGeometry(.075, .075, .02, 12), flat('#101a1c', { rough: .3 })); lip.position.y = .205; g.add(lip); return g;
  }
  const canRest = canMesh(); { const [x, z] = polar(289, 3.5); canRest.position.set(x, 0, z); canRest.rotation.y = 1.1; scene.add(canRest); }
  const canHeld = canMesh(); canHeld.position.set(.3, -.3, -.55); canHeld.rotation.set(.08, -.6, 0); canHeld.scale.setScalar(.9); canHeld.visible = false; cam.add(canHeld);
  ctx.interact(canRest, { range: 3.2, label: () => holding.can ? 'Put the watering can back' : 'Pick up the watering can', fn: c => toggleCan() });
  function toggleCan() {
    if (S.seated) return; holding.can = !holding.can; canHeld.visible = holding.can; canRest.visible = !holding.can; ctx.sfx('foley/drawer_open', { volume: .3, rate: 1.8 });
    ctx.toast(holding.can ? 'Copper, heavy with water, the rose a little green. Aim it at a bed.' : 'You set the can down, spout to the wall, as Tobiah likes it.');
  }
  const drops = new T.Points(new T.BufferGeometry(), new T.PointsMaterial({ map: ctx.softDot, color: '#bfe4ff', size: .06, transparent: true, opacity: .8, depthWrite: false })); drops.frustumCulled = false;
  const DN = 48, dpos = new Float32Array(DN * 3); drops.geometry.setAttribute('position', new T.BufferAttribute(dpos, 3)); drops.visible = false; scene.add(drops);
  let pour = 0, pourBed = null;
  function water(b) {
    if (pour > 0) return; if (b.wet > .8) { ctx.toast('It is already soaked. The soil is the colour of strong tea.'); return; }
    pour = 1; pourBed = b; ctx.sfx('tea/tea_pour', { volume: .55, rate: 1.1 });
    ctx.anim(2.0, k => { pour = 1 - k; canHeld.rotation.z = -Math.sin(Math.min(1, k * 4) * 1.2) * .7 * (k < .85 ? 1 : (1 - k) / .15); }, () => {
      b.wet = 1; pour = 0; canHeld.rotation.z = 0; ctx.toast(`You water the ${b.def.name}. The soil darkens and the leaves lift, grateful.`);
    });
  }
  const tmpV = new T.Vector3();
  function stepDrops(t) {
    drops.visible = pour > 0; if (!pour) return;
    canHeld.updateWorldMatrix(true, false); tmpV.set(.36, .3, 0); canHeld.localToWorld(tmpV);
    const [bx, bz] = polar(pourBed.am, 3.9);
    for (let i = 0; i < DN; i++) { const u = ((t * 1.7 + i / DN) % 1); dpos[i * 3] = lerp(tmpV.x, bx, u * .85) + Math.sin(i * 7) * .02; dpos[i * 3 + 1] = lerp(tmpV.y, .55, u * u); dpos[i * 3 + 2] = lerp(tmpV.z, bz, u * .85) + Math.cos(i * 5) * .02; }
    drops.geometry.attributes.position.needsUpdate = true;
  }

  /* ---------- the brass misting system ---------- */
  const mistRing = new T.Mesh(new T.TorusGeometry(R - .16, .022, 6, 80), brassM); mistRing.rotation.x = Math.PI / 2; mistRing.position.y = 3.15; scene.add(mistRing);
  const NOZ = 12, nozzles = []; for (let i = 0; i < NOZ; i++) { const a = i * 30 + 15, [x, z] = polar(a, R - .16), n = new T.Mesh(new T.ConeGeometry(.03, .09, 8), brassM); n.position.set(x, 3.09, z); n.rotation.x = Math.PI; scene.add(n); nozzles.push([x, z]); }
  const MA = 152, [vx, vz] = polar(MA, R - .09);
  const feed = new T.Mesh(new T.CylinderGeometry(.025, .025, 2.3, 6), brassM); feed.position.set(vx * .985, 2.05, vz * .985); scene.add(feed);
  const valve = new T.Group(); {
    const body = new T.Mesh(new T.CylinderGeometry(.045, .045, .22, 10), brassM); body.rotation.x = Math.PI / 2; valve.add(body);
    const wheel = new T.Mesh(new T.TorusGeometry(.1, .012, 6, 18), brassM); wheel.position.z = .12; valve.add(wheel); valve.userData.wheel = wheel;
    for (let i = 0; i < 3; i++) { const sp = new T.Mesh(new T.BoxGeometry(.2, .012, .012), brassM); sp.position.z = .12; sp.rotation.z = i * Math.PI / 3; wheel.add(sp); sp.position.set(0, 0, 0); }
    const plate = K.sign('MISTER\nTurn slowly.', { w: .3, px: 256, py: 128, font: 'bold 28px Georgia', lh: 34 }); plate.position.set(0, -.22, .02); valve.add(plate);
    valve.position.set(vx, 1.0, vz); valve.rotation.y = -MA * D2R; scene.add(valve);
  }
  const MP = 150, mpos = new Float32Array(MP * 3), mist = new T.Points(new T.BufferGeometry(), new T.PointsMaterial({ map: ctx.softDot, color: '#dff2f0', size: .2, transparent: true, opacity: 0, depthWrite: false, sizeAttenuation: true })); mist.frustumCulled = false;
  mist.geometry.setAttribute('position', new T.BufferAttribute(mpos, 3)); scene.add(mist);
  let mistT = 0;
  ctx.interact(valve, { range: 3.6, label: () => mistT > 0 ? 'The mister is running' : 'Turn the brass mister on', fn: c => {
    if (mistT > 0) { c.toast('The brass pipes hiss. Give it a moment; it was Tobiah’s grandmother’s idea of patience.'); return; }
    mistT = 11; beds.forEach(b => { b.wet = Math.min(1, b.wet + .7); }); c.sfx('foley/rocking_chair_creak_', { variants: 3, volume: .35, rate: 1.5 }); setTimeout(() => c.sfx('tea/tea_pour', { volume: .35, rate: 2.2 }), 500);
    c.anim(1.0, k => { valve.userData.wheel.rotation.z = k * 5; });
    c.toast('The ring of brass nozzles coughs, then breathes out a fine mist. Every bed drinks it in.'); ctx.secret('mister', 'the brass misting system, older than the dome it hangs from.');
  } });

  /* ---------- the iron bench by the glass, for watching the rain ---------- */
  const SA = 272, seat = new T.Group(); {
    const cush = mat('moss_velvet', { repeat: [.5, .5], color: '#9aae8a', rough: 1 });
    for (let i = 0; i < 6; i++) { const s = new T.Mesh(new T.BoxGeometry(1.45, .035, .068), oakM); s.position.set(0, .45, -.22 + i * .088); s.castShadow = true; seat.add(s); }
    for (let i = 0; i < 4; i++) { const s = new T.Mesh(new T.BoxGeometry(1.45, .08, .03), oakM); s.position.set(0, .68 + i * .1, .24); s.rotation.x = -.15; seat.add(s); }
    [-.68, .68].forEach(x => {
      const leg = new T.Mesh(new T.BoxGeometry(.035, .45, .5), ironM); leg.position.set(x, .225, 0); seat.add(leg);
      const arm = new T.Mesh(new T.TorusGeometry(.19, .018, 6, 14, Math.PI * 1.1), ironM); arm.position.set(x, .62, -.07); arm.rotation.y = Math.PI / 2; arm.rotation.z = -.2; seat.add(arm);
      const back = new T.Mesh(new T.BoxGeometry(.035, .5, .035), ironM); back.position.set(x, .72, .25); seat.add(back);
    });
    const cu = new T.Mesh(new T.BoxGeometry(.6, .1, .4), cush); cu.position.set(.3, .52, -.04); cu.rotation.y = .08; seat.add(cu);
    const [x, z] = polar(SA, 4.05); seat.position.set(x, 0, z); seat.rotation.y = -SA * D2R; scene.add(seat); ctx.collide(x, z, .4);
  }
  const standTarget = new T.Mesh(new T.SphereGeometry(.28, 6, 4), new T.MeshBasicMaterial({ visible: false })); standTarget.position.set(0, 0, -.7); cam.add(standTarget);
  const standRec = ctx.interact(standTarget, { range: 3, label: 'Stand up', fn: () => stand() }); standRec.off = true;
  function sit() {
    if (S.seated) return; holding.can && toggleCan(); const [tx, tz] = polar(SA, 4.0), fx = P.x, fz = P.z; S.seated = true; standRec.off = false;
    P.lock = { eye: 1.02, look: true }; ctx.sfx('foley/cloth_pillow_', { variants: 2, volume: .6 });
    ctx.anim(.9, k => { P.x = lerp(fx, tx, k); P.z = lerp(fz, tz, k); P.yaw += ((-SA * D2R) - P.yaw) * .12; P.pitch += (.14 - P.pitch) * .1; });
    ctx.toast('Cool iron, warm slats, and the whole glass dome ringing softly with weather. Move, or look at “Stand up”, to get up.');
  }
  function stand() {
    if (!S.seated) return; S.seated = false; standRec.off = true; P.lock = null; const [x, z] = polar(SA, 3.25); P.x = x; P.z = z; ctx.sfx('foley/cloth_pillow_', { variants: 2, volume: .35 });
  }
  ctx.interact(seat, { range: 3.4, label: () => 'Sit on the iron bench and watch the weather', fn: () => sit() });

  /* ---------- Tobiah's clutter on a little side table ---------- */
  const tbl = new T.Group(); {
    const top = new T.Mesh(new T.CylinderGeometry(.38, .38, .04, 18), oakM); top.position.y = .55; top.castShadow = true; tbl.add(top);
    for (let i = 0; i < 3; i++) { const l = new T.Mesh(new T.CylinderGeometry(.012, .012, .55, 5), ironM), a = i * 2.09; l.position.set(Math.cos(a) * .24, .275, Math.sin(a) * .24); l.rotation.set(Math.sin(a) * .06, 0, -Math.cos(a) * .06); tbl.add(l); }
    const hat = new T.Group(), straw = flat('#d8b86a', { rough: 1 }); const brim = new T.Mesh(new T.CylinderGeometry(.3, .3, .012, 20), straw), crown = new T.Mesh(new T.CylinderGeometry(.11, .14, .1, 14), straw), rib = new T.Mesh(new T.TorusGeometry(.13, .01, 5, 16), flat('#c85a5a')); crown.position.y = .05; rib.rotation.x = Math.PI / 2; rib.position.y = .025; hat.add(brim, crown, rib); hat.position.set(-.1, .59, .1); hat.rotation.set(.08, 0, -.12); tbl.add(hat);
    const pap = K.sign('Planting notes\n— T. Reed', { w: .22, px: 256, py: 340, font: 'italic 28px Georgia', lh: 36, bg: '#efe2c0' }); pap.rotation.x = -Math.PI / 2; pap.rotation.z = .3; pap.position.set(.15, .575, .08); tbl.add(pap); tbl.userData.notes = pap;
    tbl.userData.flames = [];
    [[.2, -.2], [.05, -.27]].forEach(([x, z], i) => { const j = new T.Mesh(new T.CylinderGeometry(.04, .04, .08, 10), K.glassMat('#e8f0e0', .35)); j.position.set(x, .6, z); tbl.add(j); const wax = new T.Mesh(new T.CylinderGeometry(.02, .02, .04, 8), flat('#f0e6c8')); wax.position.set(x, .59, z); tbl.add(wax);
      const f = new T.Mesh(new T.SphereGeometry(.014, 6, 5), new T.MeshBasicMaterial({ color: '#ffcf70' })); f.scale.y = 1.6; f.position.set(x, .64, z); tbl.add(f); tbl.userData.flames.push(f); });
    const [x, z] = polar(287, 4.1); tbl.position.set(x, 0, z); scene.add(tbl); ctx.collide(x, z, .34);
  }
  ctx.interact(tbl, { range: 3.2, label: 'Read Tobiah’s planting notes', fn: c => {
    c.sfx('paper/paper_handle', { volume: .5 });
    c.read('Planting notes', `<p><i>Tobiah’s hand, half-finished; a candle stub has dripped on the corner.</i></p><ul><li><b>Moonmint</b>: water at dusk, never at noon. Hums if pleased.</li><li><b>Sunsage</b>: loves the south glass. Gather before it sulks.</li><li><b>Thornthyme</b>: gloves. I mean it this time.</li><li><b>Snapdragons</b>: bite. Only gloves. Only ever gloves.</li><li>The brass mister: one slow turn, then leave it alone.</li><li>Rain days: sit on the bench. The plants like company.</li></ul><p>Satchel: moonmint ${bag.moonmint}, sunsage ${bag.sunsage}, thornthyme ${bag.thornthyme}, snapdragon petals ${bag.snapdragon}.</p><p><small>Elenwë’s sunhat is on the table. “Borrowed.” It has been borrowed since spring.</small></p>`);
  } });
  // a small dragonhide-glove warning on the bench end, and a stack of pots near the thornthyme
  { const stack = new T.Group(); [0, 1, 2].forEach(i => { const p = pot(.13 - i * .01, .14, clayM); p.position.y = i * .12; stack.add(p); }); const [x, z] = polar(60, 4.25); stack.position.set(x, 0, z); scene.add(stack); ctx.collide(x, z, .2); }
  { const sack = new T.Mesh(new T.SphereGeometry(.28, 12, 8), flat('#8a7650', { rough: 1 })); sack.scale.set(1, 1.15, .8); const [x, z] = polar(196, 4.2); sack.position.set(x, .3, z); sack.rotation.y = .6; scene.add(sack); ctx.collide(x, z, .28); }

  /* ---------- rain on the glass: drops that slide down the dome and the walls ---------- */
  function dropTex(seed, rep) {
    const c = document.createElement('canvas'); c.width = c.height = 256; const g = c.getContext('2d'); let s = seed; const r = () => (s = s * 16807 % 2147483647) / 2147483647;
    for (let i = 0; i < 80; i++) { const x = r() * 256, y = r() * 256, rr = 1.5 + r() * 3.5, gr = g.createRadialGradient(x - rr * .3, y - rr * .3, 0, x, y, rr); gr.addColorStop(0, 'rgba(255,255,255,.95)'); gr.addColorStop(1, 'rgba(180,205,230,.2)'); g.fillStyle = gr; g.beginPath(); g.ellipse(x, y, rr, rr * 1.25, 0, 0, 7); g.fill(); }
    g.strokeStyle = 'rgba(210,228,245,.5)'; g.lineWidth = 1.6; for (let i = 0; i < 16; i++) { const x = r() * 256, y = r() * 256, l = 30 + r() * 90; g.beginPath(); g.moveTo(x, y); g.bezierCurveTo(x + 4, y + l * .3, x - 3, y + l * .6, x + 2, y + l); g.stroke(); }
    const t = new T.CanvasTexture(c); t.wrapS = t.wrapT = T.RepeatWrapping; t.repeat.set(rep[0], rep[1]); return t;
  }
  const dropMats = [];
  function dropLayer(geo, seed, rep, pos) {
    const tx = dropTex(seed, rep), m = new T.MeshBasicMaterial({ map: tx, transparent: true, opacity: 0, depthWrite: false, blending: T.AdditiveBlending, side: T.BackSide, fog: false }), me = new T.Mesh(geo, m); if (pos) me.position.copy(pos); me.renderOrder = 3; scene.add(me); dropMats.push({ tx, m, sp: .03 + seed % 3 * .012 }); return me;
  }
  dropLayer(new T.SphereGeometry(sr - .05, 48, 14, 0, Math.PI * 2, 0, th), 7, [5, 3], new T.Vector3(0, cy, 0));
  dropLayer(new T.SphereGeometry(sr - .1, 40, 12, 0, Math.PI * 2, 0, th), 113, [4, 2], new T.Vector3(0, cy, 0));
  dropLayer(new T.CylinderGeometry(R - .02, R - .02, EAVE - DWARF, 48, 1, true), 29, [7, 1.2], new T.Vector3(0, (DWARF + EAVE) / 2, 0));

  /* ---------- outside: the garden slope, the forest wall and the sea, far below the dome ---------- */
  const outside = new T.Group(); scene.add(outside);
  const sea = new T.Mesh(new T.CircleGeometry(115, 40), new T.MeshBasicMaterial({ color: '#4d7480', fog: false })); sea.rotation.x = -Math.PI / 2; sea.position.y = -34; outside.add(sea);
  const land = new T.Mesh(new T.CircleGeometry(58, 40), new T.MeshBasicMaterial({ color: '#34523a', fog: false })); land.rotation.x = -Math.PI / 2; land.position.set(-14, -30, -12); outside.add(land);
  const tc = document.createElement('canvas'); tc.width = 1024; tc.height = 128; { const g = tc.getContext('2d'); g.clearRect(0, 0, 1024, 128); g.fillStyle = '#fff'; let s = 7; const r = () => (s = s * 16807 % 2147483647) / 2147483647; for (let x = 0; x < 1024; x += 3) { const hh = 40 + r() * 55 + Math.sin(x * .02) * 12; g.beginPath(); g.moveTo(x - 9, 128); g.lineTo(x, 128 - hh); g.lineTo(x + 9, 128); g.fill(); } }
  const treeTex = new T.CanvasTexture(tc); treeTex.wrapS = T.RepeatWrapping; treeTex.repeat.set(2, 1);
  const trees = new T.Mesh(new T.CylinderGeometry(70, 70, 16, 64, 1, true), new T.MeshBasicMaterial({ map: treeTex, color: '#2c4a30', transparent: true, alphaTest: .3, side: T.BackSide, fog: false })); trees.position.y = -22; outside.add(trees);
  const outsideBase = [new T.Color('#4d7480'), new T.Color('#34523a'), new T.Color('#2c4a30')];

  /* ---------- per-frame ---------- */
  const _c = new T.Color(); let wetK = 0;
  return {
    stand, sit, bag, beds,
    update(dt, t, st, wet) {
      // rain and mist drops on the glass
      wetK += ((wet ? 1 : 0) - wetK) * Math.min(1, dt * 1.2);
      dropMats.forEach((d, i) => { d.m.opacity = wetK * (i === 2 ? .3 : .38) * (.55 + .45 * st); d.tx.offset.y -= dt * d.sp * (1 + st); d.tx.offset.x = Math.sin(t * .1 + i) * .02; });
      // the world outside takes the colour of the sky
      const sk = ctx.skyColor, lum = (sk.r + sk.g + sk.b) / 3, k = .3 + .85 * Math.min(1, lum);
      [sea.material, land.material, trees.material].forEach((m, i) => { m.color.copy(outsideBase[i]).multiplyScalar(k); });
      // beds: soil drinks, plants grow, herbs sway
      beds.forEach((b, bi) => {
        b.wet = Math.max(0, b.wet - dt / 170); const f = flatWet(b.wet); b.soilM.color.copy(f);
        b.plots.forEach((pl, i) => {
          b.ripe[i] = Math.min(1, b.ripe[i] + dt * .016 * (.15 + b.wet)); const r = b.ripe[i];
          pl.scale.setScalar(.45 + .65 * r); pl.userData.flowers.visible = r > .62;
          pl.rotation.z = Math.sin(t * 1.3 + i + bi) * .02 * (1 + wetK * .6);
        });
      });
      // the mister
      if (mistT > 0) mistT = Math.max(0, mistT - dt);
      const mk = Math.min(1, mistT / 1.5, (11 - mistT) / .8 + .0); mist.visible = mistT > 0; mist.material.opacity = .5 * Math.max(0, mk);
      if (mist.visible) for (let i = 0; i < MP; i++) {
        const nz = nozzles[i % NOZ], ph = (t * .55 + i * .6180339) % 1, a = Math.atan2(nz[1], nz[0]), rr = Math.hypot(nz[0], nz[1]) - ph * 1.2 * (.5 + (i * 7 % 10) / 10);
        mpos[i * 3] = Math.cos(a) * rr + Math.sin(i * 3.7) * .12 * ph; mpos[i * 3 + 1] = 3.05 - ph * ph * 2.6 + (i * 5 % 7) * .01; mpos[i * 3 + 2] = Math.sin(a) * rr + Math.cos(i * 2.9) * .12 * ph;
      } mist.geometry.attributes.position.needsUpdate = true;
      stepDrops(t);
      tbl.userData.flames.forEach((f, i) => { f.scale.set(1 + Math.sin(t * 9 + i * 2) * .1, 1.6 + Math.sin(t * 11 + i) * .25, 1); });
      // sitting: moving gets you up
      if (S.seated) { const k = ctx.keys; if (k.w || k.a || k.s || k.d || k.arrowup || k.arrowdown) stand(); }
    }
  };
  function flatWet(w) { _c.set('#6a4c2e').lerp(new T.Color('#241811'), Math.min(1, w)); return _c; }
};
})();
