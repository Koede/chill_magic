// Shrinks the four-per-room avatar scripts in place (elenwe/juniper head and body, ../*.glb.js) without a VRoid source:
//   node optimize-bedfolk.mjs <dir holding *.glb.js>   (defaults to ..)
// - morph targets become sparse accessors (face shapes only move a few vertices), exact and lossless
// - textures: textures that are fully opaque, or whose alpha no material ever reads (OPAQUE, or MASK with every pixel above the cutoff), are re-encoded as JPEG q92 4:4:4; textures with any transparency are left untouched
// Safe to re-run: files already optimised just stay as they are.
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { sparse, prune } from '@gltf-transform/functions';
import sharp from 'sharp';
import fs from 'fs'; import path from 'path';
const dir = process.argv[2] || '..', io = new NodeIO().registerExtensions(ALL_EXTENSIONS), Q = +process.env.JPEGQ || 92;
for (const name of ['elenwe-head', 'elenwe-body', 'juniper-head', 'juniper-body']) {
  const file = path.join(dir, name + '.glb.js'), src = fs.readFileSync(file, 'utf8'), m = src.match(/^([\s\S]*?= ")([^"]+)(";\s*)$/); if (!m) throw new Error('unexpected format ' + file);
  const doc = await io.readBinary(new Uint8Array(Buffer.from(m[2], 'base64'))), root = doc.getRoot();
  await doc.transform(sparse({ ratio: 0.5 }), prune());
  const ignoresAlpha = new Map(); for (const mat of root.listMaterials()) { const t = mat.getBaseColorTexture(); if (t) ignoresAlpha.set(t, (ignoresAlpha.get(t) ?? true) && mat.getAlphaMode() === 'OPAQUE'); }
  for (const t of root.listTextures()) {
    if (t.getMimeType() === 'image/jpeg') continue;
    const px = await sharp(Buffer.from(t.getImage())).ensureAlpha().raw().toBuffer(); let lo = 255; for (let i = 3; i < px.length; i += 4) lo = Math.min(lo, px[i]);
    const cut = Math.max(...root.listMaterials().filter(m => m.getBaseColorTexture() === t).map(m => m.getAlphaMode() === 'MASK' ? m.getAlphaCutoff() * 255 : 0));      // below this a MASK material discards the pixel
    if (lo < 255 && !ignoresAlpha.get(t) && !(cut > 0 && lo >= cut)) continue;      // textures with any see-through pixel are left byte for byte (their colour under clear pixels matters at edges)
    const buf = await sharp(Buffer.from(t.getImage())).removeAlpha().jpeg({ quality: Q, chromaSubsampling: '4:4:4', mozjpeg: true }).toBuffer();
    if (buf.length < t.getImage().length) t.setImage(buf).setMimeType('image/jpeg');
  }
  const glb = await io.writeBinary(doc);
  fs.writeFileSync(file, m[1] + Buffer.from(glb).toString('base64') + m[3]);
  console.log(name, 'before', src.length, 'after', fs.statSync(file).size);
}
