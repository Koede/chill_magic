"""A seamless moss material for the Undercroft (11 Dec 2026): no moss photograph was in model/polish/tex and Poly Haven
is out of reach from the build box, so it is grown here instead, as the photographed sets are laid out: albedo.jpg,
normal.jpg (OpenGL, +y up, as Poly Haven's) and rough.jpg in model/polish/tex/moss, 1024 px, tiling.

How: a height field of thousands of tiny cushions (the fronds of a cushion moss), each a soft dome, clumped by a low
noise so the moss is thick in places and thin over the stone in others; the colour runs from dark olive in the hollows
to a yellow-green on the tips, with a few brown dead fronds; the normal comes from the height, the roughness is high
(moss is matt) and a little lower where it is thickest and damp.

    python scripts/godot/make_moss.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "godot" / "CircleRoom" / "model" / "polish" / "tex" / "moss"
N = 1024
rng = np.random.default_rng(23)


def noise(s):
    """Seamless soft noise, -1 to 1, its blobs about s pixels across."""
    f = np.fft.fft2(rng.normal(size=(N, N)))
    ky, kx = np.meshgrid(np.fft.fftfreq(N), np.fft.fftfreq(N), indexing="ij")
    out = np.real(np.fft.ifft2(f * np.exp(-((kx * s) ** 2 + (ky * s) ** 2) * 8)))
    return out / (np.abs(out).max() + 1e-9)


def cushions(count, r0, r1):
    """Many small domes, wrapped at the edges so the picture tiles."""
    h = np.zeros((N, N), np.float32)
    for _ in range(count):
        r = rng.uniform(r0, r1)
        cx, cy = rng.uniform(0, N, 2)
        n = int(np.ceil(r))
        ys, xs = np.mgrid[-n:n + 1, -n:n + 1]
        d = np.sqrt(xs ** 2 + ys ** 2) / r
        dome = np.clip(1 - d * d, 0, None) ** 0.7 * r
        yi = (ys + int(cy)) % N
        xi = (xs + int(cx)) % N
        np.maximum.at(h, (yi, xi), dome.astype(np.float32))
    return h


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    clump = noise(90) * 0.7 + noise(30) * 0.3            # where the moss is thick
    fine = cushions(26000, 2.0, 5.0)                     # the fronds
    mid = cushions(1800, 8.0, 18.0)                      # the cushions they make
    h = mid / mid.max() * 0.55 + fine / fine.max() * 0.45
    h = h * (0.55 + 0.45 * np.clip(clump * 1.4 + 0.4, 0, 1))
    h = (h - h.min()) / (h.max() - h.min())
    # colour: hollows dark olive, tips yellow-green, a scatter of brown where it has died back
    lo = np.array([0.10, 0.13, 0.05])
    md = np.array([0.24, 0.33, 0.10])
    hi = np.array([0.52, 0.60, 0.22])
    t = h[..., None]
    col = np.where(t < 0.5, lo + (md - lo) * (t / 0.5), md + (hi - md) * ((t - 0.5) / 0.5))
    dead = np.clip(noise(12) * 2.2 - 1.3, 0, 1)[..., None]
    col = col * (1 - 0.6 * dead) + np.array([0.30, 0.22, 0.10]) * 0.6 * dead
    col *= (0.85 + 0.15 * noise(6))[..., None]
    Image.fromarray((np.clip(col, 0, 1) ** (1 / 1.0) * 255).astype(np.uint8)).save(OUT / "albedo.jpg", quality=90)
    # normal from the height (wrapped differences), OpenGL convention
    k = 9.0
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
    n = np.stack([-dx, dy, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(OUT / "normal.jpg", quality=92)
    rough = np.clip(0.95 - 0.12 * np.clip(clump, 0, 1) - 0.05 * h, 0, 1)
    Image.fromarray((rough * 255).astype(np.uint8)).save(OUT / "rough.jpg", quality=90)
    print("moss written to", OUT)


if __name__ == "__main__":
    main()
