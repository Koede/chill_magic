# Observatory interactions

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game.

## How it starts (place, key, menu choice)

- From the circle room: climb to the gallery, look at the small arched door ("to the other rooms"), press E, then press **1** (The Observatory). Debug flag: `--room=observatory`.
- `data/castle.json` also names a stair from `cloister-walk/star`, but there is no `cloister-walk` scene yet, so that way is not walkable.
- In the room, every interaction is: look at a thing (dot turns amber, hint reads "E   <label>"), press **E** or Enter. A controller's A button sends E.
- Mood keys: **1** Day lesson, **2** Clear night, **3** Drizzly night. **J** journal. **Backspace** leaves.

## Preconditions

- The thing must be enabled, under the middle of the view, and within its range (3.2 to 3.8 m).
- Nothing else is required to enter. There is no companion, hearts level, time-of-day or save condition.
- "Read the star map" starts disabled until the orrery is solved.
- While seated or lying you cannot aim at anything else (E gets you up).

## Steps (numbered)

Arrival: you stand at the west side facing east, always in **Day lesson**. A 7 s card reads the room intro. Sound: small fire, distant sea and faint wind loops; wooden footsteps; now and then a rafter creak or a wind gust (an owl only in Clear night). Music is "Wrenhaven, Quietly" by day and "Lantern Light" at night or in drizzle. No person or animal is in the room (see Variations).

The list below is in a natural order; apart from the star map, nothing forces an order. All words are cards on screen; nobody speaks.

1. **Open the dome slot** (lever, east; about 3.1 s). The shutters slide, the lever moves, a slowed drawer sound plays and a card says the telescope swings to meet the sky. The telescope tilts from near level (8°) to the slot over about 2.6 s. Using it again closes the slot.
2. **Turn the dome crank** (about 3.8 s). The dome turns a quarter turn, the wheel spins, chair creak plus beam creak, card "The crank bites...". The telescope follows the slot round. It repeats without limit.
3. **Look through the telescope.** The camera jumps to the eyepiece at once: field of view 14 (normally 70), a black round mask, the telescope hidden, stars drawn 2.4 times larger and the moon 4 times larger. A slowed-pitch-up drawer sound and a 4.5 s card. The mouse (or right stick) nudges the tube up to ±9° sideways and ±7° up or down. A bottom line shows azimuth and altitude, then:
   - slot less than half open: "Only copper. Open the dome slot to see the sky."
   - within 5° of the moon: "The Moon, a shy old crescent."
   - by day within 6° of the sun: the "Do not stare" warning with Juniper's smoked lens
   - within 7° of a constellation star: "In view: <name>", or "Tonight's guide: the Heron"
   - E, Enter, Esc or Backspace looks away. Nudges are kept for the rest of the visit.
4. **Turn the orrery's dial** (1.2 s a click). It starts on the Teacup and cycles Owl, Wren, **Heron**, Kettle, Lantern, Teacup. Each click has a high drawer sound and "Click. The dial turns to ...".
5. **Solve it:** the third click lands on the Heron (4.8 s). Wick and clock sounds at 0.6 s; the chart by the wall unrolls; at about 4.2 s the "Secret found" card (6 s) and a second wick sound. The planet arms stop and swing into one line. "Read the star map" turns on. In night or drizzle faint constellation lines appear in the sky.
6. **Read the star map:** one page, "The hidden chart", with a riddle about the Heron, the sea and the Wren's door.
7. **Read the observing log** (chart table): page-turn sound, one page naming tonight's pattern (the Heron, north, about 57°), the other five, and the hint to set the orrery.
8. **Read the chalkboard:** one page, "Lesson Three", signed Juniper Wren. No sound.
9. **Three gold-leaf charts** on the wall: one page each, naming two constellations and a pencilled extra star.
10. **Cushion nest.** First E spreads the cushions (2 s, pillow sound, card). Next E, "Lie back in the nest and watch the sky": a 1.7 s camera glide down to lying, looking up, blanket sound, card. Mouse look stays free.
11. **Window seats** (two): "Sit on the window seat and stargaze" and "...under the quilt". A 1.6 s glide to sit, blanket sound, one card each. This is only a seat with a view; there is no stargazing scene here.
12. **Chart table stool** and **velvet armchair by the stove:** same kind of 1.6 s sit with its own card.
13. **Put the kettle on:** kettle whistle and log settle sounds, a card about finding two cups; the steam thickens. No cup, drinking or second person follows. By the recorded data the thicker steam then stays (a later use only repeats sound and card).
14. **Oak door:** door swings (1.2 s, creak) and returns you to the circle room.

