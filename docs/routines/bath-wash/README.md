# The Lantern Bath wash (every step)

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code (and the data files) and NOT verified in the running game unless stated.

**Leg wash (design bible row 73) is IN PROGRESS by another session.** It is committed as work in progress on `claude/p-bath-cloth` (56db212, "tuning to come"), not on `claude/godot-anim`. On this branch there is no leg or foot wash step at all, and your legs do not go out to the tub rail. The text below describes the code as it is here.

Everyone in the bath is an adult and wears solid, opaque clothing: Elenwë a swimsuit, Wynn her dress with shorts under it, Maren her own dress, you a linen wrap (design bible rows 38, 42). The scene is affectionate and never sexual.

## How it starts (place, key, menu choice)

- Place: the Lantern Bath (`scenes/bath.tscn`). You get there from the circle room by "open the seashell" on the turned shelf, or through the hidden panel in the den.
- Look at the broad tub steps or at the tub bench and press **E** on "step down into the bath" (range 3 m). No menu.
- Each later part is one press of **E** on the single prompt that rides in front of you.

## Preconditions

- You are not already in the wash, and (recorded version) not still climbing out from leaving early.
- You are not sitting on a resting seat, and nothing else holds the camera (basin, mirror wipe, pipe).
- Which version runs is chosen once when the room loads (`BathTake.available`): the **recorded wash** if the second attendant is Wynn and both `data/bath_take.json` and `model/LBTake.glb` exist; otherwise the **plain wash**. Wynn is the default. Maren is only chosen by the `--second=maren` launch argument; no in-game choice was found.
- No hearts level, time of day or earlier progress is required.

## Steps

### Recorded wash (Wynn, the normal case)

Played back from a recording of the web bath at 15 frames a second: both attendants' walking, arms and faces, your body and linen, props, your eye position and view, lines, splashes and pours. You cannot walk. The mouse still looks about on top of the recorded view (pitch limited to about 80 degrees; no sideways limit). Between presses both keep breathing, blinking and watching you.

1. **Step down** (about 5.9 s, automatic). Your eyes travel from standing at the steps (height 1.62) down to the tub seat (0.38), facing the far end. Elenwë goes to the tub rim on one side; Wynn comes round behind the bath along the deck to the other (changed from the recording so she is never over the water in front of you). Splashes as you go in; at about 2.6 s the lion starts pouring and steam rises. Elenwë speaks a "sit" line (0.5 s), Wynn hers (3.4 s). Your own body appears once you are seated.
2. **E "let her pour the warm water over you"** (about 17 s). Elenwë "warm" line (0.3 s). A jug is tipped about 3.4 to 5.4 s: ropes of water, drops and foam fall in front of you. Wynn "warm" (3.8 s). Elenwë "hair" (6.9 s); from about 7.9 s foam and bubble pops and brush sounds. Wynn "hair" (10.2 s). Elenwë "hairClose" (12.2 s). Your view rises toward the window.
   - Optional **E "blow the foam off your nose"** (8.6 to 12.0 s): bubbles puff from in front of you, a pop, Elenwë looks surprised then amused ("playHair"), Wynn answers about 2 s later.
3. **E "lean forward: shoulders and back"** (about 22 s). Elenwë "back" (1.1 s), shoulders lathered (1.7 s), Wynn "back" (4.6 s) with a sigh and a chime. Your view looks down at the water. Elenwë "rinse" (13.2 s). Two overlapping jugs about 14.9 to 17.5 s (water falls in front of you), lather cleared. Wynn "rinse" (16.5 s). Wynn kneels a little into the water for part of this step.
   - Optional **E "splash her, gently"** (17.5 to 18.9 s): a splash, Elenwë surprised, "playRinse", she splashes back with a puff and a brief dim of the screen, Wynn answers "playRinse".
4. **E "climb out for a warm towel"** (about 9.6 s). Lion off, splashes, you walk up and out to standing by the basins side. Elenwë goes to the towels, Wynn draws aside to let her by. Your view is turned off Elenwë so she stays out of a 16:9 picture. Elenwë "towel" (4.0 s), Wynn "towel" (6.6 s). The room's rail towels follow the recorded towel positions.
5. **E "settle on the settee for tea"** (about 11 s). You walk to the settee (eye 1.24); both go to the poufs. Elenwë "tea" (5.4 s), teapot pours about 5.9 to 7.0 s with the tea-pour sound and cup steam, Wynn "tea" (8.8 s). Your body and linen show again and you end holding the cup, looking down a little.
6. **After tea** you stay seated. The prompt is "ask for your pipe".

