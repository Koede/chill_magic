# Sleep until morning

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

All characters are adults. The scene is affectionate, never sexual.

## How it starts (place, key, menu choice)

- Circle room only. Look at the bed from close by and press E ("get into bed").
- In bed, press E or Enter ("E   be with them") to open the bed menu. Three choices lead to sleep:
  - **9  Sleep until morning** goes straight to sleep.
  - **6  Ask to be tucked in** plays the tuck-in, which ends by asking "Sleep until morning" or "Stay awake a little longer".
  - **7  Ask Elenwë to read to you**, then answer "(say nothing; you are nearly asleep)" after a tale.
- Menu keys: number keys, W/S or arrows with E/Enter, or the mouse. A controller sends the same keys.

## Preconditions

- You are in bed and no other moment is playing.
- No hearts level, time of day or weather requirement.
- Getting into bed: the screen goes dark, you are placed on the pillow, the walking-time bedclothes are swapped for the bed linen, both women lie beside you with a hand on the quilt, and "follow me" is switched off. In normal play they then have a short "getting in" exchange and one remark about the bed.

## Steps

### A. Tuck-in (only through menu choice 6)

1. All at once: the lamps flip off, every candle is put out, a blanket rustle plays and the screen dims to 45%. What was lit is remembered. The stove is not touched.
2. "Lamps" exchange: the one two-woman script in `duo.bedtime.lampsDown`.
3. Elenwë says her first `tuck` line. Rustle. Juniper says hers. Both are always the same line.
4. "Tucked": one of the two (random) says a `tuckIn` line.
5. The music box lullaby starts (`music_box_lullaby.ogg`, about 37 s, not looped). After 1.5 s Juniper hums (4 s) and your eyelids drop to 0.35. Elenwë hums (4 s) and they drop to 0.6. Pause of 2 s.
6. "Lullaby", 50/50: either the full duet (intro, lines, after), or one woman's intro, three verses (first, second, last) and closing line.
7. Menu: **Sleep until morning** / **Stay awake a little longer**. The music stops after either answer.
   - Stay awake: eyelids open and the dimming clears. Lamps and candles stay out until you get up.

### B. Reading (only through menu choice 7)

Elenwë reads a tale while the view takes a faint rose tint and the eyelids droop. If you answer "say nothing", the eyelids go to 0.7, she says an `asleep` line, gains hearts, and sleep (C) begins.

### C. Sleep

Lines show as subtitles with her mouth moving and her small synthesised voice. E or Enter hurries the current line or pause. A normal line lasts about 1.2 s plus 0.045 s per character.

1. "Goodnight": 30% of the time a short two-woman exchange (`duo.bedtime.last`), otherwise one woman (random) says a `goodnight` line.
2. The screen fades to black (about 0.6 s) and the eyelids close. Wait 3.2 s.
3. In the dark: lamps and candles are put out with a rustle. The memory of what was lit is thrown away, so nothing relights later. Any music from `together` is stopped. The nights count goes up by one.
4. The sky notices the new night and sets the hour to dawn (06:30) and the weather to drizzle. No one remarks on this as a change. The picture and sound ease across over a few seconds.
5. After 2.6 s the dimming lifts and the eyelids open halfway; 1.2 s later they open fully.
6. Juniper says a `morning` line, then Elenwë says one.
7. Each gains hearts (worth 2, which becomes 1 point, limited to 8 points a day each). Hearts float up if the head is in front of you, and her face blushes. If a heart fills, she says that level's line.
8. If the nights count is now 3, 7, 14, 30, 50 or 100, one of them (random) says the milestone line with the number.

Camera and poses: sleep gives no new camera or pose direction. You stay on the pillow with whatever view you had; both stay lying beside you with a hand on the quilt. Neither closes her eyes or acts waking up.

## What the player can choose

- Which of the three routes to take.
- At the end of a tuck-in: sleep or stay awake.
- During reading: "Still here", "Barely", "Read me another", or "say nothing" (the only one that sleeps).
- There is no confirmation for menu choice 9 and no choice during the morning.

## How it ends or is left (including Esc / interrupting)

