# Say something… and What you remember about me

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

The room runs `together_chatter.gd`, which extends `together_words.gd`, which extends `together_more.gd`, which extends `together.gd`. Where a function exists in more than one, the later class wins. For hearts, typing and memory that is mostly `together_words.gd`.

## How it starts (place, key, menu choice)

All in the circle room, with Elenwë or Juniper (both adults).

| What | How |
|---|---|
| Say something… | Look at her, press E, choose **Say something…** (9th row of her menu) |
| Whisper something… | In bed, press E, choose **Whisper something…**, then pick Elenwë or Juniper |
| What you remember about me… | Her menu, **Do something together…**, then **What you remember about me…** |
| The same memory menu by typing | Type a line such as "forget everything", "forget about…", "don't remember", "stop remembering", "what do you know about me" |
| The name question | Not chosen by you: it follows the arrival greeting, early on |
| Asking after something you told them | Not chosen: part of a later arrival greeting |

With a controller, the typing rows gain "(needs a keyboard)" and the box says "Needs a keyboard, B closes."

## Preconditions

- Typing and the memory menu: no other moment playing. The memory menu row is only in the standing menu, not the bed menu (in bed, type a trigger phrase in a whisper).
- Name question (`greet`): the greeting was not left with Esc, it has not been asked before, no name is stored, both are at heart level 1 or lower, nothing is playing and you are not in bed. The greeting runs once per game launch and not during self-checks.
- Asking after a topic: a returning visit with a gap of 6 hours or more, memory switched on, no "how was your day" follow-up already asked in this greeting, and a stored topic that is due.

## Steps (numbered, in order: who does and says what, with camera, poses/faces, sounds, effects, rough timings)

### Typing to her
1. The view eases to her eyes. If she was elsewhere she stands and faces you. The first time in this room load, she says a hello line before the menu.
2. A text box appears low in the middle of the screen: "Say something to Elenwë (empty line or Esc to stop)". The mouse is freed. She is not walked closer and takes no special pose.
3. You press Enter. An empty line closes the box and returns you to her menu. Otherwise "you: …" shows your words for 0.7 s plus 0.03 s per character, at most 2.4 s.
4. If memory is on and the line is not a crisis line, its first 140 characters go into the list of the last 8 typed lines, saved at once.
5. The line is examined (`heard`), in this order:
   1. **Real danger** (self-harm or suicide wording): glow and blush off, all play stops (words, music, voice, small talk) and a plain white card titled "Outside the story" appears over a dark screen with a message in that companion's words, pointing to someone trusted, a crisis line or emergency services. It cannot be closed for 5 real seconds, then only by its button or Esc. It happens whether memory is on or off.
   2. **A forget or "what do you remember" phrase**: the memory menu opens.
   3. **Memory off**: skip to step 6.
   4. **An everyday topic**: the line must contain I, me, my, we and so on, and must not end in "?". Grief words count as "sad"; family, friend or pet words next to illness or quarrel words also count as "sad". Otherwise the first match in a fixed order wins (good, exam, work, school, trip, friend, pet, family, unwell, lonely, sad, worry, sleep, hobby).
6. If nothing above took over, or the topic was already mentioned since the room loaded, she gives a stock reply by keyword (see below), or a general "go on" line.
7. The box opens again, up to 40 rounds.

### A topic that is new this evening
1. The sentence round the matched word (at most 80 characters) is stored with a short name for the thing ("the work thing", "your exam"), the time, when to ask about it and who heard it. A same-topic entry still open and under 48 hours old is overwritten instead. At most 24 are kept; the oldest closed one is dropped first.
2. Sad, lonely or worry sets the remembered mood to "hard"; good news sets it to "good".
3. For the first "event" topic since the room loaded (work, school, exam, friend, trip), the other one passes it on in small talk at least 45 s later.
4. She says an acknowledgement for the topic, then earns hearts (worth 3): blush, a heart floats up from above her head for 1.6 s.
5. Then either the other one adds a soft comfort line (sad, lonely or worry; once per room load), or, the very first time anything is kept, the speaker says how to ask her to forget.

