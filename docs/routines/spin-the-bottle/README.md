# Spin the bottle

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game.

A three-way game at the tea table: you, Elenwë and Juniper (all adults; fond and flirtatious, never sexual). The bottle picks someone, that person takes a dare or passes, and it repeats until you stop.

## How it starts (place, key, menu choice)

- In the circle room, look at Elenwë or Juniper and press E (talk menu).
- Choose **Do something together...**, then **Spin the bottle, all three of us**. It is on both companions' second page.
- The game is played at the tea table, which the bubble kitchen moves upstairs and turns (`TABLE`, `TURN = 35`). With `--nobubble` it stays at its old spot.
- There is no "look at the bottle and press E" prompt in the Godot port.

## Preconditions

- You are walking, not in bed and not in another moment (`talk_to` returns if `busy` or `in_bed`).
- No hearts level, time of day, weather or item is required. It works from the first visit.
- The tea table need not be up; the game calls it up itself.

## Steps

Spoken lines stay up about 1.2 s plus 0.045 s per character; E or Enter hurries them. "Camera" means your view is steered from your seat.

### Setting up
1. If the tea table is down, it is flipped up. Juniper's opening line appears as a subtitle (first game: she found a bottle in the cushion cupboard; later: she'll clear the table). It is written straight to the subtitle, so it gets no voice or mouth movement.
2. Camera turns to the table. Both companions walk to places round it (wait capped at 10 s). You are moved to your seat at once.
3. Your own body appears cross-legged on your cushion: jumper, trousers and socks, solid and opaque, hands bare, no head.
4. Seats by bearing: Elenwë 85, Juniper 205, you 325 degrees (plus `TURN`). Both drop into the floor (kneeling) pose.
5. The game waits for the table to be fully up. Juniper's subtitle: tea goes on the spare cushion.
6. The table is made ready (about 2 s): the tea tray, with its steam, hops to the spare cushion; the two cushions between the places slide out; then the room's standing bottle is swapped for the game bottle, which lies down in the middle.
7. Camera on Elenwë. First game: she explains the rules, then Juniper adds that if it points at you, they pick. Later games: one line from Elenwë ("I'll mind the rules. Juniper cheats."). The first-game flag is saved here.
8. A one-item menu: **Spin the bottle**.

### Each round
9. Both look at the table. Anyone still holding your hand takes hold again.
10. Who it lands on is drawn by weight: whoever was picked last round weighs 0.3; otherwise 1 + 0.8 per round since last picked (counted up to 4).
11. The bottle turns 3 to 5 or so full turns, easing out, over about 3.7 to 4.4 s, and its neck stops on that person (with a little random error). No sound is played for the spin.
12. After 0.35 s one of the outcomes below plays.

### Outcome: it lands on a companion
13. Camera on her, eyes briefly wide, blush; she says a "land" line.
14. Menu "*Name* takes a dare": one random non-cozy dare, one random cozy dare, **Let *other* choose**, **Pass this one**.
15. If you pick a dare, you say its label and she does it. If the other chooses, it is a 50/50 pick between the two offered: the other says a "picks" line, then reads the dare out.

### The 13 built-in dares (hearts are the amount passed to `fond`)

| Dare | What happens | Hearts |
|---|---|---|
| Three nice things | Three lines in a row, blushing | +2 |
| Impression | She does the other one; the other pouts and answers | +1 each |
| Secret | Blush, one line | +2 |
| Toast | Her toast, the other echoes it | +1 each |
| Tickle (acted) | Moves close, hands at your shoulders, shaking camera, giggle, you laugh | +2 |
| Fix hair | Companions look at each other, the other nods with eyes shut; no hand movement | +1 each |
| Sit beside you | Scoots beside and stays there through the next round | +2 |
| Cheek kiss | Close, head tilt, side-on camera, eyes half close, kiss sound | +2 |
| Kiss | Close, hands at your shoulders, face-to-face camera, eyes close, kiss and heart sounds, about 6 s plus lines; 60% chance of an aside from the other | +8 first ever kiss with her, else +4 |
| Cuddle | Scoots beside, leans her head, eyes shut, heart sounds, two cuddle lines | +3 |
| Whisper | Close, tilt, soft glow, one line | +3 |
| Hold hands for a round | Beside you, hand held at table height, a "handHeld" reaction; held into the next round, then a "handsAfter" line as she lets go | +2 |
| Forehead to forehead | Close, hands at shoulders, very close camera, eyes nearly shut | +3 |

