# Clothing and closet: how the models were pulled in

1. `python3 -I fetch_ph.py CACHE` downloads the Poly Haven 1k glTF folders from the zuujis-cc0 mirror, checking each file's SHA-256 against that repo's MANIFEST.tsv. Edit `MAN` and `PICKS` at the top for the manifests and assets.
2. `convert.mjs OUT` converts them to GLB with gltf-transform (textures resized and compressed, the trunk simplified). It also converts the Khronos shoe. Needs `@gltf-transform/{core,extensions,functions}@4`, `sharp`, `meshoptimizer` and `obj2gltf` from npm. Paths at the top point at the download cache.
3. `viewer.html` is a three.js 0.160 page used to render the contact sheet. `shoot.cjs` drives it with Playwright and writes `contact-sheet.png`. Serve the folder over http first.

Downloaded files are only parsed as glTF, OBJ or images. Nothing from them is run. Licences and sources: `web/assets/clothing-closet/LICENSES-clothing-closet.md`.
