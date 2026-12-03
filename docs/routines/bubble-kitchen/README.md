# The bubble kitchen

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

## How it starts (place, key, menu choice)

There is no start key or menu choice. The kitchen is part of the Circle (tower) room and is built when the room loads. Walk (WASD or arrows, Shift to hurry) through the wide stone arch and up the curved stair. `-- --nobubble` gives the old one-floor room.

| Thing up there | Input | Prompt |
|---|---|---|
| Floor cushions at the tea table | E | "sit down on the cushion" |
| Window seat in the Sea Bay | E | "sit in the window seat" |
| Tavern nook bench | E | "sit at the nook table" |
| Tea table | E | "call up the tea table" / "send the tea table down" |
| Pot on the table | E | brewing steps, from "make a fresh pot of tea" |
| Stove | E | "strike a match", then "light the stove" |
| Wash stand | E | "rinse your hands in the basin" / "dry your hands on the towel" |
| Juniper or Elenwë | E / F / G | talk / ask over or send back / hug |

## Preconditions

- Tea cushions: the table must be fully up (it starts up), you must not already be sitting or on the gallery, and nobody may be within 0.4 m of the cushion.
- Window seat: as above, without the table condition.
- Nook bench: only "not sitting, not on the gallery". It does not check whether someone is standing there.
- Brewing: table fully up, you not on the gallery, no bottle on the table (spin the bottle).
- The window seat, nook and cushion prompts have moved with their furniture. A cushion prompt hides while you look squarely at the table and the table prompt scores higher in view, so you get the table.

## Steps

### The layout (built at load)
- A round room of 2.5 m radius opens off the tower through an arch from bearing 165 to 235 (crown 2.28 m) with a low vault behind it. Its floor is 0.53 m up.
- The Sea Bay, stove with kettle, tavern nook, wash stand, tea table with its cushions and Juniper are the exported model's own pieces, moved upstairs. Their lamps, sounds, particles and prompts move with them. The lanterns of the "lamps" switch are not in the moved list.
- Added: two recessed bookshelves, a cubby dresser and a hanging shelf filled with instanced books and jars, a copy of the lantern over the table, six candle brackets with warm lamps, stone round the arch, and ledges with rails and a few books beside the stair.
- Downstairs, where the bay was, a small raised fireplace (always burning, with a flame, a warm lamp and its own crackle) sits under a new small arched window. The window shows the outside sky and weather, lets a second sun onto the main floor and patters with rain. It has no prompt.

### Going up
1. You walk at 1.55 m/s (Shift 2.6). The stair has four risers of 0.133 m and treads of 0.28 m, and spans 26 degrees either side of the middle as seen from the kitchen's centre.
2. The view eases to each step's height with the usual slight head bob. There is no scripted camera, line or special stair sound. Footsteps are the fir-board ones.
3. You can only come and go by the stair. Its sides and the ledges push you back, and you slide round the kitchen wall, the tea table (0.36 m circle) and Juniper's cushion spot (0.2 m circle).

### Being up there
4. Sound: rain on the kitchen's own low roof follows the weather (drizzle, steady, storm). A rafter creaks first after 25 s, then every 40 to 110 s. The stove, kettle and tea sounds come from their new places.
5. Light: the stove casts its shadow only while it burns. The window's sun and fill follow the bay's daylight colour and strength.

### Sitting (cushions, window seat, nook)
6. E: a blanket rustle, your position jumps to the seat, and the camera eases there. For 1.4 s it turns toward what the seat faces (the table, or the bay view). Moving the mouse by more than a tiny amount ends that turn early. You can then look freely.
7. Eye heights above the kitchen floor: first cushion 0.66 m, other tea cushions about 0.66 m, window seat about 1.12 m, nook 1.08 m. Your own body is not drawn by this code.
8. Seated, E shows "get up" when nothing else is offered. Looking at the table can offer the brew step instead.

### Brewing (from a cushion or standing)
9. E steps through: fresh pot (cup clink), hot water (pour), leaves (cloth sound), steeping (14 s, nothing to do), pour (pour sound, tea appears), sip (clink, level drops), then it starts again.
10. If Juniper is at home she says a line on the fresh pot, the leaves and the sip. The hot water step may also draw her "touched the kettle" remark.

### Stove and wash stand
11. Stove: one E strikes a match, the next lights the stove (ignition whoosh). One of them may remark on it (Juniper 70%).
12. Wash: first E rinses (pour sound), second dries (cloth sound, the towel wobbles and darkens). Your view turns to the towel for a moment.

