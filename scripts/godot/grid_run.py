"""Run one Godot check inside the shared 3 x 3 grid on screen, from any worktree. Every debug run goes through this, so
no loose single windows open: each run takes one of nine fixed cells, and waits its turn when they are all busy or the
machine is short of memory.

    python scripts/godot/grid_run.py --path <worktree>/godot/CircleRoom -- --bedtest
    python scripts/godot/grid_run.py --path <worktree>/godot/CircleRoom --scene res://scenes/bath.tscn -- --pipetest
    python scripts/godot/grid_run.py --path <...> --timeout 900 --script C:/tmp/look.gd -- --out=C:/tmp/out

The check's output is printed when it ends, and the exit code is the game's. Engine pictures work as in a normal window.
Checks run flat out; add --watch to hold one to twice real speed. Each cell has its own user:// folder, never the
player's, and a project with a class_name Godot does not know yet is imported first.
"""
import argparse
import contextlib
import ctypes
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

import debug_board

GODOT = Path(r"E:\Games\magicchill\_worktrees\godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe")
SLOTS = Path(r"E:\Games\magicchill\_worktrees\.grid_slots")
COLUMNS = 2
WINDOWS = 4              # never more game windows than this at once, across every worktree
NEEDED_GB = 2.0          # free memory wanted before another copy starts (the first one always may)
USERDATA = Path(r"E:\Games\magicchill\_worktrees\.userdata")      # a user:// folder per cell, never the player's own
SAVES = ("settings.cfg", "room.cfg", "together.json", "potion_book.json")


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


def own_saves(cell: int) -> dict:
    """The environment for a run in this cell: Godot finds user:// under APPDATA, so each cell gets its own, emptied of
    saves before every run. A debug run can then neither change the player's saves nor another running check's."""
    home = USERDATA / f"cell{cell}"
    home.mkdir(parents=True, exist_ok=True)
    for name in SAVES:
        for old in home.glob(f"Godot/app_userdata/*/{name}"):
            old.unlink(missing_ok=True)
    return {**os.environ, "APPDATA": str(home)}


def unknown_classes(game: Path) -> list:
    """The class_name scripts Godot has not been told about. It learns them only at an import, so after a merge brings a
    new one, every script that uses it fails to compile."""
    try:
        known = (game / ".godot" / "global_script_class_cache.cfg").read_text(encoding="utf-8", errors="replace")
    except OSError:
        known = ""
    names = []
    for script in game.rglob("*.gd"):
        if ".godot" in script.relative_to(game).parts:
            continue
        found = re.search(r"^(?:@\w+\s+)*class_name\s+(\w+)", script.read_text(encoding="utf-8-sig", errors="replace"), re.M)
        if found and f'&"{found[1]}"' not in known:
            names.append(found[1])
    return sorted(names)


def unready(game: Path) -> list:
    """What an import must see to first: classes Godot has not been told about, and recordings, models and pictures a
    merge brought whose imported copy is not here yet (they would load as nothing)."""
    left = unknown_classes(game)
    for note in game.rglob("*.import"):
        if ".godot" in note.relative_to(game).parts:
            continue
        made = re.search(r'^path="res://([^"]+)"', note.read_text(encoding="utf-8", errors="replace"), re.M)
        if made and not (game / made[1]).exists() and note.with_suffix("").exists():
            left.append(note.stem)
    return left


def import_if_needed(game: Path, env: dict) -> None:
    """Runs a headless import first when a class or a recording, model or picture is unknown. One import at a time per project: others wait for it."""
    lock = game / ".godot" / "grid_import.lock"
    while unready(game):
        lock.parent.mkdir(parents=True, exist_ok=True)
        try:
            with open(lock, "x") as f:
                f.write(str(os.getpid()))
        except FileExistsError:
            try:
                holder = int(lock.read_text())
            except (OSError, ValueError):
                holder = 0
            # an unreadable lock is one being written this instant, unless it has stayed so
            if holder and not alive(holder) or not holder and lock.exists() and time.time() - lock.stat().st_mtime > 10:
                lock.unlink(missing_ok=True)
            time.sleep(2)
            continue
        try:
            names = unready(game)
            if names:
                print(f"grid: importing first, new here: {', '.join(names[:8])}{' ...' if len(names) > 8 else ''}", flush=True)
            for attempt in (1, 2):
                if not unready(game):
                    break
                if attempt == 2:      # an import can crash on a stale editor cache
                    shutil.rmtree(game / ".godot" / "editor", ignore_errors=True)
                with contextlib.suppress(subprocess.TimeoutExpired):
                    subprocess.run([str(GODOT), "--headless", "--path", str(game), "--import"], capture_output=True, timeout=600, env=env)
            left = unready(game)
            if left:
                print(f"grid: still unknown after importing: {', '.join(left)}", flush=True)
        finally:
            lock.unlink(missing_ok=True)
        return


