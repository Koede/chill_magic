# Playing during the wash

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code (and the recorded-wash data) and NOT verified in the running game unless stated.

The bath's small optional doings: two playful extras offered while a scrub part is playing (blow the foam off your nose; splash her, gently), plus talking, washing at the basin, floating the duck and listening to the shell. Everyone is an adult and stays dressed; the tone is affectionate, never sexual.

## How it starts (place, key, menu choice)

Place: the Lantern Bath (`scenes/bath.tscn`). There is no menu. Everything is one prompt at the bottom of the screen, taken with E (controller A).

| Prompt | Where |
| -- | -- |
| `[E] blow the foam off your nose` | during the first wash part (warm water and hair) |
| `[E] splash her, gently` | during the second wash part (back and rinse) |
| `[E] talk to Elenwë` / `talk to Wynn` (or `Maren`) | look at her, within 2.6 m |
| `[E] wash your hands and face at the basin` | look at the basin at about (0.36, 1.0, 2.85), within 2.0 m |
| `[E] put the duck in the water` | look at the duck at about (4.59, 0.59, 4.69), within 2.4 m |
| `[E] hold the shell to your ear` | look at the shell at about (1.81, 0.59, 4.69), within 2.4 m |

The wash itself starts with `step down into the bath`; each part is another press of E.

## Preconditions

- Offers: the wash is on, a part is currently playing (`busy`), the elapsed time is inside that offer's window, and the offer has not been taken in this wash. Never offered during the recorded goodbye (`finish`).
- Talk: not seated, view not locked (so not during the wash, basin or other held-camera moments), and the person is in the room.
- Basin: not seated, view not locked, no wash on, basin not already in use.
- Duck: not seated, view not locked, duck not already in the water.
- Shell: not seated, view not locked.

## Steps (numbered)

### A. Blow the foam off your nose (first wash part)

Window, counted from the E that started the part:

| Wash version | Window | Length |
| -- | -- | -- |
| Recorded (Wynn) | 8.57 to 11.97 s of a 17.1 s part | 3.4 s |
| Plain (Maren) | 9.3 to 12.4 s of a 15 s part | 3.1 s |

1. Press E. The offer disappears at once and the wash carries on underneath.
2. 0 s: a one-shot puff of 14 bubbles (2.2 s life) leaves a point just in front of your eyes, drifting up and to your right. A soft bubble pop sounds. Elenwë's surprised eyes are set for 0.5 s. The camera is not moved.
3. 0.4 s: Elenwë says a `playHair` line (shown 6 s, mouth moves) and gets a "fun" mouth for 3 s. This replaces the surprise before it has timed out.
4. 2.4 s: the second attendant says a `playHair` line, "fun" mouth for 2 s.

### B. Splash her, gently (second wash part)

| Wash version | Window | Real length |
| -- | -- | -- |
| Recorded (Wynn) | 17.47 to 18.87 s of a 21.9 s part | 1.4 s |
| Plain (Maren) | 11.5 to 14.5 s on paper | only about 0.5 s, because the part ends at 12.0 s |

1. Press E.
2. 0 s: a water splash (particles and sound) at (3.82, 1.66), to your left on Elenwë's side. Her surprised eyes for 0.5 s.
3. 0.3 s: Elenwë says a `playRinse` line.
4. 1.1 s: she flicks water back: a splash at (3.30, 1.90) in front of you, 8 bubbles rising from it, a brief dim of the screen (12 % black, about 0.6 s in all), "fun" mouth for 3 s.
5. 2.6 s: the second attendant says a `playRinse` line, "fun" mouth for 2 s.

No hand or arm motion is added for either offer; the attendants carry on with whatever the wash has them doing. Delayed beats are dropped if the wash has ended or moved to another part.

### C. Talk

1. Press E while looking at her. She says the next `chat` line (in order, looping, counted separately per person), shown 6 s, and her mouth moves. The camera does not turn.

### D. Hands and face at the basin (about 6.5 s, view held)

1. 0 s: walking and pointing lock. Over 0.8 s you glide to (0.95, 2.85), turn to face the basin and look down (pitch -0.75). The second attendant is sent to her `basin` spot (standing, about (0.74, 3.24)).
2. 0.3 s: Elenwë says a random `basin` line.
3. 0.5 s: the tap runs.
4. 2.8 s: a splash sound at the basin and a darker blink of the screen (35 % black) as the water goes to your face.
5. 3.4 s: the second attendant says a random `basin` line.
6. 3.6 s: the tap stops.
7. 6.0 s: you can move again; she returns to `idle` (unless a wash is on). You stay where you stood, still looking down.

