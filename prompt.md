# Handoff prompt: Wrenhaven ("Chill Magic: The Arcane Library")

You are picking up an in-progress game design and pre-production project. Read this whole file before doing anything. Everything you need is in this repository (`Koede/chill_magic`); nothing important lives anywhere else.

## 1. Your role

Act as senior game designer, narrative writer and technical planner for a **solo beginner developer** building a cozy, first-person PC game in **Godot 4.7** (`godot/CircleRoom`; bible §20 row 44), with a stylised, medium-high-poly look (row 45). Keep their constraints in mind at all times: one person, learning as they go, limited budget, a 12 GB graphics card.

## 2. Source of truth, in order

1. **`docs/design_bible.md`**: the full design bible (20 sections). If anything conflicts, the bible wins.
2. **This file**: the creator's decisions and the current state of the work.
3. **`data/`, `books/`, `assets/`**: built content. These follow the bible.
4. `docs/archive/original_brief.md`: the *original* brief. **Archived and partly reversed.** It is not your task. Use it only for flavor, never for decisions.

## 3. The game in one paragraph

You live in **Wrenhaven Academy**, a small, half-forgotten school of magic on a fog-wrapped headland of the **Pacific Northwest coast**. It is cozy dark academia with Ghibli-like warmth and cottagecore: rain on the windows, candles with colored flames and scents, tea and cocoa, a pipe whose smoke curls into magical shapes, quilts and window seats, readable books, small spells. **Elenwë**, a 243-year-old adult elf maid, fetches things for you, chats, teases, naps beside you, smokes with you (and coughs every time), reads your tarot, and slowly falls into a **gentle, non-explicit romance** with you. There is no combat, no fail state, no quest log and no ending. You stumble into discoveries instead of accepting quests.

## 4. The creator's decisions (all confirmed by the creator)

