# Getting into bed, the bed menu, getting up

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

All characters are adults. Everything here is affectionate, never sexual.

Own documents: [Kiss](../kiss/README.md) (standing kiss; the bed kiss is only mentioned there as related), [Tuck-in](../tuck-in-and-lullaby/README.md), [Sleep](../sleep-and-morning/README.md). Some of these may not be written yet. Typing is also covered in [typing-and-memory.md](../typing-and-memory/README.md).

## How it starts (place, key, menu choice)

- Place: the circle room, main level. Stand within 2.3 m (across the floor) of the bed and face it. The prompt reads "E   get into bed". A person, the ladder or another thing you face more directly can take the prompt instead.
- Key: E or Enter (A on a controller).
- Once in bed, the prompt reads "E   be with them". E or Enter opens the bed menu.

## Preconditions

- No moment is already playing and you are not already in bed.
- You are not up the ladder or beyond the blue door (the bed is not offered there).
- No hearts level, time of day or earlier action is needed.

## Steps (numbered, in order)

### Getting in (`get_into_bed`)

1. Any small talk in progress is cut off. The moment starts: walking is off and the camera is scripted.
2. The screen fades to dark (about 0.75 s).
3. Behind the dark: your standing spot and facing are remembered. The made-up bed linen appears and the day covers are hidden. If you were sitting, you are quietly unseated.
4. Both companions are taken from wherever they are and laid in bed at once, in fixed poses taken from the web room. Elenwë is on your right, Juniper on your left. Elenwë's knees are bent up a little so she fits.
5. Each puts the hand of her upper arm on the quilt over you (see "The hands"). Any "stay close to me" request is cancelled.
6. Your head snaps to the pillow, looking down the bed. 0.3 s, then the dark lifts (about 0.75 s).
7. The view eases to its resting aim, and once there it is yours to turn with the mouse (up and down is limited). You cannot walk.
8. No rustle or other sound is played by this function. The background music switches to the "night" piece.

### Bedtime talk (starts straight after, nothing is blocked)

9. One of two "getting in" exchanges is picked at random (two lines each). Lines appear as subtitles with their small voices. The camera does not move.
10. If it runs to the end, one of them (random) adds a line about the bed (`extra.<who>.room.sleep`).
11. Opening the menu or starting anything else cuts this off, and it is not resumed.

### Lying there (idle)

- **The hands.** A looping motion on the quilt. Chest (the default): slowly up and down your chest, one slow wave about every 15 s with a second, faster wave on top. The two are out of step with each other. Tummy: small circles, about 6 s each. Rest: held still over your heart. While one leans up to kiss you, her arm moves down out of the way. The other arm stays under the quilt.
- Their heads stay on the pillow: they blink, move their mouths while talking, and can blush or smile. They do not turn to look at you.
- **Murmurs.** First chance 5 s after getting in, then every 14 to 24 s while nothing else is playing. In order of preference:
  1. If the real clock is between 23:00 and 05:00, you have been in bed more than 70 s and are not tucked in: one "it's very late" line, once per stay (6 s).
  2. Otherwise, if no exchange is running, it may start a two-person exchange. The first is allowed only after a random 70 to 150 s delay (a timer shared with the standing-around exchanges), later ones every 3 to 6 minutes. No repeats in a session; the lower of the two hearts levels must be high enough. A finished exchange is worth a little hearts for both. A pending "she passed on what you typed" remark can take this slot.
  3. Otherwise one of them (random) says a whisper line (5 s).
- **A kiss unasked.** After 120 to 300 s, then every 240 to 540 s, one of them (random) leans up and kisses you. This runs as a blocking moment.

### The bed menu (`bed_menu`)

12. E opens an untitled list at the right of the screen. The subtitle is cleared and small talk stops.
13. After any choice except "Get up", the view eases back to the resting aim, and eyelids, tint and head roll are cleared.

## What the player can choose

Number keys 1 to 9 and 0, or W/S/arrows then E or Enter, or the mouse. Esc closes the menu with nothing done.

| Key | Choice | What happens |
|---|---|---|
| 1 | Kiss Elenwë | She leans up from the pillow and blushes, says "Mm? Oh...", "Come here, then." or "Yes.", the camera moves close to her face and your view rolls toward her, eyes shut, eyelids half closed, rose tint, kiss sound, kiss counted, hearts (worth 3), then a `bedKiss` line. About 6 s plus lines. See [kiss.md](../kiss/README.md) for the standing kiss. |
| 2 | Kiss Juniper | The same, rolled the other way. |
| 3 | Ask them to stroke your chest | Both hands change to the chest motion. One of them (random) says her single `chest` line. No hearts, no camera move, no sound. |
| 4 | Ask for slow circles on your tummy | Same, `tummy`. |
| 5 | Ask them just to hold you | Same, `rest` (hand over your heart). |
| 6 | Ask to be tucked in | Lamps and candles out, lines, lullaby, then "Sleep until morning" or "Stay awake a little longer". See [tuck-in.md](../tuck-in-and-lullaby/README.md). |
| 7 | Ask Elenwë to read to you | A bed opening line and a tale, eyelids drooping, then "Still here", "Barely", "Read me another" or "(say nothing; you are nearly asleep)". The last one leads into sleep. A page is turned as it starts. |
| 8 | Whisper something… | A second list "Whisper to": Elenwë or Juniper. Then a text box (placeholder "Say something to <name> (empty line or Esc to stop)"). You say it, she answers, and the box returns, up to 40 times. The same answering code as standing: the real-world safety card, the memory menu, remembered topics, then keyword replies. |
| 9 | Sleep until morning | See [sleep.md](../sleep-and-morning/README.md). |
| 0 | Get up | See below. |

