# Chill Magic: The Arcane Library

A cozy, first-person, photoreal game about living in **Wrenhaven Academy**, a small, half-forgotten school of magic on the rainy Pacific Northwest coast. You light candles, brew tea, read real books, smoke a pipe that breathes colored shapes, discover the castle's secrets, and slowly fall into a gentle, non-explicit romance with **Elenwë**, the castle's elf maid.

No combat, no fail states, no quest log. Just rain, warmth, discovery and company.

![Wrenhaven by level](docs/images/castle_map.png)

## Start here

| Document | What it is |
| --- | --- |
| [prompt.md](prompt.md) | **Handoff prompt** for the next agent or collaborator: every confirmed decision, current state and next steps |
| [docs/design_bible.md](docs/design_bible.md) | The full design bible: world, all 20 rooms, Elenwë, systems, rain, discoveries, art, audio, tech, state machines, assets, roadmap and the dialogue spec. **The source of truth.** |
| [web/](web/README.md) | **Playable now:** the bedroom, Wren Tower, the attic loft, the library and its balcony, in a browser, all connected. Start at `web/bedroom/index.html` |
| [assets/SOURCING.md](assets/SOURCING.md) | Where to get every 3D, texture and audio asset free or cheap, with links and licenses |
| [docs/archive/original_brief.md](docs/archive/original_brief.md) | The original brief, **archived**: history only, partly reversed by the creator. Do not act on it. |

**Engine:** Unreal Engine 5 (Blueprints), PC. **First target:** the "Rainy Evening" MVP: bedroom, study, a library corner, Elenwë, and rain on the roof. See section 18 of the bible.

## What's in this repo

| Path | Contents |
| --- | --- |
| `data/lines.csv` | Elenwë's line library: 693 tagged lines and fragments across 73 intents, including the opening scene, check-ins, notes, idle remarks and the pipe-cough bit |
| `data/intents.csv` | 73 intents with weighted trigger words (what the player's typing means) |
| `data/synonyms.csv` | 81 entities (drinks, blends, rooms, people, gifts) with the words players might use |
| `data/tarot.csv` | The full 78-card Wrenhaven tarot, with images, meanings and Elenwë's reading lines |
| `data/books.csv` | Catalogue of all 40 readable books |
| `books/` | The 5 MVP books written in full, with pages split by `--- page N ---` |
| `assets/ui/` | Parchment text box, journal page, note paper, speech bubble (original, procedurally generated) |
| `assets/runes/` | 17 spell and restoration runes, plus the wren sigil (SVG and PNG) |
| `assets/tarot/` | Tarot card frame and 4 suit icons |
| `assets/audio/` | 63 sounds: rain layers, fire, weather, candles, paper, foley, tea, a music-box lullaby, creatures (Ogg Vorbis, loops are seamless) |
| `assets/textures/` | 22 material texture sets (colour, normal and roughness maps) |
| `assets/props/` | 29 script-made 3D props as `.glb` (candles, teaware, letter, journal, books, hair pin, pipe set, inkwell, kettle, cocoa, pillow, grinder, violets) |
| `assets/props/found/` | 12 openly licensed models from the Khronos glTF samples, adapted (lamps, lantern, vase, chess set, chairs, sofas, pouf) |
| `assets/props/polyhaven/` | 29 realistic Poly Haven models (CC0) for the hero rooms, the library and the bedroom: furniture, lighting and small clutter. List in its MANIFEST.md |
| `web/shared/ambience.js` | The shared sound and weather module every room uses (rain strength, room presets, fire, thunder, room tone) |
| `web/shared/pipe-ritual.js` | The interactive pipe ritual (pick a plant, grind, pack, strike, light, smoke): six plants with their own smoke shapes and effects. See `web/shared/PIPE-RITUAL.md` |
| `assets/fonts/` | Handwriting, book and title fonts (Open Font License) |
| `assets/CREDITS.md` | Where every asset came from and its licence |
| `web/bedroom/` | The bedroom as a walkable 3D web page (three.js, one file, no build step) |
| `scripts/` | Python that generates every CSV and asset: edit, then re-run |

## Importing the CSVs into Unreal

1. Create a **Structure** for each table whose fields match the CSV columns (for `lines.csv`: intent, entity, part, outcome, stage_min, stage_max, mood, weather, time, season, room, requires, sets, text, vocal_cue, anim, action, weight).
2. Drag the CSV into the Content Browser and choose **DataTable** with that structure.
3. The first column (`---`) is the row name. It's already a unique ID.
4. To update: edit the script, re-run it, then **Reimport** the DataTable.

## Tag conventions in lines.csv

- **`any`** matches anything. Lines with more specific tags win (bible, section 19).
- **`part`**: `full` lines stand alone. `opener` and `flourish` fragments are combined around replies for variety.
- **`requires`**: memory facts needed; `not:` means the fact must be absent (for example `not:pipe_tried`).
- **`sets`**: facts the line writes into memory.
- **`action`**: what the game does, as `verb:target` (for example `fetch:coffee`, `nap:together_bed`). `{entity}` and `{drink_pref}` are filled at runtime.
- **Slots in text**: `{entity}`, `{pet_name}`, `{player_name}`, `{drink_pref}`, `{blend}`, `{weather}`, `{milestone_season}`. The full list, every memory fact and every allowed action verb are in bible section 15; add to those lists before using anything new.
- **Bracketed cues** like `[giggle]` are stage directions: strip them from displayed text and play the matching `vocal_cue` sound. The one exception is **`[pause]`**: a silent beat of about half a second inside the text, not a sound.
- **`sys_` intents** are never matched from typing. The game triggers them (opening scene, check-ins, notes, wake-ups, idle remarks, moods, milestones, tidying, restorations).

## Regenerating

```bash
python3 scripts/gen_intents.py      # intents.csv, synonyms.csv
python3 scripts/build_lines.py      # lines.csv (from scripts/lines_p*.py)
python3 scripts/gen_tarot.py        # tarot.csv
python3 scripts/gen_books.py        # books.csv
python3 scripts/make_ui_textures.py # assets/ui (needs Pillow, NumPy)
python3 scripts/make_runes.py       # assets/runes, assets/tarot (needs rsvg-convert)
python3 scripts/make_sounds.py      # assets/audio (needs NumPy, SciPy, ffmpeg; about 4 minutes)
python3 scripts/make_textures.py    # assets/textures (needs NumPy, Pillow)
python3 scripts/make_props.py       # assets/props (needs NumPy, Pillow; uses assets/fonts)
```

Setup: `pip install -r requirements.txt` for the texture script, and install `rsvg-convert` (`librsvg2-bin` on Debian/Ubuntu, `librsvg` on Homebrew) for the rune script. The CSV scripts need only standard Python 3. The UI textures may differ by a few bytes between Pillow versions; that is expected.

To add dialogue, add `L(...)` calls to a `scripts/lines_p*.py` file and run `build_lines.py`. Section 19 of the bible has coverage targets (about 5,000 lines at full release).
