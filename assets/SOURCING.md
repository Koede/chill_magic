# Wrenhaven asset sourcing guide

How to get every asset in the design bible's asset list (section 17) for free or cheap. Researched November 2026. Licenses change, so check each listing before you download.

## The big news: Megascans is free again

As of November 2026, Epic has made the **entire Quixel Megascans library free on Fab** (about 23,000 scanned assets), with every listing free by 12 November 2026. They come under the Fab Standard License, which allows commercial use. This covers most of Wrenhaven's stone, wood, plants, trees and small props.

- Browse: https://www.fab.com (filter: Megascans, Free)
- Claim everything you might want now, while you're thinking of it. Free things have changed back and forth before.

## Core free sources

| Source | What it has | License | Link |
| --- | --- | --- | --- |
| Fab: Megascans | Scanned stone, wood, plants, trees, props, decals | Fab Standard License (commercial OK) | https://www.fab.com |
| Fab: Limited-Time Free | A rotating set of paid packs, free for two weeks, every two weeks | Fab license; keep forever once claimed | https://www.fab.com (scroll to "Limited-Time Free") |
| MetaHuman (inside Unreal Engine) | Photoreal humans for Elenwë, residents, player body | Free under the standard Unreal license, under $1M revenue | https://www.metahuman.com |
| Poly Haven | Hyperreal models, 8K+ textures, 16K+ HDRIs | CC0 (public domain, no credit needed) | https://polyhaven.com |
| ambientCG | 2,000+ PBR materials, HDRIs | CC0 | https://ambientcg.com |
| Sonniss GDC Game Audio Bundles | Many GB of pro sound effects each year (2015 to 2026) | Royalty-free, commercial OK, no credit needed | https://sonniss.com (look for the GDC Game Audio Bundle page) |
| Freesound | Huge sound library, including great rain recordings | Per sound: CC0, or CC-BY (credit required) | https://freesound.org |

## Asset-by-asset plan

### Architecture (MVP: bedroom, study, library corner)

| Need | Where | Notes |
| --- | --- | --- |
| Basalt and stone walls, arches, floors | Megascans (rock walls, cobble, slate) | Look for "basalt", "castle wall", "medieval" sets |
| Fir and oak plank floors, beams | Megascans wood; Poly Haven wood textures | Use Poly Haven 8K wood for close-up floors |
| Slate roof | Megascans roof tiles | Underside of the roof for the bedroom ceiling |
| Plaster and limewash walls | ambientCG plaster | Tint warm cream in the material |
| Gothic and round windows | Fab modular gothic or castle kits | Watch Limited-Time Free; cheap kits cost $15 to $60 |
| Fireplaces | Fab, and Poly Haven has some | Kitbash a basalt surround from Megascans rocks |

### Furniture and props

| Need | Where | Notes |
| --- | --- | --- |
| Desks, chairs, bookcases, wardrobes | Poly Haven (several antique pieces), Fab Victorian or study packs | Retexture with ambientCG woods to match the bible's species |
| Books (hundreds) | Fab book packs; Poly Haven book models | Make spine textures procedurally with varied colors and titles |
| Candles, holders, stubs | Make (simple cylinders) plus a Fab candle VFX pack | Melted-stub shapes are easy to sculpt in Blender |
| Teaware, kettles, grinder | Poly Haven, Megascans small props | |
| Pipes, tins, matches | Fab smoking or tavern prop packs, or model in Blender | Pipes are simple lathe shapes |
| Gramophone | Fab, Poly Haven occasionally | A common antique asset |
| Quilts, furs, pillows | Fab cloth packs plus Unreal cloth simulation | Or Marvelous Designer (paid) for real folds |
| Clutter (letters, quills, ink stains) | Make plus decals from Megascans | Ink stains = decals |

### Plants and outdoors

| Need | Where |
| --- | --- |
| Sitka spruce, cedar, hemlock, maple | Megascans trees (free UE tree packs), Fab |
| Ferns, moss, salal, ivy | Megascans plants (large selection) |
| 32 magical plants | Start from Megascans real plants; add emissive masks and simple sway or bob animation |
| Coastal cliffs, sea stacks, beach | Megascans coastal rocks; Unreal Water plugin for the sea |
| Fog and sky | Unreal's built-in volumetric clouds and fog; Poly Haven overcast HDRIs for reference lighting |

### Characters

