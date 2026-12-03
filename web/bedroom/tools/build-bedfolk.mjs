// Builds the model files for the two who share the bed, from free VRoid sample models. See ../CREDITS.md.
//   node build-bedfolk.mjs elenwe head <Sendagaya_Shino.vrm> <out dir>       -> elenwe-head.glb.js     (face and hair, recoloured blonde and blue-eyed)
//   node build-bedfolk.mjs elenwe body <HairSample_Female.vrm> <out dir>     -> elenwe-body.glb.js     (body in a white dress, shoes removed)
//   node build-bedfolk.mjs juniper head <AvatarSample_A.vrm> <out dir>     -> juniper-head.glb.js
//   node build-bedfolk.mjs juniper body <AvatarSample_A.vrm> <out dir>     -> juniper-body.glb.js
//   node build-bedfolk.mjs player body <HairSample_Male.vrm> <out dir>     -> player-body.glb.js     (your own body in the Lantern Bath: bare skin only, every piece of clothing removed)
// Heads and bodies are separate files. Each keeps the standard VRoid skeleton, and the page joins a head and a body
// onto one skeleton, bone for bone by name, every time it loads.
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { prune, dedup } from '@gltf-transform/functions';
import sharp from 'sharp';
import fs from 'fs'; import path from 'path';
const [who, mode, src, out] = process.argv.slice(2), HEAD = mode === 'head', ELENWE = who === 'elenwe', VITA = who === 'wynn' && /Vita\.vrm$/.test(src),      // Wynn's head comes from Vita; her body, in its white dress, from HairSample_Female
  HESK = who === 'hesketh', PLAYER = who === 'player';
const DROP = process.env.DROP ? new RegExp(process.env.DROP) : null;      // extra head materials to remove, for trying things out
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(src); const root = doc.getRoot();
const DUMP = process.env.DUMP;
// repaint every pixel the test marks with the skin colour around it: average the clean pixels on a coarse grid, spread that into the gaps, paint it back in
async function paintOver(img, isMarked, y0, y1, flat) {
      const { data, info } = await img.ensureAlpha().raw().toBuffer({ resolveWithObject: true }), w2 = info.width, h2 = info.height, mask = new Uint8Array(w2 * h2);
      for (let y = 0; y < h2; y++) for (let x = 0; x < w2; x++) { const i = (y * w2 + x) * 4; if (isMarked(data, i) && y >= h2 * y0 && y < h2 * y1) mask[y * w2 + x] = 1; }
      const grow = new Uint8Array(mask), R = Math.round(w2 / 170);
      for (let y = 0; y < h2; y++) for (let x = 0; x < w2; x++) if (mask[y * w2 + x]) for (let dy = -R; dy <= R; dy++) for (let dx = -R; dx <= R; dx++) { const yy = y + dy, xx = x + dx; if (yy >= 0 && yy < h2 && xx >= 0 && xx < w2) grow[yy * w2 + xx] = 1; }
      // fill the painted-over spots from the skin around them: average the clean pixels on a coarse grid, spread that into the gaps, then blend it back in
      const B = 8, gw = Math.ceil(w2 / B), gh = Math.ceil(h2 / B), sum = new Float64Array(gw * gh * 3), cnt = new Float64Array(gw * gh);
      for (let y = 0; y < h2; y++) for (let x = 0; x < w2; x++) if (!grow[y * w2 + x]) { const g = (y / B | 0) * gw + (x / B | 0), i = (y * w2 + x) * 4; cnt[g]++; for (let c = 0; c < 3; c++) sum[g * 3 + c] += data[i + c]; }
      const col = new Float64Array(gw * gh * 3), have = new Uint8Array(gw * gh);
      for (let g = 0; g < gw * gh; g++) if (cnt[g] > B * B * 0.5) { have[g] = 1; for (let c = 0; c < 3; c++) col[g * 3 + c] = sum[g * 3 + c] / cnt[g]; }
      for (let it = 0; it < 80; it++) { const nh = new Uint8Array(have), nc = new Float64Array(col);
        for (let gy = 0; gy < gh; gy++) for (let gx = 0; gx < gw; gx++) { const g = gy * gw + gx; if (have[g]) continue; let n = 0; const a3 = [0, 0, 0];
          for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const x2 = gx + dx, y2 = gy + dy; if (x2 < 0 || y2 < 0 || x2 >= gw || y2 >= gh) continue; const g2 = y2 * gw + x2; if (have[g2]) { n++; for (let c = 0; c < 3; c++) a3[c] += col[g2 * 3 + c]; } }
          if (n) { nh[g] = 1; for (let c = 0; c < 3; c++) nc[g * 3 + c] = a3[c] / n; } }
        have.set(nh); col.set(nc); }
      const fill = await sharp(Buffer.from(col.map(v => Math.round(v))), { raw: { width: gw, height: gh, channels: 3 } }).resize(w2, h2, { kernel: 'cubic' }).raw().toBuffer();
      for (let y = 0; y < h2; y++) for (let x = 0; x < w2; x++) if (grow[y * w2 + x]) { const i = (y * w2 + x) * 4, j = (y * w2 + x) * 3; for (let c = 0; c < 3; c++) data[i + c] = fill[j + c]; }
  if (flat) {      // one even skin tone instead (for a texture whose clean parts are too scattered to spread from): the mean of the clean, unshaded pixels
    const m = [0, 0, 0]; let n = 0; for (let y = 0; y < h2; y++) for (let x = 0; x < w2; x++) if (!grow[y * w2 + x]) { const i = (y * w2 + x) * 4; if (data[i + 1] > data[i] * 0.84) { n++; for (let c = 0; c < 3; c++) m[c] += data[i + c]; } }
    for (let y = 0; y < h2; y++) for (let x = 0; x < w2; x++) if (grow[y * w2 + x]) { const i = (y * w2 + x) * 4; for (let c = 0; c < 3; c++) data[i + c] = m[c] / n; }
  }
  return sharp(await sharp(data, { raw: info }).png().toBuffer());
}
const lum = (d, i) => d[i] * .3 + d[i + 1] * .59 + d[i + 2] * .11;

