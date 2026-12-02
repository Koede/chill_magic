# Kisses in bed

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

All characters are adults. The kisses are affectionate, never sexual.

One function, `bed_kiss_from(who, hers)`, plays both kinds: the kiss you ask for (`hers` false) and the one she gives unprompted (`hers` true).

## How it starts (place, key, menu choice)

**Asked for**
- Place: the circle room. Look at the bed until the prompt reads "E   get into bed", and press E.
- In bed, with nothing playing, the prompt reads "E   be with them". Press E or Enter.
- Menu choice: "Kiss Elenwë" (1) or "Kiss Juniper" (2). Press the number, or move with W/S or the arrows and press E or Enter, or click. On a controller, A stands in for E.

**Unprompted**
- No key. While you lie in bed a hidden timer (`bed_kiss`) runs down. When it passes zero, one of the two (50/50) leans up and kisses you.
- First time after getting in: random 120 to 300 s. After each unprompted kiss: random 240 to 540 s.
- The timer only runs while nothing is playing. An open menu, a story, tucking in, typing or sleeping all pause it. Quiet whispers and the two of them talking do not.
- An asked-for kiss does not reset it. Neither does sleeping, tucking in, or staying awake in the dark.
- Getting into bed again draws a fresh 120 to 300 s.

## Preconditions

- You are in bed and no moment is playing.
- No hearts level, time of day or earlier action is required.

## Steps (numbered, in order)

Before either kiss both of them are lying beside you, each with a hand moving over the quilt. Your view is from the pillow and you can turn your head with the mouse.

Starting state differs: an asked-for kiss comes through `bed_menu`, which marks a moment as playing first. The unprompted one just sets `busy` from the per-frame timer. In both, mouse look and E-to-menu stop, and the camera follows the script.

1. She starts to lean up (`rise_to` 1): chest, upper chest and neck bend toward your eyes, eased in. She blushes (0.8). Her hand on top of the quilt moves down out of the way of your faces. The other woman's hand carries on as before.
2. Asked for only: she says one of "Mm? Oh...", "Come here, then." or "Yes." (held 1.0 s), with her mouth moving and her small synthesised voice. Both women draw from these same three. The unprompted kiss has no words first.
3. The camera leaves the pillow for a point 0.22 m from her mouth on the pillow side, looking between her mouth and eyes (closer to the eyes). The view rolls about 60 degrees (1.05 rad; negative for Elenwë, positive for Juniper), as your head turns on the pillow to meet hers. 1.5 s.
4. Her eyes close and her lips shape the kiss (0.8). Your eyelids come half shut (`KISS_LIDS` 0.5) and a rose tint rises (0.7). 0.95 s.
5. A short synthesised kiss chirp plays (no heartbeat, unlike the standing kiss). Her kiss count goes up by one. Hearts are awarded (worth 3), she blushes, a heart floats up from her head if it is in front of the camera, and the hearts display updates and saves.
6. If that raised her hearts level, her level-up line is spoken here, with the kiss pose still held, and the rest waits for it.
7. The hold continues 1.5 s.
8. Your eyelids open, the tint and roll clear, her lips relax and she begins to lie back. The camera returns to the pillow, looking at her eyes. 0.6 s.
9. Her eyes open and she says a `bedKiss` line (1.2 s plus 0.045 s per character).
10. The view eases back toward the foot of the bed (`bed_rest`), then is yours to turn again. 1.1 s.

Total is roughly 9 to 12 s asked for, 8 to 10 s unprompted, longer with a level-up line. E or Enter during the kiss cuts the current wait or line short, one per press.

**Afterwards**
- Both kinds record "afterKiss". Within 240 s the next chance for the two of them to talk in bed can pick the `kiss-reaction` exchange (needs both at hearts level 1 or more; once per evening; "after..." exchanges are preferred). It starts from the whisper timer (every 14 to 24 s while idle), subject to the duet spacing of its own (first after 70 to 150 s, then 180 to 360 s apart), so it may come late or not at all.

## What the player can choose

- Which of the two to kiss (asked for only). The unprompted kiss cannot be accepted or refused.
- E or Enter to hurry, or hold Esc to leave.
- Nothing else: no menu appears during the kiss. The related bed choices (stroke, tummy circles, hold me, tuck in, read, whisper, sleep, get up) sit in the same menu.

