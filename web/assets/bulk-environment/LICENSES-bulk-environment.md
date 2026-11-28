# Licences: bulk environment kits (realistic castle, tower, courtyard and academy models)

All 45 models are Poly Haven assets under **CC0 1.0** (public domain dedication). No attribution is legally required.

| Pack | Models | Style | Licence | Creator | Source pages |
| --- | ---: | --- | --- | --- | --- |
| Poly Haven (via zuujis-cc0 mirrors) | 45 | REALISTIC | CC0 1.0 | Poly Haven artists (named on each page) | https://polyhaven.com/a/{asset} |

Groups: academy (3), balcony (1), castle (1), courtyard (2), decor (2), door (1), exterior (2), gate (3), hall (4), rock (13), statue (1), storage (8), tower (1), window (3).

## How the licence was checked

- **Poly Haven:** the zuujis-cc0 catalogue (https://github.com/zuujis-cc0/cc0-catalog) states that every mirrored Poly Haven asset is CC0 1.0. Each Poly Haven asset page states the same. The mirrors were used because polyhaven.com is not reachable from the build environment.
- **Integrity:** every downloaded file was checked against the SHA-256 in its mirror's `MANIFEST.tsv` before use (`scripts/bulk-environment/fetch.py`).

## Mirror repos used

- https://github.com/zuujis-cc0/polyhaven-models-architecture
- https://github.com/zuujis-cc0/polyhaven-models-containers-and-storage
- https://github.com/zuujis-cc0/polyhaven-models-decor-and-art
- https://github.com/zuujis-cc0/polyhaven-models-furniture
- https://github.com/zuujis-cc0/polyhaven-models-industrial-and-infrastructure
- https://github.com/zuujis-cc0/polyhaven-models-lighting
- https://github.com/zuujis-cc0/polyhaven-models-nature
- https://github.com/zuujis-cc0/polyhaven-models-nature-5

## Changes made when building

- Models whose scan mesh exceeded 150,000 triangles were decimated to that count with meshoptimizer (listed as `decimated` in the catalogue). Textures were not changed.

Per-model details (source, size, triangle count, style, group) are in `CATALOGUE-bulk-environment.json`.
