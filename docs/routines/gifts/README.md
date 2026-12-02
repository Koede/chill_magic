# Gifts: the silver hairpin and the violet

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

Two small gifts in the circle room: Elenwë's lost silver hairpin (given once) and a violet from the jar (for Juniper, repeatable).

## How it starts (place, key, menu choice)

**Picking up** (circle room, on the main floor): look squarely at the item and press **E**.

| Item | Spot (x, y, z) | Reach | Prompt |
|---|---|---|---|
| Hairpin (on the pillow) | -2.71, 0.8, 1.365 | 2.6 m | "E pick up the hairpin" |
| Violet (jar) | -2.95, 1.4, 1.65 | 3.3 m | "E pick a violet from the jar" |

**Giving**: E on a companion, then **Do something together…**, then:
- Juniper: **Give her the violet** (listed second, only while you hold one).
- Elenwë: **Give her the silver hairpin** (after pick-up), or **Ask after her hairpin** (after it has been given).

## Preconditions

- Hairpin pick-up: flag `pin` not set. Violet pick-up: you are not already holding one.
- You must be aiming within a tight cone (view dot above 0.965, about 15 degrees). Nothing is offered from up on the gallery. A companion within 1.6 m who is more nearly in line can take the prompt instead; so can a furniture part. The extra "hands" prompts never outrank a gift that is the current target.
- Giving needs the talk menu, so you are not in bed and no other moment is running. No hearts level, time of day or room state is required.

## Steps

### Picking up
1. **Hairpin**: flag `pin` is set and saved, the hairpin meshes are hidden, and your subtitle reads the `pinFound` line. No sound.
2. **Violet**: you are now holding it (a true/false value only), and your subtitle reads one of the two `vioFound` lines. No sound, no change to the jar, nothing shown in your hand.
3. About 2.8 s later, if no moment has started and small talk is on, the owner remarks from where she is (Elenwë for the hairpin, Juniper for the violet), from `touchedHairpin` / `touchedViolet`.

Line timing, used below: her line stays about 1.2 s plus 0.045 s per character; yours at most 2.4 s. E or Enter hurries the current wait.

### Giving the hairpin (first time)
1. Elenwë gets up, walks to about 0.6 m from you (14 s limit, then she is placed there) and stands facing you. The camera turns to her eyes. 0.45 s pause.
2. You: "(You hold out the silver hairpin with the little wren on it.)"
3. Wide eyes and blush. 0.7 s. She says one of the two `pin` lines. Eyes return to normal.
4. You: "It was on my pillow."
5. Pout (0.7) and head tilt; she says `pinWhere`. Both reset.
6. Untitled choice: **Put it in her hair for her** / **Lay it in her hand**.
7. Hair: you say "Hold still. Let me." The camera aims 7 cm above her eyes, she nods her head forward and shuts her eyes for 1.7 s, lifts her head, 0.5 s, opens her eyes, says `pinHair`. Hearts worth 12.
8. Hand: she says `pinHand`. Hearts worth 10.
9. Flag `pinGiven` is saved, the heartbeat sound plays, she says `pinAfter`.

No pin is moved into her hair or hand: the gift is words, face, head and camera only.

### Ask after her hairpin (later)
She comes to you the same way, blushes (0.6) and says one of three `pinAgain` lines. No hearts, no choice.

### Giving the violet
1. Juniper comes to 0.6 m, as above. The violet leaves your possession.
2. You: "(You hold out the violet.)" Wide eyes and blush, 0.7 s, eyes back.
3. First time: one of two `vio` lines, hearts worth 10, then `vioAfter`; flag `violetGiven` saved.
4. Later times: one of three `vioAgain` lines, hearts worth 4.

No gift-specific sound, no flower on her.

### Hearts
"Worth" is not points added. The running `fond` (together_words.gd) adds half, rounded up (12 gives 6, 10 gives 5, 4 gives 2), limited to 8 points per companion per day. It blushes her, floats a heart and, if a new heart level is reached, speaks that level's `upline` line at once (for the hairpin, before `pinAfter`).