| Need | Where | Notes |
| --- | --- | --- |
| Elenwë | MetaHuman Creator, inside Unreal 5.6+ | Sculpt to spec: tall, pale, blue eyes, blonde braids and bangs |
| Elf ears | Sculpt in Blender as an attachment; or Fab "elf ears" add-ons | Rig with 2 to 3 bones each for perk, droop and twitch |
| Maid outfit | Fab clothing packs (Victorian maid outfits exist), or Marvelous Designer | Recolor to forest green wool |
| Residents | MetaHuman | Wynn: same MetaHuman with a translucent, glowing material |
| Pip (cat), Bartleby (owl) | Fab animal packs | Rigged cats show up in Limited-Time Free sometimes |

### Visual effects

| Need | Where |
| --- | --- |
| Rain on glass | Fab rain-on-window materials (several free and cheap); many YouTube tutorials build it in under an hour |
| Rain, puddles, splashes | Unreal Niagara templates; Fab weather packs |
| Fire and candle flames | Fab fire VFX (often free); Unreal content examples |
| Pipe smoke shapes | Niagara with mesh-shaped emitters; start from a smoke template |

### Audio

| Need | Where | Notes |
| --- | --- | --- |
| Rain layers (window, sill, roof, ambient) | Sonniss GDC bundles (search for rain, weather, ambience folders); Freesound | Freesound "Rain on Windows, Interior" by InspectorJ is excellent but CC-BY (credit required) |
| Fire, kettle, pages, footsteps | Sonniss bundles; Freesound | Keep a credits file for anything CC-BY |
| Music | Commission a composer for the 3 signature themes; royalty-free lo-fi and orchestral libraries for the rest | Check each library's game-use terms |
| Gramophone records | Public-domain recordings (published before 1929 in the US) run through a vinyl-crackle filter | Verify each recording's status |
| Elenwë's vocal cues | Hire a voice actor for one session | Casting sites; budget for about 1 to 2 hours of studio time |

### Fonts (UI and handwriting)

| Use | Suggestion | Where |
| --- | --- | --- |
| Handwritten notes and journal | A neat cursive or handwriting font under the SIL Open Font License | https://fonts.google.com (filter: Handwriting) |
| Book pages and UI | An old-style serif (OFL) | Google Fonts serif section |

## Made here (in this repo's `assets/` folder)

| File | What it is |
| --- | --- |
| `ui/textbox_parchment_1600x220.png` | The text box parchment strip (torn edges, transparent) |
| `ui/journal_page_1024x1400.png` | A journal page background |
| `ui/elenwe_note_640x420.png` | Paper for Elenwë's handwritten notes |
| `ui/text_bubble_9slice_512x192_corner48.png` | Speech bubble, 9-slice ready (48 px corners) |
| `runes/rune_*.svg` and `.png` | 17 spell and restoration runes (gold line art, 512 px PNG) |
| `runes/wren_sigil.svg` and `.png` | The Wrenhaven wren emblem (magic-door knocker, charm, journal stamp) |
| `tarot/tarot_card_frame_600x1000.svg` and `.png` | Tarot card frame with art window and name plate |
| `tarot/suit_*.svg` and `.png` | Suit icons: teacup, candle, quill, sea glass |
| `audio/` | 50 sound effects: rain on the slate roof, the window and the ambient bed at three strengths (seamless loops), hearth fire, wind, thunder, match strike, wick catch, pages, footsteps on fir and rug, cloth, creaks, foghorn, clock, tea and kettle. See `audio/MANIFEST.md` |
| `textures/` | 13 material sets (colour, normal, roughness): fir floor, limewash plaster, wool rug, patchwork quilt, linen, wool knit, silver fur, madrone, cedar, walnut, slate, cast iron, copper. See `textures/MANIFEST.md` |
| `props/` | 21 small 3D props (`.glb`): melted candle stubs, tapers, a brass chamberstick, teacup and saucer, teapot, the half-finished letter, the ink-stained journal, the 5 MVP books, Elenwë's hair pin, matchbox, pipe, tobacco tin, inkwell and quill. See `props/MANIFEST.md` |
| `fonts/` | Caveat (handwriting), EB Garamond (books and UI) and IM FELL English (titles), all under the Open Font License |

All of these except the fonts are original and yours to use. The fonts are under the SIL Open Font License; see `CREDITS.md`. The runes and sigil work as emissive decals in Unreal: import the PNG, use it as an opacity mask with an emissive gold color, and animate the emissive strength for glowing runes.

## Credits file

Keep `assets/CREDITS.md` up to date from day one. Every CC-BY sound or asset needs its author, title and link. CC0 and Fab assets need no credit, but crediting Poly Haven and ambientCG is a nice touch.
