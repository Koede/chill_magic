"""The hidden rooms (milestone 4, FWI-326, 10 Dec 2026). Forest: "fewer, better discoveries, mostly rooms or room
features, not random items", and then "more rooms, you will make them all fun and unique and functional and worth my
time", "full of charm". So the castle's discoveries are now rooms: each small, each reached by a way you have to find (a
bookcase, a panel, a hatch: data/passages.json, scripts/passages.gd), each with one working thing that really does
something and is worth coming back to (scripts/wing_<id>.gd, on scripts/hidden_room.gd). The clue to each lives somewhere
else in the castle.

ROOMS are built by make_maze_rooms.py like the labyrinth rooms (same format as labyrinth_rooms.py). WAYS are the hidden
ways in: written into data/passages.json by write_ways() (the links whose id starts "hr_" are this file's; the rest of
that file is left alone). Characters stay affectionate; nothing here is sexual."""
import json, pathlib
from phase_rooms import F, L, W_OAK, DARK, BRASS

GAME = pathlib.Path(__file__).resolve().parents[2] / "godot/CircleRoom"

import math


def solid(x0, z0, x1, z1):
    return ("solid", x0, z0, x1, z1)


def ring(cx, cz, r, n, start=0.0):
    """n points round a circle (0 is towards +z, the way you came in)"""
    return [(round(cx + r * math.sin(start + k * 2 * math.pi / n), 3), round(cz + r * math.cos(start + k * 2 * math.pi / n), 3)) for k in range(n)]


def way(rid, host, host_end, room_end, name, journal, through, arrive_say):
    """a hidden way from a host room into a hidden room (passages.gd): each end is in its own room's coordinates"""
    return {"id": "hr_" + rid, "name": name, "journal": journal, "through": through, "arrive_say": arrive_say,
            "ends": {host: host_end, rid: room_end}}


def back(at, face, opens="It opens again from this side, easily, as if glad to.", **kw):
    """the hidden room's own end of its way: plain, no secret about it from inside"""
    e = {"kind": "jib", "at": at, "face": face, "find": "go back the way you came", "go": "go back the way you came", "opens": opens}
    e.update(kw)
    return e


