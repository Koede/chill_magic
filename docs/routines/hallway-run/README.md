# The castle hallway: walking it, companions coming along, window seat, rail, doors

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

## How it starts (place, key, menu choice)

- **From Wren Tower:** walk toward the blue door in the den. It opens by itself; no key and no loading screen.
- **From the castle:** E on the gallery door in the Entrance Hall ("go up to the library's top floor"), or E on the Library's top-balcony climb ("climb up to the top balcony"). You are placed in the hallway facing your door.
- **With company:** ask a companion over first (F on her in the tower), then walk through while she is coming to you or standing with you.

## Preconditions

- The door opens from the tower side only if you are on the main floor (not up the ladder), not in bed or in a moment, and either within 0.8 m of it, or within 1.5 m and looking toward it (1.65 m while already opening).
- A companion is taken along only if her mode is "coming" or "with_you", you are inside the hallway more than 0.7 m past the door, and no moment is playing. "Strolling", "looking", "going" and "home" do not follow.
- Remarks need a follower who has caught up (phase "with"), you more than 1.2 m in, and nobody else talking.

## Steps

1. **The door.** It swings 105 degrees into the hallway in about 0.6 s with a door creak. The hallway and the library below are drawn only while the door is ajar or you are in the hallway.
2. **Layout, from your door** (17.6 m long, 1.9 m wide):
   - 0 to 6.3 m: open walnut rail over the library (on your right going out), bookcases, brass lamps, two candle jars, a rolling ladder.
   - 6.3 to 10.0 m: two tall stone arches, a low bookcase, one painting.
   - 10.0 to 13.0 m: two narrow windows, panelling, two paintings, a jug of dried sea lavender.
   - 13.0 m to the end: plain passage with the window seat (13.85 m), "Down to the Library" and "Charms" doors (about 15.1 m), the roped "West Wing" door (about 16.8 m) and the stair head.
   - A "Wren Tower" plaque, cloak and satchel are by your own door.
3. **Walking.** First person, 1.55 m/s, 2.6 with Shift, on boards (fir footsteps). Collision keeps you off the rail, walls, furniture and the open door leaf.
4. **The tower is put away.** More than 0.4 m in with the door shut, the tower's other pieces are hidden and the outside view stops rendering. Companions who are not following are hidden too. It all returns when the door opens or you leave.
5. **Light and sound.** Lamps flicker and switch on by distance, with at most one shadowed hallway lamp (past 3.6 m). The library's hearth and clock are heard from below and fade out toward 13.5 m and 12 m. Rain on the great windows and on the seat's pane follows the weather. The library stand-in stops being drawn past 14.5 m.
6. **A companion joins.** If she is still outside the hallway she routes to the door and comes through (the door opens for her). She then walks at 1.25 m/s (1.81 if more than 4 m behind), keeping about 1.05 m behind you along the hall, in the lane on the other side from your half. When close enough she stands and turns to face you. Her 20 s "with you" timer does not run in the hallway.
7. **Remarks.** About every 11 s one follower says the first unsaid line for the stretch you are in; with two, they tend to take turns. It is a subtitle plus voice and mouth movement, with no camera or pose change. Each line is said once per visit; the record clears when you are back in the tower.
8. **Looking at a follower** (within 2 m): prompt "E talk to NAME, F send her back". E only makes her say a remark (no talk menu).
9. **Rail** ("look down into the library"): E shows one line of text for 4 to 9 s. No camera move or sound.
10. **Window seat** ("sit in the window seat"): E gives a cloth sound, your view lowers to a seated eye and turns to the sea over about 1.4 s (moving the mouse ends the turning). Any WASD or arrow key stands you up on the walkway. The pane's sky, sea, moon or sun and rain follow the hour and weather.
11. **Locked doors.** "try the Charms door" or "try the West Wing door": a beam creak and the door's closed line.
12. **Ways down.** "go down to the Library": door creak, then the loading screen to the Library. "go down the stair to the Entrance Hall": loading screen, no sound of its own.
13. **Walking home.** The door opens as you near it (within 1.9 m from inside, 2.3 while already open) and does not shut on you in the doorway.

