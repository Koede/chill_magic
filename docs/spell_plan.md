# Spell plan (draft for Forest's approval)

No game code yet. Builds on the bible's "How magic works" (small, kind, no harm to people) and the spells it and `data/quests.json` already name: *Luma, hearthe*, *Aperi, quietly*, *Renovare* and *Pluvia, come*. Forest's answers (voice, 19 Dec) are folded in below.

## Casting
- **Trace a symbol** with the mouse or a finger. Matching is forgiving: a rough, reasonably close shape counts. Each stroke leaves a glowing trail that fades (reuse the pipe smoke and candle glow shaders).
- **No mana, no cooldown.** The only limit is how fast you can trace. A bad trace fizzles into harmless coloured sparks, which Elenwë finds delightful.
- Recognition: normalise the stroke (resample, scale, rotate-tolerant) and compare to each known sigil's template, accepting anything under a loose distance threshold. Only sigils you know are matched, so stray scribbles never cast the wrong thing. Spell targets are what the cast crosses or ends on.
- Wands and hand-tracing stay cosmetic; the first-person hands follow the stroke.

## Learning
- **Book or teacher**: read in place (Catacomb tablet, Rain Room shelf, headmaster's spell book), or taught by Elenwë, Wynn or Juniper when you linger in the Spell Practice Gallery.
- **Rare spells in hidden places** (map-only): found, not taught, behind secrets (study drawer, scroll-rack rune, sealed rooms). These are the world rewards in quests.
- Nothing is announced and there is no spell list until you know one. Learning adds a journal line (`journal.gd` `magic` kind).

## Elements (the core system)
Four elements, each spell carrying one: **fire, water, wind, earth**. Effects are world state that other spells and objects react to:
| Meets | Result |
| --- | --- |
| water on fire | puts it out, steam |
| wind on fire | spreads or fans it (relights embers, carries it to dry things) |
| fire on wet/cold | dries, warms, melts frost |
| water on earth/plants | grows and blooms |
| earth | lifts, holds, shapes (levitate props, mend, raise a step) |
| wind + water | rain and mist; wind scatters light objects |
Implementation: each prop or zone has tags (`flammable`, `wet`, `lit`, `light`, `plant`, `locked`), and each spell is "element + verb". One small rule table decides the outcome, so new spells and rooms need data, not code. Nothing here harms people or companions.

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
More come from quests; a few stay rare world finds.

## UI
- A **cast mode** (hold a button, or tap a small hand icon on touch) dims the view slightly and takes the trace. Release to cast. No menus.
- Journal gains one "Magic" page: word, a sketch of the sigil, a sentence. Shown only for spells known.

## Save state
- `user://spells.json`: `{known: [ids], seen: {id: first_cast_day}}`, saved like `journal.json`.
- Permanent results (opened secrets, mended things) reuse `discoveries.json`. Fire, wet and lit states are per-room and reset with the room.
- `data/spells.json`: id, word, element, sigil path, sources, effect hook, journal line. `data/elements.json`: tags and the interaction table.

## Build order
1. Data files, save, a `Spell` autoload (`learn`, `knows`, `cast`) and a self-check.
2. Trace input, forgiving recognizer, fading trail, fizzle. *Luma, hearthe* only.
3. Learning sources (books, Elenwë's lesson, hidden finds), journal page.
4. Element tags and the rule table; fire and water first (douse, relight).
5. Wind and earth spells (*Aperi*, *Gust*, *Lift*, *Renovare*, *Bloom*).
6. Flashier effects, sound pass, Saturn playtest, web parity.

## Still open
- Should Juniper and Wynn cast alongside you (a duet effect), or only teach and watch?
