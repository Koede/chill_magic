"""Contact sheets from the debug films (godot/CircleRoom/shots/film/<name>/), so many photos can be looked over at once.

    python scripts/godot/film_sheet.py              every film, 30 photos a sheet, evenly spread
    python scripts/godot/film_sheet.py pipetest 60  one film, 60 photos
Sheets are written to godot/CircleRoom/shots/film/<name>_sheet<N>.jpg.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

FILM = Path(__file__).resolve().parents[2] / "godot" / "CircleRoom" / "shots" / "film"
COLUMNS, ROWS, CELL = 5, 6, (384, 240)


def sheets(folder: Path, wanted: int) -> None:
    photos = sorted(folder.glob("*.jpg"))
    if not photos:
        return
    if len(photos) > wanted:
        photos = [photos[i * len(photos) // wanted] for i in range(wanted)]
    per = COLUMNS * ROWS
    for n in range(0, len(photos), per):
        page = Image.new("RGB", (COLUMNS * CELL[0], ROWS * CELL[1]), "black")
        for i, path in enumerate(photos[n:n + per]):
            shot = Image.open(path).convert("RGB")
            shot.thumbnail(CELL)
            at = ((i % COLUMNS) * CELL[0], (i // COLUMNS) * CELL[1])
            page.paste(shot, at)
            ImageDraw.Draw(page).text((at[0] + 4, at[1] + 4), path.stem, fill="yellow")
        out = FILM / f"{folder.name}_sheet{n // per}.jpg"
        page.save(out, quality=85)
        print(out)


if __name__ == "__main__":
    names = sys.argv[1:2] or [d.name for d in FILM.iterdir() if d.is_dir()]
    for name in names:
        sheets(FILM / name, int(sys.argv[2]) if len(sys.argv) > 2 else COLUMNS * ROWS)
