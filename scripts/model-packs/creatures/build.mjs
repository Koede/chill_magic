// Builds web/assets/bulk-creatures/*.glb from the cached sources (see fetch.sh) and writes the catalogue and licence notes.
//   cd scripts/model-packs/creatures && npm install && node build.mjs CACHE_DIR
// Each source is read as data only. Meshopt-compressed sources are decoded and written back as plain glTF (the page's
// GLTFLoader does not carry the meshopt decoder), quantized attributes are dequantized, unused data is pruned, and
// textures are resized (512 px for stylised creatures, 1024 px for realistic ones). Animations are kept.
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {prune, dedup, dequantize, textureCompress} from '@gltf-transform/functions';
import {MeshoptDecoder} from 'meshoptimizer';
import sharp from 'sharp';
import fs from 'fs'; import path from 'path'; import {fileURLToPath} from 'url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const REPO = path.resolve(HERE, '../../..');
const CACHE = path.resolve(process.argv[2] || 'cache');
const OUT = path.join(REPO, 'web/assets/bulk-creatures');
const picks = JSON.parse(fs.readFileSync(path.join(HERE, 'picks.json'), 'utf8'));
const SRC = {netforge: 'netforge', vuena: 'vuena', khronos: 'khronos'};

await MeshoptDecoder.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder': MeshoptDecoder});
fs.mkdirSync(OUT, {recursive: true});

const catalogue = [];
for (const p of picks) {
  const src = path.join(CACHE, p.file);
  if (!fs.existsSync(src)) { console.log('MISSING', p.id, src); continue; }
  const doc = await io.read(src);
  // Drop meshopt compression: the reader has already decoded the buffers, so the extension is only a leftover flag.
  for (const ext of doc.getRoot().listExtensionsUsed()) if (ext.extensionName === 'EXT_meshopt_compression') ext.dispose();
  await doc.transform(dequantize(), prune(), dedup());
  const resize = p.style === 'REALISTIC' ? [1024, 1024] : [512, 512];
  await doc.transform(textureCompress({encoder: sharp, resize}));
  const size = null; // filled in by render.mjs, which measures the skinned bind pose in three.js
  let tris = 0;
  for (const m of doc.getRoot().listMeshes()) for (const q of m.listPrimitives()) {
    const idx = q.getIndices();
    tris += (idx ? idx.getCount() : q.getAttribute('POSITION').getCount()) / 3;
  }
  const anims = doc.getRoot().listAnimations().map(a => a.getName());
  const rel = `${p.id}.glb`;
  await io.write(path.join(OUT, rel), doc);
  const bytes = fs.statSync(path.join(OUT, rel)).size;
  const scaleFlag = '';
  catalogue.push({
    id: p.id, name: p.label, file: `web/assets/bulk-creatures/${rel}`, category: p.category, style: p.style,
    animated: anims.length > 0, animations: anims, tris: Math.round(tris), size_m: size, bytes,
    licence: p.licence, attribution_required: p.attribution_required, author: p.author, source: p.source, via: p.via,
  });
  console.log(p.id.padEnd(22), String(Math.round(tris)).padStart(6), 'tris', String(anims.length).padStart(2), 'anims', (bytes / 1048576).toFixed(2) + 'MB');
}
fs.writeFileSync(path.join(OUT, 'CATALOGUE-bulk-creatures.json'), JSON.stringify({count: catalogue.length, models: catalogue}, null, 1));
// Licence notes: one block per source, every model listed with its licence and author.
const bySource = {};
for (const m of catalogue) (bySource[m.source.split('/').slice(0, 5).join('/')] ||= []).push(m);
const lines = ['# Licences: bulk creatures and familiars', '', 'Every model here is realistic PBR from the Khronos glTF sample set. Licences differ by model: read each entry below, not just the intro. Files are converted copies (plain glTF, PNG textures); source files are not shipped. Forest (personal project) allowed the non-CC models; the licence is recorded so it can be checked before any public release.', ''];
const srcs = [
  ['Khronos glTF-Sample-Assets', 'https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models', 'Per-model LICENSE.md files. Barramundi: CC0 1.0 and CC-BY 4.0 are both listed; credited as CC-BY 4.0. Dragon (DragonAttenuation): Stanford Graphics Library licence for the model files, CC-BY 4.0 for the metadata. Duck: SCEA Shared Source License 1.0 for the model files, CC-BY 4.0 for the metadata. Forest (personal project) allowed these two, which are not CC-licensed for the model files; they are listed so the licence is on record.', 'khronos'],
];
for (const [title, url, text, key] of srcs) {
  const list = catalogue.filter(m => m.source.includes(key === 'threejs' ? 'three.js' : 'KhronosGroup'));
  if (!list.length) continue;
  lines.push(`## ${title}`, '', `Source: ${url}`, '', text, '');
  for (const m of list) lines.push(`- ${m.name} (\`${m.id}\`): ${m.style}, ${m.licence}, author ${m.author}${m.attribution_required ? ' (credit required)' : ''}`);
  lines.push('');
}
lines.push('## Notes', '', '- Textures are PNG, resized to 1024 px (realistic sources). Meshopt and Draco are not used, so the stock GLTFLoader can read every file.', '- Animations are the source clips, unchanged; names are in CATALOGUE-bulk-creatures.json.', '- size_m is the skinned bind-pose box measured in three.js by render.mjs.', '');
fs.writeFileSync(path.join(OUT, 'LICENSES-bulk-creatures.md'), lines.join('\n'));
console.log('wrote', catalogue.length, 'models');
