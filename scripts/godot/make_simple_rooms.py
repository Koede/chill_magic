#!/usr/bin/env python3
"""Rudimentary rooms for the residents who had no room yet: Kitchen, Laundry, Infirmary, Headmaster's Office, Bell Tower,
Boathouse, Post Room and the Cove Hut. Each is a plain box room (floor, four walls, ceiling, a door, a few boxy props, warm
lights) written in the same format scripts/godot/export_rooms.py makes for the other wings: model/wings/<id>.glb + .json.
wing.gd, wing_walk.gd and residents.gd load them exactly as they load the Entrance Hall. They are placeholders to be
replaced by real builds: the point is that every resident has a place to stand. Edit ROOMS below and re-run:

    python3 scripts/godot/make_simple_rooms.py
"""
import json, struct, pathlib, math

OUT = pathlib.Path(__file__).resolve().parents[2] / "godot/CircleRoom/model/wings"
CELL = 0.08
WALL = 0.2


def hexc(h):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [round(x ** 2.2, 4) for x in c]      # glTF colours are linear


# name, title, where, intro, W (x), D (z), H, floor, wall, light colour, props, extra lights
# prop: (label, x, z, w, d, h, colour, y0)   x,z = centre; solid props block the walk grid
ROOMS = {
    "kitchen": dict(title="The Kitchen", where="Ground floor, west of the Dining Hall", W=7.0, D=5.5, H=3.2,
        intro="Warm and busy: a black range with a low fire, copper pans on a rack, herbs drying from the beams, and something always simmering.",
        floor="#4e3c2e", wall="#8c7a5e", light="#ff9e52", ambient=0.22, lamp=0.8,
        fires=[(3.5, 0.7, 1.3, "#ff7a2a", 1.4, 4.5)],
        props=[("range", 3.5, 0.7, 2.2, 0.8, 1.0, "#2a2623", 0), ("worktable", 3.5, 3.3, 2.6, 1.0, 0.9, "#8a6a44", 0),
               ("dresser", 0.5, 2.8, 0.5, 2.4, 2.0, "#6d4e30", 0), ("larder", 6.5, 2.0, 0.5, 2.2, 2.0, "#5e4630", 0),
               ("sink", 6.5, 4.6, 0.6, 1.2, 0.9, "#9a9a92", 0), ("stool", 2.0, 4.2, 0.4, 0.4, 0.5, "#7a5a38", 0),
               # the fire shows through the range door; a hood and flue carry the smoke up into the ceiling
               ("range fire", 3.5, 1.12, 0.9, 0.04, 0.3, "#ff6a1a", 0.3, "#ff7a20"), ("range hood", 3.5, 0.5, 2.4, 0.9, 0.5, "#2f2823", 1.9),
               ("flue", 3.5, 0.35, 0.7, 0.6, 0.8, "#2f2823", 2.4), ("range plate", 3.5, 0.7, 2.3, 0.85, 0.06, "#1c1917", 1.0),
               ("kettle", 3.0, 0.65, 0.34, 0.34, 0.26, "#7a7a76", 1.06), ("stew pot", 3.9, 0.65, 0.4, 0.4, 0.3, "#b4662f", 1.06),
               # tiles behind the work, a window each side of the range
               ("tiles", 3.5, 0.03, 6.8, 0.06, 0.9, "#b0a68e", 1.0),
               ("window glass w", 1.3, 0.03, 0.9, 0.04, 1.1, "#27364d", 1.4, "#233a5a"), ("window frame w", 1.3, 0.05, 1.0, 0.05, 1.2, "#2a1c12", 1.35),
               ("window mullion w", 1.3, 0.07, 0.04, 0.03, 1.1, "#2a1c12", 1.4),
               ("window glass e", 5.4, 0.03, 0.9, 0.04, 1.1, "#27364d", 1.4, "#233a5a"), ("window frame e", 5.4, 0.05, 1.0, 0.05, 1.2, "#2a1c12", 1.35),
               ("window mullion e", 5.4, 0.07, 0.04, 0.03, 1.1, "#2a1c12", 1.4),
               # beams, a pot rack with copper hung from it, herbs drying
               ("beam 1", 3.5, 1.3, 7.0, 0.22, 0.24, "#3a2a1c", 2.96), ("beam 2", 3.5, 2.75, 7.0, 0.22, 0.24, "#3a2a1c", 2.96),
               ("beam 3", 3.5, 4.2, 7.0, 0.22, 0.24, "#3a2a1c", 2.96), ("beam ridge", 3.5, 2.75, 0.2, 5.5, 0.2, "#33251a", 2.76),
               ("pot rack", 3.5, 3.3, 2.2, 0.05, 0.05, "#1c1917", 2.35),
               ("hung pan 1", 2.7, 3.3, 0.3, 0.05, 0.3, "#b4662f", 1.98), ("hung pan 2", 3.2, 3.3, 0.26, 0.05, 0.26, "#a05a2a", 2.02),
               ("hung pan 3", 3.8, 3.3, 0.34, 0.05, 0.34, "#c27438", 1.94), ("hung ladle", 4.3, 3.3, 0.05, 0.05, 0.4, "#8a8a82", 1.95),
               ("herbs 1", 1.6, 1.3, 0.2, 0.2, 0.45, "#56773a", 2.5), ("herbs 2", 2.1, 1.3, 0.2, 0.2, 0.5, "#6a7a3a", 2.45),
               ("herbs 3", 5.0, 2.75, 0.2, 0.2, 0.45, "#7a6a3a", 2.5), ("herbs 4", 5.5, 2.75, 0.2, 0.2, 0.5, "#56773a", 2.45),
               ("herbs 5", 1.2, 4.2, 0.2, 0.2, 0.45, "#6a7a3a", 2.5),
               # jars and plates on the dresser, a board and bread on the table
               ("jar a", 0.8, 2.0, 0.14, 0.14, 0.2, "#a8743a", 1.1), ("jar b", 0.8, 2.4, 0.14, 0.14, 0.24, "#7a8a4a", 1.1),
               ("jar c", 0.8, 2.9, 0.14, 0.14, 0.2, "#9a3a2a", 1.1), ("jar d", 0.8, 3.4, 0.14, 0.14, 0.24, "#c8b070", 1.1),
               ("plates", 0.8, 2.6, 0.22, 0.3, 0.22, "#d8d0c0", 1.55), ("jar e", 0.8, 3.3, 0.14, 0.14, 0.2, "#a8743a", 1.55),
               ("cups", 0.8, 2.0, 0.12, 0.12, 0.12, "#8a9aa8", 1.55), ("tin", 0.8, 3.7, 0.16, 0.2, 0.18, "#7a3a2a", 1.55),
               ("board", 3.6, 3.2, 0.6, 0.4, 0.03, "#a07a48", 0.9), ("loaf", 3.6, 3.2, 0.3, 0.14, 0.12, "#c89858", 0.93),
               ("mixing bowl", 2.9, 3.4, 0.34, 0.34, 0.16, "#d8d0c0", 0.9), ("table pot", 4.3, 3.4, 0.3, 0.3, 0.26, "#3a3633", 0.9),
               ("candle", 4.0, 3.55, 0.06, 0.06, 0.12, "#e8dcc0", 0.9, "#ffb860"),
               # floor furniture: a rug under the stool, a barrel, sacks, kindling, the stove's wood
               ("rug", 3.5, 4.7, 2.6, 1.3, 0.02, "#6e2a26", 0.025), ("barrel", 0.9, 4.9, 0.6, 0.6, 0.8, "#6a4a2a", 0),
               ("sacks", 5.3, 0.6, 0.7, 0.5, 0.5, "#b8a47a", 0), ("woodpile", 1.7, 0.45, 0.9, 0.5, 0.6, "#5a3e26", 0),
               ("door post w", 5.3, 5.44, 0.12, 0.12, 2.2, "#3a2a1c", 0), ("door post e", 6.5, 5.44, 0.12, 0.12, 2.2, "#3a2a1c", 0),
               ("door lintel", 5.9, 5.44, 1.4, 0.16, 0.16, "#3a2a1c", 2.1)]
               + [(f"flag {i}_{j}", 0.5 + i, 0.5 + j, 0.96, 0.96, 0.02, ("#6a5646", "#5a4a3c", "#665240")[(i * 2 + j * 3) % 3], 0) for i in range(7) for j in range(6)]),
    "laundry": dict(title="The Laundry", where="Ground floor, behind the Baths", W=6.0, D=5.0, H=3.0,
        intro="Steam, soap and a long drying line of linen. (A rudimentary room, for now.)",
        floor="#8a8a84", wall="#b8b2a2", light="#ffd9a0",
        props=[("copper", 1.2, 1.0, 1.4, 1.4, 1.0, "#a8683a", 0), ("tub", 3.2, 1.0, 1.4, 0.9, 0.8, "#7a6a50", 0),
               ("mangle", 5.0, 1.3, 1.0, 0.8, 1.1, "#5a4630", 0), ("line", 3.0, 3.2, 4.4, 0.04, 0.04, "#d8d0c0", 2.4),
               ("basket", 1.2, 3.6, 0.9, 0.6, 0.5, "#9a7a48", 0), ("bench", 5.2, 3.8, 1.2, 0.5, 0.45, "#6d4e30", 0)]),
    "infirmary": dict(title="The Infirmary", where="First floor, east wing", W=8.0, D=5.5, H=3.2,
        intro="Six white beds, a screen, and a shelf of tonics in neat rows. (A rudimentary room, for now.)",
        floor="#8a7a62", wall="#d8d4c8", light="#fff0d0",
        props=[(f"bed{i}", 1.2 + i * 1.2, 0.8, 0.9, 2.0, 0.55, "#ece8de", 0) for i in range(6)] +
              [("cabinet", 7.6, 3.4, 0.5, 1.6, 1.8, "#7a5a3a", 0), ("desk", 1.5, 4.7, 1.4, 0.7, 0.8, "#6d4e30", 0),
               ("screen", 4.5, 3.2, 1.6, 0.05, 1.6, "#c8b890", 0)]),
    "headmaster-office": dict(title="The Headmaster's Office", where="Second floor, above the Entrance Hall", W=6.5, D=5.5, H=3.4,
        intro="A great cluttered desk, a globe, and a window full of sea. (A rudimentary room, for now.)",
        floor="#5a3a28", wall="#6e5a46", light="#ffbe78",
        props=[("desk", 3.2, 1.5, 2.4, 1.1, 0.8, "#4a3020", 0), ("chair", 3.2, 0.7, 0.6, 0.6, 1.0, "#3a2a20", 0),
               ("bookcase", 0.4, 2.8, 0.4, 3.6, 2.6, "#4a3020", 0), ("globe", 5.2, 1.0, 0.7, 0.7, 1.2, "#7a6a3a", 0),
               ("armchair", 5.2, 4.2, 0.9, 0.9, 0.9, "#6a2a2a", 0), ("rug", 3.2, 3.2, 3.0, 2.0, 0.02, "#7a3030", 0)]),
    "bell-tower": dict(title="The Bell Tower", where="The top of the north tower", W=4.5, D=4.5, H=4.5,
        intro="The great bell hangs above, and the clockwork ticks beside you. (A rudimentary room, for now.)",
        floor="#6a6a68", wall="#8a8a84", light="#ffd090",
        props=[("clockwork", 2.25, 0.5, 1.6, 0.6, 1.6, "#6a5030", 0), ("bell", 2.25, 2.25, 1.2, 1.2, 1.2, "#a07a30", 2.8),
               ("rope", 2.25, 2.25, 0.08, 0.08, 2.8, "#8a7a5a", 0), ("winding bench", 3.9, 3.7, 0.9, 0.5, 0.5, "#6d4e30", 0)]),
    "boathouse": dict(title="The Boathouse", where="Down at the cove", W=7.0, D=5.5, H=3.0,
        intro="Tar, rope and the slap of water under the boards. (A rudimentary room, for now.)",
        floor="#5a4a3a", wall="#7a6a52", light="#ffd8a0",
        props=[("boat", 3.5, 1.6, 4.2, 1.3, 0.7, "#2f4f66", 0), ("oars", 6.6, 2.5, 0.1, 2.2, 0.1, "#9a7a48", 1.4),
               ("rope coil", 0.9, 4.4, 0.8, 0.8, 0.4, "#a08a5a", 0), ("lockers", 0.4, 2.2, 0.5, 2.2, 1.6, "#5a4630", 0),
               ("workbench", 5.4, 4.8, 2.0, 0.7, 0.9, "#7a5a38", 0)]),
    "post-room": dict(title="The Post Room", where="Beside the Entrance Hall", W=4.5, D=4.0, H=3.0,
        intro="Pigeonholes to the ceiling, a scale, and a stack of parcels tied in string. (A rudimentary room, for now.)",
        floor="#6a4a34", wall="#a08a68", light="#ffc878",
        props=[("pigeonholes", 2.25, 0.3, 3.6, 0.4, 2.4, "#5a4030", 0), ("counter", 2.25, 2.0, 2.6, 0.7, 1.0, "#7a5a38", 0),
               ("parcels", 0.8, 3.3, 1.0, 0.8, 0.7, "#b09468", 0), ("scale", 3.0, 2.0, 0.4, 0.4, 1.2, "#a07a30", 1.0)]),
    "cove-hut": dict(title="The Cove Hut", where="On the shingle, below the cliff path", W=4.5, D=4.0, H=2.8,
        intro="Crab pots stacked to the rafters and a kettle always on. (A rudimentary room, for now.)",
        floor="#6a5a46", wall="#7a6a58", light="#ffd090",
        props=[("pots", 0.8, 1.0, 1.2, 1.2, 1.4, "#8a6a38", 0), ("stove", 3.8, 0.7, 0.7, 0.7, 1.0, "#2a2623", 0),
               ("table", 2.2, 2.8, 1.4, 0.8, 0.8, "#7a5a38", 0), ("net", 0.2, 2.8, 0.1, 2.0, 1.8, "#9a9060", 0.4),
               ("bunk", 3.9, 3.2, 1.2, 1.4, 0.6, "#6a3a30", 0)]),
}


