# Pruned unreferenced assets (FWI-20)

These 460 media files (about 857 MB; 521 were pruned and 61 put back, see the end) were not referenced by any page, tool or test, by file name or by name built in code. They are removed from the served tree but stay in git history (`git log --diff-filter=D -- web/assets`) and can be rebuilt with the fetch and build scripts under `scripts/` (see `docs/assets.md`). The CATALOGUE and LICENSES files still describe the full packs. To bring one back: `git checkout <commit-before-prune> -- <path>`.

```
architecture/barrel_stove.glb
architecture/large_castle_door.glb
architecture/large_iron_gate.glb
architecture/modular_fort_01.glb
architecture/textures/beam_wall_01/beam_wall_01_arm_1k.jpg
architecture/textures/beam_wall_01/beam_wall_01_diff_1k.jpg
architecture/textures/beam_wall_01/beam_wall_01_nor_gl_1k.jpg
architecture/textures/brown_planks_03/brown_planks_03_arm_1k.jpg
architecture/textures/brown_planks_03/brown_planks_03_diff_1k.jpg
architecture/textures/brown_planks_03/brown_planks_03_nor_gl_1k.jpg
architecture/wooden_ladder.glb
architecture/wooden_ladder_02.glb
bulk-arms/ph-antique-estoc.glb
bulk-arms/ph-antique-katana.glb
bulk-arms/ph-bolt-action-rifle.glb
bulk-arms/ph-cannon.glb
bulk-arms/ph-hatchet.glb
bulk-arms/ph-kite-shield.glb
bulk-arms/ph-machete.glb
bulk-arms/ph-ornate-dagger.glb
bulk-arms/ph-ornate-mace.glb
bulk-arms/ph-ornate-war-hammer.glb
bulk-arms/ph-service-pistol.glb
bulk-arms/ph-stick-grenade.glb
bulk-arms/ph-wooden-axe-02.glb
bulk-arms/ph-wooden-axe-03.glb
bulk-arms/ph-wooden-axe.glb
bulk-arms/ph-wooden-handle-sabre.glb
bulk-characters/fishermans_hat.glb
bulk-characters/garden_gloves_01.glb
bulk-characters/life_jacket.glb
bulk-characters/rubber_boots.glb
bulk-characters/unverified/baldman-painted-rigged.glb
bulk-characters/unverified/emopreben-man-model-1.glb
bulk-characters/unverified/female-basic-painted-rigged.glb
bulk-creatures/kh_barramundi.glb
bulk-creatures/kh_dragon.glb
bulk-creatures/kh_duck.glb
bulk-decor/apparel-and-personal-items/cigarette_case.glb
bulk-decor/apparel-and-personal-items/pocket_watch.glb
bulk-decor/apparel-and-personal-items/vintage_lighter.glb
bulk-decor/architecture/gate_latch_01.glb
bulk-decor/containers-and-storage/barrel_01.glb
bulk-decor/containers-and-storage/barrel_02.glb
bulk-decor/containers-and-storage/barrel_03.glb
bulk-decor/containers-and-storage/old_military_crate.glb
bulk-decor/containers-and-storage/wine_barrel_01.glb
bulk-decor/containers-and-storage/wooden_barrels_01.glb
bulk-decor/containers-and-storage/wooden_crate_01.glb
bulk-decor/containers-and-storage/wooden_crate_02.glb
bulk-decor/containers-and-storage/wooden_military_crate.glb
bulk-decor/curios/antiquecamera.glb
bulk-decor/curios/chronographwatch.glb
bulk-decor/curios/mosquitoinamber.glb
bulk-decor/curios/waterbottle.glb
bulk-decor/decor-and-art/antique_ceramic_vase_01.glb
bulk-decor/decor-and-art/brass_vase_01.glb
bulk-decor/decor-and-art/brass_vase_02.glb
bulk-decor/decor-and-art/bronze_ray_statue.glb
bulk-decor/decor-and-art/bronze_shark_statue.glb
bulk-decor/decor-and-art/bronze_whale_statue.glb
bulk-decor/decor-and-art/bull_head.glb
bulk-decor/decor-and-art/carved_wooden_elephant.glb
bulk-decor/decor-and-art/ceramic_vase_01.glb
bulk-decor/decor-and-art/ceramic_vase_02.glb
bulk-decor/decor-and-art/ceramic_vase_03.glb
bulk-decor/decor-and-art/ceramic_vase_04.glb
bulk-decor/decor-and-art/fancy_picture_frame_02.glb
bulk-decor/decor-and-art/garden_gnome.glb
bulk-decor/decor-and-art/gothic_statue.glb
bulk-decor/decor-and-art/hanging_picture_frame_01.glb
bulk-decor/decor-and-art/hanging_picture_frame_02.glb
bulk-decor/decor-and-art/hanging_picture_frame_03.glb
bulk-decor/decor-and-art/horse_head.glb
bulk-decor/decor-and-art/horse_statue_01.glb
bulk-decor/decor-and-art/marble_bust_01.glb
bulk-decor/decor-and-art/standing_picture_frame_01.glb
bulk-decor/decor-and-art/standing_picture_frame_02.glb
bulk-decor/decor-and-art/vintage_telephone_wall_clock.glb
bulk-decor/decor-and-art/wall_clock.glb
bulk-decor/electronics-and-appliances/alarm_clock_01.glb
bulk-decor/electronics-and-appliances/bunsen_burner.glb
bulk-decor/electronics-and-appliances/industrial_microscope.glb
bulk-decor/electronics-and-appliances/mantel_clock_01.glb
bulk-decor/electronics-and-appliances/vintage_binocular.glb
bulk-decor/electronics-and-appliances/vintage_grandfather_clock_01.glb
bulk-decor/electronics-and-appliances/vintage_microscope.glb
bulk-decor/electronics-and-appliances/vintage_spacecraft_instrument.glb
bulk-decor/leisure/dartboard.glb
bulk-decor/leisure/sungka_board.glb
bulk-decor/leisure/sungka_board_02.glb
bulk-decor/lighting/chinese_chandelier.glb
bulk-decor/office-and-stationery/standing_chalkboard_01.glb
bulk-decor/office-and-stationery/stationery_supplies.glb
bulk-decor/vehicles-and-transport/dutch_ship_large_01.glb
bulk-decor/vehicles-and-transport/dutch_ship_large_02.glb
bulk-decor/vehicles-and-transport/dutch_ship_medium.glb
bulk-decor/vehicles-and-transport/lateral_sea_marker.glb
bulk-decor/vehicles-and-transport/lifebuoy.glb
bulk-decor/vehicles-and-transport/ocean_buoy.glb
bulk-decor/vehicles-and-transport/ship_pinnace.glb
bulk-environment/realistic/castle-door-large.glb
bulk-environment/realistic/fire-escape-modular.glb
bulk-environment/realistic/fort-wall-module.glb
bulk-environment/realistic/gate-latch.glb
bulk-environment/realistic/iron-gate-large.glb
bulk-environment/realistic/ph-barrel-01.glb
bulk-environment/realistic/ph-barrel-02.glb
bulk-environment/realistic/ph-barrel-03.glb
bulk-environment/realistic/ph-brass-candleholders.glb
bulk-environment/realistic/ph-chandelier-01.glb
bulk-environment/realistic/ph-chandelier-02.glb
bulk-environment/realistic/ph-chandelier-03.glb
bulk-environment/realistic/ph-coast-land-rocks-02.glb
bulk-environment/realistic/ph-coast-land-rocks-03.glb
bulk-environment/realistic/ph-coast-land-rocks-04.glb
bulk-environment/realistic/ph-coast-rocks-01.glb
bulk-environment/realistic/ph-coast-rocks-02.glb
bulk-environment/realistic/ph-coast-rocks-03.glb
bulk-environment/realistic/ph-gothic-statue.glb
bulk-environment/realistic/ph-gothiccabinet-01.glb
bulk-environment/realistic/ph-gothiccommode-01.glb
bulk-environment/realistic/ph-lantern-01.glb
bulk-environment/realistic/ph-lantern-chandelier-01.glb
bulk-environment/realistic/ph-rock-07.glb
bulk-environment/realistic/ph-rock-09.glb
bulk-environment/realistic/ph-rock-face-01.glb
bulk-environment/realistic/ph-rock-face-02.glb
bulk-environment/realistic/ph-rock-moss-set-01.glb
bulk-environment/realistic/ph-rock-moss-set-02.glb
bulk-environment/realistic/ph-rollershutter-door.glb
bulk-environment/realistic/ph-rollershutter-window-02.glb
bulk-environment/realistic/ph-rollershutter-window-03.glb
bulk-environment/realistic/ph-stone-01.glb
bulk-environment/realistic/ph-treasure-chest.glb
bulk-environment/realistic/ph-water-manhole-cover.glb
bulk-environment/realistic/ph-wine-barrel-01.glb
bulk-environment/realistic/ph-wooden-barrels-01.glb
bulk-environment/realistic/ph-wooden-bookshelf-worn.glb
bulk-environment/realistic/ph-wooden-candlestick.glb
bulk-environment/realistic/ph-wooden-crate-01.glb
bulk-environment/realistic/ph-wooden-crate-02.glb
bulk-environment/realistic/ph-wooden-lantern-01.glb
bulk-environment/realistic/rollershutter-window-01.glb
bulk-environment/realistic/stone-fire-pit.glb
bulk-environment/realistic/urban-facade-apartments.glb
bulk-food/containers/barrel_01.glb
bulk-food/containers/barrel_02.glb
bulk-food/containers/barrel_03.glb
bulk-food/containers/military_crate.glb
bulk-food/containers/wicker_basket.glb
bulk-food/drink/water_bottle.glb
bulk-food/food/3dapple001.glb
bulk-food/food/3dapple002.glb
bulk-food/food/3dapple003.glb
bulk-food/food/3davocado001.glb
bulk-food/food/3dbread001.glb
bulk-food/food/3dbread002.glb
bulk-food/food/3dbread003.glb
bulk-food/food/3dbread004.glb
bulk-food/food/3dbread005.glb
bulk-food/food/3dbread006.glb
bulk-food/food/3dbread007.glb
bulk-food/food/3dbread008.glb
bulk-food/food/3dbread009.glb
bulk-food/food/3dbread010.glb
bulk-food/food/3dbread011.glb
bulk-food/food/3dbread012.glb
bulk-food/food/3dbread013.glb
bulk-food/food/3dcake001.glb
bulk-food/food/3dcookie001.glb
bulk-food/food/3dcookie002.glb
bulk-food/food/3dcucumber001.glb
bulk-food/food/3dkiwi001.glb
bulk-food/food/3dlemon001.glb
bulk-food/food/3dmango001.glb
bulk-food/food/3dmelon001.glb
bulk-food/food/3dpastry001.glb
bulk-food/food/3dpastry002.glb
bulk-food/food/3dpastry003.glb
bulk-food/food/3dpear001.glb
bulk-food/food/3dpear002.glb
bulk-food/food/3dpear003.glb
bulk-food/food/3dpear004.glb
bulk-food/food/avocado.glb
bulk-food/food/avocado_cut.glb
bulk-food/food/bananas.glb
bulk-food/food/cheese_box.glb
bulk-food/food/lychee.glb
bulk-food/food/pear_asian.glb
bulk-food/kitchen/fish_knife.glb
bulk-food/vessels/ceramic_vase_04.glb
bulk-nature/bushes-and-hedges/didelta_spinosa.glb
bulk-nature/bushes-and-hedges/dry_quiver_leaf.glb
bulk-nature/bushes-and-hedges/leipoldtia_schultzei.glb
bulk-nature/bushes-and-hedges/othonna_cerarioides.glb
bulk-nature/bushes-and-hedges/pachira_aquatica_01.glb
bulk-nature/bushes-and-hedges/searsia_burchellii.glb
bulk-nature/bushes-and-hedges/searsia_lucida.glb
bulk-nature/bushes-and-hedges/shrub_01.glb
bulk-nature/bushes-and-hedges/shrub_02.glb
bulk-nature/bushes-and-hedges/shrub_03.glb
bulk-nature/bushes-and-hedges/shrub_04.glb
bulk-nature/bushes-and-hedges/shrub_sorrel_01.glb
bulk-nature/bushes-and-hedges/wild_rooibos_bush.glb
bulk-nature/flowers-ferns-and-plants/anthurium_botany_01.glb
bulk-nature/flowers-ferns-and-plants/calathea_orbifolia_01.glb
bulk-nature/flowers-ferns-and-plants/celandine_01.glb
bulk-nature/flowers-ferns-and-plants/cheiridopsis_succulent.glb
bulk-nature/flowers-ferns-and-plants/crystalline_iceplant.glb
bulk-nature/flowers-ferns-and-plants/dandelion_01.glb
bulk-nature/flowers-ferns-and-plants/flower_heliophila.glb
bulk-nature/flowers-ferns-and-plants/flower_stinkkruid.glb
bulk-nature/flowers-ferns-and-plants/grass_bermuda_01.glb
bulk-nature/flowers-ferns-and-plants/grass_medium_01.glb
bulk-nature/flowers-ferns-and-plants/grass_medium_02.glb
bulk-nature/flowers-ferns-and-plants/potted_plant_01.glb
bulk-nature/flowers-ferns-and-plants/potted_plant_02.glb
bulk-nature/flowers-ferns-and-plants/potted_plant_04.glb
bulk-nature/flowers-ferns-and-plants/weed_plant_02.glb
bulk-nature/nature-misc/bark_debris_01.glb
bulk-nature/rocks-and-cliffs/boulder_01.glb
bulk-nature/rocks-and-cliffs/coast_land_rocks_02.glb
bulk-nature/rocks-and-cliffs/coast_land_rocks_03.glb
bulk-nature/rocks-and-cliffs/coast_land_rocks_04.glb
bulk-nature/rocks-and-cliffs/coast_line_01.glb
bulk-nature/rocks-and-cliffs/coast_line_02.glb
bulk-nature/rocks-and-cliffs/coast_rocks_01.glb
bulk-nature/rocks-and-cliffs/coast_rocks_02.glb
bulk-nature/rocks-and-cliffs/coast_rocks_03.glb
bulk-nature/rocks-and-cliffs/coast_rocks_05.glb
bulk-nature/rocks-and-cliffs/coastal_cliff_01.glb
bulk-nature/rocks-and-cliffs/coastal_cliff_02.glb
bulk-nature/rocks-and-cliffs/coastal_cliff_04.glb
bulk-nature/rocks-and-cliffs/moon_rock_01.glb
bulk-nature/rocks-and-cliffs/moon_rock_02.glb
bulk-nature/rocks-and-cliffs/moon_rock_03.glb
bulk-nature/rocks-and-cliffs/moon_rock_04.glb
bulk-nature/rocks-and-cliffs/moon_rock_05.glb
bulk-nature/rocks-and-cliffs/moon_rock_06.glb
bulk-nature/rocks-and-cliffs/moon_rock_07.glb
bulk-nature/rocks-and-cliffs/mountainside.glb
bulk-nature/rocks-and-cliffs/namaqualand_boulder_02.glb
bulk-nature/rocks-and-cliffs/namaqualand_boulder_03.glb
bulk-nature/rocks-and-cliffs/namaqualand_boulder_04.glb
bulk-nature/rocks-and-cliffs/namaqualand_boulder_05.glb
bulk-nature/rocks-and-cliffs/namaqualand_boulder_06.glb
bulk-nature/rocks-and-cliffs/namaqualand_boulders_01.glb
bulk-nature/rocks-and-cliffs/namaqualand_cliff_01.glb
bulk-nature/rocks-and-cliffs/namaqualand_cliff_02.glb
bulk-nature/rocks-and-cliffs/namaqualand_rocks_01.glb
bulk-nature/rocks-and-cliffs/namaqualand_stones_01.glb
bulk-nature/rocks-and-cliffs/rock_07.glb
bulk-nature/rocks-and-cliffs/rock_09.glb
bulk-nature/rocks-and-cliffs/rock_face_01.glb
bulk-nature/rocks-and-cliffs/rock_face_02.glb
bulk-nature/rocks-and-cliffs/rock_moss_set_01.glb
bulk-nature/rocks-and-cliffs/rock_moss_set_02.glb
bulk-nature/rocks-and-cliffs/sand_rocks_small_01.glb
bulk-nature/rocks-and-cliffs/stone_01.glb
bulk-nature/trees-and-logs/dead_quiver_branch_01.glb
bulk-nature/trees-and-logs/dead_quiver_branch_02.glb
bulk-nature/trees-and-logs/dead_quiver_trunk.glb
bulk-nature/trees-and-logs/dead_tree_trunk.glb
bulk-nature/trees-and-logs/dead_tree_trunk_02.glb
bulk-nature/trees-and-logs/dry_branches_medium_01.glb
bulk-nature/trees-and-logs/fir_sapling.glb
bulk-nature/trees-and-logs/fir_sapling_medium.glb
bulk-nature/trees-and-logs/island_tree_01.glb
bulk-nature/trees-and-logs/island_tree_02.glb
bulk-nature/trees-and-logs/island_tree_03.glb
bulk-nature/trees-and-logs/jacaranda_tree.glb
bulk-nature/trees-and-logs/pine_roots.glb
bulk-nature/trees-and-logs/pine_sapling_medium.glb
bulk-nature/trees-and-logs/pine_sapling_small.glb
bulk-nature/trees-and-logs/pine_tree_01.glb
bulk-nature/trees-and-logs/quiver_tree_01.glb
bulk-nature/trees-and-logs/quiver_tree_02.glb
bulk-nature/trees-and-logs/root_cluster_01.glb
bulk-nature/trees-and-logs/root_cluster_02.glb
bulk-nature/trees-and-logs/single_root.glb
bulk-nature/trees-and-logs/tree_small_02.glb
bulk-nature/trees-and-logs/tree_stump_01.glb
bulk-nature/trees-and-logs/tree_stump_02.glb
bulk-skies/dawn-fallback.jpg
bulk-skies/day-fallback.jpg
bulk-skies/dusk-fallback.jpg
bulk-skies/golden-hour-fallback.jpg
bulk-skies/golden-hour.hdr
bulk-skies/night-fallback.jpg
bulk-skies/overcast-fallback.jpg
bulk-skies/starry-fallback.jpg
bulk-skies/storm-clouds-fallback.jpg
bulk-skies/storm-clouds.hdr
bulk-sounds/bells/bell-single.ogg
bulk-sounds/bells/bell-tone-1.ogg
bulk-sounds/bells/bell-tone-2.ogg
bulk-sounds/bells/bell-tone-3.ogg
bulk-sounds/bells/chimes-soft.ogg
bulk-sounds/door/door-close-wood-kenney-1.ogg
bulk-sounds/door/door-close-wood-kenney-2.ogg
bulk-sounds/door/door-creak-hinge.ogg
bulk-sounds/door/door-creak-open.ogg
bulk-sounds/door/door-open-wood-kenney-1.ogg
bulk-sounds/door/door-open-wood-kenney-2.ogg
bulk-sounds/fire/fire-hearth-seamless.ogg
bulk-sounds/footsteps/footstep-generic.ogg
bulk-sounds/footsteps/footstep-kenney-00.ogg
bulk-sounds/footsteps/footstep-kenney-01.ogg
bulk-sounds/footsteps/footstep-kenney-02.ogg
bulk-sounds/footsteps/footstep-kenney-03.ogg
bulk-sounds/footsteps/footstep-kenney-04.ogg
bulk-sounds/footsteps/footstep-metal-01.ogg
bulk-sounds/footsteps/footstep-metal-02.ogg
bulk-sounds/forest/birds-park.ogg
bulk-sounds/forest/river-park.ogg
bulk-sounds/kettle/kettle-boiling.ogg
bulk-sounds/kettle/tea-pour.ogg
bulk-sounds/kettle/teapot-turn-on.ogg
bulk-sounds/page/book-close.ogg
bulk-sounds/page/book-flip-1.ogg
bulk-sounds/page/book-flip-2.ogg
bulk-sounds/page/book-flip-3.ogg
bulk-sounds/page/book-open.ogg
bulk-sounds/page/book-place-1.ogg
bulk-sounds/page/page-turn.ogg
bulk-sounds/rain/rain-loop-light.ogg
bulk-sounds/rain/rain-loop-soft.ogg
bulk-sounds/rain/rain-on-window-loop.ogg
bulk-sounds/storm/storm-ambience.ogg
bulk-sounds/wind/wind-ambience.ogg
bulk-sounds/wind/wind-park.ogg
clothing-closet/contact-sheet.png
furniture/bar-cart/coffeecart_01.glb
furniture/bench/painted_wooden_bench.glb
furniture/chest/treasure_chest.glb
furniture/dresser/drawer_cabinet.glb
furniture/dresser/vintage_cabinet_01.glb
furniture/dresser/vintage_wooden_drawer_01.glb
furniture/dressing-screen/chinese_screen_panels.glb
furniture/nightstand/painted_wooden_nightstand.glb
furniture/side-table/round_wooden_table_01.glb
furniture/side-table/side_table_01.glb
furniture/stool/folding_wooden_stool.glb
furniture/stool/metal_stool_01.glb
furniture/stool/painted_wooden_stool.glb
furniture/stool/wooden_stool_01.glb
furniture/stool/wooden_stool_02.glb
furniture/tea-table/chinese_tea_table.glb
g1-furniture-arch-textiles/armchair_carved_bergere_01.glb
g1-furniture-arch-textiles/cabinet_gothic_wardrobe_01.glb
g1-furniture-arch-textiles/contact-sheet.png
g2-study-magic-light-tavern/barrel_industrial_01.glb
g2-study-magic-light-tavern/cheese_box.glb
g2-study-magic-light-tavern/enamel_pot_cauldron.glb
g2-study-magic-light-tavern/kettle_vintage.glb
g2-study-magic-light-tavern/oak_wine_barrel.glb
g2-study-magic-light-tavern/picture_frame_fancy.glb
g2-study-magic-light-tavern/water_bottle.glb
g2-study-magic-light-tavern/wicker_basket_round.glb
g2-study-magic-light-tavern/wicker_basket_tall.glb
g2-study-magic-light-tavern/wooden_barrel_stack.glb
g3-plants-instruments-creatures/CONTACT-SHEET.png
g3-plants-instruments-creatures/anthurium_botany.glb
g3-plants-instruments-creatures/calathea_orbifolia.glb
g3-plants-instruments-creatures/deer_stag.glb
g3-plants-instruments-creatures/pachira_aquatica.glb
g4-clothing-armour-characters/contact-sheet.png
g4-clothing-armour-characters/corset_mannequin.glb
g4-clothing-armour-characters/flight_helmet.glb
g4-clothing-armour-characters/man_rigged_textured.glb
plants-instruments/cheiridopsis_succulent.glb
plants-instruments/contact-sheet.png
plants-instruments/crystalline_iceplant.glb
plants-instruments/fir_sapling_medium.glb
plants-instruments/flower_heliophila.glb
plants-instruments/flower_stinkkruid.glb
plants-instruments/grass_medium_01.glb
plants-instruments/grass_medium_02.glb
plants-instruments/island_tree_01.glb
plants-instruments/island_tree_01_lods.glb
plants-instruments/island_tree_02.glb
plants-instruments/island_tree_03.glb
plants-instruments/jacaranda_tree.glb
plants-instruments/jacaranda_tree_lods.glb
plants-instruments/pine_sapling_medium.glb
plants-instruments/pine_sapling_small.glb
plants-instruments/planter_box_01.glb
plants-instruments/planter_box_02.glb
plants-instruments/planter_box_03.glb
plants-instruments/potted_plant_01.glb
plants-instruments/potted_plant_02.glb
plants-instruments/potted_plant_04.glb
plants-instruments/shrub_01.glb
plants-instruments/shrub_02.glb
plants-instruments/shrub_03.glb
plants-instruments/shrub_04.glb
plants-instruments/tree_small_02.glb
plants-instruments/tree_small_02_lods.glb
plants-instruments/tree_stump_01.glb
plants-instruments/trowel_01.glb
plants-instruments/ukulele_01.glb
plants-instruments/watering_can_metal_01.glb
plants-instruments/weed_plant_02.glb
plants-instruments/wicker_basket_02.glb
plants-instruments/wild_rooibos_bush.glb
study-magic/CONTACT-SHEET.png
study-magic/binder_notebook.glb
study-magic/binoculars.glb
study-magic/book_encyclopedia_set_01.glb
study-magic/chemistry_set.glb
study-magic/magnifying_glass_01.glb
study-magic/wine_bottles_01.glb
tavern-kitchen/3DApple001.glb
tavern-kitchen/3DBread001.glb
tavern-kitchen/3DLemon001.glb
tavern-kitchen/3DPastry001.glb
tavern-kitchen/3DPear001.glb
tavern-kitchen/WoodenTable_01.glb
tavern-kitchen/brass_goblets.glb
tavern-kitchen/brass_pan_01.glb
tavern-kitchen/brass_pot_01.glb
tavern-kitchen/brass_pot_02.glb
tavern-kitchen/carrot_cake.glb
tavern-kitchen/carved_wooden_plate.glb
tavern-kitchen/ceramic_pot.glb
tavern-kitchen/dining_table.glb
tavern-kitchen/food_apple_01.glb
tavern-kitchen/food_pears_asian_01.glb
tavern-kitchen/hanging_industrial_lamp.glb
tavern-kitchen/metal_jug.glb
tavern-kitchen/metal_stool_01.glb
tavern-kitchen/painted_wooden_bench.glb
tavern-kitchen/pot_enamel_01.glb
tavern-kitchen/round_wooden_table_01.glb
tavern-kitchen/russian_food_cans_01.glb
tavern-kitchen/strawberry_chocolate_cake.glb
tavern-kitchen/sweet_potato.glb
tavern-kitchen/wine_bottles_01.glb
tavern-kitchen/wooden_bowl_01.glb
tavern-kitchen/wooden_cutting_board.glb
tavern-kitchen/wooden_picnic_table.glb
tavern-kitchen/wooden_spoon.glb
tavern-kitchen/wooden_stool_01.glb
tavern-kitchen/yellow_onion.glb
textiles-wash/basket_wicker_1.glb
textiles-wash/bed_frame_old.glb
textiles-wash/bed_gothic.glb
textiles-wash/bucket_wood_1.glb
textiles-wash/bucket_wood_2.glb
textiles-wash/cabinet_vintage.glb
textiles-wash/chest_treasure.glb
textiles-wash/contact-sheet.png
textiles-wash/jug_metal.glb
textiles-wash/mirror_ornate.glb
textiles-wash/nightstand_classic.glb
textiles-wash/side_table.glb
textiles-wash/spinning_wheel.glb
textiles-wash/stool_chinese.glb
textiles-wash/stool_folding.glb```

