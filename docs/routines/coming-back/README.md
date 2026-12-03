# Greeting on launch and recalling the last visit

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

Everyone here is an adult; the greeting is affectionate, never sexual. The physical run-up hug (movement, arms, spots) is covered in the `door-hug` doc and only summarised here.

## How it starts (place, key, menu choice)

- No key or menu. The first time the **circle room** is built in a run of the program, `setup` in `together_more.gd` calls `greet()` deferred, then sets the engine flag `greeted`. It does not play again until the program is restarted.
- If you quit in the Lantern Bath, `keep.gd` (`elsewhere`) sends the launch straight to the bath and the circle room is not built. The greeting then plays the first time you reach the circle room in that run.
- The G key hug (`hug_greet`) is a different routine. It uses none of the visit memory.

## Preconditions

- No self-check running (`Slot.testing` false). Checks call `greet()` themselves.
- `greet` does nothing if a moment is already playing, you are in bed, or you are in the hallway beyond the blue door (`me.in_hall()`). The `greeted` flag is already set by then, so it is not retried.
- There is **no ladder / gallery check** in `greet` (see the last section).
- Memory comes from `user://together.json`. Your position, view, ladder state, room parts, hour and weather come from `user://room.cfg` (`keep.gd`), restored before the deferred greeting runs.

## Steps (numbered, in order)

`together_words.greet` runs first (tidies old saves), then `together_more.greet`, then possibly the name question. A line stays up for about 1.2 s plus 0.045 s per character; E or Enter hurries it. Lines get small voice blips (`voice.gd`, added by `together_chatter.line`).

1. **Bookkeeping.** `back` = visits > 0. `gap` = `gap_of(now)`. `days` = whole days since `last`, rounded, at least 2. Yesterday's "how was your day" answer is read from `flags.dayWas`. `visits` goes up, `last` = now, and the file is saved at once.
2. **Wait 0.45 s.** Juniper's opening line (`say.juniper.first` or `.back`) is written straight into the subtitle label. It does not go through `line()`, so it has no blips and no talking mouth.
3. **Run-up hug** (`run_hug`, both women). Eyes go wide, they run at pace 2.2 to spots about 0.72 m from you (wait capped at 9 s), and the camera looks between their eyes. They take the `hold` pose with arms held in front of you, eyes shut, blush 0.7, heads tilted. A soft pink tint rises to 0.5 and a synthesised heartbeat plays.
4. **Quick return** (`back` and gap `soon`, under 6 h): one random `hugs.missed` exchange, 1 heart-worth each (`fond`), the hug ends (0.65 s), `keep_day`, both are released, the moment ends. Go to step 9.
5. **In the arms.** Elenwë says `say.elenwe.first` or `.back`. On a return, a `hugs.missed` exchange follows. `fond` 2 each (floating heart, blush; a new heart level adds its `upline` line). Wait 0.9 s, then `end_hug`: tint fades, they stand back at about 0.92 m facing you.
6. **The two of them together:**
   - gap `days` or `long`: a `hugs.back` exchange;
   - otherwise on a return, 50%: a `hugs.pairs` exchange;
   - otherwise (including the first visit): the `hugs.daypart` exchange for the hour.