### Juniper (and Elenwë) up there
13. Juniper's home is kneeling at the tea table, so she starts upstairs. Elenwë's home is at the desk downstairs.
14. After 45 to 105 s at home, then every 90 to 180 s, a companion takes a stroll. With the kitchen present, the target is a random kitchen spot (bearing 60 to 340, 1.3 to 1.8 m from the middle) 80% of the time for Juniper and 35% for Elenwë. Otherwise it is a spot near the middle of the tower room.
15. She stands up (0.8 s), walks the stair and round the furniture at 0.85 m/s with the simple walk, then stands looking at you for 6 s and walks home. If she arrives within 2.2 m of you (measured across the floor), she runs the arrival hug with one line and then lingers 20 s.
16. F on her (within 1.6 m across the floor) asks her over from either floor; the route uses the stair. See [call-over-and-follow.md](../call-over-and-follow/README.md).
17. Calling the table up draws a "tea" remark (Juniper 70%). Spin the bottle is played at this table, turned 35 degrees with it. See [spin-the-bottle.md](../spin-the-bottle/README.md) and [tea-leaves.md](../tea-leaves/README.md).

## What the player can choose

- Whether to go up, and by which side of the stair.
- Which seat to take; when to get up.
- Table up or down, brewing, lighting the stove, washing.
- Asking either companion over, sending her back, talking, hugging.

## How it ends or is left (including Esc / interrupting)

- Walk back down the stair. Nothing needs closing.
- Seated: any movement key, or E on "get up", stands you up with a rustle on clear kitchen floor (the nook puts you at a set spot in front of the bench). A seat also drops you if its condition stops holding, for example the table is no longer fully up.
- Esc is not handled by the seat code. With no moment or menu running it opens the settings menu (settings_menu.gd), and by code reading you stay seated.
- During a companion moment, Esc follows the usual rules (hold to leave a long moment, in together.gd `_watch_leave`).
- Saving: [keep.gd](../../../godot/CircleRoom/scripts/keep.gd) stores your position (for a seat with a set exit, that exit; otherwise the seat's spot), view, table, stove and candles. On return you are placed by `collide` at the right floor height. Companions' positions are not stored there.

## Variations (who, first time vs later, time of day, hearts level, random branches)

- Who: Juniper lives and strolls up there far more than Elenwë.
- Weather and hour change the roof rain, both window rains and the daylight.
- Random: stroll timing and target, which companion remarks, which line, rafter creak timing and pitch.
- Table down: tea cushion prompts and brewing go away. Juniper's figure and cushion belong to the table's moving parts and shift a little with it.
- No first-visit event, time-of-day branch or hearts condition for the kitchen itself was found.

## Implementation (files and functions)

- [bubble_kitchen.gd](../../../godot/CircleRoom/scripts/bubble_kitchen.gd): `on`, `setup`, `_move`, `_visit`, `_split`, `_move_lights`, `_prompts`, `_follow_seat`, `_nook_seat`, `_solids`, `_close_tower`, `_threshold`, `_shell`, `_stair`, `_dress`, `_fill`, `_downstairs`, `_hearth_window`, `_lights`, `_roof_sounds`, `_process`, `floor_at`, `juniper_spot`. `_model` loads the shelves and fire pit from `model/kitchen/` (`--bakekitchen` remakes them).
- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `collide`, `in_bubble`, `_bubble_collide`, `_nearest_floor`, `floor_at`, `_process`.
- [circle_walk.gd](../../../godot/CircleRoom/scripts/circle_walk.gd): `_set_off` (kitchen stroll odds), `_build_grid` (larger grid), `_route`, `_arrive`, `_greet`, `home_xf`, `cushions`.
- [room_things.gd](../../../godot/CircleRoom/scripts/room_things.gd): `pick`, `sit`, `stand`, `hold`. [room_cozy.gd](../../../godot/CircleRoom/scripts/room_cozy.gd): `_seats`, `_seat`, `_free`, `advance`, `wash_hands`. [room_fire.gd](../../../godot/CircleRoom/scripts/room_fire.gd): `light_stove`.
- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd): `hug_greet`, `TABLE`, `TURN`, `seat`. [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd): `noticed`, `touched`, `part_moved` (together_chatter extends together_words extends together_more extends together).
- [room_air.gd](../../../godot/CircleRoom/scripts/room_air.gd): `_hearth`, `_walk`. [sky.gd](../../../godot/CircleRoom/scripts/sky.gd): `adopt`, bay parallax with `bay_shift`.
- Started from [bubble_check.gd](../../../godot/CircleRoom/scripts/bubble_check.gd) `start`, which [room.gd](../../../godot/CircleRoom/scripts/room.gd) calls.

