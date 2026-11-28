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
const [who, mode, src, out] = process.argv.slice(2), HEAD = mode === 'head', ELENWE = who === 'elenwe';
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(src); const root = doc.getRoot();
const DUMP = process.env.DUMP;
const lum = (d, i) => d[i] * .3 + d[i + 1] * .59 + d[i + 2] * .11;

// keep only the parts this file is for
for (const mesh of root.listMeshes()) for (const p of mesh.listPrimitives()) { const n = p.getMaterial().getName();
  const isHead = /FACE|EYE|Face_00_SKIN|HAIR/.test(n);
  if (HEAD ? (!isHead || (ELENWE && /HAIR_02/.test(n))) : (isHead || /Shoes|Accessory/.test(n))) p.dispose(); }
for (const mesh of root.listMeshes()) if (!mesh.listPrimitives().length) { for (const n of mesh.listParents()) if (n.propertyType === 'Node') n.dispose(); mesh.dispose(); }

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
  if (ELENWE && /HAIR/.test(n)) m.setBaseColorFactor([1, 1, 1, 1]);
  if (ELENWE && /Brow/.test(n)) m.setBaseColorFactor([.36, .24, .1, 1]);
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
  } else if (/Face_00$/.test(n)) {                        // lips: the sample faces have only a line for a mouth. Both use the standard VRoid face layout, mouth at (512, 774) of 1024.
    const [hue, deep] = ELENWE ? ['#d8717c', '#b4505e'] : ['#cf6a66', '#a94a4c'], k = t.getSize()[0] / 1024;
    const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${1024 * k}" height="${1024 * k}" viewBox="0 0 1024 1024"><defs><filter id="s" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="1.25"/></filter><filter id="t"><feGaussianBlur stdDeviation=".7"/></filter>
      <linearGradient id="lo" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${deep}"/><stop offset=".45" stop-color="${hue}"/><stop offset="1" stop-color="${hue}" stop-opacity=".75"/></linearGradient></defs>
      <g filter="url(#s)"><path d="M465,774 C478,769 495,760.5 504,763 Q512,766.5 520,763 C529,760.5 546,769 559,774 Q512,778 465,774 Z" fill="${deep}" opacity=".78"/>
      <path d="M467,774 Q512,778.5 557,774 C548,787 529,794.5 512,794.5 C495,794.5 476,787 467,774 Z" fill="url(#lo)" opacity=".8"/></g>
      <path d="M466,774 Q512,778 558,774" stroke="#6e2c34" stroke-width="1.5" fill="none" opacity=".75" filter="url(#t)"/>
      <ellipse cx="509" cy="784.5" rx="13" ry="2.4" fill="#fff" opacity=".34" filter="url(#s)"/><ellipse cx="512" cy="765" rx="5" ry="1.2" fill="#fff" opacity=".16" filter="url(#s)"/></svg>`;
    img = sharp(await img.composite([{ input: Buffer.from(svg) }]).png().toBuffer());
  } else if (/Body|Tops|Bottoms/.test(n) && t.getSize()[0] > 1024) img = img.resize(1024, 1024);
  const buf = await img.png({ compressionLevel: 9 }).toBuffer(); t.setImage(buf).setMimeType('image/png');
  if (DUMP) fs.writeFileSync(path.join(DUMP, who + '_' + mode + '_' + n + '.png'), buf);
}
const glb = await io.writeBinary(doc), name = who + '-' + mode;
fs.writeFileSync(path.join(out, name + '.glb'), glb);
fs.writeFileSync(path.join(out, name + '.glb.js'), `// ${who}: ${mode}. Built by tools/build-bedfolk.mjs from a free VRoid sample model. See CREDITS.md.\n(window.BEDFOLK = window.BEDFOLK || {})['${name}'] = "` + Buffer.from(glb).toString('base64') + '";\n');
console.log(name, glb.length, root.listMeshes().map(m => m.getName() + ':' + m.listPrimitives().length).join(' '), '|', root.listTextures().map(t => t.getName() + ' ' + t.getSize()).join(', '));
