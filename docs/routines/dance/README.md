# Dance with her

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

## How it starts (place, key, menu choice)

- Place: the circle room (tower room). Look at Elenwë or Juniper from within 1.6 m (across the floor); the hint reads "talk to <name>".
- Press E or Enter (pad A). Her menu opens.
- Choose **6, "Dance with her"** (number key, mouse click, or W/S or arrows then E/Enter).

## Preconditions

- You are not already in a moment and not in bed (`talk_to` returns at once otherwise).
- No hearts level, time of day or weather requirement was found. Either of the two can be asked.
- The menu is reached through `talk_to`, so the usual opening happens first: if she is away from her seat she stands and faces you, and the first time per visit she says a "hello" line.

## Steps (numbered, in order: who does and says what, with camera, poses/faces, sounds, effects, rough timings)

Times are at normal speed. "Dancer" is the one you chose, "watcher" is the other.

1. **She comes to you.** The dancer picks a clear spot 0.58 m from you and walks there (up to 14 s, then she is snapped to it), turns to face you and stands. The camera turns to her eyes. About 0.45 s pause.
2. **Before line.** She says her `danceBefore` line (about 5.7 s Elenwë, 3.9 s Juniper), with mouth movement and her small voice notes.
3. **Dim.** The game picks the most open patch of floor within 0.8 m each way of the room's centre (walls, solid furniture, cushions and ladder are counted). The screen darkens (about 0.6 s, with a 0.75 s wait).
4. **Placed to dance.** Under the dark, you and she are put opposite each other, 0.36 m each from that point (0.72 m apart). She takes the "hold" pose and holds both hands out toward you, 0.42 m in front of your eyes and a little below. The screen brightens while the camera eases into place. She blushes (0.6, fading by itself).
5. **Music.** `audio/music_box_lullaby.ogg` starts. The room soundtrack ducks while it plays, and a wound music box on the shelf falls quiet.
6. **The turn, 14 s.** You both circle the point at 0.75 radians a second (about one and two thirds turns). Your eye height is fixed at 1.62 m with a 12 mm bob at about one cycle a second. The camera stays on her eyes; she is turned to face you every frame. You cannot walk or look around.
7. **At about 3.5 s** the dancer says one `dance` line. Her mouth moves for 2.5 s.
8. **At about 8.4 s** the watcher's `danceWatch` line replaces it on screen, and the watcher's mouth moves for 2.5 s. The camera does not turn to her. This line stays up until the turn ends. Neither of these two lines is given voice notes (they are written straight to the label).
9. **Final spin, 1.4 s.** The subtitle clears, she lets go of your hands and turns once round on the spot (eased), with a cloth rustle. You stand still and watch.
10. **Music stops** (cut off, no fade). The camera settles on her eyes.
11. **Hearts.** A heart floats up from her head, she blushes fully and the hearts display updates. The dance is worth 4, which the current rules halve to 2 points, limited to 8 points per companion per day. If this reaches a new heart level, she says the matching level-up line first.
12. **After line.** She says a `danceAfter` line.
13. **Step back.** She steps to about 0.65 m from you and stands (about 0.6 s).
14. The dance is recorded as the last thing you did together (`flags.did = "dance"`, with the time).
15. **Her menu opens again.**

## What the player can choose

- Nothing during the dance: there is no menu inside it.
- **E or Enter** (pad A): hurries the line being spoken. During the turn it ends the turn early, but not before 3 s (a press before 3 s takes effect at 3 s). The final spin, hearts and after line still happen. A press during her walk over or during the spin does nothing visible.
- **Hold Esc** to leave (see below).

## How it ends or is left (including Esc / interrupting)

