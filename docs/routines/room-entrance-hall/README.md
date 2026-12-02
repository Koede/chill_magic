# Entrance Hall interactions

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

## How it starts (place, key, menu choice)

Ways into the room:

- Circle room: the small arched door on the gallery ("to the other rooms"). Look at it, press E, then the number beside "The Entrance Hall" (6 when all room models exist). Esc, E, Enter or walking away shuts that list.
- Castle doors: the Library's great doors ("go through to the Entrance Hall"), the Dining Hall's east door (same label), and the far end of the tower hallway beyond the blue door ("go down the stair to the Entrance Hall", arriving on the gallery).
- Debug flag `--room=entrance-hall`, or the scene `res://scenes/wings/entrance-hall.tscn`.

Inside, face a thing and press E (or Enter). The prompt at the bottom reads "E   <label>". Of the things in range and inside their view cone, the one nearest the middle of the view wins; only things on your own floor count. A controller's A is E.

## Preconditions

- No companion, resident, hearts level or time gate. `data/residents.json` places nobody here. The only characters are the painted founders.
- You must be in range of the thing. Two things start unavailable: "go down the hidden stair" (needs the portrait swung open) and "snuff the lantern" (needs the lantern lowered).
- A thing cannot be used again while its previous use is still playing.

## Steps

There is no fixed order. Arriving: you stand at the door you came in by (otherwise at x 5, z 6.6, looking north). The room starts in "rain", and the line "The doors are barred, the lantern is lit, and rain is on all the windows." shows for 7 s. The camera is always your own first-person view; no use takes it over. Lines are on-screen text at the top; nothing is voiced.

"Discovery" below means a line with "noted in your journal", a journal entry and the "N secrets found" counter. Where a thing has a plain note and a discovery at the same instant, both show as one block. A second use shows the same words without the journal tag.

1. **Great doors** (south). Door creak at 0 s, rocking-chair creak at about 0.4 s, the leaves swing out and the walkable floor opens to the terrace when the move ends. First opening (2.9 s): "The doors swing out onto the terrace, the sea and the cold salt air." plus the discovery of the log dent; a cloth sound at 1.4 s as boots and a glove appear; at 2.9 s "Muddy boots and a dropped glove turn up by the door: someone has come in." Closing (2 s): "You lean on the doors until the latch drops." Rain streaks past the doorway whenever the doors are ajar. In the storm, shut doors rattle slightly.
2. **Founders' portrait, first use.** Opens a box titled "Say the three founders' names" ("Enter to say them, Esc to leave them dozing"). The first time per visit the eyes also open for 2.4 s with "One eye opens. 'Names,' the portrait mumbles. 'If you're asking politely... all of them.'" (5.2 s). You cannot walk while the box is up.
3. **Saying the names.** The text must contain all of ansel, ingrid, corin, or all of wren, marrow, sallow (any case, any order, matched as substrings). Right: eyes open, rocking-chair and door creaks, discovery "The founders open their eyes and, with a sigh, swing aside on a hidden hinge. Behind them, a stair goes down.", the portrait eases open (to 1.45 rad), a light rises behind it, and its floor footprint becomes solid (you are nudged clear). Wrong non-empty text: yawn face for 2.6 s and "'Mmm?' The portrait yawns. 'Not quite. Try... all three. Gently.'" Empty text: the box just closes.
4. **After it opens** the prompt is "look at the founders": "'Mind the steps,' murmurs Ingrid, without opening her eyes." (3.8 s).
5. **Hidden stair** (offered once the portrait is more than 80 % open, about 1 s). Beam creak and "The stair is dark and the door at its foot is stuck fast. The Fountain Court waits." The stair behind is built but not walkable to anywhere.
6. **Doors to other rooms.** "walk through to the Library" and "go through to the Dining Hall": door creak, then the loading screen at 0.1 s. "go east to the cloister": beam creak and "The cloister door is swollen shut with the rain. Another evening." (no cloister scene exists on this branch). Gallery door, "go up to the library's top floor": door creak, then the circle room's tower hallway at its far end.
7. **Lantern on its chain.** "lower the lantern on its chain" / "raise the lantern" (4.4 s each, creak). First lowering is a discovery. When lowering finishes, "snuff the lantern" becomes available; when raising finishes it is withdrawn.
8. **Snuff / light the lantern.** Snuff (1 s): blow-out sound, flames and light go, "The hall goes dim. (Someone will be cross if it stays dark.)". Light (1.6 s): wick catching, no text. A snuffed lantern stays out through hour and weather changes for this visit.
9. **Compass rose** (range 1.6, any facing). Clink; the needle swings between two angles on each use. First time is a discovery: it points where the founders first landed.
10. **Newel wren**, "rub the wren's head for luck". Cloth sound each time (0.7 s first, then 0.6 s); first time moves or lights the wren (three recorded tracks) and is a discovery.
11. **Oilskin**, "put on an oilskin" / "hang the oilskin back up" (0.7 s, cloth): one coat on the stand changes, with "You shrug on the heavy yellow oilskin..." or "You hang the oilskin back on its hook, still dripping a little." No effect on you.
12. **Umbrella stand**: low clink; discovery that it is a brass ship's speaking tube.
13. **Guest book**: opens a reading page of six old entries, and a discovery. If you have never signed, the page ends "E signs it and closes it."; closing it gives "You write your name under the last entry and blot it with your sleeve." and adds "You, YYYY-MM-DD - Here, and glad of it." Later readings include your entry.
14. **Sea-glass bowl**: high clink. First use: the pick-up note plus the discovery that it never empties. From the second use: "The bowl is still exactly as full. It never empties." (see Unfinished).
15. **Settle**, "sit a moment on the settle": text only ("You sit where generations waited..." and the discovery sentence). You do not sit and the camera does not move.
16. **Candelabra** (two, by the stair foot; range 2.1, narrow cone): "snuff the candelabrum" / "light the candelabrum", 0.4 s, blow or wick sound, no text. Flames die fast and catch over about 0.4 s. Each is independent and stays out through hour changes.
17. **Oak stair**: just walk up or down it. The floor is a ramp and you switch between hall and gallery at its head. The old "climb" and "go down" uses are disabled.