### Pack dares (from `data/together.json`, `duo.dares.list`)
- They join the same pool once her hearts level reaches the dare's `minHearts` (25 at level 0, 31 at level 1, all 33 at level 2).
- She moves close or starts whispering if the action needs it, says her "do" line, then the action plays: cheek, forehead or hand kiss; head on shoulder (3.2 s); cuddle (4.2 s); blanket (both of them nestle, 3 s; no quilt appears); quiet (4 s dim glow); hold hands; whisper; dance (a six-beat head sway, hand held, no music); tickle (giggle and your laugh); tea or braid (1.5 s pause); compliment or exchange (blush). Other action names have no visible action beyond the line.
- +3 for cozy, +2 otherwise. Then 25% chance the other comments ("bothWatch"); failing that, a 30% roll for an "afterDare" line from her.

### Outcome: it lands on you
13. Both look surprised, Juniper giggles, one of them (Juniper 55%) says a "landYou" line.
14. Menu: **Take the dare** / **Pass this one**.
15. Taking it picks one of your dares: 11 built in plus 28 from the pack (39 in all).

| # | Your dare | Your choice | What follows |
|---|---|---|---|
| 0 | One good thing from today | four answers | a reply written per answer, +3 |
| 1 | Compliment one of them | which one | your compliment, her reaction, the other pouts |
| 2 | Kiss one of them | Elenwë, Juniper, or cheek for each | seat kiss then "notMe" from the other, or two cheek kisses |
| 3 | The picker claims the forfeit | none | seat kiss, aside from the other |
| 4 | Impression of one of them | which one | your mimic line, her pout, the other's verdict |
| 5 | Be held by both | none | both close, glow, heart sound, +3 each |
| 6 | Truth: one thing you want from tomorrow | four answers | reply, then the other adds a line, +2 to the first |
| 7 | Don't laugh | none | both tickle, you laugh, they rule on it, +2 each |
| 8 | A toast | three toasts | both answer, +2 each |
| 9 | Head pats for both | none | each leans in, eyes shut, "pat" line, +2 each |
| 10 | Hold a hand of each, silently | none | 4 s of glow, one line, +2 each |

A pack dare for you: one of them reads it out, naming who it is for (possibly herself), and asks **Do it** / **Pass this one** (a second pass prompt). If you do it, you say a short agreeing line, a touch action plays if there is one, and the target says her "you" line (+3 cozy, else +2).

### Pass
- Your own "Pass." line, then a companion's pass line from `duo.dares.pass` (the landed companion, or the one who announced your dare). No hearts, no penalty.

### Between rounds
16. Camera back to the table; glow, eyelids, head tilts and faces reset. Anyone whose "stay beside you" has expired says so (if holding hands) and everyone not being kept scoots back to her own cushion.
17. Menu: **Spin again** / **One more, then tea** / **That's enough for tonight**.

## What the player can choose

- When to make the first spin.
- For a companion: sweet or silly dare, cozy dare, let the other choose, or pass.
- For yourself: take or pass, the sub-choices in the table above, and Do it or Pass for pack dares.
- After each round: spin again, one last round, or stop.

## How it ends or is left (including Esc / interrupting)

- Normal end (stop, or after the "last" round): hands are released, the bottle stands up and the cushions and tray go back, Juniper then Elenwë each say a "close" line, +1 hearts each, your body disappears, you are returned to where you stood when it began, and "bottle" is noted as the last thing done.
- The table stays up. You drop back into the talk menu of the companion you started with; the two stay in their scene places until you close that menu (unless asked to stay close, they then go home).
- **Hold Esc 0.8 s** to leave: a "Keep holding Esc to leave" hint shows, the view dims, lines and waits are skipped, menus answer "stop" or nothing, and the table is put back instantly. The clean-up still runs, including the closing +1 each and the "done" note.
- Leaving part-way through a dare still runs the rest of that dare silently, so its hearts and kiss count are still awarded.
- **Tap Esc** in a menu gives "no answer": the first Spin menu spins anyway; the dare menu and take-or-pass menus count as Pass; "Spin again" counts as stop; your-dare sub-menus take the **last** option (for example "A kiss on the cheek for each", "It was a hard one today").
- Outside a menu, a tap of Esc does nothing and the settings menu does not open (`together.gd` `_input` swallows keys while busy). The pad Start button is handled by `settings_menu.gd` and would open settings; not checked further.
- The safety message cannot be triggered from inside the game, as there is no typing in it.

