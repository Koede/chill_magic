# Library interactions

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and data and NOT verified in the running game.

## How it starts (place, key, menu choice)

- Place: the Library wing, `scenes/wings/library.tscn`. Everything is used with **E** or **Enter** (pad A) while the prompt "E   <words>" shows. There is no menu and no companion.
- Ways in:
  - Entrance Hall, "walk through to the Library": you arrive just inside the great doors, ground floor.
  - The top-floor hallway beyond Wren Tower's blue door, "go down to the Library": you arrive on the second gallery.
  - The circle room's gallery door "to the other rooms", **E**, then **5**.
  - Debug flag `--room=library`.
- On entry the weather is **rain**, the room's intro line shows for about 7 s, and the music is the "wrenhaven" piece whatever the weather.
- Aiming: a thing must be on your floor, within its range, and near the middle of the view (a looser cone for "wide" things).

## Preconditions

- Candles and nook lanterns need a lit match. The first use strikes one.
- The rune needs the rug corner turned back **and** the blue candle burning.
- The star chart needs the globe stopped on Wren's Point and pressed.
- Nook things need the bookcase opened. The brass key needs the flower book taken down first.
- Nothing depends on hearts, story progress or time of day.

## Steps (in order: what happens, camera, sounds, effects, timings)

No character speaks. All words are toasts or reading pages. Your eyes stay yours unless a step says otherwise.

1. **Match.** "strike a match": strike sound, a small lit match appears in your hand for 9 s. One match lights several wicks within that time.
2. **Candles** (7 start unlit: 4 on the ground floor, 3 above). "touch the flame to the wick" or "light the blue candle" (the mantel candle). Wick-catch sound 0.4 s later; flame, glow and light flicker from then on. A lit candle offers nothing more. 36 others in the list start lit.
3. **Lamp chains** (4 on the reading tables). "pull the lamp chain", 0.6 s: the chain moves and the lamp fades off, next pull fades it on. The recorded use has no sound.
4. **Spiral stairs** (east and west). "climb the spiral stair" / "go down the spiral stair": a 6.5 s filmed ride moves your eyes, eased in from where you stood over 0.8 s, with one creak at the start. The title reads "on the spiral stair". You end on the other floor.
5. **Doors.**
   - Great doors: relabelled "go through to the Entrance Hall"; creak, then the scene changes after about 0.1 s.
   - "climb up to the top balcony" (relabelled "go up to the top balcony", from the gallery): creak, then straight to the Wren Tower hallway. The recorded climb is removed.
   - Study and Elenwë's doors: creak, then at about 0.9 s "The way is stuck. Not that way, not yet."
   - West door and Charms door: creak and a line saying it is dark or locked.
   - "look out at the Fountain Court": creak and a line about the court.
6. **Fire and foxes.**
   - "stoke the fire", 3.6 s: log-settle sound and spark movement.
   - "whisper a wish into the brass fox's ear", 5.4 s: paper rustle, fire whoosh at 1.3 s, the wish line at 2.3 s (a secret). The label then becomes "pat Ember on the head", which shows a short line each time.
   - "look at the other fox": one line about Ash.
7. **Mantel carving.** The prompt slides along the mantel with you (z 3.4 to 6.6). Within 0.4 m of z 6.25 it finds the tiny wren (drawer sound, secret). Elsewhere it shows one of three carving lines chosen by where you stand. After the wren is found, using that spot does nothing.
8. **Rug and rune.** "turn back the corner of the rug" / "lay the rug back down" (about 1.3 to 1.6 s, cloth sound). With the corner back and the blue candle lit, the rune fades up and pulses; past a threshold (about 1 s) there is a soft catch sound and the secret line. Turning the rug without the blue candle says nothing.
9. **Globe** (handled live, not recorded).
   - "spin the globe": drawer sound, it spins and slows.
   - "stop it with a finger" (offered for about 7 s): names the next of five places in a fixed order: the Serpent Sea, the Salt Isles, the far shore of the Grey Ocean, a sea serpent wearing spectacles, Wren's Point. Letting it run down does not advance the order.
   - After the fifth stop: "press on Wren's Point": low creak, the top lifts, a chart appears.
   - "take out what's inside": the star chart page opens and the globe secret is noted. The globe then offers nothing.