class Glb:
    def __init__(self):
        self.nodes, self.meshes, self.mats, self.bufs, self.views, self.accs = [], [], [], bytearray(), [], []
        self.matidx = {}

    def mat(self, rgb, glow=None):
        key = (tuple(rgb), tuple(glow) if glow else None)
        if key not in self.matidx:
            self.matidx[key] = len(self.mats)
            m = {"pbrMetallicRoughness": {"baseColorFactor": rgb + [1.0], "metallicFactor": 0.0, "roughnessFactor": 0.85}}
            if glow:
                m["emissiveFactor"] = list(glow)
            self.mats.append(m)
        return self.matidx[key]

    def box(self, name, cx, cy, cz, w, h, d, rgb, glow=None):
        hx, hy, hz = w / 2, h / 2, d / 2
        faces = [((1, 0, 0), [(hx, -hy, hz), (hx, -hy, -hz), (hx, hy, -hz), (hx, hy, hz)]),
                 ((-1, 0, 0), [(-hx, -hy, -hz), (-hx, -hy, hz), (-hx, hy, hz), (-hx, hy, -hz)]),
                 ((0, 1, 0), [(-hx, hy, hz), (hx, hy, hz), (hx, hy, -hz), (-hx, hy, -hz)]),
                 ((0, -1, 0), [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz)]),
                 ((0, 0, 1), [(-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)]),
                 ((0, 0, -1), [(hx, -hy, -hz), (-hx, -hy, -hz), (-hx, hy, -hz), (hx, hy, -hz)])]
        pos, nor, idx = [], [], []
        for n, vs in faces:
            b = len(pos)
            pos += vs; nor += [n] * 4
            idx += [b, b + 1, b + 2, b, b + 2, b + 3]
        self._mesh(name, pos, nor, idx, rgb, (cx, cy, cz), glow)

    def _mesh(self, name, pos, nor, idx, rgb, t, glow=None):
        def add(data, target, ctype, count, typ, mn=None, mx=None):
            while len(self.bufs) % 4:
                self.bufs.append(0)
            self.views.append({"buffer": 0, "byteOffset": len(self.bufs), "byteLength": len(data), "target": target})
            self.bufs += data
            a = {"bufferView": len(self.views) - 1, "componentType": ctype, "count": count, "type": typ}
            if mn: a["min"], a["max"] = mn, mx
            self.accs.append(a)
            return len(self.accs) - 1
        pa = add(b"".join(struct.pack("<3f", *p) for p in pos), 34962, 5126, len(pos), "VEC3",
                 [min(p[i] for p in pos) for i in range(3)], [max(p[i] for p in pos) for i in range(3)])
        na = add(b"".join(struct.pack("<3f", *p) for p in nor), 34962, 5126, len(nor), "VEC3")
        ia = add(b"".join(struct.pack("<H", i) for i in idx), 34963, 5123, len(idx), "SCALAR")
        self.meshes.append({"primitives": [{"attributes": {"POSITION": pa, "NORMAL": na}, "indices": ia, "material": self.mat(rgb, glow)}]})
        self.nodes.append({"name": name, "mesh": len(self.meshes) - 1, "translation": list(t)})

    def empty(self, name, t):
        self.nodes.append({"name": name, "translation": list(t)})

    def write(self, path):
        while len(self.bufs) % 4:
            self.bufs.append(0)
        j = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(self.nodes)))}], "nodes": self.nodes,
             "meshes": self.meshes, "materials": self.mats, "accessors": self.accs, "bufferViews": self.views,
             "buffers": [{"byteLength": len(self.bufs)}]}
        js = json.dumps(j, separators=(",", ":")).encode()
        js += b" " * (-len(js) % 4)
        total = 12 + 8 + len(js) + 8 + len(self.bufs)
        path.write_bytes(struct.pack("<4sII", b"glTF", 2, total) + struct.pack("<I4s", len(js), b"JSON") + js
                         + struct.pack("<I4s", len(self.bufs), b"BIN\0") + bytes(self.bufs))


