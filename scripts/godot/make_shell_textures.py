"""Two seamless materials for the shell rooms (12 Dec 2026), laid out as the photographed sets in model/polish/tex are:
albedo.jpg, normal.jpg (OpenGL, +y up, as Poly Haven's) and rough.jpg (read from the green channel), 1024 px, tiling.

    glazed_tiles   white glazed wall tiles, 4 x 4 to the picture (15 cm tiles when the picture is 0.6 m), each a touch
                   different in tone, the glaze cushioned at the edges, sunk grey grout; the glaze is glossy, the grout matt.
                   The castle's only tile photograph (interior_tiles) is a tan diamond floor lattice: no tint makes it a
                   white infirmary wall.
    red_brick      stretcher-bond brick, 4 bricks across and 12 courses to the picture (0.92 m), each brick its own red or
                   burnt brown with a sanded face, sunk lime mortar. For the Laundry's copper, which was a box in a stone
                   photograph tinted pink. (herringbone_brick is a dark floor.)

Poly Haven is out of reach from the build box, so these are made here, as make_moss.py makes the moss.

    python scripts/godot/make_shell_textures.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

TEX = Path(__file__).resolve().parents[2] / "godot" / "CircleRoom" / "model" / "polish" / "tex"
N = 1024
rng = np.random.default_rng(12)


def noise(s, n=N):
    """Seamless soft noise, -1 to 1, its blobs about s pixels across."""
    f = np.fft.fft2(rng.normal(size=(n, n)))
    ky, kx = np.meshgrid(np.fft.fftfreq(n), np.fft.fftfreq(n), indexing="ij")
    out = np.real(np.fft.ifft2(f * np.exp(-((kx * s) ** 2 + (ky * s) ** 2) * 8)))
    return out / (np.abs(out).max() + 1e-9)


def normal_from(h, k):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
    n = np.stack([-dx, dy, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return ((n * 0.5 + 0.5) * 255).astype(np.uint8)


def save(folder, albedo, h, k, rough):
    out = TEX / folder
    out.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.clip(albedo, 0, 1) * 255).astype(np.uint8)).save(out / "albedo.jpg", quality=92)
    Image.fromarray(normal_from(h, k)).save(out / "normal.jpg", quality=92)
    r = (np.clip(rough, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(np.stack([r, r, r], -1)).save(out / "rough.jpg", quality=92)
    print("written", out)


def glazed_tiles():
    n_t = 4
    cell = N // n_t
    yy, xx = np.mgrid[0:N, 0:N]
    u = (xx % cell) / cell
    v = (yy % cell) / cell
    ti = xx // cell
    tj = yy // cell
    grout_w = 3.5 / cell
    # distance from the tile's edge, 0 at the grout line
    d = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v))
    in_tile = d > grout_w
    # the glaze rounds over at the edges (a cushion) and is very slightly wavy across the face
    cushion = np.clip((d - grout_w) / (10.0 / cell), 0, 1) ** 0.5
    wave = noise(140) * 0.04
    h = np.where(in_tile, 0.6 + 0.4 * cushion + wave, 0.05 + 0.03 * noise(3))
    # per-tile tone: off-whites, a few faintly greener or creamier, as a hand-glazed batch
    tone = rng.uniform(-1, 1, (n_t, n_t, 3)) * np.array([0.018, 0.018, 0.022]) + rng.uniform(-0.03, 0.02, (n_t, n_t, 1))
    base = np.array([0.93, 0.935, 0.915])
    col = base + tone[tj, ti]
    col = col * (1.0 + 0.012 * noise(30)[..., None])
    # pooled glaze at the very edge is a touch darker, and a faint crazing
    craze = np.clip(np.abs(noise(9)) * -1 + 0.02, 0, None) * 1.5
    col = col * (1 - 0.05 * (1 - cushion)[..., None]) * (1 - craze[..., None] * 0.6)
    grout = np.array([0.62, 0.61, 0.58]) * (1 + 0.06 * noise(4))[..., None]
    col = np.where(in_tile[..., None], col, grout)
    rough = np.where(in_tile, 0.08 + 0.05 * (1 - cushion) + 0.03 * np.abs(noise(50)), 0.92)
    save("glazed_tiles", col, h, 6.0, rough)


def red_brick():
    across = 4
    courses = 12
    bw = N / across
    ch = N / courses
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float64)
    row = (yy // ch).astype(int)
    shift = np.where(row % 2 == 1, bw / 2, 0.0)
    xs = (xx + shift) % N
    col_i = (xs // bw).astype(int) % across
    u = (xs % bw) / bw
    v = (yy % ch) / ch
    mort = 9.0
    du = np.minimum(u, 1 - u) * bw
    dv = np.minimum(v, 1 - v) * ch
    d = np.minimum(du, dv)
    in_brick = d > mort / 2
    edge = np.clip((d - mort / 2) / 6.0, 0, 1) ** 0.6
    pits = np.clip(noise(2.5) * 1.8 - 0.9, 0, 1)
    h = np.where(in_brick, 0.55 + 0.35 * edge + 0.06 * noise(6) - 0.15 * pits, 0.12 + 0.05 * noise(3))
    tone = rng.uniform(0, 1, (courses, across))
    reds = np.array([[0.56, 0.24, 0.16], [0.62, 0.30, 0.19], [0.48, 0.20, 0.14], [0.66, 0.36, 0.24], [0.40, 0.18, 0.13]])
    pick = (tone * len(reds)).astype(int).clip(0, len(reds) - 1)
    brick = reds[pick[row % courses, col_i]]
    brick = brick * (1 + 0.10 * noise(12)[..., None] + 0.05 * noise(3)[..., None])
    # a burnt end now and then, and a sooty bloom
    burn = np.clip(noise(70), 0, 1)[..., None] * 0.25
    brick = brick * (1 - burn)
    speck = np.clip(noise(1.2) * 2.5 - 1.6, 0, 1)[..., None]      # sand and grog in the face
    brick = brick * (1 - 0.35 * speck) + 0.08 * np.clip(noise(1.5) * 2.5 - 1.8, 0, 1)[..., None]
    mortar = np.array([0.68, 0.65, 0.58]) * (1 + 0.08 * noise(4))[..., None]
    col = np.where(in_brick[..., None], brick * (0.9 + 0.1 * edge[..., None]), mortar)
    rough = np.where(in_brick, 0.86 + 0.06 * noise(8), 0.95)
    save("red_brick", col, h, 7.0, rough)


if __name__ == "__main__":
    glazed_tiles()
    red_brick()
