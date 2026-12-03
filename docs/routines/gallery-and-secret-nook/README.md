# Ladder, gallery, the leaning book and the secret nook

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

## How it starts (place, key, menu choice)

- Place: the circle room. Look at the ladder from the floor and press **E** (pad A). There is no menu choice.
- On the gallery, the green book offers itself. After it is tipped, the swung case offers **step through**.
- All prompts read "E   <words>" at the bottom of the screen. When several things are in reach, the one looked at most squarely, nearest and highest priority wins.

## Preconditions

- No companion scene running and not in bed (the walker ignores E then).
- No hearts level, item, time of day or earlier visit is needed.
- Ladder prompt from the floor: within 1.5 m (measured flat) of the ladder's point and roughly facing it.
- Green book: on the gallery, within 1.2 m, wide view cone.
- Step through: on the gallery, case more than 90% open, within 1.9 m.
- Nook things: only while inside the pocket room.

## Steps (numbered, in order)

1. **Roll the ladder out** ("roll the ladder out", E). The ladder rolls round its arc (bearing 28 to 62 degrees) over 2.6 s. You are not held. No sound for it was found, and nobody remarks on it.
2. **Climb** ("climb the ladder", E). You may press this while it is still rolling. There is no fade and no climbing pose. Your position is pushed at once onto the gallery ring (1.6 to about 1.83 m from the tower's middle) along your own bearing from the middle, and your eyes glide up to gallery height (2.34 m floor) in under a second.
3. **Walk the gallery.** You can only move round the ring. Companions are not solid up there.
4. **Tip the green book** ("tip the green book"). The book tips quickly, the bookcase swings about 100 degrees (roughly 1.5 s to the point where you can step through), and a warm glow panel shows behind it. Sound: `door_creak_open.ogg`. If small talk is allowed, Elenwë reacts (`touchedBooks`), with subtitle and voice, wherever she is.
5. **Step through** ("step through"). Black fade in 0.7 s, move, fade out 0.5 s. You arrive in the pocket room (built far away at 70, 0, 70), facing the shelves, level view. Sound: `cloth_blanket_1.ogg`. A flickering warm lamp is lit only while you are inside. You can walk a small box about 2.0 by 1.4 m.
6. **Read the folded note** ("read the folded note"). A paper page covers the middle of the screen; you cannot walk. Sound: `paper_handle.ogg` on opening and putting down. Nobody has a line for the note.
7. **Open the little tin** ("open the little tin"). The lid lifts, `drawer_open.ogg`, and the tin card opens as a page. Juniper reacts (`touchedTea`). Press E again to put the card down; the tin stays open until you choose "close the tin" (same sound, no page).
8. **Wind the music box** ("wind the music box"). The lid lifts, `drawer_open.ogg`, then a 16-note synthesised tune (0.42 s per note, about 8.5 s) on the Music bus. The room music ducks. The prompt is gone and the lid stays up for 8.2 s. One of the two may remark (`room.musicBox`).
9. **Sit** (optional): two floor cushions (eye 0.66 m) or the reading chair (eye 1.12 m). `cloth_blanket_1.ogg`, the view settles onto a point for 1.4 s (moving the mouse ends the settling). Any walk key stands you up; so does E when nothing else is offered ("get up").
10. **Go back** ("go back out to the gallery"). The same fade. You stand if seated and arrive on the gallery in front of the case (bearing 215, 1.72 m out), facing it. No cloth sound on the way back.
11. **Close the case** (optional): "push the green book back", `drawer_open.ogg`. It never closes by itself.
12. **Climb down** ("climb down"): within 1.3 m flat of the ladder point; facing is not required. Your eyes glide down at the same horizontal spot, then floor collision applies.

Also on the gallery: the small door "to the other rooms" at bearing 245 offers "take the tower stair" (E). It lists rooms; number keys travel; Esc, E, Enter or walking away shuts it. It is a separate routine.

## What the player can choose

- Whether to roll out, climb, tip the book, step through, and in which order to use the nook things.
- Open or close the tin and the case; sit in one of three places.
- No dialogue choices.

## How it ends or is left (including Esc / interrupting)

- Normal exit: step back, then climb down. Nothing counts as "finished".
- **Page open:** E, Enter, Esc or any mouse click puts it down. That Esc does not also open settings.
- **Seated:** walk keys or "get up". Esc opens the settings screen and leaves you seated.
- **Otherwise Esc** (pad Start) opens settings. The room is not paused, so a fade or the music box carries on.
- **During the fade** you are held and have no E prompt.
- **Music box** is not positional and keeps playing if you step out.
- **Quit or room save while inside:** `keep.gd` does not write position, view or "up" while you are in the nook, so you come back to the last spot saved outside it (saves every 10 s and on leaving). The ladder's rolled state is saved, and "up" is restored only if it is rolled out. The open case and open tin are not saved.

## Variations (who, first time vs later, time of day, hearts level, random branches)

- No first-time version, no time-of-day or hearts branches for the ladder, book or nook.
- Reactions need `ambient` talk on, no scene, no menu, not in bed. `touched` lines (book, tin) ignore the 7 s reaction cooldown; the `noticed` music box line respects it and picks Elenwë or Juniper at random.
- Ordinary idle small talk keeps running while you are in the nook, although neither of them is there.
- **Run-up hug on the gallery** (G, pad Y, or a companion you asked over arriving): no run. One of them says a "come down" line (`hug_lines.json` `ladder`).
- **Quiet hints:** after about 240 s without a page, seat or scene (then every 300 to 420 s) a nudge may be spoken about an unfound secret, including the gallery. "Found" means the case is open now or you are inside, so a closed case counts as unfound again. Disabled with `--nohints`.
- Footsteps: fir boards, both on the gallery and in the nook.

## Implementation (files and functions)

- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `ladder_point`, `_look`, `words`, `use` (roll, climb, down), `_process` (eye height), `_tower_collide` (gallery ring, nook handover), `_directed`.
- [room.gd](../../../godot/CircleRoom/scripts/room.gd): `flip`, `_pose`, `TIMES` (ladder 2.6 s).
- [room_nook.gd](../../../godot/CircleRoom/scripts/room_nook.gd): `setup`, `_things`, `wind`, `_through`, `step_through`, `step_back`, `collide`, `_process` (case, book, lids, glow, lamp). The same file holds the den's hidden panel (`_den`, `_to_bath`), a different secret not covered here.
- [room_things.gd](../../../godot/CircleRoom/scripts/room_things.gd): `pick`, `_other_score`, `sit`, `stand`, `hold`, `read`, `close_page`, `noticed`, `touched`, `nudge`, `WORDS`, `SECRETS`.
- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd): `noticed`, `touched`, `murmur`.
- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd): `hug_greet` (gallery branch), `run_hug`, `hug_spots`.
- [keep.gd](../../../godot/CircleRoom/scripts/keep.gd): `snapshot`, `restore`.
- [wing_door.gd](../../../godot/CircleRoom/scripts/wing_door.gd), [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd), [room_air.gd](../../../godot/CircleRoom/scripts/room_air.gd) (`_walk`), [music.gd](../../../godot/CircleRoom/scripts/music.gd) (`tune_of_the_room`).

