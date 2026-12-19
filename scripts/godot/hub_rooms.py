"""The hub plan (8 Dec 2026, design bible row 88): the Entrance Hall sits in the middle of the castle's front, and the castle
spreads out from it in every direction and on every level. Nothing opens in a line off one corridor: each way out of the hall
is a short hall, then an alcove where the ways part, then more halls and the rooms beyond, with loops between the wings.

    west:  Entrance Hall > the Portrait Hall (Dining Hall off it) > the Candle Alcove > West Corridor, Herb Garth, Washing Court
    east:  Entrance Hall > the East Hall (Post Room off it) > the Lamp Alcove > Cloister Walk, Scriptorium, Sea Terrace
    down:  the East Hall's undercroft stair > the Undercroft Hall > Wine Cellar (and the kitchen), Deep Stacks (and the archive)
    north: the Library's great doors; up: the gallery stair (Wren Tower's hallway) and the Headmaster's stair; south: the Sea Terrace

The new halls and alcoves are built like the other labyrinth rooms (make_maze_rooms.py imports this file). AT is every room's
place on the one castle plan: metres, x east, z south (the sea), origin the Entrance Hall's north-west corner, y the floor's
height. The compass in each room points from its place to Wren Tower's ('circle')."""
from phase_rooms import F, L, W_OAK, DARK, BRASS

PAINT = "#6a4a3a"

