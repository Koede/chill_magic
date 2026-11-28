# Wrenhaven Tarot: Reading Guide

This guide explains `data/tarot-readings.json`, the lore and reading text for Elenwë's hand-painted tarot. The deck itself (names, images, upright and reversed meanings) lives in `data/tarot.csv`, and this file adds everything the game needs to read a card aloud.

## What is in the file

| Key | Meaning |
| --- | --- |
| `cards[]` | All 78 cards, in the same order as `data/tarot.csv`. |
| `card_id`, `name`, `arcana`, `suit`, `image` | Identity, copied from the CSV. `suit` is null for the major arcana. |
| `upright`, `reversed` | Plain meanings, copied from the CSV. |
| `fortune` | One short cozy fortune line, for a card drawn quickly or as a closing note. |
| `room_hint` | A place in the castle or a secret to point the player toward. Uses room names from the design bible. |
| `voices.elenwe.upright` | Three ways Elenwë reads the card aloud. Pick one at random, and avoid repeats in one session. |
| `voices.elenwe.reversed` | Her reversed-card line, from the CSV. |
| `voices.juniper_wren.upright` | Three ways Juniper Wren reads the card aloud. |
| `spreads[]` | 30 three-card spread templates. Each has three positions, an intro, a reading for each position, and a closing line. |

## Voices

- **Elenwë** is calm and wry. She is softly old-fashioned, offers dry asides, and stays warm underneath. She uses "dear" and "love" lightly, and only once a player is past early acquaintance.
- **Juniper Wren** is bright and playful. She is quick and giggly, fond of biscuits and small adventures, and she teases with affection.
- Both are adults. Both are affectionate. Nothing in either voice is sexual. Romance is written as warmth, cosy company, and shared tea.

## Reversals

Reversed cards are always gentle: a pause, not a disaster. Keep that rule when you add cards. A reversed line should name a hurdle the player can step around, never a doom.

## Writing rules for new text

1. Keep fortunes under about 20 words and voice lines under about 25.
2. Room hints name a real room or secret from the design bible, such as the Lantern Nook, the Attic Loft, the Catacomb Reading Chamber, the Greenhouse crawlway, or the servants' stair.
3. Stage directions in brackets (for example `[pause]`) are allowed in voice lines, as in the CSV.
4. No real people, brands or private details. Keep it cozy and never frightening.

## Spread index

| ID | Name | Positions |
| --- | --- | --- |
| S01 | Hearth Triangle | Past / Present / Future |
| S02 | Kettle Check | How you feel / What you need / Next small step |
| S03 | Lantern Path | Where you stand / The path ahead / Where it leads |
| S04 | Three Cups | Your friend's side / Your side / What you share |
| S05 | Cocoa and Confidence | Beginning / Middle / End |
| S06 | Window Seat | Outside / Inside / What's hidden |
| S07 | Study Desk | Your question / The obstacle / Advice |
| S08 | Library Ladder | Climbing / Pause / Coming down |
| S09 | Quilt Corner | What to rest / What to keep / What to release |
| S10 | Kitchen Table | Ingredients / Method / Serving |
| S11 | Observatory | The star / The sky / Your telescope |
| S12 | Garden Path | The seed / The soil / The bloom |
| S13 | Storm Shelter | The storm / The shelter / The calm after |
| S14 | Fountain Court | The source / The flow / The pool |
| S15 | Sea Glass Jar | Found / Polished / Kept |
| S16 | Morning Tea | Waking / Brewing / Sipping |
| S17 | Gentle Mirror | Who you show others / Who you are / Who you are becoming |
| S18 | Tower Stairs | The step / The turn / The landing |
| S19 | Lighthouse | The warning / The light / The safe harbor |
| S20 | Chess Game | Your move / Their move / The outcome |
| S21 | Hearth Circle | What you give / What you receive / What you share |
| S22 | Ribbon Knot | The tangle / The loosening / The tie |
| S23 | Teapot Balance | Pour / Steep / Rest |
| S24 | Lantern Nook Secret | The clue / The key / The door |
| S25 | Attic Loft Dreams | The dream / The memory / The wish |
| S26 | Catacomb Whisper | The question / The echo / The answer |
| S27 | Greenhouse Growth | Root / Stem / Flower |
| S28 | Baths Renewal | The soak / The scrub / The dry |
| S29 | Fountain Wishes | The wish / The coin / The ripple |
| S30 | Wrenhaven Home | Where you've been / Where you are / Where you belong |

Each spread's `position_readings` gives the interpretation text for that position. The `closing` line wraps the reading up, and the `intro` sets the scene before the first card is turned.

## Regenerating

The JSON is the file of record. Edit it directly. Check that every card has three Elenwë and three Juniper Wren lines, and that there are 30 spreads with three positions each. Keep `data/tarot.csv` and the JSON's card names and ids in step.