## Line pools (data file and key; how many entries)

| Where | Key | Entries |
|---|---|---|
| `data/together.json` | `extra.elenwe.reactions.touchedBooks` | 2 ("You've a good eye. That's my favourite.") |
| `data/together.json` | `extra.juniper.reactions.touchedTea` | 2 |
| `data/together.json` | `extra.<who>.room.musicBox` | 3 each |
| `data/hug_lines.json` | `ladder.<who>` | 2 each ("Ladder's cheating! Come down here and get hugged!") |
| `room_things.gd` `SECRETS` | `gallery`, per speaker | 2 each |
| `room_things.gd` `WORDS` | `nookNote`, `nookTin` | 1 page each |

`data/together.json` has no `say` entries for `nookNote` or `nookTin`.

## Checks that cover it

None were run for this document.

- [things_check.gd](../../../godot/CircleRoom/scripts/things_check.gd) (`--thingstest`): sets `up` directly; tips the book and the case swings; the step-through prompt works and you are in the nook; note read; tin opens; box plays; sits in the chair; goes back to the gallery.
- [triggers_check.gd](../../../godot/CircleRoom/scripts/triggers_check.gd) (`--triggerstest`): the book draws Elenwë's `touchedBooks`, the tin Juniper's `touchedTea`, the box a `room.musicBox` line.
- [check.gd](../../../godot/CircleRoom/scripts/check.gd) (`--test`): ladder prompt, roll and climb by E ("climb to the gallery"), "climb down".
- [bubble_check.gd](../../../godot/CircleRoom/scripts/bubble_check.gd) (`--bubbletest`, `_hints`): following the gallery hint, E climbs the ladder, walking the ring reaches the green book, and it opens.
- [wing_door_check.gd](../../../godot/CircleRoom/scripts/wing_door_check.gd) (`--doortest`): the gallery door offers itself and E opens the room list.
- [clip_check.gd](../../../godot/CircleRoom/scripts/clip_check.gd) (`--cliptest`): samples camera places with the gallery state for clipping.
- No check was found for: where you land when climbing from different spots, the hug key on the gallery or in the nook, Esc during these steps, pushing the book back, closing the tin, the cushions, or saving while inside the nook.

