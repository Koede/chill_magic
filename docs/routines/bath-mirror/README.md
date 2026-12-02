# Wiping the bath mirror

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

Some room pieces, mirrors among them, are staged on other branches and not merged. What was seen: a reflecting closet mirror for the circle room (FWI-198, a separate mirror, `_mirror()` in `room_fix.gd`) and a parity check for this routine (`bath_steps_check.gd`) are on unmerged branches such as `claude/p-function`. A search of local and remote branches for added "mirror" lines found no change to `bath_mirror.gd` itself.

## How it starts (place, key, menu choice)

- Place: the Lantern Bath, the large fogged mirror on the west wall above the basins.
- Look at the glass from within 2.2 m. The prompt reads `[E] wipe the mirror`.
- Press **E** (pad **A**). There is no menu and no choice.

## Preconditions

- You are not sitting (the item is disabled while `seat` is set).
- Nothing else holds the camera (`use.locked` is false). That rules out the wash, the pipe and a wipe already running.
- If a wash prompt is active, E goes to that prompt before the item you are looking at.
- No hearts level, visit count, time of day or companion mood is checked.

## Steps

About 4.6 seconds from key press to control returning.

1. **Step up (0 to 0.8 s).** Your view glides in a straight line to the wiping spot (x 1.15, z 3.50, facing the mirror), eye height 1.62, pitch 0.05. Walking and other prompts are locked. Your own body appears, standing, arms down.
2. **Elenwë speaks (0.8 s).** One line from her `mirror` pool appears as a subtitle (6 s), and her talking animation is triggered.
3. **The wipe (0.8 to 2.6 s).** A figure eight is cleared into the fog, centred at the middle of the glass's width and 36% up its height (about 32% of the width and 14% of the height, plus the brush radius). Your right hand follows a small matching loop low at the right edge of the view; it does not touch the glass, because you stand a step back.
4. **The second attendant speaks (2.6 s).** A line from her `mirror` pool replaces Elenwë's subtitle, so Elenwë's line is on screen for only about 1.8 s. Your hand returns to rest.
5. **Look (2.6 to 4.6 s).** Two seconds in which the cleared stripe shows the room. Then your body hides and you can move again. The second line's subtitle lingers after control returns.

Effects and presentation:

- **Reflection:** a 320 x 246 second view from a mirrored eye behind the glass. It is blurred where fog is thick and sharp where wiped. It redraws up to 12 times a second while wiping or while any glass is clear, otherwise about every 0.3 s, and only when you are in front and within 5.5 m.
- **Your own body is not in the reflection.** It is put on a render layer the mirrored eye skips (the model has no head to show). This includes your wiping arm.
- **Refog:** clear patches lose `0.02 x (1 + steam level)` per second. At the default steam of 0.6 a fully clear spot is gone in about 31 s.
- **Camera:** only the glide in step 1. Mouse look is not blocked, but the glide overrides yaw and pitch for its 0.8 s. The cleared stroke is fixed on the glass; the hand follows the camera.
- **Poses and faces:** no mirror-specific pose or expression. The attendants are not told to walk or turn.
- **Sound:** the wipe plays no sound of its own (no scrub or squeak call). Room ambience carries on.

## What the player can choose

Nothing once started. You can look around after the glide, open settings, or wipe again after it ends.

## How it ends or is left (including Esc / interrupting)

- It ends by itself: `wiping` and `use.locked` are cleared. You stay at the wiping spot.
- There is no cancel.
- **Esc / pad Start:** opens the settings screen. The room is not paused, so the glide, stroke, lines and timers carry on behind it. Held keys and look are cut off while it is up. "Leave the game" quits.
- **Pad B:** its Esc is marked as from the pad and does not open settings; it does not stop the wipe.
- **Backspace** (leave the bath): ignored while locked.
- **Q** (stand up early): does nothing, since no wash is on.

## Variations

- **Second attendant:** Wynn by default (three lines), Maren with `--second=maren` (one line). If she is not in the room, her line is simply skipped.
- **Line order:** random, with no repeat until the speaker's pool is used up and never the same one twice running (`draw()`). This memory is per run of the bath.
- **First time vs later:** no difference apart from that. Wiping again quickly adds to what is still clear.
- **Steam:** more steam refogs faster.
- **Time of day, weather, hearts:** no branch found.
- **Saving:** no code was found that saves the fog state between visits.

## Implementation

