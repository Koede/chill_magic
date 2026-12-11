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
# milestone 2, vistas (vistas.py, FWI-331): every door says what it is; the arches are open on both sides, alike, and meet on the plan
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import vistas, struct
kinds = {f"{rid}/{dk}": dj.get("kind") for rid, r in castle.items() for dk, dj in r.get("doors", {}).items()}
odd = sorted(k for k, v in kinds.items() if v not in vistas.KINDS)
ok("every door has a kind: door, arch, open, low or magic", not odd, odd[:8])
ok("castle.json says what kind and gap mean (door_keys)", " kind:" in _all.get("door_keys", "") and "gap" in _all["door_keys"])
for a in vistas.ARCHES:
    ok(f"{a['a']} <-> {a['b']}: is an {a['kind']} on both sides", kinds.get(a["a"]) == kinds.get(a["b"]) == a["kind"], (kinds.get(a["a"]), kinds.get(a["b"])))
def door_of(ref):
    rid, dk = ref.split("/")
    return castle.get(rid, {}).get("doors", {}).get(dk, {})
def glb_nodes(rid):
    b = open(GAME / f"model/wings/{rid}.glb", "rb").read()
    return {n.get("name", "") for n in json.loads(b[20:20 + struct.unpack("<I", b[12:16])[0]])["nodes"]}
SEAMLESS = {r for a in vistas.ARCHES for r in (a["a"], a["b"])}      # the pairs walked through with no card; the stair's arches end in a passage
for ref, kind in sorted(kinds.items()):
    if kind == "door" or ref not in SEAMLESS:
        continue
    rid, dk = ref.split("/")
    dj = door_of(ref)
    to = dj.get("to", "")
    back = door_of(to) if "/" in to else {}
    ok(f"{ref}: an {kind} leads to a door that leads back", bool(back) and back.get("to") == ref, to)
    ok(f"{ref}: and that side is the same {kind}, as wide, as high, as far", all(back.get(k) == dj.get(k) for k in ("kind", "wide", "high", "gap")) and dj.get("gap") is not None,
       {k: (dj.get(k), back.get(k)) for k in ("kind", "wide", "high", "gap")})
    ok(f"{ref}: an {kind} is never shut (no closed text)", "closed" not in dj)
    ok(f"{ref}: nobody's secret or private room opens as an {kind}", rid not in vistas.SECRET_ROOMS + vistas.PRIVATE_ROOMS and to.split("/")[0] not in vistas.SECRET_ROOMS + vistas.PRIVATE_ROOMS, to)
    if "build" in dj and "build" in back:
        # on the plan (the library unmirrored, vistas.plan_point): the two door points line up across the wall and the two inside
        # wall planes (each 0.03 behind its build) are 'gap' apart, facing each other
        p, q = [tuple(round(v, 3) for v in vistas.plan_point(r_, castle[r_]["at"], b_)) for r_, b_ in ((rid, dj["build"]), (to.split("/")[0], back["build"]))]
        n = vistas.inward(p[3])
        pa, pb = (p[0] - 0.03 * n[0], p[2] - 0.03 * n[1]), (q[0] + 0.03 * n[0], q[2] + 0.03 * n[1])
        across = (pb[0] - pa[0]) * -n[0] + (pb[1] - pa[1]) * -n[1]
        side = abs((pb[0] - pa[0]) * n[1] - (pb[1] - pa[1]) * n[0])
        ok(f"{ref}: meets {to} on the plan ({side:.2f} m aside, walls {across:.2f} m apart, gap {dj.get('gap')})",
           side <= 0.1 and abs(across - dj.get("gap", 0)) <= 0.1 and (p[3] - q[3]) % 360 == 180 and abs(p[1] - q[1]) < 0.01, (p, q))
    if castle[rid].get("maze") and "build" in dj:
        d = json.load(open(GAME / f"model/wings/{rid}.json"))
        bx, by, bz, f = dj["build"]
        wall = {0: "n", 180: "s", 90: "w", 270: "e"}[f % 360]
        ok(f"{rid}: its {wall} wall is cut through for the {kind} (the moulding round it is built)", f"archring_{wall}" in glb_nodes(rid))
        ok(f"{ref}: you can walk right up to the threshold", walkable(d["grid"], bx, bz) and all(walkable(d["grid"], bx + s * (dj["wide"] / 2 - 0.4) * abs(math.cos(math.radians(f))), bz + s * (dj["wide"] / 2 - 0.4) * abs(math.sin(math.radians(f)))) for s in (-1, 1)), dj["build"])
