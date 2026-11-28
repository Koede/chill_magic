/* Small shared props for the cozy rooms: flames, smoke, instanced books, candles, cushions, copper pots.
 * Call Cozy.props(A) once after Cozy.create(); it adds helpers to A.
 */
(function () {
'use strict';
window.Cozy.props = function (A) {
  const T = A.T, scene = A.scene, rnd = A.rnd, rr = A.rr;
  /* better meshes from prop-kit.js when it is loaded (candles, cups, jars); the old primitives are the fallback */
  let KIT = null; try { if (window.Props) KIT = window.Props.create(T, {}); } catch (e) { KIT = null; }
  const BOOK_COLS = [0x6b2b25, 0x2f4a3c, 0x2c3e5a, 0x5a4326, 0x7a5a2c, 0x3b2a40, 0x8a3b2a, 0x20303a, 0x4e5a2e, 0x6b4a3a, 0x9a8460, 0x44302a];

  /* ---------- flames (additive crossed planes with a painted flame) ---------- */
  const flameTex = A.canvasTex(64, 128, (g, w, h) => {
    const r = g.createRadialGradient(32, 92, 2, 32, 84, 50); r.addColorStop(0, 'rgba(255,248,220,1)'); r.addColorStop(.25, 'rgba(255,205,110,.95)');
    r.addColorStop(.6, 'rgba(255,120,40,.55)'); r.addColorStop(1, 'rgba(255,60,10,0)');
    g.fillStyle = r; g.beginPath(); g.moveTo(32, 4); g.bezierCurveTo(54, 50, 60, 84, 32, 124); g.bezierCurveTo(4, 84, 10, 50, 32, 4); g.fill(); });
  const flameMat = new T.MeshBasicMaterial({ map: flameTex, transparent: true, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide, fog: false });
  /* flame(x,y,z,w,h,parent): returns a group. Flickers by itself. */
  A.flame = function (x, y, z, w, h, parent) {
    const g = new T.Group(); g.position.set(x, y, z);
    for (let i = 0; i < 2; i++) { const p = new T.Mesh(new T.PlaneGeometry(w, h), flameMat); p.position.y = h / 2; p.rotation.y = i * Math.PI / 2; p.userData.noPick = true; g.add(p); }
    (parent || scene).add(g); const ph = rnd() * 9; g.userData.base = [w, h];
    A.tickers.push((dt, t) => { const k = 1 + Math.sin(t * 11 + ph) * .1 + Math.sin(t * 23 + ph * 2) * .07; g.scale.set(1 + Math.sin(t * 7 + ph) * .08, k * (g.userData.s === undefined ? 1 : g.userData.s), 1); g.rotation.y = Math.sin(t * 2 + ph) * .3; });
    return g;
  };
  /* a pillar candle or stub with a flame. lit: boolean. returns group with .flameG */
  A.candle = function (x, y, z, o, parent) {
    o = o || {}; const g = A.grp(x, y, z, parent), h = o.h || .07 + rnd() * .06, r = o.r || .016 + rnd() * .006;
    const body = KIT && KIT.candle({ h, r, seed: Math.floor(rnd() * 90) + 1, drips: o.drips });
    if (body) g.add(body); else { A.cyl(r, r * 1.08, h, 0xe9dcc0, 0, h / 2, 0, 10, g);
    A.sph(r * 1.1, 0xe6d6b4, 0, h, 0, g, 8, 6).scale.y = .4; }
    if (o.lit !== false) { const f = A.flame(0, h + .005, 0, .028, .06, g); g.flameG = f; g.glowS = A.glow(0, h + .04, 0, .22, 0xffc070, g); }
    return g;
  };

  /* ---------- steam / smoke puffs ---------- */
  const puffTex = A.canvasTex(64, 64, (g) => { const r = g.createRadialGradient(32, 32, 0, 32, 32, 32); r.addColorStop(0, 'rgba(255,255,255,.55)'); r.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = r; g.fillRect(0, 0, 64, 64); });
  const puffs = [];
  A.puff = function (x, y, z, color, size, life, vy, o) {
    const m = new T.SpriteMaterial({ map: puffTex, color: color || 0xffffff, transparent: true, opacity: .6, depthWrite: false, fog: true });
    const s = new T.Sprite(m); s.position.set(x, y, z); s.scale.setScalar(size || .12); scene.add(s);
    puffs.push({ s, m, age: 0, life: life || 2.2, vy: vy || .25, grow: (o && o.grow) || .35, drift: (rnd() - .5) * .08, size: size || .12, a: (o && o.alpha) || .5 });
  };
  A.tickers.push(dt => { for (let i = puffs.length - 1; i >= 0; i--) { const p = puffs[i]; p.age += dt; const k = p.age / p.life;
    p.s.position.y += p.vy * dt; p.s.position.x += p.drift * dt; p.s.scale.setScalar(p.size * (1 + k * p.grow * 6)); p.m.opacity = p.a * Math.sin(Math.min(1, k) * Math.PI);
    if (k >= 1) { scene.remove(p.s); p.m.dispose(); puffs.splice(i, 1); } } });
  /* a steady steam source that emits puffs while on() is true */
  A.steamer = function (x, y, z, on, rate, color, size) { let acc = 0; A.tickers.push(dt => { if (!on()) return; acc += dt * (rate || 3); while (acc > 1) { acc -= 1; A.puff(x + (rnd() - .5) * .03, y, z + (rnd() - .5) * .03, color || 0xffffff, size || .1, 2 + rnd(), .22); } }); };

  /* ---------- books ---------- */
  const bookQueue = [];
  /* bookRow({x,y,z, len, axis:'z'|'x', face:+1|-1, hMax, depth}) packs books along a shelf. Call A.flushBooks() when done. */
  A.bookRow = function (o) {
    let p = 0; const len = o.len, face = o.face || 1;
    while (p < len - .03) {
      const w = rr(.025, .06), h = rr(.18, o.hMax || .3), d = o.depth || rr(.16, .22);
      if (p + w > len) break;
      if (rnd() < .06) { p += rr(.08, .2); continue; } // a gap
      const lean = rnd() < .04 ? rr(-.35, .35) : 0;
      bookQueue.push({ axis: o.axis || 'z', x: o.x, y: o.y, z: o.z, p: p + w / 2, w, h, d, face, col: BOOK_COLS[Math.floor(rnd() * BOOK_COLS.length)], lean, tone: .75 + rnd() * .35 });
      p += w + .002;
    }
  };
  A.flushBooks = function () {
    if (!bookQueue.length) return;
    const g = new T.BoxGeometry(1, 1, 1), m = new T.MeshStandardMaterial({ roughness: .7, metalness: 0 });
    const im = new T.InstancedMesh(g, m, bookQueue.length), mx = new T.Matrix4(), q = new T.Quaternion(), e = new T.Euler(), c = new T.Color();
    bookQueue.forEach((b, i) => {
      const pos = b.axis === 'z' ? new T.Vector3(b.x + b.face * b.d / 2, b.y + b.h / 2, b.z + b.p) : new T.Vector3(b.x + b.p, b.y + b.h / 2, b.z + b.face * b.d / 2);
      e.set(b.axis === 'z' ? b.lean : 0, 0, b.axis === 'z' ? 0 : b.lean); q.setFromEuler(e);
      mx.compose(pos, q, b.axis === 'z' ? new T.Vector3(b.d, b.h, b.w) : new T.Vector3(b.w, b.h, b.d)); im.setMatrixAt(i, mx); c.setHex(b.col).multiplyScalar(b.tone * .45); im.setColorAt(i, c);
    });
    im.castShadow = true; im.receiveShadow = true; im.userData.noPick = true; scene.add(im); bookQueue.length = 0; return im;
  };

  /* ---------- soft things ---------- */
  A.cushion = function (w, h, d, m, x, y, z, parent) {
    const g = new T.BoxGeometry(w, h, d, 6, 3, 6), p = g.attributes.position;
    for (let i = 0; i < p.count; i++) { const px = p.getX(i) / (w / 2), py = p.getY(i) / (h / 2), pz = p.getZ(i) / (d / 2); const s = 1 - .12 * (px * px + pz * pz) * .5; p.setY(i, p.getY(i) * s + (1 - px * px) * (1 - pz * pz) * h * .12 * Math.sign(py)); }
    g.computeVertexNormals(); const mm = A.mat(m); const uv = g.attributes.uv, tile = mm.userData.tile || 1; for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * w / tile, uv.getY(i) * d / tile);
    const mesh = new T.Mesh(g, mm); mesh.position.set(x, y, z); mesh.castShadow = mesh.receiveShadow = true; (parent || scene).add(mesh); return mesh;
  };

  /* a pot, with a belly: lathe profile. prof = [[r,y],...] */
  A.lathe = function (prof, m, x, y, z, seg, parent) {
    const g = new T.LatheGeometry(prof.map(p => new T.Vector2(p[0], p[1])), seg || 24); const mesh = new T.Mesh(g, A.mat(m)); mesh.position.set(x, y, z);
    mesh.castShadow = mesh.receiveShadow = true; mesh.material.side = T.DoubleSide; (parent || scene).add(mesh); return mesh;
  };
  /* a copper cooking pot with a handle. r radius, h height. */
  A.copperPot = function (r, h, x, y, z, parent, lid) {
    const g = A.grp(x, y, z, parent), m = A.mat('copper_hammered', { tile: .4, metal: .9, rough: .38, color: 0xe0a080 });
    A.lathe([[0, 0], [r * .85, 0], [r, h * .15], [r * 1.02, h * .8], [r, h], [r * .93, h], [r * .94, h * .85], [r * .9, h * .2], [0, .02]], m, 0, 0, 0, 24, g);
    if (lid) A.lathe([[0, h * 1.12], [r * .3, h * 1.08], [r * .98, h], [r, h]], m, 0, 0, 0, 24, g);
    const hd = A.box(r * .7, .02, .03, A.mat(0x1c1612, { rough: .6, metal: .5 }), r + r * .3, h * .85, 0, g); return g;
  };
  /* tea cup */
  A.cup = function (x, y, z, col, parent, s) {
    s = s || 1; const g = A.grp(x, y, z, parent);
    if (KIT) { const set = col === undefined ? 'glaze' : { proc: 'glaze', color: col, rough: .28, tile: .4, nrm: .25 }; g.add(KIT.saucer({ size: s, glaze: set }), KIT.cup({ size: s, glaze: set, tea: false })); g.children[1].position.y = .0055 * s; return g; }
    A.lathe([[0, .0], [.022 * s, 0], [.035 * s, .012 * s], [.04 * s, .05 * s], [.037 * s, .05 * s], [.032 * s, .014 * s], [0, .012 * s]], A.mat(col || 0xeee8dc, { rough: .25, metal: .1 }), 0, 0, 0, 16, g);
    A.cyl(.052 * s, .052 * s, .006 * s, A.mat(col || 0xeee8dc, { rough: .25 }), 0, .003 * s, 0, 16, g); return g;
  };
  A.jar = function (x, y, z, r, h, liquid, parent) {
    const g = A.grp(x, y, z, parent);
    if (KIT) { const k = h / .16, j = KIT.jar({ size: k, fill: liquid === null ? null : (liquid || 0xd7a24a) }); j.scale.set(r / (.056 * k), 1, r / (.056 * k)); g.add(j); return g; }
    const gm = new T.MeshStandardMaterial({ color: 0xcfe0e0, transparent: true, opacity: .32, roughness: .08, metalness: .1, depthWrite: false });
    const gl = new T.Mesh(new T.CylinderGeometry(r, r * .95, h, 14), gm); gl.position.y = h / 2; gl.userData.noPick = true; g.add(gl);
    if (liquid !== null) A.cyl(r * .93, r * .9, h * .72, A.mat(liquid || 0xd7a24a, { rough: .3 }), 0, h * .38, 0, 12, g);
    A.cyl(r * 1.02, r * 1.02, .014, A.mat(0xb08a50, { metal: .6, rough: .4 }), 0, h + .007, 0, 12, g); return g;
  };
};
})();