Things that happen by themselves:

- The founders open their eyes for 0.9 s every 7 to 19 s (first after 6 s) while shut; about 30 % of those, if no other line is showing, add "One of the founders shifts in the frame and mumbles something about tea."
- The lantern sways on its chain; candelabrum flames flicker and follow the strength of a wall sconce; the needle trembles.
- Footsteps: rug sound on the rug, fir on the stair and gallery, stone elsewhere. You walk round the trunks, hat box, candelabra, coat stand and boots. The trunk labels read "WREN'S POINT / keep dry", "THE SALT ISLES / carry level", "THE LIBRARY / books, heavy".

## What the player can choose

- Which thing to use, and what to type to the founders.
- 1 drizzle, 2 rain, 3 storm, T cycles dawn, midday, golden hour. Hour and weather are one choice here.
- J journal, M sound, F11 full screen, Shift to hurry, Backspace to the circle room, Esc for settings.

## How it ends or is left (including Esc / interrupting)

- No ending. Leave by the Library, Dining Hall or gallery door, or Backspace (circle room, normal spawn).
- Esc, in order: the founders' box closes first (nothing said); a reading page or journal closes (also E, Enter, J); otherwise the settings screen opens. Its "Leave the game" quits. While it is open the room keeps running but hears no keys.
- Closing the guest book page by any of those keys, or by clicking through its last page, signs it if unsigned.
- Backspace does nothing while a page is open, and is just a text edit in the founders' box.
- A use cannot be cancelled; you may walk away while it plays.

## Variations

- **Kept between visits:** the guest book signature (`user://entrance_hall.cfg`), journal lines and secrets (`user://wings.json`). Self-checks write neither.
- **Reset each visit:** portrait shut and the "Names" greeting, great doors and boots, lantern height and flame, candelabra, oilskin, needle, sea-glass count.
- **Weather and hour:** sky, panes, ambient fill and rain loop change per mood. Choosing drizzle, storm or midday shows the mood's name; choosing rain, dawn or golden hour shows the founders' tea line instead.
- **Music** (from `music.gd`): the "night" piece in drizzle, rain and storm; "wrenhaven" in dawn, midday and golden hour.
- **Random:** blink timing, the mumble, footstep sample and pitch.

## Implementation

- [wing_entrance_hall.gd](../../../godot/CircleRoom/scripts/wing_entrance_hall.gd): `setup`, `_words`, `used`, `owns`/`take`, `_ask`/`speak`/`_input`/`_shut_ask`, `_block`, `_faces`/`_face`, `_book`, `_stair`/`_floors`, `_furnish`/`_candle_thing`/`_candlelight`, `step_sound`, `mood`, `_outside`/`_room`/`_passage`/`_hinges`/`_coat`/`_dent`/`_rain`, `_process`.
- [wing.gd](../../../godot/CircleRoom/scripts/wing.gd): `use`, `_step_play`, `_event`, `keep`, `set_mood`, `read`/`turn`/`close_page`, `open_journal`, `go`/`leave`, `AMBIENT`.
- [wing_walk.gd](../../../godot/CircleRoom/scripts/wing_walk.gd): `_key`, `_mood_key`, `_process`, `look` (this "halls" room uses `Castle.pick`).
- [castle.gd](../../../godot/CircleRoom/scripts/castle.gd): `enter` (replaces the recorded door events and labels), `pick`, `go`, `one_note`, `told`, `set_floor`; layout in [castle.json](../../../godot/CircleRoom/data/castle.json) under `rooms.entrance-hall`.
- [wing_door.gd](../../../godot/CircleRoom/scripts/wing_door.gd), [castle_run.gd](../../../godot/CircleRoom/scripts/castle_run.gd) (`_stair_head`, `_things`), [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd), [music.gd](../../../godot/CircleRoom/scripts/music.gd) (`_wing_mood`).

