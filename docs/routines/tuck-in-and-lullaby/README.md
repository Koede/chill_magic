# Tuck-in and lullaby

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

All characters are adults. The routine is affectionate, never sexual.

## How it starts (place, key, menu choice)

- Place: the bed in the circle room. First get in: stand within 2.3 m (across the floor) of the bed, face it, and press E or Enter on "get into bed". Not from up the ladder. Another usable thing under your view can take the prompt instead.
- Getting in: the screen dims (0.75 s), you are put on the pillow, both companions lie beside you with a hand over the quilt, and the screen clears. They usually start a short "getting in" exchange.
- In bed, press E or Enter ("E   be with them") to open the bed menu.
- Menu choice: "Ask to be tucked in", the 6th of 10 entries (key 6, or W/S or arrows then E, or click).

## Preconditions

- You are in bed and no moment is already playing.
- No hearts level, time of day or earlier action is required. It can be asked again while already tucked.

## Steps (numbered, in order)

Camera: the tuck-in sets no camera of its own. Your view stays on the pillow, and you can still turn your head with the mouse. The companions stay lying; their hands carry on with whatever stroke or resting hold was last chosen. Nobody gets a new pose or expression. Each line shows at the bottom with her mouth moving and her soft note "voice"; it lasts 1.2 s plus 0.045 s per character.

1. The tuck is noted for a later greeting (`noted("tuck")`) and you are marked as tucked.
2. Lights, all at once: the lantern part is switched off (the lanterns are hauled up over 2.6 s), every candle is sent out, and a blanket rustle plays. What was lit is remembered. The screen starts darkening to a 45 % dusk overlay.
3. "Lamps down" exchange: Elenwë then Juniper (one variant, about 7.5 s).
4. Elenwë's fixed tuck line (`say.elenwe.tuck[0]`), about 4.7 s.
5. A second rustle. Juniper's fixed tuck line (`say.juniper.tuck[0]`), about 4 s.
6. One of the two, picked at random, adds a `tuckIn` line.
7. The music box lullaby starts (`audio/music_box_lullaby.ogg`, about 37 s, import set not to loop). The soundtrack dips under it. 1.5 s.
8. Juniper hums ("♪ mm-hm, mm-hmm, mm…", 4 s). Your eyelids close to 0.35. Elenwë hums ("♪ mm… hm-hmm…", 4 s). Eyelids to 0.6. 2 s.
9. A sung or spoken lullaby, one of two at 50 % each:
   - Duet: 2 intro lines, 8 sung lines, 2 closing lines (about 35 s).
   - Solo, by a random one of them (may differ from step 6): 1 intro line, verses 1, 2 and 8 of 8, 1 closing line (about 18 s).
10. A choice with no title: "Sleep until morning" or "Stay awake a little longer". The lullaby music stops once you answer.

Up to the choice this is roughly 50 s (solo) to 65 s (duet) if nothing is hurried.

### Sleep ("goodnight")

Reached from step 10, from the bed menu's "Sleep until morning", or from nodding off during Elenwë's reading.

1. Goodnight: 70 % one `goodnight` line from a random companion, 30 % a two-line "last words" exchange. The tucked mark is cleared.
2. Screen to black and eyes fully shut. 3.2 s.
3. Candles and lanterns are put out (rustle) and the memory of what was lit is dropped, so they stay out. Music stops. The night count goes up by one. The sky script sees this and sets dawn with drizzle.
4. 2.6 s, the dusk lifts, eyes half open, 1.2 s, fully open.
5. Juniper's `morning` line, then Elenwë's.
6. Each gets a fondness award of 2 (after the halving and daily cap in `gain`, at most 1 point each). A hearts level-up line plays if earned.
7. On night 3, 7, 14, 30, 50 or 100, one of them says the `keep.nights` line.
8. You are still in bed, view back at rest.

## What the player can choose

- At step 10: sleep, or stay awake.
- E or Enter during any line or timed wait cuts that one short.
- Mouse look throughout; walking is not possible.

## How it ends or is left (including Esc / interrupting)

