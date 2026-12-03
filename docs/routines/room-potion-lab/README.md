# Potion Lab interactions and brewing

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

## How it starts (place, key, menu choice)

You are in the Potion Lab (round stone room at the foot of the Glass Tower). Look at a thing and press **E** or **Enter** (controller A). Humming is the **H** key. There is no menu inside the lab.

Ways in:
- From the circle room: the small arched door on the gallery ("to the other rooms"), press E, then the number for "The Potion Lab" (2 when all rooms are present).
- From the Greenhouse: "Spiral stair down to the Potion Lab".
- Debug: `--room=potion-lab`.

You arrive at the fixed spawn point. The intro line shows for about 7 s: "A warm, bubbly round workshop with three cauldrons, alembics and a curved wall of little drawers..."

## Preconditions

- `model/wings/potion-lab.glb` and `.json` exist.
- A thing must be under the centre dot, on its real triangles, and within its reach (bucket 2.6 m; jars, table and armchair 3.0 m; most others 3.2 m; drawers 3.6 m; ladder 4 m).
- While a page is open, E, movement and H are not passed to the room.
- No companion, hearts level, time of day or earlier progress is required.

## Steps (numbered, in order: who does and says what, with camera, poses/faces, sounds, effects, rough timings)

Only you take part. The view stays first person; there are no figures, poses or faces. Lines are on-screen toasts.

### Brewing

1. **Look at one of the six herb jars** on the brewing table: "Measure some <herb> into the dish (n/3)".
2. **E**: the herb is added, a paper sound plays, the mixing dish takes that herb's colour, and a 3.6 s toast says "A pinch of ... in the dish (n/3)...". All jar labels update. The table now reads "Tip out the mixing dish" and the pot reads "Pour the dish into Old Bubbles and brew".
3. Repeat up to three. A fourth press says "The dish is full. Pour it into Old Bubbles first." (3.6 s).
4. Optional: **E on the table** tips the dish ("You tip the dish back into its jars, more or less."). With an empty dish it gives the instructions instead. The dish keeps its last tint.
5. **E on Old Bubbles** with herbs in the dish: the dish list empties, a spoon-stir sound plays, toast "You pour the dish in and stir. Old Bubbles thinks it over…". The code tweens the liquid colour for 2.6 s (see Unfinished: it probably does not show).
6. After 2.6 s, one of two results:
   - **Three of the same herb:** a pitched-up wardrobe-door sound and "Three of the same? Old Bubbles hiccups a cloud of pink smoke and your hair glows faintly..." (5 s). Text only: no smoke or glow is drawn. No book entry, no bottle. Liquid is told to go back to green after 6 s.
   - **Anything else:** a bottle of the brew's colour appears on the table (a row of 8; the oldest is removed after that), a wick-catch sound plays, and "✦ Brewed: <name> (<effects>). Written into your recipe book. / Already in your recipe book. A bottle joins the row on the table." (6 s). Liquid is told to go back to green after 25 s.

Brew rules ([wing_potion_lab.gd](../../../godot/CircleRoom/scripts/wing_potion_lab.gd), `_brew`):

| Herb | Effect |
|---|---|
| chamomile | calm |
| peppermint | a clear head |
| lavender | sleepiness |
| borage | courage |
| elderflower | a spring brightness |
| ginger | warmth |

Named brews (order does not matter): chamomile+lavender "Sleep-Easy Draught"; ginger+peppermint "Clear-Head Morning Draught"; borage+elderflower "Courage Cordial"; elderflower alone "Spring Cordial"; chamomile alone "Calm Draught". Any other mix is "<herb> and <herb> Brew", with duplicates repeated in the name (two chamomiles give "chamomile and chamomile Brew"). Repeated effects are listed once. An unnamed brew's colour is the average of its herbs.

### Stirring Old Bubbles (empty dish)
Spoon-stir sound, one of three random lines (3.6 s), and the spoon spins fast for 2.5 s.

