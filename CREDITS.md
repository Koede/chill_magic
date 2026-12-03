# Credits and licences

This is the entry point for who made what, and under which licence. Per-folder detail lives next to the assets:

| Area | Where the licence and credit are |
| --- | --- |
| Assets under `assets/` (fonts, sounds, props and more) | [`assets/CREDITS.md`](assets/CREDITS.md) |
| Bulk decor and nature models | [`LICENSES-bulk-decor.md`](LICENSES-bulk-decor.md), [`LICENSES-bulk-nature.md`](LICENSES-bulk-nature.md), and the matching `CATALOGUE-*.json` files |
| Each `web/assets/` folder | The `LICENSES*.md` file and `CATALOGUE*.json` or `catalog.json` in that folder |
| Models kept inside the Godot project for exports (`godot/CircleRoom/model/kitchen/`) | CC0 Poly Haven models (`shelf_01`, `wooden_display_shelves_01`, `hanging_wall_shelf_painted_01`, `stone_fire_pit`, `redwood_lods`), baked from `web/assets/`; their licence entries are in the folders they came from |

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
