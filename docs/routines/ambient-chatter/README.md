# Idle remarks, duets and noticing you

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

This covers what Elenwë and Juniper say without being asked in the tower room. The code that runs is `together_chatter.gd`, the last class in the chain `together.gd` <- `together_more.gd` <- `together_words.gd` <- `together_chatter.gd` (`room.gd` loads it).

## How it starts (place, key, menu choice)

- Place: the tower room. There is no menu choice; it runs by itself. The library hallway uses the same subtitle for its own walking remarks (see Variations).
- Time passing: idle remarks and duets.
- Standing near one of them, or looking at her: hello and stare.
- Doing something: moving a piece of the room (skylight, shutters, tea, lanterns), lighting a candle or the stove, reading the letter or journal, a change of hour or weather, thunder, the reading bench, puzzle shelf, music box, hidden hatch.
- Touching something that is hers: the kettle, the tea tin, the green book, an already lit candle, the hairpin, the violet.
- Lying in bed: whispers.
- Opening the seashell on the turned shelf, or going down the hidden hatch: goodbye.

## Preconditions

- `ambient` is true. It is false whenever the game runs as a check or in the debug grid (`Slot.testing`).
- Idle, duet, hello and stare: not busy in a moment, no menu open, not in bed, no duet running.
- Noticed events: not busy, no menu, not in bed, and at least 7 s since the last noticed or touched line (`react_in`).
- Touched lines: not busy, no menu, not in bed. They ignore the 7 s gap but restart it.
- Some lines only appear at certain hearts (`data.gates`, checked by `fits` in `together_words.gd`). A duet needs the lower of the two heart levels to reach its `minHearts`.

## Steps (numbered, in order: who does and says what, with camera, poses/faces, sounds, effects, rough timings)

How one unasked line looks and sounds (`murmur`): the words appear all at once as "Name:  line" for 1.6 s + 0.05 s per character. Her mouth moves, and soft synthetic notes play, one for about every third letter (Juniper higher). No words are voiced. The camera does not move, and `murmur` does not turn or pose her. Subtitles get a backing, a colour per speaker, and move to the top of the screen if they would cover a face.

1. **Idle tick.** The first comes about 20 s after the timer starts running, then every 26-48 s. The timer is frozen while busy, in bed, in a menu or during a duet. If a line is still showing when it fires, it just waits.
2. **Duet first.** Each tick calls `duet(false)`. If it says nothing, one of the two (50/50) says an idle line. Between 23:00 and 05:00 real time, 30% of these come from the late-night pool.
3. **Passing it on.** If you typed about an everyday "event" topic, then from 45 s later the next duet chance (idle tick or bed whisper) is the other one saying she has heard. Once per session.
4. **A duet.** The first can start 70-150 s after the first duet chance, then no sooner than 180-360 s after the last. Priority: an "after ..." exchange (kiss, hug, gift, bottle) done in the last 240 s; otherwise 60% of the time one that fits the moment (tea, rain, storm, morning, night, recently read, any bed one); otherwise any that qualifies. Lines play one after another. Where a beat is marked "other" (standing only), the speaker looks at the other woman for that line. No camera move. The same duet is not repeated in a session. If it runs to the end, each gets a small heart gain (`fond` +1, a floating heart, a blush, and a spoken new-heart line if a level is reached).
5. **Hello.** Stay within 1.25 m of one for more than 2.6 s: she says a `hello` line. Her cooldown is then 45 s.
6. **Stare.** Keep her eyes near the middle of the view, within 3 m, for more than 5.5 s: she blushes (it fades by itself) and says a `stare` line. Cooldown 110 s, shared with hello for that woman.
7. **Noticing a change.** One of them remarks; for tea, stove and thunder it is Juniper 70% of the time, otherwise 50/50. On storm and thunder her eyes widen for 0.9 s. The next idle tick is pushed at least 12 s away.
8. **Touching her things.** Kettle (when the first water is poured) and tea tin: Juniper. Green book tipped open, and pressing E on a lit candle: Elenwë. Hairpin or violet picked up: its owner reacts 2.8 s later, after your own "you:" line.
9. **After a long while with one.** The third time in a row you open a talk with the same woman, when that talk closes the other waves you on warmly. Once a session.
10. **In bed.** As you get in, one of the two "getting in" exchanges plays, then one of them adds a line about sleeping on the bed. Whispers: the first is due 5 s after you settle, then every 14-24 s. Each chance is, in order: the very-late "let us tuck you in" line (late hours, after 70 s in bed, not tucked, once); else a bed duet if one is due; else a whisper shown for 5 s. A rare unprompted bed kiss (first after 120-300 s, then 240-540 s) is a separate moment, not covered here. Tuck-in talk and lullaby are part of the bed menu.
11. **Goodbye.** After the shell opens (0.9 s) or the hatch fade clears, the moment is marked busy: 50% a short two-line exchange (2.2 s a line), 50% one woman alone (2.6 s). Late hours use the late pools. Nobody walks or moves the camera. Then the scene changes to the bath.