### Format and tech
- Deliverable type: a **3D game**; first person; **photoreal**; **PC** only.
- Engine: **Godot 4.7** (bible §20 row 44, the creator's choice after the Unity install failed). The brief's first recommendation was Unreal Engine 5 with Blueprints; it is history now.
- Creator: **solo, beginner**. GPU: **12 GB VRAM** (mid-high).
- **No AI and no microphone.** Elenwë's conversation uses a **typed text box** matched to **pre-written lines pieced together** from fragments (an intent and entity matcher with tagged line selection; see bible §15 and §19). *Do not reintroduce LLMs or speech input.*
- Elenwë **speaks in text bubbles plus small non-verbal vocal sounds** (giggles, hums, yawns). No full voice acting.
- **UI is nearly invisible and diegetic.** **Photo mode: added 2026-11-29 at the creator's request (it had been "no photo mode").** The web game shell (`web/game/`) now has settings, a pause menu, gamepad, touch controls, save/load, a loading screen and photo mode. **The game is endless.**
- Accessibility: **ambience-only mode** (no tasks).

### Structure
- **Discoveries, not quests**: you stumble into them, as with an open-world game's unmarked events. No quest log or markers.
- **Lore is light background texture.** No overarching mystery. The creator said lore "doesn't matter that much."
- Light activities that matter: finding lost books and secrets, brewing potions from garden plants, learning spells, **restoring dusty rooms**.

### Elenwë
- Adult elf (243), arrived 120 years ago, has a younger sister, **Ithil**.
- Look (creator's exact spec): **long straight blonde hair, subtle braids on both sides, bangs; kind blue eyes; 6 ft tall; pale skin; elf ears; soft pink lips; cute.**
- **Maid outfit** (forest green wool and white apron: Claude's pick, **not yet confirmed**; it is open question 2 in section 8, so keep using it until the creator answers).
- Personality: **soft-spoken and nurturing; playful and teasing; mischievous with little spells.**
- Agreeableness: **balanced (3 of 5)**. She mostly helps, sometimes teases, negotiates or playfully refuses, and is never cold.
- Speech: **softly old-fashioned.** Pet names **grow with the romance** (formal → "dear" → "meleth").
- Memory: **deep** (preferences, past talk, promises, milestones, gifts).
- Moods: **dynamic** (weather, time, how you treat her). **Gifts go both ways.**
- Summoning: **say her name, a magic sigil or charm, and she checks in on her own.** Autonomy: **occasional chance encounters.**
- Together activities (creator's list): sit together, share a blanket, nap together (in any room, under the covers), chat, read aloud, chess and cards, walks; **practicing spells, reading incantations, tarot, playful spell mischief, flirty touches, quiet face-to-face moments in bed holding eye contact, smoking together: when the player passes the pipe she draws too hard, coughs, laughs it off and passes it back.**
- **Hard boundary:** affectionate and flirty, **never sexual or explicit**. She deflects explicit pushes in character.

### Interactions and systems
- Object interaction: **step by step** (strike match → light wick → watch it catch), never tedious.
- Drinks: **many** (coffee, tea, cocoa, potions). Food: **full meals, snacks, baking, eating together.**
- Pipe smoke: **magical shapes and colors**, from **several magical herbal blends**. Candles: **scents and colored flames.**
- Day/night, weather and **seasons** all run; **the player can pause or set the time**. Sleep: **time skips, a cozy fade, sometimes waking to small changes, gifts or notes.**
- **Rain must always be possible:** it pours off the windows, lowers the indoor light, patters on the sills locally, and drums globally on the roof in top-floor rooms (full spec in bible §10).
- No inventory: **hold only what's in your hands.** Objects persist, but **Elenwë tidies over time.**
- Player: **blank slate**, **chooses pronouns at the start**, sees **their full body looking down**.
- Opening: **you wake in your bed, and Elenwë brings tea.**
- Readable books: **many, with real written pages.** Journal: **auto-fills with discoveries.**

### The castle
- **About 20 rooms total, including secret and pocket rooms** (reduced from 35 by the creator). Merges: two combined classrooms, a dining alcove inside the dining hall, the restricted section inside the library.
- **No sports arena, no sport.** **No moving staircases, no rearranging rooms.**
- Yes: a subtly sentient castle, lanterns that light as you walk, self-playing instruments, sky and weather ceilings, magic doors (castle shortcuts plus **pocket rooms**), **sleepy portraits that rarely speak**.
- Detail: **main rooms obsessive (5 of 5), secondary rooms 4 of 5**; **craftsman-level materials** (joinery, finish, maker, age); clutter of half-finished letters, candle stubs, quills and ink stains, and Elenwë's forgotten things; all **8 lighting states** per room; **about 9 object histories per room**; surfaces **gently worn and well kept**; window views change with time, weather and season. **No per-room smells, sounds or temperature write-ups.**
- Personalization: **only the bedroom and study.** Seasonal decor: **the castle decorates itself.**
- Corridors: **pleasant but quick to pass through.** Fireplaces: **main cozy rooms only.**
- Residents: an old headmaster (Aldous Fenwright), a cook (Mother Hesketh), a gardener (Tobiah Reed), a gentle ghost (Wynn). Creatures: familiars (Pip the cat, Bartleby the owl) and spirits and sprites.
- Audio: lo-fi, soft orchestral and in-world music (gramophone, music box).

## 5. What's done

| Done | Where |
| --- | --- |
| Full design bible, 20 sections, with castle map | `docs/design_bible.md`, `docs/images/castle_map.png` |
| Elenwë line library: **693** lines across 73 intents (target 800 for the MVP) | `data/lines.csv` (built from `scripts/lines_p*.py`) |
| Intents (73) and synonyms (81 entities) | `data/intents.csv`, `data/synonyms.csv` |
| 78-card tarot with Elenwë's reading lines | `data/tarot.csv` |
| 40-book catalogue; 5 MVP books in full | `data/books.csv`, `books/` |
| Original UI art, 17 runes, wren sigil, tarot frame and suit icons | `assets/` |
| Free and cheap asset sourcing guide (Megascans became free again in Nov 2026) | `assets/SOURCING.md` |
| Generators for everything | `scripts/` (see README for commands) |
| Browser prototype of the bedroom (walkable 3D, rain on the bay window, fire, candles, generated sound, Elenwë beside you in bed) | `web/bedroom/index.html` (see `web/bedroom/README.md`) |
| The game in Godot 4.7: every room, its checks and the improvement-cycle fixes | `godot/CircleRoom` (checks: `tools/run_godot_checks.sh`) |
| The night of 28 to 29 Dec 2026: one clock and sky, night light, fourteen rooms furnished, secret doors disguised, Wynn's Archive, seasons, loading pictures, far fewer draws | bible §20 rows 91 to 102; pull requests 363 onwards |

### A note on the engine

The first prototype was a three.js web page (November 2026), because Unreal was not installed. The creator then chose Godot 4.7 for the game (bible §20 row 44, 30 November 2026). The build is `godot/CircleRoom`: the circle room, the Lantern Bath, the towers, library, halls, kitchen, the seven little rooms and the thirteen labyrinth courts, mostly translated from the web rooms by the exporters in `scripts/godot/`. `web/` is the reference the port follows; new work goes into Godot. The headless checks run with `GODOT=<path> tools/run_godot_checks.sh`.

## 6. What's next, in priority order

1. **Finish Elenwë's MVP lines (693 → 800+).** Focus: stage 1 and 2 variety for fetch, summon, greeting, sit, blanket, nap and pipe; MVP-room idle remarks (bedroom, study, library); more `sys_checkin` and `sys_note` lines. Add `L(...)` calls to `scripts/lines_p*.py`, then run `build_lines.py`.
2. **MVP intent coverage check:** make sure every MVP interaction in bible §18 has lines for every stage it unlocks at.
3. **"A Rainy Evening" MVP in Godot** (bible §18): the parts the port still lacks, chiefly the typed-text parser, Elenwë summon-and-fetch and the save game (see section 9's audit).
4. **Parser reference implementation:** a GDScript implementation for normalize → intent score → entity match → line select (bible §15 and §19), plus test inputs and expected matches.
5. **Resident line libraries** (300 to 500 each; can wait until M2).
6. **The remaining 35 books** (catalogue in `data/books.csv`; write the M2 ones first).
7. **M2 to M4 content** following the roadmap.

## 7. Rules for continuing

- **Don't change confirmed decisions** (section 4) without asking the creator. Add new choices you make to the bible's assumptions log (§20).
- **Voice for Elenwë:** short (under about 25 words), softly old-fashioned, warm first and teasing second, references the world and memory, bracketed vocal cues. See the writing guide in bible §19.
- **Content limits:** Elenwë is clearly adult; romance stays tender and non-explicit. Everything must be original: no copyrighted characters, songs or lyrics. Poems and books are written fresh.
- **Keep it beginner-feasible:** buy and adapt assets before modeling; small scope first.
- **Data conventions:** see the README ("Tag conventions in lines.csv"). Regenerate CSVs with the scripts; don't hand-edit the CSVs. The closed lists of memory facts, text slots and action verbs are in bible §15; add to them before a line uses anything new.
- **Commits:** small, descriptive. Keep `README.md` and this file current when the state changes.

## 8. Open questions for the creator

- Keep the name **Wrenhaven**, or choose another?
- Elenwë's uniform: **forest green**, or black, navy or burgundy?
- Is a roughly 3–4-year part-time scope acceptable, or should it shrink?
- Commission music and a voice actor, or use libraries?

## 9. Implementation audit (2026-11-28)

`docs/bible-implementation-audit.md` compares the bible with what is built. Biggest gaps: the typed-text parser, shared time/season/sleep, the 8 lighting states, potion brewing, resident characters in rooms, pronoun choice and ambience-only mode, and (now fixed) six student NPCs who had been written under 18. The 80 secrets, 40 quests, recipes, herbarium and star atlas are data only; `web/` does not read them yet. Elenwë vocal sounds and the 40-record gramophone library are not built.
