#!/usr/bin/env python3
"""Juniper's body texture with her painted-on clothes taken out (godot/CircleRoom/art/swim/juniper_skin.png).

Her VRoid skin texture has a black knit camisole with lace and black stockings painted into it. In the bath she wears a
swimsuit, so those would show between and below it. This keeps every pixel of real skin and refills the painted clothes
with the skin around them (a wide masked blur), plus a little grain so the fill is not flat. The nail art and the rest of
the sheet are left alone. Needs godot/CircleRoom/model/Juniper_0.jpg, which Godot extracts from Juniper.glb on import.
Run: python3 scripts/make_juniper_skin.py
"""
import os
import numpy as np
from PIL import Image

HERE = os.path.dirname(__file__)
SRC = os.path.join(HERE, "..", "godot", "CircleRoom", "model", "Juniper_0.jpg")
OUT = os.path.join(HERE, "..", "godot", "CircleRoom", "art", "swim", "juniper_skin.png")


def box(a, r):
    """box blur of radius r over the first two axes, edges clamped"""
    k = 2 * r + 1
    for ax in (0, 1):
        p = np.concatenate([np.repeat(a.take([0], ax), r, ax), a, np.repeat(a.take([-1], ax), r, ax)], ax)
        c = np.cumsum(p, ax, dtype=np.float64)
        z = np.zeros_like(c.take([0], ax))
        c = np.concatenate([z, c], ax)
        a = (c.take(range(k, c.shape[ax]), ax) - c.take(range(0, c.shape[ax] - k), ax)) / k
    return a


def main():
    img = np.asarray(Image.open(SRC).convert("RGB")).astype(np.float64) / 255.0
    h, w, _ = img.shape
    lum = img @ np.array([0.299, 0.587, 0.114])
    skin_lum = np.median(lum[40:480, 0:240])           # her arm, bare
    dark = lum < skin_lum * 0.72
    zone = np.ones((h, w), bool)
    zone[int(h * 0.80):, int(w * 0.28):int(w * 0.73)] = False      # the nail art and the scalp piece, left as they are
    mask = dark & zone
    # lace and the camisole's soft edge: a few pixels around everything dark
    m = box(mask.astype(np.float64)[..., None], 5)[..., 0] > 0.04
    keep = ~m
    wgt = keep.astype(np.float64)[..., None]
    num = box(img * wgt, 48)
    den = box(wgt, 48)
    for r in (110, 220):                             # where a whole region is painted, reach further for skin
        far = (box(img * wgt, r) / np.maximum(box(wgt, r), 1e-6))
        num_ok = den[..., 0] > 0.02
        fill = np.where(num_ok[..., None], num / np.maximum(den, 1e-6), far)
        den = np.where(num_ok[..., None], den, box(wgt, r))
        num = np.where(num_ok[..., None], num, far * den)
    fill = num / np.maximum(den, 1e-6)
    # the torso's own skin is rosier than her arms and legs: bring the fill most of the way to the arm's colour so the
    # thighs and the midriff match the rest of her
    arm = np.median(img[40:480, 0:240].reshape(-1, 3), axis=0)
    fill = fill * 0.3 + arm * (fill @ np.array([0.299, 0.587, 0.114]) / skin_lum)[..., None] * 0.7
    rng = np.random.default_rng(7)
    fill = fill * (1.0 + rng.normal(0, 0.006, (h, w, 1)))
    # blend over a soft mask so no edge is drawn
    soft = np.clip(box(m.astype(np.float64)[..., None], 3), 0, 1)
    out = img * (1 - soft) + fill * soft
    Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save(OUT)
    print("wrote", OUT, "skin luminance", round(float(skin_lum), 3), "replaced", round(float(m.mean()) * 100, 1), "%")


if __name__ == "__main__":
    main()
