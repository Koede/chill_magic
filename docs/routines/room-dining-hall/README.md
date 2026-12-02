# Dining Hall interactions, including dinner for two
> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

## How it starts (place, key, menu choice)
- Enter the Grand Dining Hall from the Entrance Hall arch. The game loads `scenes/wings/dining-hall.tscn`, and you arrive at x 14.9, z 4.0 facing west (`data/castle.json`).
- Look at a thing and press **E** (or Enter; pad A). The hint reads "E   " plus the thing's current label. There are no menus: each thing is one E action.
- **Dinner for two** is the label "sit down to dinner for two", at the nearer of the two velvet chairs at the little alcove table.

## Preconditions
- The thing must be enabled, on your floor (hall or gallery), within its range, and inside its view cone. The one nearest the middle of your view wins (`Castle.pick`). Nothing tests for walls or the curtain in between.
- No companion, hearts level, item, hour or earlier discovery is needed. No residents are placed in this room (none in `data/residents.json` names it).
- A thing already playing cannot be used again until it finishes.

## Steps (numbered, in order: who does and says what, with camera, poses/faces, sounds, effects, rough timings)
The room has no fixed order. This is the natural route to dinner for two. Only "you" take part; there are no poses or faces.

1. **Arrive.** The intro shows for 7 s: "Candles hang in the dark under the beams, and the hearth is lit. Nobody is eating." The start mood is rain, with thirty candles lit and drifting under the roof, the hearth burning, and rain close on the alcove window.
2. **Draw back the alcove curtain** (1.9 s): cloth sound, the two velvet halves part, and a note about a round room, painted stars and a table for two. First time it is also a discovery.
3. **Reach the table.** By the floor data you can walk into the arch but not on into the round room (see Unfinished). The alcove things are in range from the inner end of the arch.
4. **Invite the candles in for dinner** (8.1 s, optional): a note, and first time a discovery. The candles come one after another, down to the arch, under it and the lintel, and settle over the table. The five hall lights move with them and dim. If the curtain is shut, it stirs aside and falls back. The label becomes "send the candles back up".
5. **Light the blue moonwax candle** (1.8 s, optional): match strike, blue flame, silver writing on the panel. The text appears at about 1.2 s. The label becomes "snuff the blue candle" (1 s, no sound or words).
6. **Sit down to dinner for two** (0.9 s): the camera eases from where you stand into the chair (eye at x 1.02 or 2.38, y 1.1, facing across the table, pitched slightly down). One note: "The alcove closes round you like a hand. Rain taps close on the one window." No sound of its own, food, companion or timer.
7. **Stay seated** as long as you like. You can look around; the hint reads "E   get up" and nothing else is offered.
8. **Get up** with E, Esc or W A S D. You return to where you sat from.

### The other things

| Thing | What happens |
|---|---|
| Long table chairs (24) | The nearest chair is offered as "sit at the table". 0.9 s sit, cloth sound, "You sit. The table runs away from you in candlelight. (W A S D to stand.)" |
| Carved-heart chair | Labelled "sit in the chair with the carved heart". 0.9 s after E, a discovery replaces the sit note. |
| Bread | Cloth sound. "Still warm, which is impossible" the first time, then "It's very good bread." |
| Scorch mark; run a hand along the table | A note and discovery each; the table adds a cloth sound. |
| Seating chart; menu card | Opens a page, plus a discovery. |
| Side hearth | "bank down" (1 s): flames die over about 0.8 s, the fire loop fades to -30 dB, no one-shot sound. "stoke": wick-catch sound and a note. |
| Serving hatch | Slides up or down in 1.7 s with a drawer sound and kitchen light; opening has a note and discovery. |
| Curtain from inside | "draw the curtain closed behind you" (1.9 s, cloth sound). |
| Stars (alcove dome) | A note about one star too many, plus a discovery. |
| Lute (gallery, up the oak stair) | Plays the 32-note tune (0.38 s per beat, harp sample retuned, octave below every 4th note). Strings tremble, a warm light flickers, room music ducks, label "quiet the lute". Stops by itself about 1.2 s after the last beat. First time a discovery. |
| Chest of music (gallery) | One page: the song list. |
| Kitchen door | Beam creak and the "latched ... supper is not yet" note. |
| East door | Door creak, then travel to the Entrance Hall. |

