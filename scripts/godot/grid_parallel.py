"""The 3 x 3 grid as up to nine separate games, so every processor core helps: much faster than nine views in one game.

    python scripts/godot/grid_parallel.py                         every check
    python scripts/godot/grid_parallel.py test bedtest feat:kiss  just these
    python scripts/godot/grid_parallel.py --rerun-failed          only what failed last time
    python scripts/godot/grid_parallel.py test --watch            held to twice real speed, to watch; otherwise flat out

Each check takes a cell on screen (scripts/godot/grid_run.py), at most nine at once. Runs that pass are
recorded in shots/passed.md; failures go into shots/ledger.md with their test number. Nothing is run twice for
nothing: finished fixes are merged first (a run is refused while one marked fixed on the debug board is unmerged), and
--rerun-failed runs only what failed, and only once the code has changed since it failed.
"""
import hashlib
import json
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
CHECKS = ["test", "bedtest", "moretest", "moretest+greetonly", "tourtest", "bathtest", "bath-test", "pipetest", "bathtourtest",
          "fuzztest", "bathfuzztest", "bonestest", "bathbonestest", "dresstest", "triptest", "dialoguetest", "thingstest", "bathplaytest", "settingstest", "bathsettingstest", "feat:walk", "spintest", "spintest@bath", "outsidetest", "doortest", "triggerstest",
          "wing:observatory", "wing:potion-lab", "wing:greenhouse", "wing:garden", "wing:library"]
IN_BATH = {"bathtest", "bath-test", "pipetest", "bathtourtest", "bathfuzztest", "bathbonestest", "dresstest", "bathplaytest", "bathsettingstest"}
BATH_FEATURES = {"wash", "mirror", "pipe", "tub"}
LOCK = threading.Lock()


def run(name: str, round_: int) -> tuple[str, int, list]:
    scene = ""
    if name.startswith("wing:"):      # one of the other rooms, walked and used by its own check
        flags = ["--wingtest", f"--room={name[5:]}"]
        bath, scene = False, f"res://scenes/wings/{name[5:]}.tscn"
    elif name.startswith("feat:"):
        feature = name[5:]
        flags = ["--featuretest", f"--feature={feature}"]
        bath = feature.split(":")[0] in BATH_FEATURES
    else:                      # "walktest@bath": the same check, run in the bath
        flags = [f"--{p}" for p in name.removesuffix("@bath").split("+")]
        bath = name.endswith("@bath") or name.split("+")[0] in IN_BATH
    command = [sys.executable, str(RUNNER), "--path", str(GAME), "--timeout", "600"]
    if "--anyway" in sys.argv:
        command.append("--force")
    if "--watch" in sys.argv:
        command.append("--watch")
    if bath:
        command += ["--scene", "res://scenes/bath.tscn"]
    elif scene:
        command += ["--scene", scene]
    # no film of every tenth of a second per process (they would overwrite each other): each check takes its own pictures
    result = subprocess.run(command + ["--", *flags, "--photos=0"], capture_output=True, text=True, encoding="utf-8", errors="replace")
    passed, failed = 0, []
    for line in result.stdout.splitlines():
        if line.startswith("PASS "):
            passed += 1
        elif line.startswith("FAIL "):
            failed.append((passed + len(failed) + 1, line[5:].split("  ")[0]))
    if result.returncode == 3:          # the debug board: it would only repeat someone's run
        print("  skipped  " + (result.stdout.strip().splitlines() or [name])[-1], flush=True)
        return name, -1, []
    if result.returncode == 4:          # the shared branch moved on while this waited its turn: not run, so not failed
        print(f"  not run  {name}: " + (result.stdout.strip().splitlines() or [""])[-1], flush=True)
        return name, -1, []
    errors =len(re.findall(r"^SCRIPT ERROR", result.stdout, re.M))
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
    unknown = [a for a in sys.argv[1:] if a.startswith("--") and a not in ("--rerun-failed", "--anyway", "--watch")]
    unknown += [a for a in args if not (a.startswith(("wing:", "feat:")) or a.removesuffix("@bath").split("+")[0].endswith("test"))]
    if unknown:
        print("not a check or an option:", ", ".join(unknown), "(see --help)")
        return 2
    open_file = SHOTS / "failed.json"
    waiting = unmerged()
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
    round_ = 2 if "--rerun-failed" in sys.argv else 1
    tested = version()
    print(f"{len(todo)} checks: {', '.join(todo)}", flush=True)
    with ThreadPoolExecutor(max_workers=9) as pool:
        for done in as_completed([pool.submit(run, name, round_) for name in todo]):
            name, passed, failed = done.result()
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
    return 1 if failing else 0


if __name__ == "__main__":
    sys.exit(main())
