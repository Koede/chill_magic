# Prompt audit (FWI-121 remainder)

Commit 1369858 fixed: study hammock, Elenwë's embroidery, baths mosaic, lantern nook ribbon, wine cellar tasting note and cellar book.
This pass: each item read in code, then checked headless (Chromium, software GL) by standing on a grid of spots around the target, aiming at it, and asking the room's own picker what it would answer.

| Item | Status | How |
| --- | --- | --- |
| Fountain heron (fountain court) | fixed | "Toss a coin" shares the fountain's centre with a wider reach (3.3 m), so it won the tie and the heron prompt only showed on a thin ring 3.3 to 4.2 m out. The coin prompt now stands aside while you look up (pitch over .3). Checked: pitch 0 gives the coin, pitch .55 gives the heron at 2.2 m and 3.6 m. |
| Headmaster spectacles | worked | The hidden pick box is picked from every standable spot at all five daily hiding places (tea table, settee, owl base, frame ledge, sill). Only the owl base and the sill lose a few spots to the tea table and the orrery. |
| Greenhouse ivy | gated by design | The ivy over the crawlway lifts, and "Crawl through to the Baths" turns on, only after the storm flower blooms (thunderstorm mood). Code path checked, no swallowing. |
| Greenhouse stair down | gated by design | The spiral stair is picked fine. It leads to the potion lab, which is not in AREAS, so the shell answers "The way is stuck. Not that way, not yet." (listed in WIRING.md). |
| Balcony green book (library-balcony) | fixed | Works once the ladder is rolled to its east stop and climbed. "Climb the ladder" sat at floor height, so the roll prompt at chest height won unless you looked almost straight down; it now sits at .8 m. Checked: from the ladder the prompt is "take the green book lying up here". |
| Dining touch | worked | All 20 dining prompts are reachable. The scorch mark and the menu card are narrow (the "sit at the table" prompt wins around them); both answer when you stand at the table end and look at them. |
| Attic seated actions (stool, cushion, quilt nest) | worked | Each seat settles correctly. Stool and cushion answer "get up"; the nest answers "lie back and listen", then "sit up". The separate "lie down in the quilt nest" is swallowed by "sit in the quilt nest" and so is reached through it. |
| Second bedroom candle (bedroom) | worked | The second window candle answers "strike a match" from every sample spot (160 of 160). The desk candle is gated until the desk is folded down. |
| Six items in classic.html | fixed (one), worked (rest) | classic.html is the earlier bedroom. Sweeping all its prompts with every part open: all but the lit candles answer. The jar of violets was swallowed by the hairpin (108 of 360 spots), also in playable.html; "pri: .3" on the violets brings it to 346 of 360 while the hairpin keeps 238 of 342. Tea table, bed, letter and journal answer but share crowded spots (the bottle, the hairpin, the desk candle); left as they are. |
| Cliff path door (garden) | worked | "Look through the cliff gate" goes through the shell, which does not know cliff-path, so the line "The cliff path is chained off tonight." shows. |
| Kitchen garden door | worked | "Open the garden door" swings, then shows its stuck line (the kitchen garden is not in AREAS or on disk). |
| Long bedroom greeting | worked | The greeting is 25 s (first visit, and a visit within six hours) to 41 to 44 s (after a gap, including the one choice), measured in game seconds with the page's own fast-forward. Under 90 s, so no change. E already skips each line, and the one question waits for you. |

Tree court and garden are now reachable: see WIRING.md.
