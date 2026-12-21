# Spell plan (draft for Forest's approval)

No game code yet. Builds on the bible's "How magic works" (small, kind). Forest has since added real-time combat in the forest, which changes the bible's "no combat" rule and needs a bible edit when this is built and the spells it and `data/quests.json` already name: *Luma, hearthe*, *Aperi, quietly*, *Renovare* and *Pluvia, come*. Forest's answers (voice, 19 Dec) are folded in below.

## Casting
- **Trace a symbol** with the mouse or a finger. Matching is forgiving: a rough, reasonably close shape counts. Each stroke leaves a glowing trail that fades (reuse the pipe smoke and candle glow shaders).
- **No mana, no cooldown** (also under pressure in combat). The only limit is how fast you can trace. A bad trace fizzles into harmless coloured sparks, which Elenwë finds delightful.
- Recognition: normalise the stroke (resample, scale, rotate-tolerant) and compare to each known sigil's template, accepting anything under a loose distance threshold. Only sigils you know are matched, so stray scribbles never cast the wrong thing. Spell targets are what the cast crosses or ends on.
- Wands and hand-tracing stay cosmetic; the first-person hands follow the stroke.

## Learning
- **Book or teacher**: read in place (Catacomb tablet, Rain Room shelf, headmaster's spell book), or taught by Elenwë, Wynn or Juniper when you linger in the Spell Practice Gallery.
- **Rare spells in hidden places** (map-only): found, not taught, behind secrets (study drawer, scroll-rack rune, sealed rooms). These are the world rewards in quests.
- Nothing is announced and there is no spell list until you know one. Learning adds a journal line (`journal.gd` `magic` kind).

## Elements
Six elements. **Everyday:** fire, water, wind, earth. **Rare:** moon and star, tied to secret finds and hidden places (moon: night, dreams, reflection, revealing; star: constellations, wishes, far light). Each spell carries one element and a verb.
- **Interactions are an optional stretch** (water douses fire, wind fans it, water wakes plants). Build only after the basics work: props and zones get tags (`flammable`, `wet`, `lit`, `plant`, `locked`) and one small rule table in `data/elements.json` decides outcomes. Until then each spell just does its own job.
- **Residents can be targets too**, tying into dialogue quests. Effects are playful and harmless: a giggle, a glow, a sparkle halo, a floating curl of hair, a warm tea. A resident reacts in character (Elenwë is delighted, Wynn dry, Juniper squeals). Overdo it on the same person and they get mildly annoyed (an eye-roll line, a "please, dear"), never hurt, and they forgive by the next day. A per-resident "patience" counter resets daily.
- Spells never harm residents or companions; only forest creatures fight.

## Starter spells (tied to rooms and quests)
| Spell | Element | Use |
| --- | --- | --- |
| *Luma, hearthe* | fire | light candles, lamps, hearths, the pipe bowl |
| *Pluvia, come* | water | call or stop rain; douse flames; water plants |
| *Aperi, quietly* | wind | open hidden drawers, secret doors, rune panels |
| *Lift, small* | earth | move small objects, reach high shelves |
| *Renovare* | earth | mend and restore (dome crank, dim rooms) |
| *Bloom* | water + earth | wake pots and gardens |
| *Gust* | wind | spread flame, clear smoke, scatter leaves, flash effects |
| *Ember burst* | fire | flashier set pieces: fireworks, lit paths |
| *Moonlight* (rare) | moon | reveals hidden runes, silvers a room at night |
| *Wish-star* (rare) | star | a falling-star flourish; opens star-locked things |
Moon and star spells are found only in hidden places. More come from quests.

## Forest combat (new)
- **Real-time**: wisps and pixies close in while you trace spells under pressure. Tracing stays forgiving, so a rough shape still casts.
- **Getting hit**: the screen corners curve in hyperbolically (a vignette) with magic-circle patterns flaring along the edges, not a ring around you. After enough hits you are knocked out and wake in the castle infirmary, with no penalty.
- **Defeat**: creatures dissolve into glowing motes you collect as ingredients (for brewing and quests).
- **Weaknesses**: creatures are weak to certain elements (table in the world plan, PR 305).
- **Leshen**: a rare boss; beating it rewards a short tree-to-tree teleport spell (*Rootstep*, earth).
- **Cozy mode**: players can skip combat if feasible: creatures keep their distance or stay as passive wisps, and mote ingredients are also sold or found elsewhere.
- Combat stays in the forest. The castle and its residents are never attacked.

## UI
- A **cast mode** (hold a button, or tap a small hand icon on touch) dims the view slightly and takes the trace. Release to cast. No menus.
- Journal gains one "Magic" page: word, a sketch of the sigil, a sentence. Shown only for spells known.

## Save state
- `user://spells.json`: `{known: [ids], seen: {id: first_cast_day}, annoy: {resident: count}}`, saved like `journal.json`.
- Permanent results (opened secrets, mended things) reuse `discoveries.json`. Fire, wet and lit states are per-room and reset with the room.
- `data/spells.json`: id, word, element, sigil path, sources, effect hook, journal line. `data/elements.json`: tags and the interaction table.

## Build order
1. Data files, save, a `Spell` autoload (`learn`, `knows`, `cast`) and a self-check.
2. Trace input, forgiving recognizer, fading trail, fizzle. *Luma, hearthe* only.
3. Learning sources (books, Elenwë's lesson, hidden finds), journal page.
4. Cast on residents (harmless reactions, annoyance counter), hooked into dialogue quests.
5. Wind and earth spells (*Aperi*, *Gust*, *Lift*, *Renovare*, *Bloom*).
6. Forest combat (creatures, hit vignette, infirmary wake, motes, leshen), then moon and star spells, flashier effects, sound pass, Saturn playtest, web parity.
7. Stretch: element interaction rules (tags and `elements.json`).

## Built so far
Trace casting (hold Q, or tap the hand on touch) with a forgiving recognizer and a fading glowing trail. Seven spells, each with a sigil, an effect, a journal line and a headless check:
| Spell | Sigil | Does | Learned |
| --- | --- | --- | --- |
| *Luma, hearthe* | flame | lights the lamp or candle you face | known from the first day |
| *Aperi, quietly* | arch | opens the nearest drawer, hatch, chest or rope (never a way out) | Lecture Hall blackboard |
| *Pluvia, come* | three waves | starts or stops the castle's rain | *Rain Poems of the North Coast*, Library |
| *Lift, small* | arrow up | raises a small thing, turns it, sets it down | Elenwë, taking a practice wand in the Spell Gallery |
| *Gust* | spiral | every flame bows and stands up again | treading the bellows, Weather Bellows |
| *Luna, still* (Moonlight) | crescent | the room goes silver for a while | the moon pool, by night only |
| *Stella, go* (Wish-star) | five-point star | a star crosses the ceiling | the star map, by night only |
Residents near you react: a glow and a line in their own name; delight for the first two casts at them in a day, mild annoyance from the third, forgiven next day. Sources are `data/spell_sources.json`, reactions `data/spell_reactions.json`.
Check: `godot --headless --path . res://scenes/wings/<room>.tscn -- --spelltest --room=<room>`. The teaching rooms (lecture-hall, library, spell-gallery, weather-bellows, moonwell-pavilion, observatory) prove their lesson; dining-hall covers Aperi; kitchen, dining-hall and library cover Lift and a resident reacting.
Not built: combat, element interactions, spells on residents beyond the reaction, an on-screen spell list (by design there is none).

## Still open
- Should Juniper and Wynn cast alongside you (a duet effect), or only teach and watch? (Until told, only Elenwë teaches; the others react.)
