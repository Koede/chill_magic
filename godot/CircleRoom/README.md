# The circle room, in Godot

The circle room (`web/bedroom/playable.html`) as a Godot 4.7 project. Double-click `play.bat`, or open this folder in Godot and press F5. `play.bat` expects Godot in `_worktrees/godot-4.7.2`, beside this worktree.

| | |
|---|---|
| Walk | W A S D or arrows, Shift to hurry |
| Look | Mouse |
| Use | E, when a line shows at the bottom |
| Debug | with `-- --debugkeys`: 1 desk, 2 tea table, 3 lanterns, 4 roof, 5 curtains, 6 ladder, from anywhere |
| Sound off and on | M, or in the settings |
| Settings | Esc: a book with four chapters, Sound, Picture, Comfort and Keys (where keys can be moved) |
| Weather and hour | T sets the hour (night, dawn, golden hour), R changes the rain (drizzle, steady, storm), H holds the clock or lets it run |
| Season | Y moves it on (spring, summer, autumn, winter); the settings keep one, or follow the calendar |
| Full screen | F11 |
| Cozy mode | Settings (Esc), "Cozy mode": no key prompts (what you look at is only named, softly), no secret nudges, matches burn about ten times longer. Nothing is timed. Off by default. |

A controller works too: left stick walks (LT or L3 hurries), right stick looks, A is E, B is Esc (back), X is F, Y is G, LB is Q, Back leaves the bath, Start opens the settings. Typing (say something, whisper, your name) needs a keyboard, and says so.

Elenwë and Juniper keep their VRoid skeletons (`model/Elenwe.glb`, `model/Juniper.glb`, made by `node scripts/godot/export_folk.mjs <dir with node_modules/three@0.128.0>`; needs `playwright`; takes about 4 minutes). `scripts/room_folk.gd` lays small movements over the pose they hold when the room opens: breathing, head and eyes that follow you within 4.5 m, blinking, and a nod with a moving mouth when they speak. If the two files are missing the old still figures stay. The chest turns toward you and she leans in a little while speaking.

Talk (E on them) works, with lines from the web room. `EXPOSURE` and `BOUNCE` in `scripts/room.gd` set the brightness.

