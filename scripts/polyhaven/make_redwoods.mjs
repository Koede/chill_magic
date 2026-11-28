// Build the redwood-forest tree set: three conifer variants, each with three LODs in one GLB.
//
//   npm i @gltf-transform/core@4 @gltf-transform/extensions@4 @gltf-transform/functions@4 meshoptimizer@0.22
//   node scripts/polyhaven/make_redwoods.mjs web/assets/bulk-nature/trees-and-logs/fir_tree_01.glb web/assets/forest/redwood_lods.glb
//
// Source: Poly Haven "Fir Tree 01" (CC0), already in the repo. It has three variants (a, b, c) of about 46k triangles.
// Same approach as decimate_trees.mjs: the needle sprays ("twig" primitive) are thinned island by island and the kept
// sprays are scaled up to keep the canopy's coverage; trunk and boughs go through meshoptimizer. Each variant becomes
// three nodes (<v>_LOD0, _LOD1, _LOD2) sharing materials; view distances are in the root extras. The sprays' alpha was
// lost in the bulk conversion, so they are rendered opaque (the dilated green fill reads as dense needles from a distance).
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {prune, dedup, weld, simplifyPrimitive} from '@gltf-transform/functions';
import {MeshoptSimplifier} from 'meshoptimizer';
import fs from 'fs';

const [SRC, OUT] = process.argv.slice(2);
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
await MeshoptSimplifier.ready;
const BUDGET = [9000, 2400, 500], DIST = [0, 38, 95], LEAF_SHARE = .8;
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

const doc = await io.read(SRC), root = doc.getRoot(), scene = root.listScenes()[0];
for (const m of root.listMaterials()) { m.setAlphaMode('OPAQUE'); m.setDoubleSided(true); }
for (const mesh of root.listMeshes()) for (const p of mesh.listPrimitives()) for (const sem of p.listSemantics()) if (sem.startsWith('COLOR_')) p.setAttribute(sem, null);
await doc.transform(weld());
const report = [], variants = root.listNodes().filter(n => n.getMesh());
for (const node of variants) {
  const srcMesh = node.getMesh(), prims0 = srcMesh.listPrimitives(), total = prims0.reduce((a, p) => a + tris(p), 0);
  const isLeaf = p => /twig/.test(p.getMaterial().getName());
  const leafTris = prims0.filter(isLeaf).reduce((a, p) => a + tris(p), 0), woodTris = total - leafTris;
  const v = node.getName().replace(/_LOD0$/, '').replace('fir_tree_01_', 'redwood_');
  for (let L = 0; L < 3; L++) {
    seed = 4711 + L; const mesh = doc.createMesh(v + '_LOD' + L);
    for (const p0 of prims0) {
      const p = p0.clone(); for (const sem of p.listSemantics()) p.setAttribute(sem, p0.getAttribute(sem).clone()); p.setIndices(p0.getIndices().clone());
      if (isLeaf(p0)) {
        const lb = BUDGET[L] * LEAF_SHARE * tris(p0) / leafTris, {count} = islands(p.getIndices().getArray(), p.getAttribute('POSITION').getCount());
        thinLeaves(doc, p, Math.min(1, lb / (count * 5)));
        simplifyPrimitive(p, {simplifier: MeshoptSimplifier, ratio: Math.min(1, lb / tris(p)), error: .02, lockBorder: false});
      } else {
        const wb = BUDGET[L] * (1 - LEAF_SHARE) * tris(p0) / woodTris, n = islands(p.getIndices().getArray(), p.getAttribute('POSITION').getCount()).count;
        dropSmallIslands(p, Math.max(0, 1 - wb / (n * 8)));
        simplifyPrimitive(p, {simplifier: MeshoptSimplifier, ratio: Math.min(1, wb / Math.max(1, tris(p))), error: [.03, .2, 1][L], lockBorder: false});
      }
      mesh.addPrimitive(p);
    }
    const n = doc.createNode(v + '_LOD' + L).setMesh(mesh); scene.addChild(n);
    report.push(n.getName() + ' ' + mesh.listPrimitives().reduce((a, p) => a + tris(p), 0));
  }
}
for (const n of variants) { n.setMesh(null); scene.removeChild(n); }
root.listScenes()[0].setExtras({lodDistance: DIST, source: 'https://polyhaven.com/a/fir_tree_01', licence: 'CC0-1.0'});
const buf = root.listBuffers()[0]; for (const a of root.listAccessors()) a.setBuffer(buf); for (const x of root.listBuffers()) if (x !== buf) x.dispose();
await doc.transform(prune(), dedup());
fs.mkdirSync(OUT.replace(/[^/]*$/, ''), {recursive: true});
await io.write(OUT, doc);
console.log(report.join(' | '), (fs.statSync(OUT).size / 1048576).toFixed(2) + ' MB');
