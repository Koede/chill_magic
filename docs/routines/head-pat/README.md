# Pat her head

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

A short, affectionate moment with Elenwë or Juniper in the circle room: she walks up, dips her head, shuts her eyes and blushes while three soft rustles play, says one line, and warms a little to you.

## How it starts (place, key, menu choice)

- Place: the circle (bedroom) room, with either companion.
- Look at her from within 1.6 m (measured across the floor). The hint reads "E   talk to <name>". Press **E** (controller: A).
- In her menu choose **"Pat her head"**, the 5th row: press **5**, click it, or move with W/S or Up/Down and press E or Enter.
- A second way in is the "head pats" bottle dare (see Variations).

## Preconditions

- No other moment is playing, and you are not in bed (`talk_to` returns at once in either case).
- No hearts level, item, flag or time of day is required.
- Opening the menu starts the "busy" state: walking and mouse look are taken over, and F (call her over) is ignored.

## Steps

Timings are at normal speed. Pressing E or Enter during the moment cuts short the current wait only.

1. **Menu opens.** If she is already away from her own spot, she stands where she is and turns to you. The camera eases to her eyes. The first time you open her menu in a session she says a `hello` line before the menu appears.
2. **You choose "Pat her head".**
3. **She comes to you.** `come(who, 0.6)`: she gets up if needed, walks round the furniture to a clear spot about 0.6 m from you, and stands facing you. The walk is capped at 14 s, after which she is placed there. The camera follows her eyes; then a 0.45 s beat.
4. **Camera** looks at a point 5 cm above her eyes (ease rate 3). It only turns your view; your position does not change. Wait 0.4 s.
5. **Her reaction pose.** Head nod eased to -0.22 radians (by comparison with the kiss values this is a chin-down bow; not checked on screen). Eyes close (`shut` 1.0), blush 0.6.
6. **Three pats**, about 0.85 s each (about 2.6 s in all). For each: the `cloth` sound (a recorded blanket rustle) plays and her whole figure is eased down toward 1.2 cm lower for 0.45 s, then back for 0.4 s. No hand, yours or an on-screen one, is shown.
7. **She says one `pat` line**, eyes still shut. The subtitle reads "<Name>:  ...", her mouth moves and her small synthesised voice sounds. It stays up for 1.2 s plus 0.045 s per character.
8. **Hearts.** `fond(who, 2)`: normally 1 point toward her next heart (see Variations), blush raised to full, a pink ♥ floats up from above her head for 1.6 s (not drawn if that point is behind the camera), and the hearts display at top left updates and is saved. If this fills a new heart she also says that level's pet-name line, still with eyes shut.
9. **Release.** Nod returns to level and her eyes open. The blush fades by itself.
10. **Back to her menu.** She does not step back (unlike after a hug or a kiss); she stays standing about 0.6 m away with the camera on her eyes.

## What the player can choose

- Nothing during the pat itself. There is no reply and no branch.
- Afterwards the same menu returns: pat again, anything else, or "That's all for now". There is no cooldown on repeating it.

## How it ends or is left (including Esc / interrupting)

- **Normal end:** the menu returns. On "That's all for now" (or Esc on the menu) she walks back to her own spot, unless you had asked her to stay close, and control returns to you.
- **E or Enter during the pat:** skips the wait in progress (a pat half-beat or the spoken line).
- **Esc tapped during the pat:** swallowed. Neither the pat nor the settings screen reacts. After 0.15 s of holding, the hint "Keep holding Esc to leave..." appears.
- **Esc held 0.8 s:** the moment rushes to its end and the screen dims. Waits last one frame and spoken lines are skipped. If she is still walking, she is placed at the destination. The code still runs the rest of `pat`: any rustles not yet played fire within a few frames of each other, and `fond` still awards the hearts. The menu then answers itself with "bye" and the talk closes.
- **Controller:** `pad.gd` maps B to Esc, so holding B should do the same (not verified). The Start button opens the settings screen from `settings_menu.gd`; no pause of the scene was found in `show_menu`, so the pat would likely carry on behind it (not verified).
- On close, `_end` clears her hands, tilt, nod, tip and face targets and the camera, and nudges you out of any furniture.

## Variations

- **Who:** Elenwë and Juniper run identical staging. Only the lines, pet names and heart lines differ.
- **First time vs later:** no special first-time pat. Only the session's first `hello` (step 1) differs. Lines are drawn without repeats until the pool is used up.
- **Time of day / weather:** no effect.
- **Hearts level:** staging does not change and none of the `pat` lines is gated by hearts. Points: `gain` gives half the worth rounded up (1 point here), with a cap of 8 points per companion per calendar day across all moments. Past the cap the heart still floats and she still blushes. Heart thresholds are 6, 20, 44, 80 and 130 points. A new heart adds the `upline` line.
- **Random:** only which line is picked.
- **Jealous remark:** not specific to patting. After opening the same companion's menu three or more times in a row, the other may murmur a "jealous" line when the talk closes, once per session.
- **No later remark:** `pat` does not call `noted` or `_did`, so nobody brings it up afterwards (the hug, kiss and so on overrides were not all checked for this).
- **Bottle dare "head pats. Both of us."** (`your_dare`, case 9): reached from "Do something together..." then "Spin the bottle", when the bottle points at you, you take the dare and this one is drawn at random. Elenwë reads it out. Then Juniper first, Elenwë second: she scoots close, the camera looks just above her eyes, nod -0.12, eyes shut, blush 0.6, a 1.5 s wait, a `pat` line, `fond` +2, release, scoot back. There is **no rustle sound and no dip** in this version.