### Afterwards
The talk menu returns. The act is noted as `afterGift`, which for 240 s (out of bed) lets the pair have the `gift-reaction` exchange; "after" exchanges are preferred when one is next due (exchanges are spaced minutes apart, so it may not happen). The gifts are not passed to `noted()`, and the greeting "recall" lines have no gift entry, so neither is mentioned at the next visit.

## What the player can choose

- Whether and when to pick each item up and give it.
- Hairpin: in her hair, or in her hand.
- Violet: no choice once offered.

## How it ends or is left (including Esc / interrupting)

- Normal end: back in the talk menu; "That's all for now" releases her to her own corner unless she was asked to stay close.
- **Tap Esc on the hairpin choice** (the pad's back button is mapped to Esc): counts as **Lay it in her hand**. You cannot back out; the gift completes.
- **Esc on the menus before** (talk menu, "Together" page) cancels harmlessly.
- Esc tapped while lines are running is swallowed. **Holding Esc 0.8 s** leaves the moment: remaining lines, waits and walking are skipped, but the code still runs to the end. The hairpin takes the "hand" branch, hearts are awarded, `pinGiven` is saved; the violet is used up, hearts awarded, and `violetGiven` saved on a first gift. This holds even if you hold Esc while she is still walking over.
- The settings screen does not open from a tap of Esc during the moment (the pad's Start button is handled separately and does open it; what a running gift does under it was not traced).

## Saved flags and state

| What | Where | Notes |
|---|---|---|
| `flags.pin` | user://together.json | hairpin picked up; hides it on later visits |
| `flags.pinGiven` | user://together.json | switches the menu to "Ask after her hairpin" |
| `flags.violetGiven` | user://together.json | selects `vioAgain` and the smaller reward |
| violet in hand | user://room.cfg, section `circle`, key `violet` | written by keep.gd every 10 s and on leaving or closing; restored on entering the circle room |

"Forget everything" (the running `forget("all")` in together_words.gd) resets hearts and much else but does **not** erase `pin`, `pinGiven` or `violetGiven`. The older `memory_menu` in together_more.gd, which wiped all flags and showed the hairpin again, is overridden and never runs. While a self-check runs, neither file is read or written.

## Variations

- Hairpin: first give versus asking after. Two random choices of opening line.
- Violet: first give versus repeats. You can pick a new violet straight after giving one; repeats earn until the daily cap.
- Lines are picked without repeating until a pool is used up. None of the gift or pick-up lines is gated by hearts. `{pet}` is filled with her pet name for your level.
- Time of day and weather: no effect.

## Implementation

- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd): `HAIRPIN_AT`, `VIOLET_AT`, `setup` (finds and hides hairpin meshes by position), `together_more` (menu), `things`, `take`, `give_hairpin`, `give_violet`.
- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd) (the class that runs; extends together_words.gd, then together_more.gd, then together.gd): overrides `take` (delayed remark), `give_hairpin` / `give_violet` (`_did("afterGift")`), `line` (voice), `apt`, `duet`.
- [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd): `fond`, `gain`, `pick`, `fits`, `forget`, `memory_menu`.
- [together.gd](../../../godot/CircleRoom/scripts/together.gd): `talk_to`, `come`, `line`, `you`, `choose`, `wait`, `_input`, `leave_moment`, `_watch_leave`.
- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `_look`, `words`, `use`. [room_things.gd](../../../godot/CircleRoom/scripts/room_things.gd): `pick`, `_other_score`.
- [keep.gd](../../../godot/CircleRoom/scripts/keep.gd): `snapshot`, `restore`. [pad.gd](../../../godot/CircleRoom/scripts/pad.gd): pad button mapping.

## Line pools

[data/together.json](../../../godot/CircleRoom/data/together.json):

| Key | Entries |
|---|---|
| `gift.pinFound` | 1 |
| `gift.pin` | 2 |
| `gift.pinWhere` | 1 |
| `gift.pinHair` / `gift.pinHand` / `gift.pinAfter` | 1 each |
| `gift.pinAgain` | 3 |
| `gift.vioFound` / `gift.vio` | 2 each |
| `gift.vioAfter` | 1 |
| `gift.vioAgain` | 3 |
| `extra.elenwe.reactions.touchedHairpin` | 2 |
| `extra.juniper.reactions.touchedViolet` | 2 |
| `duo.banter` with `when: afterGift` | 1 exchange (`gift-reaction`) |