Spoken lines stay up for 1.2 s plus 0.045 s per character, with mouth movement and her small voice; E or Enter hurries them. The camera stays on the one you were talking to, even while the other speaks.

### The name question
1. After the greeting, one of the two (random) asks what to call you; the view turns to her eyes.
2. Box: "Your name (empty line or Esc to keep it to yourself)".
3. The name is cleaned (control characters and `<>{}` become spaces, 24 characters at most) and saved. It is marked as asked either way.
4. With a name: "you: Name", then her first-time-with-your-name line. Without: a good-humoured line about staying a mystery.

### What they remember (memory menu)
1. She says an "of course, it is yours" line.
2. Menu titled "What they remember": **What do you remember about me?**, **Please forget what I told you**, **Forget everything**, **Don't remember things** (or **You can remember things again**), **Never mind**. Up to four rounds.
3. Your choice is shown as your own line.
4. *What do you remember*: she reads the last four stored topic sentences in quotes, adding "And your name" if one is stored (5 s). With nothing stored she says so, with a different line if memory is off. The menu returns.
5. *Forget what I told you*: clears topics, typed lines, mood, pending hearsay and the "last time we did…" flags. She confirms; the menu ends.
6. *Don't remember things*: the same, and switches memory off.
7. *Forget everything*: asks "Hearts and your name too?". **Yes** also clears name, name-asked mark, milestones, hearts, points, kisses, nights, today's cap and pet names, and restarts visits, days and streak at 1. **No, keep those** returns to the menu with nothing cleared. Gift and bottle flags (hairpin, violet, bottle) are not cleared.
8. *You can remember things again*: switches memory on with a line; the menu ends.

### Coming back (asking after it)
1. During the arrival greeting, newly reached milestones are marked and the last one is spoken by a random one of them (not on the first visit).
2. If a topic is due (event topics first, then oldest), the one who heard it asks, with the view on her eyes.
3. You pick "It went well" / "Better, thank you", "It was rough" / "Still rough", or, the first time only, "I haven't yet" / "Ask me another day".
4. Good or hard: the topic closes, mood is set, she answers, adds a good-news or bad-news line, earns hearts (worth 3); good news adds a blush, hard news brings the other one's comfort line.
5. Skipped or dismissed: asked once more a day later; a second skip closes it. A line is only said if you picked the skip row.
6. If nothing is due but a mood is stored, one of them remarks on it and clears it. For "hard", a short two-voice comfort scene and the other's closing line follow.

## What the player can choose

- Any typed text, or nothing (Enter on empty, or Esc). The box has no length limit.
- Your name, or keeping it.
- The memory menu rows above, with a second confirmation for the hearts and name.
- The three answers when they ask after something.

## How it ends or is left (including Esc / interrupting)

- Esc tap in a text box submits an empty line: typing ends and her menu returns. Esc does not open settings there.
- Esc tap in any menu here chooses nothing: the memory menu closes with nothing changed.
- E or Enter during a line hurries it.
- Holding Esc for 0.8 s leaves the whole moment ("Keep holding Esc to leave…", the screen dims). Two paths in this routine handle it badly (see the last section).
- The safety card ignores E, Enter and everything else; only the button or Esc after 5 s closes it. Afterwards the typing box opens again.
- Ending the talk menu sends her back to her corner unless she was asked to stay.

## Variations (who, first time vs later, time of day, hearts level, random branches)

