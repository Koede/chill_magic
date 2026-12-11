# Godot parity with the web game

Made by `python scripts/godot/parity_list.py` from `godot/CircleRoom/data/parity.json`. Do not edit this page.

46 features: 35 done, 7 partial, 4 missing. A check is run with `tools/run_godot_checks.sh <name>`.

## Circle room

| Feature | Status | Check | Issue | Web source | Note |
|---|---|---|---|---|---|
| Fold-down desk | done | `parity:interact` |  | `web/bedroom/playable.html` |  |
| Rising tea table | done | `parity:interact` |  | `web/bedroom/playable.html` |  |
| Lanterns on their ropes | done | `parity:interact` |  | `web/bedroom/playable.html` |  |
| Roof that winds open | done | `parity:interact` |  | `web/bedroom/playable.html` |  |
| Window curtains | done | `parity:interact` |  | `web/bedroom/playable.html` |  |
| Matches, candles and the stove | done | `thingstest` |  | `web/bedroom/playable.html` |  |
| Brewing a pot of tea | done | `thingstest` |  | `web/bedroom/playable.html` |  |
| Reading bench, cushions, stool, window seat and chair | done | `parity:sit` |  | `web/bedroom/playable.html` |  |
| Turning shelf, music box and the seashell to the bath | done | `parity:interact` |  | `web/bedroom/playable.html` |  |
| Wash stand | done | `parity:interact` |  | `web/bedroom/playable.html` |  |
| Rolling ladder and gallery | partial | `parity:interact` | FWI-77 | `web/bedroom/playable.html` | wording differs, and a rolled-out ladder cannot be rolled back |
| Green book, hidden nook, note and tin | done | `thingstest` |  | `web/bedroom/playable.html` |  |
| Letter and journal | done | `parity:interact` |  | `web/bedroom/playable.html` |  |
| Bed: getting in, the bed menu, sleep and morning | partial | `bedtest` | FWI-77 | `web/bedroom/playable.html` | in bed the line reads "be with them", the web says "turn to them" |
| Bedside tray | missing |  | FWI-122 | `web/bedroom/playable.html` | it never swings up in the web room either |
| Attic hatch | done | `closettest` |  | `web/bedroom/playable.html` | the closet's hatch climbs into the Attic Loft, and its hatch brings you back (closet_dress.gd) |
| Blue door out to the library | done | `hallwaytest` |  | `web/bedroom/playable.html` | opens by itself into the tower hallway (design bible section 20 row 59) |
| Talking to Elenwë and Juniper | done | `dialoguetest` |  | `web/bedroom/playable.html` |  |
| Hairpin and violets | done | `parity:interact` |  | `web/bedroom/playable.html` |  |
| Spin the bottle | partial | `feat:bottle` | FWI-77 | `web/bedroom/playable.html` | offered as a row of her menu, not as a thing to look at |
| Hugs | done | `feat:hug` |  | `web/bedroom/playable.html` |  |
| Kisses | done | `feat:kiss` |  | `web/bedroom/playable.html` |  |
| Head pats | done | `feat:pat` |  | `web/bedroom/playable.html` |  |
| Dancing | done | `feat:dance` |  | `web/bedroom/playable.html` |  |
| Asking a companion over, walking and sitting back | partial | `parity:anim` | FWI-81 | `web/bedroom/companions.js` | Juniper's lower legs snap straight in one frame as she sets off |
| Greeting at the door | done | `feat:greet` |  | `web/bedroom/playable.html` | a run up and a hug in place of the web wave (FWI-56) |
| Every spoken line | done | `parity:lines` |  | `web/bedroom/playable.html` |  |
| Saving, memory and hearts | partial | `parity:save` | FWI-83 | `web/bedroom/playable.html` | a real start with a save stops restoring at keep.gd (Sky not yet there); wrong-typed values raise errors; no version |
| Windows, weather and the view outside | done | `outsidetest` |  | `web/bedroom/playable.html` |  |
| Keys for rain and time of day | missing |  | FWI-122 | `web/bedroom/playable.html` |  |
| Draught, paper mobile, moth, beam creaks | missing |  | FWI-122 | `web/bedroom/playable.html` |  |
| A companion joining you on the bench | missing |  | FWI-122 | `web/bedroom/playable.html` |  |
| Furniture and objects where the web room has them | partial | `parity:objects` | FWI-76 | `web/bedroom/playable.html` | the den seats say cushion where the cushions are removed (FWI-36); no moving trapdoor |
| Sound | done | `audio` |  | `web/bedroom/playable.html` |  |

## Both

| Feature | Status | Check | Issue | Web source | Note |
|---|---|---|---|---|---|
| Settings screen and controller | done | `settingstest` |  | `web/game` |  |

## Bath

| Feature | Status | Check | Issue | Web source | Note |
|---|---|---|---|---|---|
| Getting there and back (seashell, pine hatch, Backspace) | done | `parity:bathsteps` |  | `web/bathhouse/lb-shell.js` |  |
| Settee, poufs and tub rim | done | `parity:sit` |  | `web/bathhouse/lb-scene.js` |  |
| Basins, tap, duck and shell | done | `bathplaytest` |  | `web/bathhouse/lb-scene.js` |  |
| House Rules | done | `parity:bathsteps` |  | `web/bathhouse/lb-scene.js` |  |
| The wash in four steps, standing up early and a second wash | done | `bathtest` |  | `web/bathhouse/lb-water.js` |  |
| Maren in place of Wynn | done | `bathtest+second=maren` |  | `web/bathhouse/maren-lines.js` | her figure and walks are also in parity:anim |
| Wiping the mirror | done | `parity:bathsteps` |  | `web/bathhouse/lb-scene.js` |  |
| The herb pipe | done | `pipetest` |  | `web/bathhouse/OVERHAUL-BRIEF.md` |  |
| Attendants' poses and walks | partial | `parity:anim` | FWI-81 | `web/bathhouse/lb-figures.js` | at the tub's edge a walking foot goes under the floor (Maren, 0.20 m) or over it |
| Clothing, always opaque | done | `dresstest` |  | `web/bathhouse/lb-figures.js` |  |
| Your own body | done | `bath-test` |  | `web/bathhouse/lb-body.js` |  |
