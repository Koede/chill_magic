# Poly Haven assets for the hero rooms

The library and the bedroom aim for a realistic look, so their furniture, lighting and surfaces come from [Poly Haven](https://polyhaven.com): photo-scanned and carefully modelled assets, all CC0.

polyhaven.com is blocked in the cloud build environment, so the files come from the [zuujis-cc0](https://github.com/zuujis-cc0) mirror on GitHub. Its `MANIFEST.tsv` lists each file's SHA-256 and original Poly Haven URL, and `fetch.py` refuses any file whose checksum doesn't match.

- `picks.json`: what we take, which room it's for and why
- `fetch.py CACHE [--res 1k|2k]`: downloads and verifies the picks
- `to_glb.mjs CACHE`: packs each model into one `.glb` in `assets/props/polyhaven/` and copies texture sets into `assets/textures/<name>/` as `albedo/normal/rough/ao.jpg`
- `recolour.py`: makes `rose_damask`, `moss_velvet` and `limewash_plaster` from the jacquard, velour and clay plaster scans

```bash
python3 scripts/polyhaven/fetch.py /tmp/ph
npm i @gltf-transform/core@4 @gltf-transform/extensions@4 @gltf-transform/functions@4
node scripts/polyhaven/to_glb.mjs /tmp/ph
python3 scripts/polyhaven/recolour.py
```

To add an asset, find it in the [catalogue](https://github.com/zuujis-cc0/cc0-catalog), add a row to `picks.json`, rerun, and update the two manifests and `assets/CREDITS.md`.