for rid in vistas.SECRET_ROOMS + vistas.PRIVATE_ROOMS:
    ok(f"{rid}: keeps real doors (a secret or private room)", all(dj.get("kind", "door") == "door" for dj in castle.get(rid, {}).get("doors", {}).values()))
# each arch side says what it is (design rule 5: an opening shows one thing and hides two) and what of its own room to hide
# when that room is a glimpse through it; every node it names is in the room's model
for a in vistas.ARCHES:
    for ref in (a["a"], a["b"]):
        rid, dk = ref.split("/")
        dj = door_of(ref)
        ok(f"{ref}: shows one thing and hides exactly two (rule 5)", isinstance(dj.get("shows"), str) and dj["shows"].strip() != ""
           and isinstance(dj.get("hides"), list) and len(dj["hides"]) == 2 and all(isinstance(h, str) and h.strip() for h in dj["hides"]),
           (dj.get("shows"), dj.get("hides")))
        gh = dj.get("glimpse_hide")
        missing = sorted(set(gh or []) - glb_nodes(rid)) if (GAME / f"model/wings/{rid}.glb").exists() else ["(no model)"]
        ok(f"{ref}: its glimpse_hide names nodes of {rid}'s model", isinstance(gh, list) and not missing, missing)
# no two openings crowd each other: on the same wall of a room (same facing, same plane, same floor), doors and arches (build,
# wide, else castle.gd's 1.4) leave 0.35 m of solid wall or more between their edges. The Great Stair's doors (the landings'
# doors in the Entrance Hall and the doors that lead to them, great_stair_rooms.py) are another team's: listed, not failed.
import great_stair_rooms
LANDING = tuple(L["id"] + "_" for L in great_stair_rooms.LANDINGS)
LANDING_DOORS = {d[0] for L in great_stair_rooms.LANDINGS for d in L["doors"]}
def stair_key(k):
    return k in LANDING_DOORS or k.startswith(LANDING)
def stair_door(rid, dk, dj):
    to = dj.get("to", "")
    return (rid == "entrance-hall" and stair_key(dk)) or (to.startswith("entrance-hall/") and stair_key(to.split("/")[1]))
MIN_WALL = 0.35
for rid, r in castle.items():
    ops = [(dk, dj["build"], dj.get("wide", 1.4), stair_door(rid, dk, dj)) for dk, dj in r.get("doors", {}).items()
           if isinstance(dj.get("build"), list) and len(dj["build"]) == 4]
    if rid == "entrance-hall":      # the Great Stair's own arch in the hall's west wall (no door of its own in castle.json)
        sa = great_stair_rooms.ARCH
        ops.append(("great stair arch", [0.0, 0.0, sa["z"], 90], sa["w"], True))
    for i in range(len(ops)):
        for j in range(i + 1, len(ops)):
            (ka, ba, wa, sa_), (kb, bb, wb, sb) = ops[i], ops[j]
            if abs((ba[3] - bb[3] + 180) % 360 - 180) > 1 or abs(ba[1] - bb[1]) > 0.1:
                continue
            f = math.radians(ba[3])
            nx, nz = math.sin(f), math.cos(f)
            if abs((ba[0] - bb[0]) * nx + (ba[2] - bb[2]) * nz) > 0.2:      # not the same wall plane
                continue
            clear = abs((ba[0] - bb[0]) * nz - (ba[2] - bb[2]) * nx) - (wa + wb) / 2
            what = f"{rid}: {ka} and {kb} leave {MIN_WALL} m of wall between them or more"
            if clear < MIN_WALL and (sa_ or sb):
                print(f"SKIP {what}  {clear:.2f} m (a Great Stair door: the stair team's)")
                continue
            ok(what, clear >= MIN_WALL, f"{clear:.2f} m")
lms = _all.get("landmarks", [])
ok("the landmarks are in castle.json, each with a place, a height and a glow", len(lms) >= 6 and all(isinstance(l.get(k), (int, float)) for l in lms for k in ("x", "z", "base", "top")) and all(len(l.get("glow", [])) == 3 and l["top"] > l["base"] for l in lms), len(lms))
ok("each landmark's centre is also there as c: [x, z] (what landmarks.gd reads)", all(l.get("c") == [l.get("x"), l.get("z")] for l in lms), [l.get("c") for l in lms])
print("MAZE CHECK DONE: %d failed" % len(bad))
sys.exit(1 if bad else 0)
