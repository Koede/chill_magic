// Packs each fetched glTF folder into one optimised .glb under web/assets/models/<category>/ and writes web/assets/catalog.json.
//   npm i @gltf-transform/core@4 @gltf-transform/extensions@4 @gltf-transform/functions@4 sharp
//   node scripts/model-packs/build.mjs CACHE_DIR
// Textures: kept as PBR (base colour, normal, ORM) and resized so no side is over MAXTEX (1024; 512 for small props).
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {prune, dedup, getBounds, textureCompress} from '@gltf-transform/functions';
import sharp from 'sharp';
import fs from 'fs'; import path from 'path'; import {fileURLToPath} from 'url';
const HERE = path.dirname(fileURLToPath(import.meta.url));
const REPO = path.resolve(HERE, '../..');
const CACHE = process.argv[2];
const picks = JSON.parse(fs.readFileSync(path.join(HERE, 'picks.json')));
const meta = JSON.parse(fs.readFileSync(path.join(HERE, 'meta.json')));   // per-asset notes: licence, author, rooms
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const OUT = path.join(REPO, 'web/assets/models');
const entries = [];
for (const [, asset, cat] of picks.polyhaven) {
  const dir = path.join(CACHE, asset);
  if (!fs.existsSync(dir)) { console.log('skip', asset); continue; }
  const doc = await io.read(path.join(dir, fs.readdirSync(dir).find(f => f.endsWith('.gltf'))));
  await doc.transform(prune(), dedup());
  const b = getBounds(doc.getRoot().listScenes()[0]);
  const size = [0, 1, 2].map(i => +(b.max[i] - b.min[i]).toFixed(3));
  const small = Math.max(...size) < 0.5;
  await doc.transform(textureCompress({encoder: sharp, resize: small ? [512, 512] : [1024, 1024]}));
  let tris = 0;
  for (const m of doc.getRoot().listMeshes()) for (const p of m.listPrimitives()) { const i = p.getIndices(); tris += (i ? i.getCount() : p.getAttribute('POSITION').getCount()) / 3; }
  fs.mkdirSync(path.join(OUT, cat), {recursive: true});
  const rel = `models/${cat}/${asset.toLowerCase()}.glb`;
  await io.write(path.join(REPO, 'web/assets', rel), doc);
  const bytes = fs.statSync(path.join(REPO, 'web/assets', rel)).size;
  entries.push({id: asset.toLowerCase(), name: asset.replace(/_/g, ' ').replace(/\b\w/g, c => c.toUpperCase()).replace(/ 0?(\d+)$/, ' $1'), category: cat, file: rel, size_m: size, tris: Math.round(tris), bytes,
    licence: 'CC0-1.0', attribution_required: false, author: 'Poly Haven artist (named on the source page)', source: `https://polyhaven.com/a/${asset}`, mirror: 'https://github.com/zuujis-cc0', ...(meta[asset] || {})});
  console.log(asset.padEnd(30), size.join(' x '), Math.round(tris) + ' tris', (bytes / 1048576).toFixed(2) + 'MB');
}
fs.writeFileSync(path.join(REPO, 'web/assets/catalog.polyhaven.json'), JSON.stringify(entries, null, 1));
