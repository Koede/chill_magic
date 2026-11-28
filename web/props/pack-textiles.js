/* Textile pack: bedding, rugs, curtains and hangings for Wrenhaven.
 *
 * Classic script. Needs prop-kit.js (window.Props) loaded first, then:
 *   const P = Props.create(THREE, { textureBase: '../../assets/textures/' });
 *   PackTextiles.install(P);                       // adds the functions below to P
 *   const quilt = P.quiltFolded({ w: .9, d: .7 }); // THREE.Group, metres, y up
 *
 * Every prop returns a Group, merged per material like the rest of the kit, with UVs in metres.
 * Origin: on the floor unless the prop hangs (curtains, tapestry, banner, swing seat). Notes per prop say which.
 *
 * Pieces (15):
 *   pillowSquare, pillowRound, cushionTufted, bolster        pillows and cushions
 *   throw, quiltFolded, quiltDraped, blanketRoll              bedding
 *   rugRound, rugRect, runner                                 floor
 *   curtains                                                  two panels with tie-backs and a rod
 *   tapestry, banner                                          hangings with a rod
 *   swingSeat                                                 hammock-style seat cushion on cords
 *
 * Choices made here (no reference images were used):
 *   - cloth is double-sided: each sheet is emitted as a front and a back face, so one material renders from both sides;
 *   - pillows and cushions are closed solids: a pinched outline, so edges meet the floor and nothing gaps;
 *   - fabric uses the kit's photo sets (velvet, damask, linen, wool, jacquard, boucle) with a tint through the material colour;
 *   - the rest of the palette is plain PBR, so the pack still works where the photo sets are missing.
 */
