#!/usr/bin/env python3
"""The lived-in pass for the castle's rooms (5 Dec 2026, Forest: "polish and improve, full with life, decor and secrets,
each room"). Writes godot/CircleRoom/data/room_polish.json, which scripts/room_polish.gd lays over each room when you go in:

  mats   [mesh-name prefix, texture, tint, scale]       real PBR surfaces for the generated rooms' flat colours
  hide   [mesh-name prefix]                              generated boxes a better piece replaces
  boxes  [x, y0, z, w, h, d, texture, tint, yaw, solid, name]   joinery: shelves, beams, rugs, sheets, crates
  cyls   [x, y0, z, r_bottom, r_top, h, texture, tint, tilt, name, solid]   round things; h 0 makes a ball
  props  [model, x, y, z, yaw, scale, radius]            real models from model/polish/props (radius > 0 blocks the floor)
  lights [x, y, z, colour, energy, range, flicker]
  life   [kind, x, y, z, ...]                             see room_polish.gd _life

Metres, the room's own coordinates (x east, z south, origin its north-west corner, as scripts/godot/make_simple_rooms.py
and make_maze_rooms.py build them). Textures: model/polish/tex/<name> (CC0, Poly Haven, from assets/textures). Run:

    python3 scripts/godot/make_room_polish.py

It checks every room it writes: no furniture on a way in, every door still reachable, the floor still one piece.
"""
import json
import math
import pathlib
import random
import sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))

ROOT = pathlib.Path(__file__).resolve().parents[2]
GAME = ROOT / "godot/CircleRoom"
OUT = GAME / "data/room_polish.json"
PROPS = GAME / "model/polish/props"
TEXS = GAME / "model/polish/tex"


class Room:
    def __init__(self, rid):
        self.id = rid
        self.d = {"mats": [], "hide": [], "boxes": [], "cyls": [], "props": [], "lights": [], "life": [], "leaves": []}
        self.rng = random.Random(rid)

    def mat(self, prefix, tex, tint="", scale=1.0):
        self.d["mats"].append([prefix, tex, tint, scale])

    def hide(self, *prefixes):
        self.d["hide"] += list(prefixes)

    def box(self, x, y, z, w, h, d, tex, tint="", yaw=0, solid=False, name="", tilt=0):
        b = [r2(x), r2(y), r2(z), r2(w), r2(h), r2(d), tex, tint, yaw, solid, name]
        self.d["boxes"].append(b + [tilt] if tilt else b)

    def cyl(self, x, y, z, rb, rt, h, tex, tint="", tilt=0, name="", solid=False, yaw=0):
        self.d["cyls"].append([r2(x), r2(y), r2(z), r2(rb), r2(rt), r2(h), tex, tint, tilt, name, solid, yaw])

    def rod(self, x, y, z, length, axis, tex, tint="", rad=0.015, name=""):
        """a round bar lying along x or z, centred on (x, y, z) (a tilted cyl turns about its middle, which sits h/2 up)"""
        self.cyl(x, y - length / 2, z, rad, rad, length, tex, tint, 90, name, False, 90 if axis == "x" else 0)

    def ball(self, x, y, z, r, tex, tint="", name=""):
        self.cyl(x, y, z, r, r, 0, tex, tint, 0, name)

    def prop(self, model, x, z, y=0.0, yaw=0, s=1.0, r=0.0):
        assert (PROPS / f"{model}.glb").exists(), model
        self.d["props"].append([model, r2(x), r2(y), r2(z), yaw, s, r])

    def light(self, x, y, z, col="#ffb070", energy=1.0, rng=4.0, flicker=0.0):
        self.d["lights"].append([r2(x), r2(y), r2(z), col, energy, rng, flicker])

    def life(self, kind, x, y, z, *more):
        self.d["life"].append([kind, r2(x), r2(y), r2(z)] + list(more))

    def pendulum(self, x, y, z, name, amount, rate, axis="x"):
        """everything named name* swings as one about the pivot (x, y, z): a swing on its ropes, a bell on its yoke"""
        self.life("pendulum", x, y, z, name, amount, rate, axis)

    # ---- little compositions
    def candle(self, x, y, z, kind="candle_pillar", lit=True):
        h = {"candle_pillar": 0.124, "candle_stub_melted_1": 0.052, "candle_stub_melted_2": 0.068, "candle_taper": 0.232, "chamberstick_brass": 0.115}[kind]
        self.prop(kind, x, z, y)
        if lit:
            self.life("flame", x, y + h, z, 0.5)

    def window(self, wall, along, y0, w, h, W, D, sky="#d6e2ee", sill=True, tex="oak"):
        """a lit pane on a wall with a frame and a sill (the pane glows: daylight through glass)"""
        t = 0.04
        if wall in "ns":
            z = 0.03 if wall == "n" else D - 0.03
            inward = 1 if wall == "n" else -1
            self.box(along, y0, z, w, h, t, "glow", sky)
            for dx in (-1, 1):
                self.box(along + dx * (w / 2 + 0.04), y0 - 0.05, z + inward * 0.03, 0.08, h + 0.1, 0.06, tex, "")
            self.box(along, y0 + h, z + inward * 0.03, w + 0.16, 0.08, 0.06, tex, "")
            self.box(along, y0 + h / 2 - 0.02, z + inward * 0.03, w, 0.04, 0.04, tex, "")      # a glazing bar
            self.box(along, y0, z + inward * 0.03, 0.04, h, 0.04, tex, "")
            if sill:
                self.box(along, y0 - 0.06, z + inward * 0.12, w + 0.24, 0.06, 0.24, tex, "")
            return (along, y0, z + inward * 0.12)
        x = 0.03 if wall == "w" else W - 0.03
        inward = 1 if wall == "w" else -1
        self.box(x, y0, along, t, h, w, "glow", sky)
        for dz in (-1, 1):
            self.box(x + inward * 0.03, y0 - 0.05, along + dz * (w / 2 + 0.04), 0.06, h + 0.1, 0.08, tex, "")
        self.box(x + inward * 0.03, y0 + h, along, 0.06, 0.08, w + 0.16, tex, "")
        self.box(x + inward * 0.03, y0 + h / 2 - 0.02, along, 0.04, 0.04, w, tex, "")
        self.box(x + inward * 0.03, y0, along, 0.04, h, 0.04, tex, "")
        if sill:
            self.box(x + inward * 0.12, y0 - 0.06, along, 0.24, 0.06, w + 0.24, tex, "")
        return (x + inward * 0.12, y0, along)

    def shelf(self, wall, along, y, w, W, D, tex="oak", tint="", depth=0.24):
        """a plank shelf on two brackets; returns the middle of its top"""
        if wall in "ns":
            z = depth / 2 + 0.01 if wall == "n" else D - depth / 2 - 0.01
            self.box(along, y, z, w, 0.04, depth, tex, tint)
            for dx in (-0.35, 0.35):
                self.box(along + dx * w, y - 0.16, z, 0.04, 0.16, depth * 0.8, "cast_iron", "#2a2622")
            return (along, y + 0.04, z)
        x = depth / 2 + 0.01 if wall == "w" else W - depth / 2 - 0.01
        self.box(x, y, along, depth, 0.04, w, tex, tint)
        for dz in (-0.35, 0.35):
            self.box(x, y - 0.16, along + dz * w, depth * 0.8, 0.16, 0.04, "cast_iron", "#2a2622")
        return (x, y + 0.04, along)

    def books(self, x, y, z, length, along="x", n=None, tall=0.24):
        """a row of book spines standing on a shelf"""
        cols = ["#6a2a24", "#2e4a3a", "#3a3a5a", "#7a5a2a", "#4a2a3a", "#2a3a4a", "#8a6a3a", "#5a3020"]
        k = 0.0
        n = n or int(length / 0.045)
        for i in range(n):
            th = 0.025 + self.rng.random() * 0.03
            hh = tall * (0.75 + self.rng.random() * 0.3)
            if k + th > length:
                break
            c = self.rng.choice(cols)
            if along == "x":
                self.box(x - length / 2 + k + th / 2, y, z, th, hh, 0.17, "plain", c)
            else:
                self.box(x, y, z - length / 2 + k + th / 2, 0.17, hh, th, "plain", c)
            k += th + 0.003

    def beams(self, W, D, H, along="z", every=1.6, tex="dark_wood", tint=""):
        if along == "z":
            x = every
            while x < W - 0.3:
                self.box(x, H - 0.24, D / 2, 0.16, 0.22, D, tex, tint)
                x += every
        else:
            z = every
            while z < D - 0.3:
                self.box(W / 2, H - 0.24, z, W, 0.22, 0.16, tex, tint)
                z += every

    def skirting(self, W, D, tex="dark_wood", tint="", h=0.14):
        self.box(W / 2, 0, 0.02, W, h, 0.03, tex, tint)
        self.box(W / 2, 0, D - 0.02, W, h, 0.03, tex, tint)
        self.box(0.02, 0, D / 2, 0.03, h, D, tex, tint)
        self.box(W - 0.02, 0, D / 2, 0.03, h, D, tex, tint)

    def wainscot(self, W, D, h=1.0, tex="wooden_panels", tint="", skip=()):
        for wall, (x, z, w, d) in {"n": (W / 2, 0.015, W, 0.03), "s": (W / 2, D - 0.015, W, 0.03), "w": (0.015, D / 2, 0.03, D), "e": (W - 0.015, D / 2, 0.03, D)}.items():
            if wall not in skip:
                self.box(x, 0, z, w, h, d, tex, tint)
        for wall, (x, z, w, d) in {"n": (W / 2, 0.035, W, 0.05), "s": (W / 2, D - 0.035, W, 0.05), "w": (0.035, D / 2, 0.05, D), "e": (W - 0.035, D / 2, 0.05, D)}.items():
            if wall not in skip:
                self.box(x, h, z, w, 0.04, d, "dark_wood", tint)

    def _pane_bar(self, wall, along, y, w, h, W, D, t):
        """a bar laid on a window in the wall (along it: w wide; h tall), just proud of the glass"""
        if wall == "n":
            self.box(along, y, 0.09, w, h, t, "dark_wood", "#3a3028")
        elif wall == "s":
            self.box(along, y, D - 0.09, w, h, t, "dark_wood", "#3a3028")
        elif wall == "w":
            self.box(0.09, y, along, t, h, w, "dark_wood", "#3a3028")
        else:
            self.box(W - 0.09, y, along, t, h, w, "dark_wood", "#3a3028")

    def table(self, x, z, w, d, h, tex="oak", tint="", top=0.05, leg=0.07, yaw=0):
        """a real table: a top with a lip and four turned-square legs (the generated block it replaces is hidden)"""
        self.box(x, h - top, z, w, top, d, tex, tint, yaw)
        self.box(x, h - top - 0.08, z, w - 0.1, 0.08, d - 0.1, tex, tint, yaw)       # the apron under the top
        c, sn = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
        for sx in (-1, 1):
            for sz in (-1, 1):
                lx, lz = sx * (w / 2 - leg), sz * (d / 2 - leg)
                self.box(x + lx * c + lz * sn, 0, z - lx * sn + lz * c, leg, h - top, leg, tex, tint, yaw)

    def cupboard(self, x, z, w, d, h, face, tex="dark_wood", tint="", doors=2):
        """a carcass with panelled doors and brass knobs on the side facing 'face' (n, s, e, w: the way it looks)"""
        self.box(x, 0.06, z, w, h - 0.06, d, tex, tint)
        self.box(x, 0, z, w - 0.06, 0.06, d - 0.06, "dark_wood", "#2a1e14")       # the plinth, set back
        self.box(x, h, z, w + 0.06, 0.04, d + 0.06, tex, tint)                     # the top, proud
        along_x = face in "ns"
        span = w if along_x else d
        sign = {"n": -1, "s": 1, "w": -1, "e": 1}[face]
        fx, fz = (x, z + sign * d / 2) if along_x else (x + sign * w / 2, z)
        for k in range(doors):
            off = -span / 2 + span * (k + 0.5) / doors
            px, pz = (fx + off, fz) if along_x else (fx, fz + off)
            pw = span / doors - 0.08
            if along_x:
                self.box(px, 0.16, pz + sign * 0.006, pw, h - 0.3, 0.012, tex, tint)
                self.box(px + (0.04 if k % 2 == 0 else -0.04) * (1 if k == 0 else 1) + (pw / 2 - 0.06) * (1 if k == 0 else -1), h * 0.55, pz + sign * 0.02, 0.03, 0.03, 0.03, "brass_aged")
            else:
                self.box(px, 0.16, pz, 0.012, h - 0.3, pw, tex, tint)
                self.box(px + sign * 0.02, h * 0.55, pz + (pw / 2 - 0.06) * (1 if k == 0 else -1), 0.03, 0.03, 0.03, "brass_aged")

    def stool(self, x, z, h=0.5, tex="oak"):
        self.cyl(x, h - 0.04, z, 0.17, 0.17, 0.04, tex)
        for a in range(3):
            ang = a * 2 * math.pi / 3
            self.cyl(x + 0.11 * math.cos(ang), 0, z + 0.11 * math.sin(ang), 0.022, 0.018, h - 0.04, tex)


def r2(v):
    return round(float(v), 3)


