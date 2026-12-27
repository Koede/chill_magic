#!/usr/bin/env python3
"""Corvain, the coastal village: the corkscrew alley, its buildings, the courtyard and pavilion, the docks and Gull Rock Light.

Built to docs/art_direction_forest_corvain.md section 5 and docs/world_plan.md ("Corvain's look and layout"):
  - one alley wound clockwise (down and to the right) round a rocky knoll: 1.25 turns, centreline radius 12 m at the top gate
    growing to 26 m at the foot (19 m on average), about 150 m long, 20 m of drop, short flights of steps at the three quarter
    points, a landing about 6 m wide at each with one feature (a well and its crank, a stair up to a doorway, a bench).
  - the width between house fronts narrows each quarter: 4.0, 3.4, 3.0, 2.6 m; upper floors jetty out over it; gaps on the
    outer side only in the first quarter (three slots of sea and the roofs below); lanterns and washing lines double each
    quarter.
  - the inner side is built into the knoll, so the next loop up stands over its roofs; the outer side has its back to the drop.
  - the alley ends in a low arch under the inn's jetty, out into the courtyard (14 x 18 m), the open pavilion at its sea edge,
    Gull Rock Light 1.2 km straight ahead between the pavilion's front posts (hidden from everywhere before by the knoll). Left,
    a ramp down 6 m to the docks: the quay, three piers, boats, nets, the harbour master's hut, the shore steps at the far end.

Nothing here is a model file. The whole village is a list of primitives (boxes, cylinders, triangles) grouped by material and
by quarter, written to data/corvain_village.json; scripts/wing_corvain.gd builds the meshes when the room opens, paints walls, roofs,
paving and rock with shaders/style_surface.gdshader (plaster, timber, fish-scale, cobble, basalt), lays the sea, lights the
lamps nearest you, smokes the chimneys and sweeps the lighthouse beam. model/wings/corvain.glb holds the light anchors and the sea bed
(a few KB), so the village costs next to nothing against the model budget (art direction 5.6: at most 4 MB).

Also written: model/wings/corvain.json (the walking grid and heights, the things to use, lights and moods, as every wing),
scenes/wings/corvain.tscn, the room and its doors in data/castle.json, and data/corvain_sockets.json: named socket points
where the interactables, overheard conversations and crowd villagers go (ids are stable across re-runs).

    python3 scripts/godot/make_village.py

Metres: x east, z south, y up; origin the room's north-west corner."""
import json, math, pathlib, random, sys, base64, struct
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import make_simple_rooms as M

GAME = pathlib.Path(__file__).resolve().parents[2] / "godot/CircleRoom"
OUT = GAME / "model/wings"
RID = "corvain"
SIZE = 130.0
CELL = 0.25
CX, CZ = 50.0, 44.0              # the knoll's summit
TURN = 2.5 * math.pi             # 1.25 turns, from north round by east, south, west, north, to east again
R_TOP, R_FOOT = 12.0, 26.0
H_TOP, H_FOOT = 22.0, 2.0
FLIGHT = 0.85                    # each quarter point's flight of five steps
DOCK_Y = -4.0
SEA = -5.2
WIDTHS = [4.0, 3.4, 3.0, 2.6]    # between house fronts, by quarter
D_IN, D_OUT = 3.5, 3.5           # the depth of the house plots on the inner and the outer side
LIGHT_DIST = 1200.0
rng = random.Random(2207)


# per weather: fog / horizon, zenith, sun key strength, sky fill strength
WEATHER = {"rain_drizzle": ([0.58, 0.66, 0.72], [0.34, 0.42, 0.54], 4.5, 1.5),
           "rain_steady": ([0.43, 0.51, 0.59], [0.2, 0.27, 0.38], 2.6, 1.35),
           "rain_storm": ([0.36, 0.43, 0.52], [0.11, 0.16, 0.25], 2.6, 2.3),
           "rain_fog": ([0.68, 0.73, 0.76], [0.5, 0.57, 0.65], 2.2, 1.6)}


WEATHER_FOG = {"rain_drizzle": 0.006, "rain_steady": 0.008, "rain_storm": 0.01, "rain_fog": 0.045}


def weather(mo):
    fog, top, key, fill = WEATHER[mo["id"]]
    env = mo["env"]
    env["exposure"] = 1.0            # dim by colour, not by crushing the shadows: the courtyard went black in a storm
    env["fog"]["color"] = fog
    env["fog"]["density"] = WEATHER_FOG[mo["id"]]      # thinner than the garden's: the stacks off shore must still show
    env["sky"].update(uHor=fog, uTop=top, uSunCol=[0.62, 0.68, 0.76], uCloudLit=[min(1.0, c * 1.3) for c in fog],
                      uCloudDark=[c * 0.7 for c in top])
    mo["lights"]["n1"] = dict(mo["lights"]["n1"], color=[0.7, 0.8, 0.95], intensity=key)
    mo["lights"]["n5"] = dict(mo["lights"]["n5"], color=[0.62, 0.72, 0.9], intensity=fill, ground=[0.3, 0.3, 0.34])


def smooth(t):
    t = np.clip(t, 0.0, 1.0)
    return t * t * (3 - 2 * t)


def quarter(u):
    return min(3, int(u * 4))


def width(u):
    q = u * 4
    k = int(min(3, q))
    return WIDTHS[k]


def alley_r(u):
    return R_TOP + (R_FOOT - R_TOP) * u


FLIGHT_U = 1.5 / 150.0        # a flight is about 1.5 m of the way


def alley_h(u):
    """the alley's height: a steady ramp, and the three flights at the quarter points"""
    flights = sum(float(np.clip((u - q) / FLIGHT_U + 0.5, 0, 1)) for q in (0.25, 0.5, 0.75))
    return H_TOP - (H_TOP - H_FOOT - 3 * FLIGHT) * u - FLIGHT * flights


def alley_pt(u):
    a = TURN * u
    r = alley_r(u)
    return (CX + r * math.sin(a), CZ - r * math.cos(a))


def tangent(u):
    a = TURN * u
    return (math.cos(a), math.sin(a))


def outward(u):
    a = TURN * u
    return (math.sin(a), -math.cos(a))


LENGTH = sum(math.hypot(alley_pt((k + 1) / 2000)[0] - alley_pt(k / 2000)[0], alley_pt((k + 1) / 2000)[1] - alley_pt(k / 2000)[1]) for k in range(2000))
END = alley_pt(1.0)
TAN_END = tangent(1.0)                   # heading out of the arch: due south
OUT_END = outward(1.0)                   # east: the docks are on your left
COURT_HALF = (7.0, 9.0)                  # across (east-west) and along (north-south): 14 x 18 m
COURT = (END[0] + 2.5, END[1] + COURT_HALF[1] + 0.6)     # (a little east of the arch's axis, clear of the knoll)
PAV = (END[0], COURT[1] + COURT_HALF[1] - 3.3)      # on the arch's axis
DOCK_X0 = COURT[0] + COURT_HALF[0] + 10.0      # where the quay starts, east of the ramp
QUAY = (DOCK_X0, COURT[1] - 7.0, DOCK_X0 + 22.0, COURT[1] + 3.0)   # x0, z0, x1, z1 of the stone quay
GATE_LAND = (CX, CZ - R_TOP - 4.5)       # the top gate's landing, just outside the first loop
# Gull Rock Light: 1.2 km out, a little left of centre seen from the arch (left of south is east)
LIGHT = (PAV[0] + 70.0, COURT[1] + LIGHT_DIST)


# ---- the terrain: ledges round the knoll ---------------------------------------------------------------------------------
_vh = np.vectorize(alley_h)
_vw = np.vectorize(width)


R_POOL = 7.0          # the Lantern Well's tide pool: 14 m across, at the bottom of the shaft
POOL_Y = SEA - 1.6    # its floor, under the sea level (the sea plane fills it)
KERB = 0.6            # the stone kerb under the well rail, between the alley and the drop


NECK = ((50.0, 30.0), (44.0, -20.0), (36.0, -100.0))      # the only land: from the top gate north to the forest


def neck_dist(x, z):
    """(how far from the neck's middle line, how far north along it 0..1)"""
    best = np.full(np.shape(x), 1e9)
    along = np.zeros(np.shape(x))
    for k in range(len(NECK) - 1):
        (ax, az), (bx, bz) = NECK[k], NECK[k + 1]
        t = np.clip(((x - ax) * (bx - ax) + (z - az) * (bz - az)) / ((bx - ax) ** 2 + (bz - az) ** 2), 0, 1)
        d = np.hypot(x - ax - t * (bx - ax), z - az - t * (bz - az))
        along = np.where(d < best, (k + t) / (len(NECK) - 1), along)
        best = np.minimum(best, d)
    return best, along


def neck_height(x, z):
    """the ground outside the village: sea bed, except the neck, which starts level with the top gate and climbs into the
    forest's hill; its flanks are cliffs, ragged so the shore is not a ruled line"""
    d, along = neck_dist(x, z)
    ragged = 2.4 * np.sin(x * 0.23 + z * 0.11) + 1.7 * np.sin(z * 0.31 - x * 0.17)
    half = 11.0 + 16.0 * along + ragged
    top = H_TOP + 16.0 * smooth((along - 0.25) / 0.75) + 0.7 * np.sin(x * 0.19) * np.sin(z * 0.14)
    return (SEA - 3.0) + (top - (SEA - 3.0)) * smooth((half - d) / 7.0 + 0.5)


def hill(x, z):
    """The knoll, hollow (art direction C3, the Lantern Well): each loop of the alley sits on a level ledge; the first loop's
    inner side is the rim of the well, a funnel of wet rock dropping to the tide pool at sea level; between the two loops (the
    last quarter runs outside the first) the ground drops in a rock face; outside the last loop it falls into the sea
    on every side but the north, where a narrow wooded neck climbs back to the forest (no fields: a village on a headland)."""
    x = np.asarray(x, dtype=float)
    z = np.asarray(z, dtype=float)
    dx, dz = x - CX, z - CZ
    r = np.hypot(dx, dz)
    a = np.arctan2(dx, -dz) % (2 * np.pi)
    u0 = a / TURN
    u1r = (a + 2 * np.pi) / TURN
    has1 = u1r <= 1.0
    u1 = np.minimum(u1r, 1.0)
    r0, r1 = R_TOP + (R_FOOT - R_TOP) * u0, R_TOP + (R_FOOT - R_TOP) * u1
    h0, h1 = _vh(u0), _vh(u1)
    w0, w1 = _vw(u0), _vw(u1)
    rail0 = r0 - w0 / 2 - KERB
    out0 = r0 + w0 / 2 + D_OUT + 0.3
    in1 = r1 - w1 / 2 - D_IN - 0.3
    out_last = np.where(has1, r1 + w1 / 2 + D_OUT + 0.3, out0)
    h_last = np.where(has1, h1, h0)
    t = np.clip((r - R_POOL) / np.maximum(rail0 - R_POOL, 1.0), 0, 1)
    h_well = np.where(r < R_POOL, POOL_Y, POOL_Y + (h0 - 0.5 - POOL_Y) * t ** 3)
    h_well = np.where(r >= rail0, h0 - 0.12, h_well)
    mid = (out0 + in1) / 2
    h_between = h0 + (h1 - h0) * smooth((r - mid) / 1.2 + 0.5)
    low = neck_height(x, z)
    h_out = h_last + (low - h_last) * smooth((r - out_last) / 6.0)
    on_ledge0 = (r >= rail0) & (r <= np.where(has1, mid, out_last))
    on_ledge1 = has1 & (r > mid) & (r <= out_last)
    h = np.where(r < rail0 + KERB, h_well, h_out)
    h = np.where(on_ledge0 & (r >= rail0 + KERB), np.where(has1 & (r > out0), h_between, h0), h)
    h = np.where(on_ledge1, np.where(r < in1, h_between, h1), h)
    return h


def u_at(x, z, near_u):
    """the alley's u at the angle of (x, z), on the loop nearest near_u"""
    a = math.atan2(x - CX, -(z - CZ)) % (2 * math.pi)
    cands = [(a + 2 * math.pi * k) / TURN for k in (0, 1)]
    return min(cands, key=lambda c: abs(c - near_u))


PADS = []        # ((cx, cz, half x, half z, feather), height or (h0, h1), axis of the ramp): level ground laid over the hill


def ground(x, z):
    x = np.asarray(x, dtype=float)
    z = np.asarray(z, dtype=float)
    h = hill(x, z)
    for (p, hh, axis) in PADS:
        cx, cz, hx, hz, f = p
        d = np.maximum(np.abs(x - cx) - hx, np.abs(z - cz) - hz)
        w = 1 - smooth(d / f)
        if isinstance(hh, tuple):
            t = np.clip(((x - cx) / (2 * hx) if axis == "x" else (z - cz) / (2 * hz)) + 0.5, 0, 1)
            hh = hh[0] + (hh[1] - hh[0]) * t
        h = h * (1 - w) + hh * w
    return h


def gy(x, z):
    return float(ground(float(x), float(z)))


# the courtyard, the ramp to the docks, the quay, the top gate's landing
PADS.append(((COURT[0], COURT[1], COURT_HALF[0], COURT_HALF[1], 2.0), H_FOOT, None))
PADS.append(((END[0], END[1] + 0.3, 1.6, 0.9, 0.8), H_FOOT, None))
RAMP = (COURT[0] + COURT_HALF[0] - 0.2, COURT[1] - 5.0, DOCK_X0 + 0.2, COURT[1] - 1.8)        # x0, z0, x1, z1: falls 6 m west to east
PADS.append((((RAMP[0] + RAMP[2]) / 2, (RAMP[1] + RAMP[3]) / 2, (RAMP[2] - RAMP[0]) / 2, (RAMP[3] - RAMP[1]) / 2, 1.0), (H_FOOT, DOCK_Y), "x"))
PADS.append((((QUAY[0] + QUAY[2]) / 2, (QUAY[1] + QUAY[3]) / 2, (QUAY[2] - QUAY[0]) / 2, (QUAY[3] - QUAY[1]) / 2, 0.05), DOCK_Y, None))
PADS.append(((GATE_LAND[0], GATE_LAND[1], 4.0, 2.6, 1.5), H_TOP, None))
PIERS = [(QUAY[0] + 4.0, 12.0), (QUAY[0] + 11.0, 15.0), (QUAY[0] + 18.0, 11.0)]      # each pier's x and its length south into the bay


LANDING_U = (0.25, 0.5, 0.75)
DECK_ALONG, DECK_JUT = 3.0, 3.2        # each landing: 6 m along the rail, jutting 3.2 m out over the well


def deck(lu):
    """the landing deck after the flight at quarter point lu: its frame (x along the alley, +z back toward the alley)"""
    uc = lu + FLIGHT_U + 3.2 / (alley_r(lu) * TURN)
    px, pz = alley_pt(uc)
    n = outward(uc)
    w = width(uc)
    cx, cz = px - n[0] * (w / 2 + KERB + DECK_JUT / 2), pz - n[1] * (w / 2 + KERB + DECK_JUT / 2)
    return uc, cx, cz, n


DECKS = [deck(lu) for lu in LANDING_U]


def walk_height(x, z):
    h = ground(x, z)
    for (uc, cx, cz, n) in DECKS:
        t = (-n[1], n[0])
        along = (x - cx) * t[0] + (z - cz) * t[1]
        across = (x - cx) * n[0] + (z - cz) * n[1]
        on = (np.abs(along) <= DECK_ALONG) & (np.abs(across) <= DECK_JUT / 2 + KERB + 0.05)
        if np.any(on):
            du = along / (alley_r(uc) * TURN)
            h = np.where(on, _vh(np.clip(uc + du, 0, 1)), h)
    for (px, ln) in PIERS:
        on = (np.abs(x - px) <= 1.0) & (z >= QUAY[3] - 0.2) & (z <= QUAY[3] + ln)
        h = np.where(on, DOCK_Y + 0.05, h)
    return h


# ---- primitives ----------------------------------------------------------------------------------------------------------

def hexc(h):
    h = h.lstrip("#")
    return [round(int(h[i:i + 2], 16) / 255, 4) for i in (0, 2, 4)]


class Frame:
    """A local frame: x along, z toward the front, y up; origin (cx, y0, cz) in the room; an optional lean (radians, about z)."""
    def __init__(self, cx, cz, y0, front, lean=0.0, tilt=0.0):
        n = math.hypot(*front)
        self.fz = (front[0] / n, front[1] / n)
        self.fx = (self.fz[1], -self.fz[0])
        self.o = (cx, y0, cz)
        self.lean = lean          # sideways, about the front axis
        self.tilt = tilt          # toward the front (the alley)

    def _l(self, x, y, z):
        if self.lean:
            c, s = math.cos(self.lean), math.sin(self.lean)
            x, y = x * c - y * s, x * s + y * c
        if self.tilt:
            c, s = math.cos(self.tilt), math.sin(self.tilt)
            y, z = y * c - z * s, y * s + z * c
        return x, y, z

    def p(self, x, y, z):
        x, y, z = self._l(x, y, z)
        return (self.o[0] + self.fx[0] * x + self.fz[0] * z, self.o[1] + y, self.o[2] + self.fx[1] * x + self.fz[1] * z)

    def d(self, x, y, z):
        x, y, z = self._l(x, y, z)
        return (self.fx[0] * x + self.fz[0] * z, y, self.fx[1] * x + self.fz[1] * z)


WORLD = Frame(0, 0, 0, (0, 1))


def rotx(a):
    c, s = math.cos(a), math.sin(a)
    return ((1, 0, 0), (0, c, -s), (0, s, c))


def roty(a):
    c, s = math.cos(a), math.sin(a)
    return ((c, 0, s), (0, 1, 0), (-s, 0, c))


def rotz(a):
    c, s = math.cos(a), math.sin(a)
    return ((c, -s, 0), (s, c, 0), (0, 0, 1))


def mv(R, v):
    return tuple(R[i][0] * v[0] + R[i][1] * v[1] + R[i][2] * v[2] for i in range(3))


MATS = {}        # name -> {grain, rgb, rough, emit?, moss?, scale?, ...}: painted surfaces (style_surface.gdshader) and plain ones


def mat(name, grain, rgb, rough=0.85, **more):
    if name not in MATS:
        d = {"grain": grain, "rgb": hexc(rgb) if isinstance(rgb, str) else rgb, "rough": rough}
        d.update(more)
        MATS[name] = d
    return name


class Prims:
    """Boxes [centre xyz, half-axis x xyz, half-axis y xyz, half-axis z xyz], cylinders [x, y, z, r, r_top, h, sides, turn] and
    triangles [9 floats], all by (group, material)."""
    def __init__(self):
        self.g = {}

    def _k(self, grp, m):
        return self.g.setdefault((grp, m), {"box": [], "cyl": [], "tri": []})

    def box(self, grp, m, F, c, size, R=None):
        hx, hy, hz = size[0] / 2, size[1] / 2, size[2] / 2
        axes = [(hx, 0, 0), (0, hy, 0), (0, 0, hz)]
        if R:
            axes = [mv(R, a) for a in axes]
        out = list(F.p(*c))
        for a in axes:
            out += list(F.d(*a))
        self._k(grp, m)["box"].append([round(v, 3) for v in out])

    def cyl(self, grp, m, F, c, r, h, sides=10, r_top=None):
        rt = r if r_top is None else r_top
        p = F.p(*c)
        turn = math.atan2(F.fx[1], F.fx[0])
        self._k(grp, m)["cyl"].append([round(p[0], 3), round(p[1], 3), round(p[2], 3), round(r, 3), round(rt, 3), round(h, 3), sides, round(turn, 3)])

    def tri(self, grp, m, F, pts, both=True):
        P = [F.p(*q) for q in pts]
        lst = self._k(grp, m)["tri"]
        for k in range(1, len(P) - 1):
            lst.append([round(v, 3) for q in (P[0], P[k], P[k + 1]) for v in q])
            if both:
                lst.append([round(v, 3) for q in (P[0], P[k + 1], P[k]) for v in q])


def b64(rows):
    flat = [float(v) for row in rows for v in row]
    return base64.b64encode(struct.pack("<%df" % len(flat), *flat)).decode()


# ---- the materials (art direction 2.2 and 5.4) ---------------------------------------------------------------------------
PLASTERS = ["#E6DCC6", "#C9A86A", "#C8998D"]           # lime-wash, ochre wash, shell rose
for i, c in enumerate(PLASTERS):
    mat("plaster%d" % i, "plaster", c, 0.95)
