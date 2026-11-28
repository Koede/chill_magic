// Convert the fetched files into GLB under OUT. Inputs are untrusted data: only parsed as glTF/OBJ/PNG, never executed.
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {prune, dedup, getBounds, textureCompress} from '@gltf-transform/functions';
import sharp from 'sharp';
import {MeshoptSimplifier} from 'meshoptimizer';
import {simplify, weld} from '@gltf-transform/functions';
import obj2gltf from 'obj2gltf';  // CJS: default export is the function
import fs from 'fs';
import path from 'path';
const PH = '/home/claude/scratch-dl/ph';
const BELT = '/home/claude/scratch-dl/belt';
const LIC = '/home/claude/scratch-dl/lic';
const OUT = process.argv[2];
fs.mkdirSync(OUT, {recursive: true});
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const report = [];

async function finish(doc, id, extra, ratio = 1) {
  await doc.transform(prune(), dedup());
  if (ratio < 1) await doc.transform(weld(), simplify({simplifier: MeshoptSimplifier, ratio, error: 0.001}));
  const b = getBounds(doc.getRoot().listScenes()[0]);
  const size = [0, 1, 2].map(i => +(b.max[i] - b.min[i]).toFixed(3));
  const small = Math.max(...size) < 0.5;
  await doc.transform(textureCompress({encoder: sharp, resize: small ? [512, 512] : [1024, 1024]}));
  let tris = 0;
  for (const m of doc.getRoot().listMeshes()) for (const p of m.listPrimitives()) {
    const i = p.getIndices(); tris += (i ? i.getCount() : p.getAttribute('POSITION').getCount()) / 3;
  }
  const file = path.join(OUT, id + '.glb');
  await io.write(file, doc);
  const bytes = fs.statSync(file).size;
  report.push({id, size_m: size, tris: Math.round(tris), bytes, ...extra});
  console.log(id.padEnd(24), size.join(' x '), Math.round(tris), 'tris', (bytes / 1048576).toFixed(2) + ' MB');
}

// Poly Haven (CC0): already glTF 1k folders
const PHMAP = [
  ['rubber_boots', 'boots-rubber'],
  ['garden_gloves_01', 'gloves-garden'],
  ['fishermans_hat', 'hat-fishermans'],
  ['painted_wooden_bench', 'bench-painted-wood'],
  ['worn_metal_rack', 'rack-worn-metal'],
  ['treasure_chest', 'chest-treasure'],
];
for (const [asset, id] of PHMAP) {
  const dir = path.join(PH, asset);
  const gltf = fs.readdirSync(dir).find(f => f.endsWith('.gltf'));
  const doc = await io.read(path.join(dir, gltf));
  await finish(doc, id, {source: `https://polyhaven.com/a/${asset}`, licence: 'CC0-1.0', attribution_required: false, poly_haven_asset: asset}, id === 'chest-treasure' ? 0.2 : 1);
}

// Khronos / Shopify shoe (CC-BY 4.0): keep the colour variants
const shoe = await io.read(path.join(LIC, 'MaterialsVariantsShoe.glb'));
await finish(shoe, 'shoe-variants', {source: 'https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/MaterialsVariantsShoe', licence: 'CC-BY-4.0', attribution_required: true, author: '2021, Shopify', note: 'Shopify model in the Khronos sample set; KHR_materials_variants kept (Beach, Midnight, Street).'});

fs.writeFileSync(path.join(OUT, 'report.json'), JSON.stringify(report, null, 1));
