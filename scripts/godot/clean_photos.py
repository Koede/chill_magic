"""Delete debug photos that are finished with: used for a fix that is done, or never used at all.

    python scripts/godot/clean_photos.py            delete them
    python scripts/godot/clean_photos.py --dry-run  only say what would go

Kept: pictures (or whole folders) named in godot/CircleRoom/shots/ledger.md, shots/scan/ledger.md or
shots/improvements.md on a line that is still open. A line is finished once it says "fixed" or "dismissed" in a table
cell of its own (the ledger's "reviewed" column), and its pictures then go. Everything else under shots/ that is a
picture is removed; the tables themselves stay.
Run it after the reviewers have finished looking, never while the grid or a reviewer is still reading the pictures.
Any other option, --help included, deletes nothing: --help prints this and an unknown one stops with an error.
"""
import argparse
import re
from pathlib import Path

SHOTS = (Path(__file__).resolve().parents[2] / "godot" / "CircleRoom" / "shots").resolve()
TABLES = ["ledger.md", "scan/ledger.md", "improvements.md"]
PICTURES = {".png", ".jpg", ".jpeg", ".import"}
DONE = re.compile(r"\|\s*(fixed|dismissed)\b[^|]*(?=\|)", re.IGNORECASE)
NAMED = re.compile(r"shots/[\w+./\\ '’ëé-]*[\w'’ëé]")


def kept() -> list[Path]:
    out = []
    for table in TABLES:
        path = SHOTS / table
        if not path.exists():
            continue
        for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
            if DONE.search(line):
                continue
            for name in NAMED.findall(line):
                target = (SHOTS.parent / name.strip()).resolve()
                if target.exists() and target != SHOTS and target.is_relative_to(SHOTS) and target not in (SHOTS / "film", SHOTS / "issues"):
                    out.append(target)
    return out


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter, allow_abbrev=False)
    ap.add_argument("--dry-run", action="store_true", help="only say what would go")
    dry = ap.parse_args().dry_run
    if not SHOTS.exists():
        return
    keep = kept()
    gone = size = held = 0
    for path in SHOTS.rglob("*"):
        if not path.is_file() or path.suffix.lower() not in PICTURES:
            continue
        if any(path == k or path.is_relative_to(k) for k in keep):
            held += 1
            continue
        size += path.stat().st_size
        gone += 1
        if not dry:
            path.unlink()
    if not dry:
        for folder in sorted((p for p in SHOTS.rglob("*") if p.is_dir()), key=lambda p: len(p.parts), reverse=True):
            if not any(folder.iterdir()):
                folder.rmdir()
    print(f"{'would delete' if dry else 'deleted'} {gone} pictures ({size / 1e6:.0f} MB), kept {held} still in use")


if __name__ == "__main__":
    main()