mat("timber", "timber", "#231C17", 0.85, stain=0.4)      # ship-bone: salvaged hull timber, tar-black (C2)
mat("oak", "timber", "#A98857", 0.6)
mat("stone", "ashlar", "#7E7A70", 0.95, moss=0.35)
mat("basalt", "rock", "#2F3134", 0.95, moss=0.25)
mat("cobble", "flags", "#5E5A54", 0.9, scale=0.45, wet=0.25)
mat("slate", "scales", "#3B4046", 0.7, moss=0.6)
mat("cedar", "scales", "#8A6A4E", 0.8, moss=0.6)
mat("iron", "none", "#2A2622", 0.5)
mat("brass", "none", "#B08A38", 0.35, metal=0.7)
mat("window", "glow", "#FFB65C", 0.4, emit=[1.0, 0.66, 0.3], lamp="window")
mat("window_dark", "none", "#2C3238", 0.2)
mat("lantern", "glow", "#FFB65C", 0.4, emit=[1.0, 0.7, 0.36], lamp="lantern")
mat("bell", "none", "#C8D8D0", 0.1, emit=[0.16, 0.12, 0.06], lamp="bell", alpha=0.55)
mat("jelly", "glow", "#FFB65C", 0.4, emit=[1.0, 0.62, 0.28], lamp="lantern", drift=True)
mat("bone", "stone", "#E2D6BE", 0.9, moss=0.15)
mat("linen", "none", "#E8E0CC", 0.95)
mat("wash_a", "none", "#7FA39A", 0.95)
mat("wash_b", "none", "#B98A3C", 0.95)
mat("leaf", "none", "#4F6238", 0.95)
mat("needle", "none", "#3A5236", 0.95)
mat("bark", "none", "#4E3F35", 0.95)
mat("planks", "boards", "#8A7458", 0.9)
mat("pile", "timber", "#3A2E26", 0.9)
mat("net", "none", "#8A7A5A", 0.95)
mat("canvas", "none", "#D8C8A8", 0.95)
mat("rope", "none", "#B09868", 0.95)
mat("far_rock", "none", "#3A4448", 1.0, fogless=True)
for k_, c_ in enumerate(("#3E5250", "#607579", "#8A9DA8")):      # the mountains across the water: the aerial haze is painted in
    mat("far_ridge%d" % k_, "none", c_, 1.0, fogless=True)
mat("far_white", "none", "#E8E4DA", 0.8, fogless=True)
mat("far_red", "none", "#9A3A32", 0.8, fogless=True)
mat("far_lamp", "glow", "#FFE6B0", 0.3, emit=[1.0, 0.9, 0.62], fogless=True, lamp="light")
ACCENTS = {"teal": "#2F6470", "oxblood": "#5A2F2A", "honey": "#A98857", "mustard": "#B98A3C", "seaglass": "#7FA39A"}
for k, c in ACCENTS.items():
    mat("accent_" + k, "none", c, 0.6)
FLOWERS = ["#E8648A", "#F2C84A", "#F0F0F0", "#B88AE0", "#F08A4A"]
for i, c in enumerate(FLOWERS):
    mat("flower%d" % i, "none", c, 0.7)
BOATS = ["boat_a", "boat_b", "boat_c", "boat_d"]
for n_, c in zip(BOATS, ["#46628a", "#A84A3A", "#E8E0D0", "#3F7F5A"]):
    mat(n_, "none", c, 0.6)


def grp_of(u, detail=False):
    return ("det_q%d" if detail else "mass_q%d") % quarter(u)


def yaw_of(front):
    """Godot yaw that turns +z to face along front (x, z)"""
    return math.atan2(front[0], front[1])


# ---- the buildings -------------------------------------------------------------------------------------------------------

FH = 2.55          # a storey


class Village:
    def __init__(self):
        self.p = Prims()
        self.solids = []          # oriented rects: (cx, cz, half along, half deep, front x, front z)
        self.circles = []
        self.signs = []
        self.chimneys = []
        self.lamps = []
        self.sockets = []
        self.houses = []
        self.ix = []
        self.lines = []
        self.windows_lit = 0
        self.windows_dark = 0

    def socket(self, kind, pos, yaw=0.0, **more):
        n = sum(1 for s in self.sockets if s["kind"] == kind)
        s = {"id": "%s_%02d" % (kind, n), "kind": kind, "pos": [round(float(c), 2) for c in pos], "yaw": round(yaw, 3)}
        s.update(more)
        self.sockets.append(s)
        return s

    def lantern(self, grp, F, x, y, z, wall=True):
        """a jelly lantern (C4): a glass bell in a brass and iron cage, a slow amber jellyfish of light drifting inside"""
        P = self.p
        if wall:
            P.box(grp, "iron", F, (x, y + 0.3, z - 0.16), (0.04, 0.04, 0.34))
            P.box(grp, "iron", F, (x, y + 0.12, z - 0.3), (0.03, 0.4, 0.03), rotx(math.radians(40)))
        P.cyl(grp, "iron", F, (x, y + 0.2, z), 0.04, 0.1, sides=6)
        P.cyl(grp, "brass", F, (x, y + 0.13, z), 0.15, 0.07, sides=8, r_top=0.06)
        P.cyl(grp, "bell", F, (x, y - 0.2, z), 0.14, 0.34, sides=8, r_top=0.11)
        P.cyl(grp, "jelly", F, (x, y - 0.02, z), 0.075, 0.09, sides=6, r_top=0.025)
        P.cyl(grp, "jelly", F, (x, y - 0.13, z), 0.03, 0.12, sides=4, r_top=0.005)
        P.cyl(grp, "brass", F, (x, y - 0.22, z), 0.15, 0.03, sides=8)
        for k in range(4):
            a = math.pi / 2 * k + math.pi / 4
            P.box(grp, "iron", F, (x + 0.14 * math.cos(a), y - 0.04, z + 0.14 * math.sin(a)), (0.015, 0.36, 0.015))
        self.lamps.append([round(c, 2) for c in F.p(x, y - 0.05, z)])

    def rail(self, grp, F, x0, x1, z, y=0.0):
        """the one rail kit: 12 cm tarred posts, honey oak top rail 14 cm wide, turned balusters every 30 cm, 0.95 m high, along x at z"""
        P = self.p
        L = x1 - x0
        P.box(grp, "oak", F, ((x0 + x1) / 2, y + 0.93, z), (L + 0.1, 0.07, 0.14))
        P.box(grp, "timber", F, ((x0 + x1) / 2, y + 0.12, z), (L, 0.06, 0.08))
        n = max(1, int(L / 0.3))
        for i in range(n + 1):
            xx = x0 + L * i / n
            if i == 0 or i == n or i % 6 == 0:
                P.box(grp, "timber", F, (xx, y + 0.48, z), (0.12, 0.96, 0.12))
            else:
                P.cyl(grp, "oak", F, (xx, y + 0.15, z), 0.028, 0.75, sides=6)


SEED = 2207       # art direction 8: corvain = 2207; each building also draws from its own sub-seed, its id


def mid(r, a, b):
    """a draw between a and b leaning to the middle (the mean of two uniforms): most come out sensible, the extremes still turn up"""
    return a + (b - a) * (r.random() + r.random()) / 2


WALLS = {"lime": "#E6DCC6", "ochre": "#C9A86A", "rose": "#C8998D", "seaglass": "#B9CFC5", "timber": "#7A6A58"}
ROOFS = {"slate": ("#3B4046", 0.55, 0.0), "cedar": ("#8A6A4E", 0.5, 0.0), "mossy": ("#41473F", 1.0, 0.0), "copper": ("#5F8A78", 0.12, 0.35)}
SCALE_SHAPES = 4          # round, pointed, hexagon, square-diamond (style_surface.gdshader grain 29); 4 = two shapes in alternate rows


def wall_mat(kind, shade):
    """a wall colour with its own value shift (shade 0..4 = -10 .. +10 percent) and patchy repaints (the shader's stain)"""
    name = "wall_%s_%d" % (kind, shade)
    if name not in MATS:
        rgb = [round(min(1.0, c * (0.9 + 0.05 * shade)), 4) for c in hexc(WALLS[kind])]
        if kind == "timber":
            mat(name, "boards", rgb, 0.9, flip=1.0)
        else:
            mat(name, "plaster", rgb, 0.95, stain=0.35)
    return name


def roof_mat(kind, shape):
    name = "roof_%s_%d" % (kind, shape)
    if name not in MATS:
        c, moss, metal = ROOFS[kind]
        mat(name, "scales", c, 0.55 if kind == "copper" else 0.75, moss=moss, shape=shape, metal=metal)
    return name


def pick_roof(r):
    x = r.random()
    return "slate" if x < 0.45 else ("cedar" if x < 0.75 else ("mossy" if x < 0.9 else "copper"))


def pick_shape(r):
    return 4 if r.random() < 1 / 6 else r.randrange(SCALE_SHAPES)


mat("glass", "none", "#B8D8C8", 0.15, emit=[0.10, 0.14, 0.12])
mat("terracotta", "none", "#B5653F", 0.9)
mat("hull", "boards", "#3A3430", 0.85, flip=1.0)
for k, c in (("oxblood", "#5A2F2A"), ("teal", "#2F6470"), ("mustard", "#B98A3C"), ("cream", "#E8DFC8"), ("ink", "#22303A")):
    mat("mural_" + k, "none", c, 0.8)

# the wildcards (art direction 8.2): chance per building, at most one each
WILDCARDS = [("turret", 1 / 6), ("bridge", 1 / 10), ("crooked", 1 / 8), ("ship", 1 / 12), ("garden", 1 / 10), ("mural", 1 / 9),
             ("narrow", 1 / 14), ("stair", 1 / 5)]


def poly(P, grp, m, F, centre, outline, x=0.0, both=True):
    """a flat shape in F's y-z plane at x (signs, portholes, murals): a fan from its centre, so star-shaped outlines only"""
    pts = [(x, centre[0], centre[1])] + [(x, y, z) for (y, z) in outline] + [(x, outline[0][0], outline[0][1])]
    P.tri(grp, m, F, pts, both=both)


def ellipse(cy, cz, ay, az, n=14, a0=0.0, a1=2 * math.pi):
    return [(cy + ay * math.sin(a0 + (a1 - a0) * k / n), cz + az * math.cos(a0 + (a1 - a0) * k / n)) for k in range(n + (0 if a1 - a0 >= 2 * math.pi - 1e-6 else 1))]


def facade_plan(r, w, fl, opt):
    """what goes across one floor's front: [(x, width, kind)], kind door / win / brace / bay. 1 to 4 windows of 0.5 to 1.4 m,
    spread unevenly; leftover wall over 0.9 m gets a timber brace (art direction 8.2 windows)"""
    items = []
    if fl == 0:
        items.append(["door", mid(r, 0.78, 1.0)])
        if opt.get("shop"):
            items.append(["bay", None])
    if fl == 1 and opt.get("wild") == "stair":
        items.append(["door", 0.8])
    room = w - 0.5
    want = r.randint(1, 4)
    wins = []
    for _ in range(want):
        wins.append(mid(r, 0.5, 1.4) * (0.75 if opt.get("ship") else 1.0))
    used = sum(x[1] or 0 for x in items)
    while wins and used + sum(wins) + 0.4 * (len(wins) + len(items)) > room:
        wins.sort()
        if wins[-1] > 0.6:
            wins[-1] = max(0.5, wins[-1] - 0.25)
        else:
            wins.pop()
    items += [["win", ww] for ww in wins]
    if opt.get("shop") and fl == 0:
        bay_w = max(1.2, room - used - 0.4 * len(items) - sum(wins))
        for it in items:
            if it[0] == "bay":
                it[1] = bay_w
        items = [it for it in items if it[0] != "win"] if bay_w < 1.6 else items
    r.shuffle(items)
    if fl == 0 and opt.get("door_first") is not None:          # the door at the end nearest the stair, or the middle for the inn
        items.sort(key=lambda it: 0 if it[0] == "door" else 1)
        if opt["door_first"] > 0:
            items.reverse()
    total = sum(it[1] for it in items)
    gaps = [r.random() + 0.3 for _ in range(len(items) + 1)]
    slack = max(0.0, w - 0.4 - total)
    gs = sum(gaps)
    x = -w / 2 + 0.2
    out = []
    for k, (kind, ww) in enumerate(items):
        x += slack * gaps[k] / gs
        out.append((x + ww / 2, ww, kind))
        x += ww
        if opt.get("braces") and k < len(items) - 1 and slack * gaps[k + 1] / gs > 0.9:
            out.append((x + slack * gaps[k + 1] / gs / 2, slack * gaps[k + 1] / gs - 0.3, "brace"))
    return out


def window(V, P, g, gd, F, bx, wy, ww, wh, zf, opt, r):
    lit = r.random() >= 0.2               # one window in five stays dark
    V.windows_lit += lit
    V.windows_dark += not lit
    gm = "window" if lit else "window_dark"
    P.box(g, gm, F, (bx, wy, zf + 0.03), (ww, wh, 0.05))
    if opt.get("round"):                  # a round top: the glass and its frame stepped up into an arch
        for k, f in enumerate((0.86, 0.62, 0.3)):
            P.box(g, gm, F, (bx, wy + wh / 2 + 0.05 + 0.09 * k, zf + 0.03), (ww * f, 0.1, 0.05))
            P.box(gd, "timber", F, (bx, wy + wh / 2 + 0.1 + 0.09 * k, zf + 0.08), (ww * f + 0.12, 0.06, 0.06))
    if opt.get("leaded"):                 # leaded diamond panes: a cross in each of four panes
        ang = math.atan2(wh / 2, ww / 2)
        L = math.hypot(ww / 2, wh / 2) * 0.98
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sg in (-1, 1):
                    P.box(gd, "iron", F, (bx + sx * ww / 4, wy + sy * wh / 4, zf + 0.065), (L, 0.018, 0.012), rotz(sg * ang))
    else:
        P.box(gd, "timber", F, (bx, wy, zf + 0.07), (0.05, wh, 0.05))
        P.box(gd, "timber", F, (bx, wy + wh * 0.12, zf + 0.07), (ww, 0.05, 0.05))
    if not opt.get("round"):
        P.box(gd, "timber", F, (bx, wy + wh / 2 + 0.07, zf + 0.09), (ww + 0.24, 0.13, 0.15))
    P.box(gd, "timber", F, (bx, wy - wh / 2 - 0.05, zf + 0.1), (ww + 0.28, 0.1, 0.2))
    if opt["shutters"] and ww < 1.1:
        for sx in (-1, 1):
            P.box(gd, "accent_" + opt["accent"] if opt["accent_on"] == "shutters" else "oak", F, (bx + sx * (ww / 2 + 0.16), wy, zf + 0.06), (0.28, wh, 0.04))
    box = False
    if opt["boxes"] > 0 and r.random() < 0.6:
        opt["boxes"] -= 1
        box = True
        P.box(gd, "timber", F, (bx, wy - wh / 2 - 0.22, zf + 0.2), (ww + 0.2, 0.18, 0.24))
        P.box(gd, "leaf", F, (bx, wy - wh / 2 - 0.09, zf + 0.2), (ww + 0.1, 0.1, 0.18))
        fc = "flower%d" % r.randrange(len(FLOWERS))       # one flower colour per box
        for k in range(max(2, int(ww / 0.22))):
            P.box(gd, fc, F, (bx - ww / 2 + 0.1 + k * 0.22, wy - wh / 2 - 0.02 + r.uniform(-0.02, 0.05), zf + 0.2 + r.uniform(-0.05, 0.05)), (0.12, 0.1, 0.12), roty(k))
    return F.p(bx, wy, zf + 0.15), lit, box


def porthole(P, g, gd, F, bx, wy, zf, rad=0.28):
    poly(P, gd, "brass", F, (wy, zf + 0.06), [(y, z) for (y, z) in ellipse(wy, 0, rad, rad, 12)], x=0) if False else None
    ring = [(wy + rad * math.sin(2 * math.pi * k / 12), bx + rad * math.cos(2 * math.pi * k / 12)) for k in range(12)]
    glass = [(wy + rad * 0.72 * math.sin(2 * math.pi * k / 12), bx + rad * 0.72 * math.cos(2 * math.pi * k / 12)) for k in range(12)]
    Fz = Frame(*F.p(0, 0, zf + 0.06)[0::2], F.o[1], (F.fx[0], F.fx[1]))     # a frame whose y-z plane is the front
    Fz = FrontPlane(F, zf)
    poly(P, gd, "brass", Fz, (wy, bx), ring, x=0.0)
    poly(P, g, "window", Fz, (wy, bx), glass, x=0.015)


class FrontPlane(Frame):
    """F's front face as a plane: local x out of the wall, y up, z along the front (so poly() draws on the front)"""
    def __init__(self, F, zf):
        self.F, self.zf = F, zf
        self.o = F.o
        self.fx, self.fz = F.fx, F.fz
        self.lean = 0.0
        self.tilt = 0.0

    def p(self, x, y, z):
        return self.F.p(z, y, self.zf + x)

    def d(self, x, y, z):
        return self.F.d(z, y, x)


class SidePlane(Frame):
    """F's gable end at x = sx * xg as a plane: local x outward, y up, z along F's depth axis"""
    def __init__(self, F, xg, sx):
        self.F, self.xg, self.sx = F, xg, sx
        self.o, self.fx, self.fz = F.o, F.fx, F.fz
        self.lean = self.tilt = 0.0

    def p(self, x, y, z):
        return self.F.p(self.sx * (self.xg + x), y, z)

    def d(self, x, y, z):
        return self.F.d(self.sx * x, y, z)


def dress_footing(V, F, u, w, d, base, g, gd):
    """the rock under a tall house is lived in (art 5.2: from the courtyard you look back at the stack): on its back face,
    cellar rooms with their own windows, a timber gallery here and there, a bay with a little roof, a lantern.
    Its own dice, so the village above is not reshuffled."""
    P = V.p
    q = random.Random(int(u * 100003) + int(w * 1009))
    back = -d - 0.2
    y = -q.uniform(2.3, 3.1)
    while y > -base + 1.4:
        cols = 2 if w > 3.4 else 1
        for c in range(cols):
            if q.random() < 0.3:
                continue
            x = (c - (cols - 1) / 2) * w * 0.46 + q.uniform(-0.3, 0.3)
            if q.random() < 0.22:        # a bay that leans out over the drop on two struts
                P.box(g, wall_mat(q.choice(["lime", "rose", "ochre", "seaglass"]), q.randrange(5)), F, (x, y, back - 0.35), (1.5, 1.5, 0.7))
                P.box(g, roof_mat(q.choice(["slate", "mossy", "cedar"]), q.randrange(5)), F, (x, y + 0.92, back - 0.45), (1.8, 0.1, 1.05), rotx(math.radians(-26)))
                for sx in (-0.6, 0.6):
                    P.box(gd, "timber", F, (x + sx, y - 1.05, back - 0.28), (0.1, 0.1, 0.95), rotx(math.radians(48)))
                z = back - 0.72
            else:
                z = back - 0.03
            lit = "window" if q.random() < 0.7 else "window_dark"
            P.box(g, lit, F, (x, y + 0.05, z), (0.6, 0.8, 0.05))
            P.box(gd, "timber", F, (x, y + 0.05, z - 0.03), (0.05, 0.8, 0.03))
            for yy, ww in ((0.5, 0.78), (-0.42, 0.86)):
                P.box(gd, "timber", F, (x, y + yy, z - 0.05), (ww, 0.09, 0.14))
        if q.random() < 0.4:             # a gallery along the rock
            P.box(g, "timber", F, (0, y - 0.72, back - 0.3), (w * q.uniform(0.6, 1.0), 0.12, 0.62))
            P.box(gd, "oak", F, (0, y - 0.2, back - 0.58), (w * 0.6, 0.07, 0.07))
            for sx in (-0.28, 0.0, 0.28):
                P.box(gd, "oak", F, (sx * w, y - 0.45, back - 0.58), (0.06, 0.5, 0.06))
            if q.random() < 0.6:
                V.lantern(gd, F, q.uniform(-0.3, 0.3) * w, y + 0.55, back - 0.35, wall=False)
        y -= q.uniform(2.5, 3.2)


