/* The Observatory: top of the Star Tower. A round 9 m room under a copper dome that turns on its rail and opens on a slot.
 * A great brass telescope that follows the slot (look through it!), a moving orrery, a nest of cushions in the middle. */
(function () {
const K = window.Kit, T = THREE, D2R = K.D2R;
const R = 4.5, WALL_H = 3.3, H = 6, THICK = .6;
const SLOT = 12;                      // half-width of the dome slot, degrees of azimuth
const PIVOT = new T.Vector3(0, 1.45, -1.3);

// Wrenhaven's own sky: six patterns, with offsets in degrees around a centre given as compass azimuth and altitude.
const CONS = [
  { n: 'the Heron', az: 0, alt: 57, pts: [[-6, 3], [-4, 6], [-1, 8], [1, 4], [2, 0], [3, -4], [5, -7]], lines: [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6]] },
  { n: 'the Kettle', az: 120, alt: 40, pts: [[-4, 0], [-2, 3], [2, 3], [4, 0], [2, -3], [-2, -3], [6, 2]], lines: [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 0], [3, 6]] },
  { n: 'the Lantern', az: 195, alt: 34, pts: [[0, 6], [-3, 3], [3, 3], [-3, -3], [3, -3], [0, -6]], lines: [[0, 1], [0, 2], [1, 3], [2, 4], [3, 5], [4, 5], [1, 2], [3, 4]] },
  { n: 'the Teacup', az: 250, alt: 44, pts: [[-4, 2], [-2, -2], [2, -2], [4, 2], [0, 2], [5, 0], [6, -2]], lines: [[0, 1], [1, 2], [2, 3], [0, 3], [3, 5], [5, 6]] },
  { n: 'the Owl', az: 70, alt: 60, pts: [[-3, 3], [3, 3], [0, 0], [-2, -3], [2, -3], [0, 6]], lines: [[0, 1], [0, 2], [1, 2], [2, 3], [2, 4], [5, 0], [5, 1]] },
  { n: 'the Wren', az: 305, alt: 28, pts: [[-5, 0], [-2, 2], [1, 1], [4, 3], [3, -2], [0, -3]], lines: [[0, 1], [1, 2], [2, 3], [2, 4], [4, 5], [5, 2]] }
];
const TONIGHT = 0;                    // the Heron
const dirOf = (az, alt) => new T.Vector3(Math.sin(az * D2R) * Math.cos(alt * D2R), Math.sin(alt * D2R), -Math.cos(az * D2R) * Math.cos(alt * D2R));
const conStar = (c, p) => dirOf(c.az + p[0] / Math.cos(c.alt * D2R), c.alt + p[1]);

