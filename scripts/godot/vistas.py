"""Milestone 2, 'Vistas and open spaces' (Linear FWI-331): the tables that open the castle up. make_maze_rooms.py imports this
file, builds the arches into the maze rooms' walls and merge() writes these tables into data/castle.json, so the game reads
one source. maze_check.py checks them. Edit here and re-run (README):

    python3 scripts/godot/make_maze_rooms.py && python3 scripts/godot/maze_check.py

The design rules: see the landmark, not the route; open spaces ringed by small closed rooms; each opening shows one thing and
hides at least two; real doors guard rewards; a calm place to rest after a big view."""
import json, math, pathlib

GAME = pathlib.Path(__file__).resolve().parents[2] / "godot/CircleRoom"

# ---------------------------------------------------------------- arches
# Door pairs that become open arches: no leaf, no loading card once the runtime walks them. Both sides carry the same kind,
# wide and high (metres, the opening) and gap (metres between the two rooms' inside wall planes; each room's walls are built
# outside it, -0.3 to 0, so two plain walls back to back make 0.6). Secrets and private rooms always stay doors.
GAP = 0.6
ARCHES = [
 # the Entrance Hall's north wall already has its arched hole, 2.2 x 3.0 at hall x 7.0 (wing_entrance_hall.gd _passage)
 dict(a="entrance-hall/library", b="library/great", kind="arch", wide=2.2, high=3.0, gap=GAP, sides={
  "entrance-hall/library": dict(hide=["n8", "n131", "n403"],       # the hall's north wall (it z-fights the library's n1), gallery bracket, dark board
                                shows="the library's hearth and floating books through the open great doors",
                                hides=["the spiral stair up to the gallery", "the Quiet Shelf behind the stacks"]),
  "library/great": dict(hide=["n244", "n245", "n246", "n247", "n248", "n249", "n250", "n251", "n25"],   # the painted great doors, the upright behind
                        shows="the Entrance Hall's great lantern on its chain",
                        hides=["the dining wing behind the Portrait door", "the Headmaster's door past the east arch"])}),
 dict(a="entrance-hall/cloister", b="east-hall/hall", kind="arch", wide=2.4, high=3.0, gap=GAP, sides={
  # the hall's old east wall with its 1.8 m hole, its door surround, the dark board and the wainscot that hall_vistas.gd remakes
  "entrance-hall/cloister": dict(hide=["n10", "n49", "n405", "n41", "n42", "n43", "n44", "n45", "n46"],
                                 shows="the East Hall's lamplit run to the Lamp Alcove",
                                 hides=["the Post Room door", "the stair down to the Undercroft"]),
  "east-hall/hall": dict(hide=[], shows="the Entrance Hall's hanging lantern",
                         hides=["the library beyond the north arch", "the gallery above the hall"])}),
 dict(a="cloister-walk/fountain", b="fountain-court/cloister", kind="arch", wide=2.4, high=3.0, gap=GAP, sides={
  "cloister-walk/fountain": dict(hide=[], shows="the fountain",
                                 hides=["the Lantern Alcoves door", "the Tree Court through the east door"]),
  "fountain-court/cloister": dict(hide=[], shows="the cloister's lamps and benches",
                                  hides=["the Rainy Common Room door", "the Observatory stair at the walk's far end"])}),
]
# sides: per door of the pair, what the opening is (design rule 5: each opening shows one thing and hides at least two),
# written onto that door in castle.json:
#   hide -> glimpse_hide: node names of THAT door's own room model (model/wings/<id>.glb) to hide when the room is shown as
#           a glimpse through this arch from the other side (whatever of it would stand in, or fight, the other room's opening)
#   shows -> shows: the one thing you see through the opening from this side; hides -> hides: exactly two things it keeps hidden
KINDS = ("door", "arch", "open", "low", "magic")      # low and magic are the Great Stair's (a stooping door, a shortcut home)
SECRET_ROOMS = ("trimmers-cell", "cartographers-closet", "ringers-nook", "green-room", "copyists-chute")
PRIVATE_ROOMS = ("elenwes-room", "headmaster", "library-restricted", "bath")