## Line pools (data file and key; how many entries)

| Pool | Entries | Example |
|---|---|---|
| data/together.json `say.<who>.tea` | Elenwë 5, Juniper 6 | "Tea table! My moment! Everybody kneel!" |
| data/together.json `say.<who>.stove` | 5 each | "There. Now it's a proper evening." |
| data/together.json `extra.juniper.reactions.touchedKettle` | 2 | |
| room_cozy.gd `BREW_LINES` (in code) | 3 (Juniper) | "Not too much! Well. A bit more. There." |
| data/hug_lines.json `alone.<who>` (arrival hug) | 8 each | |

No pool is triggered just by going up the stair.

## Checks that cover it

- [bubble_check.gd](../../../godot/CircleRoom/scripts/bubble_check.gd) (`--bubbletest`, `--only=`):
  - walks: shelf and fire pit models come from inside the project; walk up, round the table and down; pushing outward never leaves the floor; both companions stroll up and down, arrive, fit under the arch and go home; desk steps never throw you across the room.
  - sounds: stove, kettle, tea and roof rain are up in the kitchen and rain follows the weather; rafters creak.
  - seats: `tea_cushion`, `tea0` to `tea2`, `bay`, `nook_sit` are offered, seat you at a sensible height and stand you up upstairs (`tea3` is not listed; a seat Juniper occupies is skipped).
  - stair: five lanes (out to 18 degrees), walking and running, both approaches.
  - pictures, hours, cracks (nothing shows through), speed; on request only: hints, traps, desk.
  - Hours and cracks need a window and report "NOT RUN" headless.
  - `bubbletest` is not in the `CHECKS` list of scripts/godot/grid_parallel.py.
- [things_check.gd](../../../godot/CircleRoom/scripts/things_check.gd): finds the upstairs seats, tea and wash stand from the kitchen side.
- [audio_check.gd](../../../godot/CircleRoom/scripts/audio_check.gd): storm rain includes the kitchen's; stove, kettle and tea sounds are upstairs; stove and downstairs fire about equally loud.
- [outside_check.gd](../../../godot/CircleRoom/scripts/outside_check.gd): expects 8 panes with the kitchen's window.
- None was found for the 80%/35% stroll odds or for what happens upstairs with the table sent down.

## Differences from the web version

Compared by searching and reading parts of `web/bedroom/playable.html` (seats, wash stand, Juniper's spots, stove, tea).

- The web has no upstairs kitchen: stove, Sea Bay, tavern nook, tea table and cushions are on the main floor. The upstairs bubble room is a creator request (design bible section 20, row 46). The web's "bubble den" is a different, sunken room.
- The web's seat list has no tavern nook seat; Godot adds one.
- The web moves Juniper between a stove spot and a tea spot with the table. Godot moves her with the table's own parts, all carried upstairs together; her idle strolls are weighted to the kitchen.
- The raised small fireplace and hearth window are not in the web's bedroom as far as the search showed.
- `web/bedroom/companions.js` and `web/kitchen/` (a separate castle kitchen room) were not compared.

## Unfinished, suspect or unverified

- `circle_walk._route` marks the other companion as blocked only over the first 64 by 64 grid cells, but the grid is 66 by 84 with the kitchen, so a route through the far part of the kitchen ignores her (the `_stopped` wait still applies).
- `_bubble_collide` always blocks the tea table circle and Juniper's cushion spot, even with the table sent down or Juniper elsewhere. The spot is her table-up position only.
- Stale comments in bubble_kitchen.gd: the header still says "BLOCKOUT, only with -- --bubble" though it is on by default; `_prompts` says fixed seats "are put away for now" though they now follow.
- The nook seat has no occupancy check (the other seats do).
- The arrival-hug distance ignores height, so it might trigger across the ledge between floors.
- Design bible row 46 says moving every interaction upstairs "is still being finished". Row 72 says the kitchen and fireplace keep one existing remark each; no code that fires a fireplace remark (`room.fire`) was found.
- Not determined: controller mapping for these prompts, how G behaves while seated, and whether the six copied candles show flames.
