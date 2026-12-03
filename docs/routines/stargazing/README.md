# Looking at the stars together

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

All characters are adults. The scene is affectionate, never sexual.

## How it starts (place, key, menu choice)

- Place: the circle room. Face Elenwë or Juniper at close range until the "talk to <name>" prompt shows.
- Key: E or Enter opens her talk menu.
- Menu path: "Do something together…" then "Look at the stars together". Either woman's second page offers it, and the scene is the same from both.
- Opening the roof by hand does not start the scene.

## Preconditions

- A talk menu can be opened: no other moment is playing, you are not in bed, and you are not up the ladder or beyond the blue door (no talk prompt for them there).
- The roof may be open or shut. The scene opens it if needed.
- There is no check on hearts, time of day, weather or earlier visits.

## Steps (numbered, in order)

A spoken line stays up 1.2 s plus 0.045 s per character, with her mouth moving and her small voice notes. E or Enter hurries it. The camera starts on the eyes of the woman whose menu you used. The whole scene is roughly a minute or more (estimate from the waits and line lengths, not timed).

1. **Opening the roof (only if shut).** Elenwë says an "open" line, whoever's menu you used. The roof starts winding open (2.2 s in full) and the scene waits 1.2 s. The rain on the slates fades out and the open-air rain and wind fade in with the roof. No winding sound is played.
2. **Gathering.** Your position is set to just beside the room's centre. You keep your facing. Both walk to spots about 0.48 m to your sides and 0.35 m ahead (Elenwë left, Juniper right), adjusted for furniture. The scene waits up to 10 s.
3. **Looking up.** Both are stood (0.4 s), turned a little inward, chins up (nod -0.3), heads following a point 4.8 m high and 0.9 m ahead of the centre. The head turn is limited by the figure code, so the chin-up nod adds to it. The camera tilts steeply up to the same point. A faint rose tint comes in (0.22). 1.4 s.
4. **First words.** Elenwë: the first "lookup" line. Juniper: the second.
5. **First constellation.** A random entry from the constellation list. The camera drifts to a new point (up to 0.45 m off), 1 s, then one woman names it and the other answers.
6. **The lean (once, after the first constellation).** One of the two, at random, steps to 0.34 m from you (0.55 s). She tilts her head (Elenwë +0.24, Juniper -0.24), levels her chin, stops looking up and blushes. The camera turns to her eyes. After 0.7 s her eyes close, a synthesised heartbeat sounds and she says a "lean" line. She gets 2 on the hearts call, with a floating heart. 0.8 s later her eyes open and her gaze and the camera return to the sky. She stays at the close spot.
7. **Second and third constellations.** As step 5.
8. **Wish prompt.** The camera recentres, 0.8 s, and one of the two (random) says a "wish" line. A menu titled "Make a wish" offers: "More evenings like this one", "A little courage for tomorrow", "Someone out there to talk to", "Keep it a secret".
9. **Your wish.** For the first three, "you:" repeats it. The secret one is silent.
10. **Replies.** Both stop looking up. Camera to Elenwë and her reply, then camera to Juniper and hers.
11. **Hearts and memory.** Each gets 2 on the hearts call. A level-up line plays here if a heart level is reached. The visit is noted as "stars".
12. **One last star remark.** The camera turns to one of the two (random) and she says a line from her own pack: late at night (real clock 23:00 to 05:00) a sleepy one, otherwise a constellation line or star talk, 50/50.
13. The talk menu of the woman you started with comes back.

**What you see overhead.** When the roof is more than 35% open, 420 soft blue-white points (13 of them larger) show on a dome above the room, always in the same places (fixed random seed). Behind them is the sky dome, showing the weather colour and then the outside world, with falling rain. The painted star panels on the roof fade by weather and hour too. The named constellations are not drawn or highlighted anywhere: the camera just drifts to a random point.

**Visibility.** The points' brightness is `2.5 * (1 - max(golden, dawn)) * clamp(1.3 - 1.4 * rain, 0.2, 1)`.
- Fully golden hour or full dawn: brightness zero.
- Drizzle keeps about 95%, steady rain (the default) about 46%, storm 20%.
- A new room starts at 22:00 in steady rain, with time flowing at 75 s per game hour.