// keep only the parts this file is for
for (const mesh of root.listMeshes()) for (const p of mesh.listPrimitives()) { const n = p.getMaterial().getName();
  const isHead = /FACE|EYE|Face_00_SKIN|HAIR/.test(n);
  if (HEAD ? (!isHead || (ELENWE && /HAIR_02/.test(n)) || (VITA && /EyeExtra|HAIR_03/.test(n)) || (DROP && DROP.test(n))) : (isHead || /Shoes|Accessory/.test(n) || (PLAYER && /CLOTH/.test(n)))) p.dispose(); }
for (const mesh of root.listMeshes()) if (!mesh.listPrimitives().length) { for (const n of mesh.listParents()) if (n.propertyType === 'Node') n.dispose(); mesh.dispose(); }

// Wynn's outfit: the sample's sci-fi bodysuit is replaced by a cute puff-sleeve peasant blouse (cropped, midriff bare) and cargo shorts, everyday clothes for an adult.
// Both are built here as loose garments, not copies of her skin: at each height the cloth takes the convex outline of her body there (so it bridges hollows instead
// of following them), plus some ease, and hangs straight down from her widest points. Every garment vertex is then skinned like the nearest point of her body.
if (who === 'wynn' && !HEAD) {
  const skin = root.listSkins()[0], joints = skin.listJoints(), J = n => joints.findIndex(j => j.getName() === 'J_Bip_' + n), P = n => joints[J(n)].getWorldTranslation();
  for (const mesh of root.listMeshes()) for (const p of mesh.listPrimitives()) if (/CLOTH|Tops/.test(p.getMaterial().getName())) p.dispose();
  const body = root.listMeshes().flatMap(m => m.listPrimitives()).find(p => /Body_00(_SKIN)?$/.test(p.getMaterial().getName())), mesh = body.listParents().find(x => x.propertyType === 'Mesh');
  const pos = body.getAttribute('POSITION'), ji = body.getAttribute('JOINTS_0'), jw = body.getAttribute('WEIGHTS_0'), idx = body.getIndices().getArray();
  const hipY = P('C_Hips')[1], chestY = P('C_Chest')[1], neckY = P('C_Neck')[1], shX = Math.abs(P('L_UpperArm')[0]), shY = P('L_UpperArm')[1], legY = P('L_UpperLeg')[1];
  const buf = root.listBuffers()[0], A = (type, arr) => doc.createAccessor().setType(type).setArray(arr).setBuffer(buf);
  const bodyP = [], bodyDom = [];
  for (let v = 0; v < pos.getCount(); v++) { bodyP.push(pos.getElement(v, [])); const a = ji.getElement(v, []), w = jw.getElement(v, []); let b = 0; for (let k = 1; k < 4; k++) if (w[k] > w[b]) b = k; bodyDom.push(joints[a[b]].getName()); }
  const sideOf = { L: Math.sign(P('L_UpperLeg')[0]) || 1, R: Math.sign(P('R_UpperLeg')[0]) || -1 };

  // ---- tools
  // The convex outline of a set of points around a centre, as a distance for each of NA directions (direction k points along x = sin, z = -cos: 0 is her front).
  const outline = (pts, NA) => { if (pts.length < 3) return null; pts.sort((a, b) => a[0] - b[0] || a[1] - b[1]);
    const cr = (o, a, b) => (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0]), lo = [], up = [];
    for (const p of pts) { while (lo.length >= 2 && cr(lo[lo.length - 2], lo[lo.length - 1], p) <= 0) lo.pop(); lo.push(p); }
    for (let i = pts.length - 1; i >= 0; i--) { const p = pts[i]; while (up.length >= 2 && cr(up[up.length - 2], up[up.length - 1], p) <= 0) up.pop(); up.push(p); }
    const h = lo.slice(0, -1).concat(up.slice(0, -1)), out = new Float32Array(NA); if (h.length < 3) return null;
    for (let k = 0; k < NA; k++) { const th = k / NA * 2 * Math.PI, d = [Math.sin(th), Math.cos(th)];
      for (let i = 0; i < h.length; i++) { const a = h[i], b = h[(i + 1) % h.length], e = [b[0] - a[0], b[1] - a[1]], den = d[0] * e[1] - d[1] * e[0]; if (Math.abs(den) < 1e-9) continue;
        const t = (a[0] * e[1] - a[1] * e[0]) / den, s = (a[0] * d[1] - a[1] * d[0]) / den; if (t > 0 && s >= -1e-6 && s <= 1 + 1e-6) out[k] = Math.max(out[k], t); } }
    return out; };
  // Outlines of the kept body vertices for a stack of heights (rows 1 cm apart, yLo up to yHi), around a centre that may move with height; smoothed up and down.
  const NA = 72, DY = 0.01;
  const table = (keep, centre, yLo, yHi) => { const NY = Math.round((yHi - yLo) / DY) + 1, rows = Array.from({ length: NY }, () => []);
    for (let v = 0; v < bodyP.length; v++) { if (!keep(v)) continue; const q = bodyP[v], f = (q[1] - yLo) / DY; for (let iy = Math.max(0, Math.ceil(f - 1.5)); iy <= Math.min(NY - 1, Math.floor(f + 1.5)); iy++) { const c = centre(yLo + iy * DY); rows[iy].push([q[0] - c[0], -(q[2] - c[1])]); } }
    let R = rows.map(r => outline(r, NA)); for (let k = 0; k < NY; k++) for (let iy = 0; iy < NY; iy++) if (!R[iy]) R[iy] = R[iy + 1] || R[iy - 1] || null;
    R = R.map(r => r || new Float32Array(NA).fill(0.05));
    for (let k = 0; k < 2; k++) R = R.map((r, iy) => r.map((x, ia) => (x * 2 + R[Math.max(0, iy - 1)][ia] + R[Math.min(NY - 1, iy + 1)][ia]) / 4));
    const t = { R, NY, yLo, row: y => Math.max(0, Math.min(NY - 1, Math.round((y - yLo) / DY))) };
    // cloth hangs: going down from row `from`, it comes back in toward the body by at most `slope` (0 = straight down) in the directions that `where` allows
    t.hang = (from, slope, where = () => true) => { for (let iy = Math.min(NY - 2, from - 1); iy >= 0; iy--) for (let ia = 0; ia < NA; ia++) if (where(ia / NA * 2 * Math.PI)) R[iy][ia] = Math.max(R[iy][ia], R[iy + 1][ia] - slope * DY); };
    t.rad = (th, y) => { const fy = Math.max(0, Math.min(NY - 1.001, (y - yLo) / DY)), fa = ((th / (2 * Math.PI) * NA) % NA + NA) % NA, iy = fy | 0, ia = fa | 0, ty = fy - iy, ta = fa - ia, g = (a, b) => R[a][b % NA];
      return (g(iy, ia) * (1 - ta) + g(iy, ia + 1) * ta) * (1 - ty) + (g(iy + 1, ia) * (1 - ta) + g(iy + 1, ia + 1) * ta) * ty; };
    return t; };
  const garment = (name, rgb) => ({ vp: [], tag: [], tri: [], mat: doc.createMaterial(name).setBaseColorFactor(rgb).setDoubleSided(true) });
  // add a triangle to list `tris` of garment g, wound so that it faces the way out(p) points
  const face = (g, tris, t, out) => { const [A0, B0, C0] = t.map(k => [g.vp[k * 3], g.vp[k * 3 + 1], g.vp[k * 3 + 2]]), u = B0.map((x, k) => x - A0[k]), w = C0.map((x, k) => x - A0[k]);
    const n = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]], o = out(A0); if (n[0] * o[0] + n[1] * o[1] + n[2] * o[2] < 0) t.reverse(); tris.push(...t); };
  // a grid of rings x segments, closed around, added to garment g; rows listed in trimRows go to the trim garment tr. tag 'L' or 'R' ties the piece to that side of her body.
  const loft = (g, tr, rings, segs, point, out, trimRows, tag = '') => { const b = g.vp.length / 3; for (let r = 0; r < rings; r++) for (let i = 0; i < segs; i++) { g.vp.push(...point(r, i)); g.tag.push(tag); }
    for (let r = 0; r < rings - 1; r++) for (let i = 0; i < segs; i++) { const a = b + r * segs + i, c = b + r * segs + (i + 1) % segs, d = a + segs, e = c + segs;
      for (const t of [[a, c, d], [c, e, d]]) face(g, (trimRows.includes(r) ? tr : g).tri, t, out); } return b; };
  const block = (g, tris, c, h, tag) => { const b = g.vp.length / 3; for (const dx of [-1, 1]) for (const dy of [-1, 1]) for (const dz of [-1, 1]) { g.vp.push(c[0] + dx * h[0], c[1] + dy * h[1], c[2] + dz * h[2]); g.tag.push(tag); }
    for (const f of [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]) for (const t of [[f[0], f[1], f[2]], [f[0], f[2], f[3]]]) face(g, tris, t.map(k => b + k), q => q.map((x, k) => x - c[k])); };
  // skin every garment vertex like the nearest point of her body (on its own side, for a tagged piece), give it smooth normals, and add it to her mesh
  const finish = (g, tr) => { const vp = g.vp, n = vp.length / 3, vj = new Uint16Array(n * 4), vw = new Float32Array(n * 4), vn = new Float32Array(n * 3);
    for (let k = 0; k < n; k++) { let best = 0, bd = 1e9; const sx = g.tag[k] ? sideOf[g.tag[k]] : 0;
      for (let v = 0; v < bodyP.length; v++) { const q = bodyP[v]; if ((sx && q[0] * sx < -0.002) || /Head|Neck|Hand|Thumb|Index|Middle|Ring|Little|Foot|Toe/.test(bodyDom[v])) continue; const dd = (q[0] - vp[k * 3]) ** 2 + (q[1] - vp[k * 3 + 1]) ** 2 + (q[2] - vp[k * 3 + 2]) ** 2; if (dd < bd) { bd = dd; best = v; } }
      vj.set(ji.getElement(best, []), k * 4); vw.set(jw.getElement(best, []), k * 4); }
    for (const x of [g, tr]) for (let t = 0; t < x.tri.length; t += 3) { const [a, b2, c] = [x.tri[t], x.tri[t + 1], x.tri[t + 2]], U = [0, 1, 2].map(k => vp[b2 * 3 + k] - vp[a * 3 + k]), W = [0, 1, 2].map(k => vp[c * 3 + k] - vp[a * 3 + k]);
      const N = [U[1] * W[2] - U[2] * W[1], U[2] * W[0] - U[0] * W[2], U[0] * W[1] - U[1] * W[0]]; for (const k of [a, b2, c]) for (let m = 0; m < 3; m++) vn[k * 3 + m] += N[m]; }
    for (let k = 0; k < n; k++) { const l = Math.hypot(vn[k * 3], vn[k * 3 + 1], vn[k * 3 + 2]) || 1; for (let m = 0; m < 3; m++) vn[k * 3 + m] /= l; }
    const aP = A('VEC3', new Float32Array(vp)), aN = A('VEC3', vn), aJ = A('VEC4', vj), aW = A('VEC4', vw);
    for (const x of [g, tr]) mesh.addPrimitive(doc.createPrimitive().setMaterial(x.mat).setIndices(A('SCALAR', new Uint32Array(x.tri))).setAttribute('POSITION', aP).setAttribute('NORMAL', aN).setAttribute('JOINTS_0', aJ).setAttribute('WEIGHTS_0', aW)); };

  // ---- the blouse
  const torso = v => !/Hand|Thumb|Index|Middle|Ring|Little|LowerArm|Head|Neck|Leg|Foot|Toe/.test(bodyDom[v]) && Math.abs(bodyP[v][0]) < shX + 0.02;
  const shTop = shY + 0.005; let zLo = 9, zHi = -9;
  for (let v = 0; v < bodyP.length; v++) { const q = bodyP[v]; if (torso(v) && Math.abs(q[1] - chestY) < 0.03) { zLo = Math.min(zLo, q[2]); zHi = Math.max(zHi, q[2]); } }
  const zc = (zLo + zHi) / 2, tb = table(torso, () => [0, zc], hipY + 0.05, shTop + 0.03);
  // her bust line (where the front reaches furthest) and her natural waist (the narrowest row under it): the blouse hangs from the first and is cropped at the second
  let iyB = tb.row(chestY + 0.03), iyW; for (let iy = iyB; iy <= tb.row(neckY - 0.08); iy++) if (tb.R[iy][5] > tb.R[iyB][5]) iyB = iy;
  iyW = iyB - 3; for (let iy = tb.row(hipY + 0.1); iy <= iyB - 3; iy++) if (tb.R[iy][18] < tb.R[iyW][18]) iyW = iy;
  const bustY = tb.yLo + iyB * DY, hem = tb.yLo + iyW * DY - 0.005;
  tb.hang(iyB, 0.12, th => Math.abs(Math.sin(th)) < 0.85);        // from the bust down, front and back; under the arms it stays on the ribs
  // the neckline dips to a soft scoop at the front, less at the back, and rises to the points of the shoulders, where the sleeves take over
  const scoop = Math.max(bustY + 0.04, neckY - 0.115), backTop = neckY - 0.06;
  const neckline = th => { const side = Math.abs(Math.sin(th)), front = Math.cos(th) > 0, lo = front ? scoop : backTop; return lo + (shTop - lo) * Math.pow(side, front ? 2.2 : 2); };
  const top = garment('Top_CLOTH', [0.3, 0.72, 0.78, 1]), trim = garment('Trim_CLOTH', [0.16, 0.45, 0.5, 1]), ROWS = 16, SEG = 64;
  loft(top, trim, ROWS, SEG, (r, i) => { const th = i / SEG * 2 * Math.PI, t = r / (ROWS - 1), y = hem + t * (neckline(th) - hem), rad = tb.rad(th, y) + 0.004 - 0.011 * Math.max(0, 1 - (ROWS - 1 - r) / 3) + (r === 0 ? 0.004 : 0); return [Math.sin(th) * rad, y, zc - Math.cos(th) * rad]; },
    q => [q[0], 0, q[2] - zc], [0, ROWS - 2]);      // loose in the body, lying on her skin at the neckline (no gap to look down)
  // the hem is turned under and meets her waist, so there is nothing to see up under the blouse
  loft(top, trim, 2, SEG, (r, i) => { const th = i / SEG * 2 * Math.PI, rad = r ? tb.rad(th, hem + 0.012) + 0.002 : tb.rad(th, hem) + 0.018; return [Math.sin(th) * rad, hem + r * 0.012, zc - Math.cos(th) * rad]; }, () => [0, -1, 0], [0]);
  // puff sleeves: a balloon around each upper arm that closes into a dome over the shoulder, is gathered above the elbow and ends in a small cuff
  const prof = [[0, 0.058], [0.5, 0.052], [1, 0.05]];
  const profR = s => { let k = 0; while (k < prof.length - 2 && s > prof[k + 1][0]) k++; const [s0, r0] = prof[k], [s1, r1] = prof[k + 1], u = Math.max(0, Math.min(1, (s - s0) / (s1 - s0))), e = u * u * (3 - 2 * u); return r0 + (r1 - r0) * e; };
  const sleeveEnd = {};
  for (const sd of ['L', 'R']) { const S = P(sd + '_UpperArm'), E2 = P(sd + '_LowerArm'), d = E2.map((x, k) => x - S[k]), len = Math.hypot(...d), u = d.map(x => x / len), a0 = -0.035, a1 = Math.min(0.15, len * 0.66);
    const w = [0, 0, 1], v2 = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]], RG = 18, SG = 24; sleeveEnd[sd] = a1;
    loft(top, trim, RG, SG, (r, i) => { const s = r / (RG - 1), a = a0 + s * (a1 - a0), ph = i / SG * 2 * Math.PI, rr = profR(s), c = S.map((x, k) => x + u[k] * a); return c.map((x, k) => x + (v2[k] * Math.cos(ph) + w[k] * Math.sin(ph)) * rr); },
      q => { const t = (q[0] - S[0]) * u[0] + (q[1] - S[1]) * u[1] + (q[2] - S[2]) * u[2]; return q.map((x, k) => x - (S[k] + u[k] * t)); }, [RG - 2], sd); }
  // a trim band round her waist, over the hem, so no skin shows between the top and the shorts
  loft(trim, trim, 2, 64, (r, i) => { const th = i / 64 * 2 * Math.PI, y = hem - 0.012 + r * 0.034, rad = tb.rad(th, y) + 0.012; return [Math.sin(th) * rad, y, zc - Math.cos(th) * rad]; }, q => [q[0], 0, q[2] - zc], [0]);
  finish(top, trim);
  // translucent pearls studded over the top (the solid cloth stays underneath); each one sits on the surface and skins to the nearest part of her body
  { const tv = top.vp, nv = tv.length / 3; let seed = 9; const rnd = () => (seed = seed * 16807 % 2147483647) / 2147483647;
    const order = [...Array(nv).keys()].sort(() => rnd() - 0.5), picked = [];
    const nearest = q => { let best = 0, bd = 1e9; for (let v = 0; v < bodyP.length; v++) { const p = bodyP[v]; if (/Head|Neck|Hand|Thumb|Index|Middle|Ring|Little|Foot|Toe/.test(bodyDom[v])) continue; const dd = (p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 + (p[2] - q[2]) ** 2; if (dd < bd) { bd = dd; best = v; } } return best; };
    for (const k of order) { const q = [tv[k * 3], tv[k * 3 + 1], tv[k * 3 + 2]], r = 0.013 + 0.014 * rnd() * rnd(); if (picked.every(([p, pr]) => Math.hypot(p[0] - q[0], p[1] - q[1], p[2] - q[2]) > (r + pr) * 0.92)) picked.push([q, r, nearest(q)]); }
    const tints = [['BubblePearl_CLOTH', [1, 0.97, 0.98]], ['BubbleCream_CLOTH', [1, 0.94, 0.86]], ['BubbleLilac_CLOTH', [0.95, 0.9, 1]]];
    const groups = tints.map(() => []), vp = [], vn = [], vj = [], vw = [], LA = 5, LO = 8;
    picked.forEach(([q, r, v], k) => { const nn = [q[0], 0, q[2] - zc], l = Math.hypot(...nn) || 1, c = q.map((x, m) => x + nn[m] / l * r * 0.45), b = vp.length / 3, J0 = ji.getElement(v, []), W0 = jw.getElement(v, []);
      for (let i = 0; i <= LA; i++) for (let o = 0; o < LO; o++) { const a = i / LA * Math.PI, t = o / LO * 2 * Math.PI, d = [Math.sin(a) * Math.cos(t), Math.cos(a), Math.sin(a) * Math.sin(t)]; vp.push(c[0] + d[0] * r, c[1] + d[1] * r, c[2] + d[2] * r); vn.push(...d); vj.push(...J0); vw.push(...W0); }
      for (let i = 0; i < LA; i++) for (let o = 0; o < LO; o++) { const p0 = b + i * LO + o, p1 = b + i * LO + (o + 1) % LO; groups[k % 3].push(p0, p0 + LO, p1, p1, p0 + LO, p1 + LO); } });
    const aP = A('VEC3', new Float32Array(vp)), aN = A('VEC3', new Float32Array(vn)), aJ = A('VEC4', new Uint16Array(vj)), aW = A('VEC4', new Float32Array(vw));
    tints.forEach(([name, rgb], g) => mesh.addPrimitive(doc.createPrimitive().setMaterial(doc.createMaterial(name).setBaseColorFactor([...rgb, 0.55]).setAlphaMode('BLEND')).setIndices(A('SCALAR', new Uint32Array(groups[g]))).setAttribute('POSITION', aP).setAttribute('NORMAL', aN).setAttribute('JOINTS_0', aJ).setAttribute('WEIGHTS_0', aW)));
    console.log('pearls on the top:', picked.length); }

  // ---- the cargo shorts: a seat from the waistband to a seam just under the crotch, closed underneath, and two straight, roomy legs to above the knee
  const waist = hem + 0.06, shortsEnd = legY - 0.27, low = v => /Hips|UpperLeg|Spine/.test(bodyDom[v]) && bodyP[v][1] < waist + 0.05; let crotch = legY, zA = 9, zB = -9;
  for (let v = 0; v < bodyP.length; v++) { const q = bodyP[v]; if (!low(v)) continue; if (Math.abs(q[0]) < 0.012 && /Hips/.test(bodyDom[v])) crotch = Math.min(crotch, q[1]); if (Math.abs(q[1] - hipY) < 0.03) { zA = Math.min(zA, q[2]); zB = Math.max(zB, q[2]); } }
  const zs = (zA + zB) / 2, capY = crotch - 0.02, ts = table(low, () => [0, zs], capY - 0.02, waist + 0.02);
  { let w = ts.row(waist); for (let iy = 0; iy < ts.NY; iy++) if (ts.R[iy][18] > ts.R[w][18]) w = iy; ts.hang(w, 0.1); }      // from her hips the seat drops nearly straight
  const shorts = garment('Shorts_CLOTH', [0.27, 0.29, 0.34, 1]), strim = garment('ShortsTrim_CLOTH', [0.16, 0.17, 0.2, 1]), SR = 10, SS = 56;
  const b0 = loft(shorts, strim, SR, SS, (r, i) => { const th = i / SS * 2 * Math.PI, y = waist + (capY - waist) * r / (SR - 1), rad = ts.rad(th, y + ([0.025, 0.012][r] ?? 0)) + ([-0.003, 0.005][r] ?? 0.004); return [Math.sin(th) * rad, y, zs - Math.cos(th) * rad]; }, q => [q[0], 0, q[2] - zs], [0]);      // snug at the waistband, easier below
  { const cc = shorts.vp.length / 3; shorts.vp.push(0, capY, zs); shorts.tag.push('');      // closed underneath (its own vertices, so the seat's shading is not pulled downward)
    for (let i = 0; i < SS; i++) { const k = (b0 + (SR - 1) * SS + i) * 3; shorts.vp.push(shorts.vp[k], capY, shorts.vp[k + 2]); shorts.tag.push(''); }
    for (let i = 0; i < SS; i++) face(shorts, shorts.tri, [cc, cc + 1 + i, cc + 1 + (i + 1) % SS], () => [0, -1, 0]); }
  for (const sd of ['L', 'R']) { const K = P(sd + '_UpperLeg'), N2 = P(sd + '_LowerLeg'), ax = y => { const t = (K[1] - y) / (K[1] - N2[1]); return [K[0] + (N2[0] - K[0]) * t, K[2] + (N2[2] - K[2]) * t]; }, own = new RegExp('_' + sd + '_(Upper|Lower)Leg');
    const tl = table(v => own.test(bodyDom[v]), ax, shortsEnd - 0.02, capY + 0.06); tl.hang(tl.row(capY), 0);       // straight down from the seam
    // Each leg hangs straight from the bottom edge of the seat on its outer side, front and back (so the shorts fall in one line from the hips), follows the
    // thigh loosely on the inside, and stops just short of the centre line, which leaves a seam between the two legs.
    const LR = 10, LS = 36, yTop = capY, sg = sideOf[sd], edge = Array.from({ length: SS }, (_, i) => { const th = i / SS * 2 * Math.PI, rad = ts.rad(th, capY) + 0.009; return [Math.sin(th) * rad, zs - Math.cos(th) * rad]; });
    const toEdge = (c, d) => { let best = 0; for (let i = 0; i < SS; i++) { const a = [edge[i][0] - c[0], edge[i][1] - c[1]], b = edge[(i + 1) % SS], e = [b[0] - edge[i][0], b[1] - edge[i][1]], den = d[0] * e[1] - d[1] * e[0]; if (Math.abs(den) < 1e-9) continue;
      const t = (a[0] * e[1] - a[1] * e[0]) / den, u = (a[0] * d[1] - a[1] * d[0]) / den; if (t > 0 && u >= -1e-6 && u <= 1 + 1e-6) best = Math.max(best, t); } return best; };
    loft(shorts, strim, LR, LS, (r, i) => { const t = r / (LR - 1), y = yTop + (shortsEnd - yTop) * t, c = ax(y), ph = i / LS * 2 * Math.PI, d = [Math.sin(ph), -Math.cos(ph)], k = Math.max(0, Math.min(1, (d[0] * sg + 0.55) / 0.55));
      let rad = tl.rad(ph, y) + 0.006; rad += Math.max(0, toEdge(c, d) - rad) * k * k * (3 - 2 * k);
      const x = c[0] + d[0] * rad; return [sg * Math.max(0.035, x * sg), y, c[1] + d[1] * rad]; },
      q => { const c = ax(q[1]); return [q[0] - c[0], 0, q[2] - c[1]]; }, [LR - 2], sd);
    // a patch pocket with a flap on the outside of each thigh
    const py = capY - (capY - shortsEnd) * 0.52, c = ax(py), px = c[0] + sg * (Math.max(tl.rad(sg > 0 ? Math.PI / 2 : Math.PI * 1.5, py) + 0.012, toEdge(c, [sg, 0])) + 0.01);
    }
  finish(shorts, strim);

  // skin that is well inside the clothes is removed, so it can never poke through them
  const hidden = v => { const q = bodyP[v], d = bodyDom[v];
    if (/UpperArm/.test(d)) return Math.abs(q[0]) > shX + 0.01 && Math.abs(q[0]) < shX + sleeveEnd.L - 0.03;
    if (low(v) && q[1] < waist - 0.01 && q[1] > shortsEnd + 0.03) return true;
    return torso(v) && q[1] > hem + 0.035 && q[1] < neckline(Math.atan2(q[0], -(q[2] - zc))) - 0.035; };
  const keepI = []; for (let t = 0; t < idx.length; t += 3) if (!(hidden(idx[t]) && hidden(idx[t + 1]) && hidden(idx[t + 2]))) keepI.push(idx[t], idx[t + 1], idx[t + 2]);
  body.setIndices(A('SCALAR', new Uint32Array(keepI)));
}

