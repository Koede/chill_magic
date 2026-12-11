# Found photo textures for the hero rooms

Scanned PBR materials from [Poly Haven](https://polyhaven.com) and two papers from [ambientCG](https://ambientcg.com), all **CC0**. Fetched through the zuujis-cc0 GitHub mirror and checksum-verified by `scripts/polyhaven/fetch.py`.
Every folder is a full PBR set for reflections: `albedo.jpg`, `normal.jpg` (OpenGL, green up), `rough.jpg` (white = rough, drives how sharp reflections are), and `ao.jpg` (the papers have none). None of these is metal, so metalness is 0. Use `ao.jpg` with three.js `aoMap` and a `uv1` attribute. 1024 px, tiling.

`rose_damask/`, `moss_velvet/` and `limewash_plaster/` are recoloured from `floral_jacquard/`, `velour_velvet/` and `clay_plaster/` by `scripts/polyhaven/recolour.py` to match the design bible; so are `dressed_stone/` (from `sandstone_cracks/`), and `book_cloth/` and `book_leather/` (grey, from `book_pattern/` and `leather_red_02/`, so each book binding can tint them).

| Folder | Room | Use | Author | Source |
| --- | --- | --- | --- | --- |
| `white_oak_veneer/` | library | quarter-sawn white oak shelving. | Jenelle van Heerden | [polyhaven.com/a/white_oak_veneer](https://polyhaven.com/a/white_oak_veneer) |
| `lacquered_cherry_wood/` | library | cherry reading desks. | Jenelle van Heerden, Rico Cilliers | [polyhaven.com/a/lacquered_cherry_wood](https://polyhaven.com/a/lacquered_cherry_wood) |
| `walnut_veneer/` | both | walnut balusters and bedside tables. | Jenelle van Heerden | [polyhaven.com/a/walnut_veneer](https://polyhaven.com/a/walnut_veneer) |
| `old_wood_floor/` | both | wide fir floorboards. | Guillaume Monsergent | [polyhaven.com/a/old_wood_floor](https://polyhaven.com/a/old_wood_floor) |
| `sapele_veneer/` | bedroom | rust-red hand-planed wood for the madrone bed. | Jenelle van Heerden | [polyhaven.com/a/sapele_veneer](https://polyhaven.com/a/sapele_veneer) |
| `roof_planks/` | bedroom | rough boards between the rafters. | Rob Tuytel | [polyhaven.com/a/roof_planks](https://polyhaven.com/a/roof_planks) |
| `leather_red_02/` | library | oxblood chaise leather. | Rob Tuytel | [polyhaven.com/a/leather_red_02](https://polyhaven.com/a/leather_red_02) |
| `brown_leather/` | library | worn brown leather. | Rob Tuytel | [polyhaven.com/a/brown_leather](https://polyhaven.com/a/brown_leather) |
| `floral_jacquard/` | library | the rose damask loveseat. Recoloured copy: `rose_damask/`. | Rico Cilliers, colormass | [polyhaven.com/a/floral_jacquard](https://polyhaven.com/a/floral_jacquard) |
| `velour_velvet/` | both | moss velvet cushions. Recoloured copy: `moss_velvet/`. | Rico Cilliers, colormass | [polyhaven.com/a/velour_velvet](https://polyhaven.com/a/velour_velvet) |
| `book_pattern/` | library | book cloth for spines. | Rob Tuytel | [polyhaven.com/a/book_pattern](https://polyhaven.com/a/book_pattern) |
| `rough_linen/` | bedroom | linen sheets. | Rico Cilliers, colormass | [polyhaven.com/a/rough_linen](https://polyhaven.com/a/rough_linen) |
| `knitted_fleece/` | bedroom | knitted wool throw. | Rico Cilliers, colormass | [polyhaven.com/a/knitted_fleece](https://polyhaven.com/a/knitted_fleece) |
| `curly_teddy_natural/` | bedroom | cream faux-fur blanket. | Rico Cilliers, colormass | [polyhaven.com/a/curly_teddy_natural](https://polyhaven.com/a/curly_teddy_natural) |
| `wool_boucle/` | bedroom | nubbly wool. | Rico Cilliers, colormass | [polyhaven.com/a/wool_boucle](https://polyhaven.com/a/wool_boucle) |
| `clay_plaster/` | bedroom | limewashed plaster walls. Recoloured copy: `limewash_plaster/`. | Amal Kumar | [polyhaven.com/a/clay_plaster](https://polyhaven.com/a/clay_plaster) |
| `castle_wall_varriation/` | library | basalt hearth surround and walls. | Rob Tuytel | [polyhaven.com/a/castle_wall_varriation](https://polyhaven.com/a/castle_wall_varriation) |
| `stone_wall/` | bedroom | rough-laid tower wall stone. | Charlotte Baglioni, Dario Barresi | [polyhaven.com/a/stone_wall](https://polyhaven.com/a/stone_wall) |
| `rustic_stone_wall/` | both | coursed stone for alcoves and the hearth wall. | Dimitrios Savva | [polyhaven.com/a/rustic_stone_wall](https://polyhaven.com/a/rustic_stone_wall) |
| `castle_wall_slates/` | both | thin slate-coursed castle wall. | Rob Tuytel | [polyhaven.com/a/castle_wall_slates](https://polyhaven.com/a/castle_wall_slates) |
| `roof_slates_02/` | bedroom | slate roof seen through the skylight and from outside. | Rob Tuytel | [polyhaven.com/a/roof_slates_02](https://polyhaven.com/a/roof_slates_02) |
| `slate_floor/` | bedroom | slate hearth surround. | Dimitrios Savva | [polyhaven.com/a/slate_floor](https://polyhaven.com/a/slate_floor) |
| `volcanic_rock_tiles/` | library | basalt hearth surround of the great fireplace. | Charlotte Baglioni | [polyhaven.com/a/volcanic_rock_tiles](https://polyhaven.com/a/volcanic_rock_tiles) |
| `monastery_stone_floor/` | library | stone hearth floor and entry flags. | Amal Kumar | [polyhaven.com/a/monastery_stone_floor](https://polyhaven.com/a/monastery_stone_floor) |
| `japanese_cedar_planks/` | bedroom | cedar boards of the cone roof and window seat. | Charlotte Baglioni, Rico Cilliers | [polyhaven.com/a/japanese_cedar_planks](https://polyhaven.com/a/japanese_cedar_planks) |
| `wooden_panels/` | library | panelling below the shelves and balcony fronts. | Dimitrios Savva | [polyhaven.com/a/wooden_panels](https://polyhaven.com/a/wooden_panels) |
| `rosewood_veneer1/` | library | mahogany for the globe cradle. | Jenelle van Heerden | [polyhaven.com/a/rosewood_veneer1](https://polyhaven.com/a/rosewood_veneer1) |
| `dark_wood/` | library | bog oak for the map table. | Dario Barresi, Dimitrios Savva, Rico Cilliers | [polyhaven.com/a/dark_wood](https://polyhaven.com/a/dark_wood) |
| `rough_pine_door/` | both | plank doors and the trapdoor. | Dimitrios Savva | [polyhaven.com/a/rough_pine_door](https://polyhaven.com/a/rough_pine_door) |
| `wood_shutter/` | bedroom | window shutters. | Dimitrios Savva | [polyhaven.com/a/wood_shutter](https://polyhaven.com/a/wood_shutter) |
| `paper005/` | both | crinkled old paper: letters, maps, the coast chart. | ambientCG | [ambientcg.com/view?id=Paper005](https://ambientcg.com/view?id=Paper005) |
| `paper002/` | both | clean cream writing paper. | ambientCG | [ambientcg.com/view?id=Paper002](https://ambientcg.com/view?id=Paper002) |
| `interior_tiles/` | bathhouse | cream ceramic floor tiles of the Lantern Bath. | Charlotte Baglioni | [polyhaven.com/a/interior_tiles](https://polyhaven.com/a/interior_tiles) |
| `long_white_tiles/` | bathhouse | white glazed wall tiles for the bath dado. | Jenelle van Heerden, Sergej Majboroda | [polyhaven.com/a/long_white_tiles](https://polyhaven.com/a/long_white_tiles) |
| `marble_01/` | circle room | limestone flags: the hearth slab, the hearthstone and the mantel shelf (Godot, hearth_dress.gd). | Rob Tuytel | [polyhaven.com/a/marble_01](https://polyhaven.com/a/marble_01) |
| `sandstone_cracks/` | circle room, arches | fine sandstone. Recoloured copy: `dressed_stone/`, the chimneypiece and the dressed arches (fine_arch.gd). | Rob Tuytel | [polyhaven.com/a/sandstone_cracks](https://polyhaven.com/a/sandstone_cracks) |
| `herringbone_brick/` | circle room | the firebox's sooty herringbone back and cheeks. | Rob Tuytel | [polyhaven.com/a/herringbone_brick](https://polyhaven.com/a/herringbone_brick) |
| `caban/` | circle room | the closet's cloaks and the long coat (closet_dress.gd). | Poly Haven (author on the asset page) | [polyhaven.com/a/caban](https://polyhaven.com/a/caban) |
| `poly_wool_herringbone/` | circle room | the closet's jacket and waistcoat. | Poly Haven (author on the asset page) | [polyhaven.com/a/poly_wool_herringbone](https://polyhaven.com/a/poly_wool_herringbone) |
| `rough_linen/` | circle room | the closet's shirt and robe. | Poly Haven (author on the asset page) | [polyhaven.com/a/rough_linen](https://polyhaven.com/a/rough_linen) |
| `crepe_satin/` | circle room | the closet's dress. | Poly Haven (author on the asset page) | [polyhaven.com/a/crepe_satin](https://polyhaven.com/a/crepe_satin) |
| `jersey_melange/` | circle room | the closet's jumper, knitted cap, scarf and folded jumpers. | Poly Haven (author on the asset page) | [polyhaven.com/a/jersey_melange](https://polyhaven.com/a/jersey_melange) |
| `velour_velvet/` | circle room | the closet's bench cushion and the felt hat. | Poly Haven (author on the asset page) | [polyhaven.com/a/velour_velvet](https://polyhaven.com/a/velour_velvet) |
