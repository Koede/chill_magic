"""The 3 x 3 grid as up to nine separate games, so every processor core helps: much faster than nine views in one game.

    python scripts/godot/grid_parallel.py                         every check
    python scripts/godot/grid_parallel.py test bedtest feat:kiss  just these
    python scripts/godot/grid_parallel.py --rerun-failed          only what failed last time
    python scripts/godot/grid_parallel.py test --watch            held to twice real speed, to watch; otherwise flat out
    python scripts/godot/grid_parallel.py --headless --jobs=2     no windows, two at a time (tools/run_godot_checks.sh)
    python scripts/godot/grid_parallel.py --direct parity:load    no grid and no debug board: $GODOT headless (for CI)
    python scripts/godot/grid_parallel.py --list [checks]         what would be run, and the command for each

Names: a flag without its dashes ("bedtest", "walktest@bath" in the bath, "a+b" for two flags), "feat:<feature>",
"wing:<room>", "rhythm:<room>", "ways:<room>" (its hidden doors), "trinkets:<room>", "season:<room>", "parity:<area>" (godot/CircleRoom/scripts/parity.gd), "castle", "arch", "audio", "web" (the data read out of
the web game is up to date) and "paritylist" (the feature list of data/parity.json is complete). Every check ends in one line, "passed" or "FAILED", and the exit code is 1 if any failed.
SKIP lines are not failures; a check
the grid refused to launch because the copy is behind the shared branch makes the exit code 2.

Each check takes a cell on screen (scripts/godot/grid_run.py), at most nine at once. Runs that pass are
recorded in shots/passed.md; failures go into shots/ledger.md with their test number. Nothing is run twice for
nothing: finished fixes are merged first (a run is refused while one marked fixed on the debug board is unmerged), and
--rerun-failed runs only what failed, and only once the code has changed since it failed.
"""
import hashlib
import json
import os
import re
import subprocess
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import datetime
from pathlib import Path

import debug_board

ROOT = Path(__file__).resolve().parents[2]
GAME = ROOT / "godot" / "CircleRoom"
SHOTS = GAME / "shots"
RUNNER = Path(__file__).with_name("grid_run.py")
PARITY = ["load", "lines", "objects", "interact", "save", "anim", "sit", "passable", "bathsteps"]      # FWI-74 to FWI-87
# every feature of scripts/feature_check.gd; none is retired
FEATURES = ["talk", "hug", "kiss", "pat", "dance", "walk", "bed", "tea", "stars", "bottle", "gifts", "greet", "desk", "tea_table",
            "lanterns", "roof", "curtains", "safety", "menu", "kissframe", "leave", "waltz", "wash", "mirror", "pipe", "tub"]
WINGS = sorted(f.stem for f in (GAME / "scenes" / "wings").glob("*.tscn"))
TRINKET_ROOMS = sorted({i["room"] for i in json.load(open(GAME / "data" / "trinkets.json"))["items"]})      # the little collectibles (trinkets_check.gd)
WAYS = sorted({r for l in json.load(open(GAME / "data" / "passages.json"))["links"] for r in l["ends"]})      # the rooms with a hidden door (passages_check.gd)
RHYTHM = ["entrance-hall", "dining-hall", "library"]      # the castle's day and night (scripts/rhythm_check.gd)
CHECKS = (["web", "paritylist", "layout"] + [f"parity:{p}" for p in PARITY]
          + ["test", "bedtest", "moretest", "moretest+greetonly", "tourtest", "bathtest", "bathtest+second=maren", "bath-test", "pipetest", "bathtourtest",
             "fuzztest", "bathfuzztest", "bonestest", "bathbonestest", "dresstest", "triptest", "dialoguetest", "thingstest", "closettest",
             "bathplaytest", "settingstest", "bathsettingstest", "spintest", "spintest@bath", "outsidetest", "doortest",
             "triggerstest", "hallwaytest", "castle", "arch", "rooftops", "audio", "journal", "walkwith", "fire", "weather", "weather:hall", "weather:garden", "weather:orchard-court", "weather:corvain", "weather:elenwes-room", "weather:kitchen", "season:entrance-hall", "season:library",
             "eveningtest+ritual=story", "eveningtest+ritual=tea", "eveningtest+ritual=balcony", "eveningtest+ritual=afterbath", "eveningbathtest"]
          + [f"feat:{f}" for f in FEATURES] + [f"wing:{w}" for w in WINGS] + [f"rhythm:{w}" for w in RHYTHM] + [f"ways:{w}" for w in WAYS] + [f"trinkets:{w}" for w in TRINKET_ROOMS])
