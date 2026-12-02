# Reading aloud and Juniper’s story
> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game.

Two separate routines share the theme:
- **Reading aloud** (`read_aloud`): Elenwë reads a tale, from the talk menu or from bed.
- **Juniper's story** (`tell_story`): Juniper tells one of her own, from the talk menu only.

## How it starts (place, key, menu choice)

| Routine | Where | Keys and choices |
|---|---|---|
| Reading aloud, up and about | Circle room, looking at Elenwë | **E** / Enter ("talk to…"), then "Do something together…", then "Ask her to read to you" |
| Reading aloud, in bed | Lying in the bed | **E** / Enter opens the bed menu, then "Ask Elenwë to read to you" |
| Juniper's story | Circle room, looking at Juniper | **E** / Enter, then "Do something together…", then "Ask her for a story" |

Menus take number keys, W/S or arrows plus E/Enter, or the mouse. A controller's A and B are mapped to E and Esc ([pad.gd](../../../godot/CircleRoom/scripts/pad.gd)).

## Preconditions
- No other moment is playing. The bed version needs you to be in bed.
- No hearts level, time of day, item or earlier visit is required.
- "Ask her for a story" appears only on Juniper's page, "Ask her to read to you" only on Elenwë's.

## Steps (numbered, in order: who does and says what, with camera, poses/faces, sounds, effects, rough timings)

How long a line stays up: normally 1.2 s + 0.045 s per character. Tale lines use 1.1 s + 0.03 s per character. **E** / Enter skips the current wait. Each spoken line also drives her mouth and her small synthesised voice.

### Reading aloud, up and about
1. A page-turn sound plays at once (one of three, -10 dB, not placed in the room). This is before she has moved.
2. Elenwë gets up and walks to a clear spot about 0.85 m from you (waits up to 14 s, then is placed there). She stands facing you. The camera turns to her eyes; 0.45 s pause.
3. She says an opening line (`read.open`).
4. She gives the title (`read.title`).
5. A faint warm-pink tint fades in. She reads the tale line by line (5 or 7 lines), 0.35 s between lines. Your eyelids lower a little more with each line, up to 30 % closed. A whole tale is roughly 20 to 30 s.
6. She asks if you are still awake (`read.ask`, held 0.8 s).
7. A menu with no title opens (see below).
8. At the end the eyelids and tint fade out. The talk menu with Elenwë comes back.

She holds no book, does not sit or kneel, and no pose or face is set specifically for reading.

### Reading aloud, in bed
1. The page-turn sound plays.
2. Without moving (both stay lying beside you), Elenwë says a `read.bed` line. These say she tells it from memory.
3. Steps 4 to 7 above. No new camera is set: the bed view stays, and you can turn your head if the resting view has let go.
4. On leaving the routine the bed view eases back to rest and you can open the bed menu again.

### Juniper's story
1. Juniper walks to about 0.85 m and stands; camera on her eyes (as in step 2 above).
2. Opening line (`extra.juniper.storyFrames.open`).
3. Title line (`storyFrames.title`).
4. Page-turn sound; the pink tint fades in. Your eyes do **not** close.
5. She tells the 7 lines with no extra gap, roughly 25 to 29 s. After the fourth line she adds one aside (`storyFrames.asides`).
6. Closing line (`storyFrames.end`), tint fades out.
7. +1 affection with Juniper. The talk menu with her comes back.

## What the player can choose
Only reading aloud has a choice, after each tale:

| Choice | What happens | Affection asked (Elenwë) |
|---|---|---|
| Still here | `read.here` line | 3 |
| Barely | `read.barely` line | 3 |
| Read me another | You say "One more?", and a new title and tale follow at once, with no reply from her, no new opening and no new page sound | 1 |
| (say nothing; you are nearly asleep) | Eyelids to 70 %, `read.asleep` line. **In bed this goes straight into the full sleep sequence** (goodnight, dark, lights out, morning lines, +2 each) | 3, plus sleep's own |

