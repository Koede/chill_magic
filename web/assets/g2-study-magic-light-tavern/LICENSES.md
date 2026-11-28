# Licences: group 2 study, magic, lighting and tavern models

## Poly Haven models (10 files plus lantern and chandelier)

- Licence: CC0 1.0 Universal (public domain dedication). Poly Haven states that all its assets are CC0. Full text: https://creativecommons.org/publicdomain/zero/1.0/legalcode
- Confirmation: the Poly Haven info API returned an empty `license` field for these assets, so the per-asset licence is taken from Poly Haven's published policy, not from the asset record. Treat as CC0 per policy; re-check the asset page if exact terms are needed.
- Attribution: not required by CC0. Credited anyway, by author, in CATALOGUE.md.
- Files: oak_wine_barrel.glb, wooden_barrel_stack.glb, barrel_industrial_01.glb, wicker_basket_round.glb, wicker_basket_tall.glb, kettle_vintage.glb, enamel_pot_cauldron.glb, picture_frame_fancy.glb, cheese_box.glb, lantern_01.glb, chandelier_03.glb.

## Khronos glTF Sample Assets (1 file)

- Model: WaterBottle, from https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/WaterBottle
- Licence of model files: CC0 1.0 Universal, per the folder's LICENSE.md.
- Licence of metadocumentation (LICENSE.md, metadata.json and similar): CC-BY 4.0, per the same LICENSE.md. The GLB itself is a model file, so CC0 applies to it.
- Attribution: not required for the model file under CC0. Not credited by author because the author was not read from the metadata.
- File: water_bottle.glb.

## Other licences checked but not used

- Khronos PotOfCoals, AnisotropyBarnLamp and IridescenceLamp: CC-BY 4.0 (author credits in each folder's README). Not included, because none matches a target item.
- Khronos DiffuseTransmissionTeacup: CC0 model files. Not included, because a teacup is not on the target list.
- Smithsonian 3D (3d.si.edu, CC0 by policy): not used. The site returned HTTP 403 to automated requests and the Open Access API was rate-limited for the demo key, so no asset was downloaded or licence-checked there.
- Sketchfab: not used. No API token in the environment, and no account was created.

## Unknown

- Khronos WaterBottle author: unknown (not read from metadata).
- Poly Haven exact per-asset licence field: unknown from the API; CC0 per Poly Haven policy.
