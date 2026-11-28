# Room docs

One page per room for Wrenhaven Academy. Each page covers purpose, size, mood, lighting by time of day, props and moving parts, exits, secrets, sounds, and who might be there.

Secrets are hidden in collapsed blocks on every page. Open them only when you want spoilers.

Sources: `docs/design_bible.md` (lore, mood, props), the room blueprints and academy map (sizes and layout), and the Wren Tower and balcony branches (built pages). Where sources disagree, each page lists the conflict under "Open conflicts".

## Index

| Room | Level | Page |
|---|---|---|
| The Library | Ground to third floor | [library.md](library.md) |
| Your Bedroom (Alcove Gallery) | Top of Wren Tower | [bedroom-alcove-gallery.md](bedroom-alcove-gallery.md) |
| Attic Loft (secret) | Above the bedroom | [attic-loft.md](attic-loft.md) |
| Library Top Balcony | Third floor, library | [library-top-balcony.md](library-top-balcony.md) |
| Wren Tower landings | Wren Tower | [tower-landings.md](tower-landings.md) |
| The Study | Second floor, south | [study.md](study.md) |
| Elenwë's Room | Second floor, north | [elenwe-room.md](elenwe-room.md) |
| Kitchen and Pantry | Ground, west | [kitchen-pantry.md](kitchen-pantry.md) |
| Entrance Hall | Ground, south centre | [entrance-hall.md](entrance-hall.md) |
| Grand Dining Hall and alcove | Ground, west of hall | [dining-hall.md](dining-hall.md) |
| Herbology and Alchemy | Ground, west wing | [herbology-alchemy.md](herbology-alchemy.md) |
| Charms and Divination | Second floor, west | [charms-divination.md](charms-divination.md) |
| The Baths | Second floor, west wing end | [baths.md](baths.md) |
| Headmaster's Office | Second floor, east end | [headmasters-office.md](headmasters-office.md) |
| Wine Cellar | Below 1 | [wine-cellar.md](wine-cellar.md) |
| Dungeon Archive | Below 2 | [dungeon-archive.md](dungeon-archive.md) |
| Potion Lab | Glass Tower base | [potion-lab.md](potion-lab.md) |
| Greenhouse | Glass Tower top | [greenhouse.md](greenhouse.md) |
| Observatory | Star Tower top | [observatory.md](observatory.md) |
| Lantern Nook (secret) | Second floor, behind bookcase | [lantern-nook.md](lantern-nook.md) |
| Catacomb Reading Chamber (secret) | Below 2 | [catacomb-reading-chamber.md](catacomb-reading-chamber.md) |
| The Rain Room (pocket) | Nowhere | [rain-room.md](rain-room.md) |
| Fountain Court | Ground, east of hall | [fountain-court.md](fountain-court.md) |
| Tree Court | Ground, inside west wing | [tree-court.md](tree-court.md) |

## Connectivity

Each room's exits, as stated on its page. Names in plain text are places without their own page yet.

| From | Connects to |
|---|---|
| Library | Entrance Hall, gallery corridor, library restricted section, Lantern Nook, Your Bedroom |
| Your Bedroom | Wren Tower stair, Wren Tower door, Library, Attic Loft |
| Attic Loft | Your Bedroom |
| Library Top Balcony | Your Bedroom, Library, restricted section |
| Wren Tower landings | Exterior, Your Bedroom |
| Study | Gallery corridor, Rain Room |
| Elenwë's Room | Gallery corridor, Kitchen and Pantry |
| Kitchen and Pantry | Dining Hall, kitchen garden, Wine Cellar, Greenhouse, Elenwë's Room |
| Entrance Hall | Sea terrace, Library, Dining Hall, cloister, second-floor gallery |
| Dining Hall | Entrance Hall, Kitchen and Pantry, Wren Tower, alcove |
| Herbology and Alchemy | West wing corridor |
| Charms and Divination | Library |
| The Baths | West wing corridor, Greenhouse |
| Headmaster's Office | Library, east tower stair |
| Wine Cellar | Kitchen and Pantry, Dungeon Archive |
| Dungeon Archive | Wine Cellar, Catacomb Reading Chamber, Fountain Court |
| Potion Lab | West wing corridor, Greenhouse |
| Greenhouse | Potion Lab, Kitchen and Pantry, The Baths |
| Observatory | Second-floor gallery |
| Lantern Nook | Library |
| Catacomb Reading Chamber | Dungeon Archive |
| Rain Room | The Study |
| Fountain Court | Entrance Hall, Dungeon Archive, moonlit garden |
| Tree Court | West wing corridor, garden |

## Build status (audit 2026-11-28)

This folder lists 23 room pages; Wren Tower landings, Fountain Court and Tree Court sit outside the bible's 20. Servants' stairs, the crawlway, the portrait passage and corridors have no web pages, and `web/towers/` duplicates the potion lab, greenhouse and observatory. See [bible implementation audit](../bible-implementation-audit.md).