## Variations

- First time: longer opening and the rules exchange. Later: short lines.
- Hearts: only changes which pack dares can come up for a companion. Your own pack dares are those with `minHearts` of 1 or less, whatever your level. Level-up lines can interrupt when `fond` crosses a level.
- Heart gain is halved and capped at 8 points per companion per day (`together_words.gd` `gain`).
- First kiss with a companion uses her first-kiss lines.
- Time of day and weather: no branches inside the game.
- Afterwards: an "after-bottle" exchange between them may play within 4 minutes. On a later visit the greeting may recall the bottle, once, if no higher-priority greeting line applies.
- While the game bottle is visible, the pot-brewing prompt is hidden.

## Implementation

- [together_more.gd](../../../godot/CircleRoom/scripts/together_more.gd): `together_more` (menu), `spin_bottle`, `_spin_to`, `seat`, `my_seat`, `scoot`, `cam_table`, `cam_her`, `hold_hand`, `seat_kiss`, `cheek_kiss`, `cuddle`, `brow`, `DARES`, `run_dare`, `your_dare`, `YOURS`, `hold_for_a_round`, `_props` (builds the bottle), `noted`.
- [together_chatter.gd](../../../godot/CircleRoom/scripts/together_chatter.gd) (the script the room actually loads): overrides `spin_bottle` (calls the base, then `_did("afterBottle")`), `dare_pool`, `pack_dare`, `dare_passed`, `nestle`, `peck`, `act`, `pack_yours`, `your_count`, `held_line`, `giggle`, `line` (adds voice).
- Chain: `together_chatter` extends `together_words` extends `together_more` extends [together.gd](../../../godot/CircleRoom/scripts/together.gd). `together_words.gd` supplies the running `fond`, `gain`, `pick`, `fill` and `pet`. `together.gd` supplies `line`, `you`, `choose`, `wait`, `leave_moment`, `_watch_leave`, `_input`, `talk_to`.
- [bottle_stage.gd](../../../godot/CircleRoom/scripts/bottle_stage.gd): `make_room`, `put_back`, `_process`.
- [own_body.gd](../../../godot/CircleRoom/scripts/own_body.gd): `setup`, `sit`, `leave`.
- [room_cozy.gd](../../../godot/CircleRoom/scripts/room_cozy.gd): `_bottle_game`, used by the brew prompt in `_tea_things`.
- [bubble_kitchen.gd](../../../godot/CircleRoom/scripts/bubble_kitchen.gd): `_prompts` moves `TABLE`, sets `TURN` and moves the bottle.

## Line pools

All in [together.json](../../../godot/CircleRoom/data/together.json); counts are per companion (Elenwë / Juniper).

- `bottle.<who>`: land 7/10, landYou 5/6, picks 2, nice3 5 sets of three, voice 2, voiceBack 4, secret 8, toast 5, toastEcho 4, tickleBefore/tickle/tickleAfter 2, hair 2 (used in order), hairBack 2, sit 2, cheekBefore 3, cheekAfter 4, kissBefore 5, kissAfter 5, cuddleBefore/cuddle/cuddleAfter 3, whisper 7, handsBefore 2, handsAfter 2, browBefore 2, brow 2, complimented 4, notMe 2, close 2, again 5 (not used).
- Example, `bottle.juniper.land`: "Oh no. Oh yes. Oh no."
- `duo.dares.list` 33 dares (12 sweet, 8 silly, 13 cozy); `pass` 3, `afterDare` 3, `bothWatch` 2.
- `compliments` 3 each, `mimic` 1 each, `say.<who>.kissAside` 1, `say.<who>.pat` 6, `say.<who>.kissFirst` 1, `kissFirstAfter` 2, `extra.<who>.reactions.handHeld` 2.
- `duo.banter` with `when: afterBottle`: 1. `recall.bottle`: 1 each.
- The opening, rules, and the built-in your-dare texts and replies are written in `together_more.gd`.