## Differences from the web version

Compared: `web/bedroom/playable.html` (ladder things, nook block, seats, collision, floor sound, hints). Companion line data checked in `web/shared/companions`.

- **Roll and climb:** on the web one press on the stowed ladder rolls it out and climbs after 2.7 s ("roll the ladder out and climb up"). Godot takes two presses.
- **Climb and descend:** the web fades (about 0.75 s) and always puts you at the ladder (1.72 m out going up, 0.55 m out coming down). Godot has no fade and keeps your bearing or spot.
- **Ladder sound:** the web's ladder flip plays its creak; none found in Godot.
- **Roll back:** the web has a "roll the ladder back" action, though the higher-priority climb prompt covers most of its reach. Godot has none outside the debug key 6 (`--debugkeys`).
- **Fade timing:** web nook fade is about 0.75 s out; Godot 0.7 s plus 0.5 s back.
- **Reactions:** no call for the book, tin or nook music box remarks was found in `playable.html`; Godot speaks them.
- **Nook footsteps:** rug on the web, fir boards in Godot.
- **Hints:** the gallery lines match; the den and music-shelf hints say "blue door" where the web says "stove".
- Note and tin texts, the tune and the prompts for book, door, note, tin and box match.
- Not compared: the web's companion behaviour on the gallery (including any ladder hug line), the web's save behaviour, and how either looks.

## Unfinished, suspect or unverified

- **Likely bug, hug on the gallery:** `hug_greet` sets `busy` with no camera, and `walker._directed` then places the eyes at `floor_at(pos)`, ignoring `up`. The view should drop to ground height for the length of the "come down" line, then jump back.
- **Likely bug, landing spot:** the gallery position is your own bearing from the middle, not the ladder's. Climbing from just past the middle would put you on the far side of the gallery (exactly at the middle goes toward +x).
- **Suspect, G in the nook:** `hug_greet` only blocks the hallway, so from the pocket room the pair would be sent toward (70, 70) and probably be placed beside you inside it after the 9 s walk timeout. What happens to them afterwards is not determined.
- The ladder cannot be rolled back in normal play, and its rolled state is saved, so it stays out.
- Remarks in the nook come from people who are elsewhere (the tin line sounds as if Juniper is watching).
- Not checked visually: the swung case against the gallery walk, the glow panel, the nook's lighting and seats, and how the eye glide on the ladder reads.