IN_BATH = {"eveningbathtest", "bathtest", "bath-test", "pipetest", "bathtourtest", "bathfuzztest", "bathbonestest", "dresstest", "bathplaytest", "bathsettingstest"}
BATH_FEATURES = {"wash", "mirror", "pipe", "tub"}
OPTIONS = ("--rerun-failed", "--anyway", "--watch", "--headless", "--direct", "--list")
LOCK = threading.Lock()


def what_to_run(name: str) -> tuple[str, str, list]:
    """The script, the scene and the flags that make a check of this name."""
    if name.startswith("parity:"):
        return "res://scripts/parity.gd", "", [f"--{name[7:]}-test"]
    if name == "fire":      # every fire in every room: burning upwards, nothing drawn in front (fire_check.gd)
        return "res://scripts/fire_check.gd", "", ["--firetest"]
    if name == "audio":
        return "res://scripts/audio_check.gd", "", ["--audiotest"]
    if name == "journal":      # the desk journal: filled by what you find, in your voice, by room, blanks for the rest (journal_check.gd)
        return "res://scripts/journal_check.gd", "", ["--journaltest"]
    if name == "rooftops":
        return "", "res://scenes/rooftops.tscn", ["--rooftest"]
    if name == "castle":
        return "", "res://scenes/wings/entrance-hall.tscn", ["--castletest"]
    if name == "arch":      # the open arches walked through with no card (arch_check.gd)
        return "", "res://scenes/wings/entrance-hall.tscn", ["--archtest"]
    if name == "walkwith":      # Elenwë walking the castle with you: follows, waits, goes home (walk_with_check.gd)
        return "", "res://scenes/wings/entrance-hall.tscn", ["--walkwithtest", "--walkwith"]
    if name.startswith("trinkets:"):      # the little things kept in one room: laid, in reach, kept, listed (trinkets_check.gd)
        return "", f"res://scenes/wings/{name[9:]}.tscn", ["--trinkettest"]
    if name.startswith("rhythm:"):      # a day and a night in one room: candles, lights out, the people in bed
        return "", f"res://scenes/wings/{name[7:]}.tscn", ["--rhythmtest", f"--room={name[7:]}"]
    if name.startswith("ways:"):      # its hidden doors: found, opened, floor where they let out, the other end in its room
        return "", f"res://scenes/wings/{name[5:]}.tscn", ["--passagetest", f"--room={name[5:]}"]
    if name == "weather":      # the castle's one sky, the library's sky panel, seasons and snow (weather_check.gd)
        return "", "res://scenes/wings/library.tscn", ["--weathertest"]
    if name == "weather:hall":      # the Entrance Hall's leak and gusts in a storm
        return "", "res://scenes/wings/entrance-hall.tscn", ["--weathertest", "--weather=storm,22"]
    if name.startswith("season:"):      # the four seasons' decorations come and go in one room (season_check.gd)
        return "", f"res://scenes/wings/{name[7:]}.tscn", ["--seasontest", f"--room={name[7:]}"]
    if name.startswith("weather:"):      # a courtyard opens at the castle's hour, in its weather (weather_check.gd court)
        return "", f"res://scenes/wings/{name[8:]}.tscn", ["--weathertest", "--weather=rain,22", f"--room={name[8:]}"]
    if name.startswith("wing:"):      # one of the other rooms, walked and used by its own check
        return "", f"res://scenes/wings/{name[5:]}.tscn", ["--wingtest", f"--room={name[5:]}"]
    if name.startswith("feat:"):
        feature = name[5:]
        flags = ["--featuretest", f"--feature={feature}"]
        bath = feature.split(":")[0] in BATH_FEATURES
    else:                      # "walktest@bath": the same check, run in the bath
        flags = [f"--{p}" for p in name.removesuffix("@bath").split("+")]
        bath = name.endswith("@bath") or name.split("+")[0] in IN_BATH
    return "", "res://scenes/bath.tscn" if bath else "", flags


