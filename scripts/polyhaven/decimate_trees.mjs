// Decimate Poly Haven's three heavy trees (island_tree_01, jacaranda_tree, tree_small_02) into web GLBs with three LODs.
//
//   npm i @gltf-transform/core@4 @gltf-transform/extensions@4 @gltf-transform/functions@4 meshoptimizer@0.22
//   node scripts/polyhaven/decimate_trees.mjs SRC_DIR OUT_DIR [TEX_DIR]
//
// SRC_DIR/<asset>/<asset>_1k.gltf comes from the zuujis-cc0 mirror (checked against its MANIFEST.tsv SHA-256).
// TEX_DIR (optional) holds smaller copies of the JPGs with the same file names; when given they replace the 1k ones.
//
// What it does, per tree:
//   - Leaves are modelled leaf by leaf (about 20 triangles each, opaque JPG textures, no alpha), so a plain simplifier eats
//     them. Instead each leaf is an "island" (connected triangles): a seeded share of the islands is kept and each kept leaf
//     is scaled up about its own centre so the canopy keeps its coverage, then the simplifier trims each leaf's triangles.
//   - Trunk and branches go through meshoptimizer's simplifier with an error bound.
//   - Leaves change from BLEND to OPAQUE (the texture has no alpha, BLEND only causes sorting trouble). Vertex colours,
//     which the source uses for wind weights and three.js would multiply into the albedo, are dropped.
//   - All three LODs live in one GLB as nodes LOD0, LOD1, LOD2 sharing materials and textures; distances in node extras.
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {prune, dedup, weld, simplifyPrimitive, getBounds} from '@gltf-transform/functions';
import {MeshoptSimplifier} from 'meshoptimizer';
import fs from 'fs'; import path from 'path';

const [SRC, OUT, TEX] = process.argv.slice(2);
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
await MeshoptSimplifier.ready;

// triangle budgets per LOD (whole tree), and the camera distance (m) each LOD starts at
const TREES = {
  island_tree_01: {budget: [60000, 20000, 6000], dist: [0, 18, 45]},
  tree_small_02: {budget: [60000, 20000, 6000], dist: [0, 16, 40]},
  jacaranda_tree: {budget: [90000, 30000, 9000], dist: [0, 40, 100]},
};
const LEAF_SHARE = .72;

let seed = 1;
const rnd = () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296; };
const tris = p => p.getIndices().getCount() / 3;

function islands(idx, nv) {
  const par = new Int32Array(nv); for (let i = 0; i < nv; i++) par[i] = i;
  const f = x => { while (par[x] !== x) { par[x] = par[par[x]]; x = par[x]; } return x; };
  for (let i = 0; i < idx.length; i += 3) { const a = f(idx[i]); par[f(idx[i + 1])] = a; par[f(idx[i + 2])] = a; }
  const map = new Map(), triIsland = new Int32Array(idx.length / 3);
  for (let t = 0; t < triIsland.length; t++) { const r = f(idx[t * 3]); if (!map.has(r)) map.set(r, map.size); triIsland[t] = map.get(r); }
  return {count: map.size, triIsland};
}

