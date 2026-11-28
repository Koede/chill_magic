# Group 4 catalogue: clothing, armour and characters

Only three models passed the realism and licence checks. Everything else on the group 4 list is still missing (see the end).

| Name | File | Source URL | Author | Licence | Format | Rigged or static | Realism verdict | What it replaces |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Male character, textured (rigged) | `man_rigged_textured.glb` | https://opengameart.org/content/character-guy-rigged (file `emopreben_man_model_1.zip`) | EmoPreben | CC0 1.0 (as shown on the OpenGameArt page) | GLB (converted from FBX, PBR diffuse, normal and metallic maps) | Rigged: one armature, one animation clip | Realistic-leaning male body, about 48k triangles, PBR textured. Face and hands are simple. Accepted. | Nothing in PR 39. It is the first realistic rigged human; the PR 39 pieces are not characters. |
| Corset on fabric mannequin (female) | `corset_mannequin.glb` | https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/Corset | UX3D (per Khronos README) | CC0 1.0 | GLB (Khronos original, embedded textures) | Static | Realistic fabric dress form with a corset and collar, about 18k triangles, PBR textured. Accepted. | Partly covers the dress form (the target was a headless form, this one has a neck and collar) and dresses/corsets. Not in PR 39. |
| Flying helmet on wooden stand (A-11) | `flight_helmet.glb` | https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/FlightHelmet | Khronos sample; README credit "Public" | CC0 1.0 | GLB (converted from glTF; textures reduced from 2048 to 1024 px to keep the file small) | Static | Realistic, high-detail PBR helmet with goggles and oxygen hose. Not fantasy armour. Accepted as a realistic helmet. | Partly covers the helmets target (no great helm, kettle hat or bascinet was found). Not in PR 39. |

## Rejected candidates (for the record)

| Candidate | Source | Reason |
| --- | --- | --- |
| Cesium Man (rigged) | Khronos `CesiumMan` (CC-BY 4.0) | Low poly, about 4.7k triangles. Rejected as low-poly. |
| Damaged Helmet | Khronos `DamagedHelmet` | Licence is CC-BY-NC 4.0 for the earlier base model. Rejected as non-commercial. |
| Sci-Fi Helmet | Khronos `SciFiHelmet` (CC0) | Sci-fi, not fantasy. Not converted. |
| Female Basic rigged (painted) | OpenGameArt `basic-female-0`, CC0 | Painted, mid-poly, reads stylised. Rejected. |
| Bald Man rigged (painted) | OpenGameArt `bald-man-rigged`, CC0 | Painted, mid-poly, reads stylised. Rejected. |
| Strong Man (ANI_FORTE3) | OpenGameArt `strong-man`, CC0 | No textures in the FBX. Rejected. |
| HOMEN5 static | OpenGameArt `human-0`, CC0 | Not checked for textures in time. Not included. |

## Still missing from the group 4 list

Ankle boots, riding boots, slippers, sandals, hooded cloak, wizard hat, scarf, belt and pouch, satchel, hanging rail, dress form (only the corset mannequin above), shoe rack, full-length mirror, robes, dresses (beyond the corset); helmets (great helm, kettle hat, bascinet), chainmail, plate pieces, shields, banners and heraldry, bows, quivers, polearms, weapon racks; female realistic rigged human; fantasy outfits.

Poly Haven (CC0) was checked for apparel and weapons. Every relevant item it has is already in the repo (rubber boots, fisherman's hat, garden gloves, worn metal rack, kite shield, axes, mace, hatchet). It has no new clothing or armour.