10. **Clock.** "look at the clock": the real computer time, in a sentence.
11. **Reading and looking.** Five books (Rain Poems of the North Coast, 7 pages; The Tide and the Teacup, A Lamp for Every Window, Recipes for a Wet Week, A History of Wrenhaven, 5 each), the letter under the shell, the cherry table scratches (page, secret first time), the chart under the glass (one line).
12. **Ladder and ribbon.** "roll the ladder along the rail": drawer sound, the ladder rolls (3.2 to 3.6 s) and the floor under it changes. From the second roll the recording also carries a camera move (see Unfinished). "untangle the blue ribbon from the rung": cloth sound, secret, once. Its prompt rides with the ladder.
13. **Seats** (two chaises, the rose loveseat, three window seats, the nook bench). Cloth sound, your eyes ease into the seated view; you can still look round. The prompt reads "E   get up", and nothing else can be used while seated. A second cloth sound plays about 14 s in if you are still sitting.
14. **Floating books.** Eight drift all the time. Sit on the ground floor and after about 5 s they begin coming to circle you, one more every 1.5 s. They drift home when you rise.
15. **Secret bookcase** (second gallery, east). "look at the bookcase" gives a hint line. "pull out A Lamp for Every Window": creak at 0.5 s, the case comes out and swings aside, the secret line at 1.8 s, the nook floor opens at 2.2 s. Both prompts go.
16. **Lantern Nook.**
    - "strike a match" then "light the lanterns": eight of nine small flames light one after another (0.3 s, then every 0.38 s) with wick sounds. The fifth is skipped on purpose.
    - Teapot, round window: one line each.
    - Poem on the bench, ink-stained notebook: a page each.
    - "take down the book with a flower pressed in it": page opens; then "take the little brass key" appears (secret, once).
    - "lift the bench lid": lid lifts (0.7 s), creak and rustle, page of initials; secret first time.
    - "sit on the cushioned bench": as step 13.
17. **Weather and storm.** Keys **1** drizzle, **2** rain, **3** storm, **G** golden hour. Window rain, loops, room light and the small picture lamps over the bookcases change (bright by night, low in golden hour). In a storm, the windows flash every 9 to 24 s (the first within about 4 s) and thunder follows 1.5 to 7.5 s later, near, middle or far.
18. **Background sounds**, each on a random timer from a place in the room, with a hall reverb: page turn (6 to 18 s), pages riffled, book closed, beam creak, distant steps, candle pop, and an owl only in drizzle. In the nook only candle pops (4 to 12 s) and page turns (30 to 80 s) continue, quieter. Fire, clock and rain loops grow and fade with your distance from them. Footsteps are fir, and rug by the hearth.
19. **Journal.** **J** opens the lines you have noted, with "n of 9 found here". The nine secrets: nook, bench lid, globe, rune, fox wish, wren, desk, ribbon, key. Each new one shows its line with "noted in your journal", and a "✦ n secrets found" counter sits top left.

## What the player can choose

- Which things to use and in what order; weather; sit or stand.
- Pages: **Right/D** or left click forward (past the last page closes), **Left/A** back, **E, Enter, Esc, J** close. You cannot walk while a page is open.
- Mouse look; **WASD**/arrows walk, **Shift** hurries; **M** sound off/on; **F11** full screen.

## How it ends or is left (including Esc / interrupting)

- **Backspace** (pad Back) returns to the circle room from anywhere, unless a page is open (it is then ignored) or the settings screen is open.
- Other exits: the great doors and the top balcony door (step 5).
- **Esc** closes a page first; else gets you out of a seat; else opens the settings screen. During a stair ride Esc opens the settings screen; the ride is not cancelled.
- Walking keys also get you up, once you have been seated 0.5 s. Getting up resets that seat's prompt and stands you where you were (stepped to open floor).
- A thing cannot be used again while its own recorded use is still playing. A match runs out by itself.
- Remembered in `user://library.json`: found secrets (in order), nook lanterns lit, globe open, flower book taken down. On return the nook is open, ribbon and key are gone, the fox offers the pat, the globe stays open (chart gone if taken). Candles, lamp chains, rug, ladder and weather start fresh. Self-check runs neither read nor write the file.

## Variations (who, first time vs later, time of day, hearts level, random branches)

- Who: nobody. The resident assigned here (Amara Quist) has no spot in `data/residents.json`, so she is not placed. Companions and hearts play no part.
- First time vs later: secrets announce once; the desk and bench lid still open their page; the fox changes to the pat.
- Time of day: only the clock line uses real time. Golden hour is a key, not a clock.
- Random: sound timing and position, thunder distance, footstep variant, floating book drift. The globe order and carving lines are not random.

## Implementation (files and functions)

- [wing_library.gd](../../../godot/CircleRoom/scripts/wing_library.gd): `recall`/`kept`/`_save` (memory), `setup` (finds things), `owns`/`take` (candles, nook lanterns, globe, carving, clock), `_labels`, `_strike`, `_light_nook`, `_globe`, `_as_you_left_it`/`_done`, `_process` (match, candles, globe, rune, followers, floating books), `_air`/`_voice`/`_thunder`, `mood`, `_picture_lamps`.
- [wing.gd](../../../godot/CircleRoom/scripts/wing.gd): `use` (asks `extra.owns` first, else plays the next recorded step), `_step_play`, `_event`, `keep`, `open_journal`, `go`/`leave`, `read`/`turn`, `set_mood`.
- [wing_walk.gd](../../../godot/CircleRoom/scripts/wing_walk.gd): `_key`, `follow`, `stand`, `_ride_camera`, `_look_library`.
- [wing_mend.gd](../../../godot/CircleRoom/scripts/wing_mend.gd): `_library` (top balcony film removed, bookcase swing, bench lid, rug flap, lamp strength 12 to 5), `floor_`, `_rides`.
- [castle.gd](../../../godot/CircleRoom/scripts/castle.gd) `enter`, `go`; [data/castle.json](../../../godot/CircleRoom/data/castle.json) `rooms.library` (only `great` and `top` are live).
- [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd) `_unhandled_input` (Esc).
- Data: `model/wings/library.json` (93 entries in `ix`, recorded from the web page by `scripts/godot/export_rooms_page.js`) and `library_keep.json` (floor cells shut per level).