## How it ends or is left (including Esc / interrupting)

- Normal end: you are still in bed, the view rests toward the foot of the bed, and the other timers resume.
- Esc on the open bed menu closes it at once with no kiss.
- A short Esc press during a kiss is swallowed and does nothing. The settings screen does not open from the keyboard here.
- Holding Esc for 0.8 s (`LEAVE_HOLD`) leaves. After 0.15 s a hint "Keep holding Esc to leave..." shows. The remaining waits and lines then collapse to one frame each and the screen fades toward dark until the moment is over. You stay in bed.
- The function does not stop early when left: the kiss chirp still plays, the kiss is still counted and the hearts are still given, even if you left during step 2.
- Cleanup is inside the function itself (lids, tint, roll, her face, her lean). `bed_menu` and `bed_kiss_from` do not call `_end`.
- Controller: B is mapped to a synthetic Esc (`pad.gd`). Whether holding B satisfies the hold-to-leave test was not verified.
- The settings screen can still be opened with the controller's Start button. It does not pause the room, so the bed timer keeps running behind it (it can also be opened by keyboard while you lie idle in bed).
- An unprompted kiss can start over a whisper or a conversation between them: the whisper text is cleared and the conversation breaks off at its next line. That exchange is already marked as heard.

## Variations

- **Who:** asked for, your pick. Unprompted, random each time, so the same one can come twice running. The only differences between them are the roll direction, the hand side, the voice and the `bedKiss` pool.
- **First time vs later:** the bed kiss has no first-time version. It does raise the shared kiss count, so if your very first kiss with her is in bed, the standing and table kisses will then skip her "first kiss" lines.
- **Hearts:** two `bedKiss` lines per woman are gated (one from level 3, one from level 4). The words layer gives half the worth rounded up (2 points here), capped at 8 points per woman per real day; past the cap the kiss plays and counts but adds nothing.
- **Time of day, lamps, tucked in:** no effect on the kiss or its timer. After "Stay awake a little longer" an unprompted kiss can still come with the lamps and candles out.
- **Stroke / tummy / hold choice:** only changes where her hand rests before and after.

## Implementation

Inheritance: `together.gd` <- `together_more.gd` <- `together_words.gd` <- `together_chatter.gd`.

- [together.gd](../../../godot/CircleRoom/scripts/together.gd): `bed_kiss_from` (base sequence), `bed_menu`, `get_into_bed` (first timer), `_process` (countdown, unprompted kiss, whisper timer), `caress` ("low" hand while `rise_to` > 0), `bed_rest`, `face`, `sound`, `wait`, `line`, `choose`, `_input`, `_watch_leave`, `leave_moment`, `KISS_LIDS`, `LEAVE_HOLD`.
- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd): `bed_kiss_from` override (calls the base, then `_did("afterKiss")`), `line` (adds the voice), `get_into_bed`, `_process`, `bed_murmur`, `duet`, `apt`.
- [together_words.gd](../../../godot/CircleRoom/scripts/together_words.gd): `fond`, `gain`, `pick` / `fits` (hearts gates), `fill`.
- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd): no override of the bed kiss or bed menu.
- [circle_walk.gd](../../../godot/CircleRoom/scripts/circle_walk.gd): `_scene_live` (the lean toward your eyes for `scene_lie`), `_blink`, `_expression` (kiss, shut, blush).
- [walker.gd](../../../godot/CircleRoom/scripts/walker.gd): `_directed` (camera position, look, roll, bed prompt), `_unhandled_input`, `use`.

## Line pools

| Source | Entries | Example |
| --- | --- | --- |
| Hard-coded in `bed_kiss_from`, pick key "bk" (before, asked for) | 3, shared | "Come here, then." |
| `data/together.json` `say.elenwe.bedKiss` | 8 (2 gated by hearts) | "Mm. Now sleep." |
| `data/together.json` `say.juniper.bedKiss` | 5 (2 gated by hearts) | "Mwah. Sorry. Not sorry." |
| `data/together.json` `upline.<who>` (only on a new heart) | one per level | not quoted |
| `data/together.json` `duo.banter`, id `kiss-reaction` | 1 exchange, 5 lines | "Juniper." |