(function () {
'use strict';
const TAU = Math.PI * 2;

window.PackTextiles = { install };

function install(P) {
  const T = P.T, G = P.geo, B = () => new P.Builder();
  const V = (x, y, z) => new T.Vector3(x, y, z);
  /* plain fabric and cord specs, used where the photo sets do not fit */
  const SILK = { color: 0xf2e6d0, rough: .45 };
  const CORD = { color: 0x3a2a20, rough: .9 };

  /* ------------------------------------------------------------ geometry helpers */
  /* grid sheet over u,v in [0,1]; f(u,v) -> [x,y,z]. Indexed, normals computed, UVs in metres (uvs = [w, h]). */
  function sheet(nu, nv, f, uvs) {
    const pos = [], uv = [], idx = [];
    for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) {
      const u = i / nu, v = j / nv, p = f(u, v); pos.push(p[0], p[1], p[2]); uv.push(u * (uvs ? uvs[0] : 1), v * (uvs ? uvs[1] : 1));
    }
    for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) { const a = j * (nu + 1) + i, b = a + 1, c = a + nu + 1, d = c + 1; idx.push(a, c, b, b, c, d); }
    const g = new T.BufferGeometry();
    g.setAttribute('position', new T.Float32BufferAttribute(pos, 3));
    g.setAttribute('uv', new T.Float32BufferAttribute(uv, 2));
    g.setIndex(idx); g.computeVertexNormals(); return g;
  }
  /* double-sided cloth: sheet with its front normal turned to `face`, then a back copy offset by -t. Open rim, a few mm thick. */
  function cloth(nu, nv, f, o) {
    o = o || {}; const t = o.t !== undefined ? o.t : .006, face = o.face || [0, 1, 0], base = sheet(nu, nv, f, o.uvs);
    const N = base.attributes.normal, P0 = base.attributes.position, U0 = base.attributes.uv, I = Array.from(base.index.array);
    const mid = Math.floor(P0.count / 2), d = N.getX(mid) * face[0] + N.getY(mid) * face[1] + N.getZ(mid) * face[2];
    if (d < 0) { for (let k = 0; k < I.length; k += 3) { const x = I[k + 1]; I[k + 1] = I[k + 2]; I[k + 2] = x; } base.setIndex(I); base.computeVertexNormals(); }
    const cnt = P0.count, pos = [], nor = [], uv = [], idx = [];
    for (let s = 0; s < 2; s++) { const sg = s === 0 ? 1 : -1;
      for (let i = 0; i < cnt; i++) { const px = P0.getX(i), py = P0.getY(i), pz = P0.getZ(i), nx = N.getX(i) * sg, ny = N.getY(i) * sg, nz = N.getZ(i) * sg;
        pos.push(px + nx * t / 2, py + ny * t / 2, pz + nz * t / 2); nor.push(nx, ny, nz); uv.push(U0.getX(i), U0.getY(i)); } }
    for (let k = 0; k < I.length; k += 3) { const a = I[k], b = I[k + 1], c = I[k + 2];
      idx.push(a, b, c); idx.push(cnt + a, cnt + c, cnt + b); }
    const g = new T.BufferGeometry();
    g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new T.Float32BufferAttribute(nor, 3));
    g.setAttribute('uv', new T.Float32BufferAttribute(uv, 2)); g.setIndex(idx); return g;
  }
  /* a fringe of loose strands from point p along direction dir (unit), count strands spread along the side vector s */
  function fringe(b, p, dir, s, count, len, mat, o) {
    o = o || {}; const r = o.r || .0016;
    for (let i = 0; i < count; i++) {
      const k = count === 1 ? 0 : i / (count - 1) - .5, jit = 1 + (Math.sin(i * 12.9 + 3.1) * .5 + .5) * .12 * (o.jitter || 1);
      const base = [p[0] + s[0] * k, p[1] + s[1] * k, p[2] + s[2] * k], L = len * jit, sway = (Math.sin(i * 4.1) * .5) * L * .18;
      const pts = [base, [base[0] + dir[0] * L * .5 + sway * s[0], base[1] + dir[1] * L * .5, base[2] + dir[2] * L * .5 + sway * s[2]], [base[0] + dir[0] * L, base[1] + dir[1] * L, base[2] + dir[2] * L]];
      b.add(G.sweep(G.curve(pts), r, 4, 3), mat);
    }
  }
  /* closed sweep ring around the y axis at height y, radius R (used for rug borders) */
  function ring(b, R, y, rad, mat) {
    const pts = []; for (let i = 0; i < 48; i++) { const a = i / 48 * TAU; pts.push([Math.cos(a) * R, y, Math.sin(a) * R]); }
    b.add(G.sweep(G.curve(pts, true), rad, 5, 48), mat);
  }
  /* a rod along x, centred on pos = [x, y, z], length L, radius R; optional ball finials on the ends */
  function rod(b, L, R, mat, finial, pos) {
    const q = pos || [0, 0, 0];
    b.add(G.lathe([[0, -L / 2], [R, -L / 2], [R, L / 2], [0, L / 2]], 16), mat, { r: [0, 0, Math.PI / 2], p: q });
    if (finial) for (const s of [-1, 1]) b.add(G.ellipsoid(R * 2.1, R * 2.1, R * 2.1, 12, 8), mat, { p: [q[0] + s * (L / 2 + R * 1.2), q[1], q[2]] });
  }

  /* ============================================================ PILLOWS AND CUSHIONS */

  /* A square or oblong pillow: a flat base and a domed top that pinches to zero at the edges, so it is closed without a side band. */
  P.pillowSquare = function (o) {
    o = o || {}; const w = o.w || .46, d = o.d || w, t = o.t || .14, nu = 24, nv = 24, b = B(), mat = o.mat || 'linen', mo = o.tint !== undefined ? { color: o.tint } : null;
    const g = (u, v) => Math.pow(Math.sin(Math.PI * u), .45) * Math.pow(Math.sin(Math.PI * v), .45);
    /* top: sag a little toward the middle so the top is not a plane */
    b.add(sheet(nu, nv, (u, v) => [(u - .5) * w, t * g(u, v) * (1 - .06 * ((u - .5) * (u - .5) + (v - .5) * (v - .5)) * 4), (v - .5) * d], [w * 1.2, d * 1.2]), mat, { mo, p: [0, 0, 0] });
    /* base: flat, at y = 0 (the pinched boundary meets it, so the pillow is closed) */
    b.add(sheet(nu, nv, (u, v) => [(u - .5) * w, 0, (v - .5) * d], [w * 1.2, d * 1.2]), mat, { mo });
    const pg = b.build('pillow'); pg.userData = { size: [w, t, d] }; return pg;
  };

  /* A round cushion: half an ellipsoid of revolution, flat on the floor, edge pressed to the floor. */
  P.pillowRound = function (o) {
    o = o || {}; const R = o.r || .2, T_ = o.t || .12, n = 18, b = B(), mo = o.tint !== undefined ? { color: o.tint } : null;
    const prof = []; for (let i = 0; i <= n; i++) { const phi = i / n * Math.PI / 2; prof.push([R * Math.cos(phi), T_ * Math.sin(phi) * (.6 + .4 * Math.sin(phi))]); }
    /* a pressed edge: a little flat band at the floor, so the cushion does not look like a bead */
    prof[0] = [R, 0]; b.add(G.lathe(prof, 40), o.mat || 'linen', { mo });
    const pg = b.build('pillow round'); pg.userData = { size: [R * 2, T_, R * 2] }; return pg;
  };

  /* A square cushion with a button-tufted top: rounded box plus dark buttons in a grid on the top. */
  P.cushionTufted = function (o) {
    o = o || {}; const w = o.w || .42, d = o.d || w, t = o.t || .11, b = B(), mo = o.tint !== undefined ? { color: o.tint } : null, mat = o.mat || 'velvet';
    b.add(G.rbox(w, t, d, t * .42, 4), mat, { p: [0, t / 2, 0], mo });
    for (let i = 0; i < 3; i++) for (let j = 0; j < 3; j++) {
      const x = (i - 1) * w * .26, z = (j - 1) * d * .26;
      b.add(G.ellipsoid(.009, .004, .009, 10, 6), CORD, { p: [x, t + .0, z] });
    }
    const pg = b.build('cushion tufted'); pg.userData = { size: [w, t, d] }; return pg;
  };

  /* A bolster: a long cylinder with domed ends, on the floor with its axis along x. Tassels on each end when o.tassels. */
  P.bolster = function (o) {
    o = o || {}; const L = o.len || .9, R = o.r || .1, b = B(), mat = o.mat || 'velvet', mo = o.tint !== undefined ? { color: o.tint } : null, n = 40;
    const prof = [[0, -L / 2]];
    for (let i = 0; i <= n; i++) { const s = -1 + 2 * i / n; prof.push([R * Math.pow(Math.max(0, 1 - Math.pow(Math.abs(s), 5)), .35), s * L / 2]); }
    prof.push([0, L / 2]);
    b.add(G.lathe(prof, 28), mat, { mo, r: [0, 0, Math.PI / 2], p: [0, R, 0] });
    if (o.tassels !== false) for (const s of [-1, 1]) {
      const x = s * (L / 2 + .012);
      b.add(G.sweep(G.curve([[x, R, 0], [x + s * .03, R - .04, 0], [x + s * .04, R - .085, 0]]), .004, 5, 4), SILK, { mo: { color: o.tassel || 0xc9a24a } });
    }
    const pg = b.build('bolster'); pg.userData = { size: [L, R * 2, R * 2] }; return pg;
  };

  /* ============================================================ BEDDING */

  /* A soft throw lying on a flat surface: a low, undulating sheet with a fringe on the two short ends. */
  P.throw = function (o) {
    o = o || {}; const w = o.w || 1.3, d = o.d || 1.7, b = B(), mat = o.mat || 'wool', mo = o.tint !== undefined ? { color: o.tint } : null, nu = 36, nv = 40;
    const f = (u, v) => [(u - .5) * w, .014 * Math.sin(u * Math.PI * 3) * Math.sin(v * Math.PI * 2) + .006 * Math.sin(u * Math.PI * 9 + v * 2) + .004, (v - .5) * d];
    b.add(cloth(nu, nv, f, { t: .008, face: [0, 1, 0], uvs: [w, d] }), mat, { mo });
    fringe(b, [0, .004, -d / 2], [0, 0, -1], [1, 0, 0], 26, .08, SILK, { jitter: .6 });
    fringe(b, [0, .004, d / 2], [0, 0, 1], [1, 0, 0], 26, .08, SILK, { jitter: .6 });
    const pg = b.build('throw'); pg.userData = { size: [w, .03, d] }; return pg;
  };

  /* A stack of three folded quilts: each layer is a rounded slab, turned a little and set off-centre, with a fold along the top. */
  P.quiltFolded = function (o) {
    o = o || {}; const w = o.w || .9, d = o.d || .7, b = B(), cols = o.colors || [0xc9a27a, 0x8c5a4a, 0xd8cdb8], mat = o.mat || 'jacquard';
    let y = 0;
    for (let i = 0; i < 3; i++) {
      const t = .05 + (i === 1 ? .004 : 0), ww = w * (1 - i * .06), dd = d * (1 - i * .05), ang = (i - 1) * .08, dx = (i - 1) * .018 * (i % 2 ? 1 : -1);
      b.add(G.rbox(ww, t, dd, t * .34, 3), mat, { p: [dx, y + t / 2, (i - 1) * .012], r: [0, ang, 0], mo: { color: cols[i % cols.length] } });
      y += t;
    }
    const pg = b.build('quilt folded'); pg.userData = { size: [w, y, d] }; return pg;
  };

  /* A quilt draped over a rail: the sheet hangs from the rail top, bends over it, and falls down the front with soft folds. */
  P.quiltDraped = function (o) {
    o = o || {}; const w = o.w || .9, H = o.h || 1.5, Lh = o.length || .9, R = o.railR || .018, b = B(), mat = o.mat || 'damask', mo = o.tint !== undefined ? { color: o.tint } : null;
    /* v = 0 at the rail top; the first 12% of the length wraps over the rail, then it falls straight with a few folds */
    const f = (u, v) => { const bend = Math.min(v / .12, 1), z = R + R * (1 - Math.cos(bend * Math.PI / 2)) + .006 + .012 * Math.sin(u * Math.PI * 7) * Math.min(1, Math.max(0, (v - .12) * 4));
      return [(u - .5) * w, H - Lh * v, z]; };
    b.add(cloth(40, 40, f, { t: .007, face: [0, 0, 1], uvs: [w, Lh] }), mat, { mo });
    rod(b, w + .04, R, 'walnut', false, [0, H, R]);
    const pg = b.build('quilt draped'); pg.userData = { size: [w, H, R * 2 + .04] }; return pg;
  };

  /* A blanket rolled tight: a cylinder on the floor, axis along x, with bands in its rolled rings and a darker end. */
  P.blanketRoll = function (o) {
    o = o || {}; const L = o.len || .8, R = o.r || .085, b = B(), mat = o.mat || 'wool', mo = o.tint !== undefined ? { color: o.tint } : null, n = 16, prof = [[0, -L / 2]];
    for (let i = 0; i <= n; i++) { const s = i / n; prof.push([R * (1 + .025 * Math.sin(s * TAU * 3)), -L / 2 + s * L]); }
    prof.push([0, L / 2]);
    b.add(G.lathe(prof, 30), mat, { mo, r: [0, 0, Math.PI / 2], p: [0, R, 0] });
    for (const s of [-1, 1]) b.add(G.lathe(G.fillet([[0, 0], [R * .98, 0], [R * .98, .002]], 1), 30), mat, { r: [0, 0, Math.PI / 2], p: [s * L / 2, R, 0], mo: { color: o.end || 0x8c5a4a } });
    const pg = b.build('blanket roll'); pg.userData = { size: [L, R * 2, R * 2] }; return pg;
  };

  /* ============================================================ FLOOR */

  /* A round rug: a flat disc with a border ring and a slight dome to the pile. */
  P.rugRound = function (o) {
    o = o || {}; const R = o.r || .7, b = B(), mat = o.mat || 'wool', mo = o.tint !== undefined ? { color: o.tint } : null, border = o.border || 0x7a3a2a;
    b.add(cloth(36, 12, (u, v) => { const a = u * TAU, rr = v * R; return [Math.cos(a) * rr, .006 * (1 - v * v), Math.sin(a) * rr]; }, { t: .008, face: [0, 1, 0], uvs: [R * TAU, R] }), mat, { mo });
    ring(b, R - .035, .011, .011, { color: border, rough: .9 });
    ring(b, R - .085, .011, .004, { color: o.inner || 0xc9a27a, rough: .9 });
    const pg = b.build('rug round'); pg.userData = { size: [R * 2, .014, R * 2] }; return pg;
  };

  /* A rectangular rug with a border strip on each side and a fringe on both short ends. */
  P.rugRect = function (o) {
    o = o || {}; const w = o.w || 1.2, d = o.d || .8, b = B(), mat = o.mat || 'wool', mo = o.tint !== undefined ? { color: o.tint } : null, border = o.border || 0x3d2a1e;
    b.add(cloth(20, 14, (u, v) => [(u - .5) * w, .004 * Math.sin(u * Math.PI) * Math.sin(v * Math.PI), (v - .5) * d], { t: .008, face: [0, 1, 0], uvs: [w, d] }), mat, { mo });
    const strip = .05; for (const s of [-1, 1]) {
      b.add(G.rbox(w, .0125, strip, .002, 1), { color: border, rough: .9 }, { p: [0, .006, s * (d / 2 - strip / 2)] });
      b.add(G.rbox(strip, .0125, d - strip * 2, .002, 1), { color: border, rough: .9 }, { p: [s * (w / 2 - strip / 2), .006, 0] });
    }
    if (o.fringe !== false) {
      const n = o.fringeCount || 22;
      fringe(b, [0, .006, -d / 2], [0, 0, -1], [1, 0, 0], n, .06, SILK, { jitter: .5 });
      fringe(b, [0, .006, d / 2], [0, 0, 1], [1, 0, 0], n, .06, SILK, { jitter: .5 });
    }
    const pg = b.build('rug rect'); pg.userData = { size: [w, .014, d] }; return pg;
  };

  /* A runner: a long, narrow rectangular rug (a rugRect with a longer shape). */
  P.runner = function (o) { return P.rugRect(Object.assign({ w: .85, d: 2.4, fringeCount: 14 }, o || {})); };

  /* ============================================================ CURTAINS AND HANGINGS */

  /* A pair of curtains on a rod: pleated panels, gathered by tie-backs at about 1.1 m. Origin on the floor, centred between the panels. */
  P.curtains = function (o) {
    o = o || {}; const H = o.h || 2.2, w = o.w || .55, rodY = o.rodY || H + .08, hb = o.tieY || 1.1, pleats = o.pleats || 6, b = B(), mat = o.mat || 'damask', mo = o.tint !== undefined ? { color: o.tint } : null;
    for (const s of [-1, 1]) {
      const f = (u, v) => { const y = v * H, gat = Math.exp(-Math.pow((y - hb) / .16, 2)) * .65, xin = s * .06, xout = s * (.06 + w * (1 - .45 * gat));
        const x = xin + (xout - xin) * u, pleat = .5 + .5 * Math.sin(u * pleats * TAU), z = .02 + .035 * pleat * (1 - gat * .4);
        return [x, y, z]; };
      b.add(cloth(pleats * 6, 30, f, { t: .01, face: [0, 0, 1], uvs: [w, H] }), mat, { mo });
      /* tie-back: a cord loop round the panel at the gathered height, anchored to a hook on the wall at the outer side */
      const loop = [[s * (.06 + w * .38), hb, .02], [s * .2, hb, .09], [s * (.06 + w * .34), hb - .02, .05]];
      b.add(G.sweep(G.curve(loop), .008, 6, 8), o.cord || 'brass', { mo: o.cordTint ? { color: o.cordTint } : null });
      b.add(G.ellipsoid(.012, .012, .012, 10, 6), 'brass', { p: [s * (.06 + w * .38), hb, .0] });
    }
    rod(b, 2 * w + .3, .008, 'brass', true, [0, rodY, .02]);
    const pg = b.build('curtains'); pg.userData = { size: [2 * w + .12, rodY, .1], rodY }; return pg;
  };

  /* A tapestry on a wall: a hanging panel with a rod through a sleeve, a hem bar and tassels. Origin at the floor, hangs against the +z face. */
  P.tapestry = function (o) {
    o = o || {}; const w = o.w || 1.1, h = o.h || 1.5, top = o.top || 2.4, b = B(), mat = o.mat || 'jacquard', mo = o.tint !== undefined ? { color: o.tint } : null;
    const f = (u, v) => [(u - .5) * w, top - h * v, .012 * Math.sin(u * Math.PI * 2) * Math.sin(v * Math.PI) + .004];
    b.add(cloth(24, 24, f, { t: .006, face: [0, 0, 1], uvs: [w, h] }), mat, { mo });
    rod(b, w + .16, .01, 'brass', true, [0, top, .02]);
    rod(b, w + .02, .01, 'walnut', false, [0, top - h - .02, .02]);
    for (const s of [-1, 1]) b.add(G.sweep(G.curve([[s * w * .32, top - h, .02], [s * w * .32, top - h - .07, .02], [s * w * .32 + .01, top - h - .11, .02]]), .006, 5, 4), SILK, { mo: { color: 0xc9a24a } });
    const pg = b.build('tapestry'); pg.userData = { size: [w, h, .04] }; return pg;
  };

  /* A hanging banner: a long panel with a swallowtail foot, hung from a rod at the top. Origin at the floor. */
  P.banner = function (o) {
    o = o || {}; const w = o.w || .5, h = o.h || 1.6, top = o.top || 2.5, b = B(), mat = o.mat || 'velvet', mo = o.tint !== undefined ? { color: o.tint } : null;
    /* a swallowtail: the bottom row of vertices is raised in a V at the middle (v = 1 is the foot) */
    const f = (u, v) => { const y = top - v * h, notch = v > .995 ? .18 * h * (1 - Math.abs(2 * u - 1)) : 0; return [(u - .5) * w, y + notch, .012 * Math.sin(v * Math.PI) + .003]; };
    b.add(cloth(12, 40, f, { t: .005, face: [0, 0, 1], uvs: [w, h] }), mat, { mo });
    rod(b, w + .1, .008, 'brass', true, [0, top + .01, .01]);
    const pg = b.build('banner'); pg.userData = { size: [w, h, .03] }; return pg;
  };

  /* ============================================================ SEATING */

  /* A hammock-style swing seat cushion: a deep rounded cushion with two cords per side up to a ring. Origin at the seat base. */
  P.swingSeat = function (o) {
    o = o || {}; const w = o.w || .62, d = o.d || .44, t = o.t || .12, up = o.up || .9, b = B(), mat = o.mat || 'velvet', mo = o.tint !== undefined ? { color: o.tint } : null;
    b.add(G.rbox(w, t, d, t * .48, 4), mat, { p: [0, t / 2, 0], mo });
    b.add(G.rbox(w * .97, t * .18, d * .97, t * .08, 2), CORD, { p: [0, t + .001, 0] });
    for (const sx of [-1, 1]) for (const sz of [-1, 1]) {
      const x = sx * (w / 2 - .06), z = sz * (d / 2 - .05), top = [sx * (w / 2 - .02), t + up, sz * .0];
      b.add(G.sweep(G.curve([[x, t, z], [x * .9, t + up * .5, z * .5], top]), .0045, 5, 12), CORD);
    }
    b.add(G.ellipsoid(.018, .018, .018, 10, 6), 'brass', { p: [0, t + up, 0] });
    const pg = b.build('swing seat'); pg.userData = { size: [w, t + up, d] }; return pg;
  };
}

/* Test hook: the demo page calls this on its own kit instance. Nothing here runs by itself. */
})();
