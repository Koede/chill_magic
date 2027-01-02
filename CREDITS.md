# Credits and licences

This is the entry point for who made what, and under which licence. Per-folder detail lives next to the assets:

| Area | Where the licence and credit are |
| --- | --- |
| Assets under `assets/` (fonts, sounds, props and more) | [`assets/CREDITS.md`](assets/CREDITS.md) |
| Bulk decor and nature models | [`LICENSES-bulk-decor.md`](LICENSES-bulk-decor.md), [`LICENSES-bulk-nature.md`](LICENSES-bulk-nature.md), and the matching `CATALOGUE-*.json` files |
| Each `web/assets/` folder | The `LICENSES*.md` file and `CATALOGUE*.json` or `catalog.json` in that folder |

## Credits that must be shown (CC-BY)

| File | Work and author | Licence |
| --- | --- | --- |
| `godot/CircleRoom/model/polish/props/seashell_spiral.glb` | [Seashell](https://poly.pizza/m/5ovn4mnRejL) by Poly by Google, via Poly Pizza | [CC-BY 3.0](https://creativecommons.org/licenses/by/3.0/) |
| `godot/CircleRoom/model/shells/clam.glb` | [Clam](https://poly.pizza/m/7UsYZIZ_rhU) by Poly by Google, via Poly Pizza. Parted into two halves in code so it opens. | [CC-BY 3.0](https://creativecommons.org/licenses/by/3.0/) |
| `godot/CircleRoom/model/shells/nautilus.glb` | [Nautilus shell](https://poly.pizza/m/bceVxKNzLaJ) by Poly by Google, via Poly Pizza | [CC-BY 3.0](https://creativecommons.org/licenses/by/3.0/) |

## Checks made for this file

- Every `.glb` model in the repository (538) was searched for in the licence and catalogue files. 533 are named in one. The five below are not.
- The web asset folders with an `Unknown` or `UNKNOWN` licence entry are listed below.
- The licence of each named model was not re-verified one by one. The per-folder files are the record.

## Models not yet credited

These five have no licence entry in any file in the repository. Add a row to the folder's licence file once the source and licence are known.

| File | Note |
| --- | --- |
| `web/assets/plants-instruments/island_tree_01_lods.glb` | No licence entry |
| `web/assets/plants-instruments/tree_small_02_lods.glb` | No licence entry |
| `web/assets/plants-instruments/jacaranda_tree_lods.glb` | No licence entry |
| `web/assets/bulk-decor/curios/chronographwatch.glb` | No licence entry |
| `web/assets/bulk-decor/curios/antiquecamera.glb` | No licence entry |

## Unknown or unverified licences

| File | Status | Where stated |
| --- | --- | --- |
| `web/assets/bulk-characters/unverified/baldman-painted-rigged.glb` | UNKNOWN. Source page could not be checked. | `web/assets/bulk-characters/LICENSES-bulk-characters.md` |
| `web/assets/bulk-characters/unverified/female-basic-painted-rigged.glb` | UNKNOWN | same |
| `web/assets/bulk-characters/unverified/emopreben-man-model-1.glb` | UNKNOWN | same |
| `web/assets/g2-study-magic-light-tavern/` WaterBottle | Author unknown | `web/assets/g2-study-magic-light-tavern/LICENSES.md` |

Models in `unverified/` should not ship until their licence is confirmed.

## Scanned surfaces (Godot)

The shared surfaces in `godot/CircleRoom/model/polish/tex` are made by `scripts/godot/make_real_surfaces.py` from these [Poly Haven](https://polyhaven.com/textures) scans (CC0): `caban`, `castle_wall_slates`, `checkered_pavement_tiles`, `clay_plaster`, `crepe_satin`, `dark_paneled_wood`, `dark_wood`, `dark_wooden_planks`, `floor_pebbles_01`, `herringbone_brick`, `interior_tiles`, `jersey_melange`, `large_red_bricks`, `leather_white`, `marble_01`, `metal_grate_rusty`, `metal_plate_02`, `monastery_stone_floor`, `oak_wood_planks`, `old_wood_floor`, `painted_plaster_wall`, `poly_wool_herringbone`, `red_brick`, `rock_boulder_dry`, `rock_face_03`, `rock_surface`, `rough_linen`, `rough_pine_door`, `rough_wood`, `rustic_stone_wall`, `sandstone_blocks_05`, `slate_floor`, `stone_block_wall`, `stone_pathway`, `stone_wall`, `terracotta_floor_tiles`, `velour_velvet`, `wooden_panels`.

Scanned models: `godot/CircleRoom/model/forest` is made by `scripts/godot/make_forest_models.py`, `godot/CircleRoom/model/furniture` by `scripts/godot/make_furniture.py` and `godot/CircleRoom/model/plants` by `scripts/godot/make_plants.py` from [Poly Haven](https://polyhaven.com/models) scans (CC0): `fir_sapling_medium`, `fern_02`, `rock_moss_set_02`, `shrub_03`, `shrub_04`, `mossy_rock`, `bark_brown_02`, `forest_leaves_02`, `forest_ground_04`, `WoodenChair_01`, `painted_wooden_chair_02`, `anthurium_botany_01`, `pachira_aquatica_01`, `calathea_orbifolia_01`, `potted_plant_04`.

Photoreal people: the residents in `godot/CircleRoom/model/folk/` (all but Elenwë, Juniper, Wynn, Maren and the animals) are made by `scripts/godot/make_person.py` from the recipes in `scripts/godot/people.py`, out of the [MakeHuman](http://www.makehumancommunity.org) system assets and its community asset packs (CC0): each recipe names the skins, eyes, brows, lashes, teeth and garments it uses, and a name's first part is its maker's (toigo, cortu, jujube, aethelraed, jartur69, onlytheghosts, cutoff3d and others). Hair and beards are made by `scripts/godot/hair_cards.py`, woven and dyed cloth, aprons, shawls and scarves by `scripts/godot/cloth.py`.
