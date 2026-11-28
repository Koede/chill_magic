/* Plants and garden pack for Wrenhaven: fifteen plant and garden meshes on top of the prop kit.
 *
 * Classic script; load it after prop-kit.js (three.js r128 or newer). It adds to a Props instance:
 *   const P = Props.create(THREE, { textureBase: '../../assets/textures/' });
 *   PlantsPack.install(P);
 *   scene.add(P.fern());
 *
 * Every builder returns a THREE.Group standing on the floor (origin at its base, y up, metres), merged per material like the kit.
 *   fern, fiddleLeaf, ivyPlanter, succulents, lavenderBundle, herbRack, wildflowerVase, bonsai, glowMushrooms,
 *   mossBall, terrarium, hangingBasket, wateringCan, trowelAndPots, topiary
 *
 * Construction: leaves are flat double-sided ribbons with real normals; stems are swept tubes; pots and bowls are lathes;
 * stone, wood and copper use the kit's photo sets; leaf and petal colour variety comes from per-part tints, not extra materials.
 * The pack adds no downloads and touches no room page.
 */
(function () {
'use strict';
const TAU = Math.PI * 2;
let _s = 4242;
const rnd = () => (_s = (_s * 1664525 + 1013904223) >>> 0) / 4294967296;
const rr = (a, b) => a + (b - a) * rnd();
const pick = arr => arr[Math.floor(rnd() * arr.length) % arr.length];

/* plain-colour materials (no new texture sets) */
const MATS = {
  terracotta: { color: 0xb5623a, rough: .88 },
  soil: { color: 0x3b2a1d, rough: 1 },
  leaf: { color: 0x3f7d34, rough: .6 },
  leafFig: { color: 0x2c6a2a, rough: .5 },
  ivy: { color: 0x3e7a35, rough: .6 },
  herb: { color: 0x7e8c5c, rough: .9 },
  hedge: { color: 0x3c6e34, rough: .9 },
  stem: { color: 0x4f6f32, rough: .8 },
  moss: { color: 0x5b8c42, rough: 1 },
  succulent: { proc: 'wax', color: 0x9fb596, rough: .45, tile: .3, nrm: .3 },
  lavender: { color: 0x8a6cc4, rough: .75 },
  petal: { color: 0xffffff, rough: .6 },
  glowCap: { color: 0x7fe6cf, rough: .5, emissive: 0x2fd6b0, emissiveIntensity: .7 },
  mushStem: { color: 0xefe4cf, rough: .8 },
  wicker: { color: 0xa98a58, rough: .95 },
  twine: { color: 0xb89e6a, rough: .95 },
  pebble: { color: 0x8c8478, rough: .8 }
};

const TINT_GREENS = [0xffffff, 0xe4f0c4, 0xd6e8b4, 0xc8dca0];
const TINT_FLOWERS = [0xe0463a, 0xf4f1e6, 0x4e74d6, 0xf2c53a, 0xb784d8];

/* quadratic bezier helpers for stems that bend in one arc */
const bez = (a, b, c, t) => { const u = 1 - t; return [0, 1, 2].map(i => u * u * a[i] + 2 * u * t * b[i] + t * t * c[i]); };
const bezD = (a, b, c, t) => { const u = 1 - t; return [0, 1, 2].map(i => 2 * u * (b[i] - a[i]) + 2 * t * (c[i] - b[i])); };
/* noise in [-1, 1] for lumps, deterministic per position so shared vertices agree */
const noise3 = (x, y, z) => Math.sin(x * 23.1 + z * 7.3) * .5 + Math.sin(y * 19.7 - x * 11.2) * .3 + Math.cos(z * 17.3 + y * 5.1) * .2;

function install(P) {
  const T = P.T, G = P.geo;
  Object.keys(MATS).forEach(k => P.addMaterial(k, MATS[k]));
  const v3 = (x, y, z) => new T.Vector3(x, y, z);
  const V = a => new T.Vector3(a[0], a[1], a[2]);            // arrays in, Vector3 out
  const A = v => [v.x, v.y, v.z];                              // Vector3 in, array out
  const B = () => new P.Builder();

  /* orient a geometry built along +Y so it points along dir, and move it to p */
  function place(g, p, dir) {
    const q = new T.Quaternion().setFromUnitVectors(v3(0, 1, 0), V(dir).normalize());
    return g.applyMatrix4(new T.Matrix4().compose(V(p), q, v3(1, 1, 1)));
  }

  /* flat double-sided strip through pts (arrays). wids = full width at each point. nrm = the flat plane's normal (array). */
  function ribbon(pts, wids, nrm) {
    const n = V(nrm).normalize(), N = pts.length, Pt = pts.map(V);
    const pos = [], uv = [], idx = [];
    let s = 0;
    for (let i = 0; i < N; i++) {
      const a = Pt[Math.max(0, i - 1)], c = Pt[Math.min(N - 1, i + 1)];
      const t = c.clone().sub(a); if (t.lengthSq() < 1e-12) t.set(1, 0, 0); t.normalize();
      if (i) s += Pt[i].distanceTo(Pt[i - 1]);
      let side = new T.Vector3().crossVectors(t, n); if (side.lengthSq() < 1e-12) side = v3(1, 0, 0); side.normalize();
      const L = Pt[i].clone().addScaledVector(side, wids[i] / 2), R = Pt[i].clone().addScaledVector(side, -wids[i] / 2);
      pos.push(L.x, L.y, L.z, R.x, R.y, R.z); uv.push(0, s, 1, s);
    }
    const nF = 2 * N, posAll = pos.concat(pos), uvAll = uv.concat(uv), nor = [];
    for (let i = 0; i < nF; i++) nor.push(n.x, n.y, n.z);
    for (let i = 0; i < nF; i++) nor.push(-n.x, -n.y, -n.z);
    for (let i = 0; i < N - 1; i++) {                         // front faces give +n; back faces reuse the same quads reversed
      const a = 2 * i, b2 = a + 1, c = a + 2, d = a + 3;
      idx.push(a, c, b2, b2, c, d);
      idx.push(a + nF, b2 + nF, c + nF, b2 + nF, d + nF, c + nF);
    }
    const g = new T.BufferGeometry();
    g.setAttribute('position', new T.Float32BufferAttribute(posAll, 3));
    g.setAttribute('normal', new T.Float32BufferAttribute(nor, 3));
    g.setAttribute('uv', new T.Float32BufferAttribute(uvAll, 2));
    g.setIndex(idx); return g;
  }

  /* one leaf: from base along dir for len, drooping by droop * len, widest near the middle. Flat plane is random unless o.face. */
  function leaf(b, base, dir, len, wid, mat, o) {
    o = o || {};
    const d = V(dir).normalize(), N = o.seg || 5, droop = o.droop === undefined ? .25 : o.droop;
    const n = o.face ? V(o.face).normalize() : new T.Vector3().crossVectors(d, v3(rr(-.5, .5), 1, rr(-.5, .5))).normalize();
    const pts = [], wids = [];
    for (let i = 0; i <= N; i++) {
      const t = i / N, p = V(base).addScaledVector(d, len * t);
      p.y -= droop * len * t * t;
      pts.push(A(p));
      wids.push(wid * Math.pow(Math.max(0, Math.sin(Math.PI * Math.pow(t, .85))), .7));
    }
    b.add(ribbon(pts, wids, A(n)), mat, { tint: o.tint });
  }

  /* a swept stem along arrays of points, radius r0 at the first point and r1 at the last */
  function stem(b, pts, r0, r1, mat) {
    b.add(G.sweep(G.curve(pts), t => r0 + (r1 - r0) * t, 6, Math.max(6, pts.length * 4)), mat || 'stem');
  }

  /* terracotta pot standing on the floor at p (array). Returns the soil line. */
  function pot(b, r, h, p, mat) {
    const rin = r * .9, depth = h * .16, y0 = h - depth;
    b.add(G.lathe([[0, 0], [r * .66, 0], [r * .72, h * .05], [r * .88, h * .5], [r * .98, h * .9], [r * 1.05, h * .97],
      [r * 1.02, h], [rin, h], [rin, y0], [0, y0]], 30), mat || 'terracotta', { p });
    b.add(new T.CylinderGeometry(rin * .98, rin * .98, .01, 24), 'soil', { p: [p[0], y0 - .003, p[2]] });
    return y0 + .002;
  }

  /* dome profile for lathes: starts at the axis at the floor, runs out to the rim, then up and in to the top */
  function dome(R, H, n) {
    const pr = [[0, 0]];
    for (let i = 0; i <= n; i++) { const a = i / n * Math.PI / 2; pr.push([R * Math.cos(a), H * Math.sin(a)]); }
    return pr;
  }

  /* bumps a sphere-like geometry in place and fixes normals */
  function lumpy(g, amp) {
    const pa = g.attributes.position;
    for (let i = 0; i < pa.count; i++) {
      const x = pa.getX(i), y = pa.getY(i), z = pa.getZ(i), k = 1 + amp * noise3(x, y, z);
      pa.setXYZ(i, x * k, y * k, z * k);
    }
    g.computeVertexNormals(); return g;
  }

  /* ------------------------------------------------------------------ 1. potted fern */
  P.fern = function (o) {
    o = o || {}; _s = 11 + (o.seed || 0) * 97;
    const b = B(), sy = pot(b, .11, .13, [0, 0, 0]), fronds = o.fronds || 11;
    for (let f = 0; f < fronds; f++) {
      const a = f / fronds * TAU + rr(-.15, .15), len = rr(.2, .27);
      const out = v3(Math.cos(a), 0, Math.sin(a));
      const nF = new T.Vector3().crossVectors(out, v3(0, 1, 0)).normalize();          // frond plane normal
      const rp = t => v3(out.x * len * .85 * t, sy + len * .9 * (t * .9 - .45 * t * t), out.z * len * .85 * t);
      const rach = []; for (let i = 0; i <= 8; i++) rach.push(A(rp(i / 8)));
      stem(b, rach, .0045, .002, 'stem');
      const tint = pick(TINT_GREENS);
      for (let i = 1; i <= 12; i++) {
        const t = i / 13 * .95 + .02, at = rp(t);
        const tn = rp(Math.min(1, t + .02)).sub(rp(Math.max(0, t - .02))).normalize();
        const inP = new T.Vector3().crossVectors(nF, tn).normalize();
        const Ll = len * .34 * (1 - t * .65), w = Ll * .34;
        for (const sd of [-1, 1]) {
          const d = tn.clone().multiplyScalar(Math.cos(.95)).addScaledVector(inP, sd * Math.sin(.95)).normalize();
          const q1 = at.clone().addScaledVector(d, Ll * .5), q2 = at.clone().addScaledVector(d, Ll);
          q2.y -= Ll * .18;
          b.add(ribbon([A(at), A(q1), A(q2)], [w * .5, w, w * .15], A(nF)), 'leaf', { tint });
        }
      }
    }
    return b.build('fern');
  };

  /* ------------------------------------------------------------------ 2. fiddle-leaf fig in a pot */
  P.fiddleLeaf = function (o) {
    o = o || {}; _s = 303; const b = B();
    const sy = pot(b, .15, .2, [0, 0, 0]);
    const trunk = [[0, sy, 0], [.012, sy + .45, .004], [-.01, sy + .95, -.004], [.02, sy + 1.3, 0], [0, sy + 1.55, .01]];
    stem(b, trunk, .02, .009, 'bark');
    const tr = trunk.map(V), top = tr[tr.length - 1];
    for (let j = 0; j < 6; j++) {
      const bp = tr[1 + (j % 4)].clone(), az = j * 2.1 + .3;
      const dirB = v3(Math.cos(az), .35, Math.sin(az)).normalize(), tip = bp.clone().addScaledVector(dirB, .22);
      stem(b, [A(bp), A(bp.clone().lerp(tip, .5).add(v3(0, .02, 0))), A(tip)], .007, .004, 'bark');
      for (const at of [bp.clone().lerp(tip, .55), tip]) {
        for (let m = 0; m < 5; m++) {
          const ph = rnd() * TAU, dl = v3(Math.cos(ph), .5 + rnd() * .6, Math.sin(ph));
          leaf(b, A(at), A(dl), rr(.12, .16), rr(.09, .12), 'leafFig', { droop: .18, tint: pick(TINT_GREENS) });
        }
      }
    }
    for (let m = 0; m < 6; m++) {                              // crown of young leaves
      const ph = m / 6 * TAU, dl = v3(Math.cos(ph) * .6, 1, Math.sin(ph) * .6);
      leaf(b, A(top), A(dl), .11, .085, 'leaf', { droop: .15, tint: pick(TINT_GREENS) });
    }
    return b.build('fiddleLeaf');
  };

  /* ------------------------------------------------------------------ 3. ivy planter on a stand */
  P.ivyPlanter = function (o) {
    o = o || {}; _s = 404; const b = B(), top = .74;
    b.add(G.rbox(.12, .7, .12, .01, 2), 'darkwood', { p: [0, .35, 0] });
    b.add(G.rbox(.52, .12, .17, .015, 2), 'darkwood', { p: [0, top - .06, 0] });
    b.add(G.rbox(.49, .02, .14, .005, 1), 'soil', { p: [0, top - .02, 0] });
    for (let i = 0; i < 14; i++) {
      const x = -.22 + i * (.44 / 13) + rr(-.01, .01), z0 = rr(-.05, .05), j = rr(-.01, .01);
      const pts = [[x, top - .02, z0], [x, top + .01, z0 + .07], [x + j, top - .06, z0 + .16], [x + j, top - .22, z0 + .2], [x + j * 2, top - .38, z0 + .22]];
      stem(b, pts, .0025, .0015, 'stem');
      for (let k = 1; k < pts.length; k++) {
        for (let m = 0; m < 2; m++) {
          const dl = [rr(-.6, .6), rr(-.3, .2), 1];
          leaf(b, pts[k], dl, .045, .04, 'ivy', { seg: 3, droop: .1, tint: pick(TINT_GREENS) });
        }
      }
    }
    return b.build('ivyPlanter');
  };

  /* ------------------------------------------------------------------ 4. succulent set in a ceramic dish */
  P.succulents = function (o) {
    o = o || {}; _s = 505; const b = B();
    b.add(G.lathe([[0, 0], [.08, 0], [.13, .02], [.15, .04], [.145, .052], [.13, .045], [.12, .028], [0, .024]], 36), 'glaze');
    const spots = [[-.075, -.02, .075], [.02, -.065, .07], [.07, .04, .06], [-.02, .05, .065], [.1, -.07, .05]];
    spots.forEach(([cx, cz, sc]) => {
      const tint = pick([0xffffff, 0xf2d4dc, 0xd0e0c8]);
      [[.35, 9, .03], [.75, 9, .026], [1.15, 4, .018]].forEach(([tilt, n, len], ring) => {
        for (let i = 0; i < n; i++) {
          const az = i / n * TAU + ring * .4 + rr(-.1, .1), dir = [Math.sin(tilt) * Math.cos(az), Math.cos(tilt), Math.sin(tilt) * Math.sin(az)];
          const L = len * sc / .075 * 1.1 + .006, base = [cx + dir[0] * .02, .026 + dir[1] * .02, cz + dir[2] * .02];
          const g = place(G.ellipsoid(.0065, L, .011, 8, 6), base, dir);
          b.add(g, 'succulent', { tint });
        }
      });
    });
    return b.build('succulents');
  };

  /* ------------------------------------------------------------------ 5. lavender bundle, tied */
  P.lavenderBundle = function (o) {
    o = o || {}; _s = 606; const b = B(), H = o.height || .44, n = o.stems || 24;
    for (let i = 0; i < n; i++) {
      const a = rnd() * TAU, rad = Math.sqrt(rnd()) * .014, x = Math.cos(a) * rad, z = Math.sin(a) * rad;
      const h = H * rr(.9, 1.05), spread = .02 + rr(0, .05), cx = Math.cos(a) * spread, cz = Math.sin(a) * spread;
      const P0 = [x, 0, z], P1 = [x + cx * .4, h * .5, z + cz * .4], P2 = [x + cx, h, z + cz];
      stem(b, [P0, P1, P2], .0035, .0025, 'stem');
      for (let j = 0; j < 12; j++) {                            // flower spike on the top of each stem
        const t = .62 + j / 11 * .36, p = bez(P0, P1, P2, t), dr = bezD(P0, P1, P2, t);
        b.add(place(G.ellipsoid(.0034, .011, .0034, 6, 4), p, dr), 'lavender');
      }
    }
    const r1 = new T.TorusGeometry(.026, .0028, 6, 16); r1.rotateX(Math.PI / 2); r1.translate(0, .12, 0);
    const r2 = new T.TorusGeometry(.034, .0028, 6, 16); r2.rotateX(Math.PI / 2); r2.translate(0, .3, 0);
    b.add(r1, 'twine'); b.add(r2, 'twine');
    return b.build('lavenderBundle');
  };

  /* ------------------------------------------------------------------ 6. drying herb bunches on a rack */
  P.herbRack = function (o) {
    o = o || {}; _s = 707; const b = B();
    [-.42, .42].forEach(x => {
      b.add(G.rbox(.045, 1.6, .045, .008, 2), 'pine', { p: [x, .8, 0] });
      b.add(G.rbox(.06, .04, .3, .006, 1), 'pine', { p: [x, .02, 0] });
    });
    const rod = new T.CylinderGeometry(.018, .018, .92, 12); rod.rotateZ(Math.PI / 2); rod.translate(0, 1.5, 0);
    b.add(rod, 'pine');
    for (let k = 0; k < 6; k++) {
      const x = -.34 + k * .136, topP = [x, 1.5, 0], hang = [x, 1.4, 0];
      stem(b, [topP, hang], .003, .003, 'twine');
      const gather = [x, 1.42, 0];
      for (let s = 0; s < 10; s++) {
        const az = s / 10 * TAU + rr(-.2, .2), rad = rr(.02, .05), bottom = [x + Math.cos(az) * rad, rr(1.2, 1.24), Math.sin(az) * rad];
        const mid = [(gather[0] + bottom[0]) / 2 + Math.cos(az) * .01, (gather[1] + bottom[1]) / 2, (gather[2] + bottom[2]) / 2 + Math.sin(az) * .01];
        stem(b, [gather, mid, bottom], .0025, .0015, 'stem');
        for (let q = 0; q < 3; q++) {
          const t = .45 + q * .18, at = [gather[0] + (bottom[0] - gather[0]) * t, gather[1] + (bottom[1] - gather[1]) * t, gather[2] + (bottom[2] - gather[2]) * t];
          for (let m = 0; m < 2; m++) {
            const out = [Math.cos(az) + rr(-.4, .4), rr(.1, .6), Math.sin(az) + rr(-.4, .4)];
            leaf(b, at, out, rr(.02, .03), .011, 'herb', { seg: 3, droop: .4 });
          }
        }
      }
    }
    return b.build('herbRack');
  };

  /* ------------------------------------------------------------------ 7. glazed vase with wildflowers */
  P.wildflowerVase = function (o) {
    o = o || {}; _s = 808; const b = B();
    b.add(G.lathe([[0, 0], [.055, 0], [.075, .07], [.086, .14], [.06, .22], [.036, .26], [.042, .285], [.05, .3], [.043, .3],
      [.035, .262], [0, .245]], 36), 'glazeBlue');
    b.add(new T.CylinderGeometry(.033, .033, .004, 24), 'water', { p: [0, .255, 0] });
    for (let i = 0; i < 16; i++) {
      const a = rnd() * TAU, spread = rr(.03, .1), top = [Math.cos(a) * spread, rr(.5, .7), Math.sin(a) * spread];
      const base = [rr(-.005, .005), .25, rr(-.005, .005)], mid = [top[0] * .4, .26 + (top[1] - .26) * .5, top[2] * .4];
      stem(b, [base, mid, top], .0025, .0016, 'stem');
      const dir = V(top).sub(V(mid)).normalize(), tint = pick(TINT_FLOWERS);
      const u = new T.Vector3().crossVectors(dir, v3(0, 1, 0)); if (u.lengthSq() < 1e-6) u.set(1, 0, 0); u.normalize();
      const w = new T.Vector3().crossVectors(dir, u).normalize();
      for (let j = 0; j < 6; j++) {
        const ang = j / 6 * TAU, rad = u.clone().multiplyScalar(Math.cos(ang)).addScaledVector(w, Math.sin(ang)).normalize();
        const cen = V(top).addScaledVector(rad, .013);
        b.add(place(G.ellipsoid(.0045, .011, .0022, 6, 4), A(cen), A(rad)), 'petal', { tint });
      }
      b.add(G.ellipsoid(.004, .004, .004, 6, 4), 'petal', { p: top, tint: 0x3a2a1a });
    }
    return b.build('wildflowerVase');
  };

  /* ------------------------------------------------------------------ 8. bonsai in a shallow glazed pot */
  P.bonsai = function (o) {
    o = o || {}; _s = 909; const b = B();
    b.add(G.lathe([[0, 0], [.09, 0], [.13, .02], [.14, .05], [.13, .072], [.11, .072], [0, .066]], 36), 'glazeGreen');
    b.add(new T.CylinderGeometry(.12, .12, .012, 28), 'soil', { p: [0, .064, 0] });
    b.add(new T.CylinderGeometry(.118, .118, .004, 28), 'moss', { p: [0, .073, 0] });
    const trunk = [[0, .07, 0], [.012, .14, .006], [-.02, .22, -.004], [.016, .3, .01], [.05, .34, .03]];
    stem(b, trunk, .02, .005, 'bark');
    const tips = [A(V(trunk[4]))];
    [1, 2, 3].forEach((k, j) => {
      const p = V(trunk[k]), az = j * 2.2 + .4, d = v3(Math.cos(az), .3, Math.sin(az)).normalize();
      const q = p.clone().addScaledVector(d, .07), tip = q.clone().addScaledVector(d, .06).add(v3(0, .04, 0));
      stem(b, [A(p), A(q), A(tip)], .007, .002, 'bark');
      tips.push(A(tip));
    });
    tips.forEach(p => {                                          // foliage pads at each branch tip
      const g = new T.IcosahedronGeometry(rr(.035, .05), 2); g.scale(1, .7, 1);
      b.add(g, 'leaf', { p, tint: pick(TINT_GREENS) });
    });
    return b.build('bonsai');
  };

  /* ------------------------------------------------------------------ 9. glowing mushrooms on a moss mound */
  P.glowMushrooms = function (o) {
    o = o || {}; _s = 1010; const b = B(), glowAt = [];
    b.add(G.ellipsoid(.14, .028, .12, 18, 10), 'moss', { p: [0, .02, 0] });
    [[-.04, .03, .035, .11], [.03, -.035, .05, .15], [.075, .04, .03, .08], [-.085, -.05, .04, .1], [.005, .07, .025, .07]].forEach(([x, z, R, H]) => {
      const s = R * .42, base = [x, .04, z], ht = R * .75;
      b.add(G.lathe([[0, 0], [s * 1.05, 0], [s, H * .3], [s * .82, H * .95], [s * .75, H]], 14), 'mushStem', { p: base });
      b.add(G.lathe(dome(R, ht, 8), 22), 'glowCap', { p: [x, .04 + H, z] });
      glowAt.push([x, .04 + H + ht * .8, z]);
    });
    const g = b.build('glowMushrooms'); g.userData.glowAt = glowAt; return g;
  };

  /* ------------------------------------------------------------------ 10. moss ball on a glazed dish */
  P.mossBall = function (o) {
    o = o || {}; _s = 1111; const b = B(), r = (o && o.r) || .09;
    b.add(G.lathe([[0, 0], [.075, 0], [.085, .012], [.07, .02], [0, .02]], 36), 'glazeGreen');
    b.add(lumpy(new T.IcosahedronGeometry(r, 3), .05), 'moss', { p: [0, .02 + r * .85, 0], tint: pick(TINT_GREENS) });
    return b.build('mossBall');
  };

  /* ------------------------------------------------------------------ 11. terrarium under a glass dome */
  P.terrarium = function (o) {
    o = o || {}; _s = 1212; const b = B(), R = .17, H = .3;
    b.add(G.rbox(.36, .035, .36, .008, 2), 'darkwood', { p: [0, .0175, 0] });
    b.add(new T.CylinderGeometry(R * .95, R * .95, .05, 36), 'soil', { p: [0, .06, 0] });
    b.add(G.ellipsoid(.14, .02, .13, 14, 8), 'moss', { p: [0, .09, 0] });
    [[.07, .05, .02], [-.08, -.03, .016], [.02, -.09, .013]].forEach(([x, z, rad]) => b.add(G.ellipsoid(rad, rad * .7, rad * .85, 8, 6), 'pebble', { p: [x, .092, z] }));
    for (let i = 0; i < 4; i++) {
      const az = i / 4 * TAU + rr(-.2, .2), base = [Math.cos(az) * .04, .095, Math.sin(az) * .04];
      for (let m = 0; m < 3; m++) leaf(b, base, [Math.cos(az) * .6 + rr(-.2, .2), .8, Math.sin(az) * .6], .09, .03, 'leaf', { droop: .35, seg: 5, tint: pick(TINT_GREENS) });
    }
    b.add(G.lathe(dome(R, H, 22), 40), 'glass', { p: [0, .035, 0] });
    b.add(G.ellipsoid(.015, .015, .015, 8, 6), 'wicker', { p: [0, .035 + H + .01, 0] });
    return b.build('terrarium');
  };

  /* ------------------------------------------------------------------ 12. hanging basket of trailing geraniums */
  P.hangingBasket = function (o) {
    o = o || {}; _s = 1313; const b = B(), y0 = (o && o.y) || 1.25, R = .16, hook = y0 + .45, rimY = y0 + .14;
    b.add(G.lathe([[0, 0], [.09, 0], [.12, .03], [.15, .09], [.165, .13], [.16, .14], [.148, .14], [.13, .1], [.1, .05], [0, .04]], 36), 'wicker', { p: [0, y0, 0] });
    b.add(new T.CylinderGeometry(.14, .14, .05, 28), 'soil', { p: [0, y0 + .11, 0] });
    for (let i = 0; i < 3; i++) {
      const a = i / 3 * TAU + .3, rp = [Math.cos(a) * R, rimY, Math.sin(a) * R];
      stem(b, [rp, [Math.cos(a) * R * .5, (rimY + hook) / 2, Math.sin(a) * R * .5], [0, hook, 0]], .002, .002, 'twine');
    }
    const ring = new T.TorusGeometry(.03, .004, 6, 14); ring.translate(0, hook + .03, 0); b.add(ring, 'twine');
    for (let i = 0; i < 14; i++) {
      const a = rnd() * TAU, rp = [Math.cos(a) * R * .9, rimY, Math.sin(a) * R * .9];
      const pts = [rp, [Math.cos(a) * .2, y0 + .15, Math.sin(a) * .2], [Math.cos(a) * .23, y0 + .08, Math.sin(a) * .23], [Math.cos(a) * .25, y0 + .02, Math.sin(a) * .25]];
      stem(b, pts, .0025, .0015, 'stem');
      for (let k = 1; k < pts.length; k++) {
        leaf(b, pts[k], [Math.cos(a) + rr(-.3, .3), rr(-.3, .2), Math.sin(a) + rr(-.3, .3)], .035, .03, 'ivy', { seg: 3, droop: .3, tint: pick(TINT_GREENS) });
        if (k === 2) for (let f = 0; f < 3; f++) b.add(G.ellipsoid(.012, .012, .012, 6, 4), 'petal', { p: [pts[k][0] + rr(-.02, .02), pts[k][1] + rr(0, .02), pts[k][2] + rr(-.02, .02)], tint: 0xe27ca0 });
      }
    }
    return b.build('hangingBasket');
  };

  /* ------------------------------------------------------------------ 13. copper watering can */
  P.wateringCan = function (o) {
    o = o || {}; _s = 1414; const b = B(), mat = 'copper';
    b.add(G.lathe([[0, 0], [.088, 0], [.094, .012], [.1, .17], [.102, .182], [.1, .19], [0, .19]], 40), mat);
    const hp = [];                                             // handle: an arc over the back of the body
    for (let i = 0; i <= 16; i++) { const a = -Math.PI / 2 - i / 16 * Math.PI; hp.push([-.09 + .075 * Math.cos(a), .105 + .075 * Math.sin(a), 0]); }
    const tube = { color: 0xa8502c, metal: .45, rough: .55 };   // tubes are too thin for the photo set's UVs; use plain copper
    stem(b, hp, .0055, .0055, tube);
    stem(b, [[.09, .03, 0], [.15, .045, 0], [.2, .1, 0], [.232, .16, 0]], .024, .012, tube);
    b.add(G.lathe([[0, 0], [.012, 0], [.026, .014], [.036, .04], [.038, .052], [.028, .058], [0, .058]], 16), mat, { p: [.236, .163, 0], r: [0, 0, -.55] });
    return b.build('wateringCan');
  };

  /* ------------------------------------------------------------------ 14. trowel and nested pots */
  P.trowelAndPots = function (o) {
    o = o || {}; _s = 1515; const b = B();
    pot(b, .09, .1, [-.14, 0, .06]);
    pot(b, .07, .08, [.1, 0, -.02]);
    pot(b, .05, .06, [.25, 0, .09]);
    const bl = [], wd = [];                                    // blade lies flat on the floor, pointing along +x
    for (let i = 0; i <= 8; i++) { const t = i / 8; bl.push([.0 + .12 * t, .003, -.2]); wd.push(.045 * Math.pow(Math.max(0, Math.sin(Math.PI * Math.min(1, t * .8 + .2) * .9)), .6) + .004); }
    b.add(ribbon(bl, wd, [0, 1, 0]), 'iron');
    const handle = new T.CylinderGeometry(.011, .011, .1, 12); handle.rotateZ(Math.PI / 2); handle.translate(-.05, .011, -.2);
    b.add(handle, 'walnut');
    return b.build('trowelAndPots');
  };

  /* ------------------------------------------------------------------ 15. small topiary in a glazed pot */
  P.topiary = function (o) {
    o = o || {}; _s = 1616; const b = B(), shape = (o && o.shape) || 'ball';
    const sy = pot(b, .085, .1, [0, 0, 0], 'glazeGreen');
    stem(b, [[0, sy, 0], [0, sy + .12, 0], [0, sy + .24, 0]], .009, .006, 'bark');
    let g;
    if (shape === 'cone') { g = lumpy(new T.ConeGeometry(.1, .3, 20, 4), .02); b.add(g, 'hedge', { p: [0, sy + .35, 0], tint: pick(TINT_GREENS) }); }
    else { g = lumpy(new T.IcosahedronGeometry(.11, 3), .03); b.add(g, 'hedge', { p: [0, sy + .36, 0], tint: pick(TINT_GREENS) }); }
    return b.build('topiary');
  }

  return P;
}

window.PlantsPack = { install };
})();
