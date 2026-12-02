# Talk a while, and Flirt

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

The two quietest things you can do with Elenwë or Juniper: she talks (sometimes asking you something), or you pay her a compliment and she answers. Everyone is an adult; affectionate and flirtatious, never sexual.

## How it starts (place, key, menu choice)

- Place: the circle room. Stand within about 1.6 m of her (measured across the floor) and look toward her until the prompt reads "talk to Elenwë" or "talk to Juniper".
- Key: **E** or Enter (controller A is mapped to E).
- Her menu opens, titled with her name. **1 Talk a while** or **2 Flirt with her**.

## Preconditions

- No other moment is playing and you are not in bed (`talk_to` returns at once otherwise).
- No hearts, time of day or earlier step is required for either choice.
- Opening the menu hushes any unasked small talk. A conversation between the two of them stops at its next line.

## Steps

### Opening the menu (both choices)

1. The camera stays where you stand and eases round to look at her eyes (ease factor 2.5). It does not move closer or zoom.
2. If she is away from her own spot (called over, following, and so on), she stands where she is and turns to you (0.4 s blend). If she is at her spot, her pose is not changed here; the normal figure animation looks toward your eyes.
3. The first time you open her menu (per loaded room), she says one of her `hello` lines.
4. The menu has ten rows: Talk a while, Flirt with her, Hold her, Kiss her, Pat her head, Dance with her, Do something together…, Stay close to me (or "You can go back"), Say something…, That's all for now (key 0).

### Talk a while

1. **Pick the entry.** The first Talk with that woman (per loaded room) is always entry 0, the "how was your day" question. Later ones are drawn from the other entries, with no repeat until all have been used.
2. **She speaks** each sentence of the entry in turn. Text shows as "Name:  line" low on screen, her mouth moves, and her synthesised voice plays. A line lasts 1.2 s plus 0.045 s per character. E or Enter hurries the current line.
3. **No question in the entry:** she gains 1 "fond" and you are back at her menu.
4. **Question:** an untitled menu lists the answers.
5. **First Talk only:** if your answer is one that can be followed up and she is allowed to remember, it is saved as `dayWas`. Otherwise any saved `dayWas` is erased. The save is written at once.
6. **Your answer** appears as "you:  …" (0.7 s plus 0.03 s per character, at most 2.4 s). No voice.
7. **Her reply** is spoken, then she gains the fond value of that answer (1 to 4).

### Flirt with her

1. One pair (your opener, her answer) is picked, with no repeat until all 12 have been used.
2. **You** say the opener (same on-screen "you:" line, at most 2.4 s).
3. Her cheeks blush fully. Then one random face:
   - 35%: a wink, released after 0.7 s.
   - otherwise 30% of the rest (about 19.5% overall): a pout, released after 1.5 s.
   - about 45.5%: blush only.
4. **She answers** (same line timing, mouth and voice).
5. She gains 2 fond.

### What "fond" does (end of either)

- Hearts: she gets half the value rounded up, at least 1 point, limited to 8 points per woman per real day. So Flirt is 1 point; a Talk is 1 or 2.
- Points needed for hearts 1 to 5: 6, 20, 44, 80, 130.
- Blush to full, which fades by itself over about 14 s and also widens her smile. A pink heart floats up from her head if it is in front of you (1.6 s). The hearts display top-left updates and `user://together.json` is saved. These happen even when the daily limit is already reached.
- If this reaches a new heart level, she immediately says that level's `upline` line (usually the new pet name).
- No music or sound effect belongs to either choice; the only sound is her voice.

## What the player can choose

- Talk or Flirt, as often as you like; the menu returns after each.
- In a question, one of the listed answers (number key, W/S or arrows then E/Enter, or mouse). The flirt opener is chosen for you.
- Esc on the answer list declines to answer: no reply and no fond.

## How it ends or is left

- Normal end: "That's all for now", or a tap of Esc on her menu. She goes back to what she was doing unless you asked her to stay close. Blush is not reset; it fades.
- Tap Esc on a question: skips the answer and returns to her menu.
- Tap Esc while someone is speaking: the key is swallowed (the settings screen does not open).
- **Hold Esc 0.8 s:** after 0.15 s a "Keep holding Esc to leave" hint shows. The screen dims toward 0.75, remaining lines are skipped, menus answer themselves, and the moment ends.
  - Flirt left early still gives its 2 fond, and a Talk with no question still gives its 1.
  - A question not yet answered gives nothing; once you have answered, the fond is still given.
  - A level-up `upline` line that falls during leaving is skipped, and nothing queues it again.
- Controller: B is mapped to Esc. Start opens the settings screen; no pause of the moment was found in that path (not tried in game).
- The real-world safety card cannot be triggered by these two choices (it belongs to typed text, "Say something…").

## Variations

- **Who:** each has her own lines. There is no height or pose difference in these two routines.
- **First vs later:** the `hello` line and the day question come first per loaded room. These "used" lists are not saved, so a reloaded room (new launch, or by the code, returning from another scene) starts over. A new first Talk can then overwrite `dayWas`.
- **Third visit in a row:** after the third `talk_to` in a row with the same woman, the other murmurs a warm "jealous" line, once per loaded room.
- **Hearts:** no `chat` or `flirt` entry is gated by hearts (checked against `data.gates`). Hearts change which pet name fills `{pet}`; `{you}` uses your own name if you gave it. One pet name per heart level is kept for the session.
- **Time of day:** none for either choice.
- **Remembering turned off:** the day answer is not kept.

### "How was your day" asked after

This happens in the greeting at the door (`greet`), which runs once per game launch and not in test runs.