## Line pools

There are no random line pools. Every line is fixed:

- `godot/CircleRoom/model/wings/entrance-hall.json`: `intro`; `ix[0..17].steps[].events` (toasts, discoveries, the one `read` page of the guest book with six old entries); `moods[].toast` (three of six hold the tea line).
- `wing_entrance_hall.gd`: `MUMBLE`, the founders' three replies and passage discovery in `take`/`speak`, the signing line, the later sea-glass line, `TRUNKS` labels.
- `data/castle.json`: door `closed` and `label` strings.

## Checks that cover it

- [wing_entrance_hall.gd](../../../godot/CircleRoom/scripts/wing_entrance_hall.gd) `check` (run by `wing_check.gd` with `--wingtest`): founders ask, Esc dismisses, one name is not enough, three names open the passage and the portrait is solid; E on the cloister door, wren, hidden stair and open portrait where they are crowded (`_prompts`); furnishings budget, flames, rug, solidity and clear ways (`_check_middle`); labels lettered, sized and faceable (`_check_tags`); candelabra snuffed and lit across an hour change (`_check_candelabra`); lantern across every mood (`_check_lantern`); stair walked up, smoothly, and down, gallery walked, step sounds, guest book signed.
- [wing_check.gd](../../../godot/CircleRoom/scripts/wing_check.gd) generic pass: every other thing can be looked at and used (events fire or something moves), pages close, mood keys, controller, Esc order, M, leaving by a door, journal remembered. It does not assert particular wording. `--wingcliptest` is the clip and trap pass.
- [castle_check.gd](../../../godot/CircleRoom/scripts/castle_check.gd) (`--castletest`): each door with a thing leads to the right room and arrival spot and back, shut ones say a line; it opens the passage by calling `speak`.
- [hallway_check.gd](../../../godot/CircleRoom/scripts/hallway_check.gd): the tower hallway's way down and this room's gallery door point at each other.
- `scripts/godot/grid_parallel.py` `CHECKS` lists five `wing:` rooms but not `wing:entrance-hall`.
- Not found: any assertion for the sea-glass wording, mood toasts, oilskin, great-door boots, or re-entry behaviour of discoveries.
- No check was run for this document.

## Differences from the web version

Compared: `web/entrance-hall/room.js`, parts of `web/halls/common.js` and the `entrance` entry in `web/shared/rooms.js`.

- Web also accepts the initials (A.W., I.M., C.S.) at the portrait; Godot does not.
- Web portrait swings 1.9 rad; Godot 1.45. Web first blink comes after 3 to 7 s.
- Web storm: opening the doors says "The wind takes the doors and bangs them back. Rain blows in across the flags." and a puddle forms. Neither was found in the Godot export or script.
- Web sea glass changes its line from the third piece; Godot from the second.
- Web changing weather says nothing, and each hour has its own line; Godot shows mood names or the tea line.
- Web announces each discovery once ever (browser storage) and afterwards shows only the plain note.
- Web room sound has distant steps, door thuds, storm gusts, a clock, daytime murmur and sea; the Godot room has rain loops only (no `entrance-hall` entry in `room_air.gd` `EVENTS`).
- Web guest book date reads like "Dec 02 2026"; Godot writes 2026-12-02.
- Godot only: rug, trunks, hat box, candelabra, repainted founders, built passage stair, castle doors and signs, tower-hallway gallery route.
- Not compared: visuals, lighting, floor collision in detail, the web journal's layout, web touch controls.

## Unfinished, suspect or unverified

- **Sea glass off by one:** `used` raises `glass` before testing `glass == 2`, so the second piece already gets the later line, although the comment says "from the third piece on".
- **Tea line on weather keys:** `moods[].toast` for rain, dawn and golden hour holds the idle mumble; `_words` strips it from thing events only. It also shows after the portrait has swung open.
- **Discoveries repeat after re-entry:** journal and secrets are recalled, but `told` is only applied when a discovery fires, so the first use on a later visit says "noted in your journal" again. The recalled passage entry also sits beside a shut portrait.
- Settle: the label says sit, but nothing seats you; after the first use it repeats both near-identical sentences.
- Hidden stair and cloister lead nowhere yet (Fountain Court and Cloister Walk not built).
- Golden hour's mood id is `time_gold`, while `music.gd` tests for `gold` or `time_golden`, so the golden piece never plays here.
- Controller on the founders' box: B closes it, but there is no on-screen keyboard or "needs a keyboard" note. Opening settings with Start over the box and closing it releases the movement hold while the box is still up (inferred, not tried).
- Mouse look is not blocked while the founders' box is open.
- The visual effect of the wren and oilskin tracks, and whether flames and lantern look right in each mood, were not seen.