## Implementation

- [together.gd](../../../godot/CircleRoom/scripts/together.gd): `talk_to` (menu), `pat`, `come`, `spot_near`, `said`, `wait`, `line`, `sound`, `_float_heart`, `choose`, `_begin`, `_end`, `_input`, `leave_moment`, `_watch_leave`.
- Inheritance chain: `together.gd` <- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd) <- [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd) <- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd). `room.gd` loads the last one. None of the later classes overrides `pat`.
- Overrides that do apply: `fond`, `gain`, `pick`, `pet`, `fill` (together_words.gd); `line` (adds the voice), `talk_to` (jealous remark), `hush` (together_chatter.gd).
- `your_dare` in together_more.gd: the dare version.
- [circle_walk.gd](../../../godot/CircleRoom/scripts/circle_walk.gd): `scene_take`, `scene_walk`, `scene_pose`, `scene_release`, `_scene_live` (applies `nod` and `tip`), `_expression` (eyes, blush, mouth).
- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `look`, `words`, `use` (starting), `_directed` (the camera).
- [voice.gd](../../../godot/CircleRoom/scripts/voice.gd): `speak`.
- Audio: `res://audio/cloth_blanket_1.ogg`.

## Line pools

Data file: [together.json](../../../godot/CircleRoom/data/together.json).

| Key | Entries | Example |
| --- | --- | --- |
| `say.elenwe.pat` | 6 | "Oh. That's... yes. A little to the left." |
| `say.juniper.pat` | 6 | "You found the spot. That's the spot." |
| `upline.<who>` | one per new heart (5 for each) | spoken only when the pat fills a heart |
| `say.<who>.hello` | not counted | first menu opening of the session |

In each `pat` pool, four lines come from the web bedroom page and two from `reactions.headPat` in the shared companion files. The merge is done by `scripts/godot/extract_together_lines.mjs`. The copy under `extra.<who>.reactions.headPat` holds the same two lines.

## Checks that cover it

None were run for this document.

- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd): feature `pat` plays the moment for each companion and asserts it "plays through". Feature `waltz` also runs `pat` and asserts at least 3 cloth sounds ("head pat rustles").
- [clip_check.gd](../../../godot/CircleRoom/scripts/clip_check.gd): section `pat`, starting 1.3 m and 0.7 m away; asserts the two companions do not pass through each other beyond 3.5 cm and nothing comes through the camera.
- [spin_check.gd](../../../godot/CircleRoom/scripts/spin_check.gd): runs `pat_<who>` and each of the built-in "your dare" entries (which includes case 9); asserts no bone turns too fast or winds away from drawn poses and no figure whirls.
- [bed_check.gd](../../../godot/CircleRoom/scripts/bed_check.gd): picks "pat" from the menu for Elenwë only (Juniper is skipped) and asserts the moment finishes and her love rises.
- [dialogue_check.gd](../../../godot/CircleRoom/scripts/dialogue_check.gd): asserts the menu contains "Pat her head".
- No check was found that asserts the nod, closed eyes, dip, which line is spoken, or behaviour when Esc is held during a pat.

## Differences from the web version

Compared: `web/bedroom/playable.html` (`patScene`, `talkTo`, the head-pat dare, the pack merge, the `cloth` sound entry, the start of `fond`, `come`) and the `headPat` entries in `web/shared/companions/elenwe.json` and `juniper.json`. `web/bedroom/classic.html` has a matching `patScene` line but was not compared further.

- Same: menu position and label, distance 0.6 m, camera aim, nod -0.22, blush 0.6, three rustles at 0.45 s + 0.4 s, dip 0.012, one line, then fondness 2.
- Web sets `ruffle` on each pat (her loose swaying parts move more). Godot has no equivalent.
- Web sets `glad` during the pat. Godot sets no matching value.
- Web keeps her lingering near you for 9 s after the pat (`mind.linger`). In Godot she holds position while the menu is open and heads home when it closes.
- Web dare version plays three rustles 0.5 s apart; the Godot dare is silent for 1.5 s.
- Web's `cloth` sound asks for two recorded variants; Godot always uses variant 1.
- Not compared: the web hearts arithmetic, Esc/leaving behaviour, voice, and the heart effect.

The `bedfellow` "pat" in the web pages is a different thing (a companion patting the quilt), as is the bathhouse back pat.

## Unfinished, suspect or unverified

- Nothing visibly touches her head: the pat is carried by the sound, a 1.2 cm dip of her whole figure (feet included, from the code) and her face. With the 0.45 s half-beat and the easing, the dip may be hard to see. Needs a look in the game.
- The dare version lacks the rustles and dip, unlike both the main Godot pat and (for rustles) the web dare.
- Holding Esc mid-pat still awards hearts and can stack the remaining rustles almost on top of each other.
- Several lines assume things the staging does not vary, for example "You had to reach" (Elenwë) while the camera and player do nothing to show a reach.
- The sign and look of the nod, the controller behaviour and the settings-screen overlap were not verified on screen.
