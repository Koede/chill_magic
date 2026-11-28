// Builds the model files for the two who share the bed, from free VRoid sample models. See ../CREDITS.md.
//   node build-bedfolk.mjs elenwe head <Sendagaya_Shino.vrm> <out dir>       -> elenwe-head.glb.js     (face and hair, recoloured blonde and blue-eyed)
//   node build-bedfolk.mjs elenwe body <HairSample_Female.vrm> <out dir>     -> elenwe-body.glb.js     (body in a white dress, shoes removed)
//   node build-bedfolk.mjs juniper head <AvatarSample_A.vrm> <out dir>     -> juniper-head.glb.js
//   node build-bedfolk.mjs juniper body <AvatarSample_A.vrm> <out dir>     -> juniper-body.glb.js
// Heads and bodies are separate files. Each keeps the standard VRoid skeleton, and the page joins a head and a body
// onto one skeleton, bone for bone by name, every time it loads.
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { prune, dedup } from '@gltf-transform/functions';
import sharp from 'sharp';
import fs from 'fs'; import path from 'path';
const [who, mode, src, out] = process.argv.slice(2), HEAD = mode === 'head', ELENWE = who === 'elenwe', VITA = who === 'wynn', HESK = who === 'hesketh';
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
  if (HEAD ? (!isHead || (ELENWE && /HAIR_02/.test(n)) || (VITA && /EyeExtra|HAIR_03/.test(n)) || (DROP && DROP.test(n))) : (isHead || /Shoes|Accessory/.test(n))) p.dispose(); }
for (const mesh of root.listMeshes()) if (!mesh.listPrimitives().length) { for (const n of mesh.listParents()) if (n.propertyType === 'Node') n.dispose(); mesh.dispose(); }