def build_house(V, F, u, w, d, opt, r):
    """A tavern-house on frame F (origin at the front's middle, floor height; +z toward the alley; it runs back to z = -d).
    Everything about it was drawn from its own seed (opt): storey height, floors and a loft, jetties, walls, windows, roof pitch,
    sag and flare, roof colour and scale shape, chimneys, props and at most one wildcard. Returns the facts the sockets need."""
    P = V.p
    g, gd = opt.get("grp") or grp_of(u), opt.get("grpd") or grp_of(u, True)
    pl = opt["wall"]
    acc = "accent_" + opt["accent"]
    base = opt["base"]
    fh = opt["fh"]
    floors = opt["floors"]
    jets = opt["jets"]
    wild = opt.get("wild")
    if base > 2.6:           # a tall footing is the knoll's own rock, dressed only where the house meets it
        P.box(g, "basalt", F, (0, -base / 2 - 0.3, -d / 2), (w + 0.5, base - 0.6, d + 0.4))
        P.box(g, "stone", F, (0, -0.35, -d / 2), (w + 0.2, 1.1, d + 0.2))
        dress_footing(V, F, u, w, d, base, g, gd)
    else:
        P.box(g, "stone", F, (0, -base / 2 + 0.1, -d / 2), (w + 0.2, base + 0.2, d + 0.2))
    y = 0.0
    info = {"windows": [], "floors": floors, "fh": fh, "boxes": [], "doors": []}
    for fl in range(floors):
        zf = jets[fl]
        dd = d + zf
        P.box(g, pl, F, (0, y + fh / 2, zf - dd / 2), (w, fh, dd))
        for sx in (-1, 1):
            P.box(g, "timber", F, (sx * (w / 2 - 0.1), y + fh / 2, zf + 0.02), (0.22 if fl else 0.25, fh, 0.24))
        P.box(g, "timber", F, (0, y + fh - 0.12, zf + 0.04), (w + 0.04, 0.24, 0.26))
        P.box(g, "timber", F, (0, y + 0.1, zf + 0.03), (w, 0.2, 0.22))
        if wild == "ship":          # an old hull for a wall: curved ribs over the planking
            for k in range(3):
                a = (k - 1) * 0.5
                P.box(gd, "timber", F, (w * 0.3 * (k - 1), y + fh / 2, zf + 0.1 + 0.08 * math.cos(a)), (0.12, fh * 0.9, 0.1), rotx(0.12 * (k - 1)))
        if fl > 0 and zf - jets[fl - 1] > 0.02:      # jetty brackets under the overhang
            jo = zf - jets[fl - 1]
            nbk = max(2, int(w / 1.1)) + 1
            for i in range(nbk):
                bx = -w / 2 + 0.12 + i * (w - 0.24) / (nbk - 1)
                P.box(gd, "timber", F, (bx, y - 0.22, zf - jo / 2 - 0.05), (0.16, 0.16, jo + 0.4), rotx(math.radians(-38)))
        plan = opt["plans"][fl]
        for (bx, ww, kind) in plan:
            if kind == "door":
                dy = y + (0.0 if fl == 0 else 0.0)
                P.box(g, acc if opt["accent_on"] == "door" else "oak", F, (bx, dy + 1.03, zf + 0.06), (ww, 2.0, 0.08))
                P.box(gd, "brass", F, (bx + ww / 2 - 0.15, dy + 1.0, zf + 0.12), (0.06, 0.06, 0.06))
                P.box(gd, "timber", F, (bx, dy + 2.13, zf + 0.06), (ww + 0.3, 0.16, 0.2))
                if fl == 0:
                    P.box(gd, "stone", F, (bx, 0.06, zf + 0.3), (ww + 0.35, 0.14, 0.4))
                    if wild == "ship":     # the figurehead over the door
                        P.box(gd, "oak", F, (bx, 2.55, zf + 0.45), (0.28, 0.6, 0.22), rotx(-0.6))
                        P.cyl(gd, "oak", F, (bx, 2.8, zf + 0.62), 0.12, 0.22, sides=8)
                        P.box(gd, "mural_teal", F, (bx, 2.3, zf + 0.25), (0.34, 0.12, 0.3), rotx(-0.5))
                side = 1 if bx < w / 2 - ww - 0.4 else -1
                V.lantern(gd, F, bx + side * (ww / 2 + 0.22), dy + 1.95, zf + 0.28)
                info["doors"].append(F.p(bx, dy, zf + 0.9))
                if fl == 0:
                    info["door"] = F.p(bx, 0, zf + 0.9)
                    info["door_x"] = bx
            elif kind == "bay":
                cx = bx
                bw = ww
                P.box(g, "window", F, (cx, 1.35, 0.25), (bw - 0.16, 1.3, 0.4))
                P.box(gd, "oak", F, (cx, 0.55, 0.27), (bw, 0.3, 0.5))
                P.box(gd, "oak", F, (cx, 2.06, 0.27), (bw, 0.14, 0.5))
                nm = max(2, int(bw / opt.get("pane", 0.36)))
                for k in range(nm + 1):
                    P.box(gd, "timber", F, (cx - bw / 2 + 0.08 + k * (bw - 0.16) / nm, 1.35, 0.46), (0.04, 1.3, 0.04))
                P.box(gd, "timber", F, (cx, 1.75, 0.46), (bw - 0.16, 0.04, 0.04))
                P.box(g, opt["roof_mat"], F, (cx, 2.3, 0.35), (bw + 0.3, 0.06, 0.8), rotx(math.radians(28)))
                info["bay"] = F.p(cx, 1.35, 0.6)
                info["bay_x"] = cx
                V.windows_lit += 1
            elif kind == "brace":
                for sgn in (-1, 1):
                    P.box(gd, "timber", F, (bx, y + fh / 2, zf + 0.05), (0.1, math.hypot(ww, fh - 0.3), 0.07), rotz(sgn * math.atan2(ww, fh - 0.3)))
            else:
                wh = min(fh - 0.9, ww * mid(r, 0.9, 1.5) if ww < 0.8 else mid(r, 0.85, 1.25))
                wy = y + 0.55 + wh / 2 + (0.1 if fl else 0.25)
                if wild == "ship":
                    porthole(P, g, gd, F, bx, wy, zf + 0.02, min(0.32, ww / 2))
                    info["windows"].append(F.p(bx, wy, zf + 0.15))
                    continue
                pos, lit, box = window(V, P, g, gd, F, bx, wy, ww, wh, zf, opt, r)
                info["windows"].append(pos)
                if box:
                    info["boxes"].append(pos)
        y += fh
    top_front = jets[floors - 1]
    top_d = d + top_front
    info["top_front"] = top_front
    # the roof: 45 to 65 degrees, the ridge along the alley sagging a little in the middle, the eaves flaring out at the foot
    pitch = opt["pitch"]
    ov = opt["eave"]
    half = top_d / 2 + ov
    rh = (top_d / 2) * math.tan(pitch)
    zc = top_front - top_d / 2
    roof = opt["roof_mat"]
    slab = half / math.cos(pitch)
    garden = wild == "garden"
    nseg = 5 if opt["sag"] > 0.03 else 1
    for side in ((1,) if garden else (1, -1)):
        cz = zc + side * half / 2
        for k in range(nseg):
            x0 = -w / 2 - 0.25 + (w + 0.5) * k / nseg
            x1 = -w / 2 - 0.25 + (w + 0.5) * (k + 1) / nseg
            s = opt["sag"] * math.sin(math.pi * (k + 0.5) / nseg) if nseg > 1 else 0.0
            P.box(g, roof, F, ((x0 + x1) / 2, y + rh - (half / 2) * math.tan(pitch) + 0.06 - s, cz), (x1 - x0 + 0.03, 0.14, slab), rotx(side * pitch))
        if opt["flare"] > 0.03:          # the kick at the eave
            pf = pitch * 0.45
            L = 0.3 + opt["flare"] * 2.0
            ey = y + rh - half * math.tan(pitch) + 0.06
            P.box(g, roof, F, (0, ey - 0.5 * L * math.sin(pf) + 0.04, zc + side * (half + 0.5 * L * math.cos(pf) - 0.05)), (w + 0.5, 0.12, L), rotx(side * pf))
    for sx in (-1, 1):
        xg = sx * (w / 2 - 0.02)
        if garden:
            P.tri(g, pl, F, [(xg, y - 0.02, zc), (xg, y - 0.02, zc + top_d / 2), (xg, y + rh - 0.08, zc)], both=True)
        else:
            P.tri(g, pl, F, [(xg, y - 0.02, zc - top_d / 2), (xg, y - 0.02, zc + top_d / 2), (xg, y + rh - 0.08, zc)], both=True)
        for side in ((1,) if garden else (1, -1)):
            P.box(gd, "timber", F, (sx * (w / 2 + 0.24), y + rh - (half / 2) * math.tan(pitch) + 0.02, zc + side * half / 2), (0.08, 0.26, slab), rotx(side * pitch))
    P.box(g, "timber", F, (0, y + rh + 0.06 - opt["sag"] * 0.6, zc), (w + 0.6, 0.18, 0.2))
    if garden:       # the back half of the roof is a flat deck with pots, a bench and a little glasshouse
        P.box(g, pl, F, (0, y + rh / 2, zc - 0.05), (w, rh, 0.12))
        P.box(g, "planks", F, (0, y + 0.08, zc - top_d / 4), (w, 0.16, top_d / 2))
        V.rail(gd, Frame(*F.p(0, 0, zc - top_d / 2 + 0.1)[0::2], F.o[1] + y + 0.16, (-F.fz[0], -F.fz[1])), -w / 2 + 0.1, w / 2 - 0.1, 0)
        for k in range(r.randint(3, 6)):
            px_ = r.uniform(-w / 2 + 0.4, w / 2 - 0.4)
            pz_ = zc - r.uniform(0.3, top_d / 2 - 0.3)
            P.cyl(gd, "terracotta", F, (px_, y + 0.16, pz_), 0.18, 0.3, sides=8, r_top=0.24)
            P.cyl(gd, "leaf", F, (px_, y + 0.46, pz_), 0.26, 0.3, sides=7, r_top=0.1)
        gx = (w / 2 - 0.8) * (1 if r.random() < 0.5 else -1)
        P.box(gd, "glass", F, (gx, y + 0.75, zc - top_d / 4), (1.1, 1.2, min(1.4, top_d / 2 - 0.3)))
        P.box(gd, "timber", F, (gx, y + 1.38, zc - top_d / 4), (1.15, 0.06, 0.06))
        info["garden"] = F.p(-gx * 0.6, y + 0.2, zc - top_d / 4)
    feat = opt["feature"]
    if opt.get("loft") or feat == "dormer":
        nd = 1 if w < 4.5 else r.choice([1, 2])
        for k in range(nd):
            dx = 0.0 if nd == 1 else (k - 0.5) * w * 0.45
            dz = top_front - half * 0.45
            dy = y + 0.25
            dw = mid(r, 0.9, 1.4)
            P.box(g, pl, F, (dx, dy + 0.6, dz), (dw, 1.2, 1.2))
            P.box(g, "window", F, (dx, dy + 0.62, dz + 0.61), (dw * 0.5, 0.62, 0.04))
            P.box(gd, "timber", F, (dx, dy + 0.62, dz + 0.63), (0.05, 0.62, 0.04))
            for side in (1, -1):
                P.box(g, roof, F, (dx + side * dw * 0.35, dy + 1.45, dz + 0.05), (dw * 0.8, 0.1, 1.45), rotz(-side * math.radians(48)))
            info["dormer"] = F.p(dx, dy + 0.62, dz + 0.7)
    if feat == "gable" or wild == "gable":
        gw = min(w * 0.55, 2.6)
        gz = top_front
        ga = math.radians(mid(r, 50, 62))
        gh = gw / 2 * math.tan(ga)
        P.tri(g, pl, F, [(-gw / 2, y, gz + 0.02), (gw / 2, y, gz + 0.02), (0, y + gh, gz + 0.02)], both=True)
        P.box(g, "window", F, (0, y + gh * 0.35, gz + 0.04), (0.5, 0.6, 0.04))
        for side in (1, -1):
            P.box(g, roof, F, (side * gw / 4, y + gh / 2 + 0.05, gz - 0.9), (gw / 2 / math.cos(ga) + 0.2, 0.12, 2.0), rotz(-side * ga))
        info["gable"] = F.p(0, y + gh * 0.35, gz + 0.1)
    if wild == "turret":           # a round corner tower with a cone of fish scales
        tx = (w / 2 - 0.2) * opt["side_sign"]
        tr = mid(r, 0.5, 0.75)
        P.cyl(g, pl, F, (tx, y - fh * 1.2, top_front + 0.1), tr, fh * 1.2 + 1.6, sides=12)
        P.cyl(g, "timber", F, (tx, y + 0.35, top_front + 0.1), tr + 0.04, 0.18, sides=12)
        P.box(g, "window", F, (tx, y + 0.9, top_front + 0.1 + tr - 0.02), (0.3, 0.5, 0.06))
        P.cyl(g, roof, F, (tx, y + 1.6, top_front + 0.1), tr + 0.2, mid(r, 1.6, 2.6), sides=12, r_top=0.02)
        P.box(gd, "brass", F, (tx, y + 4.0, top_front + 0.1), (0.04, 0.45, 0.04))
        info["turret"] = F.p(tx, y + 4.2, top_front + 0.1)
    if wild == "mural":            # a painted gable: a fish, a moon or a wren, in book-cloth colours
        sx = opt["mural_side"]
        S = SidePlane(F, w / 2 + 0.01, sx)
        cy, cz = y + rh * 0.38, zc
        s = min(top_d * 0.32, rh * 0.42, 1.3)
        motif = opt["motif"]
        poly(P, gd, "mural_ink", S, (cy, cz), ellipse(cy, cz, s * 0.95, s * 0.95, 16), x=0.0)
        if motif == "fish":
            poly(P, gd, "mural_teal", S, (cy, cz), ellipse(cy, cz, s * 0.32, s * 0.62, 14), x=0.012)
            poly(P, gd, "mural_teal", S, (cy, cz - s * 0.7), [(cy, cz - s * 0.5), (cy + s * 0.32, cz - s * 0.9), (cy - s * 0.32, cz - s * 0.9)], x=0.012)
            poly(P, gd, "mural_cream", S, (cy + s * 0.08, cz + s * 0.35), ellipse(cy + s * 0.08, cz + s * 0.35, 0.05, 0.05, 6), x=0.02)
        elif motif == "moon":
            poly(P, gd, "mural_cream", S, (cy, cz), ellipse(cy, cz, s * 0.62, s * 0.62, 16), x=0.012)
            poly(P, gd, "mural_ink", S, (cy + s * 0.12, cz + s * 0.25), ellipse(cy + s * 0.12, cz + s * 0.25, s * 0.55, s * 0.55, 16), x=0.02)
            for k in range(3):
                poly(P, gd, "mural_mustard", S, (cy - s * 0.5 + k * 0.3 * s, cz - s * 0.5), ellipse(cy - s * 0.5 + k * 0.3 * s, cz - s * 0.5 + k * 0.25 * s, 0.04, 0.04, 5), x=0.02)
        else:   # a wren: round body, cocked tail, a dot of an eye
            poly(P, gd, "mural_mustard", S, (cy, cz), ellipse(cy, cz, s * 0.4, s * 0.5, 14), x=0.012)
            poly(P, gd, "mural_mustard", S, (cy + s * 0.5, cz - s * 0.55), [(cy + s * 0.1, cz - s * 0.4), (cy + s * 0.85, cz - s * 0.5), (cy + s * 0.75, cz - s * 0.75)], x=0.012)
            poly(P, gd, "mural_oxblood", S, (cy + s * 0.2, cz + s * 0.55), [(cy + s * 0.25, cz + s * 0.45), (cy + s * 0.18, cz + s * 0.75), (cy + s * 0.1, cz + s * 0.45)], x=0.018)
            poly(P, gd, "mural_ink", S, (cy + s * 0.2, cz + s * 0.25), ellipse(cy + s * 0.2, cz + s * 0.25, 0.045, 0.045, 6), x=0.02)
        info["mural"] = S.p(0.1, cy, cz)
    # chimneys: 0 to 3, each crooked a little, each with its own smoke rate; the crooked-stack wildcard leans 15 degrees on an iron brace
    info["chimneys"] = []
    for k, (cxx, crook) in enumerate(opt["chimneys"]):
        czz = zc - top_d * mid(r, 0.05, 0.3)
        top = y + rh + mid(r, 0.6, 1.4)
        hgt = top - y
        P.box(g, "stone", F, (cxx + math.sin(crook) * hgt / 2, (y + top) / 2, czz), (mid(r, 0.45, 0.75), hgt, 0.6), rotz(-crook))
        tx = cxx + math.sin(crook) * hgt
        P.box(g, "stone", F, (tx, top + 0.08, czz), (0.78, 0.16, 0.78), rotz(-crook))
        for j in range(r.randint(1, 3)):
            P.cyl(gd, "terracotta" if r.random() < 0.5 else "stone", F, (tx - 0.18 + 0.18 * j, top + 0.16, czz), 0.1, mid(r, 0.2, 0.45), sides=6)
        if abs(crook) > math.radians(12):
            P.box(gd, "iron", F, (tx - math.sin(crook) * 0.6, top - 0.5, czz), (0.04, 1.2, 0.04), rotz(crook * 0.5))
        p = F.p(tx, top + 0.5, czz)
        info["chimneys"].append([round(c, 2) for c in p] + [round(mid(r, 0.4, 1.6), 2)])
    info["ridge"] = F.p(0, y + rh + 0.2, zc)
    info["eave"] = F.p(w / 2 - 0.4, y - 0.1, top_front + ov - 0.1)
    info["height"] = y + rh
    info["sign_at"] = (-w / 2 + 0.25 if opt.get("sign_left", True) else w / 2 - 0.25, min(2.75, fh + 0.3))
    return info


# the shops: (name, the line painted under it, what the window shows, where (0 top .. 1 foot), side: 1 inner, -1 outer, trade cut-out)
SHOPS = [
    ("The Rising Loaf", "Bakery. Bread that rises to the occasion.", "Racks of loaves, a cat asleep on the warm shelf, flour in the air like snow.", 0.035, 1, "loaf"),
    ("Saltwick Sweets", "Fudge the issue.", "Jars of humbugs and sea-salt toffee, and a sugar mouse that has definitely moved.", 0.15, -1, "jar"),
    ("Pettigrew & Fennick, Wands", "Please do not wave anything.", "Wands in narrow boxes stacked to the ceiling. One box on the counter is humming to itself.", 0.275, 1, "star"),
    ("Thimble & Thread, Cloaks", "Hems, hexes and hasty alterations.", "A dress form in a half-made cloak turns slowly to look at you, then back to the mirror.", 0.36, -1, "thimble"),
    ("Dog-Ear Books", "Please don't.", "Books in towers. One tower leans in to read over another's shoulder.", 0.44, 1, "book"),
    ("Fennel & Frock, Outfitters", "Fitting room at the back. Twirling encouraged.", "Dresses on a rail swaying to music nobody else can hear. A fitting room with a velvet curtain.", 0.55, -1, "boot"),
    ("Moonpenny Millinery", "Hats for heads of all sizes, and one for a cat.", "Hats on stands like a row of mushrooms. One has a feather that keeps turning to face you.", 0.62, 1, "hat"),
    ("Madame Tealeaf", "Fortunes told. Refunds if it doesn't come true (it will).", "A round table, a lace cloth, a single cup turned upside down on its saucer, waiting.", 0.68, -1, "kettle"),
    ("Mortar, Pestle & Pigeon", "Remedies. The pigeon is not for sale.", "Jars of dried things, a set of brass scales, and a pigeon with an air of authority.", 0.745, 1, "jar"),
    ("Gull & Gunwale Chandlery", "Rope, tar and good advice.", "Coils of rope, brass lamps, oilskins and a ship in a bottle that is slowly sinking.", 0.81, -1, "oval"),
    ("The Wet Hat", "Fresh fish. Dry jokes.", "Fish laid on ice, a crab in a bucket plotting its escape, a chalkboard of the day's catch.", 0.88, -1, "fish"),
    ("The Drowsy Gull", "Inn. Beds, soup, and no questions before breakfast.", "A long room of low beams, a fire, a cat on every chair, and a pot of soup the size of a bath.", 0.925, 1, "board"),
]
HOUSE_NAMES = ["Rosehip Cottage", "No. 3, Please Knock", "The Crooked Chimney", "Gullwatch", "Tansy's", "Fair Winds", "Mrs. Finch Is Out",
               "Lobster Pot House", "Kettle End", "Sea Biscuit", "Driftwood", "The Little Blue Door", "Puffin Rest", "Low Tide Lodgings",
               "Mended Nets", "Three Cats", "Nobody's Home (Come Back Later)", "Salt & Thyme", "Barnacle View", "Wren's Rest", "The Leaning One"]
LANDINGS = {0.25: "well", 0.5: "stair", 0.75: "bench"}
GAPS_OUT = (0.07, 0.13, 0.2, 0.47)    # the sea slots on the outer side: three in the first quarter, one in the second (5.1)
STOREYS = [(1.5, 2.5), (2.0, 3.0), (2.5, 3.5), (3.0, 4.0)]
JET_MAX = [0.25, 0.45, 0.65, 0.8]     # each upper floor's overhang, growing down the alley (capped so facing eaves keep 1.2 m)


# trade smoke (C8): each trade's chimney its own faint colour; (rgb, sparks)
SMOKE = {"": ([0.62, 0.62, 0.64], False), "The Rising Loaf": ([0.96, 0.92, 0.84], False), "Pettigrew & Fennick, Wands": ([0.62, 0.45, 0.85], True),
         "Thimble & Thread, Cloaks": ([0.86, 0.55, 0.6], False), "Fennel & Frock, Outfitters": ([0.86, 0.6, 0.66], False),
         "The Drowsy Gull": ([0.95, 0.72, 0.4], False), "Saltwick Sweets": ([0.95, 0.75, 0.8], False), "Madame Tealeaf": ([0.45, 0.7, 0.68], False),
         "Mortar, Pestle & Pigeon": ([0.55, 0.75, 0.5], False), "Moonpenny Millinery": ([0.75, 0.68, 0.88], False),
         "Dog-Ear Books": ([0.85, 0.8, 0.66], False), "Gull & Gunwale Chandlery": ([0.4, 0.36, 0.32], False), "The Wet Hat": ([0.6, 0.68, 0.74], False),
         "Harbour Master": ([0.62, 0.62, 0.64], False)}