The choice of hand motion has no timer. It stays until you choose another, including after getting up and back in, for as long as the room stays loaded.

## How it ends or is left (including Esc / interrupting)

### Getting up (`get_up`, menu choice 0 only)

1. The "tucked in" flag is cleared and small talk stops.
2. The screen fades to dark (about 0.75 s).
3. Behind the dark: lamps and candles that a tuck-in put out are restored (not if you have slept since; by morning they stay out). The linen is hidden and the day covers return. Both companions drop their hands and are put straight back in their own spots, with no walk.
4. You are put back where you stood, facing the same way, with the view level. The dark lifts (about 0.6 s). No rustle sound is played here either.

### Esc and interrupting

- **Esc while lying idle:** opens the Settings screen. It does not get you up. On a controller B (sent as a pad Esc) does not open Settings; Start does.
- **Esc in the bed menu or the "Whisper to" list:** closes it; you stay in bed.
- **Esc in the text box:** closes it.
- **E or Enter during a moment:** hurries the current wait or line.
- **Holding Esc 0.8 s during a moment** (kiss, tuck-in, reading, sleep, a reply): the screen dims, "Keep holding Esc to leave" shows, remaining waits and lines are skipped. You stay in bed. The moment's code still runs through, so by reading the code a skipped kiss or sleep is still counted and awarded.
- **The safety card** (from typed text) silences talk and glow, takes the button or Esc after 5 s, and leaves you in bed.
- Other walking keys (F, G, and so on) are ignored by the walker while in bed.
- **Saving:** if the room's state is saved while you are in bed, the standing spot beside the bed is what is kept, not "in bed".

## Variations (who, first time vs later, time of day, hearts level, random branches)

- Who: both are always in bed together. Random picks decide who speaks for the hand requests, the bed remark, murmurs and the unasked kiss.
- First time vs later: nothing in getting in or up depends on it.
- Time of day: only the one late-night line (real clock). Getting in works at any hour.
- Hearts: some whisper and bed-kiss lines are gated to hearts ranges (13 whisper and 2 bed-kiss entries each have a gate). Pet names and a typed name fill into lines. Some exchanges need a minimum level.
- After "Stay awake a little longer" you count as tucked in until sleep or getting up: the late-night line is held back and the "sleepy" exchange becomes eligible. It is also eligible after 240 s in bed, or late at night. The unasked kiss is not held back.
- Hearts awards go through the daily cap (8 points per companion per day; an award of n gives half, rounded up). A level-up line can follow.
- Under self-checks the unasked talk (`ambient`) is off unless a check turns it on, so the bedtime talk, exchanges and late line do not play there.

## Implementation (files and functions)

The chain is [together.gd](../../../godot/CircleRoom/scripts/together.gd) <- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd) <- [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd) <- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd).

- `together.gd`: `get_into_bed`, `get_up`, `_curtain`, `bed_rest`, `bed_eye`, `bed_look`, `_bed_things`, `caress`, `quilt_y`, `bed_menu`, `bed_kiss_from`, `lights_out`, `lights_back`, `tuck_in`, `sleep`, `read_aloud`, `type_to`, `_input`, `_watch_leave`, `leave_moment`, `_process` (timers for murmur and kiss).
- `together_chatter.gd` (these run on top of or instead of the above): `get_into_bed`, `_bedtime_talk`, `get_up`, `bed_murmur` (replaces the base one entirely), `murmur`, `duet`, `duets`, `apt`, `play_duet`, `bed_kiss_from`, `read_aloud`, `tuck_in`, `tuck_extra`.
- `together_more.gd`: `sleep` and `tuck_in` add memory notes. `together_words.gd`: `fond`, `pick` (hearts gates), `fill`, `answer`, `heard`, `memory_menu`, `sleep`.
- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `_look` (the "bed" target), `use`, `occupied`, `_unhandled_input` (turning your head), `_directed`.
- [circle_walk.gd](../../../godot/CircleRoom/scripts/circle_walk.gd): `scene_take`, `scene_lie`, `scene_home`, `_scene_live` (lean up), `_blink`, `_expression`, `_hands`.
- [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd) `_unhandled_input`; [pad.gd](../../../godot/CircleRoom/scripts/pad.gd); [music.gd](../../../godot/CircleRoom/scripts/music.gd) (night piece); [keep.gd](../../../godot/CircleRoom/scripts/keep.gd) (saved spot).

