# Kiss (standing)

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

All characters are adults. The kiss is affectionate, never sexual.

## How it starts (place, key, menu choice)

- Place: the circle room. Walk within 1.6 m (measured across the floor) of Elenwë or Juniper and look toward her. The prompt reads "E   talk to <name>      F   ask her over".
- Key: E or Enter opens her talk menu.
- Menu choice: "Kiss her", the 4th entry. Press 4, or move with W/S or the arrows and press E or Enter, or click it. On a controller, A stands in for E and B for Esc.
- Typing "kiss" under "Say something…" does not start a kiss. She only answers in words ("Press close and ask." / "That's what the kiss option is for"), worth 1 on the hearts scale.

## Preconditions

- No moment is already playing and you are not in bed.
- You are on the main level or the kitchen half level. The prompt for her is not offered while you are up the ladder or beyond the blue door.
- No hearts level, time of day or earlier action is required.

## Steps (numbered, in order)

Before the kiss, `talk_to` marks a moment as playing: walking and mouse look stop and the camera follows the script. If she is away from her home spot she is stood facing you. The first time you open her menu in a session she says a "hello" line.

1. She comes to you. She gets up if needed and walks to a clear spot 0.56 m away, on her side of you if there is room. The camera turns to her eyes. If the walk takes more than 14 s she is placed there. About 0.45 s settle, then 0.2 s more.
2. She speaks a "before" line: `kissFirst` if you have never kissed her, else `kissBefore`. The words show at the bottom, her mouth moves and her small voice plays. It lasts 1.2 s plus 0.045 s per character.
3. She steps in to 0.44 m (0.6 s ease, "hold" pose), puts her hands toward your shoulders and blushes. 0.7 s.
4. She tilts her head (Elenwë +0.15, nodding down -0.12; Juniper -0.17, nodding up 0.14 and rising 0.07). The camera leaves your standing spot for a point 0.2 m from her mouth, slightly above it, looking between mouth and eyes. 0.85 s.
5. The kiss: her eyes close, her lips shape the kiss (0.8), your eyelids come half shut (`KISS_LIDS` 0.5, black bars from top and bottom), a rose tint rises (0.8) and the view rolls slightly against her tilt. 1.15 s.
6. Two synthesised sounds play, a short kiss chirp and a double heartbeat. The kiss is counted and hearts are awarded (8 the first time, 4 after; see Variations). A heart floats up from her head and the hearts display updates. If this raises her hearts level, her level-up line is spoken here, during the kiss, and the rest waits for it.
7. The hold continues 1.9 s.
8. Parting: your eyes open, the tint drops to 0.25, the roll and kiss mouth clear. The camera draws back to 0.55 m from her at a fixed height of 1.62, watching her eyes. 0.7 s. Her eyes open and her head straightens. 0.5 s.
9. She speaks an "after" line: `kissFirstAfter` or `kissAfter`.
10. The tint goes. She steps back to about 0.65 m from you and drops her hands. 0.6 s.
11. 60% of the time the other companion says her `kissAside` line, from wherever she is. The camera does not turn to her and she gets no special face.
12. The moment is noted as "afterKiss" for small talk, and her talk menu comes back.

Apart from the walk and any level-up line, the fixed waits add up to about 6 s, plus the two spoken lines and the aside.

## What the player can choose

- Nothing inside the kiss itself.
- E or Enter during it cuts short whichever timed wait is running (a line or a hold), one wait per press.
- Mouse look and movement are ignored.
- Afterwards you are back at her menu and may choose Kiss her again or anything else.

## How it ends or is left (including Esc / interrupting)

- Normal end: back to the talk menu. "That's all for now" (or Esc at the menu) ends the moment: expressions, hands and tilts are cleared, the camera returns to your standing eye, and she walks home unless you asked her to stay close. If you then stand still, nothing else is forced.
- A tap of Esc during the kiss does nothing. After 0.15 s of holding, "Keep holding Esc to leave" appears. At 0.8 s the moment is left (`leave_moment`): lines and waits return at once, the screen dims to 0.75, and the menu answers "bye" by itself.
- Leaving does not abort `kiss()`. The remaining steps run almost instantly, so even if you leave during her walk or "before" line, the kiss is still counted, hearts are still given, both sounds still play and the first-kiss lines are used up. If she was still walking she is placed at her spot. A level-up line that falls in this window is skipped.
- Settings screen: Esc does not open it during the moment, because `together.gd` `_input` swallows keys while busy. By the code, the controller Start button still opens it; the room is not paused, so the kiss would play on underneath.
- F (ask over) and G (greeting hug) do nothing during the moment.
- The real-world safety message cannot be raised from inside the kiss (it comes from typed text).

## Variations

- Who: Elenwë is treated as the tall one (head tilt and nod as in step 4, roll mirrored). Lines and pet names differ.
- First time vs later: decided by `memory[who].kisses == 0`. The count is per companion and is also raised by the bed kiss and the table kiss, so if either happened first, the standing first-kiss lines never play for her.
- Hearts: `together_words.gd` `gain` turns the 8 or 4 into half as many points (4 or 2), capped at 8 points per companion per real day. Past the cap the heart still floats but nothing is added. Level thresholds are 0, 6, 20, 44, 80 and 130 points.
- Hearts level also sets her pet name in `{pet}` and unlocks some `kissAfter` lines (level 3+ or 4+).
- Random: which line (no repeat until the pool is used up), the 60% aside, and which pet name.
- Time of day: no effect on the kiss.
- Later small talk: for 240 s afterwards the duet `kiss-reaction` (both at level 1+, once per evening, 5 beats) is eligible. It can only play when you are out of the menu, on the small talk's own timer, and a later hug, gift, bottle or reading replaces the "last thing done".
- Repeating: after three talks in a row with the same companion, the other may say a "jealous" line once per evening (any talk, not only kisses).
- Related kisses that are not this routine: the table kiss `seat_kiss` (she kneels; used only by spin-the-bottle dares), `cheek_kiss` and `cuddle` (also at the table), the pack's `peck` and `nestle` dares (at the table), and the bed kiss `bed_kiss_from`. None of these is a standing kiss. The G greeting hugs contain no call to a kiss.

