# The Lantern Bath: going in, things to use, ducking out
> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

The wash itself (step into the tub, four presses) and the herb tray and pipe are only touched on here. Everyone in the bath is an adult in solid clothing.

## How it starts (place, key, menu choice)
There is no menu choice. Two hidden ways lead from the circle room:
- **The seashell.** Turn the shelf round, look at the seashell on it and press E ("open the seashell").
- **The den panel.** Walk three full rounds of the sunken den, the same way, without leaving it. A panel opens; walk into the opening.

A third case: if you quit while in the bath, the next launch goes straight back to it.

## Preconditions
- Shell: the shelf has finished turning, you are not up on the gallery, and you are not already leaving. The shelf's turned state is saved.
- Panel: you are on foot, not up on the gallery and not in the pocket room. It stays open 50 seconds. It works once per visit to the circle room.
- No hearts level, time of day or story flag is checked.

## Steps (numbered, in order: who does and says what, with camera, poses/faces, sounds, effects, rough timings)
1. **Leaving the circle room by shell:** the lid opens with a door creak; after 0.9 s the companions say goodbye, then the scene changes.
2. **By panel:** the screen fades to black over 0.7 s. If the companion script can say goodbye, the black is lifted so you see them do it.
3. **Goodbye:** skipped if a companion moment is running or you are in bed. Otherwise a coin toss picks a short two-person exchange or one line from one of them, with separate "late" versions.
4. **Loading screen:** "On the way to the Lantern Bath...", with a tip. The old room is paused while the models load.
5. **Arrival:** you stand just inside the hatch at (1.2, 0.8), facing into the room, eye height 1.62, field of view 68. Mouse is captured. There is no arrival line.
6. **Who is there:** Elenwë (green swimsuit) stands by the east rim. Wynn, a ghost who floats with mist, motes and her own small light, stands near the basins. Both breathe, blink and look about.
7. **Sound:** window rain, stove fire, a faint lap of tub water, the lion's occasional drip, bath ambience (bubble, splash) and the "Golden Hour" music. Footsteps are lowered stone steps.
8. **Looking and walking:** WASD or arrows, Shift to hurry (1.55 or 2.6 m/s). A prompt "[E] ..." appears when the middle of the view hits a usable box within its range.

Things to use (each is disabled while you sit):

9. **Talk to Elenwë / Wynn** (within 2.6 m). One line, shown 6 s; no menu. Her mouth and body "talk" for about 5 s. Elenwë has soft voice notes; Wynn has chimes.
10. **Basin** ("wash your hands and face at the basin", 2.0 m; not during a wash). About 6 s, view and walking locked:
    - 0 to 0.8 s: you glide to the basin, face west and look down. The second attendant glides to your side.
    - 0.3 s: Elenwë says a basin line. 0.5 s: the left tap is switched on.
    - 2.8 s: a splash, and a brief dim veil over the screen as the water reaches your face.
    - 3.4 s: the second attendant says her line. 3.6 s: tap off.
    - 6.0 s: control returns and she goes back to her place.
