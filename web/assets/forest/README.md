# Redwood forest trees

`redwood_lods.glb`: three conifer variants (`redwood_a/b/c`), each with `_LOD0`, `_LOD1`, `_LOD2` nodes (about 5k, 2k and 450 triangles), sharing materials. Used by `web/tower/exterior.html`, which stretches them into redwoods and draws them as instanced meshes.

- Source: Poly Haven "Fir Tree 01" (https://polyhaven.com/a/fir_tree_01), CC0-1.0, Rico Cilliers and Rob Tuytel. Already in the repo at `web/assets/bulk-nature/trees-and-logs/fir_tree_01.glb`.
- Rebuild: `node scripts/polyhaven/make_redwoods.mjs web/assets/bulk-nature/trees-and-logs/fir_tree_01.glb web/assets/forest/redwood_lods.glb` (needs `@gltf-transform/*` and `meshoptimizer`, see the script header).