1. Needs: you have visited before, at least 6 hours since the last visit, and a saved `dayWas`.
2. After the run-up hug, a "gap" line from one of them and a keepsake line from the other, the woman named in the `after` entry (not necessarily the one you told) asks.
3. You pick an answer; she replies and gains the answer's fond. An answer can count as a promise kept (`kept`, which a later greeting can mention) or set a new `dayWas` to ask after next time.
4. `dayWas` is erased before the question is asked, so leaving with Esc at that point drops it.
5. Asking it sets `asked`, so no follow-up on typed facts or mood happens that visit.
6. Under 6 hours, the greeting is only a quick hug and `dayWas` stays saved.

| Answer saved | Who asks | Follow-up answers (new `dayWas` or kept) |
|---|---|---|
| Lonely | Elenwë | I did (kept) / Not yet (Hello) / A little better |
| Long | Juniper | Much better / Long again (Break) |
| Hello | Elenwë | It did (kept) / Still not yet |
| Break | Juniper | I did (kept) / I forgot |
| Good, actually | Elenwë | Another good one / Not so good today |
| Good | Juniper | Still good / Bit wobbly |

"I'd rather not say" (Elenwë) and "Pass" (Juniper) are not saved.

## Implementation

The room creates [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd), which extends [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd), then [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd), then [together.gd](../../../godot/CircleRoom/scripts/together.gd).

| Job | Function that runs |
|---|---|
| Prompt and E | [walker.gd](../../../godot/CircleRoom/scripts/walker.gd) target pick, `words`, `use`; `_directed` (camera) |
| Menu loop | `talk_to` (chatter, calling together.gd) |
| Talk | `chat` (together_more.gd replaces the one in together.gd) |
| Flirt | `flirt` (together.gd) |
| Hearts | `fond`, `gain` (words); `_float_heart` (together.gd) |
| Words | `pick`, `pet`, `fill` (words); `line` (chatter, adds voice, then together.gd); `you`, `choose`, `wait` (together.gd) |
| Voice | `speak` in [voice.gd](../../../godot/CircleRoom/scripts/voice.gd) |
| Face | `face` (together.gd); `_expression` in [circle_walk.gd](../../../godot/CircleRoom/scripts/circle_walk.gd) |
| Asking after the day | `greet` (words, calling together_more.gd); `keepsake` (more); `recall` (words) |
| Leaving | `_input`, `_watch_leave`, `leave_moment`, `_end` (together.gd); Esc to settings only if unused, [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd) `_unhandled_input` |

## Line pools

All in [data/together.json](../../../godot/CircleRoom/data/together.json).

| Key | Elenwë | Juniper | Note |
|---|---|---|---|
| `say.<who>.chat` | 24 (16 with a question) | 23 (15 with a question) | the last 12 of each come from the companion pack's `checkIns` |
| `say.<who>.flirt` | 12 pairs | 12 pairs | e.g. "You're blushing." / Elenwë blames the stove |
| `say.<who>.hello` | 4 | 4 | |
| `upline.<who>` | 5 | 5 | one per heart level |
| `after` | 6 entries shared | | keyed by your saved answer |
| `extra.<who>.jealous` | not counted | not counted | |

## Checks that cover it

- [more_check.gd](../../../godot/CircleRoom/scripts/more_check.gd): runs `chat("elenwe")` and asserts `dayWas` is set; after a faked two-day gap asserts the matching `after` question was heard; later asserts forgetting clears `dayWas`. By its answering code, the queued "chat" word matches no answer, so it takes the first answer ("Good, actually"), not the "Lonely" it queues.
- [bed_check.gd](../../../godot/CircleRoom/scripts/bed_check.gd): drives `talk_to("elenwe")` through chat, flirt and typing; asserts only that the moment finishes. No hearts or text assertion for these two.
- [spin_check.gd](../../../godot/CircleRoom/scripts/spin_check.gd): plays `chat` and `flirt` for both while watching bones and figures for spinning.
- [dialogue_check.gd](../../../godot/CircleRoom/scripts/dialogue_check.gd): general rules covering these pools (no unfilled placeholders, no guilt phrases) and the daily heart limit.
- None found that asserts the flirt faces, the choice of entry 0 first, the `upline` line, or leaving early from either routine. No checks were run for this document.

## Differences from the web version

Compared: `talkTo`, `line`, `you`, `choose`, `fond`, the capped `gain`, the menu key handler and the arrival day question in [web/bedroom/playable.html](../../../web/bedroom/playable.html), and the merge in [extract_together_lines.mjs](../../../scripts/godot/extract_together_lines.mjs).

- Talk and flirt logic matches: same first entry, same fond values, same wink and pout odds and durations, same daily limit formula.
- Line timing differs slightly: web 1.25 s plus 0.04 s per character; Godot 1.2 s plus 0.045 s.
- Web `fond` adds 0.4 blush; Godot sets it to full.
- Web queues the new-heart line and says it later, softly; Godot says it at once inside the moment, so it can be skipped by leaving.
- The web menu also accepts Space; Godot's does not.
- The web follow row names what she returns to ("your book" / "your kettle"); Godot says "You can go back".
- Not compared: the line texts one by one, the `after` data entry by entry (it is extracted by script), web voice and camera behaviour, and `web/shared/companions/duo.json` or `memory.json` beyond what the extractor reads.

## Unfinished, suspect or unverified

- Both women's first Talk write the same single `dayWas`. Talking to the second can replace or erase what you told the first (the web does the same).
- Holding Esc mid-flirt still awards hearts, while a heart level reached then loses its announcement.
- The day question is dropped for good if you leave while it is being asked.
- The `more_check` day test does not choose the answer it appears to intend.
- Not verified in the running game: how far her head and body turn to you when seated at her spot, controller hold-B leaving, settings opened mid-line, and the room-reload reset of first-time lines.
