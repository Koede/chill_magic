# Credits for Wynn and Mother Hesketh

Built from free VRoid Studio sample models published by pixiv, from the collection at
https://github.com/madjin/vrm-samples (folder `vroid/beta`). Both source models are marked CC0 (public domain)
in their file metadata.

| Files here | Character | Built from |
|---|---|---|
| `wynn-head.glb.js` | Wynn, the ghost (head) | Vita |
| `wynn-body.glb.js` | Wynn, the ghost (body and dress) | HairSample Female |
| `hesketh-head.glb.js`, `hesketh-body.glb.js` | Mother Hesketh, the cook | Darkness Shibu |
| `maren-head.glb.js` | Maren Ashby, the bath-keeper (head) | Darkness Shibu (original crimson hair and eyes kept) |
| `maren-body.glb.js` | Maren Ashby (body) | HairSample Female |

What was changed, by `web/bedroom/tools/build-bedfolk.mjs` (same steps as the bedroom figures: split into head and body, plain lit
materials, reduced textures, about two dozen expressions kept, lips painted on):

- Wynn (Vita): the cheek circuit markings and the bodysuit painted on her skin are painted out, the horn-like ear pieces and the extra eye overlay are removed, and the slit-pupil blue and green eyes are replaced by round hazel ones. Her body is HairSample Female's own white dress, studded with glossy pearl bubbles (a pop-star stage look), with the bubbles pinned to the dress so they move with it and none on her legs. As a ghost she is drawn as one see-through shell (`Folk.ghostify`), so no inner layers show through. A cloud of drifting bubbles (`folk.js`) floats around her; she stays dressed in the blouse and shorts under it.
- Mother Hesketh (Darkness Shibu): the hair and brows are recoloured silver-grey and the eyes brown.

Maren Ashby: built by `web/bedroom/tools/build-bedfolk.mjs maren head|body`. The head is Darkness Shibu with her original colouring (the most mature face among the free samples); the body is HairSample Female's, like Elenwë's. In the bath her dress is hidden under the same opaque swimsuit Elenwë wears. Her height in the bath is 1.74 m.