// keep a share of the leaf islands, scale the kept ones about their centres, rebuild the index buffer
function thinLeaves(doc, prim, keep) {
  const idxA = prim.getIndices(), idx = idxA.getArray(), posA = prim.getAttribute('POSITION'), pos = posA.getArray().slice();
  const {count, triIsland} = islands(idx, posA.getCount());
  const kept = new Uint8Array(count); for (let i = 0; i < count; i++) kept[i] = rnd() < keep ? 1 : 0;
  const s = Math.min(1.75, Math.pow(keep, -.42));
  const cx = new Float64Array(count), cy = new Float64Array(count), cz = new Float64Array(count), cn = new Float64Array(count);
  const vIsland = new Int32Array(posA.getCount()).fill(-1);
  for (let t = 0; t < triIsland.length; t++) for (let k = 0; k < 3; k++) vIsland[idx[t * 3 + k]] = triIsland[t];
  for (let v = 0; v < vIsland.length; v++) { const i = vIsland[v]; if (i < 0) continue; cx[i] += pos[v * 3]; cy[i] += pos[v * 3 + 1]; cz[i] += pos[v * 3 + 2]; cn[i]++; }
  for (let v = 0; v < vIsland.length; v++) { const i = vIsland[v]; if (i < 0 || !kept[i]) continue;
    const x = cx[i] / cn[i], y = cy[i] / cn[i], z = cz[i] / cn[i];
    pos[v * 3] = x + (pos[v * 3] - x) * s; pos[v * 3 + 1] = y + (pos[v * 3 + 1] - y) * s; pos[v * 3 + 2] = z + (pos[v * 3 + 2] - z) * s; }
  const out = []; for (let t = 0; t < triIsland.length; t++) if (kept[triIsland[t]]) out.push(idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]);
  posA.setArray(pos);
  idxA.setArray(new Uint32Array(out));
}

// remove the given share of a primitive's islands, smallest (by bounding-box diagonal) first: twigs before boughs
function dropSmallIslands(prim, share) {
  const idxA = prim.getIndices(), idx = idxA.getArray(), pos = prim.getAttribute('POSITION').getArray();
  const {count, triIsland} = islands(idx, pos.length / 3);
  if (count < 20 || share <= 0) return;
  const mn = new Float64Array(count * 3).fill(1e9), mx = new Float64Array(count * 3).fill(-1e9);
  for (let t = 0; t < triIsland.length; t++) for (let k = 0; k < 3; k++) { const v = idx[t * 3 + k], i = triIsland[t];
    for (let a = 0; a < 3; a++) { const c = pos[v * 3 + a]; if (c < mn[i * 3 + a]) mn[i * 3 + a] = c; if (c > mx[i * 3 + a]) mx[i * 3 + a] = c; } }
  const size = new Float64Array(count); for (let i = 0; i < count; i++) size[i] = Math.hypot(mx[i * 3] - mn[i * 3], mx[i * 3 + 1] - mn[i * 3 + 1], mx[i * 3 + 2] - mn[i * 3 + 2]);
  const cut = share <= 0 ? -1 : [...size].sort((a, b) => a - b)[Math.min(count - 1, Math.floor(count * share))];
  const out = []; for (let t = 0; t < triIsland.length; t++) if (size[triIsland[t]] >= cut) out.push(idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]);
  idxA.setArray(new Uint32Array(out));
}

