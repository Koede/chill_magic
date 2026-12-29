"""The Great Stair Tower (Linear FWI-319, milestone 1; layout rules FWI-331). One tall round shaft west of the Entrance Hall,
a wide spiral stair round an open well from the shaft's floor (-1.6 m) to the Crown (36 m), every landing a place of its own,
the rooms of the upper floors off its landings. It is walked with no loading card: scripts/great_stair.gd builds it inside the
Entrance Hall's own scene, through a wide arch in the hall's west wall.

This file is data and the sums that place it. make_maze_rooms.py imports it:
  - wire(ROOMS) puts the new doors back to the stair into the labyrinth rooms before they are built (as labyrinth_rooms.wire)
  - merge(c) writes rooms["entrance-hall"]["stair"] (what great_stair.gd builds), the landings' doors into the Entrance Hall's
    doors (each one "add": true with its landing's height), re-points the doors of the rooms that are not built here, and
    takes the four old landing rooms (tower-door, tower-kettle, tower-greenhouse, tower-coats) out of the castle

Angles are bearings: degrees clockwise from north (-z) seen from above, as the blueprint editor draws them. The stair climbs
clockwise. 'u' is the bearing unwound along the climb (it passes 360 and keeps counting), so one number says where on the stair
you are. Castle coordinates are the Entrance Hall's own (the hall sits at 0, 0, 0 on the castle plan).

Worked out with the vistas, styles and discoveries threads (10 Dec 2026): uneven gaps above the roofline so the rhythm breaks and
the last climb is an ascent; every landing's window 60-90 degrees before it (seen while climbing) and its doors round the curve;
one thing seen, two hidden; seats only on the Bell, Star (lidded window seat), Cloud and Crown. Characters stay affectionate and
never sexual."""
import math

CENTRE = (-5.8, 2.85)      # the shaft's axis (x, z): its east wall meets the hall's west wall at the arch
R_WELL = 2.2               # the open well: the inner string and its rail stand here
R_WALL = 4.8               # the shaft wall's inner face; the treads run into it
WALL_T = 0.6
WALK_IN = 2.5              # where you can walk: off the rail by a body's width
WALK_OUT = 4.5             # and off the wall
R_LINE = 3.4               # the walking line, where a step's going is measured
RISE = 0.17                # the most a step rises
GOING = (0.27, 0.36)       # the going on the walking line, shortest to longest
BOTTOM = -1.6              # the shaft's floor (the Round Door)
TOP = 36.0                 # the Crown
CROWN_R = 7.2              # the Crown's balcony reaches out past the shaft wall to its parapet
ARCH = dict(z=2.7, w=2.4, spring=3.0, top=4.2)      # the Entrance Hall's west-wall arch (hall x 0, its middle at z, w wide, springing at 3 m, its crown at 4.2): 0.3 m of wall left before the Portrait Hall door's surround
HEADROOM = 2.6             # the least clear height over any floor of the stair (2.2 clear under a 0.4 m thick flight)


def bearing_dir(b):
    """(x, z) of a bearing"""
    r = math.radians(b)
    return (math.sin(r), -math.cos(r))


def at(b, r, y=0.0):
    dx, dz = bearing_dir(b)
    return [round(CENTRE[0] + dx * r, 3), round(y, 3), round(CENTRE[1] + dz * r, 3)]


def facing_in(b):
    """castle.json 'build' facing (0 faces +z, 90 faces +x) of a door in the wall at bearing b, looking into the shaft"""
    f = -b
    while f <= -180:
        f += 360
    while f > 180:
        f -= 360
    return round(f, 2)


def yaw_in(b):
    """wing_walk yaw (0 looks to -z) of someone who has come in at bearing b and looks across the well"""
    y = math.pi - math.radians(b)
    return round(math.atan2(math.sin(y), math.cos(y)), 4)