## Put back on 3 Dec 2026

The prune removed 521 files (about 887 MB). 61 of them are loaded by code, so they were put back. 18 went back in the first round (the Godot bubble kitchen, the Lantern Bath tile AO maps, tool scripts and the clothing-closet viewer). The other 43 are `ao.jpg` maps: `web/shared/render-kit.js` (unless a set says `hasAO: false`), `web/underground/ug-kit.js` and `web/wing-kit/kit.js` build `<texture folder>/ao.jpg` at run time, so a search by file name cannot see them. Every `ao.jpg` that existed before the prune is present again. These 61 files are therefore not in the list above:

- `web/assets/architecture/stone_fire_pit.glb`
- `web/assets/architecture/textures/castle_wall_varriation/castle_wall_varriation_arm_1k.jpg`
- `web/assets/architecture/textures/castle_wall_varriation/castle_wall_varriation_diff_1k.jpg`
- `web/assets/architecture/textures/castle_wall_varriation/castle_wall_varriation_nor_gl_1k.jpg`
- `web/assets/bulk-decor/decor-and-art/concrete_cat_statue.glb`
- `web/assets/bulk-textures/bark/acg-bark-bark002/ao.jpg`
- `web/assets/bulk-textures/bark/acg-bark-bark003/ao.jpg`
- `web/assets/bulk-textures/bark/acg-bark-bark004/ao.jpg`
- `web/assets/bulk-textures/brick-plaster/acg-bricks-4-bricks073b/ao.jpg`
- `web/assets/bulk-textures/brick-plaster/acg-bricks-4-bricks073c/ao.jpg`
- `web/assets/bulk-textures/brick-plaster/acg-bricks-5-bricks091/ao.jpg`
- `web/assets/bulk-textures/brick-plaster/acg-bricks-5-bricks092/ao.jpg`
- `web/assets/bulk-textures/cobble-paving/acg-paving-stones-2-pavingstones025/ao.jpg`
- `web/assets/bulk-textures/cobble-paving/acg-paving-stones-2-pavingstones026/ao.jpg`
- `web/assets/bulk-textures/cobble-paving/acg-paving-stones-5-pavingstones094/ao.jpg`
- `web/assets/bulk-textures/cobble-paving/acg-paving-stones-5-pavingstones095/ao.jpg`
- `web/assets/bulk-textures/cobble-paving/acg-paving-stones-pavingstones002/ao.jpg`
- `web/assets/bulk-textures/fabric/acg-fabric-2-fabric030/ao.jpg`
- `web/assets/bulk-textures/fabric/acg-fabric-3-fabric051/ao.jpg`
- `web/assets/bulk-textures/fabric/acg-fabric-3-fabric052/ao.jpg`
- `web/assets/bulk-textures/grass/acg-grass-grass001/ao.jpg`
- `web/assets/bulk-textures/grass/acg-grass-grass002/ao.jpg`
- `web/assets/bulk-textures/grass/acg-grass-grass003/ao.jpg`
- `web/assets/bulk-textures/ground/acg-gravel-gravel003/ao.jpg`
- `web/assets/bulk-textures/ground/acg-ground-2-ground023/ao.jpg`
- `web/assets/bulk-textures/ground/acg-ground-2-ground024/ao.jpg`
- `web/assets/bulk-textures/ground/acg-ground-3-ground044/ao.jpg`
- `web/assets/bulk-textures/ground/acg-ground-5-ground082l/ao.jpg`
- `web/assets/bulk-textures/ground/acg-ground-5-ground082s/ao.jpg`
- `web/assets/bulk-textures/metal/acg-rust-rust001/ao.jpg`
- `web/assets/bulk-textures/paper/ph-paper-and-card-decrepit-wallpaper/ao.jpg`
- `web/assets/bulk-textures/roof-tiles/acg-tiles-3-tiles070/ao.jpg`
- `web/assets/bulk-textures/roof-tiles/acg-tiles-4-tiles098/ao.jpg`
- `web/assets/bulk-textures/roof-tiles/acg-tiles-4-tiles099/ao.jpg`
- `web/assets/bulk-textures/stone/acg-rock-2-rock027/ao.jpg`
- `web/assets/bulk-textures/stone/acg-rock-2-rock028/ao.jpg`
- `web/assets/bulk-textures/stone/acg-rock-rock002/ao.jpg`
- `web/assets/bulk-textures/stone/acg-rock-rock003/ao.jpg`
- `web/assets/bulk-textures/stone/acg-rocks-rocks001/ao.jpg`
- `web/assets/bulk-textures/stone/acg-rocks-rocks002/ao.jpg`
- `web/assets/bulk-textures/stone/ph-stone-2-granite-tile-03/ao.jpg`
- `web/assets/bulk-textures/stone/ph-stone-aerial-grass-rock/ao.jpg`
- `web/assets/bulk-textures/wicker/acg-wicker-wicker001/ao.jpg`
- `web/assets/bulk-textures/wicker/acg-wicker-wicker002/ao.jpg`
- `web/assets/bulk-textures/wood/acg-planks-2-planks024a/ao.jpg`
- `web/assets/bulk-textures/wood/acg-planks-2-planks024b/ao.jpg`
- `web/assets/bulk-textures/wood/acg-wood-floor-2-woodfloor035/ao.jpg`
- `web/assets/bulk-textures/wood/acg-wood-floor-2-woodfloor036/ao.jpg`
- `web/assets/bulk-textures/wood/acg-wood-floor-2-woodfloor037/ao.jpg`
- `web/assets/bulk-textures/wood/acg-wood-floor-woodfloor003/ao.jpg`
- `web/assets/clothing-closet/bench-painted-wood.glb`
- `web/assets/clothing-closet/boots-rubber.glb`
- `web/assets/clothing-closet/chest-treasure.glb`
- `web/assets/clothing-closet/gloves-garden.glb`
- `web/assets/clothing-closet/hat-fishermans.glb`
- `web/assets/clothing-closet/rack-worn-metal.glb`
- `web/assets/clothing-closet/shoe-variants.glb`
- `web/assets/furniture/wall-shelf/shelf_01.glb`
- `web/assets/furniture/wall-shelf/wooden_display_shelves_01.glb`
- `web/assets/g1-furniture-arch-textiles/hanging_wall_shelf_painted_01.glb`
- `web/assets/plants-instruments/wicker_basket_01.glb`