## What the player can choose
- Which chair (whichever you are nearest; at the table for two, left or right by which side of x 1.7 you stand).
- Candles called or not, blue candle lit or not, curtain open or shut, hearth lit or banked, lute on or off.
- Weather keys 1 drizzle, 2 rain, 3 storm; T cycles dawn, midday, golden hour. J opens the journal.

## How it ends or is left (including Esc / interrupting)
- **Seated:** E, Esc, or W A S D (movement only after the first 0.5 s of the sit; E and Esc work at once). `stand()` undoes the sit's label and enable changes. This Esc is consumed, so settings do not also open. Standing early does not cancel the carved-heart discovery timer.
- **Page open:** E, Enter, Esc or J closes it; left/right or A/D turns pages.
- **Walking:** Esc opens the settings screen (`settings_menu.gd`). Pad Start opens it too; pad B acts as Esc but does not open it.
- **Backspace** (pad Back) leaves at once for `main.tscn`, the circle room, even while seated. Not while a page is open.
- Candle drifts, curtain moves and the lute carry on if you walk away. Curtain, candles, hearth and lute reset on the next visit.

## Variations (who, first time vs later, time of day, hearts level, random branches)
- **First time:** discoveries add "noted in your journal" and count toward the secrets total. Later uses in the same visit show plain words (`Castle.told`; the lute and heart use `_discover`). Journal and secrets are saved in `user://wings.json`. After re-entering, a recorded discovery can show "noted in your journal" once more, though nothing is counted twice (read from code).
- **Hour and weather:** the floating candles are lit at night and dawn (the rain moods count as night), out by day unless you have called or sent them. After that they stay lit for the visit. Window views, ambient light and rain loudness follow the mood. The dinner note mentions rain in every mood.
- **Footsteps:** rug in the alcove, stone at the hearth, fir elsewhere.
- No companion, hearts level or random dialogue. Randomness is limited to footstep variant and pitch.

## Implementation (files and functions, as relative links like ../../godot/CircleRoom/scripts/x.gd with function names; line numbers optional)
- [wing_dining_hall.gd](../../../godot/CircleRoom/scripts/wing_dining_hall.gd): `setup`, `_offer_seat` and `_seat_view` (moves the recorded sit to the nearest chair), `used` (heart, candles), `candle_at`, `_float`, `_light_hall`, `owns`/`take`/`_play`/`_hush` (lute), `_curtain`, `_drawn_floor`, `_floor`, `_floors` (stair to gallery), `_discover`, `mood`, `step_sound`, `_process` (hearth).
- [wing.gd](../../../godot/CircleRoom/scripts/wing.gd): `use`, `_step_play`, `_event`, `secret` handling, `_recall`/`_remember`, `say`, `read`, `open_journal`, `AMBIENT`.
- [wing_walk.gd](../../../godot/CircleRoom/scripts/wing_walk.gd): `_key`, `follow`, `stand`, `_ride_camera`, `walk_to`, `_process`.
- [castle.gd](../../../godot/CircleRoom/scripts/castle.gd): `enter` (doors), `pick`, `one_note`, `told`, `set_floor`.
- [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd): `_input`, `_unhandled_input`. [music.gd](../../../godot/CircleRoom/scripts/music.gd): `tune_of_the_room`.
- Recorded data: [dining-hall.json](../../../godot/CircleRoom/model/wings/dining-hall.json). No `dining-hall_keep.json` floor file exists.
- The `together*.gd` companion scripts are not used by this room.

## Line pools (data file and key; how many entries; at most a short example or two)
- No random pools. Words are fixed in `model/wings/dining-hall.json`, `ix[0..18].steps[].events` (19 entries, one of them blank and disabled), with three readable pages (chart, menu, song list).
- Script-only lines: the lute's wake and settle lines (`WOKE`, `take`) and the carved heart (`_process`). The lute's recorded events are cleared in `_words`.
- Door words come from `data/castle.json`, `rooms.dining-hall.doors`.
- A key and text search of `data/together.json` and the web companion files `duo.json`, `elenwe.json`, `juniper.json` found no Dining Hall or dinner-for-two lines.