### Plain wash (Maren, or if the recording is missing)

Timers and tweens, no arm reaches and no recorded faces. Camera paths are the web's; your body is drawn in a simple seated "tub" pose (`bath_body.gd`).

1. **Step down** (about 5.8 s): you are walked into the tub (3.4 s), Maren goes round to the rim at once; splash at 1.2 s, lion and steam at 2.2 s, Elenwë walks to the rim and says "sit" (2.8 s), the second says "sit" (4.8 s). Note: "You settle onto the warm ledge. Press E to begin."
2. **Pour and hair** (about 15 s): Elenwë "warm"; jug over you 3.4 to 5.4 s; second "warm" 3.8 s; foam and Elenwë "hair" 7.3 s; second "hair" 12.8 s. Offer "blow the foam off your nose" 9.3 to 12.4 s.
3. **Back and rinse** (about 12 s): both move to "rimBack", "back" lines at 0 and 4 s; back to the rim and Elenwë "rinse" 7.5 s; pour 7.8 to 10.4 s; second "rinse" 10.5 s; foam cleared at the end. Offer "splash her, gently" is set for 11.5 to 14.5 s, but the step ends at about 12 s.
4. **Towel** (about 8 s): Elenwë "towel", a folded towel prop is carried from the rim, you climb out at 2 s with your view turned off her; second "towel" 5.5 s.
5. **Tea** (about 9.5 s): towel prop hidden, lion off, walk to settee; both to poufs; tea pour and Elenwë "tea" 5 s; second "tea" 8.5 s. Then walking is unlocked and you are counted as sitting on the settee.

## What the player can choose

- When to press E for each of the four parts (the plain wash does not chain or auto-advance either).
- The two optional playful presses above, each once per wash. Ignoring them changes nothing.
- Look around with the mouse.
- After tea: ask for your pipe (starts `pipe_ritual.gd`; the pipe itself is a separate routine), or get up.
- **Q** (pad LB) to stand up early.
- The mirror wipe, basin, talking, duck and shell are separate room actions, not steps of the wash.

## How it ends or is left (including Esc / interrupting)

Recorded wash:
- **After tea:** W, A, S or D, or Q, plays the recorded goodbye (about 3.6 s): you rise, Elenwë gives a "finish" line at 0.4 s, the second at 3.4 s. Then the attendants walk back to their places, you can walk, and the note "Scrubbed, rinsed, towelled and full of tea. You have never been this clean." appears. Arrow keys do not stand you up here. The prompt shows only the pipe offer; it does not say how to stand.
- **"ask for your pipe":** the same goodbye, then the pipe ritual starts (no "Scrubbed..." note).
- **Q before the tea step has finished** (any moment, including mid-step): Elenwë "early" line; if you are in the water you are tweened out along a path to the basin side with eyes above water, otherwise you just rise to standing height where you are. About 1.5 s after you are up the second gives an "early" line. Props, streams, hair pour, your body and sounds are switched off or hidden as listed in `_done` (the hand-held props in `LBTake.glb` are not reset or hidden there).
- During the goodbye take, Q and E do nothing.

Plain wash:
- After tea: "ask for your pipe" (only while you are still sitting and the pipe is not active), otherwise "stand up, clean and warm"; any walk key (WASD or arrows) also ends it. Note "Scrubbed...", then finish lines at 2 s and 5 s, then both go back to idle.
- Q: ends the wash only when no step is playing. `BathWash.leave()` returns while `busy`, so Q during a scrub does nothing. Leaving early between steps walks you out (3.8 s) with Elenwë's "early" line.

Both:
- **Esc** (pad Start) opens the settings screen. It does not leave or pause the wash: the room keeps running behind it, but takes no keys while it is open. The hold-Esc "leave this moment" in `together.gd` belongs to the circle room and is not loaded in the bath.
- **Backspace** (leave to the circle room) is ignored while the wash is on or the camera is locked.
- The wash is not saved: `keep.gd` keeps the last free standing spot, never mid-wash. The `washed` flag is not saved.

