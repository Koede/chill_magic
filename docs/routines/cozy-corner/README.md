# Reading bench, turning shelf, music box, brewing tea, washing hands

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

Also covered, because they live in the same script: the floor cushions and other seats. Not covered: the seashell exit to the bath and the bottle game.

## How it starts (place, key, menu choice)

All of these are "look at it and press E (or Enter)" prompts in the circle room. There is no menu.

| Thing | Where | Prompt | Reach |
|---|---|---|---|
| Reading bench | panelling between the desk and the cushion cupboard | "pull out the reading bench" / "push the bench back in" | 1.6 m |
| Sit on the bench | the bench, once out | "sit on the bench" | 1.7 m |
| Turning shelf | shelf on the den wall by the blue door | "turn the shelf round" / "turn the shelf back" | 1.45 m |
| Music box | the shelf's far face | "wind the music box" | 1.4 m |
| Tea | the raised tea table (up in the kitchen bubble by default) | "make a fresh pot of tea", then one prompt per step | 1.3 m, wide aim |
| Wash stand | the towel on the wash stand (moved into the kitchen bubble by default) | "rinse your hands in the basin" / "dry your hands on the towel" | 1.5 m, wide aim |
| Seats | tea cushions, den cushions, desk stool, window seat | "sit down on the cushion", "sit on the stool", "sit in the window seat" | 1.6 m (tea cushions at least 1.75 m in the bubble) |

The bubble kitchen also has "sit at the nook table" (`nook_sit`, 1.9 m), added by `bubble_kitchen.gd`.

## Preconditions

- Nobody else holds you: no companion moment running and you are not in bed (the walker ignores E then).
- Bench seat: bench fully out (more than 95%), you are not already sitting, not on the gallery. It does not check whether someone is standing there.
- Music box: shelf fully turned, box not already playing, and the companions' own music (dance, lullaby) not playing.
- Brewing: tea table fully up ("call up the tea table"), not on the gallery, spin-the-bottle bottle not visible. The pot is meant to be out of reach standing up, so you brew from a cushion (the check script says so; the code only limits range).
- Wash stand: not on the gallery, and the exported towel node `n2179` exists.
- Tea cushions: table fully up. Stool: desk more than half down. All seats except the bench also need no companion within 0.4 m (measured flat, height ignored), you not already sitting, and not on the gallery.

## Steps (in order, with camera, sounds, effects, timings)

### Reading bench
1. E. A drawer sound plays and the bench rolls out over 1.7 s: the drawer slides out first (with a slight overshoot), then the cushion plumps, the back swings up with a few bumps, and the bolster and back pad fill out.
2. One companion may remark (see Line pools). If the moving bench reaches you, you are eased aside. Once out it blocks the floor.
3. E on "sit on the bench": cloth sound, your eye drops to the seat and the view turns toward the middle of the tower over about 1.4 s. Moving the mouse ends that automatic turn.
4. E on "get up" (offered when you look at nothing else), or any movement key: you are put back in front of the bench.
5. E on the drawer again pushes it in (not offered while you sit on it). No remark.

### Turning shelf and music box
1. E: door creak, the middle of the shelf turns half way round over 1.9 s with a small overshoot. A quiet clink at 80%, and the box lid opens, showing the mechanism and a wren.
2. A companion may remark.
3. E on "wind the music box": clink, then a synthesised waltz from the shelf (48 notes at 0.47 s, about 24 s) on the Music bus. The wren turns and bobs, the crank turns. A companion may remark. The background music ducks while it plays.
4. It stops by itself, or at once if a dance or lullaby starts.
5. "turn the shelf back" reverses the movement. Nothing in the code stops a tune that is still playing when you turn the shelf back.
6. With the shelf turned, the seashell above the box offers the way to the bath (not covered here).

### Brewing a pot
Juniper's lines here are plain text in the room's subtitle for 6 s, with her talking mouth and no voice sound. They show only while she is at home (not walking over or with you).

| Prompt | What happens |
|---|---|
| make a fresh pot of tea | Juniper's "fresh pot" line, clink, the liquid in the three cups disappears |
| pour hot water into the pot | pour sound; Juniper may also react to the kettle being touched |
| add a pinch of leaves | Juniper's "not too much" line, soft cloth sound |
| the tea is steeping… | 14 s wait; E does nothing; a clink when ready |
| pour the tea | pour sound; liquid returns, pale (55% of the way to full colour) |
| take a sip | Juniper's "is it good?" line, clink; liquid goes paler (25%); the cycle resets |