### Humming (H)
1. **H** plays a soft wavering note (0.7 s). Where you look picks one of seven pentatonic steps from 196 Hz; higher look, higher note (level view is the middle one).
2. Away from the silver pot (2.6 m or more on the floor plan): "♪ you hum a little tune to yourself." and any stored notes are dropped.
3. Near it: "♪ you hum a note…" (2 s). Up to the last 8 notes are kept.
4. 1.7 s after the last near note, with 3 or more stored, the pot answers (fewer are discarded). After 0.5 s it plays each note an octave up, 0.65 s apart, with a puff of coloured steam (red to pink by pitch) above the pot.
5. 0.3 s after the last note: the first time only, "✦ Secret found: the silver pot sang your tune back in coloured steam." (6 s), added to the secrets counter and journal. Later tunes are still sung back, without the line.
- No melody is required; any three notes work. Hums during the song are heard but not recorded.
- A faint "♪ H" label sits bottom right as the only hint (plus the recipe book's margin note).

### Drawers (72)
- **E** "Open a drawer": 1.1 s slide, drawer sound, a toast with that drawer's ingredient: "“<name>” — written in a very tidy hand. The label has been crossed out twice." The name is fixed per drawer (25 different names across the 72).
- **E** "Close the drawer": slides back, sound only.
- **Drawer behind the ladder** (drawer within 0.5 m, on the floor plan, of the ladder's centre): the ladder first rolls along its rail (its own sound and "The ladder trundles..." line), and 1.7 s later the drawer moves. This applies to closing too.

### The pot and the other things (played back from the recording)

| Thing | What happens |
|---|---|
| Silver pot | "Hoist the silver pot off the furnace" (2.8 s, chain line) / "Lower the silver pot back onto the furnace" (3.4 s, "...It sighs."). Hum range follows the pot. |
| Iron cauldron lid | Sound and "A violet cloud rolls out..." only; nothing moves. |
| Ladder | "Roll the ladder along the rail": about 2.2 to 2.7 s, alternating ends. |
| Alembic burner | Light (match, about 9 s of movement, "A blue flame wakes...") / put out ("...tiny ting."). |
| Mortar | 1.8 s pestle movement; always "The scales wobble and settle on exactly one (1) button." |
| Recipe book | Page sound and a page panel: five fixed recipes, then "Brewed by you" with your brews. |
| Bucket | One line about the hundred-year leak. |
| Armchair | Camera eases to a seated view, blanket sound, "The armchair is warm from the furnace... Move to stand up." |
| Spiral stair | Goes to the Greenhouse. |
| Corridor door | Creak, then "The way is stuck. Not that way, not yet." |

## What the player can choose

- Which herbs, how many (1 to 3), whether to tip out or brew.
- What to hum (pitch by look angle) and where.
- Which drawers and objects to use.
- Mood: **1** Brewing ("Fires up. Everything bubbles.") or **2** Cooling off ("Cooling off: the embers sink low and the steam thins."). Pressing the current number says its toast again. Mood changes lights, looks and sound beds, not brew results.
- **J** opens the journal.

## How it ends or is left (including Esc / interrupting)

- Nothing locks you in; you can walk off during a brew or a song.
- **Esc**: closes an open page; else stands you up if seated; else opens the settings screen. The room is not paused behind it, so a brew or song carries on, but it hears no keys. Esc does not cancel a brew or the dish.
- **Backspace** (controller Back) returns to the circle room. The stair goes to the Greenhouse.
- Leaving mid-brew frees the room before the result, so that brew is lost (no book entry). The same applies to a song's secret before it is announced.
- Getting up from the armchair: E, Enter, Esc or walking.
- Saved: the recipe book (`user://potion_book.json`) and secrets and journal (`user://wings.json`). Not saved: the dish, bottles, drawer, pot and ladder positions as far as this code shows. Self-checks neither load nor write the saves.

## Variations (who, first time vs later, time of day, hearts level, random branches)

- First time for a recipe: "Written into your recipe book."; later "Already in your recipe book."
- First silver-pot song: secret line; later none.
- Random: the three stirring lines; sound variants and footsteps. Room sounds (bubbling, clinks, drips) recur at random intervals ([room_air.gd](../../../godot/CircleRoom/scripts/room_air.gd)).
- Brewing and Cooling moods differ in light (furnace 3.11 vs 1.00), fire sound (louder vs quieter) and bubble rate. Rain on the window plays in both.
- No variation by companion, hearts or time of day. Hollis Brandt, the potions apprentice, is not placed here: `data/residents.json` gives his room as "potions", which is not in `BUILT`, so he falls back to the circle room (resident work is shelved).
- Overlaps are allowed: the jars and pot are not marked busy, so you can stir, measure or start another brew during the 2.6 s wait.

## Implementation (files and functions, as relative links like ../../godot/CircleRoom/scripts/x.gd with function names; line numbers optional)

- [wing_potion_lab.gd](../../../godot/CircleRoom/scripts/wing_potion_lab.gd): `setup`, `owns` / `take` (jars, table, pot, ladder-blocked drawers), `_behind_ladder`, `steps_aside`, `_labels` (labels and book page), `_brew`, `_bottle`, `_tint`, `key_used` / `_hum` / `_sing` / `_tone` / `_steam`, `_process` (note timer, spoon, flame flicker, liquid settle), `check`.
- [wing.gd](../../../godot/CircleRoom/scripts/wing.gd): `use` (hands owned things to the room script, else plays the recording), `_step_play`, `_track`, `_event`, `set_mood`, `_look`, `keep` / `_remember` / `_recall`, `go`, `leave`, `open_journal`.
- [wing_walk.gd](../../../godot/CircleRoom/scripts/wing_walk.gd): `_key`, `_look_ray`, `_own_meshes` (lets each jar be aimed at separately), `follow`, `stand`.
- [wing_mend.gd](../../../godot/CircleRoom/scripts/wing_mend.gd): `_potion_lab` (soft armchair, quieter mortar stone, pot feet raised, two drawers by the stair open only slightly), `_quiet`.
- [wing_door.gd](../../../godot/CircleRoom/scripts/wing_door.gd), [castle.gd](../../../godot/CircleRoom/scripts/castle.gd), `data/castle.json` (doors), [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd) `_input` / `_unhandled_input`, [pad.gd](../../../godot/CircleRoom/scripts/pad.gd).

## Line pools (data file and key; how many entries; at most a short example or two)

- `STIRRING` in wing_potion_lab.gd: 3 lines, e.g. "Old Bubbles burbles contentedly."
- `HERBS` (6) and `KNOWN` (5) in the same file.
- `model/wings/potion-lab.json`, `ix[3..74].steps[0].events`: 72 drawer toasts over 25 ingredient names.
- `ix[78]` read event: the book page (five recipes).
- Other object lines are in the same JSON's `ix[].steps[].events`; mood toasts in `moods[]`.

## Checks that cover it (search the *_check.gd files and scripts/godot; name the check and what it asserts; say plainly if none was found)

None were run for this document.

- `check` in wing_potion_lab.gd, run by [wing_check.gd](../../../godot/CircleRoom/scripts/wing_check.gd) under `--wingtest`: three rising hums near the pot are noted in order; the pot sings them back and the secret is recorded; six jars, each aimable and not answering for the table; E measures each; each single-herb brew completes and enters the book; the table is aimable; chamomile plus lavender gives Sleep-Easy Draught and one bottle; the pot label asks to pour; the book page shows it; tipping empties the dish; three of a kind gives the smoke line and no new bottle.
- wing_check.gd general pass: walking, using non-owned things, sitting, mood keys, controller look and walk, Esc order, M, leaving by a door, journal and secrets remembered.
- wing_check.gd `--wingcliptest`: floor, moving parts and seats for clipping; the pestle in its mortar is a listed exception.
- [audio_check.gd](../../../godot/CircleRoom/scripts/audio_check.gd) `_doors`: sound across a door change into the lab.
- `scripts/godot/grid_parallel.py` lists `wing:potion-lab`; `grid_run.py` includes `potion_book.json` in its save files.
- **No check found** for the ladder rolling out of a drawer's way, the liquid's colour changing or settling, stirring with an empty dish, or the book surviving a reload.

## Differences from the web version (name the web files compared; say "not compared" for anything you did not check)

Compared: `web/towers/potion-lab.js` (read in full) and `web/potion-lab/index.html`. `web/towers/kit.js` was only searched; `web/shared/polish.js` and web audio internals were not compared.

- Same: herbs, effects, named brews, brew and stirring lines, humming scale, range and timings, recipe text.
- Web brew bursts coloured steam (pink for three of a kind) and stirs fast for 4 s. Godot has neither.
- Web iron cauldron lid triples its steam briefly; Godot shows only text. Web hoisting the silver pot weakens its bubbling; no such code found in Godot.
- Web mortar picks one of three lines; Godot replays one recorded line.
- Web has an on-screen "♪ Hum" button; Godot has only the "♪ H" label, and the controller has no hum button.
- Web drawers slide through the ladder; Godot rolls the ladder away first.
- Web rain outside the slits falls; in Godot it is a recorded line set and no code animating it was found.
- Web changes the rain sound by mood; Godot plays the same steady rain in both.
- Web plays a sound with a new secret; Godot's secret event plays none.
- Web corridor door leads towards Herbology; Godot says the way is stuck.

## Unfinished, suspect or unverified

- **Old Bubbles' colour change is very likely invisible.** `setup` puts a private copy of the liquid material on the mesh, but the first `set_mood` runs afterwards and `_look` (the liquid node `n82` is in both moods' looks) replaces that override with its own copy. `_brew` and the settle tween then colour a material no longer on the mesh. Needs a look in the running game.
- Brewing never sets `stir`, so the spoon does not speed up during a brew; the pink smoke and glowing hair exist only in the text.
- The corridor door is a dead end: `data/castle.json` points it at `west-corridor`, but the door is not marked live and the recorded `go herbology` matches no room or exit.
- A controller cannot hum (`pad.gd` maps no button to H), so the secret needs a keyboard.
- The settings screen's key list names H only as "Hold the clock or let it run".
- Overlapping brews would run competing colour tweens and share one settle timer. A second drawer used while the ladder is still rolling skips the wait and may pass through it.
- Lamp flicker stops while any recorded movement is playing (`_process` breaks out of the loop).
- The `design bible` section 5.14 was not compared item by item.