SILENT = "#3a2a20"
ROOMS = {
 # ---- 1. above the Ringers' Nook: the castle's music box
 "tune-barrel": dict(title="The Tune Barrel", kind="halls", W=6.0, D=6.0, H=4.2, at=[32.0, 10.4, -4.6], hidden=True, spawn=(3.0, 4.8, 0.0),
  where="Above the Ringers' Nook, in the bell works over the Bell Gallery",
  intro="The bell works: a great pinned barrel on an iron spindle, a comb of five little hammers wired to the five bells below, a stone weight on a chain, and a louvred window over the whole Bell Gallery.",
  floor="#5a4632", wall="#6a5640", doors=[],
  props=[solid(2.0, 1.6, 4.0, 3.6), F("oil shelf", 5.6, 3.0, 0.5, 1.4, 1.1, SILENT), F("peg tin bench", 5.2, 5.6, 1.2, 0.5, 0.6, W_OAK),
         F("ringer's stool", 0.8, 4.6, 0.4, 0.4, 0.5, DARK)] + L((0.8, 0.8), (5.2, 0.8), (0.8, 5.2)),
  windows=[("n", 3.0, 1.4)],
  things=[(x, 1.35, z, f"beat {k + 1} of 12: pin a bell", "", None) for k, (x, z) in enumerate(ring(3.0, 2.6, 1.35, 12))] + [
          (5.3, 1.15, 0.9, "let the weight go", "", None),
          (0.7, 1.35, 1.0, "turn the watch dial", "", None),
          (0.7, 1.05, 1.7, "lock this tune to the watch", "", None),
          (5.2, 0.8, 5.3, "sweep the barrel clean", "", None),
          (1.0, 0.9, 5.3, "read the ringers' pinning book", "", None),
          (3.0, 1.6, 0.3, "look down through the louvres",
           "The whole Bell Gallery below you, ropes and all, and the five bells close enough to touch: Tom, Agnes, Little Ned, the Brothers. They hum faintly in the draught, waiting to be told what to play.", None)]),
 # ---- 2. behind the oilskin pegs in the Gull Turret: a game left in the middle three hundred years ago
 "adjourned-game": dict(title="The Adjourned Game", kind="halls", W=2.6, D=4.4, H=2.6, at=[40.4, 7.6, 2.0], hidden=True, spawn=(1.3, 3.3, 0.0),
  where="Inside the thickness of the Gull Turret's wall, over the sea",
  intro="A bay in the thickness of the oldest wall, ending in a slit window full of sea. A stone ledge with twelve hollows and two bowls worn into it by three centuries of thumbs, sea-glass marbles in the hollows, a chalk tally on the wall, and somebody's stool pushed back as if they will be right back.",
  floor="#4a5040", wall="#6e6c5e", doors=[],
  props=[F("stone board", 1.3, 1.65, 2.3, 0.55, 0.78, "#6a665c")] + L((0.4, 3.8)),
  windows=[("n", 1.3, 0.5)],
  things=[(round(0.47 + k * 0.33, 2), 0.82, 1.84, f"hollow {k + 1}: sow its marbles", "", None) for k in range(6)] + [
          (1.3, 0.95, 2.6, "set them up again", "", None),
          (2.35, 1.1, 1.45, "raise an eyebrow", "", None),
          (0.1, 1.5, 2.5, "read the tally wall", "", None),
          (2.5, 1.4, 2.9, "read the slate of rules", "", None),
          (1.3, 1.5, 0.15, "look out of the slit window",
           "Sea, all the way down, and gulls riding the updraught at the level of your nose. Whoever sat here could watch the boats come in and still not lose track of the game.", None)]),
 # ---- 3. through the Green Room's mirror: a real theatre the size of a classroom
 "playhouse": dict(title="The Understairs Playhouse", kind="halls", W=6.0, D=9.0, H=4.5, at=[6.2, -3.2, -4.0], hidden=True, spawn=(1.2, 3.6, 1.5708),
  where="Under the great stair, behind the Green Room in the Undercroft",
  intro="A real theatre, small enough to whisper across: twelve worn plush seats in three rows, a little stage with a red curtain, floating candles for house lights, and in the prompt corner three painted wheels.",
  floor="#3a2422", wall="#4a2626", doors=[],
  props=[F("stage", 3.0, 1.25, 6.0, 2.5, 0.6, "#4a3020"), F("row A", 3.0, 5.0, 4.0, 0.55, 0.45, "#6a1c1c"), F("row B", 3.0, 6.1, 4.0, 0.55, 0.5, "#6a1c1c"),
         F("row C", 3.0, 7.2, 4.0, 0.55, 0.55, "#6a1c1c"), F("prompt desk", 5.55, 3.4, 0.7, 1.0, 0.95, "#3a2418")] + L((0.6, 8.4), (5.4, 8.4)),
  windows=[],
  things=[(5.75, 1.25, 3.0, "turn the SCENE wheel", "", None),
          (5.75, 1.25, 3.4, "turn the PLAYER wheel", "", None),
          (5.75, 1.25, 3.8, "turn the ENDING wheel", "", None),
          (5.2, 1.0, 4.3, "ring for curtain up", "", None),
          (0.12, 1.5, 6.3, "read the reviews on the playbill wall", "", None),
          (4.5, 0.75, 7.55, "look at the brass plate on seat C4",
           "A little brass plate, polished by a great many sleeves: 'Reserved. W.' The plush is pressed into the shape of someone who sits very still and laughs at the right places.", None)],
  seats=[("sit in the front row", 3.0, 5.25, 0.45, 0.0, "You sink into the plush. From here the stage is all there is.", None, 0.05)]),
 # ---- 4. behind the too-neat ivy in the Garden: a glass lean-to with the Founders' vine
 "vine-house": dict(title="The Vine House", kind="halls", W=9.0, D=2.8, H=3.4, at=[43.0, 0.0, -36.2], hidden=True, spawn=(7.8, 1.4, -1.5708),
  where="Behind the ivy on the Garden's north wall, against the warm brickwork",
  intro="A long glass lean-to against a warm brick wall, rain running down the sloping panes. Iron vine-eyes stud the brickwork in a grid, and from a gnarled trunk at one end a single green shoot is waiting to be told where to go.",
  floor="#5a4a3a", wall="#8a5040", doors=[],
  props=[F("rain butt", 8.45, 2.35, 0.6, 0.6, 0.95, "#4a3a28"), F("ledger shelf", 0.45, 2.45, 0.7, 0.3, 1.1, W_OAK), F("trunk", 0.45, 0.25, 0.35, 0.3, 0.5, "#4a3424")] + L((2.0, 2.2), (7.0, 2.2)),
  windows=[("s", 2.5, 2.2), ("s", 6.5, 2.2)],
  things=[(8.45, 1.05, 2.2, "pump the rain butt", "", None),
          (4.5, 2.3, 2.0, "prop the roof light open", "", None),
          (3.6, 1.4, 0.5, "turn the shoot", "", None),
          (5.4, 1.4, 0.5, "tie the shoot in", "", None),
          (2.2, 1.0, 0.5, "pinch out the tip", "", None),
          (1.2, 1.2, 0.6, "pick a grape", "", None),
          (0.45, 1.2, 2.3, "read Tobiah's pruning ledger", "", None),
          (0.6, 0.6, 0.7, "saw the vine back to the trunk", "", None)],
  seats=[("sit on the three-legged stool", 6.6, 2.2, 0.45, 0.0, "You sit and watch the rain run down the glass, and the vine, which is doing the same.", None, 0.1)]),
 # ---- 5. up inside the rock above the Cove Hut: a lighthouse lens
 "cove-lamp": dict(title="The Cove Lamp", kind="halls", W=3.6, D=3.6, H=3.4, at=[-7.0, -2.6, 26.0], hidden=True, spawn=(1.8, 2.5, 0.0),
  where="Up inside the rock above the Cove Hut, looking out to sea",
  intro="You come up inside a lighthouse lens: rings of thick star-glass all round, a brass lamp on a pedestal in the middle, a bearing ring in the floor marked Reef, North, Channel, South and Rocks, and a kettle on a spirit stove for long nights.",
  floor="#4a4a52", wall="#7a8a96", doors=[],
  props=[solid(1.45, 1.45, 2.15, 2.15), F("harbour ledge", 3.35, 1.0, 0.4, 0.9, 0.95, "#5a4a3a"), F("stove shelf", 0.3, 1.0, 0.45, 0.8, 0.8, "#4a4a4a")] + L((0.5, 3.1)),
  windows=[],
  things=[(1.8, 1.15, 1.8, "strike the lamp", "", None),
          (0.95, 1.1, 2.55, "swing the lens left", "", None),
          (2.65, 1.1, 2.55, "swing the lens right", "", None),
          (3.3, 1.05, 1.0, "read the harbour book", "", None),
          (0.35, 0.95, 1.0, "put the kettle on the spirit stove", "", None),
          (3.3, 1.4, 2.6, "pull the buoy bell", "", None)]),
 # ---- 6. under the Boathouse boards: a sea cave and a seal called Bannock
 "seal-slip": dict(title="The Seal Slip", kind="halls", W=7.0, D=6.0, H=3.0, at=[16.0, -9.0, 30.0], hidden=True, spawn=(1.0, 1.3, 3.14159),
  where="Under the Boathouse, down the ladder from the hatch with the rope ring",
  intro="A low sea cave under the boathouse piles: a stone ledge, green light coming up through the water, the cave mouth open to the cove, three slate stones hanging on ropes, a herring bucket, and a row of left boots.",
  floor="#3a4242", wall="#46504c", doors=[],
  props=[solid(0.0, 3.25, 7.0, 6.0), F("niche wall", 4.4, 0.18, 2.4, 0.3, 1.7, "#3a3a36"), F("herring bucket", 5.4, 2.5, 0.4, 0.4, 0.45, "#5a5a5a")] + L((1.0, 0.6), (6.4, 0.6)),
  windows=[],
  things=[(2.3, 1.35, 2.7, "strike the long stone", "", None),
          (3.0, 1.45, 2.7, "strike the middle stone", "", None),
          (3.7, 1.55, 2.7, "strike the short stone", "", None),
          (5.4, 0.9, 2.65, "throw her a herring", "", None),
          (4.4, 1.2, 0.45, "shelve what she brought", "", None),
          (6.2, 0.6, 3.0, "scratch her chin", "", None),
          (0.25, 0.6, 2.2, "look at the row of left boots", "", None)],
  seats=[("sit on the edge of the ledge", 3.0, 2.95, 0.35, 3.14159, "You sit with your boots over the water. Green light, the slap of the sea, and the cave breathing in and out with the tide.", None, -0.25)]),
 # ---- 7. behind the CASTLE, INTERNAL pigeonholes in the Post Room: the speaking tubes
 "tube-exchange": dict(title="The Speaking-Tube Exchange", kind="halls", W=2.6, D=5.0, H=3.0, at=[17.0, 0.0, 5.6], hidden=True, spawn=(1.3, 3.8, 0.0),
  where="Behind the Post Room, in the wall",
  intro="A narrow vaulted slot ribbed with brass tubes like the inside of an organ, each ending at head height in a corked mouthpiece with an enamel label. It is very quiet, until you pull a cork.",
  floor="#4a3a2e", wall="#7a6a52", doors=[],
  props=[F("cork basket", 1.3, 0.25, 0.5, 0.35, 0.5, W_OAK)] + L((1.3, 1.0), (1.3, 3.6)),
  windows=[],
  things=[(0.2 if k < 6 else 2.4, 1.55, round(0.6 + (k % 6) * 0.62, 2), f"the tube marked {name}", "", None) for k, name in enumerate(
          ["Kitchen", "Library", "Rain Room", "Hall of Hours", "Bell Gallery", "Owl Loft", "Boathouse", "Tide Cistern", "Common Room", "Headmaster", "Elenwë", "Greenhouse"])] + [
          (1.3, 0.8, 0.35, "cork them all", "", None)]),
 # ---- 8. behind the hanging garden in the Greenhouse: eight panes of eight hours
 "hour-bay": dict(title="The Hour Bay", kind="halls", W=3.0, D=3.0, H=3.2, at=[-51.0, 4.8, -16.6], hidden=True, spawn=(1.5, 1.15, 3.14159),
  where="A little glass bay under the Greenhouse, sticking out over the Orchard Court",
  intro="A glass lantern you stand inside: eight tall narrow panes in a ring, each holding the light of a different hour the way a greenhouse holds warmth, so the floor is a wheel of eight colours. A brass star hangs on the pane of the present hour.",
  floor="#5a5a50", wall="#b8c4b4", doors=[],
  props=[F("swivel stool", 1.5, 1.7, 0.4, 0.4, 0.5, BRASS)],
  windows=[],
  things=[(x, 1.5, z, f"the {name} pane", "", None) for (x, z), name in zip(ring(1.5, 1.6, 1.25, 8, math.pi / 8),
          ["midnight", "three in the morning", "dawn", "nine in the morning", "noon", "three in the afternoon", "dusk", "nine at night"])] + [
          (1.5, 0.9, 1.7, "read the almanac on its nail", "", None)]),
 # ---- 9. through the back of the Laundry's airing cupboard: the castle's weather
 "weather-bellows": dict(title="The Weather Bellows", kind="halls", W=5.0, D=4.0, H=3.6, at=[-17.4, 0.0, 13.0], hidden=True, spawn=(3.8, 3.0, -1.5708),
  where="Behind the airing cupboard in the Laundry",
  intro="You are inside a bellows the size of a room: pleated canvas walls on timber ribs, every pleat patched in a different cloth, a quilted ceiling that slowly breathes, and a flue in the roof with a strip of real sky at the top and a hoist line running up it.",
  floor="#5a4a3a", wall="#9a7a5a", doors=[],
  props=[F("mending basket", 0.5, 3.5, 0.6, 0.45, 0.4, W_OAK)] + L((0.6, 0.6), (4.4, 3.4)),
  windows=[("s", 2.2, 0.8)],
  things=[(round(0.55 + k * 0.65, 2), 1.55, 0.2, f"the {name} sheet on its peg", "", None) for k, name in enumerate(["sun", "drizzle", "rain", "storm", "fog", "snow", "patchwork"])] + [
          (2.4, 0.4, 2.3, "tread the bellows", "", None),
          (2.2, 1.6, 3.85, "look out of the round window", "", None)],
  seats=[("sit on the three-legged stool", 0.9, 2.6, 0.45, 1.5708, "You sit and listen to the canvas breathe. Somewhere up the flue, the sky is doing what it was told.", None, 0.2)]),
}

