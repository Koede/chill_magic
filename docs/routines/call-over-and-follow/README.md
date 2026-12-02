# Ask her over, send her back, keep close, strolling

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

## How it starts (place, key, menu choice)

Place: the Circle (tower) room, with Elenwë and Juniper, and the hallway beyond its blue door.

| Route | Input | Result |
|---|---|---|
| Ask her over | Look at her (within 1.6 m across the floor), press **F** (pad **X**). Prompt: "talk to <name> / F ask her over" | She walks to you and hugs you |
| Send her back | **F** again while she is coming or lingering with you. Prompt says "send her back" | She walks home and sits |
| Send back in the hallway | Look at one who is walking with you (within 2 m), press **F** | She walks home from the hallway |
| Stay close | **E** on her, menu item 8 "Stay close to me" | She keeps near you until told otherwise |
| Stop staying close | Same menu item, now reading "You can go back" | She walks home |
| Idle stroll | No input; a timer while she is at home | She takes a turn about the room |
| Run-up hug (related) | **G** (pad **Y**) | Both run to you for a hug |

## Preconditions

- F and G are ignored while a moment is playing or you are in bed.
- You cannot target either of them from the ladder gallery.
- G does nothing in the hallway. On the ladder, one of them only says a line.
- Strolls start only from the "home" (seated) state. In self-check runs the timer is set to effectively never.

## Steps (numbered, in order)

### A. Asking her over

1. You press F. If she is at home, she first takes 0.8 s to stand (the pose blend from seated to standing is about 0.8 s). Elenwë's book is hidden once she leaves her seat.
2. A route is found round furniture, cushions and the ladder, aimed 0.75 m from where you stood **when you pressed**, on her side of you. The goal is not updated if you move.
3. She walks at 0.85 m/s with the simple stride: thighs swing, the forward knee bends, arms swing opposite. One stride cycle is 1.1 m. I found no footstep sound in the walking code.
4. If you or the other one is in her way she stops, and after 0.6 s looks for another route. Where the two cross, Juniper gives way to Elenwë. You cannot walk through her either (0.4 m).
5. On arrival she is "with you" (a 20 s timer) and the **run-up hug** starts. Your view is taken over:
   1. She goes wide-eyed and hurries to a spot about 0.72 m in front of you (2.2 times walking speed, 9 s limit). The camera turns to her eyes.
   2. Hold pose, hands out just in front of and below your eyes, eyes shut, blush, head tilt, rosy screen glow, "heart" sound.
   3. She says one "alone" hug line (about 1.2 s plus 0.045 s per character, voiced; E hurries it).
   4. +1 love, a floating heart, and a level-up line if she gains a heart.
   5. After 0.6 s she steps back to about 0.92 m and stands facing you (0.65 s).
6. She lingers 20 s, turning to face you but not following, then walks home.
7. At home she goes "settling": she eases down into her seat, then is "home".

### B. Sending her back

1. F while she is coming or lingering. She routes to her seat, keeping clear of you, and settles as above. No line is spoken.

### C. Stay close

1. E opens her menu (the first time this session she says a "hello" line). If she was already up, she stands and faces you.
2. Choose "Stay close to me". She says her single "followYes" line.
3. She gets up and walks to a clear spot 0.9 m from you (14 s limit, after which she is placed there). The menu then reappears.
4. Close the menu with "That's all for now" or Esc. She stays standing.
5. From then on, whenever no moment is playing, you are not in bed, her last walk is finished and you are more than 1.55 m away, she walks to a clear spot 0.95 m from you. She stands as she arrived.
6. "You can go back": she says "followNo", walks home, and the menu closes.

### D. Idle stroll

1. First stroll 45 to 105 s after the room opens; later timers are 90 to 180 s, counted only while she sits at home.
2. Target: a random point on a 0.9 m circle round the room's centre. With the kitchen bubble present (default), Juniper goes up to the kitchen 80% of the time and Elenwë 35%.
3. She walks there. If she arrives within 2.2 m of you, the run-up hug (step A5) starts, then she lingers 20 s. Otherwise she stands facing you for 6 s ("looking") and goes home.

### E. Walking the hallway (only for one asked over)

