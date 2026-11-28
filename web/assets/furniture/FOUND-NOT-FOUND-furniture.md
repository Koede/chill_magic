# Furniture: found or not found

Checked the 21 items on the furniture list. "FOUND" means a free-to-use model is in this folder (file, source, licence). "Closest" means it is in the folder but is not a true match. "NOT FOUND" means nothing usable was pulled in; the note says what to model.

Style rule (from Forest): realistic, high-quality PBR models only. No low-poly, flat-colour, cartoon or stylised sets. Poly Haven photoscanned and PBR models are in; OpenGameArt models were removed under this rule.

Sources searched:
- Poly Haven CC0, via the zuujis-cc0 GitHub mirror (furniture, decor, storage and leisure repos).
- Khronos glTF samples.
- Web search. Free marketplaces (CGTrader, Sketchfab, Coohom, TurboSquid) were searched for wing-back, writing desk and hat or coat stand. Their listings have paid or proprietary terms that can't be confirmed as free-to-use, so none were downloaded.

| # | Item | Status | File(s) | Source / licence | Note |
|---|---|---|---|---|---|
| 1 | Stools | FOUND | `stool/wooden_stool_01`, `stool/wooden_stool_02`, `stool/folding_wooden_stool`, `stool/painted_wooden_stool`, `stool/metal_stool_01` | Poly Haven CC0 | Metal_stool_02 and 03 exist in Poly Haven but were not pulled. |
| 2 | Three-legged stool | NOT FOUND | none | none | Model: round seat, three turned legs, about 0.45 m high, plain oak. |
| 3 | Benches | FOUND | `bench/painted_wooden_bench` | Poly Haven CC0 | Painted bench, 1.17 m long. |
| 4 | Chest | FOUND | `chest/treasure_chest` | Poly Haven CC0 | 103k tris, 3.4 MB. Decimate before a hero room. |
| 5 | Iron-banded trunk | NOT FOUND | none | none | `treasure_chest` is the closest, but it has not been checked for iron bands. Model: oak box, iron straps and corner plates, domed lid. |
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
| 21 | Bookcase | FOUND | `bookcase/wooden_bookshelf_worn` | Poly Haven CC0 | Worn wooden shelves, 2.06 m tall. |

## Not pulled, on purpose

- Quaternius and other low-poly packs. The brief asks for realistic or lightly stylised models, and the earlier Kingdom of Oort low-poly props were already turned down.
- All OpenGameArt models (removed under the realistic-only rule): `evil-lost-ark-chest`, `medieval-chair-01`, `old-bookshelf`, `wooden-stool`.
- Khronos `SheenChair` (CC-BY 4.0). It is a tufted armchair, not a wing-back.

## Not checked

- Models were rendered in software GL only, not on a real GPU.

## Group 1 update (realistic furniture, architecture and textiles)

- Wing-back chair (17): still NOT FOUND as a true match. Closest stand-in added: `g1-furniture-arch-textiles/armchair_carved_bergere_01.glb` (carved bergere, CC0). See `g1-furniture-arch-textiles/CATALOGUE.md`.
- Hanging wall shelf (16): closest stand-in added: `g1-furniture-arch-textiles/hanging_wall_shelf_painted_01.glb` (painted wall box shelf, CC0). Plank-on-brackets shelf still to model.
- Wardrobe (not on this list, see textiles note): closest stand-in added: `g1-furniture-arch-textiles/cabinet_gothic_wardrobe_01.glb` (gothic cupboard, CC0). Tall wardrobe still to model.
