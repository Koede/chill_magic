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
