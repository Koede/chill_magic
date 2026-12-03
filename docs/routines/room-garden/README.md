# Garden interactions
> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

## How it starts (place, key, menu choice)
- In the circle room, climb to the gallery, look at the small arched door ("to the other rooms"), press **E** and then **4** ("The Overgrown Garden"). Esc, E or Enter in that menu, or walking away, closes it.
- Debug: `--room=garden`, or the scene `scenes/wings/garden.tscn`.
- Inside, every interaction is: look at the thing from close enough, then **E** or **Enter** (controller A). The prompt at the bottom reads "E   <label>".

## Preconditions
- None: no companion, hearts level, item or story flag. No resident is placed in the garden (no entry in `data/residents.json` names it), so nothing here has a character acting or speaking.
- "Aimed at" in this room (the "court" kit) means: within the thing's flat distance (1.6 to 3.0 m) and roughly facing it (each thing has its own cone). Height of aim does not matter.
- "Scatter a crumb" is offered only while kneeling. The cushions behind the thicket need the thicket pushed through first.

## Steps (numbered, in order: who does and says what, with camera, poses/faces, sounds, effects, rough timings)
There is no fixed order; this is arrival, then each thing. You are first-person only: no body poses or faces.

1. **Arrival.** You start by the east gate (24.7, 9), golden hour, clear. Title top left, the intro paragraph for 7 s. Beds: distant sea; birds now and then; footsteps use the circle room's rug recordings.
2. **Kneel by the pond** (east edge). Over 1.7 s the camera eases down to about 0.85 m, tilted down at the water. A "Moonkoi" journal notice is replaced at once by "The moonkoi gather. / Press E again to share a crumb." (4.5 s). You can look round freely.
3. **Scatter a crumb** (E while kneeling, after the 1.7 s ride; an earlier E just gets you up). Chime, journal entry "Rainbow in the water", toast "Every colour at once." (4.5 s). You stay kneeling. The code plays no colour effect (see Unfinished).
4. **Sit by the pond** (south-west of it). 1.7 s ride down to about 1.1 m. "The pond is a better listener than most. / Press E or move to get up."
5. **Sit on the old bench** (west of the pond). Same ride. "Someone has sat here every evening for years. You can tell by the moss."
6. **Look at the trowel** (13.8, 3.2). Journal "Tobiah's lucky trowel"; "Left on the stump again. / It is warm from the sun."
7. **Look at the ruin** (5.8, 4.2). Journal "The ivy wall"; "The ivy holds it up now."
8. **Brush the moonbells** (12.2, 4.4). 2.2 s, chime. First use: journal "Moonbells", "A small silver note." Second: "The bells answer one another." Then back to the first. The recording carries a glow flash on the bells that does not reach them (see Unfinished).
9. **Look into the birdbath** (21, 5.4). Journal "A small bath"; always "A wren, in the middle of its wash."
10. **Smell the herbs** (21.2, 14.4). Journal "Tobiah's herb beds"; always the lavender line.
11. **Push through the salmonberries** (8.5, 14.3). Journal "The path the familiars use"; "The bushes part, then close behind you. / Something cedar-coloured shows through the leaves." The middle bush vanishes at 0.1 s, the floor behind it opens after 0.7 s, and the prompt goes away.
12. **The gazebo cushions** (three seats: "Sit on the cushions", "Take the other cushions", "Sit with your back to the forest"). 1.7 s ride to about 0.98 m, facing the table. "You have found the quietest place on the grounds. / Rain on the roof, and the tea is still warm." Only the first of the three seats writes the "hidden gazebo" journal entry.
13. **Pour a cup** (the table). Journal "The old tea set"; "Still warm. / Moonbell, with a little honey." Words only: no pouring motion or sound.
14. **Look through the cliff gate** (west). "The cliff path is chained off tonight. / The sea is audible, and that will have to do." No journal entry.
15. **Go back to the Tree Court** (the east gate). Only the toast "The gate is stuck. Roots, again." It does not leave the room.

Every journal notice in steps 2 to 13 is overwritten in the same frame by the plain toast, so "Written in your journal" is probably never seen. The corner counter "✦ N secrets found" does update.

