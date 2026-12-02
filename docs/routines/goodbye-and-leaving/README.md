# Leaving the room (the seashell) and goodbyes

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

## How it starts (place, key, menu choice)

| Way out | Where and how | Goodbye? |
|---|---|---|
| Seashell | Circle room: turn the shelf round, look at the seashell on its far face, `E` ("open the seashell"). Pad `A`. | Yes |
| Hidden panel in the den | Walk three full laps the same way round the den without leaving it (the panel creaks open for 50 s), then walk into the gap. No key. | Yes |
| Hatch in the bath | Lantern Bath: look at the hatch, `E` ("duck back out to the circle room"). | No |
| Backspace in the bath | Anywhere in the bath. Pad `Back / View`. | No |
| Leave the game | `Esc` (pad `Start`) opens Settings, button "Leave the game". Or close the window. | No |

Doors to the other castle rooms also change scene (`wing_door.gd`, `castle.gd`, `wing.gd`); none of them calls `goodbye()`.

## Preconditions

- **Seashell:** the shelf has finished turning (`box.t > 0.95`), you are not already leaving, you are not up on the gallery, within 1.5 m. During a moment or in bed the room does not take `E`, so it cannot be opened then.
- **Den panel:** on the main floor, not in the pocket room; `hands.cozy.leaving` false; panel more than 60% open; you stand at its bearing, over 0.86 m from the den's middle.
- **Goodbye lines:** only if no moment is playing (`busy`) and you are not in bed. Otherwise `goodbye()` returns at once and the room changes without it.
- **Hatch:** not seated. **Backspace:** not while washing, at the pipe, or while the bath has locked you (`wash.on`, `pipe_ritual.active`, `use.locked`).

## Steps (numbered, in order)

### Seashell
1. `leaving` is set (the prompt goes), the shell lid starts to lift, and the door creak plays.
2. 0.9 s wait. You are still free to move and use things.
3. `goodbye()`. Any small talk on screen is cleared and a moment begins (`busy`), so walking stops. Then one of two branches, 50/50:
   - a **pair goodbye**: both speak, one line each, 2.2 s per line (about 4.4 s);
   - a **single goodbye**: one of them (random) says one line, 2.6 s.
4. Lines show as subtitles with the small voice blips and mouth movement.
5. **Staging:** `goodbye()` sets no camera target, walk, pose, wave, face, sound effect or glow. The view snaps to your own standing eye point and keeps the direction you were looking. Neither of them is told to turn or come to you. (Any idle head-turning by `circle_walk.gd` was not traced.)
6. The moment ends.
7. Loading screen "On the way to the Lantern Bath...", with candle flame, progress line and a random tip. Loops and music fade across; the bath loads.

### Den panel
1. The screen fades to black over 0.7 s; you are held in place.
2. The black is removed again so "they see you to the door", and the same `goodbye()` runs, with the same lack of staging.
3. The scene changes to the bath. If `goodbye()` returned at once, the room reappears for an instant before the loading card.

### Bath hatch and Backspace
1. Hatch: stone door sound, 0.7 s, change to the circle room. Backspace: changes at once.
2. Neither attendant says anything on the way out. (The goodbye inside the wash sequence in `bath_take.gd` belongs to the wash, not to leaving the room.)

## What the player can choose

- No menu or confirmation on any way out, and no way to cancel once the seashell or panel has been triggered.
- `E` or `Enter` hurries the current goodbye line.
- Holding `Esc` (pad `B`) for 0.8 s skips the rest of the goodbye. You still leave.
- On quitting there is no "are you sure".

## How it ends or is left (including Esc / interrupting)

- **Tap Esc during the goodbye:** swallowed by the moment; nothing happens and Settings does not open. The hint "Keep holding Esc to leave" appears once held past 0.15 s.
- **Hold Esc:** `leave_moment()` hurries every remaining line to nothing, dims the screen, `_end()` runs, then the scene change follows.
- **Esc during the 0.9 s before the goodbye:** nothing is `busy` yet, so Settings opens. The timer is not paused; the goodbye and room change carry on behind it. The pad's `Start` can open Settings during the goodbye too.
- **Starting another moment in those 0.9 s** (talking to one of them, say): `goodbye()` returns immediately and the scene changes in the middle of that moment.
- **Leave the game:** `get_tree().quit()` at once. No goodbye, no fade. During a self-check the button only closes Settings.

