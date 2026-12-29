"""The labyrinth overhaul (8 Dec 2026, docs/castle_hub_plan.md, 'The labyrinth overhaul'). Forest: the castle should be
wonderfully labyrinthine and fun to explore, and always feel like you find a whole new wing, round every corner and in every
direction. Built on the hub plan (hub_rooms.py): nothing is taken away; these rooms add the ways it lacked.

  - widths swing hard: secret squeezes (1.2 to 1.6 m, low, small doors), ordinary halls, and grand halls (9 m wide, 9 m high)
  - each wing has its own look: brass and ticking (north-west), timber and sky (the rafters), whitewash, bells and sea (upstairs
    east), wet stone and water (the deep), with a threshold room you meet on the way in
  - every new way is a loop or a shortcut; the rest are dead ends worth finding (a secret, a seat, a view)
  - doors in surprising places (behind a portrait, a tapestry, a bookcase, a cistern grating, up a bell-rope)
  - landmarks to steer by: the great clock, the castle map, the bells

ROOMS are built by make_maze_rooms.py like the other labyrinth rooms; DOORS are the new doors in rooms that were already built
there (wire() puts them in before anything is built, so each door's thing and its way back are made together); AT is each new
room's place on the castle plan (hub_rooms.AT). Characters stay affectionate; nothing here is sexual."""
from phase_rooms import F, L, W_OAK, DARK, BRASS

NARROW = (1.0, 2.05)      # a squeeze's little doors

