"""The old headmaster, asleep: white beard of many strands, wrinkled closed eyes, a black velvet cap tipped forward,
a black wool gown and a red velvet hood. Built with portrait_kit (heightfield sculpting, strand brush, cloth shader, oil pass).

    python scripts/godot/portrait_headmaster.py      writes /tmp/claude-0/scratch/portraits/headmaster.jpg (preview)
paint() returns the finished PIL image at the headmaster's canvas size (1.02 x 1.32 m at 760 px/m).
"""
import sys
import time
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import portrait_kit as K
from portrait_kit import F32

W_M, H_M = 1.02, 1.32
CX, CY, R = 372, 446, 168          # the head: centre and half width in px


def pool(h, w, cx, cy, r, floor=0.28):
    """Light falls off from the face: a soft pool of window light, the rest of the picture sinks into shadow."""
    yy, xx = np.mgrid[0:h, 0:w].astype(F32)
    d = np.hypot((xx - cx) / r, (yy - cy) / (r * 1.1))
    return (floor + (1.08 - floor) * np.exp(-d ** 2 * 0.55))[..., None]


def lit_mass(mask, size, sigma, folds, ramp, warm=0.0, k=1.0, shadow=0.3):
    """Underpainting of a hair mass: a pillow plus lock folds, shaded from the upper left."""
    z = K.volume(mask, sigma, size=size) + folds * mask
    return K.shade_height(z, mask, *ramp, warm=warm, shadow=shadow, ao=0.2, k=k, ao_r=9), z


def body(c, rng):
    """Black wool gown on the shoulders, with the red velvet hood draped over it."""
    h, w = c.h, c.w
    lit = pool(h, w, 300, 560, 600, 0.4)
    dy = 40
    gown = [(-20, 1030), (-20, 790 + dy), (14, 722 + dy), (92, 664 + dy), (200, 626 + dy), (300, 604 + dy), (385, 600 + dy), (470, 606 + dy), (580, 632 + dy), (672, 672 + dy), (742, 734 + dy), (790, 804 + dy), (795, 1030)]
    gm = K.poly_mask(h, w, gown, 2.0, smooth=2)
    paths = K.row_paths(rng, 8, 30, 745, 680, 1010, sway=18, fan=0.35, cx=385)
    zg = K.fold_field(h, w, paths, rng, ridge=46, crease=11, amp=1.5, fine=0.15) + K.inflate(gm, 70, 0.7) * 55
    c.over(K.cloth(zg, "wool", K.PAL["black_wool"], seed=3, amp=1.0, sheen=0.8, shadow=0.35) * lit, gm)
    hood = [(300, 596), (225, 610), (150, 634), (88, 682), (50, 758), (40, 828), (74, 884), (140, 906), (210, 890), (262, 856), (330, 886), (385, 910), (460, 890), (520, 856), (575, 890), (640, 908), (700, 878), (730, 806), (722, 730), (680, 674), (612, 636), (540, 610), (470, 598)]
    hood = [(x, y + dy * 0.9) for x, y in hood]
    hm = K.poly_mask(h, w, hood, 2.0, smooth=3)
    hp = K.fan_paths(rng, (385, 640), 18, 8, 172, 330, sway=24) + K.fan_paths(rng, (300, 700), 6, 100, 165, 220, sway=14) + K.fan_paths(rng, (470, 700), 5, 20, 80, 200, sway=14) + K.row_paths(rng, 5, 60, 300, 650, 940, sway=16, fan=-0.25, cx=300) + K.row_paths(rng, 5, 460, 720, 660, 940, sway=16, fan=0.25, cx=460)
    zh = K.fold_field(h, w, hp, rng, ridge=34, crease=9, amp=2.4, fine=0.25) + K.inflate(hm, 14, 0.6) * 18 + K.inflate(hm, 50, 0.7) * 30
    zh += K.line_mask(h, w, [(296, 640), (340, 676), (385, 688), (430, 678), (476, 642)], 46, 14) * 26     # rolled collar at the neck
    K.drop_shadow(c, hm, 0, 16, 14, 0.55, receiver=gm)
    c.over(K.cloth(zh, "velvet", K.PAL["red_velvet"], seed=4, amp=1.0, sheen=1.0, shadow=0.4, warm=0.2) * lit, hm)
    return gm, hm