ROOMS = {
 "portrait-hall": dict(title="The Portrait Hall", kind="halls", W=17.0, D=3.0, H=3.8, at=[-17, 0, 2.2],
  where="Ground floor, west of the Entrance Hall",
  intro="A long hall of dark panelling hung with sleepy portraits, window seats on the sea side and a lamp in every bay.",
  floor="#6d4e30", wall="#a89478",
  doors=[("hall", "e", 1.5, "go east to the Entrance Hall", "entrance-hall/dining", "go back to the Entrance Hall", "The Entrance Hall"),
         ("dining", "n", 9.0, "go in to the Grand Dining Hall", "dining-hall/hall", "go in to the Grand Dining Hall", "The Grand Dining Hall"),
         ("alcove", "w", 1.5, "go on to the Candle Alcove", "candle-alcove/hall", "go on to the Candle Alcove", "The Candle Alcove")],
  props=[("seat", 5.0, 3.0, 2.0, 180), ("seat", 13.0, 3.0, 2.0, 180),
         ("portrait", 3.0, "n", 1.2, 1.5, 1.2, 0), ("portrait", 6.0, "n", 1.0, 1.3, 1.3, 1), ("portrait", 9.2, "n", 0.8, 1.0, 1.5, 3),
         ("portrait", 13.0, "n", 1.4, 1.7, 1.1, 2), ("portrait", 15.6, "n", 0.9, 1.2, 1.35, 4)] + L((2.5, 1.5), (7.5, 1.5), (11.0, 1.5), (15.0, 1.5)),
  windows=[("s", 5.0, 1.4), ("s", 13.0, 1.4)],
  things=[(3.0, 1.9, 0.3, "look at the portraits", "Headmasters and cooks and one very old cat, all painted asleep. As you pass, the cat opens one eye.", "The Portrait Hall's cat, who watches you go by"),
          (13.0, 1.0, 2.5, "sit in the window seat", "The sea through rain-streaked glass, the lamps behind you, and a portrait snoring very softly.", None)]),
 "candle-alcove": dict(title="The Candle Alcove", kind="halls", W=6.0, D=6.0, H=3.6, at=[-23, 0, 2.5],
  where="Ground floor, the west wing, where the Portrait Hall ends",
  intro="A little vaulted alcove where four ways meet, with a tall iron stand of candles in the middle and a cushioned bench in the corner.",
  floor="#7a6a58", wall="#b8a98a",
  doors=[("hall", "e", 3.0, "go back along the Portrait Hall", "portrait-hall/alcove", "go back along the Portrait Hall", "The Portrait Hall"),
         ("corridor", "n", 3.0, "climb the back steps to the West Corridor", "west-corridor/alcove", "climb to the West Corridor", "The West Corridor"),
         ("garth", "w", 3.0, "go out to the Herb Garth", "herb-garth/north", "go out to the Herb Garth", "The Herb Garth"),
         ("washing", "s", 3.0, "go down the laundry stair", "washing-court/north", "go down to the Washing Court", "The Washing Court")],
  props=[("candles", 3.0, 3.0), F("bench", 0.9, 5.1, 1.2, 0.6, 0.45, W_OAK)] + L((1.0, 1.0), (5.0, 5.0)),
  windows=[],
  things=[(3.0, 1.5, 3.0, "light a candle on the stand", "You light one from another. There are always exactly as many lit as there are people in the castle tonight, give or take a cat.", "The Candle Alcove's stand, a candle for everyone in"),
          (0.9, 0.6, 5.1, "rest on the corner bench", "Four ways go off into lamplight. From one comes the smell of soap, from another herbs, from another supper.", None)]),
 "east-hall": dict(title="The East Hall", kind="halls", W=14.4, D=3.0, H=3.8, at=[14.6, 0, 4.2],      # (0.6 off the hall: the arch between, vistas.py)
  where="Ground floor, east of the Entrance Hall",
  intro="A broad stone hall with a worn red runner, a long settle against the wall and a stair going down into warm dark halfway along.",
  floor="#8a7e6c", wall="#c2b49a",
  doors=[("hall", "w", 1.5, "go west to the Entrance Hall", "entrance-hall/cloister", "go back to the Entrance Hall", "The Entrance Hall"),
         ("post", "s", 5.0, "go in to the Post Room", "post-room/out", "go in to the Post Room", "The Post Room"),
         ("down", "n", 9.0, "go down the undercroft stair", "undercroft/up", "go down to the Undercroft", "The Undercroft"),
         ("alcove", "e", 1.5, "go on to the Lamp Alcove", "lamp-alcove/hall", "go on to the Lamp Alcove", "The Lamp Alcove")],
  props=[("seat", 11.5, 3.0, 2.2, 180), F("runner", 7.5, 1.5, 13.0, 1.0, 0.025, "#7a3030"), ("seaview", "s", 11.5, 1.8, 1.0, 2.8)] + L((3.0, 1.5), (7.0, 1.5), (12.5, 1.5)),
  windows=[], deco=[("tiles", "#a8987c", 0.5), ("wainscot", 1.0, "#5a3a28"), ("ribs", "#b4a88e", 2.7, 0.07), ("banners", [("n", 2.2, "#7a3030"), ("n", 6.7, "#2f5a4a"), ("n", 12.0, "#7a3030"), ("s", 2.5, "#2f5a4a"), ("s", 8.0, "#7a3030"), ("s", 14.0, "#2f5a4a")], 1.3, 1.3)],
  things=[(11.5, 1.0, 2.5, "sit on the settle", "Boots go by, and a trolley of books, and someone humming. Everybody passes through the East Hall sooner or later.", None),
          (9.0, 1.2, 0.4, "listen at the undercroft stair", "Warm air comes up the steps, smelling of old paper and wine, and very far down, water.", None)]),
 "lamp-alcove": dict(title="The Lamp Alcove", kind="halls", W=6.0, D=6.0, H=3.6, at=[29, 0, 4.5],
  where="Ground floor, the east wing, where the East Hall ends",
  intro="A round-shouldered alcove where four ways part, hung with coloured glass lamps, a cushioned window bench under the sea window.",
  floor="#8a7e6c", wall="#c9bfa8",
  doors=[("hall", "w", 3.0, "go back along the East Hall", "east-hall/alcove", "go back along the East Hall", "The East Hall"),
         ("cloister", "n", 3.0, "go up to the Cloister Walk", "cloister-walk/hall", "go up to the Cloister Walk", "The Cloister Walk"),
         ("scriptorium", "e", 3.0, "go in to the Scriptorium", "scriptorium/cloister", "go in to the Scriptorium", "The Scriptorium"),
         ("terrace", "s", 3.0, "go down the steps to the Sea Terrace", "sea-terrace/east", "go down to the Sea Terrace", "The Sea Terrace")],
  props=[F("lamp table", 3.0, 3.0, 0.7, 0.7, 0.75, "#5a4a3a"), ("seat", 5.0, 6.0, 1.4, 180), ("seaview", "s", 5.0, 1.4, 1.2, 2.7),
         ("lampglass", 1.2, 1.2, 2.3, "#d04a3a", [1.0, 0.3, 0.2]), ("lampglass", 4.8, 1.2, 2.3, "#4aa860", [0.3, 0.9, 0.4]),
         ("lampglass", 1.2, 3.0, 2.0, "#e0a030", [1.0, 0.7, 0.2]), ("lampglass", 3.0, 4.6, 2.2, "#4a78d0", [0.3, 0.5, 1.0])] + L((1.0, 5.0)),
  windows=[], deco=[("tiles", "#a8987c", 0.5), ("ribs", "#b4a88e", 2.5, 0.08), ("cornercols", 0.14, "#c9bfa8"), ("wainscot", 0.9, "#5a3a28")],
  things=[(3.0, 1.0, 3.0, "look at the coloured lamps", "Red, green, amber, blue: one for each way out. Someone has tied a ribbon to the blue one, which goes to the sea.", "The Lamp Alcove's lamps, one colour for each way"),
          (5.0, 0.6, 5.2, "rest on the window bench", "The terrace below, the sea beyond, and the four ways waiting. No hurry to choose.", None)]),
 "undercroft": dict(title="The Undercroft", kind="halls", W=14.0, D=3.0, H=3.0, at=[-2, -3.2, 3],
  where="Under the Entrance Hall, down the East Hall's stair",
  intro="A low vaulted passage under the hall, lit by hanging lanterns, with a stair down at one end and the cellars at the other.",
  floor="#6a5a48", wall="#8a7a64",
  doors=[("up", "n", 11.0, "climb the stair to the East Hall", "east-hall/down", "climb to the East Hall", "The East Hall"),
         ("cellar", "w", 1.5, "go through to the Wine Cellar", "wine-cellar/hall", "go through to the Wine Cellar", "The Wine Cellar"),
         ("stacks", "e", 1.5, "go down the long stair to the Deep Stacks", "deep-stacks/stair", "go down to the Deep Stacks", "The Deep Stacks")],
  props=[F("barrels", 5.0, 2.6, 2.0, 0.7, 0.9, "#6a4a2a"), F("old trunk", 8.5, 0.4, 1.0, 0.6, 0.6, DARK)] + L((3.0, 1.5), (7.0, 1.5), (11.5, 1.5)),
  windows=[],
  things=[(8.5, 0.7, 0.4, "look in the old trunk", "Costumes from a school play: a paper crown, a wooden sword, a moth-eaten dragon's head that still looks pleased with itself. A draught comes from the gap behind it, smelling of greasepaint.", "The Undercroft's trunk of old play costumes"),
          (5.0, 1.1, 2.6, "listen to the vault", "Footsteps cross the Entrance Hall right over your head, and the boards above answer them, one by one.", None)]),
}

