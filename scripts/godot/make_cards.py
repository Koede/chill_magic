#!/usr/bin/env python3
"""The pictures on the loading screen (FWI-133): one of each room, seen from a good place in it by late light.

  python3 scripts/godot/make_cards.py                      every room whose picture is missing
  python3 scripts/godot/make_cards.py library east-hall    these again (after a room has changed)
  python3 scripts/godot/make_cards.py --all --jobs 2       every one again

Each is taken by the game itself (scripts/what_is.gd, --whatis) with nobody in the room and no season put out, so that
the same picture is true all year, and written to godot/CircleRoom/art/cards/<room>.jpg, 1024 x 576. loading.gd shows the
one of the room you are on the way to; a room with none has the plain card. It needs a window (or xvfb-run) and a
renderer. Set GODOT to the binary (default ~/godot/Godot_v4.7.2-stable_linux.x86_64), or to a wrapper of your own."""
import os
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image

GAME = Path(__file__).resolve().parents[2] / "godot" / "CircleRoom"
OUT = GAME / "art" / "cards"
GODOT = os.environ.get("GODOT", os.path.expanduser("~/godot/Godot_v4.7.2-stable_linux.x86_64"))
SIZE = (1024, 576)

COURTS = ("garden", "tree-court", "apiary-court", "herb-garth", "orchard-court", "founders-court", "washing-court",
          "sea-terrace", "fountain-court", "cliff-garden")
# the hour each is taken at: the courts in the last sun, the rest with their lamps just lit
HOUR = {r: 17.4 for r in COURTS}
HOUR.update({"east-hall": 14.0, "corvain": 18.3, "gull-turret": 17.4, "cove-hut": 17.4, "cove-lamp": 17.4, "boathouse": 16.0, "greenhouse": 17.0, "rooftops": 21.0, "forest": 9.0, "main": 21.0, "observatory": 21.5, "study": 14.0, "tree-court": 13.0, "founders-court": 14.0, "scriptorium": 15.0})
LATE = 19.5
SCENES = {"main": "", "bath": "res://scenes/bath.tscn", "rooftops": "res://scenes/rooftops.tscn", "forest": "res://scenes/forest.tscn"}