## What the player can choose

- Nothing for remarks, hellos, stares or duets. You can ignore them, walk off, or start something.
- E talks to a woman as usual; starting a talk or getting into bed clears the current unasked line.
- Settings: subtitle size, effects volume, and M for mute.
- The bottle dares (including the pack's "your turn" Do it / Pass) and the story, leaves and stargazing options live in the same file but are chosen moments, not ambient.

## How it ends or is left (including Esc / interrupting)

- A line clears when its time runs out; the voice stops with it.
- Starting a moment (busy) cuts small talk. A duet stops at the next beat if you start something, open a menu, or get into or out of bed. A stopped duet still counts as heard and gives no hearts.
- Esc while only small talk is showing is not consumed by it: it opens the settings screen. That screen does not pause the room, so lines can continue underneath.
- The safety message calls `hush`, which silences the small talk.
- The goodbye is a busy moment: E hurries a line, and holding Esc leaves the moment (remaining lines are skipped). The caller still changes scene afterwards. If you are busy or in bed when the way out is triggered, the goodbye is skipped.

## Variations (who, first time vs later, time of day, hearts level, random branches)

- Hearts: many idle lines (52 of Elenwë's, 50 of Juniper's) and some whispers are gated; duets need 0-3 hearts from both. Pet names and your own name fill `{you}` and `{pet}`.
- Time: real clock for "late" (23:00-05:00) and "morning" duets; in-game hour and weather for dawn/gold/night remarks and storm, rain, morning and night duets.
- Weather: a change to storm uses `say.storm`; to steady rain or drizzle uses `extra.weather.rain` / `drizzle`. Each lightning flash (every 9-24 s in a storm) asks for a thunder remark.
- Lanterns: switching on uses `say.lamps`; off uses `extra.room.lampOff`.
- Shuffle: `pick` avoids repeats until a pool is used up. The pass-on line, bedtime exchanges and goodbye exchanges are plain random.
- Library hallway: whoever is following you says a line for the stretch you are in, each line once per visit, at least 11 s apart. The room's idle timer is held at 20 s or more while you are past 1.5 m into the hall. Hello, stare and noticed lines are not switched off there by this code.
- The kettle also has fixed Juniper brew lines in `room_cozy.gd` (`BREW_LINES`, shown in the room's other subtitle label).

## Implementation (files and functions, as relative links like ../../godot/CircleRoom/scripts/x.gd with function names; line numbers optional)

- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd): `_process`, `remark`, `_watch_you`, `murmur`, `_hush`, `hush`, `noticed`, `touched`, `part_moved`, `take`, `talk_to` (jealous line), `duets`, `apt`, `duet`, `play_duet`, `_run_duet`, `_did` and its overrides, `bed_murmur`, `_bedtime_talk`, `goodbye`, `held_line`.
- [together.gd](../../../godot/CircleRoom/scripts/together.gd): `_process` (bed timers), `get_into_bed`, `line`, `said`, `hush`, `_watch_leave`, `_input`.
- [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd): `pick`, `fits`, `fill`, `pet`, `fond`, `heard` (sets up the pass-on).
- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd): `day_part`, `flash`, `_look_up`, `greet`, `hold_for_a_round`.
- [voice.gd](../../../godot/CircleRoom/scripts/voice.gd): `speak`, `giggle`, `stop`. [subtitles.gd](../../../godot/CircleRoom/scripts/subtitles.gd): layout and colours.
- Callers: [room.gd](../../../godot/CircleRoom/scripts/room.gd) `flip`; [room_things.gd](../../../godot/CircleRoom/scripts/room_things.gd) `noticed`, `touched`, `read`; [room_fire.gd](../../../godot/CircleRoom/scripts/room_fire.gd) `light_candle`, `light_stove`; [room_cozy.gd](../../../godot/CircleRoom/scripts/room_cozy.gd) bench, shelf, `wind`, `advance`, `open_shell`; [room_nook.gd](../../../godot/CircleRoom/scripts/room_nook.gd) green book, tin, music box, hatch, `_to_bath`; [sky.gd](../../../godot/CircleRoom/scripts/sky.gd) `_company`, `_remark`; [castle_run.gd](../../../godot/CircleRoom/scripts/castle_run.gd) `_remark`.

