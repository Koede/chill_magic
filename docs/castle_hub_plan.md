# The hub plan (8 Dec 2026)

The Entrance Hall is the middle of the castle's front. Every way out of it is a hall, then an alcove where the ways part,
then more halls and the rooms beyond. Loops join the wings, so you can go out one way and come back another.
Places are in `scripts/godot/hub_rooms.py` (AT); doors in `make_maze_rooms.py`, `phase_rooms.py` and `hub_rooms.py`.
Check with `python3 scripts/godot/maze_check.py`.

## Ground floor, top down (north up, the sea south)

```
        Orchard ─ Founders' Court ─────────── Apiary ─ Tree Court ─ Garden
           │            │                                  │
           │     Lantern Alcoves ───────────── Fountain Court
           │                                       │   │
 Glass ─ West Corridor ─────────── LIBRARY ────────┘  Cloister Walk ─ Star Tower (up)
 Tower      │  │ Lecture Hall        │ (great doors)      │      │
 (up:       │  └ (Spell Gallery)     │               Common Rm  │
 greenhouse)│                        │                          │
 Kitchen ─ Dining Hall   Wren Tower  │                          │
    │           │          (up)      │                          │
 Herb Garth ─ CANDLE ─ Portrait ─ ENTRANCE HALL ─ East Hall ─ LAMP ─ Scriptorium
              ALCOVE    Hall       (up: gallery,   │ │        ALCOVE
                │                   Headmaster)  Post │(down)   │
           Washing Court               │         Room  │        │
          Laundry  Infirmary      SEA TERRACE ─────────┼────────┘
                                       │               │
                                  Cliff Garden         │
                               Cove Hut  Boathouse     │
```

## Levels

| Height | Rooms |
|---|---|
| 14 m | Moonwell Pavilion (over the roofs) |
| 12 m | Rooftops, Attic Loft |
| 9.6 m | Your room (Wren Tower), the Library's top balcony and Restricted Section, the Star Tower |
| 7.6 m | Headmaster's Office (stair from the hall), Study, Elenwë's Room, the Lantern Bath (7.2) |
| 4.8 m | Charms and Divination, the Greenhouse, the tower's landings on the way up |
| 0 | the hub, the halls and alcoves, the courts |
| -3.2 m | the Undercroft (down from the East Hall), Wine Cellar (up to the Kitchen) |
| -4 to -6 m | Cliff Garden, Boathouse, Cove Hut (down from the Sea Terrace) |
| -6.4 m | Deep Stacks, Bindery, Dungeon Archive, Tide Cistern |
| -9.6 m | Catacomb Chamber |

## Loops

- Hall > Portrait Hall > Candle Alcove > West Corridor > Library > hall
- Hall > East Hall > Lamp Alcove > Sea Terrace > hall
- Hall > East Hall > Undercroft > Wine Cellar > Kitchen > Dining Hall > Portrait Hall > hall
- Undercroft > Deep Stacks > Dungeon Archive > Wine Cellar > Undercroft
- Lamp Alcove > Cloister Walk > Fountain Court > Library > hall > East Hall > Lamp Alcove

## The labyrinth overhaul (8 Dec 2026)

Forest: "wonderfully labyrinthine and fun to explore; always feel like you find a whole new wing, around every new corner and in every direction."
Built from the hub above (nothing removed; exteriors and room interiors kept). New rooms live in `scripts/godot/labyrinth_rooms.py`.

**What was missing.** Every hall was 2.4 to 3.2 m wide and 3 to 3.8 m high, so every way looked the same. Most wings were trees (one way in);
the north-west, the roofs and the upstairs east had nothing to find. Three doors said "locked" and led nowhere.

**Rules for the new rooms.**
- Widths swing hard: secret squeezes 1.2 to 1.6 m (low ceilings, small doors), ordinary halls 2.4 to 3 m, grand halls 8 to 12 m wide and 9 m high.
- Each wing has its own look and mood, and a threshold room you see on the way in: brass and ticking (north-west), timber and sky (the rafters),
  whitewash and bells and sea (upstairs east), wet stone and water (the deep).