// keep only the expressions the page uses
const KEEP = ['Fcl_ALL_Joy', 'Fcl_ALL_Fun', 'Fcl_ALL_Sorrow', 'Fcl_EYE_Close', 'Fcl_EYE_Joy', 'Fcl_MTH_Joy', 'Fcl_MTH_Fun', 'Fcl_BRW_Joy', 'Fcl_BRW_Sorrow', 'Fcl_MTH_Small',
  'Fcl_MTH_A', 'Fcl_MTH_I', 'Fcl_MTH_U', 'Fcl_MTH_E', 'Fcl_MTH_O', 'Fcl_MTH_Up', 'Fcl_MTH_Angry', 'Fcl_MTH_Surprised',      // speaking, a kiss, a pout
  'Fcl_EYE_Close_L', 'Fcl_EYE_Close_R', 'Fcl_EYE_Surprised', 'Fcl_BRW_Surprised', 'Fcl_BRW_Fun', 'Fcl_BRW_Angry'];      // a wink, a start, a tease
for (const mesh of root.listMeshes()) { const p0 = mesh.listPrimitives()[0], names = ((p0 && p0.getExtras()) || {}).targetNames; if (!names) continue;
  const idx = KEEP.map(k => names.findIndex(n => n.endsWith(k))).filter(i => i >= 0), short = idx.map(i => names[i].replace(/^.*_Fcl_/, 'Fcl_'));
  for (const p of mesh.listPrimitives()) { const ts = p.listTargets(); ts.forEach(t => p.removeTarget(t));
    idx.forEach((i, k) => { const t = ts[i]; t.setName(short[k]); for (const sem of t.listSemantics()) if (sem !== 'POSITION') t.setAttribute(sem, null); p.addTarget(t); });
    p.setExtras({ targetNames: short }); }
  mesh.setExtras({ targetNames: short }); mesh.setWeights(idx.map(() => 0)); }