## Line pools (data file and key; how many entries; at most a short example or two)

All in `data/together.json` (hallway lines for Elenwë are in `data/castle.json`). Counts are Elenwë / Juniper.

| Key | Entries |
|---|---|
| `say.*.idle` | 108 / 107 (example: "This book has a tower in it. Not as nice as ours.") |
| `late.*` | 12 / 12 |
| `say.*.hello`, `say.*.stare` | 4 / 4 each |
| `say.*.storm`, `thunder`, `dawn`, `gold`, `night` | 8, 2, 4, 6, 1 each |
| `say.*.sky`, `skyShut`, `shut`, `shutOpen`, `lamps` | 2, 1, 1, 1, 1 each |
| `say.*.candle`, `stove`, `journal` | 6, 5, 1 each; `tea` 5 / 6; `letter` 2 / 1 |
| `say.*.whisper` | 37 / 34 |
| `keep.late.*` | 1 each |
| `extra.*.weather.rain`, `drizzle` | 6, 5 each |
| `extra.*.room.lampOff`, `musicBox`, `puzzleBox`, `trapdoor`, `sleep` | 3, 3, 3, 2, 4 each |
| `extra.*.room.read` | 5 / 4 |
| `extra.*.reactions` | Elenwë `touchedBooks`, `touchedHairpin`, `pokedCandle`, `handHeld`; Juniper `touchedTea`, `touchedKettle`, `touchedViolet`, `handHeld`; 2 each |
| `extra.*.jealous` | 2 each |
| `extra.juniper.hallway` | `rail`, `arches`, `windows`, 1 each |
| `duo.banter` + `say.banter` | 38 + 5 exchanges |
| `duo.shareFacts.passedOn.*` | 3 / 3 |
| `duo.bedtime.gettingIn` | 2 ways |
| `duo.goodbyes`, `duo.goodbyesLate` | 4, 2 exchanges of 2 lines |
| `extra.*.goodbye`, `goodbyeLate` | 13, 5 each |

`handHeld` is said during a bottle dare when her hand stays in yours.

## Checks that cover it (search the *_check.gd files and scripts/godot; name the check and what it asserts; say plainly if none was found)

None were run for this document.

