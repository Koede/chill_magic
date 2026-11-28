// Packs the OpenGameArt GLBs exported from FBX/OBJ (see render/export.js) into web/assets/furniture/.
//   node scripts/furniture-pack/build-oga.mjs CACHE_GLB_DIR
// Applies a per-asset unit scale (FBX/OBJ units differ), resizes textures, and appends to catalog.json.
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {prune, dedup, getBounds, textureCompress} from '@gltf-transform/functions';
import sharp from 'sharp';
import fs from 'fs'; import path from 'path'; import {fileURLToPath} from 'url';
const HERE = path.dirname(fileURLToPath(import.meta.url));
const REPO = path.resolve(HERE, '../..');
const SRC = process.argv[2];
// id, category, unit scale to metres, opengameart slug, display name
const CFG = JSON.parse(fs.readFileSync(path.join(HERE, 'oga-picks.json'), 'utf8'));
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const OUT = path.join(REPO, 'web/assets');
const catPath = path.join(OUT, 'furniture/catalog.json');
const catalog = JSON.parse(fs.readFileSync(catPath, 'utf8')).filter(e => !CFG.some(c => c.id === e.id));
for (const c of CFG) {
  const doc = await io.read(path.join(SRC, c.id + '.glb'));
  await doc.transform(prune(), dedup());
  for (const sc of doc.getRoot().listScenes()) for (const n of sc.listChildren()) n.setScale([c.scale, c.scale, c.scale]);
  const b = getBounds(doc.getRoot().listScenes()[0]);
  const size = [0, 1, 2].map(i => +(b.max[i] - b.min[i]).toFixed(3));
  const small = Math.max(...size) < 0.5;
  await doc.transform(textureCompress({encoder: sharp, resize: small ? [512, 512] : [1024, 1024]}));
  let tris = 0;
  for (const m of doc.getRoot().listMeshes()) for (const p of m.listPrimitives()) { const i = p.getIndices(); tris += (i ? i.getCount() : p.getAttribute('POSITION').getCount()) / 3; }
  const rel = `furniture/${c.cat}/${c.id}.glb`;
  fs.mkdirSync(path.join(OUT, 'furniture', c.cat), {recursive: true});
  await io.write(path.join(OUT, rel), doc);
  const bytes = fs.statSync(path.join(OUT, rel)).size;
  catalog.push({id: c.id, name: c.name, category: c.cat, file: rel, size_m: size, tris: Math.round(tris), bytes,
    licence: 'CC0-1.0', attribution_required: false, author: c.author, source: `https://opengameart.org/content/${c.slug}`, mirror: 'https://github.com/zuujis-cc0/opengameart-3d-art', note: c.note});
  console.log(c.id.padEnd(26), size.join(' x '), Math.round(tris) + ' tris', (bytes / 1048576).toFixed(2) + 'MB');
}
fs.writeFileSync(catPath, JSON.stringify(catalog, null, 1));
