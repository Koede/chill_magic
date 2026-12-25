#!/usr/bin/env python3
"""Motion check of wing rooms (scripts/motion_shots.gd): turn round in a few places, find depth fighting and flicker,
and write one contact sheet per room with the suspect pixels painted magenta (depth) or cyan (flicker).

  GODOT=<bin> python3 scripts/godot/motion_check.py --rooms attic,bindery [--out /tmp/motion] [--jobs 2]
"""
import argparse, os, subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

PROJ = Path(__file__).resolve().parents[2] / "godot" / "CircleRoom"
W, H = 640, 360


def run(room, a):
    d = a.out / room
    d.mkdir(parents=True, exist_ok=True)
    cmd = ["xvfb-run", "-a", "-s", "-screen 0 1280x720x24", a.godot, "--path", str(PROJ),
           f"res://scenes/wings/{room}.tscn", "--resolution", f"{W}x{H}", "--", "--motion", f"--out={d}",
           f"--places={a.places}", f"--headings={a.headings}"]
    env = dict(os.environ, VK_ICD_FILENAMES="/opt/lavapipe/lvp_icd.json")
    try:
        p = subprocess.run(cmd, env=env, capture_output=True, text=True, timeout=a.timeout)
        (d / "godot.log").write_text(p.stdout + "\n--- stderr ---\n" + p.stderr)
    except subprocess.TimeoutExpired:
        print(room, "TIMEOUT")


def patches(a, b, thresh):
    """pixels that differ strongly over a whole 3x3 block: patches, not the one-pixel creep of an edge"""
    m = (np.abs(a.astype(np.int16) - b).max(axis=2) > thresh)
    core = m.copy()
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            core &= np.roll(np.roll(m, dy, 0), dx, 1)
    return core


def report(room, a):
    d = a.out / room
    tiles = []
    worst = []
    for fa in sorted(d.glob("p*_a.jpg")):
        key = fa.name[:-6]
        x, y, z = (np.asarray(Image.open(d / f"{key}_{s}.jpg").convert("RGB")) for s in "abc")
        depth, flick = patches(x, y, 28), patches(x, z, 28)
        img = x.copy()
        img[flick] = (0, 255, 255)
        img[depth & ~flick] = (255, 0, 255)
        t = Image.fromarray(img).resize((320, 180))
        dr = ImageDraw.Draw(t)
        dr.rectangle((0, 0, 150, 11), fill=(0, 0, 0))
        dr.text((2, 0), f"{key} z{int(depth.sum())} f{int(flick.sum())} L{int(x.mean())}", fill=(255, 255, 255))
        tiles.append(t)
        worst.append((int(depth.sum()), int(flick.sum()), key, int(x.mean())))
    if not tiles:
        print(room, "NO FRAMES")
        return
    cols = a.headings // 2
    rows = (len(tiles) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * 320, rows * 180))
    for i, t in enumerate(tiles):
        sheet.paste(t, ((i % cols) * 320, (i // cols) * 180))
    sheet.save(a.out / f"{room}.jpg", quality=85)
    z = max(worst)
    f = max(worst, key=lambda w: w[1])
    print(f"{room}: views {len(tiles)}, depth max {z[0]} ({z[2]}), flicker max {f[1]} ({f[2]}), darkest L{min(w[3] for w in worst)}")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--rooms", required=True)
    ap.add_argument("--out", type=Path, default=Path("/tmp/motion"))
    ap.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    ap.add_argument("--jobs", type=int, default=2)
    ap.add_argument("--places", type=int, default=3)
    ap.add_argument("--headings", type=int, default=8)
    ap.add_argument("--timeout", type=int, default=600)
    a = ap.parse_args()

    def one(room):
        run(room, a)
        report(room, a)

    with ThreadPoolExecutor(a.jobs) as ex:
        list(ex.map(one, a.rooms.split(",")))
