# Potion Lab

*A warm, bubbly, round workshop of steam, glass and gentle chaos, where you brew and Elenwë has her own mishaps.*

## Purpose

The brewing room for the castle. You make potions and cosmetic or mood brews here, and your recipe book fills as you discover recipes. It sits in the stone base of the West (Glass) Tower, below the Greenhouse.

## Size and shape (metres, ceiling, shape, source of size: bible or blueprint)

- Round room, 8 m across.
- Thick stone walls with slit windows.
- Domed brick ceiling, 5.5 m high (blueprint, "dome"), stained with centuries of coloured smoke.
- Source of size: bible (round, 8 m) and blueprint, which agree.

## Mood

- Warm, bubbly and colourful.
- Steam, glass and a little gentle chaos.
- Mishaps are harmless and funny.

## Lighting by time of day (dawn, day, dusk, night, plus any storm or weather variant in the bible)

- Dawn: slits of pale light.
- Day: midday light slices through the coloured steam.
- Dusk (golden hour): rainbow refractions in the glassware.
- Night: a cauldron glow.
- Moonlight: faint light through the slits.
- Candlelight only: mysterious.
- Firelight: the furnace under the cauldrons.
- Storm: dim, with the cauldrons glowing brighter.

## Props and moving parts (bulleted list; mark each moving part with "(moves)" and say what it does)

- "Old Bubbles", the copper cauldron.
- Iron cauldron on the furnace.
- Small silver cauldron, the "silver pot".
- Silver pot (moves): a chain hoist lifts it off the furnace to cool (blueprint).
- Ladder (moves): it runs on a curved rail along the drawer wall (blueprint).
- Glassware and alembics on brass stands. One cracked alembic still works.
- Wall of apothecary drawers with porcelain labels, in five different hands.
- Heavy oak workbench, with the carved warning "NO SINGING NEAR THE SILVER POT".
- Your recipe book, blank at first.
- A framed first recipe ever written in the room.
- A purple potion that never stops bubbling.
- Elenwë's safety goggles, which she never wears.

## Exits (a table: Exit | Leads to | Type (door, arch, magic door, secret passage, stair) | Notes)

| Exit | Leads to | Type | Notes |
| --- | --- | --- | --- |
| Corridor door | West wing corridor | Door | Opens to the west wing corridor, near the garden door. |
| Spiral stair | Greenhouse | Stair | Stair up to the glass top of the tower. |

## Secrets (put every secret inside a collapsed block so it is hidden by default, like this:)

<details><summary>Secrets (spoilers)</summary>

- Singing near the silver pot plays your melody back as coloured steam (discovery 9).
- Rare recipes can be found here as you discover them.

</details>

## Sounds (ambient loop, triggered sounds, music)

- Ambient loop: bubbling pots and a soft hiss of steam (kitchen and bubbling pot sounds from section 14).
- Rain: rain on the slit windows, and a drip into a bucket in one spot.
- Triggered: hiccup bubbles, a small bang for a mishap, and the furnace roar.
- Triggered: the silver pot plays back your song when you sing near it.
- Music: the time-of-day base layer, with long silences.

## Who might be there (residents, creatures, Elenwë, visitors, with when and where)

- Elenwë: brews with you, giggles at mishaps, and has her own mishaps.
- Pip the cat: not placed here specifically. Pip roams the castle.
- No other residents are placed in this room.

## Open conflicts (only if bible and blueprint or other sources disagree; otherwise write "None found.")

- Naming only: the bible calls the tower the "West Tower (Glass Tower)" (section 4). The blueprint and the academy map use "Glass Tower" for the same tower, and the academy map also uses "West Tower". The room is the same in all sources.
- The bible does not describe the silver pot hoist, which only the blueprint has. The hoist is used here as a moving part.

## Sources (list the bible section numbers and artifact or branch names you used)

- Bible: sections 5.14, 4 (West Tower), 8 (creatures and Pip), 9 (brewing, referenced), 10 (rain), 11 (discovery 9), 14 (audio).
- Blueprint: "Potion Lab" entry in artifact-bbbdb2f2-1795843146-16ed.html (Glass Tower, stone base).
- Academy map: artifact-4d235185-1795836098-05ea.html.
- Branch: claude/project-thread-easogn.

## Build status (audit 2026-11-28)

Brewing is not built: no heat, simmer, stir, mishap or finished states, and no garden-plant ingredients. The recipe book is five hardcoded entries in `web/towers/potion-lab.js`, not `data/recipes.json`. See [bible implementation audit](../bible-implementation-audit.md).
