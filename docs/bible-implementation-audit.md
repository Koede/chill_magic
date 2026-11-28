# Design bible implementation audit

Date: 2026-11-28. Method: 40 read-only Haiku auditors each checked one bible item against `docs/`, `data/`, `books/`, `assets/` and the code in `web/` (22 room checks, 19 system, resident and content-rule checks, plus one books check done by hand because its auditor returned no report: 41 rows in all). Each row is "what the bible promises" against "what is built". Nothing under `web/bathhouse/` was touched, since that folder is being overhauled.

Status words: **implemented**, **partial**, **missing**. Nothing came back fully implemented, which is expected: the repo is a prototype of the rooms plus a large body of data.

## What this audit did not find (the good news)

- No quest log, quest markers, inventory UI, photo mode, microphone access or LLM calls anywhere in `web/` (bible hard rules hold).
- No explicit terms found in `data/lines.csv`.
- All 20 bible rooms have a playable page in `web/`; every promised door in the main cluster exists.
- The 78-card tarot is fully present in `web/charms/tarot-data.js`.
- Data counts match the docs: 693 lines, 73 intents, 81 entities, 40-book catalogue, 80 secrets, 40 quests.

## High severity

| # | Item | Status | Gap | Evidence |
| --- | --- | --- | --- | --- |
| 1 | Content rule: "all characters adult" | partial | Six student NPCs in `data/npcs/` are written as 16 or 17 years old (Ashworth 16, Ross 16, Crane 17, Moreau 17, Park 17, Sandoval 17). Brandt is 19. The README calls them "young friends, never romance targets", but the creator's rule says every character is an adult. **Needs a creator decision**; no change made. | `data/npcs/*.json`, `data/npcs/README.md` |
| 2 | Pronoun choice at start; ambience-only mode | missing | Both are confirmed decisions in `prompt.md` §4. Neither has UI in `web/` (only a line in `data/lines.csv` and `scripts/lines_p5_unprompted.py` mention pronouns). | `prompt.md`, `web/` |
| 3 | Typed-text parser (bible §15, §19) | missing | No normalize, intent score, entity match or line select in `web/`. No parser tests. Data is consistent (81 entities, 73 intents). | `docs/design_bible.md:1826-1875`, `data/intents.csv`, `data/synonyms.csv` |
| 4 | Shared time, weather, seasons, set-time, sleep | partial | No shared clock or season state; weather and time only live in localStorage key `wrenhaven.world`. No pause or set-time UI. Sleep is a bedroom-only scene with no time skip and no waking surprises. | `web/shared/arrive.js`, `web/shared/polish.js:78`, `web/hub/settings.js` |
| 5 | 8 lighting states per room | missing | `data/lighting-presets.json` defines 9 presets (dawn, morning, golden_hour, dusk, night, drizzle, heavy_rain, storm, snow). Midday, moonlight, candle-only, firelight and stormlight have no keys, and no room page loads the file. Rooms hand-roll 2 to 4 states each. | `data/lighting-presets.json`, `docs/lighting-presets.md` |
| 6 | Potion Lab brewing | partial | No brewing state machine (heat, simmer, stir, mishap, finished), no garden-plant ingredients, no auto-written recipe book. Five hardcoded recipes; `data/recipes.json` is unused by it. | `web/towers/potion-lab.js` |
| 7 | Study personalization | partial | Bible promises moving, rotating and placing furniture, hanging paintings, shelving books, fabrics and saved layouts. Built: fixed toggles only. | `web/study/study.js` |
| 8 | Drinks and food | partial | `data/recipes.json` has 100 entries (tea 40, snack 40, soup 20): no coffee, cocoa, cider, meals, baking or potions. No code reads it. No eating-together logic. | `data/recipes.json`, `web/kitchen/kitchen.js` |
| 9 | Mother Hesketh | partial | Dialogue data is complete, but she is not in `web/kitchen`; the recipe-card "secret version" discovery and blotted-card quest have no hook. | `data/npcs/hesketh.json` |
| 10 | Tobiah Reed | partial | Dialogue data is complete, but no NPC, routine or thunderbloom and seed-drawer logic in `web/`. | `data/npcs/reed.json`, `data/quests.json:196-225` |

## Medium severity

