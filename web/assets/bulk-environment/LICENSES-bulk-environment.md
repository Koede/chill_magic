# Licences: bulk environment kits (castle, tower and academy pieces)

All 51 models are under **CC0 1.0** (public domain dedication). No attribution is legally required. The credits below are kept because they are the honest source record and cost nothing.

| Pack | Models | Style | Licence | Creator | Source pages |
| --- | ---: | --- | --- | --- | --- |
| Poly Haven architecture (via zuujis-cc0 mirror) | 8 | REALISTIC | CC0 1.0 | Poly Haven artists (named on each page) | https://polyhaven.com/a/{asset} |
| Kenney Castle Kit 2.0 (via zuujis-cc0 mirror) | 27 | STYLISED | CC0 1.0 | Kenney (kenney.nl) | https://kenney.nl/assets/castle-kit |
| Kenney Fantasy Town Kit 2.0 (via zuujis-cc0 mirror) | 16 | STYLISED | CC0 1.0 | Kenney (kenney.nl) | https://kenney.nl/assets/fantasy-town-kit |

## How each licence was checked

- **Kenney Castle Kit and Fantasy Town Kit:** the licence text shipped inside each pack is saved beside this file (`licence-kenney-castle-kit.txt`, `licence-kenney-fantasy-town-kit.txt`). Both say "Creative Commons Zero, CC0".
- **Poly Haven:** the zuujis-cc0 catalogue (https://github.com/zuujis-cc0/cc0-catalog) states that every mirrored Poly Haven asset is CC0 1.0. Each Poly Haven asset page states the same. The mirror was used because polyhaven.com is not reachable from the build environment.
- **Integrity:** every downloaded file was checked against the SHA-256 in its mirror's `MANIFEST.tsv` before it was used (`scripts/bulk-environment/fetch.py`).

## Which mirror repos were used

- https://github.com/zuujis-cc0/polyhaven-models-architecture (Poly Haven)
- https://github.com/zuujis-cc0/opengameart-kenney-3d-art (Kenney castle and town kits)

## Not included

- Kenney's GLB files were not modified except for re-packing into one GLB file each. Textures are the originals (one colour atlas per Kenney kit; PBR maps for Poly Haven).
- Quaternius packs were reachable but were not added in this pass.

Full per-model details (source, size, triangle count, style, group) are in `CATALOGUE-bulk-environment.json`.
