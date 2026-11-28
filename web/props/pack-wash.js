/* Wash corner and vanity pack: eighteen props for the bedroom corner, the baths, the dressing nook and the tower rooms.
 *
 * Classic script (works from disk, three.js r128 or newer). Needs prop-kit.js first. Adds window.WashProps.
 *   const P = Props.create(THREE, { textureBase: '../../assets/textures/' });
 *   const W = WashProps.create(P);
 *   scene.add(W.washstand());                       // THREE.Group, origin on the floor (or the table), y up, metres
 *
 * Props: washstand (marble top, splashback, drawer, shelf; carries a basin and ewer unless { items: false }), basin, ewer,
 * chevalMirror (standing oval mirror), handMirror, vanity (table, drawers, triptych mirror), stool, towelRail (with towels),
 * soapDish, hairbrush, comb, perfume ({ shape: 'round' | 'flat' | 'tear' }), perfumeTray, jewelleryBox, copperTub, bathBrush,
 * sponge, bucket, toothPowder (jar, label and bone brush), ribbonRack (wall piece: origin at the board centre, projects +z).
 *
 * Same builder as the prop kit: curved parts are lathes, sweeps and extrusions, boxes are rounded, parts merge per material,
 * and materials are full PBR (the photo sets where they exist, generated albedo, normal and roughness maps for marble, towelling,
 * satin, sponge and label). Metals and the mirrors look right when the scene has an environment map; the demo builds a small one.
 */
