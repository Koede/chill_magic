"""Recolour Poly Haven textures to the colours the design bible asks for, keeping their photographed detail.
Each result is a new folder; the normal, roughness and AO maps are copied unchanged.

    python3 scripts/polyhaven/recolour.py
"""
import os, shutil
import numpy as np
from PIL import Image

T = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "textures")

# source, new name, (dark colour, light colour), luminance gain
JOBS = [
    ("floral_jacquard", "rose_damask", ((122, 62, 70), (214, 158, 156)), 2.6),   # worn rose damask loveseat
    ("velour_velvet", "moss_velvet", ((44, 58, 30), (122, 142, 82)), 1.6),       # faded moss-green velvet cushions
    ("clay_plaster", "limewash_plaster", ((196, 182, 156), (240, 230, 210)), 1.5),  # warm cream limewash walls
    ("sandstone_cracks", "dressed_stone", ((150, 138, 118), (226, 214, 190)), 1.3),  # pale dressed sandstone: chimneypiece, arch stones
    ("book_pattern", "book_cloth", ((150, 150, 150), (238, 238, 238)), 2.2),  # grey book cloth, each binding tints it
    ("leather_red_02", "book_leather", ((136, 136, 136), (232, 232, 232)), 2.2),  # grey calf, each binding tints it
]

for src, dst, (dark, light), gain in JOBS:
    a = np.asarray(Image.open(os.path.join(T, src, "albedo.jpg")).convert("RGB"), float) / 255
    lum = a @ np.array([0.2126, 0.7152, 0.0722])
    lum = (lum - lum.mean()) * gain + 0.5          # keep the pattern's contrast around mid-grey
    t = np.clip(lum, 0, 1)[..., None]
    out = np.array(dark) * (1 - t) + np.array(light) * t
    os.makedirs(os.path.join(T, dst), exist_ok=True)
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(os.path.join(T, dst, "albedo.jpg"), quality=90)
    for m in ("normal.jpg", "rough.jpg", "ao.jpg"):
        shutil.copy(os.path.join(T, src, m), os.path.join(T, dst, m))
    print(src, "->", dst)