def arch(rid, key):
    """The arch a door belongs to, as {kind, wide, high, gap, other: 'room/door', hide, shows, hides (this side's)}; None for a
    plain door."""
    ref = f"{rid}/{key}"
    for a in ARCHES:
        if ref in (a["a"], a["b"]):
            side = a.get("sides", {}).get(ref, {})
            return dict(kind=a["kind"], wide=a["wide"], high=a["high"], gap=a["gap"], other=a["b"] if ref == a["a"] else a["a"],
                        hide=list(side.get("hide", [])), shows=side.get("shows", ""), hides=list(side.get("hides", [])))
    return None


# ---------------------------------------------------------------- the library's own frame
# The library is hand-built (export_rooms.py) and mirrored against the plan: its x runs with the plan's, its z against it.
# Its walls (model/wings/library.glb): n1 the great-doors wall at z -1.4, n2 at z 11.3, n3 x -9, n4 x 9 (the 18 x 12.7 of
# its size); the great doors' frame (n244) is 2.24 wide round x 0, standing on the bookcases' fronts at z -1.0.
LIB_X, LIB_Z = 9.0, 11.3          # plan x = at.x + 9 + lx; plan z = at.z + 11.3 - lz; facing on the plan = 180 - facing
# library/great in the library's own metres: on the masonry wall plane (z -1.4) plus the 0.03 every built door sits in
# (make_maze_rooms.door_place), facing 0 = +z, into the room (its arrive [0, -0.1, pi] looks +z, down the library)
LIBRARY_GREAT_BUILD = [0.0, 0.0, -1.37, 0]


def plan_point(rid, at, build):
    """A door's build [x, y, z, facing] as a point on the castle plan: (x, y, z, facing degrees), the library unmirrored."""
    if rid == "library":
        return (at[0] + LIB_X + build[0], at[1] + build[1], at[2] + LIB_Z - build[2], (180 - build[3]) % 360)
    return (at[0] + build[0], at[1] + build[1], at[2] + build[2], build[3] % 360)


def inward(facing):
    """The plan direction (x, z) a door faces: 0 is +z, 90 is +x."""
    f = math.radians(facing)
    return (round(math.sin(f), 6), round(math.cos(f), 6))


# ---------------------------------------------------------------- windows (open ones; none yet)
# A window you can see out of, cut through the wall instead of a glowing pane. Each entry:
#   dict(room="fountain-court", wall="n"|"s"|"e"|"w", along=metres along the wall (x on n/s, z on w/e, room's own metres),
#        wide=metres, sill=metres up, top=metres up (the arch's crown), shows="the one thing it frames (a landmark id or room)",
#        hides=["two things it keeps out of sight", "..."])
WINDOWS = []

# ---------------------------------------------------------------- landmarks
# What you steer by from afar. Plan metres (x east, z south, origin the Entrance Hall's north-west corner); base and top are
# heights; glow is the colour it shows at night; room is the room it belongs to. x, z, base and top left as None are taken from
# the room's place and size on the plan (merge()), so they follow the room if it moves; 'rise' is what stands above its walls.
LANDMARKS = [
 dict(id="great-stair", title="The Great Stair tower", room="entrance-hall", x=-5.8, z=2.85, r=5.4, base=-1.6, top=36.0,
      glow=[1.0, 0.78, 0.42], shows="the Crown, the lit lantern at the top of the stair"),
 dict(id="observatory", title="The Star Tower dome", room="observatory", x=51.5, z=-10.5, r=4.5, base=9.6, top=15.6,
      glow=[0.62, 0.74, 1.0], shows="the brass-ribbed dome and its slit"),
 dict(id="moonwell", title="The Moonwell Pavilion", room="moonwell-pavilion", x=16.0, z=-38.0, r=6.0, base=14.0, top=22.0,
      glow=[0.78, 0.82, 1.0], shows="the glass-ribbed dome on the highest roof, moonlit"),
 dict(id="owl-loft", title="The Owl Loft dormer", room="owl-loft", x=None, z=None, r=1.2, base=None, top=None, rise=1.0,
      glow=[1.0, 0.66, 0.3], shows="one lantern in a dormer under the north roofs"),
 dict(id="gull-turret", title="The Gull Turret", room="gull-turret", x=None, z=None, r=2.4, base=None, top=None, rise=1.6,
      glow=[1.0, 0.72, 0.4], shows="the lit window seat high on the east range"),
 dict(id="greenhouse", title="The Greenhouse", room="greenhouse", x=None, z=None, r=5.0, base=None, top=None, rise=0.0,
      glow=[0.45, 0.9, 0.5], shows="green glass glowing at the end of the west wing"),
]
LANDMARKS_ABOUT = ("What you steer by from afar (FWI-331: see the landmark, not the route). Written by scripts/godot/vistas.py. "
                   "x, z: the landmark's middle on the plan (metres, x east, z south, origin the Entrance Hall's north-west corner); "
                   "r: its rough radius; base, top: its foot and crown heights; glow: [r, g, b] it shows at night; room: whose it is; "
                   "c: [x, z] again, as one centre pair (what landmarks.gd reads); "
                   "shows: what you see of it.")