K.start({
  id: 'observatory', R,
  title: 'The Observatory', where: 'Star Tower · top',
  intro: ['A quiet round room under a copper dome that turns and opens on a slot. A great brass telescope, a moving orrery, and a nest of cushions in the middle.'],
  spawn: { x: -3.0, z: .3, yaw: -90, pitch: 4 },
  nav: [{ href: '../towers/', label: 'Towers' }],
  moods: [
    { id: 'day', label: 'Day lesson', audio(a) { a.setWeather('off'); a.setTime('day'); a.setFire(.4); } },
    { id: 'night', label: 'Clear night', audio(a) { a.setWeather('off'); a.setTime('night'); a.setFire(.6); } },
    { id: 'drizzle', label: 'Drizzly night', audio(a) { a.setWeather('drizzle'); a.setTime('night'); a.setFire(.6); } }
  ],
  soundRoom: 'observatory',
  env: ['#506080', '#a08060', '#2a2018'],

  build(ctx) {
    const { scene, mat, flat, polar, lerp, rng } = ctx;
    const S = ctx.state = { domeAz: 0, domeTarget: 0, slot: 0, slotOpen: false, off: { az: 0, alt: 0 }, dial: 3, solved: false, nest: 0, lying: false, seated: -1, dz: 0, drizzle: false, eyepiece: false, sky: 0, night: false, tea: 0 };
    const brassM = mat('brass_aged', { repeat: [1, 1], metal: .9, rough: .42 }), darkM = mat('dark_wood', { repeat: [1, 1], rough: .7 }), oakM = mat('oak', { repeat: [1, 1], rough: .7, color: '#d9c0a0' });
    const copperM = mat('copper_hammered', { repeat: [3, 3], metal: .9, rough: .38, color: '#d9b69c', side: T.DoubleSide, normal: .35 });
    const ironM = flat('#3a3e42', { metal: .35, rough: .55 });

    // ---------- shell: stone wall, wooden floor with a brass meridian, doorway and two round portholes ----------
    const ops = [{ a: 270, w: 1.0, sill: 0, head: 2.2 }, { a: 160, w: .5, sill: 1.4, head: 1.9 }, { a: 200, w: .5, sill: 1.4, head: 1.9 }, { a: 180, w: .9, sill: .95, head: 2.6 }];
    scene.add(K.roundWall(R, WALL_H, THICK, ops, mat('basalt_wall', { repeat: [1, 1], rough: .95, color: '#b0a590', normal: 1 }), mat('castle_wall_slates', { rough: .95 }), .5));
    scene.add(K.disc(R + THICK, 0, mat('fir_floor', { repeat: [(R + THICK), (R + THICK)], rough: .6, color: '#b89a74' })));
    { const ring = new T.Mesh(new T.RingGeometry(2.3, 2.36, 72), brassM); ring.rotation.x = -Math.PI / 2; ring.position.y = .004; scene.add(ring);
      const ring2 = new T.Mesh(new T.RingGeometry(.9, .93, 72), brassM); ring2.rotation.x = -Math.PI / 2; ring2.position.y = .004; scene.add(ring2);
      const mer = new T.Mesh(new T.PlaneGeometry(.03, R * 2 - .4), brassM); mer.rotation.x = -Math.PI / 2; mer.position.y = .004; scene.add(mer);
      for (let i = 0; i < 24; i++) { const [x, z] = polar(i * 15, 2.2); const tk = new T.Mesh(new T.PlaneGeometry(.03, .2), brassM); tk.rotation.x = -Math.PI / 2; tk.rotation.z = -i * 15 * D2R; tk.position.set(x, .004, z); scene.add(tk); } }
    scene.add(new T.Mesh(K.curved(R - .02, 0, 359.9, 0, .2, { uScale: .5, vScale: .5 }), mat('dark_wood', { repeat: [4, 1] })));
    // porthole rings and shutters; the sea shows through
    [160, 200].forEach(a => { const [x, z] = polar(a, R + .02), g = new T.Group(); g.position.set(x, 1.65, z); g.rotation.y = -a * D2R;
      [[0, .27, .62, .07], [0, -.27, .62, .07], [.27, 0, .07, .62], [-.27, 0, .07, .62]].forEach(([x, y, w, h]) => { const bar = new T.Mesh(new T.BoxGeometry(w, h, .08), brassM); bar.position.set(x, y, -.04); g.add(bar); });
      const glass = new T.Mesh(new T.PlaneGeometry(.5, .5), K.glassMat('#cfe0f0', .16)); glass.position.z = -.05; g.add(glass);
      for (let i = 0; i < 8; i++) { const b = new T.Mesh(new T.SphereGeometry(.018, 6, 4), brassM); b.position.set(Math.cos(i * .785) * .33, Math.sin(i * .785) * .33, -.04); g.add(b); }
      const cross = new T.Mesh(new T.BoxGeometry(.5, .012, .012), brassM); cross.position.z = -.05; g.add(cross); const cr2 = cross.clone(); cr2.rotation.z = Math.PI / 2; g.add(cr2); scene.add(g); });
    // the doorway: a dressed-stone arch, an oak door standing a little open, and a dark stair going down behind it
    { const a = 270, [x, z] = polar(a, R + .3); const g = new T.Group(); g.position.set(x, 0, z); g.rotation.y = -a * D2R;
      const archShape = (w, hStraight, r) => { const s = new T.Shape(); s.moveTo(-w / 2, 0); s.lineTo(w / 2, 0); s.lineTo(w / 2, hStraight); s.absarc(0, hStraight, w / 2, 0, Math.PI, false); s.lineTo(-w / 2, 0); return s; };
      // stone surround: a block with the arched hole cut out of it, set into the wall thickness
      const frame = archShape(1.7, 1.75, .85); frame.moveTo(0, 0); const outer = new T.Shape(); outer.moveTo(-.85, 0); outer.lineTo(.85, 0); outer.lineTo(.85, 2.62); outer.lineTo(-.85, 2.62); outer.lineTo(-.85, 0);
      const hole = new T.Path(); hole.moveTo(-.5, 0); hole.lineTo(-.5, 1.7); hole.absarc(0, 1.7, .5, Math.PI, 0, true); hole.lineTo(.5, 0); hole.lineTo(-.5, 0); outer.holes.push(hole);
      const sg = new T.ExtrudeGeometry(outer, { depth: THICK + .02, bevelEnabled: false }); const sm = new T.Mesh(sg, flat('#9a937f', { rough: .9 })); sm.position.z = -THICK - .31; sm.castShadow = sm.receiveShadow = true; g.add(sm);
      // voussoir ring on the inside face for a hand-built look
      for (let i = 0; i < 9; i++) { const ang = Math.PI * (i + .5) / 9; const v = new T.Mesh(new T.BoxGeometry(.16, .22, .1), flat(i % 2 ? '#aaa28c' : '#8d8671', { rough: .9 })); v.position.set(Math.cos(ang) * .62, 1.7 + Math.sin(ang) * .62, -.28); v.rotation.z = ang - Math.PI / 2; g.add(v); }
      const key = new T.Mesh(new T.BoxGeometry(.2, .28, .12), flat('#b8b09a', { rough: .9 })); key.position.set(0, 2.34, -.28); g.add(key);
      // stair beyond: dark void and steps going down
      const dark = new T.Mesh(new T.PlaneGeometry(3, 3.4), new T.MeshBasicMaterial({ color: '#0a090b', side: T.DoubleSide })); dark.position.set(0, 1.5, -THICK - .25); dark.rotation.y = Math.PI; g.add(dark);
      for (let i = 0; i < 5; i++) { const st = new T.Mesh(new T.BoxGeometry(1.0, .2, .32), flat('#7d776a', { rough: .9 })); st.position.set(0, -.1 - i * .2, -.4 - i * .34 - .31); g.add(st); }
      // the door: arched oak leaf hinged on the left jamb, open about 62 degrees onto the landing side
      const hinge = new T.Group(); hinge.position.set(-.48, 0, -.1); g.add(hinge);
      const leafS = new T.Shape(); leafS.moveTo(0, .02); leafS.lineTo(.96, .02); leafS.lineTo(.96, 1.68); leafS.absarc(.48, 1.68, .48, 0, Math.PI, false); leafS.lineTo(0, .02);
      const door = new T.Mesh(new T.ExtrudeGeometry(leafS, { depth: .07, bevelEnabled: true, bevelSize: .008, bevelThickness: .008, bevelSegments: 1 }), mat('rough_pine_door', { repeat: [.9, .7], color: '#d8b890', normal: .9 })); door.castShadow = door.receiveShadow = true; hinge.add(door);
      const iron = flat('#2a2d30', { metal: .5, rough: .55 });
      [.35, 1.2].forEach(y => { const st = new T.Mesh(new T.BoxGeometry(.9, .09, .02), iron); st.position.set(.48, y, .08); hinge.add(st); const tip = new T.Mesh(new T.CylinderGeometry(.045, .045, .02, 8), iron); tip.rotation.x = Math.PI / 2; tip.position.set(.04, y, .08); hinge.add(tip); });
      for (let i = 0; i < 12; i++) { const st = new T.Mesh(new T.SphereGeometry(.014, 6, 4), iron); st.position.set(.12 + (i % 6) * .15, i < 6 ? .35 : 1.2, .085); st.scale.z = .6; hinge.add(st); }
      const ring = new T.Mesh(new T.TorusGeometry(.065, .01, 6, 16), brassM); ring.position.set(.8, .95, .085); hinge.add(ring); const plate = new T.Mesh(new T.CylinderGeometry(.04, .04, .015, 12), brassM); plate.rotation.x = Math.PI / 2; plate.position.set(.8, .95, .08); hinge.add(plate);
      [.2, .85, 1.5].forEach(y => { const hg = new T.Mesh(new T.CylinderGeometry(.018, .018, .1, 6), iron); hg.position.set(-.005, y, .035); hinge.add(hg); });
      hinge.rotation.y = 1.08; ctx.obsDoor = hinge;
      scene.add(g); ctx.interact(g, { label: 'Oak door: down the spiral stair', range: 3.6, fn: c => { c.sfx('foley/door_creak_open', { volume: .3 }); c.anim(.6, k => { hinge.rotation.y = 1.08 - Math.sin(k * Math.PI) * .12; }); c.go('../headmaster/index.html?from=observatory'); } });
      ctx.collide(...polar(270, R - .3), .1); }

    // ---------- the dome: a copper shell on a rail, with a slot, turning as a whole ----------
    const sr = (Math.pow(R + .15, 2) + Math.pow(H - WALL_H, 2)) / (2 * (H - WALL_H)), cy = H - sr, th = Math.asin((R + .15) / sr), TH0 = 7 * D2R;
    const dp = (t, a) => new T.Vector3(Math.sin(a * D2R) * Math.sin(t) * sr, cy + Math.cos(t) * sr, -Math.cos(a * D2R) * Math.sin(t) * sr);
    function patch(t0, t1, a0, a1, nt, na, lift) { const pos = [], uv = [], idx = [], L = lift || 0;
      for (let i = 0; i <= nt; i++) for (let j = 0; j <= na; j++) { const t = lerp(t0, t1, i / nt), a = lerp(a0, a1, j / na); const p = dp(t, a); p.sub(new T.Vector3(0, cy, 0)).multiplyScalar((sr + L) / sr).add(new T.Vector3(0, cy, 0)); pos.push(p.x, p.y, p.z); uv.push(a / 20, t * 3); }
      for (let i = 0; i < nt; i++) for (let j = 0; j < na; j++) { const a = i * (na + 1) + j, b = a + na + 1; idx.push(a, a + 1, b, b, a + 1, b + 1); }
      const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals(); return g; }
    const dome = new T.Group(); dome.position.y = 0; scene.add(dome); ctx.dome = dome;
    const addD = (g, m, cast) => { const me = new T.Mesh(g, m); me.castShadow = cast !== false; dome.add(me); return me; };
    addD(patch(0, TH0, 0, 360, 2, 36), copperM);
    addD(patch(TH0, th, SLOT, 360 - SLOT, 16, 56), copperM);
    // ribs: brass ribs bordering the slot, and a few meridians
    for (let i = 0; i < 12; i++) { const a = SLOT + i * (360 - 2 * SLOT) / 11; const pts = Array.from({ length: 10 }, (_, j) => dp(TH0 + (th - TH0) * j / 9, a).multiplyScalar(.995)); addD(new T.TubeGeometry(new T.CatmullRomCurve3(pts), 24, .03, 5), (i === 0 || i === 11) ? brassM : mat('cedar_rafter', { repeat: [3, 1] })); }
    [SLOT, -SLOT].forEach(a => { const pts = Array.from({ length: 10 }, (_, j) => dp(TH0 + (th - TH0) * j / 9, a)); addD(new T.TubeGeometry(new T.CatmullRomCurve3(pts), 24, .05, 6), brassM); });
    // rail ring with teeth, so the turning reads
    const rail = addD(new T.TorusGeometry(R + .05, .09, 8, 72), brassM); rail.rotation.x = Math.PI / 2; rail.position.y = WALL_H + .02;
    for (let i = 0; i < 40; i++) { const [x, z] = polar(i * 9, R + .16); const tooth = new T.Mesh(new T.BoxGeometry(.1, .14, .12), brassM); tooth.position.set(x, WALL_H - .05, z); tooth.rotation.y = -i * 9 * D2R; dome.add(tooth); }
    // the shutter: two curved leaves that slide aside, lifted just above the dome
    const leafL = addD(patch(TH0, th, -SLOT, 0, 16, 6, .05), copperM, false), leafR = addD(patch(TH0, th, 0, SLOT, 16, 6, .05), copperM, false);
    const leafBack = new T.Mesh(patch(TH0, th, -SLOT, SLOT, 16, 12, .0), copperM); leafBack.castShadow = true; leafBack.visible = false;   // (kept in case a leaf is hidden)
    const setSlot = k => { leafL.rotation.y = k * (SLOT * 2 + 2) * D2R; leafR.rotation.y = -k * (SLOT * 2 + 2) * D2R; };
    ctx.setSlot = setSlot; setSlot(0);
    // a collar ring on the wall top that does not turn
    { const col = new T.Mesh(new T.TorusGeometry(R + .02, .12, 8, 72), mat('basalt_wall', { repeat: [8, .2], color: '#a09580' })); col.rotation.x = Math.PI / 2; col.position.y = WALL_H - .12; scene.add(col); }
    const setDome = az => { S.domeAz = az; dome.rotation.y = -az * D2R; };
    ctx.setDome = setDome;
    ctx.slotPoint = () => { const p = dp(th * .62, 0).applyAxisAngle(new T.Vector3(0, 1, 0), -S.domeAz * D2R); return p; };

    // ---------- the sky: stars, patterns, the moon, a wanderer and the sun, all on one slowly turning sphere ----------
    const sky = new T.Group(); scene.add(sky); ctx.skyG = sky; const rnd = rng(42), SK = 60;
    const pole = dirOf(0, 52);
    ctx.pole = pole;
    { const N = 6000, pos = new Float32Array(N * 3), col = new Float32Array(N * 3);
      for (let i = 0; i < N; i++) { let d; if (i < 3600) { d = new T.Vector3(rnd() * 2 - 1, rnd() * 2 - 1, rnd() * 2 - 1); if (d.length() > 1 || d.length() < .1) { i--; continue; } d.normalize(); } else { // a faint milky band
          const a = rnd() * 360, e = (rnd() + rnd() + rnd() - 1.5) * 6; const bd = dirOf(a, 0); const up = new T.Vector3(.5, .8, -.3).normalize(); const ax = bd.clone().cross(up).normalize(); d = bd.clone().applyAxisAngle(ax, 0).multiplyScalar(Math.cos(e * D2R)).addScaledVector(up, 0); const tilt = new T.Vector3(.3, 1, .2).normalize(); d = dirOf(a, 0).applyAxisAngle(new T.Vector3(1, 0, .3).normalize(), 1.0 + e * D2R * 1.3); }
        pos.set([d.x * SK, d.y * SK, d.z * SK], i * 3); const b = (.5 + Math.pow(rnd(), 3) * .9) * 1.5, w = rnd(); col.set([b * (.85 + w * .15), b * (.9 + w * .1), b], i * 3); }
      const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(pos, 3)); g.setAttribute('color', new T.BufferAttribute(col, 3));
      ctx.starMat = new T.PointsMaterial({ size: 2.4, vertexColors: true, sizeAttenuation: false, transparent: true, opacity: 1, depthWrite: false, map: ctx.softDot }); const pts = new T.Points(g, ctx.starMat); pts.frustumCulled = false; sky.add(pts); ctx.stars = pts; }
    // the six patterns: stars plus (hidden) lines
    ctx.conLines = new T.Group(); sky.add(ctx.conLines);
    { const pos = [], col = [], lp = []; CONS.forEach(c => { c.dirs = c.pts.map(p => conStar(c, p)); c.dirs.forEach(d => { pos.push(d.x * SK, d.y * SK, d.z * SK); col.push(1, .96, .85); }); c.lines.forEach(l => { const a = c.dirs[l[0]], b = c.dirs[l[1]]; lp.push(a.x * SK, a.y * SK, a.z * SK, b.x * SK, b.y * SK, b.z * SK); }); c.center = dirOf(c.az, c.alt); });
      const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.setAttribute('color', new T.Float32BufferAttribute(col, 3));
      ctx.starMat2 = new T.PointsMaterial({ size: 4.2, vertexColors: true, sizeAttenuation: false, transparent: true, depthWrite: false, map: ctx.softDot }); const p2 = new T.Points(g, ctx.starMat2); p2.frustumCulled = false; sky.add(p2);
      const lg = new T.BufferGeometry(); lg.setAttribute('position', new T.Float32BufferAttribute(lp, 3)); ctx.conLineMat = new T.LineBasicMaterial({ color: '#9fb8e8', transparent: true, opacity: 0 }); const ls = new T.LineSegments(lg, ctx.conLineMat); ls.frustumCulled = false; ctx.conLines.add(ls); }
    function discTex(kind) { const c = document.createElement('canvas'); c.width = c.height = 128; const g = c.getContext('2d');
      if (kind === 'moon') { const gr = g.createRadialGradient(64, 64, 20, 64, 64, 64); gr.addColorStop(0, 'rgba(255,248,225,1)'); gr.addColorStop(.5, 'rgba(255,244,215,.95)'); gr.addColorStop(.52, 'rgba(255,244,215,.25)'); gr.addColorStop(1, 'rgba(255,244,215,0)'); g.fillStyle = gr; g.fillRect(0, 0, 128, 128); g.fillStyle = 'rgba(150,140,120,.35)'; [[50, 52, 8], [74, 60, 11], [62, 80, 6], [82, 44, 5]].forEach(([x, y, r]) => { g.beginPath(); g.arc(x, y, r, 0, 7); g.fill(); }); g.globalCompositeOperation = 'destination-out'; g.beginPath(); g.arc(88, 56, 40, 0, 7); g.fill(); }
      else if (kind === 'sun') { const gr = g.createRadialGradient(64, 64, 0, 64, 64, 64); gr.addColorStop(0, '#fff'); gr.addColorStop(.18, '#fff6d0'); gr.addColorStop(.3, 'rgba(255,230,160,.5)'); gr.addColorStop(1, 'rgba(255,220,140,0)'); g.fillStyle = gr; g.fillRect(0, 0, 128, 128); }
      else { const gr = g.createRadialGradient(64, 64, 0, 64, 64, 64); gr.addColorStop(0, '#ffeedd'); gr.addColorStop(.12, '#ffc088'); gr.addColorStop(.3, 'rgba(255,170,110,.25)'); gr.addColorStop(1, 'rgba(255,170,110,0)'); g.fillStyle = gr; g.fillRect(0, 0, 128, 128); }
      return new T.CanvasTexture(c); }
    const spr = (kind, size, az, alt) => { const m = new T.Sprite(new T.SpriteMaterial({ map: discTex(kind), transparent: true, depthWrite: false, fog: false })); const d = dirOf(az, alt); m.position.set(d.x * (SK - 2), d.y * (SK - 2), d.z * (SK - 2)); m.scale.setScalar(size); sky.add(m); return m; };
    ctx.moon = spr('moon', 9, 135, 36); ctx.wander = spr('planet', 4, 222, 27); ctx.sunSpr = spr('sun', 20, 160, 46);
    ctx.moonDir = dirOf(135, 36); ctx.sunDir = dirOf(160, 46);
    // a calm sea far below the horizon so the portholes have a horizon
    const sea = new T.Mesh(new T.CircleGeometry(140, 40), new T.MeshBasicMaterial({ color: '#0b1c2e' })); sea.rotation.x = -Math.PI / 2; sea.position.y = -14; scene.add(sea); ctx.sea = sea;

    // ---------- the telescope ----------
    const scope = new T.Group(); scene.add(scope); ctx.scope = scope; scope.position.copy(PIVOT).setY(0);
    const pier = new T.Mesh(new T.CylinderGeometry(.16, .24, 1.2, 14), mat('cast_iron', { repeat: [1, 1], metal: .3, color: '#c8c8c8', rough: .6 })); pier.position.y = .6; pier.castShadow = true; scope.add(pier);
    const capP = new T.Mesh(new T.CylinderGeometry(.22, .16, .1, 14), brassM); capP.position.y = 1.25; scope.add(capP);
    const fork = new T.Mesh(new T.BoxGeometry(.4, .3, .1), brassM); fork.position.y = 1.35; scope.add(fork);
    const tube = new T.Group(); tube.position.y = PIVOT.y; scope.add(tube); ctx.tube = tube; tube.rotation.order = 'YXZ';
    { const body = new T.Mesh(new T.CylinderGeometry(.14, .14, 2.0, 24), mat('brass_aged', { repeat: [4, 1], metal: .95, rough: .3 })); body.rotation.x = Math.PI / 2; body.position.z = .35; body.castShadow = true; tube.add(body);
      [-.2, .5, 1.2].forEach(z => { const r = new T.Mesh(new T.TorusGeometry(.145, .018, 6, 24), brassM); r.position.z = z; tube.add(r); });
      const dew = new T.Mesh(new T.CylinderGeometry(.17, .14, .3, 24, 1, true), mat('copper_hammered', { repeat: [3, 1], metal: .9, side: T.DoubleSide })); dew.rotation.x = Math.PI / 2; dew.position.z = 1.5; tube.add(dew);
      const lens = new T.Mesh(new T.CircleGeometry(.135, 20), K.glassMat('#9ab8ff', .5)); lens.position.z = 1.35; tube.add(lens);
      const ep = new T.Mesh(new T.CylinderGeometry(.04, .05, .22, 12), brassM); ep.rotation.x = Math.PI / 2; ep.position.z = -.78; tube.add(ep);
      const fnd = new T.Mesh(new T.CylinderGeometry(.04, .04, .6, 10), brassM); fnd.rotation.x = Math.PI / 2; fnd.position.set(0, .22, .3); tube.add(fnd);
      const cw = new T.Mesh(new T.SphereGeometry(.11, 12, 8), ironM); cw.position.z = -.55; cw.position.y = -.2; tube.add(cw); }
    ctx.collide(0, -1.3, .45);
    ctx.interact(scope, { label: () => S.slot > .6 ? 'Look through the great telescope' : 'Look through the telescope (the dome slot is shut)', range: 3.4, fn: c => enterEye() });
    const aim = () => { // aim the tube at the open slot, plus the little nudges made at the eyepiece
      const sp = ctx.slotPoint().clone(), v = sp.sub(PIVOT.clone()); const az0 = (Math.atan2(v.x, -v.z) / D2R + 360) % 360, alt0 = Math.atan2(v.y, Math.hypot(v.x, v.z)) / D2R;
      const open = S.slot; const az = az0 + S.off.az, alt = lerp(8, alt0, open) + S.off.alt * open; ctx.aimAz = az; ctx.aimAlt = alt;
      tube.rotation.set(-alt * D2R, Math.PI - az * D2R, 0); };
    ctx.aim = aim;

    // ---------- the eyepiece view ----------
    const navEl = document.getElementById('nav'); const leave = document.createElement('button'); leave.className = 'btn'; leave.textContent = '◎ Leave the eyepiece'; leave.style.display = 'none'; leave.onclick = e => { e.stopPropagation(); exitEye(); }; navEl.insertBefore(leave, navEl.firstChild); ctx.leaveBtn = leave;
    function enterEye() { if (S.eyepiece) return; S.eyepiece = true; ctx.player.lock = { still: true, look: false }; scope.visible = false; ctx.eye.classList.add('on'); ctx.eyeInfo.style.display = 'block'; leave.style.display = ''; ctx.fov = 14; ctx.toast('Drag to nudge the telescope. E, Esc or the button to look away.'); ctx.sfx('foley/drawer_open', { volume: .3, rate: 1.5 }); }
    function exitEye() { if (!S.eyepiece) return; S.eyepiece = false; ctx.player.lock = null; scope.visible = true; ctx.eye.classList.remove('on'); ctx.eyeInfo.style.display = 'none'; leave.style.display = 'none'; ctx.fov = 70; }
    ctx.enterEye = enterEye; ctx.exitEye = exitEye;

    // ---------- the dome crank and the shutter handle (east) ----------
    const crank = new T.Group(); { const box = new T.Mesh(new T.BoxGeometry(.5, .6, .22), ironM); box.position.z = -.05; crank.add(box); const wheel = new T.Group(); const rim = new T.Mesh(new T.TorusGeometry(.2, .025, 6, 22), brassM); wheel.add(rim); for (let i = 0; i < 6; i++) { const sp = new T.Mesh(new T.BoxGeometry(.4, .02, .02), brassM); sp.rotation.z = i * Math.PI / 6; wheel.add(sp); } const knob = new T.Mesh(new T.SphereGeometry(.035, 8, 6), oakM); knob.position.set(.2, 0, .04); wheel.add(knob); wheel.position.z = .1; crank.add(wheel); crank.userData.wheel = wheel;
      const a = 88, [x, z] = polar(a, R - .12); crank.position.set(x, 1.15, z); crank.rotation.y = -a * D2R; scene.add(crank);
      const lab = K.sign('DOME', { w: .3, px: 192, py: 64, font: 'bold 30px Georgia', bg: '#2a2218', fg: '#e8d098' }); lab.position.set(0, .4, .0); crank.add(lab);
      ctx.interact(crank, { label: 'Turn the dome crank', fn: c => { S.domeTarget = (S.domeTarget + 90) % 360; const from = S.domeAz, to = from + 90; c.sfx('foley/rocking_chair_creak_', { variants: 3, volume: .5 }); c.sfx('castle/beam_creak_1', { volume: .4 });
        c.anim(3.2, k => { setDome((from + (to - from) * c.ease(k)) % 360); crank.userData.wheel.rotation.z = -k * 12; }); c.toast('The crank bites. Far overhead the whole dome turns, grinding on its rail.'); } }); }
    const lever = new T.Group(); { const plate = new T.Mesh(new T.BoxGeometry(.2, .5, .06), ironM); lever.add(plate); const arm = new T.Mesh(new T.BoxGeometry(.03, .34, .03), brassM); arm.position.y = .12; lever.add(arm); const kn = new T.Mesh(new T.SphereGeometry(.04, 8, 6), brassM); kn.position.y = .3; arm.add(kn); lever.userData.arm = arm; arm.rotation.z = .5; arm.position.y = 0; arm.geometry.translate(0, .17, 0);
      const a = 100, [x, z] = polar(a, R - .1); lever.position.set(x, 1.25, z); lever.rotation.y = -a * D2R; scene.add(lever);
      ctx.interact(lever, { label: () => S.slotOpen ? 'Close the dome slot' : 'Open the dome slot', fn: c => { S.slotOpen = !S.slotOpen; const from = S.slot, to = S.slotOpen ? 1 : 0; c.sfx('foley/drawer_open', { volume: .6, rate: .6 });
        c.anim(2.6, k => { S.slot = c.lerp(from, to, c.ease(k)); setSlot(S.slot); lever.userData.arm.rotation.z = c.lerp(.5, -.5, S.slot); }); c.toast(S.slotOpen ? 'The shutters part. A strip of ' + (S.night ? 'sky and stars' : 'blue sky') + ' appears overhead, and the telescope swings to meet it.' : 'The shutters slide shut with a long copper sigh.'); } }); }
    ctx.crankG = crank;

    // ---------- the orrery ----------
    const orrery = new T.Group(); ctx.orrery = orrery; { const [x, z] = [1.8, 1.7]; orrery.position.set(x, 0, z);
      const base = new T.Mesh(new T.CylinderGeometry(.55, .62, .5, 24), mat('basalt_wall', { repeat: [1.5, .3], color: '#d0c8b4', normal: .4 })); base.position.y = .25; base.castShadow = base.receiveShadow = true; orrery.add(base);
      const top = new T.Mesh(new T.CylinderGeometry(.5, .55, .5, 24), darkM); top.position.y = .75; top.castShadow = true; orrery.add(top);
      const col = new T.Mesh(new T.CylinderGeometry(.05, .05, .5, 8), brassM); col.position.y = 1.25; orrery.add(col);
      const sun = new T.Mesh(new T.SphereGeometry(.12, 16, 12), new T.MeshStandardMaterial({ color: '#ffd070', emissive: '#ff9a20', emissiveIntensity: 1.2 })); sun.position.y = 1.35; orrery.add(sun); ctx.oSun = sun;
      ctx.oPlanets = [[.2, '#c8a070', 1.6, .03], [.32, '#e8d8a0', 1.1, .04], [.46, '#4a8ae0', .8, .045], [.58, '#e0603a', .6, .04], [.74, '#d8b080', .35, .07], [.9, '#c0d8e8', .22, .06]].map(([r, c, w, sz], i) => {
        const arm = new T.Group(); arm.position.y = 1.35 - .04 * (i % 3); const bar = new T.Mesh(new T.CylinderGeometry(.006, .006, r, 5), brassM); bar.rotation.z = Math.PI / 2; bar.position.x = r / 2; arm.add(bar);
        const ring = new T.Mesh(new T.TorusGeometry(r, .003, 4, 48), brassM); ring.rotation.x = Math.PI / 2; ring.material = new T.MeshBasicMaterial({ color: '#b89850', transparent: true, opacity: .3 }); ring.position.y = arm.position.y; orrery.add(ring);
        const pl = new T.Mesh(new T.SphereGeometry(sz, 12, 8), new T.MeshStandardMaterial({ color: c, roughness: .4, metalness: .3 })); pl.position.x = r; arm.add(pl); if (i === 2) { const mo = new T.Mesh(new T.SphereGeometry(.014, 8, 6), flat('#ddd')); mo.position.set(r + .08, 0, 0); arm.add(mo); arm.userData.moon = mo; } arm.userData.w = w; orrery.add(arm); return arm; });
      // the dial: a brass ring of six little signs around the plinth, with a pointer
      const dial = new T.Group(); dial.position.y = .52; orrery.add(dial); ctx.oDial = dial;
      const ringD = new T.Mesh(new T.TorusGeometry(.53, .02, 6, 40), brassM); ringD.rotation.x = Math.PI / 2; dial.add(ringD);
      CONS.forEach((c, i) => { const a = i / 6 * Math.PI * 2; const s = K.sign(c.n.replace('the ', ''), { w: .2, px: 160, py: 64, font: 'bold 26px Georgia', bg: '#2a2218', fg: '#e8d098', border: false }); s.position.set(Math.sin(a) * .56, 0, Math.cos(a) * .56); s.rotation.y = a; dial.add(s); });
      const ptr = new T.Mesh(new T.ConeGeometry(.04, .12, 6), new T.MeshStandardMaterial({ color: '#c43a3a', emissive: '#400808' })); ptr.position.set(0, .6, .6); ptr.rotation.x = Math.PI / 2; ptr.rotation.z = 0; orrery.add(ptr); ctx.oPtr = ptr; ptr.position.set(0, .85, .64); ptr.rotation.set(Math.PI / 2, 0, 0);
      scene.add(orrery); ctx.collide(x, z, .7);
      const lab = () => 'Turn the orrery’s dial (now: ' + CONS[S.dial].n + ')';
      ctx.interact(orrery, { label: lab, fn: c => { S.dial = (S.dial + 1) % 6; c.sfx('foley/drawer_open', { volume: .3, rate: 2.2 }); const target = -S.dial / 6 * Math.PI * 2, from = dial.rotation.y;
        let d = target - from; while (d > Math.PI) d -= Math.PI * 2; while (d < -Math.PI) d += Math.PI * 2; c.anim(.6, k => { dial.rotation.y = from + d * c.ease(k); }, () => { checkOrrery(); }); c.toast('Click. The dial turns to ' + CONS[S.dial].n + '.'); } });
      dial.rotation.y = -S.dial / 6 * Math.PI * 2;
    }

    // ---------- the hidden star map: unrolls from a tube on the wall once the orrery is set to tonight's pattern ----------
    function mapTexture() { const c = document.createElement('canvas'); c.width = 768; c.height = 512; const g = c.getContext('2d'); g.fillStyle = '#e4d0a0'; g.fillRect(0, 0, 768, 512);
      const gr = g.createRadialGradient(384, 256, 120, 384, 256, 420); gr.addColorStop(0, 'rgba(255,240,200,0)'); gr.addColorStop(1, 'rgba(120,80,30,.45)'); g.fillStyle = gr; g.fillRect(0, 0, 768, 512);
      g.strokeStyle = '#4a3418'; g.lineWidth = 4; g.strokeRect(12, 12, 744, 488); g.lineWidth = 1.5; g.strokeRect(22, 22, 724, 468);
      g.fillStyle = '#3a2810'; g.font = 'italic 30px Georgia'; g.textAlign = 'center'; g.fillText('A Chart of the Wrenhaven Sky', 384, 62);
      const cx = 250, cyy = 290, rad = 190; g.strokeStyle = 'rgba(70,50,20,.6)'; [1, .66, .33].forEach(f => { g.beginPath(); g.arc(cx, cyy, rad * f, 0, 7); g.stroke(); });
      const P = (az, alt) => { const a = az * D2R, r = (90 - alt) / 90 * rad; return [cx + Math.sin(a) * r, cyy - Math.cos(a) * r]; };
      g.font = 'italic 18px Georgia'; g.fillStyle = '#3a2810'; CONS.forEach(c => { g.strokeStyle = '#5a3a14'; g.lineWidth = 2; c.lines.forEach(l => { const a = P(c.az + c.pts[l[0]][0], c.alt + c.pts[l[0]][1]), b = P(c.az + c.pts[l[1]][0], c.alt + c.pts[l[1]][1]); g.beginPath(); g.moveTo(...a); g.lineTo(...b); g.stroke(); });
        c.pts.forEach(p => { const q = P(c.az + p[0], c.alt + p[1]); g.beginPath(); g.arc(q[0], q[1], 3.2, 0, 7); g.fillStyle = '#2a1a08'; g.fill(); }); const lp = P(c.az, c.alt - 11); g.fillStyle = '#3a2810'; g.fillText(c.n, lp[0], lp[1]); });
      g.textAlign = 'left'; g.font = 'italic 20px Georgia'; g.fillStyle = '#3a2810'; ['Where the Heron wheels,', 'follow its beak down to the sea.', 'Under the lamp that never goes out,', 'the Wren keeps a door.', '', '— J.W.'].forEach((t, i) => g.fillText(t, 480, 150 + i * 30));
      g.strokeStyle = '#a02020'; g.lineWidth = 3; g.setLineDash([6, 6]); const h = P(0, 57), x2 = [650, 400]; g.beginPath(); g.moveTo(...h); g.quadraticCurveTo(450, 300, x2[0], x2[1]); g.stroke(); g.setLineDash([]); g.beginPath(); g.moveTo(x2[0] - 12, x2[1] - 12); g.lineTo(x2[0] + 12, x2[1] + 12); g.moveTo(x2[0] + 12, x2[1] - 12); g.lineTo(x2[0] - 12, x2[1] + 12); g.stroke();
      g.font = 'bold 16px Georgia'; g.fillStyle = '#a02020'; g.fillText('X', x2[0] + 16, x2[1] + 6);
      const t = new T.CanvasTexture(c); t.encoding = T.sRGBEncoding; t.anisotropy = 4; return t; }
    const mapG = new T.Group(); { const a = 345, [x, z] = polar(a, R - .06); mapG.position.set(x, 2.1, z); mapG.rotation.y = -a * D2R; scene.add(mapG);
      const rod = new T.Mesh(new T.CylinderGeometry(.03, .03, 1.7, 8), brassM); rod.rotation.z = Math.PI / 2; rod.position.y = .6; mapG.add(rod);
      const roll = new T.Mesh(new T.CylinderGeometry(.05, .05, 1.5, 12), flat('#d8c490', { rough: 1 })); roll.rotation.z = Math.PI / 2; roll.position.y = .6; mapG.add(roll); mapG.userData.roll = roll;
      const sheet = new T.Mesh(new T.PlaneGeometry(1.5, 1.0), new T.MeshStandardMaterial({ map: mapTexture(), roughness: .95, side: T.DoubleSide })); sheet.geometry.translate(0, -.5, 0); sheet.position.set(0, .6, .03); sheet.scale.y = .02; mapG.add(sheet); mapG.userData.sheet = sheet; mapG.visible = true; ctx.mapG = mapG;
      ctx.mapRec = ctx.interact(sheet, { label: 'Read the star map', range: 3.6, fn: c => c.read('The hidden chart', '<p>A chart of the Wrenhaven sky, in Juniper’s tidy hand. Six patterns, with the Heron circled. A dotted line leaves its beak and runs off the edge of the tower toward the sea, ending in a small red X.</p><p><i>“Where the Heron wheels, follow its beak down to the sea. Under the lamp that never goes out, the Wren keeps a door.”</i></p>') }); ctx.mapRec.off = true; }
    function checkOrrery() { if (S.solved) return; if (S.dial === TONIGHT) { S.solved = true; ctx.sfx('candle/wick_catch', { volume: .8 }); ctx.sfx('castle/clock_tick', { volume: .6 });
        ctx.anim(1.0, k => { S.align = k; }, () => { ctx.anim(2.6, k => { mapG.userData.sheet.scale.y = .02 + ctx.ease(k) * .98; mapG.userData.roll.position.y = .6 - ctx.ease(k) * 0; }, () => { ctx.mapRec.off = false; ctx.secret('star-map', 'tonight’s pattern aligned the orrery, and a hidden star map unrolled by the wall.'); }); }); } }
    ctx.checkOrrery = checkOrrery;

    // ---------- cushion nest in the middle (west of the orrery) ----------
    const nest = new T.Group(); ctx.nest = nest; { const [nx, nz] = [-1.0, 1.5]; nest.position.set(nx, 0, nz);
      const rug = new T.Mesh(new T.CircleGeometry(1.9, 40), mat('rose_damask', { repeat: [2.4, 2.4], rough: 1, color: '#c8a8a0' })); rug.rotation.x = -Math.PI / 2; rug.position.y = .012; rug.receiveShadow = true; nest.add(rug);
      const mats = [mat('moss_velvet', { repeat: [1, 1], rough: .9 }), mat('rose_damask', { repeat: [.6, .6], rough: .9 }), mat('floral_jacquard', { repeat: [.6, .6], rough: .9 }), mat('linen', { repeat: [3, 3], rough: 1, color: '#e8dcc0' }), mat('knitted_fleece', { repeat: [.8, .8], rough: 1 })];
      const rn = rng(9); const list = nest.userData.cush = [];
      for (let i = 0; i < 12; i++) { const a = i / 12 * Math.PI * 2 + rn() * .4, r0 = i < 5 ? .25 : .55 + rn() * .2, r1 = 1.0 + rn() * .55; const c = new T.Mesh(new T.SphereGeometry(.38, 14, 10), mats[i % mats.length]); const s = .8 + rn() * .5; c.scale.set(s, .38, s * .9); c.rotation.y = rn() * 6; c.castShadow = c.receiveShadow = true; c.userData = { a, r0, r1, y0: .18 + (i < 5 ? .12 : 0), s }; nest.add(c); list.push(c); }
      scene.add(nest); }
    const setNest = k => nest.userData.cush.forEach(c => { const u = c.userData, r = lerp(u.r0, u.r1, k); c.position.set(Math.cos(u.a) * r, u.y0 - k * .05, Math.sin(u.a) * r); c.scale.set(u.s * (1 + k * .15), .38, u.s * .9 * (1 + k * .15)); }); setNest(0);
    ctx.interact(nest, { label: () => S.nest < .5 ? 'Spread the cushions into a nest' : (S.lying ? 'Sit up' : 'Lie back in the nest and watch the sky'), range: 3.4, fn: c => {
      if (S.nest < .5) { c.anim(1.4, k => { S.nestK = k; setNest(k); }, () => { S.nest = 1; }); S.nest = .6; c.sfx('foley/cloth_pillow_', { variants: 2, volume: .8 }); c.toast('You plump and spread the cushions. The pile blooms into a nest big enough for two.'); return; }
      if (!S.lying) { S.lying = true; c.player.lock = { eye: .5, look: true }; const to = { x: nest.position.x + .1, z: nest.position.z }; const f = { x: c.player.x, z: c.player.z }; c.anim(1.0, k => { c.player.x = c.lerp(f.x, to.x, k); c.player.z = c.lerp(f.z, to.z, k); c.player.pitch += (1.05 - c.player.pitch) * .1; }); c.sfx('foley/cloth_blanket_', { variants: 2, volume: .7 }); c.toast('You sink into the cushions. The dome is right there, and so is the sky. Move to stand again.'); }
      else standUp(); } });
    function standUp() { S.lying = false; S.seated = -1; ctx.player.lock = S.eyepiece ? ctx.player.lock : null; }
    ctx.standUp = standUp;

    // ---------- chart table (NW), with the log ----------
    const table = new T.Group(); { const top = new T.Mesh(new T.BoxGeometry(1.45, .06, .9), oakM); top.position.y = .92; top.castShadow = top.receiveShadow = true; table.add(top);
      [[-.65, -.38], [.65, -.38], [-.65, .38], [.65, .38]].forEach(([x, z]) => { const l = new T.Mesh(new T.BoxGeometry(.08, .92, .08), darkM); l.position.set(x, .46, z); table.add(l); });
      const chart = new T.Mesh(new T.PlaneGeometry(.9, .6), new T.MeshStandardMaterial({ map: (function () { const c = document.createElement('canvas'); c.width = 512; c.height = 340; const g = c.getContext('2d'); g.fillStyle = '#e8d6a8'; g.fillRect(0, 0, 512, 340); g.strokeStyle = '#6a4a20'; g.lineWidth = 2; g.beginPath(); g.arc(256, 170, 130, 0, 7); g.stroke(); g.beginPath(); g.arc(256, 170, 70, 0, 7); g.stroke(); g.fillStyle = '#4a3418'; g.font = 'italic 22px Georgia'; g.fillText('Tonight: the Heron', 160, 40); g.font = '16px Georgia'; g.fillText('N', 250, 36); for (let i = 0; i < 40; i++) { g.fillRect(100 + Math.random() * 300, 60 + Math.random() * 220, 2.5, 2.5); } const t = new T.CanvasTexture(c); t.encoding = T.sRGBEncoding; return t; })(), roughness: .95 })); chart.rotation.x = -Math.PI / 2; chart.position.set(-.1, .955, 0); chart.rotation.z = .1; table.add(chart);
      const lamp = new T.Group(); const lb = new T.Mesh(new T.CylinderGeometry(.07, .09, .04, 10), brassM); lamp.add(lb); const gl = new T.Mesh(new T.SphereGeometry(.08, 10, 8), new T.MeshBasicMaterial({ color: '#ffd6a0' })); gl.position.y = .12; lamp.add(gl); lamp.position.set(.5, .96, -.25); table.add(lamp); ctx.tableGlow = gl;
      const ink = new T.Mesh(new T.CylinderGeometry(.035, .04, .06, 8), flat('#111')); ink.position.set(.52, .98, .2); table.add(ink);
      const div = new T.Mesh(new T.TorusGeometry(.05, .008, 4, 12, Math.PI), brassM); div.position.set(.2, .98, .3); div.rotation.x = Math.PI / 2; table.add(div);
      const rack = new T.Mesh(new T.BoxGeometry(.9, .06, .3), darkM); rack.position.set(0, .35, 0); table.add(rack); for (let i = 0; i < 6; i++) { const r = new T.Mesh(new T.CylinderGeometry(.03, .03, .8, 8), flat(['#e4d0a0', '#d8c090', '#e8dcb8'][i % 3], { rough: 1 })); r.rotation.z = Math.PI / 2; r.position.set(0, .42 + (i % 2) * .05, -.1 + i * .04); table.add(r); }
    }
    { const a = 314, [x, z] = polar(a, 3.1); table.position.set(x, 0, z); table.rotation.y = -a * D2R; scene.add(table); ctx.collide(x, z, .85);
      ctx.interact(table, { label: 'Read the observing log', fn: c => { c.sfx('paper/page_turn_', { variants: 3 }); c.read('Observing log, Star Tower', `<p><b>Tonight:</b> the Heron, wheeling low around the pole, north, about 57° up. Slot to the north, please, and a slow hand on the eyepiece.</p><p>The Heron never sets. The others come and go: the Kettle in the east, the Lantern south, the Teacup in the west, the Owl high in the north-east, the Wren low in the north-west.</p><p><i>Orrery: set the dial to whatever the sky is doing. It likes to be told.</i></p>`); } }); }

    // ---------- stove (NE) ----------
    const stove = new T.Group(); { const body = new T.Mesh(new T.CylinderGeometry(.24, .28, .9, 16), mat('cast_iron', { repeat: [1, 1], metal: .7, color: '#aaa' })); body.position.y = .55; body.castShadow = true; stove.add(body); [0, 2.1, 4.2].forEach(a => { const l = new T.Mesh(new T.CylinderGeometry(.02, .02, .12, 5), ironM); l.position.set(Math.cos(a) * .2, .06, Math.sin(a) * .2); stove.add(l); });
      const pipe = new T.Mesh(new T.CylinderGeometry(.05, .05, 3, 8), mat('copper_hammered', { repeat: [.3, 2], metal: .9 })); pipe.position.y = 2.5; stove.add(pipe);
      const door = new T.Mesh(new T.PlaneGeometry(.14, .12), new T.MeshBasicMaterial({ color: '#ff8a30' })); door.position.set(0, .5, .29); stove.add(door); stove.userData.door = door;
      const kettle = new T.Mesh(K.lathe([[.001, 0], [.12, 0], [.14, .08], [.1, .17], [.05, .2], [.001, .2]].map(p => p), mat('copper_hammered', { repeat: [.5, .5], metal: .95 }), 14).geometry, mat('copper_hammered', { repeat: [.5, .5], metal: .95 })); kettle.position.y = 1.0; kettle.castShadow = true; stove.add(kettle);
      stove.userData.steam = K.puffs(ctx, 14, { size: .35, rise: 1.2, color: '#fff', opacity: .16, spread: .1, speed: .2 }); stove.userData.steam.userData.base.set(0, 1.3, .0); stove.add(stove.userData.steam);
      const li = new T.PointLight('#ff9a50', .8, 5, 1.8); li.position.set(0, .6, .5); stove.add(li); stove.userData.li = li; }
    { const a = 36, [x, z] = polar(a, 3.5); stove.position.set(x, 0, z); stove.rotation.y = -a * D2R; scene.add(stove); ctx.stove = stove; ctx.collide(x, z, .4);
      ctx.interact(stove, { label: 'Put the kettle on', fn: c => { S.tea = 5; c.sfx('tea/kettle_boil_whistle', { volume: .6 }); c.sfx('fire/log_settle', { volume: .5 }); c.toast('The kettle begins to tick, then to hum. By the time you’ve found two cups it is whistling a tune you almost recognise.'); } }); }

    // ---------- chalkboard on an easel (SE) for day lessons ----------
    const board = new T.Group(); { const c = document.createElement('canvas'); c.width = 512; c.height = 340; const g = c.getContext('2d'); g.fillStyle = '#25302c'; g.fillRect(0, 0, 512, 340); g.strokeStyle = 'rgba(240,240,230,.85)'; g.fillStyle = 'rgba(240,240,230,.9)'; g.lineWidth = 3; g.font = 'italic 28px Georgia'; g.fillText('Lesson Three: Why the moon follows you home', 20, 44); g.beginPath(); g.arc(120, 190, 30, 0, 7); g.stroke(); g.beginPath(); g.ellipse(120, 190, 80, 80, 0, 0, 7); g.stroke(); g.beginPath(); g.arc(230, 110, 10, 0, 7); g.fill(); g.font = '20px Georgia'; g.fillText('earth', 95, 195); g.fillText('moon', 200, 100); g.fillText('you', 330, 240); g.beginPath(); g.moveTo(360, 250); g.lineTo(240, 210); g.lineTo(230, 120); g.stroke(); g.fillText('(it is shy)', 260, 300); g.beginPath(); g.arc(400, 120, 40, 0.5, 5.6); g.stroke(); g.font = '18px Georgia'; g.fillText('tides ~ teacups', 340, 190);
      const t = new T.CanvasTexture(c); t.encoding = T.sRGBEncoding; t.anisotropy = 4; const bd = new T.Mesh(new T.PlaneGeometry(1.2, .8), new T.MeshStandardMaterial({ map: t, roughness: .9 })); bd.position.set(0, 1.2, .04); board.add(bd);
      const fr = new T.Mesh(new T.BoxGeometry(1.3, .9, .05), darkM); fr.position.set(0, 1.2, 0); board.add(fr); [-.5, .5].forEach(x => { const l = new T.Mesh(new T.CylinderGeometry(.025, .025, 1.7, 6), darkM); l.position.set(x, .85, -.15); l.rotation.x = .12; board.add(l); }); const tr = new T.Mesh(new T.BoxGeometry(1.2, .03, .06), darkM); tr.position.set(0, .72, .06); board.add(tr);
      const a = 130, [x, z] = polar(a, 3.6); board.position.set(x, 0, z); board.rotation.y = -a * D2R; scene.add(board); ctx.collide(x, z, .6);
      ctx.interact(board, { label: 'Read the chalkboard', fn: c => c.read('Lesson Three', '<p><i>Why the moon follows you home.</i></p><p>Because it is very far away, and you are very small, and the sky is generous about such things. Also because it’s shy and likes the company. (Tides are an unrelated matter and involve teacups.)</p><p><small>— chalked by Juniper Wren</small></p>') }); }


    // ---------- tall south window, a stone window seat for two beneath it ----------
    { const [x, z] = polar(180, R + .02), g = new T.Group(); g.position.set(x, 0, z); g.rotation.y = -180 * D2R;
      const gl = new T.Mesh(new T.PlaneGeometry(.9, 1.65), K.glassMat('#cfe0f0', .14)); gl.position.set(0, 1.775, -.05); g.add(gl);
      [[0, .95, 1.0, .07], [0, 2.6, 1.0, .07], [-.46, 1.775, .07, 1.7], [.46, 1.775, .07, 1.7], [0, 1.775, .03, 1.65], [0, 1.78, .9, .03]].forEach(([bx, by, bw, bh]) => { const b = new T.Mesh(new T.BoxGeometry(bw, bh, .08), brassM); b.position.set(bx, by, -.04); g.add(b); });
      scene.add(g); }
    const ws = { n: 11, a0: 156, a1: 204, r: R - .33 }; const stoneM = flat('#8d8671', { rough: .92 }), padM = flat('#5a2f3a', { rough: .95 }), quiltM = flat('#2f4a5c', { rough: 1 });
    const seatBase = new T.Group(); scene.add(seatBase);
    for (let i = 0; i < ws.n; i++) { const a = lerp(ws.a0, ws.a1, i / (ws.n - 1)), [x, z] = polar(a, ws.r); const b = new T.Mesh(new T.BoxGeometry(.5, .44, .56), stoneM); b.position.set(x, .22, z); b.rotation.y = -a * D2R; b.castShadow = b.receiveShadow = true; seatBase.add(b); if (i % 2 === 0) ctx.collide(x, z, .32); }
    const sitters = [];
    function sit(i, x, z, yawDeg, pitchDeg, msg) { const P = ctx.player; if (S.seated === i) { standUp(); return; }
      if (S.eyepiece) ctx.exitEye(); S.lying = false; S.seated = i; P.lock = { eye: .98, look: true };
      const f = { x: P.x, z: P.z, yaw: P.yaw, pitch: P.pitch }, ty = yawDeg * D2R, dy = ((ty - f.yaw + Math.PI * 3) % (Math.PI * 2)) - Math.PI;
      ctx.anim(.9, k => { const e = ctx.ease(k); P.x = lerp(f.x, x, e); P.z = lerp(f.z, z, e); P.yaw = f.yaw + dy * e; P.pitch = lerp(f.pitch, pitchDeg * D2R, e); });
      ctx.sfx('foley/cloth_blanket_', { variants: 2, volume: .6 }); ctx.toast(msg); }
    [0, 1].forEach(i => { const a = i ? 186 : 174, [x, z] = polar(a, ws.r), [sx, sz] = polar(a, ws.r - .62), g = new T.Group();
      const pad = new T.Mesh(new T.BoxGeometry(.62, .09, .5), padM); pad.position.set(0, .485, 0); pad.castShadow = true; g.add(pad);
      const pil = new T.Mesh(new T.SphereGeometry(.2, 12, 8), flat(i ? '#c89a3c' : '#7c9a8a', { rough: 1 })); pil.scale.set(1, .5, .8); pil.position.set(i ? .12 : -.12, .62, .12); g.add(pil);
      if (i) { const q = new T.Mesh(new T.BoxGeometry(.7, .06, .45), quiltM); q.position.set(-.5, .53, -.02); q.rotation.y = .12; g.add(q); }
      g.position.set(x, 0, z); g.rotation.y = -a * D2R; scene.add(g);
      ctx.interact(g, { label: () => S.seated === i ? 'Stand up from the window seat' : (i ? 'Sit on the window seat, under the quilt' : 'Sit on the window seat and stargaze'), range: 3.4,
        fn: () => sit(i, sx, sz, -a, 22, i ? 'Shoulder to shoulder on the cool stone, the quilt over your knees. The sky fills the tall window. Move to stand.' : 'The stone is cool, the cushion deep. Room beside you for someone. Move to stand.') }); });
    // a stool at the chart table and a velvet chair near the stove, both sittable
    { const [x, z] = polar(314, 2.2), g = new T.Group(); const top = new T.Mesh(new T.CylinderGeometry(.22, .22, .06, 16), darkM); top.position.y = .5; g.add(top);
      [0, 1, 2].forEach(k => { const l = new T.Mesh(new T.CylinderGeometry(.025, .03, .5, 6), darkM); l.position.set(Math.cos(k * 2.1) * .14, .25, Math.sin(k * 2.1) * .14); l.rotation.z = Math.cos(k * 2.1) * .12; l.rotation.x = -Math.sin(k * 2.1) * .12; g.add(l); });
      g.position.set(x, 0, z); scene.add(g); ctx.collide(x, z, .24);
      ctx.interact(g, { label: () => S.seated === 2 ? 'Get off the stool' : 'Sit at the chart table', range: 3.2, fn: () => { const [tx, tz] = polar(314, 3.1); sit(2, x, z, Math.atan2(-(tx - x), -(tz - z)) / D2R, -18, 'You perch at the chart table, pencil within reach.'); } }); }
    { const [x, z] = polar(62, 3.25), g = new T.Group(), velM = flat('#7a2a30', { rough: .95 });
      const seat = new T.Mesh(new T.BoxGeometry(.78, .2, .72), velM); seat.position.y = .38; g.add(seat);
      const back = new T.Mesh(new T.BoxGeometry(.78, .62, .16), velM); back.position.set(0, .72, .28); g.add(back);
      [-.4, .4].forEach(sx => { const arm = new T.Mesh(new T.BoxGeometry(.14, .3, .66), velM); arm.position.set(sx, .55, 0); g.add(arm); });
      [[-.32, -.3], [.32, -.3], [-.32, .3], [.32, .3]].forEach(([lx, lz]) => { const l = new T.Mesh(new T.CylinderGeometry(.03, .03, .28, 6), darkM); l.position.set(lx, .14, lz); g.add(l); });
      g.traverse(m => { if (m.isMesh) m.castShadow = true; });
      const [fx, fz] = polar(36, 3.5); g.position.set(x, 0, z); g.rotation.y = Math.atan2(fx - x, fz - z) + Math.PI; scene.add(g); ctx.collide(x, z, .45);
      ctx.interact(g, { label: () => S.seated === 3 ? 'Get out of the armchair' : 'Sit in the velvet armchair by the stove', range: 3.2, fn: () => sit(3, x + (fx - x) * .08, z + (fz - z) * .08, Math.atan2(-(fx - x), -(fz - z)) / D2R, -8, 'The velvet is worn soft. The stove ticks and the copper hums overhead.') }); }
    // ---------- gold-leaf star charts painted on the wall ----------
    [[236, [0, 1]], [352, [2, 3]], [24, [4, 5]]].forEach(([a, ids]) => { const cv = document.createElement('canvas'); cv.width = cv.height = 512; const g = cv.getContext('2d');
      g.fillStyle = 'rgba(14,18,34,.88)'; g.fillRect(0, 0, 512, 512); g.strokeStyle = '#d8b25a'; g.fillStyle = '#e8c874'; g.lineWidth = 3; g.strokeRect(10, 10, 492, 492); g.lineWidth = 1.2; g.beginPath(); g.arc(256, 256, 214, 0, 7); g.stroke(); g.beginPath(); g.arc(256, 256, 150, 0, 7); g.stroke();
      for (let i = 0; i < 12; i++) { const th = i / 12 * 6.283; g.beginPath(); g.moveTo(256 + Math.cos(th) * 150, 256 + Math.sin(th) * 150); g.lineTo(256 + Math.cos(th) * 214, 256 + Math.sin(th) * 214); g.stroke(); }
      ids.forEach((id, k) => { const c = CONS[id], ox = 256 + (k ? 80 : -80), oy = 256 + (k ? 60 : -60), sc = 14; const P = c.pts.map(p => [ox + p[0] * sc, oy - p[1] * sc]); g.lineWidth = 1.6; c.lines.forEach(l => { g.beginPath(); g.moveTo(P[l[0]][0], P[l[0]][1]); g.lineTo(P[l[1]][0], P[l[1]][1]); g.stroke(); }); P.forEach(q => { g.beginPath(); g.arc(q[0], q[1], 4.5, 0, 7); g.fill(); }); g.font = 'italic 26px Georgia'; g.textAlign = 'center'; g.fillText(c.n, ox, oy + (k ? 120 : -100)); });
      for (let i = 0; i < 40; i++) { g.beginPath(); g.arc(30 + ((i * 97) % 450), 30 + ((i * 61) % 450), 1.2, 0, 7); g.fill(); }
      const tx = new T.CanvasTexture(cv); const m = new T.Mesh(new T.PlaneGeometry(1.25, 1.25), new T.MeshStandardMaterial({ map: tx, roughness: .5, metalness: .35, emissive: '#2a1e08', emissiveMap: tx, emissiveIntensity: .45 }));
      const [x, z] = polar(a, R - .03); m.position.set(x, 1.9, z); m.rotation.y = -a * D2R; scene.add(m);
      const fr = new T.Mesh(new T.BoxGeometry(1.34, 1.34, .04), brassM); fr.position.set(x, 1.9, z); fr.rotation.y = -a * D2R; fr.translateZ(-.025); scene.add(fr);
      ctx.interact(m, { label: 'Study the gold-leaf chart', range: 3.8, fn: c => c.read('A gold-leaf chart', '<p>Painted in gold leaf directly on the stone: ' + ids.map(i => CONS[i].n).join(' and ') + '. Someone has added a tiny extra star beside the second one, in pencil, and signed it with a heart.</p>') }); });
    // ---------- drizzle: fine streaks in the slot's wedge, turning with the dome (only seen when the slot is open) ----------
    { const N = 220, pos = new Float32Array(N * 6), seed = []; ctx.drizSeed = seed;
      for (let i = 0; i < N; i++) seed.push({ az: (rnd() * 2 - 1) * SLOT * .9, el: 8 + rnd() * 70, ph: rnd(), sp: .7 + rnd() * .5 });
      const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(pos, 3)); ctx.drizMat = new T.LineBasicMaterial({ color: '#b8c8e0', transparent: true, opacity: 0, depthWrite: false });
      const ls = new T.LineSegments(g, ctx.drizMat); ls.frustumCulled = false; dome.add(ls); ctx.drizzle = ls; }

    // ---------- lights ----------
    ctx.keyLight.intensity = 0; ctx.hemi.intensity = .3;
    const sunL = new T.DirectionalLight('#fff0d0', 1.6); sunL.castShadow = true; sunL.shadow.mapSize.set(2048, 2048); const sc = sunL.shadow.camera; sc.left = sc.bottom = -6; sc.right = sc.top = 6; sc.near = 5; sc.far = 90; sunL.shadow.bias = -.0008; scene.add(sunL, sunL.target); ctx.sunL = sunL;
    ctx.lamps = [];
    [[-1.9, -2.7], [2.6, 1.3], [-3, 1.1]].forEach(([x, z], i) => { const g = new T.Group(); const ch = new T.Mesh(new T.CylinderGeometry(.006, .006, 1.4, 4), ironM); ch.position.y = .7; g.add(ch); const cage = new T.Mesh(new T.CylinderGeometry(.1, .08, .22, 8, 1, true), brassM); g.add(cage); const fl = new T.Mesh(new T.SphereGeometry(.06, 8, 6), new T.MeshBasicMaterial({ color: '#ffd28a' })); g.add(fl); g.position.set(x, 2.75, z); scene.add(g); const li = new T.PointLight('#ffbf70', 0, 6.5, 1.8); li.position.set(x, 2.7, z); scene.add(li); ctx.lamps.push({ li, ph: i * 2 }); });

    setDome(0); S.domeTarget = 0; aim();
  },

  onKey(k, down, ctx) { const S = ctx.state; if (down && k === 'escape' && S.eyepiece) ctx.exitEye(); },
  onEscape(ctx) { ctx.exitEye && ctx.exitEye(); },
  beforeUse(ctx) { const S = ctx.state; if (S && S.eyepiece) { ctx.exitEye(); return true; } return false; },
  onLook(dx, dy, ctx) { const S = ctx.state; if (!S || !S.eyepiece) return; S.off.az = ctx.clamp(S.off.az - dx * .02, -9, 9) ; S.off.alt = ctx.clamp(S.off.alt - dy * .02, -7, 7); },

  onMood(id, ctx, quiet) {
    const S = ctx.state; S.night = id === 'night' || id === 'drizzle'; S.drizzle = id === 'drizzle';
    if (quiet) { S.sky = S.night ? 1 : 0; }
    ctx.toast(S.drizzle ? 'A light drizzle at night. The stars blur softly behind it, and the copper ticks.' : S.night ? 'Night. The lamps come up, and the sea goes quiet.' : 'A bright morning lesson: the portholes blaze and chalk dust floats in the light.');
  },

  update(dt, t, ctx) {
    const S = ctx.state; if (!S) return;
    S.sky += ((S.night ? 1 : 0) - S.sky) * Math.min(1, dt * 1.2); const n = S.sky; S.dz += ((S.drizzle ? 1 : 0) - S.dz) * Math.min(1, dt * 1.5); const dz = S.dz;
    // the sky turns slowly about the pole
    ctx.skyG.setRotationFromAxisAngle(ctx.pole, t * .0055);
    ctx.skyG.updateMatrixWorld(true);
    // background and light
    const bg = ctx.scene.background || (ctx.scene.background = new THREE.Color()); bg.setRGB(lerp(.6, .012, n) + .012 * dz, lerp(.78, .02, n) + .02 * dz, lerp(.95, .05, n) + .035 * dz);
    ctx.starMat.opacity = n * (1 - .4 * dz); ctx.starMat2.opacity = n * (1 - .25 * dz); ctx.conLineMat.opacity = S.solved && n > .5 ? .35 : 0;
    ctx.moon.material.opacity = lerp(.25, 1, n); ctx.wander.material.opacity = n; ctx.sunSpr.material.opacity = 1 - n;
    ctx.sea.material.color.setRGB(lerp(.22, .02, n), lerp(.45, .06, n), lerp(.62, .12, n));
    ctx.hemi.intensity = lerp(.62, .12, n); ctx.hemi.color.setRGB(lerp(.8, .3, n), lerp(.88, .38, n), lerp(1, .62, n)); ctx.hemi.groundColor.set('#6a5238');
    const dir = ctx.sunDir.clone().lerp(ctx.moonDir, n).normalize().applyMatrix4(new THREE.Matrix4().extractRotation(ctx.skyG.matrixWorld));
    ctx.sunL.position.copy(dir.clone().multiplyScalar(40)); ctx.sunL.target.position.set(0, 1, 0); ctx.sunL.color.setRGB(lerp(1, .55, n), lerp(.94, .66, n), lerp(.8, 1, n)); ctx.sunL.intensity = lerp(2.4, .75, n) * (dir.y > .02 ? 1 : 0);
    ctx.renderer.toneMappingExposure = lerp(.95, 1.3, n);
    ctx.lamps.forEach(l => { l.li.intensity = (.25 + n * 1.0) * (1 + Math.sin(t * 7 + l.ph) * .04); });
    ctx.tableGlow.material.color.setScalar(.5 + n * .5);
    // drizzle streaks fall through the open slot
    { const sd = ctx.drizSeed, pa = ctx.drizzle.geometry.attributes.position.array, rad = R + .1; ctx.drizMat.opacity = .5 * dz * Math.min(1, S.slot * 1.4); ctx.drizzle.visible = ctx.drizMat.opacity > .01;
      if (ctx.drizzle.visible) for (let i = 0; i < sd.length; i++) { const q = sd[i], ph = (t * q.sp * .5 + q.ph) % 1, e = q.el * D2R, hr = (rad * Math.cos(e)) * .96, top = WALL_H + Math.sin(e) * (H - WALL_H) * 1.1 + .0;
        const y = lerp(top, 0.4, ph), sc = y < WALL_H ? (ph > .35 ? 0 : 1) : 1; const az = q.az * D2R, x = Math.sin(az) * hr * Math.max(.15, (top - y) < 0 ? 1 : 1), zz = -Math.cos(az) * hr;
        pa.set([x, y, zz, x * 1.0, y - .35 * sc, zz], i * 6); } ctx.drizzle.geometry.attributes.position.needsUpdate = true; }
    // dome and telescope
    ctx.aim();
    // orrery
    ctx.oPlanets.forEach((a, i) => { a.rotation.y += dt * a.userData.w * (S.solved && S.align ? .0 : 1) * .5; if (S.solved && S.align) { a.rotation.y += (0 - (((a.rotation.y + Math.PI) % (Math.PI * 2)) - Math.PI)) * Math.min(1, dt * S.align * 2); } if (a.userData.moon) a.userData.moon.position.set(.2 + .06 * Math.cos(t * 3) + a.children[1].position.x, 0, .08 * Math.sin(t * 3)); });
    ctx.oSun.material.emissiveIntensity = 1 + Math.sin(t * 4) * .15;
    // stove
    S.tea = Math.max(0, S.tea - dt); ctx.stove.userData.steam.update(t, S.tea > 0 ? 1.6 : .3); ctx.stove.userData.li.intensity = .7 + Math.sin(t * 11) * .08 + n * .3;
    // the crank wheel keeps its last angle; nothing else to do
    // lying in the nest: stand up if you try to walk
    if ((S.lying || S.seated >= 0) && (ctx.keys['w'] || ctx.keys['a'] || ctx.keys['s'] || ctx.keys['d'] || ctx.keys['arrowup'] || ctx.keys['arrowdown'])) ctx.standUp();
    // eyepiece camera and what's in view
    if (S.eyepiece) {
      const d = new THREE.Vector3(); ctx.tube.getWorldDirection(d); const pivot = new THREE.Vector3(); ctx.tube.getWorldPosition(pivot);
      ctx.camera.position.copy(pivot).addScaledVector(d, -.5); ctx.camera.lookAt(pivot.clone().addScaledVector(d, 10));
      const alt = Math.asin(d.y) / D2R, az = (Math.atan2(d.x, -d.z) / D2R + 360) % 360; let info = 'Az ' + az.toFixed(0) + '°  Alt ' + alt.toFixed(0) + '°';
      if (S.slot < .5) info = 'Only copper. Open the dome slot to see the sky. (' + info + ')';
      else { let best = null, bd = 9; const inv = new THREE.Matrix4().copy(ctx.skyG.matrixWorld); CONS.forEach(c => { c.dirs.forEach(sd => { const w = sd.clone().applyMatrix4(inv.clone().setPosition(0, 0, 0)); const ang = Math.acos(Math.min(1, w.dot(d))) / D2R; if (ang < bd) { bd = ang; best = c; } }); });
        const mw = ctx.moonDir.clone().applyMatrix4(inv.clone().setPosition(0, 0, 0)); const ma = Math.acos(Math.min(1, mw.dot(d))) / D2R; const sw = ctx.sunDir.clone().applyMatrix4(inv.clone().setPosition(0, 0, 0)), sa = Math.acos(Math.min(1, sw.dot(d))) / D2R;
        if (ma < 5) info = 'The Moon, a shy old crescent. ' + info; else if (!S.night && sa < 6) info = 'The Sun. Do not stare. (Juniper has put a smoked lens on, thankfully.) ' + info; else if (bd < 7) info = (best === CONS[TONIGHT] ? 'Tonight’s guide: ' : 'In view: ') + best.n + '. ' + info; }
      ctx.eyeInfo.textContent = info;
      ctx.starMat.size = 6; ctx.starMat2.size = 14;
      ctx.moon.scale.setScalar(36);
    } else { ctx.starMat.size = 2.4; ctx.starMat2.size = 6; ctx.moon.scale.setScalar(9); }
  },
  camera(cam, ctx) { /* the eyepiece case is handled in update, which runs after this; see below */ }
});
function lerp(a, b, k) { return a + (b - a) * k; }
})();