There is no camera move, hand or cup animation, hearts gain or failure. Calling up the table itself may draw a "tea" remark. Steam from the tea (`steam.gd`) follows only whether the table is up, not the brewing step, so it rises over empty cups too.

### Washing hands
1. "rinse your hands in the basin": a pour sound; your view turns to the towel over 0.5 s.
2. "dry your hands on the towel": cloth sound, the towel swings for about 1.25 s, darkens as damp (+50% each time, up to 100%), and your view turns to it again.
3. The towel dries by itself: from fully damp in about 70 s with the stove out, about 20 s with it fully lit.

Nobody speaks, and nothing visible happens at the basin.

### Other seats
E sits you down with a cloth sound; the eye goes to the seat and settles on its target (the tea table, the den's middle, the desk, out of the window). A movement key or E on "get up" stands you.

## What the player can choose

- Whether and when to do each; any order. Tea and washing can be abandoned between presses.
- Which seat. While seated you can look around freely and still use things in reach (that is how you brew).
- No dialogue choices anywhere in these routines.

## How it ends or is left (including Esc / interrupting)

- Esc is not consumed by these routines. It opens the settings screen (`settings_menu.gd` `_unhandled_input`). While it is up, held movement keys are ignored. You stay seated; the tune and steeping timers are not paused by anything I found.
- Sitting ends on E ("get up"), a movement key (W A S D or arrows), the seat becoming invalid (table sent down, desk folded up: you stand silently), or getting into bed.
- If a companion moment starts while you sit, it takes the camera; the seat is still held afterwards and your eye eases back to it.
- Brewing: sending the tea table down at any step resets it and restores the cups to full colour. Walking away leaves the step where it was; steeping continues.
- Wash: if you rinse and walk off, the next visit offers "dry your hands". Dampness is not saved.
- Saved between visits (`keep.gd`): whether the bench is out and the shelf turned (both animate out again on arrival). Brew step, towel, tune and seat are not saved; for a seat with a stand-up spot (bench, nook table) that spot is saved as your position.

## Variations

- Who speaks: bench, shelf and music box pick Elenwë or Juniper at random (50/50), without checking where she is. Brewing is Juniper only. The "tea" remark favours Juniper (70%).
- Remarks are skipped if another reaction happened in the last 7 s, during a moment, menu or bed, and in self-checks that do not switch ambient talk on. The kettle reaction ignores the 7 s gap.
- Hearts: one Elenwë bench line needs her at 3 to 5 hearts. Nothing else changes with hearts, first time versus later, or time of day. None of these add hearts.
- Hints: after 240 s, then every 300 to 420 s, of free time (not seated or reading), one of them may nudge you toward something not found. The bench and shelf count as found only while pulled out or turned, so the hint can return.
- `--nobubble` keeps the tea table, wash stand, window seat and related things in their old places.
- The pocket room has a second, separate music box (`room_nook.gd` `wind`) that reuses the same sound maker and remark.

## Implementation

- [room_cozy.gd](../../../godot/CircleRoom/scripts/room_cozy.gd): `setup`, `_things` (bench, shelf, box, shell), `wind`, `melody`, `_pose_bench`, `_pose_shelf`, `solids`, `_seats`, `_seat`, `_free`, `_tea_things`, `advance`, `_tint`, `_towel_things`, `wash_hands`, `_process`.
- [room_things.gd](../../../godot/CircleRoom/scripts/room_things.gd): `add`, `pick`, `use`, `sit`, `stand`, `hold`, `noticed`, `touched`, `sound`, `found`, `nudge`, `SECRETS`.
- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `_unhandled_input`, `_process`, `use`, `collide`.
- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd): `noticed`, `touched`, `murmur`, `part_moved`; `pick` is the version in [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd).
- [bubble_kitchen.gd](../../../godot/CircleRoom/scripts/bubble_kitchen.gd): `_prompts`, `_follow_seat`, `_nook_seat`.
- [steam.gd](../../../godot/CircleRoom/scripts/steam.gd): `setup`, `_process` (positions from `data/circle_steam.json`).
- [keep.gd](../../../godot/CircleRoom/scripts/keep.gd): `snapshot`, `restore`. [music.gd](../../../godot/CircleRoom/scripts/music.gd): `tune_of_the_room`.

## Line pools

