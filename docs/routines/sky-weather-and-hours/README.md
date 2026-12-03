# Weather and time of day (T, R, H keys)

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

## How it starts (place, key, menu choice)

- Place: the circle room scene, which includes the kitchen above and the tower hallway beyond the blue door. [room.gd](../../../godot/CircleRoom/scripts/room.gd) creates the `Sky` node at start.
- **T** jumps the hour: night, dawn, golden hour, night.
- **R** steps the rain: drizzle, steady rain, storm, drizzle.
- **H** holds the clock or lets it run.
- The settings screen (Esc) lists the three keys. It has no weather control, and no controller button is bound.
- It also runs on its own: the clock runs by default, and storms make lightning.
- The bath does not create this node. Other rooms have their own hour and weather moods, not covered here.

## Preconditions

- Keys are ignored during a scripted moment (`together.busy`), in bed (`in_bed`) or while a companion choice menu is open.
- The settings screen, the safety message and the text entry box take the keys first, so the sky does not hear them.
- Plain sitting and reading are not in the sky's own block list, so the keys should work then (not tried).
- A new game starts at 22:00, night, steady rain, clock running. A saved visit restores hour, rain and run/held.

## Steps

1. **Key press.** A small cream label near the top left shows the new state ("night", "dawn", "golden hour", "drizzle", "steady rain", "storm", "time flows", "time held"). It lasts 2.5 s and fades over the last second.
2. **T** sets the hour to 22.0 (night), 6.5 (dawn) or 17.5 (golden hour). **R** changes the rain. Choosing storm brings the next lightning within 4 s.
3. **The clock.** While running, one game hour takes 75 s (a day is 30 min). Dawn is the label from about 05:20 to 08:35, "golden hour" from about 09:50 to 18:50 (it covers the whole day), and night otherwise, including a gap from about 08:35 to 09:50 (see Unfinished).
4. **Easing.** Light and rain level slide to their targets over several seconds. Nothing cuts except lightning.
5. **Room light.** Daylight colour and strength and the ambient light follow dawn, gold and rain (rain dims by up to 55 %). The lanterns and bulb string burn down to a quarter by day. The painted roof constellations and the stars over the open roof pale with cloud and daylight.
6. **Windows and outside.** The panes get rain, gold, dawn, lightning and firelight values. The 3D headland behind them takes one of four moods: golden (any golden hour, even in a storm), storm, rain (steady rain, or any dawn), night. It eases between them, with parallax as you walk. It is only drawn while glass is in view or the roof is open; it fades in after about 2.5 s on arrival.
7. **Open roof.** With the roof wound back, a sky dome shows cloud, falling streaks and colour for the hour. Looking up lifts the outside camera above the roof.
8. **Tower hallway and library** read the same gold, dawn, rain level and lightning for their windows and sea view. The kitchen's bay and hearth panes join the list of panes.
9. **Rain sound.** Window and slate loops cross-fade between drizzle, steady and storm recordings. Drawn curtains take 9 dB off the big bay. Opening the roof fades out the slates (where the loop is under that roof) and fades in open-air rain.
10. **Storm.** Wind loops (4 dB louder with the roof open). A gust rattles one window every 18-45 s (first after about 8 s). Lightning flashes every 9-24 s, with a second flash 0.22 s later 60 % of the time. Thunder follows 3-10 s after: near under 5 s, mid under 8 s, far otherwise.
11. **Companion remark.** When the hour label or rain setting changes (by key or by the running clock), one of Elenwë or Juniper (50/50) says a line as a subtitle with their small voice notes and a moving mouth. There is no camera move, walk or pose. Lightning also asks for a remark (Juniper 70 %). For "storm" and "thunder" the speaker's eyes widen for 0.9 s.
12. **Remark limits.** No remark if unasked talk is off, a moment is running, a menu is open, you are in bed, or another remark was made in the last 7 s. A dropped remark is not queued. A remark also pushes the next idle chatter at least 12 s away. If hour and rain change in the same frame, only the hour is remarked on.
13. **Other effects.** The distant owl call is picked only at night ([room_air.gd](../../../godot/CircleRoom/scripts/room_air.gd) `calls`). Idle two-person banter has entries gated on rain, storm, morning (game dawn, or a real-world morning) and night.

