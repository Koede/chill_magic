// Builds web/assets/bulk-food/ from the fetched picks: one optimised .glb per model, PBR kept, textures <= 1024.
//   npm i @gltf-transform/core@4 @gltf-transform/extensions@4 @gltf-transform/functions@4 sharp@0.33 obj2gltf@3
//   node build.mjs CACHE_DIR REPO_ROOT
// Downloads are untrusted: only parsed as glTF, OBJ/MTL and JPG; never executed.
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {prune, dedup, getBounds, textureCompress} from '@gltf-transform/functions';
import sharp from 'sharp';
import obj2gltf from 'obj2gltf';
import fs from 'fs'; import path from 'path';
const [CACHE, REPO] = process.argv.slice(2);
const HERE = path.dirname(new URL(import.meta.url).pathname);
const picks = JSON.parse(fs.readFileSync(path.join(HERE, 'picks.json')));
const OUT = path.join(REPO, 'web/assets/bulk-food');
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const LICENCE = {
  polyhaven: {licence: 'CC0-1.0', source: id => `https://polyhaven.com/a/${id}`, author: 'Poly Haven (artist named on the source page)'},
  ambientcg: {licence: 'CC0-1.0', source: id => `https://ambientcg.com/view?id=${id}`, author: 'ambientCG'},
  khronos: {licence: 'CC0-1.0', source: url => url.replace('raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main', 'github.com/KhronosGroup/glTF-Sample-Assets/tree/main').replace(/\/glTF-Binary\/.*$/, ''), author: 'Khronos glTF Sample Assets (model credit: "Microsoft for Everything")'},
};
const catalogue = [];
for (const e of picks.realistic) {
  const dir = path.join(CACHE, e.id);
  let doc;
  if (e.src === 'polyhaven') {
    const gltf = fs.readdirSync(dir).find(f => f.endsWith('.gltf'));
    doc = await io.read(path.join(dir, gltf));
  } else if (e.src === 'ambientcg') {
    const obj = fs.readdirSync(dir).find(f => f.endsWith('.obj'));
    const glb = await obj2gltf(path.join(dir, obj), {binary: true, secret: undefined, inputUpAxis: 'Y'});
    doc = await io.readBinary(new Uint8Array(glb));
    // LQ ambientCG sets publish no roughness map: use a fixed matte-satin value, non-metal.
    for (const m of doc.getRoot().listMaterials()) {
      if (!m.getMetallicRoughnessTexture()) { m.setRoughnessFactor(0.6); m.setMetallicFactor(0); }
    }
  } else if (e.src === 'khronos') {
    doc = await io.read(path.join(dir, 'model.glb'));
  }
  await doc.transform(prune(), dedup());
  let b = getBounds(doc.getRoot().listScenes()[0]);
  let size = [0, 1, 2].map(i => b.max[i] - b.min[i]);
  // ambientCG OBJ files are authored in centimetres: scale food sized items down by 100 when they are oversized
  if (e.src === 'ambientcg' && Math.max(...size) > 1) {
    for (const s of doc.getRoot().listScenes()) for (const n of s.listChildren()) n.setScale([0.01, 0.01, 0.01]);
    doc.getRoot().listNodes().forEach(n => { if (!n.getParentNode()) n.setScale([0.01, 0.01, 0.01]); });
    b = getBounds(doc.getRoot().listScenes()[0]); size = [0, 1, 2].map(i => b.max[i] - b.min[i]);
  }
  // Recentre on the floor (x,z at origin, base at y=0) so each model drops straight into a room.
  const cx = (b.max[0] + b.min[0]) / 2, cz = (b.max[2] + b.min[2]) / 2, y0 = b.min[1];
  for (const s of doc.getRoot().listScenes()) {
    const holder = doc.createNode(e.id + '_root').setTranslation([-cx, -y0, -cz]);
    for (const n of s.listChildren()) { s.removeChild(n); holder.addChild(n); }
    s.addChild(holder);
  }
  const small = Math.max(...size) < 0.5;
  await doc.transform(textureCompress({encoder: sharp, resize: small ? [512, 512] : [1024, 1024]}));
  let tris = 0;
  for (const m of doc.getRoot().listMeshes()) for (const p of m.listPrimitives()) { const i = p.getIndices(); tris += (i ? i.getCount() : p.getAttribute('POSITION').getCount()) / 3; }
  const rel = `${e.cat}/${e.id}.glb`;
  fs.mkdirSync(path.join(OUT, e.cat), {recursive: true});
  await io.write(path.join(OUT, rel), doc);
  const bytes = fs.statSync(path.join(OUT, rel)).size;
  const L = LICENCE[e.src];
  const source = e.src === 'khronos' ? 'https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/' + (e.url.split('/Models/')[1].split('/')[0]) : L.source(e.src === 'polyhaven' ? e.asset : e.asset);
  catalogue.push({id: e.id, name: e.name, file: rel, category: e.cat, style: 'REALISTIC', source, mirror: e.src === 'polyhaven' || e.src === 'ambientcg' ? 'https://github.com/zuujis-cc0' : null,
    licence: L.licence, author: L.author, attribution_required: false, size_m: size.map(v => +v.toFixed(3)), tris: Math.round(tris), bytes});
  console.log(e.id.padEnd(18), size.map(v => v.toFixed(3)).join(' x '), Math.round(tris), 'tris', (bytes / 1048576).toFixed(2) + 'MB');
}
fs.mkdirSync(OUT, {recursive: true});
fs.writeFileSync(path.join(OUT, 'CATALOGUE-bulk-food.json'), JSON.stringify(catalogue, null, 1));
console.log('models', catalogue.length);