The model comes from `scripts/unity/export_server.py` (see `unity/CircleRoom/README.md`); copy `CircleRoom.glb` and `CircleRoom.json` into `model/` afterwards. Then run `python3 scripts/godot/slim_glb.py godot/CircleRoom/model/CircleRoom.glb` (downscales textures over 1024 px, re-encodes JPEGs at q80, turns fully opaque PNGs into JPEGs; keeps the file under GitHub's 50 MB advice). Godot extracts the textures next to each `.glb` when it imports them; those `*_N.jpg/png` files are git-ignored and come back with `godot --headless --import`. To check the room: `godot --path . -- --test` walks about, works the furniture and saves pictures to `shots/`.

## In a browser

`play_web.bat` imports, exports the whole game for the web (`_web_out/`, about 930 MB, git-ignored) and serves it on port 8000; `serve_web.py` alone serves an existing export. Open `http://localhost:8000`, or the "On your network" address it prints on a phone on the same wifi. It needs the Godot 4.7.2 web export templates. It is the full game with nothing cut, and the browser holds all of it in memory (about 2.2 GB), so a phone may run out. The web build uses Godot's Compatibility renderer. Tested only on a desktop Chromium for boot.

## Where you left off

The game opens in the room you left it from: the circle room, the bath or any castle room, on the spot where you stood and facing the way you looked (`scripts/keep.gd`, `scripts/wing_keep.gd`, `user://room.cfg`). The rooftops, the forest and seats don't count: the last free spot before them does. Check: `parity:save`.

Dev tool, from any scene: `-- "--whatis=x,y,z,tx,ty,tz;..." --out=<folder>` puts a camera anywhere, saves the picture and names the pieces it sees, with the draws and triangles of the view (`scripts/what_is.gd`).

## Things in the room

Look and press E, as in the web room. `scripts/room_things.gd` holds the list, the pages, sitting and the quiet hints.

- **Matches** (`scripts/room_fire.gd`): strike one, then touch it to an unlit candle or the laid stove (it burns 9 s). The room starts as the web room does: stove cold, four candles lit, three waiting. A lit stove brings the kettle to the boil: a whistle, steam, now and then a steam wren.
- **Reading bench, turning shelf** (`scripts/room_cozy.gd`): pull the bench out and sit; turn the shelf by the blue door to wind the music box, and open the seashell on it for the Lantern Bath.
- **Seats** (cushions, desk stool, window seat; a step or E gets you up), **tea** (brewed in five steps from a cushion) and the **wash stand**.
- **Desk**: the letter and the journal. **Hidden** (`scripts/room_nook.gd`): the green book on the gallery opens a pocket room. The way to the bath is the seashell on the turning shelf.

These move the exported model's own nodes by name (`n1747` and so on): after a new export of the model, update the names at the top of `room_cozy.gd`, `room_fire.gd` and `room_nook.gd`. Check: `--thingstest`.

Longer reach than the web's, where its own cannot be met: the second sill candle, the candle behind the bed and the cushion against the hearth. The shell's pink light is dimmer.

Not ported: the keys for rain (1 to 3) and time of day (T), the exits to the attic hatch and the library balcony (those rooms are not in Godot), the room's room-wide draught, paper mobile, moth, beam creaks and owl, the companion coming to sit beside you on the bench, and the bedside tray (it never swings up in the web room either).

## Photo mode and the album

**P** (or a click of the right stick) takes every bit of interface off the screen and leaves a viewfinder: corner marks, thirds, a small line of what the lens is doing. Mouse and W A S D still move you, and T, R and H still change the hour and the rain, so you can wait for golden hour. `scripts/photo_mode.gd`.

| | Keys | Controller |
|---|---|---|
| Take the picture | E, Space, Enter or a click | A |
| Zoom | wheel, or Z and X | RB and LB |
| Tilt, and level again | comma and full stop; slash | |
| The look: natural, warm, faded film, black and white, cool dusk | Tab | Back |
| Soft background, focused on whoever is near the middle of the view (else what the cross-hair meets) | V | |
| Ask them to stand in front of you, one each side | F | X |
| Put the camera away | P or Esc | B or the stick again |

The look is a screen shader (`shaders/photo_look.gdshader`) over the finished picture, so it is in the photograph. The shutter is made in code, and the picture just taken slides into the corner as a print. Whoever is in the shot (head or chest on screen, 7.5 m or nearer, with nothing solid between) goes a little pink and says something; with both of them there are short exchanges (`REACT`, `BOTH` in `photo_mode.gd`). The camera works from bed, where the two of them lie beside you. It stays in the bag while you read or a moment is playing, and goes away by itself if one starts.

**The album** (`scripts/album.gd`) is a leather book on the desk, with the desk folded down (the desk is the part the letter and the journal lie on). It gets thicker as it fills, prints stick out of it, and the latest picture lies beside it. Look at it and press E: left and right (or A and D, or the D-pad) turn, Tab changes the frame (polaroid, dark mat, bare), Delete twice takes a picture out, O opens the folder, E or Esc puts it down. A caption is made from the hour, the weather, who was there and where you were ("A stormy night. With Elenwë and Juniper, in bed.").

Pictures are JPEGs in `user://album/` (on Windows `%APPDATA%\Godot\app_userdata\Circle Room\album`) with `album.json` beside them: when, hour, weather, who, look, caption, frame. Nothing leaves your machine. A self-check never touches it: it uses `user://album_test/`.

Check: `godot --path . -- --phototest` (needs a window, since it takes real pictures). Stills go to `shots/photo_*.png`, the photographs themselves to `shots/photo/`.

## Castle residents

Who stands where is `scripts/godot/export_residents.py` (STAGE, SEATED, PATROL; re-run it to write `data/residents.json`). `scripts/residents.gd` places them when a room opens: a real `model/folk/<id>.glb` if there is one, else a stand-in built by `scripts/npc_figure.gd` from the `look` colours (women: the Maren body and head re-coloured and re-proportioned; men: the neutral player body, which has no head, dressed in tubes laid along its bones, with a made head, hair, beard, hat, glasses). A spot that is not on a walkable cell moves to the nearest that is; seated ones (`SEATED`) sit on the library window seats.

`scripts/npc_idle.gd` is their life: breathing and sway, head and body turning to you within 4.5 m, and strolls (PATROL is how far from home, in metres) along A* routes that keep 0.3 m clear of the furniture, with a walk cycle; they stop and look at you when you come near. You cannot walk through them (`wing_walk.gd`). Talk (E) goes greeting for the hour, then gossip, weather (rain lines in the rain), hints, round again, and they say goodbye when you walk off.

Dev tools, from a wing scene: `-- --npcshots [--shotlist="x,y,z,tx,ty,tz;..."] [--out=<folder>]` (pictures of the residents, or from given places), `-- --npcwalklog [--secs=60]` (where they are every 5 s) and `-- --npcwalklog --talklog` (five talks each), `-- --noresidents` (leave them out, to tell whose failure a check is).

## Rainy days

One switch for the whole castle (`scripts/rainy_day.gd`, Engine meta `castle_rain`, set from the mood you choose in any room by `wing.gd set_mood`; a room opens in the weather the castle already has). When it rains people come indoors: `scripts/godot/export_residents.py` (`RAIN`, `RAIN_STAY`) gives each mover a rainy-day room, spot, facing and first line, written into `data/residents.json` as `rain`. Library: +Moreau, Thorne, Ross (nine in all). Dining hall: +Pike, Osei. Greenhouse: +Vale. Entrance Hall: only Tolliver stays (four on a dry day), the garden is empty and the observatory shut. `residents.gd weather()` moves them; each move waits until you are not looking at the spot (25 s at most). The garden turns misty in rain (`wing_garden.gd _misty`) and drops its birds and chimes (`room_air.gd`). Another weather system only needs to call `RainyDay.set_raining(bool)` and `Residents.weather(bool)`. Check, once per wing, headless: `godot --headless --path . res://scenes/wings/<room>.tscn -- --rainytest`. Pictures: `... -- --npcshots --weather=rain|dry --shotlist="x,y,z,tx,ty,tz;..."`.

## The castle's day and night

One clock for the whole castle (`scripts/castle_time.gd`, the autoload `CastleTime`): the hour you leave one room at is the hour in the next, and it is saved in `user://clock.cfg`. An hour still takes 75 s; in the circle room T sets it and H holds it. `--hour=H` starts at an hour and `--holdclock` holds it. While a self-check runs, rooms without their own sky hold the hour they were given (`--clockruns` lets it run).

`scripts/rhythm.gd` lives in every castle room and the tower hallway. At dusk the candles and lanterns light themselves one by one, nearest the door first, with a small catch of flame; late at night they go out one by one, furthest first, and the night light by the door stays burning low until dawn; the big fires sink to embers. After midnight the people of the hall have gone to bed (Pip, Bartleby and, in the observatory, Moreau stay up) until 6 am, and the room says so when you come in. It scales whatever the room's own hour, weather or flicker gave each light, so it works with them; a candle you light yourself at night stays lit until the castle's next change. The bedroom's candles are yours alone. Hours per room, hearths and night lights: `data/rhythm.json`. Which rooms pick which look for the hour is the weather's code. Check: `godot --path . res://scenes/wings/<room>.tscn -- --room=<room> --rhythmtest [--shots] [--rhythmlog]`.

## The Lantern Bath

Open the seashell to go to the bath; the pine hatch in the bath goes back, and Backspace does too.
In the bath: look and press E for the seats, basins, mirror, duck, shell, House Rules and Elenwë and Wynn; look at the tub steps to sit in. Four presses of E run the wash
(warm + hair, back + rinse, towel, tea); Q stands you up early. While the hair and rinse parts play, one extra E is offered (blow the foam off your nose; splash her, gently). Talk, the basin, the duck and the shell are in `scripts/bath_play.gd` (check: `res://scenes/bath.tscn -- --bathplaytest`). `-- --second=maren` swaps Maren in for Wynn.

People come from `scripts/godot/extract_folk.py`, their lines from `scripts/godot/extract_bath_lines.js`. Code: `scripts/bath.gd` (room), `folk.gd`, `bath_use.gd` (things you use),
`bath_wash.gd` (the ritual), `bath_water.gd` (water, lion, steam, foam, bubbles), `bath_sound.gd`. Every line shown goes through `BathUse.clean`, which drops stage cues such as [giggles].

## The other rooms

The observatory, potion lab, greenhouse, overgrown garden and library, ported from the web pages. Climb to the gallery and use the small door (E, then a number), or start in one: `godot --path . -- --room=observatory` (`potion-lab`, `greenhouse`, `garden`, `library`). Walk, look and E as usual; number keys (T and G where the room has them) change the weather or hour; arrows turn pages; J opens your journal; Esc gets up; Backspace or the room's own way out comes back.

One pipeline serves them all. `python scripts/godot/export_rooms.py` serves the web game on port 8793; opening `/web/<room>/index.html?export&w=1&nostart` makes the page step itself by hand, use every interactable, and save what it said, played and moved, with the model, to `model/wings/<room>.glb` and `.json` (pictures go to `model/wings/tex`, named by content, so rooms share them). The library takes about ten minutes. Export only the room whose web page changed.

`scripts/wing.gd` (room), `wing_walk.gd` (you) and `wing_door.gd` (the door) play it. What a room works out afresh each time is ported by hand in `wing_<room>.gd`: the telescope and drizzle; brewing and the recipe book; herb beds, watering can, mister, Gerald and the storm flower; rain and the moonkoi crumb; the match and candles, globe, carving, clock, rune and floating books. Everything else replays in the order recorded, with the random lines drawn during the export. Not carried over: web sound beds (a few loops stand in), library recordings that live only in `library-sounds.js` (the nearest recording in `assets/audio` is used), saved secrets between visits (only the recipe book is saved), and the rooms behind other doors (those say the way is stuck).

Check one room (a few minutes): `python scripts/godot/grid_run.py --path godot/CircleRoom --scene res://scenes/wings/<room>.tscn -- --wingtest --room=<room>`; the door: the same with only `-- --doortest`.

Mends made when a room loads (`scripts/wing_mend.gd`, the garden's planting in `wing_garden.gd`): the tower kit's walls are turned the right way round (they were wound inside out, so you saw the outer wall 60 cm away) and every opening gets a sill and head; the armchairs get rounded edges; the library clock shows its whole dial; the greenhouse's glove sign faces the room and its hanging ring stops above the plants; the garden's cone trees, ball bushes and primitive flowers are rebuilt as rounded medium-poly shapes in the web's colours; in the potion lab the ladder rolls aside before a drawer behind it opens. `model/wings/<room>_keep.json` lists the floor cells where you would stand in something; they are taken off the web room's floor, and after any ride, getting up or floor change you are put back on the floor.

Clips and traps: `... -- --wingcliptest --room=<room>` walks every cell you can reach and sits on every seat against the room's real triangles (eye into things, body through furniture, floor under your feet, moving parts through still ones, getting up and walking away), photographing each kind of hit; `--out=<folder>`, `--survey` (pictures from everywhere), `--look=x,y,z,tx,ty,tz;...`, `--perf` (frame cost from fixed places). After a new export, run it once with `--bake` to rewrite the room's `_keep.json`.

**The tower hallway** (`scripts/castle_run.gd`, the library below it `scripts/castle_run_library.gd`; `data/castle.json` "run"). The blue door in the den opens by itself as you make for it, onto the library's top floor: an open rail over a light stand-in of the library, then arches, narrow windows, a lantern-lit end with a window seat, and the stair head down to the Entrance Hall (the library's "climb up to the top balcony" arrives there too). A companion you have asked over (F) walks it with you and remarks on the library. Check: `grid_run.py --headless --path godot/CircleRoom -- --hallwaytest`; with a window, `-- --hallwaytest --look[=u,y,z,tu,ty,tz;...] --out=<folder> [--sky=hour,rain]` for pictures and `--hallwaytest --perf` for the frame. Its sound: `audio_check.gd --audiotest --only=hallway`; its doors: the castle walk (`--castletest`).

## Movement, steam and bubbles

**Circle room.** The companions breathe, blink, watch you and fidget. Look at one and press **F** to ask her over (F again sends her home); **G** brings both running to hug you (so does one you asked over, when she arrives); lines in `data/hug_lines.json` (`python scripts/godot/make_hug_lines.py`). Now and then one takes a turn about the room. `scripts/circle_walk.gd` (Godot's AStarGrid2D over the floor plan; standing poses in `data/circle_poses.json`). Steam rises from the kettle, teapot and cups (`scripts/steam.gd`).

**Being with them.** Look at a companion and press **E** for her menu: talk, flirt, hold, kiss, pat her head, dance, a story, stay close, or say something of your own (number keys, W/S and E, or the mouse; Esc closes; E hurries a line). Look at the bed and press **E** to get in; E again for the bed menu: goodnight kisses, a hand on the quilt, tucking in, a story, whispering, sleep, get up. Affectionate and never sexual, with the web room's lines (`scripts/together.gd`, `data/together.json`, `model/BedLinen.glb`; made by `export_anim.py` with `?together`, then `node scripts/godot/extract_together_lines.mjs`). Hearts are kept in `user://together.json`. Check: `godot --path . -- --bedtest`. Their cheeks warm when something lands.

**Between visits** (`scripts/together_more.gd`). One of them greets you at the door and picks up what you told them last time; "do you remember" shows what they keep and lets you ask them to forget. Cups at the tea table leave leaves to read; you can watch the stars, find a hairpin and a violet to give, and spin the bottle. Check: `godot --path . -- --moretest`.

**What they say** (`scripts/together_words.gd`, `scripts/together_chatter.gd`; lines from `web/shared/companions`, merged into `data/together.json` by `node scripts/godot/extract_together_lines.mjs`). Hearts take points with a daily cap and never fall; pet names grow with them; they ask your name once, mark milestones, ask after what you told them and forget when asked. Left alone they notice you and what you move, chatter, and talk to each other; there is bed talk, bedtime, a goodbye at the seashell, Juniper's stories and the pack's dares. The room sets the rest off: the weather and hour keys (night and storm talk follow the sky), the bench, the shelf, both music boxes, the green book, the tea tin, the kettle, a finger by a new flame, the den's hidden hatch, getting into bed, holding hands, and a reading from Elenwë. There is no fog, clear sky, snow or wind in this room, so those lines stay unsaid. The last eight lines you type are kept (forgotten when you ask), their voices are small notes (`scripts/voice.gd`), and the hand-holding dare lasts into the next round. Checks: `--dialoguetest`, `--triggerstest`.

**Evening rituals** (`scripts/evening.gd`, which the room loads in place of `together_chatter.gd`; lines and book pages in `data/evening.json` from `python scripts/godot/make_evening.py`). Look at either of them, E, "Do something together…", "An evening together…":
- **A bedtime story**: into bed, pick a book from the shelf (five real books from `books/`, read page by page; a bookmark per book), the other one chimes in; another page, lie quietly, or fall asleep. Also in the bed menu as "A bedtime story from the shelf…".
- **The observatory balcony** (`scripts/evening_balcony.gd`): a balcony, dome, telescope, sea and sky built far out in this scene. Look round the sky; the constellation in the middle of your view lights up, E to hear about it, Q to move on. Then a shawl, cocoa, a shooting star, a wish and "how was your day out there"; back down to wherever you were.
- **Bath night** (`scripts/evening_bath.gd`, added to the bath when the ritual sends you there): the salts you pick colour the water, candles float, Juniper kneels by the tub with tea. E on her for a paper boat that carries off a worry, on the tray for a cup of Hush, by the hatch to towel off; however you leave, you come up straight into bed with them.
- **Tea with Juniper**: four blends; warm the water and steep, pressing E when the mark is in the green; honey, milk, lemon or nothing; three stars, the best cup of each blend kept.

Check: `-- --eveningtest --ritual=story|tea|balcony` (`[--book=lantern]`), and `--scene res://scenes/bath.tscn -- --eveningbathtest`. Pictures in `shots/evening/`.

**Lantern Bath.** The wash is a recording of the web bath played back (`scripts/bath_take.gd`, `data/bath_take.json`, `model/LBTake.glb`): walking, arm reaches, pouring and scrubbing, the towel, your own body and linen, where your eyes go, lines and sound cues. Elenwe wears the web bath's slate crossed-halter bikini and Wynn a white terry bandeau, wrap skirt and wrapped-towel turban (`shaders/swimsuit.gdshader` styles 1 and 2, `Folk.wear_towel`). Both wait wading in the tub; when you sit they run up, take an elbow each, walk you down the steps while the view turns to watch, then climb out and kneel at the rim (all in the recording, re-made with `export_anim.py`). Wynn is a ghost (`scripts/wynn_ghost.gd`, `shaders/wynn_ghost.gdshader`): one solid shell with a rim light and pulse, a weighted float, trailing hair, mist below the knees only, wisps and her own small light that answer her talking and the pipe. She is never see-through: the dress and shorts are opaque, and the skin under the dress is drawn as cloth too (design bible section 20, rows 42 and 49). Check her alone: `grid_run.py ... --scene res://scenes/bath.tscn -- --bathtest --ghost`. With `-- --second=maren` there is no recording, and the plainer wash in `bath_wash.gd` runs. There the attendants reach with `scripts/bath_reach.gd` (the two-bone arm reach from PR #175, laid over `bath_folk.gd`'s poses): a hand to your hair, shoulders and back, the rinse jug, the towel (both hands) and the cup. `-- --test-reach` checks a hand gets to its point. Not seen on a GPU.

**The pipe** (`scripts/pipe_ritual.gd`). Look at the herb tray by the settee and press E, or press E after the tea to ask for your pipe. Pick one of six magical plants (or two), hold E to grind, press E for each pinch and press, strike a match and hold E until the ember catches. Lying back: hold E to draw and let go to breathe out (a quick puff makes a ring, a deep breath the plant's shape, far too long a cough); F pops a shape you look at; the choices work like the companion menu (`scripts/pipe_menu.gd`: pointer, W S, E or Enter, numbers); Esc goes back one step and asks before ending; hold the right mouse button to look about. In the smoke menu, "Breathe the next one out for them to share" turns your next full breath into a cloud between them; both purse their lips and draw it in as wisps, a little coy about it. Their pipe hand comes in across the stem and closes round the bowl from below. The herb is fictional and everyone is an adult. Plants, lines and shapes come from `data/pipe.json` and `model/PipeSet.glb` (made by `export_anim.py`, then opening `web/shared/pipe-ritual-demo.html?export` on its server). The tray stays set out all the time; Wynn's bubble cloud rests while the pipe is out. Check: `godot --path . res://scenes/bath.tscn -- --pipetest`.

**Body and mirror.** Your own body (`scripts/bath_body.gd`, `model/folk/player-body.glb` from `extract_folk.py player`) shows in the tub and while you wipe the mirror, never on the settee or while you smoke. It always wears a solid linen wrap from the neck to just above the knees (`Folk.wear_swimsuit` with `wrap`, drawn by `shaders/swimsuit.gdshader`).
The mirror (`scripts/bath_mirror.gd`): E on it steps you up, your hand draws a figure eight through the fog (low at the edge of your view), and the cleared glass shows the room from a mirrored eye (a small SubViewport that leaves your own headless body out); under the fog the room shows faintly; the fog creeps back. With the recorded wash, the tub body is the recording's own.

Check: `godot --headless --path . scenes/bath.tscn -- --bath-test` (state and bone positions only).

**Outside, weather and the hour** (`scripts/sky.gd`, `scripts/outside.gd`). The windows and the open roof show the web room's headland (`web/tower/exterior.html`) drawn in its own world behind the glass, with parallax as you walk; the redwood models are in `model/kitchen/` with the kitchen's shelves and fire pit (credits in `model/kitchen/CREDITS.md`), so an exported game has them; `web/assets/forest/` is the fallback, then plain cones. An hour takes 75 s, as in the web room. `scripts/room_fix.gd` closes the see-through cracks in the exported model. Check: `-- --outsidetest`.

**One sky for the whole castle** (`scripts/weather.gd`, `scripts/weather_room.gd`). The hour, the weather (clear, drizzle, rain, storm, fog, snow) and the season are the castle's, not each room's: the first room sets them, every other room starts in them and keeps following them, and choosing a look in a room (its number keys, T, R) sets them everywhere. The hour comes from the castle clock (`CastleTime`) where it is there. What the rooms make of it: the library's sky panel shows the real sky (`shaders/sky_panel.gdshader`); rain and storms get into the Entrance Hall (a drip from the lintel into Wynn's copper pail, wet flagstones spreading from under the great doors, `shaders/puddle.gdshader`, and gusts that knock the doors and lean the candle flames); in winter snow lies on the garden and on the headland outside the circle room's windows (`shaders/snow_cover.gdshader`), builds while it snows (6 in the garden) and slowly goes in rain; the Tree Court maple through the Dining Hall windows is green in spring and summer, red in autumn and bare and white in winter. `--weather=storm,22[,winter]` starts a room in that sky; `--season=winter` sets the season. Checks: `weather` and `weather:hall`.

## The rooftops

A night walk over the leads, battlements, bridge, balconies and the lookout tower: `scenes/rooftops.tscn`, reached from the tower hallway ("Up to the Leads") or by the Top Balcony door. E uses, T changes the hour (night, dawn, golden hour), R the weather, Backspace goes back inside. Check: `godot --headless --path godot/CircleRoom res://scenes/rooftops.tscn -- --rooftest`; pictures: add `--out=<dir> --sky=hour,weather` with a window.

## Checks

All of them, headless, one line per check, exit 1 if any failed (from the repository root):

    tools/run_godot_checks.sh                          every check, two at a time, through the debug grid
    tools/run_godot_checks.sh parity:load test         just these
    GODOT=/path/to/godot tools/run_godot_checks.sh     without the grid (another machine, continuous integration)
    python scripts/godot/grid_parallel.py --list       every check name and the exact command it runs

One at a time: `python scripts/godot/grid_run.py --headless --path godot/CircleRoom ...` with what follows.

| Name | What follows | What it covers |
|---|---|---|
| `web` | (`node scripts/godot/extract_web_parity.mjs --check`) | `data/web_parity.json` matches the web game |
| `paritylist` | (`python scripts/godot/parity_list.py --check`) | the feature list `data/parity.json` is complete and `docs/godot_parity.md` is made from it |
| `parity:load` | `--script res://scripts/parity.gd -- --load-test` | scenes, scripts and models load clean, nothing missing |
| `parity:lines` | `... -- --lines-test` | every web line, word for word, and it fits the screen |
| `parity:objects` | `... -- --objects-test` | circle room furniture and objects where the web room has them |
| `parity:interact` | `... -- --interact-test` | every web prompt, and the thing in view when it shows |
| `parity:save` | `... -- --save-test` | save and load round trip (headless in a grid cell only) |
| `parity:anim` | `... -- --anim-test` | bones, breathing, looking, walking, the attendants' poses |
| `parity:sit` | `... -- --sit-test` | every seat, yours and the attendants' |
| `parity:passable` | `... -- --passable-test` | every area and prompt can be walked to, both doors |
| `parity:bathsteps` | `... -- --bathsteps-test` | mirror, House Rules, Backspace |
| `test`, `bedtest`, `moretest`, `tourtest`, `thingstest`, `dialoguetest`, `triggerstest`, `settingstest`, `spintest`, `outsidetest`, `doortest`, `hallwaytest`, `fuzztest`, `bonestest`, `dresstest`, `triptest` | `-- --<name>` | the circle room and what is reached from it |
| `eveningtest+ritual=story`, `…=tea`, `…=balcony`, `…=afterbath`, `eveningbathtest` | `-- --eveningtest --ritual=<one>`; the bath scene for `--eveningbathtest` | the evening rituals |
| `bathtest`, `bath-test`, `pipetest`, `bathplaytest`, `bathtourtest`, `bathsettingstest`, `bathfuzztest`, `bathbonestest` | `--scene res://scenes/bath.tscn -- --<name>` | the bath |
| `feat:<feature>` | `-- --featuretest --feature=<feature>` (the bath scene for wash, mirror, pipe, tub) | one feature: talk hug kiss pat dance walk bed tea stars bottle gifts greet desk tea_table lanterns roof curtains safety menu kissframe leave waltz wash mirror pipe tub |
| `wing:<room>` | `--scene res://scenes/wings/<room>.tscn -- --wingtest --room=<room>` | one of the other rooms |
| `rhythm:<room>` | `--scene res://scenes/wings/<room>.tscn -- --rhythmtest --room=<room>` | a day and a night there: candles at dusk, lights out, the people in bed (entrance hall, dining hall, library) |
| `castle` | `--scene res://scenes/wings/entrance-hall.tscn -- --castletest` | every castle door, both ways, and walk lengths |
| `audio` | `--script res://scripts/audio_check.gd -- --audiotest` | sound |

By hand, with their own options: `--cliptest`, `--bathcliptest`, `--wingcliptest` (what passes through what), `--bubbletest` (the kitchen's pictures), `--residentstest` (shelved, FWI-257). A new parity check extends `scripts/check_base.gd` and is listed in `scripts/parity.gd`.

## Things to find

Every room is scattered with small things to find, read and try (`scripts/discover.gd`). Nothing is marked or listed:
look and press E. In each room you may find:

- **Things to read**: notes and letters, recipe cards, field notes on the castle's creatures, the written books in `books/` (arrows turn the pages), single books from the 300-title catalogue, tea tins and potion jars with their labels, pressed plants, star charts, signs and brass plaques, and old carvings and chalk by past students. Signs, plaques, carvings and labels are readable in the room itself.
- **Working magic**: a wind chime that plays by itself, a quill that writes a line on the page under it, a cup that fills itself with a named tea, a snow globe of the castle, an orrery, a lamp whose flame changes colour, a paper bird that flies a loop round you, an hourglass whose sand runs up, a fern that leans toward you, a music box, a tiny bell, floating candles, a broom that sweeps a circle, an inkwell whose ink climbs out as a wren, a compass that points to Wren Tower, a jar of glow motes, a lost rain cloud in a jar, sleepy portraits that wake with a line, and a floating key that drifts toward the nearest secret you have not found.
- **A Finding Charm** (a little scroll in every room): read it and unfound things nearby glint for a few seconds.
- **Tarot**: a deck in your room and the observatory deals a three-card reading.
- **Secrets**: two or three things to do in order (a clue on a pinned note or a carving, a carved wren or brass knob to press, then the hiding place itself), after which a wall panel swings open, a loose stone slides out, a drawer opens or a puzzle box lifts its lid. Some need the right weather or hour. Riddle boxes open on the answer's word. Six puzzle boxes have their code in another room (the moon box in the observatory, the bread tin in the dining hall, the lantern-keeper's box in the library, the seed box in the garden, the star-salt box in the potion lab, and a box in your own room from Elenwë and Juniper).
- **The curio shelf** by your desk holds the keepsakes you take from opened secrets; look at one to read it again.

**The wren trail.** Nothing is marked, but the castle leaves a quiet hint: take a secret's keepsake and a small carved wren appears beside the place, its beak turned toward the nearest secret in that room you have not found (it turns again as you find them). When a room is done, its wrens look up and say which room the next one waits in. A wren on top of the keepsake shelf at home starts the trail; in a later room, once you have brought something home, one more sits on the wall nearest the way in. `--discovertest --trail --out=<folder>` photographs the wrens and shelf after every secret is taken.

**The Portrait Hall's paintings** (`scripts/portrait_life.gd`, added by `wing_portrait_hall.gd`). The five paintings breathe a little, shift in their frames and now and then yawn. Stop in front of one and it murmurs a line (once, then a rest of 45 s). The cook, the astronomer and the apprentice sometimes murmur a hint at a hidden way (the Dining Hall rosette, the garden hoist, the library book that isn't a book); those are secret nudges, so cozy mode leaves them out. Every minute or two one portrait (never the cat) slips out of its frame to go visiting: the frame stands empty, a neighbour says so if you are near, and it comes back saying something. Check: `-- --portraitlifetest`; `--noportraitlife` turns it off. There are no moving staircases (a standing decision in the design bible): the castle's stairs stay where they are.

