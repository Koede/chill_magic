// Packs each downloaded Poly Haven glTF folder into one self-contained .glb, and copies the texture sets
// into assets/textures/<name>/ with the project's file names (albedo, normal, rough, ao).
// Poly Haven models are already at real-world scale in metres with their base on y = 0, so they are not rescaled.
//
//   npm i @gltf-transform/core@4 @gltf-transform/extensions@4 @gltf-transform/functions@4
//   node scripts/polyhaven/to_glb.mjs CACHE_DIR
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {prune, dedup, getBounds} from '@gltf-transform/functions';
import fs from 'fs'; import path from 'path'; import {fileURLToPath} from 'url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const REPO = path.resolve(HERE, '../..');
const CACHE = process.argv[2];
const picks = JSON.parse(fs.readFileSync(path.join(HERE, 'picks.json')));
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const OUT = path.join(REPO, 'assets/props/polyhaven');
fs.mkdirSync(OUT, {recursive: true});

for (const [, asset] of process.env.TEXTURES_ONLY ? [] : picks.models) {
  const dir = path.join(CACHE, 'models', asset);
  const gltf = fs.readdirSync(dir).find(f => f.endsWith('.gltf'));
  const doc = await io.read(path.join(dir, gltf));
  await doc.transform(prune(), dedup());
  const b = getBounds(doc.getRoot().listScenes()[0]);
  const name = asset.toLowerCase();
  await io.write(path.join(OUT, name + '.glb'), doc);
  const mb = fs.statSync(path.join(OUT, name + '.glb')).size / 1048576;
  console.log(name.padEnd(28), [0, 1, 2].map(i => (b.max[i] - b.min[i]).toFixed(2)).join(' x '), 'm', mb.toFixed(1) + 'MB');
}

const ROLE = [[/_(diff|albedo|col1|coll1)_|_Color\./, 'albedo.jpg'], [/_nor_gl_|_NormalGL\./, 'normal.jpg'], [/_rough_|_Roughness\./, 'rough.jpg'], [/_ao_|_AmbientOcclusion\./, 'ao.jpg']];
for (const [, asset] of picks.textures) {
  const dir = path.join(CACHE, 'textures', asset);
  const dest = path.join(REPO, 'assets/textures', asset.toLowerCase());
  fs.mkdirSync(dest, {recursive: true});
  for (const f of fs.readdirSync(dir)) {
    const role = ROLE.find(([re]) => re.test(f));
    if (role) fs.copyFileSync(path.join(dir, f), path.join(dest, role[1]));
  }
  console.log('texture', asset, fs.readdirSync(dest).join(' '));
}
