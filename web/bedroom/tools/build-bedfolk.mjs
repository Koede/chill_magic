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

// Wynn's bubble dress: her white dress is studded all over with glossy pearl bubbles, pinned to it so they move with the cloth (a pop-star stage costume; the dress stays whole under them).
if (who === 'wynn' && !HEAD) {
  const joints = root.listSkins()[0].listJoints();
  const dress = root.listMeshes().flatMap(m => m.listPrimitives()).find(p => /Tops/.test(p.getMaterial().getName())), mesh = dress.listParents().find(x => x.propertyType === 'Mesh');
  const pos = dress.getAttribute('POSITION'), nor = dress.getAttribute('NORMAL'), ji = dress.getAttribute('JOINTS_0'), jw = dress.getAttribute('WEIGHTS_0'), buf = root.listBuffers()[0];
  const A = (type, arr) => doc.createAccessor().setType(type).setArray(arr).setBuffer(buf);
  let seed = 5; const rnd = () => (seed = seed * 16807 % 2147483647) / 2147483647, order = [...Array(pos.getCount()).keys()].sort(() => rnd() - 0.5), picked = [];
  const legJ = new Set(joints.map((j, i) => [j, i]).filter(([j]) => /Leg|Foot|Toe/.test(j.getName())).map(([, i]) => i));      // no studs on her legs
  for (const v of order) { const q = pos.getElement(v, []), r = 0.016 + 0.024 * rnd() * rnd(); if (legJ.has(ji.getElement(v, [])[0]) || legJ.has(ji.getElement(v, [])[1])) continue; if (picked.every(([p, pr]) => Math.hypot(p[0] - q[0], p[1] - q[1], p[2] - q[2]) > (r + pr) * 1.02)) picked.push([q, r, v]); }
  const tints = [['BubblePink_CLOTH', [1, 0.86, 0.94, 1]], ['BubbleBlue_CLOTH', [0.82, 0.93, 1, 1]], ['BubbleLilac_CLOTH', [0.9, 0.86, 1, 1]]];
  const groups = tints.map(() => []), vp = [], vn = [], vj = [], vw = [], LA = 7, LO = 10;
  picked.forEach(([q, r, v], k) => { const n = nor.getElement(v, []), c = q.map((x, m) => x + n[m] * r * 0.45), b = vp.length / 3, J0 = ji.getElement(v, []), W0 = jw.getElement(v, []);
    for (let i = 0; i <= LA; i++) for (let o = 0; o < LO; o++) { const a = i / LA * Math.PI, t = o / LO * 2 * Math.PI, d = [Math.sin(a) * Math.cos(t), Math.cos(a), Math.sin(a) * Math.sin(t)]; vp.push(...c.map((x, m) => x + d[m] * r)); vn.push(...d); vj.push(...J0); vw.push(...W0); }
    for (let i = 0; i < LA; i++) for (let o = 0; o < LO; o++) { const p0 = b + i * LO + o, p1 = b + i * LO + (o + 1) % LO; groups[k % 3].push(p0, p2(p0), p1, p1, p2(p0), p2(p1)); } });
  function p2(x) { return x + LO; }
  const aP = A('VEC3', new Float32Array(vp)), aN = A('VEC3', new Float32Array(vn)), aJ = A('VEC4', new Uint16Array(vj)), aW = A('VEC4', new Float32Array(vw));
  tints.forEach(([name, rgb], g) => mesh.addPrimitive(doc.createPrimitive().setMaterial(doc.createMaterial(name).setBaseColorFactor(rgb)).setIndices(A('SCALAR', new Uint32Array(groups[g]))).setAttribute('POSITION', aP).setAttribute('NORMAL', aN).setAttribute('JOINTS_0', aJ).setAttribute('WEIGHTS_0', aW)));
  console.log('bubbles on the dress:', picked.length);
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