ROOMS = {
 # ---- the hall's two wings, joined underneath: a squeeze behind the portraits
 "whispering-passage": dict(title="The Whispering Passage", kind="halls", W=13.0, D=1.3, H=2.3, at=[-14, -1.6, 1], door_size=NARROW,
  where="Inside the walls, behind the Portrait Hall, sloping down to the Undercroft",
  intro="A passage one person wide inside the old walls, candle niches every few steps, and from the grilles the voices of the rooms you are hiding behind.",
  floor="#5a4a3a", wall="#7a6a58",
  doors=[("portrait", "w", 0.65, "push the panel back into the Portrait Hall", "portrait-hall/whisper", "come out behind the portraits", "The Portrait Hall"),
         ("undercroft", "e", 0.65, "go down the worn steps to the Undercroft", "undercroft/whisper", "go down to the Undercroft", "The Undercroft")],
  props=[F("candle niche a", 3.0, 0.08, 0.4, 0.16, 0.3, "#3a2a20", 1.3), F("candle niche b", 7.0, 1.22, 0.4, 0.16, 0.3, "#3a2a20", 1.3),
         F("candle niche c", 10.5, 0.08, 0.4, 0.16, 0.3, "#3a2a20", 1.3), F("grille", 5.0, 0.04, 0.6, 0.06, 0.4, "#2a2623", 1.5)] + L((3.0, 0.15), (7.0, 1.15), (10.5, 0.15)),
  windows=[],
  things=[(5.0, 1.6, 0.2, "listen at the grille", "Through the grille, the Dining Hall: spoons, and someone saying 'no, the OTHER cat', and a great deal of laughing.", "A grille in the walls that hears the Dining Hall"),
          (9.0, 1.2, 1.1, "read the chalk marks", "Arrows in chalk, generations of them, all pointing the same way. The newest says 'this way to the warm bit' and has a heart on it.", None)]),
 # ---- the clockwork wing (north-west): a grand clock hall, the castle's map, a crooked stair up
 "hall-of-hours": dict(title="The Hall of Hours", kind="halls", W=24.0, D=9.0, H=9.0, at=[-30, 0, -40], door_size=(2.4, 4.2),
  where="Ground floor, the north-west, between the Lantern Alcoves and the Orchard Court",
  intro="A great tall hall full of ticking: a clock as high as a house at its heart, a hundred smaller clocks round the walls, and a brass compass set in the floor.",
  floor="#6a5a44", wall="#a89878",
  doors=[("alcoves", "e", 4.5, "go through to the Lantern Alcoves", "lantern-alcoves/hours", "go through to the Lantern Alcoves", "The Lantern Alcoves"),
         ("orchard", "w", 4.5, "go out to the Orchard Court", "orchard-court/hours", "go out to the Orchard Court", "The Orchard Court"),
         ("maps", "n", 5.0, "go in to the Cartographer's Room", "cartographers-room/hours", "go in to the Cartographer's Room", "The Cartographer's Room"),
         ("stair", "n", 19.0, "climb the Crooked Stair", "crooked-stair/hall", "climb the Crooked Stair", "The Crooked Stair")],
  props=[("grandclock", 12.0, 0.95), F("compass rose", 12.0, 5.0, 4.0, 4.0, 0.02, BRASS), F("bench a", 6.0, 6.6, 2.6, 0.6, 0.45, W_OAK), F("bench b", 18.0, 6.6, 2.6, 0.6, 0.45, W_OAK),
         ("clockcase", 2.0, "s", 0.7, 2.3, "#5a3a24"), ("clockcase", 22.0, "s", 0.7, 2.3, "#5a3a24"), ("clockcase", 9.0, "s", 0.7, 2.0, "#6a4a2a"),
         ("clockcase", 15.0, "s", 0.7, 2.6, "#4a3020")] +
        [("wallclock", x, "n", 2.6 + (i % 3) * 0.9, 0.3, (i * 70) % 360, (i * 130 + 40) % 360) for i, x in enumerate([2.5, 5.5, 8.0, 16.0, 18.5, 22.0])] +
        [("wallclock", x, "s", 4.2 + (i % 2) * 0.8, 0.34, (i * 95) % 360, (i * 170 + 20) % 360) for i, x in enumerate([5.5, 12.0, 18.5])] +
        L((3.0, 4.5), (8.0, 2.0), (16.0, 2.0), (21.0, 4.5), (8.0, 7.5), (16.0, 7.5)),
  windows=[("s", 4.0, 2.0), ("s", 20.0, 2.0)],
  things=[(12.0, 1.4, 1.4, "wind the great clock", "The key is as long as your arm. Three turns, and the whole hall answers: a hundred clocks strike at once, none of them the same hour, and it sounds like applause.", "The great clock in the Hall of Hours, which every clock answers"),
          (22.0, 1.5, 8.3, "look at the clock that runs backwards", "Its hands go widdershins, steadily, quite sure of themselves. The label says 'for those who are early'.", None),
          (12.0, 0.3, 5.0, "stand on the compass rose", "North to the forest, south to the sea, and in brass round the rim: 'all ways lead back to the hall, given time.'", None),
          (6.0, 0.7, 6.6, "sit on the bench and listen", "Ticking, tocking, a chime somewhere far off. You stop counting and just let the hall keep time for you.", None)]),
 "cartographers-room": dict(title="The Cartographer's Room", kind="halls", W=8.0, D=7.0, H=5.0, at=[-24, 0, -52],
  where="Ground floor, the north-west, off the Founders' Court",
  intro="Maps on every wall, maps in long drawers, maps on the ceiling, and in the middle a table with the whole castle drawn on it, still being argued over.",
  floor="#7a6248", wall="#c8b48a",
  doors=[("court", "e", 3.5, "go out to the Founders' Court", "founders-court/cart", "go out to the Founders' Court", "The Founders' Court"),
         ("hours", "s", 4.0, "go through to the Hall of Hours", "hall-of-hours/maps", "go through to the Hall of Hours", "The Hall of Hours")],
  props=[("maptable", 3.6, 3.0, 3.2, 2.0), ("mapwall", 4.0, "n", 2.2, 1.4, 1.6, 1), ("mapwall", 5.5, "w", 1.3, 1.1, 1.9, 2), ("mapwall", 2.0, "w", 1.2, 0.9, 1.7, 3), ("mapwall", 4.0, "s", 2.4, 1.2, 1.7, 4),
         F("globe", 6.8, 1.0, 0.7, 0.7, 1.2, "#4a6a7a"), F("plan chest", 0.5, 2.5, 0.8, 2.6, 1.0, W_OAK), F("stool", 3.6, 4.6, 0.5, 0.5, 0.6, DARK)] + L((1.5, 1.5), (6.5, 5.5), (2.0, 5.8)),
  windows=[("n", 6.5, 1.2)],
  things=[(3.6, 1.0, 3.0, "study the great map", "The whole castle, in five inks and three hands. A red thread runs from 'you are here' all the way to a little round room at the top of a tower, and someone has drawn a heart by it. In the margins, four tiny pencilled crosses, each labelled 'ask about this' and nothing more.", "The Cartographer's map of the whole castle"),
          (6.8, 1.3, 1.0, "spin the globe", "It spins, slows, and stops with your finger on a sea nobody has named. The Cartographer has pencilled in 'later'.", None),
          (0.5, 1.1, 2.5, "open a map drawer", "Plans of the castle from every century, and none of them agree. One has a whole wing labelled only 'here be cats'.", None)]),
 "crooked-stair": dict(title="The Crooked Stair", kind="halls", W=4.6, D=4.6, H=3.2, at=[-24, 4.8, -32],
  where="Between floors, the north-west, leaning against the library's west wall",
  intro="A landing on a stair that leans: the steps go up crooked and down crooked, the banister is polished by a thousand hands, and every way off it is a surprise.",
  floor="#6d4e30", wall="#b0a080",
  doors=[("hall", "w", 2.95, "go down the Crooked Stair", "hall-of-hours/stair", "go down to the Hall of Hours", "The Hall of Hours"),
         ("charms", "e", 2.3, "duck through the tapestry", "charms/stair", "duck through to Charms and Divination", "Charms and Divination"),
         ("up", "n", 2.3, "climb on up into the roof", "clerestory-walk/stair", "climb up to the Clerestory Walk", "The Clerestory Walk")],
  props=[F("steps", 2.3, 4.0, 3.2, 0.9, 0.5, "#5a3a28"), F("banister", 2.3, 3.45, 3.2, 0.08, 0.95, "#4a3020")] + L((0.6, 0.6), (4.0, 0.6)),
  windows=[("s", 3.9, 0.8)],
  things=[(2.3, 0.9, 3.4, "count the steps", "Twelve up. You count them going down: thirteen. You go up again: eleven. The stair seems pleased.", "The Crooked Stair, which never has the same number of steps"),
          (3.9, 1.6, 4.4, "look out of the leaning window", "The window leans one way and the courts below lean the other, so that it all comes out straight.", None)]),
 # ---- the rafters: a squeeze under the roof, round the top of the library, and the owls at its end
 "clerestory-walk": dict(title="The Clerestory Walk", kind="halls", W=26.0, D=1.6, H=2.6, at=[-14, 9.6, -22], door_size=(1.1, 2.2),
  where="Under the roof, high over the library's west side, from the Crooked Stair to the Top Balcony",
  intro="A plank walk under the rafters, one person wide, with little windows on both sides: on one the courts and the forest, on the other the library's lamps far below.",
  floor="#7a5a3a", wall="#8a7660",
  doors=[("stair", "w", 0.8, "go down the Crooked Stair", "crooked-stair/up", "go down the Crooked Stair", "The Crooked Stair"),
         ("balcony", "e", 0.8, "squeeze through the bookcase to the Top Balcony", "library-balcony/clerestory", "come out through the bookcase", "The Top Balcony"),
         ("owls", "n", 13.0, "climb the ladder to the Owl Loft", "owl-loft/walk", "climb to the Owl Loft", "The Owl Loft")],
  props=[F("rafter a", 6.0, 0.8, 0.2, 1.6, 0.2, "#4a3020", 2.3), F("rafter b", 13.0, 0.8, 0.2, 1.6, 0.2, "#4a3020", 2.3), F("rafter c", 20.0, 0.8, 0.2, 1.6, 0.2, "#4a3020", 2.3),
         F("ladder", 13.0, 0.12, 0.6, 0.06, 2.3, "#6a4a2a", 0.95)] + L((3.0, 0.15), (9.5, 1.45), (16.5, 0.15), (23.0, 1.45)),
  windows=[("n", 4.5, 0.8), ("s", 9.5, 0.8), ("n", 17.0, 0.8), ("s", 22.0, 0.8)],
  things=[(9.5, 1.6, 1.4, "look down into the library", "Straight down past three galleries to the hearth, and the top of somebody's head, reading. They have not looked up in an hour.", None),
          (17.0, 1.6, 0.2, "look out over the courts", "The Fountain Court, the Founders' sundial, the cedars beyond, all in the rain, all very small. You can see three ways you have never been.", None),
          (20.0, 2.1, 0.8, "read the name carved in the rafter", "'A. & E. were here, and were not supposed to be.' The carving is very old. The A has a small crown on it.", "A name carved in the Clerestory rafters")]),
 "owl-loft": dict(title="The Owl Loft", kind="halls", W=5.0, D=4.0, H=2.6, at=[-12, 9.6, -26],
  where="The very top of the north-west roof, up a ladder from the Clerestory Walk",
  intro="A low loft of straw and sloping rafters where the castle owls live, with one round window and a great many opinions about visitors.",
  floor="#8a7448", wall="#7a6448",
  doors=[("walk", "s", 2.5, "climb down to the Clerestory Walk", "clerestory-walk/owls", "climb down to the Clerestory Walk", "The Clerestory Walk")],
  props=[("bale", 0.8, 0.7, 1.2, 0.8, 0.5), ("bale", 4.2, 1.0, 1.0, 1.4, 0.5), ("bale", 0.8, 3.0, 1.0, 0.7, 0.45),
         ("straw", 2.5, 2.2, 1.1), ("straw", 4.1, 3.0, 0.6),
         F("perch post w", 1.1, 0.35, 0.1, 0.1, 1.55, "#5a3a24"), F("perch post e", 3.9, 0.35, 0.1, 0.1, 1.55, "#5a3a24"),
         F("perch", 2.5, 0.35, 2.9, 0.09, 0.09, "#5a3a24", 1.55), F("high perch", 0.35, 2.0, 0.09, 2.4, 0.09, "#5a3a24", 1.95), ("roundwin", "e", 1.55, 1.75, 0.38),
         ("owl", 1.6, 1.64, 0.35, 0, 1.0, "#8a6a48"), ("owl", 2.2, 1.64, 0.35, 0, 0.8, "#a08060"), ("owl", 2.75, 1.64, 0.35, 0, 1.1, "#7a5a3a"),
         ("owl", 3.4, 1.64, 0.35, 0, 0.7, "#c0a080"), ("owl", 0.35, 2.04, 2.0, 90, 0.95, "#d8d0c0")] + L((2.5, 1.5)),
  windows=[], deco=[("ridge", "#4a3020", 1.7)], wallmat="hall_plaster_c",
  things=[(2.5, 1.7, 0.4, "say good evening to the owls", "Five owls turn their heads together. The smallest hoots once, decides you are acceptable, and goes back to sleep on its neighbour.", "The castle owls, who decided you were acceptable"),
          (0.8, 0.6, 0.7, "sit on the straw bale", "Straw, the smell of rain on slate, the owls ruffling. Through the round window, the whole moonlit roof of the castle.", None)]),
 # ---- the bell wing (upstairs east): a whitewashed gallery of bells, and a turret over the sea
 "bell-gallery": dict(title="The Bell Gallery", kind="halls", W=20.0, D=4.0, H=5.0, at=[16, 7.6, 2],
  where="Second floor, east, over the East Hall, from the Headmaster's Office to the Gull Turret",
  intro="A long whitewashed gallery under the eaves, hung with bells of every size on painted ropes, full of sea light. When the wind is up they talk to each other.",
  floor="#9a8a70", wall="#e0d8c8",
  doors=[("office", "w", 2.0, "go through to the Headmaster's Office", "headmaster/bells", "go through to the Headmaster's Office", "The Headmaster's Office"),
         ("down", "s", 10.0, "slide down the bell-rope stair to the East Hall", "east-hall/bells", "go down to the East Hall", "The East Hall"),
         ("turret", "e", 2.0, "climb into the Gull Turret", "gull-turret/gallery", "climb into the Gull Turret", "The Gull Turret")] ,
  props=[("bell", x, 1.4 + (i % 2) * 1.2, yt, s, c) for i, (x, s, yt, c) in enumerate(
            [(3.0, 0.32, 4.1, "#c09a50"), (5.5, 0.24, 3.9, "#b08a40"), (8.0, 0.48, 4.25, "#b8903c"), (12.0, 0.28, 3.8, "#c09a50"), (14.5, 0.4, 4.15, "#b8903c"), (17.0, 0.2, 3.7, "#b08a40")])] +
        [F("bell beam", 10.0, 1.4, 19.4, 0.18, 0.2, "#4a3020", 4.5), F("bell beam 2", 10.0, 2.6, 19.4, 0.18, 0.2, "#4a3020", 4.5),
         ("seat", 10.0, 0.0, 2.4, 0), ("seaview", "s", 4.0, 2.2, 1.2, 3.4), ("seaview", "s", 16.0, 2.2, 1.2, 3.4)] + L((4.0, 0.2), (10.0, 3.8), (16.0, 0.2)),
  windows=[("n", 7.0, 1.0), ("n", 13.0, 1.0)], wallmat="hall_plaster_c", deco=[("wainscot", 0.6, "#8a9aa8")],
  things=[(8.0, 1.6, 2.6, "ring the great bell, softly", "A deep warm note that goes down through the floor. Far below, the East Hall answers with a hum, and a cat somewhere says 'mrrp'.", "The Bell Gallery's great bell, which the castle answers"),
          (5.5, 1.3, 1.4, "read the bell's name", "Each bell has a name painted on its rope: 'Muffin', 'The Admiral', 'Small Tom'. This one is 'Wren'. It is the newest. The rope at the far end, 'Small Tom', is the only one with no dust on it, and hangs a little crooked.", None),
          (10.0, 0.7, 0.4, "sit under the bells", "The wind finds the gallery and the bells murmur, not quite ringing, like a room of people about to laugh.", None)]),
 "gull-turret": dict(title="The Gull Turret", kind="halls", W=4.4, D=4.4, H=3.4, at=[36, 7.6, 2],
  where="Second floor, the castle's south-east corner, the end of the Bell Gallery",
  intro="A little round-shouldered turret room with windows on three sides and nothing but sea and gulls in them; a window seat runs all the way round.",
  floor="#8a7e6c", wall="#e8e0d0",
  doors=[("gallery", "w", 2.2, "go back to the Bell Gallery", "bell-gallery/turret", "go back to the Bell Gallery", "The Bell Gallery")],
  props=[F("window seat e", 4.1, 2.2, 0.5, 3.6, 0.42, "#e0d8c8"), F("seat cushion e", 4.1, 2.2, 0.42, 3.4, 0.1, "#7a3a3a", 0.42),
         F("window seat n", 2.2, 0.3, 3.0, 0.5, 0.42, "#e0d8c8"), F("seat cushion n", 2.2, 0.3, 2.8, 0.42, 0.1, "#3a5a7a", 0.42),
         F("window seat s", 2.7, 4.1, 2.2, 0.5, 0.42, "#e0d8c8"), F("seat cushion s", 2.7, 4.1, 2.0, 0.42, 0.1, "#7a3a3a", 0.42),
         ("spyglass", 3.0, 1.3, 90), ("seaview", "n", 2.2, 2.0, 1.0, 2.8), ("seaview", "e", 2.2, 2.6, 1.0, 2.8), ("seaview", "s", 2.7, 2.0, 1.0, 2.8),
         F("map of the coast", 0.08, 3.4, 0.04, 0.9, 0.7, "#d8c8a0", 1.3)] + L((2.2, 2.2)),
  windows=[], wallmat="hall_plaster_c", deco=[("ribs", "#d8d0bc", 2.6, 0.06), ("cornercols", 0.12, "#e8e0d0")],
  things=[(3.0, 1.3, 1.3, "look through the spyglass", "Sea, sea, a ferry, more sea, and then very small on a far headland, someone looking back at you through a spyglass. They wave.", "Someone waving back through the Gull Turret's spyglass"),
          (4.0, 0.7, 2.2, "curl up on the window seat", "Gulls hang on the wind at the glass, close enough to see their yellow eyes. Rain comes in grey veils off the sea and goes again.", None)]),
 # ---- the deep: a forest of pillars, a maze inside a room; and a sea-cut squeeze from the cistern to the cliffs
 "pillar-hall": dict(title="The Hall of Pillars", kind="halls", W=16.0, D=12.0, H=3.2, at=[4, -3.2, -2],
  where="Under the Entrance Hall and the library's great doors, between the Undercroft and the Deep Stacks",
  intro="A low forest of squat pillars holding up the whole front of the castle. Every way looks the same, except for the one lamp burning in the middle.",
  floor="#5a5048", wall="#6a6056",
  doors=[("undercroft", "w", 6.0, "go back to the Undercroft", "undercroft/pillars", "go back to the Undercroft", "The Undercroft"),
         ("stacks", "e", 6.0, "go through to the Deep Stacks", "deep-stacks/pillars", "go through to the Deep Stacks", "The Deep Stacks"),
         ("catacomb", "s", 8.0, "go down the narrow stair to the Catacomb", "catacomb/pillars", "go down to the Catacomb", "The Catacomb Chamber")],
  ceiling="#4a4036", lamp_scale=0.6,
  props=[("pillar", x, z, 0.3, 3.2) for x, z in [(x, z) for x in (3.0, 5.0, 11.0, 13.0) for z in (2.0, 4.0, 8.0, 10.0)] + [(3.0, 6.0), (13.0, 6.0), (8.0, 2.0), (8.0, 10.0)]] +
        [("brazier", 8.0, 6.0), F("screen a", 6.0, 3.0, 0.2, 1.4, 2.0, "#6a6056"), F("screen b", 10.0, 9.0, 0.2, 1.4, 2.0, "#6a6056"), F("screen c", 4.0, 9.0, 1.4, 0.2, 2.0, "#6a6056")] + L((1.0, 1.0), (15.0, 11.0)),
  windows=[],
  things=[(8.0, 1.2, 6.0, "trim the lamp in the middle", "The one lamp that is always lit. Somebody trims it every day; nobody has ever met them. Under the plinth: a saucer of milk, still cold.", "The lamp in the Hall of Pillars that somebody always trims"),
          (13.0, 1.4, 10.0, "read what is cut in the pillar", "A tally of marks, then: 'lost here 3 hours 1902. Found the lamp. Followed it. Fine.' Below it, scratched small: 'the warm one, north side'.", None)]),
 "drip-passage": dict(title="The Drip Passage", kind="halls", W=18.0, D=1.2, H=2.2, at=[-14, -5, 20], door_size=(0.95, 2.0),
  where="Inside the cliff, from the Tide Cistern out to the Cliff Garden",
  intro="A crack the sea cut through the cliff, so narrow your shoulders brush both sides, dripping, glittering, with a green glow of daylight far ahead.",
  floor="#4a5a58", wall="#5a6a66",
  doors=[("cistern", "w", 0.6, "squeeze back to the Tide Cistern", "tide-cistern/drip", "squeeze back to the Tide Cistern", "The Tide Cistern"),
         ("cliff", "e", 0.6, "push out through the ferns to the Cliff Garden", "cliff-garden/cave", "come out to the Cliff Garden", "The Cliff Garden")],
  props=[F("rock pool", 9.0, 1.0, 1.0, 0.3, 0.08, "#2f5a5a"), F("shell shelf", 13.0, 0.06, 0.6, 0.12, 0.2, "#d8d0c0", 1.2)] + L((4.0, 0.15), (13.0, 1.05)),
  windows=[],
  things=[(9.0, 0.3, 1.0, "look in the rock pool", "A tiny crab, an anemone like a red button, and your own face, looking surprised to be here.", "A rock pool deep inside the cliff"),
          (13.0, 1.4, 0.2, "look at the shell shelf", "Shells laid in a careful row by someone, smallest to largest. You add a pebble at the end. It looks right.", None)]),
 # ---- the secrets (9 Dec 2026): five rooms off the map, each behind a door you have to wonder about; one is a shortcut
 "copyists-chute": dict(title="The Copyists' Chute", kind="halls", W=22.0, D=1.6, H=2.4, at=[16, -3.2, -2], door_size=NARROW,
  where="Inside the walls, from the Bindery up to the Scriptorium",
  intro="A bare plastered tunnel with a little hand-cart parked against the wall, built so that mended books can go up and fresh copies come down without anyone walking the long way round.",
  floor="#5a4c3c", wall="#9a8a70",
  doors=[("bindery", "w", 0.7, "go down to the Bindery", "bindery/chute", "come out behind the book press", "The Bindery"),
         ("scriptorium", "e", 0.7, "go up to the Scriptorium", "scriptorium/chute", "slip out between the tall windows", "The Scriptorium")],
  props=[F("hand cart", 8.0, 0.3, 1.1, 0.4, 0.5, "#6a4a2a")] + L((5.0, 0.8), (17.0, 0.8)),
  windows=[],
  things=[(8.0, 0.6, 0.45, "push the hand-cart", "It rolls away on its rails with a long contented rumble and comes back by itself a minute later, carrying a lavender biscuit nobody ordered.", "The Copyists' Chute, which is twenty minutes shorter"),
          (14.0, 1.2, 0.2, "read the chalk on the plaster", "'Books UP, ink DOWN. Do not ride the cart. (Wynn did, once. It was fine.)'", None)]),
 "trimmers-cell": dict(title="The Lamp-Trimmer's Cell", kind="halls", W=3.4, D=2.8, H=2.5, at=[10, -3.2, -6],
  where="Behind one of the pillars in the Hall of Pillars",
  intro="A cell the size of a cupboard with a cot, a kettle and a shelf of lamp oil, where whoever keeps the Hall of Pillars lamp lit has been keeping it lit for a very long time.",
  floor="#5a5048", wall="#7a6c5a",
  doors=[("pillars", "s", 1.7, "go back out into the Hall of Pillars", "pillar-hall/cell", "step through the warm pillar", "The Hall of Pillars")],
  props=[F("cot", 2.4, 1.0, 1.7, 0.8, 0.4, "#7a5a3a"), F("oil shelf", 0.2, 1.4, 0.35, 1.8, 1.4, "#4a3a2a"), F("kettle table", 1.0, 0.4, 0.8, 0.5, 0.6, "#5a4a3a")] + L((1.7, 1.4)),
  windows=[],
  things=[(2.4, 0.6, 1.0, "read the lamp-trimmer's book", "A column of dates going back a century. Today's says: 'Trimmed. Milk left. The grey cat came and sat on the cot as if she paid for it.' Every page is signed in a different hand, and every one ends 'kept it lit'.", "The lamp-trimmer's book, kept for a hundred years"),
          (1.0, 0.7, 0.4, "pour yourself the tea that is already warm", "Someone has just stepped out. The tea is exactly the right temperature and there is a second cup, which you take to be for you.", None)]),
 "cartographers-closet": dict(title="The Cartographer's Closet", kind="halls", W=3.0, D=2.4, H=2.5, at=[-24, 0, -55],
  where="Behind the map drawer marked 'Misc.', off the Cartographer's Room",
  intro="A closet no bigger than a wardrobe, papered with one enormous map, pinned with red thread: the map the Cartographer does not show to visitors.",
  floor="#7a6248", wall="#c8b48a",
  doors=[("maps", "s", 1.5, "go back out through the drawer", "cartographers-room/closet", "slide aside the drawer marked 'Misc.'", "The Cartographer's Room")],
  props=[("mapwall", 1.5, "n", 1.6, 2.2, 1.4, 5), F("stool", 2.55, 0.9, 0.4, 0.4, 0.5, "#2a2623")] + L((0.45, 0.5)),
  windows=[],
  things=[(1.5, 1.4, 0.2, "study the red-thread map", "The castle as it really is: threads from a bindery to a scriptorium, a warm pillar in the dark, a trunk of costumes, a rope nobody rings. At the bottom, in pencil: 'And one more I am not telling.'", "The Cartographer's secret map"),
          (2.55, 0.6, 0.9, "sit on the stool", "A closet this small is the best place in the castle to think. Through the paper you can hear the Cartographer arguing happily with the table.", None)]),
 "ringers-nook": dict(title="The Ringers' Nook", kind="halls", W=3.6, D=3.0, H=2.6, at=[32.7, 7.6, -1.6],
  where="Behind the one bell rope nobody pulls, off the Bell Gallery",
  intro="A snug loft where the bell-ringers sleep off the practice: a hammock slung between the beams, a crate with a kettle on it, and the sea wind talking quietly in the bells outside.",
  floor="#8a7a60", wall="#d8d0c0",
  doors=[("gallery", "s", 1.8, "go back out to the Bell Gallery", "bell-gallery/nook", "lift the rope marked 'Small Tom'", "The Bell Gallery")],
  props=[F("hammock", 1.8, 1.0, 2.2, 0.7, 0.45, "#8a4a3a", 0.5), F("hammock post w", 0.5, 1.0, 0.1, 0.1, 1.5, "#5a3a24"), F("hammock post e", 3.1, 1.0, 0.1, 0.1, 1.5, "#5a3a24"),
         F("kettle crate", 1.0, 2.5, 0.7, 0.6, 0.55, "#6a4a2a")] + L((1.8, 1.8)),
  windows=[],
  things=[(1.8, 0.7, 1.0, "lie back in the hammock", "It sways, the beams creak, and every bell in the gallery answers the wind with one soft note. You are asleep in a minute, and nobody minds.", "The Ringers' Nook hammock"),
          (1.0, 0.7, 2.5, "look at the ringers' roster", "A list pinned over the crate, nine names long. Every name has 'Small Tom' written after it in a different hand, as if each of them had been him.", None)]),
 "green-room": dict(title="The Green Room", kind="halls", W=4.4, D=3.0, H=2.5, at=[1.8, -3.2, 0],
  where="Behind the trunk in the Undercroft, where the school play is kept",
  intro="A cramped dressing room under the stairs: a rail of costumes, a mirror ringed with candle stubs, and a stage-door smell of greasepaint and dust that has not changed in a century.",
  floor="#5a4a3a", wall="#6a7a60",
  doors=[("undercroft", "s", 2.2, "go back out to the Undercroft", "undercroft/green", "crawl in behind the old trunk", "The Undercroft")],
  props=[F("costume rail", 2.2, 0.4, 3.0, 0.3, 1.6, "#4a3a2a"), F("dressing table", 3.6, 1.8, 1.2, 0.6, 0.8, "#5a3a28"), F("mirror", 3.6, 2.35, 0.9, 0.06, 1.1, "#7a8a90", 0.9)] + L((1.2, 1.8)),
  windows=[],
  things=[(3.6, 1.2, 2.2, "look in the dressing mirror", "Your reflection takes a bow a moment after you, then looks round at the empty audience and seems quite pleased with it.", "The Green Room's mirror, which bows"),
          (2.2, 1.2, 0.4, "go through the costume rail", "A cloak of stars, a paper crown, a moth-eaten dragon's tail, and one coat that fits perfectly and has your name pinned in the collar in a hand you do not recognise.", None)]),
}