// plain lit materials (the originals are unlit toon materials)
for (const m of root.listMaterials()) { const n = m.getName(); m.setNormalTexture(null).setEmissiveTexture(null).setOcclusionTexture(null);
  for (const e of m.listExtensions()) m.setExtension(e.extensionName, null);
  m.setMetallicFactor(0).setRoughnessFactor(.75).setEmissiveFactor([0, 0, 0]);
  if ((ELENWE || HESK) && /HAIR/.test(n)) m.setBaseColorFactor([1, 1, 1, 1]);
  if (ELENWE && /Brow/.test(n)) m.setBaseColorFactor([.36, .24, .1, 1]);
  if (HESK && /Brow/.test(n)) m.setBaseColorFactor([.62, .62, .66, 1]);
  if (/Eyeline|Eyelash/.test(n)) m.setBaseColorFactor([.2, .1, .06, 1]); }
await doc.transform(prune(), dedup());
// one draw call per material, not one per lock of hair: primitives that share vertices and a material become one
for (const mesh of root.listMeshes()) { const first = new Map();
  for (const p of mesh.listPrimitives()) { const key = p.getMaterial().getName() + '|' + root.listAccessors().indexOf(p.getAttribute('POSITION')), a = first.get(key);
    if (!a) { first.set(key, p); continue; }
    const x = a.getIndices().getArray(), y = p.getIndices().getArray(), z = new Uint32Array(x.length + y.length); z.set(x); z.set(y, x.length);
    a.setIndices(doc.createAccessor().setType('SCALAR').setArray(z).setBuffer(a.getIndices().getBuffer())); p.dispose(); } }