## Checks that cover it

None was run for this document.

- [more_check.gd](../../../godot/CircleRoom/scripts/more_check.gd) (`--moretest`): forces landings on Elenwë, Juniper and you. Asserts the game is played and noted; your clothed body is there and goes with the game; both kneel and stay down; tray, cushions, steam and bottles move and all go back. Also runs every built-in dare and your dares 0 to 10 so none hangs.
- [triggers_check.gd](../../../godot/CircleRoom/scripts/triggers_check.gd) (`--triggerstest`): played through the menus. Asserts the hand-holding dare comes up, she speaks as she takes your hand, still holds it next round, lets go at its end, and a giggle is heard when the bottle picks you.
- [feature_check.gd](../../../godot/CircleRoom/scripts/feature_check.gd): `--feature=bottle` asserts you sit in the circle and are gone after; `--feature=leave` asserts a tap of Esc does not end the game, holding it does within 6 s, and nothing is left behind.
- [spin_check.gd](../../../godot/CircleRoom/scripts/spin_check.gd) (`--spintest`): watches bones every frame through a game, all built-in dares by both and your dares 0 to 10; fails on spinning or whirling.
- [clip_check.gd](../../../godot/CircleRoom/scripts/clip_check.gd) (`--cliptest --clip=bottle`): clipping through a game, the seated positions, and every dare including pack dares and all your dares.
- Not found: any assertion on the landing weights, on pack-dare text rewriting, or on the double pass prompt. Nothing relevant in `scripts/godot/` beyond line extraction (`extract_together_lines.mjs`).

## Differences from the web version

Compared with [web/bedroom/playable.html](../../../web/bedroom/playable.html) (the spin-the-bottle section and the pack-dare block). `web/bedroom/companions.js` and `web/shared/companions/*.json` were not compared line by line.

- Web also lets you press E on the bottle on the tea table; Godot only has the talk menu.
- Web plays clinks, a tick as the bottle turns, cloth sounds and a chime in the dance; Godot's game only plays kiss and heart sounds and voices.
- Web says a random "again" line half the time on Spin again; Godot never does.
- Web has a random second opening line for later games from each of them, and a third closing line from Juniper about the tea; Godot has neither.
- Web skips the outer take-or-pass prompt for pack dares aimed at you; Godot asks twice. Web also asks take-or-pass for built-in ones only when the companions pack is loaded.
- Web has a follow-up line from the other companion after your dare 0, and extra +1 for her after dares 0 and 6; Godot lacks the dare 0 line and both extras. Web varies dare 0's hearts by answer (2 to 4).
- The third toast reply from Elenwë is worded differently.
- Web ruffles hair in the hair and head-pat dares and giggles more in several; Godot mostly does not.
- Web seats are slightly closer ("beside" 27 and "close" 31 degrees; Godot 36 and 46).
- Web ends the game gracefully if the room rearranges mid-game, and Elenwë lingers at the table afterwards; Godot has neither (both are released when the talk menu closes).
- Your seated body was not compared with the web page.

## Unfinished, suspect or unverified

- Pack dares for you ask to pass twice (outer **Take the dare**, then **Do it**).
- Esc while choosing inside your own dare selects the last option rather than backing out, which can start two cheek kisses.
- Leaving by held Esc still awards hearts and kisses for the dare in progress and for the closing.
- `bottle.<who>.again` lines are in the data but unused.
- Pack dares that promise something lasting are not carried out: "forfeit-tea" (next pick makes tea), "name-nickname" (use it all night). "Dance to the music box" has no music; "blanket-burrito" shows no quilt.
- A dare that moves a hand-holding companion and clears her hands (kiss, brow, tickle) would drop the visible hand-hold for the rest of that round.
- Unverified in the running game: the walk up to the upstairs table from downstairs within the 10 s cap, being moved to and from your seat across floors, and how the seating and bottle look in the turned kitchen.
