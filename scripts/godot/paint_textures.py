"""Paint the castle halls' stylised surface pictures (design bible section 13, 'Art identity'): soft, seamless, drawn joints
and grain, no photographs. They are neutral; scripts/castle.gd gives each its palette colour.

    python scripts/godot/paint_textures.py        writes godot/CircleRoom/model/wings/tex/paint_<family>.jpg
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "godot" / "CircleRoom" / "model" / "wings" / "tex"
N = 512
rng = np.random.default_rng(7)


def noise(sx, sy):
    """Seamless soft noise, -1 to 1, its blobs about sx by sy pixels."""
    f = np.fft.fft2(rng.normal(size=(N, N)))
    ky, kx = np.meshgrid(np.fft.fftfreq(N), np.fft.fftfreq(N), indexing="ij")
    out = np.real(np.fft.ifft2(f * np.exp(-((kx * sx) ** 2 + (ky * sy) ** 2) * 8)))
    return np.clip(out / (np.abs(out).max() + 1e-9), -1, 1)


def save(name, v, tint=None):
    """v: how light each pixel is, 0 to 1. tint: per-pixel warmth, -1 to 1."""
    v = np.clip(v, 0, 1)
    t = np.zeros_like(v) if tint is None else tint
    rgb = np.stack([v * (1 + 0.05 * t), v, v * (1 - 0.06 * t)], axis=-1)
    Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).save(OUT / f"paint_{name}.jpg", quality=88)


def grain():
    """Timber: long soft streaks up the picture, as the web's oak runs."""
    u = np.arange(N)[None, :] / N
    wob = noise(60, 400) * 0.035
    rings = 0.5 + 0.5 * np.sin(2 * np.pi * (14 * (u + wob) + 1.2 * noise(40, 500)))
    return 0.88 - 0.13 * rings ** 3 + 0.04 * noise(6, 220) + 0.02 * noise(90, 260)


def drawn(paint, blur=1.2):
    """A layer drawn with PIL at double size, wrapped at the edges, 0 to 1."""
    im = Image.new("L", (N * 2, N * 2), 0)
    paint(ImageDraw.Draw(im))
    tiled = Image.new("L", (N * 6, N * 6))
    for x in range(3):
        for y in range(3):
            tiled.paste(im, (x * N * 2, y * N * 2))
    tiled = tiled.resize((N * 3, N * 3), Image.LANCZOS).filter(ImageFilter.GaussianBlur(blur))
    return np.asarray(tiled.crop((N, N, N * 2, N * 2)), float) / 255


def blocks(rows, edges, jitter):
    """Masonry: each course's blocks as (x0, y0, x1, y1, shade) in 0..1, rounded, with room for a joint."""
    out, y = [], 0.0
    heights = np.array(rows) / sum(rows)
    for k, h in enumerate(heights):
        xs = np.sort((np.array(edges[k % len(edges)]) + jitter * k) % 1.0)
        for a, b in zip(xs, np.append(xs[1:], xs[0] + 1)):
            out.append((a, y, b, y + h, rng.uniform(0.0, 1.0)))
        y += h
    return out


def masonry(name, rows, edges, jitter, joint, dark):
    bl = blocks(rows, edges, jitter)
    g, r = joint * N * 2, 16

    def face(d, shade):
        for a, y0, b, y1, s in bl:
            for dx in (-1, 0, 1):
                d.rounded_rectangle([(a + dx) * N * 2 + g, y0 * N * 2 + g, (b + dx) * N * 2 - g, y1 * N * 2 - g], r, fill=int(255 * shade(s)))

    body = drawn(lambda d: face(d, lambda s: 1.0), 1.4)
    tone = drawn(lambda d: face(d, lambda s: 0.35 + 0.65 * s), 1.0)
    lit = np.roll(body, (2, 2), (0, 1)) - np.roll(body, (-2, -2), (0, 1))
    stone = 0.74 + 0.20 * (tone - 0.35) + 0.05 * noise(50, 50) + 0.03 * noise(12, 12) - 0.07 * lit
    save(name, dark + (stone - dark) * body, (tone - 0.6) * body + 0.4 * noise(80, 80))


def main():
    save("plaster", 0.93 + 0.035 * noise(110, 70) + 0.018 * noise(26, 18) + 0.01 * noise(7, 7), 0.4 * noise(150, 150))
    g = grain()
    save("timber", g, 0.3 * noise(120, 300))
    # plain boards, six across
    edge = drawn(lambda d: [d.line([(k * N / 3, 0), (k * N / 3, N * 2)], fill=255, width=7) for k in range(7)], 1.0)
    tone = np.repeat(np.array([0.0, 0.05, -0.03, 0.03, -0.05, 0.02]), N // 6 + 1)[:N][None, :]
    save("boards", g + tone - 0.36 * edge, 0.3 * noise(120, 300))
    # raised panels, two across and one up
    def frame(d, inset, width):
        for x in (0, N):
            d.rectangle([x + inset, inset, x + N - inset, N * 2 - inset], outline=255, width=width)
    deep, lip = drawn(lambda d: frame(d, 92, 12), 1.6), drawn(lambda d: frame(d, 150, 8), 2.0)
    seam = drawn(lambda d: [d.line([(x, 0), (x, N * 2)], fill=255, width=5) for x in (0, N, N * 2)], 0.8)
    save("panel", g - 0.30 * deep + 0.12 * np.roll(deep, (5, 5), (0, 1)) - 0.12 * lip + 0.08 * np.roll(lip, (3, 3), (0, 1)) - 0.22 * seam, 0.3 * noise(120, 300))
    masonry("slate", [1.1, 0.8, 1.2, 0.9], [[0.0, 0.34, 0.72], [0.14, 0.55, 0.83], [0.03, 0.45, 0.66]], 0.07, 0.006, 0.42)
    masonry("stone", [1, 1.15, 0.9, 1.1, 0.95, 1.05], [[0.0, 0.28, 0.61], [0.12, 0.47, 0.79], [0.2, 0.52, 0.7]], 0.11, 0.008, 0.52)
    save("weave", 0.90 + 0.04 * np.sin(np.arange(N)[None, :] * 2 * np.pi * 64 / N) * np.sin(np.arange(N)[:, None] * 2 * np.pi * 64 / N) + 0.03 * noise(60, 60))
    for f in sorted(OUT.glob("paint_*.jpg")):
        print(f.name, f.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