## Checks that cover it

None of these was run for this document.

- [bed_check.gd](../../../godot/CircleRoom/scripts/bed_check.gd) (`--bedtest`): plays "ke" and "kj" through the real menu, including a quick-succession camera run. Asserts each moment finishes, and over the whole run that the camera never jumps (under 4.0 m/s), never snaps round (under 6.0 rad/s) and stays within 0.9 m of the pillow, and that the view stays where you turn it. No assertion specific to the kiss's hearts, count or lines.
- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd) `kiss_framing` (feature `kissframe`): for each woman, in bed among other kinds, asserts your eyelids only half close (peak between 0.4 and 0.56) and her closed eyes sit in the open strip.
- [spin_check.gd](../../../godot/CircleRoom/scripts/spin_check.gd) (`--spintest`): plays `bed_ke` and `bed_kj` while watching for spinning bones or figures.
- [clip_check.gd](../../../godot/CircleRoom/scripts/clip_check.gd) `do_bed`: plays "bed kiss <who>" under the clipping meter. Its exact pass limits were not read.
- [dialogue_check.gd](../../../godot/CircleRoom/scripts/dialogue_check.gd): asserts an "afterKiss" exchange is offered after a kiss was recorded (set by hand, not through a kiss) and that bed talk is limited to bed-suitable exchanges.
- [extras_check.gd](../../../godot/CircleRoom/scripts/extras_check.gd) sets `bed_kiss = 999` to keep the unprompted kiss out of its way.
- **The unprompted kiss and its timer: no check found** in the `*_check.gd` files. `scripts/godot` holds runners for these checks, no assertions of its own for this routine.

## Differences from the web version

Compared: `bedKiss`, `caress`, `bedMenu`, `bedMind`, `tuckIn`, `sleep`, `moment`, `fond`, `smooch` and the bed entry in `web/bedroom/playable.html`; the `bedKiss` pools in `web/shared/companions/elenwe.json` and `juniper.json`.

- Same: menu entries, the three before-lines, the order of the sequence and its waits, roll size and direction, worth 3, first timer 120 to 300 s, repeat 240 to 540 s.
- Eyelids: web 0.82, Godot 0.5. Tint: web 0.9, Godot 0.7.
- Camera: web sits 0.17 m from her mouth and looks 2 cm above it; Godot 0.22 m, looking toward her eyes.
- While tucked in, the web pauses the kiss timer. Godot does not.
- After sleeping, the web draws a new 240 to 540 s. Godot keeps what was left.
- Leaving: the web function returns early if you are leaving (at the start and after the first wait), so no kiss is counted; and leaving the bed mid-moment leads to getting up. Godot completes and counts the kiss and you stay in bed.
- Level-up line: the web queues it for the idle bed loop after the kiss. Godot speaks it in the middle of the kiss.
- Hand: the web `caress` has no "low" position for the kisser; the web hands also drift between chest, tummy and rest every 20 to 38 s, which was not seen in Godot's bed code.
- Pools: the pack's `bedKiss` lines (5 each) are merged into Godot's pools with their hearts gates.
- Not compared: the web's lean-up and face animation in detail, voice and "soft" line styling, the web hearts arithmetic, `classic.html`.

## Unfinished, suspect or unverified

- A level-up line lands inside the kiss (step 6): her mouth tries to talk while shaped for a kiss, 0.22 m from the camera, with your eyes half shut. How it looks was not verified.
- The kiss timer ignores being tucked in and is not redrawn after sleeping, so a kiss could follow the morning lines almost at once or arrive in the dark right after the lullaby. Both differ from the web.
- Holding Esc still counts the kiss and gives hearts.
- Some after-lines describe another kiss than the one shown ("A kiss on the brow. Purely medicinal.", "Kiss on the nose! Boop."); the animation is always the same. The lines come from the shared pack.
- The `kiss-reaction` exchange is scripted with Juniper as the onlooker ("Did she just..."), but nothing records who kissed, so it can play after Juniper's own kiss.
- The unprompted kiss does not go through `_begin`, so `left_early` is not reset at its start. No visible effect was found.
- The unprompted kiss takes the camera from wherever you had turned it, with no warning.
- Nothing here was watched in the running game: clipping, framing and timing feel are unverified.