await doc.transform(prune());

for (const t of root.listTextures()) { const n = t.getName(); let img = sharp(Buffer.from(t.getImage()));
  if (DUMP) fs.writeFileSync(path.join(DUMP, who + '_' + mode + '_' + n + '.src.png'), t.getImage());
  if (ELENWE && /Hair(Back_00|_00_01)$/.test(n)) {       // grey strand texture -> warm blonde, keeping its shading
    const { data, info } = await img.ensureAlpha().raw().toBuffer({ resolveWithObject: true });
    let lo = 255, hi = 0; for (let i = 0; i < data.length; i += 4) if (data[i + 3] > 20) { const l = lum(data, i); lo = Math.min(lo, l); hi = Math.max(hi, l); }
    for (let i = 0; i < data.length; i += 4) { const k = Math.pow((lum(data, i) - lo) / Math.max(1, hi - lo), .8);
      data[i] = 150 + k * 100; data[i + 1] = 112 + k * 118; data[i + 2] = 52 + k * 122; }
    img = sharp(data, { raw: info });
  } else if (ELENWE && /EyeIris/.test(n)) {               // dark navy and orange -> clear blue, keeping the pupil and the rim
    const { data, info } = await img.ensureAlpha().raw().toBuffer({ resolveWithObject: true });
    const ramp = [[14, 22, 48], [38, 84, 160], [96, 168, 232], [200, 236, 255]];
    for (let i = 0; i < data.length; i += 4) { const l = Math.min(.999, Math.pow(lum(data, i) / 255, .62)) * 3, k = l | 0, f = l - k;
      for (let c = 0; c < 3; c++) data[i + c] = ramp[k][c] + (ramp[k + 1][c] - ramp[k][c]) * f; }
    img = sharp(data, { raw: info });
  } else if (PLAYER && /Body_00$/.test(n)) {               // the sample's painted black socks: back to bare feet and toes (the dark briefs stay, under the waist wrap)
    const W = t.getSize()[0], H = t.getSize()[1];
    img = await paintOver(img, (d, i) => { const p = i / 4, x = (p % W) / W, y = Math.floor(p / W) / H;
      return lum(d, i) < 165 && (y > 0.62 || (y > 0.575 && ((x > 0.27 && x < 0.47) || (x > 0.53 && x < 0.73)))); }, 0, 1);
    if (W > 1024) img = img.resize(1024, 1024);
  } else if (VITA && /Body_00$/.test(n)) {                 // the sample's painted-on bodysuit and stockings: back to plain skin, her new clothes are separate meshes
    img = await paintOver(img, (d, i) => d[i + 2] > d[i] - 12 || lum(d, i) < 120, 0, 1, true);
    if (t.getSize()[0] > 1024) img = img.resize(1024, 1024);
  } else if (HESK && /Hair(Back_00|_00_0\d)$/.test(n)) {  // coloured strand texture -> silver-grey, keeping its shading
    const { data, info } = await img.ensureAlpha().raw().toBuffer({ resolveWithObject: true });
    let lo = 255, hi = 0; for (let i = 0; i < data.length; i += 4) if (data[i + 3] > 20) { const l = lum(data, i); lo = Math.min(lo, l); hi = Math.max(hi, l); }
    for (let i = 0; i < data.length; i += 4) { const k = Math.pow((lum(data, i) - lo) / Math.max(1, hi - lo), .85);
      data[i] = 120 + k * 120; data[i + 1] = 124 + k * 118; data[i + 2] = 134 + k * 114; }
    img = sharp(data, { raw: info });
  } else if (HESK && /EyeIris/.test(n)) {                 // warm brown, keeping the pupil and the rim
    const { data, info } = await img.ensureAlpha().raw().toBuffer({ resolveWithObject: true });
    const ramp = [[22, 12, 8], [78, 48, 26], [140, 94, 52], [214, 176, 120]];
    for (let i = 0; i < data.length; i += 4) { const l = Math.min(.999, Math.pow(lum(data, i) / 255, .62)) * 3, k = l | 0, f = l - k;
      for (let c = 0; c < 3; c++) data[i + c] = ramp[k][c] + (ramp[k + 1][c] - ramp[k][c]) * f; }
    img = sharp(data, { raw: info });
  } else if (VITA && /EyeIris/.test(n)) {                 // slit-pupil green and blue eyes -> a pair of round hazel irises with round pupils, drawn at the same spots (two irises side by side)
    const { width: w, height: h } = await img.metadata(), iris = (cx) => `<ellipse cx="${cx}" cy="250" rx="56" ry="127" fill="url(#g)"/><ellipse cx="${cx}" cy="250" rx="56" ry="127" fill="none" stroke="#3a2210" stroke-width="5"/><ellipse cx="${cx}" cy="250" rx="23" ry="52" fill="#120a06"/><ellipse cx="${cx}" cy="330" rx="38" ry="40" fill="#e0b878" opacity=".35"/>`;
    const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 500 500" preserveAspectRatio="none"><defs><radialGradient id="g" cx=".5" cy=".62" r=".7"><stop offset="0" stop-color="#d6a45a"/><stop offset=".55" stop-color="#9a6630"/><stop offset="1" stop-color="#4e2e14"/></radialGradient></defs>${iris(125)}${iris(370)}</svg>`;
    img = sharp(await sharp({ create: { width: w, height: h, channels: 4, background: { r: 0, g: 0, b: 0, alpha: 0 } } }).composite([{ input: Buffer.from(svg) }]).png().toBuffer());
  } else if (/Face_00$/.test(n)) {                        // lips: the sample faces have only a line for a mouth. Both use the standard VRoid face layout, mouth at (512, 774) of 1024.
    const [hue, deep] = ELENWE ? ['#d8717c', '#b4505e'] : ['#cf6a66', '#a94a4c'], k = t.getSize()[0] / 1024;
    const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${1024 * k}" height="${1024 * k}" viewBox="0 0 1024 1024"><defs><filter id="s" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="1.25"/></filter><filter id="t"><feGaussianBlur stdDeviation=".7"/></filter>
      <linearGradient id="lo" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${deep}"/><stop offset=".45" stop-color="${hue}"/><stop offset="1" stop-color="${hue}" stop-opacity=".75"/></linearGradient></defs>
      <g filter="url(#s)"><path d="M465,774 C478,769 495,760.5 504,763 Q512,766.5 520,763 C529,760.5 546,769 559,774 Q512,778 465,774 Z" fill="${deep}" opacity=".78"/>
      <path d="M467,774 Q512,778.5 557,774 C548,787 529,794.5 512,794.5 C495,794.5 476,787 467,774 Z" fill="url(#lo)" opacity=".8"/></g>
      <path d="M466,774 Q512,778 558,774" stroke="#6e2c34" stroke-width="1.5" fill="none" opacity=".75" filter="url(#t)"/>
      <ellipse cx="509" cy="784.5" rx="13" ry="2.4" fill="#fff" opacity=".34" filter="url(#s)"/><ellipse cx="512" cy="765" rx="5" ry="1.2" fill="#fff" opacity=".16" filter="url(#s)"/></svg>`;
    if (VITA) {                                            // the sample's cheek circuit markings: paint over anything blue or green with the skin around it
      img = await paintOver(img, (d, i) => d[i + 2] > d[i] - 6, 0.3, 0.9);
    }
    img = sharp(await img.composite([{ input: Buffer.from(svg) }]).png().toBuffer());
  } else if ((/Body|Tops|Bottoms/.test(n) || (HESK && /Onepiece/.test(n))) && t.getSize()[0] > 1024) img = img.resize(1024, 1024);
  const buf = await img.png({ compressionLevel: 9 }).toBuffer(); t.setImage(buf).setMimeType('image/png');
  if (DUMP) fs.writeFileSync(path.join(DUMP, who + '_' + mode + '_' + n + '.png'), buf);
}
const glb = await io.writeBinary(doc), name = who + '-' + mode;
fs.writeFileSync(path.join(out, name + '.glb'), glb);
fs.writeFileSync(path.join(out, name + '.glb.js'), `// ${who}: ${mode}. Built by tools/build-bedfolk.mjs from a free VRoid sample model. See CREDITS.md.\n(window.BEDFOLK = window.BEDFOLK || {})['${name}'] = "` + Buffer.from(glb).toString('base64') + '";\n');
console.log(name, glb.length, root.listMeshes().map(m => m.getName() + ':' + m.listPrimitives().length).join(' '), '|', root.listTextures().map(t => t.getName() + ' ' + t.getSize()).join(', '));
