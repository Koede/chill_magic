# Wren Tower Landings
*A round tower on its cliff over the sea, with four small landings climbing from the front door to your bedroom.*

## Purpose
- A warm climb from the front door to your room, one floor at a time.
- Each landing has small jobs: light the stove, water the herbs, hang up a coat.

## Size and shape (metres, ceiling, shape, source)
- Round rooms, 2.6 m radius inside. Ceiling 2.7 m. Floor to floor 2.8 m.
- The stair switches side on each floor. A ladder on the coat landing leads up to the trapdoor.
- Source: `web/tower/kit.js` and the landing pages.

## Mood
- Storybook cozy: warm lamps and a kettle low down, cold glass and wet air in the greenhouse, damp wool and mint at the top.

## Lighting by time of day
- **Dawn and day:** no separate setting. Golden hour is the closest match.
- **Dusk:** golden hour. Low warm sun.
- **Night:** lit windows bright, lanterns on. Moonbells open once it is dark.
- **Rain:** lamps at full strength, wet glass.
- **Storm:** gusts, lightning, rain flung against the glass.
- Keys 1 to 4 switch night, rain, golden hour and storm.

## Props and moving parts
### Round front door
- Oak door on strap hinges (moves).
- Bell pull that rings the landing above (moves).
- Lantern on its hook (moves in draughts). Boot scraper, doormat, weather glass, firewood.

### Kettle landing
- Pot-belly stove with its door (moves). Copper kettle that heats and ticks (moves).
- Pantry dresser of jars and tins, wall clock (moves), teapot and cups.
- Pip the cat, asleep by the stove (moves when stroked).

### Greenhouse
- Curved glass bay of herbs, a lemon tree, ivy and ferns.
- Vent that can be propped open (moves). Watering can (moves).
- Mint to pick (moves). Moonbells that open after dark (moves).

### Coat landing
- Coat pegs with a cloak, a hat and a scarf (move when taken or hung).
- Boot bench, umbrella stand, mirror.

### Exterior
- Stovepipe smoke (moves). Lighthouse beam (moves). A ship bobs far out (moves).
- Hawthorn and grass lean in the wind (move). Garden gate (moves when opened).

## Exits
| Exit | Leads to | Type | Notes |
| --- | --- | --- | --- |
| Round front door | Exterior | Door | Onto the step |
| Stair from the door | Kettle landing | Stair | Up |
| Stair from the kettle | Greenhouse | Stair | Up |
| Stair from the greenhouse | Coat landing | Stair | Up |
| Coat landing ladder | Your bedroom | Ladder | Trapdoor |

## Secrets
<details><summary>Secrets (spoilers)</summary>

- The staff by the door brightens near water and hums in a storm.
- The fourth hook on the key board is empty. The note says that key is in your pocket.
- The letter on the shelf is for Odo, waiting for the post.
- The greenhouse notes say the lemon tree has three and a half lemons. Water it unasked and you get tea.
- A lit window in the headland cottage belongs to Old Marrow, mending nets at golden hour.

</details>

## Sounds
- Rain on the windows and greenhouse glass, steady and storm loops.
- Kettle fire and whistle, cat purr, clock tick, cup clinks.
- A brass bell with a stairwell echo.

## Who might be there
- Elenwë, through her notes on every landing. She is not seen in person.
- Pip the cat. Odo and Old Marrow, who appear only in this page.

## Open conflicts
- **Greenhouse:** the bible (5.15) and the blueprint put it atop the Glass Tower, 10 m across. This page puts it on the second floor, 5.2 m across. Chose this page.
- **Greenhouse residents:** the bible has Tobiah Reed and Gerald. Neither is here. Chose none.
- **Bedroom:** the bible puts it under the main roof. The academy map and this page put it at the tower top. Chose the tower.

## Sources
- Branch `claude/project-thread-a02a0o`, `web/tower/`. Design bible 5.15. Academy map.

## Build status (audit 2026-11-28)

Citation check: this doc cites 'Design bible 5.15', but bible 5.15 is the Greenhouse, not the Wren Tower. See [bible implementation audit](../bible-implementation-audit.md).