## What the player can choose
- Which thing to use, in any order, as often as offered.
- **T**: next hour (dawn, day, golden, night, moon). **1 to 5**: clear, drizzle, rain, storm, fog. Hour and weather are kept separately and combined, and both work while seated.
- **J**: the room's journal (up to 10 entries: moonkoi, rainbow, trowel, ivy wall, moonbells, birdbath, herb beds, gazebo, tea set, familiars' path).
- Walk with WASD or arrows, Shift to hurry (1.85 or 3.2 m/s). **M** mutes, **F11** toggles full screen.

## How it ends or is left (including Esc / interrupting)
- Getting up: **E**, **Enter**, **Esc**, or any movement key (movement only after 0.5 s of the ride). You return to the floor spot you sat from, and the seat's prompt changes are undone. While seated the bottom prompt reads "E   get up", also while kneeling with a crumb on offer.
- Short uses (steps 6 to 10, 13 to 15) cannot be cancelled and do not hold you; a thing cannot be used again while its own use is still playing.
- **Esc** order: closes a journal page, else gets you up, else opens the settings screen (which holds your keys; "Leave the game" quits). The wings do not use `together.gd`, so its `_watch_leave`/safety code plays no part.
- **Backspace** (controller Back) leaves for the circle room (`main.tscn`) at any time with no page open, seated or not. It is the only in-room way out found, apart from quitting.
- Journal and secrets are saved to `user://wings.json` (not during self-checks). The thicket, bell line count, hour and weather are not saved: a new visit starts golden and clear with the thicket closed.

## Variations (who, first time vs later, time of day, hearts level, random branches)
- **Who / hearts:** none.
- **First time vs later:** moonbells alternate two lines. Journal entries are stored once. The crumb works through E only until the first crumb of the visit; kneeling again afterwards, E gets you up, although the toast still says "Press E again to share a crumb."
- **Time and weather:** change light, sky, fog and some surfaces. Rain moods (drizzle, steady, storm) add streaks in a 22 x 22 m box that follows you, with rain beds (storm adds wind). Fog has no extra sound. Interaction words never change with them.
- **Now-and-then sounds:** birds at dawn, day and golden (silent in steady rain and storm); frog, chime and owl at night and moon. Intervals are random.
- **Music:** "night" at night, moon or in drizzle, rain or storm; "golden" at golden hour; otherwise "wrenhaven".

## Implementation (files and functions, as relative links like ../../godot/CircleRoom/scripts/x.gd with function names; line numbers optional)
- [wing.gd](../../../godot/CircleRoom/scripts/wing.gd): `_ready`, `use`, `_step_play`, `_track`, `_look`, `_event`, `keep`, `open_journal`, `set_mood`, `go`, `leave`, `AMBIENT`, `STEPS`.
- [wing_walk.gd](../../../godot/CircleRoom/scripts/wing_walk.gd): `_key`, `_mood_key`, `follow`, `stand`, `_ride_camera`, `_look_court`, `_process`.
- [wing_garden.gd](../../../godot/CircleRoom/scripts/wing_garden.gd): `setup`, `seated_use` (the crumb), `both` and `_named` (hour with weather), `mood` (rain), `dress` and helpers (rebuilt trees, bushes, pads, lilies, flowers, herbs), `check`. It defines no `used`, `owns` or `secret`, so apart from the crumb every use is plain playback.
- [wing_mend.gd](../../../godot/CircleRoom/scripts/wing_mend.gd): `_quiet`, `floor_` (uses `model/wings/garden_keep.json`).
- [wing_door.gd](../../../godot/CircleRoom/scripts/wing_door.gd) and `walker.gd` (the way in); [room_air.gd](../../../godot/CircleRoom/scripts/room_air.gd) `EVENTS`; [music.gd](../../../godot/CircleRoom/scripts/music.gd) `_wing_mood`; [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd); [castle.gd](../../../godot/CircleRoom/scripts/castle.gd) `doors`, `live`.
- Data: `model/wings/garden.json` and `.glb`, written by `scripts/godot/export_rooms.py` and `export_rooms_page.js` from the web room; `data/castle.json`. The castle layout leads the gate to `cloister-walk/garden`, but neither side is marked live (and there is no cloister-walk scene), so the recorded "stuck" toast stands.