## What the player can choose

- Walk, run, look.
- E: rail, window seat, Charms, West Wing, Library, stair head, or a follower (one remark).
- F on a follower: send her home.
- The room's T, R and H keys (hour, rain, clock) are handled outside this script; not traced here.
- G (hug) does nothing in the hallway.

## How it ends or is left (including Esc / interrupting)

- **Back into the tower** (past 0.15 m behind the door): followers walk back through the door, then set off to you as "coming". On arrival the usual run-up hug plays, unless you are back in the hallway or busy.
- **Re-entering** while she is still on her way out puts her back to following.
- **F (send back):** she walks to the door and then home. She walks that path without steering round you.
- **Taken by another moment:** if anything changes her mode from "hall", she is dropped as a follower.
- **Leaving by the Library or the stair:** a new scene loads; followers are not carried over and nobody says goodbye.
- **Esc:** remarks are not "moments", so Esc opens the settings screen, including while seated (it does not stand you up). The room is not paused, so followers keep walking and may keep talking. "Leave the game" quits.

## Variations

- **Who:** none, one or both. Elenwë has 5 stretch lines, Juniper 3. Juniper has none for the plain passage by itself; her "windows" line covers 10.0 m to the end.
- **Asking with E** when no unsaid line fits the stretch: a random one from her whole list, possibly about somewhere else.
- **First time vs later:** no difference found in the hallway itself.
- **Hour and weather:** window seat pane, library window light, rain loops. The remarks do not change.
- **Hearts:** nothing in castle_run.gd reads hearts.
- **Arrival point:** from the Entrance Hall you stand at 16.5 m; from the Library at 14.6 m. Both face home. No arrival line is spoken by the hallway.
- **Other chatter:** timed idle talk is held off past 1.5 m, but the "hello" for lingering near one of them (`_watch_you`) is not. A follower trails inside its 1.25 m radius, so it can fire there (at most every 45 s each). Event reactions (weather and the like) are not blocked either.

## Implementation

- [castle_run.gd](../../../godot/CircleRoom/scripts/castle_run.gd): `setup`; building (`_door`, `_cut_wall`, `_shell`, `_rail_bay`, `_arch_bay`, `_window_bay`, `_plain_bay`, `_seat`, `_stair_head`); `holds`, `collide`; `_things`, `look`, `words`, `use`; `send_back`, `step`, `_company`; `lines_of`, `_remark`; `_arrive`; `_process`, `_swing_door`, `_put_away`, `_sea`, `_lamps`, `_sounds`.
- [castle_run_library.gd](../../../godot/CircleRoom/scripts/castle_run_library.gd): the light stand-in library; `weather`.
- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `_unhandled_input` (E, F, G), `look`, `use`, `in_hall`, `collide`, `floor_at`.
- [circle_walk.gd](../../../godot/CircleRoom/scripts/circle_walk.gd): `call_over`, `_set_off`, `_route`, `_build_grid` (hallway excluded), `_live` mode "hall".
- [room_things.gd](../../../godot/CircleRoom/scripts/room_things.gd): `sit`, `hold`, `stand`.
- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd): `murmur`, `_process`, `_watch_you`. [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd): `hug_greet`, `greet`.
- [together.gd](../../../godot/CircleRoom/scripts/together.gd): "Stay close to me" in `talk_to` and the keep-near loop in `_process`.
- [castle.gd](../../../godot/CircleRoom/scripts/castle.gd): `travel`, `door`, `door_at`, `enter`. [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd): Esc.
- Data: [castle.json](../../../godot/CircleRoom/data/castle.json) `run`.

## Line pools

