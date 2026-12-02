# Wynn the ghost: floating, laughing, humming, answering
> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

Wynn is an adult, a gentle ghost archivist, and the bath's second attendant. She is affectionate, never sexual, and stays dressed in solid clothing.

## How it starts (place, key, menu choice)
- Place: the Lantern Bath (`scenes/bath.tscn`). From the circle room you get there by the brass-fish panel (`room_nook.gd` `_den` then `_to_bath`) or the seashell, "open the seashell" (`room_cozy.gd` `open_shell`). A saved game made in the bath reopens there (`keep.gd`).
- No key starts the ghost behaviour. `bath.gd` `_ready` adds the `Ghost` node to her figure when the second attendant is `wynn` (the default), and it runs every frame while the bath is open.
- Things that make her react: "talk to Wynn" (E, within 2.6 m, not while seated), the wash (step down into the bath, then E for each part), the basin, the mirror wipe, the splash offers, and the herb tray ("sit down to the herb tray").

## Preconditions
- The second attendant is Wynn. With `--second=maren` there is no ghost, no bubble cloud and no recorded wash.
- Her figure has a skeleton (otherwise the ghost script switches itself off).
- The recorded wash also needs `data/bath_take.json` and `model/LBTake.glb` (`bath_take.gd` `available`).

## Steps
These are layers that run together rather than one script.

1. **Entering the room.** She stands at her idle spot by the basins. `_dress` swaps in the ghost shader: pale blue skin with inner light and rim light, blue hair, a solid deep blue dress, shorts underneath, eyes a little brighter. The only see-through surface is bare leg below the knee, which breaks into mist. Her meshes cast no shadows.
2. **Effects.** A mist trail, drifting motes, a small blue light at her chest (which does not light her own meshes), and a separate cloud of 220 rainbow bubbles from knees to waist (`bath_water.gd` `attach_wynn`). Over the tub, the mist flattens and spreads on the water.
3. **Floating at rest** (`_float`, `_dangle`, `_trail`). When her pose is `stand` or `glide`, she is not at the pipe and no recording is playing:
   - her model sits 0.1 m higher, sways very slightly and bobs;
   - her legs hang with pointed toes and swing out of step, and her arms drift a little from her sides;
   - hair, sleeves and skirt drift. The skirt drift and the dangle fade in or out over about 0.7 s.
   `bath_folk.gd` adds its own hover and a bob of 0.035 m once she has arrived at a spot.
4. **Gliding** (`bath_folk.gd` `go`, `_walk`). She never steps. She takes the `glide` pose over 0.6 s, sets off at once at 0.9 m/s, and settles into the spot's pose over 0.8 s. Trips to or from her place on the tub's edge go round behind the bath; other trips are a straight line. The ghost script makes her lean into the motion, swing past as she stops, sag as she sets off, and trail hair and hems.
5. **Seated or kneeling.** The float fades out. `_lay_lap` lays the front skirt panels over her thighs and the side panels along their outer sides. Hair still drifts and trails.
6. **Speaking** (`_listen`, `speak`). The ghost watches the bath's subtitle. A new subtitle starting `Wynn:` gives soft music-box chimes on word starts, at least 0.36 s apart, on random-looking steps of a soft pentatonic scale (picked from the line's hash). Her "speaking" time is line length / 36 seconds, held between 0.6 and 6 s. Each chime flashes her light and fires a spray of sparks. Separately, `bath_play.gd`/`bath_wash.gd` call `actors.talk`, which moves her mouth and nods her head for about 5 s (`room_folk.gd`).
7. **Falling silent.** If the subtitle clears or changes to someone else's, pending line chimes are dropped and ringing ones fade out quickly. Pending laugh chimes are kept.
8. **Laughing** (`laugh`). Four rising chimes 0.17 s apart. Triggered by the recorded wash's `giggle` events for her (`sit` at 3.4 s, `step0` at 10.8 s) and by the pipe act `laugh`. See the ordering fault below.
9. **Humming and sighing** (`hum`). One flute note that swells and fades, with vibrato; her light swells with it. A hum is 2.0 s and rises very slightly; a sigh is 1.5 s and sinks. Sighs come from the recording (`step1` at 4.63 s, `finish` at 3.4 s). The plain hum comes from the pipe act `bliss`.
10. **Her light** (`_answer`). A slow breathing pulse, a little brighter while speaking, plus the flash of each note. At the pipe: dims on `draw`, brightens a little on `hold` and `laugh`, much more on `blow` and `bliss`, flickers on `cough`. Motes restart on `blow` and `cough`.
11. **At the herb tray** (`pipe_ritual.gd`, `pipe_acting.gd`). She is placed at once at her seat (pose `sitpouf`), and her bubble cloud is hidden. Mist drops to 0.4 and motes to 0.25 (full on blow, cough or laugh).
    - "Let Wynn strike it" (at the match step): she says her `match` line and the match is struck.
    - Her puff: reach, draw (eyes close), hold, then breathe out. About 20% of her puffs make her cough instead (a high synthetic cough, free hand to her mouth). Elenwë asks after her about 1 s later; Wynn replies about 3.6 s after the cough, and both laugh.
    - A clean puff ends in `bliss`, her `puff` line and a smoke ring.
    - If you cough, there is a 50% chance she is the one who looks worried and asks.
    - After your own strong breath out she may say a `shape` line; if she holds the pipe she says the `hold` and `done` lines.
    - When you leave, the cloud returns and both go back to idle.

