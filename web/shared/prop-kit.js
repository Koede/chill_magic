/* Prop kit: better meshes for Wrenhaven's furniture and small things.
 *
 * Classic script (works from disk, three.js r128 or newer). Adds window.Props.
 *   const P = Props.create(THREE, { textureBase: '../../assets/textures/' });   // base is optional if window.COZY_TEX exists
 *   const chair = P.wingback({ fabric: 'velour_velvet', tint: 0x6a3a3a });      // THREE.Group, origin on the floor, y up, metres
 *   scene.add(chair);
 *
 * What is different from a stack of boxes and cylinders:
 *   - every curved part is a lathe or a swept tube with a real profile (bevels, fillets, beads, a belly), with analytic normals;
 *   - boxes are rounded boxes (edges catch the light);
 *   - UVs are in metres, scaled per material, so a texture's repeat is the same on a big and a small part;
 *   - parts are merged per material: a prop is one to six draw calls however detailed it is;
 *   - materials are full PBR (albedo, normal, roughness, metalness): the photo sets from assets/textures where they exist, and
 *     small generated normal and roughness maps for glaze, wax and feathers.
 * Nothing here touches a room page. Rooms opt in by calling P.<prop>() where they used boxes.
 */
(function () {
'use strict';
const TAU = Math.PI * 2;
let _s = 4711;
const rnd = () => { _s = (_s * 1664525 + 1013904223) >>> 0; return _s / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd();

window.Props = { create };

function create(T, opts) {
  opts = opts || {};
  const P = { T };
  const base = opts.textureBase || '';
  const loader = new T.TextureLoader();
  const isNewColor = 'colorSpace' in new T.Texture();
  /* three r128 treats hex colours as linear; newer versions treat them as sRGB. Convert so a hex means the same colour on both. */
  const C = hex => { const c = new T.Color(hex); if (!isNewColor && opts.linearColors !== false && c.convertSRGBToLinear) c.convertSRGBToLinear(); return c; };
  const srgb = t => { if (isNewColor) t.colorSpace = 'srgb'; else t.encoding = T.sRGBEncoding; return t; };

  /* ------------------------------------------------------------------ textures */
  const texCache = {};
  function photo(name, kind) {
    const key = name + ':' + kind; if (key in texCache) return texCache[key];
    const file = { a: 'albedo', n: 'normal', r: 'rough' }[kind];
    let src = null;
    if (window.COZY_TEX && window.COZY_TEX[name] && window.COZY_TEX[name][kind]) src = window.COZY_TEX[name][kind];
    else if (base) src = base + name + '/' + file + '.jpg';
    if (!src) return texCache[key] = null;
    const t = loader.load(src); t.wrapS = t.wrapT = T.RepeatWrapping; t.anisotropy = 4;
    if (kind === 'a') srgb(t);
    return texCache[key] = t;
  }
  function canvas(w, h, draw) { const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d'), w, h); return c; }
  function canvasTex(c, color) { const t = new T.CanvasTexture(c); t.wrapS = t.wrapT = T.RepeatWrapping; t.anisotropy = 4; if (color) srgb(t); return t; }
  /* grey height canvas -> tangent-space normal map canvas */
  function heightToNormal(c, k) {
    const w = c.width, h = c.height, src = c.getContext('2d').getImageData(0, 0, w, h).data, out = document.createElement('canvas'); out.width = w; out.height = h;
    const g = out.getContext('2d'), img = g.createImageData(w, h), H = (x, y) => src[(((y + h) % h) * w + ((x + w) % w)) * 4] / 255;
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const dx = (H(x + 1, y) - H(x - 1, y)) * k, dy = (H(x, y + 1) - H(x, y - 1)) * k, l = Math.hypot(dx, dy, 1), i = (y * w + x) * 4;
      img.data[i] = (-dx / l * .5 + .5) * 255; img.data[i + 1] = (dy / l * .5 + .5) * 255; img.data[i + 2] = (1 / l * .5 + .5) * 255; img.data[i + 3] = 255;
    }
    g.putImageData(img, 0, 0); return out;
  }
  function noiseCanvas(w, h, f) { // value noise, f = cells; returns grey canvas
    const grid = []; const n = f; for (let i = 0; i < n * n; i++) grid.push(rnd());
    const G = (x, y) => grid[((y % n + n) % n) * n + ((x % n + n) % n)], sm = t => t * t * (3 - 2 * t);
    return canvas(w, h, (g, W, H) => { const im = g.createImageData(W, H);
      for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const u = x / W * n, v = y / H * n, x0 = Math.floor(u), y0 = Math.floor(v), fx = sm(u - x0), fy = sm(v - y0);
        const a = G(x0, y0) * (1 - fx) + G(x0 + 1, y0) * fx, b = G(x0, y0 + 1) * (1 - fx) + G(x0 + 1, y0 + 1) * fx, val = (a * (1 - fy) + b * fy) * 255, i = (y * W + x) * 4;
        im.data[i] = im.data[i + 1] = im.data[i + 2] = val; im.data[i + 3] = 255; }
      g.putImageData(im, 0, 0); });
  }
  const procCache = {};
  /* procedural PBR sets: glaze (ceramic orange peel + variation), wax, feathers, bark, glass-free */
  function proc(kind) {
    if (procCache[kind]) return procCache[kind];
    let set;
    if (kind === 'glaze') {
      const n1 = noiseCanvas(128, 128, 16), n2 = noiseCanvas(128, 128, 5);
      set = { n: canvasTex(heightToNormal(n1, 1.2)), r: canvasTex(canvas(128, 128, (g, w, h) => { g.drawImage(n2, 0, 0); g.globalAlpha = .6; g.fillStyle = '#404040'; g.fillRect(0, 0, w, h); })) };
    } else if (kind === 'wax') {
      const n = noiseCanvas(128, 128, 6); set = { n: canvasTex(heightToNormal(n, .6)), r: canvasTex(canvas(128, 128, (g, w, h) => { g.drawImage(n, 0, 0); g.globalAlpha = .55; g.fillStyle = '#707070'; g.fillRect(0, 0, w, h); })) };
    } else if (kind === 'feather') {
      const hgt = canvas(256, 256, (g, w, h) => { g.fillStyle = '#808080'; g.fillRect(0, 0, w, h);
        const rows = 14, cols = 10; for (let r = rows; r >= 0; r--) for (let c = -1; c <= cols; c++) {
          const x = (c + (r % 2) * .5) * w / cols, y = r * h / rows, rw = w / cols * .62, rh = h / rows * 1.5;
          const gr = g.createLinearGradient(x, y - rh * .2, x, y + rh); gr.addColorStop(0, '#d8d8d8'); gr.addColorStop(1, '#505050');
          g.fillStyle = gr; g.beginPath(); g.moveTo(x - rw, y); g.quadraticCurveTo(x - rw, y + rh, x, y + rh); g.quadraticCurveTo(x + rw, y + rh, x + rw, y); g.closePath(); g.fill();
          g.strokeStyle = 'rgba(255,255,255,.16)'; g.lineWidth = 1; for (let k = -3; k <= 3; k++) { g.beginPath(); g.moveTo(x + k * rw / 4, y + 2); g.lineTo(x + k * rw / 9, y + rh * .9); g.stroke(); } } });
      set = { n: canvasTex(heightToNormal(hgt, 2.2)), r: canvasTex(canvas(8, 8, (g) => { g.fillStyle = '#d0d0d0'; g.fillRect(0, 0, 8, 8); })),
        a: canvasTex(canvas(256, 256, (g, w, h) => { g.fillStyle = '#b09878'; g.fillRect(0, 0, w, h); g.globalCompositeOperation = 'multiply'; g.globalAlpha = .6; g.drawImage(hgt, 0, 0);
          g.globalAlpha = 1; const bars = g.createLinearGradient(0, 0, w, h); bars.addColorStop(0, 'rgba(255,255,255,0)'); bars.addColorStop(.5, 'rgba(120,90,60,.5)'); bars.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = bars; g.fillRect(0, 0, w, h); }), true) };
    } else if (kind === 'bark') {
      const hgt = canvas(128, 256, (g, w, h) => { g.fillStyle = '#707070'; g.fillRect(0, 0, w, h);
        for (let i = 0; i < 70; i++) { const x = rnd() * w, y = rnd() * h, l = 40 + rnd() * 120; g.strokeStyle = `rgba(${rnd() < .5 ? '255,255,255' : '0,0,0'},${.15 + rnd() * .25})`; g.lineWidth = 2 + rnd() * 4;
          g.beginPath(); g.moveTo(x, y); g.bezierCurveTo(x + 8, y + l / 3, x - 8, y + l * .66, x + 2, y + l); g.stroke(); } });
      set = { n: canvasTex(heightToNormal(hgt, 2)), r: canvasTex(canvas(8, 8, g => { g.fillStyle = '#e0e0e0'; g.fillRect(0, 0, 8, 8); })) };
    }
    return procCache[kind] = set;
  }

  /* ------------------------------------------------------------------ materials */
  /* spec = photo set name | { proc, color, rough, metal, tile, nrm, opacity, emissive, ... }. tile = metres per texture repeat. */
  const matCache = {};
  const MAT = {
    walnut: { tex: 'walnut', tile: 1.1, rough: 1 }, darkwood: { tex: 'dark_wood', tile: 1.1, rough: 1 }, oak: { tex: 'old_wood_floor', tile: 1.2, rough: 1 },
    cherry: { tex: 'lacquered_cherry_wood', tile: 1.1 }, veneer: { tex: 'walnut_veneer', tile: 1.1 }, pine: { tex: 'rough_pine_door', tile: .6 }, whiteoak: { tex: 'white_oak_veneer', tile: 1.1 },
    brass: { tex: 'brass_aged', tile: .3, metal: 1, rough: 1, tint: 0xf0d8a0 }, copper: { tex: 'copper_hammered', tile: .4, metal: 1, rough: 1, tint: 0xe8b090 },
    iron: { tex: 'cast_iron', tile: .4, metal: .9, rough: 1, tint: 0xb0b0b4 }, leather: { tex: 'brown_leather', tile: .4, tint: 0xd8c0a8 }, redleather: { tex: 'leather_red_02', tile: .4 },
    velvet: { tex: 'velour_velvet', tile: .5, tint: 0xffffff }, damask: { tex: 'rose_damask', tile: .4 }, boucle: { tex: 'wool_boucle', tile: .4 }, linen: { tex: 'rough_linen', tile: .3 },
    jacquard: { tex: 'floral_jacquard', tile: .4 }, wool: { tex: 'wool_knit', tile: .3 }, parchment: { tex: 'parchment', tile: .3 }, paper: { tex: 'paper005', tile: .25 },
    plaster: { tex: 'limewash_plaster', tile: .8 }, stone: { tex: 'stone_wall', tile: .8 }, slate: { tex: 'slate_floor', tile: .6 }, basalt: { tex: 'basalt_wall', tile: .8 },
    glaze: { proc: 'glaze', color: 0xeee8dc, rough: .28, tile: .4, nrm: .25 }, glazeBlue: { proc: 'glaze', color: 0x5c7c98, rough: .26, tile: .4, nrm: .25 }, glazeGreen: { proc: 'glaze', color: 0x56705c, rough: .26, tile: .4, nrm: .25 },
    wax: { proc: 'wax', color: 0xeadcb8, rough: .55, tile: .3, nrm: .35, emissive: 0x201408 }, glass: { color: 0xd6e6e4, rough: .04, metal: .05, opacity: .28, noShadow: true },
    amber: { color: 0xd89a3a, rough: .1, opacity: .55, noShadow: true }, water: { color: 0x6f95a0, rough: .04, metal: .1, opacity: .55, noShadow: true },
    feather: { proc: 'feather', color: 0xffffff, rough: 1, tile: .12, nrm: .9 }, featherPale: { proc: 'feather', color: 0xefe2cc, rough: 1, tile: .1, nrm: .8 },
    bark: { proc: 'bark', color: 0x6b5848, rough: 1, tile: .6, nrm: 1 }, black: { color: 0x0a0907, rough: .12 }, eyeAmber: { color: 0xe39a1c, rough: .08, emissive: 0x3a1e00 },
    foliage: { color: 0xffffff, rough: .85, vertexColors: true }
  };
  P.addMaterial = (name, spec) => { MAT[name] = spec; };
  function material(name, o) {
    o = o || {}; const key = (typeof name === 'string' ? name : JSON.stringify(name)) + JSON.stringify(o); if (matCache[key]) return matCache[key];
    const s = Object.assign({}, typeof name === 'string' ? MAT[name] : name, o); if (!s) throw new Error('unknown prop material ' + name);
    const m = new T.MeshStandardMaterial({ roughness: s.rough !== undefined ? s.rough : .8, metalness: s.metal || 0 }); m.color.copy(C(s.color !== undefined ? s.color : (s.tint !== undefined ? s.tint : 0xffffff)));
    const set = s.tex ? { a: photo(s.tex, 'a'), n: photo(s.tex, 'n'), r: photo(s.tex, 'r') } : s.proc ? proc(s.proc) : null;
    if (set) { if (set.a) m.map = set.a; if (set.n) { m.normalMap = set.n; const k = s.nrm !== undefined ? s.nrm : .8; m.normalScale = new T.Vector2(k, k); }
      if (set.r && (s.tex ? s.rough === 1 || s.rough === undefined : true)) { m.roughnessMap = set.r; if (s.tex) m.roughness = 1; } }
    if (s.metal && m.roughnessMap) m.metalness = s.metal;
    if (s.opacity !== undefined && s.opacity < 1) { m.transparent = true; m.opacity = s.opacity; m.depthWrite = false; }
    if (s.emissive !== undefined) m.emissive = C(s.emissive);
    if (s.emissiveIntensity !== undefined) m.emissiveIntensity = s.emissiveIntensity;
    if (s.vertexColors) m.vertexColors = true;
    m.userData.tile = s.tile || 1; m.userData.noShadow = !!s.noShadow; m.userData.setName = typeof name === 'string' ? name : 'custom';
    return matCache[key] = m;
  }
  P.material = material;

  /* ------------------------------------------------------------------ geometry primitives (uv in metres) */
  function geo(pos, nor, uv, idx, col) {
    const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new T.Float32BufferAttribute(nor, 3));
    g.setAttribute('uv', new T.Float32BufferAttribute(uv, 2)); if (col) g.setAttribute('color', new T.Float32BufferAttribute(col, 3)); g.setIndex(idx); return g;
  }
  /* lathe: profile = [[r, y, 'h'?], ...] bottom to top on the OUTSIDE (flag 'h' = hard edge). Analytic normals, seam-safe UVs. */
  function lathe(profile, seg, o) {
    o = o || {}; seg = seg || 28; const pos = [], nor = [], uv = [], idx = [], n = profile.length, sa = o.arc || TAU;
    const segN = []; for (let i = 0; i < n - 1; i++) { const dr = profile[i + 1][0] - profile[i][0], dy = profile[i + 1][1] - profile[i][1], l = Math.hypot(dr, dy) || 1; segN.push([dy / l, -dr / l, l]); }
    const rows = []; let run = 0; const cum = [0]; for (let i = 0; i < n - 1; i++) { run += segN[i][2]; cum.push(run); }
    for (let i = 0; i < n; i++) {
      const p = profile[i], hard = p[2] === 'h';
      const a = segN[i - 1], b = segN[i];
      if (hard && a && b) { rows.push({ p, nn: a, v: cum[i] }); rows.push({ p, nn: b, v: cum[i] }); }
      else { const nn = a && b ? [a[0] + b[0], a[1] + b[1]] : (a || b); const l = Math.hypot(nn[0], nn[1]) || 1; rows.push({ p, nn: [nn[0] / l, nn[1] / l], v: cum[i] }); }
    }
    rows.forEach(rw => { for (let j = 0; j <= seg; j++) { const th = j / seg * sa, c = Math.cos(th), s = Math.sin(th), r = rw.p[0];
      pos.push(r * c, rw.p[1], r * s); nor.push(rw.nn[0] * c, rw.nn[1], rw.nn[0] * s); uv.push(th * Math.max(r, .004) * (o.uvR || 1) + (o.uvR ? 0 : th * Math.max(r, .004) - th * Math.max(r, .004)), rw.v); } });
    // uv u: arc length around at that radius would shear; use circumference of the max radius so u tiles evenly
    let rmax = 0.004; profile.forEach(p => rmax = Math.max(rmax, p[0]));
    for (let k = 0; k < rows.length; k++) for (let j = 0; j <= seg; j++) uv[(k * (seg + 1) + j) * 2] = j / seg * sa * rmax;
    for (let k = 0; k < rows.length - 1; k++) { if (rows[k].p === rows[k + 1].p) continue; for (let j = 0; j < seg; j++) { const a = k * (seg + 1) + j, b = a + 1, c = a + seg + 1, d = c + 1; idx.push(a, c, b, b, c, d); } }
    return geo(pos, nor, uv, o.flip ? idx.reverse() : idx);
  }
  /* turn a smooth profile out of corner points with rounded corners: [[r,y,radius?],...] -> denser [[r,y],...] */
  function fillet(pts, step) {
    step = step || 5; const out = [];
    for (let i = 0; i < pts.length; i++) {
      const p = pts[i], rad = p[2] || 0; if (!rad || i === 0 || i === pts.length - 1) { out.push([p[0], p[1]]); continue; }
      const a = pts[i - 1], b = pts[i + 1], v1 = [a[0] - p[0], a[1] - p[1]], v2 = [b[0] - p[0], b[1] - p[1]], l1 = Math.hypot(...v1), l2 = Math.hypot(...v2);
      const u1 = [v1[0] / l1, v1[1] / l1], u2 = [v2[0] / l2, v2[1] / l2], ang = Math.acos(Math.max(-1, Math.min(1, u1[0] * u2[0] + u1[1] * u2[1])));
      const d = Math.min(rad / Math.tan(ang / 2), l1 * .48, l2 * .48), s = [p[0] + u1[0] * d, p[1] + u1[1] * d], e = [p[0] + u2[0] * d, p[1] + u2[1] * d];
      for (let k = 0; k <= step; k++) { const t = k / step, it = 1 - t; out.push([it * it * s[0] + 2 * it * t * p[0] + t * t * e[0], it * it * s[1] + 2 * it * t * p[1] + t * t * e[1]]); }
    }
    return out;
  }
  /* rounded box: edges bevelled with radius r. UVs per face in metres. */
  function rbox(w, h, d, r, seg) {
    r = Math.min(r === undefined ? Math.min(w, h, d) * .12 : r, Math.min(w, h, d) / 2 - 1e-4); seg = seg || 3;
    const g = new T.BoxGeometry(w, h, d, seg * 2, seg * 2, seg * 2), p = g.attributes.position, nrm = g.attributes.normal, uv = g.attributes.uv;
    const hx = w / 2 - r, hy = h / 2 - r, hz = d / 2 - r;
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i), y = p.getY(i), z = p.getZ(i), cx = Math.max(-hx, Math.min(hx, x)), cy = Math.max(-hy, Math.min(hy, y)), cz = Math.max(-hz, Math.min(hz, z));
      let dx = x - cx, dy = y - cy, dz = z - cz, l = Math.hypot(dx, dy, dz);
      if (l < 1e-6) { dx = nrm.getX(i); dy = nrm.getY(i); dz = nrm.getZ(i); l = 1; }
      dx /= l; dy /= l; dz /= l; p.setXYZ(i, cx + dx * r, cy + dy * r, cz + dz * r); nrm.setXYZ(i, dx, dy, dz);
    }
    for (let i = 0; i < p.count; i++) { const x = p.getX(i), y = p.getY(i), z = p.getZ(i), ax = Math.abs(nrm.getX(i)), ay = Math.abs(nrm.getY(i)), az = Math.abs(nrm.getZ(i));
      if (ax >= ay && ax >= az) uv.setXY(i, z + d / 2, y + h / 2); else if (ay >= az) uv.setXY(i, x + w / 2, z + d / 2); else uv.setXY(i, x + w / 2, y + h / 2); }
    return g;
  }
  /* sweep a ring along a curve with a radius function: tubes, handles, spouts, branches. rad(t) or number; ry = optional second radius (oval) */
  function sweep(curve, rad, radial, segs, o) {
    o = o || {}; radial = radial || 8; segs = segs || 16; const pos = [], nor = [], uv = [], idx = [], rf = typeof rad === 'function' ? rad : () => rad, ryf = o.ry ? (typeof o.ry === 'function' ? o.ry : () => o.ry) : null;
    const frames = curve.computeFrenetFrames ? curve.computeFrenetFrames(segs, false) : null; let len = 0, prev = curve.getPoint(0);
    for (let i = 0; i <= segs; i++) {
      const t = i / segs, c = curve.getPoint(t); len += c.distanceTo(prev); prev = c; const N = frames.normals[i], B = frames.binormals[i], r = rf(t), r2 = ryf ? ryf(t) : r;
      for (let j = 0; j <= radial; j++) { const a = j / radial * TAU, ca = Math.cos(a), sa = Math.sin(a);
        const nx = N.x * ca * r2 + B.x * sa * r, ny = N.y * ca * r2 + B.y * sa * r, nz = N.z * ca * r2 + B.z * sa * r; // tangent-plane offset
        pos.push(c.x + nx, c.y + ny, c.z + nz);
        const ex = N.x * ca / (r2 || 1) + B.x * sa / (r || 1), ey = N.y * ca / (r2 || 1) + B.y * sa / (r || 1), ez = N.z * ca / (r2 || 1) + B.z * sa / (r || 1), l = Math.hypot(ex, ey, ez) || 1;
        nor.push(ex / l, ey / l, ez / l); uv.push(j / radial * TAU * Math.max(r, .004), len); } }
    for (let i = 0; i < segs; i++) for (let j = 0; j < radial; j++) { const a = i * (radial + 1) + j, b = a + 1, c = a + radial + 1, d = c + 1; idx.push(a, c, b, b, c, d); }
    const g = geo(pos, nor, uv, idx);
    if (o.caps) { /* flat caps as small fans */ }
    return g;
  }
  const V3 = (x, y, z) => new T.Vector3(x, y, z);
  const curve = (pts, closed) => new T.CatmullRomCurve3(pts.map(p => V3(p[0], p[1], p[2])), !!closed, 'catmullrom', .5);
  function ellipsoid(rx, ry, rz, ws, hs) { const g = new T.SphereGeometry(1, ws || 24, hs || 16); g.scale(rx, ry, rz);
    const p = g.attributes.position, uv = g.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * (rx + rz) * Math.PI, uv.getY(i) * ry * 2); g.computeVertexNormals(); return g; }
  function extrude(shape, depth, bevel, curveSeg) {
    const g = new T.ExtrudeGeometry(shape, { depth, bevelEnabled: bevel > 0, bevelThickness: bevel, bevelSize: bevel, bevelSegments: 3, curveSegments: curveSeg || 14 });
    g.translate(0, 0, -depth / 2); const uv = g.attributes.uv; for (let i = 0; i < uv.count; i++) { /* extrude uv is already in shape units (metres) */ } return g;
  }
  P.geo = { lathe, fillet, rbox, sweep, ellipsoid, extrude, curve };

  /* ------------------------------------------------------------------ builder: collect parts, merge per material */
  function Builder() { this.parts = []; this.extra = []; this.stack = [new T.Matrix4()]; }
  const _m = new T.Matrix4(), _q = new T.Quaternion(), _e = new T.Euler();
  Builder.prototype.local = function (o) { const p = o.p || [0, 0, 0], r = o.r || [0, 0, 0], s = o.s || [1, 1, 1]; _e.set(r[0], r[1], r[2], 'YXZ'); _q.setFromEuler(_e); return new T.Matrix4().compose(V3(p[0], p[1], p[2]), _q, V3(s[0], s[1], s[2])); };
  /* add(geometry, materialName|spec|Material, { p:[x,y,z], r:[rx,ry,rz], s:[sx,sy,sz], tint, mo: materialOverrides, uvo }) */
  Builder.prototype.add = function (g, m, o) {
    o = o || {}; const mat = (m && m.isMaterial) ? m : material(m, o.mo);
    this.parts.push({ g, m: mat, o, mx: this.stack[this.stack.length - 1].clone().multiply(this.local(o)) }); return this;
  };
  /* push/pop a transform so a group of parts can be placed together (books on a shelf, legs of a table) */
  Builder.prototype.push = function (o) { this.stack.push(this.stack[this.stack.length - 1].clone().multiply(this.local(o || {}))); return this; };
  Builder.prototype.pop = function () { this.stack.pop(); return this; };
  Builder.prototype.attach = function (obj) { this.extra.push(obj); return this; };
  Builder.prototype.build = function (name) {
    const groups = new Map(), nm = new T.Matrix3(), v = new T.Vector3(), cc = new T.Color();
    this.parts.forEach(({ g, m, o, mx }) => {
      nm.getNormalMatrix(mx);
      const pa = g.attributes.position, na = g.attributes.normal, ua = g.attributes.uv, ca = g.attributes.color, count = pa.count, tile = m.userData.tile || 1;
      let bucket = groups.get(m); if (!bucket) groups.set(m, bucket = { pos: [], nor: [], uv: [], col: [], idx: [], n: 0, tinted: false });
      if (o.tint !== undefined) { bucket.tinted = true; cc.copy(C(o.tint)); }
      for (let i = 0; i < count; i++) { v.set(pa.getX(i), pa.getY(i), pa.getZ(i)).applyMatrix4(mx); bucket.pos.push(v.x, v.y, v.z);
        v.set(na.getX(i), na.getY(i), na.getZ(i)).applyMatrix3(nm).normalize(); bucket.nor.push(v.x, v.y, v.z);
        const ox = o.uvo ? o.uvo[0] : 0, oy = o.uvo ? o.uvo[1] : 0; bucket.uv.push(((ua ? ua.getX(i) : 0) + ox) / tile, ((ua ? ua.getY(i) : 0) + oy) / tile);
        if (ca) { bucket.col.push(ca.getX(i), ca.getY(i), ca.getZ(i)); bucket.tinted = true; } else if (o.tint !== undefined) bucket.col.push(cc.r, cc.g, cc.b); else bucket.col.push(1, 1, 1); }
      const ix = g.index, flipW = mx.determinant() < 0;
      if (ix) for (let i = 0; i < ix.count; i += 3) { const a = ix.getX(i), b2 = ix.getX(i + 1), c = ix.getX(i + 2); bucket.idx.push(bucket.n + a, flipW ? bucket.n + c : bucket.n + b2, flipW ? bucket.n + b2 : bucket.n + c); }
      else for (let i = 0; i < count; i += 3) bucket.idx.push(bucket.n + i, flipW ? bucket.n + i + 2 : bucket.n + i + 1, flipW ? bucket.n + i + 1 : bucket.n + i + 2);
      bucket.n += count;
    });
    const grp = new T.Group(); grp.name = name || 'prop';
    groups.forEach((b, m) => {
      let mat = m; if (b.tinted && !m.vertexColors) { mat = m.clone(); mat.vertexColors = true; mat.userData = Object.assign({}, m.userData); }
      const mesh = new T.Mesh(geo(b.pos, b.nor, b.uv, b.idx, b.col), mat);
      mesh.castShadow = !m.userData.noShadow; mesh.receiveShadow = true; if (m.transparent) mesh.renderOrder = 2; grp.add(mesh); });
    this.extra.forEach(x => grp.add(x)); return grp;
  };
  P.Builder = Builder;
  const B = () => new Builder();
  const col = c => new T.Color(c);

  /* ================================================================== PROPS ================================================================== */

  /* ---- candles ---- */
  /* a wax candle: tapered pillar, dished top with a pool, run-down drips, a wick. returns group; .userData.flameAt = [x,y,z] */
  P.candle = function (o) {
    o = o || {}; const h = o.h || .16, r = o.r || .016, b = B(), seed = o.seed || 1; _s = 1000 + seed * 77;
    const prof = fillet([[0, 0], [r * 1.08, 0, .004], [r * 1.06, h * .06], [r, h * .9], [r * .9, h - .003, .006], [r * .62, h - .007], [0, h - .011]]);
    b.add(lathe(prof, 20), 'wax', { mo: o.tint ? { color: o.tint } : null });
    const nd = o.drips === undefined ? 3 : o.drips; for (let i = 0; i < nd; i++) { const a = rnd() * TAU, ln = h * (.12 + rnd() * .35), w = r * (.13 + rnd() * .1);
      const c = curve([[Math.cos(a) * r * .98, h - .004, Math.sin(a) * r * .98], [Math.cos(a) * r * 1.07, h - ln * .5, Math.sin(a) * r * 1.07], [Math.cos(a) * r * 1.05, h - ln, Math.sin(a) * r * 1.05]]);
      b.add(sweep(c, t => w * (1 + .55 * t * t), 6, 6), 'wax', { mo: o.tint ? { color: o.tint } : null }); b.add(ellipsoid(w * 1.55, w * 1.2, w * 1.55, 8, 6), 'wax', { p: [Math.cos(a) * r * 1.05, h - ln, Math.sin(a) * r * 1.05], mo: o.tint ? { color: o.tint } : null }); }
    b.add(sweep(curve([[0, h - .012, 0], [0, h + .006, 0], [r * .12, h + .016, 0]]), r * .07, 5, 4), { color: 0x1a1410, rough: .9 });
    const g = b.build('candle'); g.userData.flameAt = [0, h + .012, 0]; g.userData.height = h; return g;
  };
  /* a brass chamberstick with a ring handle and a drip tray, holding a candle */
  P.chamberstick = function (o) {
    o = o || {}; const b = B();
    b.add(lathe(fillet([[0, 0], [.062, 0, .004], [.066, .006], [.064, .014, .006], [.05, .022, .01], [.038, .028], [.016, .034, .006], [.012, .045], [.016, .066, .008], [.02, .08, .004], [.028, .1, .004], [.034, .112, .01], [.036, .124], [.03, .126], [.027, .114], [.02, .108], [0, .106]]), 28), 'brass');
    b.add(sweep(curve([[.056, .012, 0], [.1, .018, 0], [.116, .03, 0], [.1, .042, 0], [.058, .022, 0]]), .005, 6, 14), 'brass', { p: [0, 0, 0] });
    if (o.candle !== false) { const c = P.candle({ h: o.h || .13, r: .016, seed: o.seed || 2 }); c.position.y = .122; const g = b.build('chamberstick'); g.add(c); g.userData.flameAt = [0, .122 + (o.h || .13) + .012, 0]; return g; }
    return b.build('chamberstick');
  };
  /* a tall candlestick with a baluster stem (for hearths and tables) */
  P.candlestick = function (o) {
    o = o || {}; const hh = o.h || .3, b = B(), k = hh / .3;
    b.add(lathe(fillet([[0, 0], [.055 * k, 0, .004], [.058 * k, .01 * k], [.05 * k, .02 * k, .008], [.022 * k, .04 * k, .01], [.016 * k, .07 * k], [.03 * k, .095 * k, .01], [.014 * k, .12 * k], [.012 * k, .17 * k], [.026 * k, .2 * k, .006],
      [.012 * k, .22 * k], [.014 * k, .25 * k], [.03 * k, .262 * k, .008], [.032 * k, .285 * k], [.026 * k, .288 * k], [.022 * k, .272 * k], [0, .268 * k]]), 28), o.metal || 'brass');
    const g = b.build('candlestick'); if (o.candle !== false) { const c = P.candle({ h: o.candleH || .2, r: .0165, seed: o.seed || 3 }); c.position.y = .286 * k; g.add(c); g.userData.flameAt = [0, .286 * k + (o.candleH || .2) + .012, 0]; } return g;
  };
  /* an oil lamp: brass font, a glass chimney with a waist, a wick burner, a little shade optional */
  P.oilLamp = function (o) {
    o = o || {}; const b = B();
    b.add(lathe(fillet([[0, 0], [.055, 0, .004], [.06, .01], [.04, .03, .01], [.016, .05], [.014, .085], [.03, .1, .01], [.062, .125, .02], [.066, .15], [.056, .175, .02], [.03, .185, .006], [.026, .192], [0, .192]]), 28), 'brass');
    b.add(lathe(fillet([[.026, .19], [.03, .2], [.03, .21], [.024, .22]]), 16), 'brass');
    b.add(lathe(fillet([[.0235, .19], [.0235, .2], [.021, .21], [.024, .222, .02], [.03, .245, .04], [.034, .27], [.03, .3, .03], [.022, .335], [.021, .345], [.0195, .345], [.0195, .335], [.027, .3], [.0285, .27], [.0255, .245], [.019, .222], [.0165, .21], [.0185, .2], [.0185, .19]]), 22), 'glass');
    b.add(sweep(curve([[0, .19, 0], [0, .24, 0]]), .005, 6, 2), { color: 0x2a2014, rough: .9 }); b.add(rbox(.02, .001, .012, .0004, 1), { color: 0xe8d8a8, rough: .8 }, { p: [0, .242, 0] });
    b.add(sweep(curve([[.064, .15, 0], [.084, .15, 0], [.088, .12, 0], [.07, .1, 0]]), .004, 6, 10), 'brass');
    const g = b.build('oil lamp'); g.userData.flameAt = [0, .252, 0]; return g;
  };
  P.lampFlameAt = g => g.userData.flameAt;

  /* ---- kettle and teaware ---- */
  /* a round-bellied kettle: lathe body with a rolled lip, a swept spout, a bridge handle with a wooden grip, a domed lid with a knob. */
  P.kettle = function (o) {
    o = o || {}; const k = o.size || 1, m = o.metal || 'copper', b = B(), r = .1 * k, h = .15 * k;
    b.add(lathe(fillet([[0, .004 * k], [r * .7, 0, .003], [r * .98, .004 * k, .02 * k], [r * 1.16, h * .3, .05 * k], [r * 1.05, h * .72, .06 * k], [r * .78, h * .94, .03 * k], [r * .66, h, .004], [r * .6, h - .006 * k], [r * .62, h * .96]]), 36), m);
    b.add(lathe(fillet([[0, h * 1.12], [r * .22, h * 1.09, .02 * k], [r * .6, h * 1.01, .02 * k], [r * .66, h * .995], [r * .6, h * .99]]), 28), m);
    b.add(lathe(fillet([[0, h * 1.12], [r * .12, h * 1.12], [r * .14, h * 1.15, .01 * k], [r * .08, h * 1.19, .01 * k], [0, h * 1.2]]), 16), { tex: 'dark_wood', tile: .2, rough: .5 });
    const sp = curve([[r * .92, h * .2, 0], [r * 1.4, h * .45, 0], [r * 1.7, h * .8, 0], [r * 1.82, h * 1.02, 0]]);
    b.add(sweep(sp, t => (.026 - .017 * t) * k, 14, 14), m);
    b.add(lathe(fillet([[0, 0], [.014 * k, 0], [.02 * k, .006 * k], [.0165 * k, .015 * k], [0, .015 * k]]), 14, { flip: true }), m, { p: [r * 1.82, h * 1.02 + .0, 0], r: [0, 0, -.3] });
    const hd = curve([[-r * 1.02, h * .7, 0], [-r * .72, h * 1.2, 0], [0, h * 1.55, 0], [r * .72, h * 1.2, 0], [r * 1.02, h * .7, 0]]);
    b.add(sweep(hd, .0075 * k, 8, 32), m);
    b.add(sweep(curve([[-r * .34, h * 1.5, 0], [r * .34, h * 1.5, 0]]), .0125 * k, 12, 4), { tex: 'dark_wood', tile: .2, rough: .55 }, { p: [0, .003 * k, 0] });
    return b.build('kettle');
  };
  P.teapot = function (o) {
    o = o || {}; const k = o.size || 1, gl = o.glaze || 'glaze', b = B(), r = .075 * k;
    b.add(lathe(fillet([[0, 0], [r * .6, 0, .002], [r * .66, .006 * k, .008 * k], [r * 1.02, .05 * k, .05 * k], [r * 1.12, .075 * k, .02], [r * .95, .115 * k, .05 * k], [r * .55, .128 * k, .02 * k], [r * .5, .13 * k], [r * .46, .126 * k], [r * .5, .115 * k]]), 32), gl);
    b.add(lathe(fillet([[0, .152 * k], [r * .1, .15 * k], [r * .2, .13 * k, .01], [r * .54, .127 * k, .004], [r * .5, .125 * k]]), 24), gl);
    b.add(lathe(fillet([[0, .152 * k], [r * .13, .154 * k], [r * .12, .17 * k, .01], [0, .174 * k]]), 14), gl);
    b.add(sweep(curve([[r * .9, .03 * k, 0], [r * 1.45, .06 * k, 0], [r * 1.65, .115 * k, 0], [r * 1.9, .15 * k, 0]]), t => (.016 - .007 * t) * k, 10, 12), gl);
    b.add(sweep(curve([[-r * .98, .11 * k, 0], [-r * 1.5, .135 * k, 0], [-r * 1.6, .07 * k, 0], [-r * 1.05, .035 * k, 0]]), .008 * k, 8, 18, { ry: .011 * k }), gl);
    return b.build('teapot');
  };
  P.cup = function (o) {
    o = o || {}; const k = o.size || 1, gl = o.glaze || 'glaze', b = B();
    b.add(lathe(fillet([[0, .008 * k], [.017 * k, .0, .003], [.026 * k, .002 * k, .004 * k], [.04 * k, .03 * k, .02 * k], [.044 * k, .056 * k, .006 * k], [.0425 * k, .0585 * k], [.0395 * k, .056 * k, .004 * k], [.036 * k, .03 * k, .02 * k], [.018 * k, .013 * k, .01 * k], [0, .013 * k]]), 28), gl);
    b.add(sweep(curve([[.043 * k, .05 * k, 0], [.065 * k, .048 * k, 0], [.066 * k, .025 * k, 0], [.038 * k, .018 * k, 0]]), .0045 * k, 8, 14, { ry: .0045 * k }), gl);
    if (o.tea !== false) b.add(lathe([[0, .046 * k], [.0375 * k, .046 * k]], 20), { color: 0x6b3a1a, rough: .05, metal: 0, opacity: 1 });
    return b.build('cup');
  };
  P.saucer = function (o) { o = o || {}; const k = o.size || 1, b = B();
    b.add(lathe(fillet([[0, .004 * k], [.026 * k, 0, .002], [.034 * k, .001], [.07 * k, .009 * k, .02 * k], [.078 * k, .014 * k, .005 * k], [.077 * k, .0155 * k], [.07 * k, .011 * k, .004 * k], [.03 * k, .0055 * k], [.0, .0055 * k]]), 36), o.glaze || 'glaze'); return b.build('saucer'); };
  P.mug = function (o) { o = o || {}; const k = o.size || 1, b = B(), gl = o.glaze || 'glazeBlue';
    b.add(lathe(fillet([[0, .006 * k], [.03 * k, 0, .004], [.038 * k, .002 * k, .003], [.04 * k, .08 * k, .004], [.0395 * k, .0815 * k], [.036 * k, .08 * k, .003], [.0355 * k, .008 * k, .01 * k], [0, .008 * k]]), 28), gl);
    b.add(sweep(curve([[.039 * k, .07 * k, 0], [.066 * k, .066 * k, 0], [.066 * k, .028 * k, 0], [.038 * k, .02 * k, 0]]), .005 * k, 8, 14, { ry: .0055 * k }), gl); return b.build('mug'); };
  /* a stoneware jug / pitcher */
  P.jug = function (o) { o = o || {}; const k = o.size || 1, b = B(), gl = o.glaze || 'glazeGreen';
    b.add(lathe(fillet([[0, 0], [.05 * k, 0, .004], [.084 * k, .05 * k, .05 * k], [.088 * k, .1 * k, .04 * k], [.05 * k, .17 * k, .04 * k], [.03 * k, .2 * k, .02 * k], [.04 * k, .216 * k, .008], [.036 * k, .219 * k], [.028 * k, .206 * k]]), 32), gl);
    b.add(sweep(curve([[.07 * k, .17 * k, 0], [.12 * k, .17 * k, 0], [.13 * k, .1 * k, 0], [.088 * k, .06 * k, 0]]), .009 * k, 8, 18, { ry: .012 * k }), gl); return b.build('jug'); };
  /* round glass jar with a cork stopper, optional contents colour */
  P.jar = function (o) { o = o || {}; const k = o.size || 1, b = B(), hh = .16 * k;
    b.add(lathe(fillet([[.0, .0], [.04 * k, 0, .003], [.056 * k, .012 * k, .02 * k], [.058 * k, hh * .7], [.05 * k, hh * .9, .02 * k], [.028 * k, hh, .008], [.026 * k, hh + .016 * k], [.0235 * k, hh + .016 * k], [.0235 * k, hh], [.04 * k, hh * .88], [.052 * k, hh * .68], [.05 * k, .016 * k], [0, .014 * k]]), 28), 'glass');
    if (o.fill !== null) b.add(lathe(fillet([[0, .016 * k], [.049 * k, .017 * k, .004], [.0505 * k, hh * .5], [.04 * k, hh * .68, .02 * k], [0, hh * .68]]), 24), { color: o.fill || 0xc8902c, rough: .2, opacity: .85, noShadow: true });
    b.add(lathe(fillet([[0, hh * .96], [.021 * k, hh * .96], [.026 * k, hh + .018 * k, .003], [0, hh + .018 * k]]), 14), { color: 0x9a7448, rough: .9, nrm: 0 }); return b.build('jar'); };

  /* ---- books ---- */
  /* adds one hardback standing on its tail to builder b, spine facing +z. w = cover width (depth into the shelf), h = height, d = thickness.
   * Cover boards with bevelled edges, a rounded spine, a page block set in from the edges, gilt bands and a title panel. Origin: centre of the base. */
  function bookInto(b, o) {
    const w = o.w || .15, h = o.h || .22, d = o.d || .035, c = o.color !== undefined ? o.color : 0x6b2b25, t = Math.min(.003, d * .13), cover = o.cover || 'leather';
    b.push({ p: [0, h / 2, 0] });
    b.add(rbox(t, h, w, t * .4, 2), cover, { p: [-(d / 2 - t / 2), 0, 0], tint: c });
    b.add(rbox(t, h, w, t * .4, 2), cover, { p: [d / 2 - t / 2, 0, 0], tint: c });
    const barrel = new T.CylinderGeometry(d / 2, d / 2, h, 12, 1, true, -Math.PI / 2, Math.PI); { const ua = barrel.attributes.uv; for (let i = 0; i < ua.count; i++) ua.setXY(i, ua.getX(i) * d * 1.57, ua.getY(i) * h); }
    b.add(barrel, cover, { p: [0, 0, w / 2], tint: c });
    b.add(rbox(d - 2 * t + .0006, h - .007, w - .01, .0008, 1), 'paper', { p: [0, 0, -.003], mo: { color: o.pages || 0xe4d9bc } });
    const bands = o.bands === undefined ? 2 : o.bands, gold = { tex: 'brass_aged', tile: .2, metal: 1, rough: .35, tint: 0xf2d890 };
    for (let i = 0; i < bands; i++) { const y = (i - (bands - 1) / 2) * h * .3 + h * .06; b.add(rbox(d * 1.04, .004, .0016, .0005, 1), gold, { p: [0, y, w / 2 + d / 2 - .0004] }); }
    if (o.title !== false) b.add(rbox(d * .62, h * .22, .0012, .0004, 1), { color: 0xe6d8b0, rough: .6 }, { p: [0, h * .22, w / 2 + d / 2 - .0002] });
    b.pop();
  }
  P.book = function (o) { const b = B(); bookInto(b, o || {}); const g = b.build('book'); g.userData.size = [(o || {}).w || .15, (o || {}).h || .22, (o || {}).d || .035]; return g; };
  /* a pile of lying books, each a little askew */
  P.bookStack = function (o) {
    o = o || {}; const n = o.n || 4, cols = o.colors || [0x6b2b25, 0x2f4a3c, 0x2c3e5a, 0x5a4326, 0x7a5a2c, 0x3b2a40, 0x8a3b2a, 0x20303a]; _s = 90 + (o.seed || 1) * 13;
    const b = B(); let y = 0;
    for (let i = 0; i < n; i++) { const w = rr(.14, .2), d = rr(.022, .045), l = rr(.2, .28), c = cols[Math.floor(rnd() * cols.length)];
      b.push({ p: [rr(-.015, .015), y, 0], r: [0, rr(-.25, .25) + (i % 2 ? .1 : 0), 0] }); b.push({ p: [l / 2, d / 2, 0], r: [0, 0, Math.PI / 2] });
      bookInto(b, { w, h: l, d, color: c }); b.pop(); b.pop(); y += d + .0005; }
    const g = b.build('book stack'); g.userData.height = y; return g;
  };
  /* a run of books for a shelf bay: spines toward +z, some leaning, some gaps. Adds into builder b at its current transform. */
  function shelfBooks(b, width, height, seed, depth) {
    _s = 500 + seed * 31; const cols = [0xa04a3a, 0x3f7058, 0x405e8c, 0x8c6c3a, 0xb08840, 0x6c4c7c, 0xc0603e, 0x38607a, 0x708040, 0x94705a, 0xcdb284, 0x7a5448, 0xd8c8a0, 0x5a7a8a]; let x = .012;
    while (x < width - .05) {
      if (rnd() < .07) { x += rr(.05, .14); continue; }
      const d = rr(.022, .05), h = Math.min(height - .02, rr(.18, .3)), w = Math.min(depth - .03, rr(.13, .2)), c = cols[Math.floor(rnd() * cols.length)];
      if (x + d > width - .01) break;
      b.push({ p: [x + d / 2, 0, -w / 2 + depth / 2 - .02], r: [0, 0, rnd() < .05 ? rr(-.3, -.08) : 0] }); bookInto(b, { w, h, d, color: c, bands: rnd() < .5 ? 2 : 3, title: rnd() < .8 }); b.pop(); x += d + .0015;
    }
  }
  P.shelfBooks = function (width, height, seed, depth) { const b = B(); shelfBooks(b, width, height, seed || 1, depth || .25); return b.build('books'); };

  /* ---- furniture ---- */
  const turnedLeg = (h, r, fl) => lathe(fillet([[0, 0], [r * .7, 0, .003], [r * .75, .01], [r * .62, .06 * h / .45, .02], [r * .95, .12 * h / .45, .012], [r * .66, .17 * h / .45, .015], [r * .66, h * .55], [r * .88, h * .62, .01], [r * .86, h * .7], [r * .8, h - .005], [r * .8, h]]), fl || 14);
  /* a wing-back armchair: rolled arms, tall curved wings, a crowned seat cushion, turned feet, brass nail trim. faces +z. */
  P.wingback = function (o) {
    o = o || {}; const f = o.fabric || 'velvet', tint = o.tint !== undefined ? o.tint : 0x8a4048, wood = o.wood || 'walnut', b = B(), fo = tint !== undefined ? { tint } : {};
    [[-.31, -.29], [.31, -.29], [-.31, .29], [.31, .29]].forEach(([x, z]) => b.add(turnedLeg(.16, .035), wood, { p: [x, 0, z] }));
    b.add(rbox(.7, .06, .64, .02, 2), wood, { p: [0, .19, 0] });
    b.add(rbox(.72, .12, .66, .05, 3), f, Object.assign({ p: [0, .27, 0] }, fo));
    b.add(ellipsoid(.29, .075, .27, 22, 12), f, Object.assign({ p: [0, .385, .04] }, fo));
    b.add(rbox(.5, .05, .5, .02, 2), f, Object.assign({ p: [0, .35, .04] }, fo));
    const back = new T.Shape(); back.moveTo(-.33, 0); back.lineTo(.33, 0); back.lineTo(.33, .56); back.quadraticCurveTo(.33, .74, .17, .76); back.quadraticCurveTo(0, .8, -.17, .76); back.quadraticCurveTo(-.33, .74, -.33, .56); back.closePath();
    b.add(extrude(back, .11, .035, 12), f, Object.assign({ p: [0, .33, -.27], r: [-.2, 0, 0] }, fo));
    const wing = new T.Shape(); wing.moveTo(0, 0); wing.lineTo(0, .54); wing.quadraticCurveTo(0, .74, .12, .72); wing.quadraticCurveTo(.3, .68, .36, .42); wing.lineTo(.4, .1); wing.quadraticCurveTo(.36, 0, .2, 0); wing.closePath();
    [-1, 1].forEach(sd => { b.add(extrude(wing, .085, .04, 14), f, Object.assign({ p: [sd * .325, .31, -.3], r: [0, Math.PI / 2 * -1, sd * .1] }, fo));
      b.add(sweep(curve([[sd * .33, .33, .12], [sd * .335, .5, .1], [sd * .335, .74, .02], [sd * .33, .9, -.14], [sd * .3, 1.0, -.27]]), t => .042 - .012 * t, 12, 14, { ry: .05 }), f, Object.assign({}, fo)); });
    [-1, 1].forEach(sd => { b.add(rbox(.12, .14, .5, .04, 2), f, Object.assign({ p: [sd * .335, .4, .05] }, fo));
      b.add(sweep(curve([[sd * .335, .5, -.2], [sd * .345, .52, .05], [sd * .335, .5, .3]]), .062, 14, 8, { ry: .055 }), f, Object.assign({}, fo));
      b.add(ellipsoid(.06, .06, .045, 12, 8), f, Object.assign({ p: [sd * .335, .5, .3] }, fo)); });
    for (let i = 0; i < 13; i++) b.add(ellipsoid(.0065, .0065, .005, 6, 4), 'brass', { p: [-.34 + i * .0567, .252, .333] });
    return b.build('wingback chair');
  };
  /* a spindle-back dining chair with turned legs, a saddle seat and a curved top rail. faces +z. */
  P.chair = function (o) {
    o = o || {}; const wood = o.wood || 'walnut', b = B();
    [[-.2, -.19], [.2, -.19], [-.2, .2], [.2, .2]].forEach(([x, z]) => b.add(turnedLeg(.44, .021, 12), wood, { p: [x, 0, z] }));
    b.add(rbox(.46, .035, .44, .014, 2), wood, { p: [0, .455, .005] });
    b.add(rbox(.4, .04, .02, .007, 1), wood, { p: [0, .41, .205] }); b.add(rbox(.4, .04, .02, .007, 1), wood, { p: [0, .41, -.195] });
    [-.2, .2].forEach(x => b.add(rbox(.02, .035, .4, .006, 1), wood, { p: [x, .24, 0] }));
    [-.2, .2].forEach(x => b.add(sweep(curve([[x, .44, -.19], [x, .62, -.2], [x, .84, -.225]]), .016, 10, 6), wood));
    b.add(sweep(curve([[-.215, .82, -.222], [-.1, .845, -.226], [.1, .845, -.226], [.215, .82, -.222]]), .016, 10, 14, { ry: .026 }), wood);
    [-.12, -.04, .04, .12].forEach(x => b.add(lathe(fillet([[0, 0], [.009, 0], [.011, .08], [.0075, .17], [.0085, .2], [0, .2]]), 8), wood, { p: [x, .485, -.205], r: [-.1, 0, 0] }));
    b.add(rbox(.4, .03, .02, .008, 1), wood, { p: [0, .52, -.2], r: [-.1, 0, 0] });
    return b.build('chair');
  };
  /* a writing desk: moulded top with a leather inlay, two drawer pedestals with brass pulls, a knee-hole, a back gallery. sitter at +z. */
  P.desk = function (o) {
    o = o || {}; const w = o.w || 1.5, d = o.d || .75, h = o.h || .76, wood = o.wood || 'walnut', leather = o.leather || 'redleather', b = B();
    b.add(rbox(w, .04, d, .014, 3), wood, { p: [0, h - .02, 0] });
    b.add(rbox(w - .03, .022, d - .03, .008, 2), wood, { p: [0, h - .055, 0] });
    b.add(rbox(w - .16, .004, d - .16, .001, 1), leather, { p: [0, h + .0015, 0], mo: o.leatherTint ? { color: o.leatherTint } : null });
    b.add(rbox(w - .15, .006, .012, .002, 1), 'brass', { p: [0, h + .003, d / 2 - .074] }); b.add(rbox(w - .15, .006, .012, .002, 1), 'brass', { p: [0, h + .003, -d / 2 + .074] });
    const pw = .42, ph = h - .08;
    [-1, 1].forEach(sd => { const x = sd * (w / 2 - pw / 2 - .035);
      b.add(rbox(pw, ph - .06, d - .08, .01, 2), wood, { p: [x, ph / 2, -.005] }); b.add(rbox(pw + .02, .05, d - .06, .012, 2), wood, { p: [x, .03, -.005] });
      [[.1, .15], [.25, .15], [.43, .2]].forEach(([y, hh]) => { b.add(rbox(pw - .04, hh - .02, .02, .006, 2), wood, { p: [x, y + .08, d / 2 - .035], tint: 0xe8d6c4 });
        b.add(rbox(pw - .08, hh - .06, .006, .003, 1), wood, { p: [x, y + .08, d / 2 - .024] });
        b.add(lathe(fillet([[0, 0], [.012, 0], [.011, .006], [.006, .012], [0, .014]]), 10), 'brass', { p: [x, y + .08, d / 2 - .025], r: [Math.PI / 2, 0, 0] });
        b.add(sweep(curve([[x - .035, y + .08, d / 2 - .012], [x - .03, y + .066, d / 2 + .004], [x + .03, y + .066, d / 2 + .004], [x + .035, y + .08, d / 2 - .012]]), .0035, 6, 12), 'brass'); }); });
    b.add(rbox(w - 2 * pw - .1, .5, .02, .006, 1), wood, { p: [0, h - .34, -d / 2 + .045] });
    if (o.gallery !== false) { b.add(rbox(w - .1, .09, .016, .005, 1), wood, { p: [0, h + .045, -d / 2 + .05] });
      for (let i = -6; i <= 6; i++) b.add(lathe(fillet([[0, 0], [.007, 0], [.009, .018], [.006, .045], [.007, .075], [0, .085]]), 8), wood, { p: [i * (w - .2) / 12, h, -d / 2 + .05] }); }
    return b.build('desk');
  };
  /* a round pedestal table with a dished top and three carved feet. */
  P.roundTable = function (o) {
    o = o || {}; const r = o.r || .42, h = o.h || .62, wood = o.wood || 'walnut', b = B();
    b.add(lathe(fillet([[0, h - .045], [r * .6, h - .045, .004], [r, h - .035, .016], [r, h, .006], [r - .012, h + .006], [r - .03, h - .004, .004], [r - .045, h - .004], [0, h - .006]]), 48), wood);
    b.add(lathe(fillet([[0, .09], [.07, .09, .02], [.045, .14, .02], [.03, .17], [.055, .24, .03], [.026, .3], [.03, .42], [.06, .5, .04], [.045, h - .06, .012], [.09, h - .05]]), 28), wood);
    for (let i = 0; i < 3; i++) { const a = i / 3 * TAU + .3; b.add(sweep(curve([[0, .1, 0], [Math.cos(a) * .16, .09, Math.sin(a) * .16], [Math.cos(a) * .27, .05, Math.sin(a) * .27], [Math.cos(a) * .3, .0, Math.sin(a) * .3]]), t => .032 - .016 * t, 10, 12), wood); }
    return b.build('round table');
  };
  /* a tall bookcase with a stepped cornice, plinth, fixed shelves and its books. origin: floor, centre; faces +z. */
  P.bookcase = function (o) {
    o = o || {}; const w = o.w || 1.1, h = o.h || 2.2, d = o.d || .32, wood = o.wood || 'walnut', n = o.shelves || 5, t = .025, b = B(), books = o.books !== false;
    [-1, 1].forEach(sd => b.add(rbox(t * 1.4, h - .16, d, .008, 2), wood, { p: [sd * (w / 2 - t * .7), h / 2 + .02, 0] }));
    b.add(rbox(w - .02, h - .2, .012, .003, 1), wood, { p: [0, h / 2 + .02, -d / 2 + .008], tint: 0xb0a090 });
    b.add(rbox(w + .02, .1, d + .02, .012, 2), wood, { p: [0, .05, .01] }); b.add(rbox(w - .04, .02, d - .01, .006, 1), wood, { p: [0, .11, 0] });
    b.add(rbox(w + .06, .05, d + .05, .014, 2), wood, { p: [0, h - .055, .02] }); b.add(rbox(w + .1, .035, d + .08, .014, 2), wood, { p: [0, h - .01, .035] });
    for (let i = 0; i < 24; i++) b.add(ellipsoid(.011, .011, .011, 6, 4), wood, { p: [-w / 2 + .04 + i * (w - .08) / 23, h - .095, d / 2 + .0] });
    const top = h - .16, bot = .13, gap = (top - bot) / n;
    for (let i = 0; i <= n; i++) { const y = bot + i * gap; b.add(rbox(w - t * 2.6, t * (i === n ? .8 : 1), d - .02, .005, 1), wood, { p: [0, y, 0] });
      if (books && i < n) { b.push({ p: [-w / 2 + t * 1.5, y + t / 2, 0] }); shelfBooks(b, w - t * 3, gap - t, (o.seed || 1) * 7 + i, d - .02); b.pop(); } }
    return b.build('bookcase');
  };
  /* a cast-iron pot-belly stove: ribbed belly, cast feet, a glass-fronted door with a latch, a collar and a flue pipe. */
  P.stove = function (o) {
    o = o || {}; const b = B(), glow = o.glow === undefined ? .6 : o.glow, k = o.size || 1;
    for (let i = 0; i < 4; i++) { const a = i / 4 * TAU + Math.PI / 4; b.add(sweep(curve([[Math.cos(a) * .17 * k, .13, Math.sin(a) * .17 * k], [Math.cos(a) * .21 * k, .07, Math.sin(a) * .21 * k], [Math.cos(a) * .235 * k, .0, Math.sin(a) * .235 * k]]), t => .02 - .007 * t, 8, 10), 'iron'); }
    b.add(lathe(fillet([[0, .13], [.2 * k, .13, .006], [.205 * k, .16], [.19 * k, .17, .004], [.24 * k, .26, .05], [.265 * k, .4, .06], [.25 * k, .52, .05], [.19 * k, .62, .04], [.17 * k, .66, .015], [.16 * k, .69]]), 36), 'iron');
    [.23, .31, .39, .47].forEach((y, i) => { const m = (i === 1 || i === 2) ? .26 : i ? .2 : .2; b.add(lathe(fillet([[m * k - .004, y], [m * k + .02, y + .006, .004], [m * k - .004, y + .014]]), 36), 'iron'); });
    b.add(lathe(fillet([[.15 * k, .69], [.2 * k, .695, .004], [.205 * k, .71], [.15 * k, .73, .01], [.1 * k, .74], [.1 * k, .72]]), 32), 'iron');
    b.add(lathe(fillet([[.06 * k, .74], [.075 * k, .75, .003], [.06 * k, .76], [.058 * k, 1.35], [.07 * k, 1.36, .003], [.068 * k, 1.4], [.058 * k, 1.4]]), 20), 'iron');
    b.add(lathe(fillet([[.057 * k, 1.2], [.07 * k, 1.21], [.07 * k, 1.23], [.057 * k, 1.24]]), 20), 'brass');
    b.push({ p: [0, .36, .262 * k] });
    b.add(rbox(.2 * k, .22, .02, .008, 2), 'iron'); b.add(rbox(.12 * k, .12, .012, .004, 1), { color: 0xffb25a, rough: .3, emissive: 0xff7a22 }, { p: [0, 0, .008], mo: { emissiveIntensity: glow } });
    b.add(rbox(.13 * k, .13, .004, .002, 1), { color: 0x201810, rough: .08, opacity: .35, noShadow: true }, { p: [0, 0, .016] });
    b.add(sweep(curve([[.09 * k, .0, .012], [.11 * k, .0, .03], [.11 * k, -.04, .035]]), .005, 6, 8), 'brass'); b.pop();
    return b.build('stove');
  };
  /* a stone hearth with an arched firebox, a mantel slab, an iron grate, andirons and logs. Faces +z. */
  P.hearth = function (o) {
    o = o || {}; const w = o.w || 1.9, h = o.h || 1.5, b = B(); _s = 77; const fw = .9, fh = .8, d = .35;
    const blocks = (x0, x1, y0, y1, bh) => { for (let y = y0, row = 0; y < y1 - .01; y += bh, row++) { let x = x0 + (row % 2 ? .12 : 0); while (x < x1 - .02) { const bw = Math.min(rr(.24, .4), x1 - x); b.add(rbox(bw - .008, bh - .008, d, .012, 2), 'stone', { p: [x + bw / 2, y + bh / 2, 0], uvo: [rnd(), rnd()], tint: new T.Color().setHSL(.08, .08, .5 + rr(-.08, .08)).getHex() }); x += bw; } } };
    blocks(-w / 2, -fw / 2, 0, h, .26); blocks(fw / 2, w / 2, 0, h, .26);
    const n = 9, ar = fw / 2; for (let i = 0; i < n; i++) { const am = Math.PI * ((i + .5) / n);
      b.add(rbox(.2, .26, d, .01, 2), 'stone', { p: [Math.cos(am) * (ar + .08), fh + Math.sin(am) * (ar + .08), 0], r: [0, 0, am - Math.PI / 2], tint: 0xbdb2a4 }); }
    blocks(-fw / 2 - .02, fw / 2 + .02, fh + ar + .17, h - .08, .22);
    b.add(rbox(w + .16, .09, d + .14, .02, 2), 'oak', { p: [0, h, .04] });
    b.add(rbox(fw, .04, d + .12, .012, 2), 'slate', { p: [0, .02, .1] });
    b.add(rbox(fw, fh + ar, .04, .004, 1), { color: 0x0e0b09, rough: 1 }, { p: [0, (fh + ar) / 2, -d / 2 + .04] });
    for (let i = 0; i < 6; i++) b.add(sweep(curve([[-.28 + i * .112, .16, .22], [-.28 + i * .112, .16, -.1]]), .0085, 6, 2), 'iron');
    b.add(sweep(curve([[-.34, .16, .22], [.34, .16, .22]]), .012, 6, 2), 'iron'); b.add(sweep(curve([[-.34, .16, -.1], [.34, .16, -.1]]), .012, 6, 2), 'iron');
    [-1, 1].forEach(sd => { b.add(sweep(curve([[sd * .36, 0, .22], [sd * .36, .16, .22]]), .012, 6, 4), 'iron'); b.add(lathe(fillet([[0, .16], [.02, .16], [.026, .2, .01], [.02, .24], [.03, .27, .008], [0, .3]]), 12), 'iron', { p: [sd * .36, 0, .22] }); });
    [[-.1, .21, .06, .22, 0], [.12, .21, 0, .2, .15], [0, .31, .04, .17, -.1]].forEach(([x, y, z, r, ry], i) => { const len = .55 - i * .05;
      b.add(lathe(fillet([[0, -len / 2], [r * .9 * .5, -len / 2], [r * .5, -len / 2 + .02, .01], [r * .49, len / 2 - .02], [r * .45, len / 2], [0, len / 2]]), 14), 'bark', { p: [x, y, z], r: [0, ry, Math.PI / 2] }); });
    b.add(ellipsoid(.3, .03, .12, 12, 6), { color: 0xff8a30, rough: .5, emissive: 0xff5a10 }, { p: [0, .19, .03], mo: { emissiveIntensity: .9 } });
    const g = b.build('hearth'); g.userData.fireAt = [0, .3, .05]; g.userData.size = [w, h, d]; return g;
  };
  /* ---- the owl ---- */
  /* a barn-owl-ish perched owl (about 28 cm): egg body on a lathe profile, heart-shaped facial disc, amber eyes with pupils, hooked beak, folded wings with
   * a feather normal map, tail, feet gripping a branch stub. Faces +z. */
  P.owl = function (o) {
    o = o || {}; const k = o.size || 1, b = B(), body = o.pale ? 'featherPale' : 'feather', mo = o.tint ? { mo: { color: o.tint } } : {}; _s = 31;
    b.add(sweep(curve([[-.14 * k, .02 * k, .0], [0, .03 * k, 0], [.14 * k, .02 * k, 0]]), .016 * k, 10, 6), 'bark', { p: [0, 0, .0] });
    b.add(lathe(fillet([[0, .03 * k], [.05 * k, .04 * k, .02], [.088 * k, .1 * k, .04], [.098 * k, .17 * k, .05], [.082 * k, .24 * k, .04], [.06 * k, .285 * k, .02], [0, .295 * k]]), 28), body, Object.assign({ s: [1, 1, .92], r: [-.12, 0, 0] }, mo));
    b.add(ellipsoid(.085 * k, .09 * k, .06 * k, 18, 12), { proc: 'feather', color: 0xefe4cf, rough: 1, tile: .22, nrm: .6 }, { p: [0, .13 * k, .066 * k], r: [-.1, 0, 0] });   // breast
    // head
    b.add(ellipsoid(.082 * k, .07 * k, .074 * k, 22, 14), body, Object.assign({ p: [0, .335 * k, .01 * k] }, mo));
    [-1, 1].forEach(sd => { const fd = ellipsoid(.052 * k, .056 * k, .016 * k, 18, 12);
      b.add(fd, { proc: 'feather', color: 0xf3e9d6, rough: 1, tile: .15, nrm: .5 }, { p: [sd * .036 * k, .335 * k, .074 * k], r: [0, sd * -.32, 0] });
      b.add(ellipsoid(.021 * k, .021 * k, .014 * k, 14, 10), 'eyeAmber', { p: [sd * .036 * k, .342 * k, .086 * k] });
      b.add(ellipsoid(.011 * k, .011 * k, .008 * k, 10, 8), 'black', { p: [sd * .036 * k, .342 * k, .0975 * k] });
      b.add(ellipsoid(.0035 * k, .0035 * k, .003 * k, 6, 4), { color: 0xffffff, rough: .1, emissive: 0x777777 }, { p: [sd * .031 * k, .349 * k, .1 * k] });
      b.add(sweep(curve([[sd * .02 * k, .38 * k, .02 * k], [sd * .045 * k, .402 * k, .015 * k], [sd * .06 * k, .415 * k, 0]]), t => (.014 - .01 * t) * k, 8, 8), body, mo);   // ear tufts
      // folded wing: a long sweep that tapers down the back
      const wg = curve([[sd * .082 * k, .24 * k, -.02 * k], [sd * .098 * k, .16 * k, -.045 * k], [sd * .082 * k, .08 * k, -.07 * k], [sd * .05 * k, .02 * k, -.1 * k]]);
      b.add(sweep(wg, t => (.036 - .014 * t) * k, 12, 14, { ry: t => (.016 - .008 * t) * k }), body, Object.assign({ tint: 0xc8b8a0 }, mo));
      // toes
      for (let i = -1; i <= 1; i++) { b.add(sweep(curve([[sd * .036 * k + i * .006 * k, .034 * k, .02 * k], [sd * .036 * k + i * .01 * k, .03 * k, .045 * k], [sd * .036 * k + i * .012 * k, .018 * k, .054 * k]]), .005 * k, 6, 6), { color: 0xcdbb96, rough: .8 });
        b.add(ellipsoid(.004 * k, .004 * k, .008 * k, 6, 4), 'black', { p: [sd * .036 * k + i * .012 * k, .016 * k, .06 * k] }); } });
    b.add(new T.ConeGeometry(.012 * k, .03 * k, 10, 1).rotateX(Math.PI / 2 + .35), { color: 0xd8c6a0, rough: .55 }, { p: [0, .318 * k, .098 * k] });
    b.add(sweep(curve([[0, .09 * k, -.07 * k], [0, .05 * k, -.11 * k], [0, .0, -.15 * k]]), t => (.05 - .02 * t) * k, 12, 8, { ry: .012 * k }), body, Object.assign({ tint: 0xb4a48c }, mo));  // tail
    return b.build('owl');
  };

  /* ---- puzzle boxes ---- */
  /* a Japanese-style trick box in marquetry: rounded body, inlaid panels in contrasting woods, brass corner caps, a hidden seam, a small keyhole. w ~ .22 */
  P.puzzleBox = function (o) {
    o = o || {}; const w = o.w || .22, h = o.h || .12, d = o.d || .16, b = B(), a = o.wood || 'walnut', c = o.inlay || 'whiteoak'; _s = (o.seed || 1) * 97;
    b.add(rbox(w, h, d, .012, 3), a, { p: [0, h / 2, 0] });
    const panel = (pw, ph, pos, rot) => { b.push({ p: pos, r: rot });
      b.add(rbox(pw, ph, .004, .0012, 1), c, { p: [0, 0, 0] }); const n = Math.floor(pw / .022), m = Math.floor(ph / .022);
      for (let i = 0; i < n; i++) for (let j = 0; j < m; j++) if ((i + j) % 2 === 0) b.add(rbox(pw / n * .88, ph / m * .88, .0012, .0004, 1), (i + j) % 4 === 0 ? 'cherry' : a, { p: [-pw / 2 + (i + .5) * pw / n, -ph / 2 + (j + .5) * ph / m, .0026] });
      b.pop(); };
    panel(w * .8, h * .62, [0, h / 2, d / 2 + .0005], [0, 0, 0]); panel(w * .8, h * .62, [0, h / 2, -d / 2 - .0005], [0, Math.PI, 0]);
    panel(d * .72, h * .62, [w / 2 + .0005, h / 2, 0], [0, Math.PI / 2, 0]); panel(d * .72, h * .62, [-w / 2 - .0005, h / 2, 0], [0, -Math.PI / 2, 0]);
    panel(w * .8, d * .72, [0, h + .0005, 0], [-Math.PI / 2, 0, 0]);
    b.add(rbox(w + .002, .002, d + .002, .0006, 1), { color: 0x120e0a, rough: .6 }, { p: [0, h * .36, 0] });                  // a hidden seam
    [-1, 1].forEach(sx => [-1, 1].forEach(sz => { b.add(rbox(.03, .03, .03, .006, 1), 'brass', { p: [sx * (w / 2 - .012), h - .012, sz * (d / 2 - .012)] }); b.add(rbox(.03, .03, .03, .006, 1), 'brass', { p: [sx * (w / 2 - .012), .012, sz * (d / 2 - .012)] }); }));
    b.add(lathe(fillet([[0, 0], [.011, 0], [.011, .002], [.005, .004], [0, .004]]), 12), 'brass', { p: [0, h * .36, d / 2 + .003], r: [Math.PI / 2, 0, 0] });
    b.add(rbox(.0035, .011, .002, .0008, 1), 'black', { p: [0, h * .36 - .002, d / 2 + .0042] });
    return b.build('puzzle box');
  };

  /* ---- courtyard things ---- */
  /* a tiered stone fountain: a scalloped lower basin, a fluted column, an upper bowl with a finial, water surfaces and four spouts. r = outer radius. */
  P.fountain = function (o) {
    o = o || {}; const r = o.r || 1.6, b = B(), ac = .6 * r;
    b.add(lathe(fillet([[0, 0], [r * 1.05, 0, .01], [r * 1.05, .1], [r * 1.0, .12, .01], [r * .985, .48, .03], [r * 1.03, .5, .01], [r * 1.03, .56, .01], [r * .96, .58], [r * .94, .5, .01], [r * .88, .42, .03], [r * .3, .38]]), 56), 'stone');
    b.add(lathe(fillet([[r * .3, .38], [r * .22, .46, .02], [r * .16, .6, .03], [r * .12, 1.0], [r * .15, 1.12, .02], [r * .26, 1.18, .02], [r * .47, 1.28, .06], [r * .56, 1.42, .05], [r * .55, 1.45], [r * .52, 1.45], [r * .5, 1.36, .03], [r * .3, 1.28, .03], [r * .08, 1.26]]), 44), 'stone');
    b.add(lathe(fillet([[r * .08, 1.26], [r * .06, 1.36], [r * .1, 1.5, .02], [r * .05, 1.62, .02], [r * .06, 1.7, .01], [r * .02, 1.84]]), 18), 'stone');
    for (let i = 0; i < 16; i++) { const a = i / 16 * TAU; b.add(rbox(.025, .6, .025, .008, 1), 'stone', { p: [Math.cos(a) * r * .145, .72, Math.sin(a) * r * .145] }); }
    for (let i = 0; i < 4; i++) { const a = i / 4 * TAU + Math.PI / 4; b.add(sweep(curve([[Math.cos(a) * r * .5, 1.4, Math.sin(a) * r * .5], [Math.cos(a) * r * .56, 1.48, Math.sin(a) * r * .56], [Math.cos(a) * r * .62, 1.44, Math.sin(a) * r * .62]]), t => .028 - .012 * t, 8, 8), 'stone');
      b.add(ellipsoid(.03, .014, .03, 8, 5), 'stone', { p: [Math.cos(a) * r * .63, 1.43, Math.sin(a) * r * .63] }); }
    b.add(lathe(fillet([[0, .44], [r * .87, .44]]), 56), 'water');
    b.add(lathe(fillet([[0, 1.395], [r * .5, 1.395]]), 36), 'water');
    return b.build('fountain');
  };
  /* a tree: a flared trunk with bark normals, branching tubes, and foliage as displaced clumps with vertex-colour variation (painterly, cheap). h = height. */
  P.tree = function (o) {
    o = o || {}; const h = o.h || 6, b = B(), leaf = o.leaf || [0x547a3a, 0x6a8f45, 0x3f6a34, 0x86a24e]; _s = (o.seed || 1) * 131;
    const tr = h * .035; const trunk = curve([[0, -.1, 0], [rr(-.1, .1), h * .15, rr(-.1, .1)], [rr(-.2, .2), h * .32, rr(-.2, .2)], [rr(-.1, .1), h * .45, rr(-.1, .1)]]);
    b.add(sweep(trunk, t => tr * (1.7 - 1.0 * t + .8 * Math.pow(1 - t, 6)), 14, 18), 'bark', { mo: o.barkTint ? { color: o.barkTint } : null });
    const tips = []; const nb = o.branches || 7;
    for (let i = 0; i < nb; i++) { const a = i / nb * TAU + rnd() * .5, up = h * (.36 + rnd() * .2), sp = h * (.18 + rnd() * .16), len = h * (.18 + rnd() * .1);
      const c = curve([[0, h * (.3 + rnd() * .1), 0], [Math.cos(a) * sp * .4, h * .4 + (up - h * .4) * .4, Math.sin(a) * sp * .4], [Math.cos(a) * sp * .8, up, Math.sin(a) * sp * .8], [Math.cos(a) * sp, up + len * .5, Math.sin(a) * sp]]);
      b.add(sweep(c, t => tr * .42 * (1 - .8 * t) + .01, 8, 10), 'bark'); tips.push(c.getPoint(1), c.getPoint(.75)); }
    const blob = (r, p, ci) => { const g = new T.IcosahedronGeometry(r, 3), pa = g.attributes.position, colr = C(leaf[ci % leaf.length]), cols = [];
      const nr = []; for (let i = 0; i < pa.count; i++) { const x = pa.getX(i), y = pa.getY(i), z = pa.getZ(i); const dl = Math.hypot(x, y, z) || 1; nr.push(x / dl, y / dl * 1.2, z / dl); }
      for (let i = 0; i < pa.count; i++) { const x = pa.getX(i), y = pa.getY(i), z = pa.getZ(i), n = 1 + .22 * Math.sin(x * 5.1 + y * 3.7) * Math.cos(z * 4.3 - y * 2.2) + .1 * Math.sin(x * 11 + z * 9); pa.setXYZ(i, x * n, y * n * .82, z * n);
        const lt = .5 + .4 * Math.max(0, y / r) + rr(-.05, .05); cols.push(colr.r * lt, colr.g * lt, colr.b * lt); }
      g.setAttribute('color', new T.Float32BufferAttribute(cols, 3)); { let m = 0; const na = g.attributes.normal; for (let i = 0; i < na.count; i++) { const l = Math.hypot(nr[m], nr[m + 1], nr[m + 2]) || 1; na.setXYZ(i, nr[m] / l, nr[m + 1] / l, nr[m + 2] / l); m += 3; } } const uv = g.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i), uv.getY(i)); return g; };
    tips.forEach((p, i) => { const r = h * (.1 + rnd() * .06); b.add(blob(r, p, i), 'foliage', { p: [p.x, p.y + r * .15, p.z] }); if (rnd() < .6) b.add(blob(r * .7, p, i + 1), 'foliage', { p: [p.x + rr(-r, r) * .7, p.y + r * .5, p.z + rr(-r, r) * .7] }); });
    b.add(blob(h * .17, null, 2), 'foliage', { p: [0, h * .66, 0] });
    for (let i = 0; i < 5; i++) { const a = i / 5 * TAU + .4; b.add(sweep(curve([[Math.cos(a) * tr * .9, .05, Math.sin(a) * tr * .9], [Math.cos(a) * tr * 2.1, .0, Math.sin(a) * tr * 2.1], [Math.cos(a) * tr * 3.2, -.05, Math.sin(a) * tr * 3.2]]), t => tr * .5 * (1 - .7 * t), 8, 8), 'bark'); }
    return b.build('tree');
  };

  /* extension files (prop-kit-2.js, prop-kit-3.js ...) add props to the same kit: they push a function onto window.PropsExt before create() is called */
  (window.PropsExt || []).forEach(f => { try { f(P, T, opts); } catch (e) { if (window.console) console.warn('prop-kit extension', e); } });
  return P;
}
})();
