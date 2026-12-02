# Going between rooms (stairs, doors, loading screen)

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

## How it starts (place, key, menu choice)

| From | What you do | To |
|---|---|---|
| Circle room gallery, small arched door "to the other rooms" | E ("take the tower stair"), then a number 1-7 | Observatory, Potion Lab, Greenhouse, Garden, Library, Entrance Hall, Grand Dining Hall |
| Circle room, beyond the blue door (the library's top-floor hallway) | walk in (no loading screen), then E at the stair head or the library door | Entrance Hall gallery, or the Library top balcony |
| Circle room, puzzle shelf turned round | E "open the seashell" | Lantern Bath |
| Circle room, cushion den | circle it three full turns, then walk into the panel that gives | Lantern Bath |
| Lantern Bath | E "duck back out to the circle room", or Backspace | circle room |
| A wing room | E on a door or stair | see Steps |
| Any wing room | Backspace (controller Back/View) | circle room |
| Launch after leaving from the bath | automatic | Lantern Bath |
| Debug | `-- --room=<id>` | that wing |

## Preconditions

- **Tower stair:** roll the ladder out and climb to the gallery. Stand within 1.9 m of the door and look nearly straight at it (dot over 0.8). A room is listed only if its `model/wings/<id>.glb` exists.
- **Castle doors:** a door in `data/castle.json` takes effect only if it has a `thing` and is "live" (door or room flag `live`). It leads somewhere only if it has `to` and the target scene file exists. Live doors: all of the Entrance Hall and Dining Hall, plus the Library's great doors and top balcony.
- **Entrance Hall hidden stair:** the thing starts disabled (the check enables it by saying the founders' names). It leads nowhere yet.
- **Shell:** the shelf is fully turned, you are not on the gallery, and you are not already leaving.
- **Bath Backspace:** blocked while washing, at the pipe, or while a bath action is locked. The hatch is offered only when you are not seated.

## Steps (numbered, in order)

### A. The tower stair
1. E opens a centred card: "The tower stair goes to:", the numbered rooms, "Esc stay here". The room is not paused. Walking more than 2.4 m from the door closes it.
2. A number key closes the card and changes scene at once. There is no line, camera move or goodbye. You appear at the wing's own spawn point, not at one of its doors.

### B. The blue door and hallway (one walk, no loading)
1. The door swings open by itself (about 0.6 s, 105 degrees, creak) when you are within 0.8 m, or heading for it within 1.5 m. It shuts with a drawer-close sound.
2. Elenwë or Juniper walks in with you if she is "coming" or "with you" and no moment is running. They say library remarks by stretch of hallway: next one 11 s after the last, turn and turn about, each once per visit. E on one asks for a remark, F sends her back.
3. Far down, with the door shut, the tower's rooms are hidden. The library below is a light stand-in.
4. E "go down the stair to the Entrance Hall" or "go down to the Library" (door creak on the library one) travels behind the loading screen. The companions do not come.
5. E on the Charms or West Wing door only creaks and shows its "closed" line. The window seat and the rail look down are also here and do not travel.

### C. Wing doors
`Castle.enter` replaces the recorded events of every live door thing:
1. t = 0.0 s: creak (`foley/door_creak_open`) if it leads somewhere, else a beam creak.
2. t = 0.1 s: travel, or the door's `closed` text (default "It is shut for tonight.") as a toast for 4.5 s.

| Door | Result (from code) |
|---|---|
| Entrance Hall: Library / Dining Hall / gallery door | Library great doors / Dining Hall / hallway stair head |
| Entrance Hall: cloister, hidden stair | closed line (no cloister scene exists) |
| Dining Hall: Entrance Hall / Kitchen | Entrance Hall / closed line |
| Library: great doors / climb up to the top balcony | Entrance Hall / hallway by the library door |

Doors that are not live play what was exported from the web room (`wing.go`):

| Door | Result |
|---|---|
| Observatory oak door | circle room (`headmaster` is one of its exits) |
| Potion Lab spiral stair / Greenhouse spiral stair | Greenhouse / Potion Lab, directly, at the spawn point |
| Potion Lab corridor door (`herbology`) | "The way is stuck. Not that way, not yet." |
| Greenhouse crawl to the Baths (disabled until unlocked) | crawl toast, replaced at once by the "way is stuck" line (`baths`) |
| Garden "Go back to the Tree Court" | toast "The gate is stuck. Roots, again." |
| Library Study / Elenwë's door | creak, then the "way is stuck" line |
| Library west, Charms, Fountain Court | their web toast only |

The Library and Entrance Hall spiral and oak stairs are walks inside the room, not travel.

### D. To the Lantern Bath
- **Shell:** the shell opens with a creak. After 0.9 s the companions' `goodbye` plays (skipped if a moment is running or you are in bed), then the scene changes.
- **Den panel:** it stays open 50 s. Walking into it fades to black over 0.7 s, lifts the fade for the same goodbye, then changes scene.
- **Goodbye:** 50% a two-woman exchange (late-night set from 23:00 to 05:00), each beat held 2.2 s; otherwise one random woman says one line, 2.6 s.
- **Back from the bath:** the hatch plays a stone door sound and waits 0.7 s. Backspace changes at once. Neither has a goodbye here.

### E. The loading screen (every `Slot.change_scene` outside the debug grid)
1. Appears at full opacity (no fade in): dark brown card, a drawn candle with a 2D shader flame that flickers, "Wrenhaven", "On the way to <room>...", a thin gold progress line growing from the middle, and one random tip.
2. After two frames, `Settings.leaving`: audible sounds are moved to the autoload so they carry across. A door creak is added (-13 dB) if no `door_` sound started in the last 8 s. The ambience bus is faded down; the carried loops stay audible.
3. The tree is paused. The scene and its big models load on a thread (progress up to 90%).
4. Music fades out over 0.35 s. The scene is swapped, four frames pass, progress goes to 100%.
5. The new room's ambience rises over 1.2 s while the old loops fall. The card fades out over 0.35 s.

There is no minimum display time. The very first launch shows only the still boot image `art/loading.png`.

### F. Arriving
- A castle door with `arrive` puts you at that spot, facing and floor level. Hallway arrivals open on the hallway side, facing home, with the hallway drawn.
- A wing shows its intro text for 7 s on every entry and prints title and location top left. Its mood restarts at the default (garden: golden hour; Library, Entrance Hall, Dining Hall: second mood; others: first).
- Any other arrival (tower stair, Backspace, stair between lab and greenhouse) uses the default spawn.

## What the player can choose

- Which of the seven rooms, on the stair card. Esc, E or Enter stays.
- Which door; Backspace to go straight home from a wing or the bath.
- Whether a companion walks the hallway with you (call her first; F sends her back).

## How it ends or is left (including Esc / interrupting)

- Once the loading screen is up it cannot be cancelled. A second `Loading.go` during it is ignored. If the scene fails to load, an error is pushed and the card fades back off.
- Stair card: Esc, E, Enter, or walking away.
- Shell or den goodbye: holding Esc hurries and skips the lines (`together.gd` `_watch_leave`, `leave_moment`), but the trip to the bath still happens.
- In a wing, Esc closes a page, releases the telescope or stands you up; otherwise it opens the settings screen (`settings_menu.gd`). Its "Leave the game" quits; it is not a room exit.
- Backspace in a wing: ignored while a page is open; releases the telescope first when you are at it; otherwise leaves, even when seated or mid stair ride.

## Variations (who, first time vs later, time of day, hearts level, random branches)

- **First launch of a run:** `keep.gd elsewhere` sends you to the bath if you saved there. Only the first room of a run is meant to restore your spot (see the suspect list).
- **What is kept:**

| File / store | Contents | Written by |
|---|---|---|
| `user://room.cfg` | last of circle/bath; spot and view; gallery up; candles and stove; bench, puzzle shelf, folding parts; violet; hour, rain, clock running | `keep.gd`, every 10 s, on scene exit and window close |
| `Engine` meta `hearth` | candles and stove across scene changes | `room_fire.gd` |
| `user://together.json` | hearts and memory | `together.gd` |
| `user://wings.json` | per wing journal and secrets | `wing.gd` |
| `user://library.json`, `entrance_hall.cfg`, `potion_book.json` | library finds and state, guest book, potion book | the wing's own script |
| `user://settings.cfg` | settings | `settings.gd` |

- In bed or sitting, the saved circle spot is the one you will stand on; inside the pocket room the last outside spot is kept. A wash, seat or pipe in the bath is not saved as a spot.
- Wing door states, mood and position are not saved by the shared code. Self-checks read and write none of the files.
- **Time of day / hearts:** only the goodbye and hallway talk depend on them as far as travel code goes. Wings do not take the circle room's hour or weather.
- **Debug grid:** `Slot.change_scene` swaps through the grid host, with no loading screen.

## Implementation (files and functions)

- [castle.gd](../../../godot/CircleRoom/scripts/castle.gd): `layout`, `travel`, `live`, `doors`, `enter`, `go`, `dress` (signs and built doors), `pick` (aiming in the halls).
- [castle.json](../../../godot/CircleRoom/data/castle.json): `rooms.*.doors`, `run`.
- [castle_run.gd](../../../godot/CircleRoom/scripts/castle_run.gd): `_things`, `use`, `_arrive`, `_company`, `_remark`, `_swing_door`, `_put_away`.
- [wing_door.gd](../../../godot/CircleRoom/scripts/wing_door.gd): `setup`, `facing`, `open`, `_input`.
- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `_look`, `words`, `use`.
- [wing.gd](../../../godot/CircleRoom/scripts/wing.gd): `_ready`, `_event`, `go`, `leave`, `EXITS`, `_recall`, `_remember`; [wing_walk.gd](../../../godot/CircleRoom/scripts/wing_walk.gd): `_key`.
- [loading.gd](../../../godot/CircleRoom/scripts/loading.gd): `go`, `wait_for`, `_draw_candle`; shader `shaders/loading_flame.gdshader`.
- [slot.gd](../../../godot/CircleRoom/scripts/slot.gd): `change_scene`; [settings.gd](../../../godot/CircleRoom/scripts/settings.gd): `leaving`, `hush_music`, `arrived`.
- [keep.gd](../../../godot/CircleRoom/scripts/keep.gd): `elsewhere`, `snapshot`, `restore`.
- [room_cozy.gd](../../../godot/CircleRoom/scripts/room_cozy.gd): `open_shell`; [room_nook.gd](../../../godot/CircleRoom/scripts/room_nook.gd): `_den`, `_to_bath`; [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd): `goodbye`.
- [bath_use.gd](../../../godot/CircleRoom/scripts/bath_use.gd): `_hatch`; [bath.gd](../../../godot/CircleRoom/scripts/bath.gd): `_unhandled_input`.

## Line pools (data file and key; how many entries)

- `data/together.json` `duo.goodbyes`: 4 exchanges; `duo.goodbyesLate`: 2. Example: "Go well, {you}. The tower will keep."
- `data/together.json` `extra.<who>.goodbye`: 13 each; `goodbyeLate`: 5 each.
- `data/castle.json` `run.remarks` (Elenwë, hallway): 5. Example: "Floating books, behave. Go back to your shelf."
- `data/together.json` `extra.juniper.hallway`: 1 each for `rail`, `arches`, `windows`.
- Closed doors: `closed` strings in `data/castle.json`; unbuilt web doors use text inside `model/wings/<id>.json`.
- Loading: `loading.gd` `TIPS` (5), `NAMES` (9 rooms).

## Checks that cover it

- `wing_door_check.gd` (`--doortest`): the gallery door offers itself, E opens the list, 1 goes to the first room, Backspace returns.
- `castle_check.gd` (`--castletest`): each live door with a thing is stood at and used; destination, arrival spot, walkable floor ahead and the way back; shut doors say a line; the tower is reachable from every checked room. It does not cover non-live doors.
- `wing_check.gd` (`--wingtest`): one exit door (or Backspace) leads on, Backspace returns, journal and secrets survive re-entry.
- `hallway_check.gd` (`--hallwaytest`): door opens and shuts by itself, one walk with no loading, `arrivals` for both hallway entries.
- `extra_check.gd` (`--triptest`): shell and hatch three round trips, both rooms come up, loading screen covers and clears (the latter not in the grid).
- `audio_check.gd` (`--audiotest`, `_door`): sounds carry through, a door is heard, faders return, loops stay on the shared clock.
- `extras_check.gd` (`--settingstest`, `--bathsettingstest`): snapshot and restore of `room.cfg` on an already built room.
- None found for: the loading card's look or flame, choosing stair numbers other than 1, a controller on the stair card, or `keep.restore` during a real room start.

## Differences from the web version

Compared (partly read): `web/shared/polish.js` (`go`), `web/shared/arrive.js`, `web/game/game.js`, `game.css`, `index.html` (loading), `web/shared/castle.js` (header).

- Web single pages fade 0.7 s, test that the page exists, and say "The door sticks. Not tonight." Godot decides from the layout and shows a per-door line.
- The web game shell's loading panel has a title, room name, bar and tip; no flame was seen in its HTML/CSS. Godot adds the candle and flame.
- Web carries weather and time of day through doors (`arrive.js`, 20 minutes). Godot wings reset their mood.
- Web castle layer: companions walk with you into rooms once you have slept in the tower. In Godot they only walk the hallway.
- Web places you at matching doors from a table; Godot uses `arrive` in `castle.json`.
- Web circle room's own doors, bath exits and per-room door scripts: not compared.

## Unfinished, suspect or unverified

- **Suspected bug, saved state:** `room.gd` adds `extras.gd` (and so `keep.gd`, whose `_ready` calls `restore`) before the `Sky` node is added. In the circle room `restore` calls `room.get_node("Sky")`, which should fail there, losing the saved hour and weather and, since the function stops, the saved spot, view and gallery on launch. Parts, violet, bench and shelf come before that line. `extras_check` calls `restore` later, so it would not notice.
- **Controller cannot use the tower stair:** the card takes only number keys; `pad.gd` sends none, and A (E) or B (Esc) close it.
- **Dead ends:** the Garden has no working door out, and the Potion Lab and Greenhouse only lead to each other. Backspace is the way home.
- **Library top balcony:** the recorded 4.5 s climb still has its camera ride, but travel now fires at 0.1 s, so the climb is probably cut off by the loading screen.
- **Library signs:** the Library room is not flagged `live`, so `dress` is not called for it, and its `sign_at` plaques (including "The Entrance Hall" at the live great doors) appear not to be built.
- Returning to the circle room by Backspace, a wing exit or from the bath puts you at the default spawn, not at the door you left by (intended by `keep.gd`; noted for design).
- Greenhouse "crawl to the Baths": `castle.json` has a closed line for it that is unused while the door is not live.
- Cloister Walk and West Corridor are laid out in `castle.json` but have no scene.
- Not checked: how the greeting or other arrival moments in the circle room behave when you return mid-run (see `coming-back.md`; its statement that `room.cfg` is restored before the greeting conflicts with the suspected bug above).