# ---------------------------------------------------------------- the landings, bottom to top
# arc: degrees of flat floor; aim: the bearing its middle should fall on (the sums below come as near as the steps allow);
# style: the styles thread's slug (milestone 3, scripts/great_stair_style.gd dresses each band); shows/hides: the layout
# rules' "one thing seen, two hidden" for its window (FWI-331 rule 5); doors: (key, bearing, kind, to, words, label, sign).
# kind: door (a real door you open), arch (an open arch you walk through), low (a small door you stoop through),
# magic (a shortcut back down to the Entrance Hall's floor: on some landings, not all, clearly marked).
LANDINGS = [
 dict(id="round", name="The Round Door", y=BOTTOM, arc=70, aim=330, style="standing-stones",
      about="The shaft's floor, laid on the castle's founding stones: the round door in the tower's foot, the post on the mat, and the whole climb overhead.",
      window=None,
      doors=[("round_door", 300, "door", "whispering-passage/stair", "open the round door", "go through the round door into the walls", "The Whispering Passage")],
      things=[("post", 335, 4.1, 0.8, "look at the post on the mat", "A seed catalogue, a postcard of the sea and something addressed to 'whoever lives up the tower'. The postcard says the weather is lovely, which it is not.", "The post on the tower's mat"),
              ("well", 0, 0.0, 0.1, "look up the well", "Up and up: rail over rail, lantern under lantern, until the stair turns into mist and the mist into dark. Somewhere at the top, a bell.", "The well of the Great Stair")]),
 dict(id="hall", name="The Stair Foot", y=0.0, arc=60, aim=90, style="moss-keep", fixed=True,
      about="Where the Entrance Hall's arch opens on the stair. The well drops a floor below the rail and climbs out of sight above it.",
      window=None, doors=[], things=[]),
 dict(id="kettle", name="The Kettle Landing", y=1.2, arc=50, aim=185, style="crooked-timber",
      about="A pot-belly stove with a kettle on the hob, a pantry dresser, a little tea table, and Pip the cat on the warmest spot.",
      window=dict(b=226, w=1.5, h=2.6, shows="the sea and the cliff path", hides=["the boathouse", "the cove hut"]),
      doors=[],
      things=[("kettle", 168, 4.25, 0.9, "put the kettle on", "The kettle ticks as the iron warms, and by the time you have found the cups it has begun to sing.", None),
              ("cat", 180, 4.2, 0.3, "stroke Pip the cat", "Pip opens one eye, decides you are staff, and goes on purring in a way that is mostly stove.", None),
              ("dresser", 196, 4.35, 1.2, "look in the pantry dresser", "Tea tins, honey, a loaf in a cloth, and a jar labelled 'emergency biscuits (not for emergencies)'.", None),
              ("tea", 184, 2.75, 0.0, "pour a cup of tea", "A cobalt-banded pot and a small tray of cups. You carry one up the stair, rather proudly, and spill only a little.", "Tea on the Kettle Landing")]),
 dict(id="greenhouse", name="The Greenhouse Landing", y=4.0, arc=80, aim=292, style="greenhouse-glass",
      about="A curved glass bay of herbs, a lemon tree and trailing ivy; Charms behind one door, the Greenhouse through its arch, and a crooked little stair round the corner.",
      window=dict(b=236, w=1.3, h=2.4, shows="the Greenhouse's glass roof over the west roofs", hides=["Charms", "the Crooked Stair"]),
      doors=[("green_greenhouse", 268, "arch", "greenhouse/baths", "walk through to the Greenhouse", "walk through to the Greenhouse", "The Greenhouse"),
             ("green_charms", 296, "door", "charms/great_stair", "open the door to Charms", "go in to Charms and Divination", "Charms and Divination"),
             ("green_crooked", 320, "low", "crooked-stair/great_stair", "stoop through the low door", "slip through to the Crooked Stair", "The Crooked Stair")],
      things=[("herbs", 285, 2.65, 0.9, "water the herbs", "Mint, thyme and basil lean toward the can. The room smells of green things and warm rain.", None),
              ("lemon", 314, 2.8, 1.2, "smell the lemon tree", "Two small lemons and a hundred flowers. It is not clear who believed it would fruit in this climate, but it has.", "The tower's lemon tree")]),
 dict(id="coat", name="The Coat Landing", y=6.8, arc=128, aim=146, style="patchwork",
      about="A half ring of a landing: cloaks on their pegs, a boot bench, the Study's arch, the Bell Gallery's arch further round, and a low door west into the walls.",
      window=dict(b=52, w=1.3, h=2.4, shows="the fountain in the Fountain Court", hides=["the Lantern Alcoves", "the Apiary"]),
      doors=[("coat_study", 102, "arch", "study/great_stair", "walk through to the Study", "walk through to the Study", "The Study"),
             ("coat_bells", 136, "arch", "bell-gallery/great_stair", "walk through to the Bell Gallery", "walk through to the Bell Gallery", "The Bell Gallery"),
             ("coat_west", 200, "low", "elenwes-room/great_stair", "open the low door west", "go west along the passage", "The West Passage")],
      things=[("cloaks", 160, 4.35, 1.5, "look at the cloaks on the pegs", "A green cloak, a rain-dark one, a wide hat and a long scarf with fringe. All of them smell faintly of woodsmoke.", "The tower's coat pegs"),
              ("mirror", 176, 4.5, 1.2, "look in the mirror", "A tired, pleased face looks back, with a hat that has slipped to one side.", None)]),
 dict(id="wren", name="The Wren Landing", y=9.6, arc=116, aim=2, style="vine-wall", shortcut=343,
      about="Your own landing: the arch onto the library's top floor (your blue door at its far end), the Clerestory's arch, and the Restricted Section's iron door.",
      window=dict(b=284, w=1.2, h=2.4, shows="the library's lit clerestory", hides=["the Restricted Section", "the Owl Loft"]),
      doors=[("wren_library", 8, "arch", "circle/run_west", "walk through to the library's top floor", "walk through onto the library's top floor", "The Library's Top Floor"),
             ("wren_clerestory", 322, "arch", "clerestory-walk/great_stair", "walk through to the Clerestory Walk", "walk through to the Clerestory Walk", "The Clerestory Walk"),
             ("wren_restricted", 36, "door", "library-restricted/great_stair", "try the iron door", "go in to the Restricted Section", "The Restricted Section")],
      things=[]),
 dict(id="attic", name="The Attic Landing", y=12.6, arc=84, aim=156, style="cloud-soft",
      about="Under the slates: the leads through one arch, the Moonwell's steps through another, and a small door up into the Attic Loft.",
      window=dict(b=84, w=1.2, h=2.2, shows="the Moonwell's silver rim", hides=["the Moon Bridge", "the leads"]),
      doors=[("attic_roof", 136, "arch", "rooftops/great_stair", "walk out onto the leads", "walk out onto the leads", "The Leads"),
             ("attic_moon", 162, "door", "moonwell-pavilion/south", "open the door to the Moonwell steps", "climb to the Moonwell Pavilion", "The Moonwell Pavilion"),
             ("attic_loft", 188, "low", "attic/bedroom", "climb into the Attic Loft", "climb up into the Attic Loft", "The Attic Loft")],
      things=[]),
 dict(id="bell", name="The Bell Landing", y=15.4, arc=80, aim=322, style="clockwork", shortcut=292,
      about="Above the roofs at last: a great open window over the courtyards, and the bell chamber, where the hours are rung.",
      window=dict(b=262, w=2.4, h=3.0, open=True, shows="the courtyards", hides=["the Cloister Walk", "the Founders' Court"]),
      room=dict(kind="bell", b=343, w=2.6, d=2.6, words="go into the bell chamber"),
      doors=[], seat=(312, "sit on the bench under the window"),
      things=[("bell", 343, 6.1, 1.8, "touch the bell's rim", "It hums under your hand, a note too low to hear and too big to ignore. On the hour it rings; it seems to be waiting for you to leave first.", "The Great Stair's bell")]),
 dict(id="star", name="The Star Landing", y=18.6, arc=80, aim=104, style="star-glass",
      about="A glass-roofed gallery under the real night sky, with the constellations named in brass round the frame.",
      window=dict(b=50, w=1.3, h=2.4, shows="the Observatory's dome", hides=["the Star Tower's stair", "the Skybridge"]),
      room=dict(kind="star", b=100, w=3.2, d=4.2, words="walk into the star gallery"),
      doors=[], seat=(132, "sit in the window seat"),
      things=[("stars", 100, 7.0, 1.4, "name the stars", "Brass letters round the glass name what is overhead tonight: Wren's Lantern, the Kettle, the Quiet Swan, and low in the east the Two Sisters, who are always late.", "The star gallery's brass names")]),
 dict(id="wind", name="The Wind Landing", y=21.8, arc=62, aim=196, style="whisper-cloister",
      about="Open arches on every side: wind in the hangings, the sea far below, gulls at eye level.",
      window=dict(b=196, w=2.4, h=3.2, open=True, shows="the sea", hides=["the cliff stair", "the cove"]),
      arcade=True, doors=[],
      things=[("gulls", 196, 4.4, 1.2, "lean on the sill and watch the gulls", "They hang on the wind at your height, close enough to see one blink, and drop away all at once as if someone called them.", "Gulls at the Wind Landing")]),
 dict(id="cloud", name="The Cloud Landing", y=26.8, arc=72, aim=34, style="wild-magic", shortcut=60,
      about="Mist drifts through and the ground is gone. Sound comes soft. Cushions for anyone who has climbed this far.",
      window=dict(b=330, w=1.2, h=2.2, shows="nothing at all: mist", hides=["the ground", "how far you have come"]),
      doors=[], seat=(34, "sink into the cushions"),
      things=[]),
 dict(id="lighthouse", name="The Lighthouse Landing", y=29.6, arc=70, aim=148, style="crystal-cave",
      about="A round observation room with a brass telescope trained on the lighthouse and the coast.",
      window=dict(b=90, w=1.2, h=2.2, shows="the lighthouse on its headland", hides=["the ferry", "the harbour"]),
      room=dict(kind="lookout", b=150, w=3.4, d=3.4, words="go into the observation room"),
      doors=[],
      things=[("scope", 150, 6.8, 1.3, "look through the telescope", "The lighthouse leaps close: its keeper's window, a cat on the gallery rail, the lamp turning. Beyond it the coast runs south in a line of white.", "The telescope on the Lighthouse Landing")]),
 dict(id="crown", name="The Crown", y=TOP, arc=360, aim=0, style="moon-silver", shortcut=240, crown=True,
      about="The top of everything: the whole castle, the sea and the forest round a balcony in the wind.",
      window=None, doors=[], seat=(20, "sit on the bench under the view"),
      things=[("sill", 330, 6.9, 1.0, "run a finger along the parapet", "Letters cut in the stone, worn nearly smooth: the founders' initials, and under them, much newer, a little wren.", None)]),
]


