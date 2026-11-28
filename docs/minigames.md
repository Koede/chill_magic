# Mini-games

Sixteen small, cozy mini-games for Wizard Chill. The data lives in `data/minigames.json`; this page is the readable version for designers and builders.

Ground rules for every mini-game:

- Cozy and wholesome only. A miss is never a punishment.
- Every game works with a mouse and keyboard on desktop and with touch on phone. Touch controls use one finger where possible.
- A failed round gives a gentle retry, never a lost save.
- Rewards feed the three recipe stats: calm, warm and focus.

## At a glance

| # | Game | Best room | Main reward |
|---|------|-----------|-------------|
| 1 | Tea Brewing Timing | Tower kettle corner, Bedroom tea table | calm |
| 2 | Candle Lighting | Attic Loft, Library reading table | warm |
| 3 | Book Sorting | Library, Archive | focus |
| 4 | Potion Stirring | Study, Kitchen | focus |
| 5 | Star Matching | Observatory | calm |
| 6 | Fountain Coin Toss | Fountain courtyard | calm |
| 7 | Card Reading | Tower top room | calm |
| 8 | Gentle Pruning | Tree courtyard, Tower greenhouse | calm |
| 9 | Quilt Folding | Bedroom, Dormitory | calm |
| 10 | Lantern Stairwell | Tower stairwell, Cellar stairs | warm |
| 11 | Ink Blot Pairs | Study, Archive | focus |
| 12 | Dough Kneading | Kitchen | warm |
| 13 | Cloak Hanging | Entrance Hall, Dormitory | calm |
| 14 | Bubble Bath | Baths | calm and warm |
| 15 | Moth Guiding | Attic Loft, Balcony | calm |
| 16 | Puzzle Box Slide | Alcove puzzle boxes, Study alcove | focus |

## 1. Tea Brewing Timing

- **Rooms:** Tower kettle corner, Bedroom tea table, Kitchen.
- **Goal:** Stop the steep while the meter is inside the sweet band.
- **Desktop:** Space to pour; hold Space to steep, release to stop.
- **Phone:** Tap to pour; press and hold the cup to steep, lift to stop.
- **Win:** Perfect cup, the room warms a little.
- **Fail:** Too pale or too bitter. Still drinkable, try again.
- **Reward:** calm 2, warm 1.

## 2. Candle Lighting

- **Rooms:** Attic Loft, Library reading table, Balcony.
- **Goal:** Pass flame from candle to candle until every wick is lit.
- **Desktop:** Click a lit candle, then an unlit wick. Shift to light a row.
- **Phone:** Tap, then tap. Swipe along a row to light it in one stroke.
- **Win:** Room glows gold, soft chime.
- **Fail:** A candle goes out and the flame returns to the nearest lit one.
- **Reward:** warm 2, focus 1.

## 3. Book Sorting

- **Rooms:** Library, Archive.
- **Goal:** Shelve drifting books by spine colour, then by title letter.
- **Desktop:** Drag to a shelf slot. Q and E rotate a book.
- **Phone:** Drag to a shelf. Double tap to turn a book.
- **Win:** Full, ordered shelves. A rare book appears on the reading table.
- **Fail:** A book slips to the floor and rolls back to the cart.
- **Reward:** focus 2, calm 1.

## 4. Potion Stirring

- **Rooms:** Study, Kitchen, Dining Hall.
- **Goal:** Stir in a steady loop inside the speed ring, adding colour layers in order.
- **Desktop:** Mouse in a circle; hold Space to stir faster.
- **Phone:** Drag in a slow circle; tap the centre to add a herb pinch.
- **Win:** Clear glowing potion, ready to bottle.
- **Fail:** A splash loses one layer and resets to the last good one.
- **Reward:** focus 2, warm 1.

## 5. Star Matching

- **Rooms:** Observatory, Tower top room, Balcony.
- **Goal:** Join stars to recreate the constellation on the card.
- **Desktop:** Click two stars to draw a line; right click to undo.
- **Phone:** Tap two stars; two-finger tap to undo.
- **Win:** The constellation lights up and a small star drifts to your pocket.
- **Fail:** A wrong line fades. Nothing else changes.
- **Reward:** calm 2, focus 1.

## 6. Fountain Coin Toss

- **Rooms:** Fountain courtyard.
- **Goal:** Land the coin on the lily pad. Wishes are made on the way down.
- **Desktop:** Hold the mouse to set power, release to toss; move left or right to aim.
- **Phone:** Hold the coin to set power, lift to toss; drag sideways to aim.
- **Win:** Full wish on the pad, the water ripples gold.
- **Fail:** A miss keeps the coin as a lucky penny.
- **Reward:** calm 2, warm 1.

## 7. Card Reading

- **Rooms:** Tower top room, Library reading table.
- **Goal:** Draw three tarot cards into past, present and near future, then keep one.
- **Desktop:** Click the deck to draw; drag to a slot; keys 1 to 3 flip a card.
- **Phone:** Tap the deck; drag to a slot; tap to flip.
- **Win:** Spread complete, the kept card goes into the journal.
- **Fail:** None. A reversed card just means the lesson arrives slowly.
- **Reward:** calm 2, focus 1. Meanings come from `data/tarot.csv`.