- Normal end: you are still in bed, eyes open, view at rest. Choose "Get up" (0) to leave; you return to where you stood. After a sleep the lights stay out. After "stay awake", getting up restores the lamps and candles.
- In the closing menu of the tuck-in, Esc closes it with no answer, which counts as stay awake.
- Holding Esc for 0.8 s during any playing part leaves the moment: a "Keep holding Esc to leave" hint, a darkened screen, remaining lines and waits skipped.
  - During the tuck-in, the final question answers itself with nothing, so you stay awake.
  - During sleep, **the night still happens**: all state changes in `sleep()` run, including the night count, the dawn, the saved "slept" flag and the heart points. Only the words and waits are skipped.
- A short Esc press during a moment does nothing. When you are lying idle in bed, Esc opens the settings screen; the room is not paused behind it.
- T, R and H (hour, rain, clock) are ignored while in bed.

## Variations

- **Who:** goodnight, tuck-in, one-woman lullaby and milestone lines pick a woman at random. Morning order is always Juniper then Elenwë.
- **Hearts:** some morning lines are gated (one Elenwë line needs level 3 or more, one needs 5; one Juniper line needs 2 or more, one needs 5). Pet names filled into lines follow the heart level.
- **First or later:** there is no special first night. Milestone lines come at the counts listed above. Lines do not repeat until their pool is used up.
- **Time of day:** the routine itself is the same at any hour, and always ends at in-game dawn, even if the clock is held. Related small talk uses your real clock: after 70 s in bed late at night (23:00 to 05:00), once per time in bed and not after a tuck-in, one of them suggests sleeping.
- **After a tuck-in:** a "tucked" mark makes bedtime banter of the "sleepy" kind eligible. It is cleared by the goodnight stage or by getting up, so it stays set after "stay awake".

## What changes and is saved

| What | Where |
| --- | --- |
| Nights count (+1) | `user://together.json` |
| "Slept" time stamp (set as sleep begins) | `user://together.json`, `flags.slept` |
| Last thing done = "tuck" (tuck-in only, set as it starts) | `user://together.json`, `flags.did`, `flags.didAt` |
| Heart points and daily total | `user://together.json` |
| Hour, rain, whether time runs, lamps, candles, stove | `user://room.cfg` (every 10 s and on leaving) |

On a later greeting after six hours or more away, one of them may mention it once: `keep.slept` if the sleep was under 20 hours ago, `keep.sleptOnce` otherwise. A visit under six hours later returns before this, so the flag waits. The tuck-in has its own later remark (`recall.tuck`, "did you sleep well"), which can play even if you chose to stay awake. Self-checks do not read or write these files.

## Implementation

Run-time script is `together_chatter.gd`, which extends `together_words.gd`, then `together_more.gd`, then `together.gd`.

- [together.gd](../../../godot/CircleRoom/scripts/together.gd): `get_into_bed`, `get_up`, `bed_menu`, `read_aloud`, `tuck_in`, `sleep`, `lights_out`, `lights_back`, `bed_rest`, `bed_murmur`, `_process`, `leave_moment`, `_watch_leave`, `_input`, `wait`, `line`, `choose`.
- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd): `sleep` (time stamp, save), `tuck_in` (`noted`), `keepsake`, `greet`.
- [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd): `sleep` (night milestones, `NIGHTS`), `fond`, `gain`, `pick`, `fits`, `forget`.
- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd): `get_into_bed`, `_bedtime_talk`, `tuck_in`, `tuck_extra`, `get_up`, `read_aloud`, `bed_murmur`, `apt`, `line` (voice).
- [sky.gd](../../../godot/CircleRoom/scripts/sky.gd): `_company` (dawn and drizzle on a new night), `set_tod`, `set_rain`.
- [keep.gd](../../../godot/CircleRoom/scripts/keep.gd): `snapshot`, `restore`.
- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `_look`, `use`, `_unhandled_input`, `_directed`.
- [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd): `_input`, `_unhandled_input`.
- [music.gd](../../../godot/CircleRoom/scripts/music.gd): `mood` (background piece while in bed).

## Line pools

All in `godot/CircleRoom/data/together.json`. Counts are per woman unless noted.