def solve():
    """Each landing's u (unwound bearing) range and each flight's steps: as near each landing's aim as the steps allow"""
    out = []
    u = None
    for i, L in enumerate(LANDINGS):
        if i == 0:
            mid = L["aim"]
            u0 = mid - L["arc"] / 2.0
        else:
            prev = out[-1]
            rise = L["y"] - prev["y"]
            start = prev["u1"]
            want = L["aim"] - L["arc"] / 2.0
            best = None
            # the number of steps and their going are free within the limits: rise 0.15-0.17, going 0.27-0.36 on the walking line
            for n in range(max(1, math.ceil(rise / RISE - 1e-6)), max(1, math.ceil(rise / RISE - 1e-6)) + int(rise / 1.2) + 2):
                if rise / n < 0.145 and n > 1:
                    break
                lo, hi = math.degrees(n * GOING[0] / R_LINE), math.degrees(n * GOING[1] / R_LINE)
                for k in range(41):
                    sweep = lo + (hi - lo) * k / 40.0
                    d = (((start + sweep) - want + 180.0) % 360.0) - 180.0
                    score = abs(d) + n * 0.05      # fewer steps wins a near tie
                    if best is None or score < best[0]:
                        best = (score, sweep, n)
            sweep, n = best[1], best[2]
            u0 = start + sweep
            prev["flight"] = dict(u0=round(start, 3), u1=round(u0, 3), y0=prev["y"], y1=L["y"], steps=n,
                                  going=round(math.radians(sweep) * R_LINE / n, 4), rise=round(rise / n, 4))
        u1 = u0 + L["arc"]
        if L.get("crown"):
            # the Crown's inner ring (over the stair) is open where the last flight comes up through it: the floor only
            # starts where there is HEADROOM over the flight below. Its balcony, outside the shaft wall, goes all the way round.
            f = out[-1]["flight"]
            top = TOP - HEADROOM - 0.4
            u_cut = f["u0"] + (f["u1"] - f["u0"]) * (top - f["y0"]) / (f["y1"] - f["y0"])
            u1 = u_cut + 360.0
        out.append(dict(L, u0=round(u0, 3), u1=round(u1, 3)))
    # each landing's doors, window and things keep their places round its middle: they turn with it to where the steps put it
    for L in out:
        turn = round(((L["u0"] + L["u1"]) / 2.0 - L["aim"] + 180.0) % 360.0 - 180.0, 2) if not L.get("crown") else 0.0
        L["turned"] = turn
        if turn:
            L["doors"] = [(k, (b + turn) % 360, *rest) for k, b, *rest in L["doors"]]
            L["things"] = [(t[0], (t[1] + turn) % 360 if t[2] else t[1], *t[2:]) for t in L["things"]]
            if L.get("window"):
                L["window"] = dict(L["window"], b=(L["window"]["b"] + turn) % 360)
            for k in ("shortcut",):
                if L.get(k) is not None:
                    L[k] = (L[k] + turn) % 360
            if L.get("room"):
                L["room"] = dict(L["room"], b=(L["room"]["b"] + turn) % 360)
            if L.get("seat"):
                L["seat"] = ((L["seat"][0] + turn) % 360, L["seat"][1])
    return out


