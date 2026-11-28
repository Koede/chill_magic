# Licences: architecture pack

All items below are from Poly Haven and are dedicated to the public domain under CC0 1.0 (https://polyhaven.com/license). No attribution is required; credit is given here as a courtesy.

Files were downloaded from the zuujis-cc0 CC0 mirror (raw.githubusercontent.com/zuujis-cc0/<repo>/main/...), each checked against the SHA-256 in that repo's MANIFEST.tsv. The mirror's README states the CC0 licence; the Poly Haven page itself was not opened from this session (polyhaven.com is blocked here), so the licence comes from the mirror README and Poly Haven's published licence.

| File | Source (original) | Mirror repo | Licence | Author (as listed by mirror) |
|---|---|---|---|---|
| large_castle_door.glb | https://polyhaven.com/a/large_castle_door | polyhaven-models-architecture | CC0 1.0 | Poly Haven |
| large_iron_gate.glb | https://polyhaven.com/a/large_iron_gate | polyhaven-models-architecture | CC0 1.0 | Poly Haven |
| modular_fort_01.glb | https://polyhaven.com/a/modular_fort_01 | polyhaven-models-architecture | CC0 1.0 | Poly Haven |
| stone_fire_pit.glb | https://polyhaven.com/a/stone_fire_pit | polyhaven-models-architecture | CC0 1.0 | Poly Haven |
| wooden_ladder.glb | https://polyhaven.com/a/wooden_ladder | polyhaven-models-tools-and-equipment | CC0 1.0 | Poly Haven |
| wooden_ladder_02.glb | https://polyhaven.com/a/wooden_ladder_02 | polyhaven-models-tools-and-equipment | CC0 1.0 | Poly Haven |
| barrel_stove.glb | https://polyhaven.com/a/barrel_stove | polyhaven-models-electronics-and-appliances | CC0 1.0 | Poly Haven |
| textures/brown_planks_03/ | https://polyhaven.com/a/brown_planks_03 | polyhaven-textures-wood | CC0 1.0 | Poly Haven |
| textures/beam_wall_01/ | https://polyhaven.com/a/beam_wall_01 | polyhaven-textures-wood | CC0 1.0 | Poly Haven |
| textures/castle_wall_varriation/ | https://polyhaven.com/a/castle_wall_varriation | polyhaven-textures-stone | CC0 1.0 | Poly Haven |

## Notes on the packaging
- Each .glb is the Poly Haven 1K glTF folder packed into a single binary file (.gltf + .bin + textures merged). Geometry and textures are unchanged; textures are already 1K JPEG.
- Texture sets keep only diffuse, normal (OpenGL) and ARM (AO/roughness/metal) maps, which is what the full PBR material needs.
- Poly Haven's original file names are kept under textures/ where a model references them.

## Excluded (checked, not used)
- Khronos Sponza (Models/Sponza in KhronosGroup/glTF-Sample-Assets): licensed under the CRYENGINE Agreement for the model files, which is not one of the allowed licences (CC0, CC-BY and similar). Not pulled.
- OpenGameArt cast-iron stove and Germanic castle tower (zuujis-cc0 mirror of OGA): stylised low-poly look, not in line with the realistic brief. The mirror says CC0, but the OGA pages were not reachable to confirm. Not pulled.
- Kenney kits: stylised, and kept out of this pass.
- CGTrader search results: paid or with unverified licences. Not pulled.
- Quaternius medieval packs (CC0-1.0): low-poly and stylised. Excluded by Forest's rule of realistic PBR only.
