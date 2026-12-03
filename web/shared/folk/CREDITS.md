# Credits for Wynn and Mother Hesketh

Built from free VRoid Studio sample models published by pixiv, from the collection at
https://github.com/madjin/vrm-samples (folder `vroid/beta`). Both source models are marked CC0 (public domain)
in their file metadata.

| Files here | Character | Built from |
|---|---|---|
| `wynn-head.glb.js` | Wynn, the ghost (head) | Vita |
| `wynn-body.glb.js` | Wynn, the ghost (body and clothes) | HairSample Female |
| `hesketh-head.glb.js`, `hesketh-body.glb.js` | Mother Hesketh, the cook | Darkness Shibu |
| `maren-head.glb.js` | Maren Ashby, the bath-keeper (head) | Darkness Shibu (original crimson hair and eyes kept) |
| `maren-body.glb.js` | Maren Ashby (body) | HairSample Female |

What was changed, by `web/bedroom/tools/build-bedfolk.mjs` (same steps as the bedroom figures: split into head and body, plain lit
materials, reduced textures, about two dozen expressions kept, lips painted on):

- Wynn (Vita): the cheek circuit markings and the bodysuit painted on her skin are painted out, the horn-like ear pieces and the extra eye overlay are removed, and the slit-pupil blue and green eyes are replaced by round hazel ones. Her clothes are new meshes built as loose garments around her: a solid teal crop top with short sleeves and full track shorts, both fully covered, with translucent pearls studded on the top (a sports look). As a ghost she is drawn as one see-through shell (`Folk.ghostify`), so no inner layers show through. A cloud of drifting bubbles (`folk.js`) floats around her; she stays dressed in the blouse and shorts under it.
- Mother Hesketh (Darkness Shibu): the hair and brows are recoloured silver-grey and the eyes brown.

Maren Ashby: built by `web/bedroom/tools/build-bedfolk.mjs maren head|body`. The head is Darkness Shibu with her original colouring (the most mature face among the free samples); the body is HairSample Female's, like Elenwë's. In the bath her dress is hidden under the same opaque swimsuit Elenwë wears. Her height in the bath is 1.74 m.

## Your own body in the Lantern Bath

| File here | What it is | Built from | Licence of the source |
|---|---|---|---|
| `player-body.glb.js` | The player's own body in the Lantern Bath (chest, arms, hands, legs and feet; no head) | HairSample Male (`vroid/beta/HairSample_Male.vrm` in https://github.com/madjin/vrm-samples, SHA-256 `7aeca142dabbc26ba0f5b9c998c8f3cb6df341287d67788427ac837223785a3f`) | CC0, public domain: the file's own VRM metadata says `licenseName: CC0`, and the collection's README lists the HairSample models among pixiv's CC0 sample models |

Built by `web/bedroom/tools/build-bedfolk.mjs player body <HairSample_Male.vrm> <out dir>`: the face, hair, top, trousers and shoes are removed, leaving only the bare body skin and its skeleton; the toon material becomes a plain lit one and the body texture is reduced to 1024 px. `web/bathhouse/lb-body.js` poses it every frame (arms, hands, fingers, legs and feet) and folds the neck away, since the head is not in the file. A linen wrap at the waist is drawn in code. None of the files in `web/assets/bulk-characters/unverified/` are used.
