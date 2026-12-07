# Saturn playtest, 7 Dec 2026: what needs to change

The playtest was stopped part way at Forest's request. This is the list for the next pass.

## What Forest asked of the next pass

- Check **every feature**, and for anything the game shows, judge whether that model, texture or object looks right.
- Find all half-done, rough and placeholder work.
- Run several checks per game launch, in a 2x2 window, and tabulate all issues once at the end.
- The automated checks must be able to catch visual faults. Proposed way: photograph each object close up with its
  name, and have a vision model say whether it looks like that thing (try a local one on Saturn first: Ollama has
  `gemma4:12b` and `qwen3.5:4b`; whether they read images well enough is untested). Verify what it flags by eye.

## Needs to change

| # | Where | Problem | Found by |
|---|---|---|---|
| 1 | Attic Loft | Unfinished: the dress form is a plain white box, trunks and crates are bare blocks, the bed is a flat slab, walls are blank, beams are flat black, a jagged dark seam runs where wall meets ceiling. | photos |
| 2 | Circle room, small fireplace | The logs read as white crumpled lumps; there is no wood. | photos |
| 3 | Circle room, bed alcove | A small dark object hangs high on the curved wall with nothing holding it. | photos |
| 4 | Circle room, bed | A thin pin on the middle pillow reads as a stray line. | photos |
| 5 | Library hearth | Two old flame surfaces are left inside the rebuilt hearth (one behind the back wall, one flat under the slab). `fire` check fails on them. | fire check |
| 6 | All rooms | Possible floating things. `float_check.gd` lists about 2,200 candidates, many false (leaves, near contacts). Tune it, then confirm each by picture. Most: Herb Garth, Cliff Garden, Apiary Court, Wine Cellar, Library. In the circle room look at the upstairs shelf with its bottle row near (-1.65, 1.84, 7.30) and the keepsake shelf near (2.24, 1.33, -0.60). | float check |
| 7 | All rooms but the Attic | Not yet judged by picture. Run `photo_tour.gd` and look at every sheet. | not done |
| 8 | Circle room and bath features | Close pictures of each feature are not yet judged. | not done |

## Reported by checks, not yet confirmed

These came from checks sharing one game, which may itself be the cause. Run each alone before fixing.

- Doors: `charms/library`, `library/elenwe` and `library-balcony/gate` do not face you into the room.
- Doors: `attic/bedroom` arrival (not on the hallway floor, not facing open floor); `kitchen/stair` way back;
  `library-balcony/bedroom` way back; `study/rain` other side; `elenwes-room/kitchen` cannot be walked to and looked at.
- "1 takes you there" and "Backspace brings you back" fail.
- `settingstest` and `bathsettingstest`: "the whole screen fits" (probably only the small 2x2 view).
- `spintest@bath` stopped reporting.

## Carried over from earlier passes, not rechecked

- Fir slab at the garden spawn.
- Back of the open wine cellar door is black.
- Elenwë's Room arrival is cramped.
- Black block under the flask in the Potion Lab.
- `elenwe-head.glb` sparse accessor import errors.

## Test tooling

- One game for many checks does not yet work: `hallwaytest` loops on script errors and freezes the game, and some
  check quits the whole game after a few others (96 of 99 were left). Fix those before relying on `--once`.
- Nine games at once run Saturn out of memory and give false failures. The grid is now 2x2.

## Checks run

Passed: `web`, `paritylist`, `parity:save`, `test`, `bedtest`, `moretest+greetonly`, `tourtest`, `bathtest`,
`bathtest+second=maren`, `bath-test`, `bathtourtest`, `fuzztest`, `bathfuzztest`, `bonestest`, `bathbonestest`,
`dresstest`, `triptest`, `bathplaytest`, `outsidetest`. Everything else did not finish or did not run, and nothing
was rerun after the fixes below.

## Fixed in this pass (each confirmed by picture)

- Small fireplace flame was upside down.
- The puzzle chest and a red book stood in front of that fire.
- Bed pillows floated.
- The paper bird on the mantel was two flat cards and a spike; it is now a folded crane.
- The bath seashell was two smooth domes with wire hoops; it is now a ribbed scallop that opens. Two free models
  were offered instead (CC-BY 3.0, Poly Pizza: a spiral shell `5ovn4mnRejL`, a pink clam `7UsYZIZ_rhU`); until
  Forest picks one, the scallop stays.
- New check `fire` (`scripts/fire_check.gd`): every fire burns upwards and has nothing in front of it.
