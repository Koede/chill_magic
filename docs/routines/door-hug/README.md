# The hug at the door (run-up hug, G key)

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

Elenwë and Juniper (adults, affectionate, never sexual) run to you, hold their arms out round you and say a few fond words. There are two versions: the long **greeting at the door** (`greet`) and the short **run-up hug** (`hug_greet`). Both use the same run and release steps. The "Hold her" choice in their talk menu is a different routine (`hug`) and is not covered here.

## How it starts (place, key, menu choice)

All of this is in the circle room (tower). No menu choice starts it.

| Trigger | Who comes | What plays |
|---|---|---|
| **G** (controller **Y**, sent as G) | both | `hug_greet`, cause "key" |
| **F** on a companion (controller **X**), once she has walked to you | that one | `hug_greet`, cause "arrive" |
| A companion ends a stroll within 2.2 m of you (nobody asked) | that one | `hug_greet`, cause "arrive" |
| The circle room is first built in a game session | both | `greet` |

- F works when she is your look target (within 1.6 m across the floor). The hint reads "ask her over"; pressing F again while she is coming or beside you sends her back. She takes about 0.8 s to stand, then walks at 0.85 m/s to a point 0.75 m from where you were when you asked.
- Strolls: the first comes after about 45 to 105 s at home, later ones every 90 to 180 s. When the kitchen bubble is on, a stroll often goes up there (Juniper 80%, Elenwë 35%).
- "Entering the room" means only the first build per game process (the `greeted` flag on `Engine`). Coming back from the bath or a wing does not greet again. If the game resumes in the bath, the greeting happens the first time you reach the tower.
- In wing rooms G is a room mood key where the room defines one, not a hug.
- The settings screen's key list calls it "Call them for a run-up hug".

## Preconditions

- G and arrivals (`hug_greet`): nothing else playing (`busy`), not in bed, not in the hallway beyond the blue door. G is also ignored by the walker while a moment or bed has you, and the room hears no keys while the settings screen is open.
- On the ladder or gallery (`me.up`), `hug_greet` plays only a one-line "come down" call.
- Greeting (`greet`): not busy, not in bed, not in the hallway. It does **not** check `me.up`. Self-checks (`Slot.testing`) never start it on their own.
- If `greet` is refused (for example you were restored into the hallway), the session flag is already set, so it is not retried.
- F itself is refused while a moment is playing.
- Neither routine checks whether you are sitting, reading a page, or in the hidden nook.

## Steps (numbered, in order: who does and says what, with camera, poses/faces, sounds, effects, rough timings)

### The shared run-up (`run_hug`)

1. Each hugger is taken over by the scene and her eyes go wide.
2. A standing spot is chosen (`hug_spots`): 0.72 m from you (then 0.82, then 0.62), straight ahead if clear, otherwise turned further round you, up to directly behind. With two, the spots are 0.5 rad either side of that direction, and each takes the side she is nearer. A spot must be clear floor, clear of cushions and the ladder, and clear halfway to you. If nothing fits, each gets her own nearby spot (`spot_near`).
3. They run at 2.2 times walking pace (about 1.9 m/s), getting up first if seated.
4. The camera turns toward their eyes (the midpoint when two). You cannot walk or look around.
5. The game waits until both arrive, at most 9 s. After that they are eased onto their spots in 0.4 s whether they arrived or not.
6. The hold: standing "hold" pose facing you; arms out 0.44 m ahead of your eyes and 0.30 m (Elenwë) or 0.34 m (Juniper) below, never past the camera. With two, each keeps to her own side. Eyes shut, blush 0.7, head tilt (Elenwë one way, -0.16; Juniper the other, +0.2).
7. A soft rose tint fades in (glow 0.5) and a synthesised double heartbeat plays.

### The release (`end_hug`)

8. Tint fades, eyes open, arms drop, and each steps back to 0.92 m from you (0.6 s, 0.65 s wait).

### G or arrival (`hug_greet`)

1. Run-up and hold.
2. Both: one two-line "we missed you" exchange. One: one of her "alone" lines.
3. Each hugger gains affection (`fond` 1, which is 1 point, within a cap of 8 per companion per day). A floating heart rises; if a heart level fills, she says that level's line.
4. After 0.6 s, release.
5. Afterwards, per companion: if she is set to "Stay close to me", she is left standing there. If the cause was an arrival, or she was coming, beside you or looking at you beforehand, she lingers 20 s and then walks home. Otherwise she goes back straight away.

Each spoken line stays up about 1.2 s plus 0.045 s per character, with mouth movement and her small voice. Expect roughly 10 to 15 s for a G hug, depending on distance.

### The greeting at the door (`greet`)