## What the player can choose
- Talk to her: E cycles her three `chat` lines in order.
- Start the wash and press E through its parts; take a splash offer while it shows.
- Use the basin: she glides there, says a `basin` line about 3.3 s in, and returns to idle.
- Wipe the mirror: she answers Elenwë with a `mirror` line.
- At the tray: let her strike the match, offer her a puff, or give her the pipe to hold.
- Sound: M mutes; the chimes use the Effects bus, so that volume setting applies. They are deliberately quiet (chimes -30 dB, hum -34 dB, audible to 12 m).

## How it ends or is left (including Esc / interrupting)
- The ghost behaviour lasts as long as the bath scene. Backspace returns to the circle room (not during the wash, the pipe or a locked moment); so does "duck back out to the circle room".
- Esc opens the settings screen if nothing else took it. The room is not paused, so she carries on. At the pipe, Esc belongs to the pipe (back a step, or get up). `together.gd` `_watch_leave` belongs to the circle room and is not part of this routine.
- Q stands you up from the wash. In the recorded wash, leaving before the tea runs `_leave_early`: an `early` line, you climb out, both are sent back to idle, and 1.5 s later she says a second goodbye. This path plays no recording, so she gets no sigh hum. After the tea, the `finish` recording plays.
- Being interrupted by another subtitle hushes her line chimes (step 7). A hum already sounding runs to its end unless she is hidden.

## Variations (who, first time vs later, time of day, hearts level, random branches)
- Maren instead of Wynn: none of the ghost look, float or chimes. The herb tray still uses the `wynn` lines, the name "Wynn" and her cough replies (including the one calling herself a ghost), because `pipe_ritual.gd` `NAMES` and `data.lines.wynn` are fixed.
- First time vs later, time of day, hearts level: no such branch found in the ghost script or her bath lines' callers.
- Random: the wash draws a line for the same place without repeating until the list is used up (`bath_wash.gd` `draw`); the basin, splash and pipe lines are plain random; cough and "shape" speaker are random.
- Which recorded line is shown varies between washes, but the recording's giggle and sigh times do not.

## Implementation
- [wynn_ghost.gd](../../../godot/CircleRoom/scripts/wynn_ghost.gd): `_dress`, `_rest_heights`, `_find_bones`, `_trail`, `_dangle`, `_find_lap`/`_lay_lap`/`_lift_lap`, `_float`, `_effects`, `speak`, `laugh`, `hum`, `_hush`, `_ring`, `_listen`, `_answer`, `_process` (priority 60, after the posing scripts).
- [wynn_ghost.gdshader](../../../godot/CircleRoom/shaders/wynn_ghost.gdshader): solid shell, rim light, pulse, shorts, mist variant.
- [bath.gd](../../../godot/CircleRoom/scripts/bath.gd): `_ready`, `_people`.
- [bath_folk.gd](../../../godot/CircleRoom/scripts/bath_folk.gd) (extends `room_folk.gd`): `setup_bath`, `go`, `_walk`, `_round_the_bath`, `_root_y`, `_process`.
- [bath_water.gd](../../../godot/CircleRoom/scripts/bath_water.gd): `attach_wynn`.
- [bath_take.gd](../../../godot/CircleRoom/scripts/bath_take.gd) (extends `bath_wash.gd`): `_cue`, `_line`, `_pose`, `_draw_back`, `_step_round`, `_out_of_your_view`, `_leave_early`, `_send_back`.
- [bath_wash.gd](../../../godot/CircleRoom/scripts/bath_wash.gd): `say`, `draw`. [bath_play.gd](../../../godot/CircleRoom/scripts/bath_play.gd): `chat`, `say`, `basin`, `use_offer`. [bath_mirror.gd](../../../godot/CircleRoom/scripts/bath_mirror.gd): the wipe.
- [bath_use.gd](../../../godot/CircleRoom/scripts/bath_use.gd): `_note`, `clean` (strips `[...]` cues).
- [pipe_ritual.gd](../../../godot/CircleRoom/scripts/pipe_ritual.gd): `_kneel`, `_cloud`, `say`, `help_match`, `offer`, `_guest_step`, `stop`. [pipe_acting.gd](../../../godot/CircleRoom/scripts/pipe_acting.gd): `act`, `doing`, `cough`, `step`.