## Checks that cover it (search the *_check.gd files and scripts/godot; name the check and what it asserts; say plainly if none was found)
None were run for this document.
- `wing_dining_hall.gd` `check`, called by [wing_check.gd](../../../godot/CircleRoom/scripts/wing_check.gd) under `--wingtest`:
  - drawn-together mesh and triangle limits; hearth flames; 24 chairs with one heart; rounded tableware; table cloth and candle light;
  - `_check_stair`: up and down by W, gallery reaches lute and chest, hall reaches the near side of the curtain (z 0.8), footstep surfaces;
  - `_check_seats`: six long-table chairs are offered, sat in and left; the heart is a discovery;
  - `_check_candles`: path clears arch and lintel, all 30 gather and return, lights follow, curtain stirs, day/night;
  - `_check_lute`: offered, plays, music makes way, E quiets, plays through;
  - `_prompts`: E offered for the kitchen door, the Entrance Hall door, hatch, hearth, chart, menu, curtain (aimed exactly at it) and blue candle.
- Generic `wing_check.gd` uses every other thing, and checks sitting and getting up by walking.
- Not found: any check that walks from the hall into the alcove, aims elsewhere at the closed curtain, or sits at the table for two specifically (only the generic pass).
- `scripts/godot/export_rooms.py` and `export_rooms_page.js` produce the data; they are not checks.

## Differences from the web version (name the web files compared; say "not compared" for anything you did not check)
Compared: `web/dining-hall/room.js` (and the script tags of its `index.html`).
- Dinner for two is the same in both: sit and one line.
- Heart discovery is immediate on the web; delayed 0.9 s in Godot.
- Web plays a blow-out sound when banking the hearth or snuffing the blue candle; the Godot data has none.
- Web candles fly a straighter line to the table; Godot routes them through the arch and under the lintel.
- Web synthesises the lute and refuses with sound off; Godot plays a retuned harp sample.
- Web offers the two curtain prompts and the alcove things only on the proper side (`on` tests). Godot has only range and view cone.
- Godot remakes chairs, curtain, tableware, lute and chest, and moves the lute to the east wall.
- Not compared in detail: `web/halls/common.js`, `web/shared/castle.js` (has `dining-hall` resident lines), `web/shared/polish.js` (lists residents for the room), web visuals and audio mix.

## Unfinished, suspect or unverified
- **Alcove looks unreachable on foot.** In the recorded floor, with the curtain open, every cell in a band about z -0.88 to -0.72 is closed, so the arch does not connect to the round room (confirmed by a script over the JSON grid, not in game). The web `walkable` function has a similar gap by its arithmetic. Sitting, candles and stars are still in range from the arch, which may hide this.
- **Wrong curtain prompt from the hall.** `ix[10]` "draw the curtain closed" has no side test. A script reproducing `pick` shows it winning over `ix[9]` for some level or slightly lowered views of the shut curtain. It opens the curtain without the note or discovery, and because `_drawn_floor` matches every label starting "draw the curtain", that opening step keeps the arch floor blocked.
- The same label is what you read inside the alcove when the curtain is shut, although E then opens it.
- **Stars offered from the hall.** The same script shows "look up at the stars" winning when looking up at the shut curtain.
- **Blue candle first-time line is lost:** the note and the discovery fire at the same moment, `one_note` only merges notes at time 0, so the discovery text immediately replaces the longer note.
- Dinner for two has no companion, food, conversation or link to the candles. Design bible section 5.7 and the eating-together text describe intimate dinners and meals with Elenwë; neither this room's Godot code nor `room.js` does that.
- The song list marks Wren's Reel "(heard)" even if the lute was never woken; the other songs cannot be played.
- Not determined: how the camera, lighting and sound actually look and feel in game.
