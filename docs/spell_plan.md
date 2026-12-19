# Spell plan (draft for Forest's approval)

No game code yet. This plan builds on the bible's "How magic works" (small, kind, no combat; costs only a little warmth) and on four spells the bible and `data/quests.json` already name: *Luma, hearthe*, *Aperi, quietly*, *Renovare (Restore)* and *Pluvia, come (Rain-call)*.

## Feel
- Cozy and optional. No mana bar, no cooldown, no failure state. A cast costs a moment: a soft chill or sleepiness line, Elenwë's breath-fog, nothing more.
- A **fizzle** is the only "miss" (coloured sparks or a glitter-puff, reuse the pipe smoke shapes). It happens when you cast badly or in the wrong place, and Elenwë and Juniper find it delightful.
- Casting is a short ritual, not a menu: open your hands, trace a sigil (a few arrow or mouse strokes), say the word. Keep it to about 3 seconds. A **"cast without ritual"** accessibility option takes one key press.

## Learning (never forced, never announced)
Spells are found, not unlocked. Each has one or two natural sources:
- **Books and rune tablets** read in place (Catacomb tablet, Rain Room lowest shelf, portrait spell book, the headmaster's spell book).
- **People**: Elenwë teaches charms in the Spell Practice Gallery when you linger; Wynn knows the old ones; Juniper is "hopeless with spells" and learns one alongside you.
- **Places**: a spell is half-known where it was first cast (the study desk drawer, the dome crank).
- Learning writes one line in the journal (`journal.gd` `magic` kind) in your voice. There is no spell list until you know one.

## Starter spells (8)
| Spell | Effect | Where it earns its keep |
| --- | --- | --- |
| *Luma, hearthe* | Light candles, lamps, hearths and the pipe bowl | Every room; Spell Gallery candles; pipe ritual |
| *Lift, small* | Levitate small props (cups, books, a teapot) a short way and set them down | Kitchen, library, bedroom; the self-filling teacup |
| *Aperi, quietly* | Opens hidden drawers, panels and secret doors you are facing | Study desk, secret bookcases, scroll rack rune |
| *Renovare* | Mends a cracked or dusty thing, restores a dim room a little | Dome crank, ruined rooms, quest rewards |
| *Pluvia, come* | Calls or stops rain in the weather system | Rain Room, greenhouse, bedroom window |
| *Bloom* | Wakes and blooms potted plants | Spell Gallery pots, greenhouse, herb pots |
| *Warm* | Warms a mug, towel or cold bath water | Kitchen, bathhouse, pipe |
| *Find, little one* | Rune glow points toward the nearest undiscovered thing, faint and brief | Anywhere; replaces any marker (bible: no markers) |

All eight are physical or atmospheric. None harms, controls minds or fights.

## UI
- **Hands up** (hold `Q`, or a gamepad shoulder): the view lifts slightly, a faint sigil glow appears, spells you know are named by a small row of runes (no stat text). Trace or tap, then release.
- **Journal**: one "Magic" page, entries only for spells known, with the word and a sentence. Casting uses the same `K` card, no new screens.
- Spell targets are what you look at: a soft highlight on things that react (reuse the interaction prompt), nothing is marked until you can cast.

## Effects and sound
- Sigil trail (additive line particles, colour per spell), a hand glow, and a short fizzle burst, all built from existing pipe smoke and candle shaders.
- Sound: one chime per spell from the existing soundscape set, plus a whispered syllable layer. Voice lines are optional text first.

## Save state
- `user://spells.json`: `{known: [ids], seen: {id: first_cast_day}, casts: {id: count}, options: {ritual: bool}}`, written like `journal.json`. Casting is per-room state that resets with the room, except permanent things (opened secrets, mended objects), which reuse `discoveries.json`.
- A spell data file `data/spells.json` (id, word, sigil path, sources, targets, effect hook, journal line) keeps content out of code.

## Build order
1. **Data and save**: `data/spells.json`, the `user://spells.json` save, a `Spell` autoload with `learn()`, `knows()`, `cast(id, target)` and a self-check. Hook *Luma, hearthe* only.
2. **Casting UI**: hands-up mode, sigil trace, fizzle, journal page, the "no ritual" option.
3. **Learning sources**: wire the four quest spells and Elenwë's Gallery lesson, journal lines.
4. **Effects 1**: *Aperi*, *Warm*, *Bloom* (all local object toggles on existing props).
5. **Effects 2**: *Lift*, *Renovare*, *Pluvia* (needs weather and mend states).
6. **Find** and polish (sound pass, Saturn playtest, parity with the web rooms).

## Open questions for you
1. Is the ritual (trace plus word) right, or would you rather just choose a spell and press cast?
2. Should Juniper and Wynn also cast with you (a duet effect), or only Elenwë teach and watch?
3. Fine to keep *Find, little one* as a faint hint, or too close to a marker?
