"""The old astronomer, asleep: a pointed midnight-blue hat with a gold band and a star, round gold spectacles pushed up on his
brow, a long grey beard of many strands, a starry gown, and a night sky behind him. Built with portrait_kit.

    python scripts/godot/portrait_astronomer.py      writes /tmp/claude-0/scratch/portraits/astronomer.jpg (preview)
paint() returns the finished PIL image at the astronomer's canvas size (1.22 x 1.52 m at 760 px/m = 927 x 1155).
"""
import sys
import time
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import portrait_kit as K
from portrait_kit import F32

W_M, H_M = 1.22, 1.52
CX, CY, R = 455, 612, 158          # the head: centre and half width in px
TILT = 6                           # the head has sunk a little to the right in sleep
GOLD = ("#2e1c04", "#a67a1c", "#f0cf66", "#fff2b0")                       # dark, mid, light, sheen
HAT = ("#03051a", "#0d1650", "#33499a", "#92aef2")
GOWN = ("#03051a", "#0f1a4a", "#2c4390", "#7e9ae0")


def pool(h, w, cx, cy, r, floor=0.28):
    """Light falls off from the face: a soft pool of lamp light, the rest of the picture sinks into the night."""
    yy, xx = np.mgrid[0:h, 0:w].astype(F32)
    d = np.hypot((xx - cx) / r, (yy - cy) / (r * 1.1))
    return (floor + (1.08 - floor) * np.exp(-d ** 2 * 0.55))[..., None]


def star_pts(cx, cy, ro, ri, rot=-90.0):
    """Outline of a five-pointed star."""
    a = np.radians(rot + np.arange(10) * 36.0)
    rr = np.where(np.arange(10) % 2 == 0, ro, ri)
    return [(cx + r * np.cos(t), cy + r * np.sin(t)) for r, t in zip(rr, a)]


def sky(h, w, rng):
    """Deep indigo night: a faint milky band, hundreds of small stars, a few bright ones, a hint of constellation."""
    rgb = K.background(h, w, "#02030c", "#0c1334", glow=(0.66, 0.16, 0.42, "#34508e", 0.85), seed=2)
    rgb = rgb * (0.5 + 0.5 * K.smoothstep(1.1, 0.25, np.hypot(*(np.mgrid[0:h, 0:w].astype(F32) - np.array([h * 0.4, w * 0.5], F32)[:, None, None]) / np.array([h, w], F32)[:, None, None] * 1.4)))[..., None]
    yy, xx = np.mgrid[0:h, 0:w].astype(F32)
    d = (xx * 0.62 + yy * 0.78 - 0.62 * w * 0.78) / w                     # distance across a diagonal band
    band = np.exp(-(d / 0.2) ** 2) * (0.55 + 0.45 * K.noise(h, w, 80, 50, rng))
    band = np.clip(band, 0, 1) * (1 - 0.5 * K.smoothstep(0.55, 1.0, yy / h))
    rgb = rgb + band[..., None] * np.array([22, 20, 46], F32) * 0.8
    rgb = K.paint_stars(rgb, rng, 170, region=(0.0, 0.0, 1.0, 0.8))
    # a few larger gold sparkles with soft halos, and a faint constellation line joining three of them
    pts = [(0.1, 0.16), (0.2, 0.08), (0.33, 0.13), (0.86, 0.3), (0.93, 0.18), (0.78, 0.07)]
    ims = np.zeros((h, w), F32)
    for fx, fy in pts:
        x, y = fx * w, fy * h
        ims = np.maximum(ims, K.ell_mask(h, w, x, y, 2.6, 2.6, 0.8))
        ims = np.maximum(ims, K.line_mask(h, w, [(x - 11, y), (x + 11, y)], 1, 0.8) * 0.8)
        ims = np.maximum(ims, K.line_mask(h, w, [(x, y - 11), (x, y + 11)], 1, 0.8) * 0.8)
    rgb = rgb + K.blur(ims, 7)[..., None] * np.array([90, 100, 150], F32) * 1.4 + ims[..., None] * np.array([255, 240, 190], F32) * 0.9
    ln = np.maximum(K.line_mask(h, w, [(pts[0][0] * w, pts[0][1] * h), (pts[1][0] * w, pts[1][1] * h), (pts[2][0] * w, pts[2][1] * h)], 1, 0.9),
                    K.line_mask(h, w, [(pts[3][0] * w, pts[3][1] * h), (pts[4][0] * w, pts[4][1] * h), (pts[5][0] * w, pts[5][1] * h)], 1, 0.9))
    rgb = rgb + ln[..., None] * np.array([90, 95, 130], F32) * 0.35
    moon = crescent(h, w, 150, 182, 58, 35)
    rgb = rgb + K.blur(moon, 26)[..., None] * np.array([58, 66, 100], F32) * 1.2
    mott = 1 + 0.12 * K.noise(h, w, 14, 14, rng) + 0.08 * K.noise(h, w, 5, 5, rng)
    lit = (0.62 + 0.38 * K.smoothstep(-70, 70, -(xx - 150) * 0.7 - (yy - 182) * 0.7) - 0.0)[..., None]
    mc = np.array([226, 214, 176], F32) * lit * mott[..., None]
    rgb = rgb * (1 - 0.92 * K.blur(moon, 1.2)[..., None]) + mc * 0.92 * K.blur(moon, 1.2)[..., None]
    return rgb.astype(F32)


