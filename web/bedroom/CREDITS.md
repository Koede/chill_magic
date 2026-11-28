# Credits for the figures in the bed

The two figures are built from free VRoid Studio sample models published by pixiv. The original files were taken from
the collection at https://github.com/madjin/vrm-samples (folder `vroid/beta`, and `AvatarSample_A.vrm`).

| File here | Built from | Licence of the source |
|---|---|---|
| `elenwe-head.glb.js` | Sendagaya Shino (face and hair) | CC0, public domain |
| `elenwe-body.glb.js` | HairSample Female (body and white dress) | CC0, public domain |
| `juniper-head.glb.js`, `juniper-body.glb.js` | AvatarSample A | VRoid sample model conditions of use (not public domain) |

What was changed, by `tools/build-bedfolk.mjs`:

- Each model was split into a head file (face and hair) and a body file (body and clothes). Shoes and neck accessories were removed.
- Elenwe's hair was recoloured blonde, her eyes blue and her brows dark blonde. Her hair clips were removed.
- The toon materials were replaced with plain lit ones, textures were reduced in size, and about two dozen facial expressions were kept (eyes, brows and the mouth shapes for speaking, a kiss, a pout and surprise).
- Lips were painted onto each face texture (upper lip, lower lip, a soft highlight); the original faces have only a mouth line.
- Elenwe's elf ears and side braids are not part of any model. They are made in `index.html`.

## Before this is sold or published widely

The CC0 models carry no conditions. AvatarSample A is different: pixiv keeps its copyright and allows use, changes and
redistribution under its conditions of use. Its file metadata allows commercial use. The full conditions are at
https://vroid.pixiv.help/hc/en-us/articles/4402394424089 and should be read before a commercial release. Those terms have
not been checked line by line for this prototype. If they turn out not to fit, Juniper can be rebuilt from one of
the CC0 models with one command.