- Every new way makes a loop or a shortcut; the rest are dead ends worth finding (a secret, a seat, a view).
- Doors in surprising places: behind a portrait, behind a charms tapestry, through a cistern grating, up a bell-rope.
- Landmarks you can steer by: the great clock (Hall of Hours), the floor map (Cartographer's Room), the bells (Bell Gallery). Every room keeps a way back to the hall and the tower.

| New room | Character | Width x height | Ways | Level |
|---|---|---|---|---|
| The Whispering Passage | secret squeeze behind the Portrait Hall's portraits | 1.3 x 2.3 | Portrait Hall, Undercroft | -1.6 |
| The Hall of Hours | grand clock hall, threshold of the clockwork wing | 9 x 9 | Lantern Alcoves, Orchard Court, Cartographer's Room, Crooked Stair | 0 |
| The Cartographer's Room | the castle's floor map (the locked door in the Founders' Court opens) | 8 x 5 | Founders' Court, Hall of Hours | 0 |
| The Crooked Stair | a leaning stair landing | 4.6 x 3.2 | Hall of Hours, Charms (tapestry), Clerestory Walk | 4.8 |
| The Clerestory Walk | a narrow timber walk under the roof, windows both sides | 1.6 x 2.6 | Crooked Stair, Top Balcony, Owl Loft | 9.6 |
| The Owl Loft | dead end: owls, straw, a secret | 4 x 2.6 | Clerestory Walk | 9.6 |
| The Bell Gallery | airy whitewashed gallery hung with bells | 4 x 5 | Headmaster's Office, East Hall (bell-rope stair), Gull Turret | 7.6 |
| The Gull Turret | dead end: sea on three sides | 4.4 x 3.4 | Bell Gallery | 7.6 |
| The Hall of Pillars | a low forest of pillars, a maze inside a room | 12 x 3.2 | Undercroft, Deep Stacks, Catacomb | -3.2 |
| The Drip Passage | sea-cut tunnel, the tightest way in the castle | 1.2 x 2.2 | Tide Cistern, Cliff Garden | -5 |

**New loops.** Portrait Hall > Whispering Passage > Undercroft > East Hall > hall (the hall's two wings joined underneath).
Lantern Alcoves > Hall of Hours > Orchard Court > Founders' Court > Lantern Alcoves; Founders' Court > Cartographer's Room > Hall of Hours.
Library > Charms > Crooked Stair > Clerestory Walk > Top Balcony > Library (round the top of the library).
Hall > Headmaster's stair > Office > Bell Gallery > East Hall > hall. Undercroft > Hall of Pillars > Deep Stacks > Undercroft.
Tide Cistern > Drip Passage > Cliff Garden > Sea Terrace > hall > East Hall > Undercroft > Wine Cellar > Tide Cistern (from the deep to the sea).

## The secrets (9 Dec 2026)

Forest: more secret rooms, and one that is simply a shortcut between two other places. Five rooms, all in `labyrinth_rooms.py`, each reached by a door you have to wonder about,
each sparse (a few props, two things to press E at, one small payoff). No new loose props in the rooms they hang off.

| Secret | Door | Payoff | Hint you can find |
|---|---|---|---|
| The Copyists' Chute (shortcut, Bindery to Scriptorium, 22 m x 1.6) | the Bindery's book press, the Scriptorium's wall between the tall windows | skips the long way round (Deep Stacks, Undercroft, East Hall, Lamp Alcove: five rooms) | a Bindery lost-book slip: 'twenty minutes the long way round' |
| The Lamp-Trimmer's Cell | the one warm pillar in the Hall of Pillars | who keeps the lamp lit (a century of signed entries, warm tea) | the pillar's tally: 'the warm one, north side' |
| The Cartographer's Closet | the drawer marked 'Misc.' in the Cartographer's Room | the real map, every secret in red thread, one left blank | the great map's four pencilled crosses |
| The Ringers' Nook | the bell rope 'Small Tom' in the Bell Gallery | a hammock and every bell answering the wind | the bell-name text: the one rope with no dust |
| The Green Room | the gap behind the old trunk in the Undercroft | the school play's dressing room, a mirror that bows | the trunk's draught that smells of greasepaint |

`maze_check.py` checks each is built, has a secret to find, and that the chute joins the two rooms both ways with a long way round of five hops or more.
Traversal review: the PR 271 loops already cover the castle (every wing has two ways in or a worthwhile dead end; hall widths swing from 1.2 m squeezes to 9 m halls), so nothing else was changed.
