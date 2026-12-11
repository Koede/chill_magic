"""Upright copies of a wood texture (model/polish/tex/<key> -> <key>_upright), for the pieces whose grain runs up:
stiles, linenfold, posts. The castle's PBR materials are laid triplanar, which has no turn of its own, and the
photographs' grain runs across; a quarter turn of the pictures turns it. The normal map's vectors turn with it
(Godot's normal maps are Y-up: a quarter turn clockwise takes (x, y) to (y, -x)).
    python3 scripts/godot/rotate_grain.py oak
"""
import sys
from pathlib import Path
from PIL import Image

TEX = Path(__file__).resolve().parents[2] / "godot/CircleRoom/model/polish/tex"

def upright(key: str) -> None:
    src = TEX / key
    out = TEX / (key + "_upright")
    out.mkdir(exist_ok=True)
    for name in ["albedo", "rough"]:
        Image.open(src / f"{name}.jpg").rotate(-90, expand=True).save(out / f"{name}.jpg", quality=92)
    n = Image.open(src / "normal.jpg").convert("RGB").rotate(-90, expand=True)
    r, g, b = n.split()
    n = Image.merge("RGB", (g, r.point(lambda v: 255 - v), b))
    n.save(out / "normal.jpg", quality=92)
    print("wrote", out)

if __name__ == "__main__":
    for k in sys.argv[1:] or ["oak"]:
        upright(k)