## What the player can choose

- The wish (four options, see step 8).
- E or Enter to hurry lines. Walking, mouse look and the T, R and H weather and hour keys are off during the scene.

## How it ends or is left (including Esc / interrupting)

- **Normal end:** back to the talk menu. The roof stays open until you wind it shut. Both stay standing where the scene left them until you choose "That's all for now". Then any who were not asked to stay close walk back, the tint and camera are cleared, and you keep your place near the centre.
- **Tap Esc during a line:** nothing happens to the scene.
- **Tap Esc at the wish menu:** counts as "Keep it a secret" and the scene carries on.
- **Hold Esc 0.8 s:** a "Keep holding Esc to leave" hint, then the screen dims and the remaining waits, lines and menus are skipped. The code still runs to the end: the roof still opens, both heart awards for the wish ending (and the lean award) are still given, and "stars" is still noted. The talk menu then answers "bye" by itself and the moment closes.
- **Typed safety message:** there is no text entry inside this scene.
- **Controller:** B stands in for Esc. Start opens the settings menu; from the code the scene's timers do not appear to pause for it (not verified).

## Variations (who, first time vs later, time of day, hearts level, random branches)

- **Who:** both always take part. Elenwë always opens the roof, speaks first, and replies first.
- **First time vs later:** no difference inside the scene. Lines are drawn without repeats until a list is used up (per session).
- **Next visit:** if "stars" is still the last noted activity, the greeting may recall it (once, unless a "slept", streak or day-count line takes its place).
- **Time of day:** the game's hour and weather change only the brightness of the sky. The real clock picks the sleepy closing line.
- **Hearts:** no gate on the scene. Some pack star-talk lines need 3, 4 or 5 hearts (4 of the 11 for each woman). `{you}` and `{pet}` become your name or pet name by hearts level. Gains are halved and capped at 8 a day from each: one use gives the leaner up to 2 points and the other 1.
- **Random:** the opening line, three constellations, who leans and her line, the wish asker and line, the closing speaker and line.

## Implementation (files and functions)

- [together.gd](../../../godot/CircleRoom/scripts/together.gd): `talk_to`, `choose`, `line`, `wait`, `you`, `sound`, `leave_moment`, `_watch_leave`, `_input`, `_end`.
- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd) (extends together.gd): `together_more` (the second menu page), `stargaze`, `_look_up`, `_props` (builds the star points), `_process` (shows them), `noted`, `keepsake`, `day_part`.
- [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd) (extends together_more.gd): `fond`, `gain`, `pick`, `fits`, `fill`.
- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd) (extends together_words.gd; the script the room loads): `stargaze` (calls the base scene, then adds the closing remark), `line` (adds the voice), `extra`, `part_moved`.
- [room.gd](../../../godot/CircleRoom/scripts/room.gd): `flip`, `_process`, `_pose` (the roof part `sky`), `EXTRA_PROMPTS` (the roof wheel).
- [sky.gd](../../../godot/CircleRoom/scripts/sky.gd): `_room_light` (star brightness, painted roof), `_outside` (sky dome, outside view, camera lift when looking up), `_weather_mix`, `_unhandled_input`.
- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `_directed` (scene camera).
- [circle_walk.gd](../../../godot/CircleRoom/scripts/circle_walk.gd): `scene_take`, `scene_walk`, `scene_pose`, `scene_release`. [room_folk.gd](../../../godot/CircleRoom/scripts/room_folk.gd): `_animate` (head following the look point).
- [roof_sky.gdshader](../../../godot/CircleRoom/shaders/roof_sky.gdshader), [glow.gdshader](../../../godot/CircleRoom/shaders/glow.gdshader).

## Line pools (data file and key)

All in [together.json](../../../godot/CircleRoom/data/together.json).

