/* The Greenhouse: top of the Glass Tower. A round 10 m iron-and-glass dome of rare and slightly dangerous plants.
 * Gerald is in the middle. A flower that only blooms in thunderstorms lights the way to a crawlway. */
(function () {
const K = window.Kit, T = THREE, D2R = K.D2R;
const R = 5, H = 6, EAVE = 3.4, DWARF = 1.05, THICK = .5;
const LEAF = ['#2f5a2c', '#3a6a34', '#244a2a', '#46702f', '#557a38', '#2a5a40'];

K.start({
  id: 'greenhouse', R,
  title: 'The Greenhouse', where: 'Glass Tower · top',
  intro: ['A humid dome of iron and glass, full of rare and slightly dangerous plants. The labels are written with humour. Gerald is in the middle. Don’t feed Gerald.'],
  spawn: { x: .6, z: -2.6, yaw: 168, pitch: -4 },
  nav: [{ href: '../potion-lab/', label: '↓ Potion Lab' }, { href: '../towers/', label: 'Towers' }],
  moods: [
    { id: 'day', label: 'Day', audio(a) { a.setWeather('off'); a.setTime('day'); a.setFire(0); } },
    { id: 'storm', label: 'Thunderstorm', audio(a) { a.setWeather('storm'); a.setTime('night'); a.setFire(0); } },
    { id: 'rain', label: 'Rain', audio(a) { a.setWeather('steady'); a.setTime('day'); a.setFire(0); } }
  ],
  onEscape(ctx) { ctx.interior && ctx.interior.stand(); },
  soundRoom: 'greenhouse',
  audio(a, ctx) { a.onLightning = s => ctx.flash(s); },
  env: ['#a9c6dc', '#c9c0a0', '#4a5a3a'],

  build(ctx) {
    const { scene, mat, flat, polar, lerp, rng } = ctx;
    const S = ctx.state = { gloves: false, ringDown: false, vents: false, ringK: 0, ventK: 0, bloom: 0, stormy: false, flash: 0, gerald: 0, geraldSnap: 0, nextBolt: 6, found: false };
    const ironM = flat('#23282b', { metal: .6, rough: .5 }), brassM = mat('brass_aged', { repeat: [1, 1], metal: .9, rough: .45 });
    const oakM = mat('oak', { repeat: [1, 1], rough: .75, color: '#d9c0a0' }), darkM = mat('dark_wood', { repeat: [1, 1], rough: .7 });
    const stoneM = mat('basalt_wall', { repeat: [1, 1], rough: .95 });
    const clayM = flat('#b5623a', { rough: .9 }), soilM = flat('#3a2a1e', { rough: 1 });
    const glassM = new T.MeshPhysicalMaterial({ color: '#cfe8e2', roughness: .06, metalness: 0, transparent: true, opacity: .14, depthWrite: false, side: T.DoubleSide, clearcoat: 1 });
    const rnd = rng(3);

    // ---------- floor with a hole for the spiral going down ----------
    { const shape = new T.Shape(); shape.absarc(0, 0, R + THICK, 0, Math.PI * 2, false); const hole = new T.Path(); hole.absarc(0, 3.95, .78, 0, Math.PI * 2, true); shape.holes.push(hole);
      const g = new T.ShapeGeometry(shape, 48); g.rotateX(-Math.PI / 2);
      // map uvs to metres so the tiles stay the right size
      const p = g.attributes.position, uv = g.attributes.uv; for (let i = 0; i < p.count; i++) uv.setXY(i, p.getX(i) / 2, p.getZ(i) / 2);
      const fl = new T.Mesh(g, mat('flagstone_floor', { repeat: [1, 1], rough: .8, color: '#bcc2b0' })); fl.receiveShadow = true; scene.add(fl);
      // the stairwell: a dark shaft
      const shaft = new T.Mesh(new T.CylinderGeometry(.78, .78, 3, 20, 1, true), flat('#2a2623', { side: T.BackSide })); shaft.position.set(0, -1.5, -3.95); scene.add(shaft);
      const lip = new T.Mesh(new T.TorusGeometry(.8, .045, 6, 24), brassM); lip.rotation.x = Math.PI / 2; lip.position.set(0, .03, -3.95); scene.add(lip);
    }
    // stair: curving down into the hole
    const spiral = new T.Group(); { spiral.position.set(0, 0, -3.95);
      for (let i = 0; i < 9; i++) { const a = i * .6 + 3.3; const s = new T.Mesh(new T.BoxGeometry(.56, .05, .24), oakM); s.position.set(Math.cos(a) * .42, -.2 - i * .16, Math.sin(a) * .42); s.rotation.y = -a; spiral.add(s); }
      const col = new T.Mesh(new T.CylinderGeometry(.09, .09, 2, 8), darkM); col.position.y = -.5; spiral.add(col);
      const rail = new T.Mesh(new T.TubeGeometry(new T.CatmullRomCurve3(Array.from({ length: 12 }, (_, i) => { const a = i * .54 + 3.3; return new T.Vector3(Math.cos(a) * .7, .85 - i * .16 * 1.1, Math.sin(a) * .7); })), 40, .017, 6), brassM); spiral.add(rail);
      const post = new T.Mesh(new T.CylinderGeometry(.03, .03, .9, 6), brassM); post.position.set(.72, .45, -.1); spiral.add(post); const post2 = post.clone(); post2.position.set(-.72, .45, -.1); spiral.add(post2);
      scene.add(spiral); }
    ctx.interact(spiral, { label: 'Spiral stair down to the Potion Lab', range: 3.2, fn: c => c.go('../potion-lab/?from=greenhouse') });
    ctx.collide(0, -3.95, .72);

    // ---------- the dome: dwarf wall, glass wall with mullions, glass dome with iron ribs ----------
    scene.add(K.roundWall(R, DWARF, THICK, [{ a: 219, w: .8, sill: 0, head: 2.2 }, { a: 52, w: .85, sill: 0, head: .72 }], mat('basalt_wall', { repeat: [1, 1], rough: .95, color: '#c9c4b6' }), mat('castle_wall_slates', { rough: .95 }), .5));
    const wallGlass = new T.Mesh(K.curved(R + .04, 0, 359.9, DWARF, EAVE, { facing: 'in', step: 5 }), glassM); scene.add(wallGlass);
    const eaveRing = new T.Mesh(new T.TorusGeometry(R + .04, .06, 6, 80), ironM); eaveRing.rotation.x = Math.PI / 2; eaveRing.position.y = EAVE; scene.add(eaveRing);
    const transom = eaveRing.clone(); transom.position.y = DWARF + (EAVE - DWARF) * .55; transom.scale.set(1, 1, .5); scene.add(transom);
    const cap = new T.Mesh(new T.TorusGeometry(R + .06, .09, 8, 80), stoneM); cap.rotation.x = Math.PI / 2; cap.position.y = DWARF; scene.add(cap);
    for (let i = 0; i < 24; i++) { const a = i * 15, [x, z] = polar(a, R + .04); const m = new T.Mesh(new T.BoxGeometry(.05, EAVE - DWARF, .07), ironM); m.position.set(x, (DWARF + EAVE) / 2, z); m.rotation.y = -a * D2R; scene.add(m); }
    const sr = (R * R + (H - EAVE) ** 2) / (2 * (H - EAVE)), cy = H - sr, th = Math.asin(R / sr);
    const dp = (t, a) => new T.Vector3(Math.sin(a * D2R) * Math.sin(t) * sr, cy + Math.cos(t) * sr, -Math.cos(a * D2R) * Math.sin(t) * sr);
    function patch(t0, t1, a0, a1, nt, na, origin) {
      const pos = [], idx = []; for (let i = 0; i <= nt; i++) for (let j = 0; j <= na; j++) { const p = dp(lerp(t0, t1, i / nt), lerp(a0, a1, j / na)); if (origin) p.sub(origin); pos.push(p.x, p.y, p.z); }
      for (let i = 0; i < nt; i++) for (let j = 0; j < na; j++) { const a = i * (na + 1) + j, b = a + na + 1; idx.push(a, b, a + 1, b, b + 1, a + 1); }
      const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.setIndex(idx); g.computeVertexNormals(); return g;
    }
    const VT0 = th * .36, VT1 = th * .56, VW = 21, VENT = [315, 45];
    scene.add(new T.Mesh(patch(0, VT0, 0, 360, 4, 40), glassM)); scene.add(new T.Mesh(patch(VT1, th, 0, 360, 6, 40), glassM));
    // the band with two vent gaps
    { const cuts = [0, 360].concat(...VENT.map(v => [v - VW / 2, v + VW / 2])).sort((p, q) => p - q), segs = [];
      for (let i = 0; i < cuts.length; i += 2) { /* pairs of solid spans */ }
      const sorted = [-360 + 0, 0]; const spans = []; let prev = VENT[0] + VW / 2; // from first vent edge around to the next
      const edges = VENT.map(v => [v - VW / 2, v + VW / 2]).sort((p, q) => p[0] - q[0]);
      spans.push([0, edges[0][0]], [edges[0][1], edges[1][0]], [edges[1][1], 360]);
      spans.forEach(s => scene.add(new T.Mesh(patch(VT0, VT1, s[0], s[1], 4, 14), glassM))); }
    // iron ribs and rings
    for (let i = 0; i < 24; i++) { const a = i * 15; const rib = new T.Mesh(new T.TubeGeometry(new T.CatmullRomCurve3(Array.from({ length: 10 }, (_, j) => dp(th * j / 9, a))), 30, .028, 5), ironM); rib.castShadow = true; scene.add(rib); }
    [.28, .5, .75].forEach(f => { const t = th * f, rr = Math.sin(t) * sr; const r = new T.Mesh(new T.TorusGeometry(rr, .035, 5, 70), ironM); r.rotation.x = Math.PI / 2; r.position.y = cy + Math.cos(t) * sr; scene.add(r); });
    const finial = new T.Mesh(new T.ConeGeometry(.12, .5, 8), brassM); finial.position.y = H + .1; scene.add(finial);
    // outside: sky
    ctx.skyColor = new T.Color('#b4c8d2'); scene.background = ctx.skyColor;

    // vents: two glass panels that hinge open on their top edge
    const vents = VENT.map(a => {
      const hinge = dp(VT1, a); const pivot = new T.Group(); pivot.position.copy(hinge);
      const m = new T.Mesh(patch(VT0, VT1, a - VW / 2 + .6, a + VW / 2 - .6, 3, 6, hinge), glassM); pivot.add(m);
      const fr = new T.LineSegments(new T.EdgesGeometry(patch(VT0, VT1, a - VW / 2 + .6, a + VW / 2 - .6, 1, 1, hinge)), new T.LineBasicMaterial({ color: '#23282b' })); pivot.add(fr);
      // hinge axis is horizontal and tangent to the circle at azimuth a
      pivot.userData = { axis: new T.Vector3(Math.cos(a * D2R), 0, Math.sin(a * D2R)) }; scene.add(pivot); return pivot;
    });
    const setVents = k => vents.forEach(v => v.setRotationFromAxisAngle(v.userData.axis, -k * 1.05));
    // crank wheel on the wall for the vents (NW)
    const crank = new T.Group(); { const wheel = new T.Mesh(new T.TorusGeometry(.17, .02, 6, 20), brassM); crank.add(wheel); for (let i = 0; i < 4; i++) { const sp = new T.Mesh(new T.BoxGeometry(.34, .02, .02), brassM); sp.rotation.z = i * Math.PI / 4; crank.add(sp); }
      const hub = new T.Mesh(new T.CylinderGeometry(.04, .04, .1, 8), brassM); hub.rotation.x = Math.PI / 2; crank.add(hub); crank.userData.wheel = wheel; const box = new T.Mesh(new T.BoxGeometry(.3, .5, .1), ironM); box.position.set(0, -.1, -.08); crank.add(box); }
    { const a = 330, [x, z] = polar(a, R - .1); crank.position.set(x, 1.5, z); crank.rotation.y = -a * D2R; scene.add(crank); crank.userData.spin = 0;
      ctx.crank = crank;
      ctx.interact(crank, { label: () => S.vents ? 'Crank the dome panels shut' : 'Crank the dome panels open', fn: c => { S.vents = !S.vents; const from = S.ventK, to = S.vents ? 1 : 0; c.sfx('foley/door_creak_open', { volume: .35, rate: .5 });
        c.anim(2.4, k => { S.ventK = c.lerp(from, to, c.ease(k)); setVents(S.ventK); crank.userData.spin = k * 6; }); c.toast(S.vents ? 'Overhead, two panes lift on their hinges. Fresh air pours in.' + (S.stormy ? ' So does some rain.' : '') : 'The panes settle shut with a chime of glass.'); } }); }

    // ---------- the magic door back to the pantry: short, arched, deep blue-green, a brass wren knocker; it stands in the gap in the dwarf wall ----------
    { const a = 219, [x, z] = polar(a, R - .02), g = new T.Group(); g.position.set(x, 0, z); g.rotation.y = -a * D2R; scene.add(g);
      const arched = (w, h) => { const s = new T.Shape(); s.moveTo(-w / 2, 0); s.lineTo(w / 2, 0); s.lineTo(w / 2, h - w / 2); s.absarc(0, h - w / 2, w / 2, 0, Math.PI, false); s.lineTo(-w / 2, 0); return s; };
      const slab = (shape, d, m) => { const o = new T.Mesh(new T.ExtrudeGeometry(shape, { depth: d, bevelEnabled: false, curveSegments: 28 }), m); o.castShadow = o.receiveShadow = true; return o; };
      const frame = arched(1.1, 2.12); frame.holes.push(arched(.82, 1.97)); const fr = slab(frame, .2, stoneM); fr.position.z = -.1; g.add(fr);
      const glow = new T.Mesh(new T.ShapeGeometry(arched(.82, 1.97), 28), new T.MeshBasicMaterial({ color: '#e8b27a' })); glow.position.z = -.08; g.add(glow);   // the pantry's lamplight, seen as it opens
      const hinge = new T.Group(); hinge.position.set(-.4, 0, .02); g.add(hinge);
      const leaf = slab(arched(.8, 1.95), .07, flat('#1f5c57', { rough: .45 })); leaf.position.x = .4; hinge.add(leaf);
      [.4, 1.35].forEach(y => { const band = new T.Mesh(new T.BoxGeometry(.7, .06, .015), ironM); band.position.set(.36, y, .077); hinge.add(band); });
      const bird = new T.Group(); bird.position.set(.4, 1.12, .09); hinge.add(bird);   // the wren knocker
      const body = new T.Mesh(new T.SphereGeometry(.045, 24, 16), brassM); body.scale.set(1.25, 1, .6); bird.add(body);
      const head = new T.Mesh(new T.SphereGeometry(.027, 24, 16), brassM); head.position.set(.052, .035, 0); bird.add(head);
      const beak = new T.Mesh(new T.ConeGeometry(.008, .035, 12), brassM); beak.rotation.z = -Math.PI / 2; beak.position.set(.09, .035, 0); bird.add(beak);
      const tail = new T.Mesh(new T.ConeGeometry(.014, .07, 12), brassM); tail.rotation.z = .75; tail.position.set(-.065, .042, 0); bird.add(tail);
      const ring = new T.Mesh(new T.TorusGeometry(.055, .008, 10, 28), brassM); ring.position.set(0, -.085, 0); bird.add(ring);
      const knob = new T.Mesh(new T.SphereGeometry(.025, 20, 14), brassM); knob.position.set(.68, .98, .095); hinge.add(knob);
      let busy = false;
      ctx.interact(g, { label: 'Open the blue-green magic door to the kitchen', range: 3.4, fn: c => { if (busy) return; busy = true; c.sfx('foley/door_creak_open', { volume: .4 });
        c.anim(.9, k => { hinge.rotation.y = -c.ease(k) * 1.2; }); c.go('../kitchen/index.html?from=greenhouse');
        setTimeout(() => c.anim(.9, k => { hinge.rotation.y = -(1 - c.ease(k)) * 1.2; }, () => { busy = false; }), 3200); } }); }

    // ---------- plants ----------
    function leafMesh(len, wid, color) { const m = new T.Mesh(new T.SphereGeometry(1, 8, 6), flat(color || LEAF[(rnd() * LEAF.length) | 0], { rough: .7 })); m.scale.set(wid, .02 + wid * .06, len); m.castShadow = true; return m; }
    function fern(h) { const g = new T.Group(); const n = 11; for (let i = 0; i < n; i++) { const l = leafMesh(.5 + rnd() * .35, .07 + rnd() * .04); const a = i / n * Math.PI * 2, tilt = .55 + rnd() * .5; const pv = new T.Group(); l.position.z = .35; pv.add(l); pv.rotation.set(0, a, 0); l.rotation.x = -tilt; pv.position.y = h || .05; g.add(pv); } return g; }
    function palm(h) { const g = new T.Group(); const st = new T.Mesh(new T.CylinderGeometry(.035, .05, h, 6), flat('#6a5a3a')); st.position.y = h / 2; g.add(st); for (let i = 0; i < 8; i++) { const pv = new T.Group(); const l = leafMesh(.7, .11); l.position.z = .6; l.rotation.x = .5 + rnd() * .3; pv.add(l); pv.rotation.y = i / 8 * Math.PI * 2; pv.position.y = h; g.add(pv); } return g; }
    function lilies(h) { const g = new T.Group(); for (let i = 0; i < 5; i++) { const s = h * (.6 + rnd() * .5), a = i / 5 * Math.PI * 2; const st = new T.Mesh(new T.CylinderGeometry(.01, .015, s, 5), flat('#4a7a3a')); st.position.set(Math.cos(a) * .08, s / 2, Math.sin(a) * .08); st.rotation.z = Math.cos(a) * .12; st.rotation.x = Math.sin(a) * .12; g.add(st);
      const bl = new T.Mesh(new T.ConeGeometry(.07, .15, 8, 1, true), flat(['#f1e8f0', '#f6c8d8', '#fff4c0'][i % 3], { rough: .5, side: T.DoubleSide, emissive: '#201018' })); bl.position.set(st.position.x + Math.cos(a) * .04, s, st.position.z + Math.sin(a) * .04); bl.rotation.x = Math.PI; g.add(bl); } g.add(fern(.1)); return g; }
    function bulb(h) { const g = new T.Group(); const b = new T.Mesh(new T.SphereGeometry(.2, 14, 10), flat('#5f8f4f', { rough: .6 })); b.scale.y = .8; b.position.y = .15; b.castShadow = true; g.add(b); for (let i = 0; i < 10; i++) { const r = new T.Mesh(new T.TorusGeometry(.19, .006, 4, 14, Math.PI), flat('#365f3a')); r.rotation.y = i * Math.PI / 10; r.position.y = .15; r.scale.y = .8; g.add(r); }
      const fl = new T.Mesh(new T.SphereGeometry(.05, 8, 6), flat('#f0a0c0', { emissive: '#503040' })); fl.position.y = .36; g.add(fl); return g; }
    function mush() { const g = new T.Group(); for (let i = 0; i < 4; i++) { const hh = .12 + rnd() * .22, s = new T.Mesh(new T.CylinderGeometry(.02, .028, hh, 6), flat('#e8dcc0')); s.position.set(Math.cos(i * 1.7) * .1, hh / 2, Math.sin(i * 1.7) * .1); g.add(s); const c = new T.Mesh(new T.SphereGeometry(.07 + rnd() * .04, 10, 6, 0, Math.PI * 2, 0, Math.PI / 2), flat(['#c4403a', '#d89a4a', '#8a5aa8', '#e8e0c8'][i], { emissive: i == 2 ? '#2a1038' : '#000' })); c.position.set(s.position.x, hh, s.position.z); g.add(c); } return g; }
    const PLANTS = [fern, palm, lilies, bulb, mush];
    function pot(r, h, m) { return K.lathe([[.001, 0], [r * .7, 0], [r, h], [r * 1.06, h], [r * 1.06, h * 1.1], [r * .9, h * 1.1], [r * .9, h * .95], [.001, h * .95]], m || clayM, 18); }

    // ring of nine iron stands
    for (let i = 0; i < 9; i++) {
      const a = 20 + i * 40, [x, z] = polar(a, 3.1), g = new T.Group(); g.position.set(x, 0, z);
      for (let k = 0; k < 3; k++) { const l = new T.Mesh(new T.CylinderGeometry(.015, .012, .95, 5), ironM); const ang = k * 2.09 + a; l.position.set(Math.cos(ang) * .12, .47, Math.sin(ang) * .12); l.rotation.z = -Math.cos(ang) * .08; l.rotation.x = Math.sin(ang) * .08; g.add(l); }
      const tray = new T.Mesh(new T.TorusGeometry(.17, .014, 5, 16), ironM); tray.rotation.x = Math.PI / 2; tray.position.y = .92; g.add(tray);
      const p = pot(.13, .18); p.position.y = .93; p.castShadow = true; g.add(p); const pl = PLANTS[i % 5](.5); pl.position.y = 1.08; g.add(pl);
      const lab = K.sign(['Mostly harmless', 'Hums when happy', 'Do not sniff', 'Please stop eating this', 'Sulks', 'Water on Tuesdays', 'Ask first', 'Bites (gently)', 'Allegedly edible'][i], { w: .22, px: 256, py: 96, font: 'italic 28px Georgia' }); lab.position.set(0, .86, .16); lab.rotation.x = -.3; g.add(lab);
      scene.add(g); ctx.collide(x, z, .18);
    }

    // ---------- Gerald ----------
    const gerald = new T.Group(); { const potG = K.lathe([[.001, 0], [.4, 0], [.58, .15], [.62, .7], [.54, .78], [.5, .72], [.001, .72]], mat('basalt_wall', { repeat: [.6, .4], color: '#b8b2a3' }), 28); potG.castShadow = potG.receiveShadow = true; gerald.add(potG);
      const soil = new T.Mesh(new T.CircleGeometry(.5, 20), soilM); soil.rotation.x = -Math.PI / 2; soil.position.y = .73; gerald.add(soil);
      const stem = new T.Mesh(new T.TubeGeometry(new T.CatmullRomCurve3([new T.Vector3(0, .7, 0), new T.Vector3(.05, 1.15, .02), new T.Vector3(-.1, 1.6, .15), new T.Vector3(.0, 2.0, .45)]), 24, .1, 8), flat('#2f5a2f', { rough: .6 })); stem.castShadow = true; gerald.add(stem);
      for (let i = 0; i < 7; i++) { const pv = new T.Group(); const l = leafMesh(.9, .2, ['#2f5a34', '#3a6a38', '#2a5030'][i % 3]); l.position.z = .6; l.rotation.x = .2 + (i % 3) * .15; pv.add(l); pv.rotation.y = i / 7 * Math.PI * 2 + .4; pv.position.y = .75; gerald.add(pv); }
      const head = new T.Group(); head.position.set(0, 2.0, .45); head.rotation.x = .2; gerald.add(head);
      const mk = (up) => { const j = new T.Group(); const sh = new T.Mesh(new T.SphereGeometry(.4, 20, 10, 0, Math.PI * 2, 0, Math.PI / 2), flat(up ? '#2a6a3a' : '#2a5a38', { rough: .55 })); sh.scale.set(1, .8, 1.15); sh.castShadow = true; j.add(sh);
        const ins = new T.Mesh(new T.SphereGeometry(.385, 20, 10, 0, Math.PI * 2, 0, Math.PI / 2), flat('#c43a4a', { rough: .45, emissive: '#3a0810', side: T.BackSide })); ins.scale.set(1, .8, 1.15); j.add(ins);
        for (let i = 0; i < 11; i++) { const a = -Math.PI * .5 + i / 10 * Math.PI, t = new T.Mesh(new T.ConeGeometry(.025, .11, 5), flat('#f0e8d0')); t.position.set(Math.sin(a) * .39, 0, Math.cos(a) * .44); t.rotation.x = up ? Math.PI : 0; t.position.y = up ? -.04 : .04; j.add(t); }
        if (!up) j.rotation.x = Math.PI; return j; };
      const upper = mk(true), lower = mk(false); head.add(upper, lower); gerald.userData = { upper, lower, head };
      // two hopeful eyes on the upper jaw
      [-.16, .16].forEach(x => { const e = new T.Mesh(new T.SphereGeometry(.06, 10, 8), flat('#f4f0e0')); e.position.set(x, .28, .22); upper.add(e); const pu = new T.Mesh(new T.SphereGeometry(.03, 8, 6), flat('#101010')); pu.position.set(x, .3, .27); upper.add(pu); });
      const lab = K.sign('GERALD\nDo not feed.', { w: .5, px: 256, py: 128, font: 'bold 30px Georgia', lh: 38 }); lab.position.set(.3, .45, .62); lab.rotation.set(-.15, .5, 0); gerald.add(lab);
    }
    gerald.position.set(0, 0, 0); scene.add(gerald); ctx.gerald = gerald; ctx.collide(0, 0, .7);
    ctx.interact(gerald, { label: () => S.gloves ? 'Scratch Gerald behind the lobes' : 'Pet Gerald (bare-handed)', range: 3.8, fn: c => {
      S.geraldSnap = 1; c.sfx('foley/wardrobe_door', { volume: .55, rate: 1.7 });
      c.toast(S.gloves ? ['Gerald leans into it and makes a sound like a happy bellows.', 'Gerald burps a small cloud of pollen and looks very pleased with himself.', 'Gerald gently takes your glove, considers it, and gives it back.'][(Math.random() * 3) | 0]
        : ['SNAP. Gerald shuts like a handbag a hair from your fingers. He seems to find this very funny.', 'Gerald nibbles your sleeve. “Gloves,” says the label, in smaller print.'][(Math.random() * 2) | 0]); } });

    // ---------- “Absolutely not”: a terrarium in the south-west ----------
    const ter = new T.Group(); { const base = new T.Mesh(new T.BoxGeometry(1.1, .75, .7), stoneM); base.position.y = .375; base.castShadow = true; ter.add(base);
      const gl = new T.Mesh(new T.BoxGeometry(1.0, .7, .6), K.glassMat('#d0e8e0', .22)); gl.position.y = 1.1; ter.add(gl);
      const lid = new T.Mesh(new T.BoxGeometry(1.06, .04, .66), ironM); lid.position.y = 1.47; ter.add(lid); ter.userData.lid = lid;
      const frame = new T.LineSegments(new T.EdgesGeometry(new T.BoxGeometry(1.0, .7, .6)), new T.LineBasicMaterial({ color: '#1c2022' })); frame.position.y = 1.1; ter.add(frame);
      const inside = new T.Group(); inside.position.y = .78;
      const stem = new T.Mesh(new T.CylinderGeometry(.02, .035, .5, 6), flat('#4a2a5a')); stem.position.y = .25; inside.add(stem);
      for (let i = 0; i < 5; i++) { const t = new T.Mesh(new T.TorusGeometry(.12 + i * .02, .012, 5, 14, Math.PI * 1.3), flat('#8a4ad8', { emissive: '#5a1aa8', rough: .4 })); t.position.set(Math.cos(i) * .12, .1 + i * .08, Math.sin(i) * .12); t.rotation.set(i, i * 1.3, 0); inside.add(t); }
      const bud = new T.Mesh(new T.SphereGeometry(.1, 10, 8), flat('#c070ff', { emissive: '#8a3ae0', ei: 1.2 })); bud.position.y = .55; inside.add(bud); ter.userData.bud = bud; ter.userData.inside = inside; ter.add(inside);
      const pl = new T.PointLight('#a050ff', .5, 2.5, 2); pl.position.y = 1.4; ter.add(pl); ter.userData.pl = pl;
      const lab = K.sign('ABSOLUTELY\nNOT', { w: .5, px: 256, py: 128, font: 'bold 34px Georgia', lh: 40, bg: '#f2e8c8', fg: '#a02020' }); lab.position.set(0, .45, .36); ter.add(lab); }
    { const a = 197, [x, z] = polar(a, 3.75); ter.position.set(x, 0, z); ter.rotation.y = -a * D2R; scene.add(ter); ctx.ter = ter; ctx.collide(x, z, .6); }
    ctx.interact(ter, { label: 'Look at the terrarium marked ABSOLUTELY NOT', fn: c => { ter.userData.shake = 1.4; c.sfx('foley/wardrobe_door', { volume: .4, rate: 2 });
      c.toast(['The lid rattles. Something inside waves a small purple tendril at you, hopefully.', 'A note on the glass, in Juniper’s hand: “It is not a pet. Stop asking.”', 'The bud blinks. You are fairly sure plants shouldn’t be able to do that.'][(Math.random() * 3) | 0]); } });

    // ---------- potting bench (SE) ----------
    const bench = new T.Group(); { const top = new T.Mesh(new T.BoxGeometry(2.2, .07, .8), oakM); top.position.y = .9; top.castShadow = top.receiveShadow = true; bench.add(top);
      [[-1, -.3], [1, -.3], [-1, .3], [1, .3]].forEach(([x, z]) => { const l = new T.Mesh(new T.BoxGeometry(.09, .9, .09), darkM); l.position.set(x, .45, z); bench.add(l); });
      const shelf = new T.Mesh(new T.BoxGeometry(2.0, .04, .65), darkM); shelf.position.y = .3; bench.add(shelf);
      for (let i = 0; i < 4; i++) { const p = pot(.08 + (i % 2) * .02, .12); p.position.set(-.8 + i * .25, .94, .1); bench.add(p); }
      const mound = new T.Mesh(new T.SphereGeometry(.22, 12, 8), soilM); mound.scale.y = .45; mound.position.set(.3, .96, -.05); bench.add(mound);
      const can = new T.Group(); const body = new T.Mesh(new T.CylinderGeometry(.11, .12, .2, 12), mat('copper_hammered', { repeat: [.5, .5], metal: .9 })); body.position.y = .1; can.add(body); const spout = new T.Mesh(new T.CylinderGeometry(.015, .02, .3, 6), mat('copper_hammered', { repeat: [.2, .2], metal: .9 })); spout.position.set(.2, .2, 0); spout.rotation.z = -.9; can.add(spout); can.position.set(.8, .93, .05); bench.add(can);
      const trowel = new T.Mesh(new T.BoxGeometry(.05, .01, .16), flat('#aaa', { metal: 1, rough: .3 })); trowel.position.set(.5, .94, .22); trowel.rotation.y = .5; bench.add(trowel);
      const sack = new T.Mesh(new T.SphereGeometry(.22, 10, 8), flat('#a38a60', { rough: 1 })); sack.scale.set(1, 1.1, .8); sack.position.set(-1.35, .22, .2); bench.add(sack);
    }
    { const a = 133, [x, z] = polar(a, 3.8); bench.position.set(x, 0, z); bench.rotation.y = -a * D2R; scene.add(bench); ctx.collide(x, z, 1.0);
      ctx.interact(bench, { label: 'Pot a cutting at the bench', fn: c => { c.sfx('paper/paper_handle', { volume: .5, rate: .5 }); c.toast(['You pot a sprig of mint. It immediately sits up straighter.', 'You water the cuttings. One of them says “thanks”. You decide not to mention it.', 'Your hands smell of soil and tomato leaves. Nice.'][(Math.random() * 3) | 0]); } }); }

    // ---------- gloves on hooks (east) ----------
    const hooks = new T.Group(); { const board = new T.Mesh(new T.BoxGeometry(.06, .55, 1.4), darkM); hooks.add(board);
      for (let i = 0; i < 4; i++) { const z = -.5 + i * .33; const hk = new T.Mesh(new T.CylinderGeometry(.01, .01, .1, 5), brassM); hk.rotation.z = Math.PI / 2; hk.position.set(.07, .12, z); hooks.add(hk);
        const gl = new T.Group(); const palm = new T.Mesh(new T.BoxGeometry(.04, .18, .1), mat('leather_tan', { repeat: [.4, .4], rough: .8, color: i % 2 ? '#c8c0a8' : '#d6b890' })); palm.position.y = -.09; gl.add(palm); for (let f = 0; f < 4; f++) { const fi = new T.Mesh(new T.BoxGeometry(.035, .1, .02), palm.material); fi.position.set(0, -.22, -.04 + f * .027); gl.add(fi); }
        gl.position.set(.09, .1, z); gl.rotation.y = .1; hooks.add(gl); }
      const lab = K.sign('Gloves.\nMEANT. IT.', { w: .38, px: 256, py: 128, font: 'bold 28px Georgia', lh: 34 }); lab.position.set(.05, .38, 0); lab.rotation.y = Math.PI / 2; hooks.add(lab); }
    { const a = 93, [x, z] = polar(a, R - .08); hooks.position.set(x, 1.25, z); scene.add(hooks);
      ctx.interact(hooks, { label: () => S.gloves ? 'Hang the gloves back up' : 'Put on the thick gloves', fn: c => { S.gloves = !S.gloves; c.sfx('foley/cloth_blanket_', { variants: 2, volume: .6 }); c.toast(S.gloves ? 'You pull on the thick leather gloves. The plants seem to relax, a little.' : 'You hang the gloves back on their hook. Gerald’s head turns to watch.'); } }); }

    // ---------- the hanging ring of plants, winched up and down ----------
    const ringG = new T.Group(); scene.add(ringG); { const rg = new T.Mesh(new T.TorusGeometry(2.5, .04, 6, 60), ironM); rg.rotation.x = Math.PI / 2; rg.castShadow = true; ringG.add(rg);
      for (let i = 0; i < 10; i++) { const a = i * 36, [x, z] = polar(a + 18, 2.5); const g = new T.Group(); g.position.set(x, 0, z);
        const p = pot(.14, .16, i % 2 ? clayM : flat('#6a7a8a', { rough: .6 })); p.position.y = -.2; g.add(p);
        const v = fern(-.02); v.scale.setScalar(.9); g.add(v);
        for (let k = 0; k < 4; k++) { const len = .5 + rnd() * .9; const vine = new T.Mesh(new T.CylinderGeometry(.008, .004, len, 4), flat('#3f7a3a')); vine.position.set(Math.cos(k * 1.6) * .12, -.2 - len / 2, Math.sin(k * 1.6) * .12); g.add(vine);
          for (let q = 0; q < 4; q++) { const lf = leafMesh(.07, .035); lf.position.set(vine.position.x, -.2 - (q + .5) * len / 4, vine.position.z); lf.rotation.set(0, q + k, 1); g.add(lf); } }
        ringG.add(g);
        const ch = new T.Mesh(new T.CylinderGeometry(.004, .004, 1, 4), ironM); ch.position.set(x / 2, .5, z / 2); ch.scale.y = 1; const dx = -x, dy = 1.9; ringG.add(ch); ch.userData = { x, z }; ringG.userData.ch = (ringG.userData.ch || []).concat(ch); }
      ringG.position.y = 3.75; }
    const lowerRing = k => { ringG.position.y = lerp(3.75, 1.95, k); (ringG.userData.ch || []).forEach(c => { const x = c.userData.x, z = c.userData.z; const top = new T.Vector3(x * .08, 5.75 - ringG.position.y, z * .08), bot = new T.Vector3(x, 0, z); const d = top.clone().sub(bot), len = d.length(); c.position.copy(bot).addScaledVector(d, .5); c.scale.y = len; c.quaternion.setFromUnitVectors(new T.Vector3(0, 1, 0), d.normalize()); }); };
    lowerRing(0);
    const winch = new T.Group(); { const drum = new T.Mesh(new T.CylinderGeometry(.09, .09, .3, 10), brassM); drum.rotation.z = Math.PI / 2; winch.add(drum); const lever = new T.Mesh(new T.BoxGeometry(.03, .3, .03), ironM); lever.position.set(.18, -.12, 0); winch.add(lever); const bk = new T.Mesh(new T.BoxGeometry(.4, .3, .08), ironM); bk.position.z = -.06; winch.add(bk); winch.userData.lever = lever; }
    { const a = 18, [x, z] = polar(a, R - .15); winch.position.set(x, 1.35, z); winch.rotation.y = -a * D2R; scene.add(winch);
      ctx.interact(winch, { label: () => S.ringDown ? 'Winch the hanging garden back up' : 'Winch the hanging garden down for watering', fn: c => { S.ringDown = !S.ringDown; const from = S.ringK, to = S.ringDown ? 1 : 0; c.sfx('foley/rocking_chair_creak_', { variants: 3, volume: .6 });
        c.anim(3, k => { S.ringK = c.lerp(from, to, c.ease(k)); lowerRing(S.ringK); winch.userData.lever.rotation.z = Math.sin(k * 18) * .5; }); c.toast(S.ringDown ? 'The garden descends on its chains, trailing leaves across the flagstones.' : 'Up it goes, dripping, into the light.'); } }); }

    // ---------- the storm flower and the crawlway ----------
    const flower = new T.Group(); { const [x, z] = polar(47, 3.5); flower.position.set(x, 0, z);
      const p = pot(.14, .2, mat('basalt_wall', { repeat: [.3, .3] })); flower.add(p);
      const st = new T.Mesh(new T.CylinderGeometry(.015, .02, .8, 6), flat('#3a5a3a')); st.position.y = .6; flower.add(st);
      for (let i = 0; i < 3; i++) { const l = leafMesh(.22, .06, '#4a6a48'); const pv = new T.Group(); l.position.z = .15; l.rotation.x = .6; pv.add(l); pv.rotation.y = i * 2.1; pv.position.y = .35; flower.add(pv); }
      const bud = new T.Group(); bud.position.y = 1.0; for (let i = 0; i < 8; i++) { const pe = new T.Mesh(new T.SphereGeometry(1, 8, 6), new T.MeshStandardMaterial({ color: '#8a8f9a', emissive: '#7ae0ff', emissiveIntensity: 0, roughness: .5 })); pe.scale.set(.05, .14, .03); const pv = new T.Group(); pe.position.y = .1; pv.add(pe); pv.rotation.y = i / 8 * Math.PI * 2; pv.userData.pe = pe; bud.add(pv); }
      const core = new T.Mesh(new T.SphereGeometry(.04, 10, 8), new T.MeshBasicMaterial({ color: '#c8f4ff' })); core.visible = false; bud.add(core); flower.userData = { bud, core }; flower.add(bud);
      const pl = new T.PointLight('#7ad8ff', 0, 4, 1.6); pl.position.y = 1.0; flower.add(pl); flower.userData.pl = pl; scene.add(flower); ctx.collide(x, z, .2); }
    ctx.flower = flower;
    // a trail of small lights along the floor to the crawlway
    const trail = []; { const [fx, fz] = polar(47, 3.5), [hx, hz] = polar(52, R - .7); for (let i = 0; i < 6; i++) { const k = (i + 1) / 7; const m = new T.Mesh(new T.SphereGeometry(.035, 8, 6), new T.MeshBasicMaterial({ color: '#9fe8ff' })); m.position.set(lerp(fx, hx, k) + Math.sin(i * 2) * .1, .06, lerp(fz, hz, k) + Math.cos(i * 2) * .1); m.visible = false; scene.add(m); trail.push(m); } ctx.trail = trail; }
    const crawl = new T.Group(); { const [x, z] = polar(52, R + .02); crawl.position.set(x, 0, z); crawl.rotation.y = -52 * D2R;
      const dark = new T.Mesh(new T.PlaneGeometry(.85, .7), new T.MeshBasicMaterial({ color: '#07090b' })); dark.position.set(0, .35, -.02); dark.rotation.y = Math.PI; crawl.add(dark);
      const arch = new T.Mesh(new T.TorusGeometry(.43, .05, 6, 14, Math.PI), stoneM); arch.position.y = .35; arch.scale.y = .8; crawl.add(arch);
      const ivy = new T.Group(); const mass = new T.Mesh(new T.BoxGeometry(.95, .8, .08), flat('#2f5a2e', { rough: 1 })); mass.position.set(0, .4, .06); ivy.add(mass);
      const rl = ctx.rng(5); for (let i = 0; i < 26; i++) { const lf = leafMesh(.09, .06, LEAF[i % 6]); lf.position.set(-.42 + rl() * .84, .05 + rl() * .72, .11); lf.rotation.set(rl() * 3, rl() * 3, rl() * 3); ivy.add(lf); }
      crawl.add(ivy); crawl.userData.ivy = ivy; crawl.userData.reveal = [dark, arch]; dark.visible = arch.visible = false;
      scene.add(crawl); ctx.crawl = crawl; ctx.crawlRec = ctx.interact(crawl, { label: 'Crawl through to the Baths', range: 3.5, fn: c => { c.toast('You get down on your hands and knees. Warm, steamy air ahead.'); c.go('../baths/index.html?from=greenhouse'); } }); ctx.crawlRec.off = true; }
    ctx.interact(flower, { label: () => S.bloom > .6 ? 'Look closely at the glowing flower' : 'A closed grey bud', range: 3.5, fn: c => {
      if (S.bloom > .6) { c.sfx('candle/wick_catch', { volume: .5 }); const first = c.secret('storm-flower', 'a flower that blooms only in thunder. Its light draws a path to a hidden crawlway.'); if (!first) c.toast('The flower hums quietly. Its light leans toward the wall, where the ivy has parted.'); }
      else c.toast('A tight grey bud on a thin stem. A tag in Juniper’s hand reads: “Waiting for weather.”'); } });

    // ---------- lamps, light and weather ----------
    const lamps = [];
    [0, 72, 144, 216, 288].forEach((a, i) => { const [x, z] = polar(a + 36, R - .5); const g = new T.Group(); const ch = new T.Mesh(new T.CylinderGeometry(.006, .006, 1.4, 4), ironM); ch.position.y = .7; g.add(ch); const cage = new T.Mesh(new T.SphereGeometry(.14, 10, 8), new T.MeshBasicMaterial({ color: '#ffd9a0' })); g.add(cage); g.position.set(x, 3.1, z); scene.add(g);
      const li = new T.PointLight('#ffc27a', 0, 6.5, 1.8); li.position.set(x, 3.0, z); scene.add(li); lamps.push({ li, mesh: cage }); });
    ctx.lamps = lamps;
    const sun = ctx.keyLight; sun.position.set(5, 11, 3.5); sun.target.position.set(0, 0, 0); scene.add(sun.target); sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048); const sc = sun.shadow.camera; sc.left = sc.bottom = -6.5; sc.right = sc.top = 6.5; sc.near = 1; sc.far = 30; sun.shadow.bias = -.0006;
    // rain falling outside the dome
    const NR = 420, rp = new Float32Array(NR * 6), rain = new T.LineSegments(new T.BufferGeometry(), new T.LineBasicMaterial({ color: '#b8d4ee', transparent: true, opacity: .45 })); rain.frustumCulled = false;
    const seeds = []; for (let i = 0; i < NR; i++) { const a = rnd() * Math.PI * 2, r = Math.sqrt(rnd()) * 9 + (rnd() < .4 ? 0 : 0); seeds.push([Math.cos(a) * r, rnd() * 11, Math.sin(a) * r]); }
    rain.geometry.setAttribute('position', new T.BufferAttribute(rp, 3)); scene.add(rain); ctx.rain = { rain, seeds, rp };
    // lightning
    ctx.flash = s => { S.flash = Math.max(S.flash, s || 1); };
    // mist on the floor
    ctx.mist = K.puffs(ctx, 30, { size: 1.6, rise: .4, color: '#cfe8d8', opacity: .05, spread: 3.5, speed: .05 }); ctx.mist.userData.base.set(0, .05, 0); scene.add(ctx.mist);
    ctx.hemi.intensity = .5;
    if (window.GreenhouseInterior) ctx.interior = GreenhouseInterior(ctx, { ironM, brassM, oakM, darkM, clayM, soilM, R, DWARF, EAVE, sr, cy, th, leafMesh, pot });
  },

  onMood(id, ctx, quiet) {
    const S = ctx.state; S.stormy = id === 'storm'; S.rainy = id === 'rain'; if (quiet) { S.storm = S.stormy ? 1 : S.rainy ? .5 : 0; S.bloom = S.stormy ? 1 : 0; return; }
    ctx.toast(S.rainy ? 'Rain, soft and steady, loud on every pane. The plants lean toward the sound.' : S.stormy ? 'Thunder rolls in. Somewhere, a very small flower begins to glow.' : 'Warm, bright and humid. The glass is fogged at the edges.');
  },

  update(dt, t, ctx) {
    const S = ctx.state; if (!S) return; const T_ = THREE;
    // storm factor eases in and out
    S.storm = (S.storm || 0) + ((S.stormy ? 1 : S.rainy ? .5 : 0) - (S.storm || 0)) * Math.min(1, dt * 1.1);
    const st = S.storm;
    // flashes: our own bolts, plus the audio module's if it's running
    if (S.stormy) { S.nextBolt -= dt; if (S.nextBolt < 0 && !(ctx.amb && ctx.amb.started)) { S.nextBolt = 9 + Math.random() * 14; ctx.flash(.7 + Math.random() * .3); } }
    S.flash = Math.max(0, S.flash - dt * 2.6);
    const fl = S.flash > .55 ? S.flash : S.flash * S.flash * .6;
    ctx.skyColor.setRGB(lerp3(.70, .13, st) + fl * .7, lerp3(.78, .15, st) + fl * .7, lerp3(.82, .2, st) + fl * .85);
    ctx.keyLight.intensity = (1 - st) * 1.9; ctx.hemi.intensity = lerp3(.62, .2, st) + fl * 1.2;
    ctx.hemi.color.setRGB(lerp3(.78, .45, st), lerp3(.9, .52, st), lerp3(1, .7, st)); ctx.hemi.groundColor.set('#4a5a3a');
    ctx.renderer.toneMappingExposure = lerp3(.78, 1.05, st);
    ctx.lamps.forEach((l, i) => { l.li.intensity = st * 1.2 * (1 + Math.sin(t * 6 + i) * .04); l.mesh.visible = true; l.mesh.material.color.setRGB(.28 + st * .72, .24 + st * .6, .16 + st * .35); });
    // rain streaks
    const r = ctx.rain; r.rain.visible = st > .02; r.rain.material.opacity = .5 * Math.max(st, S.rainy ? .8 : 0);
    if (r.rain.visible) for (let i = 0; i < r.seeds.length; i++) { const s = r.seeds[i], y = ((s[1] - t * 14) % 11 + 11) % 11 - .5, x = s[0] + (t % 1) * 0, z = s[2]; r.rp.set([x, y, z, x - .1, y + .55, z], i * 6); }
    r.rain.geometry.attributes.position.needsUpdate = true;
    ctx.mist.update(t, .4 + (1 - st) * .4);
    ctx.interior && ctx.interior.update(dt, t, st, S.stormy || S.rainy);
    // the hanging garden, vents' crank wheel
    ctx.crank.children[0].rotation.z = ctx.crank.userData.spin || 0;
    // Gerald breathes, snaps, sways
    const g = ctx.gerald.userData; S.geraldSnap = Math.max(0, S.geraldSnap - dt * 2.2);
    const open = .55 + Math.sin(t * 1.3) * .09 - S.geraldSnap * .6; g.upper.rotation.x = -open * .9; g.lower.rotation.x = Math.PI + open * .35;
    g.head.rotation.z = Math.sin(t * .8) * .05; ctx.gerald.rotation.y = Math.sin(t * .35) * .08;
    // the terrarium shakes when poked
    const tr = ctx.ter.userData; tr.shake = Math.max(0, (tr.shake || 0) - dt); tr.lid.position.y = 1.47 + (tr.shake > 0 ? Math.abs(Math.sin(t * 40)) * .03 : 0); tr.inside.rotation.y += dt * .6; tr.bud.scale.setScalar(1 + Math.sin(t * 3) * .08 + (tr.shake > 0 ? .3 : 0)); tr.pl.intensity = .35 + Math.sin(t * 2.2) * .15;
    // the storm flower blooms with the storm; its light reveals the crawlway
    S.bloom += ((S.stormy ? 1 : 0) - S.bloom) * Math.min(1, dt * .6); const b = S.bloom, f = ctx.flower.userData;
    f.bud.children.forEach(pv => { if (pv.userData.pe) { pv.rotation.x = lerp3(0, 1.0, b); pv.userData.pe.material.emissiveIntensity = b * (1.3 + Math.sin(t * 3 + pv.rotation.y) * .25); pv.userData.pe.material.color.setRGB(lerp3(.55, .75, b), lerp3(.56, .92, b), lerp3(.6, 1, b)); pv.userData.pe.scale.set(lerp3(.05, .09, b), .14, .03); } });
    f.core.visible = b > .5; f.pl.intensity = b * (1.1 + Math.sin(t * 3) * .2 + S.flash * 2);
    const rev = b > .6 || ctx.secrets.has('storm-flower'); const cw = ctx.crawl.userData; cw.rev = (cw.rev || 0) + ((rev ? 1 : 0) - (cw.rev || 0)) * Math.min(1, dt * 1.5);
    cw.reveal.forEach(m => { m.visible = cw.rev > .5; }); cw.ivy.position.y = cw.rev * .85; cw.ivy.visible = cw.rev < .98; ctx.crawlRec.off = cw.rev < .9;
    ctx.trail.forEach((m, i) => { m.visible = b > .45; m.position.y = .06 + Math.sin(t * 2 + i) * .025; m.material.color.setScalar(.7 + Math.sin(t * 3 + i * 1.3) * .3); });
  }
});
function lerp3(a, b, k) { return a + (b - a) * k; }
})();