7. **Return with a known gap** (`day`, `days`, `long`):
   1. One of them (random) says a `gaps` line for that gap (`{n}` = days).
   2. The other says one **keepsake** (`keepsake`, which also calls `keep_day`). The first that applies wins:
      - you slept here: `keep.slept` if under 20 h ago, else `keep.sleptOnce` (the flag is erased);
      - first greeting of a new calendar day with streak 2: `keep.two`;
      - new day with streak 3, 5, 7, 10, 14, 21, 30, 50 or 100: `keep.row`;
      - new day with total days 5, 10, 25, 50 or 100: `keep.days`;
      - the last thing done together (`tea`, `read`, `stars`, `bottle`, `dance`, `tuck`) not yet mentioned: `recall.<did>`;
      - a promise you kept that is not yet mentioned: `keep.kept`;
      - otherwise a `when` line for the hour.
   3. **After-your-day question**, if `dayWas` has an entry in `after`: the named woman asks, you pick an answer, you say it, she replies and gains hearts. An answer can count a kept promise or set a new `dayWas` for next time. `dayWas` is erased as the question is asked, and `asked` is set.
   4. **`recall(gap)`** (the `together_words.gd` version):
      - old facts are dropped (open ones past the topic's `ttlDays`, others after 30 days);
      - every newly reached milestone is marked, and only the last one is spoken (not on visit 1);
      - it stops here if something was already asked this run, or you asked them not to remember;
      - otherwise the oldest due open fact is chosen, events before other topics. The woman you told asks (camera on her): "It went well" / "It was rough" / "I haven't yet" (wording differs for non-events; the third is offered only the first time). Good or hard gets her reply, a `news` line and +3; hard also gets the other woman's comfort line. Skipping asks again in a day, and a second skip closes it;
      - if nothing is due, `_mood`: a remembered mood gets a `withMood` line. A hard mood adds a two-woman comfort scene and a closing line. The mood is then cleared.
8. **First visit** (the other branch of step 7): Juniper says `say.juniper.after`, Elenwë says a `when` line for the hour, then `keep_day`. No keepsake and no `recall`.
9. **Release and name question.** Both are released from the scene and `_end` clears camera, faces and hands. Then, if you did not leave early, were never asked, have no name saved and both are at heart level 0 or 1, `ask_name` plays: one of them asks (`petNameRules.asking`), a text box appears. A name is echoed and answered with `keep.first`; an empty entry gets `skippedName`. This can follow a quick return too.

### The helpers

- `day_part()` (system clock): `late` 23:00-04:59, `morning` 05-11, `afternoon` 12-17, `evening` 18-22. Read afresh each time.
- `gap_of(now)`: `""` if never greeted; `soon` under 6 h; `day` under 36 h; `days` under 168 h; else `long`. It measures from the **start of the last greeting**, not from when you quit.
- `keep_day()`: on the first call of a local calendar date, streak goes +1 if the stored day was yesterday (otherwise 1), total days +1, and it returns true. It does not save by itself.

## What the player can choose

- The after-your-day answer (2 or 3 options, depending on the entry).
- The follow-up on something you typed (good / hard / not yet).
- Your name, or nothing.
- Menus: number keys, W/S or arrows plus E/Enter, mouse, or Esc for no answer.
- While the greeting plays you cannot walk or open the companion menu; the camera is directed.

## How it ends or is left (including Esc / interrupting)

- Normally: both are released and go back to what they were doing.
- A **tap of Esc** in a plain line does nothing (`together._input` swallows keys while busy). In a menu it answers "nothing". In the name box it means "no name".
- **Hold Esc 0.8 s** (`_watch_leave`, `leave_moment`): a "Keep holding Esc to leave" hint appears and the screen fades partly dark. Remaining lines and waits are skipped, menus return no answer, the run-up stops, then the normal cleanup runs. `left_early` blocks the name question, which can then come at a later launch.
- Leaving does not undo bookkeeping: visits, `last` and the `fond` hearts still apply (see the last section).
- Controller: pad B sends Esc. Pad Back sends Backspace, which `_watch_leave` does not watch.
- The settings screen: F11 and pad Start are handled by `settings_menu._input` even during the greeting. Opening it with pad Start does not pause the moment.
- The safety message (`show_safety`) is not part of this routine; the greeting takes no typed text except the name.

## Variations (who, first time vs later, time of day, hearts level, random branches)

| Case | What happens |
|---|---|
| First visit | `first` lines, hug, hour exchange, the two `after`/`when` lines, name question |
| Under 6 h | Juniper's `back` line, hug, "missed you" exchange, done (plus name question if still due) |
| 6-36 h | Full greeting; 50% pair exchange else hour exchange; gap line, keepsake, question, recall |
| 36 h or more | As above with the `hugs.back` exchange |

- Random: which woman says the gap line (the other gets the keepsake), who says a milestone or mood line, who asks your name.
- Hearts: `pick` (`together_words.gd`) holds back lines gated to other heart levels. `pet` keeps one pet name per level for the run, and `{you}` becomes your saved name if there is one. `fond` gives half the value rounded up, at most 8 points per woman per day.
- Time of day affects the hour exchange and `when` lines only.

## Implementation (files and functions)

- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd): `setup` (trigger), `day_part`, `gap_of`, `keep_day`, `keepsake`, `hug_spots`, `run_hug`, `end_hug`, `exchange`, `greet`, `noted`, `sleep`. Its `recall` is **overridden** and does not run (the override does not call `super`).
- [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd) (extends together_more): `greet` (wraps `super`), `ask_name`, `recall`, `_mood`, `reached`, `tidy`, `fond`/`gain`, `pick`, `fill`, `heard` (creates the facts).
- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd) (extends together_words; the class `room.gd` loads): `line` adds the voice. It does not override `greet` or `recall`.
- [together.gd](../../../godot/CircleRoom/scripts/together.gd): `line`, `wait`, `choose`, `_begin`, `_end`, `leave_moment`, `_watch_leave`, `_input`, `chat` is extended in together_more (sets `dayWas` from the first "how was your day").
- [keep.gd](../../../godot/CircleRoom/scripts/keep.gd): `elsewhere`, `restore`. Room state only, no companion memory.
- [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd): `_input`, `_unhandled_input`.

## Line pools (data file and key; how many entries)

[data/together.json](../../../godot/CircleRoom/data/together.json) (counts per woman):

