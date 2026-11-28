// Packs the fetched decor, treasure and curio models into web/assets/bulk-decor/<category>/<name>.glb,
// keeps PBR maps (base colour, normal, ORM), resizes textures (1024; 512 for small props), checks scale in metres,
// and writes CATALOGUE-bulk-decor.json at the repo root.
//   npm i @gltf-transform/core@4 @gltf-transform/extensions@4 @gltf-transform/functions@4 sharp
//   node scripts/bulk-decor/build.mjs CACHE_DIR TOOLS_DIR
import {createRequire} from 'module';
import fs from 'fs'; import path from 'path'; import {fileURLToPath} from 'url';
const HERE = path.dirname(fileURLToPath(import.meta.url));
const REPO = path.resolve(HERE, '../..');
const CACHE = process.argv[2];
const require = createRequire(path.join(path.resolve(process.argv[3]), 'package.json'));
const {NodeIO} = require('@gltf-transform/core');
const {ALL_EXTENSIONS} = require('@gltf-transform/extensions');
const {prune, dedup, getBounds, textureCompress} = require('@gltf-transform/functions');
const sharp = require('sharp');
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const OUT = path.join(REPO, 'web/assets/bulk-decor');
const ph = JSON.parse(fs.readFileSync(path.join(HERE, 'ph_picks.json')));
const kh = JSON.parse(fs.readFileSync(path.join(HERE, 'khronos_picks.json')));
const meta = JSON.parse(fs.readFileSync(path.join(HERE, 'meta.json')));
const entries = [];
async function pack(srcFile, asset, category, style, extra) {
  const doc = await io.read(srcFile);
  await doc.transform(prune(), dedup());
  const b = getBounds(doc.getRoot().listScenes()[0]);
  const size = [0, 1, 2].map(i => +(b.max[i] - b.min[i]).toFixed(3));
  const small = Math.max(...size) < 0.5;
  await doc.transform(textureCompress({encoder: sharp, resize: small ? [512, 512] : [1024, 1024]}));
  let tris = 0;
  for (const m of doc.getRoot().listMeshes()) for (const p of m.listPrimitives()) {
    const i = p.getIndices(); tris += (i ? i.getCount() : p.getAttribute('POSITION').getCount()) / 3;
  }
  const rel = `${category}/${asset.toLowerCase()}.glb`;
  fs.mkdirSync(path.join(OUT, category), {recursive: true});
  await io.write(path.join(OUT, rel), doc);
  const bytes = fs.statSync(path.join(OUT, rel)).size;
  entries.push({id: asset.toLowerCase(), name: extra.name, category, style, file: `assets/bulk-decor/${rel}`,
    size_m: size, tris: Math.round(tris), bytes, licence: extra.licence, author: extra.author,
    source: extra.source, attribution_required: extra.attribution_required});
  console.log(asset.padEnd(30), size.join(' x '), Math.round(tris) + ' tris', (bytes / 1048576).toFixed(2) + 'MB');
}
const title = s => s.replace(/_/g, ' ').replace(/\b\w/g, c => c.toUpperCase()).replace(/ 0?(\d+)$/, ' $1');
for (const p of ph) {
  const dir = path.join(CACHE, 'ph', p.asset);
  const gltf = fs.existsSync(dir) ? fs.readdirSync(dir).find(f => f.endsWith('.gltf')) : null;
  if (!gltf) { console.log('skip', p.asset); continue; }
  await pack(path.join(dir, gltf), p.asset, p.category, 'REALISTIC', {
    name: title(p.asset), licence: 'CC0-1.0', attribution_required: false,
    author: 'Poly Haven artist (named on the source page)', source: `https://polyhaven.com/a/${p.asset}`, ...(meta[p.asset] || {})});
}
for (const k of kh) {
  const dir = path.join(CACHE, 'kh', k.name);
  if (!fs.existsSync(path.join(dir, `${k.name}.glb`))) { console.log('skip', k.name); continue; }
  const readme = fs.readFileSync(path.join(dir, 'README.md'), 'utf8');
  if (k.licence) { await pack(path.join(dir, `${k.name}.glb`), k.name, k.category, k.style, {name: title(k.name), licence: k.licence, attribution_required: k.attribution_required, author: k.author, source: `https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/${k.name}`}); continue; }
  const lic = (readme.match(/licen[cs]e[^\n]*?(CC[A-Z0-9-]+(?: \d(?:\.\d)?)?|CC0[^\n]*|Public Domain)/i) || [])[1] || 'see README';
  const credit = (readme.match(/(?:author|model by|by)[^\n]*/i) || [''])[0].slice(0, 200);
  await pack(path.join(dir, `${k.name}.glb`), k.name, k.category, k.style, {
    name: title(k.name), licence: lic.replace(/\s+/g, ' ').trim(), attribution_required: !/CC0|Public/i.test(lic),
    author: credit || 'see README', source: `https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/${k.name}`});
}
fs.writeFileSync(path.join(REPO, 'CATALOGUE-bulk-decor.json'), JSON.stringify(entries, null, 1));
console.log('entries', entries.length);
