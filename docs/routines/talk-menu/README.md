# Talking to a companion (the main menu)

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

This covers `talk_to` in the tower circle room with Elenwë or Juniper. Each sub-action (chat, flirt, hold, kiss, pat, dance, typing, reading, tea leaves, stars, bottle, gifts, stories, memory menu) is only summarised here and belongs to its own routine doc in this folder.

## How it starts (place, key, menu choice)

- Place: the tower circle room, on foot.
- Look at her from within 1.6 m (measured across the floor, so sitting or kneeling does not matter). The prompt reads `E   talk to <name>      F   ask her over` (or `send her back` if she is coming or waiting with you).
- Press E or Enter (pad: A). `walker.use()` calls `together.talk_to(name)`.
- F and G (ask her over, run-up hug) are separate routines, not this menu.

## Preconditions

- No other moment is playing (`busy` false) and you are not in bed (`in_bed` false).
- She is the current look target. A closer or better-aimed object can take the target instead.
- Nothing about hearts, hour or weather is required.

## Steps

1. `together_chatter.talk_to` cuts off any unprompted remark and counts how many talks in a row have been with her (used for the jealousy line, step 9).
2. The moment begins (`busy` true). You cannot walk or mouse-look; the scene aims your view.
3. If she is away from her own spot (walking, strolling, waiting by you), she is taken over and eased into a standing pose where she is, facing you (0.4 s). If she is in her own spot, she stays as she was, seated or not.
4. The view stays where you stand and turns smoothly to her eyes.
5. Greeting: the first time you open her menu since the room was loaded, she says one `hello` line.
6. The menu opens: a dark rounded panel on the right, titled with her name, the mouse pointer freed. See below.
7. You choose; the sub-action plays; the view returns to her eyes and the menu opens again. This repeats until you leave.
8. When it ends, anyone left in a directed pose who has not been asked to stay close is released and walks home from where she stands, going round you. Then `_end` clears hand poses, head tilts, kiss, closed-eye, wink, pout and wide faces, the glow, closed lids and camera roll, and pushes you clear of furniture.
9. Jealousy line: on the third or later talk in a row with the same companion, once per load of the room, the other one then murmurs a warm "go and be with her" line. It is not a menu moment, so you are free to walk. It is off during self-checks unless a check turns it on.

How any spoken line behaves (`line`):
- The words show as `Name:  text` low on the screen for about 1.2 s plus 0.045 s per character. Her mouth moves for about 0.05 s per character (never longer than the line).
- Her small synthesised voice plays (`voice.gd`). `subtitles.gd` boxes the line and may move it off a face.
- E or Enter hurries it.
- `{pet}` becomes a pet name for your heart level; `{you}` becomes your own name if you gave one, otherwise the pet name.
- Your own words show above hers as `you:  ...` for up to 2.4 s.

Hearts (`fond`, the `together_words.gd` version): her cheeks blush (fading by itself), a ♥ floats up from her head for 1.6 s, and the hearts display at top left updates and saves. Points gained are half the moment's value rounded up, capped at 8 per companion per real day. On reaching a new heart she says that level's `upline` line. The menu itself and the greeting give no points.

## What the player can choose

First page (title: her name):

| Key | Entry | What happens (summary) | Menu afterwards |
|---|---|---|---|
| 1 | Talk a while | `chat`: a topic, often with your reply choices | reopens |
| 2 | Flirt with her | `flirt`: your line, blush, sometimes a wink or pout, her answer (worth 2) | reopens |
| 3 | Hold her | `hug`: she comes close, arms to your shoulders, glow and heartbeat (worth 3) | reopens |
| 4 | Kiss her | `kiss`: close-up, eyes close, glow; the other may remark (worth 8 first time, 4 after) | reopens |
| 5 | Pat her head | `pat`: three gentle pats (worth 2) | reopens |
| 6 | Dance with her | `dance`: about 14 s turn with the music box, then she spins (worth 4) | reopens |
| 7 | Do something together… | second page, below | reopens |
| 8 | Stay close to me / You can go back | follow toggle, below | reopens / ends |
| 9 | Say something… | `type_to`: a text box, repeated until an empty line or Esc | reopens |
| 0 | That's all for now | ends. She says nothing. | ends |

Controls: number keys, W/S or Up/Down plus E/Enter, or mouse hover and click. Esc answers "nothing". On a pad, D-pad or stick moves, A picks, B is Esc; "Say something…" is marked as needing a keyboard.

