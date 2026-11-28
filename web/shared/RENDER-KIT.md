# Render kit: beautiful and cheap

`render-kit.js` is the one place every page gets its look from. Rooms call it instead of tuning their own renderer, so the whole castle reads as one place.

```js
import { createKit } from '../shared/render-kit.js';
const kit = await createKit({
  renderer, scene, camera,                     // or pass { canvas } and it makes the renderer
  preset: 'photoreal-hero',                    // 'photoreal-hero' (bedroom, library) or 'painterly' (everything else)
  quality: 'auto',                             // 'low' | 'medium' | 'high' | 'ultra' | 'auto'
  hdri: '../../assets/hdri/fireplace_1k.hdr',  // optional image-based light
});
renderer.setAnimationLoop(() => kit.render()); // replaces renderer.render(scene, camera)
addEventListener('resize', () => kit.resize(innerWidth, innerHeight));
```

Needs the import map `three` and `three/addons/` at the same three.js version (the demo uses 0.170.0). Try it: run `python3 -m http.server` from the repo root, then open `web/shared/render-kit-demo.html`. The panel switches preset, quality, view, golden hour or night, and each effect on or off. "Compare with plain three.js" gives a slider.

Before and after stills are in `docs/render-kit/`.

## What the kit gives you

| Piece | What it does | Call |
| --- | --- | --- |
| Presets | `photoreal-hero` and `painterly`. Every field can be overridden with `createKit({ settings })` or `kit.set(name, value)` | `kit.setPreset(name)` |
| Quality tiers | `low` skips the composer entirely. `medium` adds tone map, bloom, grade, SMAA. `high` adds GTAO and 4x MSAA. `ultra` adds 4096 shadows and 16 AO samples | `kit.setQuality(q)` |
| Adaptive quality | `auto` shrinks the pixel ratio first, then drops a tier when frames take over 26 ms, and climbs back after 8 calm seconds (never to ultra) | `quality: 'auto'` |
| Light from an HDRI | prefiltered once, so it costs nothing per frame | `hdri:` option |
| Room probe | renders the finished room into a cube once and uses it as the ambient and reflection light, so warm walls and wood bleed into every material | `kit.bakeProbe(position)` after the room is built |
| Photo materials | `kit.loadPBR(base, 'old_wood_floor', { repeat, tint })` loads albedo, normal, roughness and AO with anisotropy, and breaks up tiling with world-space noise. Sheen on linen and velvet, clearcoat on lacquer, anisotropic brass: see `MATERIAL_HINTS` | `kit.loadPBR` |
| Imported props | turns on shadows, uv1 for baked AO, and sharp filtering | `kit.enhance(gltf.scene)` |
| Light shafts and dust | one draw call of soft additive shaft from a window to the floor, and drifting dust that glows inside it | `kit.addShaft`, `kit.addDust` |
| Flicker | candle and lamp lights that breathe | `kit.flicker(light)` returns an update function to call each frame |
| Decals | wear, stains and spills projected onto surfaces | `kit.addDecal` |
| Painterly | hand wobble, Kuwahara brush, ink edges, gouache colour, paper | the `painterly` preset |
| Grade | split tone, contrast, saturation, vignette, film grain, lens fringe | on by default |

Mark things that should not receive ambient occlusion or appear in the probe (light shafts, flames, sky planes) with `mesh.userData.noAO = true` and `mesh.userData.noProbe = true`.

## What worked best for the least cost

Measured on the demo room at 960x540 on a CPU software renderer, because the build container has no graphics card. The numbers only compare the effects with each other. A real graphics card is many times faster. With everything on, a frame took about 2.2 times as long as the plain render.

| Effect | Looks | Cost | Verdict |
| --- | --- | --- | --- |
| Tone mapping (ACES for warm interiors) | big: sunlight and lamps stop clipping to flat white | about free | Always on. AgX and Neutral are in the kit but look greyer next to candles |
| Image-based light from the HDRI | big: shadows stop being black and materials pick up colour | cheap, about +10% | Always on at every tier. Turn it down at night with `kit.envScale` |
| Colour grade, vignette, grain | big for mood | about free | Always on. Vignette and split-tone do half of the "film" feel |
| Soft shadows (PCF soft, radius 4) | big | already paid for by the shadow map | Always on. 1024 maps are enough at medium |
| Room probe | small to medium: warm bounce and local reflections | one cube render at load | Keep, it is free after load |
| Photo PBR with anti-tiling | big on floors and walls | a few shader ops | Always. Use the real `rough.jpg` as the roughness map, not a constant |
| Light shaft plus dust | big for atmosphere | one draw call | Use in rooms with a window or fire. Keep intensity low, 0.1 to 0.2 |
| Bloom | medium: blows out windows and flames | about +10% | Keep subtle (strength 0.15, threshold 1.0, so only real light blooms) |
| GTAO | medium: contact shadows under furniture and in corners | the most expensive, about +30% | High tier and up only. Below that, lean on the `aoMap` from the texture sets |
| Tilt shift | small | about +10% | Off by default, a hero-shot option |
| Painterly paint pass | the whole look | about +25% at medium | The painterly rooms' look. Four sectors at radius 3 is plenty |

Left out on purpose: real depth of field (needs a depth pass and costs more than it gives in a room you walk around), screen-space reflections (artefacts and cost, the probe is enough), volumetric ray marching (the shaft looks close for a fraction of the price), and many RectAreaLights (the demo uses one for window fill, each costs real shading time).

## Still to try

Baked lightmaps and baked AO for the static rooms would give the best quality for nothing at runtime: bake in Blender, ship as `lightMap` on uv1. KTX2 textures cut GPU memory about four times and load faster: run `gltf-transform uastc` on the props and `toktx` on the texture sets, and load them with `KTX2Loader`. Both are asset-pipeline work rather than kit work, so they are noted here and not built. Instancing helps once rooms have rows of books or candles: build one `InstancedMesh` per prop type. `loadPBR` materials already work with instancing.

## Adopting it in a room

1. Build the scene as before, but drop your own tone mapping, shadow type and environment setup.
2. Call `createKit`, build lights and props, then `kit.bakeProbe(roomCentre)`.
3. In the loop, run the `kit.flicker` updates and then `kit.render()`.
4. Put painterly rooms on `preset: 'painterly'`. Dim the light at night with `kit.envScale = 0.2` and `kit.rebuild()`.
5. Keep lights few: the sun or moon plus up to about six point lights, only one of them casting shadows.
