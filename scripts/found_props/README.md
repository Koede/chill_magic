# Adapting found models

`adapt_found_props.mjs` takes models from the Khronos glTF Sample Assets library and makes them fit for Wrenhaven. `jobs.json` lists each one, and `imgfix.py` does the texture work.

For each model it:

- drops the nodes you name (the lantern's street post, for example)
- paints out logo rectangles. Each pixel row inside the rectangle is replaced with that row's median colour, which works on unwrapped cylinders.
- caps textures at the size you give
- removes Draco compression
- rescales to a target height and recentres so the model sits on y = 0

To run it, download the source `.glb` files next to `jobs.json` from https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models, then:

```bash
npm i @gltf-transform/core@4 @gltf-transform/extensions@4 @gltf-transform/functions@4 draco3dgltf
TOOL=$PWD/imgfix.py OUT=../../assets/props/found node adapt_found_props.mjs
```

Record every new model's licence in `assets/props/found/MANIFEST.md` and `assets/CREDITS.md`.