- [bath_mirror.gd](../../../godot/CircleRoom/scripts/bath_mirror.gd): `setup` (reflection view, fog layers, hides the exported frozen fog), `start_wipe` (the routine), `_stamp` and `_paint` (fog picture), `_process` (refog, redraw), `_aim_reflection`, `_refl_shader`, and the check helpers `cleared_amount`, `reflection_spread`, `world_at`.
- [bath_use.gd](../../../godot/CircleRoom/scripts/bath_use.gd): the `wipe the mirror` item in `setup`, `_process` (prompt), `_unhandled_input` (E).
- [bath_body.gd](../../../godot/CircleRoom/scripts/bath_body.gd): `_want` (standing body while `wiping`), `_pose_stand`, `reach`.
- [bath_wash.gd](../../../godot/CircleRoom/scripts/bath_wash.gd): `say` and `draw`. [bath_take.gd](../../../godot/CircleRoom/scripts/bath_take.gd) (`BathTake`, used with Wynn when the recording exists) extends `BathWash` and does not override `say`.
- [room_folk.gd](../../../godot/CircleRoom/scripts/room_folk.gd): `talk`, inherited by [bath_folk.gd](../../../godot/CircleRoom/scripts/bath_folk.gd).
- [bath.gd](../../../godot/CircleRoom/scripts/bath.gd): creates the mirror in `_ready`; blocks Backspace in `_unhandled_input`.
- [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd): `show_menu`, `_unhandled_input`. The `together*.gd` companion chain belongs to the circle room and is not part of this routine.

## Line pools

[data/bath_lines.json](../../../godot/CircleRoom/data/bath_lines.json), key `<speaker>.mirror`:

| Speaker | Entries | Example |
|---|---|---|
| `elenwe` | 3 | "There you are. Pink, damp, and much improved." |
| `wynn` | 3 | "I never show up in these. I find it restful, honestly." |
| `maren` | 1 | (one line about the mirror only ever being fogged) |

Stage cues in square brackets are stripped before display. `start_wipe` also holds a fallback note ("A clear stripe, and the warm room in it...") used only if there is no wash object; the bath always creates one, so it should not appear.

## Checks that cover it

- [bath_body_check.gd](../../../godot/CircleRoom/scripts/bath_body_check.gd) (`--bath-test`): camera held and body shown; right hand low at the edge of the view; reflection not one flat colour (windowed only); fog cleared; control and body released.
- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd) (`--featuretest --feature=mirror`): wipe starts; more than 0.1 of the glass cleared; windowed only: reflection not flat, wiped area mid-screen, right forearm and hand kept to the edge; then ends and releases you. Saves `resting.png` and `wiped.png`.
- [bath_check.gd](../../../godot/CircleRoom/scripts/bath_check.gd): `_do_mirror` runs a wipe and looks at it (`look_all("wiping")`); the cost run with `--parts` measures a view with the mirror's processing off.
- Not merged: `bath_steps_check.gd` (`--bathsteps-test`, on `claude/p-function` and `claude/p-polish`) asserts the prompt is offered, E takes you to the glass, fog clears along the stroke and not far from it, creeps back, and you can walk again.
- No check was found for which lines are said, Esc during the wipe, or the starting yaw.

## Differences from the web version

Compared: `web/bathhouse/lb-furnish.js` (mirror stack) and `web/bathhouse/lb-scene.js` (wiring, lines). `lb-sound.js`, `lb-body.js`, `lb-water.js`, `room.js` behaviour and the web `maren-lines.js` / `wynn-lines.js` delivery were not compared.

| | Web (as read) | Godot |
|---|---|---|
| E on the mirror | Clears one round patch where you aim, with a scrub sound; you keep control | Takes the camera for about 4.6 s and draws a figure eight; no sound |
| Body and hand | None in this action | Standing body, hand gesture |
| Lines | No call to say the `mirror` lines was found | Both attendants speak |
| Figure eight | Code exists (`wipe.on`) but nothing found that turns it on | Used |
| Most a spot clears | 0.70 | 1.0 |
| Resting drips | Four streaks plus 14 dots, kept as a floor through refog | Four streaks, no dots, and they refog away |
| Reflection | 128 x 96, tied to `reveal`, for which no caller was found | 320 x 246, always present under the fog |
| Fog changes | Mood and the basin splash set the fog level | `set_fog` exists but nothing calls it |
| Wynn's heart (README step 7) | `HEART` points defined, no use found | Not present (only a spoken line mentions a heart) |

The web README still lists the mirror as a wash step; both versions now treat it as a free action.

## Unfinished, suspect or unverified

- **Possible full spin on the way in:** mouse look never wraps `yaw`, but `start_wipe` tweens to a value wrapped into -PI to PI. If you have turned right round earlier, the 0.8 s glide would spin you one or more full turns.
- **Old drip trails disappear:** the comment says they never fully clear, but `_process` fades every cleared value to zero, so the starting streaks are gone within about half a minute and never return.
- **Elenwë's line is cut short** after about 1.8 s by the second line. Her pool is drawn at random, so the "invitation", "result" and "tall blur" lines can come in any order.
- **"You see yourself" does not happen:** comments say so, but your body is excluded from the reflection.
- **Wynn's place:** her idle spot (x 1.15, z 3.95) is 0.45 m to the left of the wiping spot, and `start_wipe` does not move her. The `mirror` spots in `bath_anim.json` are not used by the routine. Whether she crowds or blocks the view, or is elsewhere at the time, was not determined.
- **Cost (not measured):** while any glass is clear, `_process` loops over all 49,152 fog cells every frame and repaints them about 8 times a second in script.
- Look, timing and sound feel were not judged in a running game.