# where the camera stands and what it looks at: x,y,z,tx,ty,tz,fov
VIEWS = {
    "adjourned-game": "1.30,1.60,3.30,1.30,1.35,0.30,75",
    "apiary-court": "1.30,1.60,5.20,4.30,1.35,5.20,75",
    "bath": "3,1.8,3,-1,0.8,-1,80",
    "corvain": "50,23.7,29.5,54,20,44,72",
    "forest": "0,1.7,1.5,0,1.7,12,75",
    "main": "2.2,1.6,2.0,-1.5,1.1,-1.5,80",
    "observatory": "2.62,1.55,-2.59,-0.20,1.15,0.06,72",
    "rooftops": "8,9,8,-4,2,-12,75",
    "bindery": "1.30,1.60,2.50,4.30,1.35,2.50,75",
    "entrance-hall": "11.36,1.55,0.75,6.75,1.15,5.67,72",
    "attic": "1.60,1.60,1.30,1.60,1.35,4.30,75",
    "bell-gallery": "4.92,1.55,3.55,10.00,1.15,2.00,72",
    "bell-tower": "0.46,1.55,0.48,2.12,1.15,2.33,72",
    "boathouse": "6.40,1.55,0.51,3.61,1.15,2.73,72",
    "candle-alcove": "0.54,1.55,0.52,3.12,1.15,2.87,72",
    "cartographers-closet": "2.54,1.55,2.01,1.36,1.15,1.24,72",
    "cartographers-room": "1.7,1.6,4.6,6.6,1.0,2.2,80",
    "catacomb": "5.17,1.60,1.30,5.17,1.35,4.30,75",
    "charms": "0.84,1.55,7.77,5.93,1.15,4.20,72",
    "clerestory-walk": "18.04,1.55,0.36,13.00,1.15,0.80,72",
    "cliff-garden": "9.20,1.60,1.30,9.20,1.35,4.30,75",
    "cloister-walk": "1.30,1.60,2.08,4.30,1.35,2.08,75",
    "common-room": "8.6,1.6,1.3,3.2,1.1,5.6,75",
    "copyists-chute": "1.30,1.60,0.70,4.30,1.35,0.70,75",
    "cove-hut": "2.98,1.55,3.54,2.23,1.15,1.88,72",
    "cove-lamp": "2.79,1.55,0.45,1.80,1.15,1.94,72",
    "crooked-stair": "1.17,1.55,3.30,4.57,1.20,2.30,75",
    "deep-stacks": "12.44,1.55,9.69,7.37,1.15,5.26,72",
    "dining-hall": "12.92,1.55,0.48,7.82,1.15,3.69,72",
    "drip-passage": "1.30,1.60,0.60,4.30,1.35,0.60,75",
    "dungeon-archive": "1.30,1.60,4.55,4.30,1.35,4.55,75",
    "east-hall": "17.4,1.6,4.6,6,2.6,2.6,75",
    "elenwes-room": "3.32,1.55,3.94,1.92,1.15,2.36,72",
    "founders-court": "9.50,1.60,13.10,9.50,1.35,10.10,75",
    "fountain-court": "2.02,1.55,10.16,5.97,1.15,5.51,72",
    "garden": "9.38,1.55,12.92,14.15,1.15,7.82,72",
    "green-room": "3.90,1.55,2.56,1.89,1.15,1.67,72",
    "greenhouse": "0.60,1.60,-2.60,-0.02,1.35,0.33,75",
    "gull-turret": "1.30,1.60,2.20,4.30,1.35,2.20,75",
    "hall-of-hours": "22.70,1.60,4.50,19.70,1.35,4.50,75",
    "headmaster": "0.50,1.55,4.72,2.57,1.15,2.93,72",
    "headmaster-office": "0.59,1.55,0.53,3.72,1.15,2.99,72",
    "herb-garth": "11.17,1.55,0.74,6.17,1.15,4.63,72",
    "hour-bay": "1.50,1.60,1.15,1.50,1.35,4.15,75",
    "infirmary": "7.39,1.55,5.06,4.01,1.15,3.51,72",
    "kitchen": "8.10,1.60,3.00,5.26,1.35,3.97,75",
    "lamp-alcove": "1.30,1.60,3.00,4.30,1.35,3.00,75",
    "lantern-alcoves": "1.30,1.60,1.20,4.30,1.35,1.20,75",
    "laundry": "0.54,1.55,4.51,3.09,1.15,2.99,72",
    "lecture-hall": "11.96,1.55,10.06,6.88,1.15,5.20,72",
    "library": "5.20,1.55,9.99,0.11,1.15,4.76,72",
    "library-balcony": "1.30,1.60,1.50,4.30,1.35,1.50,75",
    "library-restricted": "1.1,1.6,1.9,4,1.1,1.9,80",
    "moonwell-pavilion": "1.30,1.60,6.00,4.30,1.35,6.00,75",
    "orchard-court": "1.96,1.55,0.85,7.02,1.15,5.98,72",
    "owl-loft": "0.50,1.55,3.56,2.59,1.15,2.20,72",
    "pillar-hall": "6.92,1.55,14.04,12.02,1.15,8.98,72",
    "playhouse": "5.45,1.55,8.39,2.85,1.15,5.57,72",
    "portrait-hall": "20.80,1.60,3.30,17.80,1.35,3.30,75",
    "post-room": "4.03,1.55,3.54,2.49,1.15,1.89,72",
    "potion-lab": "-0.80,1.55,2.62,1.02,1.15,-0.36,72",
    "rain-room": "1.30,1.60,2.50,4.30,1.35,2.50,75",
    "ringers-nook": "0.46,1.55,2.59,2.04,1.15,2.04,72",
    "scriptorium": "5.85,1.60,0.70,5.85,1.15,6.0,78",
    "sea-terrace": "16.04,1.55,0.84,11.00,1.15,5.86,72",
    "seal-slip": "1.00,1.60,1.30,1.00,1.35,4.30,75",
    "spell-gallery": "10,1.6,4.5,16.6,1.6,4.5,75",
    "study": "1.0,1.6,2.6,5,1.3,6.6,75",
    "tide-cistern": "0.77,1.55,7.15,5.94,1.15,3.84,72",
    "tree-court": "1.30,1.60,5.20,4.30,1.35,5.20,75",
    "trimmers-cell": "2.93,1.55,2.44,1.67,1.15,1.93,72",
    "tube-exchange": "1.30,1.60,3.80,1.30,1.35,0.80,75",
    "tune-barrel": "0.52,1.55,5.46,2.86,1.15,2.96,72",
    "undercroft": "12.6,1.55,2.0,5.2,1.0,0.9,72",
    "vine-house": "8.31,1.55,1.73,4.49,1.15,1.37,72",
    "washing-court": "11.07,1.55,0.72,5.90,1.15,4.39,72",
    "weather-bellows": "0.50,1.55,2.88,2.55,1.15,1.95,72",
    "west-corridor": "1.30,1.60,1.62,4.30,1.35,1.62,75",
    "whispering-passage": "1.30,1.60,0.65,4.30,1.35,0.65,75",
    "wine-cellar": "7.38,1.55,4.46,3.89,1.15,2.45,72",
}


def take(room):
    hour = HOUR.get(room, LATE)
    with tempfile.TemporaryDirectory() as tmp:
        scene = SCENES.get(room, f"res://scenes/wings/{room}.tscn")
        cmd = [GODOT, "--path", str(GAME), "--resolution", "%dx%d" % SIZE] + ([scene] if scene else []) + ["--", "--whatis=" + VIEWS[room],
               "--names=0", "--noresidents", "--noseason", "--season=summer", "--out=" + tmp, "--tag=card", "--wait=3", f"--hour={hour}", "--holdclock", f"--weather=clear,{hour}"]
        try:
            subprocess.run(cmd, capture_output=True, timeout=400)
        except subprocess.TimeoutExpired:
            return room, "timed out"
        shot = Path(tmp) / "card_0.png"
        if not shot.exists():
            return room, "no picture"
        Image.open(shot).convert("RGB").resize(SIZE, Image.LANCZOS).save(OUT / f"{room}.jpg", quality=82, optimize=True)
    return room, f"{(OUT / f'{room}.jpg').stat().st_size // 1024} KB"


def main():
    a = sys.argv[1:]
    jobs = int(a[a.index("--jobs") + 1]) if "--jobs" in a else 1
    named = [r for r in a if r in VIEWS]
    OUT.mkdir(parents=True, exist_ok=True)
    rooms = named or [r for r in VIEWS if "--all" in a or not (OUT / f"{r}.jpg").exists()]
    with ThreadPoolExecutor(jobs) as pool:
        for room, said in pool.map(take, rooms):
            print(room, said, flush=True)


if __name__ == "__main__":
    main()
