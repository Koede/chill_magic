# Circle room: things to use, reading pages and sitting

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

Covered here: the E prompt, folding furniture, matches, candles and stove, the desk's letter and journal, seats, the ladder, the bed prompt, the hairpin and violet, and the quiet hints. The pocket room and its pages, the corner items (bench mechanism, turning shelf, music box, shell, tea brewing, wash stand) and the kitchen have their own docs.

## How it starts (place, key, menu choice)

- Walk up to a thing in the circle room and look at it. A line "E   ..." appears at the bottom of the screen.
- **E** or **Enter** uses it. On a controller, **A** is sent as E and **B** as Esc.
- A mouse click only recaptures the pointer while walking; it does not use things. A click does close an open page.
- Number keys 1 to 6 work desk, tea table, lanterns, roof, curtains and ladder from anywhere, only with `--debugkeys` or in a check.

## Preconditions

- You are not in a companion moment and not in bed (`walker.occupied()`).
- The thing is in reach, you face it well enough, and its prompt text is not empty. An empty text hides the thing.

| Thing | Needs |
|---|---|
| Letter, journal | desk more than 90% folded down; reach 1.6 |
| Desk candle | desk more than 90% down |
| Seats | not already seated, not on the gallery, no companion within 0.4 m of the spot, plus the seat's own rule (below) |
| Hairpin | not yet taken (saved flag `pin`); looked at squarely; reach 2.6 |
| Violet | none in your hand; looked at squarely; reach 3.3 |
| Bed | within 2.3 m across the floor and facing it closely |
| Ladder | within 1.5 m across the floor (1.3 from the gallery) |

When several things qualify, the walker's own candidates (furniture, ladder, bed, people, hairpin, violet) and the registered things (candles, stove, pages, seats and so on) are scored by how squarely you look, how near they are and a per-thing priority. The higher score wins; the hairpin and violet always beat registered things when they are the walker's pick.

## Steps (numbered, in order: who does and says what, with camera, poses/faces, sounds, effects, rough timings)

### Furniture and parts (`room.flip`)

1. Look at a part. The prompt is the first text when it is off, the second when it is on:
   - desk: "fold the desk down" / "fold the desk up" (1.0 s)
   - tea table: "call up the tea table" / "send the tea table down" (2.8 s)
   - lanterns: "let the lanterns down" / "haul the lanterns up" (2.6 s)
   - roof wheel: "wind the roof open and let the sky in" / "wind the roof shut" (2.2 s)
   - curtains: "draw the curtains" / "open the curtains" (1.4 s)
2. Press E. The part flips and its pieces ease to the new pose. `flip` plays no sound, and no other script was found that plays one for these parts.
3. One companion (random) may murmur a remark, without stopping you.
4. The roof and curtains also feed the sky and rain handling in `sky.gd`; stars show in `together_more.gd` once the roof is open. The kitchen moves the tea-table and curtain prompt spots (`bubble_kitchen._prompts`).

At a fresh start (no save) desk, tea table and lanterns are on (down); roof, curtains and ladder are off.

### Matches, candles and stove

1. Look at an unlit candle or the cold stove. Prompt: "strike a match".
2. E strikes a match: a stick and flame appear low on the right with their own light, `match_strike.ogg`. It lasts 9 s and flickers out over the last 0.6 s.
3. While it burns the prompt reads "touch the flame to the wick" or "light the stove".
4. Candle: E starts the flame as a bead that grows (eases at 0.9 per second); `wick_catch.ogg` after 0.5 s; a companion may remark ("candle").
5. The candle your match just lit then offers "pass a finger by the flame" while the match still burns. E makes Elenwë answer (`pokedCandle`). Nothing else changes.
6. Stove: E plays `fire_ignite_whoosh.ogg`; fire, embers, door glow, lamp and crackle rise over several seconds (rate 0.32 per second); remark "stove" (Juniper 70% of the time).
7. The kettle then comes slowly to the boil: it whistles once (`kettle_boil_whistle.ogg`) and steams. While boiling, a steam wren rises for 4.6 s, first after about 18 s of boiling, then every 50 to 95 s.

Seven candles: window, little, books and closet start lit; sill, bed and desk start unlit. No E choice puts out a candle or the stove.

### Reading the letter or journal

1. With the desk down, look at the left or right item on it: "read the letter" / "open the journal".
2. E opens a cream paper panel in the middle of the screen with the text and "E, or a click, puts it down."
3. Sound: the journal plays one of three page turns; the letter plays a paper handling sound.
4. A companion (50/50) may murmur a remark about it.
5. You are held still. The E prompt is blank. Keys and mouse buttons are swallowed by `room_things._input`.
6. E, Enter, Esc or any mouse button closes it (`book_close.ogg` for the journal, paper sound for the letter).

