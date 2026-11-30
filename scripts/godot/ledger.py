"""The grid writes each failed assertion into godot/CircleRoom/shots/ledger.md as it happens. This adds what it cannot
see from inside, the script errors and crashes in grid.log, so a reviewer finds everything in one table.

    python scripts/godot/ledger.py            after a run of scenes/grid.tscn with grid.log beside the project
"""
import re
from datetime import datetime
from pathlib import Path

GAME = Path(__file__).resolve().parents[2] / "godot" / "CircleRoom"
LOG, LEDGER = GAME / "grid.log", GAME / "shots" / "ledger.md"

HEAD = ("| run | check | test # | test of run | window | what failed | pictures | reviewed | Linear |\n"
        "|---|---|---|---|---|---|---|---|---|\n")


def main() -> None:
    if not LOG.exists():
        raise SystemExit("no grid.log yet")
    run = datetime.fromtimestamp(LOG.stat().st_mtime).strftime("%Y-%m-%d %H:%M")
    rows = []
    text = LOG.read_text(encoding="utf-8", errors="replace").splitlines()
    seen = {}
    for i, line in enumerate(text):
        if line.startswith("SCRIPT ERROR") or line.startswith("CrashHandlerException"):
            where = next((t.strip() for t in text[i + 1:i + 3] if t.strip().startswith("at:")), "")
            key = (line.strip()[:160], where)
            seen[key] = seen.get(key, 0) + 1
    for (what, where), count in seen.items():
        what = re.sub(r"\|", "/", f"{what} {where}")
        rows.append(f"| {run} | script | | | | {what} (x{count}) | grid.log | | |")
    old = LEDGER.read_text(encoding="utf-8") if LEDGER.exists() else HEAD
    new = [r for r in rows if r not in old]
    LEDGER.parent.mkdir(exist_ok=True)
    LEDGER.write_text(old + "".join(r + "\n" for r in new), encoding="utf-8")
    print(f"{len(new)} new entries, {old.count(chr(10)) - 2 + len(new)} in {LEDGER}")


if __name__ == "__main__":
    main()