## What the player can choose

- The hour, the rain level, and whether time flows.
- Related room controls, not these keys: winding the roof open or shut and drawing the curtains. Each has its own remarks and changes the rain sound.
- Companions offer no menu choice about weather.

## How it ends or is left (including Esc / interrupting)

- Nothing to leave: each key is an instant setting. Esc opens settings as usual; the room is not paused, so weather carries on behind it.
- Remarks are small talk. Starting a moment silences them.
- Sleeping through the night sets dawn and drizzle without a "dawn" or "drizzle" remark (`_company` watches the night count). By reading `together.gd sleep`, the night is still counted if Esc is held during the sleep, so the change should still happen (not verified).
- Hour, rain and run/held are saved every 10 s and on leaving the room ([keep.gd](../../../godot/CircleRoom/scripts/keep.gd)). On return they apply at once, with no remark. The saved hour does not advance while you are away. Checks neither read nor write the file.

## Variations (who, first time vs later, time of day, hearts level, random branches)

- Speaker: random; weighted to Juniper for thunder.
- Line choice: random without repeats until the pool is used up. The picker also honours heart limits on entries that carry them.
- No first-time version.
- Random: flash spacing, double flash, thunder delay, rattle timing and window.
- In bed: no remarks and no keys; the sky itself keeps running.
- The real-world clock (not the game hour) drives "late" idle lines and part of the "morning" banter gate.

## Implementation

- [sky.gd](../../../godot/CircleRoom/scripts/sky.gd): `setup`, `_unhandled_input`, `set_tod`, `set_rain`, `_hour_targets`, `_process`, `_company`, `_remark`, `mood`, `recall`, `snap`, `_room_light`, `_outside`, `_weather_sounds`, `adopt`, `_weather_mix`, `_rattle`, `_clap`.
- `snap` jumps straight to the chosen weather and hour (eases finished, outside faded in). It is used by checks; players never trigger it. Restoring a save uses `recall`.
- [outside.gd](../../../godot/CircleRoom/scripts/outside.gd): `MOODS`, `set_mood`, `_ease`, `_process` (sea, ferry, lighthouse beam, outside rain).
- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd): `noticed`, `murmur`, `part_moved`, `apt`. This is the last class in the chain (together <- together_more <- together_words <- together_chatter).
- [together.gd](../../../godot/CircleRoom/scripts/together.gd) `sleep` adds to `memory.nights`; `together_more.gd` and `together_words.gd` wrap it.
- [bubble_kitchen.gd](../../../godot/CircleRoom/scripts/bubble_kitchen.gd) hands its panes and rain loops to the sky. [castle_run.gd](../../../godot/CircleRoom/scripts/castle_run.gd) `_sea` and [castle_run_library.gd](../../../godot/CircleRoom/scripts/castle_run_library.gd) `weather` read it.
- [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd): key list and input capture.

## Line pools

In `godot/CircleRoom/data/together.json`. Counts are Elenwë / Juniper.

| When | Key | Entries |
|---|---|---|
| Hour to night | `say.<who>.night` | 1 / 1 |
| Hour to dawn | `say.<who>.dawn` | 4 / 4 |
| Hour to golden | `say.<who>.gold` | 6 / 6 |
| Rain to drizzle | `extra.<who>.weather.drizzle` | 5 / 5 |
| Rain to steady | `extra.<who>.weather.rain` | 6 / 6 |
| Rain to storm | `say.<who>.storm` | 8 / 8 |
| Lightning | `say.<who>.thunder` | 2 / 2 |
| Roof open / shut | `say.<who>.sky` / `skyShut` | 2 / 1 each |
| Curtains shut / open | `say.<who>.shut` / `shutOpen` | 1 / 1 each |