### What is saved on exit

| File | Written by | Holds | When |
|---|---|---|---|
| `user://room.cfg` | `keep.gd` | current scene (circle room or bath); circle: position, view, gallery flag, candles and stove, reading bench, turned shelf, moved furniture, violet, hour, rain, whether the clock runs; bath: position and view | every 10 s, on window close, and when the room leaves the tree (door or quit) |
| `user://together.json` | `together.gd` `save()` | hearts, memory, flags | when something changes; there is no extra write on exit, and `goodbye()` writes nothing |
| `user://settings.cfg` | `settings.gd` | settings | whenever a setting changes |

- Position rules: in bed, the spot beside the bed; seated, the spot you would stand on; in the pocket room, the last spot kept from outside it. In the bath nothing new is stored while seated, locked, washing or at the pipe.
- "Leave the game" relies on the engine calling `_exit_tree` on quit for the final write (not verified).
- Nothing is read or written during self-checks.
- `keep.gd` is added only by `room.gd` and `bath.gd`. The other castle rooms do not add it, so quitting there leaves the last circle-room or bath save.

### Coming back

- **Next launch:** if `room.cfg` says the bath, the game goes straight there. Otherwise the circle room.
- **Position** is restored only for the first room of a launch. Coming back through the hatch or Backspace puts you at the room's spawn point, while furniture, violet, bench and shelf are meant to be restored (see the suspect list for hour and weather).
- The arrival greeting runs once per program run, so returning from the bath gets no new greeting.

## Variations (who, first time vs later, time of day, hearts level, random branches)

- **Time:** "late" is the computer's real clock, 23:00 to 04:59 (not the room's sky hour). It switches to the late pools.
- **Branch:** 50% pair, 50% single; single speaker 50/50 Elenwë or Juniper.
- **Hearts:** in the single daytime pool, 3 of each woman's 13 lines unlock at 3, 4 and 5 hearts. Late and pair lines are not gated. `{pet}` and `{you}` become your typed name (for `{you}`, and `{pet}` too) if you gave one, otherwise a pet name by heart level.
- **Repeats:** single lines avoid repeats until the pool is used up (within one scene); pair goodbyes are plain random.
- **First time vs later:** no difference. Leaving gives no hearts and sets no flag.

## Implementation (files and functions)

- [room_cozy.gd](../../../godot/CircleRoom/scripts/room_cozy.gd): `_things` (the "shell" prompt), `open_shell`; the lid is moved in its `_process`.
- [room.gd](../../../godot/CircleRoom/scripts/room.gd): `open_shell` (passes to the cozy script; used by the trip check), `_ready` (load order).
- [room_nook.gd](../../../godot/CircleRoom/scripts/room_nook.gd): `_den`, `_to_bath`.
- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd) (extends `together_words.gd` > `together_more.gd` > `together.gd`): `goodbye`, `line`, `extra`.
- [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd): `pick`, `fits` (heart gates), `fill`.
- [together.gd](../../../godot/CircleRoom/scripts/together.gd): `line`, `_begin`, `_end`, `_watch_leave`, `leave_moment`, `_input`, `save`.
- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `occupied`, `_directed`.
- [bath.gd](../../../godot/CircleRoom/scripts/bath.gd): `_unhandled_input` (Backspace). [bath_use.gd](../../../godot/CircleRoom/scripts/bath_use.gd): `_hatch`.
- [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd): `_unhandled_input`, `_input`, `_leave`. [slot.gd](../../../godot/CircleRoom/scripts/slot.gd): `quit`, `change_scene`.
- [keep.gd](../../../godot/CircleRoom/scripts/keep.gd): `elsewhere`, `_ready`, `snapshot`, `restore`, `save`. [extras.gd](../../../godot/CircleRoom/scripts/extras.gd) adds it.
- [loading.gd](../../../godot/CircleRoom/scripts/loading.gd): `go`. [settings.gd](../../../godot/CircleRoom/scripts/settings.gd): `leaving`, `hush_music`, `arrived`.

