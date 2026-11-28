# Tavern and kitchen: found or not found

Status key: **FOUND** = a free model covers the item. **PARTIAL** = a free model is a stand-in that needs a tweak (recolour, relabel, or a bit of modelling). **NOT FOUND** = nothing usable in the CC0 mirrors searched, so it needs modelling.

Search scope: Poly Haven models (furniture, food-and-kitchen, lighting, decor-and-art, tools-and-equipment, weapons, nature) and ambientCG models, via the zuujis-cc0 GitHub mirror. Not reachable from this environment: polyhaven.com, ambientcg.com, Sketchfab, Kenney, Quaternius, OpenGameArt directly.

| # | Item | Status | File(s) in this folder | Notes |
|---|---|---|---|---|
| 1 | Heavy plank dining table | FOUND | dining_table.glb (also WoodenTable_01.glb, round_wooden_table_01.glb, interior_table.glb) | Poly Haven and OpenGameArt, CC0 |
| 2 | Booth bench | PARTIAL | painted_wooden_bench.glb, interior_bench.glb | Free-standing benches, not booths; needs a backrest and fixed-to-wall setup |
| 3 | Tankards | NOT FOUND | none | Model: tapered tankard with handle, about 0.15 m tall, pewter-ish metal |
| 4 | Pewter plates and bowls | PARTIAL | wooden_bowl_01.glb, wooden_bowl_02.glb, carved_wooden_plate.glb, obj_plate_deep.glb | Wood or ceramic, not pewter; recolour to metal or model a pewter set |
| 5 | Bread loaf and board | FOUND | 3DBread001.glb, wooden_cutting_board.glb | ambientCG and Poly Haven, CC0 |
| 6 | Cheese wheel | NOT FOUND | none | Model: 0.3 m wheel, 0.1 m tall, waxed rind |
| 7 | Wine bottles and carafe | FOUND | wine_bottles_01.glb, bottles_bottle1-6.glb, jug_01.glb, obj_jug.glb | Bottles FOUND (six glass bottles from OpenGameArt); jug_01 serves as the carafe |
| 8 | Glasses | PARTIAL | brass_goblets.glb | Metal goblets, no plain drinking glass; model a glass or use goblets |
| 9 | Stew pot with ladle | PARTIAL | pot_enamel_01.glb, obj_Cauldron.glb, obj_spoon.glb | Pot FOUND; cauldron is a fantasy stand-in; spoon is a stand-in for the ladle |
| 10 | Small barrel with tap | PARTIAL | crates_barrel.glb | Barrel found (fantasy medieval set), no tap; model the tap |
| 11 | Hanging pot-rack lamp | PARTIAL | hanging_industrial_lamp.glb | Lamp only, no pot rack; model the rack |
| 12 | Fruit bowl | FOUND | wooden_bowl_01.glb, obj_trayceramicwithfruir.glb, food_apple_01.glb, food_pears_asian_01.glb, lemon.glb, 3DApple001.glb, 3DPear001.glb, 3DLemon001.glb | Poly Haven, ambientCG and OpenGameArt, all CC0 |
| 13 | Pie | PARTIAL | 3DPastry001.glb, carrot_cake.glb, strawberry_chocolate_cake.glb | No pie in a dish; pastry and cakes are stand-ins |
| 14 | Copper pans and pots | PARTIAL | brass_pan_01.glb, brass_pot_01.glb, brass_pot_02.glb | Brass, not copper; recolour the material |
| 15 | Utensil rail | NOT FOUND | none | Model: wall rail with hanging ladle, whisk, spatula |
| 16 | Tea tins | PARTIAL | russian_food_cans_01.glb | Food cans, not tea tins; model tins or relabel |
| 17 | Wicker basket | NOT FOUND | none | Searched the mirrored Poly Haven repos; no wicker basket in them. Model: round woven basket |
| 18 | Spice jars | PARTIAL | ceramic_pot.glb | One ceramic pot; model a jar set |
| 19 | Bottle rack | NOT FOUND | none | Model: wooden or wire rack for 6 to 12 bottles |
| 20 | Mortar and pestle | NOT FOUND | none | Model: stone or wood, about 0.15 m |
| 21 | Rolling pin | NOT FOUND | none | Model: turned wood, about 0.45 m |
| 22 | Tea strainer | NOT FOUND | none | Model: fine mesh ball on a chain |
| 23 | Tea cosy | NOT FOUND | none | Model: knitted cosy shape over a teapot |
| 24 | Sugar bowl | FOUND | tea_set_01.glb | Lidded sugar bowl is in the Poly Haven tea set (checked in the render) |
| 25 | Cake stand | NOT FOUND | none | Model: tiered stand, ceramic or glass |
| 26 | Garlic and onion strings | PARTIAL | yellow_onion.glb | Single onion only; model the strings |
| 27 | Kettle | NOT FOUND | none | metal_jug.glb is a jug, not a kettle; model an enamel kettle with spout and handle |
| 28 | Teapot | FOUND | tea_set_01.glb | Poly Haven, CC0 |
| 29 | Cups and saucers | FOUND | tea_set_01.glb | Poly Haven, CC0 (three cups, four saucers in the set) |

Summary: 7 FOUND, 11 PARTIAL, 11 NOT FOUND (29 rows). Item 12 (fruit bowl) and item 7 (bottles and carafe) each cover several files.

## Round 2: wider fantasy search (OpenGameArt and interiors)

Fantasy and medieval items were searched across the OpenGameArt 3D mirrors (opengameart-3d-art and -2 to -10, 628 folders) and the 3D interior set. The mirror README says OpenGameArt 3D repos hold CC0 entries only, and the interior set's License.txt is CC0 1.0. Round 2 added 30 files:

- Medieval containers (crates_*, from crates-chests-coins-and-barrels-collection): barrel, chest, open chest, small crate, coin stack. Barrel is the PARTIAL stand-in for item 10.
- Glass bottles (bottles_bottle1-6): item 7.
- Potions (potions_Black, Blue, Green, Purple, Red, Yellow): stylised low-poly N64-era vials, outside the realistic look; kept as alchemy props. Each is about 3 KB, so check the mesh in-game.
- Interior furniture (interior_bench, stool, table): items 1 and 2.
- OBJ props converted from OpenGameArt (obj_*): Cauldron (stew pot stand-in), candle, bread, deep and flat plate, spoon, ceramic bottle, jug, fruit tray (item 12), red old book, and a bookshelf with books (library).

Scale warning: the OBJ-sourced models have no units. Measured sizes run far larger than real objects (the fruit tray is about 6.4 m across, the jug about 4.5 m tall, the bookshelf about 4 m). Each needs rescaling on import before use. The GLB-sourced models are at real scale.

Reference models rendered for the contact sheet but not in the list: metal_stool_01.glb, round_wooden_table_01.glb, wooden_stool_01.glb.

Licences and sources for every file: see [LICENSES-tavern-kitchen.md](LICENSES-tavern-kitchen.md).