def command_for(name: str) -> list:
    if name == "web":
        return ["node", "scripts/godot/extract_web_parity.mjs", "--check"]
    if name == "paritylist":      # data/parity.json is complete and docs/godot_parity.md is made from it
        return [sys.executable, "scripts/godot/parity_list.py", "--check"]
    if name == "layout":      # the castle's doors, arrivals and ways back (data/castle.json, layout_check.py)
        return [sys.executable, "scripts/godot/layout_check.py"]
    script, scene, flags = what_to_run(name)
    # no film of every tenth of a second per process (they would overwrite each other): each check takes its own pictures
    flags = [*flags, "--photos=0"]
    if "--direct" in sys.argv:      # without the grid: no window, no debug board
        command = [os.environ.get("GODOT", "godot"), "--headless", "--fixed-fps", "30", "--path", str(GAME)]
        return command + (["-s", script] if script else []) + ([scene] if scene else []) + ["--", *flags]
    command = [sys.executable, str(RUNNER), "--path", str(GAME), "--timeout", "600"]
    command += [a for a in ("--watch", "--headless") if a in sys.argv]
    if "--anyway" in sys.argv:
        command.append("--force")
    command += (["--script", script] if script else []) + (["--scene", scene] if scene else [])
    return command + ["--", *flags]


# the walks of the whole castle (every door of every room) and of the hallway take longer than a quarter of an hour on a small machine
LONG = ("castle", "hallwaytest")


def run(name: str, round_: int) -> tuple[str, int, list]:
    direct = "--direct" in sys.argv
    try:
        result = subprocess.run(command_for(name), cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace",
                                timeout=(3600 if name in LONG else 900) if direct or name in ("web", "paritylist", "layout") else None)      # in the grid, grid_run keeps the time
    except subprocess.TimeoutExpired:
        return name, 0, [(1, "stopped without finishing (timeout)")]
    out = result.stdout + ("\n" + result.stderr if direct else "")      # the engine's own errors come on the other stream
    passed, failed = 0, []
    for line in out.splitlines():
        if line.startswith("PASS "):
            passed += 1
        elif line.startswith("FAIL "):
            failed.append((passed + len(failed) + 1, line[5:].split("  ")[0]))
    if result.returncode == 3 and not direct:          # the debug board: it would only repeat someone's run
        print("  skipped  " + (out.strip().splitlines() or [name])[-1], flush=True)
        return name, -1, []
    if result.returncode == 4 and not direct:          # the shared branch moved on while this waited its turn: not run, so not failed
        print(f"  not run  {name}: " + (out.strip().splitlines() or [""])[-1], flush=True)
        return name, -2, []
    errors = len(re.findall(r"^SCRIPT ERROR", out, re.M))
    if result.returncode != 0 and not failed:
        failed.append((passed + 1, "stopped without finishing (timeout)" if result.returncode == 124 else f"exit code {result.returncode}"))
    if errors and not any("script errors" in w for _, w in failed):
        failed.append((passed + len(failed) + 1, f"{errors} script errors"))
    (SHOTS / "logs").mkdir(parents=True, exist_ok=True)
    (SHOTS / "logs" / f"{re.sub(r'[^A-Za-z0-9+-]', '_', name)}.log").write_text(result.stdout + result.stderr, encoding="utf-8")
    return name, passed, failed


def note(path: Path, head: str, row: str) -> None:
    with LOCK:
        if not path.exists():
            path.write_text(head, encoding="utf-8")
        with path.open("a", encoding="utf-8") as f:
            f.write(row + "\n")


def git(*args: str) -> str:
    return subprocess.run(["git", "-C", str(ROOT), *args], capture_output=True, text=True).stdout.strip()


def unmerged() -> list:
    """Fixes their owners have marked finished on the debug board that this checkout still lacks. Work in progress on a
    branch doesn't hold a run up."""
    with debug_board.board() as data:
        done = {c["who"] for c in data["claims"].values() if c["state"].startswith("fixed")}
    return sorted(f"claude/{who}" for who in done
                  if git("rev-list", "--count", f"HEAD..claude/{who}") not in ("", "0"))


def version() -> str:
    """What the game's code is right now: the commit plus any edit not committed yet."""
    return hashlib.sha1((git("rev-parse", "HEAD") + git("diff", "HEAD", "--", "godot/CircleRoom/scripts", "godot/CircleRoom/shaders",
                                                          "godot/CircleRoom/data")).encode()).hexdigest()