"Affection asked" is the number passed to `fond`. The pack rules in [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd) turn it into half as many points, rounded up (3 gives 2, 1 gives 1), capped at 8 a day for each of them. A heart floats up, she blushes, and a new heart level speaks its own line on the spot.

Juniper's story has no choices.

## How it ends or is left (including Esc / interrupting)
- **E / Enter** while a line is up skips that one wait only.
- **Tap Esc** during the lines: swallowed, nothing happens (a "Keep holding Esc to leave" hint shows after 0.15 s).
- **Tap Esc on the "Still here" menu**: the menu closes with no answer. No reply and no affection for that reading. Reading ends.
- **Hold Esc 0.8 s**: the screen dims, remaining lines and waits are skipped, and any open menu is answered with nothing.
  - Up and about, the talk menu then answers "bye" for you, so the whole conversation ends and she goes home (unless asked to stay close).
  - In bed you stay in bed.
  - A leave during reading cannot trigger sleep. Juniper's story still grants its +1 and still plays its page sound if left early.
- A tap of Esc that no menu or moment wants opens the settings screen ([settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd)). While busy or in a menu, [together.gd](../../../godot/CircleRoom/scripts/together.gd) takes it first. The controller's Start button opens settings at any time; whether the reading carries on behind it was not verified.
- Unasked small talk is hushed and held off while the moment plays.

## Variations (who, first time vs later, time of day, hearts level, random branches)
- **Who:** reading is always Elenwë. The story option exists only for Juniper.
- **Random:** all openings, titles, replies, asides, endings and tales are random without repeating until the pool is used up. This memory lasts for the current run only.
- **Tales:** 12 for Elenwë (6 of 5 lines, 6 of 7 lines), 6 for Juniper.
- **First time vs later, time of day, hearts:** no difference in the routine itself. None of the story or reading lines is limited to a heart level. `{pet}` and `{you}` in the reply lines use your name or the current pet name.
- **Afterwards, reading only:**
  - For 400 s, "read" exchanges between the two can come up while you are out of bed (duo banter `quiet-reading`, `fortune-book`, `music-box`), subject to their heart limits and the usual spacing.
  - Reading from the **talk menu** is also saved (`flags.did = "read"`). On a later arrival one of them may mention the bookmark (`recall.read`), if no higher-priority keepsake line (slept over, streak, day count) takes the slot. Reading in bed does not save this.
- **Juniper's story** leaves no trace beyond the +1.

## Implementation (files and functions, as relative links like ../../godot/CircleRoom/scripts/x.gd with function names; line numbers optional)
Inheritance: [together.gd](../../../godot/CircleRoom/scripts/together.gd) then [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd), [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd), [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd) (the one the room loads).

- [together.gd](../../../godot/CircleRoom/scripts/together.gd): `read_aloud` (the body), `talk_to`, `bed_menu`, `come`, `line`, `wait`, `choose`, `sleep`, `leave_moment`, `_watch_leave`, `_input`, `_begin`, `_end`.
- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd): `read_aloud` (page sound, then the base, then `_did("read")`), `tell_story`, `extra_options`, `extra_choice`, `line` (adds the voice), `apt` ("read" banter).
- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd): `together_more` (second menu page; calls `noted("read")`), `noted`, `keepsake` (says `recall`).
- [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd): `fond`, `gain`, `pick`, `fill`.
- [room_things.gd](../../../godot/CircleRoom/scripts/room_things.gd): `turn_page`, `sound`.
- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `use` (starts `talk_to`).
- [extract_together_lines.mjs](../../../scripts/godot/extract_together_lines.mjs): builds the line data from the web files.

## Line pools (data file and key; how many entries; at most a short example or two)
All in [together.json](../../../godot/CircleRoom/data/together.json).