1. The visit count and last-visit time are saved at once.
2. After 0.45 s Juniper's "first" or "back" line appears as a subtitle while they run. It is written straight to the label, so it has no voice and no mouth movement.
3. Run-up and hold, both.
4. **Back within 6 hours:** "we missed you" exchange, `fond` 1 each, release, both go home. End.
5. Otherwise Elenwë says her "first" or "back" line in the hug; on a return, a "we missed you" exchange follows.
6. `fond` 2 each, 0.9 s, release.
7. A two-voice exchange: after 36 hours or more away, one from "back"; on other returns, half the time one from "pairs"; otherwise the one for this time of day.
8. **Return with a known gap:** one of them (random) says a gap line (`{n}` = days). The other says one remembered thing (`keepsake`): that you slept here, a day streak or day-count milestone, the last thing you did together, a kept note, or else a time-of-day line.
9. If last visit's "how was your day" answer has a follow-up, it is asked with choices.
10. `recall`: at most one milestone line (after the first visit), then one due thing you once told them ("It went well / It was rough / I haven't yet"), or, if nothing is due, a remark on how you seemed (a low mood can add a short comfort scene).
11. **First visit** (or no recorded gap): Juniper says an "after" line; Elenwë says an "after" line on a return, or a time-of-day line on a first visit.
12. Both walk home.
13. Name question (`ask_name`): if you did not leave early, have never been asked, have no name saved and both are at heart level 1 or lower, one of them asks what to call you, with a text box.

## What the player can choose

- G and arrival hugs have no choices.
- Greeting only: the "how was your day" follow-up answers, the three (or two, on a second ask) recall answers, and the name box (empty line or Esc keeps it to yourself).
- **E** or Enter hurries the line or pause now running. It does not skip the run.

## How it ends or is left (including Esc / interrupting)

- Normal end: `_end` clears the camera, faces and hands, nudges you onto clear floor and returns control.
- **Hold Esc for 0.8 s** (controller B held) to leave. A hint appears after 0.15 s and the screen dims. The run loop stops, lines and waits return at once, menus answer "nothing", and the routine runs through to its normal ending.
- Affection from `fond` calls still counts on the way out.
- Leaving the greeting early still runs `keepsake` and `recall` invisibly: remembered items, milestones, mood and a due follow-up can be marked as used or skipped without you seeing them. The name question is skipped (it can be asked at a later greeting).
- A short tap of Esc does nothing during the hug (the moment swallows it, so the settings screen does not open). With a menu up, Esc answers "nothing"; in the name box it submits an empty line. F11 still works; controller Start still opens settings, and the room is not paused behind it.
- A second arrival during a hug is dropped without a hug; she stays beside you for her 20 s.
- G pressed during a moment is ignored.

## Variations (who, first time vs later, time of day, hearts level, random branches)

- **One or both:** G and the greeting use both. Arrivals use one.
- **Ladder or gallery:** one random companion among those asked says a "ladder" line. No run, no hearts, and her mode is not changed.
- **First visit vs later:** different "first"/"back" pools; gap steps only on returns. Gap bands: under 6 h "soon", under 36 h "day", under 168 h "days", beyond that "long".
- **Time of day** (system clock): late (23:00 to 05:00), morning (to 12:00), afternoon (to 18:00), evening.
- **Hearts:** pet names (`{you}`/`{pet}`) follow her heart level; your saved name replaces them for those two tags in `fill`. Some lines are gated by hearts (`data.gates`, applied by `pick`).
- **Random:** which line (no repeats until a pool is used up), who gives the gap line, "pairs" or time-of-day exchange, who asks your name.
- The talk menu's "after a hug" banter is triggered by "Hold her" only, not by this routine.

## Implementation (files and functions, as relative links like ../../godot/CircleRoom/scripts/x.gd with function names; line numbers optional)

The room builds `together_chatter.gd`, which extends [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd), then [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd), then [together.gd](../../../godot/CircleRoom/scripts/together.gd).

- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd): `setup` (starts the greeting), `hug_spots`, `run_hug`, `hug_hands`, `end_hug`, `exchange`, `hug_greet`, `greet`, `keepsake`, `gap_of`, `day_part`, `keep_day`. None of the hug functions is overridden later.
- [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd): `greet` (calls the base, then `ask_name`), `recall`, `_mood`, `pick`, `fill`, `fond`, `gain`. These versions are the ones that run.
- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd): `line` (adds the voice), `hush`.
- [together.gd](../../../godot/CircleRoom/scripts/together.gd): `_begin`, `_end`, `wait`, `line`, `choose`, `front_hands`, `spot_near`, `sound`, `_input`, `leave_moment`, `_watch_leave`.
- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `_unhandled_input` (G, F), `occupied`, `_directed` (camera).
- [circle_walk.gd](../../../godot/CircleRoom/scripts/circle_walk.gd): `call_over`, `_arrive`, `_greet`, `_set_off`, `scene_take`, `scene_walk`, `scene_pose`, `scene_stay`, `scene_release`.
- [pad.gd](../../../godot/CircleRoom/scripts/pad.gd): `BUTTONS` (Y = G). [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd): `KEYS`, `_input`, `_unhandled_input`. [keep.gd](../../../godot/CircleRoom/scripts/keep.gd): `restore` (can put you back up on the gallery before the greeting runs).
- [make_hug_lines.py](../../../scripts/godot/make_hug_lines.py) writes [hug_lines.json](../../../godot/CircleRoom/data/hug_lines.json).

