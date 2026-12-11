#!/usr/bin/env python3
"""Tileable PBR fabric maps for the bath swimwear (godot/CircleRoom/art/swim/).

Each fabric is built from a real height field (the yarn, not a photo), then turned into the three maps the shader uses:
  <name>_albedo.png  neutral light grey with the yarn's own shading and a little stitch-to-stitch variation; the garment's
                     colour is multiplied in by the shader, so one weave serves every colour
  <name>_normal.png  tangent-space normal map from the height field (OpenGL, +Y up)
  <name>_rough.png   roughness (single channel): crowns of yarn smoother than the valleys
Fabrics: knit (single jersey, the stretch knit of the bikinis) and rib (the binding and waistband).
A tile is 4 cm square. Run: python3 scripts/make_swim_textures.py
"""
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "CircleRoom", "art", "swim")
N = 512
rng = np.random.default_rng(20261211)


def grid():
    y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N
    return x, y


def seg_dist(px, py, ax, ay, bx, by):
    dx, dy = bx - ax, by - ay
    t = np.clip(((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy), 0, 1)
    return np.hypot(px - (ax + t * dx), py - (ay + t * dy)), t


def blur_wrap(a, k=1):
    out = a.copy()
    for _ in range(k):
        out = (out * 2 + np.roll(out, 1, 0) + np.roll(out, -1, 0) + np.roll(out, 1, 1) + np.roll(out, -1, 1)) / 6.0
    return out


def jersey(cols=16, rows=16):
    """single jersey: every stitch a V of two slanted yarn legs, rows interlocking"""
    x, y = grid()
    h = np.zeros((N, N), np.float32)
    shade = np.ones((N, N), np.float32)
    cw, ch = 1.0 / cols, 1.0 / rows
    for r in range(rows):
        for c in range(cols):
            var = 1.0 + rng.normal(0, 0.05)
            tone = 1.0 + rng.normal(0, 0.035)
            for ox in (-1, 0, 1):
                for oy in (-1, 0, 1):
                    x0 = (c + ox * cols) * cw
                    y0 = (r + oy * rows) * ch
                    # the V: legs run from the top corners down to the middle of the cell's lower edge
                    for ax_, bx_ in ((0.20, 0.50), (0.80, 0.50)):
                        d, t = seg_dist(x, y, x0 + ax_ * cw, y0 + 0.02 * ch, x0 + bx_ * cw, y0 + 1.05 * ch)
                        w = 0.34 * cw
                        prof = np.sqrt(np.clip(1 - (d / w) ** 2, 0, 1))
                        # a yarn is a twisted ply: fine diagonal ridges across the leg
                        twist = 0.9 + 0.1 * np.sin((t * 9.0 + d / w * 1.3) * np.pi)
                        val = prof * twist * var
                        m = val > h
                        h = np.where(m, val, h)
                        shade = np.where(m, tone, shade)
    h = blur_wrap(h, 1)
    return h, shade


def rib(cols=22):
    x, y = grid()
    h = 0.5 + 0.5 * np.sin(x * cols * 2 * np.pi)
    h = h ** 0.8
    # the little purl bumps between ribs
    h *= 0.85 + 0.15 * np.sin(y * 16 * 2 * np.pi + (np.floor(x * cols) % 2) * np.pi)
    shade = 1.0 + rng.normal(0, 0.02, (N, N)).astype(np.float32) * 0.0
    return blur_wrap(h.astype(np.float32), 1), shade


def write(name, h, shade, strength, rough_lo, rough_hi, ao_depth):
    # wrapped central differences, so the tile's edges match their neighbours
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2
    # Godot reads OpenGL normal maps: green is +Y, up the image, and rows run down, so the slope along rows flips sign
    nx, ny = -gx * strength * N / 40, gy * strength * N / 40
    nz = np.ones_like(nx)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    normal = np.stack([nx / ln, ny / ln, nz / ln], -1)
    nrm = ((normal * 0.5 + 0.5) * 255).astype(np.uint8)
    hn = (h - h.min()) / (h.max() - h.min() + 1e-6)
    ao = 1.0 - ao_depth * (1 - hn) ** 1.5
    albedo = np.clip(0.93 * ao * shade, 0, 1)
    rough = np.clip(rough_hi - (rough_hi - rough_lo) * hn, 0, 1)
    Image.fromarray(nrm).save(os.path.join(OUT, name + "_normal.png"))
    Image.fromarray((np.stack([albedo] * 3, -1) * 255).astype(np.uint8)).save(os.path.join(OUT, name + "_albedo.png"))
    Image.fromarray((rough * 255).astype(np.uint8), "L").save(os.path.join(OUT, name + "_rough.png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    h, s = jersey()
    write("knit", h, s, 1.4, 0.40, 0.68, 0.20)
    h, s = rib()
    write("rib", h, s, 1.8, 0.5, 0.8, 0.4)
    print("wrote", sorted(os.listdir(OUT)))