| Key | Entries |
| --- | --- |
| `stars.open` | 6 (all spoken by Elenwë), e.g. "Stars? Yes. Let me open the roof for you." |
| `stars.lookup` | 2, used in fixed order |
| `stars.con` | 11 exchanges (speaker, line, answer) |
| `stars.lean.elenwe` / `.juniper` | 2 each |
| `stars.wish` | 2 |
| `stars.reply` | 4 pairs, one per wish |
| `extra.<who>.constellations` | 8 each |
| `extra.<who>.starsTalk` | 11 each (4 each gated by hearts, via `gates`) |
| `extra.<who>.starsSleepy` | 3 each |
| `recall.stars` | 1 each, for the next visit |
| `upline` | level-up lines, if a level is reached |

The four wish labels are written in `stargaze`, not in the data.

## Checks that cover it

None were run for this document.

- [more_check.gd](../../../godot/CircleRoom/scripts/more_check.gd): "stars finishes" within 80 s; "you looked at the stars" (noted as stars, roof on, star node visible). It does not check brightness.
- [dialogue_check.gd](../../../godot/CircleRoom/scripts/dialogue_check.gd): "stars finishes"; "they talk about the stars" (a pack constellation, star-talk or sleepy line was heard).
- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd): feature `stars`, "stargazing plays through" (150 s). In `leaving`: a tap of Esc does not end it, holding Esc ends it in under 6 s, it ends tidily, and both go home. It does not check hearts or memory after leaving.
- [clip_check.gd](../../../godot/CircleRoom/scripts/clip_check.gd): `do_stars` plays it facing three directions under the clipping meter, and each run must end.
- [spin_check.gd](../../../godot/CircleRoom/scripts/spin_check.gd): runs it as one of a series; "finishes" only on timeout failure.
- The `roof` feature in feature_check covers the roof wheel prompt and E opening and closing it, not this scene.
- No check naming stargazing was found in `scripts/godot`.

## Differences from the web version

Compared: `web/bedroom/playable.html` (`STARS`, `stargaze`, `noted`, the sky dome and brightness code), `web/shared/companions/elenwe.json` and `juniper.json` (`stars` key counts and openings), `memory.json` (`stargaze` points). `classic.html`, `towers/observatory.js` and the courtyards were not compared.

- **Night:** the web scene first sets the hour to night if it is not (Juniper: "Stars need the dark", Elenwë answers). Godot does neither.
- **Rain:** the web dome stars are gone by steady rain and also fade as the outside view draws in. Godot's points stay visible in every rain level and over the outside view.
- **Gathering:** the web turns you toward the middle of the room first and does not move you; if you are far from the centre it looks up over the centre. Godot moves you to the centre.
- **Lean:** the web puts her arm on you and picks the tilt from which side you are on. Godot has no hand pose and a fixed tilt per woman.
- **Sounds:** the web plays a creak as the roof opens and two soft notes after the wish. Godot plays neither.
- **Afterwards:** the web lets both linger a few seconds then free. Godot holds them until the talk menu closes.
- **Closing pack remark** (constellations, star talk, sleepy): Godot only; no use of it was found in the web page.
- **Openings:** the web adds only Elenwë's pack openings to its three; Godot's 6 are likewise all Elenwë's. Juniper's pack openings are not in the Godot list.
- The constellation, lean, wish and reply texts match in the parts read (not diffed line by line).

## Unfinished, suspect or unverified

- At full golden hour (about 11:00 to 17:00 game time) or full dawn (about 06:00 to 07:30) the star points have zero brightness, yet both still point out constellations under a day sky.
- Holding Esc still awards the hearts and records the memory, even if the scene was left at the start.
- The rose tint (0.22) is not cleared by `stargaze` itself, so it stays over the returned talk menu until the moment ends or another action resets it.
- Your move to the centre has no collision test of its own and ignores what stands there. From the bubble kitchen the camera would probably glide across the room. Not verified.
- If you opened her menu while seated, the seat does not appear to be released, so you may be pulled back to it afterwards. Not verified.
- Whether the heads visibly tilt up, whether the 0.34 m lean frames or clips well, and which way each head tilt reads were not verified.
- The closing remark comes after the replies and heart awards, and may repeat a constellation theme already named, since the pack list overlaps `stars.con`.
