// Pull single meshes out of Quaternius CC0 GLBs (rigged characters are reduced to their bind-pose part). Inputs are parsed only, never run.
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {prune, dedup, getBounds, textureCompress} from '@gltf-transform/functions';
import sharp from 'sharp';
import fs from 'fs';
import path from 'path';
const BASE = '/home/claude/scratch-q/quaternius-showcase/public/glb/';
const OUT = process.argv[2];
function chain_top(n) { let t = n; while (t.getParentNode()) t = t.getParentNode(); return t; }
const PICKS = [
  // [file, mesh name, output id, note]
  ['modular_women/Witch.glb', 'Witch_Feet', 'boots-witch', 'Witch feet (boots) from the Ultimate Modular Women pack'],
  ['modular_women/Medieval.glb', 'Medieval_Feet', 'boots-medieval', 'Medieval feet (boots) from the Ultimate Modular Women pack'],
  ['modular_women/Witch.glb', 'Witch_Body', 'robe-witch', 'Witch robe: purple primitives only, skin removed, from the Ultimate Modular Women pack', null, ['Purple']],
  ['modular_women/Witch.glb', 'Witch_Head', 'hat-witch', 'Witch hat: purple primitive of the head mesh, from the Ultimate Modular Women pack', null, ['Purple']],
  ['modular_women/Witch.glb', 'Witch_Legs', 'skirt-witch', 'Witch legs: purple primitives only, from the Ultimate Modular Women pack', null, ['Purple']],
  ['modular_women/Medieval.glb', 'Medieval_Legs', 'trousers-medieval', 'Medieval legs from the Ultimate Modular Women pack'],
  ['rpg_items_pack/Pouch.glb', 'Bag', 'pouch-belt', 'Pouch from the Ultimate RPG pack, rescaled to 0.14 m', 0.14],
  ['rpg_items_pack/Backpack.glb', 'Backpack', 'satchel-backpack', 'Backpack from the Ultimate RPG pack, rescaled to 0.42 m (satchel stand-in)', 0.42],
];
fs.mkdirSync(OUT, {recursive: true});
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
for (const [file, meshName, id, note, targetMax, keepMats] of PICKS) {
  const doc = await io.read(BASE + file);
  const root = doc.getRoot();
  // Keep the wanted node and its ancestors (they carry the unit scale), drop everything else; drop the skin so the part is static.
  const target = root.listNodes().find(n => n.getMesh() && n.getMesh().getName() === meshName);
  if (!target) { console.log('MISSING', file, meshName); continue; }
  const chain = new Set();
  for (let n = target; n; n = n.getParentNode()) chain.add(n);
  for (const n of root.listNodes()) if (!chain.has(n)) n.getParentNode()?.removeChild(n);
  for (const s2 of root.listScenes()) for (const c of [...s2.listChildren()]) if (!chain.has(c)) s2.removeChild(c);
  target.setSkin(null);
  if (keepMats) for (const p of target.getMesh().listPrimitives()) if (!keepMats.includes(p.getMaterial()?.getName())) target.getMesh().removePrimitive(p);
  for (const p of target.getMesh().listPrimitives()) { p.setAttribute('JOINTS_0', null); p.setAttribute('WEIGHTS_0', null); }
  for (const s2 of root.listSkins()) s2.dispose();
  await doc.transform(prune(), dedup());
  const scene = root.listScenes()[0];
  let b = getBounds(scene);
  if (targetMax) {
    const m = Math.max(b.max[0]-b.min[0], b.max[1]-b.min[1], b.max[2]-b.min[2]);
    const k = targetMax / m;
    const top = chain_top(target);
    top.setScale(top.getScale().map(v => v * k));
    b = getBounds(scene);
  }
  const size = [0, 1, 2].map(i => +(b.max[i] - b.min[i]).toFixed(3));
  await doc.transform(textureCompress({encoder: sharp, resize: [512, 512]}));
  const file2 = path.join(OUT, id + '.glb');
  await io.write(file2, doc);
  console.log(id.padEnd(20), size.join(' x '), (fs.statSync(file2).size / 1048576).toFixed(2) + ' MB', '|', note);
}