The texts are fixed. The letter breaks off mid sentence on purpose (same on the web). The journal does not change with what you have done.

### Sitting

1. Look at a seat and press E. `cloth_blanket_1.ogg`; your position moves to the seat.
2. The camera glides to the seated eye height and for 1.4 s turns to the seat's view. Moving the mouse ends that turning early.
3. While seated you can look round and use other things. Looking at nothing offers "get up".
4. E on "get up", or W A S D or an arrow, stands you up with the same rustle.
5. You are stood up quietly if the seat stops being valid (desk folded away, tea table sent down, bench pushed in) or when you get into bed.

| Seat (id) | Prompt | Own rule | Looks at |
|---|---|---|---|
| `bench_sit` | sit on the bench | bench pulled out | middle of the room |
| `tea_cushion`, `tea0` to `tea3` | sit down on the cushion | tea table up | the table |
| `den0` to `den2` | sit down on the cushion | not in the pocket room | middle of the room |
| `stool` | sit on the stool | desk more than half down; low priority | the desk |
| `bay` | sit in the window seat | not in the pocket room | the window |
| `nook_sit` (kitchen) | sit at the nook table | kitchen present | its table |
| `nook_a`, `nook_b`, `nook_chair` | cushion / reading chair | inside the pocket room | see nook doc |

The kitchen moves the tea cushions and window seat with the architecture, gives tea cushions at least 1.75 m reach, and hides a cushion's prompt when you look squarely at the table beyond it.

### Ladder

1. Ladder stowed: "roll the ladder out". E rolls it along (2.6 s).
2. Ladder out: "climb the ladder". A second E sets you on the gallery; height eases up and you are kept to the ring of the gallery walk.
3. Up there: "climb down" at the ladder. E puts you back on the floor.
4. From the gallery the only walker prompts are the ladder and the tower stair ("take the tower stair"), plus registered things in reach (for example the green book).

### Bed prompt

1. Look at the bed: "get into bed". E calls `together.get_into_bed` (the chatter version, then the base).
2. Fade to dark (0.75 s), you are put on the pillow, the bed linen swaps in, both companions lie beside you, anyone following stops following, fade back (about 1.8 s in all).
3. In a normal run they then play one of two "getting in" exchanges and one of them adds a bed remark.
4. In bed the prompt is "E   be with them". E opens the bed menu: kiss either, stroke your chest, tummy circles, just hold you, tuck in, read, whisper, sleep, get up.
5. Tuck in and sleep raise the lanterns and snuff every candle (`lights_out`). Getting up restores them; after sleeping they stay out. The stove is not touched.

### Hairpin and violet

1. Hairpin on the pillow: "pick up the hairpin". E hides it, saves the flag `pin`, and shows your found line. About 2.8 s later Elenwë may react.
2. Violet in the jar: "pick a violet from the jar". E puts one in your hand and shows a line; Juniper may react about 2.8 s later.
3. Giving them is under "Do something together" in each companion's menu (hairpin to Elenwë, violet to Juniper). That is outside this doc.

### Quiet hints

After 240 s of free walking, then every 300 to 420 s, one companion speaks a vague nudge about something not yet found: the gallery, the den panel, the reading bench or the turning shelf. The least-hinted one goes first and its two lines alternate. The timer does not run while reading, seated, in a moment or in bed, or with `--nohints`. The line shows in the room's own subtitle for 6 s.

## What the player can choose

- Which thing to use; each press is a single action. There is no sub-menu except the bed menu and companion menus.
- Whether to carry a match to a candle or the stove before it burns out.
- How long to read or sit.

## How it ends or is left (including Esc / interrupting)

- **Page:** E, Enter, Esc or a click. That Esc only closes the page.
- **Seat:** E on "get up" or a movement key. Esc does not stand you up; seated and idle it opens the settings screen.
- **Walking:** Esc with nothing else wanting it opens settings (`settings_menu._unhandled_input`). The room is not paused.
- **Match:** burns out on its own after 9 s.
- **Furniture:** press E again; reversing mid-move runs back from where it is.
- **In bed:** "Get up" in the bed menu. Esc inside the menu closes the menu only. Esc in bed with no moment running opens settings. Holding Esc during a long moment leaves the moment (`together._watch_leave` / `leave_moment`), not the bed. During the safety message, only its button or Esc is heard.
- **Controller Start** opens settings at any time, including over a page.