WAYS = [
 way("tune-barrel", "ringers-nook",
     {"kind": "jib", "at": [3.45, 2.1], "face": -90, "wide": 0.8, "high": 1.9, "look": "rope", "tint": "8a6442", "rope_top": 2.7,
      "find": "pull the rope that rings nothing", "go": "climb the ladder into the bell works",
      "opens": "The sixth rope, tied to no bell, pulls a pin somewhere above. A plank door in the panelling swings in on a ladder going up into the dark, and the air smells of oil and old brass."},
     back([3.0, 6.0], 180),
     "The Bell Works Ladder", "Found the ladder behind the sixth rope in the Ringers' Nook, up into the bell works: the Tune Barrel.",
     "Rungs worn hollow by ringers' boots, and the bells humming in the dark all round you as you climb.",
     "You come up into the bell works. The barrel waits on its spindle, half its holes empty."),
 way("adjourned-game", "gull-turret",
     {"kind": "jib", "at": [0.6, 3.8], "face": 135, "wide": 0.86, "high": 1.9, "look": "pegs",
      "find": "pull down the one empty oilskin peg", "go": "slip in behind the oilskins",
      "opens": "The peg nobody hangs a coat on, polished bright by thumbs, pulls down like a lever. The board of pegs swings in with every oilskin on it, and there is a stool behind it, pushed back."},
     back([1.3, 4.4], 180),
     "The Bay Behind the Oilskins", "Found the bay behind the oilskin pegs in the Gull Turret, where a game has been adjourned for three hundred years.",
     "Oilskins brush your face, smelling of salt and tar, and then there is only the sound of the sea in the wall.",
     "A stone bay full of sea-light. The marbles are where somebody left them. It is your move."),
 way("playhouse", "green-room",
     {"kind": "jib", "at": [4.3, 2.65], "face": -90, "wide": 0.85, "high": 2.0, "look": "mirror", "arrive": [2.8, 2.6, 1.5708, 0],
      "find": "knock twice on the mirror (Beginners, please)", "go": "go through the glass to the wings",
      "opens": "Two knocks. The candle stubs round the mirror light themselves one by one, and the glass swings inward like a door that has been waiting for its cue."},
     back([0.0, 3.6], 90),
     "The Pass Door", "Found the pass door through the Green Room's mirror, into the Understairs Playhouse.",
     "Black curtains, a smell of greasepaint and dust, ropes going up into the dark, and the hush of a house waiting.",
     "You step out of the wings. Twelve empty seats look back at you, and the curtain stirs as if it has just noticed."),
 way("vine-house", "garden",
     {"kind": "jib", "at": [5.4, 0.03], "face": 0, "wide": 0.9, "high": 2.0, "look": "ivy", "tint": "3f6a3c",
      "find": "lift the ivy where it grows too neatly", "go": "go in to the Vine House",
      "opens": "The ivy lifts like a curtain. Under it, a green garden door with a latch worn bright, and behind it a breath of warm wet air."},
     back([9.0, 1.4], -90),
     "The Ivy Door", "Found the green door under the too-neat ivy in the Garden: the Vine House, where the Founders' vine lives.",
     "Warm wet air and the drum of rain on glass.",
     "A long glass house against warm brick, and the vine at the far end, waiting to be told where to grow."),
 way("cove-lamp", "cove-hut",
     {"kind": "jib", "at": [0.0, 2.25], "face": 90, "wide": 0.85, "high": 1.9, "look": "pots", "arrive": [0.8, 2.1, -1.5708, 0],
      "find": "shift the stack of crab pots", "go": "climb the ladder up into the rock",
      "opens": "The crab pots are lashed to a tarred plank door. It swings out, pots and all, on a ladder stair going up inside the rock."},
     back([1.8, 3.6], 180),
     "The Rock Stair", "Found the stair behind the crab pots in the Cove Hut, up to the Cove Lamp.",
     "A ladder stair cut in the rock, cold and dripping, and at the top a ring of light.",
     "You climb up into the lamp room. Glass all round you, and the whole cove outside it in bands of soft grey."),
 way("seal-slip", "boathouse",
     {"kind": "hatch", "at": [3.0, 0.0], "face": 0, "wide": 0.8, "high": 0.75, "sill": 0.1, "color": [0.34, 0.28, 0.2],
      "find": "lift the low board with the rope ring", "go": "climb down the ladder to the water",
      "opens": "The board lifts on its rope ring, and the slap of the water under the boathouse gets louder. A ladder goes down to a ledge."},
     back([1.0, 0.0], 0),
     "The Seal Slip", "Found the hatch with the rope ring in the Boathouse, down to the Seal Slip.",
     "Down a slimy ladder, green light coming up from below, the sea breathing.",
     "A sea cave under the boards. Somewhere out in the green, something sleek turns to look at you."),
 way("tube-exchange", "post-room",
     {"kind": "jib", "at": [1.335, 0.3], "face": 0, "wide": 0.606, "high": 2.41, "look": "pigeonholes",
      "find": "reach into the empty pigeonhole marked CASTLE, INTERNAL", "go": "squeeze in behind the pigeonholes",
      "opens": "At the back of the pigeonhole that never has any post in it, a brass ring. It pulls, and the whole column of pigeonholes hinges out."},
     back([1.3, 5.0], 180),
     "The Tube Exchange", "Found the speaking-tube exchange behind the CASTLE, INTERNAL pigeonholes in the Post Room.",
     "Brass, everywhere, and a faint whispering, as if the walls are full of other people's rooms.",
     "You stand in a forest of corked brass tubes. Every one of them is a room somewhere, listening."),
 way("hour-bay", "greenhouse",
     {"kind": "jib", "at": [-3.25, 3.71], "face": 138.8, "wide": 0.7, "high": 1.9, "color": [0.43, 0.38, 0.27], "glazed": 1.04, "glow": [0.75, 0.6, 1.0], "arrive": [-2.56, 2.44, -0.719, 0],
      "find": "lift the brass-sun latch where the baskets hang", "go": "step into the Hour Bay",
      "opens": "Behind where the hanging baskets swing, a narrow glazed door in the iron ribs, with a brass sun for a latch. It lifts, and coloured light spills out over your boots."},
     back([1.5, 0.0], 0),
     "The Brass-Sun Door", "Found the brass-sun door in the Greenhouse, into the Hour Bay of eight panes.",
     "Coloured light, all the colours of a day at once.",
     "Eight panes of eight hours. The brass star hangs on the one you are living in."),
 way("weather-bellows", "laundry",
     {"kind": "jib", "at": [0.0, 3.22], "face": 90, "wide": 0.85, "high": 1.95, "look": "airing", "arrive": [1.2, 2.9, -1.5708, 0],
      "find": "open the warm airing cupboard and push its slats", "go": "go through the back of the airing cupboard",
      "opens": "The airing cupboard is warm right through. Its slatted back gives under your hand, and a long sigh of warm air comes out, as if the whole room behind it has been holding its breath."},
     back([5.0, 3.0], -90),
     "The Airing Cupboard", "Found the room behind the airing cupboard in the Laundry: the Weather Bellows.",
     "Warm linen, lavender, and then the creak of canvas breathing.",
     "You are inside the bellows. Seven folded sheets wait on their pegs, and up the flue the sky is whatever it was last told to be."),
]
AT = {rid: r["at"] for rid, r in ROOMS.items()}