NAME_BITS = ["...RY ANNE", "GULL No 7", "ESPERAN...", "...NDY LASS", "WREN OF ST...", "CK 42", "...OSALIE", "PERSEV...", "HOPEFUL",
             "...LLY B", "SALT DAU...", "MORNING ST...", "...HE KITTIWAKE", "BRAVE BET", "...LOCH", "ELSPETH", "SEVEN SISTERS",
             "...MOUTH", "LITTLE GREB...", "OTTER", "PEG 3", "...WIND", "MERRY M...", "CORMOR..."]


def lot(u, side, w, d):
    """the frame of a plot along the alley at u (the middle of its front), on side 1 inner / -1 outer"""
    n = outward(u)
    px, pz = alley_pt(u)
    lat = width(u) / 2
    cx, cz = px - n[0] * side * lat, pz - n[1] * side * lat
    front = (n[0] * side, n[1] * side)          # an inner house faces outward, an outer one faces in
    return cx, cz, front


def u_step(u, metres, side):
    """how far along u a walk of `metres` along the plots' front goes"""
    r = alley_r(u) - side * width(u) / 2
    return metres / (r * TURN)


def free_at(V, cx, cz, front, w, d, pad=0.15):
    fx, fz = front
    lx = (fz, -fx)
    corners = [(cx + lx[0] * a * w / 2 - fx * b * d, cz + lx[1] * a * w / 2 - fz * b * d) for a in (-1, 1) for b in (0, 0.5, 1)]
    for (ox, oz, hu, hv, ofx, ofz) in V.solids:
        olx = (ofz, -ofx)
        for (x, z) in corners + [(cx - fx * d / 2, cz - fz * d / 2)]:
            uu = (x - ox) * olx[0] + (z - oz) * olx[1]
            vv = (x - ox) * ofx + (z - oz) * ofz
            if abs(uu) < hu + pad and abs(vv) < hv + pad:
                return False
    return True


def draw_house(r, q, side, u, shop, inn):
    """every value of one building, from its own seed (art direction 8.2): wide ranges leaning to the middle, then a wildcard"""
    h = {}
    wild = None
    for name, p in WILDCARDS:
        if name == "bridge" and (q < 2 or shop):
            continue
        if name == "stair" and (q > 2 or shop):
            continue
        if name in ("narrow", "ship") and shop:
            continue
        if r.random() < p:
            wild = name
            break
    h["wild"] = wild
    if inn:
        h["w"] = 7.4
    elif wild == "narrow":
        h["w"] = mid(r, 1.8, 2.4)
    else:
        h["w"] = mid(r, 4.3 if shop else 3.2, 6.5)
    h["d"] = mid(r, 4.0, 8.0)
    h["fh"] = mid(r, 2.4, 3.1)
    lo, hi = STOREYS[q]
    s = round(mid(r, lo, hi) * 2) / 2
    if wild == "narrow":
        s += 1
    if inn:
        s = 3.5
    h["floors"], h["loft"] = int(s), (s % 1) > 0.25
    h["lean"] = r.choice(["L", "R", "F"])
    h["lean_deg"] = mid(r, 0.6, 4.0) if wild != "narrow" else mid(r, 2.0, 4.0)
    h["roof"] = pick_roof(r)
    h["shape"] = pick_shape(r)
    h["wall"] = "timber" if wild == "ship" else r.choice(list(WALLS))
    h["shade"] = r.randrange(5)
    h["accent"] = r.choice(list(ACCENTS))
    h["pitch"] = math.radians(mid(r, 45, 65))
    h["sag"] = mid(r, 0.0, 0.18) if r.random() < 0.7 else 0.0
    h["flare"] = mid(r, 0.0, 0.25) if r.random() < 0.6 else 0.0
    h["eave"] = mid(r, 0.15, 0.45)
    jmax = JET_MAX[q]
    h["jet"] = mid(r, 0.0, jmax) if r.random() < 0.85 else 0.0
    nch = r.choices([0, 1, 2, 3], weights=[1, 5, 3, 1])[0]
    h["chimneys"] = nch
    h["crooked"] = wild == "crooked"
    h["round"] = r.random() < 0.2
    h["leaded"] = r.random() < 0.25
    h["shutters"] = r.random() < 0.65
    h["braces"] = r.random() < 0.75
    h["props"] = r.randint(2, 7)
    h["feature"] = "gable" if (q == 3 or inn) else ("dormer" if r.random() < 0.3 else "none")
    h["motif"] = r.choice(["fish", "moon", "wren"])
    h["sign_shape"] = shop[5] if shop else None
    h["bracket"] = r.randrange(4)
    return h


def height_class(h):
    return h["floors"] * 2 + (1 if h["loft"] else 0)


def shell_class(h):
    return (0 if h["w"] < 3.9 else (1 if h["w"] < 5.0 else 2)) * 2 + (0 if h["d"] < 5.8 else 1)


def neighbour_rule(r, h, near):
    """art direction 8: against its two nearest neighbours of the same kind, any two of shell, roof colour, accent, lean and
    height class matching gets one of them redrawn (up to three tries). Accent and lean never match a neighbour at all (5.4)."""
    for _ in range(3):
        bad = False
        for o in near:
            m = [k for k, f in (("shell", shell_class), ("roof", lambda x: x["roof"]), ("accent", lambda x: x["accent"]),
                                ("lean", lambda x: x["lean"]), ("height", height_class)) if f(h) == f(o)]
            if "accent" in m or "lean" in m or len(m) >= 2:
                bad = True
                k = "accent" if "accent" in m else ("lean" if "lean" in m else r.choice(m))
                if k == "shell":
                    h["w"] = h["w"] + (0.9 if h["w"] < 5.4 else -0.9) if h["wild"] != "narrow" else h["w"]
                    h["d"] = mid(r, 4.0, 8.0)
                elif k == "roof":
                    h["roof"] = r.choice([x for x in ROOFS if x != o["roof"]])
                elif k == "accent":
                    h["accent"] = r.choice([x for x in ACCENTS if x not in [n["accent"] for n in near]])
                elif k == "lean":
                    h["lean"] = r.choice([x for x in ("L", "R", "F") if x not in [n["lean"] for n in near]] or ["F"])
                else:
                    h["loft"] = not h["loft"]
        if not bad:
            break


def build_alley(V):
    shop_at = {}
    for s in SHOPS:
        shop_at.setdefault(s[4], []).append(s)
    names = list(HOUSE_NAMES)
    rng.shuffle(names)
    V.bridges = []
    V.inner_spans = []
    for side in (1, -1):
        u = 0.012 if side == 1 else 0.05
        shops = sorted(shop_at.get(side, []), key=lambda s: s[3])
        near = []
        idx = 0
        last_in = -1.0
        gap_in = 0.0
        wr = random.Random("corvain-%d-well" % SEED)
        while u < 0.985:
            q = quarter(u)
            if side == 1 and any(lu - u_step(lu, 2.0, side) < u < d_[0] + u_step(lu, DECK_ALONG + 0.5, side) for lu, d_ in zip(LANDING_U, DECKS)):
                u += u_step(u, 0.5, side)
                continue
            if side == -1 and any(abs(u - gu) < u_step(gu, 0.9, side) for gu in GAPS_OUT):
                u += u_step(u, 0.5, side)
                continue
            if side == -1 and u > 0.955:
                break           # the arch's outer pier stands there
            shop = None
            if shops and u >= shops[0][3] - 0.01:
                shop = shops[0]
            inn = shop is not None and shop[0].startswith("The Drowsy Gull")
            cling = side == 1 and u < 0.8          # the well side: a house clinging to the well wall every 15 to 25 m, the rail between
            if cling and not shop:
                gone = (u - last_in) * alley_r(u) * TURN
                nxt = shops[0][3] if shops else 1.0
                if gone < gap_in or (nxt - u) * alley_r(u) * TURN < 14.0:
                    u += u_step(u, 0.5, side)
                    continue
            hid = "%s_%02d" % ("in" if side == 1 else "out", idx)
            r = random.Random("corvain-%d-%s" % (SEED, hid))
            h = draw_house(r, q, side, u, shop, inn)
            neighbour_rule(r, h, near[-2:])
            w = h["w"]
            # the depth seen is drawn 4 to 8 m; it is cut where the house would run into the knoll's summit or the loop below
            d = h["d"]
            if cling:        # hung over the well: never so deep it reaches over the tide pool
                d = min(mid(r, 3.4, 6.0), alley_r(u) - width(u) / 2 - KERB - R_POOL - 1.5)
            elif side == 1:
                d = min(d, 3.4)       # the last quarter's inner side: backed against the first loop's foundations
            elif u < 0.2:
                d = min(d, 3.8)       # the first quarter's outer side: over the last quarter's alley
            if cling and d < 2.8:
                u += u_step(u, 0.5, side)
                continue
            um = u + u_step(u, w / 2, side)
            if um > 0.99:
                break
            cx, cz, front = lot(um, side, w, d)
            if not free_at(V, cx, cz, front, w, min(d, 3.5)):
                u += u_step(u, 0.4, side)
                continue
            if shop:
                shops.pop(0)
            idx += 1
            near.append(h)
            y0 = alley_h(u) + 0.12
            lean = math.radians(h["lean_deg"])
            F = Frame(cx, cz, y0, front, lean * (1 if h["lean"] == "L" else -1) if h["lean"] != "F" else 0.0,
                      lean if h["lean"] == "F" else 0.0)
            floors = h["floors"]
            # the jetties: each upper floor steps out again, the stack capped so the eaves over the alley keep 1.2 m between them
            cap = max(0.0, (width(um) - 1.2) / 2 - h["eave"] * 0.6)
            jets = [0.0]
            for fl in range(1, floors):
                jets.append(round(min(cap, jets[-1] + h["jet"] * (0.6 + 0.4 * fl / max(1, floors - 1))), 3))
            back_ground = min(gy(*F.p(xx, 0, -d)[0::2]) for xx in (-w / 2, 0, w / 2))
            opt = {"wall": wall_mat(h["wall"], h["shade"]), "jets": jets, "fh": h["fh"], "floors": floors, "loft": h["loft"],
                   "accent": h["accent"], "accent_on": "door" if shop else r.choice(["door", "shutters"]),
                   "base": min(3.2, max(0.6, y0 - min(back_ground, alley_h(um)) + 0.4)) if cling else max(0.6, y0 - min(back_ground, alley_h(um)) + 0.4), "braces": h["braces"], "shutters": h["shutters"],
                   "boxes": r.randint(0, 3) if h["props"] >= 3 else 0, "pitch": h["pitch"], "sag": h["sag"], "flare": h["flare"],
                   "roof_mat": roof_mat(h["roof"], h["shape"]), "eave": h["eave"], "feature": h["feature"], "wild": h["wild"],
                   "side_sign": r.choice([-1, 1]), "shop": shop[0] if shop else None, "round": h["round"], "leaded": h["leaded"],
                   "motif": h["motif"], "pane": mid(r, 0.28, 0.48), "ship": h["wild"] == "ship",
                   "door_first": (0 if inn else (1 if r.random() < 0.5 else -1)) if shop else None}
            if inn:
                opt["door_first"] = None
            # which gable to paint: the side whose neighbour stands lower (the one uphill is known)
            prev = V.houses[-1] if V.houses and V.houses[-1].get("side") == side else None
            opt["mural_side"] = 1 if (prev is None or prev["height"] < (floors * h["fh"])) else -1
            ch = []
            for k in range(h["chimneys"] + (1 if h["crooked"] and h["chimneys"] == 0 else 0)):
                crook = math.radians(mid(r, -8, 8))
                if h["crooked"] and k == 0:
                    crook = math.radians(15) * r.choice([-1, 1])
                ch.append(((k + 0.5) / max(1, h["chimneys"]) * w - w / 2 + r.uniform(-0.3, 0.3), crook))
            opt["chimneys"] = [(max(-w / 2 + 0.45, min(w / 2 - 0.45, x)), c) for x, c in ch]
            opt["plans"] = [facade_plan(r, w, fl, opt) for fl in range(floors)]
            opt["sign_left"] = r.random() < 0.5
            info = build_house(V, F, um, w, d, opt, r)
            V.solids.append((cx - front[0] * min(d, 3.5) / 2, cz - front[1] * min(d, 3.5) / 2, w / 2, min(d, 3.5) / 2, front[0], front[1]))
            info.update(u=um, side=side, w=w, d=d, frame=F, front=front, shop=shop[0] if shop else "", quarter=q, id=hid,
                        wild=h["wild"], roof=h["roof"], wall=h["wall"], r=r)
            V.houses.append(info)
            if cling:
                last_in = um + u_step(um, w / 2, side)
                gap_in = mid(wr, 15.0, 25.0)
                V.inner_spans.append((u, last_in))
                struts(V, info, opt)
            if shop and not info["chimneys"]:        # every trade smokes (C8)
                info["chimneys"].append([round(c, 2) for c in info["ridge"]] + [1.0])
            smoke = SMOKE.get(shop[0] if shop else "", SMOKE[""])
            for c in info["chimneys"]:
                V.chimneys.append(c + [smoke[0], smoke[1]])
            # ship-bone timber (C2): a fragment of an old ship's name on the ground-floor head beam, and a stripe of hull paint
            frag = r.choice(NAME_BITS)
            fx = r.uniform(-w / 2 + 0.6, w / 2 - 0.6)
            V.signs.append({"text": frag, "sub": "", "pos": [round(c, 3) for c in F.p(fx, h["fh"] - 0.12, 0.18)], "yaw": round(yaw_of(front), 4),
                            "board": [0.9, 0.18], "lift": 0.0, "shape": "fragment", "faded": True})
            sw = r.uniform(0.8, w * 0.6)
            sx0 = r.uniform(-w / 2 + sw / 2, w / 2 - sw / 2)
            V.p.box(grp_of(um, True), "mural_" + r.choice(["teal", "oxblood", "cream", "mustard"]), F, (sx0, 0.22 + r.choice([0, 1]) * (h["fh"] - 0.3) * 0.0, 0.15), (sw, 0.05, 0.02))
            if h["wild"] == "bridge":
                bridge(V, info, um)
            if h["wild"] == "stair":
                outside_stair(V, info, opt)
            props(V, info, h["props"] - opt["boxes"], r)
            if shop:
                shop_front(V, info, shop, h, r)
            elif names and r.random() < 0.55:
                info["name"] = names.pop()
            u += u_step(u, w + (0.0 if q > 0 else r.uniform(0.0, 0.6)), side)
        for s in shops:
            print("no room for", s[0])


def bridge(V, h, u):
    """an upper room spanning the alley from this house to the one opposite, which you walk under"""
    F = h["frame"]
    P = V.p
    g, gd = grp_of(u), grp_of(u, True)
    W = width(u)
    r = h["r"]
    yb = max(h["fh"], 2.8)
    bw = mid(r, 2.0, 2.8)
    bx = r.uniform(-h["w"] / 2 + bw / 2, h["w"] / 2 - bw / 2)
    P.box(g, wall_mat(r.choice(list(WALLS)), r.randrange(5)), F, (bx, yb + 1.15, W / 2), (bw, 2.3, W + 0.3))
    for z in (0.15, W / 2, W - 0.15):
        P.box(gd, "timber", F, (bx, yb - 0.05, z), (bw + 0.1, 0.2, 0.22))
    if h["side"] == -1 and u < 0.8:      # its far end has no house to rest on: a timber trestle on the well kerb
        for sx in (-1, 1):
            P.box(g, "timber", F, (bx + sx * (bw / 2 - 0.15), yb / 2, W + 0.35), (0.24, yb, 0.24))
            P.box(gd, "timber", F, (bx + sx * (bw / 2 - 0.15), yb * 0.3, W + 0.9), (0.18, yb * 0.8, 0.18), rotx(-0.45))
    for sx in (-1, 1):
        P.box(g, "window", F, (bx + sx * (bw / 2 + 0.01), yb + 1.25, W / 2), (0.04, 0.8, min(1.1, W - 0.8)))
        P.box(gd, "timber", F, (bx + sx * (bw / 2 + 0.03), yb + 1.25, W / 2), (0.04, 0.05, min(1.1, W - 0.8)))
        P.box(g, roof_mat(h["roof"], 1), F, (bx + sx * bw / 4, yb + 2.3 + bw / 4 * math.tan(0.9), W / 2), (bw / 2 / math.cos(0.9) + 0.25, 0.12, W + 0.6), rotz(-sx * 0.9))
    V.lantern(gd, F, bx, yb - 0.4, W / 2, wall=False)
    V.bridges.append(u)
    h["bridge"] = F.p(bx, yb + 1.2, W / 2)


def outside_stair(V, h, opt):
    """a timber stair up the front to a first-floor door"""
    F = h["frame"]
    P = V.p
    gd = grp_of(h["u"], True)
    fh = h["fh"]
    door = [p for p in opt["plans"][1] if p[2] == "door"] if len(opt["plans"]) > 1 else []
    if not door:
        return
    dx = door[0][0]
    n = int(fh / 0.2)
    run = 0.27
    direction = -1 if dx > 0 else 1
    x_top = dx + direction * 0.7
    for k in range(n):
        x = x_top - direction * (n - k) * run
        if abs(x) > h["w"] / 2 + 0.1:
            continue
        P.box(gd, "oak", F, (x, (k + 1) * fh / n - 0.04, 0.45), (run + 0.02, 0.08, 0.7))
    P.box(gd, "oak", F, (dx, fh - 0.04 + jtop(opt), 0.45), (1.3, 0.1, 0.8))
    xs = x_top - direction * n * run
    L = math.hypot(n * run, fh)
    P.box(gd, "timber", F, ((x_top + xs) / 2, fh / 2 + 0.9, 0.82), (L, 0.07, 0.1), rotz(direction * math.atan2(fh, n * run)))
    for k in range(0, n, 3):
        x = x_top - direction * (n - k) * run
        P.box(gd, "timber", F, (x, (k + 1) * fh / n + 0.45, 0.82), (0.08, 0.95, 0.08))
    c = F.p((x_top + xs) / 2, 0, 0.45)
    V.solids.append((c[0], c[2], abs(x_top - xs) / 2 + 0.3, 0.42, F.fz[0], F.fz[1]))
    h["stair"] = F.p(dx, fh, 0.5)


def struts(V, h, opt):
    """a house hung over the well: its stone footing stops short and tarred struts brace it back to the rock below the rail"""
    F = h["frame"]
    P = V.p
    g = grp_of(h["u"])
    base = opt["base"]
    d = h["d"]
    for x in np.linspace(-h["w"] / 2 + 0.3, h["w"] / 2 - 0.3, max(2, int(h["w"] / 1.6) + 1)):
        y0, z0 = -base + 0.1, -d + 0.35
        y1, z1 = -base - 2.6, -0.25
        L = math.hypot(y1 - y0, z1 - z0)
        P.box(g, "timber", F, (x, (y0 + y1) / 2, (z0 + z1) / 2), (0.22, L, 0.22), rotx(math.atan2(z1 - z0, -(y1 - y0)) if False else -math.atan2(z1 - z0, y0 - y1)))
        P.box(g, "timber", F, (x, -base + 0.0, -d / 2), (0.24, 0.22, d))


def jtop(opt):
    return 0.0


