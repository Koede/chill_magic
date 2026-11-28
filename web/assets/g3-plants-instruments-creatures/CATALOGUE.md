# Catalogue: group 3 plants, instruments and creatures

Four models pass the realism and licence checks. Most of the requested list is still missing (see the notes in the FOUND-NOT-FOUND files and the summary in the pull request).

| Name | File | Source URL | Author | Licence | Format | Rigged or static | Realism verdict | What it replaces |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Pachira aquatica (money tree, potted) | pachira_aquatica.glb | https://polyhaven.com/a/pachira_aquatica_01 (2k glTF: https://api.polyhaven.com/files/pachira_aquatica_01) | Scan: Rob Tuytel; model: Rico Cilliers (Poly Haven) | CC0 1.0 | glTF 2.0 binary, embedded PBR textures (2k) | Static | Realistic, scanned, high detail (77k tris). | Loose stand-in only for the fiddle-leaf plant (it is not a fig). |
| Anthurium botany | anthurium_botany.glb | https://polyhaven.com/a/anthurium_botany_01 | Scan: Rob Tuytel; model: Rico Cilliers (Poly Haven) | CC0 1.0 | glTF 2.0 binary, embedded PBR textures (2k) | Static | Realistic, scanned, high detail (67k tris). | No direct target. Extra houseplant. |
| Calathea orbifolia | calathea_orbifolia.glb | https://polyhaven.com/a/calathea_orbifolia_01 | Scan: Rob Tuytel; model: Rico Cilliers (Poly Haven) | CC0 1.0 | glTF 2.0 binary, embedded PBR textures (2k) | Static | Realistic, scanned (17k tris). | No direct target. Extra houseplant. |
| Stag (deer, rigged and animated) | deer_stag.glb | https://opengameart.org/content/old-deer-male (file: https://opengameart.org/sites/default/files/deer1.blend) | CDmir (Cestmir Dammer) | CC0 1.0 | glTF 2.0 binary, embedded textures (diffuse, 8 images), 10 animation clips | Rigged and animated (10 clips) | Borderline. Textured and rigged, but only about 4.9k tris, and the antlers and body read semi-stylised in the render. Use at distance or as a placeholder. | Deer and stags (partial: stag only, no doe). |

## Checked and held back

Not in the folder because they failed the realism or PBR rules, or had missing textures:

- Lute (OpenGameArt "lute", CC0): 913 tris, untextured white material. Low poly, rejected.
- Violin (OpenGameArt "violin", GPL 2.0): 1.9k tris, low poly. Rejected.
- Charango (OpenGameArt "charango", GPL 3.0): 2.7k tris, untextured. Rejected.
- Classical guitar (OpenGameArt "classical-guitar", CC0, author MonoTone): 4.9k tris, flat-colour materials with no image textures. Rejected under the PBR rule.
- Grand piano (OpenGameArt "3d-piano-model", CC0, author pickentcode): about 23k tris. Geometry is realistic, but many texture images (60) point to files that are not in the download, so parts render plain. Held back until textures are fixed.
- Rigged horse (OpenGameArt "rigged-horse", CC0): 15k tris, rigged, but all textures are missing. Rejected.
- Doe (OpenGameArt "deer-female", CC0): textures missing. Rejected.
- Rooster (OpenGameArt "rooster-animated", CC0): stylised look, many textures missing. Rejected.
- Fox (OpenGameArt "fox-0", CC0): 342 tris. Rejected as low poly.
- Wolf (OpenGameArt "3d-wolf", CC0): about 5.4k faces, low poly. Rejected.
