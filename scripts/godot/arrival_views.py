#!/usr/bin/env python3
"""Arrival views (FWI-320): which way you face when you come in by each door.

  python3 scripts/godot/arrival_views.py scan  [--jobs 3] [--out /tmp/arr]   scan every wing room (headless, ~5 s each)
  python3 scripts/godot/arrival_views.py apply [--out /tmp/arr] [--dry]      write the better turns into data/castle.json

`scan` runs godot/CircleRoom/scripts/arrival_scan.gd in each room: at each way in it turns on the spot and scores the view
(distance, openness, what there is to look at). `apply` changes a turn only when you would now face a wall (under 3 m of
open view) or the better turn scores clearly higher, and never turns you more than 100° (that would face you back at the door) and never touches
  - an arch or open connection ("kind": "arch"/"open"): by an arch you face along the arch, the turn is the Vistas rule
  - the Great Stair's own landings (their turns are set with the stair)
Set GODOT to the godot binary (default ~/godot/Godot_v4.7.2-stable_linux.x86_64)."""
import json, math, os, subprocess, sys, glob
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot", "CircleRoom")
CASTLE = os.path.join(ROOT, "data", "castle.json")
GODOT = os.environ.get("GODOT", os.path.expanduser("~/godot/Godot_v4.7.2-stable_linux.x86_64"))
STAIR = ("wren_", "coat_", "green_", "tower", "attic_", "bell_down", "cloud_down", "crown_down", "shortcut")
WALL = 3.0       # metres of open view below which you are facing a wall
GAIN = 2.5       # score the better turn must win by
TURN = 100.0     # degrees: a bigger turn than this would face you back at the door you came in by, so it is left alone


def args():
    a = sys.argv[1:]
    out = a[a.index("--out") + 1] if "--out" in a else "/tmp/arr"
    jobs = int(a[a.index("--jobs") + 1]) if "--jobs" in a else 3
    return out, jobs, "--dry" in a


def scan(out, jobs):
    os.makedirs(out, exist_ok=True)
    castle = json.load(open(CASTLE))
    ids = [k for k, v in castle["rooms"].items() if v.get("scene", "").startswith("res://scenes/wings/")
           and any("arrive" in d for d in v.get("doors", {}).values())]

    def one(i):
        subprocess.run([GODOT, "--headless", "--path", ROOT, "res://scenes/wings/%s.tscn" % i, "--", "--arrivalscan",
                        "--out=%s/%s.json" % (out, i)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=180)
    with ThreadPoolExecutor(jobs) as ex:
        list(ex.map(one, ids))
    print("scanned %d rooms into %s" % (len(ids), out))


def apply(out, dry):
    raw = open(CASTLE).read()
    castle = json.loads(raw)
    changed = []
    for f in sorted(glob.glob(os.path.join(out, "*.json"))):
        for room, doors in json.load(open(f)).items():
            for k, v in doors.items():
                d = castle["rooms"][room]["doors"][k]
                if d.get("kind", "door") != "door":
                    continue
                if room == "entrance-hall" and k.startswith(STAIR):
                    continue
                if not v.get("floor_best", True):
                    continue      # no turn on the spot has floor ahead of it: leave it (castle_check.gd, "you face into the room")
                if v["free_now"] < WALL or not v.get("floor_now", True) or v["score_best"] - v["score_now"] >= GAIN:
                    turn = abs(math.degrees(math.remainder(v["best"] - v["now"], math.tau)))
                    if turn < 1.0 or turn > TURN:
                        continue
                    changed.append((room, k, v))
                    if not dry:
                        d["arrive"][2] = round(math.remainder(v["best"], math.tau), 4)
    for room, k, v in changed:
        print("%s/%s: %4.0f° -> %4.0f°  (open view %.1f m -> %.1f m)" % (room, k, math.degrees(v["now"]), math.degrees(v["best"]), v["free_now"], v["free_best"]))
    print("%d arrivals turned" % len(changed))
    if not dry and changed:
        open(CASTLE, "w").write(json.dumps(castle, indent=1, ensure_ascii=False))


if __name__ == "__main__":
    o, j, dry = args()
    if len(sys.argv) > 1 and sys.argv[1] == "scan":
        scan(o, j)
    elif len(sys.argv) > 1 and sys.argv[1] == "apply":
        apply(o, dry)
    else:
        print(__doc__)