No player hands are drawn.

### E. The duck

1. Press E. The duck's meshes glide over 0.7 s from the ledge to the water near (4.10, 4.20). The prompt is gone from then on.
2. On landing: a splash, and Elenwë's fixed line about it being the Headmaster's (5 s, mouth moves).
3. 4 s later: a narration note that the duck floats and has clearly done this before.
4. From about 1 s after the press the duck bobs gently (about 1.2 cm) until the room is left.

### F. The shell

1. Press E. A distant-surf recording (`audio/sea_surf_distant.ogg`) plays at -6 dB, not positioned in the room, once (no loop); after 6 s it fades over 2 s and is removed.
2. A note appears: the sea, or the plumbing, both older than you. No camera, pose or face change.

## What the player can choose

Only whether and when to press E. Offers are optional and do not change the wash's pace, the later lines, or any saved state. Each offer can be taken once per wash; both come back after you stand up and get in again. Talk, basin and shell can be repeated; the duck goes in once per visit.

## How it ends or is left (including Esc / interrupting)

- An offer not taken simply vanishes when its window closes or the part ends.
- Q (controller LB) in the recorded wash stands you up even mid-part; pending offer replies are then skipped. In the plain wash, Q does nothing while a part is playing (`leave()` returns when busy).
- Esc (Start) opens settings. The room is not paused, so the offer window and the reply timers keep running while the menu is up, and the room ignores keys meanwhile.
- Backspace (leave the room) is ignored during the wash and while the view is locked, which includes the basin.
- The basin cannot be cancelled; it runs its 6 seconds or so.
- Duck and shell have nothing to cancel; leaving the room discards them. The duck's state is not saved by this script.

## Variations (who, first time vs later, time of day, hearts level, random branches)

- Who: Wynn by default (recorded wash, `BathTake`). `-- --second=maren` gives Maren and the plain wash (`BathWash`), also the fallback if the recording files are missing. Windows and line tables differ as above.
- Random: `playHair`, `playRinse` and `basin` lines are picked with plain `randi()`, so the same line can come twice running. This does not use the wash's no-repeat `draw()`.
- Talk is in fixed order, not random.
- First time vs later, time of day, hearts level: no branches found in `bath_play.gd`.
- Voice: any note beginning `Elenwë:` is given her synthesised voice by `bath_sound.gd` `_listen`; Wynn's sounds are handled elsewhere (`wynn_ghost.gd`, not traced in detail here).

## Implementation

