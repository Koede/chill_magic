#!/usr/bin/env python3
"""Rudimentary rooms for the residents who had no room yet: Laundry, Infirmary, Headmaster's Office, Bell Tower,
Boathouse, Post Room and the Cove Hut (the Kitchen was one until Dec 2026; it is now exported from web/kitchen by
scripts/godot/export_rooms.py). Each is a plain box room (floor, four walls, ceiling, a door, a few boxy props, warm
lights) written in the same format scripts/godot/export_rooms.py makes for the other wings: model/wings/<id>.glb + .json.
wing.gd, wing_walk.gd and residents.gd load them exactly as they load the Entrance Hall. Their textures, furniture
models, small moving life and lights are laid over them in the game by scripts/room_polish.gd (scripts/godot/make_room_polish.py). Edit ROOMS below and re-run:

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
    "laundry": dict(title="The Laundry", where="Ground floor, behind the Baths", W=6.0, D=5.0, H=3.0,
        intro="Steam, soap and a long drying line of linen.",
        floor="#8a8a84", wall="#b8b2a2", light="#ffd9a0",
        props=[("copper", 1.2, 1.0, 1.4, 1.4, 1.0, "#a8683a", 0), ("tub", 3.2, 1.0, 1.4, 0.9, 0.8, "#7a6a50", 0),
               ("mangle", 5.0, 1.3, 1.0, 0.8, 1.1, "#5a4630", 0), ("line", 3.0, 3.2, 4.4, 0.04, 0.04, "#d8d0c0", 2.4),
               ("basket", 1.2, 3.6, 0.9, 0.6, 0.5, "#9a7a48", 0), ("bench", 5.2, 3.8, 1.2, 0.5, 0.45, "#6d4e30", 0)],
        seats=[("sit on the bench", 5.15, 3.95, 1.1, 0.0, -0.12), ("sit on the stool by the tub", 4.4, 2.3, 1.05, 0.75, -0.15)]),
    "infirmary": dict(title="The Infirmary", where="First floor, east wing", W=8.0, D=5.5, H=3.2,
        intro="Six white beds, a screen, and a shelf of tonics in neat rows.",
        floor="#8a7a62", wall="#d8d4c8", light="#fff0d0",
        props=[(f"bed{i}", 1.2 + i * 1.2, 0.8, 0.9, 2.0, 0.55, "#ece8de", 0) for i in range(6)] +
              [("cabinet", 7.6, 3.4, 0.5, 1.6, 1.8, "#7a5a3a", 0), ("desk", 1.5, 4.7, 1.4, 0.7, 0.8, "#6d4e30", 0),
               ("screen", 4.5, 3.2, 1.6, 0.05, 1.6, "#c8b890", 0),
               ("stool", 1.5, 4.0, 0.45, 0.45, 0.45, "#6d4e30", 0)],
        seats=[("sit on the end of a bed", 6.0, 2.2, 1.1, 3.1416, -0.1), ("sit on the nurse's stool", 1.5, 4.0, 1.0, 3.1416, -0.12)]),
    "headmaster-office": dict(title="The Headmaster's Office", where="Second floor, above the Entrance Hall", W=6.5, D=5.5, H=3.4,
        intro="A great cluttered desk, a globe, and a window full of sea.",
        floor="#5a3a28", wall="#6e5a46", light="#ffbe78",
        props=[("desk", 3.2, 1.5, 2.4, 1.1, 0.8, "#4a3020", 0), ("chair", 3.2, 0.7, 0.6, 0.6, 1.0, "#3a2a20", 0),
               ("bookcase", 0.4, 2.8, 0.4, 3.6, 2.6, "#4a3020", 0), ("globe", 5.2, 1.0, 0.7, 0.7, 1.2, "#7a6a3a", 0),
               ("armchair", 1.4, 3.7, 0.85, 0.85, 0.9, "#6a2a2a", 0), ("armchair2", 3.3, 3.7, 0.85, 0.85, 0.9, "#6a2a2a", 0),
               ("hearth", 2.2, 5.27, 1.6, 0.45, 1.25, "#8a8070", 0), ("rug", 3.2, 3.2, 3.0, 2.0, 0.02, "#7a3030", 0)],
        seats=[("sit at the Headmaster's desk", 3.2, 0.62, 0.48, 3.1416, "The chair creaks in the exact key of a man who has said 'come in' ten thousand times. The blotter is covered in tiny drawn fish."),
               ("sit in the armchair by the fire", 1.4, 3.6, 0.45, -2.8, "It has the shape of someone much larger than you. The fire pops, and the clock ticks a little slower."),
               ("sit in the other armchair", 3.3, 3.6, 0.45, 2.8, "The cushion sighs. On the arm, a ring of old tea and a pencil stub, sharpened with a knife.")]),
    "bell-tower": dict(title="The Bell Tower", where="The top of the north tower", W=4.5, D=4.5, H=4.5,
        intro="The great bell hangs above, and the clockwork ticks beside you.",
        floor="#6a6a68", wall="#8a8a84", light="#ffd090",
        things=[(3.9, 0.6, 3.7, "sit on the winding bench", "A cushion, a blanket and a mug gone lukewarm. The clockwork ticks at your shoulder, the bell hums to itself overhead, and the rain cannot find a way in."),
                (4.4, 1.5, 1.1, "look out of the little window", "Fir tops, far below, and rain going down past you to reach them. A pigeon on the sill looks in, decides you are furniture, and tucks its head away.")],
        props=[("clockwork", 2.25, 0.5, 1.6, 0.6, 1.6, "#6a5030", 0), ("bell", 2.25, 2.25, 1.2, 1.2, 1.2, "#a07a30", 2.8),
               ("rope", 2.25, 2.25, 0.08, 0.08, 2.8, "#8a7a5a", 0), ("winding bench", 3.9, 3.7, 0.9, 0.5, 0.5, "#6d4e30", 0)]),
    "boathouse": dict(title="The Boathouse", where="Down at the cove", W=7.0, D=5.5, H=3.0,
        intro="Tar, rope and the slap of water under the boards.",
        floor="#5a4a3a", wall="#7a6a52", light="#ffd8a0",
        props=[("boat", 3.5, 3.0, 4.2, 1.3, 0.7, "#2f4f66", 0), ("oars", 6.6, 2.5, 0.1, 2.2, 0.1, "#9a7a48", 1.4),
               ("rope coil", 0.9, 4.4, 0.8, 0.8, 0.4, "#a08a5a", 0), ("lockers", 0.4, 2.2, 0.5, 2.2, 1.6, "#5a4630", 0),
               ("workbench", 5.2, 0.5, 2.0, 0.7, 0.9, "#7a5a38", 0),
               ("bench", 6.65, 3.5, 0.5, 1.6, 0.5, "#a88060", 0)],
        seats=[("sit on the sea bench", 6.62, 3.5, 0.51, 1.5708, "Warm planks, the hull ticking as it bobs, and the open slip full of grey sea. Move to get up.")]),   # on the cushion, facing west over the slip
    "post-room": dict(title="The Post Room", where="Beside the Entrance Hall", W=4.5, D=4.0, H=3.0,
        intro="Pigeonholes to the ceiling, a scale, and a stack of parcels tied in string.",
        floor="#6a4a34", wall="#a08a68", light="#ffc878",
        props=[("pigeonholes", 2.25, 0.3, 3.6, 0.4, 2.4, "#5a4030", 0), ("counter", 2.25, 2.35, 2.6, 0.7, 1.0, "#7a5a38", 0),
               ("parcels", 0.8, 3.3, 1.0, 0.8, 0.7, "#b09468", 0), ("scale", 3.0, 2.35, 0.4, 0.4, 1.2, "#a07a30", 1.0),
               ("bench", 2.2, 3.78, 0.9, 0.4, 0.45, "#6d4e30", 0)],
        seats=[("sit on the waiting bench", 2.2, 3.72, 0.45, 0.0, "The bench is worn smooth by people waiting for letters. Rain ticks on the little window, and a pigeon shuffles along the top of the pigeonholes.")]),
    "cove-hut": dict(title="The Cove Hut", where="On the shingle, below the cliff path", W=4.5, D=4.0, H=2.8,
        intro="Crab pots stacked to the rafters and a kettle always on.",
        floor="#6a5a46", wall="#7a6a58", light="#ffd090",
        props=[("pots", 0.8, 1.0, 1.2, 1.2, 1.4, "#8a6a38", 0), ("stove", 3.8, 0.7, 0.7, 0.7, 1.0, "#2a2623", 0),
               ("table", 2.2, 2.8, 1.4, 0.8, 0.8, "#7a5a38", 0), ("net", 0.2, 2.8, 0.1, 2.0, 1.8, "#9a9060", 0.4),
               ("bunk", 3.9, 3.2, 1.2, 1.4, 0.6, "#6a3a30", 0)],
        seats=[("sit on the bunk", 3.9, 3.2, 1.15, 1.5708, -0.1), ("sit on the stool by the table", 3.0, 2.85, 1.0, 1.5708, -0.12)]),
}


def sit_ix(label, x, z, seat_y, yaw, say=None, secret=None, pitch=-0.12):
    """A seat you really sit on (mode "sit", as the web kitchen's benches): you are eased down to an eye 0.68 m over the
    seat at (x, z), facing yaw (0 north, pi south), and any walk key stands you up again. say/secret: what it tells you."""
    eye = round(seat_y + 0.68, 3)
    ev = [{"t": 0, "type": "secret", "text": say, "journal": secret}] if secret else ([{"t": 0, "type": "toast", "text": say}] if say else [])
    return {"label": label, "enabled": True, "kind": "point", "range": 2.6, "loop": 0, "cone": 0.6, "wide": False, "level": 0,
            "pos": [x, round(seat_y + 0.25, 3), z],
            "steps": [{"dur": 1.0, "tracks": [], "lights": [], "events": ev, "labels": {}, "enabled": {}, "mode": "sit", "level": 0,
                       "cam": [[0, x, round(eye + 0.45, 3), z, yaw, 0], [0.5, x, eye, z, yaw, pitch]],
                       "view": {"x": x, "y": eye, "z": z, "yaw": yaw, "pitch": pitch, "fov": 66}, "label": label}]}


class Glb:
    def __init__(self):
        self.nodes, self.meshes, self.mats, self.bufs, self.views, self.accs = [], [], [], bytearray(), [], []
        self.matidx = {}

    def mat(self, rgb):
        key = tuple(rgb)
        if key not in self.matidx:
            self.matidx[key] = len(self.mats)
            self.mats.append({"pbrMetallicRoughness": {"baseColorFactor": rgb + [1.0], "metallicFactor": 0.0, "roughnessFactor": 0.85}})
        return self.matidx[key]

    def box(self, name, cx, cy, cz, w, h, d, rgb):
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
        self._mesh(name, pos, nor, idx, rgb, (cx, cy, cz))

    def _mesh(self, name, pos, nor, idx, rgb, t):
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
        self.meshes.append({"primitives": [{"attributes": {"POSITION": pa, "NORMAL": na}, "indices": ia, "material": self.mat(rgb)}]})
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
    for (label, x, z, w, d, h, col, y0) in r["props"]:
        g.box("prop_" + label.replace(" ", "_"), x, y0 + h / 2, z, w, h, d, hexc(col))
        if y0 < 0.9 and h > 0.3:
            solids.append((x - w / 2, z - d / 2, x + w / 2, z + d / 2))
    # lights: n_hemi (ambient) and a few warm points
    lights = []
    g.empty("n_hemi", (W / 2, H, D / 2))
    lights.append({"n": "n_hemi", "type": "hemisphere", "color": [1.0, 0.82, 0.6], "ground": [0.25, 0.18, 0.12], "intensity": 0.7})
    lc = [int(r["light"][i:i + 2], 16) / 255 for i in (1, 3, 5)]
    for i, (lx, lz) in enumerate([(W * 0.28, D * 0.35), (W * 0.72, D * 0.35), (W * 0.5, D * 0.75)]):
        g.empty("n_lamp%d" % i, (lx, H - 0.5, lz))
        lights.append({"n": "n_lamp%d" % i, "type": "point", "color": lc, "intensity": 1.5, "shadow": i == 0,
                       "range": max(W, D) * 1.4, "decay": 2})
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
    # real seats (mode "sit": E sits you down, any walk key gets you up): (label, x, z, eye y, yaw, pitch)
    seats_ix = []
    real_seats = [s_ for s_ in r.get("seats", []) if len(s_) == 6 and isinstance(s_[5], (int, float))]
    for k, (sl, sx, sz, sy, syaw, spitch) in enumerate(real_seats):
        up = sl.replace("sit", "get up", 1)
        seats_ix.append({"label": sl, "enabled": True, "kind": "point", "range": 2.0, "loop": 0, "cone": 0.6, "wide": False, "level": 0, "pos": [sx, 0.6, sz],
            "steps": [{"dur": 1.1, "tracks": [], "lights": [], "events": [], "labels": {str(1 + k): up}, "enabled": {}, "mode": "sit", "level": 0,
                       "cam": [[0, sx, 1.6, sz, syaw, 0], [0.4, sx, sy, sz, syaw, spitch]],
                       "view": {"x": sx, "y": sy, "z": sz, "yaw": syaw, "pitch": spitch, "fov": 66}, "label": sl}]})
    sits = []   # 4-tuples: (x, z, label, text), a sit with a toast
    for (sx, sz, slabel, stext) in [q for q in r.get("seats", []) if len(q) == 4]:
        sits.append({"label": slabel, "enabled": True, "kind": "point", "range": 1.8, "loop": 0, "cone": 0.6, "wide": False, "level": 0,
                     "pos": [sx - 0.5, 0.6, sz],
                     "steps": [{"dur": 1.0, "tracks": [], "lights": [], "events": [{"t": 0, "type": "toast", "text": stext}], "labels": {},
                                "enabled": {}, "mode": "sit", "level": 0, "label": slabel,
                                "cam": [[0, sx - 0.9, 1.6, sz, -1.5708, 0.0], [1, sx - 0.3, 1.0, sz, -1.5708, 0.05]],
                                "view": {"x": sx - 0.3, "y": 1.0, "z": sz, "yaw": -1.5708, "pitch": 0.05, "fov": 70}}]})
    ix = [{"label": label, "enabled": True, "kind": "point", "range": 2.4, "loop": 0, "cone": 0.6, "wide": False, "level": 0,
           "pos": [door[0], 1.0, door[1] - 0.2],
           "steps": [{"dur": 0.6, "tracks": [], "lights": [], "events": [{"t": 0, "type": "go", "to": "circle"}], "labels": {},
                      "enabled": {}, "mode": "walk", "level": 0, "label": label}]}]
    for seat in r.get("seats", []):      # (label, x, z, seat height, yaw[, what it says]); numeric 6th = real seat above
        if len(seat) != 4 and not (len(seat) == 6 and isinstance(seat[5], (int, float))):
            ix.append(sit_ix(*seat))
    for (tx, ty, tz, tl, text) in r.get("things", []):      # things to do in the room: E reads the line
        ix.append({"label": tl, "enabled": True, "kind": "point", "range": 2.6, "loop": 0, "cone": 0.6, "wide": False, "level": 0, "pos": [tx, ty, tz],
                   "steps": [{"dur": 0.8, "tracks": [], "lights": [], "events": [{"t": 0, "type": "toast", "text": text}], "labels": {},
                              "enabled": {}, "mode": "walk", "level": 0, "label": tl}]})
    data = {"id": rid, "kit": "halls", "title": r["title"], "where": r["where"], "intro": r["intro"], "physical": False,
            "spawn": {"x": door[0], "z": D - 1.0, "yaw": 3.14159, "pitch": 0.0}, "eye": 1.6, "walk": 1.7, "run": 3.1, "fov": 70,
            "env": None, "grid": {"cell": CELL, "x0": 0, "z0": 0, "nx": nx, "nz": nz, "levels": [{"y": 0, "cells": "".join(cells)}], "heights": []},
            "named": {}, "start": {"exposure": 1.0, "bg": [0.02, 0.015, 0.012]}, "lights": lights, "glows": [], "sprites": [], "points": [],
            "lines": [], "instances": [], "shaders": [], "spins": [], "sways": [], "hidden": [],
            "labels": [i["label"] for i in ix + seats_ix + sits], "enabled": [True] * (len(ix) + len(seats_ix) + len(sits)), "ix": ix + seats_ix + sits, "moods": []}
    (OUT / f"{rid}.json").write_text(json.dumps(data, separators=(",", ":")), encoding="utf-8")
    scene = f'[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://scripts/wing.gd" id="1"]\n\n[node name="{rid}" type="Node3D"]\nscript = ExtResource("1")\nid = "{rid}"\n'
    (OUT.parents[1] / "scenes/wings" / f"{rid}.tscn").write_text(scene)
    print(rid, f"{W}x{D}", len(r["props"]), "props")


if __name__ == "__main__":
    for rid, r in ROOMS.items():
        build(rid, r)