def props(V, h, n, r):
    """2 to 7 things along a frontage: barrels, crates of fish, a bench, a birdcage, a ladder, a cat, a little washing line"""
    F = h["frame"]
    P = V.p
    gd = grp_of(h["u"], True)
    w = h["w"]
    door_x = h.get("door_x", 0.0)
    kinds = ["barrel", "crates", "bench", "birdcage", "ladder", "cat", "line", "pots"]
    taken = [door_x]
    for k in range(max(0, n)):
        kind = r.choice(kinds)
        x = r.uniform(-w / 2 + 0.4, w / 2 - 0.4)
        if any(abs(x - t) < 0.75 for t in taken):
            continue
        taken.append(x)
        if kind == "barrel":
            P.cyl(gd, "oak", F, (x, 0, 0.35), 0.27, mid(r, 0.65, 0.95), sides=10)
            P.cyl(gd, "iron", F, (x, 0.5, 0.35), 0.28, 0.05, sides=10)
            p = F.p(x, 0, 0.35)
            V.circles.append((p[0], p[2], 0.32))
        elif kind == "crates":
            for j in range(r.randint(1, 3)):
                P.box(gd, "planks", F, (x + r.uniform(-0.05, 0.05), 0.2 + 0.4 * j, 0.32), (0.55, 0.4, 0.45), roty(r.uniform(-0.2, 0.2)))
            if r.random() < 0.6:
                P.box(gd, "wash_a", F, (x, 0.42 + 0.4 * j, 0.32), (0.45, 0.06, 0.35))
            p = F.p(x, 0, 0.32)
            V.circles.append((p[0], p[2], 0.35))
        elif kind == "bench":
            P.box(gd, "oak", F, (x, 0.44, 0.28), (1.1, 0.07, 0.34))
            for sx in (-0.45, 0.45):
                P.box(gd, "timber", F, (x + sx, 0.2, 0.28), (0.08, 0.4, 0.3))
            V.socket("seat", F.p(x, 0.44, 0.3), yaw_of(h["front"]), note="a bench against %s's front" % (h.get("shop") or h.get("name") or "a house"))
            p = F.p(x, 0, 0.28)
            V.solids.append((p[0], p[2], 0.6, 0.2, h["front"][0], h["front"][1]))
        elif kind == "birdcage":
            y = min(h["fh"] - 0.2, 2.4)
            P.box(gd, "iron", F, (x, y + 0.1, 0.25), (0.04, 0.04, 0.4))
            P.cyl(gd, "brass", F, (x, y - 0.45, 0.45), 0.16, 0.4, sides=8, r_top=0.03)
            V.socket("pet", F.p(x, y - 0.3, 0.45), yaw_of(h["front"]), animal="canary", note="a canary in a brass cage by a door")
        elif kind == "ladder":
            for sx in (-0.2, 0.2):
                P.box(gd, "oak", F, (x + sx, 1.4, 0.35), (0.06, 2.9, 0.06), rotx(-0.2))
            for j in range(8):
                P.box(gd, "oak", F, (x, 0.3 + j * 0.34, 0.35 - 0.07 * (j - 4) * 0.34 / 0.34 * 0.2), (0.4, 0.04, 0.04))
            p = F.p(x, 0, 0.5)
            V.circles.append((p[0], p[2], 0.3))
        elif kind == "cat":
            spot = r.choice(["step", "sill", "roof"])
            if spot == "roof":
                V.socket("pet", h["ridge"], yaw_of(h["front"]), animal="cat", note="a cat asleep on a roof ridge")
            elif spot == "sill" and h["windows"]:
                V.socket("pet", r.choice(h["windows"]), yaw_of(h["front"]), animal="cat", note="a cat on a window sill")
            else:
                V.socket("pet", F.p(x, 0.1, 0.4), yaw_of(h["front"]), animal="cat", note="a cat on a doorstep")
        elif kind == "line" and h["floors"] > 1 and len(h["windows"]) >= 2:
            a, b = h["windows"][-1], h["windows"][-2]
            V.socket("washing", [(a[i] + b[i]) / 2 for i in range(3)], yaw_of(h["front"]), note="a little line of washing between two windows")
        else:
            for j in range(r.randint(2, 4)):
                P.cyl(gd, "terracotta", F, (x - 0.3 + 0.22 * j, 0, 0.25), mid(r, 0.1, 0.18), mid(r, 0.2, 0.4), sides=8, r_top=0.2)
                P.cyl(gd, "leaf" if r.random() < 0.7 else "flower%d" % r.randrange(len(FLOWERS)), F, (x - 0.3 + 0.22 * j, 0.3, 0.25), 0.15, 0.25, sides=7, r_top=0.05)


SIGN_SHAPES = {
    "board": None,
    "oval": lambda: ellipse(0, 0, 0.36, 0.5, 16),
    "fish": lambda: ellipse(0, 0.08, 0.26, 0.48, 14),
    "kettle": lambda: [(-0.3, -0.36), (-0.3, 0.36), (0.0, 0.42), (0.22, 0.28), (0.3, 0.0), (0.22, -0.28), (0.0, -0.42)],
    "boot": lambda: [(-0.34, -0.3), (-0.34, 0.5), (-0.1, 0.5), (0.36, 0.1), (0.36, -0.3)],
    "loaf": lambda: ellipse(-0.1, 0, 0.42, 0.52, 14, -math.pi / 2, math.pi / 2),
    "jar": lambda: [(-0.36, -0.3), (0.2, -0.32), (0.24, -0.2), (0.36, -0.22), (0.36, 0.22), (0.24, 0.2), (0.2, 0.32), (-0.36, 0.3)],
    "star": lambda: [(0.42 * (1 if k % 2 == 0 else 0.45) * math.cos(math.pi * k / 5), 0.42 * (1 if k % 2 == 0 else 0.45) * math.sin(math.pi * k / 5)) for k in range(10)],
    "thimble": lambda: [(-0.36, -0.3), (-0.36, 0.3), (0.22, 0.24), (0.36, 0.0), (0.22, -0.24)],
    "book": lambda: [(-0.32, -0.45), (-0.32, 0.45), (0.32, 0.45), (0.36, 0.0), (0.32, -0.45)],
    "hat": lambda: [(-0.36, -0.52), (-0.36, 0.52), (-0.22, 0.52), (-0.2, 0.3), (0.38, 0.26), (0.4, -0.26), (-0.2, -0.3), (-0.22, -0.52)],
}


def shop_front(V, h, shop, d, r):
    name, line, look = shop[0], shop[1], shop[2]
    F = h["frame"]
    gd = grp_of(h["u"], True)
    P = V.p
    sx, sy = h["sign_at"]
    out = 0.75 + max(0.0, h["top_front"] * 0.0)
    br = d["bracket"]
    # an iron bracket, out over the alley: one of four designs
    P.box(gd, "iron", F, (sx, sy + 0.45, out / 2 + 0.1), (0.05, 0.05, out + 0.35))
    if br == 0:
        P.box(gd, "iron", F, (sx, sy + 0.25, 0.25), (0.04, 0.4, 0.04), rotx(math.radians(45)))
    elif br == 1:        # a scroll curling under the arm
        for k in range(6):
            a = math.pi * k / 5
            P.box(gd, "iron", F, (sx, sy + 0.22 + 0.16 * math.cos(a), 0.3 + 0.16 * math.sin(a)), (0.03, 0.03, 0.12), rotx(a))
    elif br == 2:        # a double arm with a ring between
        P.box(gd, "iron", F, (sx, sy + 0.62, out / 2 + 0.1), (0.04, 0.04, out + 0.35))
        P.cyl(gd, "iron", F, (sx, sy + 0.5, 0.35), 0.09, 0.1, sides=8)
    else:                # a crane: an upright on the wall with a long diagonal stay
        P.box(gd, "iron", F, (sx, sy + 0.2, 0.06), (0.05, 0.9, 0.05))
        P.box(gd, "iron", F, (sx, sy + 0.12, out / 2), (0.03, 0.03, math.hypot(out, 0.66)), rotx(math.atan2(0.66, out)))
    shape = d["sign_shape"] or "board"
    acc = "accent_" + r.choice([a for a in ACCENTS if a != d["accent"]])
    cy, cz = sy - 0.05, out
    bw, bh = 0.95, 0.7
    if SIGN_SHAPES.get(shape) is None:
        P.box(gd, acc, F, (sx, cy, cz), (0.06, bh, bw))
        P.box(gd, "brass", F, (sx, cy, cz), (0.07, bh + 0.04, 0.03))
    else:
        S = SidePlane(F, 0, 1)
        S.xg = sx
        outline = [(cy + a, cz + b) for (a, b) in SIGN_SHAPES[shape]()]
        for off in (-0.03, 0.03):
            poly(P, gd, acc, S, (cy, cz), outline, x=off)
        P.box(gd, acc, F, (sx, cy, cz), (0.06, 0.2, 0.2))
        if shape == "fish":
            poly(P, gd, acc, S, (cy, cz - 0.52), [(cy, cz - 0.38), (cy + 0.25, cz - 0.72), (cy - 0.25, cz - 0.72)], x=0.0)
        if shape == "kettle":
            P.box(gd, "brass", F, (sx, cy + 0.12, cz - 0.5), (0.05, 0.06, 0.32), rotx(-0.6))
        ys = [p[0] for p in outline]
        zs_ = [p[1] for p in outline]
        bh, bw = (max(ys) - min(ys)) * 0.8, (max(zs_) - min(zs_)) * 0.85
    for k in (-1, 1) if br != 3 else (0,):
        P.box(gd, "iron", F, (sx, (cy + bh / 2 + sy + 0.45) / 2, cz + k * bw * 0.3), (0.015, sy + 0.45 - cy - bh / 2, 0.015))
    side = F.d(1, 0, 0)
    pos = F.p(sx, cy, cz)
    V.signs.append({"text": name, "sub": line, "pos": [round(c, 3) for c in pos], "yaw": round(yaw_of((side[0], side[2])), 4), "both": True,
                    "board": [round(bw, 2), round(bh, 2)], "lift": 0.035, "shape": shape})
    door = h.get("door", F.p(0, 0, 0.9))
    V.ix.append(thing("ring the bell at %s" % name, (door[0], door[1] + 1.1, door[2]),
                      "The bell over the door jangles. \"Just a moment!\" calls someone from the back. %s" % look))
    h["window_look"] = look


def thing(label, pos, text, journal=None, rng_=2.4):
    ev = [{"t": 0, "type": "secret", "text": text, "journal": journal}] if journal else [{"t": 0, "type": "toast", "text": text}]
    return {"label": label, "enabled": True, "kind": "point", "range": rng_, "loop": 0, "cone": 0.6, "wide": False, "level": 0,
            "pos": [round(float(c), 3) for c in pos],
            "steps": [{"dur": 0.8, "tracks": [], "lights": [], "events": ev, "labels": {}, "enabled": {}, "mode": "walk", "level": 0, "label": label}]}


# ---- the alley: paving, flights, landings, the top gate, lantern strings and washing, the arch ------------------------------

def alley_furniture(V):
    P = V.p
    # the flights of five steps at the quarter points, the width of the alley
    for qu in LANDING_U:
        for k in range(5):
            uu = qu - FLIGHT_U / 2 + FLIGHT_U * (k + 0.5) / 5
            px, pz = alley_pt(uu)
            y = alley_h(uu - FLIGHT_U / 10)
            n = outward(uu)
            P.box(grp_of(uu), "stone", Frame(px, pz, 0, n), (0, y - 0.35, 0), (width(uu) + 0.4, 0.7, 0.32))
    # the landings: decks jutting out over the well on tarred struts, the heavy rail round them, one feature each
    feats = {0.25: "winch", 0.5: "stair", 0.75: "bench"}
    for lu, (uc, cx, cz, n) in zip(LANDING_U, DECKS):
        y = alley_h(uc)
        F = Frame(cx, cz, y, n)            # x along the alley, +z back toward the alley, -z out over the well
        g, gd = grp_of(uc), grp_of(uc, True)
        jut = DECK_JUT + KERB
        P.box(g, "planks", F, (0, -0.08, 0.1), (DECK_ALONG * 2, 0.16, jut + 0.2))
        for xx in np.linspace(-DECK_ALONG + 0.3, DECK_ALONG - 0.3, 4):
            P.box(g, "timber", F, (xx, -0.3, 0.1), (0.24, 0.3, jut + 0.2))
            L = math.hypot(jut * 0.8, 2.6)
            P.box(g, "timber", F, (xx, -1.6, jut * 0.1), (0.2, L, 0.2), rotx(-math.atan2(jut * 0.8, 2.6)))
        V.rail(gd, F, -DECK_ALONG, DECK_ALONG, -jut / 2)
        for sx in (-1, 1):
            V.rail(gd, Frame(*F.p(sx * DECK_ALONG, 0, 0)[0::2], y, (F.fx[0] * sx, F.fx[1] * sx)), -jut / 2, jut / 2 - 0.4, 0)
        V.solids.append((F.p(0, 0, -jut / 2)[0], F.p(0, 0, -jut / 2)[2], DECK_ALONG, 0.12, n[0], n[1]))
        for sx in (-1, 1):
            c = F.p(sx * DECK_ALONG, 0, 0)
            V.solids.append((c[0], c[2], 0.12, jut / 2 - 0.4, F.fx[0], F.fx[1]))
        V.lantern(gd, F, -DECK_ALONG + 0.2, 1.6, -jut / 2 - 0.05, wall=False)
        V.lamps[-1].append("deck")
        P.cyl(gd, "iron", F, (-DECK_ALONG + 0.2, 0, -jut / 2), 0.05, 1.75, sides=6)
        kind = feats[lu]
        if kind == "winch":            # a winch on a timber gallows, its rope down into the dark: what comes up?
            for sx in (-0.7, 0.7):
                P.box(gd, "timber", F, (sx, 1.2, -jut / 2 + 0.3), (0.18, 2.4, 0.18))
            P.box(gd, "timber", F, (0, 2.35, -jut / 2 - 0.2), (1.7, 0.16, 1.3))
            P.cyl(gd, "oak", F, (0, 1.0, -jut / 2 + 0.3), 0.22, 0.3, sides=10)
            P.box(gd, "iron", F, (0.85, 1.0, -jut / 2 + 0.3), (0.3, 0.05, 0.05))
            P.box(gd, "rope", F, (0, 0.7, -jut / 2 - 0.75), (0.03, 3.3, 0.03))
            P.cyl(gd, "oak", F, (0, -1.2, -jut / 2 - 0.75), 0.2, 0.3, sides=8)
            V.socket("machine", F.p(0.9, 1.0, -jut / 2 + 0.5), yaw_of((-n[0], -n[1])), landing=1,
                     note="the winch over the Lantern Well: wind the bucket up from the dark (what comes up?)")
        elif kind == "stair":          # a timber stair down off the deck to a door cut in the well wall
            for k in range(9):
                P.box(gd, "oak", F, (DECK_ALONG - 0.7, -0.2 - 0.2 * k, -jut / 2 - 0.3 - 0.26 * k), (0.9, 0.07, 0.28))
            P.box(g, "accent_teal", F, (DECK_ALONG - 0.7, -2.4, -jut / 2 - 2.4), (1.0, 1.9, 0.1))
            P.box(g, "stone", F, (DECK_ALONG - 0.7, -1.3, -jut / 2 - 2.45), (1.5, 0.3, 0.3))
            V.lantern(gd, F, DECK_ALONG - 1.4, -1.6, -jut / 2 - 2.3)
            V.socket("machine", F.p(DECK_ALONG - 0.7, 0.0, -jut / 2 + 0.2), yaw_of((-n[0], -n[1])), landing=2, door=[round(c, 2) for c in F.p(DECK_ALONG - 0.7, -2.4, -jut / 2 - 2.4)],
                     note="the stair down to a door in the well wall: knock, and someone answers from much further down than seems possible")
        else:
            P.box(gd, "oak", F, (0, 0.45, -jut / 2 + 0.5), (2.2, 0.08, 0.45))
            P.box(gd, "oak", F, (0, 0.8, -jut / 2 + 0.3), (2.2, 0.3, 0.07))
            for sx in (-0.9, 0.9):
                P.box(gd, "iron", F, (sx, 0.22, -jut / 2 + 0.5), (0.08, 0.45, 0.42))
            V.solids.append((F.p(0, 0, -jut / 2 + 0.45)[0], F.p(0, 0, -jut / 2 + 0.45)[2], 1.15, 0.35, n[0], n[1]))
            V.socket("bench", F.p(0, 0.45, -jut / 2 + 0.5), yaw_of((-n[0], -n[1])), landing=3,
                     note="the bench on the third landing, facing into the well: the lantern lines, the loops above and below, the tide pool booming")
            V.socket("board", F.p(DECK_ALONG - 0.6, 0, -jut / 2 + 0.4), yaw_of((n[0], n[1])), note="a notice board on the third landing")
        V.socket("view", F.p(0, 1.6, -jut / 2 + 0.6), yaw_of((-n[0], -n[1])), landing=LANDING_U.index(lu) + 1,
                 note="a composed view across the Lantern Well: layers of rails, lantern lines and roofs")
    # the heavy rail along the well side, wherever no house clings and no deck juts (the first four-fifths of the way)
    spans = sorted(V.inner_spans + [(d_[0] - DECK_ALONG / (alley_r(d_[0]) * TURN), d_[0] + DECK_ALONG / (alley_r(d_[0]) * TURN)) for d_ in DECKS]
                   + [(lu - FLIGHT_U, lu + FLIGHT_U) for lu in LANDING_U])
    u = 0.004
    while u < 0.8:
        hit = [s for s in spans if s[0] - 0.001 <= u <= s[1]]
        if hit:
            u = max(s[1] for s in hit) + 0.0005
            continue
        u2 = min(0.8, u + u_step(u, 2.0, 1))
        if any(s[0] < u2 and s[1] > u for s in spans):
            u2 = min(s[0] for s in spans if s[0] > u) - 0.0005
        if u2 - u < 0.002:
            u += 0.002
            continue
        a, b = alley_pt(u), alley_pt(u2)
        na, nb = outward(u), outward(u2)
        off = width(u) / 2 + 0.1
        pa = (a[0] - na[0] * off, a[1] - na[1] * off)
        pb = (b[0] - nb[0] * off, b[1] - nb[1] * off)
        L = math.hypot(pb[0] - pa[0], pb[1] - pa[1])
        dirv = ((pb[0] - pa[0]) / L, (pb[1] - pa[1]) / L)
        front = (dirv[1], -dirv[0])          # toward the alley (outward)
        Fr = Frame((pa[0] + pb[0]) / 2, (pa[1] + pb[1]) / 2, alley_h((u + u2) / 2), front)
        V.rail(grp_of(u, True), Fr, -L / 2, L / 2, 0)
        P.box(grp_of(u), "stone", Fr, (0, -0.25, -0.35), (L + 0.05, 0.6, 0.8))
        V.solids.append((Fr.o[0], Fr.o[2], L / 2, 0.15, front[0], front[1]))
        u = u2
    # the top gate: an open landing with a low wall, two stone pillars and a lintel where the forest path comes in
    gx, gz = GATE_LAND
    F = Frame(gx, gz, H_TOP, (0, 1))
    g, gd = "mass_q0", "det_q0"
    for sx in (-1.6, 1.6):
        P.box(g, "stone", F, (sx, 1.6, -2.2), (0.7, 3.2, 0.7))
        P.box(g, "stone", F, (sx, 3.3, -2.2), (0.9, 0.2, 0.9))
        V.circles.append((gx + sx, gz - 2.2, 0.55))
    P.box(g, "timber", F, (0, 3.6, -2.2), (4.4, 0.34, 0.4))
    P.box(g, roof_mat("slate", 0), F, (0, 4.0, -2.2), (4.8, 0.12, 1.0))
    V.lantern(gd, F, 0, 3.05, -2.2, wall=False)
    V.signs.append({"text": "CORVAIN", "sub": "Please wipe your boots. And your wand.", "pos": [round(c, 3) for c in F.p(0, 3.6, -1.99)], "yaw": 0.0, "board": [2.6, 0.5], "both": True, "lift": 0.01})
    for (x0, x1, z) in ((-4.0, -1.9, -2.4), (1.9, 4.0, -2.4)):
        P.box(g, "stone", F, ((x0 + x1) / 2, 0.45, z), (x1 - x0, 0.9, 0.45))
    for sx in (-4.0, 4.0):
        P.box(g, "stone", F, (sx, 0.45, 0.2), (0.45, 0.9, 5.0))
        V.solids.append((gx + sx, gz + 0.2, 2.5, 0.25, 1, 0))
    V.socket("board", F.p(-2.8, 0, -1.0), 0.0, note="the notice board by the top gate: lost cats, tide times, a warning about pixies")
    V.socket("seat", F.p(3.6, 0.9, 1.0), math.pi / 2, note="lean on the landing's low wall: the bay and the harbour below (no lighthouse from here)")
    # lantern strings and washing lines across the alley: doubling each quarter, never where a bridge-house already spans
    plan = [(1, 1), (2, 2), (4, 4), (8, 8)]
    for q, (n_wash, n_lamp) in enumerate(plan):
        spots = sorted(rng.uniform(q / 4 + 0.02, (q + 1) / 4 - 0.02) for _ in range(n_wash + n_lamp))
        kinds = ["wash"] * n_wash + ["lamp"] * n_lamp
        rng.shuffle(kinds)
        for uu, kind in zip(spots, kinds):
            if any(abs(uu - lu) < 0.014 for lu in LANDING_U) or any(abs(uu - b) < 0.012 for b in V.bridges):
                continue
            px, pz = alley_pt(uu)
            n = outward(uu)
            y = alley_h(uu) + (3.9 if kind == "wash" else 4.6) + rng.uniform(-0.2, 0.4)
            wd = width(uu) - 2 * JET_MAX[q] * 0.6
            F = Frame(px, pz, y, (-n[1], n[0]))
            gd = grp_of(uu, True)
            half = wd / 2 + 0.1
            sag = 0.25
            for a, b in ((-half, 0.0), (0.0, half)):
                P.box(gd, "rope", F, ((a + b) / 2, -sag / 2, 0), (half, 0.025, 0.025), rotz(math.atan2(sag, half) * (1 if a < 0 else -1)))
            if kind == "wash":
                for k in range(int(wd / 0.55)):
                    xx = -half + 0.35 + k * 0.55
                    yy = -sag * (1 - abs(xx) / half)
                    P.box(gd, rng.choice(["linen", "linen", "wash_a", "wash_b"]), F, (xx, yy - 0.3, 0), (0.42, rng.uniform(0.4, 0.7), 0.02), rotz(rng.uniform(-0.06, 0.06)))
                V.socket("washing", F.p(0, -0.6, 0), 0.0, quarter=q + 1, note="a washing line across the alley (sways in the wind)")
            else:
                for k in range(int(wd / 0.6)):
                    xx = -half + 0.4 + k * 0.6
                    yy = -sag * (1 - abs(xx) / half)
                    P.cyl(gd, "bell", F, (xx, yy - 0.3, 0), 0.08, 0.2, sides=6, r_top=0.05)
                    P.cyl(gd, "jelly", F, (xx, yy - 0.2, 0), 0.045, 0.06, sides=6, r_top=0.01)
                V.lamps.append([round(c, 2) for c in F.p(0, -0.4, 0)])
    well_lines(V)
    # the end of the alley: the inn's jetty carried across on two stone piers, then the whale-jaw arch (C6) into the courtyard
    ex, ez = END
    F = Frame(ex, ez - 1.2, H_FOOT, (0, 1))
    wd = width(1.0) + 0.6
    g, gd = "mass_q3", "det_q3"
    for sx in (-1, 1):
        P.box(g, "stone", F, (sx * (wd / 2 + 0.35), 1.4, 0), (0.7, 2.8, 1.6))
        V.circles.append((F.p(sx * (wd / 2 + 0.35), 0, 0)[0], F.p(0, 0, 0)[2], 0.8))
    P.box(g, wall_mat("rose", 2), F, (0, 4.15, 0), (wd + 1.4, 2.5, 2.4))
    for zz in (-0.9, 0.9):
        P.box(g, "timber", F, (0, 2.95, zz), (wd + 1.5, 0.26, 0.26))
    P.box(g, "timber", F, (0, 5.3, 0.9), (wd + 1.5, 0.22, 0.24))
    for sx in (-0.6, 0.6):
        P.box(g, "window", F, (sx, 4.1, 1.21), (0.75, 0.85, 0.04))
        P.box(gd, "timber", F, (sx, 4.1, 1.24), (0.05, 0.85, 0.04))
    P.box(g, roof_mat("mossy", 4), F, (0, 5.85, 0.6), (wd + 1.8, 0.14, 1.6), rotx(math.radians(55)))
    P.box(g, roof_mat("mossy", 4), F, (0, 5.85, -0.6), (wd + 1.8, 0.14, 1.6), rotx(math.radians(-55)))
    V.lantern(gd, F, 0, 2.5, 0.0, wall=False)
    whale_jaw(V, ex, ez + 3.0)