def floor_at(lands, u):
    """the stair's floor height at unwound bearing u, or None off the stair's ends"""
    for i, L in enumerate(lands):
        if L["u0"] <= u <= L["u1"]:
            return L["y"]
        f = L.get("flight")
        if f and f["u0"] <= u <= f["u1"]:
            return f["y0"] + (f["y1"] - f["y0"]) * (u - f["u0"]) / (f["u1"] - f["u0"])
    return None


def check(lands):
    """headroom: wherever the stair passes over itself, HEADROOM or more between the floors (the Crown is open sky)"""
    lo, hi = lands[0]["u0"], lands[-1]["u1"] - 360.0
    worst = 99.0
    u = lo
    while u <= hi:
        y = floor_at(lands, u)
        above = floor_at(lands, u + 360.0)
        if y is not None and above is not None:
            worst = min(worst, above - y)
        u += 1.0
    return worst


# the Vistas rule (FWI-331, one shown, two hidden): what each arch on a landing shows through it, and the two things it hides
ARCH_VIEWS = {
 "green_greenhouse": ("the Greenhouse's glass roof", ["the potion lab", "the baths"]),
 "coat_study": ("the Study", ["the Headmaster's stair", "the baths"]),
 "coat_bells": ("the Bell Gallery", ["the Headmaster's Office", "the lantern alcoves"]),
 "wren_library": ("the library's top floor, looking down", ["the long gallery", "the Owl Loft"]),
 "wren_clerestory": ("the Clerestory Walk", ["the Owl Loft", "the copyists' chute"]),
 "attic_roof": ("the leads over the roofs", ["the Moon Bridge", "the ridge of the roof"]),
}