def embroider(rgb, z, mask, lift=3.5):
    """Gold thread sewn onto cloth: the motif takes the cloth's fold height (so it bends over the folds), is lit like gold, and
    throws a tiny shadow on the cloth beneath."""
    zz = z + lift * K.blur(mask, 1.0)
    thread = K.shade_height(zz, mask, GOLD[0], GOLD[1], GOLD[2], spec=0.35, shadow=0.25, ao=0.2, k=1.6, ao_r=3)
    sh = K.blur(np.roll(np.roll(mask, 2, 0), 2, 1), 1.6) * (1 - mask)
    rgb = rgb * (1 - 0.5 * sh)[..., None]
    return rgb * (1 - mask[..., None]) + thread * mask[..., None]


def sprinkle_stars(h, w, z, rng, region, n, size=(11, 22), avoid=None):
    """A mask of n small five-point stars scattered in a polygon region, drawn through the fold field so folds bend them."""
    from PIL import Image, ImageDraw
    im = Image.new("L", (w * 2, h * 2), 0)
    d = ImageDraw.Draw(im)
    rm = K.poly_mask(h, w, region, 1.0)
    ys, xs = np.nonzero(rm > 0.9)
    k = rng.choice(len(ys), n * 4, replace=False)
    placed = []
    for i in k:
        x, y = float(xs[i]), float(ys[i])
        if avoid is not None and avoid[int(y), int(x)] > 0.2:
            continue
        if any((x - px) ** 2 + (y - py) ** 2 < 70 ** 2 for px, py in placed):
            continue
        placed.append((x, y))
        s = rng.uniform(*size)
        d.polygon([(a * 2, b * 2) for a, b in star_pts(x, y, s, s * 0.42, rng.uniform(-100, -80))], fill=255)
        if len(placed) >= n:
            break
    m = np.asarray(im.resize((w, h), Image.BOX), F32) / 255
    gy, gx = np.gradient(K.blur(z, 2.0))              # warp: the motif slides with the cloth's slope
    xx, yy = np.meshgrid(np.arange(w), np.arange(h))
    xi = np.clip(xx + (gx * 2.2).astype(int), 0, w - 1)
    yi = np.clip(yy + (gy * 2.2).astype(int), 0, h - 1)
    return K.blur(m[yi, xi], 0.6)


def crescent(h, w, cx, cy, r, rot=0.0):
    """A thin crescent moon mask, horns pointing along rot degrees."""
    a = K.ell_mask(h, w, cx, cy, r, r, 0.8)
    t = np.radians(rot)
    return np.clip(a - K.ell_mask(h, w, cx + r * 0.42 * np.cos(t), cy + r * 0.42 * np.sin(t), r * 0.86, r * 0.86, 0.8), 0, 1)


