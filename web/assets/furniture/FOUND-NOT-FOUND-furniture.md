# Furniture: found or not found

Checked the 21 items on the furniture list, then searched again for fantasy and medieval pieces. "FOUND" means a free-to-use model is in this folder (file, source, licence). "Closest" means it is in the folder but is not a true match. "NOT FOUND" means nothing usable was pulled in; the note says what to model.

Sources searched:
- Poly Haven CC0, via the zuujis-cc0 GitHub mirror (furniture, decor, storage and leisure repos).
- OpenGameArt CC0 3D entries, via the zuujis-cc0 mirror (all 14 manifests, searched by furniture keyword).
- Khronos glTF samples.
- Web search. Free marketplaces (CGTrader, Sketchfab, Coohom, TurboSquid) were searched for wing-back, writing desk and hat or coat stand. Their listings have paid or proprietary terms that can't be confirmed as free-to-use, so none were downloaded.

| # | Item | Status | File(s) | Source / licence | Note |
|---|---|---|---|---|---|
| 1 | Stools | FOUND | `stool/wooden_stool_01`, `stool/wooden_stool_02`, `stool/folding_wooden_stool`, `stool/painted_wooden_stool`, `stool/metal_stool_01`, `stool/wooden-stool` | Poly Haven CC0; OpenGameArt CC0 | `wooden-stool` is a green painted stool (OpenGameArt), good for a cottage or tavern. |
| 2 | Three-legged stool | NOT FOUND | none | none | Model: round seat, three turned legs, about 0.45 m high, plain oak. |
| 3 | Benches | FOUND | `bench/painted_wooden_bench`, `bench/medieval-chair-01` | Poly Haven CC0; OpenGameArt CC0 | `medieval-chair-01` is a carved-arch bench with no backrest, so it is a bench, not a chair. |
| 4 | Chest | FOUND | `chest/treasure_chest`, `chest/evil-lost-ark-chest` | Poly Haven CC0; OpenGameArt CC0 | `evil-lost-ark-chest` is in the chest row and scaled to about 1 m long. Its FBX unit scale was unclear, so the scale was set by eye. |
| 5 | Iron-banded trunk | FOUND (closest) | `chest/evil-lost-ark-chest` | OpenGameArt CC0 | Wooden slats with metal straps and studs, fantasy style. Checked by render, not against a reference. |
| 6 | Dresser with drawers | FOUND | `dresser/vintage_wooden_drawer_01`, `dresser/drawer_cabinet`, `dresser/vintage_cabinet_01` | Poly Haven CC0 | Three options; `vintage_cabinet_01` is 61k tris. |
| 7 | Nightstand | FOUND | `nightstand/ClassicNightstand_01`, `nightstand/painted_wooden_nightstand` | Poly Haven CC0 | |
| 8 | Small round side table | FOUND | `side-table/side_table_01`, `side-table/round_wooden_table_01` | Poly Haven CC0 | `round_wooden_table_01` is 1.4 m across, so check it is not too big for a side table. |
| 9 | Bookshelf ladder | NOT FOUND | none | none | Poly Haven `wooden_ladder` is a plain ladder, not pulled. Model: wooden rail with hooks, leaning on a shelf. |
| 10 | Bar cart | FOUND (closest) | `bar-cart/CoffeeCart_01` | Poly Haven CC0 | Coffee cart, 2.2 m long. Trim or swap for a bar cart later. |
| 11 | Hat stand | NOT FOUND | none | none | Model: turned post, base, four hooks. |
| 12 | Coat tree | NOT FOUND | none | none | Model: tall pole with arms and hooks, round base. |
| 13 | Dressing screen | FOUND | `dressing-screen/chinese_screen_panels` | Poly Haven CC0 | Three-panel folding screen. |
| 14 | Rocking chair | FOUND | `rocking-chair/Rockingchair_01` | Poly Haven CC0 | |
| 15 | Footstool | FOUND | `footstool/Ottoman_01` | Poly Haven CC0 | |
| 16 | Hanging wall shelf | NOT FOUND | none | none | `Shelf_01` and `wooden_display_shelves_01` are floor-standing (pulled as closest, in `wall-shelf/`). Model: plank with two brackets, mounted on a wall. |
| 17 | Wing-back chair | NOT FOUND | none | none | Only paid marketplace listings found. Khronos SheenChair is a tufted armchair, not a wing-back, so not pulled. Model: high wings, tufted seat, arms. |
| 18 | Spindle chair | NOT FOUND | none | none | Model: ladder back of turned spindles, rush seat. |
| 19 | Writing desk | NOT FOUND | none | none | Poly Haven `metal_office_desk` and `SchoolDesk_01` are not writing desks, so not pulled. Model: slope-top desk with pigeonholes and drawers. |
| 20 | Tea table | FOUND | `tea-table/chinese_tea_table` | Poly Haven CC0 | Low table, 0.84 m across. |
| 21 | Bookcase | FOUND | `bookcase/wooden_bookshelf_worn`, `bookcase/old-bookshelf` | Poly Haven CC0; OpenGameArt CC0 | `old-bookshelf` is a 2 m tall, dark shelf with old books (OpenGameArt). Its OBJ scale was unclear, so it was set by eye. |

## Fantasy and medieval finds

- `evil-lost-ark-chest` (chest, closest to the iron-banded trunk)
- `medieval-chair-01` (bench)
- `old-bookshelf` (bookcase)
- `wooden-stool` (stool)

## Not pulled, on purpose

- Quaternius and other low-poly packs. The brief asks for realistic or lightly stylised models, and the earlier Kingdom of Oort low-poly props were already turned down.
- `medieval-chair-02` (OpenGameArt). Thick, rounded legs look cartoonish, so it was left out.
- `bedside-table` (OpenGameArt). It is a nightstand, and there are already two.
- OpenGameArt `old-shelves`, `single-drawer` and `buffet-table`. They are Blender (.blend) files only, and Blender isn't available here to convert them.
- Khronos `SheenChair` (CC-BY 4.0). It is a tufted armchair, not a wing-back.

## Not checked

- The OpenGameArt pages were not opened, so their licence is taken from the zuujis-cc0 mirror README, which says the 3D entries are CC0. Artist credits for those four are not recorded.
- The unit scale of the OpenGameArt FBX and OBJ files was unclear. Each was scaled by eye against a reference size, not checked against a true measurement.
- Models were rendered in software GL only, not on a real GPU.