def landing_doors(lands):
    """the doors of every landing, as Entrance Hall doors (castle.json): each built at its landing's height"""
    doors = {}
    for L in lands:
        for key, b, kind, to, words, label, sign in L["doors"]:
            wide, high = {"door": (1.5, 2.6), "arch": (2.2, 3.0), "low": (1.1, 1.9), "magic": (1.2, 2.3)}[kind]
            # an arch's way through is walked: the arrival stands you a little way in from it, looking across the well
            r = R_WALL - 1.25
            views = {}
            if kind == "arch" and key in ARCH_VIEWS:
                views = dict(shows=ARCH_VIEWS[key][0], hides=ARCH_VIEWS[key][1])
            doors[key] = dict(add=True, live=True, kind=kind, landing=L["id"], thing=words, to=to, label=label, **views,
                              build=at(b, R_WALL - 0.04, L["y"])[:1] + [L["y"]] + at(b, R_WALL - 0.04)[2:] + [facing_in(b)],
                              wide=wide, high=high, sign=sign, bearing=b,
                              arrive=[at(b, r)[0], at(b, r)[2], yaw_in(b), 0, L["y"]])
        if L.get("shortcut") is not None:
            b = L["shortcut"]
            key = L["id"] + "_down"
            doors[key] = dict(add=True, live=True, kind="magic", landing=L["id"], thing="step through the magic door on the " + L["name"].replace("The ", ""), to="entrance-hall/shortcut",
                              label="step through the wren door, down to the Entrance Hall", build=at(b, R_WALL - 0.04)[:1] + [L["y"]] + at(b, R_WALL - 0.04)[2:] + [facing_in(b)],
                              wide=1.2, high=2.3, sign="Down to the Hall, by magic", bearing=b,
                              arrive=[at(b, R_WALL - 1.25)[0], at(b, R_WALL - 1.25)[2], yaw_in(b), 0, L["y"]])
    # where the magic doors set you down: on the hall's floor by the arch, looking back at the stair
    doors["shortcut"] = dict(arrive=[2.4, ARCH["z"], -1.5708, 0, 0.0], note="where the wren doors on the landings set you down (great_stair.gd)")
    # and the old landings' doors that other rooms knew, so a saved way in still works: each now a spot on the stair
    for old, land in (("tower", "hall"), ("tower_kettle", "kettle"), ("tower_greenhouse", "greenhouse"), ("tower_coats", "coat")):
        L = next(l for l in lands if l["id"] == land)
        mid = (L["u0"] + L["u1"]) / 2.0
        doors[old] = dict(arrive=[at(mid, R_LINE)[0], at(mid, R_LINE)[2], yaw_in(mid) if land != "hall" else -1.5708, 0, L["y"]],
                          note="the old Wren Tower landing, now a landing of the Great Stair")
    return doors


