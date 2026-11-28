# Licences and attribution: clothing and closet

Models pulled in for the clothing and closet group. Each row names the source page, the licence checked on that page or in the file's own licence text, and whether credit is needed. Files are GLB, with textures resized to 1024 px (512 px for props under 0.5 m) and compressed.

| File | Item it covers | Source | Licence | Author | Attribution |
| --- | --- | --- | --- | --- | --- |
| `gloves-garden.glb` | Gloves | https://polyhaven.com/a/garden_gloves_01 (mirror: zuujis-cc0, SHA-256 checked) | CC0 1.0 | Poly Haven (named on the source page) | Not required |
| `boots-rubber.glb` | Riding boots (stand-in) | https://polyhaven.com/a/rubber_boots (mirror: zuujis-cc0, SHA-256 checked) | CC0 1.0 | Poly Haven (named on the source page) | Not required |
| `hat-fishermans.glb` | Hat (stand-in for the wizard hat) | https://polyhaven.com/a/fishermans_hat (mirror: zuujis-cc0, SHA-256 checked) | CC0 1.0 | Poly Haven (named on the source page) | Not required |
| `bench-painted-wood.glb` | Closet bench | https://polyhaven.com/a/painted_wooden_bench (mirror: zuujis-cc0, SHA-256 checked) | CC0 1.0 | Poly Haven (named on the source page) | Not required |
| `rack-worn-metal.glb` | Shoe rack (stand-in) | https://polyhaven.com/a/worn_metal_rack (mirror: zuujis-cc0, SHA-256 checked) | CC0 1.0 | Poly Haven (named on the source page) | Not required |
| `chest-treasure.glb` | Trunk (closest match) | https://polyhaven.com/a/treasure_chest (mirror: zuujis-cc0, SHA-256 checked) | CC0 1.0 | Poly Haven (named on the source page) | Not required. Mesh simplified to 20% of its triangles. |
| `shoe-variants.glb` | Shoe (stand-in for a shoe on the rack) | https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/MaterialsVariantsShoe | CC-BY 4.0 (`LICENSE.md` in the Khronos folder) | © 2021, Shopify | **Required.** "Materials Variants Shoe" by Shopify, CC BY 4.0, https://creativecommons.org/licenses/by/4.0/legalcode. Keeps the Beach, Midnight and Street colour variants. |

## Already in the repo (not copied into this folder)

These were pulled earlier for the props set. They cover items on the list, so they are referenced, not duplicated.

| File | Item it covers | Path | Licence |
| --- | --- | --- | --- |
| `vintage_suitcase.glb` | Suitcase | `assets/props/polyhaven/vintage_suitcase.glb` | CC0 (Poly Haven) |
| `wicker_basket_01.glb` | Laundry basket | `assets/props/polyhaven/wicker_basket_01.glb` | CC0 (Poly Haven) |
| `ornate_mirror_01.glb` | Mirror (not full length) | `assets/props/polyhaven/ornate_mirror_01.glb` | CC0 (Poly Haven) |

## Checked and not used

| Source | Why not |
| --- | --- |
| OpenGameArt `belt_1` (https://opengameart.org/content/belt, CC0 per its credits.txt) | The OBJ is a 2 m ring (torus), not a waist belt. |
| OpenGameArt `fem_mannequin.blend` (dress form lead) | Only a `.blend` is in the mirror, and there is no Blender in the cloud to export it. Licence not verified. |
| OpenGameArt `lowpoly-shoe` (sneakers) | Low-poly and cartoonish. The brief asks for realistic models. |
| Quaternius packs (`modular_women`, `rpg_items_pack`) | Low-poly, flat-colour and stylised. Forest asked for realistic PBR only, so none were pulled. |
| Poly Haven `katana_stand_01` (umbrella stand lead) | A weapon stand, not an umbrella stand. |

Models are fetched from the zuujis-cc0 GitHub mirror, which copies Poly Haven files with their SHA-256 hashes. Fetch and convert scripts: `scripts/model-packs/clothing-closet/`.