11. **Tap** ("turn the tap", right basin): toggles it, with "The tap runs." or "The tap is off." (2.5 s). The state feeds the basin steam, which only the recorded wash script creates (so Wynn visits).
12. **Mirror** ("wipe the mirror", 2.2 m): you step to the glass (0.8 s); Elenwë speaks; over 1.8 s your hand traces a figure eight and clears the fog, showing a live reflection; the second attendant answers; 2 s later you are free. Your standing body is drawn. The fog creeps back, faster when steamy.
13. **Duck** ("put the duck in the water", 2.4 m): it slides into the tub (0.7 s) with a splash and then bobs. Elenwë: "That is the Headmaster's. We do not speak of it." 4 s later the note "The duck floats. It has clearly done this before." The prompt is gone for the rest of the visit.
14. **Shell** ("hold the shell to your ear"): distant surf plays 6 s and fades over 2 s. Note: "The sea, or the plumbing. Both are older than you."
15. **House Rules** ("read the House Rules", 2.6 m): all six rules in one note for 5 s. 1 hands and face first; 2 down the steps slowly; 3 bubbles are not optional; 4 everyone stays decent; 5 tea afterwards; 6 leave Bartholomew (the lion) alone, signed W.
16. **Seats** ("sit on the settee", "sit on the pouf" x2, "sit on the edge of the bath" x2; 2.4 m): an instant cut to the seat, looking forward, eye lowered. Your body is not drawn. Any walk key stands you up at a spot beside the seat. The mouse still looks about.
17. **Herb tray** ("sit down to the herb tray"): starts the pipe ritual. Not available while seated, washing or already at it.
18. **Tub** ("step down into the bath", two boxes, 3.0 m): starts the wash. With Wynn it is the recorded wash; with Maren, the plain one.
19. **Playful offers during the wash:** for a few seconds the E prompt offers one extra, once per wash. The wash does not advance.
    - Part 1, "blow the foam off your nose": a puff of bubbles and a pop; Elenwë looks surprised, answers at 0.4 s and smiles; the second answers 2 s later.
    - Part 2, "splash her, gently": a splash; Elenwë answers at 0.3 s; at 1.1 s she splashes back with a light veil flash; the second answers at 2.6 s.
    - Windows, in seconds from the press: recorded 8.57 to 11.97 and 17.47 to 18.87; plain 9.3 to 12.4 and 11.5 to 14.5.

## What the player can choose
- Which things to use, in any order. Nothing is gated on washing hands first.
- E: use, talk, sit, next wash step, take an offer. Q: stand up early from the wash. Walk keys: stand up from a seat.
- After tea: "ask for your pipe". In the recorded wash you get up with a walk key (or Q); in the plain wash you sit on the settee and the prompt reads "ask for your pipe" with "[W A S D] stand up".
- Controller: A = E, LB = Q, Back = Backspace, B = Esc, Start = settings, left stick walks, right stick looks.
- The second attendant is not a player choice: `--second=maren` on the command line swaps Wynn for Maren.

## How it ends or is left (including Esc / interrupting)
- **Hatch** ("duck back out to the circle room", 2.4 m, behind your arrival spot): a stone door sound, 0.7 s, then the loading screen and the circle room. Neither attendant says goodbye. Not offered while seated.
- **Backspace:** goes straight to the circle room, with no sound. Ignored during the wash, the pipe, and anything that locks the view (basin, mirror). It works while on a seat outside the wash.
- You arrive back at the circle room's normal start, not at the shelf: the saved spot is only restored at game launch.
- **Esc** opens the settings screen (unless the pipe takes it first); Esc, B or Start closes it. The room is not paused, but it hears no keys while the screen is up. Esc does not cancel the basin, mirror or wash. There is no companion-room "hold to leave" here: the bath does not load the `together` scripts.
- **Q in the recorded wash:** stops the current part. Before tea you climb out on your own feet with an early line from each; after tea the goodbye part plays. Ignored during that goodbye.
- **Q in the plain wash:** only works between parts, because `leave()` returns while a part is playing. Before tea it walks you out with Elenwë's early line.
- **Saving:** your bath position and view are saved only when you are not seated, locked, washing or smoking. The duck and tap reset on every visit.

## Variations (who, first time vs later, time of day, hearts level, random branches)
- **Wynn (default) or Maren.** Maren walks instead of floating, keeps her own dress, uses the plain wash and has her own lines. No chimes; I found no voice for her.
- **Talk lines** are taken in order, starting from the first on every visit.
- **Basin and offer lines** are picked at random and can repeat. **Wash and mirror lines** use a no-repeat draw until the list is used up.
- **Goodbye on the way in:** random; late-night versions.
- No time-of-day or hearts variation was found inside the bath.

