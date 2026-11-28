# Interactions in chill_magic

This file lists every interactive object on the pages in PRs #2 to #6, grouped by room. The machine-readable version is `data/interactions.json`, with one entry per interaction: `id`, `room`, `object`, `trigger`, `keys`, `effect`, `saves`, `status`.

Triggers: `click` (E/Enter or click/tap on the object), `key` (keyboard), `drag` (look or walk gesture), `proximity` (object label when in range), `menu` (choice menus and buttons), `timer` (automatic, time-based), `auto` (on load or on entering a state).

All interaction state is in memory except where noted. The only browser storage keys are `wrenhaven.tower` (bedroom: love, kisses, name, nights, flags) and `tower-mood`, `tower-tea` (tower kit). Found secrets in the attic, balcony and library reset on reload.

## Cross-cutting controls

- Walk: W/A/S/D or arrows; Shift runs. Touch: left side walks, right side looks.
- Interact: E or Enter, or click without drag, or the #hint button. A canvas tap alone does not interact in the library.
- Escape, E or Enter closes notes and pages.
- Weather: 1 drizzle, 2 rain, 3 storm. Time of day or golden hour: T (tower and bedroom), G (library).
- Sound: M.

## Bedroom (PR #2)

The bedroom is the hub. The companions Elenwe and Juniper live here.

- Room objects: candles (5), stove, trapdoor, desk fold, ladder roll, tea table, lanterns, skylight, shutters, reading bench, shelf and music box, bedside tray.
- Desk: letter (unfinished, the text ends mid-sentence) and journal.
- Bed: roll out, get in, roll back. In bed, a menu offers kisses, stroke modes, tuck-in, read aloud, whisper, sleep, get up. A companion leans up for a kiss every 110 to 220 s.
- Pickups: silver hairpin (saved), violet (not saved).
- Companion talk menu: chat, flirt, hug, kiss, pat, dance, follow, say something, and a second menu for together actions (fortune, read aloud, stargaze, give hairpin or violet, spin the bottle).
- Automatic: greeting on arrival, companion reactions to the player and room.
- Not in the code: radio, blue door (defined but never placed), drawers (sound only).

## Attic Loft (PR #3)

Reached through the bedroom's wardrobe ladder. The hatch back to the bedroom is wired (`attic-hatch`) but points at the PR #2 page, so it only works once PR #2 is merged.

- Candles and matches.
- Rocking horse: four rocks reveal a brass key.
- Trunk: unlock with the key, then read photographs.
- Loose board: creaks when stepped on, then lift, then read the tin.
- Carvings: need a lit candle or match.
- Sea window: fog, then records a secret after 1.4 s.
- Hammock: lie down; the rafter note needs the hammock.
- Costume trunk and music box: lid, then wind; the secret after 5 s.
- Quilt nest: six seconds with steady rain or storm (drizzle is too weak).

## Library top balcony (PR #3)

Reached by the east stair of the library. Its blue door goes back to the bedroom (`balcony-door`, again PR #2 only).

- Candles and matches.
- Reading chair: sit; after four seconds a floating book drifts over (take it for secret letter).
- Lamp chain.
- Rail ladder: roll, then climb in ladder mode; volume II is the secret.
- Green set on the shelf: returning volume II unlocks the drawer.
- Rail: fold the letter for a paper bird (secret bird); the carving spot is the secret wren.
- Restricted gate: listen for 2.6 s for a secret.

## Library (PR #5)

The library has books, fire, lamps, stairs, a lantern nook and a globe.

- Books: five readable books (window seat, two tables, tea things, map table). Text comes from `library-assets.js`.
- Letter, scratched table, nook poem, bench lid, globe chart: read-only.
- Four lamps, two per table.
- Fire: stoke for a flare; Ember (fox) makes a wish; Ash (fox) shows a note.
- Mantel frieze, hearthrug corner (lit blue candle shows a rune).
- Candles and matches: strike a match, then light candles.
- Stairs: east and west climb and descend; east climb to the balcony.
- Doors: six doors. All are notes only and go nowhere (stubs). The README lists them as links to the Entrance Hall, the west corridor, the study, Elenwe's room, the charms room and the fountain court.
- Rolling ladder, blue ribbon, bookcase book (opens the Lantern Nook), nook lanterns (one stubborn), teapot, bench sit.
- Globe: spin, stop, press, then take the chart.
- Map chart note, clock (real time).
- Seats: two chaises, loveseat, window seats, get up.
- Automatic: floating books, thunder, owl call.
- Weather and light: keys or HUD buttons (duplicates).
- Journal: J or #jr. Key help is shown once.

## Shared ambience (PR #4)

`web/shared/ambience.js` is a module, not a room. Rooms call its functions: `start`, `setRoom`, `setRain`, `setFire`, `setWindowDistance`, and lightning scheduling. `ambience-demo.html` shows them with buttons.

## Wren Tower (PR #6)

The tower has a hub (`index.html`) and five landings. Each landing is a page with objects in the kit's interaction system (`kit.js`). Stairs connect them: coats, greenhouse, kettle, door, and outside (`exterior.html`, which also has the window view).

- Coats: ladder to the bedroom (stub target), four garments on pegs, boot bench, umbrella stand, mirror, socks, lantern, note.
- Door: round door, step outside, lantern, scraper, post, bell pull (promises a bell in the kettle landing, which has none), weather glass, crock, bench, chart, key shelf, chamberstick candle, letter, matchbox, broom, firewood, note.
- Exterior: window hits (door, kettle, greenhouse, coats, and five bedroom windows), front door, lantern, gate, six props (hawthorn, sea bench, signpost, lighthouse, cottage, ship), bedroom hit, view buttons and keys, window drag look, outside orbit.
- Greenhouse: vent, about 17 plants (click or water with the can), hanging baskets, ferns, moonbells, drying herbs, watering can, stool, two lanterns, journal.
- Kettle: stove belly, door and mouth, log pile, kettle (auto boils in about 15 s), teapot, cups (saves `tower-tea`), cupboards, jar labels, recipe book, food, note and clock, stool, jug, Pip the cat.

## Unfinished

- Library doors (six, `library-door-*`): notes only; none navigates. Each is a stub.
- Cup cupboard doors in the bedroom (`bedroom-cup-cupboard-doors`): no trigger of their own.
- Bedroom letter text ends mid-sentence.
- Tower coats peg catchers (`tower-coats-peg-catchers`): never registered, so unreachable.
- Bell pull toast promises a kettle bell that does not exist.
- Links to `../bedroom/index.html` from the tower, attic and balcony work only after PR #2 is merged.
- Library canvas tap does not interact on touch; only the #hint button works.
- Library Ember wish can be pressed again during its 1.3 s delay (double flare).
- Violet pickup in the bedroom is not saved; reload loses it.
- `setGold` in the bedroom is never called.

## Duplicated

- Bedroom: sleep (bed menu and tuck-in), read aloud (bed menu and together menu), spin the bottle (together menu and the tea-table bottle).
- Library: golden hour, sound, weather, journal (key and HUD button each do the same job; the journal button does not close an open page).
- Tower kit: sound, mood (keys and buttons), and the hub links (SVG hit and list card).
- Tower coats: mirror frame and glass have the same handler.
- Tower exterior: second kettle window repeats the first; greenhouse and coats windows come in pairs.
- Tower greenhouse: two thyme pots, and spearmint shares the mint name.
- Balcony: the rail carving switches between bird and wren by label, so the two share one spot.

## Source

The inventory was built by reading each page on its PR branch. Line references were left out; use the file names in the room headings to find each object.
