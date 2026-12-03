# Hold her (hug from the menu)

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

This covers the "Hold her" choice and the step back at the end. The run-up hug on **G** (or when she arrives after being called) is a different routine (`hug_greet`) and appears here only where it helps to tell them apart.

## How it starts (place, key, menu choice)

- Place: the circle room.
- Look at Elenwë or Juniper from nearby and press **E** (or Enter; controller A). Her talk menu opens, titled with her name.
- Choose **3, "Hold her"**: number key, mouse click, or W/S or arrows then E/Enter.
- The call chain is `walker.use` -> `talk_to(who)` -> menu value `"hug"` -> `hug(who)`.

## Preconditions

- No other moment is playing and you are not in bed (`talk_to` returns if `busy` or `in_bed`).
- She must be the thing you are looking at: within 1.6 m measured across the floor and roughly ahead of you. A nearby object that scores higher can take the prompt instead. Not available from up the ladder; in the hallway the targets are handled by the run code instead.
- There is no hearts level, time of day or cooldown requirement. The choice is always in the menu.
- Opening the menu first: if she is already up and about she turns to face you. The first time per session she also says a "hello" line before the menu appears.

## Steps (numbered, in order)

Throughout, your own movement and mouse look are locked and the scene steers the view. Both companions are adults; this is an affectionate, clothed hug.

1. **She comes to you** (`come(who, 0.55)`). A seated or kneeling companion gets up first (about 0.45 s), then walks at 0.85 m/s to a clear spot 0.55 m from you, trying the side she is already on first and then turning around you. The walk is limited to 14 s; after that she is placed on the spot. She stands facing you, the view turns to her eyes, and there is a 0.45 s pause.
2. **Her opening line** (`hugBefore` pool). Subtitle with her name, mouth moving, synthesised voice notes. It lasts 1.2 s plus 0.045 s per character.
3. **Into the hug** (blend 0.6 s). She moves to 0.31 m from you on the line between you, in the "hold" pose:
   - Hands go to two points 0.2 m to each side of your eyes, 0.14 m behind them, and 0.2 m below (Juniper 0.3 m below), elbows down, so her arms go round you.
   - Eyes shut. Head tilts (Elenwë one way, Juniper the other, 0.2 rad).
   - The view looks at her eyes (Juniper: 0.1 m lower) with a slower, softer follow.
   - A faint pink tint fades in and your eyelids partly close (a dark bar of about 16% of the screen height at top and bottom).
   - A synthesised double heartbeat plays.
4. After 1.1 s she says **her hug line** (`hug` pool).
5. **Hearts** (`fond(who, 3)`). Normally 2 points (half of 3, rounded up), limited to 8 points per companion per real day from all sources. Her cheeks blush (fading by itself), a pink heart floats up from her head, the hearts display updates and progress is saved. If this reaches a new heart, she also says that level's "upline" line while still holding you.
6. A second heartbeat, then she holds on for 1.8 s.
7. Tint and eyelids fade out, her eyes open, her head straightens.
8. **The step back** (`_step_back`). Her hands let go and she moves (blend 0.55 s, wait 0.6 s) to 0.65 m from you on the same line. If that spot is not open floor, another clear spot about 0.65 m away is picked. She stands facing you.
9. The game records that a hug just happened (`_did("afterHug")`) and the talk menu comes back.

Rough length after she reaches you: about 10 to 12 s, more with a long line or a new-heart line.

## What the player can choose

- Nothing inside the hug itself.
- **E / Enter** during it skips the current timed wait (a line or a pause), one per press. It does not shorten the walk over.
- **Hold Esc** for 0.8 s to leave (see below).
- Afterwards the full talk menu is back, including "Hold her" again.

## How it ends or is left (including Esc / interrupting)

- **Normal end:** back to the menu. "That's all for now" (or a tap of Esc in the menu) closes it. `talk_to` then sends her home unless you asked her to stay close, and `_end` clears hands, tilt, faces, tint and eyelids and gives you control back.
- **Holding Esc:** a "Keep holding Esc to leave" hint appears after 0.15 s. At 0.8 s `leave_moment` sets `leaving`, the screen dims, and every remaining wait and line is skipped. The hug code still runs to its end in a few frames, then the next menu call answers "bye" by itself.
  - Hearts are still awarded and `afterHug` is still recorded, even if you leave during the walk over.
  - Both heartbeat sounds are still triggered, close together.
  - Leaving during the walk places her at the destination (blended) before the rest runs through.
- **A tap of Esc** during the hug does nothing; the settings screen does not open because `together.gd` swallows the key.
- **Other keys** (G, F and so on) are swallowed while the moment plays.
- **Controller:** B is translated to Esc, so holding it should leave in the same way. Start opens the settings screen at any time, and no pause of the scene was found. Neither was tried.

## Variations

- **Who:** separate line pools; Juniper's hands are 0.1 m lower and the camera looks slightly lower; head tilt is mirrored. Elenwë and Juniper otherwise follow the same steps.
- **First time vs later:** no special first hug. Lines are drawn at random without repeats until the pool is used up (per session).
- **Time of day:** no effect on the hug.
- **Hearts level:** changes the pet name used where a line has `{pet}` (your typed name replaces `{you}`, not `{pet}`). None of the hug or `hugBefore` lines is gated by hearts. A new-heart line can interrupt the middle of the hug.
- **Asked to stay close:** the hug is the same, and she is not sent home when the menu closes.
- **Afterwards, chance chatter:** for 240 s the pair's `hug-reaction` exchange qualifies (not in bed). "after..." exchanges get priority when the next unasked exchange is due, but it is not immediate or guaranteed, and each exchange plays once per session. Unasked talk is off in self-tests.
- **Third talk in a row with the same girl:** after that menu closes the other one may say a "jealous" line, once. This belongs to `talk_to`, not to the hug itself.
- The hug is not stored as a remembered activity (`noted`), so it is not recalled on a later visit.

