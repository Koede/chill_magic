# Pack B sourcing notes (clothing, textiles, study, magic, plants, instruments, wash, closet)

No models were downloaded in this pass. These notes save the discovery work for the per-pack search threads.

## What the cloud environment can reach
- Blocked: polyhaven.com, ambientCG, kenney.nl, quaternius.com, sketchfab, opengameart, itch.io, jsdelivr, unpkg, archive.org, zenodo, huggingface.
- Works: `raw.githubusercontent.com` (any public repo), `git clone --depth 1` of public GitHub repos (use `GIT_LFS_SKIP_SMUDGE=1`), `gh api search/repositories`, the npm registry, pypi.
- `gh api repos/X/git/trees` needs add_repo; a plain git clone does not.

## Mirrors found
- `zuujis-cc0` org (CC0 mirror of Poly Haven, ambientCG, OpenGameArt). Catalogue: github.com/zuujis-cc0/cc0-catalog. Each repo has `MANIFEST.tsv` with SHA-256. Existing pipeline: `scripts/polyhaven/` (fetch.py, to_glb.mjs). 796 model entries; OGA 3D folder names are listed by reading `MANIFEST.tsv` of `opengameart-3d-art` and `-2` to `-14`.
- `KhronosGroup/glTF-Sample-Assets` via raw (`Models/<Name>/glTF-Binary/<Name>.glb`), licences per model (CC0 or CC-BY 4.0). Already used: see assets/CREDITS.md.
- `trebeljahr/quaternius-showcase`: Quaternius CC0 packs as GLB under `public/glb/<pack>/` (1545 files: house_interior_pack 123, rpg_items_pack 106, medieval_village_pack 44, survival_pack 53, nature_pack 150, crops_pack 102, and more). Stylised low poly: fits the painterly rooms, not the hero rooms. Cloned to scratch only, nothing copied.
- `ETdoFresh/kenney.nl` and `shorepine/kenney`: Kenney CC0 mirrors (stylised). Not inspected.

## Candidate matches already in Poly Haven (zuujis mirror), not yet in the repo
round_spectacles, rubber_boots, fishermans_hat, garden_gloves_01, pocket_watch, vintage_suitcase, throw_pillows_01, ornate_mirror_01, antique_ceramic_vase_01, brass_vase_01-04, ceramic_vase_01-04, planter_pot_clay, potted_plant_01/02/04, fern_02, shrub_01-04, moss_01, wicker_basket_01/02, treasure_chest, watering_can_metal_01, Ukulele_01, chess_set, magnifying_glass_01, binoculars, vintage_microscope, chemistry_set, bunsen_burner, seadogs_compass, book_encyclopedia_set_01, decorative_book_set_01, postcard_set_01, spinning_wheel_01, wooden_bucket_01/02, tea_set_01, jug_01, folding_wooden_stool.
(some are already in assets/props/polyhaven)

## OGA candidates (3D, low poly, mostly CC0)
3d-potion, n64-potions, 50-bottles-3d, runes-3d, belt, lowpoly-shoe, old-bookshelf-with-books, classical-guitar, low-poly-trumpet, 3d-piano-model, make-up, necklace, ring-0, bird-bath, porcelain-jar, low-poly-staffs, low-poly-mushroom-kit, fungus-pack1, vintage-cotton-mattress, inventory-items, old-kitchenware.

## Khronos candidates not yet used
Corset, MaterialsVariantsShoe, SunglassesKhronos, DiffuseTransmissionPlant, ScatterPlant, IridescenceAbalone, WaterBottle, SheenCloth, MosquitoInAmber.

## Likely NOT FOUND realistic (for modelling threads)
quill, scroll, globe, telescope, orrery, armillary sphere, wand, crystal ball, ship in a bottle, harp, violin, flute, drum, music box, wind chimes, washstand, copper tub, hanging rail, hangers, dress form, cloak, scarf, satchel, tapestry, runner rug, curtains (cloth may be simulated or made from textures). Verify with the search before modelling.
