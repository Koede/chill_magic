// Packs each fetched model into one .glb under web/assets/bulk-environment/<style>/ and writes the catalogue.
//   cd /tmp/claude/scratch/tools && npm i @gltf-transform/core@4 @gltf-transform/extensions@4 @gltf-transform/functions@4
//   ln -s /tmp/claude/scratch/tools/node_modules scripts/bulk-environment/node_modules   (not committed)
//   node scripts/bulk-environment/build.mjs CACHE_DIR
// Textures are kept as PBR where the source has them. Sources are already 1k/colormap sized, so no resampling is needed.
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {prune, dedup, getBounds, simplify} from '@gltf-transform/functions';
import {MeshoptSimplifier} from 'meshoptimizer';

const MAX_TRIS = 150000;   // scan meshes above this are decimated to it (web budget)
import fs from 'fs'; import path from 'path'; import {fileURLToPath} from 'url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const REPO = path.resolve(HERE, '../..');
const CACHE = path.resolve(process.argv[2]);
const picks = JSON.parse(fs.readFileSync(path.join(HERE, 'picks.json')));
const OUT = path.join(REPO, 'web/assets/bulk-environment');
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);

const entries = [];
const failures = [];
for (const m of picks.models) {
  const kit = picks.kits[m.kit];
  const repo = m.repo || kit.repo;
  const dir = path.join(CACHE, m.id);
  const src = m.kit === 'polyhaven'
    ? path.join(dir, `${m.asset}_1k.gltf`)
    : path.join(dir, 'model.glb');
  try {
    const doc = await io.read(src);
    await doc.transform(prune(), dedup());
    const triCount = () => doc.getRoot().listMeshes().reduce((t, mesh) => t + mesh.listPrimitives().reduce((u, p) => {
      const idx = p.getIndices(); return u + (idx ? idx.getCount() : p.getAttribute('POSITION').getCount()) / 3;
    }, 0), 0);
    const before = triCount();
    let ratio = 1;
    if (before > MAX_TRIS) {
      ratio = +(MAX_TRIS / before).toFixed(4);
      await MeshoptSimplifier.ready;
      await doc.transform(simplify({simplifier: MeshoptSimplifier, ratio, error: 0.001, lockBorder: true}));
      await doc.transform(prune());
    }
    const scene = doc.getRoot().listScenes()[0];
    const b = getBounds(scene);
    const size = [0, 1, 2].map(i => +(b.max[i] - b.min[i]).toFixed(3));
    let tris = 0;
    for (const mesh of doc.getRoot().listMeshes()) for (const p of mesh.listPrimitives()) {
      const idx = p.getIndices();
      tris += (idx ? idx.getCount() : p.getAttribute('POSITION').getCount()) / 3;
    }
    const style = kit.style.toLowerCase();
    const rel = `${style}/${m.id}.glb`;
    fs.mkdirSync(path.join(OUT, style), {recursive: true});
    await io.write(path.join(OUT, rel), doc);
    const bytes = fs.statSync(path.join(OUT, rel)).size;
    const name = m.id.replace(/^(castle|town)-/, '').replace(/-/g, ' ').replace(/\b\w/g, c => c.toUpperCase());
    entries.push({
      id: m.id,
      name,
      group: m.group,
      file: `web/assets/bulk-environment/${rel}`.replace('web/assets/bulk-environment/', ''),
      style: kit.style,
      source: kit.source.replace('{asset}', (m.asset || '').toLowerCase()),
      mirror: m.kit === 'polyhaven'
        ? `https://github.com/zuujis-cc0/${repo}`
        : `https://github.com/zuujis-cc0/${kit.repo}/tree/main/${kit.root.replace(/\/$/, '')}`,
      licence: kit.licence,
      creator: kit.creator,
      attribution_required: false,
      size_m: size,
      tris: Math.round(tris),
      bytes,
      scale_note: m.kit === 'polyhaven'
        ? 'Poly Haven models are real-world metres.'
        : 'Kenney kit native units; bounds recorded as-is (not rescaled). Verify in scene before placing.',
      note: m.note || '',
      decimated: ratio < 1 ? `from ${Math.round(before)} to about ${Math.round(triCount())} triangles` : null,
    });
    console.log(m.id.padEnd(42), size.join(' x ').padEnd(24), String(Math.round(tris)).padStart(6), 'tris', (bytes / 1024).toFixed(0).padStart(6), 'KB');
  } catch (e) {
    failures.push([m.id, String(e.message || e).slice(0, 200)]);
    console.log('FAIL', m.id, String(e.message || e).slice(0, 200));
  }
}
fs.writeFileSync(path.join(OUT, 'CATALOGUE-bulk-environment.json'), JSON.stringify({count: entries.length, models: entries}, null, 1));
console.log('models', entries.length, 'failures', failures.length);