Example (`vioFound`): "One violet, still cool from the windowsill."

## Checks that cover it

- [more_check.gd](../../../godot/CircleRoom/scripts/more_check.gd) (`--moretest`): both pick-up prompts appear (target only; the number of hairpin meshes is printed, not asserted); after giving, `pinGiven` is set and Elenwë's hearts rose; the violet is gone and Juniper's hearts rose.
- [dialogue_check.gd](../../../godot/CircleRoom/scripts/dialogue_check.gd) (`--dialoguetest`): Juniper remarks when the violet is picked.
- [extras_check.gd](../../../godot/CircleRoom/scripts/extras_check.gd) (`--settingstest`): the held violet survives a keep.gd snapshot and restore. Its menu section sets `pin` and the violet and checks that the second page's rows are all visible.
- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd) (`--feature=gifts`): takes every available thing; its "picking up" result is always a pass. Its `menus` helper also sets `pin` and the violet.
- [spin_check.gd](../../../godot/CircleRoom/scripts/spin_check.gd) (`--spintest`): plays both gifts while watching for spinning bones.
- [clip_check.gd](../../../godot/CircleRoom/scripts/clip_check.gd) (`--cliptest --clip=read`): plays both gifts while measuring clipping.
- None found for: Ask after her hairpin, repeat violets, the "hand" branch asserted on its own, Esc during a gift, the hairpin actually disappearing, or the saved flags across a restart.

## Differences from the web version

Compared: `web/bedroom/playable.html` (gift section, menu, `things`, duet and forget code), search hits in `web/bedroom/classic.html`, and the `touchedHairpin` / `touchedViolet` entries in `web/shared/companions/`.

- Gift lines in the `GIFT` table match the Godot pools; menu wording matches.
- Violet, first time: the web then asks **All day / Maybe a little**, with a reply to each ("All day" gives 2 more). Godot has no such choice, and the two reply lines are not in the Godot gift code.
- Violet rewards as passed to `fond`: web 8 first and 1 on repeats; Godot 10 and 4. Hairpin 12 / 10 in both.
- Web has more acting: head tilts, a "ruffle" and cloth or clink sounds during gifts, and a sound on each pick-up (clink for the hairpin, cloth for the violet). Godot has none of these.
- Web does not make a companion come if she is already seated close by, refuses if she is lying down, and sends her back afterwards. Godot always calls her to stand by you.
- Web flag for the violet is `violets`; Godot's is `violetGiven` (separate saves).
- No saving of the held violet was found in `playable.html`.
- No use of the `touchedHairpin` / `touchedViolet` reactions was found in `playable.html`.
- `classic.html` offers the hairpin only with the bed out; `playable.html` always. The violet jar position and prompt cone were not compared numerically. `web/bedroom/companions.js`, `web/elenwes-room/room.js` and `web/tower/` were not compared for behaviour.

## Unfinished, suspect or unverified

- The pick-up remarks contradict the gift. Elenwë says you may keep the hairpin, it is yours now; offering it then plays lines where she is surprised and asks where it was. Juniper, on pick-up, speaks as if already given the violet and putting it in her hair, while you still hold it.
- Holding or tapping Esc cannot cancel a gift: it completes with the "hand" reward (see above).
- "Forget everything" leaves the three gift flags, so the hairpin stays gone and Elenwë still "remembers" it with hearts reset. The web code also leaves them.
- The missing violet follow-up choice looks like an incomplete port.
- Nothing visible changes hands: no violet behind Juniper's ear, no pin on Elenwë, though lines refer to both.
- Not verified in game: that the hairpin meshes are found and hidden (matched by position within 7 cm and size under 0.25 m, before mesh_fix.gd runs), that a violet jar is visibly at `VIOLET_AT`, and how easy either prompt is to hit.