## Implementation

Script chain: [together.gd](../../../godot/CircleRoom/scripts/together.gd) <- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd) <- [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd) <- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd). [room.gd](../../../godot/CircleRoom/scripts/room.gd) loads the last one.

- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `_look`, `words`, `use` (prompt and E), `_directed` (scripted camera and roll), `occupied` (input lock).
- `together_chatter.gd` `talk_to` wraps `together.gd` `talk_to` (menu).
- `together_chatter.gd` `kiss` calls `together.gd` `kiss` (the whole sequence), then `_did("afterKiss")`.
- `together.gd`: `come`, `shoulders`, `face`, `wait`, `sound`, `_tone`, `_step_back`, `_end`, `leave_moment`, `_watch_leave`, `_input`, `_process` (eyelids, tint, roll, dim).
- Overrides that actually run: `fond`, `gain`, `pick`, `pet`, `fill` from `together_words.gd`; `line` and `hush` from `together_chatter.gd`.
- [circle_walk.gd](../../../godot/CircleRoom/scripts/circle_walk.gd): `scene_take`, `scene_walk`, `scene_pose`, `scene_release`, `_expression` (kiss = mouth shape `Fcl_MTH_U`, blush fades by itself), `_hands`.

## Line pools

In [together.json](../../../godot/CircleRoom/data/together.json), per companion under `say.<who>`:

| Key | Elenwë | Juniper |
|---|---|---|
| `kissFirst` | 1 | 1 |
| `kissFirstAfter` | 2 | 2 |
| `kissBefore` | 5 | 5 |
| `kissAfter` | 8 (some gated by level) | 8 (some gated by level) |
| `kissAside` (said by the one not kissed) | 1 | 1 |

- Examples: Elenwë, before: "Tilt your chin up. There." Juniper, before: "You have to lean down. I'm travel-sized."
- Level-up lines: `upline.<who>` (one per level). Pet names: `companions.<who>.petNames`.
- Duet: `duo.banter`, id `kiss-reaction`.

## Checks that cover it

None was run for this document.

- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd) `--feature=kiss[:who]`: calls `kiss` directly and asserts it "plays through" within the time limit.
- Same file, `kissframe` (`kiss_framing`): for standing, table and bed kisses, asserts the eyelids peak between 0.4 and 0.56 and her eyes sit inside the open strip; takes a picture.
- [clip_check.gd](../../../godot/CircleRoom/scripts/clip_check.gd) `--clip=kiss`: from 1.3 m and 0.7 m, asserts the figure does not pass through the other (3.5 cm limit) and nothing comes through the camera.
- [bed_check.gd](../../../godot/CircleRoom/scripts/bed_check.gd): chooses kiss from the menu, asserts hearts rise; asserts each goes back to her corner.
- [spin_check.gd](../../../godot/CircleRoom/scripts/spin_check.gd): plays kiss for both while watching for spinning bones or figures.
- [dialogue_check.gd](../../../godot/CircleRoom/scripts/dialogue_check.gd): "Kiss her" is in the menu; an `afterKiss` duet becomes eligible (the "just kissed" state is set by hand).
- No check was found that asserts first-kiss versus later lines, the kiss count, the aside, leaving during a kiss, a level-up during a kiss, or a kiss on the kitchen level. The `leave` feature check holds Esc on the greeting, dance, story, stars and bottle only.

## Differences from the web version

Compared: `kissScene`, `bedKiss` (briefly), `fond`, `shoulders`, `moment`, the talk menu and the kiss lines in [playable.html](../../../web/bedroom/playable.html), and the `kissed` entries and `afterKiss` tag in `web/shared/companions`. Other web files were not compared.

| | Web | Godot |
|---|---|---|
| Eyelids | 0.82 (nearly shut) | 0.5 |
| Rose tint | 1.0 | 0.8 |
| Camera | 0.15 m from her mouth, 0.04 up | 0.2 m, 0.055 up, aim nearer the eyes |
| Level-up line | `fond` only queues it; it is said later, outside the kiss | said at once, inside the kiss |
| After the kiss | she stands where she is | she steps back to about 0.65 m |
| The aside | the other looks surprised; skipped if she is lying down | line only |
| Before her first line | one 0.45 s wait after arriving | 0.45 s plus 0.2 s |

The head tilt, nod and rise values and the main hold timings (0.7, 0.85, 1.15, 1.9, 0.7, 0.5 s) match. Web leaving behaviour during a walking kiss was not compared.

## Unfinished, suspect or unverified

- Suspect: a level-up during the kiss makes her speak while her eyes are closed, lips shaped for a kiss and the camera 0.2 m from her mouth. This is likely early on, since a first kiss gives 4 points and level 1 needs 6.
- Suspect: the pull-back camera in step 8 uses an absolute height of 1.62 and ignores the floor under you. On the kitchen half level (floor about 0.53) the view would drop about half a metre, then rise again. Any other floor not at height 0 would be off the same way.
- Suspect: leaving with Esc before the lips meet still counts as a kiss (see above).
- The aside is voiced even if the other companion is far off or out of view.
- Unverified: how the shoulder hands look once the camera has moved close (their targets follow the camera), whether the floating heart is visible between the half-closed lids, and the controller Start behaviour during the moment.
