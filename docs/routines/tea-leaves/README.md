# Tea leaves (Juniper reads, and Elenwë reads from her cards)

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

These are two separate routines that share a theme: Juniper reads your cup (`tea_fortune`), and Elenwë gives a shorter reading (`elenwe_reading`).

## How it starts (place, key, menu choice)

1. In the circle room, look at the companion until she is the target and press E.
2. In her talk menu, pick **Do something together…**.
3. On the second menu ("Together"):
   - Juniper: **Have her read your tea leaves**.
   - Elenwë: **Ask her to read your leaves**.

Menus take the number keys, W/S or the arrows with E or Enter, or a mouse click. No other caller of either function was found outside the check scripts. The bed menu has no leaves option, and no tea-table object starts it.

## Preconditions

- You are not in bed and no other scripted moment is running.
- No heart level, tea brewed, time of day or item is required. You do not need to have poured or drunk any tea.
- Juniper keeps a flag, `leavesToday`, that changes her reading once it is set (see Variations). Elenwë has no limit.

## Steps

Spoken lines stay up for about 1.2 s plus 0.045 s per character, with a small synthesised voice and a moving mouth. Your own lines stay up for 0.7 s plus 0.03 s per character (2.4 s at most) and have no voice. E or Enter hurries the current wait.

Before either routine, the talk menu may have her say a hello line (first talk with her this session).

### Juniper

1. She gets up and walks to a clear spot about 0.66 m from you (the walk is capped at 14 s, then she is placed there), turns to you and stands. The camera looks at her eyes. About 0.45 s pause.
2. First reading: she says one `ask` line. If `leavesToday` is already set: she pouts, says a `rest` line, and a menu with no title offers **Please? One more** or **All right, later**.
   - Later (or Esc): she says a `later` line and the routine ends with no card and no hearts.
   - One more: you say "Please? Just one more." and she says a `relent` line.
3. You: "(You hand her your cup.)"
4. A small cream cup with dark tea appears and both her hands hold it in front of her. She looks slightly down. The camera looks between the cup and her eyes.
5. The cup swirls in a small circle while her head tilts side to side three times (0.55 s each, about 1.7 s).
6. She says a `swirl` line, with the cup still swirling. The swirl then stops. 0.5 s.
7. Her eyes go wide and her head dips further for 0.9 s.
8. One of 40 fortunes is picked, never the same one as the last stored one. The flags `leaf` and `leavesToday` are set now.
9. A card opens as a menu panel: "Read in your cup by Juniper Wren, tea mage", the symbol and name, the fortune text, and one button, **Put the card down**. It waits for you.
10. Camera back to her eyes. On a `flirt` fortune she blushes. She says the fortune's spoken line.
11. Hearts: first reading is worth 3 (2 points), a repeat is worth 1 (1 point). She blushes, a heart floats up, and a new heart level adds that level's line.
12. The cup disappears, her hands drop, and "tea" is noted as the last thing you did.
13. Follow-up, one at most:
    - `out` fortune (one that sends you to do something outside) on a first reading: Juniper adds one of two fixed lines about wanting good things for you out there.
    - Otherwise, 35% chance: the camera turns to Elenwë's eyes and Elenwë says a `fortuneAside` line from wherever she is (she is not called over).

No sound effects are played by this routine itself (no cup clink, no paper).

### Elenwë

1. She walks to about 0.66 m from you, as above.
2. You: "(You hand her your cup.)" No cup is shown and she holds nothing.
3. A light blush (0.4).
4. A card: "Read in your cup by Elenwë", symbol, name, text, and **Put the card down**. Cards do not repeat until all four have been drawn in this session.
5. Camera on her eyes; she says the card's spoken line.
6. Hearts worth 1 (1 point), floating heart, possible level-up line.

## What the player can choose

- Whether to ask at all (**Never mind** on the Together menu).
- On a repeat with Juniper: one more, or later.
- When to put the card down. There is only one button, so the fortune itself cannot be refused or redrawn.
- E or Enter to hurry lines; hold Esc to leave.

## How it ends or is left

- Normally the talk menu reappears with the same companion. **That's all for now** closes it, and she goes back to her own corner unless asked to stay close.
- After three talks in a row with the same companion, once per session, the other one may murmur a `jealous` line (not specific to this routine).
- Esc tapped while a menu or card is open answers it with nothing: on the Together menu nothing happens, on "One more" it counts as later, on a card it just puts the card down and the routine carries on.
- Holding Esc for 0.8 s leaves the whole moment (a hint reads "Keep holding Esc to leave" and the screen dims). Waits, lines and walks are skipped and menus answer themselves. The talk menu answers "bye" and everything is reset.
- Leaving early does not cancel the routine's results. Past the repeat question, Juniper's reading still stores a fortune, sets `leavesToday`, gives hearts and notes "tea", even if you never saw the card. Elenwë's still gives hearts.
- While the moment or a menu is up, the room swallows Esc, so the settings screen does not open.
- A typed line that triggers the real-world safety card cannot happen inside these two routines (they have no text entry).

## Variations

- **First vs later (Juniper):** keyed on `memory.flags.leavesToday`. Despite the name, no code was found that clears it on a new day, a new visit or sleeping, and neither "forget" path in the running code erases it. It is saved with her memory, so after your very first reading every later one, in any session, gets the pout and "One more?" question, is worth less, and never gets the "I mean it" follow-up.
- **Last fortune:** `leaf` is stored so the same one is not drawn twice running. The forget options erase it.
- **Hearts:** change only the pet name filled into `{pet}` / `{you}` (your own name instead, if she knows it) and the level-up line. No leaf line is gated by hearts in the current data. Points are capped at 8 per companion per day.
- **Time of day:** no effect.
- **Random:** all line picks (no repeat until a pool is used up, per session), the fortune, the follow-up line, and the 35% aside.
- **Later echo:** because "tea" is noted, a later greeting can use a recall line about your tea leaves (`recall.tea`, one per companion), if nothing else takes priority (for example a "you slept here" or visit-streak line). Elenwë's own reading is not noted.