# ---------------------------------------------------------------- the doors back to the stair, in the rooms off its landings
# (labyrinth rooms: built by make_maze_rooms.py; door tuples as there: key, wall, along, thing words, to, label, sign)
# (each stands where no other door, window or case of its room is: two doors at one spot cannot both be looked at, and the
# Great Stair's door used to sit exactly on the Crooked Stair's tapestry, the Top Balcony's bookcase, the Headmaster's door and the
# Undercroft's steps; the Restricted Section's, behind its iron bars, is cleared in phase_rooms.py)
DOORS = {
 "charms": [("great_stair", "e", 6.0, "go out to the Great Stair", "entrance-hall/green_charms", "go out to the Great Stair", "The Great Stair")],
 "crooked-stair": [("great_stair", "w", 0.95, "stoop through the low door to the Great Stair", "entrance-hall/green_crooked", "slip out to the Great Stair", "The Great Stair")],
 "bell-gallery": [("great_stair", "s", 1.5, "walk through to the Great Stair", "entrance-hall/coat_bells", "walk through to the Great Stair", "The Great Stair")],
 "clerestory-walk": [("great_stair", "n", 23.5, "walk through to the Great Stair", "entrance-hall/wren_clerestory", "walk through to the Great Stair", "The Great Stair")],
 "library-restricted": [("great_stair", "s", 2.7, "go out by the iron door to the Great Stair", "entrance-hall/wren_restricted", "go out to the Great Stair", "The Great Stair")],
 "whispering-passage": [("stair", "n", 11.8, "go through the round door", "entrance-hall/round_door", "go through the round door to the Great Stair", "The Great Stair")],
}
# the old landing rooms come out of the castle (their things are on the stair's landings now)
GONE = ["tower-door", "tower-kettle", "tower-greenhouse", "tower-coats"]