## Line pools (data file and key; how many entries)

All in [data/together.json](../../../godot/CircleRoom/data/together.json).

| Key | Entries |
|---|---|
| `duo.goodbyes` | 4 pairs, e.g. Elenwë "Go well, {you}. The tower will keep." |
| `duo.goodbyesLate` | 2 pairs |
| `extra.elenwe.goodbye` / `extra.juniper.goodbye` | 13 each (3 heart-gated each, via `gates`) |
| `extra.elenwe.goodbyeLate` / `extra.juniper.goodbyeLate` | 5 each |

## Checks that cover it

- `dialogue_check.gd`: calls `t.goodbye` directly; "goodbye finishes" (30 s) and "they say goodbye" (something heard, not left busy). Does not go through a door or test late/pair/single branches separately.
- `things_check.gd`: no shell prompt before the shelf turns; prompt "open the seashell"; "the seashell opens onto the bath" asserts only `cozy.leaving` and lid more than half open.
- `extra_check.gd` `--triptest`: seashell to bath and hatch back, three round trips; people present, camera up, loading screen covered the change.
- `extras_check.gd` (`--settingstest`, `--bathsettingstest`): `snapshot`/`restore` round trips for furniture, hearth, bench, violet, hour and weather, position, bed spot, mid-wash bath; "your files are untouched". It calls `restore` after the room is fully built.
- `triggers_check.gd`: "the hidden hatch opens" (the den panel's trigger); it then closes the panel.
- `feature_check.gd`: hold-Esc tests for greeting, dance, story, stars and bottle; goodbye is not among them.
- None found for: walking into the den panel through to the bath, Backspace, "Leave the game", window close, or a real launch that reads `room.cfg` during room start-up.

## Differences from the web version

Compared by targeted search and excerpts: `web/bedroom/playable.html`, `web/bathhouse/lb-shell.js`, `web/game/game.js`, `web/game/save.js`, `web/shared/castle.js`, `web/shared/companions/*.json` (goodbye counts only).

- The web circle room has no goodbye moment: the seashell waits 0.9 s, fades and goes; the den panel exits directly. The pools in `duo.json` and the companion packs (same counts as above) are given a moment only in Godot.
- The web seashell lid closes again after 2.6 s. In Godot the room is discarded.
- Web hatch: same stone door sound, no goodbye.
- In the web game shell the circle room is hidden while you visit and resumed on return; Godot reloads it and restores from `room.cfg`.
- The web updates a `seen` time when the page is hidden or closed and uses it as `last`, so the return gap counts from when you left. Godot sets `memory.last` only in `greet()`, so the gap counts from your last arrival greeting.
- Web "Goodbye" in `castle.js` is a talk-card choice for castle residents, a different feature.
- `web/game/menu.js` (web pause menu and quitting) was not compared.

## Unfinished, suspect or unverified

- **Suspect, likely bug:** `room.gd` adds `extras.gd` (and so `keep.gd`, whose `_ready` calls `restore`) before the node named "Sky" is added. In the circle room `restore` reaches `room.get_node("Sky").recall(...)` when there is no Sky yet. That should raise a script error and stop `restore` there: hour, rain and clock not recalled, and position and view not restored on launch; the next 10 s save would then overwrite them. Checks skip loading and call `restore` later, so they would not see it. Not verified in a running game; no matching line was found in the user logs searched.
- The goodbye has no staging (step 5), despite the comment "they see you to the door". You may hear it from across the room with neither woman in view.
- Another moment started in the 0.9 s after opening the seashell is cut off by the scene change, with no goodbye.
- Settings can be opened during that same wait and the room still changes underneath.
- The bath has no goodbye from its attendants on hatch or Backspace.
- Backspace is allowed while seated in the bath; how it interacts with the bath's talk menu or a typing box was not traced.