- [bath_play.gd](../../../godot/CircleRoom/scripts/bath_play.gd): `setup` (wraps the wash's prompt, replaces the actions of the talk, duck, shell and basin items), `OFFERS`, `_find_offer`, `_since_press`, `_prompt`, `use_offer`, `puff`, `say`, `chat`, `_show_face`, `_flash`, `basin`, `float_duck`, `say_plain`, `hold_shell`, `_process` (resets the taken offers, drives faces and the bobbing duck).
- [bath_use.gd](../../../godot/CircleRoom/scripts/bath_use.gd): the look-and-press-E hit boxes (`setup`, `add_person`, `_process`, `_unhandled_input`, `clean`). Its own duck, shell and basin actions are overridden by `bath_play.gd`.
- [bath.gd](../../../godot/CircleRoom/scripts/bath.gd): creates `play` after the wash; `splash`, Backspace guard.
- [bath_wash.gd](../../../godot/CircleRoom/scripts/bath_wash.gd): `press`, `leave`, `_prompt` (plain wash timings).
- [bath_take.gd](../../../godot/CircleRoom/scripts/bath_take.gd) (extends `bath_wash.gd`): `press`, `_play`, `_process`, `_cue`, `_pose`, `_unhandled_input` (recorded wash; its versions run for Wynn).
- [bath_folk.gd](../../../godot/CircleRoom/scripts/bath_folk.gd) (extends `room_folk.gd`): `go`; `talk`, `_shape`, `_animate` come from [room_folk.gd](../../../godot/CircleRoom/scripts/room_folk.gd).
- [bath_sound.gd](../../../godot/CircleRoom/scripts/bath_sound.gd): `splash`, `pop`.
- [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd): Esc and the key list.

## Line pools

[data/bath_lines.json](../../../godot/CircleRoom/data/bath_lines.json), by speaker then key. Stage cues in square brackets are removed before display.

| Key | elenwe | wynn | maren |
| -- | -- | -- | -- |
| `playHair` | 2 | 2 | 1 |
| `playRinse` | 2 | 2 | 1 |
| `chat` | 3 | 3 | 2 |
| `basin` | 3 | 2 | 2 |

Example (Elenwë, `basin`): "The left tap is warm; the right tap is a liar." The duck and shell texts are written directly in `bath_play.gd`, not in the data file.

## Checks that cover it

- [bath_play_check.gd](../../../godot/CircleRoom/scripts/bath_play_check.gd) (`res://scenes/bath.tscn -- --bathplaytest`; listed in `grid.gd` and `scripts/godot/grid_parallel.py`). Asserts: each person's talk prompt appears and a second press gives a different line; at the basin you are locked there with the tap running, then released with the tap off and Elenwë's basin line logged; the duck moves more than 0.5 m; a shell audio player is playing; the settee and bath-edge seats work; each offer's prompt appears during its part, taking it does not advance the wash, and both attendants' lines are logged; you can walk again after leaving. It runs with the default second (Wynn). It was not run for this document.
- It does not assert: the length of the offer windows, that offer lines stay on screen, faces, the puff or splash, once-per-wash, or the Maren offers.
- [bath_check.gd](../../../godot/CircleRoom/scripts/bath_check.gd): `plain_wash` (with Maren) checks each wash step is offered and finishes, but not the playful offers. The voice test (`--voice`, inside the ghost check) uses `play.say(..., "chat", n)`. The clipping check's `_do_basin` runs `play.basin()` and photographs and measures it.

## Differences from the web version

Compared with `web/bathhouse/lb-scene.js` (offers, `usePlay`, `basin`, duck, shell, talk, step list) and the `float` function in `lb-water.js`. `maren-lines.js` and `wynn-lines.js` were only seen through searches; voice and sound modules were not compared.

- Same two offers only (hair and rinse). The `playArms`, `playBack` and `playFeet` lines exist in the data but nothing in the Godot scripts uses them.
- Timing: the web offers blow-foam from 2.0 to 5.4 s of its separate `hair` step and splash from 4.6 to 6.0 s of its `rinse` step. Godot has merged presses, so the windows are shifted.
- Web faces add smile, blush and a look at the player after an offer, plus a giggle on the flick back and Elenwë's hand reaching to flick. Godot has surprised eyes and a "fun" mouth only, with no hand motion in `use_offer`.
- Web blow-foam also adds suds to Elenwë; Godot does not in `use_offer`.
- Web basin shows your hands cupping water, Wynn testing the water with her hand, ripples and a fogged mirror, and remembers you washed so Elenwë can say a `warmWashed` line. None of that is in `basin()`; no Godot script refers to `warmWashed`.
- Web duck records a "secret" for the Lantern Bath; Godot shows only a note. The web duck floats through the water module; Godot bobs the meshes itself.

## Unfinished, suspect or unverified

- Maren's splash offer lasts only about 0.5 s: its window starts at 11.5 s but the plain part ends at 12.0 s (4.0 + 3.5 + 3.0 + 1.5), and offers need the part to be running. The `dur` values in `PRESSES` (15, 16) are not what the timings use.
- Maren version: Elenwë's surprised eyes can stick after blowing the foam. The "fun" mouth replaces the surprise entry at 0.4 s, before its 0.5 s ends, so nothing sets `Fcl_EYE_Surprised` back to 0, and the plain-mode animation does not write that shape. It would clear if the splash offer is later taken. In the recorded wash the playback rewrites that shape while a part plays, so it should not stick there.
- Offer replies and scripted wash lines share one note line and overwrite each other. In the recorded first part, scripted lines land at 10.2 and 12.2 s, in the middle of the blow-foam exchange; with Maren a press near the end of the window can show Elenwë's reply for about 0.1 s before Maren's scripted line replaces it.
- The splash window in the recorded wash is short (1.4 s) for a player to notice and press.
- The shell can be pressed repeatedly, stacking surf sounds.
- Not verified in the running game: how the puff, splashes, screen dim and duck glide look; whether the duck meshes found by position are exactly the duck.