- [dialogue_check.gd](../../../godot/CircleRoom/scripts/dialogue_check.gd) (`--dialoguetest`): no unfilled placeholders; pool sizes; heart gating; moving the skylight draws a remark; idle remarks come on their own; looking long at each gets a line; pass-on; at least 8 duets with no repeat; "afterKiss" duets offered; bed duet filter; talk on getting into bed; a goodbye is said; the violet reaction; the jealous line once.
- [triggers_check.gd](../../../godot/CircleRoom/scripts/triggers_check.gd) (`--triggerstest`): weather, thunder and hour remarks and the matching duet filters; voice notes and cue pace; lanterns, candle, stove, lit-candle warning; bench, puzzle shelf, music boxes, kettle, green book, tea tin, hidden hatch; hand-held line.
- [outside_check.gd](../../../godot/CircleRoom/scripts/outside_check.gd): a remark on the hour changing.
- [extras_check.gd](../../../godot/CircleRoom/scripts/extras_check.gd) `_subtitles`: backing, speaker colour, size setting, line moves off a face.
- [hallway_check.gd](../../../godot/CircleRoom/scripts/hallway_check.gd): each remarks on the library in her own lines.
- [audio_check.gd](../../../godot/CircleRoom/scripts/audio_check.gd): voice notes and a giggle in the bath (same `voice.gd`).
- None found for: the stand-near hello (separate from the long look), the cooldown lengths, the idle interval, bed whisper timing or the very-late bed line.

## Differences from the web version (name the web files compared; say "not compared" for anything you did not check)

Compared: `web/bedroom/playable.html` (noticing, `bedMind`, duet, pack merge, arrival) and `scripts/godot/extract_together_lines.mjs`. The `web/shared/companions/*.json` files were not compared line by line; `web/bedroom/classic.html` was not compared.

- Same: idle interval 26-48 s, 30% late lines, hello and stare thresholds and cooldowns, 7 s reaction gap, duet timing and choice rules.
- Arrival: the web sets a 40 s hello cooldown for both after the greeting (30 s after another moment near line 2163). Godot sets none after either.
- Web gives the speaker "attention" toward you for a few seconds; Godot's `murmur` does not.
- Web letter and journal lean to Elenwë (60%); Godot is 50/50.
- Web also reacts to the bed part (`say.bed`) and trapdoor (`say.trap`). Godot never calls either.
- Web only remarks on storm among weather changes; Godot adds rain and drizzle.
- Web thunder remarks on half of flashes; Godot asks on every flash.
- Web bed whispers wait for the current line, alternate speakers, run every 12-24 s and slow by 1.8x when tucked in. Godot picks at random every 14-24 s, with no wait and no tucked slowdown.
- Web types lines out letter by letter beside her head; Godot shows the whole line low on the screen.
- Web duet playback passes no "look at the other" flag; Godot adds it.
- Web queues the new-heart line until nobody is talking; Godot says it at once from `fond`.
- Goodbyes and the "you touched that" lines have no moment on the web page (per the header comment in `together_chatter.gd`; the page's pack merge uses only the kiss, hug, pat and dance reactions).

## Unfinished, suspect or unverified

- Bed whispers do not check `talking`, so one can replace a line still showing, such as the getting-in "sleep" line or the very-late line.
- No hello cooldown after the arrival greeting, so a hello may follow it within about 3 s if you stay close. The near and look timers are also not reset by a moment, so a hello or stare can fire right as one ends.
- Noticed and touched lines (and the delayed hairpin/violet reaction) do not check for a running duet, so they can replace a duet line mid-exchange.
- The new-heart line after a duet uses `line`, which does not set `talking`; an idle, hello or noticed line could overwrite it, or be cleared when it ends.
- `say.bed` and `say.trap` are never drawn through `noticed` (`say.whisper` was built from the bed lines; the hatch uses `extra.room.trapdoor`). `extra.weather` fog, clear, snow and wind, and `duo.shareFacts.reply` and `duo.jealousFree`, have no use found in the circle-room scripts searched.
- A hug started with G (`hug_greet`) does not go through `hug`, so it does not unlock the "afterHug" duet.
- The bath scene's own talk was not examined.
