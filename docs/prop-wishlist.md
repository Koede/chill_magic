# Prop and texture wishlist, every room

Scope: the 17 rooms and 2 courtyards with no 3D build yet, plus a line each for the library and bedroom (already covered by PR #4). The Attic Loft is already in PR #3 and is not repeated here.

Source of truth for room content: `docs/design_bible.md` section 5 and section 6, and the room blueprints (https://claude.ai/artifact/QBcpJcsQhVFjmvHYPLL4e2).

## How to read this

- **Look:** photoreal for the hero rooms, painterly elsewhere (Forest's "Mix by room" decision). Everything here is listed in realistic terms. Anything cartoony or low-poly is excluded.
- **Sources, in order of preference:**
  1. **Poly Haven** (CC0). Reached through the zuujis-cc0 mirror, because polyhaven.com is blocked in the build environment. Mirror repo names are given where I checked them. The mirror's `MANIFEST.tsv` has SHA-256 for every file.
  2. **ambientCG** (CC0), also on the mirror (`ambientcg-materials-*`). Use for leather, fabric and bricks.
  3. **Khronos glTF Sample Assets** (CC0 or CC-BY 4.0). Realistic objects, already partly in PR #4 (`assets/props/found/`).
- **Status:** `FETCHED` means it is in `assets/wishlist-cc0/` on this branch, checksum-verified. `SEARCH` means it is a candidate that still needs a catalogue lookup and download. Nothing marked `SEARCH` has been downloaded.
- **Sizes:** texture sets are 1k JPG (about 2 to 4 MB per set across maps). Models are 1k glTF with a bin and textures. Per-file sizes are in `assets/CREDITS.md` for `FETCHED` items.

## Fetched in this PR (checked, CC0)

| Asset | Type | Used for | Licence | Direct source |
| --- | --- | --- | --- | --- |
| `smoked_walnut_veneer` | texture, 1k | Study partners' desk top, wall panelling | CC0 | polyhaven-textures-wood-3 |
| `old_wooden_floor_01` | texture, 1k | Headmaster's office, charms, baths floors | CC0 | polyhaven-textures-wood-2 |
| `oak_wood_planks` | texture, 1k | Kitchen work table, dining tables | CC0 | polyhaven-textures-wood-2 |
| `medieval_wood` | texture, 1k | Beams, casks, lintels (entrance, archive, cellar) | CC0 | polyhaven-textures-wood-2 |
| `old_stone_wall_02` | texture, 1k | Basalt walls (archive, cellar, potion lab, cata) | CC0 | polyhaven-textures-stone-2 |
| `monastery_stone_floor` | texture, 1k | Flagged floors (fountain court, archive, cellar) | CC0 | polyhaven-textures-stone-2 |
| `mossy_stone_wall` | texture, 1k | Overgrown garden walls, tree court | CC0 | polyhaven-textures-stone-2 |
| `clay_plaster` | texture, 1k | Limewash-style walls (rain room, study, baths); recolour later | CC0 | polyhaven-textures-concrete |
| `rusty_metal_03` | texture, 1k | Iron stands, dome frames, the potion lab stove | CC0 | polyhaven-textures-metal |
| `round_wooden_table_01` | model, 1k | Observatory chart table, cellar cask-head table, round alcove table | CC0 | polyhaven-models-furniture |
| `wooden_stool_01` | model, 1k | Cellar stools, herbology stools, cata | CC0 | polyhaven-models-furniture |
| `vintage_wooden_drawer_01` | model, 1k | Apothecary and seed drawers (potion lab, herbology) | CC0 | polyhaven-models-furniture |
| `side_table_01` | model, 1k | Headmaster's settee table, rain room, study | CC0 | polyhaven-models-furniture |
| `Shelf_01` | model, 1k | Plain shelf bays (archive, pantry) | CC0 | polyhaven-models-furniture |

## Rooms

Each room lists **props** (what to place), **materials** (texture sets), and **candidates still to fetch**. Counts are the number of objects needed in the room, not the number of asset files.

### 1. Entrance Hall (ground floor, 10 × 8 m, hammerbeam roof)
- **Props:** oak settle with iron strapwork (1), bentwood hall stand with oilskin coats (1), brass umbrella stand from a speaking tube (1), oak console and guest book (1), bowl of sea glass (1), founders' portrait frame (1), iron hall lantern on a chain (1), compass rose inlay (1, floor decal or mesh), boots and dropped glove (2 small props).
- **Materials:** basalt floor (`monastery_stone_floor` FETCHED), hammerbeam cedar (`medieval_wood` FETCHED), oak panelling (`oak_wood_planks` FETCHED), brass door furniture.
- **Still to fetch:** iron lantern (Khronos `Lantern` is in PR #4 already), coat-hook set (SEARCH: Poly Haven "coat rack").

### 2. The Study (second floor, 5.5 × 6 m, the personalizable room)
- **Props:** partners' walnut desk (1), two wingback leather armchairs (2), basalt hearth with copper kettle hook (1), turned cherry pipe rack (1), mahogany curiosity cabinet (1), mahogany gramophone with brass morning-glory horn (1), brass drinks cart (1), chaise lounge in teal velvet (1), bookshelf wall (1), letter opener, puffin (taxidermy: skip or SEARCH), astrolabe (1), sea-glass jar (1).
- **Materials:** `smoked_walnut_veneer` FETCHED (desk, panelling), `clay_plaster` FETCHED (ivory lime plaster above panelling), oxblood leather (SEARCH ambientCG `Leather0xx`), teal velvet (SEARCH ambientCG `Fabric0xx`).
- **Still to fetch:** armchair (`ArmChair_01` is in PR #4 for the library; reuse with a leather retexture), desk (SEARCH Poly Haven `partners desk`), gramophone (SEARCH "gramophone").

### 3. Elenwë's Room (second floor, 4.4 × 5.0 m)
- **Props:** cream painted iron bed (1), white eyelet coverlet and lavender throw (textiles), birch vanity with tri-fold mirror (1), vanity stool (1), cedar bookshelf (1), maple slant-top bureau (1), window seat with tea tray (1), pine gift shelf (1, empty), painted pine wardrobe (1), silver hairbrush (1), warming stone (1), pressed flowers and letters (decal or small props).
- **Materials:** oak floor, braided rag rug (SEARCH ambientCG `Fabric0xx` or Poly Haven `rag rug`), sage-green painted walls (`clay_plaster` FETCHED, recolour).
- **Still to fetch:** `vanity` (SEARCH "vanity table"), `iron bed` (SEARCH "iron bed" / "old bed frame" is in the mirror as `old_bed_frame`, verify), `wardrobe` (SEARCH "wardrobe"), `bureau` (SEARCH "writing desk").

### 4. Kitchen and Pantry (ground floor, 9 × 7 m, vaulted)
- **Props:** great hearth with iron crane and hanging pots (1 hearth, 1 crane, 3 pots), copper pot "Big Agnes" (1), bread oven (1), black cast-iron range (1), sycamore work table with benches (1 table, 2 benches), pine dresser with blue-and-white plates (1), brass coffee grinder (1), copper kettle (1), herb bundles on beams (10 bundles), wooden spoons and whisks (set of 6), cat bed (1), flour sacks and preserve jars in the pantry (set), recipe cards (2 sheets).
- **Materials:** red flagstones (SEARCH ambientCG `Tiles` or Poly Haven `red floor tiles`), whitewashed vault (`clay_plaster` FETCHED, retint), `oak_wood_planks` FETCHED (table), `rusty_metal_03` FETCHED (range trim).
- **Still to fetch:** copper pot and kettle (SEARCH "copper kettle", "copper pot"), herb bundles (SEARCH "dried herbs" or Khronos alternates), pine dresser (SEARCH "dresser").

### 5. Grand Dining Hall and candlelit alcove (ground floor, 16 × 8 m)
- **Props:** 7 m refectory table (1), 24 ladder-back chairs (1 model, instanced 24×), minstrel's gallery front (1 set of balusters), floating candle set (10 candles, emissive), silver candelabra (1), small round walnut table (1), velvet chairs (2), leaded window frames (set), velvet curtain (1, cloth sim or card).
- **Materials:** timber barrel ceiling (`medieval_wood` FETCHED), oak table top (`oak_wood_planks` FETCHED), velvet (SEARCH ambientCG `Fabric0xx`).
- **Still to fetch:** ladder-back chair (SEARCH "dining chair"; `dining_chair_02` is in the furniture repo, verify), candelabra (SEARCH "candelabra" or "candlestick").

### 6. Herbology and Alchemy Classroom (ground floor, 10 × 7 m)
- **Props:** slate-top workbenches with brass gas taps (2), reclaimed fir potting bench (1), drying racks hung from the ceiling (2), glass terrariums (3), specimen jars (set of 12), blackboard (1), athanor furnace (1), seed drawer cabinet (1), gardening gloves (1 pair).
- **Materials:** slate (SEARCH Poly Haven `slate` in polyhaven-textures-stone-2 or ambientCG `Slate`), terracotta (SEARCH), `wood_table_worn` (SEARCH polyhaven-textures-wood-4) for the bench top.
- **Still to fetch:** athanor (custom or SEARCH "furnace"), glass jars (SEARCH "glass jar").

### 7. Charms and Divination Classroom (second floor, 10 × 6 m)
- **Props:** tiered oak desks with inkwells (4), teacher's lectern (1), straw practice dummy (1), round midnight-blue divination table (1), crystal ball on brass stand (1), tarot deck (1, with `tarot/` assets already in repo), tea-leaf cups (3), floor cushions (5).
- **Materials:** oak desks (`oak_wood_planks` FETCHED), velvet (SEARCH), `old_wooden_floor_01` FETCHED.
- **Still to fetch:** crystal ball (SEARCH "glass sphere" or make procedural), straw dummy (SEARCH "scarecrow" or "mannequin").

### 8. The Baths (second floor, 9 × 7 m)
- **Props:** two basalt pools (the pools are geometry, not props), cedar benches (2), stacks of towels (SEARCH "towel" or fabric textures), robes on hooks (2), scented-oil bottles (set of 8), candle niches (6 candles), folding cedar screen (1).
- **Materials:** pool stone (`old_stone_wall_02` FETCHED, retint), cedar (`medieval_wood` or SEARCH "cedar planks"), warm-water tile (SEARCH `marble_tiles` in polyhaven-textures-stone-2).
- **Still to fetch:** towel set (SEARCH ambientCG `Fabric`), glass bottles (SEARCH "bottle").

### 9. Headmaster's Office (second floor, 7 × 6 m, octagonal bay)
- **Props:** massive yew desk with brass corners (1), high-backed carved chair (1), owl perch (1), brass barometer and tide clock (2), orrery model (1), fireside settee in faded green (1), tea table (1), portraits on the wall (4), Persian carpet (1), barometer and sextant (SEARCH).
- **Materials:** yew (`smoked_walnut_veneer` FETCHED, lighter stain), `old_wooden_floor_01` FETCHED, carpet (SEARCH ambientCG `Fabric` or Poly Haven `persian rug`).
- **Still to fetch:** settee (`sofa_02` or `sofa_03` in the furniture repo, verify; `vintage_day_bed` is in PR #4), tea table (`side_table_01` FETCHED), barometer (SEARCH "barometer").

### 10. Wine Cellar (below 1, 8 × 5 m, brick barrel vault)
- **Props:** oak wine racks (set of 3), oak casks with iron hoops (4), cask-head tasting table (1), stools (2, `wooden_stool_01` FETCHED), wrought-iron ship chandelier (1), corks and bottles (set), tasting book (1), grate (1).
- **Materials:** brick (SEARCH ambientCG `Bricks073C`, `Bricks076B` are in the mirror), `medieval_wood` FETCHED (casks, racks), `monastery_stone_floor` FETCHED (packed-earth-and-brick floor).
- **Still to fetch:** wine bottle (SEARCH "wine bottle"), cask (`wooden_barrel` on polyhaven-textures-wood-4 is a texture set, not a model; SEARCH "barrel" model).

### 11. Dungeon Archive (below 2, 20 × 6 m, groin vaults, the most worn room)
- **Props:** iron shelving bays (7, `Shelf_01` FETCHED as base, re-texture iron), cedar scroll cases (3–4), ledger shelves (1), long reading desk with a single lamp (1), ledgers and folios (set of 20, `books/` already partly in repo), chains on the walls (decorative, 6), candle sconces (6), spectral chair (1).
- **Materials:** basalt (`old_stone_wall_02` FETCHED), `medieval_wood` FETCHED, `rusty_metal_03` FETCHED (shelving, chains), crumbling plaster (SEARCH ambientCG `Plaster` in the mirror), parchment (`ui/` paper in repo).
- **Still to fetch:** scroll case (SEARCH "cabinet"), reading lamp (`CeilingLamp` or SEARCH "desk lamp").

### 12. Potion Lab (West Tower, lower, round 8 m)
- **Props:** three cauldrons (copper, cast iron, silver; 3), alembics and glassware on brass stands (set of 8), apothecary drawer wall in oak with porcelain labels (1 curved wall, 40 drawers), heavy oak workbench (1), recipe book (1), chain hoist (1), bubbling steam (particle system), ladder on a curved rail (1).
- **Materials:** `rusty_metal_03` FETCHED (cauldrons), `old_stone_wall_02` FETCHED (round walls), sooty copper (SEARCH ambientCG `Metal`), oak drawers (`oak_wood_planks` FETCHED).
- **Still to fetch:** cauldron (SEARCH "cauldron"), alembic (SEARCH "glass flask"), porcelain labels (decal, make in-house).

### 13. Greenhouse (West Tower, top, round 10 m, glass dome)
- **Props:** iron plant stands in a ring (9), terracotta pots (set of 12), potting bench (1), labelled glass cases (2), dragonhide gloves on hooks (3), brass misting system (1, pipes), hanging plant ring (1), plants (set of 40+, from Poly Haven nature models or Khronos `Plants` if present).
- **Materials:** wet glass (SEARCH ambientCG `Glass`), white painted iron (`metal` set, repaint `rusty_metal_03` FETCHED with lower roughness), `clay_plaster` FETCHED (potting soil base, retint), leaf materials (SEARCH Poly Haven `leaves`).
- **Still to fetch:** terracotta pot (SEARCH "clay pot"; `clay pot` is in PR #4's library/bedroom set, reuse), plant models (SEARCH "fern", "potted plant" in polyhaven-models-nature-2).

### 14. Observatory (East Tower, top, round 9 m)
- **Props:** great brass telescope on mahogany mount (1), mechanical orrery of brass and enamel (1), stargazing cushions (set of 8), chart table (1, `round_wooden_table_01` FETCHED as base, or a rectangular table), chalkboard (1), coal stove (1), star chart frames (4), crank wheel (1).
- **Materials:** copper dome (SEARCH ambientCG `Copper` or `Metal`), brass (SEARCH `Metal`), gold leaf (decal), `medieval_wood` FETCHED (chart table).
- **Still to fetch:** telescope (SEARCH "telescope", Poly Haven has `telescope` in polyhaven-models-tools-and-equipment, verify), orrery (custom), cushions (SEARCH "cushion").

### 15. The Lantern Nook (secret, behind the library, 3 × 2.5 m)
- **Props:** built-in cushioned bench (1), pile of pillows (6), dozens of hanging brass and glass lanterns (about 20, emissive), shelf of books (1 shelf, 12 books), tea tray (1), small folding table (1), ink-stained notebook (1).
- **Materials:** cedar (`medieval_wood` FETCHED), brass (SEARCH `Metal`), velvet (SEARCH `Fabric`), round window glass (decal or glass material).
- **Still to fetch:** lantern set (Khronos `Lantern` is PR #4; reuse with more copies), pillows (SEARCH "pillow").

### 16. Catacomb Reading Chamber (below 2, round 5 m, secret)
- **Props:** carved stone table (1, `stone` texture), carved stone chair (1), iron candelabra (1), book alcoves (7 niches with 60 books), rune tablets (6, `runes/` assets already in repo), second founder's chair (1, rises from the floor).
- **Materials:** carved basalt (`old_stone_wall_02` FETCHED), old vellum (SEARCH ambientCG `Paper`), cool iron (`rusty_metal_03` FETCHED).
- **Still to fetch:** candelabra (SEARCH "candelabra"), vellum book set (SEARCH polyhaven-models-office-and-stationery, `book_encyclopedia_set_01` is in PR #4).

### 17. The Rain Room (pocket room, 4 × 4 m)
- **Props:** deep overstuffed loveseat (1), floor cushions (set of 6), small brass stove with kettle (1), basket of blankets (1), shelf of rain poetry (1, 10 books), ferns and moss (set of 6), roof glass panes (2 tilting panels).
- **Materials:** moss-covered brick (`mossy_stone_wall` FETCHED), worn velvet (SEARCH), wet glass (SEARCH `Glass`), `clay_plaster` FETCHED (interior plaster).
- **Still to fetch:** loveseat (SEARCH "loveseat" or `GreenChair_01` / `Ottoman_01` in the furniture repo, verify), kettle (SEARCH "kettle"; the `tea set` and `jug` in PR #4 may be reused), fern models (SEARCH "fern" in polyhaven-models-nature-2).

### 18. Fountain Court (east courtyard, 14 × 14 m, cloister arcade)
- **Props:** tiered basalt fountain with bronze heron (1 fountain, 1 heron), four student statues (4; SEARCH "statue"), cedar benches (2), canvas awnings (2, cloth), moss between flagstones (decal), cloister columns (8, `old_stone_wall_02` FETCHED).
- **Materials:** `monastery_stone_floor` FETCHED (flagstones), `mossy_stone_wall` FETCHED (cloister walls), bronze verdigris (SEARCH ambientCG `Metal`), `rusty_metal_03` FETCHED (heron base).
- **Still to fetch:** statues (SEARCH "statue"), heron (SEARCH "heron" or make procedurally), benches (`painted_wooden_bench` in furniture repo, verify).

### 19. Tree Court (west courtyard, 18 × 11 m, 600-year-old maple)
- **Props:** bigleaf maple (1 tree, asset SEARCH "maple tree" in polyhaven-models-nature-2 or the Poly Haven tree set), curved wooden bench around the trunk (1), swing for two (1), licorice fern clumps (set of 12), moss ground cover (decal), fallen leaves (set, seasonal), stone path (`mossy_stone_wall`, use the stone path set `grey_stone_path` on polyhaven-textures-stone-2).
- **Materials:** bark (SEARCH polyhaven-textures-wood bark sets, e.g. `bark_brown_01`), moss (SEARCH ambientCG `Moss`), path stone (`grey_stone_path` on polyhaven-textures-stone-2).
- **Still to fetch:** tree (SEARCH), swing (custom).

### Also: the grounds beyond the courts
Not part of the 19 rooms but needed soon: overgrown garden walls (`mossy_stone_wall` FETCHED), pond with glowing fish (custom), hidden cedar gazebo (SEARCH "gazebo"), kitchen garden raised beds (SEARCH "raised bed").

## Library and bedroom (already in PR #4)

These two are covered by PR #4's `scripts/polyhaven/picks.json`. Props from the bible that are **not yet in that list** (checked against the bible, section 5.1 and 5.3):
- **Library:** globe on a mahogany cradle (SEARCH "globe"), bog-oak map table with glass top (SEARCH "table"), two oxblood chaise lounges (SEARCH "chaise"), wool rug, brass fox fire dogs (SEARCH "fire dogs"), ladder on brass rails (SEARCH "library ladder").
- **Bedroom:** madrone bed (SEARCH "bed frame", `GothicBed_01` is in PR #4 and may stand in), starry ceiling (shader, not an asset), rocking chair in bentwood (`Rockingchair_01` is in PR #4), round attic windows (geometry).

## Licence summary

- Every model and texture **fetched in this PR** is CC0 (Poly Haven, via the zuujis-cc0 mirror). No credit required; listed in `assets/CREDITS.md`.
- Candidates marked SEARCH will be checked for licence before download. Khronos models may be CC-BY 4.0; those need the credit line in `assets/CREDITS.md`.
- Nothing cartoony, low-poly or non-CC0 is on this list.

## How to fetch the rest

```bash
python3 scripts/polyhaven-wishlist/fetch.py CACHE_DIR --res 1k
```

Add a row to `scripts/polyhaven-wishlist/picks.json` for each new asset, rerun, and update `assets/CREDITS.md`.