# a line added to something you can already read or look at in another room, pointing at a hidden one: (room, start of the thing's label, the line)
CLUES = [
 ("hall-of-hours", "sit on the bench", "On the hour the bells upstairs play the same five notes, a little wearily, as if nobody has pinned them anything new in eighty years. Somebody up by the ringers' hammock could."),
 ("whispering-passage", "read the chalk marks", "Newest of all, in old chalk: 'ACT ONE BEGINNERS. Wynn, this is your call. Through the glass in the Green Room, not round it. Knock twice.'"),
 ("gull-turret", "look through the spyglass", "Down in the cove a grey head watches the boathouse piles, as if someone under the boards owes her a fish. And on the rock above the Cove Hut, a little lantern room with its glass gone dull."),
 ("headmaster", "look at the barometer", "The needle is not connected to anything. A card is tucked behind it: 'For actual weather, apply to the laundry. Back of the airing cupboard. Knock.'"),
 ("orchard-court", "look at the long table", "Every chair is set a little askew, facing the Glass Tower, where a small bay of eight coloured panes sticks out under the greenhouse. One pane is broad noon. It is dark out."),
 ("herb-garth", "smell the", "A plant label tied to a cutting: 'From the Founders' vine. Parent lives behind the ivy in the Garden. Knock first, she likes manners. T.R.'"),
 ("east-hall", "look at", "A brass plate screwed to the wainscot, with a mouthpiece: 'CASTLE, INTERNAL. See Post Room pigeonholes.' Whoever wrote it has underlined INTERNAL twice."),
 ("common-room", "look at the unfinished game", "A card propped against the board: 'Adjourned. Continued on the sill behind the coats, Gull Turret. It is your move, whoever you are. A.F.'"),
]


def apply_clues(rooms):
    """add each clue to its thing (the generators' rooms only: the exported ones keep their own text)"""
    for rid, start, line in CLUES:
        r = rooms.get(rid)
        hit = False
        for k, t in enumerate(r["things"] if r else []):
            if t[3].startswith(start):
                t = list(t)
                t[4] = t[4] + " " + line
                r["things"][k] = tuple(t)
                hit = True
                break
        if not hit:
            print("CLUE MISSED:", rid, start)


def write_ways():
    path = GAME / "data/passages.json"
    p = json.loads(path.read_text(encoding="utf-8"))
    p["links"] = [l for l in p["links"] if not l["id"].startswith("hr_")] + WAYS
    path.write_text(json.dumps(p, indent=1, ensure_ascii=False), encoding="utf-8")
    print("passages.json:", len(p["links"]), "ways,", len(WAYS), "to hidden rooms")