Follow:
- "Stay close to me": sets follow, she says her `followYes` line, walks to about 0.9 m from you, and the menu reopens with the entry now reading "You can go back".
- While no moment is playing, a follower who has finished walking and is more than 1.55 m away walks to a clear spot about 0.95 m from you.
- "You can go back": clears follow, she says `followNo`, walks home, and the talk ends.
- Both companions can follow at once. Getting into bed clears it. It is not saved.

Second page (title "Together", `together_more.gd`):

| Talking to Juniper | Talking to Elenwë |
|---|---|
| Have her read your tea leaves | Ask her to read to you |
| Give her the violet (only while you carry one) | Give her the silver hairpin (once picked up), or Ask after her hairpin (once given) |
| Ask her for a story | Ask her to read your leaves |
| Look at the stars together | Look at the stars together |
| Spin the bottle, all three of us | Spin the bottle, all three of us |
| What you remember about me… | What you remember about me… |
| Never mind | Never mind |

Choosing anything, "Never mind" or Esc returns to the first page once it finishes, spin the bottle included. The violet and hairpin are picked up in the room with E before talking; picking one up is not part of this menu.

## How it ends or is left

- Normal end: "That's all for now", Esc on the first page, or "You can go back".
- The loop also ends if a sub-action put you in bed. No path from this menu appears to do that.
- Tap Esc on a submenu: answers "nothing" for that menu only. In the text box it submits an empty line.
- Tap Esc during a line or action: swallowed. It does not open settings. After 0.15 s of holding, "Keep holding Esc to leave..." appears.
- Hold Esc 0.8 s while busy (`_watch_leave`, `leave_moment`): the screen dims, lines and waits finish at once, later menus answer "bye" or "stop" if they have one and otherwise "nothing", and the talk ends. The sub-action still runs to its own end, so hearts and saved flags can still be awarded.
- A tap on the first page closes the talk at once, so no hold is needed there.
- Settings: Esc cannot open it during a talk. The pad's Start can, and the moment carries on behind it. F11 (full screen) works. M (mute) is swallowed.
- Safety message: if typed text matches the crisis pattern, play stops and a plain card appears that cannot be closed for 5 s, then closes only by its button or Esc.

Who goes home: both companions are checked at the end. Anyone in a directed ("scene") mode without follow walks home. A follower stays standing where she is. A companion who was waiting with you (after F) and was talked to is also sent home at once, not left to linger.

## Variations

- Who: separate line pools; the follow lines mention Elenwë's window and Juniper's kettle; the second page differs as above. Hold tilts to opposite sides, and kiss and hold framing differ for height.
- First time vs later: `hello` once per companion per room load. The first "Talk a while" per load is always the opening "how was your day" topic. The first kiss ever (saved) has its own lines and worth.
- Hearts: gate which lines `pick` may choose, set pet names, and trigger `upline` lines.
- Time of day and weather: no effect on this menu itself. Some sub-actions use them.
- Random: lines are drawn without repeats until a pool is used up; flirt has a 35% wink chance, else a 30% pout chance.

## Implementation

The room creates [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd), which extends [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd), then [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd), then [together.gd](../../../godot/CircleRoom/scripts/together.gd).

- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `_look`, `words`, `use`, `occupied`, `_directed`.
- `together.gd`: `talk_to` (the loop), `choose`, `_input`, `_watch_leave`, `leave_moment`, `show_safety`, `line`, `you`, `come`, `_begin`, `_end`, `_process` (follow), `flirt`, `hug`, `kiss`, `pat`, `dance`, `type_to`, `read_aloud`.
- `together_more.gd`: `together_more` (replaces the base version), `chat` (replaces), `stargaze`, `give_hairpin`, `give_violet`, `tea_fortune`, `spin_bottle`.
- `together_words.gd`: `fond`, `gain`, `pick`, `pet`, `fill`, `answer`, `heard`, `memory_menu`.
- `together_chatter.gd`: `talk_to` (wrapper with jealousy), `line` (adds voice), `extra_options`, `extra_choice`, `tell_story`, `elenwe_reading`.
- [circle_walk.gd](../../../godot/CircleRoom/scripts/circle_walk.gd): `away`, `scene_take`, `scene_pose`, `scene_walk`, `scene_release`, `call_over`.
- [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd): `_input`, `_unhandled_input`. [pad.gd](../../../godot/CircleRoom/scripts/pad.gd): button mapping. [subtitles.gd](../../../godot/CircleRoom/scripts/subtitles.gd): line boxes.

