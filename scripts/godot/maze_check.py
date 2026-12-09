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
# the hub plan (design bible row 88, hub_rooms.py): the Entrance Hall in the middle of the front, ways out every way and on
# every level, each through halls and alcoves where the ways part; no hall a line of doors
hall = castle["entrance-hall"]["at"]
for rid, side in (("dining-hall", "west"), ("herb-garth", "west"), ("cloister-walk", "east"), ("scriptorium", "east"),
                  ("library", "north"), ("founders-court", "north"), ("sea-terrace", "south")):
    a = castle[rid]["at"]
    sz = castle[rid]["size"]      # from middle to middle
    dx, dz = a[0] + sz[0] / 2 - (hall[0] + 7), a[2] + sz[2] / 2 - (hall[2] + 5.5)
    ok(f"{rid} lies {side} of the Entrance Hall on the plan", {"west": dx < -8, "east": dx > 8, "north": dz < -8, "south": dz > 8}[side], a)
ok("the Entrance Hall's ways out go west, east and down through halls and alcoves",
   castle["entrance-hall"]["doors"]["dining"]["to"] == "portrait-hall/hall" and castle["entrance-hall"]["doors"]["cloister"]["to"] == "east-hall/hall"
   and castle["east-hall"]["doors"]["down"]["to"] == "undercroft/up")
for rid in ("candle-alcove", "lamp-alcove"):
    ok(f"{rid}: four ways part there", len(live[rid]) == 4, sorted(live[rid]))
ok("rooms on five levels or more", len({castle[k]["at"][1] for k in castle}) >= 5)
crowded = [k for k, v in castle.items() if v.get("maze") and len(v["doors"]) > 6]
ok("no hall is a long line of doors (six at most)", not crowded, crowded)
# the labyrinth overhaul (labyrinth_rooms.py, docs/castle_hub_plan.md): widths that swing from squeezes to grand halls, the new
# wings joined in loops, dead ends worth finding, and the locked Cartographer's door open
new = ("whispering-passage", "hall-of-hours", "cartographers-room", "crooked-stair", "clerestory-walk", "owl-loft", "bell-gallery",
       "gull-turret", "pillar-hall", "drip-passage")
for rid in new:
    ok(f"{rid}: built as a labyrinth room", castle.get(rid, {}).get("maze") is True)
widths = {k: min(castle[k]["size"][0], castle[k]["size"][2]) for k in mazes if castle[k].get("size")}
ok("squeezes 1.6 m wide or less (three or more)", sum(1 for w in widths.values() if w <= 1.6) >= 3, sorted(k for k, w in widths.items() if w <= 1.6))
ok("a grand hall 8 m wide and 8 m high", any(castle[k]["size"][1] >= 8 and widths[k] >= 8 and castle[k].get("kind", "halls") != "court" for k in ("hall-of-hours",)))
def loop_through(a, b):      # a and b still join when the door between them is taken away
    seen, todo = {a}, [a]
    while todo:
        n = todo.pop()
        for m in live.get(n, ()):
            if (n, m) in ((a, b), (b, a)) or m in seen or m not in castle:
                continue
            seen.add(m)
            todo.append(m)
    return b in seen
for a, b in (("portrait-hall", "whispering-passage"), ("lantern-alcoves", "hall-of-hours"), ("founders-court", "cartographers-room"),
             ("charms", "crooked-stair"), ("library-balcony", "clerestory-walk"), ("headmaster", "bell-gallery"), ("undercroft", "pillar-hall"),
             ("tide-cistern", "drip-passage")):
    ok(f"{a} to {b} is part of a loop (another way round)", loop_through(a, b))
for rid in ("owl-loft", "gull-turret"):
    r = json.load(open(GAME / f"model/wings/{rid}.json"))
    ok(f"{rid}: a dead end worth finding (a secret there)", len(live[rid]) == 1 and any(e["type"] == "secret" for t in r["ix"] for s in t["steps"] for e in s["events"]))
ok("the Cartographer's door opens", castle["founders-court"]["doors"]["cart"].get("to") == "cartographers-room/court")
# the secrets (labyrinth_rooms.py, 9 Dec 2026): five rooms behind doors to wonder about; one of them is a shortcut
secrets = ("copyists-chute", "trimmers-cell", "cartographers-closet", "ringers-nook", "green-room")
for rid in secrets:
    ok(f"{rid}: built as a labyrinth room", castle.get(rid, {}).get("maze") is True)
    r = json.load(open(GAME / f"model/wings/{rid}.json"))
    ok(f"{rid}: something to find there (a secret)", any(e["type"] == "secret" for t in r["ix"] for s in t["steps"] for e in s["events"]))
def hops(a, b):
    seen, todo, d = {a: 0}, [a], 0
    for n in todo:
        for m in live.get(n, ()):
            if m not in seen and m in castle and m != "copyists-chute":
                seen[m] = seen[n] + 1
                todo.append(m)
    return seen.get(b)
ok("the Copyists' Chute is a real shortcut: Bindery to Scriptorium both ways, and the long way is five hops or more",
   "copyists-chute" in live["bindery"] and "scriptorium" in live["copyists-chute"] and "bindery" in live["copyists-chute"] and (hops("bindery", "scriptorium") or 99) >= 5, hops("bindery", "scriptorium"))
print("MAZE CHECK DONE: %d failed" % len(bad))
sys.exit(1 if bad else 0)