def body(c, rng):
    """Midnight wool gown over rounded shoulders, deep folds, gold stars and moons sewn on it."""
    h, w = c.h, c.w
    lit = pool(h, w, 330, 760, 560, 0.3)
    gown = [(-20, 1180), (-20, 960), (20, 905), (100, 862), (200, 832), (320, 812), (455, 806), (590, 812), (700, 830), (800, 862), (880, 905), (950, 960), (950, 1180)]
    gm = K.poly_mask(h, w, gown, 2.0, smooth=2)
    paths = K.fan_paths(rng, (455, 840), 9, 22, 158, 330, sway=24) + K.row_paths(rng, 4, 20, 230, 900, 1170, sway=18, fan=-0.3, cx=260) + K.row_paths(rng, 4, 680, 930, 900, 1170, sway=18, fan=0.3, cx=670)
    zg = K.fold_field(h, w, paths, rng, ridge=40, crease=9, amp=2.2, fine=0.15) + K.inflate(gm, 14, 0.6) * 26 + K.inflate(gm, 110, 0.7) * 70
    base = K.cloth(zg, "velvet", GOWN, seed=3, amp=1.0, sheen=0.8, shadow=0.4) * lit
    L = [(30, 930), (250, 850), (250, 1150), (30, 1150)]
    Rr = [(660, 850), (890, 930), (900, 1150), (660, 1150)]
    sm = np.clip(sprinkle_stars(h, w, zg, rng, L, 5, (15, 24)) + sprinkle_stars(h, w, zg, rng, Rr, 5, (15, 24)), 0, 1)
    moons = np.clip(crescent(h, w, 120, 1030, 26, -40) + crescent(h, w, 800, 1010, 24, 220), 0, 1)
    sm = np.clip(sm + moons, 0, 1)
    base = embroider(base, zg, sm) * lit.clip(0.55, 1.1)
    c.over(base, gm)
    c.keep_add(sm, 0.7)
    return gm