## 8. Gentle Pruning

- **Rooms:** Tree courtyard, Tower greenhouse.
- **Goal:** Snip dead leaves and tangled twigs without cutting living shoots.
- **Desktop:** Drag across a twig; hold Shift to snip softly.
- **Phone:** Swipe gently; press and hold a shoot to keep it.
- **Win:** Tidy plant, first flower opens.
- **Fail:** Cutting healthy shoots costs a bloom, which grows back.
- **Reward:** calm 2, warm 1.

## 9. Quilt Folding

- **Rooms:** Bedroom, Dormitory, Attic Loft.
- **Goal:** Fold the quilt in halves and thirds, following the arrows, keeping the pattern aligned.
- **Desktop:** Drag a corner to fold; click the middle line for thirds.
- **Phone:** Pinch and drag a corner; tap the middle line.
- **Win:** Neat square quilt on the chest.
- **Fail:** A crooked fold smooths itself after a moment.
- **Reward:** calm 2, warm 1.

## 10. Lantern Stairwell

- **Rooms:** Tower stairwell, Cellar stairs.
- **Goal:** Carry a lantern up or down while shielding the flame from draughts.
- **Desktop:** A and D or arrow keys to move; Space to shield.
- **Phone:** Hold left or right side to move; tap to shield.
- **Win:** Lantern arrives with the flame still bright.
- **Fail:** A low flame gives a rest on the nearest landing, then another try.
- **Reward:** warm 2, focus 1.

## 11. Ink Blot Pairs

- **Rooms:** Study, Archive.
- **Goal:** Find eight matching pairs of ink blots in a 4 by 4 grid.
- **Desktop:** Click two blots; Enter confirms.
- **Phone:** Tap two blots; tap the check to confirm.
- **Win:** Blots pinned to the study wall.
- **Fail:** A wrong pair fades back. No timer.
- **Reward:** focus 2.

## 12. Dough Kneading

- **Rooms:** Kitchen, Tower kitchen corner.
- **Goal:** Push and fold in time with the beat ring for five rounds.
- **Desktop:** Drag to push, release to fold.
- **Phone:** Swipe down to push, up to fold.
- **Win:** Smooth dough rises by the stove.
- **Fail:** Lumpy dough still bakes, just denser.
- **Reward:** warm 2, calm 1. Pairs with the bread recipes.

## 13. Cloak Hanging

- **Rooms:** Entrance Hall, Dormitory, Tower entry.
- **Goal:** Hang each damp cloak on the hook matching its trim colour and clasp.
- **Desktop:** Drag to a hook; R turns the cloak.
- **Phone:** Drag to a hook; tap to turn.
- **Win:** Every cloak on its own hook, the hall is dry.
- **Fail:** A friendly stoat moves a cloak back. Nothing lost.
- **Reward:** calm 2, warm 1.

## 14. Bubble Bath

- **Rooms:** Baths, Bedroom bath nook.
- **Goal:** Pop bubbles one at a time to reveal petals and herbs. Leave the soft ones alone.
- **Desktop:** Click to pop; hold Shift for a group wipe.
- **Phone:** Tap to pop; swipe across several to pop together.
- **Win:** Every petal found, the bath stays warm for the evening.
- **Fail:** A bubble bursts on its own. Only suds lost.
- **Reward:** calm 2, warm 2.

## 15. Moth Guiding

- **Rooms:** Attic Loft, Balcony, Courtyard lanterns.
- **Goal:** Draw a faint light trail that leads a moth to the lamp without startling it.
- **Desktop:** Hold the mouse to draw; release to let the moth follow.
- **Phone:** Drag to draw; lift to release.
- **Win:** Moth settles, the lamp glows amber.
- **Fail:** The moth flutters off and returns on a new trail.
- **Reward:** calm 2, focus 1.

## 16. Puzzle Box Slide

- **Rooms:** Alcove puzzle boxes, Study alcove, Cellar.
- **Goal:** Slide tiles so the picture shows the sun, moon and teacup in the order on the card.
- **Desktop:** Click a tile beside the gap; arrow keys move the nearest tile.
- **Phone:** Tap a tile beside the gap; swipe along a row to slide it.
- **Win:** The hidden drawer opens and a small charm is inside.
- **Fail:** None. Shuffle with the key on the lid.
- **Reward:** focus 2, warm 1.

## Adding a new mini-game

1. Add an entry to `data/minigames.json` with the same fields: id, name, rooms, summary, controls (desktop and phone), rules, win, fail, rewards and cozy_note.
2. Keep fail states soft and rewards within calm, warm and focus.
3. Add a row to the table above and a section below it.

## Build status (audit 2026-11-28)

None of the 16 minigame ids are used in `web/` yet; `data/minigames.json` is design data only. See [bible implementation audit](bible-implementation-audit.md).