| Key | Entries |
|---|---|
| `say.<who>.first` / `.back` / `.after` | 5 / 5 / 3 |
| `when.<who>.<daypart>` | Elenwë 12, 11, 12, 11; Juniper 13, 11, 12, 11 (morning, afternoon, evening, late) |
| `gaps.<who>.soon/day/days/long` | 9 / 8 / 9 / 9 |
| `keep.slept`, `sleptOnce`, `two`, `row`, `days`, `kept`, `first` | 1 each |
| `recall.<did>` | 6 things, 1 each |
| `after` | 6 questions |
| `memory.topics` | 14 topics, each with its own callback and replies |
| `memory.milestones.list` | 5 (visits 5 and 20, a week, a month, heart level 5) |
| `memory.greetings.withMood` | good / ok / hard, 2 each |
| `memory.petNameRules.asking` / `skippedName` | 2 / 2 |
| `duo.comfortTogether.scenes` | 2 |
| `upline.<who>` | 5 |

[data/hug_lines.json](../../../godot/CircleRoom/data/hug_lines.json) (written by `scripts/godot/make_hug_lines.py`): `missed` 10 exchanges, `daypart` 1 per part of day, `pairs` 4, `back` 2 (`alone` and `ladder` serve the G hug).

Example (`say.elenwe.first`): "There you are. I was beginning to think the stairs had kept you."

## Checks that cover it

Found by searching; none was run for this document.

- [more_check.gd](../../../godot/CircleRoom/scripts/more_check.gd) (`moretest`, `moretest+greetonly`): first greeting counts a visit and gives hearts; typed news is kept; the day answer is stored; two days later the after-your-day question is heard; `recall` closes or skips the fact; forgetting works.
- [dialogue_check.gd](../../../godot/CircleRoom/scripts/dialogue_check.gd): calls `recall` directly; a milestone is said once, good news is answered, a remembered mood is remarked on and cleared.
- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd): feature `greet` (nearest head over 0.5 m; hands stay in front of the camera); the leaving test (an Esc tap does not end the greeting, holding it ends it within 6 s and tidily, they go home); a quick return takes under 0.6 of a three-day one.
- [clip_check.gd](../../../godot/CircleRoom/scripts/clip_check.gd) section `greet` and [spin_check.gd](../../../godot/CircleRoom/scripts/spin_check.gd) `greet_first` / `greet_back`: play the greeting while measuring; their assertions were not read in detail.
- [bubble_check.gd](../../../godot/CircleRoom/scripts/bubble_check.gd) only waits for you to be free before starting.
- No check was found that asserts `day_part`, `gap_of` boundaries, `keep_day` streaks, which keepsake is chosen, the automatic launch trigger, `ask_name`, or launching while up the ladder.

## Differences from the web version

Compared: `web/bedroom/playable.html` (`gapOf`, `keepDay`, `keepsake`, `greet`, `recall`, the trigger and the memory load). The other web pages were not compared; `web/shared/companions/*.json` were compared only through what the extract and hug-line scripts copy.

- Web asks your name in a box on the title screen before starting. Godot asks in the room after the greeting.
- Web `keepsake` also remarks on a new or changed name. Godot has no such branch, and `keep.renamed` is not referenced by any Godot script.
- Web has no quick-return shortcut: under 6 h still gets the gap line, keepsake and `recall` (so a milestone can fire). Godot ends after the hug.
- The "we missed you", hour, pair and long-away exchanges were not in the web `greet`.
- Web puts hands on your shoulders and steps back to about 0.72 m. Godot holds the arms in front, short of the camera, and steps back to about 0.92 m.
- Web fixes the part of day when the page loads. Godot reads the clock each time.
- Boundaries for gap and part of day, and the keepsake order after the name branch, match.
- Web records the "last thing done" only if the moment lasted more than 4 s. Godot's `noted` calls have no such test (`tuck` is noted before the tuck-in runs).

## Unfinished, suspect or unverified

1. **Holding Esc uses up memories you never heard.** After leaving, `keepsake` still runs (erases `slept`, marks the recall as said), the after-your-day question erases `dayWas`, `recall` marks milestones as given and counts the due fact as skipped (closing it on the second time), and `_mood` clears the mood.
2. **Launching on the ladder gallery.** `keep.restore` can put you up there, but `greet` does not check `me.up` (the G hug does, with its "come down" lines). `clear_at` tests floor level only, so they would likely run to spots below you and hold their arms up toward the camera. Not seen in game.
3. **Unreachable lines.** `gaps.*.soon` (18 lines) are never spoken, because a quick return exits before the gap line. `say.elenwe.after` is only chosen when `back` is true in a branch that a normal return does not reach.
4. A milestone reached on a quick return waits for the next longer gap; if several pile up only the last is spoken.
5. The gap is measured from the last greeting, so after a long session a prompt relaunch can be treated as a day or more away.
6. `asked` is set by either question and was not seen to be reset during play, so at most one follow-up happens per run (the greeting only runs once anyway).
7. Starting the greeting while the loading card is still fading (arriving from the bath) may hide its first half second. Not verified.
