"""The shared debug board: what every debugger, in every worktree, is running, has already passed or failed, and is
fixing, so nobody redoes another's work or goes round in a loop. grid_run.py reads and writes it for each run.

    python scripts/godot/debug_board.py show
    python scripts/godot/debug_board.py claim "juniper never settles" --who p-companions     before fixing something
    python scripts/godot/debug_board.py fixed "juniper never settles" --who p-companions     once the fix is committed
    python scripts/godot/debug_board.py merged "juniper never settles"                       once it is in the main branch

    python scripts/godot/debug_board.py idea "the tea cup floats above its saucer" --who p-interact --from "--bathtest"

Every pass collects what could be better, however small: grid_run.py files the NOTE: lines and engine warnings of each
run, and anyone who notices something adds it with "idea". Readable copies: _worktrees/DEBUG_BOARD.md and
_worktrees/IMPROVEMENTS.md.
"""
import contextlib
import ctypes
import hashlib
import json
import os
import subprocess
import sys
import time
from datetime import datetime
from pathlib import Path

HOME = Path(r"E:\Games\magicchill\_worktrees")
DATA, PAGE, LOCK = HOME / ".debug_board.json", HOME / "DEBUG_BOARD.md", HOME / ".debug_board.lock"
IDEAS = HOME / "IMPROVEMENTS.md"


def alive(pid: int) -> bool:
    handle = ctypes.windll.kernel32.OpenProcess(0x1000, False, pid)
    if not handle:
        return False
    code = ctypes.c_ulong()
    ctypes.windll.kernel32.GetExitCodeProcess(handle, ctypes.byref(code))
    ctypes.windll.kernel32.CloseHandle(handle)
    return code.value == 259


def version(game: str) -> str:
    """A fingerprint of the game's code in a checkout: the same code anywhere gives the same answer."""
    def git(*args: str) -> bytes:
        return subprocess.run(["git", "-C", game, *args], capture_output=True).stdout
    h = hashlib.sha1()
    h.update(git("rev-parse", "HEAD:./"))
    h.update(git("diff", "HEAD", "--", ".", ":(exclude)*.import"))
    for name in git("ls-files", "--others", "--exclude-standard", "-z", "--", ".").split(b"\0"):
        if name and not name.endswith(b".import"):
            with contextlib.suppress(OSError):
                h.update(name)
                h.update((Path(game) / name.decode("utf-8", "replace")).read_bytes())
    return h.hexdigest()[:12]


@contextlib.contextmanager
def board():
    """The board's contents, locked while you hold them, saved when you let go."""
    waited = 0.0
    while True:
        try:
            os.close(os.open(LOCK, os.O_CREAT | os.O_EXCL))
            break
        except FileExistsError:
            time.sleep(0.1)
            waited += 0.1
            if waited > 15:                       # whoever held it is gone
                LOCK.unlink(missing_ok=True)
    try:
        try:
            data = json.loads(DATA.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            data = {"runs": {}, "claims": {}}
        yield data
        DATA.write_text(json.dumps(data, indent=1), encoding="utf-8")
        PAGE.write_text(page(data), encoding="utf-8")
        IDEAS.write_text(ideas_page(data), encoding="utf-8")
    finally:
        LOCK.unlink(missing_ok=True)


def page(data: dict) -> str:
    out = "# Debug board\n\nCheck here before running or fixing anything.\n\n## Being fixed\n| problem | who | state | when |\n|---|---|---|---|\n"
    for problem, c in data["claims"].items():
        out += f"| {problem} | {c['who']} | {c['state']} | {c['when']} |\n"
    out += "\n## Runs\n| check | code | who | state | when | what failed |\n|---|---|---|---|---|---|\n"
    for r in sorted(data["runs"].values(), key=lambda r: r["when"], reverse=True)[:80]:
        state = r["state"] if r["state"] != "running" or alive(r["pid"]) else "stopped"
        out += f"| {r['check']} | {r['version']} | {r['who']} | {state} | {r['when']} | {'; '.join(r.get('failed', []))[:200]} |\n"
    return out


def ideas_page(data: dict) -> str:
    out = ("# Things to improve\n\nEverything noticed while testing and fixing, small things included. Most often seen first.\n\n"
           "| # | what | seen | in | noticed by | first |\n|---|---|---|---|---|---|\n")
    rows = sorted(data.get("ideas", {}).items(), key=lambda kv: -kv[1]["times"])
    for n, (what, i) in enumerate(rows, 1):
        out += f"| {n} | {what.replace('|', '/')} | {i['times']} | {', '.join(i['in'][:5])} | {', '.join(i['by'])} | {i['first']} |\n"
    return out


def ideas(found: list, who: str, source: str) -> int:
    """Add things noticed; the same thing again only raises its count. Returns how many were new."""
    new = 0
    if not found:
        return 0
    with board() as data:
        book = data.setdefault("ideas", {})
        for what in found:
            what = " ".join(what.split())[:300]
            if not what:
                continue
            new += what not in book
            i = book.setdefault(what, {"times": 0, "in": [], "by": [], "first": now()})
            i["times"] += 1
            for key, value in (("in", source), ("by", who)):
                if value and value not in i[key]:
                    i[key].append(value)
    return new


def now() -> str:
    return datetime.now().strftime("%m-%d %H:%M:%S")


def start(check: str, game: str, who: str, force: bool = False) -> tuple[str, str]:
    """Take on a run. Returns (key, "") to go ahead, or ("", why it would only repeat someone's work)."""
    code = version(game)
    key = f"{check}|{code}"
    with board() as data:
        seen = data["runs"].get(key)
        if seen and not force:
            if seen["state"] == "running" and alive(seen["pid"]):
                return "", f"{seen['who']} is running '{check}' on this same code right now"
            if seen["state"] == "passed":
                return "", f"'{check}' already passed on this same code ({seen['who']}, {seen['when']})"
            if seen["state"] == "failed":
                return "", (f"'{check}' already failed on this same code ({seen['who']}, {seen['when']}): "
                            f"{'; '.join(seen.get('failed', []))}. Fix and merge first")
        data["runs"][key] = {"check": check, "version": code, "who": who, "state": "running", "pid": os.getpid(), "when": now()}
    return key, ""


def end(key: str, state: str, failed: list) -> None:
    with board() as data:
        if key in data["runs"]:
            data["runs"][key].update(state=state, failed=failed, when=now())


def main() -> int:
    args = sys.argv[1:]
    who = args[args.index("--who") + 1] if "--who" in args else Path.cwd().name
    verb = args[0] if args else "show"
    if verb == "show":
        with board() as data:
            print(page(data))
        return 0
    if verb == "idea" and len(args) >= 2:
        source = args[args.index("--from") + 1] if "--from" in args else ""
        print("noted" if ideas([args[1]], who, source) else "already on the list, counted again")
        return 0
    if verb not in ("claim", "fixed", "merged") or len(args) < 2:
        print(__doc__)
        return 1
    problem = args[1]
    with board() as data:
        held = data["claims"].get(problem)
        if verb == "claim" and held and held["who"] != who:
            print(f"already taken: {held['who']} has '{problem}' ({held['state']}, {held['when']})")
            return 3
        data["claims"][problem] = {"who": who if verb != "merged" or not held else held["who"],
                                   "state": {"claim": "being fixed", "fixed": "fixed, waiting to be merged", "merged": "merged"}[verb], "when": now()}
    print(f"{verb}: {problem}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
