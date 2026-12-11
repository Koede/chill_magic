#!/usr/bin/env python3
"""The frame rate of every room, measured one launch at a time, and a table of it (FWI-320 part E, FWI-33, FWI-53).

    python scripts/godot/perf_run.py --godot E:/Games/magicchill/godot.exe --res 5120x1440
    python scripts/godot/perf_run.py --res 1920x1080 --rooms library,entrance-hall --probes
    python scripts/godot/perf_run.py --table docs/perf            only rebuild the table from the json already there

Each room is a launch of its own scene with `-- --fpslog` (godot/CircleRoom/scripts/perf_log.gd): it stands at the way in and at every
door's arrival place and counts frames while the head turns a quarter circle. Run it on the PC with a window; it needs the real
card. The json for each room goes to <out>/perf_<room>_<w>x<h>.json and the table to <out>/perf_<w>x<h>.md, worst room first.
The target is a steady 60 fps (16.7 ms) at 5120x1440; `--probes` measures each spot again with one thing off at a time
(shadows, smoothing, full resolution, the lights, the glass and water) so the dearest thing shows.
"""
import argparse
import json
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GAME = ROOT / "godot" / "CircleRoom"


def rooms_available() -> list:
    wings = sorted(p.stem for p in (GAME / "scenes" / "wings").glob("*.tscn"))
    return ["circle"] + wings


def scene_for(room: str) -> str:
    return "res://main.tscn" if room == "circle" else f"res://scenes/wings/{room}.tscn"


def run_room(godot: str, room: str, res: str, out: Path, probes: bool, frames: int, extra: list) -> None:
    cmd = [godot, "--path", str(GAME), scene_for(room), "--resolution", res, "--", "--fpslog", f"--out={out}", f"--frames={frames}"]
    if probes:
        cmd.append("--probes")
    cmd += extra
    print(" ".join(cmd), flush=True)
    try:
        subprocess.run(cmd, cwd=ROOT, timeout=900, check=False)
    except subprocess.TimeoutExpired:
        print(f"  {room}: timed out", flush=True)


def table(out: Path, res: str) -> Path:
    rows = []
    gpu = ""
    for f in sorted(out.glob(f"perf_*_{res}.json")):
        d = json.loads(f.read_text())
        gpu = d.get("gpu", gpu)
        base = [r for r in d["rows"] if not r["probe"]]
        if not base:
            continue
        worst = min(base, key=lambda r: r["fps"])
        rows.append((worst["fps"], d["room"], worst, base, [r for r in d["rows"] if r["probe"]]))
    rows.sort(key=lambda r: r[0])
    lines = [f"# Frame rate at {res}", "", f"Graphics card: {gpu}. Target: a steady 60 fps (16.7 ms). Worst room first; each room's worst spot.", "",
             "| Room | Worst spot | fps | ms | 1% slowest ms | GPU ms | Draw calls | Objects | Triangles | Video MB |", "|---|---|---|---|---|---|---|---|---|---|"]
    for _, room, w, base, probes in rows:
        lines.append(f"| {room} | {w['spot']} | {w['fps']} | {w['ms']} | {w['ms_slowest_1pct']} | {w['gpu_ms']} | {w['draws']} | {w['objects']} | {w['triangles']} | {w['video_mb']} |")
    probed = [r for r in rows if r[4]]
    if probed:
        lines += ["", "## What each thing costs at the worst spot", "", "Frame time with one thing off (ms; less than the first column means that thing was costing the difference).", "",
                  "| Room | As is | no shadows | no smoothing | half resolution | no lights | no glass |", "|---|---|---|---|---|---|---|"]
        for _, room, w, base, probes in probed:
            by = {p["probe"]: p for p in probes if p["spot"] == w["spot"]}
            cell = lambda k: str(by[k]["ms"]) if k in by else "-"
            lines.append(f"| {room} | {w['ms']} | {cell('shadows')} | {cell('msaa')} | {cell('scale')} | {cell('lights')} | {cell('glass')} |")
    path = out / f"perf_{res}.md"
    path.write_text("\n".join(lines) + "\n")
    print(f"table: {path}")
    return path


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    ap.add_argument("--res", default="5120x1440")
    ap.add_argument("--rooms", default="", help="comma separated; default every room")
    ap.add_argument("--out", default=str(ROOT / "docs" / "perf"))
    ap.add_argument("--frames", type=int, default=90)
    ap.add_argument("--probes", action="store_true")
    ap.add_argument("--table", metavar="DIR", help="only rebuild the table from the json in DIR")
    ap.add_argument("extra", nargs="*", help="more game flags, e.g. --fov=95 --nolimitsides")
    a = ap.parse_args()
    out = Path(a.table or a.out)
    out.mkdir(parents=True, exist_ok=True)
    if not a.table:
        for room in (a.rooms.split(",") if a.rooms else rooms_available()):
            run_room(a.godot, room, a.res, out, a.probes, a.frames, a.extra)
    table(out, a.res)
    return 0


if __name__ == "__main__":
    sys.exit(main())