def build(rid, r):
    W, D, H = r["W"], r["D"], r["H"]
    g = Glb()
    fl, wl = hexc(r["floor"]), hexc(r["wall"])
    g.box("n_floor", W / 2, -0.05, D / 2, W, 0.1, D, fl)
    g.box("n_ceiling", W / 2, H + 0.05, D / 2, W, 0.1, D, hexc("#6a5a48"))
    g.box("n_wall_n", W / 2, H / 2, -WALL / 2, W + 2 * WALL, H, WALL, wl)
    g.box("n_wall_s", W / 2, H / 2, D + WALL / 2, W + 2 * WALL, H, WALL, wl)
    g.box("n_wall_w", -WALL / 2, H / 2, D / 2, WALL, H, D, wl)
    g.box("n_wall_e", W + WALL / 2, H / 2, D / 2, WALL, H, D, wl)
    # the door: south wall, near the east corner, a dark oak slab you press E at
    door = (W - 1.1, D)
    g.box("n_door", door[0], 1.05, D - 0.04, 1.0, 2.1, 0.08, hexc("#4a3020"))
    solids = []
    for (label, x, z, w, d, h, col, y0, *glow) in r["props"]:
        g.box("prop_" + label.replace(" ", "_"), x, y0 + h / 2, z, w, h, d, hexc(col), hexc(glow[0]) if glow else None)
        if y0 < 0.9 and h > 0.3:
            solids.append((x - w / 2, z - d / 2, x + w / 2, z + d / 2))
    # lights: n_hemi (ambient) and a few warm points
    lights = []
    g.empty("n_hemi", (W / 2, H, D / 2))
    lights.append({"n": "n_hemi", "type": "hemisphere", "color": [1.0, 0.82, 0.6], "ground": [0.25, 0.18, 0.12], "intensity": r.get("ambient", 0.7)})
    lc = [int(r["light"][i:i + 2], 16) / 255 for i in (1, 3, 5)]
    for i, (lx, lz) in enumerate([(W * 0.28, D * 0.35), (W * 0.72, D * 0.35), (W * 0.5, D * 0.75)]):
        g.empty("n_lamp%d" % i, (lx, H - 0.5, lz))
        lights.append({"n": "n_lamp%d" % i, "type": "point", "color": lc, "intensity": r.get("lamp", 1.5), "shadow": i == 0,
                       "range": max(W, D) * 1.4, "decay": 2})
    for j, (fx, fy, fz, fcol, fi, frange) in enumerate(r.get("fires", [])):      # extra warm points (a range's fire)
        g.empty("n_fire%d" % j, (fx, fy, fz))
        lights.append({"n": "n_fire%d" % j, "type": "point", "color": [int(fcol[k:k + 2], 16) / 255 for k in (1, 3, 5)], "intensity": fi, "shadow": False,
                       "range": frange, "decay": 2})
    g.write(OUT / f"{rid}.glb")

    nx, nz = int(W / CELL) + 1, int(D / CELL) + 1
    cells = []
    m = 0.3
    for iz in range(nz):
        for ix in range(nx):
            x, z = ix * CELL, iz * CELL
            ok = m <= x <= W - m and m <= z <= D - m
            if ok:
                for (x0, z0, x1, z1) in solids:
                    if x0 - 0.25 < x < x1 + 0.25 and z0 - 0.25 < z < z1 + 0.25:
                        ok = False
                        break
            cells.append("1" if ok else "0")
    label = "go back out"
    ix = [{"label": label, "enabled": True, "kind": "point", "range": 2.4, "loop": 0, "cone": 0.6, "wide": False, "level": 0,
           "pos": [door[0], 1.0, door[1] - 0.2],
           "steps": [{"dur": 0.6, "tracks": [], "lights": [], "events": [{"t": 0, "type": "go", "to": "circle"}], "labels": {},
                      "enabled": {}, "mode": "walk", "level": 0, "label": label}]}]
    data = {"id": rid, "kit": "halls", "title": r["title"], "where": r["where"], "intro": r["intro"], "physical": False,
            "spawn": {"x": door[0], "z": D - 1.0, "yaw": 3.14159, "pitch": 0.0}, "eye": 1.6, "walk": 1.7, "run": 3.1, "fov": 70,
            "env": None, "grid": {"cell": CELL, "x0": 0, "z0": 0, "nx": nx, "nz": nz, "levels": [{"y": 0, "cells": "".join(cells)}], "heights": []},
            "named": {}, "start": {"exposure": 1.0, "bg": [0.02, 0.015, 0.012]}, "lights": lights, "glows": [], "sprites": [], "points": [],
            "lines": [], "instances": [], "shaders": [], "spins": [], "sways": [], "hidden": [],
            "labels": [label], "enabled": [True], "ix": ix, "moods": []}
    (OUT / f"{rid}.json").write_text(json.dumps(data, separators=(",", ":")), encoding="utf-8")
    scene = f'[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://scripts/wing.gd" id="1"]\n\n[node name="{rid}" type="Node3D"]\nscript = ExtResource("1")\nid = "{rid}"\n'
    (OUT.parents[1] / "scenes/wings" / f"{rid}.tscn").write_text(scene)
    print(rid, f"{W}x{D}", len(r["props"]), "props")


if __name__ == "__main__":
    for rid, r in ROOMS.items():
        build(rid, r)