1. If you pass through the blue door while she is "coming" or "with you", she follows you in.
2. She keeps to a lane, about 1.05 m behind you along the hall, at 1.25 m/s (1.45 times that if more than 4 m behind). The 20 s linger timer does not run.
3. Every 11 s or so, while you are more than 1.2 m in and nobody is talking, one of them remarks on that stretch (they take turns). E on her also gives a remark; it does not open the menu, although the prompt says "talk to".
4. If you return to the tower she walks back through the door, comes to you again, and so hugs you again on arrival.

## What the player can choose

- Ask over, or send back (F).
- "Stay close to me" / "You can go back" (menu).
- E hurries a spoken line; E on a lingering or strolling companion opens the full menu.
- In bed there is no follow choice; getting into bed clears both follow flags.

## How it ends or is left (including Esc / interrupting)

- While she is only walking or standing, no moment is running: Esc opens the settings screen. The room is not paused, so she keeps walking and could still arrive and start a hug. F is the way to cancel a call.
- During the hug or the menu, a tap of Esc does not open settings. Holding Esc for 0.8 s leaves the moment: waits are skipped and walks are cut short, with the girls posed at their goal spots. In the menu, a tap of Esc closes it ("That's all for now").
- After a talk, any companion not told to stay close is released and walks home at once.
- After a hug: one who arrived by herself, or was already coming, with you or looking, lingers 20 s. Others go home. One who is staying close is left standing.
- Another moment can take her at any time (talk, activities, bed). Getting into bed puts both in bed; getting up puts both straight home.
- The follow flags are not written to the save file.

## Variations

- **Who:** Juniper is far more likely to stroll to the kitchen; she yields to Elenwë in the aisle. Juniper tilts her head the other way in the hug. Lines are per companion.
- **First time vs later:** only the "hello" before the menu is once per session. The stroll timer is shorter the first time.
- **Time of day:** nothing in F, follow or stroll depends on it.
- **Hearts:** nothing gates these routes. Pet names in lines follow the heart level, and some lines are heart-gated through `pick`. Every completed run-up hug adds 1 love, so repeating F earns love.
- **Jealous line:** after three or more talks in a row with one of them, the other says a "jealous" line, once per session (not in test runs).
- **Called while you are on the ladder at arrival:** she says a "ladder" line instead of hugging.
- **Arriving while another moment plays, or in the hallway:** no hug.

## Implementation

- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `_unhandled_input` (F, G, E), `_process` (prompt text), `_look` (targeting), `_round_them`, `clear_at`.
- [circle_walk.gd](../../../godot/CircleRoom/scripts/circle_walk.gd): `call_over`, `go_home`, `_set_off`, `_route`, `_stopped`, `_live` (states home, coming, going, strolling, with_you, looking, settling, hall), `_arrive`, `_greet`, `scene_take`, `scene_walk`, `scene_release`, `scene_stay`, `_legs`, `_arms`.
- [simple_walk.gd](../../../godot/CircleRoom/scripts/simple_walk.gd): `apply` (stride; fades out when seated or kneeling).
- [together.gd](../../../godot/CircleRoom/scripts/together.gd): `talk_to` (the "follow" choice), `come`, `spot_near`, `_process` (the keep-near loop), `get_into_bed`, `leave_moment`, `_watch_leave`, `_input`, `fond`.
- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd): `hug_greet`, `hug_spots`, `run_hug`, `end_hug`.
- [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd): `pick`, `pet`, `fill` (these override the base).
- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd): `line` (adds voice), `talk_to` (wraps the base; jealous line). Chain: together, then together_more, together_words, together_chatter.
- [castle_run.gd](../../../godot/CircleRoom/scripts/castle_run.gd): `_company`, `step`, `send_back`, `look`, `words`, `use`, `_remark`, `lines_of`, `_put_away`.
- [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd): Esc / Start and the key list. [pad.gd](../../../godot/CircleRoom/scripts/pad.gd): X = F, Y = G.

## Line pools