- Stay awake (or Esc at that choice): eyes open, dusk lifts, you remain in bed. The lanterns and candles stay out and you stay marked as tucked.
- "Get up" from the bed menu: behind a dim, lanterns and candles return to how they were before the first tuck-in, everyone goes home, and you stand where you were. If you slept first, nothing is relit.
- Tapping Esc during a line does nothing (the settings menu does not open mid-moment on the keyboard). Holding it shows "Keep holding Esc to leave" and at 0.8 s leaves: lines and waits return at once, the screen darkens to 0.75, and the choice answers itself with nothing, which counts as stay awake. Leaving does not get you out of bed.
- Leaving does not abort the function. The remaining steps run through almost instantly; the music may be started again and is stopped at once. The lights stay out.
- Held Esc during sleep: the night is still counted and the awards still given.
- In bed with no moment running, Esc opens the settings menu.

## Variations (who, first time vs later, time of day, hearts level, random branches)

- No first-time version. Steps 4 and 5 always use the same two lines.
- Random: speaker for `tuckIn`, duet or solo, solo singer, intro and closing line, goodnight form and speaker.
- Hearts: some `tuckIn`, `goodnight` and `morning` lines are gated (Elenwë from level 3 or 5, Juniper from 2, 3 or 5). `{you}` and `{pet}` become your name or a pet name by level (`{pet}` is always a pet name).
- Time of day: the tuck-in itself does not change. Late at night (23:00 to 05:00), a single "let us tuck you in" murmur (`keep.late`) can come after 70 s idle in bed, only if not already tucked.
- While tucked, bed small talk may use the "sleepy" duet. Idle murmurs and the rare spontaneous bed kiss carry on.
- Next arrival: after a sleep, a `keep.slept` or `keep.sleptOnce` remark; after a tuck-in without sleep, possibly the `recall.tuck` line.
- No hearts are given for the tuck-in itself.

## Implementation (files and functions)

Inheritance: [together.gd](../../../godot/CircleRoom/scripts/together.gd) <- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd) <- [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd) <- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd), which is the one the room loads.

- `together.gd`: `get_into_bed`, `bed_menu`, `tuck_in` (the body), `lights_out`, `lights_back`, `sleep`, `get_up`, `caress`, `line`, `wait`, `choose`, `leave_moment`, `_watch_leave`, `_input`, `_end`, `_process` (bed murmur and kiss timers).
- `together_more.gd`: `tuck_in` (adds `noted`), `sleep` (sets the `slept` flag).
- `together_words.gd`: `sleep` (night milestones), `fond`, `gain`, `pick`, `fits`, `fill`.
- `together_chatter.gd`: `tuck_in` (sets `tucked`), `tuck_extra` (stages `lamps`, `tucked`, `lullaby`, `goodnight`), `_beats`, `get_up`, `get_into_bed`, `_bedtime_talk`, `bed_murmur`, `line` (voice).
- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `_look` ("bed"), `use`, `_unhandled_input`, `_directed`.
- [room.gd](../../../godot/CircleRoom/scripts/room.gd): `flip`, `_pose`; [room_fire.gd](../../../godot/CircleRoom/scripts/room_fire.gd): candles.
- [sky.gd](../../../godot/CircleRoom/scripts/sky.gd): `_company` (morning weather). [music.gd](../../../godot/CircleRoom/scripts/music.gd): `tune_of_the_room`, `mood`. [voice.gd](../../../godot/CircleRoom/scripts/voice.gd).

## Line pools (data file and key; how many entries)

All in [together.json](../../../godot/CircleRoom/data/together.json).

| Key | Entries |
| --- | --- |
| `duo.bedtime.gettingIn` | 2 exchanges of 2 lines |
| `duo.bedtime.lampsDown` | 1 exchange of 2 lines |
| `say.<who>.tuck` | 2 each; only the first is used |
| `extra.<who>.tuckIn` | 10 each, e.g. "Let me do the corners..." (start of a longer line) |
| `extra.<who>.lullaby` | intro 3, verses 8, after 3 each |
| `duo.bedtime.lullabyDuet` | intro 2, lines 8, after 2 |
| `extra.<who>.goodnight` | 7 each |
| `duo.bedtime.last` | 1 exchange of 2 lines |
| `say.<who>.morning` | 8 each |
| `keep.nights.<who>`, `keep.late.<who>`, `recall.tuck.<who>` | 1 each |

