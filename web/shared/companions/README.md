# Companion content pack

Data-only lines and rules for the two bedroom companions, Elenwë and Juniper Wren.
Nothing in `web/bedroom` is changed; the bedroom thread wires these files in.

| File | What it holds |
| --- | --- |
| `elenwe.json` | Elenwë's own lines (calm, warm, wry, scholarly). About 550 lines. |
| `juniper.json` | Juniper's own lines (bright, playful, caring) and her 30 tea fortunes. About 550 lines. |
| `memory.json` | What is remembered and how: save schema, hearts and points, pet-name rules, 14 topics with an acknowledgement, a next-visit follow-up and outcome lines per girl, greetings with name and mood, milestones, forget lines. |
| `duo.json` | 38 two-voice banter exchanges, shared greetings and goodbyes, bedtime duets, lines for passing on what the player said, comfort scenes, and 33 new spin-the-bottle dares. |
| `tools/check.py` | Checker: valid JSON, placeholders, banned words, guilt phrases, repeats, voice rules. |

Run the checker with `python3 web/shared/companions/tools/check.py`. It exits 1 on any error.

## Line format

A string, or `{ "t": text, "min": hearts, "max": hearts, "cue": vocal cue }`, hearts 0 to 5.
Placeholders: `{you}` (the player's name if given, else the pet name), `{pet}` (pet name for the current heart level),
`{other}` (the other girl), `{said}` (a remembered fact, see `memory.json`), `{t}` (a title, only in story and fortune frames).
`bottle.*` keys in the girl files match the bedroom's existing `BL` keys, so they can be concatenated onto those pools.

## How memory fits together

1. The page keeps a `mem` object in the existing `wrenhaven.tower` localStorage key (`memory.json` → `store`).
2. Free chat or a tagged option is scanned for topic keywords (`topics[].keywords`). A hit makes a Fact (max 80 chars) and the girl in the scene says her `ack` line.
3. After `callbackAfterHours` the next session may follow up with one `callback` line, then the player picks went well, rough, or haven't yet, and she answers with the matching `good`, `hard`, or `skipped` line. At most one follow-up per visit.
4. Hearts rise from small daily actions (capped per day) and never fall. A new heart level triggers that girl's `petNameUnlock` line first.
5. Greetings run in this order: name question if needed, time of day and time away (girl files), mood line, callback, rarely a heart line.

## Two-voice banter

`duo.json` → `banter`: each exchange has `when` (a scene tag), `minHearts`, and `beats`: `[who, text, cue, to]`.
`to` is `other` or `you`. Show one at most every 3 to 6 minutes of idle time, never mid-action, never twice in a session.
Elenwë speaks in long level sentences with dry understatement. Juniper bounces in short bursts with exclamation marks.

## New dares

`duo.json` → `dares.list`: 33 dares (12 sweet, 8 silly, 13 cozy). Each has an `action` tag the page can animate
(compliment, kiss-forehead, kiss-cheek, kiss-hand, hold-hands, head-on-shoulder, cuddle, whisper, dance, tea, and so on),
`minHearts`, and per-girl lines: `do` (she does it) and `you` (the player does it to her).
A player can always pass; each girl answers a pass kindly (`dares.pass`).

## Content line (fixed)

Affectionate and playful, never sexual or explicit. Both are adults. No guilt about leaving or time away; hearts never go down.
They care about the player's life outside the game and nudge toward rest, food, a walk, and real friends.
Elenwë's top pet name is the Wrennic word "lumenna" ("my light"), not "meleth".

## Choices made

- `meleth` is gone everywhere; `lumenna` is the top name at hearts 5.
- Memory is local only, with a visible forget option (`memory.json` → `forget`) and an opt-out.
- Daily point cap per girl so hearts reflect many days, not a grind.
- The girls never fight for real and never compete for the player (`duo.json` → `jealousFree`).
- Follow-ups expire after the topic's `ttlDays` so nobody asks about something long past.
- For loneliness, sadness, anxiety and illness the lines acknowledge warmly and point toward real people or a doctor.

## Still for the bedroom thread

Wire the files in (`fill()` already handles the placeholders), implement `mem` storage per `memory.json`, add the new dares to the bottle code,
and play banter on idle. Run the checker after any edit to these files.