Example (Juniper, night): "Night time. Best time. Kettle time."

`duo.banter` has weather-gated entries: rain 1, storm 2, morning 2, night 2. The packs also hold `weather.fog`, `clear`, `snow` and `wind`; no sky state asks for fog, snow or wind (`golden` is merged into `say.gold`).

## Checks that cover it

- [outside_check.gd](../../../godot/CircleRoom/scripts/outside_check.gd) (`--outsidetest`): T, R and H work and the clock runs; a remark on an hour change; a new night gives dawn and drizzle; each of five states sets the expected outside mood; the dome shows with the roof open; golden and night pictures differ (with a window); lanterns burn low by day; the world outside is drawn only when needed; walking moves its eye; the lighthouse beam stays translucent; the golden sky is graded.
- [triggers_check.gd](../../../godot/CircleRoom/scripts/triggers_check.gd) (`--triggerstest`): remarks for storm, thunder, drizzle, steady rain, dawn, golden and night; weather banter gating.
- [audio_check.gd](../../../godot/CircleRoom/scripts/audio_check.gd): storm loops play at windows and roofs on the Ambience bus; slates louder than windows in steady rain; thunder, wind and rattle route to Ambience; levels in the hallway.
- [bubble_check.gd](../../../godot/CircleRoom/scripts/bubble_check.gd): the kitchen roof plays only the matching rain recording.
- [extras_check.gd](../../../godot/CircleRoom/scripts/extras_check.gd) `_room_save`: hour, rain and held clock are saved and restored.
- None found that asserts thunder actually plays or its delay (`claps` is counted "for the checks" but no check reads it), the rattle, the on-screen label, keys being ignored while busy, or the running clock's label changes over a full day. No check was run for this document.

## Differences from the web version

Compared by searching and reading parts of `web/bedroom/playable.html`, `web/shared/ambience.js` and a little of `soundscape.js`.

- Same: rain levels, hour presets, 75 s per hour, dawn/gold curves, room light formulas as far as the lines read, outside mood rule and parallax, dawn and drizzle after sleep.
- Web also has on-screen buttons and keys 1/2/3 for rain. It has no H key (a "time flows" button instead). R is the Godot way to change rain.
- Web remarks on rain only when it becomes a storm. Godot also remarks on drizzle and steady rain.
- Web remarks on lightning half the time; Godot asks every flash (subject to the 7 s limit).
- With recordings loaded, web lightning comes every 14-36 s from `ambience.js`; Godot uses the 9-24 s timing of the web's no-recording fallback.
- Web stargazing first turns the hour to night, with two spoken lines. No `set_tod` call was found in the Godot `together*.gd`, so Godot stargazing leaves the hour alone.
- Web has visible draughts (flames lean, lanterns swing; every 6-16 s in a storm, with the rattle). No equivalent was found in Godot; only the rattle sound.
- Web plays its distant owl only below storm and in darkness; Godot's owl needs only the night label, so it can call in a storm. The web comment also mentions a robin at dawn; none was found in the Godot circle room.
- Not compared: window shader, roof sky shader, outside world geometry against `web/tower/exterior.html`, sound levels, and web saving of the hour (none seen in a quick search).

## Unfinished, suspect or unverified

- **Mid-morning "night".** Between about 08:35 and 09:50 both the dawn and gold weights are under 0.5 (and low around 09:00-09:30). With the clock running, the label falls back to night, the room and lamps darken, a night line can be said and the owl may be picked, for roughly 90 s. The web curves are the same.
- **Dropped remarks.** Pressing T or R within 7 s of any remark gives no line. Choosing storm usually uses the slot, so the first thunder (within 4 s) goes unremarked.
- **Remarks from afar.** `noticed` does not check whether you are in the tower hallway, so storm or clock remarks may subtitle there with no companion near (not verified).
- A golden hour storm shows the golden, dry-mood headland behind rain-covered glass.
- No controller binding for T, R or H.
- All timings, looks and mixes above are unverified in the running game.
