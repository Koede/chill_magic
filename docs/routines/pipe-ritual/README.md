# The herb tray and pipe
> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

A cozy, fictional magical-herb smoke shared by adults in the Lantern Bath: you, Elenwë and the second attendant (normally Wynn the ghost). Affectionate, never sexual.

## How it starts (place, key, menu choice)
- **At the tray:** in the Lantern Bath, look at the herb tray by the settee (about 2.4 m reach) and press E on "sit down to the herb tray".
- **After the wash:** at the wash's last step, after the tea, E on "ask for your pipe". With the recorded wash (Wynn) the goodbye part plays first and the ritual starts when it ends. With the plain wash the wash ends and the ritual starts at once.
- Controller: A acts as E.

## Preconditions
- From the tray: you are not seated, no wash is running, and the ritual is not already on.
- From the plain wash: you are still on the seat after the last step.
- No hearts level, time of day or story flag is checked.

## Steps (numbered, in order: who does and says what, with camera, poses/faces, sounds, effects, rough timings)
The tray, pots and pipe are always in the room. A soft lamp over the tray is always lit.

1. **Sit.** Both attendants jump (no walk) to the poufs either side of the tray in the `sitpouf` pose. Your view jumps to just in front of the tray, then tilts down over about 0.8 s (field of view 68). Walking and the room's use prompts are locked, your own body is hidden, Wynn's water bubbles are hidden and her ghost mist is turned down. The mouse pointer is freed and a list of choices appears top right, with a hint line below.
2. **Pick.** Choose one of six plants. A small leaf ball flies from the pot to the grinder (0.5 s) and a note gives the plant's name and effect. You may then "Close the grinder" or add a second sprig (the same plant is allowed). A second sprig closes the grinder by itself.
3. **Grind.** Hold E or Space for about 2.5 s; the lid turns and a meter fills. Letting go pauses, with no decay. Or choose "Let Elenwë grind": she says a `grind` line and the grinder turns by itself. Her hands do not move for this.
4. **Pinch.** Press E twice; each pinch flies to the bowl. The ground herb is then replaced by the filled bowl.
5. **Pack.** Press E three times; a thumb dips into the bowl (0.45 s each).
6. **Strike.** Press E, or choose "Let Wynn strike it" (offered only if nobody has helped with this bowl; she says a `match` line). The match appears over the matchbox with `match_strike`, a flame and a flickering light. The view lifts a little. Wynn's hands do not move.
7. **Light.** Hold E for about 2 s. The pipe floats to your mouth and the match to the bowl. Letting go drains the meter slowly. If the match has burned 14 s it goes out ("There is always another.") and you return to Strike.
8. **Lie back.** The view moves to the lying position (eye 0.86, field of view 84, looking up) and the match disappears. The attendants keep the same seats. Whoever is set to hold the pipe (Elenwë at first) says a `hold` line and reaches to it (Elenwë left hand, Wynn right). An ember glows and gives off a thread of smoke.
9. **Draw.** Hold E or Space. The breath meter fills in 2.4 s times the first plant's `lung` (Cloudmint 1.6, so about 3.8 s; others 2.4 s). The ember smokes faster. On release:
   - under 4%: nothing;
   - under 30% (a quick puff): a smoke ring and a very short exhale;
   - 30 to 70%: a thin stream of smoke for about 1.1 to 1.9 s;
   - 70% or more: the stream, then the plant's own shape when the breath ends (about 1.9 to 2.6 s), with a 50% chance that one of them says a `shape` line.
   - `pipe_puff` plays, louder for a deeper breath. Cloudmint also gives bubbles.
