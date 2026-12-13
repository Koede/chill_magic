"""Paint the Portrait Hall's oil portraits (design bible section 13, 'Art identity': painted, stylised, no photographs).
scripts/wing_portrait_hall.gd hangs them in carved frames.

    python scripts/godot/paint_portraits.py      writes godot/CircleRoom/model/wings/tex/portrait_<name>.jpg

Five sleepers, each painted at the aspect of its frame's canvas: the old headmaster (white beard, black cap, red hood),
the cook (kerchief cap, apron, pink cheeks), the cat on its cushion (and the same cat with one eye open, which the room
swaps in as you pass), the astronomer (pointed hat, spectacles, stars on the hat and gown) and the young apprentice
(braid, green dress, white collar). Light comes from the upper left, as from the hall's windows across from them.

Each portrait has its own module (portrait_<name>.py) on the shared oil painter in portrait_kit.py: soft shaded masses,
fur, hair and beard as flowing strands, a brushed oil pass that keeps eyes, lips and fine lines crisp, a canvas tooth,
a fine craquelure and a warm varnish. Procedural numpy + Pillow only; nothing is a photograph.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import portrait_apprentice
import portrait_astronomer
import portrait_cat
import portrait_cook
import portrait_headmaster

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "godot" / "CircleRoom" / "model" / "wings" / "tex"


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, fn in (("headmaster", portrait_headmaster.paint), ("cook", portrait_cook.paint),
                     ("cat", portrait_cat.paint), ("astronomer", portrait_astronomer.paint),
                     ("apprentice", portrait_apprentice.paint)):
        fn().save(OUT / f"portrait_{name}.jpg", quality=92)
    portrait_cat.paint(awake=True).save(OUT / "portrait_cat_awake.jpg", quality=92)
    for f in sorted(OUT.glob("portrait_*.jpg")):
        print(f.name, f.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
