# Group 2 catalogue: study, magic, lighting and tavern

Format for all files: GLB (glTF 2.0 binary) with textures embedded. Each file was converted with Blender 5.0 (headless) and re-imported to confirm it loads. Verification was by load and counts only (meshes, materials, images, triangles); no rendered previews were made, so the realism verdicts rest on the source and its scan/PBR provenance, not on a visual check.

| Name | File | Source URL | Author | Exact licence | Format | Realism verdict | What it replaces |
|---|---|---|---|---|---|---|---|
| Oak wine barrel | oak_wine_barrel.glb | https://polyhaven.com/a/wine_barrel_01 | James Ray Cock | CC0 1.0 (Poly Haven policy) | GLB, 1 material, 3 textures, ~10.8k tris | Realistic (photogrammetry/PBR, 1k) | Tavern 10, small barrel with tap (no tap included) |
| Wooden barrel stack | wooden_barrel_stack.glb | https://polyhaven.com/a/wooden_barrels_01 | James Ray Cock | CC0 1.0 (Poly Haven policy) | GLB, 3 materials, 9 textures, ~33k tris | Realistic (PBR, 1k) | Tavern 10, barrel (stack of several) |
| Industrial barrel | barrel_industrial_01.glb | https://polyhaven.com/a/Barrel_01 | Jorge Camacho | CC0 1.0 (Poly Haven policy) | GLB, 1 material, 3 textures, ~2.7k tris | Realistic (PBR, 1k); material not inspected | Tavern 10, barrel (alternative) |
| Round wicker basket | wicker_basket_round.glb | https://polyhaven.com/a/wicker_basket_01 | Kuutti Siitonen | CC0 1.0 (Poly Haven policy) | GLB, 1 material, 3 textures, ~22k tris | Realistic (scan/PBR, 1k) | Tavern 17, wicker basket; Lighting 9, log basket (as a log holder) |
| Tall wicker basket | wicker_basket_tall.glb | https://polyhaven.com/a/wicker_basket_02 | Kuutti Siitonen | CC0 1.0 (Poly Haven policy) | GLB, 1 material, 3 textures, ~18k tris | Realistic (scan/PBR, 1k) | Tavern 17, wicker basket (second form) |
| Vintage electric kettle | kettle_vintage.glb | https://polyhaven.com/a/vintage_electric_kettle | SV Garip | CC0 1.0 (Poly Haven policy) | GLB, 2 materials, 4 textures, ~15k tris | Realistic, PARTIAL match: electric kettle, not a stove kettle | Tavern 27, kettle (partial) |
| Enamel pot | enamel_pot_cauldron.glb | https://polyhaven.com/a/pot_enamel_01 | Kuutti Siitonen | CC0 1.0 (Poly Haven policy) | GLB, 1 material, 3 textures, ~11k tris | Realistic, PARTIAL match: enamel pot, not a cauldron on legs | Group 2 cauldron (partial); Tavern 9 stew pot (alternative) |
| Fancy picture frame | picture_frame_fancy.glb | https://polyhaven.com/a/fancy_picture_frame_02 | Rob Tuytel (scan and painting); Rico Cilliers (modelling) | CC0 1.0 (Poly Haven policy) | GLB, 2 materials, 6 textures, ~35k tris | Realistic, PARTIAL match: frame only, no map | Study-magic, framed map (frame only) |
| Cheese box | cheese_box.glb | https://polyhaven.com/a/CheeseBox_01 | Gabriel Radic | CC0 1.0 (Poly Haven policy) | GLB, 1 material, 3 textures, ~0.9k tris | Realistic, PARTIAL match: a wooden cheese box, not a cheese wheel | Tavern 6, cheese wheel (partial, box form only) |
| Lantern 01 | lantern_01.glb | https://polyhaven.com/a/Lantern_01 | Rajil Jose Macatangay | CC0 1.0 (Poly Haven policy) | GLB, 2 materials, 4 textures, ~34k tris | Realistic (PBR, 1k); not a paper lantern | Not a target match; extra lantern for lighting |
| Chandelier 03 | chandelier_03.glb | https://polyhaven.com/a/Chandelier_03 | Kirill Sannikov | CC0 1.0 (Poly Haven policy) | GLB, 2 materials, 4 textures, ~29k tris | Realistic (PBR, 1k) | Lighting, small chandelier (extra option; group 1 already has two) |
| Water bottle | water_bottle.glb | https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/WaterBottle | Not read from metadata (Khronos sample asset) | Model files CC0 1.0; LICENSE.md metadocs CC-BY 4.0 | GLB, 1 material, 4 textures, ~4.5k tris | Realistic, PARTIAL match: a plain water bottle, not a potion bottle | Study-magic, potion bottles (partial shape); Tavern 7, wine bottle (alternative) |

## Notes

- Poly Haven info API returned an empty `license` field; the licence stated here is Poly Haven's published policy that its assets are CC0. Recheck on the asset page if exact per-asset terms matter.
- Poly Haven's `wicker_basket_01` and `wicker_basket_02` are present in the API now. The earlier FOUND-NOT-FOUND notes said they were not in the manifests; this is a discrepancy worth checking against the mirror used before.
- Not in this folder: any model for the other NOT FOUND items (see the note lines appended to the FOUND-NOT-FOUND files and LICENSES.md).