## Implementation (files and functions, as relative links like ../../godot/CircleRoom/scripts/x.gd with function names; line numbers optional)
- Way in: [room_cozy.gd](../../../godot/CircleRoom/scripts/room_cozy.gd) `_things`, `open_shell`; [room_nook.gd](../../../godot/CircleRoom/scripts/room_nook.gd) `_den`, `_to_bath`; [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd) `goodbye`; [keep.gd](../../../godot/CircleRoom/scripts/keep.gd) `elsewhere`, `snapshot`, `restore`; [loading.gd](../../../godot/CircleRoom/scripts/loading.gd) `go`.
- Room: [bath.gd](../../../godot/CircleRoom/scripts/bath.gd) `_ready`, `_people`, `_unhandled_input` (Backspace), `_process`.
- Prompts, seats, tap, rules, hatch: [bath_use.gd](../../../godot/CircleRoom/scripts/bath_use.gd) `setup`, `_sit`, `stand`, `_hatch`, `clean`.
- Talk, basin, duck, shell, offers: [bath_play.gd](../../../godot/CircleRoom/scripts/bath_play.gd) `setup` (replaces the placeholder actions set in `bath.gd`/`bath_use.gd`), `chat`, `basin`, `float_duck`, `hold_shell`, `use_offer`.
- Mirror: [bath_mirror.gd](../../../godot/CircleRoom/scripts/bath_mirror.gd) `start_wipe`.
- Attendants: [bath_folk.gd](../../../godot/CircleRoom/scripts/bath_folk.gd) `setup_bath`, `go`; [wynn_ghost.gd](../../../godot/CircleRoom/scripts/wynn_ghost.gd) `_listen`, `speak`.
- Wash: [bath_wash.gd](../../../godot/CircleRoom/scripts/bath_wash.gd); [bath_take.gd](../../../godot/CircleRoom/scripts/bath_take.gd), which extends it and overrides `enter`, `press`, `leave`, `_prompt`, `_process`, `_unhandled_input`.
- Your body: [bath_body.gd](../../../godot/CircleRoom/scripts/bath_body.gd) `_want` (shown in the plain wash's tub and at the mirror only). [own_body.gd](../../../godot/CircleRoom/scripts/own_body.gd) is not used in the bath; it dresses the same model for spin the bottle in the circle room.
- Sound and settings: [bath_sound.gd](../../../godot/CircleRoom/scripts/bath_sound.gd) `setup`, `_listen`; [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd); [pad.gd](../../../godot/CircleRoom/scripts/pad.gd); [extras.gd](../../../godot/CircleRoom/scripts/extras.gd).

## Line pools (data file and key; how many entries; at most a short example or two)
File [bath_lines.json](../../../godot/CircleRoom/data/bath_lines.json), generated by `scripts/godot/extract_bath_lines.js`. Counts are Elenwë / Wynn / Maren.

| key | counts | used by |
|---|---|---|
| `chat` | 3 / 3 / 2 | talk |
| `basin` | 3 / 2 / 2 | basin |
| `mirror` | 3 / 3 / 1 | mirror |
| `playHair` | 2 / 2 / 1 | first offer |
| `playRinse` | 2 / 2 / 1 | second offer |
| `early` | 2 / 2 / 1 | standing up early |
| `finish` | 2 / 2 / 2 | end of wash |

Examples: Elenwë, "The lanterns have been lit an hour..."; Maren, "Hands first...". The duck, shell, tap and House Rules texts are written in the scripts. The circle-room goodbyes come from the companion data (`goodbyes`, `goodbyesLate`, per-person `goodbye`, `goodbyeLate`); not counted here.

## Checks that cover it (search the *_check.gd files and scripts/godot; name the check and what it asserts; say plainly if none was found)
None were run for this document.
- [bath_play_check.gd](../../../godot/CircleRoom/scripts/bath_play_check.gd) (`--bathplaytest`): talk prompts and a different second line; basin locks, runs the tap, says Elenwë's line, releases; duck moves; shell sounds; settee and a rim seat, and a step stands you up; both offers appear, are answered by both, and do not advance the wash.
- [bath_body_check.gd](../../../godot/CircleRoom/scripts/bath_body_check.gd) (`--bath-test`): body and wrap exist and are hidden while walking; mirror wipe locks, shows body and hand, clears fog, releases; reflection picture (windowed only); tub pose for the plain wash.
- [bath_check.gd](../../../godot/CircleRoom/scripts/bath_check.gd) (`--bathtest`, `--lines`, `--bathcliptest`): clothing, wash lines, early and finished endings, climb-out path; the clip check also drives basin, mirror, pipe and all seats.
- [tour_check.gd](../../../godot/CircleRoom/scripts/tour_check.gd) (`--bathtourtest`): each use prompt can be reached.
- [extra_check.gd](../../../godot/CircleRoom/scripts/extra_check.gd): `--bathfuzztest` random input (Q left out) then control returns; `--triptest` goes shell to bath and calls the hatch, three round trips; `--dresstest` clothing and upright attendants.
- [extras_check.gd](../../../godot/CircleRoom/scripts/extras_check.gd) (`--bathsettingstest`): Backspace ignored in the pipe and wash; saved spot restored; mid-wash not saved.
- [things_check.gd](../../../godot/CircleRoom/scripts/things_check.gd): shelf turns, shell prompt, shell opens; three den rounds open the panel. [triggers_check.gd](../../../godot/CircleRoom/scripts/triggers_check.gd): the panel's remark.
- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd): mirror wipe picture.
- Not found: any check that Backspace actually leaves, that Q works mid-part in the plain wash, the tap prompt's toggle by E, the House Rules text, or walking through the den panel into the bath.