## Line pools
- `data/bath_lines.json`, key `wynn`: 45 lines in 19 lists (basin 2, sit 1, warm 3, hair 3, arms 3, back 3, feet 3, rinse 3, towel 3, mirror 3, tea 3, playHair 2, playArms 2, playBack 1, playFeet 1, playRinse 2, early 2, chat 3, finish 2). Example (`chat`): "Good evening. I was reading the mirror. It has nothing to say about me, which is restful."
  - No Godot caller was found for `arms`, `feet`, `playArms`, `playBack` or `playFeet` (the recorded wash's Wynn notes map to warm, hair, back, rinse, towel, tea and early; `sit` is substituted).
- `data/pipe.json`, key `lines.wynn`: grind 2, match 1, hold 2, puff 2, tease 2, shape 2, done 1. Example (`match`): "Allow me. I have not held a flame in two hundred years, and I do miss it." No caller was found for her `grind` or `tease` lines.
- `pipe_acting.gd` `ASK.wynn` 3, `REPLY.wynn` 3, plus the shared `ASK_YOU` 2.

## Checks that cover it
- `bath_check.gd` `ghost` (`-- --bathtest --ghost`): she is a ghost; dress and shorts solid and nothing see-through above the knee; mist starts below the knee; skin under the dress drawn as cloth; toes off the floor; her own script work under 2 ms a frame; leans and trails hair in a glide and settles after; light answers talk; bones stay finite. It also takes pictures.
  - `--seated` (and part of the full run), `ghost_seated`: at rim, pouf, feet and kneeling the float is off and the front skirt lies over her thighs.
  - `--voice`, `ghost_voice`: a line chimes; light peaks within 0.02 s of each note; nothing sounds after the line; sound comes from her head on the Effects bus and is no louder than speech notes or music; another speaker silences her; a direct `laugh` gives 4 notes and a `hum` swells; entering the recorded wash produces both laugh and line chimes (kinds only, not timing).
- `bath_check.gd` `wash_words` (`--lines`): line variety, the left-out "Straight through" line, early and finish words. Elsewhere in the same file: she wears shorts under her skirt.
- `pipe_check.gd`: her bubbles rest at the tray; her dress reads as solid clothing.
- `bath_play_check.gd`: "talk to Wynn" gives a line, then a different one.
- Nothing in `scripts/godot` was found that checks her behaviour (the README gives the `grid_run.py` command for `--ghost`). No check was found for her float during the pauses between wash parts, or for her laugh timing while a line is chiming.

## Differences from the web version
Compared in part: `web/bathhouse/lb-figures.js`, `lb-sound.js`, `lb-scene.js` (`say`), `web/shared/folk/folk.js`.
- Look: the web draws her whole figure translucent (`ghostify`); Godot draws a solid shell with mist below the knees only. In the web's bath (`towel`) her top is plain cream towelling; in Godot the dress is deep blue.
- Bubbles: the web cloud defaults to 420 and reaches higher (about knees to shoulders); Godot uses 220, knees to waist.
- Glide: both use a `glide` pose at 0.9 m/s with no leg swing. Lean springs, hair and hem trailing, mist, motes, lamp and skirt lap were not seen in the web files read.
- Voice: the web plays a warbling ghost giggle with a chime, a breathy sigh, and a `ghost` sound on a glide longer than 1 m. It triggers giggle or sigh from `[giggles]`/`[sighs]` cues in any spoken line. Godot uses chimes and a flute hum, has no glide sound found, and its cues are stripped before the ghost sees them, so only recorded events and pipe acts make her laugh or sigh. No per-word chimes were seen in the web files read.
- Not compared: `wynn-lines.js` against the extracted JSON line by line (the export script leaves out one `sit` line on purpose), the web pipe ritual, `room.js`, and `web/shared/companions/*.json` (no Wynn file there).

## Unfinished, suspect or unverified
- **Laugh chimes can be held back and then bunch up.** `_beats` is not sorted by time, and `_ring` releases only from the front. A laugh queued behind a line's later chimes waits until the line's last chime, then its overdue notes fire in one frame as a chord. In the recorded wash this applies to both giggles (note and giggle arrive together or close), and to the pipe's cough reply. Read from code, not heard.
- **She may float while the recording holds her seated.** Between wash presses `wash.playing` is false and the recording leaves `folk_ids.second.pose` at what it was before (normally `stand`), while it keeps posing her seated (the upper legs in the end frames of `sit`, `step0`, `step1` and `step3` are turned about a right angle). `_float` would then count her afloat: lifted 0.1 m, with the leg dangle added on the seated pose. Not verified in the game.
- Written cues in her lines (`[giggles]`, `[sighs]`) never trigger her laugh or sigh outside the recording's fixed events, for example the `finish` line after leaving early, or a `chat` or play line.
- Five of her bath line lists and two pipe lists have no caller found.
- The fallback line "Mm, well now, so it is." only drives chimes (no subtitle) when `talk` is raised with an empty subtitle; no normal play path that does this was found.
- Design bible section 20 row 49 still says "In progress" for the dynamic ghost.