def whale_jaw(V, x, z):
    """two whale jawbones 6 m tall, leaning together and lashed at the top with rope, one jelly lantern hung from the lashing"""
    P = V.p
    F = Frame(x, z, H_FOOT, (0, 1))
    g, gd = "mass_c", "det_c"
    span = 2.5              # (inside the jetty's piers, so from the alley both jaws show whole, bow and all)
    pts = []
    for k in range(13):
        t = k / 12
        xx = span / 2 * (1 - t ** 2.4) + 0.62 * math.sin(math.pi * t) * (1 - 0.35 * t)      # a jaw's long belly, then in to meet
        yy = 6.0 * math.sin(math.pi / 2 * t) ** 0.9
        pts.append((xx, yy))
    for sx in (-1, 1):
        for k in range(12):
            (x0, y0), (x1, y1) = pts[k], pts[k + 1]
            L = math.hypot(x1 - x0, y1 - y0)
            th = 0.5 - 0.34 * (k / 12) ** 0.7
            P.box(g, "bone", F, (sx * (x0 + x1) / 2, (y0 + y1) / 2, 0.03 * math.sin(k)), (th, L + 0.06, th * 1.25), rotz(sx * -math.atan2(x1 - x0, y1 - y0)))
        P.box(g, "bone", F, (sx * span / 2, 0.15, 0), (0.6, 0.3, 0.7))
        V.circles.append((x + sx * span / 2, z, 0.45))
    for k in range(5):
        P.cyl(gd, "rope", F, (0, 5.45 + 0.1 * k, 0), 0.24 - 0.02 * k, 0.08, sides=8)
    P.box(gd, "rope", F, (0, 5.0, 0), (0.03, 0.9, 0.03))
    V.lantern(gd, F, 0, 4.45, 0, wall=False)
    V.socket("view", F.p(0, 1.6, -0.5), 0.0, note="the whale-jaw arch: the courtyard reveal, Gull Rock Light under the hull pavilion's keel")


def well_lines(V):
    """lines across the Lantern Well, rail to rail, at every height: lanterns, laundry and pennants. Built at run time as one
    MultiMesh per kind (5.6); a line never passes through a house clinging to the wall and never dips into the rock"""
    wr = random.Random("corvain-%d-lines" % SEED)
    clings = [h for h in V.houses if h.get("side") == 1 and h["u"] < 0.8]
    def blocked(p, q):
        for k in range(1, 24):
            t = k / 24
            x, y, z = (p[i] + (q[i] - p[i]) * t for i in range(3))
            y -= 0.9 * math.sin(math.pi * t)
            if y < gy(x, z) + 1.5:
                return True
            for h in clings:
                F = h["frame"]
                lx = (x - F.o[0]) * F.fx[0] + (z - F.o[2]) * F.fx[1]
                lz = (x - F.o[0]) * F.fz[0] + (z - F.o[2]) * F.fz[1]
                if abs(lx) < h["w"] / 2 + 0.4 and -h["d"] - 0.4 < lz < 0.5 and y < F.o[1] + h["height"] + 0.5:
                    return True
        return False
    tries = 0
    while len(V.lines) < 44 and tries < 2000:
        tries += 1
        ua = wr.uniform(0.01, 0.79)
        ub = ua + wr.uniform(0.25, 0.55) * wr.choice([-1, 1])
        if not 0.01 < ub < 0.79:
            continue
        def anchor(u):
            px, pz = alley_pt(u)
            n = outward(u)
            off = width(u) / 2 + 0.15
            return (px - n[0] * off, alley_h(u) + wr.uniform(1.8, 4.8), pz - n[1] * off)
        a, b = anchor(ua), anchor(ub)
        L = math.dist(a, b)
        if L < 8 or L > 36:
            continue
        if blocked(a, b):
            continue
        q = quarter(min(ua, ub))
        kind = wr.choices(["lantern", "laundry", "pennant"], weights=[3 + q, 2, 2])[0]
        V.lines.append({"a": [round(c, 2) for c in a], "b": [round(c, 2) for c in b], "sag": round(min(1.6, L * 0.05), 2), "kind": kind,
                        "n": int(L / {"lantern": 1.6, "laundry": 0.75, "pennant": 0.85}[kind]), "seed": wr.randrange(1 << 20)})


# ---- the courtyard, the pavilion, the docks, Gull Rock Light ---------------------------------------------------------------

def courtyard(V):
    P = V.p
    cx, cz = COURT
    hx, hz = COURT_HALF
    F = Frame(cx, cz, H_FOOT, (0, 1))
    g, gd = "mass_c", "det_c"
    # the sea rail along the south edge and the south part of the east side; the side walls to the north carry the lanterns
    V.rail(gd, F, -hx, hx, hz - 0.1)
    V.solids.append((cx, cz + hz - 0.1, hx, 0.12, 0, 1))
    zs = -3.5            # north of this the side walls may stand taller than the rail: outside the arch's view cone
    rz0, rz1 = RAMP[1] - cz - 0.15, RAMP[3] - cz + 0.15          # where the ramp to the docks leaves the east side
    for sx in (-1, 1):
        x = sx * (hx - 0.1)
        z_end = zs if sx < 0 else rz0
        P.box(g, "stone", F, (x, 1.2, (-hz + z_end) / 2), (0.5, 2.4, z_end + hz))
        V.solids.append((cx + x, cz + (-hz + z_end) / 2, (z_end + hz) / 2, 0.25, 1, 0))
        V.lantern(gd, Frame(cx + x, cz + z_end - 1.2, H_FOOT, (-sx, 0)), 0, 1.9, 0.3)
        V.lantern(gd, Frame(cx + x, cz - hz + 1.5, H_FOOT, (-sx, 0)), 0, 1.9, 0.3)
    # the rails: the west side south of the wall, the east side south of the ramp
    for (sx, z0_) in ((-1, zs), (1, rz1)):
        x = sx * (hx - 0.1)
        L = hz - z0_
        V.rail(gd, Frame(cx + x, cz + (z0_ + hz) / 2, H_FOOT, (sx, 0)), -L / 2 + 0.1, L / 2 - 0.1, 0)
        V.solids.append((cx + x, cz + (z0_ + hz) / 2, L / 2, 0.12, 1, 0))
    # the wind-bent pine: by the west wall, outside the view cone
    px, pz = cx - hx + 1.4, cz - 5.8
    Fp = Frame(px, pz, H_FOOT, (0, 1))
    for k in range(5):
        P.cyl(gd, "bark", Fp, (-0.18 * k, 0.9 * k, 0.05 * k), 0.2 - 0.025 * k, 0.95, sides=7)
    for (dx, dy, r) in ((-0.9, 4.2, 1.4), (-1.6, 4.6, 1.0), (-0.2, 4.0, 1.1), (-1.2, 3.6, 0.9)):
        P.cyl(gd, "needle", Fp, (dx, dy, 0), r, 0.6, sides=8, r_top=r * 0.55)
    V.circles.append((px, pz, 0.5))
    # the hull pavilion (C5): an old fishing boat turned keel-up on six carved ship-bone posts, 7 m long, its keel a sight line
    # pointed straight at Gull Rock Light; a bench ring under it facing the water, the rail ring round it, open to the arch
    F = Frame(PAV[0], PAV[1], H_FOOT, (0, 1))       # +z is south, along the keel toward the light
    toward = (LIGHT[0] - PAV[0], LIGHT[1] - PAV[1])
    Fk = Frame(PAV[0], PAV[1], H_FOOT, toward)
    P.cyl(g, "stone", Frame(PAV[0], PAV[1], H_FOOT - 0.55, (0, 1)), (0, 0, 0), 3.9, 0.58, sides=10)
    posts = [(sx * 1.55, zz) for zz in (-2.7, 0.0, 2.7) for sx in (-1, 1)]
    for (x, z) in posts:
        for k, (r_, h_) in enumerate(((0.16, 0.5), (0.13, 0.9), (0.16, 0.12), (0.12, 0.8), (0.17, 0.14), (0.14, 0.55))):
            y = sum(hh for _, hh in ((0.16, 0.5), (0.13, 0.9), (0.16, 0.12), (0.12, 0.8), (0.17, 0.14), (0.14, 0.55))[:k])
            P.cyl(g, "timber", Fk, (x, y, z), r_, h_, sides=8, r_top=r_ * (0.85 if k % 2 else 1.0))
        P.box(gd, "mural_oxblood", Fk, (x, 1.5, z), (0.27, 0.06, 0.27))
        c = Fk.p(x, 0, z)
        V.circles.append((c[0], c[2], 0.3))
    pavilion_hull(V, Fk, g, gd)
    # the rail ring between the posts (open on the arch side) and the benches inside it, facing out
    ring = [posts[1], posts[3], posts[5], posts[4], posts[2], posts[0]]
    for k in range(5):
        (x0, z0), (x1, z1) = ring[k], ring[k + 1]
        mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
        L = math.hypot(x1 - x0, z1 - z0)
        nrm = ((z1 - z0) / L, -(x1 - x0) / L)
        if nrm[0] * mx + nrm[1] * mz < 0:
            nrm = (-nrm[0], -nrm[1])
        pc = Fk.p(mx, 0, mz)
        wn = Fk.d(nrm[0], 0, nrm[1])
        Fr = Frame(pc[0], pc[2], H_FOOT + 0.15, (wn[0], wn[2]))
        V.rail(gd, Fr, -L / 2 + 0.14, L / 2 - 0.14, 0)
        P.box(gd, "oak", Fr, (0, 0.45, -0.45), (L - 0.4, 0.07, 0.42))
        V.solids.append((pc[0] - wn[0] * 0.2, pc[2] - wn[2] * 0.2, L / 2, 0.42, wn[0], wn[2]))
    V.lantern(gd, Fk, 0, 2.55, 0, wall=False)
    V.socket("seat", Fk.p(0, 0.6, 2.2), 0.0, note="the pavilion bench at the bow, facing the sea: at dusk, watch Gull Rock Light come on")
    V.socket("seat", Fk.p(-1.0, 0.6, 0.0), 0.0, note="the pavilion's west bench: look back at the whole of Corvain stacked up the knoll")
    V.socket("machine", Fk.p(0, 2.6, -1.0), 0.0, note="the pavilion's wind chimes, hung from a thwart under the hull (pull the cord)")
    V.socket("machine", (COURT[0] + COURT_HALF[0] - 0.9, H_FOOT + 0.95, COURT[1] + COURT_HALF[1] - 0.15), 0.0,
             note="a brass spyglass lying along the sea rail's top (keep it under 1.05 m: it is in the view cone), pointed at Gull Rock Light")
    V.socket("nospawn", (END[0], H_FOOT, END[1] + 1.0), 0.0, cone=100, toward=[0.0, 1.0],
             note="the view cone from the arch toward the sea (100 degrees): no villagers, stalls or interactables taller than the 0.95 m rail")
    V.ix.append(thing("look out to sea", F.p(0, 1.4, 3.2), "The whole grey-green sea, and Gull Rock Light on its rock, framed by the pavilion's front posts, the old boat's keel pointing at it like a finger. "
                      "Behind you, all of Corvain climbs the knoll, window over window.",
                      "The view from the bottom of the corkscrew: the sea and Gull Rock Light ahead, all of Corvain behind", 2.8))


def pavilion_hull(V, F, g, gd):
    """the upturned boat: a lofted clinker hull, keel up, gunwales resting on the posts at 3.1 m; tar-black with one old stripe
    of hull paint, replaced planks patched with pearl scales; the keel runs on past the bow like a sight line"""
    P = V.p
    st, length, beam = 11, 7.0, 3.7
    base = 3.1
    prof = []
    for i in range(st):
        t = i / (st - 1)
        zz = -length / 2 + length * t
        half = beam / 2 * math.sin(math.pi * (0.04 + 0.92 * t)) ** 0.55
        sheer = 0.25 * (abs(t - 0.5) * 2) ** 2
        depth = 1.25 * math.sin(math.pi * (0.06 + 0.88 * t)) ** 0.45
        prof.append([(half * (k - 4) / 4, base - sheer + depth * math.cos(math.pi / 2 * (k - 4) / 4) ** 0.7, zz) for k in range(9)])
    for i in range(st - 1):
        for k in range(8):
            a, b, c, d = prof[i][k], prof[i + 1][k], prof[i + 1][k + 1], prof[i][k + 1]
            m = "hull" if (i * 3 + k) % 7 else roof_mat("slate", 0)
            if (i, k) in ((3, 2), (6, 5), (7, 1), (4, 6)):
                m = roof_mat("cedar", 2)
            P.tri(g, m, F, [a, b, c, d], both=True)
    for i in range(st - 1):         # a band of faded hull paint along each side, just above the gunwale
        for k in (0, 8):
            a, b = prof[i][k], prof[i + 1][k]
            k2 = 1 if k == 0 else 7
            c, d = prof[i + 1][k2], prof[i][k2]
            mid_ = lambda p, q: tuple(p[j] + (q[j] - p[j]) * 0.35 for j in range(3))
            P.tri(gd, "mural_teal", F, [mid_(a, d), mid_(b, c), mid_(b, c)[:1] + (mid_(b, c)[1] + 0.12,) + mid_(b, c)[2:], mid_(a, d)[:1] + (mid_(a, d)[1] + 0.12,) + mid_(a, d)[2:]], both=True)
    top = max(p[1] for row in prof for p in row)
    P.box(g, "timber", F, (0, top + 0.08, 0.7), (0.18, 0.2, length + 1.6))       # the keel, run on past the bow: the sight line
    P.box(g, "timber", F, (0, top - 0.05, length / 2 + 1.45), (0.14, 0.32, 0.18))
    for zz in (-2.4, 0.0, 2.4):     # thwarts under the hull, resting on the posts
        P.box(gd, "oak", F, (0, base + 0.05, zz), (3.3, 0.12, 0.2))
    V.signs.append({"text": "MARY ROSALIND", "sub": "", "pos": [round(c, 3) for c in F.p(1.62, base + 0.35, -1.2)], "yaw": round(yaw_of(F.d(1, 0, 0)[0::2]), 4),
                    "board": [1.6, 0.2], "lift": 0.0, "shape": "fragment", "faded": True})


def boat(V, x, z, yaw, length, beam, colour, grp, y, mast):
    """a clinker boat: a lofted hull (stations along x, a round V in section), gunwales, thwarts; a mast with its sail furled"""
    F = Frame(x, z, y, (math.sin(yaw), math.cos(yaw)))
    P = V.p
    st = 9
    prof = []
    for i in range(st):
        t = i / (st - 1)
        xx = -length / 2 + length * t
        half = beam / 2 * math.sin(math.pi * (0.06 + 0.88 * t)) ** 0.6
        sheer = 0.7 + 0.28 * (abs(t - 0.5) * 2) ** 2
        depth = 0.6 * math.sin(math.pi * (0.08 + 0.84 * t)) ** 0.5
        prof.append([(xx, sheer - depth * math.cos(math.pi / 2 * (k - 3) / 3) ** 0.8, half * (k - 3) / 3) for k in range(7)])
    for i in range(st - 1):
        for k in range(6):
            a, b, c, d = prof[i][k], prof[i + 1][k], prof[i + 1][k + 1], prof[i][k + 1]
            P.tri(grp, colour, F, [a, b, c, d], both=True)
    for k in (0, 6):
        for i in range(st - 1):
            p0, p1 = prof[i][k], prof[i + 1][k]
            seg = math.hypot(p1[0] - p0[0], p1[2] - p0[2])
            P.box(grp, "oak", F, ((p0[0] + p1[0]) / 2, max(p0[1], p1[1]) + 0.03, (p0[2] + p1[2]) / 2), (seg + 0.05, 0.07, 0.08), roty(-math.atan2(p1[2] - p0[2], p1[0] - p0[0])))
    for t in (-0.2, 0.15):
        P.box(grp, "oak", F, (length * t, 0.55, 0), (0.25, 0.05, beam * 0.8))
    if mast:
        P.cyl(grp, "oak", F, (length * 0.12, 0.3, 0), 0.06, 4.2, sides=6)
        P.cyl(grp, "canvas", F, (length * 0.12 - 0.1, 1.6, 0), 0.13, 2.4, sides=6)
        P.box(grp, "oak", F, (length * 0.12 - 1.0, 1.55, 0), (2.0, 0.06, 0.06))