def play(command: list, timeout: int, env: dict) -> tuple:
    """Runs the game and never leaves a window doing nothing: it is closed 20 s after its check says it is done, a
    minute after a script error with nothing printed since, or at the time limit."""
    fd, log = tempfile.mkstemp(suffix=".log")
    game = subprocess.Popen(command, stdout=fd, stderr=subprocess.STDOUT, env=env)
    os.close(fd)
    start = changed = time.time()
    size, done, code, why = 0, 0.0, None, ""
    while code is None:
        time.sleep(1)
        now, text = time.time(), Path(log).read_bytes()
        if len(text) != size:
            size, changed = len(text), now
        if not done and b"CHECK DONE" in text:
            done = now
        code = game.poll()
        if code is not None:
            break
        if done and now - done > 20:
            code, why = int(any(l.startswith(b"FAIL ") for l in text.splitlines())), "its check had finished but the window stayed open"
        elif b"SCRIPT ERROR" in text and now - changed > 60:
            code, why = 1, "a script error and nothing printed for a minute"
        elif now - start > timeout:
            code, why = 124, "the time limit"
        if why:
            subprocess.run(["taskkill", "/T", "/F", "/PID", str(game.pid)], capture_output=True)
            game.wait(30)
    text = Path(log).read_bytes()
    try:
        os.unlink(log)
    except OSError:
        pass
    if why:
        text += os.linesep.encode() + f"grid: window closed, {why}".encode() + os.linesep.encode()
    return code, text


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
    ap.add_argument("--watch", action="store_true", help="hold the game to twice real speed, to watch it; otherwise it runs flat out")
    args = ap.parse_args(argv[:cut])
    if args.watch:                    # slow enough to follow is also several times longer to finish
        args.timeout = max(args.timeout, 1800)
    # only the unified version is launched: a copy that lacks what is merged into the shared branch must merge it first
    git = ["git", "-C", args.path]
    if not args.stale_ok and subprocess.run(git + ["merge-base", "--is-ancestor", UNIFIED, "HEAD"], capture_output=True).returncode == 1:
        print(f"grid: not run, this copy is behind {UNIFIED}. Commit, run `git merge {UNIFIED}`, then launch (--stale-ok only for a before picture)")
        return 4
    user = argv[cut + 1:]
    if not args.script and not any(a.endswith("test") for a in user):      # a plain game would sit there doing nothing
        print("grid: not run, no check named (a flag ending in 'test', or --script)")
        return 2
    label = f"{Path(args.path).parent.parent.name}: {' '.join(user) or args.script or 'run'}"
    who = Path(args.path).resolve().parent.parent.name
    check = " ".join(a for a in user if not a.startswith(("--photos", "--out", "--watch"))) or ""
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
        if args.watch:      # a check's own pacing is set by --watch below; this holds anything that isn't a check
            command += ["--max-fps", str(args.fixed_fps * 2)]
        if args.script:
            command += ["-s", args.script]
        if args.scene:
            command.append(args.scene)
        passed_on = user + (["--watch"] if args.watch and "--watch" not in user else [])
        if passed_on:
            command += ["--", *passed_on]
        print(f"{'no window' if args.headless else f'grid cell {n + 1}'}: {label}", flush=True)
        env = own_saves(n)
        import_if_needed(Path(args.path).resolve(), env)
        code, text = play(command, args.timeout, env)
        sys.stdout.buffer.write(text)
        sys.stdout.flush()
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