- **Normal end:** back to her menu. "That's all for now" (or Esc in the menu) closes it; she walks home unless you asked her to stay close.
- **Tap Esc during the dance:** nothing ends. The key is swallowed, so the settings screen does not open. After 0.15 s of holding, "Keep holding Esc to leave..." appears.
- **Hold Esc 0.8 s:** the words and music stop, the screen darkens to 75%, remaining waits and lines are skipped, the turn breaks off and the spin is skipped. The 4 hearts are still given and the dance is still recorded. The whole conversation then closes (the menu answers "bye" by itself).
- Leaving early during steps 1 to 3 still moves you to the dance spot, because those placements are not skipped.
- **You are not put back where you started.** Afterwards you stand where the turn left you, nudged out of any solid thing.
- **Other keys:** G (run-up hug), F, walking and mouse look do nothing during the moment. M is swallowed. F11 still toggles full screen.
- **Pad:** B is sent as Esc, so holding it should leave (not verified). Start opens the settings screen even mid-dance; the room is not paused behind it.

## Variations (who, first time vs later, time of day, hearts level, random branches)

- **Who:** different lines. Each is the watcher for the other. The watcher line plays wherever the watcher is.
- **First time vs later:** no separate first-dance branch. Lines are drawn without repeats until a pool runs out.
- **Time of day and weather:** no branch in the dance.
- **Hearts level:** no dance line is gated. It changes the pet name that fills `{pet}`, and may trigger a level-up line.
- **Your name:** the companions pack lets a name you gave replace `{you}`; the dance lines read here use `{pet}`.
- **Extra after talking:** after the conversation ends, if you have opened talks with the same girl three or more times in a row, the other may murmur a friendly "jealous" line, once per evening (`talk_to` in together_chatter.gd).
- **Later greeting:** on a later arrival one of them may say the `recall.dance` line, once. A "slept" line or a visit-streak or day-count line takes priority, and a very quick return skips it.
- **Related, not this routine:** the spin-the-bottle pack has a dare "dance-one" (minHearts 2). It is a seated or close sway with hand-holding and six head tilts: no turning, no spin, and no music started by `act`.

## Implementation (files and functions, as relative links like ../../godot/CircleRoom/scripts/x.gd with function names; line numbers optional)

Inheritance: [together.gd](../../../godot/CircleRoom/scripts/together.gd) then [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd) then [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd) then [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd). The room loads the last one.

- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `_look`, `use` (starts the talk), `occupied`, `_directed` (camera during moments).
- [together.gd](../../../godot/CircleRoom/scripts/together.gd): `talk_to` (menu), `dance` (the routine), `come`, `spot_near`, `front_hands`, `_step_back`, `wait`, `choose`, `_input`, `leave_moment`, `_watch_leave`, `_end`. Constant `DANCE_R`; counter `spins`.
- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd): `dance` override (calls the base, then `noted("dance")`), `keepsake` (later recall).
- [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd): `fond`, `gain`, `pick`, `fill`, `pet` (the versions that run; `dance` is not overridden).
- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd): `talk_to`, `line` (adds voice notes), `_process`. `dance` is not overridden.
- [circle_walk.gd](../../../godot/CircleRoom/scripts/circle_walk.gd): `scene_take`, `scene_walk`, `scene_pose`, `scene_release`, `clearance`, `_scene_live`, `_hands`.
- [music.gd](../../../godot/CircleRoom/scripts/music.gd): `tune_of_the_room` ducks the soundtrack while `together.music` plays.
- [room_cozy.gd](../../../godot/CircleRoom/scripts/room_cozy.gd): `_other_music` stops the shelf music box.
- [voice.gd](../../../godot/CircleRoom/scripts/voice.gd), [subtitles.gd](../../../godot/CircleRoom/scripts/subtitles.gd): voice notes and subtitle display.
- [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd), [pad.gd](../../../godot/CircleRoom/scripts/pad.gd): Esc, Start and pad keys.
- Music source: `music_box()` in [make_sounds.py](../../../scripts/make_sounds.py).

## Line pools (data file and key; how many entries; at most a short example or two)

File: [together.json](../../../godot/CircleRoom/data/together.json).

| Key | Elenwë | Juniper | Used |
|---|---|---|---|
| `say.<who>.danceBefore` | 1 | 1 | step 2 |
| `say.<who>.dance` | 3 | 3 | step 7 |
| `say.<who>.danceWatch` | 1 | 1 | step 8, by the watcher |
| `say.<who>.danceAfter` | 3 | 3 | step 12 |
| `upline.<who>` | by heart level | by heart level | step 11, only on a new heart |
| `recall.dance` | 1 | 1 | a later greeting |