| Key | Entries | Used for |
| --- | --- | --- |
| `say.<who>.tuck` | 2 (only the first is used) | fixed tuck lines |
| `extra.<who>.tuckIn` | 10 | "tucked" stage |
| `duo.bedtime.gettingIn` | 2 scripts | getting into bed |
| `duo.bedtime.lampsDown` | 1 script | lamps stage |
| `duo.bedtime.lullabyDuet` | intro 2, lines 8, after 2 | duet lullaby |
| `extra.<who>.lullaby` | intro 3, verses 8 (3 used), after 3 | solo lullaby |
| `duo.bedtime.last` | 1 script | goodnight, 30% |
| `extra.<who>.goodnight` | 7 | goodnight, 70% |
| `say.<who>.morning` | 8 (some gated) | morning, e.g. "Morning. You hogged the quilt. I let you." |
| `keep.nights.<who>` | 1 template | milestone nights |
| `keep.slept` / `keep.sleptOnce` / `recall.tuck` | 1 each | later greeting |
| `read.asleep` (shared) | 3 | dozing off during a tale |

The two hummed lines are written directly in `tuck_in`.

## Checks that cover it

None was run for this document.

- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd): tuck-in puts out candles and lamps with a rustle; getting up after "stay awake" relights what was lit; sleep leaves them out with a rustle.
- [dialogue_check.gd](../../../godot/CircleRoom/scripts/dialogue_check.gd): each `tuck_extra` stage says something; a tuck-in answered "Stay awake" runs; the third night is counted aloud.
- [outside_check.gd](../../../godot/CircleRoom/scripts/outside_check.gd): raising the night count ends at dawn in drizzle.
- [bed_check.gd](../../../godot/CircleRoom/scripts/bed_check.gd): drives tuck-in, reading and sleep from the bed menu while watching for camera jumps; you can get up afterwards.
- [spin_check.gd](../../../godot/CircleRoom/scripts/spin_check.gd) and [clip_check.gd](../../../godot/CircleRoom/scripts/clip_check.gd): play the tuck-in and sleep for moment pictures and clipping measurement.
- [extras_check.gd](../../../godot/CircleRoom/scripts/extras_check.gd): in bed, the saved position is the spot beside the bed.
- No check found for: the morning lines, the "slept" flag and its later greeting, reading until asleep leading to sleep, or holding Esc during sleep. `scripts/godot` has no sleep test.

## Differences from the web version

Compared by reading `web/bedroom/playable.html`: `tuckIn`, `sleep`, `bedKiss`, `bedMenu` (menu choices), the bed's per-frame block, `settle` (matched lines only) and the end of `readAloud`.

- Web `sleep` stops if you leave during the dark: no night counted, no dawn. Godot completes it.
- Web `sleep` starts straight with the fade; the goodnight line or exchange before it is Godot's addition. The Godot header also says the web page has no moment for the bedtime scripts, goodnights and pack lullabies; those were not found called there.
- Web tuck-in dims fully, shifts the quilt mounds, and puts candles out after the two tuck lines. Godot puts them out at once, dims to 45% and moves no quilt.
- Web "Stay awake" only opens the eyes; the room stays dimmed and tucked. Godot clears the dimming.
- Web, while tucked, stops the occasional spontaneous bed kiss and spaces whispers further apart. Godot does neither.
- Web restarts the kiss and whisper timers after the morning. Godot does not.
- Web lullaby is a synthesised tune and its waits scale with the tune's length. Godot uses a recording with fixed waits.
- Same in both: dawn and drizzle, Juniper then Elenwë in the morning, 2 hearts-worth each, milestone nights.
- Not compared: web lighting beyond the tuck dimming, voices, saving details, and `web/shared/companions` against `together.json` line by line.

## Unfinished, suspect or unverified

- Holding Esc to leave during sleep still counts the night and gives the rewards (see above).
- Juniper's fixed tuck line is also the first entry of her `tuckIn` pool, so she can say the same sentence twice, back to back apart from the stage between them.
- After waking at dawn you are still in bed, so the background music stays on the "night" piece until you get up.
- The time-in-bed counter is not reset by sleeping, and whispers and the late-night suggestion do not know it is now morning, so bedtime lines can follow the morning greeting.
- Quitting after "stay awake", while the lights are still out, would save them as out; the memory of what was lit is not stored. Not tested.
- When sleep comes from reading, the faint rose tint is only cleared after the whole morning has played.
- No waking animation, closed eyes, tea or other morning activity; the morning is two lines (three on milestones).
- How it looks and sounds, and the real length of the whole sequence, were not verified in the running game.