The two hummed lines in step 8 are written in `together.gd`, not in the data.

## Checks that cover it

- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd) `waltz` (`--feature=waltz`): tuck-in switches the lantern part off, sends every candle out and rustles; getting up restores both; sleeping puts them out with a rustle. Its `bed` feature checks that getting in, the menu, a tuck-in and getting up play through; `menu` checks the bed menu fits the screen.
- [dialogue_check.gd](../../../godot/CircleRoom/scripts/dialogue_check.gd) (`--dialoguetest`): the getting-in talk is heard; each of the four `tuck_extra` stages and a full tuck-in (stay awake) play through; the third night is counted aloud. The per-stage "something is said" assertion only tests that anything was heard.
- [bed_check.gd](../../../godot/CircleRoom/scripts/bed_check.gd) (`--bedtest`, `--camtest`): runs tuck-in (and in the camera run, sleep) from the menu and watches the bed camera for jumps.
- [clip_check.gd](../../../godot/CircleRoom/scripts/clip_check.gd) and [spin_check.gd](../../../godot/CircleRoom/scripts/spin_check.gd): play tuck-in and sleep while measuring bodies and clipping.
- [outside_check.gd](../../../godot/CircleRoom/scripts/outside_check.gd): a higher night count gives dawn with drizzle.
- [extras_check.gd](../../../godot/CircleRoom/scripts/extras_check.gd): the lullaby file name routes to the Music bus.
- No check found for the lantern brightness, the lullaby music lasting through the scene, or leaving a tuck-in with held Esc.

## Differences from the web version

Compared: `tuckIn`, `sleep`, `bedMenu`, `bedMind`, `music`, `settle` and the dim and lantern lines in [playable.html](../../../web/bedroom/playable.html). `classic.html` was not compared in detail.

- The web tuck-in has only the two fixed tuck lines and the two hums. The lamps exchange, `tuckIn` line, sung lullaby, goodnight and last words are said in Godot only (the web loads such pools but a search found no use of them in `playable.html`).
- Web lullaby: the room's waltz synthesised an octave down and slower (about 31 s). Godot plays a recorded file.
- Web dims the room's own lights (sconces, lanterns, bulbs) and slides the covered bodies' mound 5 cm. Godot lays a 45 % dark overlay on the screen and moves no bedding.
- Web turns the lamps off first and the candles after the two tuck lines; Godot does both at once.
- While tucked, the web stops spontaneous bed kisses and spaces murmurs 1.8 times further apart. Godot does neither.
- Web leave: the tuck-in and sleep return early (no night counted) and you get up. Godot runs to the end and leaves you in bed.
- Both give dawn with drizzle after sleep, and the same night milestones.

## Unfinished, suspect or unverified

- "Lights out" may barely darken the room: `flip("lamps")` only moves the lanterns up, and no code found lowers their light energy (`room.gd` `_process` keeps it at full with flicker). The web lowers it. Candle light does go out. Needs a look in the running game.
- On the duet branch, steps 8 and 9 outlast the 37 s music file by roughly 9 s, so the tune ends and the soundtrack comes back up mid-lullaby (computed from line lengths, not heard).
- Order reads oddly: both hum first, then an intro line announces that someone is about to sing or hum.
- The solo lullaby never uses verses 3 to 7. The second `say.<who>.tuck` line is never used.
- There is no visible tucking: no hand reaches to pull the quilt and the quilt does not move.
- Spontaneous bed kisses can still happen after "Stay awake".
- Not checked: what is saved if the game is closed while tucked in with the lights out.
- The design bible mentions a bedroom music box that plays a lullaby at bedtime; whether that is meant to be this tune or the physical box is not determined.
