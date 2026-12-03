# Wrenhaven in the browser: how the rooms connect

Every room is its own page under `web/<room>/` (three.js, no build step). Serve the repository root (`python3 -m http.server 8000`) and open `http://localhost:8000/web/bedroom/` to start. Shared art and sound live in `assets/` and `web/shared/ambience.js`; credits are in `assets/CREDITS.md` and `web/bedroom/CREDITS.md`.

## The map so far

| From | Way out | To |
| --- | --- | --- |
| Bedroom | trapdoor in the floor (lift it, stand at the hole, E) | `tower/coats.html` (`?from=bedroom`) |
| Bedroom | ladder at the back of the fern wardrobe | `attic/` (`?from=bedroom`) |
| Bedroom | small blue door by the hearth | `library-balcony/` (`?from=bedroom`) |
| Tower | coat landing ladder | `bedroom/` |
| Tower | stairs and the cutaway map | the other four landings and the exterior |
| Attic Loft | ladder down | `bedroom/?from=attic` |
| Library balcony | door | `bedroom/?from=balcony` |
| Library balcony | stair down | `library/?from=stair` |
| Library | top of the spiral stair | `library-balcony/?from=stair` |

Arriving with `?from=attic` or `?from=balcony` puts you in front of that exit in the bedroom.

## Adding a new room

1. Make `web/<room>/index.html` (one page, three.js from the same CDN versions the others use; `r128`). Take textures, props and sound from `../../assets/` and weather and room tone from `../shared/ambience.js`. Do not copy assets into the room folder; add new ones to `assets/` and `assets/CREDITS.md`.
2. Use the academy plan for position: see `docs/design_bible.md` and the blueprints. Keep coordinates in metres, y up, floor at y = 0 for your room.
3. Add the door in the room it connects to: an interaction that fades out, then `location.href = '../<room>/index.html?from=<this room>'`. Check the target page exists first (the library's `leaveTo` shows how, with a friendly "locked tonight" line).
4. In the new room, read `?from=` and place the player at the matching door, facing into the room, and give them a door back.
5. Add a row to the table above, and a row to the README's "What's in this repo".
6. Test on desktop (WASD plus mouse) and phone (drag left to walk, right to look). No console errors, every door goes somewhere.

## Rooms added since (all reachable from the hub map)

| From | Way out | To |
| --- | --- | --- |
| Entrance Hall | east arch (cloister) | Fountain Court |
| Entrance Hall | upstairs gallery door | Headmaster's Office |
| Fountain Court | hall door | Entrance Hall |
| Tree Court | west wing door | Dining Hall |
| Dining Hall | north oak door (between alcove arch and first window) | Tree Court |
| Headmaster | west door / east door | Entrance Hall / Observatory |
| Observatory | oak door | Headmaster |
| Herbology | corridor door | Entrance Hall |
| Charms | gallery door | Library |
| Baths | corridor door | Herbology |
| Baths | steam handprint, then the crawlway | Greenhouse |
| Greenhouse | storm-flower crawlway | Baths |
| Baths | the little brass fish in the south wainscot, then duck through | Lantern Bath (`bathhouse/`) |
| Lantern Bath | low hatch in the north wall | Baths |
| Potion Lab | corridor door | Herbology |

The Lantern Bath (`bathhouse/`) is the first wing room built from scanned assets: it loads models through `E.model` (the lion, the mirror frame, the props), reads the bulk PBR texture sets through `E.mat`, and lights the marble with a captured room probe. It is split into seven module scripts around a thin `room.js`; see `bathhouse/README.md` and `bathhouse/CONTRACT.md`.

Every room page also loads `shared/polish.js`: a Map pill back to the hub, a soft vignette on the older rooms, bigger touch targets for the bottom controls, and small captions built from the writing packs (signs on arrival, weather thoughts, residents heard through a wall). `?quiet=1` turns the captions off and `?nopolish=1` turns the layer off. Doors that do not yet have an arrival spot put you at the room's normal start.

Doors that pass `?from=<room>` also run `shared/arrive.js` (first thing in each room's head): it carries the weather and, for the halls, the time of day from the room you just left, and puts you at the matching door in rooms with more than one way in (Headmaster from the Observatory, Baths from the Greenhouse).

## The castle layer (`shared/castle.js`, loaded by `polish.js`)

- **Journal and save**: the Journal pill (or K) lists rooms visited, secrets found in every room, notes read and heard, and what the tower remembers. "Save and copy code" makes a code for another browser; "Load a save code" restores one.
- **Residents**: people from `data/npcs` are about for a few hours at a time. When one is in the room you are in, a "Talk to ..." pill opens a short conversation (hello, weather, news, secrets, goodbye) from their dialogue file.
- **Companions**: once you have been in the bedroom, Elenwë and Juniper come along and remark on rooms and weather in two voices (affectionate and flirty, never more). The pill lets them wait at home. Pet names follow the bedroom's love levels.
- **Time of day** follows your clock (`?clock=night|dawn|day|gold` to force it) and the weather you left in the last room is carried through doors (`shared/arrive.js`).