**The keepsake shelf** (your room) grows a row as it fills (up to 42 places, one spare row always) and fills live as you take things in the bedroom. A ledger on its top plank lists every keepsake by room, however many.

**Little things to keep** (`scripts/trinkets.gd`, `data/trinkets.json`, made by `scripts/godot/make_trinkets.py`). Fourteen small collectibles, about one to a room (a slim book of rain poems in the Library, a brass lamp token in the Entrance Hall, a bell the size of a thimble in the Bell Gallery ...), each with a few lines of cozy lore tied to the castle and its people. They sit on surfaces already baked for discover.gd, with a faint warm glint. Look and press E: you read the lore, it goes in your pocket and a line goes in your journal. J in a castle room ends with "Things I have kept" (a few to a page); nothing counts or names what is left. Kept in `user://trinkets.json`; `--notrinkets` leaves them out. Hooks for the journal and map: static `Trinkets.catalogue()`, `found_ids()`, `is_found()`, `count_found()`, `total()`, `found_entry()`, `pages()`, and nodes in the group `trinket_listeners` hear `on_trinket(item)` as each is kept. Check: `trinkets:<room>` in the grid (`-- --trinkettest` in that room's scene).

What you find goes in the room's journal (J), and is kept in `user://discoveries.json`.

**Hidden ways between rooms** (`scripts/passages.gd`, `data/passages.json`). Four ways join far rooms so the castle loops back on itself: the Servants' Passage (Dining Hall panelling to a bookcase door in the Library), the Dumbwaiter (Dining Hall to the Greenhouse), the Gardener's Hoist (Overgrown Garden to the Observatory) and the Long Way Round (Potion Lab to the Garden). Nothing is marked. A panel that is a door has a hairline round it and a rosette that is a little different; a lift is a hatch that looks like a cupboard. Find one end, open it, go through (behind the loading screen); the far end then stands open for good, and what you have found is kept in `user://discoveries.json` under `passages`. To add one, put a link in `data/passages.json` with an end in each room (`at` [x, z], `face` in degrees, kind `jib` or `hatch`), then look at it with the check. Check a room: `-- --passagetest` (every end here opens, has floor where it lets out and leads to a room that can be entered; add `--out=<folder>` for pictures of each end shut and open), and `-- --passagewalk --way=<link>` goes through one and checks you come out standing at its other end.

How it is made: `python scripts/godot/make_discoveries.py` writes `data/discoveries.json` from the repository's content packs (`data/secrets.json`, `data/text/`, `books/`, the recipes, herbarium, bestiary, star atlas and tarot) and `scripts/godot/discover_extra.json` (room-specific notes, carvings, plaques, curios and 36 small secrets). Where things sit comes from `data/discover_spots/<room>.json`, found by `godot --headless --path . <room scene> -- --discoverbake` (flat tops at table and shelf height beside the floor you walk on, flat walls at eye height, the floor's edge). Re-run the bake after a room's export changes, then the generator. Check a room: `godot --headless --path . res://scenes/wings/<room>.tscn -- --discovertest` (uses every thing and opens every secret); with a window, `--out=<folder> --shots=<n>` also photographs them.