## Implementation

The script chain is [together.gd](../../../godot/CircleRoom/scripts/together.gd) <- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd) <- [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd) <- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd).

- [together.gd](../../../godot/CircleRoom/scripts/together.gd): `talk_to`, `choose`, `come`, `spot_near`, `hug`, `shoulders`, `_step_back`, `wait`, `said`, `sound`, `leave_moment`, `_watch_leave`, `_input`, `_end`, `_process` (tint and eyelids).
- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd) (these versions are what run): `hug` (calls the base, then `_did`), `line` (adds the voice), `talk_to`, `apt`, `duet`.
- [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd) (overrides): `fond`, `gain`, `pick`, `pet`, `fill`.
- [circle_walk.gd](../../../godot/CircleRoom/scripts/circle_walk.gd): `scene_take`, `scene_walk`, `scene_pose`, `_scene_live`, `_hands`, `_steady_arms`, `_expression`, `scene_release`.
- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `_look`, `use`, `_directed`.
- [pad.gd](../../../godot/CircleRoom/scripts/pad.gd): `BUTTONS`.
- Poses: `poses.<who>.hold` and `.stand` in [together.json](../../../godot/CircleRoom/data/together.json).

## Line pools

All in [together.json](../../../godot/CircleRoom/data/together.json).

| Key | Elenwë | Juniper |
| --- | --- | --- |
| `say.<who>.hugBefore` | 3 | 3 |
| `say.<who>.hug` | 7 | 7 |

- Examples: Elenwë, "Come here, then. All the way." Juniper, "Hug! Incoming!"
- The 7 `hug` lines include the 3 from `extra.<who>.reactions.hugged`, merged in when the data was extracted.
- Also possible: `say.<who>.hello` (4 each, before the first menu), `upline.<who>` (5 each), and `duo.banter` id `hug-reaction` (one exchange).
- `data/hug_lines.json` is for the G / arrival hug, not this one.

## Checks that cover it

No check was run for this document.

- [bed_check.gd](../../../godot/CircleRoom/scripts/bed_check.gd): picks "hug" from the real talk menu for both; asserts the moment finishes and her love value rises (the daily count is cleared first).
- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd), feature `hug`: calls `hug` directly; asserts it finishes and takes pictures.
- [spin_check.gd](../../../godot/CircleRoom/scripts/spin_check.gd): `hug_elenwe` / `hug_juniper`, direct calls; its `moment` helper asserts that they finish.
- [clip_check.gd](../../../godot/CircleRoom/scripts/clip_check.gd), section `hug`: calls `hug` from 1.3 m and 0.7 m; `clip_meter.gd` measures bodies and the camera passing through things.
- [dialogue_check.gd](../../../godot/CircleRoom/scripts/dialogue_check.gd): asserts "Hold her" is among the menu labels.
- The "hugs from a comfortable distance" test in `check.gd` and the G-hug tests in `more_check.gd` cover `hug_greet`, not this routine.
- Not found: a test of the step-back position, of holding Esc during this hug (`feature_check` `leaving` uses other long moments), or of the `hug-reaction` exchange.

## Differences from the web version

Compared: `hugScene`, `come`, `spotNearYou`, `toward`, `stepBack`, `shoulders`, `talkTo`, `thump`, the `afterHug` tag and the line merge in [playable.html](../../../web/bedroom/playable.html). The `hugged` lines were located in `web/shared/companions/*.json`. `companions.js` was not compared.

| Point | Web | Godot |
| --- | --- | --- |
| Where she comes to | 0.52 m, in front of where you face, kept apart from the other girl | 0.55 m, starting from the side she is already on; the other girl is not considered when choosing the spot |
| Hug position | 0.31 m, shifted 0.07 sideways, kept on clear floor | 0.31 m, straight on the line, no floor test |
| Blush and smile | blush 0.8 and a "glad" smile as the hug starts | no blush until the hearts are awarded |
| Hands | a very slight breathing sway | steady |
| Hug line | spoken softly (`soft`) | normal voice |
| Line length | 1.25 s + 0.04 s per character (or follows a recorded voice) | 1.2 s + 0.045 s per character |
| Step back | 0.62 m | 0.65 m, with a fallback spot |
| Holding Esc to leave | none found in the key handler | present |

The tilt, hand offsets, tint 0.55, eyelids 0.3, the 1.1 s and 1.8 s waits, the value 3 passed to `fond` and the "Hold her" menu entry match. The web hearts arithmetic and walking speed during `come` were not compared in full.

## Unfinished, suspect or unverified

- **Leaving early still pays out:** holding Esc, even during the walk over, still awards the hearts and records the hug.
- **The other companion is not considered** by `spot_near`, the 0.31 m hug spot or the `_step_back` spot, so one could end up overlapping her, or the walk could be held up by her until the 14 s limit places her. Not reproduced.
- **The close spot is not tested against furniture or cushions**, unlike the spot she walks to and the step back.
- **No blush during the approach**, unlike the web; it may be an unported detail.
- Whether the arms wrap cleanly without passing through the camera from all angles, and how the hug looks in raised areas of the room, were not verified.