| Source | Key | Entries (Elenwë / Juniper) | When |
|---|---|---|---|
| `data/together.json` | `extra.<who>.room.read` | 5 / 4 | bench pulled out |
| `data/together.json` | `extra.<who>.room.puzzleBox` | 3 / 3 | shelf turned round |
| `data/together.json` | `extra.<who>.room.musicBox` | 3 / 3 | box wound |
| `data/together.json` | `extra.juniper.reactions.touchedKettle` | 2 (Juniper only) | pouring hot water |
| `data/together.json` | `say.<who>.tea` | 5 / 6 | table called up |
| `room_cozy.gd` | `BREW_LINES` | 3 fixed Juniper lines | brew steps 1, 3 and 6 |
| `room_things.gd` | `SECRETS` (`bench`, `box`) | 2 each per companion | quiet hints |

Example (BREW_LINES): "Not too much! Well. A bit more. There."

## Checks that cover it

Found by searching; none were run for this document.

- [things_check.gd](../../../godot/CircleRoom/scripts/things_check.gd): bench rolls out, blocks you, can be sat on and got up from, goes back; no seashell prompt before the shelf turns; shelf turns half way; music box plays with the mechanism showing; each seat can be sat in and a step stands you (seats taken or hidden behind a companion are excused); pot steeps, cups empty at the start, the five prompts in order, three cups of tea visible at the end; after rinsing the prompt changes and drying leaves the towel damp (over 0.4).
- [triggers_check.gd](../../../godot/CircleRoom/scripts/triggers_check.gd) (ambient talk on): the bench, shelf, music box and kettle remarks fire from the right pools.
- [bubble_check.gd](../../../godot/CircleRoom/scripts/bubble_check.gd): bench prompts beat talking to Pip, who sits beside it; bench and shelf hints lead to them; the shelf is by the blue door; tea sounds and cups are up in the kitchen.
- [clip_check.gd](../../../godot/CircleRoom/scripts/clip_check.gd): clipping looks from the seats and through the bench and shelf movement.
- [extras_check.gd](../../../godot/CircleRoom/scripts/extras_check.gd): the bench state is restored from a save (I saw no assertion for the shelf).
- [audio_check.gd](../../../godot/CircleRoom/scripts/audio_check.gd): the tea sound position is upstairs.
- None found for: towel drying over time, the tune stopping for a dance, resetting a half-made pot, Juniper's three brew lines, or `steam.gd` tea wisps switching with the table (`check.gd` only counts the wisps).

## Differences from the web version

Compared: `web/bedroom/playable.html` (the "cozy" section, brewing, floor and other seats, wash stand, and the part that loads companion lines).

- Bench: in the web, a companion who is following you comes and sits beside you, and standing up eases the camera. Neither is in the Godot bench code.
- Bench, shelf, music box and kettle remarks: the web's line loader copies only the tea, candle, stove, dawn and trapdoor room lines and none of the kettle reaction, and I found no other use. In Godot these pools are live.
- Brew: same steps, labels, 14 s steep and three lines. The web speaks Juniper's lines only when she is at the tea table and nothing else is going on; Godot only requires her to be at home. The web's pour sound is synthesised.
- Music box: same waltz notes and timing; the web also locks winding until a dance or lullaby has finished.
- Wash: same damp and drying numbers. The web holds the look on the towel for 1.8 s and synthesises the water; Godot turns your view in 0.5 s and reuses the tea pour sound.
- Web only in the same section: a bedside tray, and scene buttons that pull the bench out or raise the tray. I found no tray in the Godot room scripts.
- Web seats include two cushions and a chair in the pocket reading nook; the Godot ones are in `room_nook.gd` or elsewhere and were only partly compared (the chair is covered by `things_check.gd`).
- Not compared: `web/bedroom/classic.html`, models and visuals, steam, hint timing.

## Unfinished, suspect or unverified

- Suspect: in the bubble kitchen, `_follow_seat` moves the tea cushions and window seat, but the original label from `_seat` still runs `_free` on the old, unmoved spot. A companion standing at that old place (height ignored) would hide the prompt for the moved seat.
- Suspect: Juniper's brew line uses the room subtitle while the kettle reaction uses the companions' subtitle, so pressing quickly can show two Juniper lines at once. Her brew line also has no voice and no distance check.
- Unfinished compared with the web: nobody joins you on the bench.
- Thin: rinsing has no water, hands or basin effect, and sipping has no cup or camera action.
- Unverified: all positions, timings, the look of the movements, whether standing up can really not reach the pot, and gamepad behaviour (not traced).