## Line pools (data file and key; how many entries; at most a short example or two)

`data/hug_lines.json` (do not hand-edit; use the script):

| Key | Entries | Source |
|---|---|---|
| `missed` | 10 two-line exchanges | written in the script |
| `alone.elenwe`, `alone.juniper` | 8 each | script. Example: "Hug delivery! I missed you!" |
| `ladder.elenwe`, `ladder.juniper` | 2 each | script |
| `daypart.morning/afternoon/evening/late` | 1 exchange each | web `duo.json` greetings |
| `pairs` | 4 exchanges | web `duo.json` |
| `back` | 2 exchanges | web `duo.json` returnAfterAwhile |

`data/together.json` (greeting only): `say.<who>.first` 5, `back` 5, `after` 3; `when.<who>.<daypart>` 11 to 13; `gaps.<who>.soon/day/days/long` 8 or 9 (the "soon" gap lines are not reached from `greet`, which returns early); `keep`, `recall`, `after`, `memory` (topics, milestones, mood greetings, name rules), `upline`.

## Checks that cover it (search the *_check.gd files and scripts/godot; name the check and what it asserts; say plainly if none was found)

None was run for this document.

- [more_check.gd](../../../godot/CircleRoom/scripts/more_check.gd) (`--moretest`): the first greeting finishes, counts a visit and gives hearts; a return greeting asks after your day; G hug from three places (including by a wall): both arrive, stand on clear floor, heads more than 0.45 m from you, and a "we missed you" line is heard. `--greetonly` stops before the G hugs.
- [check.gd](../../../godot/CircleRoom/scripts/check.gd) (`--test`): F call-over for each: she runs up to hug, heads stay over 0.45 m, ends "with you" 0.6 to 1.5 m away, goes home on a second F.
- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd) (`greet`): greeting on two visit counts: nearest head over 0.5 m, hands stay ahead of the camera; a quick return takes under 60% of the time of a three-day one.
- [clip_check.gd](../../../godot/CircleRoom/scripts/clip_check.gd) (`greet` section): measures clipping during the greeting and G hugs from six places.
- [spin_check.gd](../../../godot/CircleRoom/scripts/spin_check.gd) (`--spintest`): measures figures during call-over, G hug and both greetings (pose spinning).
- [extras_check.gd](../../../godot/CircleRoom/scripts/extras_check.gd): the key help names G for the hug. [extra_check.gd](../../../godot/CircleRoom/scripts/extra_check.gd): G is among the keys in random mashing.
- No check found for: the ladder line, the stroll-arrival hug, leaving a greeting with Esc, G while seated, reading or in the nook, or a game restored on the gallery.

## Differences from the web version (name the web files compared; say "not compared" for anything you did not check)

Compared: `greet`, `spotNearYou`, its start condition and the key handler in `web/bedroom/playable.html`; the greetings source `web/shared/companions/duo.json` via the generator script.

- The web has only the greeting, started once per page load on the first free walking frame. No G hug, ask-over key or arrival hug was found in `playable.html`.
- Web hands go to your shoulders; Godot holds them out in front of the camera.
- Web aims about 0.4 m ahead and 0.2 m to each side and steps back to about 0.72 m ahead; Godot hugs from 0.72 m and steps back to 0.92 m.
- Web voices Juniper's door line through the normal line function; Godot only writes the subtitle.
- Web starts Elenwë 0.1 s after Juniper and adds a small lift to Juniper in the hold; Godot starts both together with no lift.
- Web has no "soon" short cut, "we missed you" exchange or back/pairs/daypart exchange inside `greet`.
- Web leaves them lingering (5 s and 3 s) and delays their hello remarks; Godot's `greet` sends them straight home and sets no hello delay.
- Not compared: `web/bedroom/classic.html`, web `recall`/`keepsake` in detail, touch controls, line-by-line text of `together.json`.

## Unfinished, suspect or unverified

All from reading code; none reproduced in the game.

1. **Camera drop upstairs.** During any moment, `walker._directed` places your eyes from `floor_at(pos)` and ignores `up`. The ladder line sets no camera, so the view would snap down to floor height for the line and snap back after.
2. **Greeting while up on the gallery.** `keep.restore` can restore `up`, and `greet` has no `me.up` guard, so a full floor-level run-up would play with the camera pulled down.
3. **Esc on the greeting uses up memories** (see above).
4. **Silent door line** (step 2 of the greeting).
5. **First visit says the time of day twice:** the daypart exchange, then Elenwë's `when` line.
6. **G or an unasked arrival while seated, reading or in the hidden nook** is not blocked. Camera height, an open page, or the route into the nook may look wrong.
7. **Stroll arrivals take control from you** (walking and looking locked) without any key press.
8. **Spot safety:** the 9 s timeout eases them onto the spot from wherever they are; the fallback spots are not checked against each other; the step-back spot is only collision-corrected, not checked against cushions or the ladder (the "Hold her" step-back does check).