## Line pools (data file and key; how many entries; at most a short example or two)
- `godot/CircleRoom/model/wings/garden.json`: `intro` (1); `labels` (16 prompts); `ix[i].steps[k].events` (`toast`, `secret` with `journal`, `sfx`).
- 16 things with one recorded step each, except moonbells (2) and salmonberries (2; the second is not offered because the thing is disabled after the first).
- Only the moonbells vary, e.g. "A small silver note." There are no random line pools.

## Checks that cover it (search the *_check.gd files and scripts/godot; name the check and what it asserts; say plainly if none was found)
None were run for this document. `scripts/godot/grid_run.py` / `grid_parallel.py` list it as `wing:garden`.
- [wing_check.gd](../../../godot/CircleRoom/scripts/wing_check.gd) `--wingtest`: walking and walls; each offered thing can be looked at and E fires its recorded events or ride; seats are reached and walking gets up; mood keys; controller sticks; Esc and M; Backspace returns to the circle room; journal and secrets remembered on return. `--wingcliptest` is the clip and trap pass.
- `wing_garden.gd` `check`: pond can be knelt at; E kneels; E shares a crumb (toast contains "colour"); E again gets up; storm brings rain; night keeps the rain and darkens ambient light; lighter rain stays night; rain stops, night stays.
- [audio_check.gd](../../../godot/CircleRoom/scripts/audio_check.gd): each mood has a bed that is not restarted; no bird in a storm and the music is "night"; choosing an hour keeps the storm bed; each now-and-then sound is heard.
- Not covered by any check found: the rainbow or fish, moonbell glow, the moon and pond lights, fog mist, the second kneel in one visit, which cushion writes the journal.

## Differences from the web version (name the web files compared; say "not compared" for anything you did not check)
Compared: `web/courtyards/garden.js`, parts of `web/courtyards/court-kit.js` (keys, interactions, journal, sitting, weather sums), `web/garden/index.html`. `court-props.js` only searched.
- Crumb: web flashes the fish through colours for 2.6 s and draws them toward you while kneeling. Neither is in the Godot code. In the web code E while seated stands you up (`useNearest`), so the crumb looks unreachable by E there; Godot's `seated_use` offers it.
- Moonbells: web glows when brushed and cycles 3 lines; Godot has 2 lines ("Somewhere nearby, another bell rings back." is missing) and no flash.
- Herbs: web cycles 4 (lavender, sage, mint, lemon balm); Godot only lavender.
- Birdbath: web hides the wren when lamps are lit or it rains and then says "Just clear water, and a leaf going round."; Godot has neither.
- Gazebo: web shelters it from rain (`circShelter`); Godot's rain has no shelter. Web writes the gazebo entry from whichever seat comes first.
- Seats: web limits how far you can turn and stands you at a set exit; Godot leaves look free and returns you to where you sat from.
- Gates: web may travel to the Tree Court or cliff path through `shared/polish.js` (destinations not compared); Godot only toasts.
- Web has a "reset journal" button; none in Godot. Planting is deliberately rebuilt smoother in Godot.
- Not compared: sound mix (`ambience.js`), water shader, fireflies and lantern flicker.

## Unfinished, suspect or unverified
- **Night lights probably dark.** Nodes `n3` (moonlight), `n44` (pond glow) and `n186` (moonbell glow) are in `hidden`; their lights are added as children (`_lights`), and no mood `looks` or code found makes those nodes visible, although moods give them energy.
- **Fog mist probably never shows.** Its planes (`n189` to `n202`) get opacity in `rain_fog`, but their parent `n188` stays hidden.
- **Moonbells and lilies cannot change glow:** `n184` and `n19` are plain nodes holding instanced copies, and `_look` returns early for non-mesh nodes.
- **No rainbow or gathering fish:** the crumb step has no movement tracks, and the kneel step moves only node `n0`.
- **Fish may swim tail first:** they are 8 s recorded paths replayed back and forth (`pingpong` in `_process`).
- **Crumb once per visit:** `seated_use` refuses after any "Rainbow" event in `log_events`, while the kneel toast still invites it.
- **Gazebo journal entry** is attached only to "Sit on the cushions"; using the other two seats alone never records it.
- **Wren** has no hour or weather switch found.
- **Rain inside the gazebo** is expected from the particle setup. "Rain on the roof" is also said in clear weather (the web does the same).