- **Who**: each has her own lines. The name asker and milestone speaker are random.
- **Hearts**: shown top left as five hearts each. Points to fill each level (totals): 6, 20, 44, 80, 130. Each award gives half its worth rounded up, with at most 8 points per companion per local calendar day, silently. At the cap the heart still floats. Hearts never go down except by "Forget everything". A new level triggers one special line.
- **Hearts and words**: many lines are gated to a level range (206 gate entries). `{pet}` is a name from her list for your level, kept for the room load (first of the list about 60% of the time). `{you}` is your typed name if stored, otherwise the pet name.
- **Keyword replies** (first match): love/adore (worth 4), lonely/sad/tired/rough (3), beautiful/pretty/cute (2, with six extra replies each), kiss (1), hello (1), thank (1), name/who are you (0), a trailing "?" (1); otherwise a general line worth nothing.
- **First time vs later**: the memory hint is said once; a topic gets its acknowledgement once per room load.
- **Resets on room reload**: topics already mentioned, comfort given, hearsay shared, pet names, used lines.
- **Nights**: after sleeping, on night 3, 7, 14, 30, 50 or 100 one of them counts them aloud.
- **How long things are kept**: open topics expire after 3 to 30 days by topic; closed ones 30 days after they were first told. Follow-up delay is 6 to 24 hours by topic (good news: immediately). This cleanup only runs during a returning greeting.

### What is saved
- `user://together.json` ([together.gd](../../../godot/CircleRoom/scripts/together.gd) `save`): per companion love, pts, kisses; name; facts; said (last 8 typed lines); mood; remember; today (daily cap); met, miles, visits, last, days, streak, day, nights; flags (for example askedName, memTold, dayWas, slept, did, kept, leaf, pin, pinGiven, violetGiven, bottle).
- `user://room.cfg` ([keep.gd](../../../godot/CircleRoom/scripts/keep.gd)): which room, where you stood, folded furniture, candles and stove, sky, and whether you are holding the violet. No hearts or words.
- Self-checks neither read nor write your files.

## Implementation (files and functions, as relative links like ../../godot/CircleRoom/scripts/x.gd with function names; line numbers optional)

- [together.gd](../../../godot/CircleRoom/scripts/together.gd): `talk_to`, `bed_menu`, `type_to`, `answer` (keyword replies, `WORDS`, `ANY`), `line`, `you`, `choose`, `_input`, `leave_moment`, `_watch_leave`, `show_safety`, `close_safety`, `_float_heart`, `_hud`, `save`.
- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd): `together_more` (second menu page), `answer` (calls `heard`), `CRISIS`, `REAL`, `HINT`, `ORDER`, `_topic`, `_one`, `greet`, `keepsake`, `gap_of`, `sleep`.
- [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd) (the versions that run): `tidy`, `gain`, `fond`, `love_of`, `fits`, `pick`, `pet`, `fill`, `clean_name`, `ask_name`, `greet`, `answer`, `topic_of`, `noun`, `_clause`, `comfort`, `heard`, `recall`, `_mood`, `reached`, `memory_menu`, `forget`, `sleep`. Its `heard`, `recall`, `memory_menu`, `topic_of`, `noun` and `_clause` replace the older copies in together_more.gd.
- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd): `line` (adds the voice), `talk_to`, `hush`, `duet` (passes on what the other heard).
- [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd) `_unhandled_input`: Esc only opens settings when nothing else took it.
- [pad.gd](../../../godot/CircleRoom/scripts/pad.gd) `_say_keyboard`: the keyboard notices.

## Line pools (data file and key; how many entries; at most a short example or two)

All in `godot/CircleRoom/data/together.json` unless noted.

| Key | Entries |
|---|---|
| `memory.topics` | 14 topics; per companion usually 2 ack, 2 callback, up to 2 good and 2 hard, 0 or 1 skipped |
| `memory.petNameRules.asking` / `skippedName` | 2 each per companion |
| `keep.first`, `keep.nights` | 1 per companion each |
| `memory.forget` | asked 2, done 2, stopped 1 per companion; 3 menu labels |
| `memory.milestones.list` | 5 (visits 5 and 20, 7 and 30 days, a fifth heart) |
| `memory.greetings.withMood` | good, ok, hard: 2 each per companion |
| `extra.<who>.news` | good 4, hard 4 |
| `duo.comfortTogether` | 2 scenes; 2 closing lines each |
| `duo.shareFacts.passedOn` | 3 each |
| `upline` | 5 each |
| `complimented` | 6 each |
| `companions.<who>.petNames` | a list per level 0 to 5, for example "traveller", "sweetpea" |
| `WORDS`, `ANY` (in together.gd) | 8 keyword groups of 1 or 2 replies; general lines 3 (Elenwë), 4 (Juniper) |

