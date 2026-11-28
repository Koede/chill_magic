"""Procedural UI textures: parchment text strip, journal page, note paper, text bubble.
All original, generated from noise. Output PNGs with alpha in assets/ui/."""
import os
import numpy as np
from PIL import Image, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


def fbm(h, w, octaves=5, base=4):
    """Fractal value noise in [0,1]."""
    acc = np.zeros((h, w)); amp = 1.0; tot = 0
    for o in range(octaves):
        s = base * 2 ** o
        small = rng.random((s + 1, int(s * w / h) + 1))
        layer = np.array(Image.fromarray((small * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255.0
        acc += layer * amp; tot += amp; amp *= 0.5
    return acc / tot


def paper(w, h, base=(232, 214, 178), dark=(168, 132, 86), edge_burn=0.55, fiber=True, torn=True):
    n = fbm(h, w)
    blotch = fbm(h, w, octaves=3, base=2)
    yy, xx = np.mgrid[0:h, 0:w]
    # distance to edge, normalized
    d = np.minimum.reduce([xx, w - 1 - xx, yy, h - 1 - yy]).astype(float)
    edge = np.clip(d / (0.18 * min(w, h)), 0, 1)
    shade = (0.55 * n + 0.45 * blotch)
    t = np.clip(0.25 + 0.5 * shade + edge_burn * (1 - edge) ** 2, 0, 1)
    base = np.array(base, float); dark = np.array(dark, float)
    rgb = base * (1 - t[..., None]) + dark * t[..., None]
    if fiber:
        f = rng.normal(0, 1, (h, w))
        f = np.array(Image.fromarray(((f - f.min()) / (np.ptp(f)) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6))) / 255.0
        rgb += (f[..., None] - 0.5) * 10
    alpha = np.ones((h, w)) * 255
    if torn:
        rough = fbm(h, w, octaves=6, base=16)
        margin = 6 + rough * 10
        alpha = np.where(d < margin, np.clip((d - margin + 3) / 3, 0, 1) * 255, 255)
    img = np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.uint8)
    return Image.fromarray(img, "RGBA")


paper(1600, 220).save(os.path.join(OUT, "textbox_parchment_1600x220.png"))
paper(1024, 1400, edge_burn=0.4).save(os.path.join(OUT, "journal_page_1024x1400.png"))
paper(640, 420, base=(240, 228, 204), dark=(190, 160, 120), edge_burn=0.35).save(os.path.join(OUT, "elenwe_note_640x420.png"))

# Text bubble: soft cream rounded rect, 9-slice friendly (corners 48 px), slight warm glow
w, h, r = 512, 192, 48
yy, xx = np.mgrid[0:h, 0:w]
cx = np.clip(xx, r, w - 1 - r); cy = np.clip(yy, r, h - 1 - r)
dist = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
inside = np.clip((r - dist) / 2.0, 0, 1)
glow = np.clip((r + 18 - dist) / 18.0, 0, 1) * 0.35
a = np.maximum(inside * 0.88, glow * (1 - inside)) * 255
col = np.zeros((h, w, 3)); col[:] = (250, 243, 228)
col = col * inside[..., None] + np.array((255, 214, 150)) * (1 - inside[..., None])
Image.fromarray(np.dstack([col, a]).astype(np.uint8), "RGBA").save(os.path.join(OUT, "text_bubble_9slice_512x192_corner48.png"))
print("ui textures written")