10. **Cough (you).** Hold more than 0.9 s past full (not with Cloudmint): messy smoke, "You cough.", a made-in-code cough sound, and the draw is used up. About 0.9 s later one of them looks worried and asks if you are alright.
11. **Shapes.** Moths flap (three), a gold flame with two stars, a drizzling cloud, wandering fireflies, a beating heart pair with falling petals, or a constellation. They drift up and fade after roughly 9 s times the plant's `linger` (ring 5, fireflies 16). Look at one and press F (after it is 0.8 s old) to pop it into sparkles.
12. **The guest's turn.** "Offer ... a puff" (refused silently while you are drawing or breathing out, during another turn, or with a spent bowl). The list empties. She reaches and leans in (0 to 1.5 s), draws with eyes closing and the pipe at her lips (to 3.6 s), holds it contentedly (to 4.6 s), then:
    - **No cough:** she blows smoke up and over you (to 6.0 s), then looks blissful. Wynn says a `puff` line and makes a ring; Elenwë says a `hold` line. Choices return at about 7.6 s.
    - **Cough** (Elenwë 45%, Wynn 20% per puff; never with Cloudmint): three jerks with her free hand to her mouth and smoke. After 1.0 s the other looks worried, turns to her and asks. At 3.6 s the cougher answers and both laugh. Choices return at about 11.4 s.
    - A guest's puff does not use up your draws.
13. **Mood.** Each puff raises a mood level that colours a light in front of you and the edge of the view in the first plant's colour (Hearthroot brighter; Starthistle dims the view instead). It fades slowly.
14. **Spent.** After the first plant's number of draws (Hearthroot 14, others 10) the hint reads "The bowl is spent". If your last draw was a normal exhale, the holder (or Elenwë) says a `done` line; after a final cough there is no line. Choose "Pack another bowl" (back to Pick, attendants sitting up) or "Set the pipe down".

Faces and body movement while lying back come from `pipe_acting.gd` (relaxed lids and a slight smile at rest, then reach, draw, hold, blow, bliss, cough, worried, laugh). Wynn's ghost light also dims on her draw, brightens on the out-breath, flickers on a cough, and she chimes or hums with her lines, laughs and bliss.

## What the player can choose
- Which plants (one or two). The first plant decides draws, lung, mood colour and the no-cough rule. Later exhales alternate between the two plants' smoke and shapes.
- Whether Elenwë grinds or Wynn strikes (one helper per bowl).
- While smoking: pass the holding between Elenwë and Wynn, "Hold it yourself", offer either a puff, set the pipe down.
- How long to hold each breath, and which shape to pop.
- **Menu controls:** click, or W/S/arrows to mark and E/Enter to take; keys 1 to 9 also work (numbers shift once "Close the grinder" is added at the top). On Pick the first row starts marked. Elsewhere nothing is marked, so E works the tray. Space never takes a menu row. Hold the right mouse button (or right stick) to look about.

## How it ends or is left (including Esc / interrupting)
- "Set it all down" or "Set the pipe down" ends it at once: props reset, smoke, bubbles and mood cleared, shapes dropped, faces reset, controls unlocked, view to standing height at a fixed spot near the settee (3.2, 5.1) with field of view 68. The attendants walk back to `idle`.
- **Esc (controller B)** goes back one step instead of leaving (`pipe_menu.gd` `back`). If a row is marked (except on Pick) it only unmarks. Pick removes the last sprig, or if there is none asks "Set it all down?". Grind, pinch, pack, strike and light each step back one. While smoking it asks. In the question, Esc or "Keep going" resumes.
- Esc therefore never opens the settings screen during the ritual. Controller Start still can; the room is not paused, but held keys read as released.
- Backspace (leave the room) is ignored. The ritual swallows all other keys except F11, which includes M (mute).
- There is no fail state. Nothing about the ritual is saved, and the player's position is not saved while it runs.

## Variations (who, first time vs later, time of day, hearts level, random branches)
- **Who:** Elenwë and the "second" attendant. If the game is launched with `--second=maren`, the pipe code still names the second one "Wynn" and uses Wynn's lines (read from code; Maren gets no lines of her own here).
- **First time vs later, time of day, hearts:** no differences. The design bible's evolving "pipe cough bit" is not implemented here.
- **Random:** line choice, guest coughing, the shape remark, who asks after your cough, shape placement.
- The chosen holder is remembered between bowls and between sittings while the room stays loaded.