## Line pools (data file and key; how many entries)

All in [together.json](../../../godot/CircleRoom/data/together.json). Counts are Elenwë / Juniper.

| Key | Entries | Use |
|---|---|---|
| `duo.bedtime.gettingIn` | 2 exchanges of 2 lines | on getting in |
| `extra.<who>.room.sleep` | 4 / 4 | after that exchange |
| `say.<who>.whisper` | 37 / 34 | idle murmurs, e.g. "Listen to the rain on the roof. We'll be asleep in a minute." (part of a longer Elenwë list) |
| `keep.late.<who>` | 1 / 1 | the late-night line |
| `duo.banter` with `when` any / bed / sleepy / afterKiss | 13 / 2 / 1 / 1 | exchanges in bed |
| `say.<who>.chest`, `.tummy`, `.rest` | 1 each | hand requests |
| `say.<who>.bedKiss` | 8 / 5 | after a bed kiss; the three lead-ins are written in the code |
| `read.bed` (shared, not per companion) | 3 | opening line for reading in bed; the rest comes from `read.*` and `tales` |

`data.bed` is not lines: eye position, look direction, facing, 615 covers to hide and the quilt height grid. Lying poses are `poses.<who>.lie`. Tuck-in and sleep pools are in their own documents.

## Checks that cover it

None was run for this document.

- [bed_check.gd](../../../godot/CircleRoom/scripts/bed_check.gd) (`--bedtest`, `--camtest`): bed prompt; getting in finishes, you are in bed and linen shows; both heads within 1.2 m of your pillow view and low; kiss, chest, tummy, tuck-in, read, sleep and get up each finish; you are up, linen gone, both back home. Camera run (also uses rest and whisper): the camera never jumps or snaps round, stays within 0.9 m of the pillow, the view stays where you turned it, and getting up stands you where you were.
- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd): `bed` (in, menu, tuck-in, up play through); the menu check (bed menu fits on screen, every row visible); `kissframe` (bed kiss eyelids and framing); the waltz section also checks tuck-in and sleep put lights out and that getting up relights what was lit.
- [dialogue_check.gd](../../../godot/CircleRoom/scripts/dialogue_check.gd): bed exchanges only come from bed-suitable kinds; something is said as you get in; the tuck-in stages say something.
- [triggers_check.gd](../../../godot/CircleRoom/scripts/triggers_check.gd): bed prompt, E gets you in, a line about the bed is heard.
- [clip_check.gd](../../../godot/CircleRoom/scripts/clip_check.gd) `do_bed`: clipping measured in bed with each hand motion, kisses, looking about, tuck-in, reading, sleep, getting up.
- [spin_check.gd](../../../godot/CircleRoom/scripts/spin_check.gd): runs each bed choice as a moment.
- [extras_check.gd](../../../godot/CircleRoom/scripts/extras_check.gd): the bed has its own music; in bed the spot beside it is saved.
- None found that asserts the idle murmur timing, the late-night line, the unasked kiss, where the stroking hand actually goes, or that the chosen motion changes.

## Differences from the web version

Compared: `settle`, `caress`, `bedKiss`, `tuckIn`, `sleep` (briefly), `bedMenu` and `bedMind` in [playable.html](../../../web/bedroom/playable.html). `companions.js`, `web/shared/companions/*.json` and the other web pages were not compared in detail.

- Same: the ten menu choices and their order.
- Web plays a cloth rustle when you get into or out of bed. Godot's two functions play none.
- Web hands change motion by themselves every 20 to 38 s (mostly chest), and a requested motion holds 70 to 120 s. Godot never changes it by itself.
- Web hands also turn and tilt to follow the forearm and quilt slope. Godot uses one fixed finger direction per side.
- Web stops the unasked-kiss timer while you are tucked in and spaces murmurs 1.8 times further apart. Godot does neither.
- Web murmur gaps are 12 to 24 s and the two take turns; Godot uses 14 to 24 s and picks at random.
- Web bed kiss closes your eyelids much further (0.82, Godot 0.5) and comes slightly closer (0.17 m, Godot 0.22 m).
- Web can be told to get up in the middle of a moment and winds it up first. Godot can only skip the moment (hold Esc), then you choose "Get up".
- The "getting in" exchange was not found in `playable.html`; the Godot script's header says it was ported from the shared companion data.
- Web resets its bed kiss and murmur timers after sleeping; Godot's `sleep` does not.

## Unfinished, suspect or unverified

- Hold Esc during a reply in "Whisper something…" (or the standing "Say something…"): `type_to` does not check that you are leaving, so by the code the text box comes back over a dimmed screen until Esc is pressed again.
- No rustle on getting in or up, although the web has one. It may be an omission.
- The unasked kiss can still come after "Stay awake a little longer".
- One keyword reply for a typed question has Elenwë say to ask again "when we're in bed", which can be said while you are in bed.
- The base `bed_murmur` in `together.gd` never runs, because `together_chatter.gd` replaces it.
- Not verified: controller hold-to-leave with B, how the lying poses and hands look, and whether the hour or weather keys work while in bed.