def wire(rooms):
    for rid in GONE:
        rooms.pop(rid, None)
    for rid, doors in DOORS.items():
        have = {d[0] for d in rooms[rid]["doors"]}
        rooms[rid]["doors"] = list(rooms[rid]["doors"]) + [d for d in doors if d[0] not in have]
    # the Attic Loft's hatch led to a bedroom with no hatch: it comes down to the Attic Landing instead
    a = rooms["attic"]
    a["doors"] = [("bedroom", "n", 1.6, "climb down the ladder", "entrance-hall/attic_loft", "climb down to the Attic Landing", "The Great Stair"),
                  # and the hatch over your closet (closet_dress.gd, 11 Dec 2026: Forest wanted it to lead somewhere): down into Wren Tower
                  ("hatch", "s", 1.5, "lift the hatch over your closet", "circle/hatch", "climb down through the hatch to your room", "Your room")]
    a["where"] = "Off the Great Stair's Attic Landing, under the roof ridge"


def stair_table(lands):
    """rooms["entrance-hall"]["stair"]: everything great_stair.gd builds, and what the other threads read (views, styles, spots)"""
    def door_list(L):
        return [dict(id=k, bearing=b, kind=kind, to=to) for k, b, kind, to, *_ in L["doors"]] + (
            [dict(id=L["id"] + "_down", bearing=L["shortcut"], kind="magic", to="entrance-hall/shortcut")] if L.get("shortcut") is not None else [])
    landings = []
    for L in lands:
        e = dict(id=L["id"], name=L["name"], y=L["y"], style=L["style"], about=L["about"], u0=L["u0"], u1=L["u1"],
                 arc=[round(L["u0"] % 360, 2), round(L["u1"] % 360, 2)], doors=door_list(L),
                 things=[dict(id=t[0], bearing=t[1], r=t[2], y=t[3], words=t[4], text=t[5], secret=t[6]) for t in L["things"]])
        if L.get("window"):
            w = L["window"]
            e["window"] = dict(deg=w["b"], w=w["w"], h=w["h"], open=w.get("open", False), shows=w["shows"], hides=w["hides"])
        for k in ("room", "seat", "arcade", "crown", "shortcut"):
            if L.get(k) is not None:
                e[k] = L[k]
        if L.get("flight"):
            e["flight"] = L["flight"]
        landings.append(e)
    def shot(name, b, r, y, look_b, look_r, look_y):
        return dict(name=name, eye=at(b, r, y)[:1] + [round(y, 2)] + at(b, r)[2:], look=at(look_b, look_r)[:1] + [round(look_y, 2)] + at(look_b, look_r)[2:])
    shots = [dict(name="stair_bottom", eye=[3.2, 1.6, ARCH["z"]], look=[CENTRE[0], 3.6, CENTRE[1]])]
    for L in lands:
        mid = (L["u0"] + L["u1"]) / 2.0
        if L.get("crown"):
            b = (mid + 60) % 360
            shots.append(shot("stair_crown", b, 6.0, TOP + 1.62, b, 40.0, TOP - 6.0))
            continue
        shots.append(shot("landing_" + L["id"], mid - 30, R_LINE, L["y"] + 1.62, mid + 25, R_WALL, L["y"] + 1.6))
    shots.append(dict(name="stair_mid", eye=next(s for s in shots if s["name"] == "landing_wren")["eye"], look=[CENTRE[0], 22.0, CENTRE[1]]))
    return dict(about="The Great Stair (FWI-319): built by scripts/great_stair.gd from this table, made by scripts/godot/great_stair_rooms.py. "
                      "Bearings are degrees clockwise from north (-z) seen from above; u is the bearing unwound along the climb. Heights are castle y.",
                centre=list(CENTRE), r_well=R_WELL, r_wall=R_WALL, wall_t=WALL_T, walk=[WALK_IN, WALK_OUT], r_line=R_LINE,
                bottom=BOTTOM, top=TOP, crown_r=CROWN_R, arch=ARCH, headroom=round(check(lands), 2), landings=landings, shots=shots)