Always running: the sky turns very slowly, the six planets circle (until solved), the stove and lamp flames waver (paused while any use is playing), and in Drizzly night fine rain streaks fall through the slot, only as far as it is open.

## What the player can choose

- Which things to use and in what order; the mood (1/2/3, also while seated).
- Slot open or shut, dome direction (four quarter turns), eyepiece nudges, dial position.
- Pages close with E, Enter, Esc or J; arrows or A/D or a left click turn pages (these pages are all single, so a click closes).
- There are no dialogue menus.

## How it ends or is left

- **Eyepiece:** E / Enter / Esc / Backspace releases it. Backspace here only looks away.
- **Seat or nest:** E, Esc, or a movement key (after 0.5 s) gets you up; labels go back so the next use sits you down again. The nest stays spread.
- **Page:** E / Enter / Esc / J closes it.
- **Esc otherwise** opens the settings screen (`settings_menu.gd`); the room keeps running but hears no keys. The controller's Start opens it at any time. M mutes.
- **Backspace** (when not in a page or eyepiece) or the oak door changes scene to the circle room. There is no goodbye and no confirmation.
- A running use cannot be cancelled except by leaving, or by getting up from a seat. The same thing cannot be restarted while it plays.

## Variations

- **Who:** only the player. Bartleby the owl is assigned to this room in `data/residents.json` with `ready: false`, so he is held and not placed (residents are shelved). Companions do not appear.
- **First time vs later:** journal lines and found secrets are saved to `user://wings.json` (not during checks). The room's physical state is not: on every entry the slot is shut, the dome faces its start, the dial is on the Teacup, cushions are heaped and the star map is locked. Solving again shows the secret card again; the count and journal do not double.
- **Time of day:** chosen only by the mood keys; it is not taken from the circle room's clock or weather.
  - Day: bright, blue sky and cloud outside, sun message available.
  - Night: lamps up, owl calls possible, constellation lines if solved.
  - Drizzle: as night, plus slate-roof rain loop and streaks in the slot.
- **Hearts level:** none. **Random:** only sound variant choice, footstep pitch and the timing of the now-and-then sounds.

## Implementation