## Line pools (data file and key; how many entries)

- `wing_library.gd` `PLACES`: 5 (globe). `CARVINGS`: 3. `SECRETS`: 9. `CHART`: 1 page.
- `library.json` `ix[n].steps[k].events` (`toast`, `read`): one fixed text per thing; book pages 7+5+5+5+5. Example: "Ash. His ears are worn bright, as if a lot of people have whispered into them."
- `library.json` `intro`: 1.

## Checks that cover it

- [wing_check.gd](../../../godot/CircleRoom/scripts/wing_check.gd) (`wing:library` in `scripts/godot/grid_parallel.py`): walking, walls, uses every recorded thing it can reach (cursor advances, events fire, pages close, seats sit and release), mood keys, controller, Esc order, M, a door leading on. It skips things the room handles itself.
- `wing_library.gd` `check`: ground-floor candles (match, then wick), rune, globe to chart, clock line, wren, every voice heard within 130 s, lightning then thunder, picture lamps (count, placing, budget, brightness), rug footsteps, J shows the wren.
- `wing_library.gd` `remembered`: journal order, bookcase left open, nook walkable, key and ribbon gone, globe open and chart taken, lanterns' flag as left.
- [audio_check.gd](../../../godot/CircleRoom/scripts/audio_check.gd) `_wing`: room loops per mood, M, floor sounds.
- [wing_check.gd](../../../godot/CircleRoom/scripts/wing_check.gd) `--wingcliptest`: clipping, seats, moving parts. [castle_check.gd](../../../godot/CircleRoom/scripts/castle_check.gd) covers the castle doors; [hallway_check.gd](../../../godot/CircleRoom/scripts/hallway_check.gd) the hallway side.
- Not found: any check that lights the nook lanterns, uses "the lantern that won't light", checks lamp chains stay off through a weather change, or checks where the second ladder roll leaves you. No check was run for this document.

## Differences from the web version

Compared: `web/library/index.html` (things, key handler, frame loop, secrets) and the `library` entry of `web/shared/rooms.js`. Not compared: `library-sounds.js`, models, textures, `web/library-balcony`.

- Web great doors are barred; here they lead to the Entrance Hall.
- Web top balcony rides the iron stair then changes page; here it cuts to the hallway.
- Web Study and Elenwë doors try to open those pages; here "The way is stuck."
- Web lamp chain clicks; here silent. Web stoking and the wish flare the fire light; the recorded uses here carry no light change and no code adds one.
- Web turning the rug without the blue candle says something is carved there, too faint to read; missing here.
- Web nook: lighting the lanterns brightens the nook light and offers the stubborn lantern; neither happens here (below).
- Web stair plays steps as you go; here one creak.
- Web lets you use nearby and nook things while seated and fades to sit; here neither.
- Web journal lists short titles; here the full lines.
- Web round window has a golden-hour line; here only the night line.
- The picture lamps over the bookcases are Godot only.

## Unfinished, suspect or unverified

All from reading code; none reproduced in the game.

- **Nook lanterns are half done.** `take` handles "light the lanterns" itself, so the recorded step never plays: the nook light (`n592`) is not raised, and thing 84, "the lantern that won't light", is never labelled or enabled, so it cannot be used.
- **Second and later ladder rolls look likely to move you.** Steps 1 and 2 of thing 68 carry a two-key camera film to (8.5, 8.6) and (8.5, 3.5); this appears to come from the exporter placing its camera at the ladder. Nothing removes it, so you would be pulled beside the ladder and turned.
- **Weather change probably relights lamps you pulled off:** every mood sets the table lamps' intensity again, while the chain still counts as pulled.
- The brass key is saved, and `has` says the restricted section's gate asks for it, but no other script was found reading it.
- The title reads "on the spiral stair" during any filmed walk move, so a later ladder roll would show it too.
- The second cloth sound while seated looks like the recorded getting-up.
- `castle.json` has a "closed" line for the Study and Elenwë's door that is not used because those doors are not live.
- The library's west door is not live and no `west-corridor.tscn` was found in `scenes/wings`.
- Not determined: whether timers and rides pause while the settings screen is open.