## Implementation (files and functions, as relative links like ../../godot/CircleRoom/scripts/x.gd with function names; line numbers optional)
- [bath.gd](../../../godot/CircleRoom/scripts/bath.gd): `_ready` creates the ritual and the tray's use item.
- [bath_take.gd](../../../godot/CircleRoom/scripts/bath_take.gd): `_prompt`, `ask_for_pipe`, `_done`. [bath_wash.gd](../../../godot/CircleRoom/scripts/bath_wash.gd): `_prompt`.
- [pipe_ritual.gd](../../../godot/CircleRoom/scripts/pipe_ritual.gd): `setup`, `start`, `stop`, `_reset`, `_kneel`, `_view`, `_step`, `pick_plant`, `help_grind`, `help_match`, `_strike`, `press`, `_lie_back`, `_smoke_rows`, `set_holder`, `offer`, `_guest_step`, `start_inhale`, `end_inhale`, `_shape`, `_shape_for`, `_shapes_step`, `pop`, `_reach`, `_input`, `_process`.
- [pipe_acting.gd](../../../godot/CircleRoom/scripts/pipe_acting.gd): `act`, `cough`, `you_coughed`, `step`, `sound`, `_cough_stream`.
- [pipe_menu.gd](../../../godot/CircleRoom/scripts/pipe_menu.gd) (added by [extras.gd](../../../godot/CircleRoom/scripts/extras.gd)): `sync`, `back`, `ask`, `resume`.
- [pipe_pool.gd](../../../godot/CircleRoom/scripts/pipe_pool.gd): the smoke and glint particle pools.
- Others: [bath_body.gd](../../../godot/CircleRoom/scripts/bath_body.gd) `_want`, [wynn_ghost.gd](../../../godot/CircleRoom/scripts/wynn_ghost.gd) `_answer`/`_listen`, [bath_water.gd](../../../godot/CircleRoom/scripts/bath_water.gd) (bubbles keep clear of the pipe).
- [steam.gd](../../../godot/CircleRoom/scripts/steam.gd) is kettle, teapot and cup steam; it is not used by the pipe.
- Assets: [data/pipe.json](../../../godot/CircleRoom/data/pipe.json), `model/PipeSet.glb`, audio `match_strike.ogg` and `pipe_puff.ogg`, shaders `pipe_smoke`, `pipe_glint`, `bubble`, `glow`. Exporter: [export_pipe_page.js](../../../scripts/godot/export_pipe_page.js).

## Line pools (data file and key; how many entries; at most a short example or two)
All shown as on-screen notes; bracketed cues such as [cough] are stripped.

`data/pipe.json`, `lines.<who>.<key>`:

| Key | Elenwë | Wynn | Juniper | Used by the Godot code |
| --- | --- | --- | --- | --- |
| grind | 2 | 2 | 2 | Elenwë only |
| match | 1 | 1 | 2 | Wynn only |
| hold | 2 | 2 | 2 | yes (also Elenwë after a good puff) |
| puff | none | 2 | 2 | Wynn |
| shape | 2 | 2 | 2 | Elenwë and Wynn |
| done | 1 | 1 | 1 | Elenwë and Wynn |
| cough | 3 | none | none | not used |
| tease | none | 2 | 2 | not used |

Juniper's pool is never used. Example (Wynn, done): "All ash now. It was a good bowl."

