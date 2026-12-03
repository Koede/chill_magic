# Greenhouse interactions

> Written 2026-12-02 from the code on claude/godot-anim; behaviour may change when other workers' branches merge. Everything is read from code and NOT verified in the running game unless stated.

The greenhouse is a first-person "wing" room. No companion or resident takes part (no entry in `data/residents.json` has it as room or fallback). Only you, the plants and Gerald act. All words appear as a toast (a subtitle box at the top); there is no voice, pose or face.

## How it starts (place, key, menu choice)
- From the circle room: on the gallery, look at the small door "to the other rooms", press **E**, then **3** (The Greenhouse). The number follows the list in [wing_door.gd](../../../godot/CircleRoom/scripts/wing_door.gd).
- From the Potion Lab by its spiral stair (not traced in the Potion Lab's own data).
- Debug: `-- --room=greenhouse`.
- Inside, look at a thing within reach (about 3.2 to 3.8 m, aimed at its mesh). The prompt reads "E   <label>"; press **E** or **Enter**.

## Preconditions
- None to enter. You start in **Day** weather and the room's intro line shows for 7 s.
- Snapdragons need gloves. The storm flower and the crawlway need the **Thunderstorm** weather (key **2**), or the flower secret found on an earlier visit.
- A fresh visit resets the satchel, gloves, can, beds, dome, winch and mister. Only the secrets and journal lines are kept (`user://wings.json`).

## Steps (numbered, in order)
There is no fixed order; this is the natural loop. The camera stays yours except on the bench.

1. **Enter.** Spawn is moved by a Godot fix so you face the open middle. Rain-on-glass loop, with occasional drips, chimes and (day only) birds. Gerald breathes (jaws open and close), nods and sways. Floor mist drifts.
2. **Gloves** (hooks, east). E toggles them. Cloth sound. On: "You pull on the thick leather gloves..." Off: "...Gerald's head turns to watch." (no separate head turn is coded). Nothing appears on your hands.
3. **Gather** from one of four beds (moonmint, sunsage, thornthyme, snapdragon). Each has 5 plants; 3 start ripe.
   - Takes 2 or 3 ripe plants (fewer if fewer are ripe). Paper sound. The toast gives the count, the satchel total and a scent line for that herb. Picked plants shrink and lose their flowers.
   - Nothing ripe: "The soil is pale and thirsty..." if the soil is dry (wetness under 0.55), else "Still growing...". The prompt says "(it wants water)" in both cases.
   - Snapdragons bare-handed: nothing is gathered; one of two nip lines alternates; a soft cloth sound.
   - At 12 herbs in total: the "twelve herbs gathered" secret, whose toast replaces the gather line.
4. **Growth.** Plants ripen all the time; wet soil is much faster (roughly half a minute when soaked, about four minutes bone dry, from picked to pickable). Soil dries from soaked in about 170 s and darkens when wet. Flowers show above 0.62 ripeness; gathering needs above 0.7.
5. **Watering can** (by the wall). E picks it up: a copy appears at the lower right of your view and the one by the wall hides. Bed prompts change to "Water the ...".
   - E on a bed: tea-pour sound, the can tips, 48 drops arc to the bed's middle for 2 s, then the soil is fully wet and "You water the ... bed..." shows.
   - A bed wetter than 0.8: "It is already soaked..." A second E during a pour does nothing.
   - E on the can's resting place puts it back (drawer sound, "You set the can down, spout to the wall...").
6. **Brass mister.** E on the valve: the wheel turns (about 1.6 s), a creak, then a hiss 0.5 s later. Mist falls from 12 nozzles for 11 s (fades in 0.8 s, out 1.5 s). Every bed gains 0.7 wetness at once. A "brass misting system" secret fires at the same instant, so its toast replaces the mist line. While running, the prompt is "The mister is running" and E gives the "Tobiah's grandmother" line.
7. **Gerald** (middle, range 3.8 m). E: jaws snap shut and reopen in about half a second, wardrobe-door sound pitched up, one random line: three gloved lines ("Scratch Gerald behind the lobes") or two bare ones ("Pet Gerald (bare-handed)"). No harm, no state, repeatable.
8. **Planting notes** (side table). Paper sound; a page opens with Tobiah's list, a live "Satchel:" count for all four herbs, and the line about Elenwë's borrowed sunhat. E, Enter, Esc, J or a left click closes it.
9. **Iron bench.** E: pillow sound, the camera eases over about 1 s into a low seated view (eye about 1.02 m) facing the glass; the sit step lasts 1.6 s. Toast about the dome ringing with weather. You can look around. E, Esc or a movement key stands you up and returns you to where you sat from.
10. **Weather** (keys **1** Day, **2** Thunderstorm, **3** Rain), each with its own toast, light, sky and sound loops. Rain or storm: streak rain. Storm: a lightning flash every 9 to 23 s (the first after 6 s of storm), thunder 3 to 10 s later, near, mid or far to match.
11. **Storm flower.** In fair weather: "A closed grey bud" with Juniper's "Waiting for weather." tag. In a storm the petals open and glow blue over a few seconds, a core and light come on and a trail of six motes bobs to the wall. Past 60% bloom the prompt is "Look closely at the glowing flower"; the ivy lifts and the crawlway appears and becomes usable at 90% revealed. First look: chime and the secret. Later looks: "The flower hums quietly..."
12. **Crawlway.** E gives "The way is stuck. Not that way, not yet." (see suspect list).

Other things in the room, played back from the web recording (not run by `wing_greenhouse.gd`):
- **Dome crank:** door creak at half pitch, two panes lift or settle over about 3 s, with a toast each way. Cosmetic: no effect on rain or plants.
- **Hanging garden winch:** chair creak, the ring of pots lowers or rises over 3.6 s. A Godot fix stops it 1.25 m higher than the recording.
- **Potting bench:** paper sound and always the same line, "You water the cuttings. One of them says 'thanks'..."
- **ABSOLUTELY NOT terrarium:** 2 s movement, sound, always Juniper's "It is not a pet. Stop asking."
- **Spiral stair down:** goes to the Potion Lab.

## What the player can choose
Gloves on or off; which bed to gather or water; can in hand or not; mister; pet Gerald; read notes; sit or stand; weather 1/2/3; crank and winch up or down; J for the journal; Backspace to leave. There are no dialogue choices. The herbs have no use in this room's code (nothing spends or saves the satchel).

## How it ends or is left (including Esc / interrupting)
- No ending. **Backspace** returns to the circle room at any time, including while seated; the stair goes to the Potion Lab.
- **Esc**: closes an open page; stands you up if seated; otherwise opens the settings screen (M mutes; controller Start opens it too). The player script marks a used Esc as handled, so one press does not do both.
- The settings screen only sets a "menu" flag and eats keys; nothing found pauses the room, so growth, pours and mist should carry on behind it.
- Esc does not put down the can or take off the gloves. A pour finishes on its own.

## Variations
- **Gloves** change Gerald's lines and allow snapdragons.
- **Random:** gather count (2 or 3, from a fixed seed), Gerald's line, thunder timing, footsteps.
- **First time vs later:** each secret's journal entry is kept once. After a return visit, a found flower leaves the crawlway revealed in any weather, and the twelve-herbs secret is not re-told.
- **Weather** only; no time of day, hearts level or companion variation.

## Implementation
- [wing_greenhouse.gd](../../../godot/CircleRoom/scripts/wing_greenhouse.gd): `setup` (claims things by label, removes "Stand up" steps), `take`, `_bed`, `_water`, `_toggle_can`, `_mister`, `_notes`, `_labels`, `_beds`, `_watering`, `_misting`, `_gerald`, `_flower`, `_rain`, `mood`, `recalled`, `check`.
- [wing.gd](../../../godot/CircleRoom/scripts/wing.gd): `use` (hands owned things to `take`), `mime`, `_event`, `say`, `read`, `set_mood`, `go`, `leave`, `keep`, `_recall`, `_remember`, `open_journal`, `AMBIENT`.
- [wing_walk.gd](../../../godot/CircleRoom/scripts/wing_walk.gd): `_key`, `_look_ray`, `follow`, `stand`.
- [wing_mend.gd](../../../godot/CircleRoom/scripts/wing_mend.gd): `_greenhouse` (spawn, crank wheel and panes, reversed glove sign, winch height, stonework).
- [castle.gd](../../../godot/CircleRoom/scripts/castle.gd) `go`, `live`; [settings_menu.gd](../../../godot/CircleRoom/scripts/settings_menu.gd) `_input`, `_unhandled_input`; [room_air.gd](../../../godot/CircleRoom/scripts/room_air.gd) `EVENTS`.
- Recorded room: [greenhouse.json](../../../godot/CircleRoom/model/wings/greenhouse.json) (things, steps, moods, named parts).

## Line pools
- `wing_greenhouse.gd` constants: `SNAPS` 2, `GLOVED` 3, `BARE` 2, `AFTER` 4 (one per herb). Example: "Gerald leans into it and makes a sound like a happy bellows."
- Other lines (gloves, can, watering, mister, flower) are written inline in the same file.
- `model/wings/greenhouse.json`: `ix[].steps[].events` holds the crank, winch, bench, terrarium, sit, crawl and notes text (one line per direction or thing); `moods[].toast` 3.

## Checks that cover it
- [wing_greenhouse.gd](../../../godot/CircleRoom/scripts/wing_greenhouse.gd) `check`, run by [wing_check.gd](../../../godot/CircleRoom/scripts/wing_check.gd) (`--wingtest`, `wing:greenhouse` in the grid runner): owned things can be aimed at; Gerald answers a bare hand; snapdragons bite; gloves go on and change Gerald's prompt; gloved gathering works; the satchel reaches 8 or more; notes show the snapdragon count; can in hand, watering wets a bed, can goes back; mister runs and wets beds; bud closed in fair weather with crawlway disabled; storm opens flower and crawlway; flower secret; crawlway can be looked at.
- The crawlway is never **used** by that check. Taking the gloves off, refill timing, the twelve-herb and mister secret toasts and thunder are not asserted. The snapdragon assertion mixes `and`/`or` without brackets, so any "Nip" text passes it.
- `wing_check.gd` generic pass: using things, closing pages, sitting and walking to get up, mood keys; `--wingcliptest` covers clipping (the winch handle is listed as a known exception).
- [audio_check.gd](../../../godot/CircleRoom/scripts/audio_check.gd): room sound beds per mood.
- No greenhouse-specific check found in `scripts/godot`. No check was run for this document.

## Differences from the web version
Compared: `web/towers/greenhouse.js`, `web/towers/greenhouse-interior.js`, parts of `web/towers/kit.js` (toast, secret, go).
- Gathering, watering, mister, Gerald, gloves and notes use the same words and numbers.
- Crawlway: web goes to the Baths; Godot says the way is stuck.
- Secrets: web chimes on every new secret and says nothing on a repeat. Godot plays no chime for the mister or twelve-herb secrets, and repeats the secret toast on every mister use.
- Bench: web puts the watering can down when you sit and offers a "Stand up" target, standing you in front of the bench. Godot keeps the can, removes the target and returns you to where you were.
- Potting bench and terrarium: web picks one of three lines; Godot has one recorded line each.
- Dome: web adds "So does some rain." when cranked open in a storm; Godot does not.
- Can: Godot keeps its resting place aimable so it can be put back (a code comment says the web hides it).
- Winch: the web lowers the ring further.
- Not compared: web audio and ambience, rain running down the glass, outside scenery, lamps, table candle flicker, visuals generally.

## Unfinished, suspect or unverified
- **Crawlway leads nowhere.** The recorded step says "You get down on your hands and knees..." then `go: baths` at the same moment. The greenhouse's castle doors are not marked live and "baths" is not a wing room or exit, so `wing.go` immediately shows "The way is stuck." The storm flower's reward is a dead end, and `castle.json`'s own "too tight" line is not used.
- **Mister secret toast repeats** on every use (`_mister` always sends the event; `_event` always says it), so the mist line is never readable.
- **Bench text mentions "Stand up"**, a target Godot removes (E or movement works).
- Putting the can back mid-pour is allowed: the can hides but drops and watering still finish.
- Rain streak positions start from radius 0, so some may fall inside the dome (same formula as the web; not seen in game).
- The "thirsty" prompt "(it wants water)" shows even on a soaked bed with nothing ripe.
- The satchel resets on leaving and nothing consumes the herbs.
- Unverified in game: all timings by eye, sound balance, aim ranges, and that flower visibility recorded in some crank steps is harmlessly overridden each frame by the bed code.
