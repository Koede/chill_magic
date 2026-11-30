"""The 3 x 3 grid as nine separate games, so every processor core helps: much faster than nine views in one game.

    python scripts/godot/grid_parallel.py                         every check
    python scripts/godot/grid_parallel.py test bedtest feat:kiss  just these
    python scripts/godot/grid_parallel.py --rerun-failed          only what failed last time

Each check takes a cell on screen (scripts/godot/grid_run.py), as many at once as memory allows. Runs that pass are
recorded in shots/passed.md; only the checks that failed are run again, once. Failures go into shots/ledger.md with
their test number; the pictures are in each check's shots/.
"""
import json
import re
import subprocess
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GAME = ROOT / "godot" / "CircleRoom"
SHOTS = GAME / "shots"
RUNNER = Path(__file__).with_name("grid_run.py")
CHECKS = ["test", "bedtest", "moretest", "moretest+greetonly", "tourtest", "bathtest", "bath-test", "pipetest", "bathtourtest",
          "fuzztest", "bathfuzztest", "bonestest", "bathbonestest", "dresstest", "triptest", "dialoguetest"]
IN_BATH = {"bathtest", "bath-test", "pipetest", "bathtourtest", "bathfuzztest", "bathbonestest", "dresstest"}
BATH_FEATURES = {"wash", "mirror", "pipe", "tub"}
LOCK = threading.Lock()


def run(name: str, round_: int) -> tuple[str, int, list]:
    if name.startswith("feat:"):
        feature = name[5:]
        flags = ["--featuretest", f"--feature={feature}"]
        bath = feature.split(":")[0] in BATH_FEATURES
    else:
        flags = [f"--{p}" for p in name.split("+")]
        bath = name.split("+")[0] in IN_BATH
    command = [sys.executable, str(RUNNER), "--path", str(GAME), "--timeout", "600"]
    if bath:
        command += ["--scene", "res://scenes/bath.tscn"]
    # no film of every tenth of a second per process (they would overwrite each other): each check takes its own pictures
    result = subprocess.run(command + ["--", *flags, "--photos=0"], capture_output=True, text=True, encoding="utf-8", errors="replace")
    passed, failed = 0, []
    for line in result.stdout.splitlines():
        if line.startswith("PASS "):
            passed += 1
        elif line.startswith("FAIL "):
            failed.append((passed + len(failed) + 1, line[5:].split("  ")[0]))
    errors = len(re.findall(r"^SCRIPT ERROR", result.stdout, re.M))
    if result.returncode != 0 and not failed:
        failed.append((passed + 1, "stopped without finishing (timeout)" if result.returncode == 124 else f"exit code {result.returncode}"))
    if errors and not failed:
        failed.append((passed + 1, f"{errors} script errors"))
    (SHOTS / "logs").mkdir(parents=True, exist_ok=True)
    (SHOTS / "logs" / f"{re.sub(r'[^A-Za-z0-9+-]', '_', name)}.log").write_text(result.stdout + result.stderr, encoding="utf-8")
    return name, passed, failed


def note(path: Path, head: str, row: str) -> None:
    with LOCK:
        if not path.exists():
            path.write_text(head, encoding="utf-8")
        with path.open("a", encoding="utf-8") as f:
            f.write(row + "\n")


def main() -> int:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    open_file = SHOTS / "failed.json"
    if "--rerun-failed" in sys.argv:
        args = json.loads(open_file.read_text()) if open_file.exists() else []
        if not args:
            print("nothing failed last time")
            return 0
    todo = args or CHECKS
    started = datetime.now().strftime("%Y-%m-%d %H:%M")
    SHOTS.mkdir(parents=True, exist_ok=True)
    (SHOTS / ".gdignore").touch()
    clock = time.time()
    total_pass = total_fail = 0
    failing: dict[str, list] = {}
    for round_ in (1, 2):
        if not todo:
            break
        print(f"round {round_}: {len(todo)} checks: {', '.join(todo)}", flush=True)
        failing = {}
        with ThreadPoolExecutor(max_workers=9) as pool:
            for done in as_completed([pool.submit(run, name, round_) for name in todo]):
                name, passed, failed = done.result()
                total_pass += passed
                total_fail += len(failed)
                left = len(todo)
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
        todo = list(failing)
        open_file.write_text(json.dumps(todo))
    print(f"DONE in {time.time() - clock:.0f} s: {total_pass} passed, {total_fail} failed; still failing after rerun: {', '.join(failing) or 'none'}")
    return 1 if failing else 0


if __name__ == "__main__":
    sys.exit(main())
