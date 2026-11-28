// Packs the fetched Poly Haven nature glTFs (see fetch_nature.py) into web-friendly GLB files under
// web/assets/bulk-nature/, decimating anything over TRI_CAP triangles, and writes CATALOGUE-bulk-nature.json.
//   npm i @gltf-transform/core@4 @gltf-transform/extensions@4 @gltf-transform/functions@4 meshoptimizer
//   node scripts/model-packs/bulk-nature/build_nature.mjs CACHE_DIR REPO_DIR
// Textures stay at the mirror's 1K JPG (already <= 1024 px, PBR base colour, normal, ORM), embedded in each GLB.
// Downloaded files are untrusted data: only parsed as glTF, never executed.
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {prune, dedup, simplify, getBounds, textureCompress} from '@gltf-transform/functions';
import {MeshoptSimplifier} from 'meshoptimizer';
import sharp from 'sharp';
import fs from 'fs';
import path from 'path';

const TRI_CAP = 50000;  // "tens of thousands" for web use
const CACHE = process.argv[2];
const REPO = process.argv[3];
const OUT = path.join(REPO, 'web/assets/bulk-nature');
const index = JSON.parse(fs.readFileSync(path.join(CACHE, '_index.json'), 'utf8'));
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
await MeshoptSimplifier.ready;
fs.mkdirSync(OUT, {recursive: true});

// Category from the asset name (Poly Haven slugs are descriptive)
function categoryOf(slug) {
  if (/rock|boulder|stone|cliff|coast_(line|rocks|land)|moon|namaqualand|sand_rocks|mountainside|rock_/.test(slug)) return 'rocks-and-cliffs';
  if (/tree|trunk|sapling|stump|root|branch|trunk|pine|fir|jacaranda|island_tree|quiver_tree/.test(slug)) return 'trees-and-logs';
  if (/shrub|bush|rooibos|searsia|didelta|othonna|leipoldtia|quiver_leaf|pachira|dry_quiver/.test(slug)) return 'bushes-and-hedges';
  if (/moss|fern|grass|flower|dandelion|celandine|calathea|anthurium|plant|iceplant|succulent|cheiridopsis|periwinkle|nettle|weed|empodium|gazania|heliophila|stinkkruid|ursinia/.test(slug)) return 'flowers-ferns-and-plants';
  return 'nature-misc';
}
const sumTris = doc => {
  let t = 0;
  for (const m of doc.getRoot().listMeshes())
    for (const p of m.listPrimitives()) {
      const i = p.getIndices();
      t += (i ? i.getCount() : p.getAttribute('POSITION').getCount()) / 3;
    }
  return Math.round(t);
};

const catalogue = [];
for (const a of index) {
  const dir = path.join(CACHE, a.dir);
  const gltf = fs.readdirSync(path.join(dir, '1k')).find(f => f.endsWith('.gltf'));
  if (!gltf) { console.log('skip (no 1k gltf)', a.slug); continue; }
  const doc = await io.read(path.join(dir, '1k', gltf));
  await doc.transform(prune(), dedup());
  const before = sumTris(doc);
  if (before > TRI_CAP) {
    await doc.transform(simplify({simplifier: MeshoptSimplifier, ratio: TRI_CAP / before, error: 0.01}));
  }
  // Shrink textures to 512 px (PBR maps kept: base colour, normal, ORM/roughness).
  await doc.transform(textureCompress({encoder: sharp, resize: [512, 512], targetFormat: 'jpeg'}));
  // GLB allows one buffer: move every accessor onto the first buffer.
  const [firstBuf, ...restBufs] = doc.getRoot().listBuffers();
  if (firstBuf) for (const acc of doc.getRoot().listAccessors()) {
    if (restBufs.includes(acc.getBuffer())) acc.setBuffer(firstBuf);
  }
  for (const buf of restBufs) buf.dispose();
  const after = sumTris(doc);
  const scene = doc.getRoot().listScenes()[0];
  const b = getBounds(scene);
  const size = [0, 1, 2].map(i => +(b.max[i] - b.min[i]).toFixed(3));
  const cat = categoryOf(a.slug);
  const rel = `${cat}/${a.slug}.glb`;
  fs.mkdirSync(path.join(OUT, cat), {recursive: true});
  await io.write(path.join(OUT, rel), doc);
  const bytes = fs.statSync(path.join(OUT, rel)).size;
  catalogue.push({
    id: `nature-${a.slug}`,
    name: a.display,
    file: `web/assets/bulk-nature/${rel}`,
    category: cat,
    style: 'REALISTIC',
    source: a.source,
    licence: 'CC0-1.0',
    attribution_required: false,
    author: a.authors,
    mirror: `https://github.com/zuujis-cc0/${a.repo}`,
    tris_before: before,
    tris: after,
    size_m: size,
    bytes,
  });
  console.log(a.slug.padEnd(30), String(before).padStart(8), '->', String(after).padStart(6), 'tris', size.join(' x '), (bytes / 1048576).toFixed(2) + 'MB');
}
fs.writeFileSync(path.join(REPO, 'CATALOGUE-bulk-nature.json'), JSON.stringify(catalogue, null, 1));
console.log('models:', catalogue.length, 'total MB:', (catalogue.reduce((s, c) => s + c.bytes, 0) / 1048576).toFixed(1));