def main() -> int:
    if {"-h", "--help"} & set(sys.argv[1:]):
        print(__doc__)
        return 0
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    # anything else would start a plain game that runs no check
    unknown = [a for a in sys.argv[1:] if a.startswith("--") and a not in OPTIONS and not re.fullmatch(r"--jobs=[1-9]", a)]
    unknown += [a for a in args if not (a.startswith(("wing:", "feat:", "parity:", "rhythm:", "ways:", "trinkets:", "weather:", "season:")) or a in ("web", "paritylist", "layout", "audio", "journal", "walkwith", "fire", "castle", "arch", "rooftops", "weather", "weather:hall")
                                        or a.removesuffix("@bath").split("+")[0].endswith("test"))]
    if unknown:
        print("not a check or an option:", ", ".join(unknown), "(see --help)")
        return 2
    if "--list" in sys.argv:
        for name in args or CHECKS:
            print(f"{name}: {' '.join(command_for(name))}")
        return 0
    direct = "--direct" in sys.argv
    jobs = next((int(a[7:]) for a in sys.argv if a.startswith("--jobs=")), 9)
    open_file = SHOTS / "failed.json"
    waiting = [] if direct else unmerged()
    if waiting and "--anyway" not in sys.argv:
        print("merge these fixes first, so the run tests them:", ", ".join(waiting))
        return 2
    if "--rerun-failed" in sys.argv:
        kept = json.loads(open_file.read_text()) if open_file.exists() else {}
        args = kept.get("checks", []) if isinstance(kept, dict) else kept
        if not args:
            print("nothing failed last time")
            return 0
        if isinstance(kept, dict) and kept.get("version") == version() and "--anyway" not in sys.argv:
            print("nothing has been fixed since these failed, so they are not run again:", ", ".join(args))
            return 2
    todo = args or CHECKS
    started = datetime.now().strftime("%Y-%m-%d %H:%M")
    SHOTS.mkdir(parents=True, exist_ok=True)
    (SHOTS / ".gdignore").touch()
    clock = time.time()
    total_pass = total_fail = 0
    failing: dict[str, list] = {}
    not_run: list = []
    round_ = 2 if "--rerun-failed" in sys.argv else 1
    tested = version()
    print(f"{len(todo)} checks: {', '.join(todo)}", flush=True)
    if direct and any(name not in ("web", "paritylist", "layout") for name in todo):      # the data checks need no engine
        subprocess.run([os.environ.get("GODOT", "godot"), "--headless", "--path", str(GAME), "--import"], capture_output=True, timeout=900)
    with ThreadPoolExecutor(max_workers=jobs) as pool:
        for done in as_completed([pool.submit(run, name, round_) for name in todo]):
            name, passed, failed = done.result()
            if passed == -2:
                not_run.append(name)
            if passed < 0:
                continue
            total_pass += passed
            total_fail += len(failed)
            print(f"  {'passed' if not failed else 'FAILED'}  {name}: {passed} passed, {len(failed)} failed  "
                  f"[total {total_pass} passed, {total_fail} failed, {time.time() - clock:.0f} s]", flush=True)
            if not failed:
                note(SHOTS / "passed.md", "| run | round | check | tests passed |\n|---|---|---|---|\n", f"| {started} | {round_} | {name} | {passed} |")
            else:
                failing[name] = failed
                for index, what in failed:
                    print(f"      test {index}: {what}", flush=True)
                    note(SHOTS / "ledger.md", "| run | check | test # | test of run | window | what failed | pictures | reviewed | Linear |\n|---|---|---|---|---|---|---|---|---|\n",
                         f"| {started} | {name} | {index} |  |  | {what} (round {round_}) | shots/logs | | |")
                open_file.write_text(json.dumps({"version": tested, "checks": list(failing)}))
    open_file.write_text(json.dumps({"version": tested, "checks": list(failing)}))
    print(f"DONE in {time.time() - clock:.0f} s: {total_pass} passed, {total_fail} failed; to fix, merge, then --rerun-failed: {', '.join(failing) or 'none'}")
    if not_run:                  # a check that was never launched has not passed
        print(f"NOT RUN ({len(not_run)}): {', '.join(not_run)}")
    return 1 if failing else 2 if not_run else 0


if __name__ == "__main__":
    sys.exit(main())