## The castle map

**N** opens the castle map from any room (N or Esc puts it away; A and D, the arrows or the wheel turn to another floor). It is optional, it is never on screen unless you ask, and it holds no goals. It draws itself from what you have done (`scripts/castle_map.gd`): a room you have been in is shown with its name (`Journal.visited`, which every room writes on your first visit); a room that a door of one of those leads to, which you have not been in, is a dotted outline with a question mark and no name; the nine hidden rooms are not drawn until you have found them. Halls and doors are lines between rooms (solid once both ends are known, dotted when one is not), and a stair up or down off the floor is a small arrow on the room. Places are `at` and `size` in `data/castle.json` (the hub plan's `AT`, `scripts/godot/hub_rooms.py`, and the other room generators write them), grouped into floors by the height of a room's floor.

Errands (`scripts/quests.gd`) show on the map as a small red ribbon on a room that holds a goal of an errand you have taken up and not yet met, but only once you have been in that room; the map never says where something is that you have not seen. Check (no window): `godot --headless --path . res://scenes/map_check.tscn`.

## Library discoveries: the forbidden book, the missing page, the Quiet Shelf

Three linked discoveries in the library (`scripts/library_quests.gd`; every word is in `data/library_quests.json`). They are discoveries, not quests: no log, no marker, nothing says they exist, and nothing can fail. Spoilers follow.

1. **The forbidden book.** On the second gallery's east wall, in the bay north of the lamps, a grey book (*The Quiet Index*) is chained to a shelf. Its clasp is a small brass wren that takes the little brass key from the Lantern Nook (the library's own `has("key")`). Without the key you only look at it. With it, the clasp opens and the book can be read: the founders' list of the books they kept off the open shelves, with its third leaf torn out and a note on the stub saying it was taken to dry by the great fire.
2. **The missing page.** The torn leaf, scorched at the edges, leans against the chimney breast on the mantel. Take it and read it: it says how the Quiet Shelf opens. Back at the book you can slip it into its stub, and the book then reads whole (five pages). Book and page work in either order.
3. **The Quiet Shelf.** Three brass lamps on the east wall (marked A.W., I.M., C.S., in the order carved over the hearth) open a bookcase when lit in the order the founders came to the headland: **I.M., A.W., C.S.** (the page says so; the carved order is a joke on Ansel and gets a "Ha"). Wrong orders just go out again; snuff lit lamps to begin again. The bookcase swings in on a small secret room (about 2.9 × 2.5 m, in the same gallery, behind the wall): four banned books to read, the readers' book (read it, then sign it for a reader's card that goes on the curio shelf in Wren Tower), a note from Ingrid Marrow, a lamp, a warm cup, an armchair and three glow moths.

