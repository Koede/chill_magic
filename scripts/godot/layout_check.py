#!/usr/bin/env python3
"""Static check of the castle's layout (FWI-320, part E): data/castle.json and each room's own file agree, for every room.
  - every room is reachable on foot from the Entrance Hall (doors, arches, the tower hallway and the roofs count)
  - every door that goes somewhere names a real door of that room (one that does not lead straight back is a NOTE, and
    the next check, a way back to the hall from every room, is what has to hold)
  - every way in has an arrival spot inside the room, on walkable floor, with a turn that is a number
  - no two doors of one wall overlap
  - nobody is stranded: from every room there is a way back to the Entrance Hall
  - the Great Stair's landing doors all lead to built rooms
  - every arch or open connection ("kind": "arch" | "open") records what it shows ("shows": one thing) and what it hides
    ("hides": two), the Vistas rule. Until the field is settled with the Vistas thread, one that records nothing is a NOTE.
Exit 1 if anything fails: python3 scripts/godot/layout_check.py"""
import json, pathlib, sys
from collections import deque

GAME = pathlib.Path(__file__).resolve().parents[2] / "godot/CircleRoom"
castle = json.load(open(GAME / "data/castle.json"))["rooms"]
bad = []
ONE_WAY = {("circle", "run_far"), ("circle", "run_down"), ("circle", "run_roof"), ("circle", "run_west")}      # the tower hallway's own doors


def ok(what, good, about=""):
    print(("PASS " if good else "FAIL ") + what + ("  " + str(about) if about else ""))
    if not good:
        bad.append(what)


def walkable(grid, x, z, level=0):
    i, j = round((x - grid["x0"]) / grid["cell"]), round((z - grid["z0"]) / grid["cell"])
    if not (0 <= i < grid["nx"] and 0 <= j < grid["nz"]):
        return False
    cells_of = [lv["cells"] for lv in grid["levels"]]      # (any level: a spot on an upper floor is checked in game, castle_check.gd)
    for dj in range(-4, 5):      # the nearest cell or one a hand's breadth (30 cm) away: a door's spot sits on the edge of the floor
        for di in range(-4, 5):
            if 0 <= i + di < grid["nx"] and 0 <= j + dj < grid["nz"] and any(c[(j + dj) * grid["nx"] + i + di] != "0" for c in cells_of):
                return True
    return False


def target(ref):
    room, _, door = ref.partition("/")
    return room, door, castle.get(room, {}).get("doors", {}).get(door)


# two doors in one wall never share it: their frames leave a hand's breadth of wall between them (Charms had two doors a
# foot apart, one drawn through the other, and only one of them could be looked at)
for rid, r in castle.items():
    built = [(n, d) for n, d in r.get("doors", {}).items() if "build" in d and rid != "entrance-hall"]      # (the hall's are on the round stair)
    for i, (n, d) in enumerate(built):
        for m, e in built[i + 1:]:
            a, b = d["build"], e["build"]
            if abs(a[1] - b[1]) > 2 or a[3] != b[3] or min(abs(a[0] - b[0]), abs(a[2] - b[2])) > 0.3:
                continue
            gap = max(abs(a[0] - b[0]), abs(a[2] - b[2])) - (d.get("wide", 1.4) + e.get("wide", 1.4)) / 2
            if gap < 0.3:
                ok(f"{rid}: {n} and {m} have wall between them", False, f"{gap:.2f} m")

# every door: where it goes, and that it comes back
edges = {k: set() for k in castle}
for rid, r in castle.items():
    for name, d in r.get("doors", {}).items():
        ref = d.get("to")
        if not ref:
            continue
        to_room, to_door, other = target(ref)
        if (rid, name) in ONE_WAY or rid == "circle":
            edges[rid].add(to_room)
            continue
        if other is None:
            ok(f"{rid}/{name}: goes to a door that exists", False, ref)
            continue
        edges[rid].add(to_room)
        back = other.get("to", "")
        if back != f"{rid}/{name}" and back.split("/")[0] != rid and to_room != rid and to_room != "circle":
            print(f"NOTE {rid}/{name} goes to {ref}, which leads on to {back or 'nowhere of its own'} (the way back to the hall is checked below)")

# arrival spots
for rid, r in castle.items():
    path = GAME / f"model/wings/{rid}.json"
    data = json.load(open(path)) if path.exists() else None
    for name, d in r.get("doors", {}).items():
        if "arrive" not in d:
            continue
        a = d["arrive"]
        good = len(a) in (4, 5) and all(isinstance(v, (int, float)) for v in a)      # the stair's landings add the height as a fifth
        ok(f"{rid}/{name}: arrival spot is [x, z, turn, level]", good, a)
        if good and len(a) == 4 and data is not None and "grid" in data:      # (the stair's landings are on the stair: great_stair_check.gd)
            ok(f"{rid}/{name}: you arrive on floor", walkable(data["grid"], a[0], a[1], int(a[3])), a[:2])

# the hallway of Wren Tower (circle) has no door list of its own: its doors are in "run", and the bath is its bathroom
_all = json.load(open(GAME / "data/castle.json"))
for dn, d in _all.get("run", {}).get("doors", {}).items():
    if d.get("to"):
        edges["circle"].add(d["to"].split("/")[0])
edges["circle"].add("bath")
edges["bath"].add("circle")

# the hidden ways (data/passages.json): a panel or hatch is a way on foot too, both ways, so a hidden room that has one is not stranded
for _link in json.load(open(GAME / "data/passages.json")).get("links", []):
    _ends = list(_link.get("ends", {}))
    for _a in _ends:
        for _b in _ends:
            if _a != _b:
                edges.setdefault(_a, set()).add(_b)

# nobody stranded: the hall reaches every room, every room reaches the hall
hall = "entrance-hall"
seen, todo = {hall}, deque([hall])
while todo:
    for n in edges.get(todo.popleft(), ()):
        if n in castle and n not in seen:
            seen.add(n)
            todo.append(n)
# the hallway of Wren Tower (circle) is reached through the hall's gallery door, and its roof door leads on to the roofs
unreached = sorted(k for k in castle if k not in seen)
ok("every room can be reached on foot from the Entrance Hall", not unreached, unreached)
back = {k: {v for v in edges if k in edges[v]} for k in castle}
seen2, todo = {hall}, deque([hall])
while todo:
    for n in back.get(todo.popleft(), ()):
        if n not in seen2:
            seen2.add(n)
            todo.append(n)
stranded = sorted(k for k in castle if k not in seen2)
ok("from every room there is a way back to the Entrance Hall", not stranded, stranded)

# the Great Stair's landings
stair = castle[hall].get("stair", {})
for L in stair.get("landings", []):
    for dd in L.get("doors", []):
        dn = dd.get("id")
        d = castle[hall]["doors"].get(dn)
        ok(f"stair landing {L.get('id')}: door {dn} exists and leads to a room", d is not None and (d.get("to", "").split("/")[0] in castle or d.get("closed") is not None), dn)

# arches and open connections record what they show and hide
for rid, r in castle.items():
    for name, d in r.get("doors", {}).items():
        if d.get("kind", "door") in ("arch", "open"):
            if d.get("shows") and len(d.get("hides", [])) >= 2:
                print(f"PASS {rid}/{name} ({d['kind']}): records what it shows and what it hides")
            else:      # the field is the Vistas thread's to settle ("shows": one thing, "hides": two); until it is, a note, then a FAIL
                print(f"NOTE {rid}/{name} ({d['kind']}) records no \"shows\" / \"hides\" yet")

print(f"{len(castle)} rooms, {len(bad)} failed")
sys.exit(1 if bad else 0)