- [wing_observatory.gd](../../../godot/CircleRoom/scripts/wing_observatory.gd): `setup` (finds lever and telescope by label), `used`, `secret`, `mood`, `_look_through`, `release`, `nudge`, `_big_stars`, `slot_point`, `_process` (slot, telescope aim, fork, orrery alignment, constellation lines), `_drizzle`, `_eye`, `check`.
- [wing.gd](../../../godot/CircleRoom/scripts/wing.gd): `_ready`, `use`, `_step_play`, `_track`, `_event`, `set_mood`, `read` / `turn` / `close_page`, `_recall` / `_remember`, `open_journal`, `go` / `leave`, `sfx`, `AMBIENT`, `STEPS`, `EXITS`.
- [wing_walk.gd](../../../godot/CircleRoom/scripts/wing_walk.gd): `_key`, `_unhandled_input`, `follow`, `stand`, `_ride_camera`, `_look_ray`, `usable`.
- [wing_mend.gd](../../../godot/CircleRoom/scripts/wing_mend.gd): `_observatory`, `_orrery`, `_telescope` (raised pivot and fork), `_still`, `outside` (sky, cloud and sea per mood).
- [observatory.json](../../../godot/CircleRoom/model/wings/observatory.json): `ix` (17 things with recorded steps), `moods`, `named`, `spins`, `sways`.
- Also: [room_air.gd](../../../godot/CircleRoom/scripts/room_air.gd) `EVENTS`, [music.gd](../../../godot/CircleRoom/scripts/music.gd) `_wing_mood`, [wing_door.gd](../../../godot/CircleRoom/scripts/wing_door.gd), [castle.gd](../../../godot/CircleRoom/scripts/castle.gd) `enter` / `go` (observatory's door is not "live", so it uses `EXITS`), [pad.gd](../../../godot/CircleRoom/scripts/pad.gd), [residents.gd](../../../godot/CircleRoom/scripts/residents.gd).
- The constellation names and positions are the `CONS` table in `wing_observatory.gd`: Heron, Kettle, Lantern, Teacup, Owl, Wren.

## Line pools

- No random line pools. All cards and pages are fixed text inside `model/wings/observatory.json` (`ix[].steps[].events`, `moods[].toast`, `intro`), generated from the web room. Eyepiece lines are built in `_eye`.
- 17 things; pages: star map, log, chalkboard, three gold charts. Short example: "The crank bites. Far overhead the whole dome turns, grinding on its rail."
- `data/residents.json`, Bartleby: 36 lines, unused here while he is held.

## Checks that cover it

- [wing_check.gd](../../../godot/CircleRoom/scripts/wing_check.gd) `_ready` (run on the observatory scene with `--wingtest`): walking and walls; each offered thing can be looked at and used with E; pages close; "looking away" leaves the eyepiece; seats sit and walking gets up; mood keys; controller sticks; Esc closes a page then opens and closes settings; M mutes; the door or Backspace leads out; journal and secrets are remembered.
- `wing_observatory.gd` `check`: the telescope swings above 30° to the open slot; the eyepiece shows the sky (not "Only copper"); nudging moves the tube; E leaves and restores the view; drizzle streaks show. It calls `room.use` directly, so it does not test whether the telescope is still offered to the player.
- `wing_check.gd` `clips` (`--wingcliptest`): clipping and traps; two moving parts (orrery dial, chart roll) are listed as known and intended.
- [audio_check.gd](../../../godot/CircleRoom/scripts/audio_check.gd): only this room has roof rain, it has floor sounds, M works, its now-and-then sounds are heard, and sound carries correctly through a door from it.
- No check found that asserts the orrery solution specifically (dial reaching the Heron unlocks the map and aligns the planets), the eyepiece's constellation, moon or sun text, or the kettle steam. The general "use everything" pass may trigger some of these without asserting them.

## Differences from the web version

Compared: `web/towers/observatory.js` (with a few lines of `web/towers/kit.js` for secrets and Esc). `web/observatory/index.html` was only listed; web audio engine, web journal behaviour and visual look were not compared.

- Cards, pages and dial order match (Godot's are exported from the web room).
- Web has a "Leave the eyepiece" button and drag to nudge. Godot uses mouse movement and keys; its start card still says "Drag ... or the button".
- Web re-offers the telescope after looking away. Godot appears not to (see below).
- Web kettle steam is strong for 5 s then settles; Godot's recorded step has no return.
- Web saves secrets in browser storage and does not re-announce a known one; Godot re-announces on a re-solve.
- Godot changes for clipping and looks: telescope pivot raised 20 cm with turning cheeks and slimmer pillar, each planet at its own height, nest edge and lying eye raised, lever and dome leaves nudged, painted sky, cloud and sea outside.
- Godot adds the settings screen, controller mapping and remembered journal file.

## Unfinished, suspect or unverified

- **Suspect, likely serious:** using the telescope once seems to disable it for the rest of the visit. Its recorded step carries `enabled: {"1": false}` (the web hid the telescope while at the eyepiece), `_step_play` applies that, and neither `release` nor the lever turns it back on. This also hits a player who looks with the slot still shut.
- **Suspect:** looking away within the first 0.7 s may leave the telescope invisible (and the moon enlarged), because the recorded tracks keep running after `release` has restored them.
- The solved orrery and unlocked star map are not restored on re-entry although the secret is (`wing_observatory.gd` has no `recalled`).
- The eyepiece start card mentions dragging and a button that do not exist in Godot.
- The window seat, nest and kettle cards speak of room for two, shoulder to shoulder and two cups, but nobody can join. Whether that is wanted here is a design matter.
- No pad button for the mood keys or the journal.
- Not determined: where you stand in the circle room after leaving, and how any of this looks or sounds in the running game.