In `pipe_acting.gd`: `ASK` 3 each for Elenwë and Wynn (asking the other), `ASK_YOU` 2, `REPLY` 3 each (the cougher's answer). Example: "Are you alright??"

Plant names, moods and effect sentences are in `data/pipe.json` `herbs` (six, in `order`): Moth orchid, Hearthroot, Cloudmint, Firefly fern, Duskrose, Starthistle.

## Checks that cover it (search the *_check.gd files and scripts/godot; name the check and what it asserts; say plainly if none was found)
None were run for this document.
- [pipe_check.gd](../../../godot/CircleRoom/scripts/pipe_check.gd) (`--pipetest`, also feature `pipe` in `feature_check.gd`): tray visible before sitting; sitting locks the room; arms clear of the tray and list; Wynn's bubbles rest; each bowl step advances; both heads in view and faces clear; Wynn's wrap reads as solid clothing; ring, moth shape and own cough; for each attendant a puff with and without cough, eyes closing, being asked after; setting down unlocks; the other five plants each make their shape. In its "helped" bowl only Elenwë's grind is exercised, because it presses E to strike when she has already helped.
- [extras_check.gd](../../../godot/CircleRoom/scripts/extras_check.gd) `_pipe_menu`: marked rows, W/S/E/Enter, Esc backing out and asking, nothing marked at the tray, Backspace ignored, controller B.
- [bath_check.gd](../../../godot/CircleRoom/scripts/bath_check.gd): `_do_pipe` walks the ritual for clipping, including props and each holder; spoken lines (including `pipe.json`) show no bracket cues.
- [audio_check.gd](../../../godot/CircleRoom/scripts/audio_check.gd): the pipe and match sound files are accounted for.
- No check was found for the wash-to-pipe handover, the match burning out, or popping a shape with F.

## Differences from the web version (name the web files compared; say "not compared" for anything you did not check)
Compared by reading: [pipe-ritual.js](../../../web/shared/pipe-ritual.js) (main parts), [PIPE-RITUAL.md](../../../web/shared/PIPE-RITUAL.md) and `pipe()` in [lb-scene.js](../../../web/bathhouse/lb-scene.js).
- **Input:** the web uses pointer actions (drag sprigs and pinches, circle the grinder, hold the thumb, swipe the match, carry the flame to the bowl) with hover cards. Godot uses a choice list and E presses or holds.
- **Escape:** the web sets everything down at once and glides back to the saved view. Godot steps back, asks, and returns you to a fixed spot.
- **Camera:** the web glides between views, looks down at the bowl while you draw, sways and shakes on a cough. Godot cuts position, eases tilt and field of view, and has none of those motions.
- **Guest:** in the web Elenwë always coughs (then Wynn teases) and Wynn always makes a ring, over about 6 s. Godot uses chances and the ask-and-reply exchange.
- **Helpers:** web helpers' hands reach to the grinder and matchbox; Godot's do not. In the web a helper's one turn lasts the whole sitting (`resetProps` keeps it); in Godot it resets with each bowl.
- **Blends:** the web mixes both plants (colour, most draws, longest lung, either no-cough or dim). Godot takes most of these from the first plant.
- **Missing in Godot:** the per-blend drone and chimes, the wick-catch sound, popping bubbles, fireflies singing when tapped (the effect text still promises it), waving through smoke.
- **Smaller:** the web draw is 2.3 s times lung with cough 1.1 s past full; Godot 2.4 s and 0.9 s. Web shapes form farther out.
- Not compared: visuals of the models and shaders, particle tuning in detail.

## Unfinished, suspect or unverified
- **Script error likely when you hold the pipe yourself:** `holder` can be `""` and is never reset. The next `_lie_back` (another bowl, or sitting again) reads `WHO[holder]`, which has no `""` key. The function would stop before refreshing the choices and hint. Not reproduced in the game.
- `bath_check.gd` `_do_pipe`, helped pass: after `help_grind`, `help_match` returns early (a helper already helped), so that pass appears never to light the pipe or truly lie back.
- Cough behaviour does not match the file's header comment ("Elenwë coughs every time") or the design bible's pipe bit. Elenwë's `cough` lines and Wynn's `tease` lines are unused, and Elenwë praises a good puff with a "Lie back..." holding line.
- When a match burns out, the pipe is not put back on its stand; it seems to stay in the air until relit or stepped back.
- After "Pack another bowl", `pipe_acting` stops updating until you lie back again, so a face may keep its last expression. Unverified.
- Delayed ask/reply lines check only that the ritual is active, so a quick stop and restart could let an old line through.
- The comment in `_lie_back` and near `WORK` says only the facing changes between sitting and lying; the code uses identical spots and facing.
- Design bible pipe items not here: fogbloom and seafoam blends, candle and season influence on shapes, asking Elenwë to shape the smoke.