// Wynn's outfit: the sample's sci-fi bodysuit is replaced by a cute puff-sleeve peasant blouse (cropped, midriff bare) and cargo shorts, everyday clothes for an adult.
// The blouse is built here as a loose garment around her body and skinned to her skeleton; the shorts are a copy of her own triangles pushed out a little.
if (VITA && !HEAD) {
  const skin = root.listSkins()[0], joints = skin.listJoints(), J = n => joints.findIndex(j => j.getName() === 'J_Bip_' + n), P = n => joints[J(n)].getWorldTranslation();
  for (const mesh of root.listMeshes()) for (const p of mesh.listPrimitives()) if (/CLOTH/.test(p.getMaterial().getName())) p.dispose();
  const body = root.listMeshes().flatMap(m => m.listPrimitives()).find(p => /Body_00_SKIN/.test(p.getMaterial().getName())), mesh = body.listParents().find(x => x.propertyType === 'Mesh');
  const pos = body.getAttribute('POSITION'), nor = body.getAttribute('NORMAL'), ji = body.getAttribute('JOINTS_0'), jw = body.getAttribute('WEIGHTS_0'), idx = body.getIndices().getArray();
  const hipY = P('C_Hips')[1], chestY = P('C_Chest')[1], neckY = P('C_Neck')[1], shX = Math.abs(P('L_UpperArm')[0]), legY = P('L_UpperLeg')[1], legX = Math.abs(P('L_UpperLeg')[0]);
  const topHem = chestY - 0.075, waist = hipY + 0.04, shortsEnd = legY - 0.2;
  const dom = v => { const a = ji.getElement(v, []), w = jw.getElement(v, []); let b = 0; for (let k = 1; k < 4; k++) if (w[k] > w[b]) b = k; return joints[a[b]].getName(); };
  const p3 = [0, 0, 0];
  const isShorts = (v, m = 0) => { pos.getElement(v, p3); const d = dom(v); if (/Foot|Toe|LowerLeg|Hand|Arm|Head|Neck|Chest/.test(d)) return false; return p3[1] < waist - m && p3[1] > shortsEnd + m; };
  const buf = root.listBuffers()[0], A = (type, arr) => doc.createAccessor().setType(type).setArray(arr).setBuffer(buf);
  // The blouse: a loose peasant top built as its own garment (not a copy of her skin), so it hangs from the bust, has a clean scoop neckline and a straight hem.
  // Bodice: for every direction around the torso and every height, how far the body reaches (a table), smoothed, then draped (cloth cannot cut back in under
  // the bust), plus an ease. Columns run from the hem up to the neckline, which dips at the front and back and rises to the shoulders (the model faces -z).
  const garment = (name, rgb) => ({ vp: [], tri: [], mat: doc.createMaterial(name).setBaseColorFactor(rgb).setDoubleSided(true) });
  const bodyP = [], bodyDom = []; for (let v = 0; v < pos.getCount(); v++) { bodyP.push(pos.getElement(v, [])); bodyDom.push(dom(v)); }
  const torso = v => !/Hand|Thumb|Index|Middle|Ring|Little|LowerArm|Head|Neck|Leg|Foot|Toe/.test(bodyDom[v]) && Math.abs(bodyP[v][0]) < shX + 0.02;
  const shY = P('L_UpperArm')[1], shTop = shY + 0.04, hem = topHem - 0.015; let zLo = 9, zHi = -9, bustY = chestY, bustZ = 9;
  for (let v = 0; v < bodyP.length; v++) { const q = bodyP[v]; if (!torso(v)) continue; if (Math.abs(q[1] - chestY) < 0.03) { zLo = Math.min(zLo, q[2]); zHi = Math.max(zHi, q[2]); }
    if (q[1] > chestY - 0.06 && q[1] < neckY - 0.06 && Math.abs(q[0]) > 0.03 && Math.abs(q[0]) < 0.09 && q[2] < bustZ) { bustZ = q[2]; bustY = q[1]; } }
  const zc = (zLo + zHi) / 2, NA = 72, DY = 0.008, y0 = hem - 0.05, NY = Math.ceil((shTop + 0.03 - y0) / DY) + 1;
  let R = Array.from({ length: NY }, () => new Float32Array(NA));
  for (let v = 0; v < bodyP.length; v++) { if (!torso(v)) continue; const q = bodyP[v], iy = Math.round((q[1] - y0) / DY); if (iy < 0 || iy >= NY) continue;
    const dx = q[0], dz = -(q[2] - zc), ia = ((Math.round(Math.atan2(dx, dz) / (2 * Math.PI) * NA) % NA) + NA) % NA; R[iy][ia] = Math.max(R[iy][ia], Math.hypot(dx, dz)); }
  const pass = f => { R = R.map((row, iy) => Float32Array.from(row, (_, ia) => f(iy, ia))); }, at = (iy, ia) => R[Math.max(0, Math.min(NY - 1, iy))][((ia % NA) + NA) % NA];
  for (let k = 0; k < 6; k++) pass((iy, ia) => at(iy, ia) || Math.max(at(iy, ia - 1), at(iy, ia + 1), at(iy - 1, ia), at(iy + 1, ia)));          // fill gaps
  pass((iy, ia) => Math.max(at(iy, ia), at(iy, ia - 1), at(iy, ia + 1), at(iy - 1, ia), at(iy + 1, ia)));                                          // cloth rides the high points
  for (let k = 0; k < 3; k++) pass((iy, ia) => (at(iy, ia) * 2 + at(iy, ia - 1) + at(iy, ia + 1) + at(iy - 1, ia) + at(iy + 1, ia)) / 6);         // smooth
  for (let iy = NY - 2; iy >= 0; iy--) for (let ia = 0; ia < NA; ia++) { const side = Math.abs(Math.sin(ia / NA * 2 * Math.PI)); if (side < 0.8) R[iy][ia] = Math.max(R[iy][ia], R[iy + 1][ia] - 0.3 * DY); }   // drape, front and back
  for (let k = 0; k < 2; k++) pass((iy, ia) => (at(iy, ia) * 2 + at(iy, ia - 1) + at(iy, ia + 1)) / 4);
  const radius = (th, y) => { const fy = Math.max(0, Math.min(NY - 1.001, (y - y0) / DY)), fa = ((th / (2 * Math.PI) * NA) % NA + NA) % NA, iy = fy | 0, ia = fa | 0, ty = fy - iy, ta = fa - ia;
    return (at(iy, ia) * (1 - ta) + at(iy, ia + 1) * ta) * (1 - ty) + (at(iy + 1, ia) * (1 - ta) + at(iy + 1, ia + 1) * ta) * ty; };
  const scoop = Math.max(bustY + 0.065, neckY - 0.115), backTop = neckY - 0.05;
  const neckline = th => { const side = Math.abs(Math.sin(th)), front = Math.cos(th) > 0, lo = front ? scoop : backTop; return lo + (shTop - lo) * Math.pow(side, front ? 2.4 : 2); };
  const top = garment('Top_CLOTH', [0.5, 0.58, 0.9, 1]), trim = garment('Trim_CLOTH', [0.2, 0.26, 0.58, 1]);
  // a grid of rings x segments, closed around, added to garment g; rows listed in trimRows go to the trim colour t. out(p) is a rough outward direction, used to face the triangles outward.
  const face = (g, tris, t, out) => { const [A0, B0, C0] = t.map(k => [g.vp[k * 3], g.vp[k * 3 + 1], g.vp[k * 3 + 2]]), u = B0.map((x, k) => x - A0[k]), w = C0.map((x, k) => x - A0[k]);
    const n = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]], o = out(A0); if (n[0] * o[0] + n[1] * o[1] + n[2] * o[2] < 0) t.reverse(); tris.push(...t); };
  const loft = (g, tr, rings, segs, point, out, trimRows) => { const b = g.vp.length / 3; for (let r = 0; r < rings; r++) for (let i = 0; i < segs; i++) g.vp.push(...point(r, i));
    for (let r = 0; r < rings - 1; r++) for (let i = 0; i < segs; i++) { const a = b + r * segs + i, c = b + r * segs + (i + 1) % segs, d = a + segs, e = c + segs;
      for (const t of [[a, c, d], [c, e, d]]) face(g, (trimRows.includes(r) ? tr : g).tri, t, out); } return b; };
  // skin every garment vertex like the nearest point of her body, so the clothes move with her; smooth normals from the triangles
  const finish = (g, tr) => { const vp = g.vp, n = vp.length / 3, vj = new Uint16Array(n * 4), vw = new Float32Array(n * 4), vn = new Float32Array(n * 3);
    for (let k = 0; k < n; k++) { let best = 0, bd = 1e9; for (let v = 0; v < bodyP.length; v++) { if (/Head|Neck|Hand|Foot|Toe/.test(bodyDom[v])) continue; const q = bodyP[v], dd = (q[0] - vp[k * 3]) ** 2 + (q[1] - vp[k * 3 + 1]) ** 2 + (q[2] - vp[k * 3 + 2]) ** 2; if (dd < bd) { bd = dd; best = v; } }
      vj.set(ji.getElement(best, []), k * 4); vw.set(jw.getElement(best, []), k * 4); }
    for (const x of [g, tr]) for (let t = 0; t < x.tri.length; t += 3) { const [a, b2, c] = [x.tri[t], x.tri[t + 1], x.tri[t + 2]], U = [0, 1, 2].map(k => vp[b2 * 3 + k] - vp[a * 3 + k]), W = [0, 1, 2].map(k => vp[c * 3 + k] - vp[a * 3 + k]);
      const N = [U[1] * W[2] - U[2] * W[1], U[2] * W[0] - U[0] * W[2], U[0] * W[1] - U[1] * W[0]]; for (const k of [a, b2, c]) for (let m = 0; m < 3; m++) vn[k * 3 + m] += N[m]; }
    for (let k = 0; k < n; k++) { const l = Math.hypot(vn[k * 3], vn[k * 3 + 1], vn[k * 3 + 2]) || 1; for (let m = 0; m < 3; m++) vn[k * 3 + m] /= l; }
    const aP = A('VEC3', new Float32Array(vp)), aN = A('VEC3', vn), aJ = A('VEC4', vj), aW = A('VEC4', vw);
    for (const x of [g, tr]) mesh.addPrimitive(doc.createPrimitive().setMaterial(x.mat).setIndices(A('SCALAR', new Uint32Array(x.tri))).setAttribute('POSITION', aP).setAttribute('NORMAL', aN).setAttribute('JOINTS_0', aJ).setAttribute('WEIGHTS_0', aW)); };
  const ROWS = 16, SEG = 64, EASE = 0.016;
  loft(top, trim, ROWS, SEG, (r, i) => { const th = i / SEG * 2 * Math.PI, t = r / (ROWS - 1), y = hem + t * (neckline(th) - hem), rad = radius(th, y) + EASE + (r === 0 ? 0.004 : 0); return [Math.sin(th) * rad, y, zc - Math.cos(th) * rad]; },
    q => [q[0], 0, q[2] - zc], [0, ROWS - 2]);
  // puff sleeves: a balloon around each upper arm, closed into a cap at the shoulder, gathered above the elbow, with a little ruffle cuff
  const prof = [[0, 0.03], [0.08, 0.06], [0.28, 0.088], [0.5, 0.1], [0.72, 0.09], [0.88, 0.056], [0.94, 0.053], [1, 0.06]];
  const profR = s => { let k = 0; while (k < prof.length - 2 && s > prof[k + 1][0]) k++; const [s0, r0] = prof[k], [s1, r1] = prof[k + 1], u = Math.max(0, Math.min(1, (s - s0) / (s1 - s0))), e = u * u * (3 - 2 * u); return r0 + (r1 - r0) * e; };
  for (const sd of ['L', 'R']) { const S = P(sd + '_UpperArm'), E2 = P(sd + '_LowerArm'), d = E2.map((x, k) => x - S[k]), len = Math.hypot(...d), u = d.map(x => x / len), a0 = -0.012, a1 = Math.min(0.15, len * 0.66);
    const w = [0, 0, 1], v2 = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]], RG = 15, SG = 24;
    loft(top, trim, RG, SG, (r, i) => { const s = r / (RG - 1), a = a0 + s * (a1 - a0), ph = i / SG * 2 * Math.PI, rr = profR(s), c = S.map((x, k) => x + u[k] * a); return c.map((x, k) => x + (v2[k] * Math.cos(ph) + w[k] * Math.sin(ph)) * rr); },
      q => { const t = (q[0] - S[0]) * u[0] + (q[1] - S[1]) * u[1] + (q[2] - S[2]) * u[2]; return q.map((x, k) => x - (S[k] + u[k] * t)); }, [RG - 2]); }
  finish(top, trim);
  // skin that is well inside the blouse (used below, to remove it)
  const isTop = (v, m = 0) => { const q = bodyP[v], d = bodyDom[v]; if (/UpperArm/.test(d)) return Math.abs(q[0]) > shX - 0.01 && Math.abs(q[0]) < shX + 0.15 * 0.66 - m;
    if (!torso(v)) return false; return q[1] > hem + m && q[1] < neckline(Math.atan2(q[0], -(q[2] - zc))) - m - 0.01; };
  // cargo shorts, with a patch pocket on the outside of each thigh
  const part = (test, off, matName, rgb, extra, snap) => {
    const keepV = new Map(), vp = [], vn = [], vj = [], vw = [], tri = [];
    const gv = v => { if (keepV.has(v)) return keepV.get(v); const n = vp.length / 3, q = pos.getElement(v, []), nn = nor.getElement(v, []), o = off(v, q); if (snap) snap(q, v);
      vp.push(q[0] + nn[0] * o, q[1] + nn[1] * o, q[2] + nn[2] * o); vn.push(...nn); vj.push(...ji.getElement(v, [])); vw.push(...jw.getElement(v, [])); keepV.set(v, n); return n; };
    for (let t = 0; t < idx.length; t += 3) if (test(idx[t]) && test(idx[t + 1]) && test(idx[t + 2])) tri.push(gv(idx[t]), gv(idx[t + 1]), gv(idx[t + 2]));
    if (extra) extra(vp, vn, vj, vw, tri);
    mesh.addPrimitive(doc.createPrimitive().setMaterial(doc.createMaterial(matName).setBaseColorFactor(rgb).setDoubleSided(true)).setIndices(A('SCALAR', new Uint32Array(tri)))
      .setAttribute('POSITION', A('VEC3', new Float32Array(vp))).setAttribute('NORMAL', A('VEC3', new Float32Array(vn))).setAttribute('JOINTS_0', A('VEC4', new Uint16Array(vj))).setAttribute('WEIGHTS_0', A('VEC4', new Float32Array(vw))));
  };
  const box = (vp, vn, vj, vw, tri, cx, cy, cz, sx, sy, sz, joint) => { const b = vp.length / 3;
    for (const dx of [-1, 1]) for (const dy of [-1, 1]) for (const dz of [-1, 1]) { vp.push(cx + dx * sx, cy + dy * sy, cz + dz * sz); const l = Math.hypot(dx, dy, dz); vn.push(dx / l, dy / l, dz / l); vj.push(joint, 0, 0, 0); vw.push(1, 0, 0, 0); }
    for (const f of [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]) tri.push(b + f[0], b + f[1], b + f[2], b + f[0], b + f[2], b + f[3]); };
  part(isShorts, () => 0.016, 'Shorts_CLOTH', [0.55, 0.56, 0.38, 1], (vp, vn, vj, vw, tri) => { for (const side of ['L', 'R']) { const lp = P(side + '_UpperLeg'), sg = Math.sign(lp[0]) || 1;
    box(vp, vn, vj, vw, tri, lp[0] + sg * 0.082, lp[1] - 0.115, lp[2] + 0.005, 0.017, 0.055, 0.05, J(side + '_UpperLeg')); } }, q => { q[1] = q[1] > waist - 0.03 ? waist : q[1] < shortsEnd + 0.03 ? shortsEnd : q[1]; });
  // skin that is well under the clothes is removed, so a translucent Wynn does not show a second body through her top and shorts
  const hid = v => isTop(v, 0.02) || isShorts(v, 0.02), keepI = [];
  for (let t = 0; t < idx.length; t += 3) if (!(hid(idx[t]) && hid(idx[t + 1]) && hid(idx[t + 2]))) keepI.push(idx[t], idx[t + 1], idx[t + 2]);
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