def docks(V):
    P = V.p
    g, gd = "mass_d", "det_d"
    x0, z0, x1, z1 = QUAY
    F = Frame(0, 0, 0, (0, 1))
    # the quay: a stone platform with a dressed face down to the water, a coping, bollards
    P.box(g, "stone", F, ((x0 + x1) / 2, (DOCK_Y + SEA - 2) / 2, (z0 + z1) / 2), (x1 - x0, DOCK_Y - SEA + 2.0, z1 - z0))
    P.box(g, "stone", F, ((x0 + x1) / 2, DOCK_Y + 0.08, z1 - 0.2), (x1 - x0, 0.16, 0.45))
    P.box(g, "stone", F, (x1 - 0.2, DOCK_Y + 0.08, (z0 + z1) / 2), (0.45, 0.16, z1 - z0))
    for bx in np.arange(x0 + 2.0, x1, 4.0):
        P.cyl(gd, "iron", F, (bx, DOCK_Y, z1 - 0.45), 0.15, 0.45, sides=8, r_top=0.19)
        V.circles.append((bx, z1 - 0.45, 0.25))
    # the ramp down from the courtyard: a stone causeway with steps let into it, and the rail kit on its sea side
    rx0, rz0, rx1, rz1 = RAMP
    n = 14
    for k in range(n):
        t0 = k / n
        xa = rx0 + (rx1 - rx0) * (k + 0.5) / n
        y = H_FOOT + (DOCK_Y - H_FOOT) * (k + 0.5) / n
        P.box(g, "stone", F, (xa, y - 1.5, (rz0 + rz1) / 2), ((rx1 - rx0) / n + 0.02, 3.0, rz1 - rz0))
    L = math.hypot(rx1 - rx0, H_FOOT - DOCK_Y)
    ang = math.atan2(H_FOOT - DOCK_Y, rx1 - rx0)
    for zz in (rz1 + 0.1,):
        P.box(gd, "oak", F, ((rx0 + rx1) / 2, (H_FOOT + DOCK_Y) / 2 + 0.95, zz), (L, 0.07, 0.14), rotz(-ang))
        for k in range(int(L / 1.2) + 1):
            t = k / int(L / 1.2)
            P.box(gd, "timber", F, (rx0 + (rx1 - rx0) * t, H_FOOT + (DOCK_Y - H_FOOT) * t + 0.48, zz), (0.12, 0.96, 0.12))
        V.solids.append(((rx0 + rx1) / 2, zz, (rx1 - rx0) / 2, 0.1, 0, 1))
    # three timber piers out into the bay on piles, a lamp at each end
    for (px, ln) in PIERS:
        Fp = Frame(px, z1, DOCK_Y, (0, 1))
        nb = int(ln / 0.35)
        for i in range(nb):
            P.box(g, "planks", Fp, (0, -0.02, (i + 0.5) * ln / nb), (2.0, 0.1, ln / nb - 0.03))
        for zz in np.arange(0.6, ln, 2.4):
            for sx in (-0.9, 0.9):
                P.cyl(g, "pile", Fp, (sx, SEA - 2.0 - DOCK_Y, zz), 0.15, DOCK_Y - SEA + 2.5, sides=7)
        lp = Fp.p(0.8, 0, ln - 0.4)
        P.cyl(gd, "iron", Fp, (0.8, 0, ln - 0.4), 0.06, 2.6, sides=6)
        V.lantern(gd, Fp, 0.8, 2.45, ln - 0.4, wall=False)
        V.circles.append((lp[0], lp[2], 0.2))
        V.socket("seat", Fp.p(0, 0.05, ln - 0.6), 0.0, note="sit on the end of the pier, feet over the water")
    # four boats, two shapes, recoloured: rowing boats along the piers, two with masts
    spots = [(PIERS[0][0] + 1.9, z1 + 6.0, 0.02, 5.0, 1.7, False), (PIERS[1][0] - 1.9, z1 + 8.5, -0.03, 6.4, 2.1, True),
             (PIERS[1][0] + 1.9, z1 + 5.0, 0.04, 5.2, 1.8, False), (PIERS[2][0] + 2.0, z1 + 7.0, -0.05, 6.2, 2.0, True)]
    for i, (bx, bz, yaw, ln, bm, mast) in enumerate(spots):
        boat(V, bx, bz, yaw, ln, bm, BOATS[i], gd, SEA + 0.02, mast)
    # crates, barrels, a net rack, lobster pots
    for k, bx in enumerate(np.arange(x0 + 1.5, x1 - 1.0, 2.2)):
        if k % 3 == 1:
            continue
        bz = z0 + 0.9
        if k % 2:
            P.cyl(gd, "oak", F, (bx, DOCK_Y, bz), 0.3, 0.85, sides=10)
            P.cyl(gd, "iron", F, (bx, DOCK_Y + 0.65, bz), 0.31, 0.05, sides=10)
        else:
            P.box(gd, "planks", F, (bx, DOCK_Y + 0.3, bz), (0.6, 0.6, 0.6), roty(k))
        V.circles.append((bx, bz, 0.45))
    rx = x0 + 8.0
    Fr = Frame(rx, z0 + 3.2, DOCK_Y, (0, 1))
    for sx in (-2.5, 0.0, 2.5):
        P.box(gd, "timber", Fr, (sx, 1.2, 0), (0.14, 2.4, 0.14))
    P.box(gd, "timber", Fr, (0, 2.3, 0), (5.4, 0.1, 0.1))
    P.tri(gd, "net", Fr, [(-2.4, 2.25, 0.03), (2.4, 2.25, 0.03), (2.2, 0.7, 0.15), (-2.3, 0.9, 0.18)])
    for xx in np.arange(-2.2, 2.3, 0.55):
        P.box(gd, "wash_b", Fr, (xx, 2.15, 0.05), (0.12, 0.12, 0.12))
    V.solids.append((rx, z0 + 3.2, 2.8, 0.3, 0, 1))
    V.socket("machine", Fr.p(0, 1.2, 0.6), 0.0, note="the net rack: help mend a hole, or untangle a crab")
    # the harbour master's hut, at the quay's north-east corner
    hx, hz = x1 - 4.0, z0 + 2.2
    Fh = Frame(hx, hz, DOCK_Y + 0.05, (0, 1))
    hr = random.Random("corvain-%d-harbour" % SEED)
    hopt = {"wall": wall_mat("seaglass", 3), "jets": [0.0], "fh": 2.7, "floors": 1, "loft": True, "accent": "oxblood", "accent_on": "door",
            "base": 0.5, "braces": True, "shutters": True, "boxes": 1, "pitch": math.radians(58), "sag": 0.12, "flare": 0.2,
            "roof_mat": roof_mat("copper", 3), "eave": 0.35, "feature": "none", "wild": None, "side_sign": 1, "shop": None,
            "round": True, "leaded": False, "motif": "fish", "chimneys": [(1.2, math.radians(6))], "sign_left": False,
            "grp": "mass_d", "grpd": "det_d"}
    hopt["plans"] = [[(-1.1, 0.9, "door"), (0.6, 0.7, "win"), (1.5, 0.55, "win")]]
    info = build_house(V, Fh, 1.0, 4.2, 3.4, hopt, hr)
    V.solids.append((hx, hz - 1.7, 2.1, 1.7, 0, 1))
    for c in info["chimneys"]:
        V.chimneys.append(c + list(SMOKE["Harbour Master"]))
    V.signs.append({"text": "Harbour Master", "sub": "Tides chalked daily. Complaints to the gulls.", "pos": [round(c, 3) for c in Fh.p(0.8, 2.2, 0.08)], "yaw": 0.0, "board": [1.6, 0.5], "lift": 0.01})
    V.socket("board", Fh.p(1.6, 0, 0.6), 0.0, note="the harbour master's tide chalkboard")
    V.socket("crowd", Fh.p(-0.8, 0, 1.2), 0.0, note="the harbour master's spot by the hut door (named resident)")
    V.houses.append(dict(info, u=1.0, side=0, w=4.2, d=3.4, frame=Fh, front=(0, 1), shop="Harbour Master", name="Harbour Master's Hut", quarter=4))
    # the shore steps at the far end, going down off the quay's east edge to the shore
    Fs = Frame(x1, z0 + 2.0, DOCK_Y, (1, 0))
    for k in range(6):
        P.box(g, "stone", Fs, (0, -0.18 * k - 0.09, 0.3 * k + 0.15), (1.6, 0.18, 0.3))
    V.socket("door", Fs.p(0, 0, 0.4), yaw_of((1, 0)), note="the shore steps: the way down to the shore zone (built later)")
    V.ix.append(thing("go down the shore steps", Fs.p(0, 1.0, 0.2),
                      "The steps go down to the shingle, but the tide is right up over them tonight. Another time."))
    V.lamps.append([round(c, 2) for c in Fs.p(0, 2.0, 0)])
    # the docks' lamps on posts along the quay
    for bx in (x0 + 3.0, x0 + 13.0):
        Fl = Frame(bx, z0 + 0.6, DOCK_Y, (0, 1))
        P.cyl(gd, "iron", Fl, (0, 0, 0), 0.07, 2.9, sides=6)
        V.lantern(gd, Fl, 0, 2.75, 0, wall=False)
        V.circles.append((bx, z0 + 0.6, 0.2))
    for k, (px, ln) in enumerate(PIERS):
        V.socket("pet", (px, DOCK_Y, z1 + ln * 0.5), 0.0, animal="seal" if k == 1 else "gull",
                 note="a seal that visits the middle pier" if k == 1 else "a gull on a pile")


def headland(V):
    """what you see beyond the village (art 4: the forest behind; 5.2: the sea at the end): dark firs crowding the neck,
    ragged sea stacks close in, and wooded mountains standing out of the water to the west, north and east, paler the
    farther off. South is left open for the light."""
    P = V.p
    q = random.Random("corvain-%d-headland" % SEED)
    W = Frame(0.0, 0.0, 0.0, (0, 1))

    def fir(x, y, z, h, grp="land", needle="needle", trunk=True):
        F = Frame(x, z, y, (0, 1))
        if trunk:
            P.cyl(grp, "bark", F, (0, 0, 0), h * 0.035, h * 0.34, sides=5)
        for at, r, tall in ((0.18, 0.21, 0.36), (0.41, 0.165, 0.34), (0.62, 0.115, 0.38)):
            P.cyl(grp, needle, F, (0, h * at, 0), h * r, h * tall, sides=6, r_top=h * r * 0.08)

    def crag(grp, m, x, z, base, radius, height, levels, segs, jitter):
        """a broken rock or mountain: jittered rings (height fraction, radius fraction) closed to an off-centre peak.
        Returns its faces, so things can stand on them."""
        turn = q.uniform(0, 6.283)
        rings = []
        for hf, rf in levels:
            ring = []
            for k in range(segs):
                a = turn + 6.283 * (k + q.uniform(-0.28, 0.28)) / segs
                r = radius * rf * (1 + q.uniform(-jitter, jitter))
                y = base + height * hf * (1 + (q.uniform(-jitter, jitter) * 0.6 if hf else 0))
                ring.append(np.array((x + r * math.cos(a), y, z + r * math.sin(a))))
            rings.append(ring)
        top = np.array((x + q.uniform(-0.12, 0.12) * radius, base + height, z + q.uniform(-0.12, 0.12) * radius))
        faces = []
        for lo, hi in zip(rings, rings[1:]):
            for k in range(segs):
                n = (k + 1) % segs
                faces += [(lo[k], lo[n], hi[n]), (lo[k], hi[n], hi[k])]
        faces += [(rings[-1][k], rings[-1][(k + 1) % segs], top) for k in range(segs)]
        for a, b, c in faces:
            out = (a + b + c) / 3 - np.array((x, base, z))
            if np.dot(-np.cross(b - a, c - a), out) < 0:
                b, c = c, b
            P.tri(grp, m, W, [tuple(float(v) for v in p_) for p_ in (a, b, c)], both=False)
        return faces

    # the neck: a wood, not a lawn
    trees = []
    while len(trees) < 260:
        x, z = q.uniform(5, 85), q.uniform(-99, 34)
        y = gy(x, z)
        if y < H_TOP - 3 or math.hypot(x - CX, z - CZ) < 31 or (abs(x - GATE_LAND[0]) < 6 and z > GATE_LAND[1] - 14):
            continue
        if any(abs(x - a) < 2.6 and abs(z - b) < 2.6 for a, b in trees):
            continue
        trees.append((x, z))
        fir(x, y - 0.4, z, q.uniform(6.0, 12.0))
    # sea stacks off the west and north-east shore: a broken pillar, its smaller neighbour, a skerry at the foot
    for (x, z, r, h) in ((-12, 62, 5.0, 13), (-30, 36, 3.6, 20), (4, 88, 2.4, 7), (-44, 84, 6.0, 17),
                         (108, 8, 4.4, 15), (126, 26, 2.6, 8), (98, -24, 5.0, 22), (-20, -18, 4.2, 16)):
        assert gy(x, z) < SEA - 1.0, (x, z)
        shape = ((0.0, 1.45), (0.2, 1.0), (0.45, 0.82), (0.68, 0.76), (0.86, 0.48))
        crag("land", "basalt", x, z, SEA - 2.5, r, h + 2.5, shape, 9, 0.24)
        a = q.uniform(0, 6.283)
        crag("land", "basalt", x + 1.5 * r * math.cos(a), z + 1.5 * r * math.sin(a), SEA - 2.5, r * 0.5, h * q.uniform(0.35, 0.6) + 2.5,
             shape, 7, 0.28)
        crag("land", "basalt", x - 1.9 * r * math.cos(a + 0.7), z - 1.9 * r * math.sin(a + 0.7), SEA - 2.0, r * 0.7, 3.0,
             ((0.0, 1.2), (0.6, 0.8)), 7, 0.3)
        for _ in range(1 + int(r > 3.0) * 2):
            fir(x + q.uniform(-0.3, 0.3) * r, SEA + h * q.uniform(0.74, 0.84), z + q.uniform(-0.3, 0.3) * r, q.uniform(2.8, 5.0))
    # the mountains: (x, z, radius at the water, height, paleness 0..2)
    ridges = [(30, -200, 150, 96, 0), (-90, -185, 115, 66, 0), (140, -215, 100, 58, 1),
              (-300, -90, 150, 90, 1), (-330, 70, 120, 58, 1), (-360, 200, 130, 74, 1), (-520, 40, 230, 165, 2),
              (-540, 340, 200, 105, 2), (-200, -330, 210, 150, 2),
              (240, -300, 170, 112, 2), (480, -180, 190, 130, 1), (560, 40, 150, 88, 1), (640, 190, 190, 72, 2),
              (-190, 420, 90, 34, 1), (470, -20, 80, 36, 0)]
    slopes = ((0.0, 1.0), (0.07, 0.86), (0.26, 0.66), (0.48, 0.47), (0.72, 0.27), (0.9, 0.11))
    for (x, z, r, h, pale) in ridges:
        m = "far_ridge%d" % pale
        peaks = [(0, 0, r, h)] + [(q.uniform(-0.8, 0.8) * r, q.uniform(-0.55, 0.55) * r, r * q.uniform(0.4, 0.65),
                                   h * q.uniform(0.4, 0.74)) for _ in range(3)]
        for (dx, dz, rr, hh) in peaks:
            faces = crag("far", m, x + dx, z + dz, SEA - 4.0, rr, hh + 4.0, slopes, 15, 0.2)
            if pale < 2:            # the tree line bristling on the near slopes
                for _ in range(int(rr * 1.1)):
                    a, b, c = faces[q.randrange(len(faces))]
                    u, v = q.random(), q.random()
                    if u + v > 1:
                        u, v = 1 - u, 1 - v
                    at = a + (b - a) * u + (c - a) * v
                    if at[1] > SEA + 0.5:
                        fir(float(at[0]), float(at[1]) - 2.0, float(at[2]), q.uniform(7.0, 13.0), grp="far", needle=m, trunk=False)


def lighthouse(V):
    """Gull Rock Light, 1.2 km out: a silhouette (it is all you will see of it), its rock, and the Sisters' stacks to its right"""
    P = V.p
    lx, lz = LIGHT
    F = Frame(lx, lz, SEA, (0, -1))
    k_ = 1.6          # a little larger than life, so it reads at 1.2 km (the art direction's 2,000-triangle silhouette)
    P.cyl("far", "far_rock", F, (0, -2, 0), 24.0 * k_, 12.0 * k_, sides=9, r_top=11.0 * k_)
    for k in range(6):
        P.cyl("far", "far_white" if k % 2 == 0 else "far_red", F, (0, (10.0 + k * 4.0) * k_, 0), (4.2 - k * 0.3) * k_, 4.0 * k_, sides=12, r_top=(4.2 - (k + 1) * 0.3) * k_)
    P.cyl("far", "far_rock", F, (0, 34.0 * k_, 0), 3.6 * k_, 0.5 * k_, sides=12)
    P.cyl("far", "far_lamp", F, (0, 34.5 * k_, 0), 2.1 * k_, 3.0 * k_, sides=12)
    P.cyl("far", "far_red", F, (0, 37.5 * k_, 0), 2.7 * k_, 2.4 * k_, sides=12, r_top=0.3 * k_)
    for (dx, dz, r, h) in ((-150, 40, 11, 26), (-185, 20, 8, 34), (-215, 55, 9, 20)):
        P.cyl("far", "far_rock", Frame(lx + dx, lz + dz, SEA - 2, (0, 1)), (0, 0, 0), r, h, sides=7, r_top=r * 0.45)
    V.light = [round(lx, 1), round(SEA + 36.0 * 1.6, 2), round(lz, 1)]


# ---- sockets for the villager and interactables threads -------------------------------------------------------------------