(function () {
'use strict';
const TAU = Math.PI * 2;
let _s = 6151;
const rnd = () => { _s = (_s * 1664525 + 1013904223) >>> 0; return _s / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd();

window.WashProps = { create };

function create(P) {
  const T = P.T;
  const B = () => new P.Builder();
  const { lathe, fillet, rbox, sweep, ellipsoid, curve } = P.geo;
  const W = {};

  /* ------------------------------------------------------------------ helpers */
  const NEW = 'colorSpace' in new T.Texture();
  const col = h => { const c = new T.Color(h); if (!NEW && c.convertSRGBToLinear) c.convertSRGBToLinear(); return c; };
  const cv = (w, h, f) => { const c = document.createElement('canvas'); c.width = w; c.height = h; f(c.getContext('2d'), w, h); return c; };
  const tex = (c, srgb, rep) => { const t = new T.CanvasTexture(c); t.wrapS = t.wrapT = T.RepeatWrapping; t.anisotropy = 4; if (srgb) { if (NEW) t.colorSpace = 'srgb'; else t.encoding = T.sRGBEncoding; } if (rep) t.repeat.set(rep[0], rep[1]); return t; };
  function h2n(c, k) { /* grey height canvas -> tangent-space normal canvas */
    const w = c.width, h = c.height, src = c.getContext('2d').getImageData(0, 0, w, h).data, out = document.createElement('canvas'); out.width = w; out.height = h;
    const g = out.getContext('2d'), img = g.createImageData(w, h), H = (x, y) => src[(((y + h) % h) * w + ((x + w) % w)) * 4] / 255;
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const dx = (H(x + 1, y) - H(x - 1, y)) * k, dy = (H(x, y + 1) - H(x, y - 1)) * k, l = Math.hypot(dx, dy, 1), i = (y * w + x) * 4;
      img.data[i] = (-dx / l * .5 + .5) * 255; img.data[i + 1] = (dy / l * .5 + .5) * 255; img.data[i + 2] = (1 / l * .5 + .5) * 255; img.data[i + 3] = 255;
    }
    g.putImageData(img, 0, 0); return out;
  }
  const speckle = (g, w, h, n, lo, hi, rad) => { for (let i = 0; i < n; i++) { const v = lo + rnd() * (hi - lo) | 0; g.fillStyle = `rgba(${v},${v},${v},${.25 + rnd() * .5})`; const r = rad * (.4 + rnd()); g.beginPath(); g.arc(rnd() * w, rnd() * h, r, 0, TAU); g.fill(); } };

  const mats = {};
  /* own PBR materials. spec: color, rough, metal, map (canvas, sRGB), nrm (canvas), nrmScale, rmap (canvas; roughness = rough * green), tile, opacity, emissive */
  function pbr(key, s) {
    if (mats[key]) return mats[key];
    const m = new T.MeshStandardMaterial({ roughness: s.rmap ? 1 : (s.rough !== undefined ? s.rough : .5), metalness: s.metal || 0 });
    m.color.copy(col(s.color !== undefined ? s.color : 0xffffff));
    if (s.map) m.map = tex(s.map, true); if (s.nrm) { m.normalMap = tex(s.nrm); const k = s.nrmScale || .6; m.normalScale = new T.Vector2(k, k); } if (s.rmap) m.roughnessMap = tex(s.rmap);
    if (s.opacity !== undefined && s.opacity < 1) { m.transparent = true; m.opacity = s.opacity; m.depthWrite = false; }
    if (s.emissive !== undefined) { m.emissive = col(s.emissive); m.emissiveIntensity = s.ei !== undefined ? s.ei : 1; }
    m.userData.tile = s.tile || 1; m.userData.noShadow = !!s.noShadow; return mats[key] = m;
  }
  P.addMaterial('silver', { color: 0xdfe3e6, metal: 1, rough: .22 });
  P.addMaterial('mirror', { color: 0xc4d2d8, metal: 1, rough: .035 });
  P.addMaterial('gilt', { color: 0xe6c277, metal: 1, rough: .3 });
  P.addMaterial('bone', { color: 0xe8dfc8, rough: .42 });
  P.addMaterial('pearl', { color: 0xf3ede2, rough: .16, metal: .15 });
  P.addMaterial('bristle', { color: 0xc3a97e, rough: .85 });
  P.addMaterial('soap', { color: 0xe9dcbc, rough: .32, emissive: 0x1a1408 });

  /* marble: veined albedo + mottled roughness + faint normal */
  const marble = () => pbr('marble', {
    rmap: cv(128, 128, (g, w, h) => { g.fillStyle = '#4a4a4a'; g.fillRect(0, 0, w, h); speckle(g, w, h, 260, 30, 120, 7); }),
    map: cv(256, 256, (g, w, h) => {
      g.fillStyle = '#ece8df'; g.fillRect(0, 0, w, h); speckle(g, w, h, 90, 215, 245, 22);
      for (let i = 0; i < 16; i++) {
        g.strokeStyle = `rgba(${95 + rnd() * 40 | 0},${100 + rnd() * 40 | 0},${112 + rnd() * 40 | 0},${.07 + rnd() * .22})`; g.lineWidth = .5 + rnd() * 2.4; g.beginPath();
        let x = rnd() * w, y = 0; g.moveTo(x, y); for (let k = 1; k <= 10; k++) { x += rr(-26, 26); y = k * h / 10; g.lineTo(x, y); } g.stroke();
      }
    }),
    nrm: h2n(cv(128, 128, (g, w, h) => { g.fillStyle = '#808080'; g.fillRect(0, 0, w, h); speckle(g, w, h, 300, 90, 170, 3); }), .5), nrmScale: .25, tile: .9
  });
  /* terry towelling: white weave albedo (tinted per towel), loop normal */
  const weave = () => cv(64, 64, (g, w, h) => { g.fillStyle = '#808080'; g.fillRect(0, 0, w, h); for (let y = 0; y < h; y += 4) for (let x = 0; x < w; x += 4) { g.fillStyle = ((x + y) / 4) % 2 ? '#c8c8c8' : '#4c4c4c'; g.beginPath(); g.arc(x + 2, y + 2, 1.9, 0, TAU); g.fill(); } });
  const towelMat = (color, key) => pbr('towel' + key, { color, rough: 1, map: cv(64, 64, (g, w, h) => { g.fillStyle = '#f4f2ee'; g.fillRect(0, 0, w, h); g.globalAlpha = .22; g.drawImage(weave(), 0, 0); }), nrm: h2n(weave(), 2.2), nrmScale: 1, tile: .07 });
  const satin = (color, key) => pbr('satin' + key, { color, rough: .34, metal: 0, rmap: cv(64, 64, (g, w, h) => { g.fillStyle = '#707070'; g.fillRect(0, 0, w, h); for (let x = 0; x < w; x += 2) { g.fillStyle = x % 4 ? '#8a8a8a' : '#606060'; g.fillRect(x, 0, 1, h); } }),
    nrm: h2n(cv(64, 64, (g, w, h) => { g.fillStyle = '#808080'; g.fillRect(0, 0, w, h); for (let x = 0; x < w; x += 2) { g.fillStyle = x % 4 ? '#9a9a9a' : '#6e6e6e'; g.fillRect(x, 0, 1, h); } }), 1.4), nrmScale: .3, tile: .05 });
  const spongeMat = () => pbr('sponge', {
    color: 0xe0b668, rough: 1,
    map: cv(128, 128, (g, w, h) => { g.fillStyle = '#e9cf93'; g.fillRect(0, 0, w, h); for (let i = 0; i < 160; i++) { g.fillStyle = `rgba(120,80,30,${.15 + rnd() * .3})`; g.beginPath(); g.ellipse(rnd() * w, rnd() * h, 2 + rnd() * 5, 2 + rnd() * 4, rnd() * 3, 0, TAU); g.fill(); } }),
    nrm: h2n(cv(128, 128, (g, w, h) => { g.fillStyle = '#c0c0c0'; g.fillRect(0, 0, w, h); for (let i = 0; i < 160; i++) { g.fillStyle = '#202020'; g.beginPath(); g.ellipse(rnd() * w, rnd() * h, 2 + rnd() * 5, 2 + rnd() * 4, rnd() * 3, 0, TAU); g.fill(); } }), 2.4), nrmScale: 1.1, tile: .12
  });
  /* label for the tooth-powder jar: wraps once round the jar, text at the front (u = 1/4 turn) */
  const labelMat = () => pbr('label', {
    rmap: cv(8, 8, g => { g.fillStyle = '#d0d0d0'; g.fillRect(0, 0, 8, 8); }), tile: 1,
    map: (() => { const c = cv(512, 96, (g, w, h) => { g.fillStyle = '#eadfc0'; g.fillRect(0, 0, w, h); g.strokeStyle = '#6a3a2a'; g.lineWidth = 3; g.strokeRect(w * .25 - 92, 8, 184, h - 16); g.strokeStyle = '#6a3a2a'; g.lineWidth = 1; g.strokeRect(w * .25 - 86, 14, 172, h - 28);
      g.fillStyle = '#4a2a20'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.font = 'bold 22px Georgia, serif'; g.fillText('TOOTH POWDER', w * .25, 36); g.font = 'italic 14px Georgia, serif'; g.fillText('mint & chalk, Wren & Daughters', w * .25, 62); });
      return c; })()
  });
  const labelTex = () => { const m = labelMat(); return m; };

  /* geometry helpers */
  const topDisc = (r, y, n) => lathe([[r, y], [0, y]], n || 28);                                    // faces up
  const circle = (R, n) => { const a = []; for (let i = 0; i < n; i++) { const t = i / n * TAU; a.push([Math.cos(t) * R, 0, Math.sin(t) * R]); } return a; };
  const ring = (R, vert, rad, n) => sweep(curve(circle(R, n || 48), true), vert, 6, n || 48, { ry: rad });  // flat band in the XZ plane (vert = half height, rad = half thickness)
  const loopXY = (rx, ry, tube, n) => { const a = []; for (let i = 0; i < (n || 48); i++) { const t = i / (n || 48) * TAU; a.push([Math.cos(t) * rx, Math.sin(t) * ry, 0]); } return sweep(curve(a, true), tube, 8, n || 48); }; // oval frame in XY
  const tube = (pts, rad, segs, radial, o) => sweep(curve(pts), rad, radial || 8, segs || 8, o);
  /* euler [rx, 0, rz] that turns +y onto direction d */
  const tilt = d => { const l = Math.hypot(d[0], d[1], d[2]); const x = d[0] / l, y = d[1] / l, z = d[2] / l; return [Math.atan2(z, y), 0, -Math.asin(x)]; };
  const knob = (b, p, r, mat) => b.add(lathe(fillet([[0, 0], [.006, 0], [.005, .004, .002], [.007, .012, .004], [.0105, .019, .004], [.007, .026, .004], [0, .027]]), 14), mat || 'brass', { p, r: r || [Math.PI / 2, 0, 0], s: [1.1, 1.1, 1.1] });

  /* a flat strap (towel, ribbon) draped over a horizontal bar along x at (y, z). dF hangs in front (+z), dB behind. */
  function drape(b, mat, x, y, z, width, thick, rad, dF, dB, sway, stripe, stripeMat) {
    sway = sway || 0; const R = rad + thick;
    const pts = [[x, y - dF, z + R * 1.2 + sway], [x, y - dF * .55, z + R * 1.08 + sway * .4], [x, y - dF * .12, z + R * 1.01], [x, y + R * .55, z + R * .72], [x, y + R, z], [x, y + R * .55, z - R * .72], [x, y - dB * .12, z - R * 1.01], [x, y - dB * .55, z - R * 1.08], [x, y - dB, z - R * 1.14]];
    b.add(sweep(curve(pts), width / 2, 10, 22, { ry: thick / 2 }), mat);
    if (stripe) { const e = (v, dz, s) => [x, y - v, z + dz]; /* two woven bands near the free end of the front drop */
      [.06, .095].forEach(o => { const yy = y - dF + o; b.add(sweep(curve([[x, yy, z + R * 1.19 + sway * (1 - o / dF)], [x, yy + .012, z + R * 1.17 + sway * (1 - (o + .012) / dF)]]), width / 2 + .0006, 10, 2, { ry: thick / 2 + .0007 }), stripeMat || mat); }); }
  }

  /* a turned table leg: ring foot, vase, long shaft */
  const legProfile = (len) => fillet([[0, 0], [.016, 0, .004], [.02, .018, .006], [.015, .04, .006], [.022, .075, .012], [.017, .11, .006], [.018, len * .55], [.024, len * .8, .02], [.017, len - .045, .006], [.022, len - .025, .006], [.021, len]]);

  /* ------------------------------------------------------------------ basin and ewer */
  const BASIN = fillet([[0, .016], [.052, 0, .004], [.062, .007], [.1, .03, .02], [.148, .076, .04], [.171, .098, .012], [.178, .104, .005], [.173, .109, .004], [.166, .101, .004], [.138, .068, .035], [.088, .036, .03], [.055, .028], [0, .028]]);
  function basinInto(b, o) {
    b.add(lathe(BASIN, 48), o.glaze || 'glaze');
    b.add(ring(.1745, .0017, .0014, 72), 'glazeBlue', { p: [0, .1075, 0] });                           // painted rim line
    b.add(ring(.131, .0014, .0012, 64), 'glazeBlue', { p: [0, .06, 0] }, { });
  }
  W.basin = o => { o = o || {}; const b = B(); basinInto(b, o); return b.build('basin'); };
  function ewerInto(b, o) {
    const gl = o.glaze || 'glaze';
    b.add(lathe(fillet([[0, .006], [.044, 0, .004], [.052, .01], [.082, .06, .035], [.086, .115], [.064, .185, .05], [.04, .222, .035], [.044, .252, .012], [.06, .284, .02], [.062, .292], [.054, .292, .003], [.046, .286], [.034, .262], [0, .262]]), 40), gl);
    b.add(ring(.0865, .0014, .0013, 64), 'glazeBlue', { p: [0, .082, 0] });
    b.add(ring(.0865, .0014, .0013, 64), 'glazeBlue', { p: [0, .098, 0] });
    b.add(ring(.045, .0013, .0012, 48), 'glazeBlue', { p: [0, .247, 0] });
    b.add(tube([[.056, .262, 0], [.088, .292, 0], [.1, .322, 0]], t => .02 - .011 * t, 6, 12), gl);                       // spout
    b.add(tube([[-.056, .275, 0], [-.122, .252, 0], [-.134, .15, 0], [-.088, .082, 0]], .0085, 10, 18, { ry: .0125 }), gl); // handle
  }
  W.ewer = o => { o = o || {}; const b = B(); ewerInto(b, o); return b.build('ewer'); };

  /* ------------------------------------------------------------------ washstand */
  W.washstand = o => {
    o = o || {}; const b = B(), w = .88, d = .5, top = .85, lx = w / 2 - .045, lz = d / 2 - .045, wood = o.wood || 'walnut';
    [[-1, -1], [1, -1], [-1, 1], [1, 1]].forEach(([sx, sz]) => {
      b.add(lathe(legProfile(.74), 18), wood, { p: [sx * lx, 0, sz * lz] });
      b.add(rbox(.052, .1, .052, .007, 2), wood, { p: [sx * lx, .76, sz * lz] });
    });
    b.add(rbox(w - .075, .085, .02, .005, 2), wood, { p: [0, .765, lz] });                                 // front apron (with the drawer cut as a face)
    b.add(rbox(w - .075, .085, .02, .005, 2), wood, { p: [0, .765, -lz] });
    [-1, 1].forEach(s => b.add(rbox(.02, .085, d - .075, .005, 2), wood, { p: [s * lx, .765, 0] }));
    b.add(rbox(.56, .066, .014, .006, 3), wood, { p: [0, .765, lz + .015] });                             // drawer face, proud of the apron
    b.add(rbox(.5, .05, .004, .002, 2), 'veneer', { p: [0, .765, lz + .0235] });                            // inset veneer panel
    knob(b, [0, .765, lz + .0235], null, 'brass');
    b.add(rbox(w - .09, .022, d - .09, .006, 2), wood, { p: [0, .2, 0] });                                 // lower shelf
    [-1, 1].forEach(s => b.add(rbox(.03, .05, .03, .005, 2), wood, { p: [s * lx, .2, lz * .0] }));
    b.add(rbox(w + .04, .032, d + .04, .007, 3), marble(), { p: [0, top - .016, 0] });                      // marble top, bevelled
    b.add(rbox(w + .04, .19, .024, .009, 3), marble(), { p: [0, top + .095 - .002, -d / 2 - .02 + .012 + .0] });  // splashback
    [-1, 1].forEach(s => b.add(rbox(.024, .12, .17, .008, 2), marble(), { p: [s * (w / 2 + .02 - .012), top + .06, -d / 2 + .085 + .0] }));
    b.add(rbox(.07, .012, .02, .004, 2), 'brass', { p: [0, top + .207, -d / 2 - .02 + .01] });             // brass cap at the splashback top
    const g = b.build('washstand');
    if (o.items !== false) {
      const bs = B(); basinInto(bs, o); const bg = bs.build('basin'); bg.position.set(0, top, .02); g.add(bg);
      const ew = B(); ewerInto(ew, o); const eg = ew.build('ewer'); eg.position.set(.02, top + .028, .02); eg.rotation.y = -.5; g.add(eg);
    }
    return g;
  };

  /* ------------------------------------------------------------------ standing oval mirror (cheval glass) */
  function ovalGlass(b, rx, ry, p, r) { b.add(ellipsoid(rx, ry, .0035, 40, 6), 'mirror', { p, r }); }
  W.chevalMirror = o => {
    o = o || {}; const b = B(), wood = o.wood || 'walnut', px = .38, cy = 1.0, H = 1.62;
    [-1, 1].forEach(s => {
      b.add(lathe(fillet([[0, 0], [.02, 0, .004], [.026, .03], [.02, .06, .008], [.03, .1, .012], [.02, .2], [.022, H * .78], [.03, H * .82, .01], [.022, H * .88], [.016, H * .93], [.026, H * .955, .012], [.012, H * .985], [.006, H]]), 22), wood, { p: [s * px, .0, 0] });
      b.add(rbox(.05, .042, .5, .014, 3), wood, { p: [s * px, .021, 0] });                                  // foot runner
      b.add(lathe(fillet([[0, 0], [.014, 0], [.019, .006, .004], [.019, .026, .004], [.012, .032], [0, .034]]), 14), 'brass', { p: [s * (px - .02), cy, 0], r: [0, 0, s * Math.PI / 2] }); // pivot screw
    });
    b.add(tube([[-px, .17, 0], [px, .17, 0]], .014, 2, 10), wood);                                          // stretcher
    b.add(tube([[-px, .17, -.18], [px, .17, -.18]], .011, 2, 10), wood);
    [-1, 1].forEach(s => b.add(tube([[s * px, .06, .22], [s * px, .06, -.22]], .0001, 2, 3), wood));
    b.push({ p: [0, cy, 0], r: [-.1, 0, 0] });                                                               // the glass leans back a little
    b.add(loopXY(.31, .47, .021, 64), wood);                                                                // oval frame
    b.add(loopXY(.285, .445, .006, 64), 'gilt', { p: [0, 0, .014] });                                         // gilt slip
    ovalGlass(b, .29, .45, [0, 0, .004]);
    b.add(ellipsoid(.02, .02, .02, 12, 8), 'gilt', { p: [0, .49, 0] });
    b.pop();
    return b.build('standing mirror');
  };

  /* ------------------------------------------------------------------ hand mirror (lies face up on the table) */
  W.handMirror = o => {
    o = o || {}; const b = B();
    b.add(loopXY(.066, .084, .0085, 48), 'silver', { p: [0, 0, 0] });
    b.add(loopXY(.0585, .0765, .0028, 48), 'silver', { p: [0, 0, .006] });
    for (let i = 0; i < 18; i++) { const a = i / 18 * TAU; b.add(ellipsoid(.0042, .0042, .0042, 8, 6), 'silver', { p: [Math.cos(a) * .0745, Math.sin(a) * .0925, .006] }); } // beaded rim
    ovalGlass(b, .06, .078, [0, 0, .0005]);
    b.add(ellipsoid(.062, .08, .0025, 32, 4), 'silver', { p: [0, 0, -.0065] });                               // back plate
    b.add(lathe(fillet([[0, 0], [.012, 0, .004], [.0085, .04], [.0075, .11, .01], [.012, .15, .008], [.015, .17, .006], [.0125, .19], [0, .194]]), 16), 'silver', { p: [0, -.075, 0], r: [0, 0, 0] });
    const g = b.build('hand mirror');
    g.rotation.x = -Math.PI / 2; g.position.set(0, .0125, 0); g.rotation.z = 0;
    const w = new T.Group(); w.add(g); w.name = 'hand mirror'; return w;
  };

  /* ------------------------------------------------------------------ vanity table, stool and triptych */
  W.vanity = o => {
    o = o || {}; const b = B(), wood = o.wood || 'walnut', w = 1.1, d = .52, top = .76, lx = w / 2 - .04, lz = d / 2 - .04;
    [[-1, -1], [1, -1], [-1, 1], [1, 1]].forEach(([sx, sz]) => {
      b.add(lathe(legProfile(.725), 18), wood, { p: [sx * lx, 0, sz * lz] });
      b.add(rbox(.05, .075, .05, .007, 2), wood, { p: [sx * lx, .715, sz * lz] });
    });
    b.add(rbox(w - .07, .07, .02, .005, 2), wood, { p: [0, .715, -lz] });
    [-1, 1].forEach(s => b.add(rbox(.02, .07, d - .07, .005, 2), wood, { p: [s * lx, .715, 0] }));
    b.add(rbox(w - .07, .07, .02, .005, 2), wood, { p: [0, .715, lz] });
    [-.38, 0, .38].forEach((x, i) => { const dw = i === 1 ? .34 : .3;
      b.add(rbox(dw, .056, .014, .005, 3), wood, { p: [x, .715, lz + .014] }); b.add(rbox(dw - .05, .036, .003, .0015, 2), 'veneer', { p: [x, .715, lz + .0215] });
      knob(b, [x, .715, lz + .0215], null, 'brass'); });
    b.add(rbox(w + .05, .034, d + .04, .008, 3), wood, { p: [0, top - .017, 0] });                          // top
    b.add(rbox(w - .04, .003, d - .03, .001, 1), 'redleather', { p: [0, top + .0015, 0.0] });                 // tooled leather writing surface
    /* triptych: arched centre, two hinged wings */
    const pw = .4, ph = .62, wy = top + .02, zb = -d / 2 + .09;
    const panel = (x, rotY, ww, hh) => { b.push({ p: [x, wy + hh / 2 + .03, zb], r: [-.05, rotY, 0] });
      [[0, hh / 2 - .02, ww, .04], [0, -hh / 2 + .02, ww, .04]].forEach(([px, py, sw, sh]) => b.add(rbox(sw, sh, .024, .008, 3), wood, { p: [px, py, 0] }));
      [-1, 1].forEach(s => b.add(rbox(.04, hh, .024, .008, 3), wood, { p: [s * (ww / 2 - .02), 0, 0] }));
      b.add(rbox(ww - .06, hh - .08, .004, .0012, 1), 'mirror', { p: [0, 0, .006] });
      b.add(rbox(ww - .055, .006, .01, .002, 1), 'gilt', { p: [0, hh / 2 - .044, .008] }); b.add(rbox(ww - .055, .006, .01, .002, 1), 'gilt', { p: [0, -hh / 2 + .044, .008] });
      b.pop(); };
    panel(0, 0, pw, ph);
    [-1, 1].forEach(s => {
      const hx = s * pw / 2, wwid = .26; b.push({ p: [hx, wy + .03 + ph * .46 / 2, zb], r: [-.05, s * -.55, 0] });
      b.add(rbox(wwid, .02, .024, .006, 2), wood, { p: [s * wwid / 2, ph * .46 / 2 - .01, 0] }); b.add(rbox(wwid, .04, .024, .008, 3), wood, { p: [s * wwid / 2, -ph * .46 / 2 + .02, 0] });
      [0, s * wwid].forEach(x => b.add(rbox(.04, ph * .46, .024, .008, 3), wood, { p: [x, 0, 0] }));
      b.add(rbox(wwid - .04, ph * .46 - .06, .004, .0012, 1), 'mirror', { p: [s * wwid / 2, 0, .006] });
      b.pop();
      b.add(lathe(fillet([[0, 0], [.012, 0], [.009, .01], [.0095, .06], [0, .062]]), 10), 'brass', { p: [hx, wy + .03, zb] });  // hinge pin
    });
    b.add(rbox(pw + .06, .03, .1, .008, 2), wood, { p: [0, top + .017, zb] });                               // frame foot
    return b.build('vanity table');
  };
  W.stool = o => {
    o = o || {}; const b = B(), wood = o.wood || 'walnut', h = .46, rb = .18, rt = .13;
    for (let i = 0; i < 4; i++) {
      const a = i / 4 * TAU + Math.PI / 4, bx = Math.cos(a) * rb, bz = Math.sin(a) * rb, tx = Math.cos(a) * rt, tz = Math.sin(a) * rt, len = Math.hypot(tx - bx, h - .06, tz - bz);
      b.add(lathe(legProfile(len), 14), wood, { p: [bx, 0, bz], r: tilt([tx - bx, h - .06, tz - bz]) });
    }
    b.add(lathe(fillet([[0, h - .06], [.16, h - .06, .008], [.168, h - .045], [.16, h - .03, .006], [0, h - .03]]), 36), wood);          // seat rail
    b.add(lathe(fillet([[0, h - .032], [.17, h - .032, .008], [.182, h - .016, .02], [.176, h + .014, .03], [.14, h + .036, .03], [0, h + .044]]), 40), 'velvet', { mo: { color: o.fabric || 0x8a4a58 } }); // padded dome
    b.add(ring(.17, .003, .0016, 60), 'brass', { p: [0, h - .02, 0] });
    for (let i = 0; i < 12; i++) { const a = i / 12 * TAU; b.add(ellipsoid(.0045, .0045, .0045, 8, 6), 'brass', { p: [Math.cos(a) * .178, h - .012, Math.sin(a) * .178] }); }   // studs
    b.add(lathe(fillet([[0, 0], [.012, 0], [.009, .01], [0, .012]]), 10), 'brass', { p: [0, h + .044, 0] });
    return b.build('stool');
  };

  /* ------------------------------------------------------------------ towel rail with towels */
  W.towelRail = o => {
    o = o || {}; const b = B(), wood = o.wood || 'walnut', wd = .72, ht = .95, rad = .0125;
    [-1, 1].forEach(s => {
      b.add(lathe(fillet([[0, 0], [.016, 0, .004], [.02, .02], [.014, .04, .006], [.014, ht - .06], [.02, ht - .04, .01], [.012, ht - .015], [.014, ht - .004], [0, ht]]), 18), wood, { p: [s * wd / 2, 0, 0] });
      b.add(rbox(.045, .035, .34, .012, 3), wood, { p: [s * wd / 2, .0175, 0] });
      b.add(ellipsoid(.017, .017, .017, 14, 10), 'brass', { p: [s * wd / 2, ht + .012, 0] });
    });
    [.9, .62, .34].forEach(y => { b.add(tube([[-wd / 2, y, 0], [wd / 2, y, 0]], rad, 2, 10), wood);
      [-1, 1].forEach(s => b.add(lathe(fillet([[0, 0], [.012, 0], [.017, .004, .004], [.017, .012], [0, .014]]), 12), 'brass', { p: [s * (wd / 2 - .016), y, 0], r: [0, 0, s * Math.PI / 2] })); });
    drape(b, towelMat(0xf2efe8, 'cream'), -.12, .9, 0, .36, .014, rad, .5, .3, .0, true, towelMat(0x6a8aa8, 'blue'));
    drape(b, towelMat(0xd9cfc0, 'oat'), .04, .62, 0, .4, .014, rad, .24, .22, .012);
    drape(b, towelMat(0x8aa0b4, 'sea'), .2, .34, 0, .3, .012, rad, .3, .18, -.01, true, towelMat(0xf2efe8, 'cream'));
    return b.build('towel rail');
  };

  /* ------------------------------------------------------------------ soap dish and soap */
  W.soapDish = o => {
    o = o || {}; const b = B(), gl = o.glaze || 'glaze';
    b.add(lathe(fillet([[0, .004], [.04, 0, .003], [.056, .004], [.062, .02, .01], [.066, .024, .003], [.062, .0255], [.058, .021, .004], [.052, .011, .006], [0, .009]]), 40), gl, { s: [1, 1, .66] });
    for (let i = -2; i <= 2; i++) b.add(rbox(.0035, .006, .06, .0014, 1), gl, { p: [i * .014, .0115, 0] });   // ridges that keep the soap dry
    b.add(ring(.063, .0013, .0012, 56), 'glazeBlue', { p: [0, .0245, 0], s: [1, 1, .66] });
    b.add(rbox(.072, .027, .047, .011, 4), 'soap', { p: [-.004, .0245, 0], r: [0, .12, 0] });
    b.add(rbox(.04, .0016, .022, .0007, 1), { color: 0xd8c79e, rough: .35 }, { p: [-.004, .0385, 0], r: [0, .12, 0] });          // stamped panel
    if (o.ball !== false) b.add(ellipsoid(.021, .019, .021, 16, 12), 'soap', { p: [.05, .0065 + .019, .062], r: [0, 0, 0] }, {});
    return b.build('soap dish');
  };

  /* ------------------------------------------------------------------ hairbrush and comb */
  const tuftGeo = () => lathe([[0, 0], [.0028, 0], [.0028, .011], [.0016, .0145], [0, .015]], 6);
  W.hairbrush = o => {
    o = o || {}; const b = B(), wood = o.wood || 'walnut', tg = tuftGeo();
    b.add(lathe(fillet([[0, 0], [.045, 0, .004], [.049, .006], [.049, .016], [.045, .022, .006], [0, .024]]), 40), wood, { s: [1, 1, .58], p: [.01, .0, 0] });  // oval head
    b.add(lathe(fillet([[0, .0], [.04, 0], [.043, .004]]), 40), 'brass', { s: [1, 1, .58], p: [.01, .0, 0] });
    b.add(lathe(fillet([[0, .024], [.044, .024], [.044, .0265, .002], [0, .0265]]), 40), 'leather', { s: [1, 1, .58], p: [.01, 0, 0] });  // bristle pad
    for (let ix = -4; ix <= 4; ix++) for (let iz = -2; iz <= 2; iz++) { const x = ix * .0095, z = iz * .0095 + (ix % 2) * .0045; if ((x * x) / (.04 * .04) + (z * z) / (.0235 * .0235) < 1) b.add(tg, 'bristle', { p: [x + .01, .0265, z], r: [rr(-.12, .12), 0, rr(-.12, .12)] }); }
    b.add(lathe(fillet([[0, 0], [.011, 0, .004], [.0085, .02], [.0075, .09], [.012, .13, .02], [.0135, .15], [.0085, .163, .004], [0, .165]]), 18), wood, { p: [-.04, .012, 0], r: [0, 0, Math.PI / 2] });
    b.add(lathe(fillet([[0, 0], [.012, 0, .003], [.012, .008], [0, .009]]), 18), 'brass', { p: [-.043, .012, 0], r: [0, 0, Math.PI / 2] });
    return b.build('hairbrush');
  };
  W.comb = o => {
    o = o || {}; const b = B(), n = 30, tooth = rbox(.0021, .0035, .026, .001, 1);
    b.add(rbox(.118, .0052, .02, .0022, 2), 'bone', { p: [0, .0026 + .0, -.0135] });
    for (let i = 0; i < n; i++) { const x = (i - (n - 1) / 2) * .0038, long = i < 4 || i > n - 5 ? 1.0 : 1; b.add(tooth, 'bone', { p: [x, .00175, .0105], s: [1, 1, long] }); }
    b.add(rbox(.124, .0056, .004, .0018, 2), 'bone', { p: [0, .0028, -.024] });
    return b.build('comb');
  };

  /* ------------------------------------------------------------------ perfume bottles */
  const gem = (c, e) => ({ color: c, rough: .06, emissive: c, emissiveIntensity: e === undefined ? .12 : e });
  W.perfume = o => {
    o = o || {}; const b = B(), shape = o.shape || 'round', liq = o.tint;
    if (shape === 'flat') {
      const c = liq !== undefined ? liq : 0xd9a24a;
      b.add(rbox(.07, .08, .03, .009, 4), 'glass', { p: [0, .04, 0] });
      b.add(rbox(.058, .058, .02, .006, 3), gem(c), { p: [0, .036, 0] });
      b.add(lathe(fillet([[0, 0], [.014, 0], [.014, .014, .003], [.011, .02], [0, .02]]), 16), 'glass', { p: [0, .08, 0] });
      b.add(lathe(fillet([[0, 0], [.021, 0, .003], [.021, .012, .004], [.014, .02, .006], [.006, .052, .004], [0, .058]]), 10), 'glass', { p: [0, .098, 0] });
      b.add(ring(.0125, .002, .001, 24), 'gilt', { p: [0, .096, 0] });
      b.add(rbox(.045, .02, .002, .0008, 1), 'gilt', { p: [0, .038, .0108] });
    } else if (shape === 'tear') {
      const c = liq !== undefined ? liq : 0xd78aa0, prof = [[0, 0], [.03, 0, .006], [.042, .035, .03], [.034, .075, .03], [.016, .105, .02], [.011, .125], [.012, .135]];
      b.add(lathe(fillet(prof), 28), 'glass');
      b.add(lathe([[0, .003], [.026, .006], [.036, .036], [.029, .07], [.012, .098], [0, .098]], 24), gem(c));
      b.add(lathe(fillet([[0, 0], [.0125, 0], [.0145, .003, .002], [.0145, .02], [.011, .024, .003], [0, .026]]), 16), 'gilt', { p: [0, .132, 0] });
      b.add(ellipsoid(.017, .019, .017, 14, 10), 'redleather', { p: [.0, .165, 0] });
      b.add(tube([[0, .15, 0], [.03, .14, .02], [.04, .1, .035], [.045, .06, .04]], .0013, 8, 4), 'gilt');
      b.add(ellipsoid(.006, .011, .006, 8, 6), 'gilt', { p: [.045, .045, .04] });
    } else {
      const c = liq !== undefined ? liq : 0xb55a74, prof = [[0, 0], [.03, 0, .006], [.04, .024, .012], [.034, .052, .02], [.016, .068, .01], [.013, .078]];
      b.add(lathe(fillet(prof), 30), 'glass'); b.add(lathe([[0, .003], [.025, .006], [.036, .026], [.03, .05], [.012, .066], [0, .066]], 24), gem(c));
      b.add(lathe(fillet([[0, 0], [.0155, 0], [.0155, .006, .003], [.0125, .012], [.0125, .022], [.0165, .026, .004], [0, .03]]), 16), 'brass', { p: [0, .076, 0] });
      b.add(tube([[0, .104, 0], [.0, .118, .002], [.034, .128, 0], [.05, .1, 0]], .0035, 8, 8), 'brass');                      // atomiser pipe
      b.add(ellipsoid(.021, .026, .021, 16, 12), 'redleather', { p: [.055, .075, 0], r: [0, 0, 0] });
      b.add(tube([[.055, .1, 0], [.04, .112, 0], [.0, .1, 0]], .0013, 6, 4), 'brass');
    }
    return b.build('perfume ' + shape);
  };
  W.perfumeTray = o => {
    o = o || {}; const b = B();
    b.add(lathe(fillet([[0, .004], [.1, 0, .003], [.13, .004], [.138, .016, .01], [.142, .02, .003], [.138, .0215], [.133, .018, .004], [.126, .009, .005], [0, .008]]), 48), 'silver', { s: [1.3, 1, .62] });
    const g = b.build('perfume tray');
    [['flat', -.1, .02, .5], ['tear', .0, .0, 0], ['round', .1, .03, -.4]].forEach(([s, x, z, r]) => { const p = W.perfume({ shape: s }); p.position.set(x, .009, z); p.rotation.y = r; g.add(p); });
    return g;
  };

  /* ------------------------------------------------------------------ jewellery box */
  W.jewelleryBox = o => {
    o = o || {}; const b = B(), wood = o.wood || 'walnut', open = o.open === undefined ? 1.75 : o.open, w = .27, d = .18, bh = .075;
    b.add(rbox(w, bh, d, .012, 3), wood, { p: [0, bh / 2, 0] });
    b.add(rbox(w - .03, .005, d - .03, .002, 1), 'veneer', { p: [0, bh + .0002, 0] });
    b.add(rbox(w - .04, .004, d - .04, .0015, 1), 'velvet', { p: [0, bh - .006, 0], mo: { color: 0x7a2636 } });          // lining tray
    b.add(rbox(.004, .012, d - .04, .0015, 1), 'velvet', { p: [0, bh - .002, 0], mo: { color: 0x7a2636 } });
    b.add(rbox(w + .004, .007, d + .004, .003, 2), 'brass', { p: [0, .0035, 0] }, {});
    [[-1, -1], [1, -1], [-1, 1], [1, 1]].forEach(([sx, sz]) => b.add(lathe(fillet([[0, 0], [.01, 0], [.012, .006, .004], [.008, .014], [0, .015]]), 10), 'brass', { p: [sx * (w / 2 - .018), -.012, sz * (d / 2 - .018)] }));
    b.add(rbox(.03, .02, .004, .0015, 1), 'brass', { p: [0, bh - .014, d / 2 + .0005] });                                 // lock plate
    b.add(ellipsoid(.0034, .0034, .002, 8, 6), { color: 0x1a1208, rough: .4 }, { p: [0, bh - .0125, d / 2 + .0025] });
    /* lid, opened about the back edge */
    b.push({ p: [0, bh, -d / 2], r: [-open, 0, 0] });
    b.add(rbox(w, .036, d, .012, 3), wood, { p: [0, .018, d / 2] });
    b.add(rbox(w - .04, .003, d - .04, .001, 1), 'whiteoak', { p: [0, .0375, d / 2] });
    b.add(rbox(w - .065, .0034, d - .065, .001, 1), 'veneer', { p: [0, .0385, d / 2] });
    b.add(rbox(w - .09, .0036, d - .09, .001, 1), 'whiteoak', { p: [0, .0395, d / 2] });                                   // inlaid border and field
    b.add(rbox(w - .04, .003, d - .04, .001, 1), 'velvet', { p: [0, -.0012, d / 2], mo: { color: 0x7a2636 } });
    b.add(rbox(.12, .0015, .09, .0007, 1), 'mirror', { p: [0, -.0032, d / 2] });                                       // little lid mirror
    b.pop();
    [-1, 1].forEach(s => b.add(lathe(fillet([[0, 0], [.004, 0], [.004, .02], [0, .02]]), 8), 'brass', { p: [s * .08, bh - .002, -d / 2 - .002], r: [0, 0, Math.PI / 2], s: [1, 1, 1] }));
    /* pearls hanging out over the front, with a pendant */
    const path = curve([[-.07, bh - .002, .0], [-.04, bh + .004, .05], [-.03, bh + .005, d / 2 - .008], [-.036, bh - .01, d / 2 + .004], [-.05, bh - .035, d / 2 + .006], [-.06, bh - .052, d / 2 + .007]]);
    for (let i = 0; i <= 26; i++) { const p = path.getPoint(i / 26); b.add(ellipsoid(.0052, .0052, .0052, 10, 8), 'pearl', { p: [p.x, p.y, p.z] }); }
    b.add(ellipsoid(.006, .009, .004, 10, 8), { color: 0x2f6f8f, rough: .05, emissive: 0x2f6f8f, emissiveIntensity: .15 }, { p: [-.06, bh - .067, d / 2 + .007] });
    b.add(ring(.009, .0013, .0013, 24), 'gilt', { p: [.06, bh + .0013, .03] });                                           // a ring on the lining
    return b.build('jewellery box');
  };

  /* ------------------------------------------------------------------ small copper tub (hip bath with a high back) */
  W.copperTub = o => {
    o = o || {}; const b = B(), cu = 'copper';
    b.add(lathe(fillet([[0, .026], [.19, 0, .014], [.25, .03], [.29, .2], [.314, .418, .02], [.321, .446], [.331, .458, .006], [.338, .466], [.34, .474], [.334, .484, .004], [.324, .481], [.316, .468, .004], [.303, .425], [.266, .2], [.21, .062, .03], [0, .05]]), 56), cu);
    const arc = Math.PI * 1.08;
    b.add(lathe(fillet([[.309, .4], [.322, .44], [.326, .58], [.334, .626, .02], [.34, .64], [.346, .648], [.34, .658, .004], [.328, .652], [.32, .64, .004], [.312, .58], [.31, .44]]), 56, { arc }), cu, { r: [0, arc / 2 + Math.PI / 2, 0] });
    for (let i = 0; i < 26; i++) { const a = i / 26 * TAU, y = .398, r = .3135; b.add(ellipsoid(.0052, .0052, .0036, 8, 6), cu, { p: [Math.cos(a) * r, y, Math.sin(a) * r], r: [0, -a, 0] }); }     // rivet row
    [-1, 1].forEach(s => b.add(tube([[s * .314, .386, 0], [s * .372, .398, 0], [s * .384, .345, 0], [s * .332, .318, 0]], .0085, 12, 10), cu));
    [0, 1, 2].forEach(i => { const a = i / 3 * TAU + .5; b.add(lathe(fillet([[0, 0], [.017, 0, .004], [.014, .02, .006], [.026, .046, .01], [0, .048]]), 12), 'brass', { p: [Math.cos(a) * .2, 0, Math.sin(a) * .2] }); });
    if (o.water !== false) b.add(lathe([[.268, .2], [0, .2]], 48), { color: 0x7fa6b0, rough: .03, metal: .1, opacity: .6, noShadow: true });
    return b.build('copper tub');
  };

  /* ------------------------------------------------------------------ bath brush and sponge */
  W.bathBrush = o => {
    o = o || {}; const b = B(), wood = o.wood || 'oak', tg = tuftGeo();
    b.add(lathe(fillet([[0, 0], [.009, 0, .003], [.0125, .06], [.0095, .22], [.0095, .34], [.013, .4, .02], [.014, .42], [0, .428]]), 16), wood, { r: [0, 0, -Math.PI / 2], p: [-.0, .0165, 0] });
    b.add(rbox(.11, .026, .05, .011, 3), wood, { p: [.485, .018, 0] });                                                 // head
    for (let ix = 0; ix < 9; ix++) for (let iz = 0; iz < 4; iz++) b.add(tg, 'bristle', { p: [.485 + (ix - 4) * .0115, .031, (iz - 1.5) * .0112], r: [rr(-.1, .1), 0, rr(-.1, .1)], s: [1.1, 1.5, 1.1] });
    b.add(ring(.01, .0013, .0013, 24), 'leather', { r: [Math.PI / 2, 0, 0], p: [-.012, .0165, 0], s: [1, 1, 1] }, {});
    b.add(tube([[-.012, .0165, .0], [-.03, .008, .02], [-.05, .004, .03]], .0016, 8, 4), 'leather');
    return b.build('bath brush');
  };
  W.sponge = o => {
    o = o || {}; const g = ellipsoid(.058, .033, .047, 32, 20), p = g.attributes.position;
    for (let i = 0; i < p.count; i++) { const x = p.getX(i), y = p.getY(i), z = p.getZ(i), n = Math.sin(x * 210 + y * 90) * Math.sin(z * 190 - x * 70) * .5 + Math.sin(y * 260 + z * 120) * .25, k = 1 + n * .055; p.setXYZ(i, x * k, y * k + (y < 0 ? 0 : 0), z * k); }
    g.computeVertexNormals(); const b = B(); b.add(g, spongeMat(), { p: [0, .031, 0], r: [0, .3, 0] });
    return b.build('sponge');
  };

  /* ------------------------------------------------------------------ stave bucket with iron hoops and a bail */
  W.bucket = o => {
    o = o || {}; const b = B(), h = .27, r0 = .135, r1 = .175, n = 20, alpha = Math.atan2(r1 - r0, h), wood = o.wood || 'oak';
    for (let i = 0; i < n; i++) { const a = i / n * TAU, rm = (r0 + r1) / 2, wst = TAU * rm / n * 1.04;
      b.add(rbox(wst, h / Math.cos(alpha), .014, .0025, 2), wood, { p: [Math.sin(a) * rm, h / 2, Math.cos(a) * rm], r: [alpha, a, 0], tint: i % 2 ? 0xe8e0d6 : 0xffffff }); }
    b.add(topDisc(r0 - .004, .03), wood);
    b.add(lathe([[r0 - .004, .0], [r0 - .004, .03]], 24), wood);
    [.05, .13, .225].forEach(y => { const rad = r0 + (r1 - r0) * (y / h) + .0095; b.add(ring(rad, .0085, .0023, 72), 'iron', { p: [0, y, 0] }); });
    [-1, 1].forEach(s => { b.add(ellipsoid(.012, .008, .008, 10, 8), 'iron', { p: [s * (r1 + .008), h - .02, 0] }); });
    b.add(tube([[-r1 - .008, h - .02, 0], [-.13, h + .075, 0], [0, h + .115, 0], [.13, h + .075, 0], [r1 + .008, h - .02, 0]], .0034, 14, 8), 'iron');
    if (o.water !== false) b.add(lathe([[r0 + (r1 - r0) * .75 - .004, h * .75], [0, h * .75]], 32), { color: 0x6f95a0, rough: .04, metal: .1, opacity: .6, noShadow: true });
    return b.build('bucket');
  };

  /* ------------------------------------------------------------------ tooth powder jar, label, and a bone brush */
  W.toothPowder = o => {
    o = o || {}; const b = B();
    b.add(lathe(fillet([[0, .004], [.03, 0, .004], [.039, .01, .005], [.043, .05, .02], [.037, .074, .015], [.033, .083, .006], [.031, .0835], [.031, .079], [.036, .05, .02], [0, .05]]), 36), 'glaze');
    b.add(lathe(fillet([[.0436, .032], [.0442, .034], [.0442, .0575], [.0436, .0595]]), 36), labelMat(), { r: [0, -Math.PI / 2 + 0, 0] });
    b.add(ring(.042, .0012, .0012, 48), 'glazeBlue', { p: [0, .066, 0] }); b.add(ring(.04, .0012, .0012, 48), 'glazeBlue', { p: [0, .022, 0] });
    b.add(lathe(fillet([[.0315, .08], [.0395, .0825, .003], [.04, .088], [.034, .095, .01], [.016, .104, .01], [.012, .112, .006], [.01, .118], [0, .12]]), 32), 'glaze', { p: [0, 0, 0], r: [0, 0, 0] }, {});
    b.add(lathe(fillet([[0, 0], [.0085, 0], [.0085, .004], [.004, .008], [0, .008]]), 14), 'glaze', { p: [0, .118, 0] });
    /* bone brush beside the jar */
    const tg = tuftGeo();
    b.add(rbox(.17, .008, .014, .0035, 2), 'bone', { p: [.14, .004, .02], r: [0, .25, 0] });
    b.push({ p: [.14, .0, .02], r: [0, .25, 0] });
    b.add(rbox(.04, .008, .016, .003, 2), 'bone', { p: [.095, .004, 0] });
    for (let ix = 0; ix < 5; ix++) for (let iz = 0; iz < 2; iz++) b.add(tg, 'bristle', { p: [.082 + ix * .0075, .008, (iz - .5) * .0075], s: [.8, .8, .8] });
    b.pop();
    return b.build('tooth powder');
  };

  /* ------------------------------------------------------------------ hair-ribbon rack: board with pegs and ribbons. Origin at the board centre; projects +z. */
  W.ribbonRack = o => {
    o = o || {}; const b = B(), wood = o.wood || 'walnut', w = .6, h = .15, cols = [0xb8485f, 0x4f7396, 0xd9b45a, 0x6f8f5e, 0xe9dfc9, 0x8a5aa0, 0xc4694a], np = cols.length;
    b.add(rbox(w, h, .02, .007, 3), wood, { p: [0, 0, .01] });
    b.add(rbox(w - .04, .014, .006, .0025, 2), 'veneer', { p: [0, h / 2 - .02, .021] });
    b.add(ellipsoid(.034, .034, .008, 20, 12), 'gilt', { p: [0, h / 2 + .012, .012] }, {});
    const pz = .038;
    cols.forEach((c, i) => {
      const x = (i - (np - 1) / 2) * (w - .1) / (np - 1), y = -h * .1;
      b.add(lathe(fillet([[0, 0], [.0055, 0], [.0055, .028], [.0095, .036, .005], [.0095, .043], [.005, .047, .004], [0, .048]]), 14), wood, { p: [x, y, .02], r: [Math.PI / 2, 0, 0] });
      b.add(lathe(fillet([[0, 0], [.012, 0, .003], [.012, .003], [0, .004]]), 14), 'brass', { p: [x, y, .02], r: [Math.PI / 2, 0, 0] });
      drape(b, satin(c, i), x, y, pz - .002, .022, .0014, .0095, .21 + (i % 3) * .035, .1, (i % 2 ? .006 : -.006), false);
    });
    return b.build('ribbon rack');
  };

  return W;
}
})();