## Differences from the web version (name the web files compared; say "not compared" for anything you did not check)
Compared in part: [lb-scene.js](../../../web/bathhouse/lb-scene.js) (basin, use boxes, talk, seats, lines) and the hatch in [lb-shell.js](../../../web/bathhouse/lb-shell.js).
- Web basin: your hands reach the tap and cup water, the second attendant tests the water with her hand, and the mirror fogs up. Godot has none of those three; it uses a veil and a splash.
- Web remembers the basin wash and has Elenwë say `warmWashed` at the next warm pour. Godot has the line in data but no code uses it.
- Web talk and line picks start from an offset by visit count; Godot talk always starts at the first line.
- Web House Rules open as a page, with a footnote about who wrote them; Godot shows a 5 s note without the footnote.
- Web mirror wipes where you aim; Godot plays a fixed scripted wipe.
- Web talk is only blocked during the wash, so you can talk while resting on a seat; Godot blocks talk, duck, shell and rules while seated.
- Web seats ease the eye down; Godot cuts.
- Web duck is recorded as a "secret"; Godot only shows the note.
- Web hatch goes at once to the bedroom page; Godot waits 0.7 s. Web wash stand-up uses looking up; Godot uses Q.
- Not compared: room geometry, sounds, music, the mirror shader, the pipe, the wash steps, the figures.

## Unfinished, suspect or unverified
- Plain wash (Maren): Q does nothing while a part or the sit-down is playing, although the code comment and key list promise early standing.
- `warmWashed` is unused (see above).
- Mirror: Elenwë's line is replaced after about 1.8 s by the second attendant's, probably too fast to read.
- House Rules: six rules in 5 s is likely too short to read.
- `bath_body.gd`'s header says your body is drawn at the basin, but `_want()` has no basin case.
- The tap's steam comes from the recorded wash script only; whether the running tap shows anything else, or anything with Maren, was not determined (no tap sound or water effect was found in the code read).
- In the recorded wash, only W A S D (not the arrow keys directly) stand you up after tea.
- Unverified: whether the 0.7 s before the scene change lets the hatch sound finish, and what the companions do when you return to the circle room (see coming-back.md).
- `bath.gd`'s comment "Idle only for now: no walking, poses or talk yet" is out of date.