def house_sockets(V):
    for i, h in enumerate(V.houses):
        F = h["frame"]
        hid = h.get("id") or "hut_%02d" % i
        h["id"] = hid
        yaw = yaw_of(h["front"])
        if h["shop"]:
            V.socket("window", h.get("bay") or (h["windows"][0] if h["windows"] else F.p(0, 1.4, 0.3)), yaw, house=hid, shop=h["shop"],
                     note="the shop window: something in it reacts when you look or press E (%s)" % h.get("window_look", ""))
            V.socket("crowd", F.p(h["w"] * 0.25, 0, 0.9), yaw, house=hid, note="the shopkeeper's doorstep spot (%s)" % h["shop"])
        elif h["windows"] and i % 3 == 0:
            V.socket("window", h["windows"][-1], yaw, house=hid, note="a window to nudge: a curtain, a face, a cat, a song")
        if h.get("side") == -1 and i % 5 == 2:
            V.socket("scaffold", h["eave"], yaw, house=hid, note="a builder's scaffold: add a curl to the railing, pick a roof colour, hang a sign (choices stay)")
        for key, kind, note in (("dormer", "window", "a dormer window high up"), ("turret", "pet", "the turret's finial: a gull lives here"),
                                ("garden", "seat", "the rooftop garden's bench"), ("mural", "look", "a painted gable"),
                                ("bridge", "window", "the bridge-house's window over the alley"), ("stair", "door", "the outside stair's first-floor door")):
            if h.get(key):
                more = {"animal": "gull"} if kind == "pet" else {}
                V.socket(kind, h[key], yaw, house=hid, note=note, **more)
        if h.get("name"):
            V.signs.append({"text": h["name"], "sub": "", "pos": [round(c, 3) for c in F.p(h["w"] / 2 - 0.55, 2.1, 0.1)], "yaw": round(yaw, 4),
                            "board": [0.9, 0.3], "small": True, "lift": 0.0})
    # down the alley: crowd spots, overheard pairs, puddles (about every 9 m, alternating sides)
    u, k = 0.02, 0
    while u < 0.985:
        px, pz = alley_pt(u)
        n = outward(u)
        t = tangent(u)
        y = alley_h(u)
        side = 1 if k % 2 else -1
        lat = width(u) / 2 - 0.7
        if k % 3 == 0:
            pair = "talk_%02d" % (k // 3)
            for sgn in (-1, 1):
                V.socket("overheard", (px - n[0] * side * lat + t[0] * 0.6 * sgn, y, pz - n[1] * side * lat + t[1] * 0.6 * sgn),
                         yaw_of((-t[0] * sgn, -t[1] * sgn)), pair=pair, note="one of a pair of villagers talking; they face each other")
        else:
            d = 1 if k % 4 < 2 else -1
            V.socket("crowd", (px - n[0] * side * lat * 0.6, y, pz - n[1] * side * lat * 0.6), yaw_of((t[0] * d, t[1] * d)),
                     note="a villager walking or standing in the alley (routes run along the alley between crowd spots)")
        if k % 5 == 3:
            V.socket("puddle", (px + n[0] * side * 0.4, y + 0.03, pz + n[1] * side * 0.4), 0.0, note="a puddle to stamp in when it rains")
        k += 1
        u += 9.0 / (alley_r(u) * TURN)
    cx, cz = COURT
    for (dx, dz) in ((-5.0, -6.5), (4.5, -7.0), (-5.5, -2.0)):
        V.socket("crowd", (cx + dx, H_FOOT, cz + dz), 0.0, note="a courtyard spot outside the view cone")
    for (dx, dz) in ((4.0, -3.0), (10.0, -4.0), (16.0, -2.0)):
        V.socket("crowd", (QUAY[0] + dx, DOCK_Y, QUAY[1] + 2.5 - dz * 0.1), 0.0, note="a fisher's spot on the quay")
    V.socket("lighter", GATE_LAND + (0,) if False else (GATE_LAND[0], H_TOP, GATE_LAND[1] + 1.5), math.pi,
             note="the lantern lighter starts here at dusk and walks down the alley tapping the jelly lanterns awake (5.5)")


def interact_markers(V):
    """where the interactables thread's sockets (data/corvain.json, docs/corvain_sockets.md) stand in this layout: wing_corvain.gd
    puts a Marker3D named socket_<id> at each, so corvain_play.gd uses them instead of its stand-ins"""
    shop = {h["shop"]: h for h in V.houses if h.get("shop")}
    def front(name, x=0.0, y=1.4, z=0.6):
        h = shop[name]
        return h["frame"].p(x, y, z)
    def at_u(u, lat=0.0, dy=0.0):
        px, pz = alley_pt(u)
        n = outward(u)
        return (px + n[0] * lat, alley_h(u) + dy, pz + n[1] * lat)
    sk = {s["id"]: s for s in V.sockets}
    deck = [Frame(cx, cz, alley_h(uc), n) for (uc, cx, cz, n) in DECKS]
    homes = [h for h in V.houses if not h.get("shop") and h["chimneys"] and 0.25 < h["u"] < 0.5]
    wand, cloak, inn = shop["Pettigrew & Fennick, Wands"], shop["Thimble & Thread, Cloaks"], shop["The Drowsy Gull"]
    sign_wand = next(s for s in V.signs if s["text"] == "Pettigrew & Fennick, Wands")
    m = {
        "rail_wand": wand["eave"], "roof_cloak": cloak["ridge"], "lamp_upper": min(V.lamps, key=lambda p: math.dist(p[:3], at_u(0.1, 0, 3.0))),
        "sign_wand": sign_wand["pos"], "window_cauldron": shop["Mortar, Pestle & Pigeon"].get("bay") or front("Mortar, Pestle & Pigeon"),
        "window_cloak": cloak.get("bay") or front("Thimble & Thread, Cloaks"), "awning_bakery": front("The Rising Loaf", 0, 2.3, 0.7),
        "box_inn": inn["windows"][-1] if inn["windows"] else front("The Drowsy Gull", 0, 4.0, 0.3), "cat_inn": inn.get("door", front("The Drowsy Gull", 0, 0, 0.9)),
        "kid_square": deck[0].p(-1.5, 0, 0.2), "busker_corner": deck[1].p(-1.8, 0, 0.0), "tea_table": front("Madame Tealeaf", 0, 0, 1.0),
        "board_square": sk["board_00"]["pos"] if "board_00" in sk else deck[2].p(2.4, 0, 0.4), "puddle_steps": at_u(0.5 + FLIGHT_U * 1.5, 0.6),
        "rope_bell": (QUAY[2] - 6.0, DOCK_Y, QUAY[1] + 4.6), "bench_pavilion": next(s["pos"] for s in V.sockets if s["kind"] == "seat" and "bow" in s["note"]),
        "lamp_landing": deck[0].p(-DECK_ALONG + 0.2, 1.55, -(DECK_JUT + KERB) / 2 - 0.05), "chimney_row": homes[0]["chimneys"][0][:3] if homes else at_u(0.4, 0, 9.0),
        "talk_gate": (GATE_LAND[0] - 1.5, H_TOP, GATE_LAND[1] + 0.5), "talk_stairs": at_u(0.75 + FLIGHT_U * 2.5, -0.4),
        "talk_bakery": front("The Rising Loaf", 0.8, 0, 1.6), "talk_inn": front("The Drowsy Gull", 1.2, 0, 1.3),
        "talk_pier": (PIERS[1][0], DOCK_Y, QUAY[3] + 4.0), "talk_market": (COURT[0] - 4.5, H_FOOT, COURT[1] - 6.5),
    }
    return {k: [round(float(c), 2) for c in list(v)[:3]] for k, v in m.items()}


# ---- the walking grid ------------------------------------------------------------------------------------------------------

def walk_grid(V, spawn):
    nx = int(SIZE / CELL) + 1
    xs = np.arange(nx) * CELL
    X, Z = np.meshgrid(xs, xs)
    Hw = walk_height(X, Z)
    Hg = ground(X, Z)
    sx_ = np.gradient(Hw, CELL, axis=1)
    sz_ = np.gradient(Hw, CELL, axis=0)
    slope = np.hypot(sx_, sz_)
    ok = (Hw > SEA + 0.6) & (slope < 0.85)
    ok[:, :2] = ok[:, -2:] = False
    ok[:2, :] = ok[-2:, :] = False
    for (cx, cz, hu, hv, fx, fz) in V.solids:
        lx = (fz, -fx)
        R = math.hypot(hu, hv) + 0.6
        i0, i1 = max(0, int((cx - R) / CELL)), min(nx, int((cx + R) / CELL) + 2)
        j0, j1 = max(0, int((cz - R) / CELL)), min(nx, int((cz + R) / CELL) + 2)
        if i0 >= i1 or j0 >= j1:
            continue
        sx, sz = X[j0:j1, i0:i1] - cx, Z[j0:j1, i0:i1] - cz
        u = sx * lx[0] + sz * lx[1]
        v = sx * fx + sz * fz
        ok[j0:j1, i0:i1] &= ~((np.abs(u) <= hu + 0.25) & (np.abs(v) <= hv + 0.25))
    for (cx, cz, r) in V.circles:
        R = r + 0.25
        i0, i1 = max(0, int((cx - R) / CELL)), min(nx, int((cx + R) / CELL) + 2)
        j0, j1 = max(0, int((cz - R) / CELL)), min(nx, int((cz + R) / CELL) + 2)
        if i0 >= i1 or j0 >= j1:
            continue
        ok[j0:j1, i0:i1] &= ~(np.hypot(X[j0:j1, i0:i1] - cx, Z[j0:j1, i0:i1] - cz) <= R)
    si, sj = int(round(spawn[0] / CELL)), int(round(spawn[1] / CELL))
    assert ok[sj, si], "the gate is not on walkable ground"
    seen = np.zeros_like(ok)
    seen[sj, si] = True
    frontier = seen.copy()
    while frontier.any():
        grow = np.zeros_like(ok)
        grow[1:, :] |= frontier[:-1, :]
        grow[:-1, :] |= frontier[1:, :]
        grow[:, 1:] |= frontier[:, :-1]
        grow[:, :-1] |= frontier[:, 1:]
        frontier = grow & ok & ~seen
        seen |= frontier
    cells = "".join(np.where(seen, "1", "0").ravel().tolist())
    wide = int(math.ceil(nx / 2.0))
    hx = np.arange(wide) * CELL * 2
    HX, HZ = np.meshgrid(hx, hx)
    heights = [round(float(v), 2) for v in walk_height(HX, HZ).ravel()]
    return {"cell": CELL, "x0": 0, "z0": 0, "nx": nx, "nz": nx, "levels": [{"y": 0, "cells": cells}], "heights": heights}, seen, ok


def reach(seen, p, k=2):
    """walkable ground within k cells of p (sockets use 1.5 m: close enough to use it)"""
    i, j = int(round(p[0] / CELL)), int(round(p[1] / CELL))
    if not (0 <= i < seen.shape[1] and 0 <= j < seen.shape[0]):
        return False
    return bool(seen[max(0, j - k):j + k + 1, max(0, i - k):i + k + 1].any())


# ---- the terrain the runtime builds: 1 m heights and what each patch is ---------------------------------------------------

T0, T1, TSTEP = -100.0, 230.0, 1.0


def terrain():
    n = int((T1 - T0) / TSTEP) + 1
    xs = T0 + np.arange(n) * TSTEP
    X, Z = np.meshgrid(xs, xs)
    H = ground(X, Z)
    gx = np.gradient(H, TSTEP, axis=1)
    gz = np.gradient(H, TSTEP, axis=0)
    slope = np.hypot(gx, gz)
    dx, dz = X - CX, Z - CZ
    r = np.hypot(dx, dz)
    a = np.arctan2(dx, -dz) % (2 * np.pi)
    paved = np.zeros_like(H, dtype=bool)
    for k in (0, 1):
        uu = (a + 2 * np.pi * k) / TURN
        okk = uu <= 1.0
        uu = np.minimum(uu, 1.0)
        rr = R_TOP + (R_FOOT - R_TOP) * uu
        paved |= okk & (np.abs(r - rr) <= _vw(uu) / 2 + 0.6) & (np.abs(H - _vh(uu)) < 0.6)
    for (p, hh, axis) in PADS:
        cx, cz, hx, hz, f = p
        paved |= (np.abs(X - cx) <= hx) & (np.abs(Z - cz) <= hz)
    cls = np.where(paved, 1, np.where(slope > 0.9, 2, np.where(H < SEA + 1.2, 3, 0))).astype(np.uint8)
    cls = np.where(r < R_POOL + 0.5, 2, cls).astype(np.uint8)
    return {"x0": T0, "z0": T0, "step": TSTEP, "n": n, "heights": base64.b64encode(H.astype("<f4").tobytes()).decode(),
            "kind": base64.b64encode(cls.tobytes()).decode(), "kinds": ["grass", "cobble", "rock", "shingle"]}


# ---- writing it out --------------------------------------------------------------------------------------------------------

GATE_THING = "go back up the forest path to the castle"
N_LAMPS = 8


def write(V):
    g = M.Glb()
    garden = json.load(open(OUT / "garden.json"))
    keep = {l["n"]: l for l in garden["lights"] if l["n"] in ("n1", "n3", "n5")}
    for nm_, p in (("n1", (CX, 40, CZ)), ("n3", (CX, 40, CZ)), ("n5", (CX, 20, CZ))):
        g.empty(nm_, p)
    lights = [keep["n1"], keep["n3"], keep["n5"]]
    # the pool of real lamp lights (5.6: about 8 within 15 m); wing_corvain.gd moves them to the jelly lanterns nearest you
    lamp_names = []
    for i in range(N_LAMPS):
        nm_ = "vl%d" % i
        g.empty(nm_, (CX, H_TOP, CZ))
        lamp_names.append(nm_)
        lights.append({"n": nm_, "type": "point", "color": [1, 0.66, 0.34], "intensity": 0, "shadow": False, "range": 7, "decay": 2})
    moods = []
    for mo in garden["moods"]:
        mo = json.loads(json.dumps(mo))
        lamp = mo["lights"].get("n121")
        new = {k: v for k, v in mo["lights"].items() if k in ("n1", "n3", "n5")}
        if lamp:
            for nm_ in lamp_names:
                l2 = dict(lamp)
                night_ = mo["id"] in ("time_night", "time_moon")      # the lamps pool softly; more washed the walls beside them to white
                l2["intensity"] = round(float(l2.get("intensity", 0)) * 0.42, 3)
                l2["range"] = 10 if night_ else 7
                l2["color"] = [1, 0.66, 0.34]
                new[nm_] = l2
        if mo["id"] in ("time_night", "time_moon"):      # a cool moon key and sky fill, so the sea and the roofs read
            new["n3"] = dict(new["n3"], intensity=2.4 if mo["id"] == "time_night" else 3.0, color=[0.66, 0.76, 1.0])
            new["n5"] = dict(new["n5"], intensity=1.3 if mo["id"] == "time_night" else 1.7, color=[0.34, 0.44, 0.74])
        mo["lights"] = new
        if mo["id"] in WEATHER:      # the garden's rain is a golden-hour rain; a sea village in weather is slate and pewter
            weather(mo)
        moods.append(mo)
    # the dark sea bed under the whole bay (the water itself is a shader plane built at run time)
    g.box("sea_bed", 100, SEA - 7.1, 500, 3000, 0.2, 3800, [0x15 / 255, 0x20 / 255, 0x24 / 255])
    g.write(OUT / f"{RID}.glb")
    spawn = (GATE_LAND[0], GATE_LAND[1] + 1.2)
    grid, seen, ok = walk_grid(V, spawn)
    gate = thing(GATE_THING, (GATE_LAND[0], H_TOP + 1.2, GATE_LAND[1] - 2.2), "")
    gate["range"] = 3.5
    ix = [gate] + V.ix
    seat = Frame(PAV[0], PAV[1], H_FOOT, (LIGHT[0] - PAV[0], LIGHT[1] - PAV[1])).p(0, 0, 2.2)
    yaw_sea = math.atan2(-(LIGHT[0] - PAV[0]), -(LIGHT[1] - PAV[1]))
    ix.append(M.sit_ix("sit on the pavilion bench", round(seat[0], 2), round(seat[2], 2), H_FOOT + 0.45, round(yaw_sea + math.pi, 4),
                       "The sea breathes in and out below you. Somewhere a gull is complaining about something."))
    data = {"id": RID, "kit": "court", "title": "Corvain", "where": "Down the forest path from the castle gates, on the coast",
            "intro": "A fishing village wound round the Lantern Well in one long cobbled corkscrew: crooked houses with pearl-scale roofs, jelly lanterns, shops, and at the bottom the sea.",
            "physical": True, "spawn": {"x": round(spawn[0], 2), "z": round(spawn[1], 2), "yaw": round(math.pi, 4), "pitch": 0.0},
            "eye": 1.62, "walk": 1.9, "run": 3.6, "fov": 70, "env": None, "grid": grid, "named": {}, "start": garden["start"], "lights": lights,
            "glows": [], "sprites": [], "points": [], "lines": [], "instances": [], "shaders": [], "spins": [], "sways": [], "hidden": [],
            "labels": [i["label"] for i in ix], "enabled": [True] * len(ix), "ix": ix, "moods": moods}
    (OUT / f"{RID}.json").write_text(json.dumps(data, separators=(",", ":")), encoding="utf-8")
    scene = f'[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://scripts/wing.gd" id="1"]\n\n[node name="{RID}" type="Node3D"]\nscript = ExtResource("1")\nid = "{RID}"\n'
    (GAME / "scenes/wings" / f"{RID}.tscn").write_text(scene)
    groups = {}
    for (grp, m), d in sorted(V.p.g.items()):
        e = groups.setdefault(grp, {})
        e[m] = {k: b64(v) for k, v in d.items() if v}
    life = {"about": "Written by scripts/godot/make_village.py (art direction 5 and 8). scripts/wing_corvain.gd builds the village from it at run time.",
            "seed": SEED, "mats": MATS, "groups": groups, "terrain": terrain(),
            "signs": V.signs, "chimneys": V.chimneys, "lamps": V.lamps, "lines": V.lines,
            "light": [round(c, 2) for c in V.light], "sea": SEA, "pool": [CX, POOL_Y, CZ, R_POOL], "knoll": [CX, CZ],
            "court": [round(COURT[0], 2), H_FOOT, round(COURT[1], 2)], "pavilion": [round(PAV[0], 2), H_FOOT, round(PAV[1], 2)],
            "spawn": [round(spawn[0], 2), H_TOP, round(spawn[1], 2)], "markers": interact_markers(V)}
    (GAME / "data/corvain_village.json").write_text(json.dumps(life, separators=(",", ":")), encoding="utf-8")
    for s in V.sockets:
        p = s["pos"]
        s["reachable"] = reach(seen, (p[0], p[2]), 6) if s["kind"] not in ("pet", "nospawn", "look", "window", "washing") else None
    sk = {"about": "Corvain's socket points (scripts/godot/make_village.py): where interactables, overheard conversations and crowd villagers go. "
                   "Ids are stable for the same seed; pos is [x, y, z] in the corvain room's metres (y is the ground or the seat); yaw turns +z to "
                   "face the way the thing faces (0 = facing +z). reachable: whether you can walk up to it (null for things you only look at). "
                   "The 'nospawn' socket is the courtyard's 100 degree view cone: keep villagers and props out of it. kinds: "
                   + ", ".join(sorted({s['kind'] for s in V.sockets})) + ".",
          "houses": [{"id": h["id"], "name": h.get("name", ""), "shop": h["shop"] or "", "door": [round(c, 2) for c in h.get("door", h["frame"].p(0, 0, 0.9))], "yaw": round(yaw_of(h["front"]), 4),
                      "side": h["side"], "quarter": h["quarter"], "floors": h["floors"], "wild": h.get("wild")} for h in V.houses],
          "sockets": V.sockets}
    (GAME / "data/corvain_sockets.json").write_text(json.dumps(sk, indent=1), encoding="utf-8")
    return data, seen, spawn


def merge_castle(spawn):
    path = GAME / "data/castle.json"
    c = json.load(open(path))
    c["rooms"][RID] = {"title": "Corvain", "live": True, "maze": True, "outside": True, "scene": f"res://scenes/wings/{RID}.tscn",
                       "at": [-70.0, -24.0, 150.0], "size": [SIZE, 18.0, SIZE], "doors": {
        "gate": {"thing": GATE_THING, "to": "forest/corvain", "label": GATE_THING,
                 "build": [round(GATE_LAND[0], 2), H_TOP, round(GATE_LAND[1] - 2.2, 2), 0.0],
                 "wide": 2.6, "high": 3.4, "sign": "The Castle", "kind": "arch", "live": True,
                 "arrive": [round(spawn[0], 2), round(spawn[1], 2), round(math.pi, 4), 0]}}}
    # the way in is the forest path's far end (forest.gd, forest_build.gd _corvain_end): the sea terrace no longer has a village gate
    c["rooms"]["sea-terrace"]["doors"].pop("village", None)
    # the forest's end of the walk: the arch, then down into Corvain's top gate. forest.gd places you by the arch (spots.corvain_in); this arrive is only its rough place.
    c["rooms"]["forest"]["doors"]["corvain"] = {"to": f"{RID}/gate", "arrive": [-12.0, 189.5, 0.21, 0], "sign": "Corvain", "kind": "door",
                                                "note": "forest.gd: the path's far arch; you arrive at the arch looking back up the path (spots.corvain_in)"}
    json.dump(c, open(path, "w"), indent=1, ensure_ascii=False)


def sightline(V, eye, target):
    """True if the straight line from eye to target clears every house (as a box to its ridge) and the ground"""
    ex, ey, ez = eye
    tx, ty, tz = target
    for k in range(1, 400):
        t = k / 400 * 0.12           # the first 144 m are where anything could stand in the way
        x, y, z = ex + (tx - ex) * t, ey + (ty - ey) * t, ez + (tz - ez) * t
        if not (-20 < x < 150 and -20 < z < 150):
            break
        if y < gy(x, z):
            return False
        for h in V.houses:
            F = h["frame"]
            lx = (x - F.o[0]) * F.fx[0] + (z - F.o[2]) * F.fx[1]
            lz = (x - F.o[0]) * F.fz[0] + (z - F.o[2]) * F.fz[1]
            if abs(lx) < h["w"] / 2 and -h["d"] < lz < h["top_front"] + 0.3 and y < F.o[1] + h["height"]:
                return False
    return True


if __name__ == "__main__":
    V = Village()
    build_alley(V)
    alley_furniture(V)
    courtyard(V)
    docks(V)
    headland(V)
    lighthouse(V)
    house_sockets(V)
    data, seen, spawn = write(V)
    merge_castle(spawn)
    cells = data["grid"]["levels"][0]["cells"].count("1")
    wilds = {}
    for h in V.houses:
        if h.get("wild"):
            wilds[h["wild"]] = wilds.get(h["wild"], 0) + 1
    print("houses %d (inner %d, outer %d, shops %d); wildcards %s" % (len(V.houses), sum(h["side"] == 1 for h in V.houses),
          sum(h["side"] == -1 for h in V.houses), sum(bool(h["shop"]) for h in V.houses), wilds))
    print("roofs %s; walls %s" % ({k: sum(h.get("roof") == k for h in V.houses) for k in ROOFS}, {k: sum(h.get("wall") == k for h in V.houses) for k in WALLS}))
    print("windows lit %d dark %d; lamps %d; well lines %d; chimneys %d; signs %d; materials %d; groups %d" % (
        V.windows_lit, V.windows_dark, len(V.lamps), len(V.lines), len(V.chimneys), len(V.signs), len(MATS), len(V.p.g)))
    nb = sum(len(d["box"]) for d in V.p.g.values()); nc = sum(len(d["cyl"]) for d in V.p.g.values()); nt = sum(len(d["tri"]) for d in V.p.g.values())
    print("prims: %d boxes, %d cylinders, %d triangles" % (nb, nc, nt))
    print("walkable %.0f m2; sockets %d (%d reachable of %d walk-up)" % (cells * CELL * CELL, len(V.sockets), sum(bool(s["reachable"]) for s in V.sockets),
          sum(s["reachable"] is not None for s in V.sockets)))
    for p, nm in ((END, "alley foot"), (COURT, "courtyard"), ((PAV[0], PAV[1] - 3.5), "pavilion"), ((QUAY[0] + 3, QUAY[1] + 4), "quay"),
                  ((PIERS[1][0], QUAY[3] + PIERS[1][1] - 1), "middle pier end"), ((QUAY[2] - 0.6, QUAY[1] + 2.0), "shore steps"),
                  (alley_pt(0.5), "alley middle"), (alley_pt(0.9), "last quarter")) + tuple(((d_[1], d_[2]), "deck %d" % (i + 1)) for i, d_ in enumerate(DECKS)):
        print("  reach %-16s %s" % (nm, reach(seen, p)))
    lamp = (V.light[0], V.light[1], V.light[2])
    seen_from = []
    for u in np.linspace(0.0, 0.97, 50):
        px, pz = alley_pt(u)
        if sightline(V, (px, alley_h(u) + 1.62, pz), lamp):
            seen_from.append(round(float(u), 3))
    print("lighthouse visible from the alley at u =", seen_from or "nowhere", "; from the gate:",
          sightline(V, (spawn[0], H_TOP + 1.62, spawn[1]), lamp), "; from the arch:", sightline(V, (END[0], H_FOOT + 1.62, END[1] + 2.5), lamp))
    print("files: glb %.0f KB, room json %.1f MB, data %.1f MB, sockets %.0f KB" % ((OUT / f"{RID}.glb").stat().st_size / 1e3,
          (OUT / f"{RID}.json").stat().st_size / 1e6, (GAME / "data/corvain_village.json").stat().st_size / 1e6, (GAME / "data/corvain_sockets.json").stat().st_size / 1e3))