# new doors in rooms that are already built (make_maze_rooms.py, phase_rooms.py, hub_rooms.py): room -> door tuples, in their format
DOORS = {
 "portrait-hall": [("whisper", "n", 11.0, "press the carved rose in the panelling", "whispering-passage/portrait", "slip into the Whispering Passage", "A panel that is not a panel")],
 "undercroft": [("whisper", "s", 11.0, "climb the worn steps into the walls", "whispering-passage/undercroft", "climb into the Whispering Passage", "The Whispering Passage"),
                ("pillars", "s", 2.5, "go through to the Hall of Pillars", "pillar-hall/undercroft", "go through to the Hall of Pillars", "The Hall of Pillars"),
                ("green", "n", 6.0, "crawl in behind the old trunk", "green-room/undercroft", "crawl into the Green Room", "A gap behind the trunk")],
 "lantern-alcoves": [("hours", "s", 22.0, "go through to the Hall of Hours", "hall-of-hours/alcoves", "go through to the Hall of Hours", "The Hall of Hours")],
 "orchard-court": [("hours", "n", 12.5, "go in to the Hall of Hours", "hall-of-hours/orchard", "go in to the Hall of Hours", "The Hall of Hours")],
 "charms": [("stair", "w", 5.0, "slip behind the star tapestry", "crooked-stair/charms", "slip out to the Crooked Stair", "The Crooked Stair")],
 "library-balcony": [("clerestory", "s", 6.0, "pull the red book that is not a book", "clerestory-walk/balcony", "go up through the bookcase", "A bookcase that is a door")],
 "headmaster": [("bells", "s", 0.9, "go through to the Bell Gallery", "bell-gallery/office", "go through to the Bell Gallery", "The Bell Gallery")],
 "east-hall": [("bells", "n", 4.5, "climb the bell-rope stair", "bell-gallery/down", "climb to the Bell Gallery", "The Bell Gallery")],
 "deep-stacks": [("pillars", "n", 2.0, "go through to the Hall of Pillars", "pillar-hall/stacks", "go through to the Hall of Pillars", "The Hall of Pillars")],
 "catacomb": [("pillars", "n", 1.5, "climb the narrow stair to the Hall of Pillars", "pillar-hall/catacomb", "climb to the Hall of Pillars", "The Hall of Pillars")],
 "tide-cistern": [("drip", "s", 6.2, "lift the grating and squeeze into the crack", "drip-passage/cistern", "squeeze into the Drip Passage", "The Drip Passage")],
 "cliff-garden": [("cave", "n", 5.0, "part the ferns at the foot of the cliff", "drip-passage/cliff", "go into the Drip Passage", "A crack in the cliff")],
 # the secrets
 "bindery": [("chute", "e", 2.3, "lean on the book press until it swings", "copyists-chute/bindery", "squeeze into the Copyists' Chute", "A book press that is a door")],
 "scriptorium": [("chute", "s", 4.75, "press the plaster between the tall windows", "copyists-chute/scriptorium", "slip into the Copyists' Chute", "A wall that gives")],
 "pillar-hall": [("cell", "n", 9.5, "lay a hand on the one pillar that is warm", "trimmers-cell/pillars", "step into the Lamp-Trimmer's Cell", "A pillar that is warm")],
 "cartographers-room": [("closet", "n", 1.5, "slide aside the drawer marked 'Misc.'", "cartographers-closet/maps", "crawl into the Cartographer's Closet", "A drawer marked 'Misc.'")],
 "bell-gallery": [("nook", "n", 18.5, "lift the rope marked 'Small Tom'", "ringers-nook/gallery", "climb into the Ringers' Nook", "A bell rope that lifts")],
}
# a door that said it was locked now opens (same key and place, so its way back stays where it was)
REPLACE = {
 ("founders-court", "cart"): ("cart", "w", 2.6, "open the Cartographer's door", "cartographers-room/court", "go in to the Cartographer's Room", "The Cartographer's Room"),
}

# a bookcase that is a door: the Top Balcony's wall of books opens where its door is (a gap you can walk into, as wide as the door)
SPLIT = {("library-balcony", "bookcases"): (5.35, 6.65)}

AT = {rid: r["at"] for rid, r in ROOMS.items()}


def wire(rooms):
    """Put the new doors into the rooms that are already there, before anything is built."""
    for rid, doors in DOORS.items():
        have = {d[0] for d in rooms[rid]["doors"]}
        rooms[rid]["doors"] = list(rooms[rid]["doors"]) + [d for d in doors if d[0] not in have]
    for (rid, key), door in REPLACE.items():
        rooms[rid]["doors"] = [door if d[0] == key else d for d in rooms[rid]["doors"]]
    for (rid, name), (x0, x1) in SPLIT.items():
        props = []
        for p in rooms[rid]["props"]:
            if p[0] == "furn" and p[1] == name:
                _, nm, x, z, w, d, h, col, y0 = p
                a, b = x - w / 2, x + w / 2
                props += [F(nm, (a + x0) / 2, z, x0 - a, d, h, col, y0), F(nm + " east", (x1 + b) / 2, z, b - x1, d, h, col, y0)]
            else:
                props.append(p)
        rooms[rid]["props"] = props