## Line pools

Data: [together.json](../../../godot/CircleRoom/data/together.json). Counts are Elenwë / Juniper.

| Key | Entries | Used for |
|---|---|---|
| `say.<who>.hello` | 4 / 4 | greeting (also the "you lingered nearby" murmur) |
| `say.<who>.followYes`, `followNo` | 1 / 1 each | follow toggle. Example: "I get to follow you around? Best job." |
| `extra.<who>.jealous` | 2 / 2 | spoken by the other one |
| `upline.<who>` | 5 / 5 | reaching hearts 1 to 5 |
| `companions.<who>.petNames` | by heart level | `{pet}` |
| `say.<who>.chat` | 24 / 23 | Talk a while |
| `say.<who>.flirt` | 12 / 12 | Flirt |
| `say.<who>.hug`, `pat`, `dance` | 7, 6, 3 each | those actions |
| `say.<who>.bye` | 2 / 2 | no use found in this menu or elsewhere in the Godot scripts |

Typed replies also use the `WORDS` and `ANY` tables in `together.gd` and `complimented.<who>` (6 each).

## Checks that cover it

- [dialogue_check.gd](../../../godot/CircleRoom/scripts/dialogue_check.gd): "the whole menu is there" (first-page labels); "Juniper waves you on, once" (jealousy after three talks with Elenwë).
- [bed_check.gd](../../../godot/CircleRoom/scripts/bed_check.gd): opens each menu; hold, kiss, dance (and pat for Elenwë) through the menu raise love; each "goes back to her corner". Also runs chat, flirt and typing through the menu.
- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd): `menus` asserts every row of both pages can be seen; `--feature=talk` plays a talk through; `leaving` tests tap and hold Esc on greeting, dance, story, stars and bottle (calls those directly, not through `talk_to`).
- [spin_check.gd](../../../godot/CircleRoom/scripts/spin_check.gd): plays "Stay close to me" with Juniper while leading her about, then clears follow itself.
- [extras_check.gd](../../../godot/CircleRoom/scripts/extras_check.gd): on a pad, the typing row says a keyboard is needed and another row can be picked.
- None found that asserts the follower's distance, the "You can go back" path, the greeting being said only once, or F used on a follower.

## Differences from the web version

Compared by searching [playable.html](../../../web/bedroom/playable.html): `talkTo`, `choose`, `moment`, `together`, `teaFortune` (start), the follow and idle code. `web/shared/companions/*.json` was not compared directly; the sub-actions were not compared.

- The first page has the same ten entries. The web labels the follow-off entry "You can go back to your book" (or "kettle"); Godot says "You can go back".
- The web's second page has no "Ask her for a story" or "Ask her to read your leaves".
- In the web, spin the bottle ends the talk; Godot returns to the first page.
- In the web, after "That's all" she lingers about 4 s before going home; Godot releases her at once.
- The web's talk prompt has a range of 2.3; Godot uses 1.6 m. The aiming rules were not compared.
- No jealousy line was found in `playable.html`.
- The web menu uses two columns when long and has a close button; Godot uses one scrolling column.
- Hold-Esc leaving for a standing talk: no equivalent seen in the web code searched, but not exhaustively checked.

## Unfinished, suspect or unverified

- F does not cancel follow. For a follower standing in a directed pose the prompt offers "ask her over", and after "send her back" the follow flag is still set, so `together._process` would fetch her again once she is home and more than 1.55 m from you.
- Leaving or tapping Esc at the hairpin's "Put it in her hair / Lay it in her hand" choice counts as "Lay it in her hand": the gift is given and cannot be undone.
- Tea leaves: `memory.flags.leavesToday` is set and saved but nothing found clears it by day (the memory menu's "forget everything" in `together_words.gd` does not list it either). After the first reading she would always give the "leaves are resting" opening. The web keeps the equivalent for the session only.
- M (mute) does nothing while a menu or moment is up, because `together._input` marks every key handled.
- The jealousy line is commented "once an evening" but is limited per load of the room. Its count is only broken by talking to the other companion, however much time passes.
- Not determined: how a follower behaves when you climb the ladder, go to the kitchen half-level or pass through the blue door.