## Variations

- **Who:** Wynn (recorded) or Maren (plain, launch argument only). Elenwë is always there.
- **First time or later:** no difference in the steps. Lines are drawn at random without repeats until a list is used up, never the same twice running; the memory lasts only while the room stays loaded.
- **Time of day / hearts:** none found in the bath scripts.
- **Random:** line choice only (and drip timing). The recorded motion is identical every time.
- **Early vs finished:** different closing lines.
- **Damp wrap:** your wrap darkens while seated low in the water and dries over about 90 s.

## Implementation

- [bath.gd](../../../godot/CircleRoom/scripts/bath.gd): picks the version; hooks `pour`, `hair_pour`, `steam`, `foam`, `splash`, `tea_pour`; `_dry`; Backspace guard.
- [bath_use.gd](../../../godot/CircleRoom/scripts/bath_use.gd): the "step down into the bath" boxes, E handling, prompt label, seats.
- [bath_wash.gd](../../../godot/CircleRoom/scripts/bath_wash.gd) (`BathWash`): `PRESSES`, `enter`, `press`, `leave`, `_prompt`, `draw`, `say`, `turn_off`, `_move_player`.
- [bath_take.gd](../../../godot/CircleRoom/scripts/bath_take.gd) (`BathTake extends BathWash`, its versions run for Wynn): `enter`, `press`, `leave`, `_leave_early`, `_done`, `_send_back`, `_play`, `_pose`, `_cue`, `_line`; view and path corrections `_from_her`, `_off_her`, `_step_round`, `_draw_back`, `_out_of_your_view`, `_steady`, `_clear_of_bodies`.
- [bath_play.gd](../../../godot/CircleRoom/scripts/bath_play.gd): wraps the prompt for the two offers (`OFFERS`, `_find_offer`, `use_offer`).
- [bath_water.gd](../../../godot/CircleRoom/scripts/bath_water.gd): lion stream, steam, foam rafts, splashes, `HairPour`.
- [bath_sound.gd](../../../godot/CircleRoom/scripts/bath_sound.gd): procedural pour, splash, drip and scrub sounds, tea pour, rain and stove, `cue`, `_listen` (Elenwë's chime voice). Wynn's voice is in [wynn_ghost.gd](../../../godot/CircleRoom/scripts/wynn_ghost.gd).
- [bath_folk.gd](../../../godot/CircleRoom/scripts/bath_folk.gd): `go`, spots and walking for the plain wash and for returning to places; draping; `driven` is off while a take moves them.
- [bath_body.gd](../../../godot/CircleRoom/scripts/bath_body.gd): your body in the plain wash. [bath_cloth.gd](../../../godot/CircleRoom/scripts/bath_cloth.gd): towels and linen.
- Data: `data/bath_take.json` (takes `sit`, `step0` to `step3`, `finish`), `data/bath_anim.json` (spots and paths), `model/LBTake.glb`. Made by `scripts/godot/export_take_page.js`.

## Line pools

All in `godot/CircleRoom/data/bath_lines.json`, by speaker then key (written by `scripts/godot/extract_bath_lines.js`). The recording's own spoken words are only used to work out which key applies; `_line` then draws from the pool.

| Key | Elenwë | Wynn | Maren |
|---|---|---|---|
| sit | 3 | 1 | 2 |
| warm, hair, back, rinse, towel, tea | 3 each | 3 each | 2 each |
| hairClose (recorded wash only) | 3 | none | none |
| playHair, playRinse | 2 each | 2 each | 1 each |
| early / finish | 2 / 2 | 2 / 2 | 1 / 1 |

Example (Elenwë, sit): "Mind the steps, dear. One, two, three, and sit. The ledge is warm; I checked."

Keys present but with no caller found in the Godot wash: `warmWashed`, `arms`, `armsSolo`, `armsFingers`, `playArms`, `back*` extras (`backSolo`, `backWrite`, `playBack`, `backNoGuess`, `backPat`), `feet`, `feetKick`, `playFeet`, `feetBack`, `towelSolo`, `pipe`, `pipeCough`. (`mirror` is used by the mirror wipe, `basin` and `chat` by `bath_play.gd`.) Wynn's "Straight through" sit line is deliberately left out.

## Checks that cover it

- `bath_check.gd` (`--bathtest`): recorded wash in use for Wynn; swimsuit, shorts and solid wrap; no stage cues printed; each part finishes and is heard; walking works afterwards. `hair_checks` (two pours, timing, in picture, heard, gone after); `hair_left_early` (standing up mid-pour removes water and sound; it forces `busy = false` before `leave()`, so it does not show that Q works mid-step in the plain wash); `framing_checks` (nobody hangs over the water, is seen from underneath or fills the view; Elenwë at most 10% of the picture at towel and tea).
- `--bathtest --lines` (`wash_words`): no repeated lines across two washes where there is a choice; early and finish line pools; climbing out without jumps or dipping under; the two keep apart at the towel; Elenwë out of your picture when seated.
- `--bathtest --second=maren` (`plain_wash`): clothing solid, each of the four steps offered, finished, walk again, hair and framing checks.
- `--bathtest --hair`, `--framing`, `--myview` (pictures and measurements), `--bathcliptest --clip=wash` (clipping).
- `bath_play_check.gd` (`--bathplaytest`): both offers appear, taking one does not advance the step, both answer.
- `bath_body_check.gd` (`--bath-test`): your body in the tub, plain wash only. `feature_check.gd` (`wash`/`tub`): steps offered, you can leave. `spin_check.gd`: bones during the whole wash and an early stand-up. `extras_check.gd`: Backspace ignored in the wash; mid-wash not saved. `audio_check.gd`: wash sound cues. `extra_check.gd` `--dresstest`: opaque clothing; its bath fuzz leaves Q out of the keys.
- No check found for: pressing Q itself, the pipe request from the wash, the second attendant's finish line staying on screen, or props after leaving early. No leg-wash check on this branch (the WIP commit adds one).

## Differences from the web version

Compared: `web/bathhouse/lb-scene.js` (STEPS, offers, `next`, `sit`, `standUp`, prompt, line tables in part) and `scripts/godot/extract_bath_lines.js`.

- The web has six steps (warm chains into hair, back chains into rinse, towel, tea); Godot has four presses covering the same six.
- The web also ends the wash by looking up during tub steps ("stand up"); Godot uses Q.
- Web: after tea the next press goes to the pipe, and only after the pipe is it a finished wash. Godot lets you finish straight after tea.
- Web clamps how far you can look from the step's view and dims the screen during the hair rub and rinse; Godot has neither clamp nor those dims (no dim event in the recording).
- Godot additions: view turned further from Elenwë, visible hair and rinse pour, Wynn's way round the bath, kneel, side-steps and drift.
- Godot keeps the older Elenwë "warm" and back-writing lines (row 71) and drops one Wynn line.
- The web's "washed hands first" line is not used in Godot. The web has a fallback "quiet soak" when Elenwë fails to load; none found in Godot.
- Not compared: `lb-body.js`, `lb-figures.js`, `lb-water.js`, `lb-sound.js`, `lb-shell.js`, the second attendants' web files, and the web pipe.

## Unfinished, suspect or unverified

- **Second attendant's finish line cut off (recorded wash):** it is shown at 3.4 s of a 3.57 s goodbye, then `_done` overwrites it with the "Scrubbed..." note, so it is visible for under 0.2 s.
- **Props left in mid-air after leaving early:** `_done` does not reset or hide the take's props. Standing up while a jug or ewer is raised (they are up to about 1 m from rest at those moments) should leave it there until the next wash; the room's rail towels likewise keep their last state.
- **Plain wash, Q mid-step ignored** despite the comment "stand up early, mid-wash".
- Plain wash, pipe: `leave()` still runs its 2 s and 5 s finish lines and then sends both attendants to "idle", which would pull them away from the pipe positions just set.
- Plain wash: the "splash her" offer only has about half a second before the step ends.
- Recorded wash sound: all vessel pours use the lion's pour player, so a jug ending silences the lion while its stream is still shown (until it is cued again), and jug and tea pours sound from the lion's spot.
- Design bible row 38 describes arm and feet scrubs; neither exists as a step here. Row 73 is in progress elsewhere (see top).
- Not determined: how the goodbye's last eye position (just behind the settee) settles once walking collision takes over.
