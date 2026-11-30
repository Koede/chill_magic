"""Run one Godot check inside the shared 3 x 3 grid on screen, from any worktree. Every debug run goes through this, so
no loose single windows open: each run takes one of nine fixed cells, and waits its turn when they are all busy or the
machine is short of memory.

    python scripts/godot/grid_run.py --path <worktree>/godot/CircleRoom -- --bedtest
    python scripts/godot/grid_run.py --path <worktree>/godot/CircleRoom --scene res://scenes/bath.tscn -- --pipetest
    python scripts/godot/grid_run.py --path <...> --timeout 900 --script C:/tmp/look.gd -- --out=C:/tmp/out

The check's output is printed when it ends, and the exit code is the game's. Engine pictures work as in a normal window.
"""
import argparse
import ctypes
import json
import os
import subprocess
import sys
import tempfile
import time
from pathlib import Path

import debug_board

GODOT = Path(r"E:\Games\magicchill\_worktrees\godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe")
SLOTS = Path(r"E:\Games\magicchill\_worktrees\.grid_slots")
COLUMNS = 3
WINDOWS = 9              # never more game windows than this at once, across every worktree
NEEDED_GB = 0.8          # free memory wanted before another copy starts (the first one always may)


class Memory(ctypes.Structure):
    _fields_ = [("length", ctypes.c_ulong), ("load", ctypes.c_ulong)] + [(n, ctypes.c_ulonglong) for n in
                ("total", "free", "page_total", "page_free", "virtual_total", "virtual_free", "extended")]


def free_gb() -> float:
    m = Memory(length=ctypes.sizeof(Memory))
    ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(m))
    return m.free / 2 ** 30


def alive(pid: int) -> bool:
    handle = ctypes.windll.kernel32.OpenProcess(0x1000, False, pid)
    if not handle:
        return False
    code = ctypes.c_ulong()
    ctypes.windll.kernel32.GetExitCodeProcess(handle, ctypes.byref(code))
    ctypes.windll.kernel32.CloseHandle(handle)
    return code.value == 259


def take_slot(label: str) -> Path:
    SLOTS.mkdir(parents=True, exist_ok=True)
    said = False
    while True:
        busy = 0
        for slot in SLOTS.glob("*.slot"):
            try:
                owner = json.loads(slot.read_text())["pid"]
            except (OSError, ValueError, KeyError):
                continue
            if alive(owner):
                busy += 1
            else:
                slot.unlink(missing_ok=True)
        if busy == 0 or (busy < WINDOWS and free_gb() >= NEEDED_GB):
            for n in range(WINDOWS):
                slot = SLOTS / f"{n}.slot"
                try:
                    with open(slot, "x") as f:
                        json.dump({"pid": os.getpid(), "run": label}, f)
                    return slot
                except FileExistsError:
                    pass
        if not said:
            print(f"grid: waiting for a cell ({busy} busy, {free_gb():.1f} GB free)", flush=True)
            said = True
        time.sleep(3)


UNIFIED = "claude/godot-anim"


def main() -> int:
    argv = sys.argv[1:]
    cut = argv.index("--") if "--" in argv else len(argv)
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--path", required=True)
    ap.add_argument("--scene")
    ap.add_argument("--script")
    ap.add_argument("--timeout", type=int, default=600)
    ap.add_argument("--fixed-fps", type=int, default=30)
    ap.add_argument("--force", action="store_true", help="run even though the debug board says it repeats a run")
    ap.add_argument("--stale-ok", action="store_true", help="launch a copy without the newest unified version (for a before picture)")
    ap.add_argument("--headless", action="store_true", help="no window and no pictures: for logic, data and merge checks")
    args = ap.parse_args(argv[:cut])
    # only the unified version is launched: a copy that lacks what is merged into the shared branch must merge it first
    git = ["git", "-C", args.path]
    if not args.stale_ok and subprocess.run(git + ["merge-base", "--is-ancestor", UNIFIED, "HEAD"], capture_output=True).returncode == 1:
        print(f"grid: not run, this copy is behind {UNIFIED}. Commit, run `git merge {UNIFIED}`, then launch (--stale-ok only for a before picture)")
        return 4
    user = argv[cut + 1:]
    label = f"{Path(args.path).parent.parent.name}: {' '.join(user) or args.script or 'run'}"
    who = Path(args.path).resolve().parent.parent.name
    check = " ".join(a for a in user if not a.startswith(("--photos", "--out"))) or ""
    if args.script:
        check = f"{Path(args.script).name} {check}".strip()
    if check and args.scene:                 # the same flags in another scene are another run
        check = f"{check} in {Path(args.scene).stem}"
    key = ""
    if check:
        key, why = debug_board.start(check, args.path, who, args.force or bool(args.script))
        if why:
            print(f"grid: not run, {why} (see {debug_board.PAGE}; --force to override)")
            return 3
    slot = take_slot(label)
    state, failed = "stopped", []
    try:
        n = int(slot.stem)
        user32 = ctypes.windll.user32
        width, height = user32.GetSystemMetrics(0) // COLUMNS, (user32.GetSystemMetrics(1) - 60) // COLUMNS
        window = ["--headless"] if args.headless else ["--position", f"{(n % COLUMNS) * width},{(n // COLUMNS) * height + 30}",
                                                       "--resolution", f"{width}x{height - 30}"]
        command = [str(GODOT), *window, "--fixed-fps", str(args.fixed_fps), "--path", args.path]
        if args.script:
            command += ["-s", args.script]
        if args.scene:
            command.append(args.scene)
        if user:
            command += ["--", *user]
        print(f"{'no window' if args.headless else f'grid cell {n + 1}'}: {label}", flush=True)
        with tempfile.TemporaryFile() as out:
            game = subprocess.Popen(command, stdout=out, stderr=subprocess.STDOUT)
            try:
                code = game.wait(args.timeout)
            except subprocess.TimeoutExpired:
                subprocess.run(["taskkill", "/T", "/F", "/PID", str(game.pid)], capture_output=True)
                code = 124
            out.seek(0)
            text = out.read()
            sys.stdout.buffer.write(text)
        lines = text.decode("utf-8", "replace").splitlines()
        failed = [l[5:].split("  ")[0] for l in lines if l.startswith("FAIL ")]
        noticed = [l[6:] for l in lines if l.startswith("NOTE: ")]
        noticed += [f"engine {l}" for l in dict.fromkeys(lines) if l.startswith(("WARNING:", "SCRIPT ERROR:")) and not any(w in l for w in ("make owner", "inconsistent", "leaked", "still in use"))]
        debug_board.ideas(noticed, who, check or "run")
        broken = sum(l.startswith("SCRIPT ERROR") for l in lines)
        if broken:                 # a check that passes over broken scripts has not passed
            failed.append(f"{broken} script errors")
            print(f"FAIL the run has {broken} script errors")
            code = code or 1
        if failed:
            state = "failed"
        elif code == 0:
            state = "passed"
        return code
    finally:
        slot.unlink(missing_ok=True)
        if key:
            debug_board.end(key, state, failed)


if __name__ == "__main__":
    sys.exit(main())