Examples: Elenwë, "One, two, three. See? Your feet know." Juniper, "Spin me at the end. Promise?"

`extra.<who>.reactions.danced` (2 each) holds the same kind of after-dance lines that appear in `danceAfter` (merged by [extract_together_lines.mjs](../../../scripts/godot/extract_together_lines.mjs)); no code was found that reads the `extra` copy directly.

## Checks that cover it (search the *_check.gd files and scripts/godot; name the check and what it asserts; say plainly if none was found)

None was run for this document.

- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd) `waltz`: each dance plays through; `spins` goes up by one; her head stays more than 0.5 m from your eyes and her reaching hands stay ahead of and away from the camera, over more than 30 frames.
- feature_check.gd `dance`: the moment plays through.
- feature_check.gd `leaving` (feature `leave`, Elenwë's dance): a tap of Esc does not end it; holding Esc ends it within 6 s; afterwards no menu, subtitle, camera hold or dim is left; both go home.
- [bed_check.gd](../../../godot/CircleRoom/scripts/bed_check.gd): choosing dance from the menu raises her love value; she returns to her corner afterwards.
- [clip_check.gd](../../../godot/CircleRoom/scripts/clip_check.gd) section `dance`: clipping measured (figures and camera) with each girl from 1.3 m and 0.7 m.
- [spin_check.gd](../../../godot/CircleRoom/scripts/spin_check.gd): includes dance for both among the moments watched for bones or figures jumping or spinning.
- [dialogue_check.gd](../../../godot/CircleRoom/scripts/dialogue_check.gd): the talk menu contains "Dance with her".
- No check was found for the mid-dance lines, the music, or where you end up. No dance-specific script was found in `scripts/godot`.

## Differences from the web version (name the web files compared; say "not compared" for anything you did not check)

Compared: `web/bedroom/playable.html` (`danceScene`, `clearSpot`, `music`, the dance part of the tick, the hearts `gain`). `web/bedroom/classic.html` was only seen in search results and not compared in detail.

| | Web | Godot |
|---|---|---|
| Her hands | on your shoulders | held out in front of you |
| Getting to open floor | you start turning where you stand and drift there | screen dims and you are placed there |
| Circle radius / turn speed | 0.29 m / 0.44 rad/s | 0.36 m / 0.75 rad/s |
| Length of the turn | follows a synthesised music box waltz, about 22 s | fixed 14 s |
| Music | a waltz written for the room | a lullaby file, about 37 s long, cut off |
| Her lines in the turn | two of hers, with the watcher's between | one of hers, then the watcher's |
| Watcher | speaks only if not lying down, and is given a moment of attention | always speaks; no attention change found |
| Her movement | small rise and fall, cloth swirl | no matching rise or swirl in `dance` |
| End | stays where the spin ended and lingers | steps back to about 0.65 m |
| Hold Esc to leave | not found by search | yes |

The same in both: she comes to 0.58 m, camera on her eyes, a final spin, 4 given to `fond` (halved by the pack rules, daily cap), the dance is noted for a later recall. `web/shared/companions/memory.json` lists `dance: {points: 1}` under heart earnings; neither version's dance code was seen to read it. Pose appearance, walking and `elenwe.json` / `juniper.json` line-for-line contents were not compared.

## Unfinished, suspect or unverified

- In `dance`, the second `dance` line is picked (and marked as used) and then immediately overwritten by the watcher's line, so the dancer is heard only once during the turn.
- The two mid-turn lines bypass `line()`: no voice notes, no hurry per line, and the watcher line lingers about 5.6 s.
- You are moved to the middle of the circle room whatever your starting place, including (by code reading) from the kitchen bubble, and are not returned. `home_pos` is stored in `dance` and never used.
- The open-floor search does not consider where the watcher is, so a watcher standing near the centre could overlap the dance. Not verified.
- The lullaby stops abruptly after the spin, well before the file ends, although the code comment says she spins "under the last bar".
- Elenwë's watch line mentions the tea table, and Juniper may ask to be spun at the end; neither depends on the room state or changes the spin.
- How her feet look while she is re-posed every frame in the turn (walker steps or sliding) was not judged.