for (const [asset, cfg] of Object.entries(TREES)) {
  const dir = path.join(SRC, asset), gltf = fs.readdirSync(dir).find(f => f.endsWith('.gltf'));
  const doc = await io.read(path.join(dir, gltf));
  const root = doc.getRoot(), scene = root.listScenes()[0];
  for (const m of root.listMaterials()) if (m.getAlphaMode() === 'BLEND') m.setAlphaMode('OPAQUE');
  // drop vertex colours (wind weights) and unused uv sets
  for (const mesh of root.listMeshes()) for (const p of mesh.listPrimitives()) {
    for (const sem of p.listSemantics()) if (sem.startsWith('COLOR_')) p.setAttribute(sem, null);
    const m = p.getMaterial(), uses1 = m && [m.getBaseColorTextureInfo(), m.getNormalTextureInfo(), m.getMetallicRoughnessTextureInfo()].some(t => t && t.getTexCoord() === 1);
    if (!uses1 && p.getAttribute('TEXCOORD_1')) p.setAttribute('TEXCOORD_1', null);
  }
  await doc.transform(weld());
  const srcMesh = root.listMeshes()[0], srcNode = root.listNodes().find(n => n.getMesh() === srcMesh);
  const srcPrims = srcMesh.listPrimitives(), total = srcPrims.reduce((a, p) => a + tris(p), 0);
  const isLeaf = p => /leaves/.test(p.getMaterial().getName());
  const leafTris = srcPrims.filter(isLeaf).reduce((a, p) => a + tris(p), 0), woodTris = total - leafTris;
  const report = [];
  for (let L = 0; L < 3; L++) {
    seed = 4711 + L;
    const budget = cfg.budget[L], mesh = doc.createMesh(asset + '_LOD' + L);
    for (const p0 of srcPrims) {
      const p = p0.clone(); for (const sem of p.listSemantics()) p.setAttribute(sem, p0.getAttribute(sem).clone()); p.setIndices(p0.getIndices().clone());
      if (isLeaf(p0)) {
        const lb = budget * LEAF_SHARE * tris(p0) / leafTris, {count} = islands(p.getIndices().getArray(), p.getAttribute('POSITION').getCount());
        const keep = Math.min(1, lb / (count * 5));        // aim for about 5 triangles per kept leaf
        thinLeaves(doc, p, keep);
        simplifyPrimitive(p, {simplifier: MeshoptSimplifier, ratio: Math.min(1, lb / tris(p)), error: .02, lockBorder: false});
      } else {
        const wb = budget * (1 - LEAF_SHARE) * tris(p0) / woodTris;
        // a branch island cannot go below about 8 triangles without breaking, so the budget decides how many twigs stay:
        // the thinnest (smallest) go first, boughs and trunk always stay
        const n = islands(p.getIndices().getArray(), p.getAttribute('POSITION').getCount()).count;
        dropSmallIslands(p, Math.max(0, 1 - wb / (n * 8)));
        simplifyPrimitive(p, {simplifier: MeshoptSimplifier, ratio: Math.min(1, wb / tris(p)), error: [.03, .2, 1][L], lockBorder: false});
      }
      mesh.addPrimitive(p);
    }
    const node = doc.createNode('LOD' + L).setMesh(mesh).setExtras({lodDistance: cfg.dist[L]});
    srcNode.addChild(node);
    report.push('LOD' + L + ' ' + mesh.listPrimitives().map(p => p.getMaterial().getName().replace(asset + '_', '') + ':' + tris(p)).join(' ') + ' = ' + mesh.listPrimitives().reduce((a, p) => a + tris(p), 0));
  }
  srcNode.setMesh(null); srcNode.setName(asset).setExtras({lods: cfg.dist, source: 'https://polyhaven.com/a/' + asset, licence: 'CC0-1.0'});
  // leaf cards: the baked alpha (leaf shape) lives in the PNG; the leaf material becomes an alpha-masked material
  for (const m of root.listMaterials()) if (/leaves/.test(m.getName())) { m.setAlphaMode('MASK'); m.setAlphaCutoff(.5); m.setDoubleSided(true); }
  if (TEX) for (const tex of root.listTextures()) {
    const base = path.basename(tex.getURI()), png = path.join(TEX, base.replace(/\.jpg$/, '.png')), f = path.join(TEX, base);
    if (/leaves_diff/.test(base) && fs.existsSync(png)) { tex.setImage(fs.readFileSync(png)); tex.setMimeType('image/png'); tex.setURI(base.replace(/\.jpg$/, '.png')); }
    else if (fs.existsSync(f)) tex.setImage(fs.readFileSync(f));
  }
  const buf = root.listBuffers()[0]; for (const a of root.listAccessors()) a.setBuffer(buf); for (const x of root.listBuffers()) if (x !== buf) x.dispose();
  await doc.transform(prune(), dedup());
  const b = getBounds(scene), file = path.join(OUT, asset + '_lods.glb');
  await io.write(file, doc);
  console.log(asset, 'source', total, 'tris;', report.join(' | '), '|', [0, 1, 2].map(i => (b.max[i] - b.min[i]).toFixed(2)).join(' x '), 'm', (fs.statSync(file).size / 1048576).toFixed(2) + ' MB');
}