| Key | Entries | Example or note |
|---|---|---|
| `tales` | 12 | "The Keeper of the Small Light", "The Teapot That Wanted to Travel" |
| `read.open` | 6 | includes Elenwë's three pack story openings |
| `read.bed` | 3 | |
| `read.title` | 5 | "This one is called ‘{t}’." |
| `read.ask` / `here` / `barely` / `asleep` | 3 each | "...Are you still awake, {pet}?" |
| `recall.read` | 1 each for Elenwë and Juniper | |
| `extra.juniper.stories` | 6 (7 lines each) | "The Bravest Teacup", "The Snail Who Went to the Sea" |
| `extra.juniper.storyFrames` | open 3, title 3, asides 4, end 3 | "(This is the exciting bit!)" |
| `extra.elenwe.stories` | 6 | copied into `tales`; the key itself is not read in play |
| `extra.elenwe.storyFrames` | open 3, title 3, asides 4, end 3 | open and title are merged into `read`; asides and end are never heard in play |

## Checks that cover it (search the *_check.gd files and scripts/godot; name the check and what it asserts; say plainly if none was found)
None were run for this document.
- [dialogue_check.gd](../../../godot/CircleRoom/scripts/dialogue_check.gd): 12 tales and 6 Juniper stories exist; "Juniper's story" finishes within 80 s; one of her titles was heard.
- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd) `leaving`: during `tell_story("juniper")`, a tap of Esc does not end it, holding Esc ends it within 6 s, state is tidy and they go home.
- [bed_check.gd](../../../godot/CircleRoom/scripts/bed_check.gd): reading in bed with "Still here" finishes within 90 s; `camera_run` also reads in bed through the E menu while watching for camera jumps and snaps.
- [clip_check.gd](../../../godot/CircleRoom/scripts/clip_check.gd) `do_read` and the bed section: clipping measured during reading aloud, stories (including `tell_story` for Elenwë, which the game never offers) and reading in bed.
- No check found that asserts what reading aloud says, "Read me another", the asleep-into-sleep branch, the talk-menu path to either option, the page sound during reading, or the `read` recall and banter. [audio_check.gd](../../../godot/CircleRoom/scripts/audio_check.gd) only lists a page-turn file.

## Differences from the web version (name the web files compared; say "not compared" for anything you did not check)
Compared with `readAloud`, `READ`, the pack merge and the `noted` / `tag` wrappers in [playable.html](../../../web/bedroom/playable.html). `classic.html` and the web page's sleep and leave handling were not compared.

| Topic | Web | Godot |
|---|---|---|
| Book and posture | Unless already at her stool within reach, she walks over, kneels with a book in her hands, and your view lowers to sit with her; afterwards the book is put down and she gets up | Stands; no book, no kneeling, view stays at standing height |
| Page sound | When the book opens, at each further tale when not kneeling anew, and mid-tale (out of bed) | Once, at the very start, also in bed |
| Music | Soft chime notes with each tale line | None added |
| Head and voice | Slight nod while reading out of bed; lines marked soft | No nod or soft cue set |
| Tale line time | 1.1 s + 0.024 s per character | 1.1 s + 0.03 s per character |
| "Read me another" | She answers (3 lines, such as "Another? Very well. Settle down again.") | No answer |
| Menu waved away | Still +2 | Nothing |
| Asleep, out of bed | Holds 1.2 s with eyes closing | Ends as soon as her line does |
| Remembered for next visit | Menu and bed, if it ran more than 4 s | Talk menu only, however short |
| Juniper's story | No such moment found in `playable.html` (the code comment says the pack lines exist there unused) | Added in Godot |

## Unfinished, suspect or unverified
- The page turns before Elenwë has walked over, and also in bed where her line says she needs no pages. There is no visible book at all.
- "One more?" gets no reply before the next title.
- Reading in bed is not saved for the "I marked our place" recall.
- Elenwë's story asides and endings are in the data but unreachable, so her readings have no mid-tale aside or closing line.
- With 12 tales merged from two sources, some titles are near twins ("The Woman Who Collected Quiet" and "The Girl Who Collected Quiet"). Their texts were not compared.
- `memory.hearts.earn.readAloud` (1 point) in the data is not what the code uses.
- Not verified in game: how she looks while reading, whether the walk to you clips, and the timings above (computed from the formulas).