def landmarks(rooms):
    """LANDMARKS with every None filled from the rooms' plan places (castle.json rooms)."""
    out = []
    for lm in LANDMARKS:
        lm = dict(lm)
        r = rooms.get(lm["room"], {})
        at, size = r.get("at", [0, 0, 0]), r.get("size", [0, 0, 0])
        if lm["x"] is None:
            lm["x"] = round(at[0] + size[0] / 2, 2)
        if lm["z"] is None:
            lm["z"] = round(at[2] + size[2] / 2, 2)
        if lm["base"] is None:
            lm["base"] = at[1]
        if lm["top"] is None:
            lm["top"] = round(at[1] + size[1] + lm.get("rise", 0.0), 2)
        lm.pop("rise", None)
        lm["c"] = [lm["x"], lm["z"]]
        out.append(lm)
    return out


DOOR_KEYS_KIND = (" kind: 'door' (a leaf, behind the loading card), 'arch' (an open arch, no leaf) or 'open' (a gap with no head);"
                  " every door has one, 'door' unless scripts/godot/vistas.py ARCHES says otherwise. An arch or open door also has"
                  " wide, high (metres, the opening) and gap (metres between the two rooms' inside wall planes; each room's walls"
                  " stand outside it, -0.3 to 0, so 0.6 is two walls back to back). Both sides of an arch carry the same kind,"
                  " wide, high and gap. Each side of an arch also says what it is: shows (the one thing you see through it from"
                  " this side), hides (exactly two things it keeps out of sight) and glimpse_hide (node names of this door's own"
                  " room model to hide when that room is shown as a glimpse through the arch from the other side). Secrets and private rooms are always doors. The library's build is in its own (mirrored)"
                  " metres: plan x = at.x + 9 + x, plan z = at.z + 11.3 - z, facing 180 - facing.")


def door_keys(text):
    """castle.json's door_keys with the kind/gap paragraph (re)written at its end."""
    return text.split(" kind:")[0] + DOOR_KEYS_KIND


# ---------------------------------------------------------------- looks
_styles = None


def style(rid, other=""):
    """How an arch between two rooms looks: {rgb of its dressed stone, ring (the moulding's radius), plinth}. The era styles
    (data/styles.json, make_styles.py) take over here when they exist; until then a neutral warm stone."""
    global _styles
    if _styles is None:
        p = GAME / "data/styles.json"
        try:
            _styles = json.load(open(p)) if p.exists() else {}
        except ValueError:
            _styles = {}
    look = dict(rgb="#b4a88e", ring=0.07, plinth=True)
    slug = _styles.get("links", {}).get(f"{rid}|{other}") or _styles.get("links", {}).get(f"{other}|{rid}") or _styles.get("rooms", {}).get(rid)
    s = _styles.get(slug) if slug else None
    if isinstance(s, dict) and isinstance(s.get("frame"), dict) and s["frame"].get("rgb"):
        rgb = s["frame"]["rgb"]
        if not isinstance(rgb, str):        # [r, g, b] in 0-1 (or 0-255)
            k = 255.0 if max(rgb[:3]) > 1 else 1.0
            rgb = "#%02x%02x%02x" % tuple(int(max(0.0, min(1.0, c / k)) * 255) for c in rgb[:3])
        look["rgb"] = rgb
    return look