| # | Item | Status | Gap |
| --- | --- | --- | --- |
| 11 | Elenwë as a character | partial | Ears, braids, memory (localStorage), "dear" and "meleth" and gifts exist. No green maid uniform or white apron (body is a white dress). Bangs and 6 ft unconfirmed. No typed-name or sigil summon. Romance runs on heart levels, not the named stages. |
| 12 | Elenwë line library | partial | 693 of 800 target (107 short). Stage 4 has only 31 lines (stage 1: 351, 2: 179, 3: 132). 42 rows use intent `any`, which is not in `intents.csv`. Average 9.7 words, none over 25. |
| 13 | Discoveries | partial | 80 secrets and 40 quests exist as data, but only 12 hand-coded `discover()` calls (2 courtyard files) are wired. No code reads `secrets.json` or `quests.json`. A journal exists per room. |
| 14 | Interactions and activities | partial | None of the 16 minigame ids appear in `web/`. No chess, card or walk activity. 242 interaction rows, 202 marked working. Read aloud, tarot and bottle menu entries exist. |
| 15 | Pipe ritual and candles | partial | Pipe has six per-plant blends; bible has eight (Fogbloom and Seafoam missing). No candle scents or per-candle flame colors in `web/`. |
| 16 | Audio | partial | No Elenwë non-verbal vocal audio files. Gramophone has a crackle loop but no 40-record library. Four generated themes, no Elenwë theme. |
| 17 | Rain system | partial | Shared `ambience.js` and bedroom verified. Attic uses its own rain shader and audio; study is not on the shared module. Per-room light dimming and sill patter not fully traced. |
| 18 | Creatures | partial | No code for rain wisps, hearth sprite, banana slugs, ravens or in-world moth sprites. `data/bestiary.json` lacks Pip, jays, moonkoi, deer, Gerald and Dorothea. |
| 19 | Aldous Fenwright | partial | Spectacles hunt built. No character model (note, text and portrait only). Few lines in `lines.csv`. |
| 20 | Wynn | partial | Archive presence and ghost look exist; archive dialogue is hardcoded instead of `wynn.json`. No foggy-night fountain drift. |
| 21 | Tarot readings | partial | `data/tarot-readings.json` (fortunes, hints, spreads) is read by no web file; suit icons unreferenced. |
| 22 | Readable books | partial | 40-book catalogue, 5 written (35 to write, planned M2). Library reader shows real text from an embedded bundle. |
| 23 | Library main hall | partial | Hearth sprite (face in the flames) not built. |
| 24 | Entrance Hall | partial | Bible has 7 lighting states, not 8. Only time-of-day, rain and sun reactions. 8 of 9 object histories (hammerbeam missing). |
| 25 | Lantern Nook | partial | Room built. The 12-clue mystery, sealed-packet finale and reply are absent (awaiting creator approval); nook exit says the bookcase is stuck. |
| 26 | Dining Hall | partial | No seasonal changes, no Elenwë presence; window view is the Tree Court. |
| 27 | Kitchen and Pantry | partial | Hesketh absent; Elenwë only an apron note; dusk and moonlight lighting not built; cellar, greenhouse and garden doors stuck. |
| 28 | Herbology Classroom | partial | Closed-and-dusty start and Restore/Renovare not built; no Elenwë presence. |
| 29 | Charms and Divination | partial | Moth sprites, Pip visits, seasonal candles and solstice not built. |
| 30 | Bedroom | partial | No wake-in-bed opening or tea delivery (starts at the stove); round tower room, no bay window. |
| 31 | Elenwë's Room | partial | Only Morning and Lamplight states; built 4.2 x 4.4 m vs bible 5 x 5 m. |
| 32 | Headmaster's Office | partial | No self-playing spinet, no Elenwë tea visits, no Fenwright conversation. |
| 33 | Observatory | partial | Living constellations, Elenwë, August meteor shower and winter fox not built. `star-atlas.json` (40) unused; 6 hardcoded. |
| 34 | Attic Loft | partial | No dawn, golden, moonlight or storm lighting; no Elenwë nap-in-nest. |
| 35 | Greenhouse | partial | Missing brass mister, biting snapdragon, Gerald three-day compliment seed and seed-drawer key. `herbarium.json` unused. |
| 36 | Dungeon Archive and Catacomb | partial | Catalogue-finishing map reveal, Wynn fountain drift and autumn pumpkin not built. |
| 37 | Rain Room | partial | Rain-call spell book and rain wisps absent; Study return door is a stub; 4 m vs 3.6 m size conflict open. |
| 38 | Baths and Lantern Bath | partial | Closed-and-dusty start, Restore chain and cedar screen not built. `baths.md` said "no open conflicts" though the room starts open. |
| 39 | Fountain and Tree Courts, grounds | partial | Both courts built. Moonlit east door is a comment only; garden, gazebo, pond and cliff path have no page. |
| 40 | Towers, corridors, hub | partial | All 20 bible rooms have a page; docs list 23 (Wren Tower landings and both courts are extra). Servants' stairs, crawlway, portrait passage and corridors have no pages. `web/towers/` duplicates three rooms. |

## Low severity

| # | Item | Status | Gap |
| --- | --- | --- | --- |
| 41 | Library balcony and restricted section; Wine Cellar | partial | Balcony is night-only (already noted in its doc); the key from the Nook is faked with `?key=1`. Cellar moth is a fixed flutter, not the gather, flee and hum behavior. |

## Patterns worth knowing

1. **Data is ahead of code.** `secrets.json`, `quests.json`, `recipes.json`, `herbarium.json`, `star-atlas.json`, `tarot-readings.json`, `lighting-presets.json`, `interactions.json`, `minigames.json`, `bestiary.json` and `data/npcs/` are built but largely unread by `web/`. Wiring a shared loader would close many rows at once.
2. **People are mostly absent.** Elenwë, Hesketh, Tobiah, Aldous, Pip and the sprites appear as notes, props or lines more than as present characters in rooms.
3. **Lighting is hand-rolled per room**, not driven by the shared presets, so the 8-state promise is unmet almost everywhere.

## Doc fixes made in this PR

Room docs and a few others got a short "Build status (audit 2026-11-28)" note so they no longer overstate what exists. No game code, data or confirmed decision was changed.