# ======================================================================== the eight little rooms
def kitchen():
    r = Room("kitchen")
    W, D, H = 7.0, 5.5, 3.2
    r.mat("n_floor", "flagstone_floor", "#f4ece0", 1.2)
    r.mat("n_wall", "plaster_limewash", "#efe0c4")
    r.mat("n_ceiling", "plaster_limewash", "#d8c8a8")
    r.mat("n_door", "rough_pine_door", "#a07850")
    r.mat("prop_range", "cast_iron", "#9a948c")
    r.hide("prop_worktable", "prop_dresser", "prop_stool", "prop_larder")
    r.table(3.5, 3.3, 2.6, 1.0, 0.9, "oak", "#e0c8a8", top=0.07, leg=0.09)
    r.cupboard(0.5, 2.8, 0.5, 2.4, 0.9, "e", "dark_wood", "", 3)                 # the dresser's base
    r.box(0.27, 0.94, 2.8, 0.04, 1.06, 2.4, "dark_wood", "")                     # its back boards and rack
    for y in (1.12, 1.5, 1.88):
        r.box(0.42, y, 2.8, 0.3, 0.03, 2.4, "dark_wood", "")
    r.box(0.42, 0.94, 1.62, 0.3, 1.06, 0.04, "dark_wood", "")
    r.box(0.42, 0.94, 3.98, 0.3, 1.06, 0.04, "dark_wood", "")
    r.cupboard(6.0, 0.3, 1.6, 0.5, 2.0, "s", "rough_pine_door", "#c8a880", 2)      # the larder
    r.stool(2.0, 4.2)
    r.mat("prop_larder", "rough_pine_door", "#b89870")
    r.mat("prop_sink", "slate_floor", "#c8c4bc")
    r.beams(W, D, H, "z", 1.4)
    r.skirting(W, D)
    # the chimney breast over the range, its mantel shelf and the copper on it
    r.box(3.5, 1.0, 0.3, 2.5, H - 1.0, 0.55, "rustic_stone_wall", "#c8b8a0")
    r.box(3.5, 1.55, 0.62, 2.7, 0.06, 0.22, "dark_wood")
    for i, x in enumerate([2.5, 2.9, 3.3]):
        r.prop("jug_01" if i == 1 else "brass_vase_03", x, 0.66, 1.61, 20 * i)
    r.prop("coffee_grinder", 4.2, 0.66, 1.61, -20)
    r.prop("candle_taper", 4.55, 0.66, 1.61)
    r.prop("kettle_copper", 3.0, 0.8, 1.0, 30)
    r.life("steam", 3.05, 1.27, 0.8)
    r.light(3.5, 0.45, 1.2, "#ff7a30", 1.4, 3.0, 0.9)          # the firebox's glow on the flags
    r.box(3.5, 0.18, 1.115, 0.8, 0.36, 0.02, "glow", "#ff9a48")   # the firebox door, glowing
    # a pan rail over the worktable, with pots
    r.box(3.5, 2.25, 3.3, 2.4, 0.04, 0.04, "brass_aged")
    for i, x in enumerate([2.5, 2.95, 3.4, 3.85, 4.3]):
        rr = [0.13, 0.1, 0.15, 0.09, 0.12][i]
        r.cyl(x, 1.85 + (0.15 - rr), 3.3, rr, rr * 1.05, rr * 1.1, "copper_hammered", "", name="pan%d" % i)
        r.box(x, 2.0 + (0.15 - rr) + rr * 1.1 - 0.15, 3.3, 0.012, 0.25, 0.012, "cast_iron", "#2a2622")
    r.life("swing", 0, 0, 0, "pan", 0.03, 1.1)
    # on the worktable
    r.prop("tea_set_01", 3.0, 3.35, 0.9, 10, 0.6)
    r.prop("wooden_bowl_02", 4.1, 3.2, 0.9)
    for (x, z, m) in [(4.08, 3.18, "lemon"), (4.15, 3.24, "lemon"), (4.04, 3.25, "lime")]:
        r.prop(m, x, z, 0.93, 40)
    r.prop("ginger", 4.5, 3.5, 0.9, 70, 0.5)
    r.prop("book_stack", 2.4, 3.6, 0.9, 80, 0.8)
    r.candle(2.4, 0.9, 3.0)
    r.prop("teacup_saucer", 3.6, 3.65, 0.9)
    r.life("steam", 3.6, 0.96, 3.65)
    # the dresser: plates on its rack, jars along its top
    for row, y in enumerate((1.15, 1.53)):
        for i in range(6):
            r.cyl(0.36, y, 1.85 + i * 0.38, 0.13, 0.13, 0.012, "plain", ["#e8e2d4", "#c8d8ec", "#e8e2d4"][(i + row) % 3], 90 - 12)
    for i, m in enumerate(["jar_of_violets", "brass_vase_03", "jug_01", "teapot", "wooden_bowl_02"]):
        r.prop(m, 0.45, 1.9 + i * 0.45, 1.91, 90)
    for i, m in enumerate(["jug_01", "wooden_bowl_02", "planter_pot_clay"]):
        r.prop(m, 0.5, 1.95 + i * 0.7, 0.94, 90)
    # the herb window (west, north of the dresser) and the herbs on its sill
    sx, sy, sz = r.window("w", 0.8, 1.2, 0.9, 1.1, W, D, "#cfdfe8")
    r.prop("planter_pot_clay", sx, sz - 0.25, sy, 0, 0.7)
    r.prop("planter_pot_clay", sx, sz + 0.25, sy, 40, 0.7)
    r.prop("fern_02", sx, sz, sy + 0.12, 0, 0.35)
    r.life("motes", 1.0, 1.7, 0.8, 0.6, 0.6, 0.5)
    # a shelf of crocks by the door, herb bundles drying on the beam
    tx, ty, tz = r.shelf("s", 2.4, 1.55, 2.4, W, D)
    for i, m in enumerate(["wooden_bowl_02", "jug_01", "jar_of_violets", "brass_vase_03", "teapot", "wooden_bowl_02"]):
        r.prop(m, 1.4 + i * 0.4, tz, ty, 180)
    for i in range(7):
        x = 1.15 + i * 0.12
        r.cyl(1.4 + i * 0.3, 2.5, 2.0 + (i % 2) * 0.6, 0.012, 0.05, 0.26, "plain", ["#6f8a4a", "#8a9a5a", "#a08a5a"][i % 3], name="herb%d" % i)
        r.box(1.4 + i * 0.3, 2.74, 2.0 + (i % 2) * 0.6, 0.06, 0.02, 0.06, "linen", "#c8a878")
    r.life("sway", 0, 0, 0, "herb", 0.06, 0.8)
    # sacks of flour and a basket of apples by the larder, a broom in the corner
    r.box(5.0, 0, 0.55, 0.45, 0.6, 0.4, "linen", "#d8ccb0", 10, True)
    r.box(4.95, 0.6, 0.55, 0.4, 0.1, 0.36, "linen", "#d0c4a8", 10)
    r.prop("wicker_basket_01", 6.4, 1.0, 0.0, 30, 1.0, 0.3)
    for i in range(5):
        r.ball(6.32 + (i % 3) * 0.08, 0.08, 0.95 + (i // 3) * 0.09, 0.04, "plain", "#b8412e")
    r.box(6.82, 0, 5.2, 0.04, 1.3, 0.04, "oak", "", 0, False, "broom")
    r.box(6.82, 0, 5.2, 0.16, 0.3, 0.06, "linen", "#b8a070")
    # the castle cat, asleep in front of the range, and a mouse that knows the way along the skirting
    r.life("cat", 1.9, 0.0, 1.55, 35, "#8a6a4a")
    r.life("mouse", 0.95, 0.0, 5.38, 4.8, 0.0, 5.38)
    r.light(3.5, 2.6, 3.3, "#ffc888", 0.8, 5.0, 0.0)
    return r


def laundry():
    r = Room("laundry")
    W, D, H = 6.0, 5.0, 3.0
    r.mat("n_floor", "slate_floor", "#e8e4dc", 1.2)
    r.mat("n_wall", "plaster_limewash", "#ebe6da")
    r.mat("n_ceiling", "plaster_limewash", "#d8d0c0")
    r.mat("n_door", "rough_pine_door", "#a07850")
    r.hide("prop_copper", "prop_tub", "prop_mangle", "prop_basket", "prop_bench")
    r.box(1.2, 0, 1.0, 1.3, 0.6, 1.3, "rustic_stone_wall", "#c89080")            # the copper's brick setting
    r.cyl(1.2, 0.6, 1.0, 0.5, 0.55, 0.42, "copper_hammered", "")
    r.cyl(1.2, 1.02, 1.0, 0.56, 0.56, 0.03, "copper_hammered", "")
    r.cyl(1.2, 1.0, 1.0, 0.47, 0.47, 0.03, "water", "#c8d8dc")
    r.cyl(3.2, 0, 1.0, 0.5, 0.58, 0.72, "oak", "#b09070")                         # the wash tub, hooped
    for y in (0.12, 0.55):
        r.cyl(3.2, y, 1.0, 0.52 + y * 0.1, 0.52 + y * 0.1, 0.04, "cast_iron", "#3a3836")
    r.cyl(3.2, 0.64, 1.0, 0.53, 0.53, 0.02, "water", "#d8e4e8")
    r.box(3.55, 0.3, 1.0, 0.05, 0.5, 0.45, "oak", "#d8c8a8", 20)                  # the washboard
    for sx in (-0.42, 0.42):                                                        # the mangle: iron frame, two rollers, a wheel
        r.box(5.0 + sx, 0, 1.3, 0.06, 1.15, 0.5, "cast_iron", "#3a3a3a")
    r.cyl(5.0, 0.72, 1.3, 0.09, 0.09, 0.8, "oak", "#e8dcc4", 90, yaw=90)
    r.cyl(5.0, 0.92, 1.3, 0.09, 0.09, 0.8, "oak", "#e8dcc4", 90, yaw=90)
    r.box(5.0, 0.0, 1.3, 0.84, 0.06, 0.4, "cast_iron", "#3a3a3a")
    r.cyl(5.48, 0.9, 1.3, 0.24, 0.24, 0.03, "cast_iron", "#3a3a3a", 90, "wheel", yaw=90)
    r.table(5.2, 3.8, 1.2, 0.5, 0.45, "oak", "", 0.04, 0.06)
    r.prop("wicker_basket_01", 1.2, 3.6, 0.0, 0, 2.2)
    r.mat("prop_line", "linen", "#e8e0d0")

    r.beams(W, D, H, "z", 1.5)
    r.skirting(W, D, "slate_floor", "#8a8680")
    # the copper's brick firebox glowing underneath, steam off it and the tub, soap bubbles where the washing is
    r.box(1.2, 0.05, 1.71, 0.5, 0.25, 0.02, "glow", "#ff8a40")
    r.light(1.2, 0.3, 1.9, "#ff7a30", 1.0, 2.6, 0.9)
    r.life("steam", 1.2, 1.05, 1.0)
    r.life("steam", 3.2, 0.85, 1.0)
    r.life("bubbles", 3.2, 0.8, 1.0, 0.3, 0.05, 0.3)
    r.cyl(1.2, 0.0, 1.0, 0.06, 0.06, H, "cast_iron", "#3a3836")       # the copper's flue
    # washing on the line, short enough to walk under, drying in the warm
    cols = ["#f4f0e8", "#dce6ee", "#f0e2d8", "#e6ecdc", "#f2eee6"]
    for i, x in enumerate([1.3, 2.1, 3.0, 3.9, 4.7]):
        hh = [0.55, 0.4, 0.6, 0.35, 0.5][i]
        r.box(x, 2.38 - hh, 3.2, 0.6, hh, 0.015, "linen", cols[i], 0, False, "sheet%d" % i)
        r.box(x - 0.22, 2.36, 3.2, 0.03, 0.06, 0.03, "oak", "#c8a878")
        r.box(x + 0.22, 2.36, 3.2, 0.03, 0.06, 0.03, "oak", "#c8a878")
        r.pendulum(x, 2.38, 3.2, "sheet%d" % i, 0.05, 0.8 + i * 0.07, "x")       # (from the line, in the warm air off the copper)
    # the airer on its pulley over the tub: two ends, four slats, a shirt and towels over it, the rope to a cleat on the wall
    for ex in (2.3, 4.1):
        r.box(ex, 2.5, 1.9, 0.04, 0.08, 0.7, "oak", "#c8a878")
        r.box(ex, 2.58, 1.9, 0.015, H - 2.58, 0.015, "linen", "#c8b48a")
    for k in range(4):
        r.rod(3.2, 2.54, 1.62 + k * 0.19, 1.8, "x", "oak", "#d8c0a0", 0.016)
    for (zz, c, hh) in [(1.62, "#f2eee6", 0.5), (1.81, "#dce6ee", 0.32), (2.0, "#e8d8c8", 0.6), (2.19, "#f4f0e8", 0.4)]:
        r.box(3.2, 2.54 - hh, zz, 1.3, hh, 0.012, "linen", c)
    r.box(W - 0.03, 1.5, 1.9, 0.04, 0.1, 0.04, "brass_aged")
    r.box(W - 0.06, 1.55, 1.9, 0.015, H - 1.55, 0.015, "linen", "#c8b48a")
    # the laundry cat, asleep on the warm folded sheets by the copper
    r.life("cat", 1.25, 0.34, 3.6, 30, "#e8a050")
    r.life("drips", 3.0, 1.75, 3.2)
    # the window (west) with soap on its sill; a shelf of soap, starch and blue by the mangle
    sx, sy, sz = r.window("w", 2.5, 1.2, 1.0, 1.1, W, D, "#d8e4ec")
    r.prop("jar_of_violets", sx, sz - 0.3, sy)
    r.box(sx, sy, sz + 0.2, 0.1, 0.06, 0.16, "plain", "#e8dcc0")
    r.life("motes", 0.9, 1.8, 2.5, 0.6, 0.6, 0.6)
    tx, ty, tz = r.shelf("e", 2.6, 1.6, 1.6, W, D)
    for i, m in enumerate(["wooden_bowl_02", "jug_01", "brass_vase_03", "jar_of_violets"]):
        r.prop(m, tx, tz - 0.55 + i * 0.36, ty, -90)
    # folded linen on the bench and in the basket, a wicker basket waiting
    for i, c in enumerate(["#f4f0e8", "#dce6ee", "#f0e2d8"]):
        r.box(5.4, 0.45 + i * 0.07, 3.8, 0.38, 0.07, 0.32, "linen", c)
    r.prop("wicker_basket_01", 4.9, 3.8, 0.45, 10)
    r.box(1.2, 0.12, 3.6, 0.72, 0.14, 0.5, "linen", "#ece6da")
    r.box(1.15, 0.26, 3.55, 0.5, 0.08, 0.36, "linen", "#dce6ee")
    r.prop("pillow", 1.3, 3.6, 0.3, 15, 0.6)
    # an iron, cooling on a trivet, on the mangle's board
    r.box(5.0, 1.1, 1.3, 0.2, 0.08, 0.12, "cast_iron", "#2e2c2a")
    # on the bare walls: the tin bath on its nail, the washday rota, a clock, the peg bag, a mirror for the hair
    r.cyl(W - 0.12, 1.05, 4.2, 0.42, 0.36, 0.22, "copper_hammered", "#b8b8b0", 90, yaw=90)
    r.box(W - 0.03, 1.9, 4.2, 0.04, 0.04, 0.04, "cast_iron", "#2a2826")
    r.box(3.0, 1.35, D - 0.025, 0.5, 0.65, 0.02, "oak", "#a88058")
    r.box(3.0, 1.4, D - 0.04, 0.42, 0.55, 0.01, "plain", "#f0e8d4")
    for k in range(6):
        r.box(3.0, 1.85 - k * 0.08, D - 0.047, 0.32 - (k % 3) * 0.05, 0.012, 0.005, "plain", "#3a3430")
    r.cyl(4.6, 2.05, D - 0.04, 0.17, 0.17, 0.05, "dark_wood", "", 90)
    r.cyl(4.6, 2.05, D - 0.07, 0.14, 0.14, 0.01, "plain", "#f4eedc", 90)
    r.box(4.6, 2.2, D - 0.08, 0.01, 0.1, 0.005, "plain", "#2a2622", 0, False, "hand_m")
    r.life("spin", 0, 0, 0, "hand_m", 0, 0.05)
    r.box(2.0, 1.0, D - 0.06, 0.32, 0.4, 0.08, "linen", "#c87a6a")             # the peg bag on its hook, pegs peeping out
    for k in range(4):
        r.box(1.9 + k * 0.06, 1.4, D - 0.06, 0.015, 0.07, 0.015, "oak", "#d8c0a0")
    r.prop("ornate_mirror_01", 0.03, 4.1, 1.3, 90, 0.7)
    r.light(3.0, 2.5, 2.5, "#ffe0b0", 0.6, 5.0)
    return r


def infirmary():
    r = Room("infirmary")
    W, D, H = 8.0, 5.5, 3.2
    r.mat("n_floor", "old_wood_floor", "#d8c0a0", 1.0)
    r.mat("n_wall", "plaster_limewash", "#f4f0e6")
    r.mat("n_ceiling", "plaster_limewash", "#ece6d8")
    r.mat("n_door", "rough_pine_door", "#c8b090")
    r.mat("prop_bed", "linen", "#f6f4ee")
    r.hide("prop_cabinet", "prop_desk", "prop_screen")
    r.table(1.5, 4.7, 1.4, 0.7, 0.8, "oak", "#b89878")
    for dx in (-0.35, 0.35):                                                    # Matron's two drawers, brass pulls
        r.box(1.5 + dx, 0.6, 4.34, 0.55, 0.1, 0.02, "oak", "#a88868")
        r.box(1.5 + dx, 0.64, 4.32, 0.08, 0.02, 0.02, "brass_aged")
    # the tonics cabinet: a cupboard below, open shelves of bottles above, the top for the flowers
    r.cupboard(7.6, 3.4, 0.5, 1.6, 0.9, "w", "dark_wood")
    r.box(7.83, 0.94, 3.4, 0.04, 0.86, 1.6, "dark_wood", "#4a3424")
    for zz in (2.62, 4.18):
        r.box(7.6, 0.94, zz, 0.5, 0.86, 0.04, "dark_wood")
    for yy in (1.32, 1.76):
        r.box(7.6, yy, 3.4, 0.5, 0.04, 1.6, "dark_wood")
    tonic = ["#7a4a2a", "#3a6a4a", "#4a5a8a", "#8a2a3a", "#c8a050", "#5a7a3a"]
    for i in range(9):
        zz = 2.75 + i * 0.165
        hh = 0.14 + (i * 7 % 5) * 0.025
        r.cyl(7.65, 0.94, zz, 0.045, 0.04, hh, "plain", tonic[i % 6])
        r.cyl(7.65, 0.94 + hh, zz, 0.015, 0.015, 0.04, "oak", "#c8a880")       # the corks
        if i % 3 != 1:
            r.cyl(7.62, 1.36, zz + 0.05, 0.035, 0.03, 0.1 + (i % 2) * 0.05, "plain", tonic[(i + 2) % 6])
    # the folding screen: three linen panels in oak frames, zigzag
    for k, (dx, yaw) in enumerate([(-0.52, 18), (0.0, -18), (0.52, 18)]):
        r.box(4.5 + dx, 0.06, 3.2 + (0.06 if k % 2 else 0), 0.5, 1.5, 0.02, "linen", "#ece2c8", yaw)
        for ex in (-0.26, 0.26):
            c, sn = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
            r.box(4.5 + dx + ex * c, 0.0, 3.2 + (0.06 if k % 2 else 0) - ex * sn, 0.03, 1.62, 0.04, "oak", "#b89870", yaw)
    r.skirting(W, D, "oak", "#c8b090")
    blankets = ["#a8bcd0", "#d8b0b0", "#b4c8a8", "#e0d0a8", "#b8b0d0", "#c8d8d8"]
    r.hide("prop_bed")
    iron = "#e6e4dc"
    for i in range(6):
        x = 1.2 + i * 1.2
        # a white iron bedstead: four posts with knobs, rails and spindles at head and foot, side irons, the mattress
        for (zz, top) in [(0.1, 1.05), (1.78, 0.78)]:
            for sx in (-0.45, 0.45):
                r.cyl(x + sx, 0.0, zz, 0.022, 0.022, top, "cast_iron", iron)
                r.ball(x + sx, top - 0.01, zz, 0.035, "brass_aged", "#d8b868")
            for yy in (top - 0.06, 0.42):
                r.rod(x, yy, zz, 0.9, "x", "cast_iron", iron, 0.014)
            for k in range(1, 8):
                r.cyl(x - 0.45 + k * 0.1125, 0.42, zz, 0.008, 0.008, top - 0.48, "cast_iron", iron)
        for sx in (-0.45, 0.45):
            r.box(x + sx, 0.3, 0.94, 0.03, 0.05, 1.68, "cast_iron", "#b8b6ae")
        r.box(x, 0.35, 0.94, 0.88, 0.16, 1.66, "linen", "#f6f4ee")
        r.box(x, 0.5, 1.15, 0.92, 0.05, 1.25, "linen", blankets[i])         # a turned-down blanket
        r.box(x, 0.55, 0.62, 0.92, 0.02, 0.12, "linen", "#ffffff")
        r.prop("pillow", x, 0.32, 0.51, 0, 0.85)
    r.life("cat", 3.6, 0.55, 1.25, 80, "#d8d0c0")                              # a cat asleep on bed three
    for x in (1.8, 4.2, 6.6):
        r.window("n", x, 1.35, 0.8, 1.2, W, D, "#e2ecf2", sill=False)
    r.life("motes", 4.2, 1.9, 0.6, 2.8, 0.5, 0.4)
    # the tonics cabinet: bottles in rows, a vase of flowers
    for i in range(5):
        r.prop(["brass_vase_03", "jar_of_violets", "carafe_and_glass", "brass_vase_03", "jar_of_violets"][i], 7.6, 2.75 + i * 0.16, 1.8, -90, 0.9)
    r.prop("glass_vase_flowers", 7.6, 3.9, 1.8, -90)
    r.life("sparkle", 7.55, 2.1, 3.3, 0.15, 0.2, 0.6)                         # the tonics are a little bit magic
    # Matron's desk
    r.prop("oil_lamp_vintage", 0.95, 4.75, 0.8, 0, 0.55)
    r.light(0.95, 1.25, 4.75, "#ffc880", 0.9, 3.5, 0.3)
    r.prop("inkwell_quill", 1.4, 4.85, 0.8)
    r.prop("journal_ink_stained", 1.7, 4.7, 0.8, 80)
    r.prop("round_spectacles", 1.95, 4.6, 0.82, 30)
    r.prop("cocoa_mug", 2.05, 4.85, 0.8)
    r.life("steam", 2.05, 0.92, 4.85)
    r.prop("rockingchair_01", 3.2, 4.55, 0.0, 200, 1.0, 0.45)
    r.prop("ottoman_01", 5.4, 3.95, 0.0, 10, 0.7, 0.35)
    r.prop("wicker_basket_01", 5.4, 3.95, 0.43, 0, 0.8)
    r.shelf("w", 3.0, 1.6, 1.2, W, D)
    r.books(0.14, 1.64, 3.0, 1.0, "z")
    r.light(4.0, 2.7, 2.8, "#fff0d8", 0.5, 6.0)
    return r


def headmaster():
    r = Room("headmaster-office")
    W, D, H = 6.5, 5.5, 3.4
    r.mat("n_floor", "old_wood_floor", "#9a7858", 0.9)
    r.mat("n_wall", "plaster_limewash", "#d8c4a4")
    r.mat("n_ceiling", "oak", "#8a6a4a")
    r.mat("n_door", "rough_pine_door", "#7a5a3a")
    r.mat("prop_desk", "dark_wood", "")
    r.mat("prop_chair", "dark_wood", "")
    r.mat("prop_rug", "wool_rug", "#c89080", 1.5)
    r.hide("prop_bookcase", "prop_globe", "prop_armchair")
    r.wainscot(W, D, 1.05, "wooden_panels", "#9a7450")
    r.beams(W, D, H, "x", 1.4, "dark_wood")
    # bookshelves all along the west wall, full
    for z in (1.6, 3.0, 4.3):
        r.prop("wooden_bookshelf_worn", 0.3, z, 0.0, 90, 1.0)
        for y in (0.35, 0.82, 1.3, 1.75):
            r.books(0.32, y, z, 1.15, "z")
    # the great window over the sea, behind the desk
    r.window("n", 3.2, 1.0, 1.8, 1.8, W, D, "#b8cee2", sill=True, tex="dark_wood")
    r.life("motes", 3.2, 1.9, 0.8, 1.0, 0.8, 0.5)
    # on the cluttered desk
    r.prop("oil_lamp_vintage", 2.3, 1.25, 0.8, 0, 0.6)
    r.light(2.3, 1.3, 1.25, "#ffc070", 1.0, 3.5, 0.3)
    r.prop("inkwell_quill", 3.6, 1.2, 0.8, 20)
    r.prop("letter_half_finished", 3.1, 1.6, 0.8, 8)
    r.prop("round_spectacles", 3.4, 1.75, 0.82, -30)
    r.prop("book_5_history_of_wrenhaven", 2.7, 1.8, 0.8, 70)
    r.prop("book_stack", 4.1, 1.75, 0.8, 20, 0.9)
    r.prop("seadogs_compass", 3.9, 1.3, 0.8, 50)
    r.prop("teacup_saucer", 2.7, 1.25, 0.8)
    r.life("steam", 2.7, 0.87, 1.25)
    r.candle(4.2, 0.8, 1.2, "chamberstick_brass")
    # the globe on its stand, turning very slowly
    r.cyl(5.2, 0.12, 1.0, 0.05, 0.04, 0.6, "dark_wood")
    for a in range(3):
        ang = a * 2 * math.pi / 3
        r.box(5.2 + math.cos(ang) * 0.13, 0.0, 1.0 + math.sin(ang) * 0.13, 0.26, 0.05, 0.04, "dark_wood", "", -math.degrees(ang))
    r.cyl(5.2, 0.7, 1.0, 0.04, 0.09, 0.15, "dark_wood")
    for k in range(19):                                                    # the brass meridian, a half ring round the globe
        a = math.radians(-90 + k * 10)
        r.ball(5.2 + math.cos(a) * 0.31, 1.13 + math.sin(a) * 0.31 - 0.012, 1.0, 0.012, "brass_aged", "#d8b060")
    r.ball(5.2, 0.85, 1.0, 0.28, "plain", "#4e7488", "globe")              # an old sea-green globe
    for k in range(16):                                                    # its lands, a little proud of the seas
        a, el = k * 2.4 + 0.3, math.radians([-40, -10, 15, 35, 50, 0, -25, 20][k % 8])
        rr, lr = 0.25, 0.05 + (k % 3) * 0.012                                 # (each land a low dome: proud of the sea by 2-3 cm)
        r.ball(5.2 + math.cos(a) * math.cos(el) * rr, 0.85 + 0.28 + math.sin(el) * rr - lr, 1.0 + math.sin(a) * math.cos(el) * rr,
               lr, "plain", ["#c8b078", "#a8a068", "#b89a60"][k % 3], "globe_l%d" % k)
    r.cyl(5.2, 0.52, 1.0, 0.008, 0.008, 0.66, "brass_aged", "", 23)          # the axle, leaning
    r.life("turn", 5.2, 1.13, 1.0, "globe", 0.25)
    # an armchair by the fire-less corner and its little table
    r.prop("armchair_01", 5.2, 4.2, 0.0, 200)
    r.prop("classicnightstand_01", 5.9, 3.3, 0.0, -90, 0.8, 0.3)
    r.prop("glass_vase_flowers", 5.9, 3.3, 0.56)
    r.prop("cocoa_mug", 5.8, 3.15, 0.56)
    # paintings and a mirror
    r.prop("fancy_picture_frame_01", 1.3, 0.03, 1.9, 0)
    r.prop("fancy_picture_frame_01", 5.3, 0.03, 1.9, 0)
    r.prop("ornate_mirror_01", 6.47, 2.0, 1.9, -90)
    r.prop("lion_head", 6.45, 4.8, 1.3, -90, 0.6)
    # the chandelier
    r.prop("chandelier_02", 3.2, 3.0, H - 0.95)
    r.light(3.2, H - 0.8, 3.0, "#ffc880", 1.1, 6.0, 0.25)
    r.life("moths", 2.3, 1.7, 1.25, 0.3, 2)
    return r


def bell_tower():
    r = Room("bell-tower")
    W, D, H = 4.5, 4.5, 4.5
    r.mat("n_floor", "monastery_stone_floor", "#b8b0a4", 1.2)
    r.mat("n_wall", "rustic_stone_wall", "#c0b4a0", 1.4)
    r.mat("n_ceiling", "cedar_rafter", "")
    r.mat("n_door", "rough_pine_door", "#8a6a48")
    r.hide("prop_clockwork")
    # the clockwork's iron frame: two pierced side plates, rails, a back plate, set on an oak plinth
    r.box(2.25, 0.0, 0.5, 1.7, 0.2, 0.7, "oak", "#6a4a30")
    for xx in (1.45, 3.05):
        r.box(xx, 0.2, 0.5, 0.06, 1.45, 0.55, "cast_iron", "#3a3632")
        r.cyl(xx, 0.9, 0.5, 0.12, 0.12, 0.07, "plain", "#1c1a18", 90, yaw=90)
    for yy in (0.2, 1.62):
        r.box(2.25, yy, 0.5, 1.66, 0.05, 0.05, "cast_iron", "#3a3632")
        r.box(2.25, yy, 0.76, 1.66, 0.05, 0.05, "cast_iron", "#3a3632")
    r.box(2.25, 0.25, 0.25, 1.6, 1.37, 0.03, "oak", "#7a5a3a")          # (a boarded back, not a black slab)
    for i, xx in enumerate((1.7, 2.25, 2.8)):                                  # the arbors, brass
        r.cyl(xx, 0.6 + i * 0.22, 0.5, 0.02, 0.02, 0.55, "brass_aged", "#d0a858", 90)
    r.hide("prop_rope")
    r.cyl(W / 2 + 0.3, 0.6, W / 2, 0.012, 0.012, 2.2, "linen", "#b8a47a", 0, "bell_rope")      # the rope from the wheel, and its woollen sally
    r.cyl(W / 2 + 0.3, 1.05, W / 2, 0.035, 0.035, 0.45, "wool_rug", "#a83a2a", 0, "bell_rope_s")
    r.cyl(W / 2 + 0.3, 0.45, W / 2, 0.01, 0.01, 0.15, "linen", "#b8a47a", 0, "bell_rope_t")
    r.mat("prop_winding", "oak", "")
    r.hide("prop_bell")
    # the bell frame and the bell on its yoke
    r.box(W / 2, 3.75, W / 2, W, 0.26, 0.32, "dark_wood")
    r.box(0.25, 0, W / 2, 0.24, 3.75, 0.24, "oak", "#7a5a40")
    r.box(W - 0.25, 0, W / 2, 0.24, 3.75, 0.24, "oak", "#7a5a40")
    r.cyl(W / 2, 2.85, W / 2, 0.66, 0.36, 0.8, "brass_aged", "#c8a050", 0, "bell")
    r.ball(W / 2, 3.4, W / 2, 0.36, "brass_aged", "#c8a050", "bellcrown")
    r.cyl(W / 2, 2.7, W / 2, 0.68, 0.68, 0.12, "brass_aged", "#b89040", 0, "bellrim")
    r.pendulum(W / 2, 3.75, W / 2, "bell", 0.05, 0.7, "x")
    # the clockwork's wheels, turning
    for i, (x, y, rr, sp) in enumerate([(1.8, 1.0, 0.32, 0.4), (2.5, 1.15, 0.22, -0.6), (2.95, 0.8, 0.16, 0.9), (1.4, 1.35, 0.12, -1.2)]):
        r.cyl(x, y - 0.02, 0.83, rr, rr, 0.04, "brass_aged", "#d0a858", 90, "wheel%d" % i)
    r.life("spin", 0, 0, 0, "wheel0", 0, 0.4)
    r.life("spin", 0, 0, 0, "wheel1", 0, -0.6)
    r.life("spin", 0, 0, 0, "wheel2", 0, 0.9)
    r.life("spin", 0, 0, 0, "wheel3", 0, -1.2)
    r.box(2.6, 0.2, 0.84, 0.06, 1.1, 0.04, "brass_aged", "#d0a858", 0, False, "pendulum")
    r.pendulum(2.6, 1.3, 0.84, "pendulum", 0.25, 2.2, "z")
    # louvred openings: daylight slits on three walls
    for wall in "new":
        for k in (-0.35, 0, 0.35):
            for j in range(6):                             # the louvre boards, sloping down and out, daylight between them
                yy = 2.45 + j * 0.19
                if wall == "n":
                    r.box(W / 2 + k, yy, 0.05, 0.22, 0.02, 0.09, "dark_wood", "#5a4a3a", 0, False, "", -35)
                elif wall == "e":
                    r.box(W - 0.05, yy, W / 2 + k, 0.09, 0.02, 0.22, "dark_wood", "#5a4a3a", 90, False, "", -35)
                else:
                    r.box(0.05, yy, W / 2 + k, 0.09, 0.02, 0.22, "dark_wood", "#5a4a3a", 90, False, "", 35)
            if wall == "n":
                r.box(W / 2 + k, 2.4, 0.015, 0.2, 1.2, 0.02, "glow", "#9aa8b4")
            elif wall == "e":
                r.box(W - 0.015, 2.4, W / 2 + k, 0.02, 1.2, 0.2, "glow", "#9aa8b4")
            else:
                r.box(0.015, 2.4, W / 2 + k, 0.02, 1.2, 0.2, "glow", "#9aa8b4")
    r.life("motes", W / 2, 2.2, W / 2, 1.6, 1.2, 1.6)
    # the bell-ringer's bench: lantern, oil can, log book; pigeons that live up here
    r.prop("wooden_lantern", 3.65, 3.7, 0.5)
    r.light(3.65, 0.9, 3.7, "#ffc070", 0.9, 3.5, 0.4)
    r.life("flame", 3.65, 0.72, 3.7, 0.0)
    r.prop("journal_ink_stained", 4.1, 3.75, 0.5, 80)
    r.prop("jug_01", 3.4, 4.2, 0.0, 30, 0.8)
    r.life("birds", 1.2, 0.0, 3.6, 0.6, 0.4, 3)
    r.life("moths", 2.25, 2.4, 2.25, 0.8, 2)
    for i, (x, z) in enumerate([(0.5, 0.5), (4.0, 0.5), (0.5, 4.0)]):
        r.box(x, 0.0, z, 0.14, 0.02, 0.1, "plain", "#e8e4dc")      # feathers and droppings, a little
    return r


def boathouse():
    r = Room("boathouse")
    W, D, H = 7.0, 5.5, 3.0
    r.mat("n_floor", "old_wood_floor", "#a08a70", 0.9)
    r.mat("n_wall", "wooden_panels", "#9a8466", 1.2)
    r.mat("n_ceiling", "cedar_rafter", "")
    r.mat("n_door", "rough_pine_door", "#7a6048")
    r.hide("prop_boat")
    r.hide("prop_workbench")
    r.mat("prop_oars", "oak", "")
    r.mat("prop_rope", "linen", "#b09868")
    r.mat("prop_lockers", "rough_pine_door", "#8a7a68")
    r.beams(W, D, H, "z", 1.75, "dark_wood")
    # the slip of sea water the boat sits in, with the light on it
    r.box(3.5, 0.0, 1.6, 4.8, 0.02, 1.9, "water", "#22404c")
    # the supply boat, clinker-built: a keel, leaning sides, a pointed bow, a transom, thwarts (all "hull", so it bobs as one)
    z0 = 1.6
    r.box(3.4, 0.08, z0, 3.4, 0.06, 0.55, "oak", "#6a5038", 0, False, "hull_floor")
    for side in (-1, 1):
        for k, (y, c) in enumerate([(0.12, "#3e5e78"), (0.32, "#4a6a82"), (0.52, "#e8e0d0")]):      # painted strakes, a white top
            r.box(3.2, y, z0 + side * (0.34 + k * 0.08), 3.0, 0.2, 0.04, "oak", c, 0, False, "hull_s%d%d" % (side + 1, k), side * 22)
            r.box(5.15, y, z0 + side * (0.17 + k * 0.04), 0.95, 0.2, 0.04, "oak", c, side * 20, False, "hull_b%d%d" % (side + 1, k), side * 22)
        r.box(3.2, 0.72, z0 + side * 0.6, 3.0, 0.04, 0.08, "dark_wood", "", 0, False, "hull_gun%d" % (side + 1))
    r.box(1.72, 0.1, z0, 0.05, 0.66, 1.1, "oak", "#3e5e78", 0, False, "hull_transom")
    r.box(5.65, 0.06, z0, 0.12, 0.72, 0.08, "dark_wood", "", 0, False, "hull_stem")
    for x in (2.5, 3.4, 4.3):
        r.box(x, 0.5, z0, 0.18, 0.04, 1.05, "oak", "#a08060", 0, False, "hull_thwart%d" % int(x * 10))
    r.box(4.5, 0.12, z0 + 0.1, 0.4, 0.15, 0.3, "wooden_panels", "#9a7a50", 10, False, "hull_crate")
    r.life("bob", 0, 0, 0, "hull", 0.02, 1.0)
    # the workbench: a real bench with a shelf under it, a vice and the tools on a rack over it
    r.table(5.4, 4.8, 2.0, 0.7, 0.9, "oak", "#b89870", 0.07, 0.09)
    r.box(5.4, 0.18, 4.8, 1.85, 0.04, 0.55, "oak", "#a08060")
    r.box(4.55, 0.86, 4.45, 0.18, 0.12, 0.12, "cast_iron", "#5a5a58")
    r.box(5.4, 1.3, D - 0.04, 1.6, 0.6, 0.03, "wooden_panels", "#8a7050")
    for i in range(5):
        r.box(4.8 + i * 0.3, 1.32, D - 0.08, 0.04, 0.42, 0.03, ["dark_wood", "cast_iron"][i % 2], "#6a6a68" if i % 2 else "")
    for i in range(3):
        r.cyl(5.9 + i * 0.25, 0.22, 4.8, 0.09, 0.09, 0.18, "oak", "#8a6a48")                   # tins of pitch and paint under it
    r.life("fish", 1.0, 0.03, 1.6, 0.35, 2)
    # nets and floats on the north wall, a life ring, lobster pots
    net(r, "n", 1.5, 0.8, 2.0, 1.35, W, D, "net_", "#7a7a58")
    r.pendulum(1.5, 2.15, 0.06, "net_", 0.015, 0.6, "x")
    for i in range(5):
        r.ball(0.7 + i * 0.4, 2.15, 0.08, 0.06, "plain", ["#c84a30", "#e8d8b0"][i % 2])
    for k in range(16):                                    # the life ring, hung on a peg: a ring of beads, red and white quarters
        a = k * math.pi / 8
        r.ball(5.4 + math.cos(a) * 0.24, 1.6 + math.sin(a) * 0.24 - 0.07, 0.12, 0.07, "plain", "#c84a30" if (k // 2) % 2 else "#ece6da")
    r.box(5.4, 1.82, 0.06, 0.04, 0.04, 0.12, "dark_wood")
    for i in range(3):
        r.box(0.95, i * 0.42, 3.2, 0.55, 0.4, 0.5, "wooden_panels", "#9a7a50", 8 * i, i == 0)
    # the workbench: a lantern, tide tables, the compass, a mug
    r.prop("wooden_lantern", 4.7, 4.85, 0.9)
    r.light(4.7, 1.3, 4.85, "#ffc070", 1.0, 4.0, 0.4)
    r.life("flame", 4.7, 1.12, 4.85, 0.0)
    r.prop("letter_half_finished", 5.3, 4.8, 0.9, 80)
    r.prop("seadogs_compass", 5.8, 4.7, 0.9, 40)
    r.prop("cocoa_mug", 6.1, 4.9, 0.9)
    r.prop("lantern_hanging", 3.5, 3.6, H - 0.75)
    r.light(3.5, H - 0.55, 3.6, "#ffb860", 0.8, 4.0, 0.3)
    r.window("w", 1.6, 1.3, 0.8, 0.9, W, D, "#b8ccd8", sill=False)
    r.life("motes", 1.0, 1.7, 1.6, 0.6, 0.5, 0.5)
    r.life("birds", 5.6, 0.0, 3.2, 0.4, 0.3, 1)                      # a gull who has walked in
    r.life("drips", 3.3, 1.2, 1.0)
    return r


def post_room():
    r = Room("post-room")
    W, D, H = 4.5, 4.0, 3.0
    r.mat("n_floor", "old_wood_floor", "#a07a58", 0.9)
    r.mat("n_wall", "plaster_limewash", "#dcc8a4")
    r.mat("n_ceiling", "plaster_limewash", "#c8b894")
    r.mat("n_door", "rough_pine_door", "#8a6a48")
    r.mat("prop_pigeonholes", "dark_wood", "")
    r.hide("prop_counter")
    r.box(2.25, 0.08, 2.0, 2.5, 0.88, 0.62, "oak", "#a88058")
    r.box(2.25, 0.0, 2.0, 2.44, 0.08, 0.56, "dark_wood", "#3a2818")
    r.box(2.25, 0.96, 2.0, 2.7, 0.04, 0.78, "dark_wood", "#5a3e28")
    for k in range(4):                                                         # the front's raised panels, facing the hall
        r.box(1.2 + k * 0.7, 0.2, 2.315, 0.56, 0.62, 0.02, "oak", "#b89068")
    r.box(2.25, 0.85, 2.4, 2.5, 0.025, 0.025, "brass_aged", "#d8b060")      # the brass rail to lean on
    for x in (1.1, 2.25, 3.4):
        r.box(x, 0.8, 2.37, 0.025, 0.06, 0.05, "brass_aged", "#d8b060")
    r.hide("prop_scale")
    # the letter scale on the counter's end: a brass beam on a post, two pans, a brass weight
    r.cyl(3.0, 1.0, 2.0, 0.12, 0.1, 0.03, "dark_wood", "")
    r.cyl(3.0, 1.03, 2.0, 0.02, 0.02, 0.32, "brass_aged", "#d8b060")
    r.box(3.0, 1.34, 2.0, 0.44, 0.02, 0.03, "brass_aged", "#d8b060", 0, False, "scalebeam")
    for dx in (-0.2, 0.2):
        r.cyl(3.0 + dx, 1.12, 2.0, 0.08, 0.1, 0.02, "brass_aged", "#d8b060")
    r.cyl(2.8, 1.14, 2.0, 0.025, 0.03, 0.05, "brass_aged", "#c09040")
    r.box(3.2, 1.14, 2.0, 0.12, 0.03, 0.09, "linen", "#efe6d2", 8)
    r.life("swing", 0, 0, 0, "scalebeam", 0.02, 0.8)
    r.hide("prop_parcels")
    r.skirting(W, D)
    # the pigeonholes: their dividers and the letters waiting in them
    x0, x1, y0, y1, zf = 0.45, 4.05, 0.0, 2.4, 0.51
    for i in range(13):
        r.box(x0 + i * (x1 - x0) / 12, y0, zf, 0.02, y1 - y0, 0.03, "oak", "#8a6a48")
    for j in range(9):
        r.box((x0 + x1) / 2, y0 + j * 0.3, zf, x1 - x0, 0.02, 0.03, "oak", "#8a6a48")
    rng = random.Random(7)
    for i in range(12):
        for j in range(8):
            if rng.random() < 0.45:
                cx = x0 + (i + 0.5) * (x1 - x0) / 12
                r.box(cx + rng.uniform(-0.04, 0.04), j * 0.3 + 0.03, zf - 0.03, 0.2, rng.uniform(0.05, 0.14), 0.02, "plain",
                      rng.choice(["#f2ead6", "#e8dcc0", "#dce4ec", "#f0e0d0"]))
    # parcels tied with string, in a stack
    for i, (x, z, y, w, h, d, yaw) in enumerate([(0.8, 3.3, 0, 0.7, 0.35, 0.5, 5), (0.85, 3.3, 0.35, 0.5, 0.25, 0.4, -10),
                                                  (0.75, 3.3, 0.6, 0.35, 0.18, 0.3, 20), (1.4, 3.5, 0, 0.4, 0.3, 0.35, 30)]):
        r.box(x, y, z, w, h, d, "plain", "#b89870", yaw, i == 0)
        r.box(x, y, z, w + 0.005, h + 0.005, 0.012, "plain", "#e8dcc0", yaw)
    # the counter: the day's letters, a candle, the ledger, spectacles
    r.prop("letter_half_finished", 1.6, 2.0, 1.0, 20)
    r.prop("journal_ink_stained", 2.3, 2.1, 1.0, 85)
    r.prop("inkwell_quill", 2.75, 1.85, 1.0)
    r.prop("round_spectacles", 1.95, 2.2, 1.02, 60)
    r.candle(1.2, 1.0, 1.85, "chamberstick_brass")
    r.prop("matchbox", 1.35, 1.95, 1.0, 30)
    r.prop("postcard_set_01", 4.47, 2.0, 1.3, -90, 0.8)
    r.window("w", 1.6, 1.2, 0.8, 1.0, W, D, "#d6e0ea")
    r.prop("jar_of_violets", 0.12, 1.4, 1.14)
    r.life("motes", 0.8, 1.7, 1.6, 0.5, 0.5, 0.5)
    # the post pigeons on top of the pigeonholes, and the mouse that lives in the parcels
    r.life("birds", 2.25, 2.42, 0.3, 1.2, 0.05, 2)
    r.life("mouse", 0.2, 0.0, 3.85, 2.6, 0.0, 3.85)
    r.light(2.25, 2.6, 2.0, "#ffc878", 0.7, 5.0)
    return r


def cove_hut():
    r = Room("cove-hut")
    W, D, H = 4.5, 4.0, 2.8
    r.mat("n_floor", "wooden_panels", "#9a8466", 0.8)
    r.mat("n_wall", "wooden_panels", "#c4ae8c", 1.0)
    r.mat("n_ceiling", "cedar_rafter", "")
    r.mat("n_door", "rough_pine_door", "#6a5038")
    r.hide("prop_stove")
    for (lx, lz) in [(3.58, 0.5), (4.02, 0.5), (3.58, 0.9), (4.02, 0.9)]:
        r.cyl(lx, 0.0, lz, 0.03, 0.04, 0.12, "cast_iron", "#2a2826")
    r.cyl(3.8, 0.12, 0.7, 0.3, 0.3, 0.06, "cast_iron", "#2e2c2a")
    r.cyl(3.8, 0.18, 0.7, 0.26, 0.34, 0.34, "cast_iron", "#2e2c2a")
    r.cyl(3.8, 0.52, 0.7, 0.34, 0.24, 0.34, "cast_iron", "#2e2c2a")
    r.cyl(3.8, 0.86, 0.7, 0.3, 0.3, 0.05, "cast_iron", "#3a3836")
    r.cyl(3.8, 0.52, 0.7, 0.355, 0.355, 0.04, "brass_aged", "#a08048")
    r.hide("prop_table")
    r.hide("prop_bunk")
    r.table(2.2, 2.8, 1.4, 0.8, 0.8, "oak", "#c8a880")
    r.hide("prop_net")
    net(r, "w", 2.8, 0.75, 2.0, 1.7, W, D, "net_", "#8a8460")
    # the bunk: a plank frame, a straw mattress, the quilt
    r.box(3.9, 0.0, 3.2, 1.2, 0.4, 1.4, "dark_wood", "", 0, False, "bunkframe")
    r.box(3.9, 0.4, 3.2, 1.1, 0.16, 1.3, "linen", "#d8ccb0")
    r.box(3.9, 0.0, 3.92, 1.2, 0.95, 0.06, "dark_wood", "")
    r.light(2.0, 2.2, 2.0, "#ffd090", 0.5, 5.0)
    r.hide("prop_pots")
    r.beams(W, D, H, "z", 1.5)
    # crab pots, stacked
    for i, (x, z, y, yaw) in enumerate([(0.6, 0.6, 0, 5), (1.2, 0.65, 0, -8), (0.65, 1.3, 0, 12), (0.9, 0.9, 0.45, 30)]):
        r.box(x, y, z, 0.55, 0.45, 0.55, "wooden_panels", "#a08048", yaw, y == 0)
        r.box(x, y + 0.2, z, 0.57, 0.04, 0.57, "linen", "#8a8a5a", yaw)
    # the stove, its pipe, the kettle that is always on
    r.cyl(3.8, 0.91, 0.55, 0.07, 0.07, H - 0.91, "cast_iron", "#2a2826")
    r.box(3.8, 0.3, 1.03, 0.22, 0.18, 0.02, "glow", "#ff8a40")
    r.box(3.8, 0.28, 1.045, 0.28, 0.02, 0.02, "cast_iron", "#1a1816")
    r.light(3.8, 0.4, 1.3, "#ff7a30", 1.2, 3.0, 0.9)
    r.prop("kettle_copper", 3.75, 0.75, 0.91, 20)
    r.life("steam", 3.8, 1.18, 0.6)
    # the table: teapot, mugs, a lamp, the bowl of bait-free lemons, two stools
    r.prop("teapot", 2.0, 2.7, 0.8, 30)
    r.prop("cocoa_mug", 2.5, 2.95, 0.8)
    r.prop("oil_lamp_vintage", 2.75, 2.65, 0.8, 0, 0.45)
    r.light(2.75, 1.15, 2.65, "#ffc070", 0.9, 3.5, 0.35)
    r.prop("wooden_bowl_02", 1.75, 2.95, 0.8)
    r.prop("book_1_rain_poems", 2.25, 2.55, 0.8, 70)
    for x in (1.4, 3.0):
        r.box(x, 0, 2.85, 0.32, 0.45, 0.32, "oak", "#8a6a48")
    # the bunk: a pillow, a quilt, a cat
    r.box(3.9, 0.56, 3.1, 1.12, 0.06, 1.0, "wool_rug", "#b0604c")
    r.prop("pillow", 3.95, 3.7, 0.62, 0, 0.8)
    r.life("cat", 3.8, 0.66, 3.1, 120, "#3a3634")
    # nets and floats, the window on the sea
    r.pendulum(0.06, 2.45, 2.8, "net_", 0.012, 0.5, "z")
    for i in range(4):
        r.ball(0.12, 2.0, 2.2 + i * 0.4, 0.06, "plain", ["#c84a30", "#e8d8b0"][i % 2])
    r.window("n", 2.3, 1.1, 0.8, 0.8, W, D, "#b8ccd8")
    r.prop("candle_stub_melted_2", 2.15, 0.13, 1.04)
    r.life("flame", 2.15, 1.11, 0.13, 0.4)
    r.prop("glass_vase_flowers", 2.5, 0.13, 1.04, 0, 0.7)
    r.life("motes", 2.3, 1.5, 0.6, 0.5, 0.4, 0.4)
    return r


ROOMS = [laundry,   # (kitchen: no longer a box room since #212, the web kitchen is exported whole; its function stays for reference)
         infirmary, headmaster, bell_tower, boathouse, post_room, cove_hut]


# ======================================================================== the labyrinth (13 courts and halls)
import make_maze_rooms as MAZE      # noqa: E402  (the rooms' own sizes, doors, windows and furniture)

GREENS = ["#4f6e3a", "#5d7f43", "#6b8a48", "#46653a", "#7a9650"]


def _gaps(r, m):
    """[(wall, along)] of the doors and windows: nothing is hung there"""
    out = [(d[1], d[2], 1.3) for d in m["doors"]]
    out += [(w[0], w[1], w[2] / 2 + 0.3) for w in m.get("windows", [])]
    return out


def _free(gaps, wall, along, half):
    return all(not (g[0] == wall and abs(g[1] - along) < g[2] + half) for g in gaps)


def ivy(r, m, n=10, top=3.2, open_=""):
    """climbing ivy in patches on the court walls (leafy clusters, never over a door)"""
    W, D = m["W"], m["D"]
    gaps = [(d[1], d[2], 1.4) for d in m["doors"]]
    rng = r.rng
    tries = 0
    while n > 0 and tries < 200:
        tries += 1
        wall = rng.choice("nsew")
        span = W if wall in "ns" else D
        along = rng.uniform(0.8, span - 0.8)
        if wall in open_ or not _free(gaps, wall, along, 0.9):      # (no ivy on a wall that sea_view takes away)
            continue
        n -= 1
        h = rng.uniform(1.4, top)
        for k in range(int(h * 22)):
            y = rng.uniform(0.05, h) ** 1.0
            spread = 0.75 * (1.0 - 0.6 * y / h)                    # wide at the foot, a few runners up top
            a = along + rng.gauss(0, spread / 2)
            sz = rng.uniform(0.09, 0.17)
            c = rng.choice(GREENS)
            off = rng.uniform(0.02, 0.07)                          # leaves stand off the wall at different depths
            spin = rng.uniform(-40, 40)
            if wall in "ns":
                r.box(a, y, off if wall == "n" else D - off, sz, sz * 0.85, 0.012, "plain", c, spin * 0.3, tilt=spin)
            else:
                r.box(off if wall == "w" else W - off, y, a, 0.012, sz * 0.85, sz, "plain", c, spin * 0.3, tilt=spin)


def moss_edges(r, m, n=10):
    W, D = m["W"], m["D"]
    for _ in range(n):
        wall = r.rng.choice("nsew")
        if wall in "ns":
            x, z = r.rng.uniform(0.5, W - 0.5), (0.12 if wall == "n" else D - 0.12)
        else:
            x, z = (0.12 if wall == "w" else W - 0.12), r.rng.uniform(0.5, D - 0.5)
        r.prop("moss_01", x, z, 0.0, r.rng.uniform(0, 360), r.rng.uniform(1.5, 2.6))


def pots(r, x, z, kind="fern_02", n=3, solid=True):
    """a cluster of clay pots with something growing in them"""
    flowers = ["flower_gazania", "flower_ursinia", "periwinkle_plant", "flower_empodium"]
    for k in range(n):
        a = k * 2.4
        px, pz = x + math.cos(a) * 0.22 * (k > 0), z + math.sin(a) * 0.22 * (k > 0)
        s = [1.4, 1.0, 0.8][k % 3]
        r.prop("planter_pot_clay", px, pz, 0.0, r.rng.uniform(0, 360), s, 0.32 if (solid and k == 0) else 0)
        what = kind if k == 0 else flowers[(k + int(x * 3)) % len(flowers)]
        r.prop(what, px, pz, 0.2 * s, r.rng.uniform(0, 360), 0.18 * s if what == "fern_02" else 0.16 * s)


def tuft(r, x, z, n=14, spread=0.28, stem="#6a7f52", tip="#8a6cb8", h=0.42, tip_h=0.16, mound="#56704a", y=0.0):
    """a clump of stems with coloured heads (lavender, by default) rising out of a low bush of leaves (in the room's one
    leaf mesh: a ball here read as a green sweet with matchsticks in it)"""
    for _ in range(int(55 * spread / 0.28) + 10):
        a, d = r.rng.uniform(0, 2 * math.pi), spread * math.sqrt(r.rng.random())
        sz = r.rng.uniform(0.05, 0.1)
        hy = y + r.rng.uniform(0.0, h * 0.45) * (1 - d / spread * 0.6)
        r.d["leaves"].append([r2(x + math.cos(a) * d), r2(hy), r2(z + math.sin(a) * d), r2(sz), r.rng.randrange(360), r.rng.randrange(-40, 40),
                              r.rng.choice([mound, stem, mound]), round(math.cos(a), 2), 0.6, round(math.sin(a), 2)])
    for _ in range(n):
        bx, bz = x + r.rng.uniform(-spread, spread) * 0.8, z + r.rng.uniform(-spread, spread) * 0.8
        t, yaw = math.radians(r.rng.uniform(4, 22)), r.rng.uniform(0, 360)
        dx, dy, dz = math.sin(t) * math.sin(math.radians(yaw)), math.cos(t), math.sin(t) * math.cos(math.radians(yaw))
        hh = h * r.rng.uniform(0.8, 1.15)
        for (cen, ln, rad, col) in [(hh / 2, hh, 0.005, stem), (hh + tip_h / 2, tip_h, 0.012, tip)]:
            cx, cy, cz = bx + dx * cen, y + 0.08 + dy * cen, bz + dz * cen
            r.cyl(cx, cy - ln / 2, cz, rad, rad * 0.7, ln, "plain", col, math.degrees(t), yaw=yaw)


HERBS = [  # stem, head, height, head length, mound: rosemary, chives, sage, thyme, mint, fennel
    ("#5a6e48", "#7a9070", 0.38, 0.12, "#4e6440"), ("#6a8a48", "#b07ab8", 0.3, 0.04, "#5a7a40"), ("#8a9a7a", "#9aaa8a", 0.22, 0.08, "#7a8c6a"),
    ("#6a7a50", "#d0a0c0", 0.12, 0.03, "#5e7048"), ("#5a8a4a", "#6aa058", 0.25, 0.1, "#4e7a3e"), ("#7a9a50", "#e0c850", 0.55, 0.05, "#6a8a48")]


def herb_bed(r, x, z, w=3.0, d=1.6, palette=HERBS, y=0.36):
    """a raised bed planted in rows of herbs (the generated balls it replaces are hidden)"""
    k = 0
    for i in range(5):
        for j in range(2):
            st, hd, h, th, md = palette[(i * 2 + j + int(x)) % len(palette)]
            tuft(r, x - w / 2 + 0.3 + i * (w - 0.6) / 4, z + (-0.35 if j == 0 else 0.35), 6, 0.2, st, hd, h, th, md, y)
            k += 1


def court_base(r, m, floor="flagstone_floor", floor_tint="#f2ece2", wall="stone_wall", wall_tint="#e8dccb", fl_scale=1.4):
    r.mat("n_floor", floor, floor_tint, fl_scale)
    r.mat("n_wall", wall, wall_tint, 1.6)
    r.mat("skirt", "rustic_stone_wall", "#d8ccb8", 0.8)
    r.mat("cornice", "rustic_stone_wall", "#e0d4c0", 0.8)
    r.mat("pil", "plaster_limewash", "#f0e8d8")
    r.mat("winfr", "rustic_stone_wall", "#d8ccb8", 0.6)
    r.mat("winsl", "rustic_stone_wall", "#d8ccb8", 0.6)
    r.mat("win", "water", "#2e3a44")                   # glass: dark, with the sky in it (a flat warm glow read as cardboard)
    W, D = m["W"], m["D"]
    for (wall, along, wide) in m.get("windows", []):      # leaded lights: a mullion, a transom and the lead cames
        for k in range(1, 4):
            a = along - wide / 2 + wide * k / 4
            r._pane_bar(wall, a, 3.0, 0.04, 1.6, W, D, 0.03 if k != 2 else 0.07)
        for y in (3.55, 4.1):
            r._pane_bar(wall, along, y, wide, 0.03 if y != 3.55 else 0.06, W, D, 0.03)
    r.mat("benchleg", "rustic_stone_wall", "#c8bcaa", 0.6)
    r.mat("bench", "oak", "#d0b088")
    r.mat("planter", "rustic_stone_wall", "#d0c4b0", 0.6)
    r.mat("lamppost", "cast_iron", "#3a3836")
    r.mat("trunk", "dark_wood", "#a08870", 0.5)
    r.mat("wellpost", "dark_wood", "")
    r.mat("wellbeam", "dark_wood", "")
    r.mat("well", "rustic_stone_wall", "#d0c4b0", 0.6)
    r.mat("ringin", "oak", "#c8a880")
    r.mat("ring", "oak", "#b09070")
    r.mat("tleg", "dark_wood", "")
    r.mat("table", "oak", "#c8a880")
    r.mat("linepost", "dark_wood", "")
    r.mat("tub", "oak", "#a88a68")
    r.mat("rail", "rustic_stone_wall", "#e0d6c4", 0.6)
    r.mat("baluster", "rustic_stone_wall", "#e0d6c4", 0.6)
    r.mat("bed", "dark_wood", "#8a6a4a")
    r.mat("dialfoot", "rustic_stone_wall", "#d8ccb8", 0.5)
    r.mat("dialtop", "brass_aged", "")
    r.mat("hivebase", "plaster_limewash", "#f2ecdc")
    r.mat("hivetop", "rough_pine_door", "#c8b088")
    r.mat("lawn", "plain", "#5e8044")
    # the lamp posts: a foot, a collar, and a glazed lantern round the light
    for p in m["props"]:
        if p[0] == "lamp":
            x, z = p[1], p[2]
            r.cyl(x, 0.0, z, 0.17, 0.11, 0.32, "cast_iron", "#3a3836")
            r.cyl(x, 2.18, z, 0.05, 0.1, 0.1, "cast_iron", "#3a3836")
            r.prop("lantern_01", x, z, 2.27, 45, 1.6)
    # flowers in every planter instead of a green ball
    r.hide("shrub")
    for p in m["props"]:
        if p[0] == "planter":
            x, z = p[1], p[2]
            r.prop("flower_gazania" if (x + z) % 2 < 1 else "periwinkle_plant", x, z, 0.6, r.rng.uniform(0, 360), 0.45)
            r.prop("fern_02", x, z, 0.6, r.rng.uniform(0, 360), 0.32)


LEAVES = ["#3f6230", "#4a6e36", "#56783c", "#5f8442", "#46682f", "#6a8e48", "#355428", "#7a9a50", "#86a85a", "#5a7a3a"]


def leafy(r, x, y, z, rad, ry=None, cols=LEAVES, dense=600):
    """a crown of single leaves over a ball, so a tree reads as leaves and not as a green sweet: room_polish.gd lays the
    leaves on the ball's skin at every angle (x, y, z: the ball's middle; ry: its half height; dense: leaves per square metre-ish)"""
    r.d.setdefault("crowns", []).append([r2(x), r2(y), r2(z), r2(rad), r2(ry or rad), int(dense * rad * rad) + 12, r.rng.randrange(1 << 30), cols])


GRASS = ["#4e7234", "#5a7e3a", "#668a42", "#4a6a30", "#72944a"]


def grass(r, x0, z0, x1, z1, n, y=0.0, skip=None, cols=GRASS):
    """blades of grass standing on a lawn or round a tree's foot (in the room's one leaf mesh)"""
    rng = r.rng
    k = 0
    while k < n:
        x, z = rng.uniform(x0, x1), rng.uniform(z0, z1)
        if skip and skip(x, z):
            n -= 1
            continue
        k += 1
        sz = rng.uniform(0.05, 0.11)
        r.d["leaves"].append([r2(x), r2(y + sz * 0.2), r2(z), r2(sz), rng.randrange(0, 360), rng.randrange(-25, 25), rng.choice(cols), 0, 1, 0])


def tree_crowns(r, m, core="#4a6c36"):
    """leaves over the generated trees' canopy balls (the same balls make_maze_rooms.py builds for kind "tree")"""
    r.mat("canopy", "plain", core)
    for p in m["props"]:
        if p[0] == "tree":
            _, x, z, tr = p
            big = tr > 0.5
            h = 4.8 if big else 2.6
            for (dx, dz, dy, rr) in [(0, 0, h + 0.4, 2.1 if big else 1.4), (0.9, 0.4, h - 0.3, 1.4 if big else 0.9),
                                     (-0.8, -0.5, h - 0.2, 1.5 if big else 1.0), (0.2, -0.9, h + 0.9, 1.2 if big else 0.8)]:
                leafy(r, x + dx, dy, z + dz, rr, rr * 0.8)


def net(r, wall, along, y0, w, h, W, D, name, col="#8a8060", mesh=0.12):
    """a fishing net hung on a wall: rows of strings crossing on the diagonal and a float line along the top, all named
    name (so they sway as one). Not a flat board"""
    off = 0.06
    rows = max(1, round(h / 0.45))
    hr = h / rows
    ln = hr * math.sqrt(2)
    for row in range(rows):
        cy = y0 + hr * (row + 0.5)
        c = along - w / 2 + hr / 2
        while c <= along + w / 2 - hr / 2 + 1e-6:
            for sgn in (1, -1):
                if wall in "ns":
                    r.box(c, cy - ln / 2, off if wall == "n" else D - off, 0.007, ln, 0.007, "linen", col, 90, False, name, 45 * sgn)
                else:
                    r.box(off if wall == "w" else W - off, cy - ln / 2, c, 0.007, ln, 0.007, "linen", col, 0, False, name, 45 * sgn)
            c += mesh
    if wall in "ns":
        r.box(along, y0 + h, off if wall == "n" else D - off, w, 0.02, 0.02, "linen", "#a89068", 0, False, name)
    else:
        r.box(off if wall == "w" else W - off, y0 + h, along, 0.02, 0.02, w, "linen", "#a89068", 0, False, name)


def sea_view(r, m, below=40.0, gate=None, cove=False):
    """open the court's south wall on the sea: the wall, its cornice and pilasters go, the rail stays (you still cannot
    walk off: the floor ends there), and far below, the sea to the horizon, a headland with its lighthouse, boats.
    gate: where a door stands in that wall, a stone gate pier is kept round it"""
    W, D = m["W"], m["D"]
    r.hide("n_wall_s$", "cornice_s$")
    k = 0
    for x in range(1, int(W // 3)):
        r.hide("pil%d$" % (k + 1))            # (the generator's pilasters go north, south, north, south ...)
        k += 2
    stone, rock = "#e0d6c4", "#b4a892"
    # the cliff face under the terrace's edge, and the sea
    r.box(W / 2, -below, D + 0.6, W + 60, below, 1.2, "rustic_stone_wall", rock)
    r.box(W / 2, -below - 0.1, D + 1000, 4000, 0.1, 2000, "water", "#24505e")
    # a headland to the west with a lighthouse, and a far one to the east, blue with distance
    r.ball(-170, -below - 70, D + 420, 110, "plain", "#6a7a66")
    r.cyl(-120, -below + 30, D + 400, 3.2, 2.4, 22, "plain", "#ece8e0", 0, "lighthouse")
    r.cyl(-120, -below + 52, D + 400, 2.6, 2.6, 3.0, "glow", "#ffe0a0")
    r.ball(W + 420, -below - 150, D + 900, 170, "plain", "#8a9aa8")
    # the ferry, small as a toy, with its lights on; two sailing boats nearer in
    fx, fz, fy = W * 0.7 + 60, D + 420, -below
    r.box(fx, fy, fz, 22, 2.4, 5, "plain", "#2a3038", 0, False, "ferry_h")
    r.box(fx + 2, fy + 2.4, fz, 12, 2.6, 4, "plain", "#ece8e0", 0, False, "ferry_c")
    r.box(fx + 2, fy + 3.2, fz - 2.02, 11, 0.6, 0.05, "glow", "#ffd890", 0, False, "ferry_w")
    r.cyl(fx - 1, fy + 5.0, fz, 0.9, 0.9, 3.2, "plain", "#b83a2a", 0, "ferry_f")
    r.life("bob", 0, 0, 0, "ferry", 0.15, 0.4)
    for i, (bx, bz) in enumerate([(W * 0.25, D + 140), (W * 0.9, D + 230)]):
        r.box(bx, -below, bz, 4.5, 0.8, 1.6, "plain", ["#3e5e78", "#7a3a2a"][i], 15, False, "sailb%d_h" % i)
        r.box(bx, -below + 0.8, bz, 0.08, 4.8, 3.0, "linen", "#f2ece0", 15, False, "sailb%d_s" % i)
        r.life("bob", 0, 0, 0, "sailb%d" % i, 0.12, 0.6 + i * 0.2)
    if cove:      # the little cove under the garden: shingle, the boathouse and the hut, a boat pulled up, the hut's smoke
        cy, cz = -below + 0.2, D + 18
        r.box(W / 2 - 4, cy - 0.3, cz, 40, 0.3, 12, "plain", "#a89c88")
        r.box(W / 2 - 14, cy, cz - 2, 6, 3.2, 5, "wooden_panels", "#8a7458")
        r.box(W / 2 - 14, cy + 3.2, cz - 2, 6.4, 0.3, 5.4, "castle_wall_slates", "#7a7a80", 0, False, "", 8)
        r.box(W / 2 + 6, cy, cz - 3, 4.5, 2.6, 4, "wooden_panels", "#b09a78")
        r.box(W / 2 + 6, cy + 2.6, cz - 3, 4.8, 0.3, 4.3, "castle_wall_slates", "#6a6a70", 0, False, "", -8)
        r.cyl(W / 2 + 7.2, cy + 2.6, cz - 3.6, 0.2, 0.2, 1.4, "cast_iron", "#2a2826")
        r.life("smoke", W / 2 + 7.2, cy + 4.0, cz - 3.6)
        r.box(W / 2 - 2, cy, cz + 2, 4.0, 0.7, 1.5, "plain", "#3e5e78", 35)
    if gate is not None:      # the gate pier the steps' door stands in, and the rail opened for it
        r.box(gate, 0.0, D + 0.15, 2.7, 3.3, 0.3, "rustic_stone_wall", stone)
        r.box(gate, 3.3, D + 0.15, 3.0, 0.22, 0.42, "rustic_stone_wall", "#d8ccb8")
        for p in m["props"]:
            if p[0] == "rail":
                _, x, z, w = p
                r.hide("rail$")
                a, b = x - w / 2, x + w / 2
                for i in range(int(w // 1.5) + 1):
                    if abs(a + i * 1.5 - gate) < 0.7:
                        r.hide("baluster%d$" % i)
                for (s0, s1) in [(a, gate - 0.65), (gate + 0.65, b)]:
                    r.box((s0 + s1) / 2, 1.0, z, s1 - s0, 0.1, 0.12, "rustic_stone_wall", stone)
                for gx in (gate - 0.7, gate + 0.7):
                    r.box(gx, 0.0, z, 0.26, 1.25, 0.26, "rustic_stone_wall", stone)
                    r.ball(gx, 1.25, z, 0.12, "rustic_stone_wall", stone)


def day_life(r, m, birds=3, butterflies=3, at=None):
    W, D = m["W"], m["D"]
    bx, bz = at or (W / 2, D / 2)
    r.life("birds", bx, 0.0, bz, min(2.5, W / 3), min(2.0, D / 3), birds)
    if butterflies:
        r.life("butterflies", W * 0.3, 1.1, D * 0.3, 1.6, butterflies)
        r.life("butterflies", W * 0.7, 1.0, D * 0.7, 1.4, max(1, butterflies - 1))
    r.life("fireflies", W / 2, 1.2, D / 2, W / 2 - 1, 0.8, D / 2 - 1)
    r.life("moths", W * 0.3, 2.3, D * 0.3, 0.4, 2)


def hall_base(r, m, floor="monastery_stone_floor", wall_tint="#efe2c8", runner="#8a3a32"):
    W, D, H = m["W"], m["D"], m["H"]
    r.mat("n_floor", floor, "#eee6da", 1.2)
    r.mat("n_wall", "plaster_limewash", wall_tint)
    r.mat("n_ceiling", "plaster_limewash", "#e0d4bc")
    r.mat("skirt", "dark_wood", "")
    r.mat("cornice", "plaster_limewash", "#f2ead8")
    r.mat("winfr", "oak", "#c8a880")
    r.mat("winsl", "oak", "#c8a880")
    r.mat("seat", "rustic_stone_wall", "#d8ccb8", 0.6)
    r.mat("cushion", "linen", "#8a3a3a")
    r.mat("lampbracket", "cast_iron", "#2a2826")
    r.mat("win", "glow", "#c4ccd4")                   # daylight through the glass, a shade under white
    for (wall, along, wide) in m.get("windows", []):  # leaded lights, as in the courts
        y0, y1 = (1.3, 2.5) if (D <= 2.6 and wall in "ns") else (1.2, 2.6)
        for k in range(1, 4):
            r._pane_bar(wall, along - wide / 2 + wide * k / 4, y0, 0.04, y1 - y0, W, D, 0.03 if k != 2 else 0.06)
        for y in (y0 + (y1 - y0) * 0.35, y0 + (y1 - y0) * 0.7):
            r._pane_bar(wall, along, y, wide, 0.03, W, D, 0.03)
    # a long runner down the middle, and the vault's ribs over it
    r.box(W / 2, 0.0, D / 2, W - 1.6, 0.012, min(1.0, D - 1.2), "wool_rug", runner)
    x = 1.5
    while x < W - 1:
        r.box(x, H - 0.3, D / 2, 0.22, 0.3, D, "rustic_stone_wall", "#e0d4c0", 0)
        x += 3.0
    gaps = _gaps(r, m)
    # pictures on the walls where there is no door or window
    x = 3.2
    k = 0
    while x < W - 2:
        for wall in "ns":
            if not _free(gaps, wall, x, 0.6):
                continue
            z = 0.03 if wall == "n" else D - 0.03
            if r.rng.random() < 0.55:
                r.prop("fancy_picture_frame_01" if k % 3 else "ornate_mirror_01", x, z, 1.75 if k % 3 else 1.55, 0 if wall == "n" else 180, 1.0)
                k += 1
            elif H >= 3.2:             # a hanging: a wool tapestry on an iron rod, a fringe at the foot
                c = r.rng.choice(["#6a2a2a", "#2e4a5a", "#4a5a2e", "#5a3a5a", "#7a5a2a"])
                dz = 0.03 if wall == "n" else -0.03
                r.box(x, 1.0, z + dz, 0.9, 1.5, 0.02, "wool_rug", c)
                r.box(x, 1.12, z + dz * 1.4, 0.7, 1.2, 0.01, "wool_rug", "#c8a868")
                r.box(x, 1.16, z + dz * 1.8, 0.62, 1.12, 0.01, "wool_rug", c)
                r.rod(x, 2.52, z + dz * 2, 1.04, "x", "cast_iron", "#2a2826", 0.015)
                for fx in range(9):
                    r.box(x - 0.4 + fx * 0.1, 0.92, z + dz, 0.02, 0.08, 0.01, "linen", "#c8a868")
        x += 2.7
    return gaps


def hall_plants(r, m, gaps, every=5.0, start=2.6):
    W, D = m["W"], m["D"]
    x = start
    i = 0
    while x < W - 1.5:
        wall = "ns"[i % 2]
        if _free(gaps, wall, x, 0.5):
            z = 0.32 if wall == "n" else D - 0.32
            r.prop("planter_pot_clay", x, z, 0.0, r.rng.uniform(0, 360), 1.3)
            r.prop("fern_02", x, z, 0.28, r.rng.uniform(0, 360), 0.25)
        x += every
        i += 1


def fountain_court():
    r = Room("fountain-court")
    m = MAZE.ROOMS[r.id]
    court_base(r, m)
    r.mat("fount_water", "plain", "#2a5a68")             # (water here mirrored the bright sky white: plain deep green-blue reads as water)
    r.mat("fount", "rustic_stone_wall", "#e0d8c8", 0.5)
    ivy(r, m, 9)
    moss_edges(r, m, 12)
    r.life("fish", 6.0, 0.5, 5.5, 1.1, 4)
    for k in range(3):
        r.life("drips", 6.0 + math.cos(k * 2.1) * 0.6, 1.5, 5.5 + math.sin(k * 2.1) * 0.6)
    r.life("sparkle", 6.0, 0.6, 5.5, 1.2, 0.05, 1.2)                # the wishing coins catch the light
    r.prop("lion_head", 6.0, 5.5 - 0.1, 1.62, 180, 0.4)
    r.cyl(6.0, 1.95, 5.5, 0.025, 0.012, 0.42, "plain", "#d8eaf0", 0, "jet")         # the jet, and the water falling from the bowl's lip
    r.ball(6.0, 2.3, 5.5, 0.05, "plain", "#e4f0f4", "jet_top")
    for k in range(8):                                                              # the bowl's lip spilling all round
        r.life("drips", 6.0 + math.cos(k * 0.785) * 0.85, 1.55, 5.5 + math.sin(k * 0.785) * 0.85)
    r.life("bob", 0, 0, 0, "jet", 0.02, 3.0)
    for (x, z) in [(1.0, 7.6), (11.0, 7.9)]:          # (clear of the side doors: you face into the court when you come in)
        pots(r, x, z, "fern_02", 3)
    r.prop("wooden_lantern", 6.9, 2.1, 0.46, 20)
    r.prop("book_1_rain_poems", 5.4, 2.1, 0.46, 80)
    r.life("cat", 2.3, 0.46, 4.9, 90, "#c8b8a0")
    day_life(r, m, 4, 3, (6.0, 8.0))
    return r


def tree_court():
    r = Room("tree-court")
    m = MAZE.ROOMS[r.id]
    court_base(r, m)
    tree_crowns(r, m)
    for p in m["props"]:
        if p[0] == "tree":          # (the ring bench is solid to 1.85 out: grass in the flagstones' cracks just beyond it)
            grass(r, p[1] - 2.8, p[2] - 2.8, p[1] + 2.8, p[2] + 2.8, 360, 0.0, lambda x, z, p=p: not (1.9 < math.hypot(x - p[1], z - p[2]) < 2.7))
    ivy(r, m, 8)
    moss_edges(r, m, 14)
    r.life("leaves", 5.5, 4.5, 5.5, 2.2, 0.6, 2.2)
    for k, a in enumerate((0.3, 2.4, 4.4)):
        x, z = 5.5 + math.cos(a) * 2.0, 5.5 + math.sin(a) * 2.0
        r.prop("lantern_hanging", x, z, 3.4)
        r.light(x, 3.55, z, "#ffc070", 0.8, 4.0, 0.3)
    r.life("cat", 7.3, 0.42, 5.5, 0, "#6a5a4a")
    r.prop("teacup_saucer", 5.5, 7.5, 0.42)
    sx, sz = 7.17, 3.38
    r.box((5.5 + sx) / 2 + 0.1, 3.82, (5.5 + sz) / 2 - 0.1, 3.1, 0.2, 0.2, "dark_wood", "#6a5038", 52)       # the bough
    for dx in (-0.27, 0.27):
        r.box(sx + dx, 0.52, sz, 0.03, 3.32, 0.03, "linen", "#c8b48a", 0, False, "swing_r%d" % (dx > 0))
    r.box(sx, 0.48, sz, 0.66, 0.05, 0.26, "oak", "#b08a60", 0, False, "swing_seat")
    r.pendulum(sx, 3.84, sz, "swing_", 0.1, 1.1, "x")
    bz = 5.5 - 0.53 - 0.12
    r.box(5.5, 2.45, bz, 0.24, 0.3, 0.2, "plain", "#6a8aa0")
    r.box(5.5 - 0.08, 2.75, bz, 0.2, 0.025, 0.26, "oak", "#8a5a3a", 0, False, "", 0)
    r.box(5.5 - 0.07, 2.73, bz, 0.03, 0.03, 0.26, "oak", "#8a5a3a")
    r.box(5.5 - 0.07, 2.72, bz, 0.18, 0.02, 0.27, "oak", "#8a5a3a", 0, False, "", 0)
    r.cyl(5.5, 2.6, bz - 0.101, 0.035, 0.035, 0.005, "plain", "#1a1410", 90)
    r.box(5.5, 2.52, bz - 0.14, 0.012, 0.012, 0.08, "oak")
    pots(r, 1.0, 10.0, "fern_02", 3)
    day_life(r, m, 3, 2, (5.5, 8.6))
    r.life("birds", 3.0, 0.0, 2.0, 1.0, 0.6, 2)
    return r


def apiary_court():
    r = Room("apiary-court")
    m = MAZE.ROOMS[r.id]
    court_base(r, m, "flagstone_floor", "#efe6d4")
    r.hide("lav")
    for (x, z, n) in [(3.5, 6.8, 5), (8.5, 6.2, 4)]:
        for i in range(n):
            tuft(r, x - 1.2 + i * 0.6 + r.rng.uniform(-0.1, 0.1), z + (0.2 if i % 2 else -0.2))
    ivy(r, m, 6)
    moss_edges(r, m, 8)
    for x in (3.0, 5.0, 7.0):
        r.life("bees", x, 0.9, 2.0, 0.7, 4)
        for y in (0.22, 0.42):                                            # the joins between the boxes of the hive
            r.box(x, y, 2.0, 0.72, 0.015, 0.72, "dark_wood", "#6a5a48")
        r.box(x, 0.0, 2.37, 0.3, 0.06, 0.06, "plain", "#2a2018")         # the hive's door slot
    WILD = GRASS * 4 + ["#e8d040", "#d070a0", "#f4f0f0", "#a080d0"]          # (mostly clover; a flower in every five or so)
    for (x, z, rx, rz, n) in [(3.5, 6.8, 2.0, 1.0, 500), (8.5, 6.2, 1.7, 1.0, 420), (5.0, 3.1, 2.6, 0.5, 300)]:
        grass(r, x - rx, z - rz, x + rx, z + rz, n, 0.0, cols=WILD)
    r.life("bees", 3.5, 0.6, 6.8, 1.4, 4)
    r.life("bees", 8.5, 0.6, 6.2, 1.2, 3)
    r.life("butterflies", 6.0, 0.9, 6.6, 2.2, 4)
    # the beekeeper's bench: veil hat, smoker, honey
    r.cyl(5.4, 0.46, 4.7, 0.3, 0.3, 0.02, "linen", "#efe8d4")
    r.cyl(5.4, 0.48, 4.7, 0.15, 0.13, 0.12, "linen", "#efe8d4")
    r.cyl(6.4, 0.46, 4.7, 0.06, 0.06, 0.2, "copper_hammered", "")
    r.life("smoke", 6.4, 0.68, 4.7)
    for i in range(3):
        r.cyl(6.75 + i * 0.13, 0.46, 4.65, 0.05, 0.05, 0.11, "plain", "#e0a030")
    r.prop("wicker_basket_01", 4.4, 4.75, 0.46, 15)
    pots(r, 1.0, 5.0, "flower_ursinia", 3)
    r.life("birds", 9.5, 0.0, 4.5, 1.0, 1.0, 2)
    r.life("fireflies", 6.0, 1.0, 6.5, 4.0, 0.6, 1.5)
    return r


def herb_garth():
    r = Room("herb-garth")
    m = MAZE.ROOMS[r.id]
    court_base(r, m, "monastery_stone_floor", "#eee6da")
    r.hide("herb")
    for (x, z) in [(2.5, 3.0), (9.5, 3.0), (2.5, 8.0), (9.5, 8.0)]:
        herb_bed(r, x, z)
    r.mat("wellhole", "water", "#1a2a30")
    grass(r, 4.0, 3.5, 8.0, 7.5, 520, 0.0, lambda x, z: not (1.0 < math.hypot(x - 6.0, z - 5.5) < 1.9))
    ivy(r, m, 7)
    moss_edges(r, m, 12)
    # the kitchen chimney leaning over the east wall, smoking
    r.box(11.6, 3.0, 5.0, 0.8, 3.6, 1.0, "rustic_stone_wall", "#c8b8a0")
    r.life("smoke", 11.6, 6.7, 5.0)
    # a bucket on the well, a watering can, a barrow, labels in the beds
    r.cyl(6.0, 0.8, 5.5 - 0.95, 0.13, 0.15, 0.22, "oak", "#8a6a48")
    r.cyl(4.0, 0.0, 5.4, 0.12, 0.12, 0.25, "copper_hammered", "#b0c0b0")
    r.cyl(4.12, 0.15, 5.4, 0.015, 0.02, 0.28, "copper_hammered", "#b0c0b0", 50, yaw=90)
    r.box(8.3, 0.25, 5.6, 0.6, 0.25, 0.9, "oak", "#a08060", 15, True)
    r.cyl(8.3, 0.0, 5.0, 0.18, 0.18, 0.06, "cast_iron", "#3a3836", 90, yaw=105)
    for (x, z) in [(1.3, 3.0), (3.7, 3.0), (8.3, 8.0), (10.7, 8.0), (1.3, 8.0), (10.7, 3.0)]:
        r.box(x, 0.36, z + 0.7, 0.08, 0.16, 0.01, "plain", "#efe6d0")
    r.life("bees", 2.5, 0.6, 3.0, 1.2, 3)
    r.life("bees", 9.5, 0.6, 8.0, 1.2, 3)
    r.life("butterflies", 6.0, 0.9, 3.0, 2.5, 3)
    r.life("birds", 6.0, 0.0, 8.8, 2.0, 0.4, 3)
    r.life("fireflies", 6.0, 0.9, 5.5, 4.5, 0.5, 3.5)
    r.life("cat", 1.0, 0.6, 9.0, 40, "#e0d8c8")
    return r


def orchard_court():
    r = Room("orchard-court")
    m = MAZE.ROOMS[r.id]
    court_base(r, m, "monastery_stone_floor", "#e8e2d4")
    r.mat("cup", "plain", "#efe8dc")
    tree_crowns(r, m)
    for p in m["props"]:
        if p[0] == "tree":          # long grass and windfalls round each apple tree's foot
            grass(r, p[1] - 1.2, p[2] - 1.2, p[1] + 1.2, p[2] + 1.2, 420, 0.0, lambda x, z, p=p: not (0.5 < math.hypot(x - p[1], z - p[2]) < 1.2))
    ivy(r, m, 8)
    moss_edges(r, m, 10)
    # the supper nobody cleared: teapot, bowls of apples, a loaf, candles burnt low
    r.prop("tea_set_01", 6.2, 6.0, 0.82, 5, 0.7)
    r.prop("teapot", 7.6, 6.15, 0.82, 200)
    r.life("steam", 7.6, 0.98, 6.15)
    for x in (5.4, 8.4):
        r.prop("wooden_bowl_02", x, 6.2, 0.82)
        for k in range(3):
            r.ball(x - 0.04 + k * 0.04, 0.86, 6.2 + (k % 2) * 0.03, 0.035, "plain", "#b8412e")
    r.cyl(6.9, 0.82, 5.75, 0.12, 0.11, 0.1, "plain", "#c89058")              # the loaf
    for x in (5.0, 7.0, 9.0):
        r.candle(x, 0.82, 5.8, "candle_stub_melted_1")
    r.prop("glass_vase_flowers", 7.0, 6.3, 0.82)
    for side in (-1, 1):            # the benches either side
        r.box(7.0, 0.42, 6.0 + side * 0.95, 4.6, 0.06, 0.35, "oak", "#b89070")
        for x in (5.0, 9.0):
            r.box(x, 0.0, 6.0 + side * 0.95, 0.08, 0.42, 0.3, "dark_wood")
    for (x, z) in [(3.5, 3.0), (10.5, 3.2), (3.0, 9.0), (11.0, 9.0)]:
        r.life("leaves", x, 2.4, z, 1.0, 0.3, 1.0)
        for k in range(14):                                     # apples in the lower half of the crown, where you can see them
            a, el = r.rng.uniform(0, 2 * math.pi), math.radians(r.rng.uniform(-55, -5))
            r.ball(x + math.cos(a) * math.cos(el) * 1.38, 3.0 + math.sin(el) * 1.1 - 0.05, z + math.sin(a) * math.cos(el) * 1.38,
                   0.06, "plain", r.rng.choice(["#b8412e", "#c85a32", "#a83a2a", "#c8a040"]))
        for k in range(3):
            r.ball(x + r.rng.uniform(-1, 1), 0.0, z + r.rng.uniform(-1, 1), 0.04, "plain", "#a8382a")
    r.prop("wicker_basket_01", 4.4, 4.0, 0.0, 30)
    r.life("bees", 7.0, 1.0, 6.0, 0.8, 2)
    day_life(r, m, 4, 3, (7.0, 9.5))
    r.life("cat", 8.9, 0.48, 5.05, 180, "#e8a050")
    return r


def founders_court():
    r = Room("founders-court")
    m = MAZE.ROOMS[r.id]
    court_base(r, m, "flagstone_floor", "#ece4d6")
    ivy(r, m, 10)
    moss_edges(r, m, 14)
    # the covered walk: a slate roof on posts all round, under which you walk
    W, D = m["W"], m["D"]
    for (x, z, w, d) in [(W / 2, 1.0, W, 2.0), (W / 2, D - 1.0, W, 2.0), (1.0, D / 2, 2.0, D - 4.0), (W - 1.0, D / 2, 2.0, D - 4.0)]:
        r.box(x, 3.0, z, w, 0.12, d, "dark_wood", "#8a6a4a")
    x = 2.0
    while x < W - 1:
        for z in (2.0, D - 2.0):
            if abs(x - 9.5) > 1.2:
                r.box(x, 0.0, z, 0.18, 3.0, 0.18, "rustic_stone_wall", "#e0d4c0", 0, True)
        x += 3.0
    z = 5.0
    while z < D - 3:
        for xx in (2.0, W - 2.0):
            near = [d[2] for d in m["doors"] if d[1] == ("w" if xx < W / 2 else "e")]
            if all(abs(z - a) > 1.4 for a in near):
                r.box(xx, 0.0, z, 0.18, 3.0, 0.18, "rustic_stone_wall", "#e0d4c0", 0, True)
        z += 3.0
    # daisies and clover in the lawn (it is a little raised: 0.12)
    for k in range(26):
        x, z = 9.5 + r.rng.uniform(-2.3, 2.3), 7.2 + r.rng.uniform(-1.6, 1.6)          # (the lawn is 5 x 3.6)
        if math.hypot(x - 9.5, z - 7.2) > 0.8:
            tuft(r, x, z, 4, 0.1, "#6a8a48", r.rng.choice(["#ffffff", "#ffffff", "#f0e070", "#e8b0d0"]), 0.1, 0.02, "#5e8044", 0.12)
    r.mat("lawn", "plain", "#4e7036")
    grass(r, 7.05, 5.45, 11.95, 8.95, 2600, 0.12, lambda x, z: math.hypot(x - 9.5, z - 7.2) < 0.45)
    # the founders' three stones by the lawn
    for k, x in enumerate((7.0, 9.5, 12.0)):
        r.box(x, 0.0, 4.6, 0.5, 0.9, 0.3, "rustic_stone_wall", "#d8d0c0", 0, True)
        r.box(x, 0.9, 4.6, 0.42, 0.03, 0.22, "brass_aged", "")
    r.prop("concrete_cat_statue", 9.5, 9.6, 0.0, 180, 1.8, 0.35)
    for x in (8.0, 11.0):
        pots(r, x, 9.5, "fern_02", 2)
    r.life("birds", 9.5, 0.12, 7.2, 2.0, 1.4, 4)
    r.life("butterflies", 9.5, 0.9, 7.2, 2.5, 3)
    r.life("moths", 9.5, 1.0, 7.2, 1.0, 2)
    r.life("fireflies", 9.5, 0.9, 7.2, 3.0, 0.6, 2.0)
    r.prop("book_5_history_of_wrenhaven", 3.4, 2.2, 0.46, 60)
    r.prop("round_spectacles", 3.7, 2.2, 0.48, 10)
    return r


def washing_court():
    r = Room("washing-court")
    m = MAZE.ROOMS[r.id]
    court_base(r, m, "slate_floor", "#efebe4")
    r.mat("tubwater", "water", "#c8d8e0")
    r.mat("line", "linen", "#e8e0d0")
    r.hide("sheet")
    cols = ["#f4efe2", "#ece0c8", "#dde7ee", "#f6e8d2", "#eee8f2", "#e6eedc"]
    for zl in (3.0, 6.0):
        for i in range(6):
            x = 2.0 + 0.9 + i * 1.3
            nm = "lin%d%d" % (int(zl), i)
            if (i + int(zl)) % 4 == 3:            # a shirt, arms out, and a pair of tea towels
                r.box(x, 1.75, zl, 0.5, 0.6, 0.02, "cloth", "#dfe8f0", 0, False, nm + "a")
                r.box(x, 2.18, zl, 0.9, 0.16, 0.02, "cloth", "#dfe8f0", 0, False, nm + "b")
                r.box(x - 0.42, 1.9, zl, 0.14, 0.3, 0.02, "cloth", "#f0d8c4", 0, False, nm + "c")
            else:
                for f in range(4):                        # four soft folds, each turned a little, so the sheet hangs and doesn't sit flat
                    r.box(x - 0.36 + f * 0.24, 1.25 + (f % 2) * 0.02, zl + (0.02 if f % 2 else -0.02), 0.29, 1.1 - (f % 2) * 0.03, 0.015,
                          "cloth", cols[i], (-9 if f % 2 else 9), False, nm + "a%d" % f)
                r.box(x, 2.22, zl + 0.012, 0.95, 0.13, 0.02, "cloth", cols[i], 0, False, nm + "b")     # folded over the line
            r.pendulum(x, 2.35, zl, nm, 0.14, 1.3 + i * 0.07, "x")
    r.life("bubbles", 10.0, 0.75, 7.5, 0.4, 0.05, 0.4)
    ivy(r, m, 6)
    moss_edges(r, m, 8)
    r.prop("wicker_basket_01", 3.0, 7.6, 0.0, 20, 2.0, 0.4)
    r.box(3.0, 0.1, 7.6, 0.6, 0.12, 0.45, "linen", "#f2eee6", 20)
    r.life("cat", 3.0, 0.22, 7.6, 60, "#3a3634")
    r.prop("wicker_basket_01", 8.2, 7.8, 0.0, -10, 1.6, 0.35)
    for i in range(12):
        r.box(2.6 + i * 0.6, 2.3, 3.0, 0.02, 0.08, 0.03, "oak", "#d8c0a0")
        r.box(2.6 + i * 0.6, 2.3, 6.0, 0.02, 0.08, 0.03, "oak", "#d8c0a0")
    r.cyl(10.6, 0.0, 8.3, 0.18, 0.2, 0.35, "cast_iron", "#7a7a78")                # the dolly tub's pail
    day_life(r, m, 3, 2, (6.0, 4.5))
    r.life("leaves", 6.0, 3.0, 4.5, 4.0, 0.5, 3.0)
    return r


def sea_terrace():
    r = Room("sea-terrace")
    m = MAZE.ROOMS[r.id]
    court_base(r, m, "flagstone_floor", "#f0eae0")
    ivy(r, m, 6, open_="s")
    moss_edges(r, m, 10)
    for x in (2.0, 6.0, 16.0, 20.0):
        r.prop("nettle_plant", x, 11.0, 0.6, r.rng.uniform(0, 360), 0.5)      # rosemary, salt-silvered
    for x in (7.4, 14.6):
        pots(r, x, 10.8, "fern_02", 3)
    # a brass telescope on its tripod at the rail, a little table set for tea
    for a in range(3):
        ang = a * 2 * math.pi / 3
        r.cyl(11.0 + math.cos(ang) * 0.25, 0.0, 10.6 + math.sin(ang) * 0.25, 0.02, 0.02, 1.25, "dark_wood")
    r.cyl(11.0, 1.2, 10.75, 0.05, 0.035, 0.8, "brass_aged", "", 80, "scope")
    r.table(15.0, 8.5, 0.8, 0.8, 0.75, "oak", "#d8c0a0")
    r.prop("teapot", 14.9, 8.4, 0.75)
    r.prop("teacup_saucer", 15.2, 8.7, 0.75)
    r.life("steam", 14.9, 0.92, 8.4)
    r.prop("wooden_lantern", 15.25, 8.35, 0.75, 10, 0.6)
    r.life("flame", 15.25, 0.93, 8.35, 0.5)
    # lemon trees in big pots down the middle, and a second tea table under them
    for (x, z) in [(4.0, 3.5), (18.0, 3.5), (8.0, 7.5), (14.0, 4.0)]:
        r.cyl(x, 0.0, z, 0.38, 0.45, 0.55, "rustic_stone_wall", "#c88a5a", 0, "", True)
        r.cyl(x, 0.5, z, 0.4, 0.4, 0.04, "plain", "#4a3828")
        r.cyl(x, 0.5, z, 0.05, 0.035, 1.1, "dark_wood")
        for k, (dx, dy, dz, rr) in enumerate([(0, 1.85, 0, 0.55), (0.3, 1.6, 0.2, 0.4), (-0.3, 1.65, -0.15, 0.42)]):
            r.ball(x + dx, dy - rr, z + dz, rr * 0.92, "plain", "#4a7234")
            leafy(r, x + dx, dy, z + dz, rr, cols=["#3f6a2e", "#4c7836", "#5a8640", "#466e30", "#6a9a4a", "#7aa856"], dense=700)
        for k in range(7):
            a = k * 0.9 + x
            r.ball(x + math.cos(a) * 0.5, 1.25 + (k % 3) * 0.12, z + math.sin(a) * 0.5, 0.05, "plain", "#e8c830")
    r.table(4.5, 8.0, 0.8, 0.8, 0.75, "oak", "#d8c0a0")
    for (dx, dz) in [(-0.6, 0), (0.6, 0)]:
        r.stool(4.5 + dx, 8.0 + dz)
    r.prop("jug_01", 4.4, 7.9, 0.75, 0, 0.8)
    r.prop("lemon", 4.7, 8.15, 0.75)
    r.prop("lemon", 4.6, 8.25, 0.75, 70)
    r.life("birds", 11.0, 0.0, 7.5, 4.0, 1.5, 4)                               # gulls, strolling
    r.life("butterflies", 4.0, 1.0, 10.0, 2.0, 2)
    r.life("fireflies", 11.0, 1.0, 6.0, 8.0, 0.6, 3.0)
    r.life("moths", 11.0, 2.4, 9.0, 0.4, 2)
    sea_view(r, m, 40.0, gate=9.2)
    return r


def cliff_garden():
    r = Room("cliff-garden")
    m = MAZE.ROOMS[r.id]
    court_base(r, m, "monastery_stone_floor", "#e8e2d8")
    r.hide("herb")
    THRIFT = [("#6a7a50", "#e890b0", 0.18, 0.05, "#5a7048"), ("#6a7a50", "#f0b0c8", 0.15, 0.05, "#62764a"),
              ("#5a6e48", "#ffffff", 0.2, 0.04, "#56704a"), ("#7a8a5a", "#e8c040", 0.25, 0.05, "#6a8048")]   # thrift, sea campion, samphire
    for (x, z) in [(4.0, 4.0), (12.0, 4.5)]:
        herb_bed(r, x, z, palette=THRIFT)
    ivy(r, m, 5, open_="s")
    moss_edges(r, m, 14)
    for x in (2.0, 6.0, 10.0, 14.0):
        r.prop(["flower_ursinia", "flower_gazania", "periwinkle_plant", "flower_empodium"][int(x) % 4], x, 8.2, 0.0, r.rng.uniform(0, 360), 0.6)
    for (x, z) in [(1.0, 1.0), (15.0, 1.0), (8.0, 1.2)]:
        r.prop("nettle_plant", x, z, 0.0, r.rng.uniform(0, 360), 0.55)                    # salt-bent shrubs, leaning inland
        r.prop("fern_02", x + 0.3, z + 0.1, 0.0, r.rng.uniform(0, 360), 0.3)
    r.box(6.6, 0.0, 7.4, 0.55, 0.4, 0.55, "wooden_panels", "#a08048", 15)         # a crab pot left to dry
    r.life("birds", 8.0, 0.0, 5.8, 4.5, 0.8, 3)
    r.life("butterflies", 4.0, 0.7, 4.0, 1.5, 2)
    r.life("butterflies", 12.0, 0.7, 4.5, 1.5, 2)
    r.life("bees", 12.0, 0.5, 4.5, 1.0, 2)
    r.life("fireflies", 8.0, 1.0, 5.0, 6.0, 0.6, 2.5)
    sea_view(r, m, 22.0, cove=True)
    return r


def moonwell():
    r = Room("moonwell-pavilion")
    m = MAZE.ROOMS[r.id]
    # (the temple's own stone and colours are make_maze_rooms.py's since IC-4: no materials over them here)
    r.life("bob", 0, 0, 0, "floatlamp", 0.08, 0.7)
    r.life("fish", 8.0, 0.27, 6.0, 1.6, 3)
    r.life("sparkle", 8.0, 1.2, 6.0, 2.0, 1.0, 2.0)
    r.life("fireflies", 8.0, 1.0, 6.0, 6.0, 0.8, 4.5)
    r.life("moths", 5.0, 1.7, 3.4, 0.3, 2)
    r.life("moths", 11.0, 1.7, 3.6, 0.3, 2)
    r.prop("tea_set_01", 12.2, 4.4, 0.5, 30, 0.45)
    r.life("steam", 12.05, 0.72, 4.4)
    r.candle(12.55, 0.5, 4.2, "candle_pillar")
    for (x, z, c) in [(3.6, 4.2, "#8a6aaa"), (11.3, 7.6, "#6a7aaa"), (12.9, 5.0, "#9a7aba")]:
        r.prop("pillow", x, z, 0.0, r.rng.uniform(0, 360), 0.9)
    r.prop("book_1_rain_poems", 4.3, 4.1, 0.2, 40)
    r.prop("glass_vase_flowers", 3.2, 8.7, 0.0, 0, 1.0)
    for k in range(5):
        a = k * 1.3
        r.candle(3.2 + math.cos(a) * 0.65, 0.0, 9.2 + math.sin(a) * 0.65, "candle_stub_melted_2" if k % 2 else "candle_pillar")
    return r


def cloister_walk():
    r = Room("cloister-walk")
    m = MAZE.ROOMS[r.id]
    gaps = hall_base(r, m, "monastery_stone_floor", "#f2e8d4", "#7a3a3a")
    hall_plants(r, m, gaps, 6.0, 3.0)
    for x in (6.2, 21.2):
        r.prop("pillow", x, 2.95, 0.5, 5, 0.8)
        r.prop("book_stack", x + 1.2, 2.98, 0.5, 30, 0.7)
    r.life("cat", 7.6, 0.55, 2.95, 90, "#8a7a6a")
    for x in (5.0, 19.5):
        r.life("motes", x, 1.8, 0.7, 0.7, 0.6, 0.6)
    for x in (8.0, 24.0):
        r.life("motes", x, 1.8, 2.5, 0.7, 0.6, 0.6)
    for x in (9.0, 15.0, 27.0):
        r.candle(x, 2.0, 0.14, "chamberstick_brass")
        r.box(x, 1.96, 0.1, 0.3, 0.04, 0.18, "dark_wood")
    r.life("mouse", 2.5, 0.0, 0.1, 28.0, 0.0, 0.1)
    r.life("moths", 12.0, 2.2, 1.6, 0.4, 2)
    return r


def west_corridor():
    r = Room("west-corridor")
    m = MAZE.ROOMS[r.id]
    gaps = hall_base(r, m, "flagstone_floor", "#e8dcc4", "#3a4a6a")
    hall_plants(r, m, gaps, 7.0, 4.0)
    for (x, z, y) in [(11.2, 2.15, 0.5), (31.8, 0.25, 0.5)]:
        r.prop("pillow", x, z, y, 0, 0.8)
    r.prop("seadogs_compass", 12.6, 2.18, 0.5, 40)
    r.prop("wooden_lantern", 30.3, 0.25, 0.5, 0, 0.7)
    r.life("flame", 30.3, 0.75, 0.25, 0.5)
    r.life("cat", 30.9, 0.55, 0.25, 0, "#d8d0c0")
    for x in (6.0, 18.5, 29.0, 35.0):
        r.life("motes", x, 1.8, 1.9, 0.5, 0.6, 0.3)
    r.life("mouse", 2.0, 0.0, 2.3, 38.0, 0.0, 2.3)
    return r


def lantern_alcoves():
    r = Room("lantern-alcoves")
    m = MAZE.ROOMS[r.id]
    gaps = hall_base(r, m, "old_wood_floor", "#f0e0c0", "#6a4a2a")
    for (x, z, y, wall) in [(7.0, 2.15, 0.5, "s"), (14.0, 0.25, 0.5, "n"), (31.0, 2.15, 0.5, "s"), (38.0, 0.25, 0.5, "n")]:
        r.prop("pillow", x - 0.4, z, y, 10, 0.75)
        r.prop("wooden_lantern", x + 0.6, z, y, 0, 0.6)
        r.life("flame", x + 0.6, y + 0.18, z, 0.6)
        r.prop("book_stack" if x < 20 else "book_1_rain_poems", x + 0.1, z, y, 70, 0.6)
    r.life("cat", 31.5, 0.55, 2.15, 180, "#3a3634")
    for x in (4, 10, 17, 26, 34, 41):
        r.life("moths", x, 2.1, 1.2, 0.3, 1)
    for x in (7.0, 14.0, 31.0, 38.0):
        r.life("motes", x, 1.6, 1.2, 0.5, 0.5, 0.8)
    r.life("mouse", 1.5, 0.0, 0.1, 42.5, 0.0, 0.1)
    return r


ROOMS += [fountain_court, tree_court, apiary_court, herb_garth, orchard_court, founders_court, washing_court, sea_terrace,
          cliff_garden, moonwell, cloister_walk, west_corridor, lantern_alcoves]


# ======================================================================== the older rooms (built before; already full: a light touch)
# These rooms already hold their furniture and ~60-170 things to find, so nothing is retextured or hidden here. What is
# added stands on the floor spots that discover.gd's bake found and the discoveries never reach (the tail of each list:
# make_discoveries.py reports how many are left), so nothing lands on a note or a secret. Spots are thinned out to
# one per metre and a half, and the check below still keeps every door, the spawn and the floor's one piece.
SPOTS = GAME / "data/discover_spots"
LEFT = {"library": 120, "entrance-hall": 50, "dining-hall": 60, "observatory": 30, "potion-lab": 20, "greenhouse": 40, "garden": 150}


def free_floor(rid, n, gap=1.5, level=0):
    """up to n floor spots at the end of the room's list (never reached by the discoveries), at least gap apart"""
    sp = json.load(open(SPOTS / f"{rid}.json"))["floor"]
    tail = [p for p in sp[len(sp) - LEFT[rid]:] if (p[4] if len(p) > 4 else 0) == level]
    out = []
    for p in reversed(tail):
        if all(math.hypot(p[0] - q[0], p[2] - q[2]) >= gap for q in out):
            out.append(p)
        if len(out) >= n:
            break
    return out


def extent(rid):
    g = json.load(open(GAME / f"model/wings/{rid}.json"))["grid"]
    return g["x0"], g["z0"], g["x0"] + g["nx"] * g["cell"], g["z0"] + g["nz"] * g["cell"]


def dress_floor(r, spots, kinds, solid=False):
    """a little arrangement at each floor spot, in turn: kinds name them (pot, books, basket, cushion, candles). Not solid
    by default: in the older rooms a pot at the foot of a stair can shut a whole gallery off, which the floor check
    (one level) cannot see"""
    rad = 0.3 if solid else 0.0
    for i, p in enumerate(spots):
        x, y, z, yaw = p[0], p[1], p[2], math.degrees(p[3])
        k = kinds[i % len(kinds)]
        if k == "pot":
            r.prop("planter_pot_clay", x, z, y, yaw, 1.5, rad)
            r.prop(["fern_02", "periwinkle_plant", "flower_gazania"][i % 3], x, z, y + 0.3, yaw, 0.3 if i % 3 == 0 else 0.22)
        elif k == "books":
            r.prop("book_stack", x, z, y, yaw + 20, 0.8)
            r.prop("cocoa_mug" if i % 2 else "candle_stub_melted_1", x + 0.25, z + 0.1, y, yaw)
        elif k == "basket":
            r.prop("wicker_basket_01", x, z, y, yaw, 1.6, rad)
            r.box(x, y + 0.12, z, 0.3, 0.1, 0.22, "wool_rug", "#a86a4a", yaw)              # a folded blanket in it
        elif k == "cushion":
            r.prop("pillow", x, z, y, yaw, 0.9)
            r.prop("book_1_rain_poems", x + 0.1, z, y + 0.12, yaw + 30, 0.9)
        elif k == "candles":
            r.candle(x, y, z, "candle_pillar")
            r.candle(x + 0.14, y, z + 0.08, "candle_stub_melted_2")
            r.candle(x - 0.1, y, z + 0.12, "candle_taper")


def older(rid, kinds, n, cat=None, extra=None, mouse=True):
    r = Room(rid)
    x0, z0, x1, z1 = extent(rid)
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    spots = free_floor(rid, n + 3)
    dress_floor(r, spots[:n], kinds)
    rest = spots[n:]
    if cat and rest:
        p = rest[0]
        r.life("cat", p[0], p[1], p[2], math.degrees(p[3]), cat)
    for p in rest[1:3]:
        r.life("motes", p[0], p[1] + 1.4, p[2], 0.8, 0.7, 0.8)
    r.life("moths", cx, 2.3, cz, 0.6, 2)
    # a mouse that runs between two of the free spots now and then (on one floor, a short dash: 1.5 to 4 m)
    far = free_floor(rid, n + 12, 1.0)[n + 3:] if mouse else []
    for i, p in enumerate(far):
        q = next((q for q in far[i + 1:] if abs(q[1] - p[1]) < 0.05 and 1.5 < math.hypot(q[0] - p[0], q[2] - p[2]) < 4.0), None)
        if q:
            r.life("mouse", p[0], p[1], p[2], q[0], q[1], q[2])
            break
    if extra:
        extra(r, cx, cz, x1 - x0, z1 - z0)
    return r


def library():
    return older("library", ["books", "pot", "cushion", "candles"], 9, "#e0a060")


def entrance_hall():
    return older("entrance-hall", ["pot", "basket", "pot", "candles", "cushion"], 7, "#3a3634")


def dining_hall():
    return older("dining-hall", ["pot", "basket", "candles"], 5, "#c8b8a0", mouse=False)      # (the hall's own polish is another piece of work's: as it was)


def observatory():
    def extra(r, cx, cz, w, d):
        r.life("sparkle", cx, 2.6, cz, 1.6, 0.6, 1.6)                     # star-dust under the dome
    return older("observatory", ["cushion", "books", "candles"], 6, "#6a6a70", extra)


def potion_lab():
    def extra(r, cx, cz, w, d):
        r.life("bubbles", cx, 1.0, cz, 1.2, 0.2, 1.2)
        r.life("drips", cx + 0.8, 2.6, cz - 0.6)
    return older("potion-lab", ["books", "candles", "books"], 5, "#1e1c1e", extra)       # (no pots: the aisles are narrow)


def greenhouse():
    def extra(r, cx, cz, w, d):
        r.life("butterflies", cx, 1.2, cz, min(w, d) / 3, 4)
        r.life("bees", cx + 1.0, 0.9, cz, 1.2, 3)
        r.life("drips", cx - 1.0, 2.4, cz + 0.5)
    return older("greenhouse", ["pot", "pot", "basket"], 6, None, extra, mouse=False)


def garden():
    def extra(r, cx, cz, w, d):
        r.life("butterflies", cx, 1.0, cz, 3.0, 5)
        r.life("bees", cx - 2.0, 0.8, cz + 1.0, 2.0, 4)
        r.life("fireflies", cx, 1.0, cz, w / 3, 0.6, d / 3)
    r = older("garden", ["pot", "basket", "pot"], 8, "#e8a050", extra)
    # (no daisies: the garden is often under snow)
    for p in free_floor("garden", 40, 1.2)[33:36]:
        r.life("birds", p[0], p[1], p[2], 1.0, 1.0, 2)
    return r


ROOMS += [library, entrance_hall, dining_hall, observatory, potion_lab, greenhouse, garden]

# ======================================================================== checks
def check(r):
    """furniture must not sit on a way in, and the floor must stay one piece that reaches every door and thing"""
    j = json.load(open(GAME / f"model/wings/{r.id}.json"))
    g = j["grid"]
    cell, nx, nz = g["cell"], g["nx"], g["nz"]
    cells = list(g["levels"][0]["cells"])
    before = cells.count("1")

    def idx(x, z):
        i, k = round((x - g["x0"]) / cell), round((z - g["z0"]) / cell)
        return k * nx + i if 0 <= i < nx and 0 <= k < nz else None
    for (m, x, y, z, yaw, s, rad) in r.d["props"]:
        if rad > 0:
            for k in range(nz):
                for i in range(nx):
                    if math.hypot(g["x0"] + i * cell - x, g["z0"] + k * cell - z) <= rad:
                        cells[k * nx + i] = "0"
    for b in r.d["boxes"]:
        if b[9]:
            x, z, w, d = b[0], b[2], b[3], b[5]
            yaw = math.radians(b[8])
            for k in range(nz):
                for i in range(nx):
                    px, pz = g["x0"] + i * cell - x, g["z0"] + k * cell - z
                    qx = px * math.cos(yaw) - pz * math.sin(yaw)
                    qz = px * math.sin(yaw) + pz * math.cos(yaw)
                    if abs(qx) <= w / 2 + 0.22 and abs(qz) <= d / 2 + 0.22:
                        cells[k * nx + i] = "0"
    for c in r.d["cyls"]:
        if c[10]:
            for k in range(nz):
                for i in range(nx):
                    if math.hypot(g["x0"] + i * cell - c[0], g["z0"] + k * cell - c[2]) <= max(c[3], c[4]) + 0.2:
                        cells[k * nx + i] = "0"
    castle = json.load(open(GAME / "data/castle.json"))["rooms"].get(r.id, {})
    starts = [(j["spawn"]["x"], j["spawn"]["z"], "spawn")]
    for k, dd in castle.get("doors", {}).items():
        if dd.get("arrive"):
            starts.append((dd["arrive"][0], dd["arrive"][1], "door " + k))
    # where residents stand in this room (home, routine, visits): free floor too
    for rec in json.load(open(GAME / "data/residents.json"))["residents"]:
        alts = rec.get("alt") or []
        for a in ([rec] + (alts if isinstance(alts, list) else [alts])):
            if a.get("room") == r.id and a.get("spot"):
                starts.append((a["spot"][0], a["spot"][2], "resident " + rec["id"]))
    bad = []
    for (x, z, what) in starts:
        n = idx(x, z)
        if n is None or j["grid"]["levels"][0]["cells"][n] != "1":
            continue           # already not floor before the pass (the game finds the nearest floor)
        if cells[n] != "1":
            bad.append(f"{what} at {x:.2f},{z:.2f} is now under furniture")
    # coming in by a door you face a metre of open floor (castle_check.gd: "you face into the room")
    for k, dd in castle.get("doors", {}).items():
        a = dd.get("arrive")
        if not a or len(a) < 3:
            continue
        ahead = [idx(a[0] - math.sin(a[2]) * q * 0.1, a[1] - math.cos(a[2]) * q * 0.1) for q in range(1, 11)]
        orig = j["grid"]["levels"][0]["cells"]
        if all(n is not None and orig[n] == "1" for n in ahead) and not all(cells[n] == "1" for n in ahead):
            bad.append(f"door {k}: furniture stands in the metre you face coming in")
    # one piece: flood from the first way in, and compare with the room as it was (some rooms already have corners
    # behind furniture nobody reaches: only floor this pass cuts off counts)
    def flood(cs):
        seed = next((idx(x, z) for (x, z, _) in starts if idx(x, z) is not None and cs[idx(x, z)] == "1"), None)
        seen = set()
        todo = [seed] if seed is not None else []
        while todo:
            n = todo.pop()
            if n in seen or cs[n] != "1":
                continue
            seen.add(n)
            i, k = n % nx, n // nx
            for di, dk in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if 0 <= i + di < nx and 0 <= k + dk < nz:
                    todo.append((k + dk) * nx + i + di)
        return seen
    was = flood(list(g["levels"][0]["cells"]))
    seen = flood(cells)
    after = cells.count("1")
    lost = sum(1 for n in was if n not in seen and cells[n] == "1")      # still floor, but no longer reachable
    if lost > 0.03 * max(1, len(was)):
        bad.append(f"the floor is in pieces: {lost} cells cut off from the way in")
    for (x, z, what) in starts:
        n = idx(x, z)
        if n is not None and cells[n] == "1" and n not in seen:
            bad.append(f"{what} cannot be reached")
    return before, after, bad


def main():
    out = {"schema": 1, "rooms": {}}       # written fresh: a room taken out of ROOMS loses its layer
    failed = False
    for f in ROOMS:
        r = f()
        for m in r.d["mats"] + [[0, b[6]] for b in r.d["boxes"]] + [[0, c[6]] for c in r.d["cyls"]]:
            tex = m[1]
            assert tex in ("glow", "water", "plain", "cloth") or (TEXS / tex).is_dir(), f"{r.id}: no texture {tex}"
        before, after, bad = check(r)
        out["rooms"][r.id] = r.d
        print(f"{r.id:20s} {len(r.d['props']):3d} props {len(r.d['boxes']):4d} boxes {len(r.d['cyls']):3d} round {len(r.d['lights']):2d} lights "
              f"{len(r.d['life']):2d} life  floor {before} -> {after} cells")
        for b in bad:
            print("   PROBLEM:", b)
            failed = True
    OUT.write_text(json.dumps(out, separators=(",", ":")), encoding="utf-8")
    print("wrote", OUT.relative_to(ROOT))
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