## Variations (who, first time vs later, time of day, hearts level, random branches)

- **Who remarks:** random. Tea table and stove favour Juniper (70%). The finger-by-the-flame answer is always Elenwë's; hairpin is Elenwë, violet is Juniper.
- **Remark limits:** none while a moment, menu or bed is active, and at most one every 7 s. "Touched" lines ignore that 7 s limit. Self-checks turn unasked talk off unless they enable it.
- **First time:** the hairpin can be picked up once per save. The violet can be picked again after it leaves your hand.
- **Saved between visits** (`keep.gd`, `user://room.cfg`): parts, candles, stove, bench, shelf, violet, position, view, gallery. Match, brew step, open page and sitting are not restored; a seated save keeps the spot you would stand on, or the seat's spot.
- **Time of day and weather:** lamp brightness is lowered by day in `sky.gd`. No change to these prompts or page texts was found.
- **Hearts:** no effect on prompts, pages or seats was found.

## Implementation (files and functions, as relative links like ../../godot/CircleRoom/scripts/x.gd with function names; line numbers optional)

- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `_unhandled_input`, `look`, `_look`, `words`, `use`, `_process`, `_directed`, `ladder_point`.
- [room.gd](../../../godot/CircleRoom/scripts/room.gd): `WORDS`, `TIMES`, `EXTRA_PROMPTS`, `_parts`, `_pose`, `flip`, `_process`, `say` (the walker only reaches `say` if `together` is missing).
- [room_things.gd](../../../godot/CircleRoom/scripts/room_things.gd): `add`, `pick`, `score`, `_other_score`, `words`, `use`, `sit`, `stand`, `hold`, `_input`, `read`, `close_page`, `noticed`, `touched`, `found`, `nudge`; constants `WORDS`, `SECRETS`.
- [room_fire.gd](../../../godot/CircleRoom/scripts/room_fire.gd): `CANDLES`, `strike`, `light_candle`, `light_stove`, `_candle_words`, `_process`, `_keep`.
- [room_cozy.gd](../../../godot/CircleRoom/scripts/room_cozy.gd): `_seats`, `_seat`, `_free`.
- [bubble_kitchen.gd](../../../godot/CircleRoom/scripts/bubble_kitchen.gd): `_prompts`, `_follow_seat`, `_nook_seat`.
- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd) (extends `together_words.gd`, which extends `together_more.gd`, which extends `together.gd`): `noticed`, `touched`, `part_moved`, `take`, `get_into_bed`, `_bedtime_talk`, `get_up`.
- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd): `things`, `take`.
- [together.gd](../../../godot/CircleRoom/scripts/together.gd): `get_into_bed`, `get_up`, `bed_menu`, `lights_out`, `lights_back`, `_input`, `_watch_leave`.
- [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd), [pad.gd](../../../godot/CircleRoom/scripts/pad.gd), [keep.gd](../../../godot/CircleRoom/scripts/keep.gd).
- [room_fix.gd](../../../godot/CircleRoom/scripts/room_fix.gd) only closes cracks in the model, and [room_folk.gd](../../../godot/CircleRoom/scripts/room_folk.gd) is breathing, gaze and talking motion. Neither handles any of these interactions.

## Line pools (data file and key; how many entries; at most a short example or two)

In [together.json](../../../godot/CircleRoom/data/together.json); counts are Elenwë / Juniper.

| Key | Count |
|---|---|
| `say.<who>.letter` | 2 / 1 |
| `say.<who>.journal` | 1 / 1 |
| `say.<who>.candle` | 6 / 6 |
| `say.<who>.stove` | 5 / 5 |
| `say.<who>.tea` | 5 / 6 |
| `say.<who>.sky` | 2 / 2 |
| `say.<who>.skyShut`, `shut`, `shutOpen`, `lamps` | 1 / 1 each |
| `extra.<who>.room.lampOff` | 3 / 3 |
| `extra.<who>.room.read` (bench pulled out) | 5 / 4 |
| `extra.<who>.room.sleep` (after getting into bed) | 4 / 4 |
| `extra.elenwe.reactions.pokedCandle` | 2 / none |
| `extra.elenwe.reactions.touchedHairpin`, `extra.juniper.reactions.touchedViolet` | 2 each |
| `gift.pinFound`, `gift.vioFound` | 1, 2 |
| `duo.bedtime.gettingIn` | 2 exchanges |

Example: `say.elenwe.stove` includes "There. Now it's a proper evening."