def cap(c, info, rng):
    """Black velvet cap, flopped forward and to one side in sleep, with a rolled band across the brow."""
    h, w, P = c.h, c.w, info.pt
    uv = [(-1.1, -0.52), (-1.22, -0.95), (-1.14, -1.3), (-0.74, -1.6), (-0.1, -1.74), (0.55, -1.68), (1.1, -1.5), (1.55, -1.14), (1.74, -0.88), (1.5, -0.7), (1.14, -0.66), (1.1, -0.52), (0.7, -0.57), (0.2, -0.6), (-0.3, -0.58), (-0.8, -0.5)]
    cm = K.poly_mask(h, w, [P(u, v) for u, v in uv], 2.0, smooth=3)
    band = [P(u, v) for u, v in [(-1.1, -0.46), (-0.6, -0.56), (0, -0.62), (0.6, -0.58), (1.1, -0.5)]]
    K.drop_shadow(c, cm, 4, 30, 20, 0.85)
    z = K.inflate(cm, 36, 0.7) * 105 + K.inflate(cm, 10, 0.6) * 10
    pl = K.fan_paths(rng, P(1.5, -1.0), 10, 135, 235, 260, sway=14) + K.fan_paths(rng, P(0.2, -1.2), 5, 60, 120, 150, sway=10)
    z += K.fold_field(h, w, pl, rng, ridge=24, crease=7, amp=1.4, fine=0.15) * cm
    z += K.line_mask(h, w, band, 36, 9, smooth=2) * 24
    col = K.cloth(z, "velvet", ("#030305", "#14141d", "#454862", "#b0b6da"), seed=6, amp=1.0, sheen=1.2, shadow=0.45)
    c.over(col, cm)


def hair_and_beard(c, info, rng):
    """One mass of white hair and beard round the face: shaded underpainting, then thousands of strands over it."""
    h, w, P = c.h, c.w, info.pt
    Hh = info.H

    def Q(u, v):             # head points follow the tilt, the beard hangs straight down
        t = float(K.smoothstep(0.3, 1.2, v))
        (x, y), (x2, y2) = P(u, v), (CX + u * R + 10, CY + v * Hh)
        return (x + (x2 - x) * t, y + (y2 - y) * t)
    outer = [(-1.12, -0.5), (-1.26, -0.12), (-1.36, 0.4), (-1.28, 0.95), (-1.22, 1.25), (-0.95, 1.55), (-0.55, 1.78), (-0.2, 1.92), (0.12, 2.0), (0.45, 1.9), (0.7, 1.76), (0.98, 1.55), (1.22, 1.25), (1.28, 0.95), (1.36, 0.4), (1.28, -0.12), (1.1, -0.5)]
    inner = [(0.98, -0.4), (0.93, 0.02), (0.78, 0.22), (0.52, 0.34), (0.28, 0.42), (0.0, 0.45), (-0.28, 0.42), (-0.52, 0.34), (-0.78, 0.24), (-0.96, 0.42), (-1.2, 0.36), (-1.24, -0.1), (-1.1, -0.4)]
    bm = K.poly_mask(h, w, [Q(u, v) for u, v in outer + inner], 3.0, smooth=3)
    bx = CX + 10
    lock_paths = K.fan_paths(rng, (bx, 500), 15, 60, 120, 340, sway=24)
    zf = K.fold_field(h, w, lock_paths, rng, ridge=17, crease=0, amp=1.0, fine=0.1)
    ramp = ("#6c6676", "#bdb7b4", "#fff4e0")
    under, zb = lit_mass(bm, 90, 38, zf, ramp, warm=0.25, k=1.0, shadow=0.1)
    xx = np.arange(w, dtype=F32)[None, :, None]
    side = K.smoothstep(CX - 60, CX + 250, xx)          # the far side of the beard turns away from the window: cooler and darker
    under = under * pool(h, w, 280, 540, 420, 0.5) * np.array([1.0, 0.99, 0.95], F32) * (1 - 0.32 * side) + np.array([-6, -2, 14], F32) * side
    K.drop_shadow(c, bm, 0, 0, 7, 0.55, receiver=info.mask)     # the beard's contact shadow on the cheek
    c.over(under, bm)

    def field(x, y):         # hair falls from the face, fans out, then gathers toward the tip of the beard
        s = (x - bx) / (1.25 * R)
        t = np.clip((y - 480) / 340.0, 0, 1)
        dx = s * 0.75 * (1 - t) - s * 0.6 * np.clip(t - 0.3, 0, 1) + 0.05 * np.sin(y / 28.0 + x / 90.0) + 0.1 * t
        return dx, np.ones_like(dx)
    ys, xs = np.nonzero(bm > 0.55)
    roots = np.stack([xs, ys], 1).astype(float)[rng.choice(len(ys), 9000, replace=False)]
    roots[:, 1] -= rng.uniform(0, 70, len(roots))
    soft = K.blur(bm, 9)
    st = K.flow_strands(rng, roots, field, steps=26, step_px=7.0, length=(0.4, 1.0), wobble=(0.15, 80.0), stop=soft, stop_thresh=(0.03, 0.4))
    clump = K.noise(h, w, 16, 70, rng)
    K.draw_strands(c, st, under, width=(1.0, 2.4), alpha=(0.55, 1.0), jitter=12, seed=3, clump=clump)
    dk = [s for s in st if rng.random() < 0.12]
    K.draw_strands(c, dk, under, width=(0.9, 1.6), alpha=(0.4, 0.8), jitter=6, lighten=-0.1, seed=5)       # gaps between the locks
    hi = [s for s in st if rng.random() < 0.2]
    K.draw_strands(c, hi, "#fff6e2", width=(0.9, 1.5), alpha=(0.3, 0.65), jitter=8, seed=9)
    # wisps crossing from the beard onto the cheek, so the face is not a window cut in the hair
    edge = np.nonzero((K.blur(bm, 9) > 0.2) & (bm < 0.5) & (info.mask > 0.5))
    k = rng.choice(len(edge[0]), 500, replace=False)
    wr = np.stack([edge[1][k], edge[0][k]], 1).astype(float)
    wp = K.flow_strands(rng, wr, field, steps=5, step_px=5, length=(0.4, 1.0), wobble=(0.2, 30.0))
    K.draw_strands(c, wp, under, width=(0.9, 1.6), alpha=(0.5, 0.9), jitter=10, seed=12)
    return bm