How it is built: the wall is one picture (`n5`); the script cuts a doorway out of it with the same shelves on both sides of the cut (and the cut-out piece, hung on a hinge, is the door), builds the room behind it with the Entrance Hall's materials, and opens the floor cells (`Castle.set_floor`, level 1) when the door opens. Notes that `discover.gd` would have pinned to that stretch of wall are left out (`discover.gd`, `setup`). What you did is kept in `user://discoveries.json` (`lq_*` in `found`) and in your journal. Check: `godot --headless --path . res://scenes/wings/library.tscn -- --questtest`; with a window (xvfb-run is enough) add `--out=<folder>` for pictures along the way.

## Settings, controller, saving, sound

`scripts/extras.gd` adds these to both rooms.

- **Settings** (`scripts/settings.gd`, the `Settings` autoload; `settings_menu.gd`): kept in `user://settings.cfg`. Sound goes through the Music, Ambience and Effects buses (`default_bus_layout.tres`); each player is put on one by its file name.
- **Picture quality** (`scripts/render_look.gd`): Low, Medium, High and Ultra, in one table (`TIERS`). Ultra is path traced on cards with ray hardware and High at its finest on others; the tracer eases itself (one bounce fewer, then a smaller size) if frames stay under 28 a second. "Drawn size" brings a smaller picture back to full size with FSR 2. `-- --look=0` to `3` picks a level for one run; `-- --looktest --out=<folder>` times and photographs all four in the room you open.
- **Path tracing** (`scripts/path_light.gd`, `path_scene.gd`, `path_paint.gd`, `path_plain.gd`, `shaders/path/`): Godot's own ray pipeline, no changed engine. `path_scene` reads the room's meshes, lamps, windows and people into ray structures a little each frame; `path_light` traces half-size with two bounces, then smooths over time and space; `path_paint` adds a few lines to each material's shader so the traced light falls on it in place of the flat fill. Materials it cannot rewrite (glass, water, smoke, refraction, detail layers, billboards) keep Godot's light. A lamp with no shadow map is the tracer's, and gets true shadows. Lights in the group `fake_bounce` go out. After editing a `.glsl` run `--import` once.
- **Walking** (`scripts/gait.gd`): one walk for every area: gathering pace, settling, the head's dip on each footfall, footstep timing, strolling with the stick half over, press-once-to-hurry.
- **Keys of your own**: the rooms listen for the keys they were written with; `Settings._translate` turns a moved key back into that one. Show a key to the player with `Settings.key_name` or through `Subtitles.say_prompt`, never as plain text.
- **Hearing**: `ear.gd` muffles a 3D sound that has something solid in the way; `captions.gd` writes sounds in words when that is on (add a new recording's words to `SAY`); `pad.gd` `SHAKE` says which sounds are felt in the controller.
- **Subtitles** (`scripts/subtitles.gd`): every spoken line in both rooms has one style, a soft backing and the speaker's colour; "Subtitle size" in the settings; the lines move to the top of the screen when they would cross a face.
- **Controller** (`scripts/pad.gd`): InputMap actions turned into the game's own keys through `Slot`, so other scripts need no changes. On-screen prompts still name the keys.
- **Saving** (`scripts/keep.gd`): `user://room.cfg` keeps the room you left from, where you stood, the circle room's furniture, candles, stove, reading bench, shelf, the hour, the weather, whether the clock runs, and the violet in your hand; written every 10 s and on leaving. Position is restored when the game starts. Hearts, gifts and memory stay in `user://together.json`. Not kept: where the companions walked to.
- **Sound** (`scripts/room_air.gd`: sea, rafters, foghorn and a night-time owl, the downstairs fire, footsteps, rain in the bath; `scripts/sky.gd`: the weather, with drizzle, steady and storm recordings of the roof and both windows, the open-air rain under an open roof, drawn curtains softening the bay, storm wind, rattling windows and thunder 3 to 10 s after the lightning; `music.gd`: three of the web game's pieces, played live, with rests between them, "Wrenhaven, Quietly" in the circle room outside bed). The weather and thunder sit under the music. Recordings are copies from `assets/audio/`. The other rooms: their loops are `AMBIENT` in `wing.gd`, what is heard there now and then is `EVENTS` in `room_air.gd`, and the same music, chosen by hour and weather. Going through a door (`settings.gd`, called from `loading.gd`): what you hear goes with you, a looping recording is at the same place in every room, and the two rooms' air cross-fade; a music piece both rooms share goes on. M turns the sound off in every room. The whole of it is checked by `grid_run.py --headless --path <this folder> --script res://scripts/audio_check.gd -- --audiotest`, which cannot judge how it sounds.

Check: `grid_run.py --path <this folder> -- --settingstest`, and `... --scene res://scenes/bath.tscn -- --bathsettingstest`.

**Debug grid.** Check the game only this way: `godot --fixed-fps 30 --path . res://scenes/grid.tscn`, four copies in a 2 x 2 window. Fifteen checks (room walk, bed, memory, greeting, room tour, bath, body and mirror, pipe, bath tour, random key mashing in both rooms, bone watching in both, clothing, round trips) are dealt between the four windows twice each (`-- --rounds=`), with live counts, a total bar and `shots/tally.md`. Runs that pass are recorded in `shots/passed.md`. Failed checks are run again only after their fix is merged (`-- --rerun-failed`; `scripts/godot/grid_parallel.py --rerun-failed` refuses while a fix is unmerged or nothing changed). It always runs flat out. Animations, walks and waits play twice as fast in debug (`-- --speed=`); every game step is the same 1/15 s however fast the machine gets through them; the views are drawn only for the snapshots (every 0.1 game-seconds, `shots/film/run/`). Each failure goes into `shots/ledger.md` as it happens, with the number of the test and the film around it, to be confirmed afterwards. Once the pictures have been looked at, `python scripts/godot/clean_photos.py` deletes every one that was never used or whose ledger line is marked fixed or dismissed. A second grid, `-- --scan --rounds=1`, plays through tours, key mashing and the activities to look for weak design, keeping its files in `shots/scan/`. To test one feature on its own, where it is: `--grid=feat:kiss,feat:roof,feat:pipe` (or `grid_run.py ... -- --featuretest --feature=kiss:juniper`; names in `scripts/feature_check.gd`). With `-- --stay` each window can be driven on its own: `python scripts/godot/grid_cmd.py "all status" "8 run room" "8 tap E" "all photo look"` (verbs in `scripts/grid.gd`). After a run, `python scripts/godot/ledger.py` adds its failures and script errors, with timestamps, to `shots/ledger.md` for review before they go to Linear. Checks run by `grid_run.py` and `grid_parallel.py` also run flat out; add `--watch` to either to hold them to twice real speed so you can follow them. A wait for a room to load counts real seconds (`Loading.wait_for`), never game seconds. Scripts ask `scripts/slot.gd` for keys, flags, scene changes and quitting; new code should do the same.

**At most nine game windows** run at once, in the grid or through `grid_run.py`.

**Unified version only.** `grid_run.py` will not launch a copy that is behind `claude/godot-anim`: commit, merge it, then launch.

**Key moments.** Every checking run keeps its own pictures of key moments with an index (`shots/moments/<check>_<process>/index.tsv`: when, why, camera, words on screen), so a problem can be diagnosed from the run that showed it instead of running it again. `-- --moments=0` turns it off.

**Key moments.** Every checking run keeps its own pictures of key moments with an index (`shots/moments/<check>_<process>/index.tsv`: when, why, camera, words on screen), so a problem can be diagnosed from the run that showed it instead of running it again. `-- --moments=0` turns it off.

**Key moments.** Every checking run keeps its own pictures of key moments with an index (`shots/moments/<check>_<process>/index.tsv`: when, why, camera, words on screen), so a problem can be diagnosed from the run that showed it instead of running it again. `-- --moments=0` turns it off.

**Key moments.** Every checking run keeps its own pictures of key moments with an index (`shots/moments/<check>_<process>/index.tsv`: when, why, camera, words on screen), so a problem can be diagnosed from the run that showed it instead of running it again. `-- --moments=0` turns it off.

**Debug board.** `scripts/godot/debug_board.py` is shared by every worktree: `grid_run.py` records each run there (`_worktrees/DEBUG_BOARD.md`) and refuses one that is already running, passed or failed on the same code; `claim` a problem before fixing it, mark it `fixed` and `merged`.

**Companion checks** (through `scripts/godot/grid_run.py`). `-- --spintest` (no bone or figure spins, in either room), and `-- --featuretest --feature=greet|safety|menu|kissframe|leave|waltz|bottle`. Legs are the web's simple swing, `scripts/simple_walk.gd`; your body at spin the bottle is `scripts/own_body.gd`; holding Esc leaves a long moment.

**Making the data again:** `python scripts/godot/export_anim.py` (instructions at the top of the file), then `python scripts/godot/extract_folk.py wynn maren elenwe player`.

**Checks:** `godot --path . -- --test` and `godot --path . res://scenes/bath.tscn -- --bathtest`. Both save pictures to `shots/` and measure that sound is playing.

`data/circle_poses.json` was saved from the browser by hand.

## Playing it online (GitHub Pages)

The `Deploy web build` workflow (`.github/workflows/deploy-web.yml`) exports the web build and publishes it at `https://koede.github.io/chill_magic/`.
One-time setup: repo Settings > Pages > Build and deployment > Source = "GitHub Actions". Then run the workflow from the Actions tab, or merge a game change to main.
The site is ~924 MB (Pages limit 1 GB; the job fails past 980 MB). The first load downloads the whole game once. The export preset has `for_mobile=false` because the project does not enable ETC2/ASTC imports, and the textures are lossless WebP, so phones still work.

## UVs on rooms and buildings

- One UV unit is one metre, anchored in the room. `scripts/uv_import.gd` lays them when Godot imports a model in `model/wings` (the `import_script/path` line of its `.glb.import`), so the generators write no UVs and the `.glb` files do not grow. A new wing model needs that same line in its `.import` file.
- `scripts/uv_lay.gd` does the laying (flat faces, round pieces, hoops, wood grain) and can be called at run time: `Lay.metres(arrays, transform)`.
- A generated room's material says how many metres its picture spans: `uv1_scale = 1 / metres`. The rooms exported from the web game keep their own material scales; only their stretched or blurred repeating pictures are laid again, by the list in `uv_import.gd`.
- Check: `godot --headless --path . res://scenes/uv_audit.tscn -- --models` (PASS or FAIL), or `-- --rooms=library,study` for stretch and density as the game draws them.