## Checks that cover it (search the *_check.gd files and scripts/godot; name the check and what it asserts; say plainly if none was found)

None were run for this document.

- `dialogue_check.gd` (`--dialoguetest`): lines wait for their heart level; daily cap of 8 and growth on another day; older saves keep hearts; one pet name per evening; name used and `{said}` capitalised; name asked, cleaned and kept, or declined; a work fact kept and passed on; loneliness gets the comfort line; a milestone once; good news closes the fact; mood remarked on; the list reads back; forget everything clears; nothing kept when memory is off; third night counted; talk menu includes Say something; compliments have their own replies.
- `more_check.gd` (`--moretest`): `type_to` keeps a fact; a crisis line shows the safety message; "how your day was" is remembered and asked; a due fact is asked after; the memory menu's forget clears facts.
- `triggers_check.gd` (`--triggerstest`): through the real menu, only the last 8 typed lines are kept and a crisis line is not.
- `feature_check.gd` (safety part): the card appears, glow and chatter stop, nothing closes it early, E and Enter never do, Esc does after the wait.
- `extras_check.gd` `_typing`: controller notices on the menu row and the box.
- `bed_check.gd`: includes a whisper typed in bed and checks that choices warm them to you.
- Not found: any check of holding Esc during typing or the memory menu, or of when `greet` decides to ask your name.

## Differences from the web version (name the web files compared; say "not compared" for anything you did not check)

Compared: `web/bedroom/playable.html` (typing, stock replies, the companions pack's hearts, memory, recall, memory menu, arrival keepsake). The topic rules, nouns, crisis pattern, hearts maths and menu rows look like a close port.

- Web takes your name in a field on the start screen (24 characters). Godot asks in the room. The web "renamed" line (`keep.renamed`) has no Godot use, and neither does `memory.petNameRules.gotName`.
- Where the web page can ask Claude for a live reply, it does, and skips the topic acknowledgement. Godot is scripted only.
- Web keeps typed lines only when live replies are available (they feed them). Godot always keeps them while memory is on, and nothing in the Godot scripts reads them except the code that trims and clears them.
- Web's danger response is spoken by the character (held 8 s). Godot uses a separate out-of-story card with a 5 s lock.
- Web's box caps at 200 characters, has a × button and says "Go on…" after the first line. Godot has no cap and repeats the same placeholder.
- The memory read-back is held 3 s on the web, 5 s in Godot.
- Not compared: `web/bedroom/classic.html`, how the web leaves a moment, and a line-by-line check of the data against `web/shared/companions/*.json`.

## Unfinished, suspect or unverified

1. **Holding Esc can wipe memory.** `choose`, while leaving, returns any option whose value is "bye" or "stop". In the memory menu "stop" is **Don't remember things**. If Esc is held during her opening line or the read-back, the next menu call returns "stop", and `forget("stop")` clears topics and typed lines, switches memory off and saves. The same applies when the menu was opened by typing. Read from code, not reproduced.
2. **Holding Esc during a typed exchange does not leave.** `type_to` never checks `leaving`, so it opens the box again over the dimmed screen and waits; another Esc press is needed. `ask_name` likewise still shows its box if Esc was held during the question.
3. **Typed lines are stored but never shown.** The last 8 raw lines go into the save, whatever their subject, while "What do you remember about me?" reads only topic sentences and can answer "Nothing yet". Forgetting does clear them.
4. The name question may fire when the greeting itself was skipped because you started in a hall (`greet` in together_more.gd returns early there, but the words version still goes on to ask). Not verified.
5. The forget phrases are broad: a sentence such as "I can't forget about my exam" opens the memory menu and the topic is not kept. The web pattern is the same.
6. With a controller there is no way to type; the box only says so.
