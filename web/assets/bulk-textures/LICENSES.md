# Bulk PBR textures: licences and sources

All 94 sets are CC0 1.0 Universal (public domain dedication). No attribution is required, but it is recorded here and in `CATALOGUE.json`.

Sources, pulled from the zuujis-cc0 mirror (`raw.githubusercontent.com/zuujis-cc0/<repo>/main/...`), each file checked against its SHA-256 in the repo's `MANIFEST.tsv`:

- ambientCG (ambientcg.com): 91 sets, CC0 1.0. https://ambientcg.com
- Poly Haven (polyhaven.com): 3 sets, CC0 1.0. https://polyhaven.com

Processing: 1K sources re-encoded to JPG (albedo q85, normal q90, rough/AO q85). Normal maps are OpenGL-style (green up), as three.js expects. Poly Haven ARM maps were split into rough (G) and AO (R).

Not included: glass and water normal sets (not found on the mirror).
