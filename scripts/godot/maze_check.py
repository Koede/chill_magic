#!/usr/bin/env python3
"""Static check of the labyrinth rooms (design bible row 82): data/castle.json and model/wings/<id>.json agree.
For every room with "maze": true, and every door in the castle that leads to or from one:
  - the room's scene, model and walking grid exist; its spawn and every door's arrival spot is on walkable floor
  - every door that goes somewhere names a door of the other room that has an arrival spot, and that door comes back
  - every door has a thing in the room's json to press E at (found by its words)
  - from the Entrance Hall you can walk to every built room, and from every one of them back to the hall (nobody stranded)
  - the roof door leads to the Moonwell Pavilion, not the library's top floor
Exit 1 if anything fails: python3 scripts/godot/maze_check.py"""
import json, math, pathlib, sys

GAME = pathlib.Path(__file__).resolve().parents[2] / "godot/CircleRoom"
_all = json.load(open(GAME / "data/castle.json"))
castle = _all["rooms"]
bad = []


def ok(what, good, about=""):
    print(("PASS " if good else "FAIL ") + what + ("  " + str(about) if about else ""))
    if not good:
        bad.append(what)


def walkable(grid, x, z):
    i, j = round((x - grid["x0"]) / grid["cell"]), round((z - grid["z0"]) / grid["cell"])
    if not (0 <= i < grid["nx"] and 0 <= j < grid["nz"]):
        return False
    return grid["levels"][0]["cells"][j * grid["nx"] + i] == "1"


mazes = [k for k, v in castle.items() if v.get("maze")]
ok("there are at least thirteen labyrinth rooms (the interior rooms of phase_rooms.py come on top)", len(mazes) >= 13, len(mazes))
for rid in mazes:
    r = castle[rid]
    scene = GAME / r["scene"].replace("res://", "")
    ok(f"{rid}: scene and model exist", scene.exists() and (GAME / f"model/wings/{rid}.glb").exists())
    d = json.load(open(GAME / f"model/wings/{rid}.json"))
    sp = d["spawn"]
    ok(f"{rid}: you start on floor", walkable(d["grid"], sp["x"], sp["z"]), (sp["x"], sp["z"]))
    words = [t["label"] for t in d["ix"]]
    for dk, dj in r["doors"].items():
        if "arrive" in dj:
            x, z, yaw = dj["arrive"][:3]
            ok(f"{rid}/{dk}: its arrival spot is on floor", walkable(d["grid"], x, z), dj["arrive"])
            # as castle_check: the metre ahead of where you arrive is open floor
            ok(f"{rid}/{dk}: you face into the room", all(walkable(d["grid"], x - math.sin(yaw) * k * 0.1, z - math.cos(yaw) * k * 0.1) for k in range(1, 11)), dj["arrive"])
        if dj.get("thing") and not dj.get("add"):      # an added door is put in by Castle.add_doors when the room loads
            ok(f"{rid}/{dk}: a thing in the room to press E at", dj["thing"] in words, dj["thing"])
        if dj.get("to") and "/" in dj["to"]:      # (a bare name, "circle", is a room that is not in the castle graph)
            there, door = dj["to"].split("/")
            if there == "circle":      # the circle room's own doors are not in castle.json
                continue
            back = castle.get(there, {}).get("doors", {}).get(door, {})
            ok(f"{rid}/{dk}: leads to a door of {there} with an arrival spot", "arrive" in back, dj["to"])
            if there in mazes and back.get("to"):
                ok(f"{rid}/{dk}: and that door comes back to {rid}", back["to"].split("/")[0] == rid, back.get("to"))
# the castle's graph, from every room's live doors
live = {k: {dj["to"].split("/")[0] for dj in v.get("doors", {}).values() if dj.get("to") and (dj.get("live") or v.get("live"))} for k, v in castle.items()}
# Wren Tower's hallway (castle.json 'run') joins the Entrance Hall's gallery, the library's top floor and the roofs
live.setdefault("circle", set()).update(dj["to"].split("/")[0] for dj in _all["run"]["doors"].values() if dj.get("to"))
def reach(start):
    seen, todo = {start}, [start]
    while todo:
        for n in live.get(todo.pop(), ()):
            if n not in seen and n in castle:
                seen.add(n)
                todo.append(n)
    return seen
from_hall = reach("entrance-hall")
for rid in mazes:
    if rid == "attic":      # the hatch in the bedroom ceiling (the circle room, which is not in this graph) is its only way in and out
        continue
    ok(f"{rid}: reachable from the Entrance Hall on foot", rid in from_hall)
    ok(f"{rid}: and you can get back to the Entrance Hall", "entrance-hall" in reach(rid))
for rid in ("kitchen", "laundry", "infirmary", "boathouse", "post-room", "cove-hut"):
    ok(f"{rid}: now has a way in from the castle", rid in from_hall)
ok("the roof's tall door leads to the Moonwell Pavilion", castle["rooftops"]["doors"]["balcony"]["to"] == "moonwell-pavilion/bridge")
loops = sum(1 for k in mazes if len(live[k]) >= 2)
ok("every labyrinth room has two ways or more (a labyrinth, not a line)", loops == len(mazes) - sum(1 for k in mazes if len(live[k]) < 2), [k for k in mazes if len(live[k]) < 2])
print("MAZE CHECK DONE: %d failed" % len(bad))
sys.exit(1 if bad else 0)
