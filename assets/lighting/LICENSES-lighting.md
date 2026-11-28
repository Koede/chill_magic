# Lighting models: licences and sources

Every model in this folder is realistic, from Poly Haven, and CC0. Nothing here needs credit, but each source and licence is recorded so the chain stays auditable.

Models already in the repo (in `assets/props/found/`, with their own CC-BY credits in `assets/props/found/MANIFEST.md`) are listed in `FOUND-NOT-FOUND-lighting.md` and are not copied here.

## Pulled in

| File | What it is | Licence | Source | Author / pack |
| --- | --- | --- | --- | --- |
| `chandelier_brass_01.glb` | Brass chandelier with cream shades | CC0-1.0 | https://polyhaven.com/a/Chandelier_01 | Poly Haven (author named on the source page) |
| `chandelier_02.glb` | Hanging chandelier with cream shades | CC0-1.0 | https://polyhaven.com/a/Chandelier_02 | Poly Haven (author named on the source page) |
| `hanging_lantern_01.glb` | Metal storm lantern on a hook | CC0-1.0 | https://polyhaven.com/a/Lantern_01 | Poly Haven (author named on the source page) |
| `brass_diya_lantern.glb` | Brass diya lantern | CC0-1.0 | https://polyhaven.com/a/brass_diya_lantern | Poly Haven (author named on the source page) |
| `wooden_lantern.glb` | Wood-frame lantern with panels | CC0-1.0 | https://polyhaven.com/a/wooden_lantern_01 | Poly Haven (author named on the source page) |
| `wall_sconce_industrial.glb` | Wall lamp on a bracket with a metal shade | CC0-1.0 | https://polyhaven.com/a/industrial_wall_sconce | Poly Haven (author named on the source page) |
| `brass_candleholders.glb` | Five-arm candelabra with two candlesticks | CC0-1.0 | https://polyhaven.com/a/brass_candleholders | Poly Haven (author named on the source page) |
| `wooden_candlestick.glb` | Turned wooden candlestick with a candle | CC0-1.0 | https://polyhaven.com/a/wooden_candlestick | Poly Haven (author named on the source page) |
| `oil_lamp_vintage.glb` | Vintage oil lamp, brass base with a painted porcelain font | CC0-1.0 | https://polyhaven.com/a/vintage_oil_lamp | Poly Haven (author named on the source page) |

## Notes on the files

- **Poly Haven** models come from the zuujis-cc0 GitHub mirror (https://github.com/zuujis-cc0), checked against each file's SHA-256 in the mirror's MANIFEST. The mirror's own licence is CC0; the original pages are at polyhaven.com.
- Textures are PBR (base colour, normal, and ORM where the source has them), resized to at most 1024 px.
- `brass_candleholders` and `wooden_candlestick` were reduced to about 30% of their triangles (meshoptimizer), because the originals were over 40,000 triangles each.
- Models were converted to GLB with `@gltf-transform` 4, from glTF sources. No Draco compression.