| Pool | Where | Entries | Example |
|---|---|---|---|
| Elenwë's remarks | `data/castle.json` `run.remarks` (with from/to metres) | 5 | "Floating books, behave. Go back to your shelf." |
| Juniper's remarks | `data/together.json` `extra.juniper.hallway` (`rail`, `arches`, `windows`) | 1 each, 3 | "It smells like old paper..." (opening) |
| Rail text | `data/castle.json` `run.rail` | 1 | |
| Closed doors | `run.doors.charms.closed`, `run.doors.west.closed` | 1 each | "Charms and Divination, half a flight up. Locked for tonight." |

## Checks that cover it

- [hallway_check.gd](../../../godot/CircleRoom/scripts/hallway_check.gd) (`--hallwaytest`; not run for this document):
  - the walk: door shut and hallway hidden in the den; opens by itself; walk to the stair head and back with no loading screen, jump or floor change; tower put away and restored; merged shadows survive.
  - edges and clearance: cannot push off the floor; nothing built within 0.17 m of any standable spot; walkway at least 0.7 m.
  - lights: at most 10 alight and 2 shadowed.
  - uses: each thing is offered; rail, Charms and West show their text; sit and stand; no blue-door prompt.
  - arrivals: both arrival spots face home on open floor.
  - company (called with `call_over`): each follows, stays on the floor and out of your face, says most of her lines, returns, goes home; F in the hallway sends Elenwë home.
  - sounds: loops audible at the rail and fading; footsteps are boards.
  - `--look` takes pictures; `--perf` measures frame time.
- [castle_check.gd](../../../godot/CircleRoom/scripts/castle_check.gd) (`--castletest`), `hallway`: doors from other rooms land you in the hallway facing home, and the way beside you leads back.
- [audio_check.gd](../../../godot/CircleRoom/scripts/audio_check.gd), `_hallway`: sound levels at the rail and window seat in two rain strengths, bus routing, board footsteps.
- None found for: "Stay close to me" in the hallway, both companions following at once, saving and relaunching from the hallway, or Esc there.

## Differences from the web version

- No matching web hallway was found: searching `web` HTML and JS found no hallway scene or logic (the word appears inside the bundled data in `web/bedroom/companions.js`).
- `web/shared/companions/juniper.json` has the same three-key `hallway` pack (rail line text matches the Godot data). No `hallway` entry was seen for Elenwë in the Godot extra data; her lines live in castle.json.
- In `web/bedroom/playable.html` the blue door is described as the way out to the library balcony, and `web/bedroom/classic.html` mentions a blue door to the top balcony. The behaviour of those doors was not compared in detail.
- The web window seats (the tower's Sea Bay, the Library) are different seats; not compared.
- Design bible section 20 rows 57, 59, 60, 68, 69 and 70 are the design source.

## Unfinished, suspect or unverified

1. **"Stay close to me" does not join the hallway.** After that menu choice she is in a "scene" state, which `_company` never takes in. The keep-near loop then walks her using the tower's grid, which excludes the hallway, and appends a straight final leg to a spot near you, so she may cut through the wall. With the door shut and the tower put away she is hidden. The same loop would also pull a hallway follower out of "hall" mode if her follow flag were set. Needs a test in game.
2. **Relaunching after quitting in the hallway.** The position is saved, but `keep.gd` restores it while `room.gd` is still building, before the hallway is set up, so `collide` uses the tower's rules. You would be pushed back into the tower. Needs a test.
3. **Window seat prompt.** The hallway's `look` bypasses the usual "get up" option, so no stand-up prompt appears; only movement keys stand you.
4. **"talk to NAME"** only produces a remark, and does nothing while she is still entering, leaving or heading home, although the prompt is still shown.
5. **"hello" lines** from `_watch_you` can play while a follower trails you, mixed with the library remarks.
6. **Juniper's rail line** asks you to hold her hand; no hand-holding happens.
7. **First-ever launch arriving in the hallway** (suspected): `greet` returns early there, but the override in `together_words.gd` may still go on to ask your name. Not verified.
8. A follower who goes back out or is sent home follows fixed waypoints without avoiding you; clipping at the doorway was not checked.