def merge(c, open_spot=None, out=None):
    import json
    def spot(rid, x, z, yaw):
        if open_spot is None:
            return [x, z, yaw, 0]
        return open_spot(json.load(open(out / f"{rid}.json"))["grid"], x, z, yaw)
    lands = solve()
    worst = check(lands)
    assert worst >= HEADROOM, f"the stair passes over itself with only {worst:.2f} m clear"
    hall = c["rooms"]["entrance-hall"]
    hall["stair"] = stair_table(lands)
    hall["doors"].pop("tower", None)
    hall["doors"].update(landing_doors(lands))
    for rid in GONE:
        c["rooms"].pop(rid, None)
    rooms = c["rooms"]
    # the rooms not built by make_maze_rooms.py: a door of theirs that was shut now opens onto the stair
    gh = rooms["greenhouse"]["doors"]["baths"]
    gh.pop("closed", None)
    gh.update(dict(live=True, to="entrance-hall/green_greenhouse", label="walk through to the Great Stair", sign="The Great Stair", arrive=[-0.95, 2.45, -0.345, 0]))
    mw = rooms["moonwell-pavilion"]["doors"]["south"]
    mw.pop("closed", None)
    mw.update(dict(live=True, thing="look through the south arch", to="entrance-hall/attic_moon", label="go down the south steps to the Great Stair", sign="The Great Stair"))
    rooms["rooftops"]["doors"]["great_stair"] = dict(to="entrance-hall/attic_roof", arrive=[1.0, 0.45, 1.5708, 0],
                                                     sign="The stair-turret door on the leads", note="rooftops.gd: come in this way and the turret door takes you back to the stair")
    # the library's top floor (castle.json run, in Wren Tower's own scene): its West Wing door at the stair-head end opens onto the stair
    w = c["run"]["doors"]["west"]
    w.pop("closed", None)
    w.update(dict(to="entrance-hall/wren_library", sign="The Great Stair", arrive=[16.2, 0.75, -1]))
    rooms["circle"]["doors"]["run_west"] = dict(run="west")
    rooms["attic"]["doors"]["hatch"].update(wide=0.8, high=1.05)      # a low hatch in the loft's south wall, not a full door
    rooms["circle"]["doors"]["hatch"] = dict(kind="door", to="attic/hatch", note="the closet's attic hatch (closet_dress.gd): its E goes up, and coming down you land in the closet")
    # the study (exported from web/study): a door it never had, in its east wall, onto the stair's Coat Landing
    rooms["study"]["doors"]["great_stair"] = dict(add=True, live=True, thing="walk through to the Great Stair", to="entrance-hall/coat_study",
                                                  label="walk through to the Great Stair", build=[6.37, 0.0, 4.6, -90], wide=1.5, high=2.6,
                                                  sign="The Great Stair", arrive=spot("study", 5.3, 4.6, 1.5708))
    # Elenwe's room (exported): the low door from the Coat Landing's west passage (the vistas thread's corridor goes between later)
    rooms["elenwes-room"]["doors"]["great_stair"] = dict(add=True, live=True, thing="go out by the low door", to="entrance-hall/coat_west",
                                                         label="go out to the Great Stair", build=[4.17, 0.0, 3.2, -90], wide=1.1, high=1.9,
                                                         sign="The Great Stair", arrive=spot("elenwes-room", 3.3, 3.2, 1.5708))
    # the castle plan: your room and its attic sit north of the shaft, off the Wren Landing, not inside it
    rooms["circle"]["at"] = [-7.0, 9.6, -5.6]
    rooms["attic"]["at"] = [-7.0, 12.6, -8.0]
    return lands


if __name__ == "__main__":
    lands = solve()
    for L in lands:
        f = L.get("flight", {})
        print(f"{L['id']:11s} y {L['y']:5.1f}  u {L['u0']:7.1f}..{L['u1']:7.1f}  mid bearing {((L['u0'] + L['u1']) / 2) % 360:5.1f} (aim {L['aim']})"
              + (f"  flight {f['steps']} steps, going {f['going']:.3f}, rise {f['rise']:.3f}, {f['u1'] - f['u0']:.0f} deg" if f else ""))
    print("headroom", round(check(lands), 2), "turns", round((lands[-1]["u1"] - lands[0]["u0"]) / 360, 2))