def hat(c, info, rng):
    """Tall pointed velvet hat, its tip drooped to the right in sleep; a gold band, a golden star and a few small ones."""
    h, w, P = c.h, c.w, info.pt
    # centre line from the brow up and over: it climbs, bends, then flops down to the right
    cl = np.array([(445, 440), (438, 350), (448, 266), (480, 190), (545, 140), (625, 130), (690, 160), (724, 214)], float)
    cl = K.chaikin(cl, 3, closed=False)
    seg = np.hypot(*np.diff(cl, axis=0).T)
    t = np.clip(np.r_[0, np.cumsum(seg)] / seg.sum(), 0, 1)
    d = np.gradient(cl, axis=0)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    nrm = np.stack([-d[:, 1], d[:, 0]], 1)
    hw = 206 * (1 - t) ** 1.3 + 15 * (1 - t) ** 0.6
    lft, rgt = cl + nrm * hw[:, None], cl - nrm * hw[:, None]
    # lower edge follows the head: a smile across the brow, tilted with the head
    base = [P(u, -0.92 + 0.12 * (1 - (u / 1.34) ** 2) ** 0.8) for u in np.linspace(-1.34, 1.34, 12)]
    # order: left side from tip down, base left to right, then right side up to the tip
    poly = [tuple(p) for p in lft[::-1]] + [tuple(p) for p in base] + [tuple(p) for p in rgt]
    hm = K.poly_mask(h, w, poly, 1.6, smooth=2)
    K.drop_shadow(c, hm, 6, 34, 20, 0.85)
    K.drop_shadow(c, hm, 3, 12, 6, 0.55, receiver=np.maximum(info.mask, c.keep * 0 + K.blur(info.mask, 30)))      # contact shadow of the brim on the brow and hair
    # height: a pillow across the cone, with fold lines running from the base to the tip and a crumple at the bend
    paths = []
    for f in (-0.82, -0.6, -0.36, -0.12, 0.1, 0.34, 0.58, 0.8):
        paths.append(np.array([cl[i] + nrm[i] * hw[i] * f * (1 - 0.08 * t[i]) + np.array([4 * np.sin(i * 0.35 + f * 5), 0]) for i in range(len(cl) // 1)]))
    z = K.inflate(hm, 46, 0.7) * 120 + K.inflate(hm, 12, 0.6) * 12
    z += K.fold_field(h, w, paths, rng, ridge=26, crease=6, amp=1.5, fine=0.15) * hm
    z += K.fold_field(h, w, K.fan_paths(rng, tuple(cl[int(len(cl) * 0.55)]), 7, 150, 250, 90, sway=6), rng, ridge=12, crease=3, amp=1.1, fine=0.1) * hm * 0.8
    col = K.cloth(z, "velvet", HAT, seed=6, amp=1.0, sheen=1.35, shadow=0.45) * pool(h, w, 470, 330, 520, 0.82)
    # the star, sewn on the front of the cone
    i = int(len(cl) * 0.22)
    sx, sy = cl[i]
    st = K.poly_mask(h, w, star_pts(sx + 6, sy, 40, 17, -90), 0.8)
    col = embroider(col, z, st, 4.5)
    col = col + K.blur(st, 14)[..., None] * np.array([60, 48, 10], F32) * 0.8
    sm = sprinkle_stars(h, w, z, rng, [tuple(p) for p in lft[8:-6]] + [tuple(p) for p in rgt[-6:8:-1]], 5, (6, 10), avoid=K.blur(st, 20))
    col = embroider(col, z, sm * hm, 2.0)
    tx, ty = cl[-1]
    bob = K.ell_mask(h, w, tx, ty + 4, 15, 15, 1.0)
    zbb = K.inflate(bob, 8, 0.6) * 22
    K.drop_shadow(c, bob, 2, 5, 4, 0.5)
    col = col * (1 - bob[..., None]) + K.shade_height(zbb, bob, GOLD[0], GOLD[1], GOLD[2], spec=0.6, shadow=0.2, ao=0.1, k=1.6) * bob[..., None]
    hm = np.maximum(hm, bob)
    c.over(col, hm)
    c.keep_add(st, 0.8)
    c.keep_add(bob, 0.6)
    c.keep_add(sm * hm, 0.6)
    # gold band round the base: a ribbon that follows the smile of the brow
    top = [P(u, -0.92 + 0.12 * (1 - (u / 1.34) ** 2) ** 0.8 - 0.15 + 0.02 * (u / 1.34) ** 2) for u in np.linspace(-1.34, 1.34, 12)]
    bpoly = [tuple(p) for p in K.chaikin(np.array(top), 2, closed=False)] + [tuple(p) for p in K.chaikin(np.array(base[::-1]), 2, closed=False)]
    bm = K.poly_mask(h, w, bpoly, 1.4, smooth=0)
    zb = K.inflate(bm, 11, 0.8) * 26 + K.fold_field(h, w, K.row_paths(rng, 10, 100, 800, 430, 500, sway=2), rng, ridge=14, crease=0, amp=0.3, fine=0.2) * bm
    zb += K.noise(h, w, 3.0, 3.0, rng) * 0.25 * bm
    K.drop_shadow(c, bm, 2, 8, 6, 0.6, receiver=info.mask)
    bcol = K.shade_height(zb, bm, GOLD[0], GOLD[1], GOLD[2], spec=0.5, shadow=0.3, ao=0.3, k=1.6, ao_r=5, warm=0.1) * pool(h, w, 430, 480, 560, 0.7)
    c.over(bcol, bm)
    c.keep_add(bm, 0.6)
    return hm


def lens_ring(h, w, cx, cy, r, wd):
    """A thin round wire rim: the ring between two ellipses."""
    return np.clip(K.ell_mask(h, w, cx, cy, r + wd / 2, r + wd / 2, 0.55) - K.ell_mask(h, w, cx, cy, r - wd / 2, r - wd / 2, 0.55), 0, 1)


def spectacles(c, info):
    """Round gold spectacles pushed up onto the brow: wire rims with a little glass, a bridge, arms into the hair, and a shadow
    on the forehead beneath them."""
    h, w, P = c.h, c.w, info.pt
    rr = R * 0.21
    cs = [P(-0.42, -0.56), P(0.42, -0.56)]
    rim = np.zeros((h, w), F32)
    glass = np.zeros((h, w), F32)
    for (x, y) in cs:
        rim = np.maximum(rim, lens_ring(h, w, x, y, rr, 3.4))
        glass = np.maximum(glass, K.ell_mask(h, w, x, y, rr - 1.2, rr - 1.2, 0.8))
    bx = [P(-0.42 + 0.21 + 0.01, -0.58), P(-0.1, -0.68), P(0.1, -0.68), P(0.42 - 0.21 - 0.01, -0.58)]
    bridge = K.line_mask(h, w, bx, 3, 0.6, smooth=3)
    arms = np.zeros((h, w), F32)
    for s, (x, y) in zip((-1, 1), cs):
        a = [(x + s * rr, y - 3), P(s * 0.86, -0.6), P(s * 1.03, -0.58), P(s * 1.14, -0.55)]
        arms = np.maximum(arms, K.line_mask(h, w, a, 3, 0.6, smooth=2))
    wire = np.clip(np.maximum(rim, np.maximum(bridge, arms)), 0, 1)
    # shadows on the skin: the wire, and the lens' faint cast of the lamp light
    sh = K.blur(np.roll(np.roll(wire, 5, 0), 4, 1), 2.4)
    c.rgb = c.rgb * (1 - 0.5 * sh * info.mask)[..., None]
    # glass: a cool, slightly brighter tint with a glint
    yy, xx = np.mgrid[0:h, 0:w].astype(F32)
    gl = np.zeros((h, w), F32)
    for (x, y) in cs:
        d = (-(xx - x) * 0.7 - (yy - y) * 0.7) / rr
        gl = np.maximum(gl, np.exp(-((d - 0.62) / 0.07) ** 2) * (np.abs(((xx - x) * 0.7 - (yy - y) * 0.7) / rr) < 0.55) * K.ell_mask(h, w, x, y, rr - 3, rr - 3, 1.0))
        
    c.rgb = c.rgb * (1 - 0.06 * glass)[..., None] + np.array([120, 150, 210], F32) * 0.06 * glass[..., None]
    c.rgb = c.rgb + gl[..., None] * np.array([200, 215, 240], F32) * 0.16
    # wire shading: lit gold on the upper left of every ring, deep brown at the lower right
    t = np.full((h, w), 0.5, F32)
    for (x, y) in cs:
        dd = (-(xx - x) - (yy - y)) / (rr * 1.5)
        near = K.ell_mask(h, w, x, y, rr + 6, rr + 6, 1.0)
        t = t + (dd * 0.5) * near
    t = np.clip(t, 0.05, 1)
    gold = K.ramp3(t, K.hx(GOLD[0]), K.hx(GOLD[1]), K.hx(GOLD[2]), 0.0) + K.hx(GOLD[3]) * (np.clip(t - 0.82, 0, 1) * 3)[..., None]
    gold = gold * pool(h, w, 420, 520, 520, 0.7)
    c.over(gold, wire)
    c.keep_add(wire, 1.0)
    c.keep_add(gl * 0.6)
    return wire


def lit_mass(mask, size, sigma, folds, ramp, warm=0.0, k=1.0, shadow=0.3):
    """Underpainting of a hair mass: a pillow plus lock folds, shaded from the upper left."""
    z = K.volume(mask, sigma, size=size) + folds * mask
    return K.shade_height(z, mask, *ramp, warm=warm, shadow=shadow, ao=0.2, k=k, ao_r=9), z


BEARD = ("#4a4e62", "#a4a6b0", "#f2f0ee")


def beard_pts(info, pts, bend=0.0):
    """Head points follow the tilt, but the hair hangs straight down: blend from the tilted frame to the plumb frame with v."""
    P = info.pt
    out = []
    for u, v in pts:
        t = float(K.smoothstep(0.2, 1.3, v))
        (x, y), (x2, y2) = P(u, v), (CX + u * R + 12, CY + v * info.H)
        out.append((x + (x2 - x) * t + bend * t * t * R, y + (y2 - y) * t))
    return out


def hair_strands(c, mask, under, field, rng, n, steps, step_px, seed, width=(1.0, 2.4), life=(0.4, 1.0), stop_thresh=(0.03, 0.4), up=70):
    """Strands over a shaded mass: a base pass, a darker pass for the gaps between locks, a highlight pass."""
    ys, xs = np.nonzero(mask > 0.55)
    roots = np.stack([xs, ys], 1).astype(float)[rng.choice(len(ys), n, replace=False)]
    roots[:, 1] -= rng.uniform(0, up, len(roots))
    soft = K.blur(mask, 9)
    st = K.flow_strands(rng, roots, field, steps=steps, step_px=step_px, length=life, wobble=(0.15, 80.0), stop=soft, stop_thresh=stop_thresh)
    clump = K.noise(c.h, c.w, 16, 70, rng)
    K.draw_strands(c, st, under, width=width, alpha=(0.55, 1.0), jitter=13, seed=seed, clump=clump)
    K.draw_strands(c, [s for s in st if rng.random() < 0.14], under, width=(0.9, 1.6), alpha=(0.4, 0.8), jitter=6, lighten=-0.12, seed=seed + 2)
    K.draw_strands(c, [s for s in st if rng.random() < 0.2], "#f4f4f6", width=(0.9, 1.5), alpha=(0.3, 0.65), jitter=8, seed=seed + 4)
    return st


def back_hair(c, info, rng):
    """Grey hair behind the head: falls from under the hat past the ears to join the beard. Painted before the head."""
    h, w = c.h, c.w
    outer = [(-1.1, -0.9), (-1.34, -0.45), (-1.5, 0.1), (-1.55, 0.7), (-1.45, 1.3), (-1.2, 1.9), (-0.9, 2.2), (0.0, 1.8), (0.9, 2.2), (1.2, 1.9), (1.45, 1.3), (1.55, 0.7), (1.5, 0.1), (1.34, -0.45), (1.1, -0.9), (0, -0.7)]
    bm = K.poly_mask(h, w, beard_pts(info, outer), 3.0, smooth=3)
    paths = K.fan_paths(rng, (CX + 12, 560), 17, 55, 125, 420, sway=22)
    zf = K.fold_field(h, w, paths, rng, ridge=19, crease=0, amp=1.0, fine=0.1)
    under, _ = lit_mass(bm, 100, 40, zf, ("#2c2f40", "#7c7f8c", "#c9c9d0"), warm=0.1, k=1.0, shadow=0.1)
    xx = np.arange(w, dtype=F32)[None, :, None]
    under = under * pool(h, w, 330, 600, 440, 0.4) * (1 - 0.3 * K.smoothstep(CX - 40, CX + 300, xx))
    K.drop_shadow(c, bm, 4, 6, 14, 0.5)

    c.over(under, bm)

    def field(x, y):
        s = (x - CX) / (1.7 * R)
        dx = s * 0.6 + 0.07 * np.sin(y / 31.0 + x / 80.0)
        return dx, np.ones_like(dx)
    hair_strands(c, bm, under, field, rng, 5500, 24, 8.0, 21, width=(1.1, 2.6), up=40)
    return bm


def beard(c, info, rng):
    """The long grey beard and sideburns in front of the face; the cheeks, nose and eyes stay open above it."""
    h, w = c.h, c.w
    outer = [(-1.18, 0.0), (-1.34, 0.4), (-1.42, 0.95), (-1.32, 1.5), (-1.0, 1.9), (-0.65, 2.1), (-0.3, 2.26), (0.0, 2.36), (0.14, 2.26), (0.4, 2.12), (0.75, 1.9), (1.1, 1.5), (1.3, 0.95), (1.4, 0.4), (1.18, 0.0)]
    inner = [(0.98, 0.0), (0.93, 0.26), (0.8, 0.46), (0.6, 0.62), (0.34, 0.74), (0.0, 0.8), (-0.34, 0.74), (-0.6, 0.62), (-0.8, 0.46), (-0.93, 0.26), (-0.98, 0.0)]
    bm = K.poly_mask(h, w, beard_pts(info, outer + inner), 3.0, smooth=3)
    bx = CX + 12
    paths = K.fan_paths(rng, (bx, 640), 17, 62, 118, 520, sway=26)
    zf = K.fold_field(h, w, paths, rng, ridge=22, crease=0, amp=1.9, fine=0.1)
    under, _ = lit_mass(bm, 110, 44, zf, BEARD, warm=0.18, k=1.0, shadow=0.1)
    xx = np.arange(w, dtype=F32)[None, :, None]
    side = K.smoothstep(CX - 60, CX + 260, xx)
    under = under * pool(h, w, 300, 640, 440, 0.5) * np.array([1.0, 1.0, 1.02], F32) * (1 - 0.3 * side) + np.array([-4, 0, 12], F32) * side
    yy = np.arange(h, dtype=F32)[:, None, None]
    locks = 1 + 0.2 * K.noise(h, w, 46, 300, rng)[..., None]                       # broad locks: light ridges and dim valleys
    under = under * locks * (1 - 0.46 * K.smoothstep(800, 1120, yy)) * (1 - 0.14 * K.smoothstep(0.35, 1.0, np.abs(np.arange(w, dtype=F32)[None, :, None] - bx) / (1.4 * R)))
    K.drop_shadow(c, bm, 0, 0, 7, 0.55, receiver=info.mask)
    K.drop_shadow(c, bm, 6, 10, 12, 0.45)
    c.over(under, bm)

    def field(x, y):         # falls from the face, fans, then gathers toward the point of the beard
        s = (x - bx) / (1.3 * R)
        t = np.clip((y - 560) / 520.0, 0, 1)
        dx = s * 0.7 * (1 - t) - s * 0.9 * np.clip(t - 0.25, 0, 1) + 0.06 * np.sin(y / 28.0 + x / 90.0) + 0.1 * t
        return dx, np.ones_like(dx)
    hair_strands(c, bm, under, field, rng, 11000, 30, 7.5, 3, up=70)
    edge = np.nonzero((K.blur(bm, 9) > 0.2) & (bm < 0.5) & (info.mask > 0.5))          # wisps crossing onto the cheek
    k = rng.choice(len(edge[0]), 450, replace=False)
    wr = np.stack([edge[1][k], edge[0][k]], 1).astype(float)
    wp = K.flow_strands(rng, wr, field, steps=5, step_px=5, length=(0.4, 1.0), wobble=(0.2, 30.0))
    K.draw_strands(c, wp, under, width=(0.9, 1.6), alpha=(0.5, 0.9), jitter=10, seed=12)
    ring = np.nonzero((K.blur(bm, 6) > 0.35) & (K.blur(bm, 6) < 0.75))
    k = rng.choice(len(ring[0]), 420, replace=False)
    fr = np.stack([ring[1][k], ring[0][k]], 1).astype(float)
    fs = K.flow_strands(rng, fr, field, steps=10, step_px=8, length=(0.4, 1.0), wobble=(0.3, 60.0))
    K.draw_strands(c, fs, under, width=(0.8, 1.3), alpha=(0.4, 0.8), jitter=12, seed=14, taper=0.1)
    return bm, field


def moustache(c, info, rng):
    """A thick moustache of strands only (no flat body): wings sweep out and down from the nose to join the beard."""
    h, w, P = c.h, c.w, info.pt
    # the dark of the mouth, tucked under the hair
    gap = K.poly_mask(h, w, [P(-0.4, 0.55), P(0, 0.6), P(0.4, 0.55), P(0.46, 0.7), P(0, 0.78), P(-0.46, 0.7)], 4.0, smooth=2)
    c.rgb = c.rgb * (1 - 0.6 * gap)[..., None] + np.array([46, 24, 24], F32) * 0.6 * gap[..., None]
    mpts = [P(-0.03, 0.43), P(-0.4, 0.42), P(-0.76, 0.5), P(-0.94, 0.66), P(-0.86, 0.8), P(-0.6, 0.72), P(-0.3, 0.68), P(-0.05, 0.64), P(0.05, 0.64), P(0.3, 0.68), P(0.6, 0.72), P(0.86, 0.8), P(0.94, 0.66), P(0.76, 0.5), P(0.4, 0.42), P(0.03, 0.43)]
    mm = K.poly_mask(h, w, mpts, 3.0, smooth=3)
    lp = K.fan_paths(rng, P(0, 0.45), 16, -25, 205, 170, sway=9)
    zm = K.volume(mm, 9, size=26) + K.fold_field(h, w, lp, rng, ridge=7, crease=0, amp=1.9, fine=0.1) * mm
    mu = K.shade_height(zm, mm, "#80838f", "#c4c5cc", "#fbfaf6", warm=0.15, shadow=0.3, ao=0.4, k=1.3) * pool(h, w, 300, 600, 440, 0.6)
    core = np.clip((K.blur(mm, 7) - 0.62) * 3.5, 0, 1)
    K.drop_shadow(c, core, 3, 9, 7, 0.55)
    c.over(mu * 0.75, core * K.noise(h, w, 6, 6, rng).clip(-1, 1).__add__(1.0).clip(0.3, 1.4) * 0.22)
    mx, my = P(0.0, 0.46)
    tl = np.radians(info.tilt)

    def mfield(x, y):
        s = np.sign(x - mx)
        d = np.clip(np.abs(x - mx) / 130.0, 0, 1.2)
        return s * np.cos(tl) * (0.4 + 0.6 * d), 0.35 + 0.8 * d * d
    hair_strands(c, mm, mu, mfield, rng, 9000, 14, 6.0, 4, width=(0.9, 1.9), life=(0.5, 1.0), up=0)
    # ragged fringe: strands that start on the rim and drift out and down, so the edge is hair and not a cut shape
    rim = np.nonzero((K.blur(mm, 5) > 0.3) & (K.blur(mm, 5) < 0.7))
    k = rng.choice(len(rim[0]), 900, replace=False)
    fr = np.stack([rim[1][k], rim[0][k]], 1).astype(float)
    fs = K.flow_strands(rng, fr, mfield, steps=6, step_px=5, length=(0.5, 1.0), wobble=(0.2, 30.0))
    K.draw_strands(c, fs, mu, width=(0.9, 1.6), alpha=(0.5, 0.95), jitter=14, seed=10, taper=0.1)
    return mm


def soft_brows(c, info, colour, n, seed):
    """Bushy grey brows that lie along a gentle arch and droop at the tails: a calm, sleeping face (the kit's brows scowl)."""
    r = np.random.default_rng(seed)
    strands = []
    rot = np.radians(info.tilt)
    for s in (-1, 1):
        for _ in range(n):
            t = r.uniform(0, 1)
            u = s * (0.14 + 0.6 * t)
            vc = -0.19 - 0.055 * np.sin(np.pi * min(1, t * 0.95)) + 0.02 * t ** 2
            v = vc + r.uniform(-1, 1) * (0.04 * (1 - 0.5 * t) + 0.012)
            ang = np.radians(np.interp(t, [0, 0.4, 0.8, 1], [-34, -12, 14, 30]) + r.normal(0, 9))
            x0, y0 = info.pt(u, v)
            L = info.R * 0.17 * r.uniform(0.6, 1.2) * (1.1 - 0.45 * t)
            d = np.array([s * np.cos(ang), np.sin(ang)])
            d = np.array([d[0] * np.cos(rot) - d[1] * np.sin(rot), d[0] * np.sin(rot) + d[1] * np.cos(rot)])
            bend = np.array([-d[1], d[0]]) * r.normal(0, 0.12) * L
            strands.append(np.array([[x0 + d[0] * L * q + bend[0] * q * q, y0 + d[1] * L * q + bend[1] * q * q] for q in np.linspace(0, 1, 4)]))
    K.draw_strands(c, strands, colour, width=(1.3, 2.4), alpha=(0.55, 1.0), jitter=16, seed=seed, ss=3, taper=0.25)


def face_light(c, info):
    """Model the face with the lamp: lit on the upper left, turning cool and dim to the lower right, so it does not read as a flat mask."""
    h, w = c.h, c.w
    yy, xx = np.mgrid[0:h, 0:w].astype(F32)
    dx, dy = (xx - info.cx) / info.R, (yy - info.cy) / info.H
    g = np.clip(-0.42 * dx - 0.3 * dy + 0.1, -0.7, 0.55)
    brim = 1 - 0.45 * (1 - K.smoothstep(info.cy - info.H * 0.95, info.cy - info.H * 0.95 + 120, yy))     # the hat's shade on the brow
    f = ((1 + 0.34 * g) * brim)[..., None]
    cool = K.smoothstep(0.0, 1.0, dx * 0.9 + dy * 0.3)[..., None] * np.array([-10, -2, 12], F32)
    m = info.mask[..., None]
    c.rgb = c.rgb * (1 - m) + (c.rgb * f * np.array([1.0, 0.98, 0.97], F32) + cool) * m


def paint_raw():
    t0 = time.time()
    rng = np.random.default_rng(17)
    c = K.Canvas(W_M, H_M)
    h, w = c.h, c.w
    c.rgb = sky(h, w, rng)
    body(c, rng)
    geo = K.HeadInfo(CX, CY, R, 1.3 * R, TILT, 0, 0, 0, 0, None)       # head geometry before the head exists (hair goes behind it)
    back_hair(c, geo, rng)
    info = K.paint_head(c, CX, CY, R, age=0.9, tilt=TILT, jaw=0.95, nose=1.05, lips=0.85, brow=0.9, cheeks=0.2, skin=("#4c3b3e", "#bf9d88", "#ebd0b8"), blush=0.3, seed=5)
    face_light(c, info)
    c.keep_add(info.mask * K.smoothstep(0.0, 1.0, np.clip(1 - np.abs(np.mgrid[0:c.h, 0:c.w][0] - info.cy) / (1.3 * R), 0, 1)).astype(F32), 0.5)
    soft_brows(c, info, "#dcdcde", 230, 7)
    soft_brows(c, info, "#8d8f9a", 70, 8)
    spectacles(c, info)
    beard(c, info, rng)
    moustache(c, info, rng)
    hat(c, info, rng)
    return c, info, time.time() - t0


def paint():
    c, info, _ = paint_raw()
    rgb = K.oil_pass(c.rgb, keep=c.keep, seed=23)
    return K.finish(rgb, seed=33)


if __name__ == "__main__":
    out = Path("/tmp/claude-0/scratch/portraits")
    out.mkdir(parents=True, exist_ok=True)
    from PIL import Image
    t = time.time()
    c, info, tr = paint_raw()
    Image.fromarray(np.clip(c.rgb, 0, 255).astype(np.uint8)).save(out / "ast_raw.png")
    img = K.finish(K.oil_pass(c.rgb, keep=c.keep, seed=23), seed=33)
    K.save_preview(img, out / "astronomer.jpg")
    print("raw", round(tr, 1), "s; total", round(time.time() - t, 1), "s", img.size)