Page texts are in code (`room_things.WORDS`: `letter`, `journal`, `nookNote`, `nookTin`), and so are the hints (`room_things.SECRETS`: 4 topics, 2 lines each per companion). [lines.json](../../../godot/CircleRoom/data/lines.json) has `candle`, `stove` and similar pools, but these actions do not use them in a normal run.

`extra.<who>.room.candles`, `fire`, `tea` and `dawn` exist; no caller for them was found in the scripts searched.

## Checks that cover it (search the *_check.gd files and scripts/godot; name the check and what it asserts; say plainly if none was found)

None were run for this doc.

- [things_check.gd](../../../godot/CircleRoom/scripts/things_check.gd) (`--thingstest`): four candles lit at start; stove cold; match strikes; stove catches and is heard; kettle whistles; wren rises; sill, bed and desk candles catch; match burns out; letter opens, you stand still, E puts it down; journal opens; every listed seat sits at the right eye and a step stands you up; bench sit and "get up"; a hint can be spoken. Its seat list names `nook_sit`; the pocket room seats other than the chair are not in it.
- [check.gd](../../../godot/CircleRoom/scripts/check.gd) (`--test`): number keys ignored without debug keys; each part moves; roof and curtain prompts and E; ladder prompt, climb, climb down.
- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd): prompt and E on and off for desk, tea table, lanterns, roof, curtains; picking up the gifts; tuck in and sleep put out lamps and candles and getting up relights.
- [triggers_check.gd](../../../godot/CircleRoom/scripts/triggers_check.gd): remarks for lanterns, candle, stove, finger by the flame; bed prompt and getting in.
- [dialogue_check.gd](../../../godot/CircleRoom/scripts/dialogue_check.gd): moving a part draws a remark; picking the violet is noticed.
- [more_check.gd](../../../godot/CircleRoom/scripts/more_check.gd): hairpin and violet prompts, taking and giving.
- [bed_check.gd](../../../godot/CircleRoom/scripts/bed_check.gd): bed menu walk-through.
- [extras_check.gd](../../../godot/CircleRoom/scripts/extras_check.gd) (`--settingstest`): controller A uses a thing; parts, candles and stove are saved and restored.
- None found for: rolling the ladder back, remarks on the letter or journal, the hint timer, sounds on furniture moves, lantern brightness when raised.

## Differences from the web version (name the web files compared; say "not compared" for anything you did not check)

Compared with [web/bedroom/playable.html](../../../web/bedroom/playable.html) and [export_circle_room.js](../../../scripts/unity/export_circle_room.js):

- **Furniture sounds:** the web plays a creak, door, clink or cloth sound on each part; Godot's `flip` is silent.
- **Lanterns:** on the web their light is much stronger let down than hauled up. In Godot flipping them moves them but does not change their strength.
- **Start state:** the Godot export deliberately opens with desk, tea table and lanterns down. The web parts begin off.
- **Ladder:** on the web one E on a stowed ladder rolls it out and climbs after 2.7 s, with fades, and a "roll the ladder back" entry exists (the climb entry outranks it at most distances). Godot needs two presses, has no fade and no roll-back entry.
- **Page remarks:** the web picks Elenwë 60% for letter and journal; Godot is 50/50.
- **Journal text:** Godot says the tea table rises "up in the kitchen". The letter reads the same.
- **Hints:** Godot says "by the blue door" where the web says "by the stove"; the web picks a speaker who is free and not lying down.
- **Seats, wash and brew:** structure and prompts match in the parts read.
- **Candles and stove:** same match logic and prompts. The finger-by-the-flame action was not found in the web lines searched.
- **Bed:** the web has a "roll the bed out" path in code but always offers "get into bed"; Godot only offers the latter. Bed scenes were not compared.
- Hairpin and violet texts, kettle and wren, and controller or touch behaviour: not compared in detail. Web companion JSON: not compared.

## Unfinished, suspect or unverified

- Once the ladder is rolled out, E on it only climbs; no player action found rolls it back (only the debug key 6).
- Hauling the lanterns up triggers "lamp off" and "dark in here" lines, and tuck in or sleep treats it as putting lamps out, but the lantern lights are not turned down.
- Furniture parts move without any sound.
- The journal always says the stove is cold and two sill candles burn, whatever the room's state (it also starts with four candles lit).
- Unverified: E on the ladder from a nearby seat would set you "up" while still seated, since seats do not re-check the gallery after you sit.
- Unverified: talking to a companion while seated leaves the seat set, so the view should return to it afterwards; how this looks was not checked.
- Unverified: whether mouse movement behind an open page turns the view after closing it.
- Unverified: how the page and a companion's remark under it lay out on screen.