## Implementation

- [together.gd](../../../godot/CircleRoom/scripts/together.gd): `talk_to` (talk menu), `come`, `choose` (menus and cards), `line`, `you`, `face`, `_begin`, `_end`, `_input`, `_watch_leave`, `leave_moment`, `fond`, `_float_heart`. Base chain: this, then together_more, then together_words, then together_chatter.
- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd): `together_more` (second menu), `tea_fortune` (main body), `in_hands`, `_props` (the cup), `noted`, `keepsake` (recall line).
- [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd): the running versions of `pick`, `fill`, `pet`, `fond`, `gain`, `forget`, `memory_menu`.
- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd): `extra_options`, `extra_choice`, `elenwe_reading`, `tea_fortune` (wraps the base one and adds the follow-up), `line` (adds the voice), `extra`, `talk_to`.
- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): E on a companion calls `talk_to`.
- [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd): `_unhandled_input` opens settings only if nothing else took the Esc.
- [extract_together_lines.mjs](../../../scripts/godot/extract_together_lines.mjs): builds the line pools from the web page and companion pack.

## Line pools

All in [together.json](../../../godot/CircleRoom/data/together.json).

| Key | Entries | Note |
|---|---|---|
| `leaf.ask` | 6 | e.g. "Gimme your cup! Let's see what the leaves have got for you today." |
| `leaf.swirl` | 7 | |
| `leaf.rest` | 3 | repeat request |
| `leaf.relent` | 5 | |
| `leaf.later` | 2 | |
| `leaf.fortunes` | 40 | each has name `n`, symbol `g`, card text `f`, spoken line `s`; 9 are `flirt`, 11 are `out` |
| `extra.elenwe.fortuneReading` | 4 | The Ladder, The Open Book, The Lantern, The Braid |
| `extra.elenwe.fortuneAside` | 7 | e.g. "I've watched her read leaves for years. She sees what people need to hear. That's a kind of magic too." |
| `extra.juniper.fortuneReading` / `fortuneAside` | 0 | |
| `recall.tea` | 1 per companion | later greeting |

The two `out` follow-up lines are written directly in `together_chatter.gd`, not in data.

## Checks that cover it

- [triggers_check.gd](../../../godot/CircleRoom/scripts/triggers_check.gd) ("Elenwë reads your leaves"): goes through the real talk menu and asserts one of her `fortuneReading` spoken lines was heard.
- [more_check.gd](../../../godot/CircleRoom/scripts/more_check.gd): calls `tea_fortune` directly; asserts it finishes within 60 s and that `flags.leaf` exists afterwards.
- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd) ("tea" section): asserts `tea_fortune` plays through.
- [spin_check.gd](../../../godot/CircleRoom/scripts/spin_check.gd): watches bones for spinning while `tea_fortune` plays; fails if it does not end.
- [clip_check.gd](../../../godot/CircleRoom/scripts/clip_check.gd) (`do_tea`): plays both routines under clipping watch.
- None found for: the repeat / "later" branch, the `leavesToday` reset, the `out` follow-up, the aside, hearts awarded, or leaving early. Checks were not run for this document.

## Differences from the web version

Compared: `teaFortune`, `LEAF`, `EX`, `together` and the pack-merge block in `web/bedroom/playable.html`; key counts in `web/shared/companions/juniper.json` and `elenwe.json`.

- **Repeat limit:** the web counts readings in a page-session variable (`EX.leaves`), so a reload gives a fresh first reading. Godot saves the flag permanently.
- **Elenwë's reading:** no moment for it, or for her aside, was found in `playable.html`. The lines exist in the companion pack; Godot added the routine.
- **Follow-up:** the web has the `out` follow-up but no Elenwë aside.
- **Sound:** the web plays three cup clinks during the swirl and a paper sound with the card. Godot's routine plays neither.
- **Card:** the web uses the paper page (E or a click puts it down); Godot uses the menu panel.
- **Staging:** the web leaves her where she is if she is already seated near you; Godot always calls `come`. Distances and cup offsets differ slightly, and the web cup is an open shell where Godot's is a solid cylinder with a tea disc.
- **Menu wording:** web "Ask her to read your tea leaves"; Godot "Have her read your tea leaves".
- **Not merged in either:** the pack's `fortuneFrames.after` in `juniper.json` is not added to any pool by the web merge block or the Godot extractor.
- Not compared: `web/bedroom/classic.html`, the "read the tea leaves" cup in `web/charms/room.js`, full fortune text line by line, and voice or timing behaviour.

## Unfinished, suspect or unverified

- `leavesToday` is never cleared, even by "forget everything" (found by searching all scripts: it is only read and set). It is probably meant to reset daily.
- Holding Esc during a reading still grants hearts and uses up the first reading.
- Elenwë's reading has no cup, no hand pose and no limit (only the daily point cap), and is much thinner than Juniper's.
- Elenwë's aside may be spoken from across the room, with the camera swinging to her; how that looks is unverified.
- Both option labels say "your leaves" although no tea needs to have been poured.
- How the cup sits in Juniper's hands, how long her blush lasts after the routine, and how the long card text fits the menu panel were not judged in game.