| Pool | Entries |
|---|---|
| `data/together.json` `say.<who>.followYes` / `followNo` | 1 each per companion (e.g. "I get to follow you around? Best job.") |
| `data/together.json` `say.<who>.hello` | 4 each |
| `data/hug_lines.json` `alone.<who>` (arrival hug) | 8 each |
| `data/hug_lines.json` `missed` (G, both) | 10 exchanges |
| `data/hug_lines.json` `ladder.<who>` | 2 each (e.g. "Come down to us, {pet}. I cannot hug a person up a ladder.") |
| `data/castle.json` `run.remarks` (Elenwë in the hallway) | 5 |
| `data/together.json` `extra.juniper.hallway` | 3 (rail, arches, windows) |

Strolling and sending back have no lines of their own.

## Checks that cover it

- [check.gd](../../../godot/CircleRoom/scripts/check.gd) (`--test`): for each, `call_over`; asserts she "runs up to hug you", hugs from more than 0.45 m, ends "with_you" 0.6 to 1.5 m away, and after a second call goes home and settles within 0.05 m of her place.
- [hallway_check.gd](../../../godot/CircleRoom/scripts/hallway_check.gd) (`--hallwaytest`): comes when asked; walks the hallway; keeps to the floor and out of your face; remarks in her own lines; comes back; goes home; F in the hallway shows "send her back" and works.
- [bubble_check.gd](../../../godot/CircleRoom/scripts/bubble_check.gd) (`--bubbletest`): forced strolls to the kitchen and back; has a way, arrives, fits under the arch, goes home.
- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd) (`--featuretest`, "walk"): walks over (moves more than 0.5 m), gets home and settles.
- [clip_check.gd](../../../godot/CircleRoom/scripts/clip_check.gd) (`--cliptest`, `do_walk`): measures clipping through calls, sending home, strolls and you walking into her.
- [spin_check.gd](../../../godot/CircleRoom/scripts/spin_check.gd) (`--spintest`): no fast bone turns, winding or whirling figures through stroll, call, send home, G, and a "follow" segment (inside the tower only).
- [extra_check.gd](../../../godot/CircleRoom/scripts/extra_check.gd) (`--fuzztest`): mashes keys including F and G; asserts you stay inside the walls with a sound camera.
- None found that asserts "Stay close" keeps her within a distance, that it can be cancelled, that it works in the hallway, or that the random stroll timer fires.
- No check was run for this document.

## Differences from the web version

Compared by searching and reading parts of `web/bedroom/playable.html` (`goTo`, `come`, `goHome`, `steer`, `talkTo`, the keep-near loop, the key handler).

- I found no F or G handling in the web key handler; asking over by key appears to be Godot only. `web/game/pad.js` was not read in detail.
- I found no random room stroll in the web page by searching "stroll" and "wander" (not an exhaustive reading).
- Web menu label names the errand: "You can go back to your book" / "kettle". Godot says "You can go back".
- Follow distances match (more than 1.55 m, come to about 0.95 m). The web puts each on her own side of you; the Godot follow loop does not offset them by side.
- Web walks at 1.25 m/s (running 3.4); Godot walks at 0.85 (about 1.9 for the hug run). Hallway pace in Godot is 1.25.
- Web: after a talk she lingers a few seconds (4 s) before going home; Godot releases her at once.
- Web `goHome` clears the follow flag; Godot `go_home` does not.
- Hallway following and stride code were not compared with a web counterpart.

## Unfinished, suspect or unverified

1. **F cannot send back one who is staying close.** She waits in a "scene" state, which `call_over` does not count as with you. The prompt says "ask her over", F starts another call and hug, and the follow flag stays set. If F does send her home mid-walk, the keep-near loop brings her back. Only the menu ends it.
2. **Stay close and the hallway do not join up (needs a test in game).** `_company` takes in only "coming" or "with_you", so a follower is never handed to hallway walking. The keep-near loop would use the tower's grid, which excludes the hallway, then append a straight line to the goal, possibly through the wall. Far down the hall with the door shut, `_put_away` would also hide her.
3. **A stroll can seize the view.** Ending within 2.2 m starts the full hug unasked. `hug_greet` checks busy, bed and hallway, not whether you are seated or reading; what the camera does then is unverified.
4. `_route` blocks the other companion only over the first 64 by 64 cells, although the grid is 66 by 84 with the kitchen bubble.
5. The goal of a call is fixed at the moment of pressing F; the hug run makes up the difference.
6. The "followYes" and "followNo" pools have one line each, so they repeat every time.
