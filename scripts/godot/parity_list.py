"""The web-to-Godot feature list (FWI-75). godot/CircleRoom/data/parity.json is the source; docs/godot_parity.md is
made from it, never edited by hand.

    python scripts/godot/parity_list.py            make docs/godot_parity.md again
    python scripts/godot/parity_list.py --check    PASS and FAIL lines; exit 1 if a row is incomplete, a prompt of the
                                                   web circle room has no row, or the page is out of date
"""
import json
import re
import sys
from pathlib import Path

import grid_parallel

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "godot" / "CircleRoom" / "data" / "parity.json"
PAGE = ROOT / "docs" / "godot_parity.md"
WEB = ROOT / "godot" / "CircleRoom" / "data" / "web_parity.json"


def page(rows: list) -> str:
    count = {s: sum(r.get("status") == s for r in rows) for s in ("done", "partial", "missing")}
    out = ["# Godot parity with the web game", "",
           "Made by `python scripts/godot/parity_list.py` from `godot/CircleRoom/data/parity.json`. Do not edit this page.", "",
           f"{len(rows)} features: {count['done']} done, {count['partial']} partial, {count['missing']} missing. "
           "A check is run with `tools/run_godot_checks.sh <name>`.", ""]
    for area in dict.fromkeys(r["area"] for r in rows):
        out += [f"## {area.capitalize()}", "", "| Feature | Status | Check | Issue | Web source | Note |", "|---|---|---|---|---|---|"]
        out += [f"| {r['feature']} | {r.get('status', '')} | {'`' + r['check'] + '`' if r.get('check') else ''} | {r.get('issue', '')} | `{r['web']}` | {r.get('note', '')} |"
                for r in rows if r["area"] == area]
        out.append("")
    return "\n".join(out)


def check(rows: list) -> int:
    bad = 0

    def ok(what: str, good: bool, note="") -> None:
        nonlocal bad
        print(("PASS " if good else "FAIL ") + what + ("" if good else f"  {note}"))
        bad += not good

    for r in rows:
        wrong = []
        if r.get("status") not in ("done", "partial", "missing"):
            wrong.append("no status")
        if r.get("status") == "done" and not r.get("check"):
            wrong.append("done without a check")
        if r.get("check") and r["check"] not in grid_parallel.CHECKS:
            wrong.append(f"no check called {r['check']}")
        if r.get("status") in ("partial", "missing") and not re.fullmatch(r"FWI-\d+", r.get("issue", "")):
            wrong.append("not done and no Linear issue")
        if not r.get("web") or not (ROOT / r["web"]).exists():
            wrong.append("no such web source")
        ok(f"parity row: {r.get('area')}: {r.get('feature')}", not wrong, "; ".join(wrong))
    listed = {p for r in rows for p in r.get("prompts", [])}
    web = {p["text"] for p in json.loads(WEB.read_text(encoding="utf-8"))["prompts"]}
    ok("every prompt of the web circle room has a row", web <= listed, sorted(web - listed))
    ok("no row names a prompt the web room no longer has", listed <= web, sorted(listed - web))
    ok("docs/godot_parity.md is up to date", PAGE.exists() and PAGE.read_text(encoding="utf-8") == page(rows), "run python scripts/godot/parity_list.py")
    print(f"PARITY LIST CHECK DONE, failures: {bad}")
    return 1 if bad else 0


if __name__ == "__main__":
    unknown = [a for a in sys.argv[1:] if a != "--check"]
    if unknown:
        print(__doc__)
        sys.exit(0 if unknown[0] in ("-h", "--help") else 2)
    found = json.loads(SOURCE.read_text(encoding="utf-8"))["rows"]
    if "--check" in sys.argv:
        sys.exit(check(found))
    PAGE.write_text(page(found), encoding="utf-8", newline="\n")
    print(f"{PAGE.relative_to(ROOT)}: {len(found)} rows")
