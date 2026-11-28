/* Architecture pack: stone and timber details for a cozy tower.
 *
 * Classic script (three.js r128 or newer, loads from disk). Adds window.ArchPack.
 *   const A = ArchPack.create(THREE, { textureBase: '../../assets/textures/' });  // base optional
 *   scene.add(A.leadedWindow({ w: 0.7, h: 1.1 }));
 *
 * Conventions (same as the prop kit): every builder returns a THREE.Group, origin at the bottom centre,
 * y up, metres. Walls sit on the z = 0 plane and the front faces +z.
 * Parts are merged per material, so a piece is one to a handful of draw calls.
 * Materials are full PBR. With textureBase, named photo sets are used (albedo, normal, rough .jpg);
 * without it, small procedural wood and stone maps are generated.
 */
(function () {
'use strict';
const PI = Math.PI, TAU = PI * 2;

window.ArchPack = {
  create: create,
  names: ['leadedWindow', 'archedDoor', 'stairRail', 'timberBeam', 'shelfBracket', 'mantel', 'windowSeat',
    'halfTimberPanel', 'stoneArch', 'trapdoor', 'ropeLadder', 'woodenLadder', 'moulding', 'niche', 'roundWindow']
};

function create(T, opts) {
  opts = opts || {};
  const base = opts.textureBase || '';
  const isNewColor = 'colorSpace' in new T.Texture();
  let seed = 7001;
  const rnd = () => (seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296;
  const V3 = (x, y, z) => new T.Vector3(x, y, z);
  const C = hex => { const c = new T.Color(hex); if (!isNewColor && c.convertSRGBToLinear) c.convertSRGBToLinear(); return c; };
  const srgb = t => { if (isNewColor) t.colorSpace = 'srgb'; else t.encoding = T.sRGBEncoding; return t; };
  const canvas = (w, h) => { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; };
  const canvasTex = (c, colour) => { const t = new T.CanvasTexture(c); t.wrapS = t.wrapT = T.RepeatWrapping; t.anisotropy = 4; return colour ? srgb(t) : t; };
  const photoTex = (name, file, colour) => { const t = new T.TextureLoader().load(base + name + '/' + file + '.jpg'); t.wrapS = t.wrapT = T.RepeatWrapping; t.anisotropy = 4; return colour ? srgb(t) : t; };

  /* ------------------------------------------------------------------ procedural maps (no textureBase) */
  function heightToNormal(c, k) {
    const w = c.width, h = c.height, src = c.getContext('2d').getImageData(0, 0, w, h).data, out = canvas(w, h), g = out.getContext('2d'), img = g.createImageData(w, h);
    const H = (x, y) => src[(((y + h) % h) * w + ((x + w) % w)) * 4] / 255;
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const dx = (H(x + 1, y) - H(x - 1, y)) * k, dy = (H(x, y + 1) - H(x, y - 1)) * k, l = Math.hypot(dx, dy, 1), i = (y * w + x) * 4;
      img.data[i] = (-dx / l * .5 + .5) * 255; img.data[i + 1] = (dy / l * .5 + .5) * 255; img.data[i + 2] = (1 / l * .5 + .5) * 255; img.data[i + 3] = 255;
    }
    g.putImageData(img, 0, 0); return out;
  }
  const procCache = {};
  function procSet(kind) {
    if (procCache[kind]) return procCache[kind];
    const S = 256, a = canvas(S, S), hc = canvas(S, S), ga = a.getContext('2d'), gh = hc.getContext('2d');
    if (kind === 'wood') {
      ga.fillStyle = '#d4c6b2'; ga.fillRect(0, 0, S, S); gh.fillStyle = '#7a7a7a'; gh.fillRect(0, 0, S, S);
      for (let i = 0; i < 110; i++) {
        const x = rnd() * S, y = rnd() * S, L = 50 + rnd() * 170, dark = rnd() < .62, al = .08 + rnd() * .2, lw = .6 + rnd() * 2.4;
        ga.strokeStyle = dark ? 'rgba(80,50,28,' + al + ')' : 'rgba(255,248,236,' + al + ')'; ga.lineWidth = lw;
        gh.strokeStyle = dark ? 'rgba(30,30,30,.7)' : 'rgba(190,190,190,.5)'; gh.lineWidth = lw;
        [ga, gh].forEach(g => { g.beginPath(); g.moveTo(x, y); g.bezierCurveTo(x + 7, y + L / 3, x - 7, y + L * .66, x + 2, y + L); g.stroke(); });
      }
    } else {
      const cells = 6, grid = []; for (let i = 0; i < cells * cells; i++) grid.push(rnd());
      const G = (x, y) => grid[((y % cells + cells) % cells) * cells + ((x % cells + cells) % cells)], sm = t => t * t * (3 - 2 * t);
      const ia = ga.createImageData(S, S), ih = gh.createImageData(S, S);
      for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) {
        const u = x / S * cells, v = y / S * cells, x0 = Math.floor(u), y0 = Math.floor(v), fx = sm(u - x0), fy = sm(v - y0);
        const top = G(x0, y0) * (1 - fx) + G(x0 + 1, y0) * fx, bot = G(x0, y0 + 1) * (1 - fx) + G(x0 + 1, y0 + 1) * fx;
        const n = top * (1 - fy) + bot * fy, i = (y * S + x) * 4, grain = (rnd() - .5) * 26;
        const shade = Math.max(0, Math.min(255, 190 + n * 60 + grain)), hv = Math.max(0, Math.min(255, 120 + n * 120 + grain));
        ia.data[i] = ia.data[i + 1] = ia.data[i + 2] = shade; ia.data[i + 3] = 255;
        ih.data[i] = ih.data[i + 1] = ih.data[i + 2] = hv; ih.data[i + 3] = 255;
      }
      ga.putImageData(ia, 0, 0); gh.putImageData(ih, 0, 0);
    }
    return (procCache[kind] = { map: canvasTex(a, true), normal: canvasTex(heightToNormal(hc, 1.6)) });
  }

  /* ------------------------------------------------------------------ materials */
  /* tex = photo set name under textureBase; wood / stone = procedural fallback; tile = metres per repeat */
  const MATS = {
    oak:        { tex: 'old_wood_floor', wood: 1, color: 0x9c7048, rough: .72 },
    walnut:     { tex: 'walnut', wood: 1, color: 0x6a4530, rough: .66 },
    pine:       { tex: 'rough_pine_door', wood: 1, color: 0xc89c66, rough: .82 },
    stone:      { tex: 'stone_wall', stone: 1, color: 0xb9b1a3, rough: .92, tile: 1.2 },
    slate:      { tex: 'slate_floor', stone: 1, color: 0x5d6068, rough: .85, tile: 1.2 },
    plaster:    { tex: 'limewash_plaster', color: 0xe8dcc6, rough: .96, tile: 1.4 },
    iron:       { tex: 'cast_iron', color: 0x3b3d42, rough: .5, metal: .4 },
    brass:      { tex: 'brass_aged', color: 0xd9ae5e, rough: .4, metal: .5 },
    lead:       { color: 0x4f5157, rough: .42, metal: .3 },
    velvet:     { tex: 'velour_velvet', color: 0x6e3b3b, rough: .92, tile: .5 },
    linen:      { tex: 'rough_linen', color: 0xdacbaa, rough: .95, tile: .4 },
    rope:       { color: 0xa98b5c, rough: .95 },
    glassClear: { color: 0xd8e8e6, rough: .05, opacity: .26, noShadow: true, double: true },
    stainRed:   { color: 0xa23a2c, rough: .12, opacity: .88, emissive: 0x3c0e08, noShadow: true, double: true },
    stainBlue:  { color: 0x2d5090, rough: .12, opacity: .88, emissive: 0x0a1a3a, noShadow: true, double: true },
    stainGold:  { color: 0xd8a63e, rough: .12, opacity: .88, emissive: 0x3a2508, noShadow: true, double: true },
    stainGreen: { color: 0x3e7c4e, rough: .12, opacity: .88, emissive: 0x0e2a14, noShadow: true, double: true }
  };
  const matCache = {};
  function material(key) {
    if (key && key.isMaterial) return key;
    if (matCache[key]) return matCache[key];
    const s = MATS[key]; if (!s) throw new Error('ArchPack: unknown material ' + key);
    const m = new T.MeshStandardMaterial({ color: C(s.color), roughness: s.rough, metalness: s.metal || 0 });
    if (s.tex && base) {
      m.map = photoTex(s.tex, 'albedo', true); m.normalMap = photoTex(s.tex, 'normal', false); m.roughnessMap = photoTex(s.tex, 'rough', false);
      m.roughness = 1; m.normalScale = new T.Vector2(.8, .8);
    } else if (s.wood || s.stone) {
      const set = procSet(s.wood ? 'wood' : 'stone'); m.map = set.map; m.normalMap = set.normal; m.normalScale = new T.Vector2(.7, .7);
    }
    if (s.opacity !== undefined) { m.transparent = true; m.opacity = s.opacity; m.depthWrite = false; }
    if (s.emissive !== undefined) m.emissive = C(s.emissive);
    if (s.double) m.side = T.DoubleSide;
    m.userData = { tile: s.tile || 1, noShadow: !!s.noShadow };
    return (matCache[key] = m);
  }

  /* ------------------------------------------------------------------ geometry */
  /* rounded box, centred on the origin; uvs in metres per face */
  function rbox(w, h, d, r, seg) {
    r = Math.min(r === undefined ? Math.min(w, h, d) * .12 : r, Math.min(w, h, d) / 2 - 1e-4); seg = seg || 2;
    const g = new T.BoxGeometry(w, h, d, seg * 2, seg * 2, seg * 2), p = g.attributes.position, nrm = g.attributes.normal, uv = g.attributes.uv;
    const hx = w / 2 - r, hy = h / 2 - r, hz = d / 2 - r;
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i), y = p.getY(i), z = p.getZ(i), cx = Math.max(-hx, Math.min(hx, x)), cy = Math.max(-hy, Math.min(hy, y)), cz = Math.max(-hz, Math.min(hz, z));
      let dx = x - cx, dy = y - cy, dz = z - cz, l = Math.hypot(dx, dy, dz);
      if (l < 1e-6) { dx = nrm.getX(i); dy = nrm.getY(i); dz = nrm.getZ(i); l = 1; }
      dx /= l; dy /= l; dz /= l; p.setXYZ(i, cx + dx * r, cy + dy * r, cz + dz * r); nrm.setXYZ(i, dx, dy, dz);
    }
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i), y = p.getY(i), z = p.getZ(i), ax = Math.abs(nrm.getX(i)), ay = Math.abs(nrm.getY(i)), az = Math.abs(nrm.getZ(i));
      if (ax >= ay && ax >= az) uv.setXY(i, z + d / 2, y + h / 2); else if (ay >= az) uv.setXY(i, x + w / 2, z + d / 2); else uv.setXY(i, x + w / 2, y + h / 2);
    }
    return g;
  }
  /* lathe from [[r, y], ...] bottom to top on the outside */
  const lathe = (pts, seg) => new T.LatheGeometry(pts.map(p => new T.Vector2(p[0], p[1])), seg || 24);
  /* outward profile (x = out from the wall, y = up) extruded along z for L metres; used as mouldings */
  function mouldingGeo(kind, L) {
    const s = new T.Shape();
    if (kind === 'skirting') {
      s.moveTo(0, 0); s.lineTo(.018, 0); s.lineTo(.018, .012); s.quadraticCurveTo(.016, .02, .012, .022); s.lineTo(.012, .1); s.quadraticCurveTo(.012, .12, 0, .12);
    } else {
      s.moveTo(0, 0); s.lineTo(.09, 0); s.lineTo(.09, .012); s.quadraticCurveTo(.075, .02, .06, .03); s.quadraticCurveTo(.035, .05, .03, .07); s.quadraticCurveTo(.02, .08, 0, .085);
    }
    s.closePath();
    return new T.ExtrudeGeometry(s, { depth: L, bevelEnabled: false, curveSegments: 6 });
  }

  /* ------------------------------------------------------------------ builder: collect parts, merge per material */
  const _q = new T.Quaternion(), _e = new T.Euler();
  function local(o) {
    const p = o.p || [0, 0, 0], r = o.r || [0, 0, 0], s = o.s || [1, 1, 1];
    _e.set(r[0], r[1], r[2], 'XYZ'); _q.setFromEuler(_e);
    return new T.Matrix4().compose(V3(p[0], p[1], p[2]), _q, V3(s[0], s[1], s[2]));
  }
  function B() {
    return {
      parts: [],
      add(g, m, o) { this.parts.push({ g: g, m: material(m), mx: local(o || {}) }); return this; },
      build(name) { return merge(this.parts, name); }
    };
  }
  function merge(parts, name) {
    const buckets = new Map(), nm = new T.Matrix3(), v = new T.Vector3();
    parts.forEach(({ g, m, mx }) => {
      nm.getNormalMatrix(mx);
      const pa = g.attributes.position, na = g.attributes.normal, ua = g.attributes.uv, count = pa.count, tile = m.userData.tile || 1;
      let b = buckets.get(m); if (!b) buckets.set(m, b = { pos: [], nor: [], uv: [], idx: [], n: 0 });
      for (let i = 0; i < count; i++) {
        v.set(pa.getX(i), pa.getY(i), pa.getZ(i)).applyMatrix4(mx); b.pos.push(v.x, v.y, v.z);
        v.set(na.getX(i), na.getY(i), na.getZ(i)).applyMatrix3(nm).normalize(); b.nor.push(v.x, v.y, v.z);
        b.uv.push(ua ? ua.getX(i) / tile : 0, ua ? ua.getY(i) / tile : 0);
      }
      const flip = mx.determinant() < 0, ix = g.index;
      const tri = (a, c, d) => { if (flip) b.idx.push(b.n + a, b.n + d, b.n + c); else b.idx.push(b.n + a, b.n + c, b.n + d); };
      if (ix) for (let i = 0; i < ix.count; i += 3) tri(ix.getX(i), ix.getX(i + 1), ix.getX(i + 2));
      else for (let i = 0; i < count; i += 3) tri(i, i + 1, i + 2);
      b.n += count;
    });
    const grp = new T.Group(); grp.name = name || 'arch';
    buckets.forEach((b, m) => {
      const geo = new T.BufferGeometry();
      geo.setAttribute('position', new T.Float32BufferAttribute(b.pos, 3));
      geo.setAttribute('normal', new T.Float32BufferAttribute(b.nor, 3));
      geo.setAttribute('uv', new T.Float32BufferAttribute(b.uv, 2));
      geo.setIndex(b.idx);
      const mesh = new T.Mesh(geo, m); mesh.castShadow = !m.userData.noShadow; mesh.receiveShadow = true; grp.add(mesh);
    });
    return grp;
  }

  /* ================================================================== PIECES ================================================================== */
  const A = { material: material, names: ArchPack.names };

  /* 1. leaded-glass window: timber frame, lead cames, glass, sill, louvred shutters */
  A.leadedWindow = function (o) {
    o = o || {};
    const w = o.w || .7, h = o.h || 1.1, t = o.depth || .12, cols = o.cols || 3, rows = o.rows || 4, fr = .055, sill = .05, wood = o.frame || 'oak';
    const b = B(), y0 = sill + .02, cy = y0 + h / 2, gw = w - fr * 2, gh = h - fr * 2;
    b.add(rbox(fr, h, t, .01), wood, { p: [-w / 2 + fr / 2, cy, 0] });
    b.add(rbox(fr, h, t, .01), wood, { p: [w / 2 - fr / 2, cy, 0] });
    b.add(rbox(w, fr, t, .01), wood, { p: [0, y0 + fr / 2, 0] });
    b.add(rbox(w, fr, t, .01), wood, { p: [0, y0 + h - fr / 2, 0] });
    b.add(rbox(gw, gh, .008, .002), 'glassClear', { p: [0, cy, 0] });
    for (let i = 1; i < cols; i++) b.add(rbox(.012, gh, .014, .005), 'lead', { p: [-gw / 2 + gw * i / cols, cy, .006] });
    for (let j = 1; j < rows; j++) b.add(rbox(gw, .012, .014, .005), 'lead', { p: [0, cy - gh / 2 + gh * j / rows, .006] });
    b.add(rbox(w + .09, sill, t + .07, .018), wood, { p: [0, sill / 2, .03] });
    const sw = .14, sh = h + .04;
    [-1, 1].forEach(s => {
      const x = s * (w / 2 + sw / 2 + .01);
      b.add(rbox(sw, sh, .03, .01), wood, { p: [x, cy, 0] });
      for (let k = 0; k < 5; k++) b.add(rbox(sw * .8, .018, .012, .004), wood, { p: [x, cy - sh / 2 + (k + .5) * sh / 5, .016], r: [-.35, 0, 0] });
    });
    return b.build('leadedWindow');
  };

  /* 2. arched door: arched plank slab, three iron straps, ring pull, hinge knuckles */
  A.archedDoor = function (o) {
    o = o || {};
    const w = o.w || .9, h = o.h || 2.1, t = o.thickness || .07, R = w / 2, yc = h - R, b = B();
    const s = new T.Shape(); s.moveTo(-R, 0); s.lineTo(R, 0); s.lineTo(R, yc); s.absarc(0, yc, R, 0, PI, false); s.lineTo(-R, 0);
    const slab = new T.ExtrudeGeometry(s, { depth: t, bevelEnabled: false, curveSegments: 24 }); slab.translate(0, 0, -t / 2);
    b.add(slab, o.wood || 'walnut');
    [.3, h * .45, yc - .12].forEach(y => b.add(rbox(w * .94, .05, t + .02, .012), 'iron', { p: [0, y, 0] }));
    b.add(rbox(.07, .12, .014, .004), 'iron', { p: [w * .3, 1.0, t / 2 + .006] });
    b.add(new T.TorusGeometry(.05, .008, 8, 24), 'iron', { p: [w * .3, .95, t / 2 + .02] });
    [.35, 1.0, 1.5].forEach(y => b.add(new T.CylinderGeometry(.018, .018, .16, 10), 'iron', { p: [-R - .004, y, t / 2 + .008] }));
    return b.build('archedDoor');
  };

  /* 3. stair rail: turned newel posts at each end, handrail, balusters on a sloped stringer */
  A.stairRail = function (o) {
    o = o || {};
    const len = o.len || 1.2, rise = o.rise || .6, H = .92, n = o.balusters || 8, b = B();
    const newel = lathe([[0, 0], [.075, 0], [.075, .02], [.05, .06], [.03, .12], [.028, .3], [.05, .36], [.042, .44], [.03, .6], [.04, .8], [.06, .88], [.05, .92], [.02, .94], [0, .94]], 24);
    b.add(newel, 'walnut');
    b.add(newel, 'walnut', { p: [len, rise, 0] });
    b.add(new T.TubeGeometry(new T.LineCurve3(V3(0, H, 0), V3(len, H + rise, 0)), 16, .028, 8), 'walnut');
    b.add(rbox(len + .1, .03, .18, .006), 'oak', { p: [len / 2, rise / 2, 0], r: [0, 0, Math.atan2(rise, len)] });
    for (let i = 1; i <= n; i++) {
      const t = i / (n + 1), x = len * t, base = rise * t;
      b.add(new T.CylinderGeometry(.012, .012, H - .02, 8), 'walnut', { p: [x, base + (H - .02) / 2, 0] });
    }
    return b.build('stairRail');
  };

  /* 4. timber beam with turned (carved) ends */
  A.timberBeam = function (o) {
    o = o || {};
    const len = o.len || 3, w = o.w || .2, h = o.h || .25, wood = o.wood || 'oak', b = B();
    b.add(rbox(len, h, w, .008), wood, { p: [0, h / 2, 0] });
    const end = lathe([[0, 0], [h * .42, 0], [h * .46, .02], [h * .34, .05], [h * .3, .08], [h * .22, .1], [0, .1]], 20);
    b.add(end, wood, { p: [len / 2, h / 2, 0], r: [0, 0, -PI / 2] });
    b.add(end, wood, { p: [-len / 2, h / 2, 0], r: [0, 0, PI / 2] });
    return b.build('timberBeam');
  };

  /* 5. shelf brackets: concave corbels with a shelf board. Wall on z = 0, shelf runs along x */
  A.shelfBracket = function (o) {
    o = o || {};
    const d = o.depth || .26, ht = o.height || .22, t = o.thickness || .035, shelfLen = o.shelfLen || .7, wood = o.wood || 'oak', b = B();
    const s = new T.Shape(); s.moveTo(0, 0); s.lineTo(d, 0); s.quadraticCurveTo(d * .25, d * .3, 0, ht); s.closePath();
    const g = new T.ExtrudeGeometry(s, { depth: t, bevelEnabled: false, curveSegments: 16 }); g.translate(0, 0, -t / 2);
    [-1, 1].forEach(k => b.add(g, wood, { p: [k * (shelfLen / 2 - .12), 0, 0], r: [0, -PI / 2, 0] }));
    b.add(rbox(shelfLen, .03, d + .02, .008), wood, { p: [0, ht + .015, d / 2] });
    return b.build('shelfBracket');
  };

  /* 6. fireplace mantel: shelf, pilasters, frieze, crown */
  A.mantel = function (o) {
    o = o || {};
    const w = o.w || 1.6, h = o.h || 1.2, d = o.depth || .24, wood = o.wood || 'oak', b = B(), shelfW = w + .12;
    b.add(rbox(shelfW, .06, d + .03, .012), wood, { p: [0, h - .03, (d + .03) / 2] });
    [-1, 1].forEach(k => b.add(rbox(.16, h - .07, .14, .01), wood, { p: [k * (w / 2 - .08), (h - .07) / 2, d - .07] }));
    b.add(rbox(w - .32, .2, d * .8, .01), wood, { p: [0, h - .17, d * .4] });
    b.add(mouldingGeo('crown', shelfW), wood, { r: [0, -PI / 2, 0], p: [shelfW / 2, h - .1, 0] });
    return b.build('mantel');
  };

  /* 7. window seat: panelled base, velvet cushion, brass buttons */
  A.windowSeat = function (o) {
    o = o || {};
    const w = o.w || 1.4, d = o.depth || .5, h = o.h || .45, b = B(), cy = h * .7 + .06;
    b.add(rbox(w, h * .7, d, .02), 'walnut', { p: [0, h * .35, d / 2] });
    b.add(rbox(w - .06, .12, d - .06, .05), 'velvet', { p: [0, cy, d / 2 + .02] });
    for (let i = 0; i < 4; i++) for (let j = 0; j < 2; j++) {
      const x = -w / 2 + .2 + (w - .4) * i / 3, z = d / 2 + .02 - .12 + j * .24;
      b.add(new T.SphereGeometry(.014, 8, 6), 'brass', { p: [x, cy + .05, z] });
    }
    return b.build('windowSeat');
  };

  /* 8. half-timber wall panel: plaster infill, posts, rails, crossed braces */
  A.halfTimberPanel = function (o) {
    o = o || {};
    const w = o.w || 1.2, h = o.h || 1.6, t = o.thickness || .1, wood = o.wood || 'walnut', b = B(), z = t / 2;
    b.add(rbox(w - .1, h - .1, t * .5, .004), 'plaster', { p: [0, h / 2, z] });
    b.add(rbox(.1, h, t, .01), wood, { p: [-w / 2 + .05, h / 2, z] });
    b.add(rbox(.1, h, t, .01), wood, { p: [w / 2 - .05, h / 2, z] });
    b.add(rbox(w, .1, t, .01), wood, { p: [0, .05, z] });
    b.add(rbox(w, .1, t, .01), wood, { p: [0, h - .05, z] });
    const L = Math.hypot(w - .2, h - .2), a = Math.atan2(h - .2, w - .2);
    b.add(rbox(L, .08, t * .9, .008), wood, { p: [0, h / 2, z], r: [0, 0, a] });
    b.add(rbox(L, .08, t * .9, .008), wood, { p: [0, h / 2, z], r: [0, 0, -a] });
    return b.build('halfTimberPanel');
  };

  /* 9. stone arch: half-ring voussoir arch (spring line at y = 0) with a keystone */
  A.stoneArch = function (o) {
    o = o || {};
    const span = o.span || 1.4, th = o.thickness || .26, depth = o.depth || .4, R = span / 2, r = R - th, b = B();
    const s = new T.Shape();
    s.moveTo(-R, 0); s.absarc(0, 0, R, PI, 0, true); s.lineTo(r, 0); s.absarc(0, 0, r, 0, PI, false); s.closePath();
    const g = new T.ExtrudeGeometry(s, { depth: depth, bevelEnabled: false, curveSegments: 32 }); g.translate(0, 0, -depth / 2);
    b.add(g, 'stone');
    b.add(rbox(.2, th + .06, depth + .03, .02), 'stone', { p: [0, (R + r) / 2, 0] });
    return b.build('stoneArch');
  };

  /* 10. trapdoor: three planks, two battens, a ring pull on a plate. Lies flat, top at y = thickness */
  A.trapdoor = function (o) {
    o = o || {};
    const w = o.w || .9, d = o.d || .9, t = o.thickness || .06, wood = o.wood || 'pine', b = B();
    [-1, 0, 1].forEach(i => b.add(rbox(w / 3 - .012, t, d, .005), wood, { p: [i * w / 3, t / 2, 0] }));
    [-1, 1].forEach(k => b.add(rbox(w + .02, t + .02, .07, .005), 'oak', { p: [0, t / 2 + .01, k * d * .3] }));
    b.add(rbox(.04, .02, .03, .005), 'iron', { p: [0, t + .01, d * .36] });
    b.add(new T.TorusGeometry(.05, .008, 8, 24), 'iron', { p: [0, t + .06, d * .36] });
    return b.build('trapdoor');
  };

  /* 11. rope-and-rung ladder: two rope rails, pine rungs, a top bar. Hangs in the z = 0 plane */
  A.ropeLadder = function (o) {
    o = o || {};
    const len = o.len || 2.4, wd = o.width || .45, n = o.rungs || 9, b = B();
    [-1, 1].forEach(k => b.add(new T.TubeGeometry(new T.LineCurve3(V3(k * wd / 2, 0, 0), V3(k * wd / 2, len, 0)), 24, .013, 6), 'rope'));
    for (let i = 0; i < n; i++) b.add(new T.CylinderGeometry(.02, .02, wd + .04, 10), 'pine', { p: [0, .15 + i * (len - .3) / (n - 1), 0], r: [0, 0, PI / 2] });
    b.add(rbox(wd + .12, .04, .05, .01), 'walnut', { p: [0, len + .02, 0] });
    return b.build('ropeLadder');
  };

  /* 12. wooden ladder leaning back against a wall on z = 0 (top leans toward -z) */
  A.woodenLadder = function (o) {
    o = o || {};
    const len = o.len || 2.6, wd = o.width || .42, n = o.rungs || 9, lean = o.lean || .2, rl = .05, wood = o.wood || 'pine', b = B();
    [-1, 1].forEach(k => b.add(rbox(rl, len, rl * 1.4, .006), wood, { p: [k * wd / 2, len / 2 * Math.cos(lean), -len / 2 * Math.sin(lean)], r: [-lean, 0, 0] }));
    for (let i = 0; i < n; i++) {
      const sp = .3 + i * (len - .6) / (n - 1);
      b.add(new T.CylinderGeometry(.022, .022, wd, 10), wood, { p: [0, sp * Math.cos(lean), -sp * Math.sin(lean)], r: [0, 0, PI / 2] });
    }
    return b.build('woodenLadder');
  };

  /* 13. moulding run: 'skirting' or 'crown', along x, centred, outward toward +z from the wall */
  A.moulding = function (o) {
    o = o || {};
    const L = o.length || 2, b = B();
    b.add(mouldingGeo(o.kind || 'skirting', L), o.wood || 'oak', { r: [0, -PI / 2, 0], p: [L / 2, 0, 0] });
    return b.build('moulding');
  };

  /* 14. niche: stone surround, plaster back, a small shelf. Open toward +z */
  A.niche = function (o) {
    o = o || {};
    const w = o.w || .5, h = o.h || .7, d = o.depth || .18, st = o.stone || 'stone', b = B();
    b.add(rbox(.06, h + .06, d, .01), st, { p: [-(w / 2 + .03), (h + .06) / 2, d / 2] });
    b.add(rbox(.06, h + .06, d, .01), st, { p: [w / 2 + .03, (h + .06) / 2, d / 2] });
    b.add(rbox(w + .12, .06, d, .01), st, { p: [0, h + .03, d / 2] });
    b.add(rbox(w + .18, .05, d + .04, .01), st, { p: [0, .025, d / 2] });
    b.add(rbox(w, h, .02, .004), 'plaster', { p: [0, h / 2, .01] });
    b.add(rbox(w - .02, .03, d * .8, .006), st, { p: [0, h * .45, d * .45] });
    return b.build('niche');
  };

  /* 15. round stained-glass window: eight sectors in four colours, lead spokes and ring, walnut outer ring. Centre at y = radius */
  A.roundWindow = function (o) {
    o = o || {};
    const r = o.radius || .45, cy = r + .05, seg = 8, cols = ['stainRed', 'stainBlue', 'stainGold', 'stainGreen'], b = B();
    for (let i = 0; i < seg; i++) b.add(new T.CircleGeometry(r * .94, 12, i * TAU / seg, TAU / seg), cols[i % 4], { p: [0, cy, .006] });
    b.add(new T.CircleGeometry(r * .14, 16), 'brass', { p: [0, cy, .008] });
    b.add(new T.TorusGeometry(r, .018, 8, 56), 'lead', { p: [0, cy, .01] });
    for (let i = 0; i < 4; i++) b.add(rbox(r * 2 * .96, .018, .014, .004), 'lead', { p: [0, cy, .01], r: [0, 0, i * PI / 4] });
    b.add(new T.TorusGeometry(r + .035, .026, 8, 56), 'walnut', { p: [0, cy, 0] });
    return b.build('roundWindow');
  };

  return A;
}
})();