def moustache(c, info, rng):
    """Two drooping wings of white moustache over the mouth, with the dark of the lips just showing beneath."""
    h, w, P = c.h, c.w, info.pt
    gap = K.poly_mask(h, w, [P(-0.42, 0.5), P(0, 0.56), P(0.42, 0.5), P(0.5, 0.72), P(0, 0.8), P(-0.5, 0.72)], 5.0, smooth=2)
    c.rgb = c.rgb * (1 - 0.55 * gap)[..., None] + np.array([40, 22, 20], F32) * 0.55 * gap[..., None]
    mpts = [P(-0.04, 0.38), P(-0.4, 0.38), P(-0.76, 0.5), P(-0.9, 0.7), P(-0.8, 0.86), P(-0.55, 0.7), P(-0.3, 0.6), P(-0.06, 0.56), P(0.06, 0.56), P(0.3, 0.6), P(0.55, 0.7), P(0.8, 0.86), P(0.9, 0.7), P(0.76, 0.5), P(0.4, 0.38), P(0.04, 0.38)]
    mm = K.poly_mask(h, w, mpts, 3.0, smooth=3)
    lp = K.fan_paths(rng, P(0, 0.42), 9, -10, 190, 140, sway=6)
    zm = K.volume(mm, 9, size=22) + K.fold_field(h, w, lp, rng, ridge=7, crease=0, amp=0.8, fine=0.1) * mm
    mu = K.shade_height(zm, mm, "#6c6676", "#bdb7b4", "#fff4e0", warm=0.2, shadow=0.3, ao=0.4, k=1.4) * pool(h, w, 300, 560, 440, 0.5)
    K.drop_shadow(c, mm, 4, 9, 6, 0.55)
    c.over(mu, mm * 0.38)
    mx, my = P(0.0, 0.41)
    tl = np.radians(info.tilt)

    def mfield(x, y):                       # out from the centre line and down, curling up a little at the tips
        s = np.sign(x - mx)
        d = np.clip(np.abs(x - mx) / 120.0, 0, 1.2)
        return s * np.cos(tl) * (1 - 0.25 * d), 0.5 + 0.9 * d * d
    mr = np.stack([mx + rng.uniform(-14, 14, 2400), my + rng.uniform(-8, 34, 2400)], 1)
    ms = K.flow_strands(rng, mr, mfield, steps=11, step_px=8, length=(0.5, 1.0), wobble=(0.14, 34.0), stop=K.blur(mm, 7), stop_thresh=(0.03, 0.3))
    K.draw_strands(c, ms, mu, width=(1.1, 2.4), alpha=(0.6, 1.0), jitter=14, seed=4, taper=0.2)
    K.draw_strands(c, [s for s in ms if rng.random() < 0.3], "#fff6e2", width=(1.0, 1.6), alpha=(0.4, 0.7), seed=8)
    return mm


def paint_raw():
    t0 = time.time()
    rng = np.random.default_rng(11)
    c = K.Canvas(W_M, H_M)
    h, w = c.h, c.w
    c.rgb = K.background(h, w, "#0d0a08", "#2a1d12", glow=(0.22, 0.3, 0.5, "#8a5a30", 0.85), curtain=("right", "red_velvet", 0.3, 0.42), seed=2)
    body(c, rng)
    info = K.paint_head(c, CX, CY, R, age=0.95, tilt=7, jaw=0.95, nose=1.05, lips=0.8, brow=0.95, skin=K.SKIN["pale_old"], blush=0.22, seed=5)
    K.brows(c, info, "#e6e2d8", thick=1.5, n=130, length=0.15, seed=7)
    hair_and_beard(c, info, rng)
    moustache(c, info, rng)
    cap(c, info, rng)
    return c, info, time.time() - t0


def paint():
    c, info, _ = paint_raw()
    rgb = K.oil_pass(c.rgb, keep=c.keep, seed=21)
    return K.finish(rgb, seed=31)


if __name__ == "__main__":
    out = Path("/tmp/claude-0/scratch/portraits")
    out.mkdir(parents=True, exist_ok=True)
    from PIL import Image
    t = time.time()
    c, info, tr = paint_raw()
    Image.fromarray(np.clip(c.rgb, 0, 255).astype(np.uint8)).save(out / "hm_raw.png")
    np.save(out / "raw.npy", c.rgb)
    np.save(out / "keep.npy", c.keep)
    img = K.finish(K.oil_pass(c.rgb, keep=c.keep, seed=21), seed=31)
    K.save_preview(img, out / "headmaster.jpg")
    print("raw", round(tr, 1), "s; total", round(time.time() - t, 1), "s", img.size)