# where each room sits on the castle plan (see the top of this file). The tower's landings, your room and its attic are stacked
# on Wren Tower at the Library's south-west corner; the rooms off the Library keep their places to it.
# The arches (vistas.py ARCHES) meet on the plan with a 0.6 m wall between: the Library's great-doors wall (its own z -1.4, mirrored)
# 0.6 north of the hall's, the East Hall 0.6 east of it, the Fountain Court 0.6 north of the Cloister Walk.
TOWER = [-6.0, -2.0]
AT = {
 "entrance-hall": [0, 0, 0], "sea-terrace": [-4, 0, 13], "cliff-garden": [-1, -4, 27], "boathouse": [16, -6, 30], "cove-hut": [-7, -6, 30],
 "library": [-2, 0, -13.3], "library-balcony": [-1, 9.6, -13.7], "library-restricted": [11, 9.6, -13.7], "study": [3, 7.6, -1],
 "elenwes-room": [-11, 7.6, 2], "charms": [-21, 4.8, -9], "bath": [-30, 7.2, -6],
 "tower-door": [TOWER[0], -1.6, TOWER[1]], "tower-kettle": [TOWER[0], 1.2, TOWER[1]], "tower-greenhouse": [TOWER[0], 4.0, TOWER[1]],
 "tower-coats": [TOWER[0], 6.8, TOWER[1]], "circle": [TOWER[0], 9.6, TOWER[1]], "attic": [TOWER[0], 12.6, TOWER[1] - 2],
 "rooftops": [-4, 12, -20], "moonwell-pavilion": [8, 14, -44], "headmaster": [8, 7.6, 2],
 # west
 "portrait-hall": [-17, 0, 2.2], "dining-hall": [-23, 0, -10], "kitchen": [-32, 0, -9], "candle-alcove": [-23, 0, 2.5],
 "herb-garth": [-36, 0, 0], "washing-court": [-24, 0, 10], "laundry": [-12, 0, 13], "infirmary": [-33, 0, 11],
 "west-corridor": [-42, 0, -17], "potion-lab": [-50, 0, -20], "greenhouse": [-51, 4.8, -21], "orchard-court": [-48, 0, -33],
 "lecture-hall": [-18, 0, -26], "spell-gallery": [-32, 0, -24],
 # north
 "lantern-alcoves": [-14, 0, -30], "founders-court": [-2, 0, -48], "apiary-court": [28, 0, -42],
 # east
 "east-hall": [14.6, 0, 4.2], "post-room": [19, 0, 9], "lamp-alcove": [29, 0, 4.5], "scriptorium": [35, 0, 4.5],
 "cloister-walk": [17, 0, -14], "fountain-court": [16, 0, -25.6], "tree-court": [31, 0, -27], "garden": [43, 0, -33],
 "common-room": [27, 0, -10.8], "rain-room": [37, 0, -10], "observatory": [47, 9.6, -15],
 # down
 "undercroft": [-2, -3.2, 3], "wine-cellar": [-24, -3.2, -6], "tide-cistern": [-24, -6.4, -9], "dungeon-archive": [-12, -6.4, -8],
 "catacomb": [-12, -9.6, -1], "deep-stacks": [2, -6.4, -10], "bindery": [14, -6.4, -9],
}
