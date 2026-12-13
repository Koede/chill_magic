"""The cook, asleep: a round, rosy woman in a white mob cap and apron, a polka-dot kerchief at the throat, hearth glow at the
right. Built with portrait_kit (sculpted head, strand hair, linen and wool shading, oil pass, varnish).

    python scripts/godot/portrait_cook.py      writes /tmp/claude-0/scratch/portraits/cook.jpg (preview)
paint() returns the finished PIL image at the cook's canvas size (0.82 x 1.12 m at 760 px/m = 623 x 851).
"""
import sys
import time
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import portrait_kit as K
from portrait_kit import F32

W_M, H_M = 0.82, 1.12
CX, CY, R, HH = 305, 400, 142, 178          # the head: centre, half width, half height in px


def pool(h, w, cx, cy, r, floor=0.3):
    """Candle-like falloff from the face: the picture sinks into shadow away from it."""
    yy, xx = np.mgrid[0:h, 0:w].astype(F32)
    d = np.hypot((xx - cx) / r, (yy - cy) / (r * 1.15))
    return (floor + (1.08 - floor) * np.exp(-d ** 2 * 0.55))[..., None]


def rim_light(c, mask, width=12, k=0.7, colour=(255, 150, 60)):
    """Hearth glow on the right-hand edge of a form: a warm band where the mask ends on its right side."""
    edge = np.clip(mask - K.blur(np.roll(mask, -width, 1), width * 0.5), 0, 1)
    edge = K.blur(edge, width * 0.35)
    c.rgb = c.rgb + edge[..., None] * np.array(colour, F32) * k


def backdrop(h, w, rng):
    """Dark kitchen: a stone hearth glowing at the right with a copper pot hung in front of it, dim shelf jars on the left."""
    rgb = K.background(h, w, "#0b0705", "#241609", glow=(1.0, 0.62, 0.62, "#d8742a", 1.0), seed=4)
    yy, xx = np.mgrid[0:h, 0:w].astype(F32)
    # stonework: rows of irregular blocks, each its own brightness, mortar lines between; lit by the fire at the right
    row = np.floor(yy / 44.0)
    off = (row % 2) * 33 + rng.uniform(0, 20, 64)[np.clip(row.astype(int), 0, 63)]
    col = np.floor((xx + off) / 66.0)
    bid = (row * 31 + col * 17) % 97
    shade = 0.82 + 0.3 * np.sin(bid * 12.9898) * 0.5 + 0.3 * K.noise(h, w, 30, 18, rng)
    mortar = np.maximum(np.abs(((yy % 44.0) - 22) / 22), np.abs((((xx + off) % 66.0) - 33) / 33) * 1.0)
    mort = K.smoothstep(0.9, 0.97, mortar)
    fire = np.exp(-(((xx - w * 1.02) / (w * 0.5)) ** 2 + ((yy - h * 0.66) / (h * 0.62)) ** 2) * 1.3)
    stone = (shade * (1 - 0.4 * mort))[..., None]
    rgb = rgb * (1 - 0.7 * fire[..., None]) + rgb * stone * 0.7 * fire[..., None]
    rgb = rgb * np.array([1.0, 0.86, 0.78], F32)       # redder, duller stone: the orange wall was too sunny
    # the fire mouth: a dark arch with a bright core at the very edge
    arch = K.poly_mask(h, w, [(w + 20, 440), (590, 440), (565, 520), (560, 640), (w + 20, 700)], 6, smooth=3)
    core = np.exp(-(((xx - w * 1.04) / 70.0) ** 2 + ((yy - 590) / 110.0) ** 2)) * arch
    rgb = rgb * (1 - 0.6 * arch[..., None]) + core[..., None] * np.array([255, 190, 80], F32) * 0.9 + arch[..., None] * np.array([70, 20, 4], F32) * 0.6
    # a copper pot on a hook, lit from the right
    px_, py_, pr = 566, 214, 44
    pm = K.ell_mask(h, w, px_, py_ + 6, pr, pr * 0.78, 1.5) * (yy > py_ - pr * 0.45)
    lid = K.ell_mask(h, w, px_, py_ - pr * 0.45, pr * 0.9, pr * 0.16, 1.2)
    handle = K.line_mask(h, w, [(px_ - pr * 0.95, py_ - 4), (px_ - pr * 1.5, py_ - 14), (px_ - pr * 1.55, py_ + 6)], 6, 1.5, smooth=2)
    z = np.sqrt(np.clip(1 - ((xx - px_) / pr) ** 2 - ((yy - py_ - 6) / (pr * 0.78)) ** 2, 0, 1)) * pr * 0.8
    z = z + lid * 8 + handle * 6
    allm = np.clip(np.maximum(np.maximum(pm, lid), handle), 0, 1)
    pot = K.shade_height(z, allm, "#2a0f06", "#a2511f", "#f0a050", warm=0.2, shadow=0.0, ao=0.2, spec=0.5, k=1.2)
    pot = pot * (0.45 + 0.8 * K.smoothstep(px_ - pr, px_ + pr * 0.9, xx))[..., None]
    chain = K.line_mask(h, w, [(px_, 0), (px_, py_ - pr * 0.6)], 3, 1)
    rgb = rgb * (1 - 0.8 * chain)[..., None] + np.array([40, 24, 12], F32) * 0.8 * chain[..., None]
    rgb = rgb * (1 - 0.4 * K.blur(allm, 10))[..., None]
    rgb = rgb * (1 - allm[..., None]) + pot * allm[..., None]
    # shelf jars on the dim left, only just visible
    for jx, jy, jw, jh in [(36, 150, 38, 54), (92, 168, 30, 40), (30, 300, 42, 58), (92, 292, 32, 48)]:
        jm = K.poly_mask(h, w, [(jx, jy), (jx + jw, jy), (jx + jw + 2, jy + jh), (jx - 2, jy + jh)], 1.5, smooth=2)
        zj = K.inflate(jm, jw * 0.5, 0.6) * 22
        jc = K.shade_height(zj, jm, "#0d0907", "#3a2818", "#7a5a38", warm=0.1, shadow=0, ao=0.3, k=1.2)
        rgb = rgb * (1 - jm[..., None] * 0.85) + jc * jm[..., None] * 0.85
    return rgb.astype(F32)


def body(c, rng):
    """Plum-brown wool dress, white linen apron with straps, and the neck, all drawn before the head."""
    h, w = c.h, c.w
    lit = pool(h, w, 290, 480, 560, 0.45)
    dress = [(-20, 880), (-20, 772), (20, 712), (80, 668), (160, 632), (240, 614), (300, 610), (370, 614), (450, 630), (530, 658), (590, 700), (633, 762), (640, 880)]
    gm = K.poly_mask(h, w, dress, 2.0, smooth=2)
    paths = K.row_paths(rng, 7, 20, 600, 660, 860, sway=16, fan=0.3, cx=300) + K.fan_paths(rng, (120, 640), 5, 70, 130, 170, sway=10) + K.fan_paths(rng, (500, 640), 5, 50, 110, 170, sway=10)
    zg = K.fold_field(h, w, paths, rng, ridge=36, crease=9, amp=1.7, fine=0.15) + K.inflate(gm, 60, 0.7) * 42
    pal = ("#1c0b10", "#5a2630", "#b06a62", "#e8aa96")
    c.over(K.cloth(zg, "wool", pal, seed=3, amp=1.0, sheen=0.7, shadow=0.35) * lit, gm)
    rim_light(c, gm, 16, 0.5)
    # neck: a short, plump lit cylinder; the chin's shadow falls on it
    nx, top, bot, nw = CX + 8, CY + HH * 0.55, 650, 84
    neck = [(nx - nw, top), (nx + nw, top), (nx + nw + 4, top + 40), (nx + nw + 14, bot), (nx - nw - 14, bot), (nx - nw - 4, top + 40)]
    nm = K.poly_mask(h, w, neck, 2.0, smooth=3)
    yy, xx = np.mgrid[0:h, 0:w].astype(F32)
    zn = np.sqrt(np.clip(1 - ((xx - nx) / (nw + 14)) ** 2, 0, 1)) * 64 * nm + K.inflate(nm, 20, 0.7) * 14
    sk = K.SKIN["rosy"]
    ncol = K.shade_height(zn, nm, sk[0], sk[1], sk[2], warm=0.5, shadow=0.0, ao=0.0, k=1.2, wrap=0.35)
    under_chin = 0.36 + 0.64 * K.smoothstep(top - 4, top + 84, yy)      # the chin shades the top of the neck
    ncol = ncol * under_chin[..., None] * np.array([1.0, 0.94, 0.92], F32)
    c.over(ncol * (1 - 0.05 * K.noise(h, w, 20, 20, rng))[..., None], nm)
    rim_light(c, nm, 10, 0.5)
    # apron: a bib with a gentle bust, straps over the shoulders
    bib = [(176, 730), (214, 696), (262, 686), (305, 692), (352, 686), (400, 696), (434, 730), (456, 790), (486, 880), (126, 880), (156, 790)]
    am = K.poly_mask(h, w, bib, 2.0, smooth=2)
    ap = K.row_paths(rng, 6, 150, 460, 700, 860, sway=10, fan=0.25, cx=305) + K.fan_paths(rng, (305, 790), 5, 60, 120, 120, sway=6)
    za = K.fold_field(h, w, ap, rng, ridge=30, crease=9, amp=3.2, fine=0.4) + K.inflate(am, 50, 0.7) * 34
    apal = ("#7c7076", "#dcd0c2", "#fdf6e8", "#ffffff")
    K.drop_shadow(c, am, 6, 10, 10, 0.5, receiver=gm)
    c.over(K.cloth(za, "linen", apal, seed=8, amp=1.4, sheen=0.3, shadow=0.55) * (0.6 + 0.4 * lit / lit.max()), am)
    for sx0, sx1 in ((196, 240), (374, 416)):
        sm = K.poly_mask(h, w, [(sx0 + 6, 704), (sx1, 704), (sx1 - 14, 612), (sx0 - 4, 620)], 1.6, smooth=1) * gm
        zs = K.inflate(sm, 10, 0.7) * 18 + 4 * K.noise(h, w, 30, 30, rng)
        c.over(K.cloth(zs, "linen", apal, seed=9, sheen=0.3) * (0.75 + 0.25 * lit / lit.max()), sm)
    # a patch pocket with a wooden spoon poking out of it
    pk = K.poly_mask(h, w, [(344, 770), (448, 776), (452, 860), (340, 856)], 1.6, smooth=1) * am
    zp = K.inflate(pk, 6, 0.6) * 5
    K.drop_shadow(c, pk, 3, 5, 4, 0.45, receiver=am)
    c.over(K.cloth(zp, "linen", apal, seed=11, sheen=0.3, shadow=0.5) * (0.6 + 0.4 * lit / lit.max()) * 0.97, pk)
    spoon = K.line_mask(h, w, [(356, 884), (392, 754)], 11, 1.2)
    bowl = K.ell_mask(h, w, 399, 730, 19, 28, 1.5, rot=14)
    sm_ = np.maximum(spoon, bowl)
    zsp = K.inflate(sm_, 5, 0.6) * 9 + bowl * 4
    K.drop_shadow(c, sm_, 4, 5, 4, 0.5, receiver=am)
    c.over(K.cloth(zsp, "wool", ("#2a1408", "#8a5a30", "#d0a064", "#f0cc94"), seed=21, sheen=0.5), sm_)
    rim_light(c, am, 14, 0.35)
    return gm, nm


def kerchief(c, rng):
    """A blue polka-dot kerchief knotted at the throat: a rolled collar round the neck and a triangle falling on the apron."""
    h, w = c.h, c.w
    kx = CX + 8
    tri = [(kx - 108, 628), (kx - 60, 600), (kx, 592), (kx + 60, 600), (kx + 110, 628), (kx + 88, 672), (kx + 40, 718), (kx + 6, 758), (kx - 30, 722), (kx - 78, 676)]
    km = K.poly_mask(h, w, tri, 1.8, smooth=3)
    fp = K.fan_paths(rng, (kx, 626), 8, 40, 140, 110, sway=8) + K.fan_paths(rng, (kx, 606), 4, 20, 160, 54, sway=5)
    zk = K.fold_field(h, w, fp, rng, ridge=14, crease=4, amp=1.3, fine=0.2) * km + K.inflate(km, 28, 0.7) * 26
    zk += K.line_mask(h, w, [(kx - 92, 606), (kx - 34, 626), (kx + 34, 626), (kx + 94, 606)], 38, 9, smooth=2) * 24     # rolled collar
    knot = K.ell_mask(h, w, kx + 2, 640, 24, 18, 2.0)
    zk += K.inflate(knot, 10, 0.6) * 18
    yy, xx = np.mgrid[0:h, 0:w].astype(F32)
    gx, gy = (xx + yy * 0.5) % 26, (yy - xx * 0.5) % 26          # polka dots multiply into the colour so the folds bend them
    dots = K.blur((np.hypot(gx - 13, gy - 13) < 5.2).astype(F32), 0.8)
    col = K.cloth(zk, "silk", ("#14283e", "#4a82a8", "#a0d0e4", "#e8f8ff"), seed=12, amp=1.0, sheen=0.3, shadow=0.4)
    lum = np.clip((col @ np.array([0.3, 0.59, 0.11], F32)) / 150, 0.3, 1.2)[..., None]
    col = col * (1 - dots[..., None]) + np.array([252, 240, 214], F32) * lum * dots[..., None]
    K.drop_shadow(c, km, 3, 12, 9, 0.55)
    c.over(col, km)
    c.keep_add(dots * km, 0.55)
    rim_light(c, km, 10, 0.4)
    return km


def soften_face(c, info, k=0.7):
    """Skin should be smooth and creamy: blend the head toward a blurred copy, except where eyes and lips are marked crisp."""
    blurred = K.blur(c.rgb, 2.6)
    wgt = (info.mask * np.clip(1 - c.keep * 1.4, 0, 1) * k)[..., None]
    c.rgb = c.rgb * (1 - wgt) + blurred * wgt


def nose_and_forehead(c, info):
    """The sculpted nose and mouth area came out muddy (a dark smudge read as a moustache). Smooth the lower face, then paint a
    small, soft nose by hand: lit tip, a shadow crescent under it on the right, a quiet wing shadow, a faint bridge flank."""
    h, w, P = c.h, c.w, info.pt
    t = info.tilt
    # the sculpted mouth line and its corner shadows would only smear if blurred: paint them out with the chin's skin first
    chin = np.mean([c.rgb[int(y), int(x)] for x, y in (P(-0.15, 0.76), P(0.15, 0.76), P(0, 0.8))], 0)
    mz = K.ell_mask(h, w, *P(0, 0.58), 0.5 * R, 0.1 * HH, 4.0, rot=t) * info.mask
    c.rgb = c.rgb * (1 - 0.95 * mz[..., None]) + chin * 0.95 * mz[..., None]
    low = K.ell_mask(h, w, *P(0, 0.42), 0.62 * R, 0.34 * HH, 16.0, rot=t) * info.mask
    c.rgb = c.rgb * (1 - 0.9 * low[..., None]) + K.blur(c.rgb, 6.0) * 0.9 * low[..., None]
    skin = np.array([224, 160, 130], F32)
    nz = K.ell_mask(h, w, *P(0.0, 0.34), 0.2 * R, 0.16 * HH, 9.0, rot=t) * info.mask      # even out the nose tone first
    c.rgb = c.rgb * (1 - 0.55 * nz[..., None]) + skin * 0.55 * nz[..., None]

    def stroke(u, v, ru, rv, col, k, soft=5.0, rot=0.0):
        m = K.ell_mask(h, w, *P(u, v), ru * R, rv * HH, soft, rot=t + rot) * info.mask
        c.rgb = c.rgb * (1 - k * m[..., None]) + np.array(col, F32) * k * m[..., None]
    stroke(0.115, 0.14, 0.055, 0.2, (160, 94, 84), 0.5, 6)           # shadow flank of the bridge, right of the line of light
    stroke(-0.045, 0.13, 0.04, 0.17, (252, 206, 176), 0.5, 6)         # lit ridge, left
    stroke(-0.04, 0.315, 0.075, 0.05, (255, 214, 184), 0.75, 4)       # lit tip
    stroke(0.16, 0.35, 0.075, 0.06, (166, 96, 86), 0.6, 4, 15)       # right wing, in shade
    stroke(-0.14, 0.355, 0.05, 0.035, (214, 140, 118), 0.28, 4, -15)  # left wing, a little warm
    stroke(0.04, 0.41, 0.14, 0.028, (140, 78, 70), 0.75, 3.5)         # soft shadow under the tip
    for s_ in (-1, 1):
        stroke(s_ * 0.085, 0.385, 0.03, 0.014, (104, 54, 52), 0.7, 2.0)   # nostrils: two small dark commas
    stroke(0.0, 0.47, 0.07, 0.04, (246, 190, 164), 0.25, 5)           # light on the philtrum
    lum = (c.rgb @ np.array([0.3, 0.59, 0.11], F32))
    warm = (1 - K.smoothstep(105, 185, lum)) * info.mask          # hearth glow bounced into the shadow side: warm, not mauve
    c.rgb = c.rgb + warm[..., None] * np.array([26, 4, -16], F32)
    fm = K.ell_mask(h, w, *P(0, -0.5), 0.9 * R, 0.25 * HH, 14.0, rot=t) * info.mask
    c.rgb = c.rgb * (1 - 0.1 * fm[..., None] * np.array([0.5, 1.0, 1.1], F32))     # take the glare off the forehead


def face_details(c, info, rng):
    """Everything that makes her kind rather than stern: bolder lashes on the closed lids, arched soft brows, painted lips with
    a half-smile, and dimples at the mouth corners. Points are in head (u, v), so they follow the tilt."""
    h, w, P = c.h, c.w, info.pt
    dark = np.array([52, 26, 22], F32)
    lashes = []
    for s in (-1, 1):
        ucx, hw = s * 0.4, 0.25
        ts = np.linspace(-1, 1, 15)
        lid = np.array([P(ucx + hw * t, -0.035 + 0.05 * (1 - t * t) - 0.016 * s * t) for t in ts])
        lm = K.line_mask(h, w, [tuple(q) for q in lid], 3, 0.8, smooth=2)
        c.rgb = c.rgb * (1 - 0.82 * lm[..., None]) + dark * 0.82 * lm[..., None]
        c.keep_add(lm, 1.0)
        for kk in range(11):                  # lashes flick down and outward from the outer two thirds of the lid
            t = -0.1 + 0.1 * kk
            ti = int(np.clip((t + 1) / 2 * 14, 0, 14))
            p0 = lid[ti]
            ln = 7 + 4 * np.sin(np.pi * kk / 11)
            ang = np.radians(80 - s * 28 * (kk / 10) + rng.normal(0, 6))
            d = np.array([s * np.cos(ang) * 0.7, np.sin(ang)])
            lashes.append(np.array([p0, p0 + d * ln * 0.55 + np.array([0, 1.0]), p0 + d * ln]))
        # eyelid: a warm lilac-rose shadow above the lash line, like a painted lid
        lidm = K.ell_mask(h, w, *P(ucx, -0.085), 0.27 * R, 0.07 * R, 6.0, rot=info.tilt - s * 4)
        c.rgb = c.rgb * (1 - 0.28 * lidm[..., None]) + np.array([190, 120, 130], F32) * 0.28 * lidm[..., None]
    K.draw_strands(c, lashes, "#3a1a16", width=(1.0, 1.5), alpha=(0.7, 1.0), jitter=4, seed=31, ss=3, taper=0.1)
    # --- brows: a single soft arch of fine hairs per side, auburn, thinner at the tail
    bs = []
    for s in (-1, 1):
        path = [(0.12, -0.16), (0.3, -0.215), (0.5, -0.235), (0.7, -0.205), (0.84, -0.15)]
        pts = K.chaikin(np.array(path, float), 3, closed=False)
        for _ in range(520):
            i = rng.integers(0, len(pts) - 1)
            t = i / (len(pts) - 1)
            u0, v0 = pts[i]
            thick = 0.026 * (1 - 0.7 * t) + 0.008
            v0 += rng.uniform(-1, 1) * thick
            tu, tv = pts[i + 1] - pts[i]
            L = 0.085 * rng.uniform(0.7, 1.2)
            tn = np.array([tu, tv]) / (np.hypot(tu, tv) + 1e-9)
            a = np.array([tn[0], tn[1] - 0.25 * (1 - t) * rng.uniform(0, 1)])
            a = a / np.hypot(*a)
            q = [P(s * u0, v0), P(s * (u0 + a[0] * L * 0.5), v0 + a[1] * L * 0.5 + 0.004), P(s * (u0 + a[0] * L), v0 + a[1] * L + 0.007)]
            bs.append(np.array(q))
    K.draw_strands(c, bs, "#6a3820", width=(0.8, 1.3), alpha=(0.35, 0.8), jitter=10, seed=33, ss=3, taper=0.3)
    # --- a scatter of freckles across the nose and cheeks
    fk = []
    for _ in range(46):
        u = rng.normal(0, 0.28) if rng.random() < 0.5 else rng.choice([-1, 1]) * rng.uniform(0.3, 0.75)
        v = rng.uniform(0.12, 0.36)
        fk.append(P(u, v))
    fm = np.zeros((h, w), F32)
    for x, y in fk:
        fm = np.maximum(fm, K.ell_mask(h, w, x, y, rng.uniform(1.0, 2.0), rng.uniform(0.9, 1.6), 0.7))
    c.rgb = c.rgb * (1 - 0.3 * fm[..., None]) + np.array([150, 84, 60], F32) * 0.3 * fm[..., None]
    c.keep_add(fm, 0.4)
    # --- lips: a bow-shaped upper lip, a fuller lower lip with a highlight, and a mouth line that lifts at the corners
    ml = [(-0.3, 0.525), (-0.2, 0.565), (-0.1, 0.578), (0, 0.574), (0.1, 0.578), (0.2, 0.565), (0.3, 0.525)]
    up = [(-0.3, 0.525), (-0.23, 0.528), (-0.15, 0.538), (-0.08, 0.525), (-0.03, 0.516), (0, 0.522), (0.03, 0.516), (0.08, 0.525), (0.15, 0.538), (0.23, 0.528), (0.3, 0.525)]
    lo = [(-0.3, 0.525), (-0.26, 0.58), (-0.17, 0.628), (-0.08, 0.655), (0, 0.66), (0.08, 0.655), (0.17, 0.628), (0.26, 0.58), (0.3, 0.525)]
    ml, up, lo = [[(u * 1.18, v) for u, v in L] for L in (ml, up, lo)]
    ml_p = [P(*p) for p in ml]
    um = K.poly_mask(h, w, [P(*p) for p in up] + ml_p[::-1][1:-1], 1.0, smooth=1)
    lmk = K.poly_mask(h, w, ml_p + [P(*p) for p in lo[::-1]][1:-1], 1.0, smooth=1)
    lipm = np.maximum(um, lmk)
    zl = K.inflate(lipm, 4.5, 0.7) * 6 - K.blur(um, 2) * 1.5
    lipc = K.shade_height(zl, lipm, "#6a1e2c", "#b84458", "#e47c88", warm=0.0, shadow=0.0, ao=0.0, k=2.0)
    lipc = lipc * (1 - 0.18 * um[..., None]) + np.array([255, 190, 190], F32) * 0.0
    c.rgb = c.rgb * (1 - 0.9 * lipm[..., None]) + lipc * 0.9 * lipm[..., None]
    hl = K.ell_mask(h, w, *P(-0.08, 0.62), 0.09 * R, 0.025 * R, 3.0, rot=info.tilt)
    c.rgb = c.rgb + hl[..., None] * np.array([70, 40, 40], F32) * 0.8
    line = K.line_mask(h, w, [tuple(q) for q in ml_p], 2.6, 0.8, smooth=2)
    c.rgb = c.rgb * (1 - 0.9 * line[..., None]) + np.array([84, 28, 36], F32) * 0.9 * line[..., None]
    c.keep_add(np.maximum(lipm * 0.9, line), 1.0)
    for s in (-1, 1):       # dimples
        d = K.line_mask(h, w, [P(s * 0.34, 0.5), P(s * 0.375, 0.54), P(s * 0.345, 0.585)], 2, 1.2, smooth=2)
        c.rgb = c.rgb * (1 - 0.14 * d[..., None]) + np.array([170, 90, 84], F32) * 0.14 * d[..., None]


def hair_and_cap(c, info, rng):
    """Auburn hair, centre-parted and swept to the ears; then a gathered white mob cap with a ruffled frill round the face."""
    h, w, P = c.h, c.w, info.pt
    ramp = ("#1e0d06", "#5e2e18", "#b06838")
    # hairline: from the parting, curving out and down to the top of the ear; sides hang as soft rolls beside the cheeks
    hm = np.zeros((h, w), F32)
    for s in (-1, 1):
        edge = [(0, -0.66), (0.28, -0.6), (0.55, -0.48), (0.8, -0.3), (0.94, -0.2), (1.0, -0.02), (1.04, 0.2), (1.08, 0.38), (1.2, 0.5), (1.34, 0.46), (1.45, 0.2), (1.38, -0.3), (1.3, -0.6), (0.9, -1.0), (0, -1.0)]
        hm = np.maximum(hm, K.poly_mask(h, w, [P(s * u, v) for u, v in edge], 2.5, smooth=3))
    cxp, cyp = P(0, -0.7)
    z = K.volume(hm, 16, size=24) + K.fold_field(h, w, K.fan_paths(rng, (cxp, cyp), 20, -30, 210, 260, sway=18), rng, ridge=9, crease=0, amp=0.8, fine=0.1) * hm
    under = K.shade_height(z, hm, *ramp, warm=0.3, shadow=0.2, ao=0.3, k=1.1) * pool(h, w, 290, 400, 420, 0.5)
    K.drop_shadow(c, hm, 0, 0, 5, 0.5, receiver=info.mask)
    c.over(under, hm)

    def field(x, y):         # hair flows from the parting outward and down, then hangs
        s = np.clip((x - cxp) / (1.0 * R), -1.6, 1.6)
        t = np.clip((y - cyp) / (1.2 * HH), 0, 1.2)
        dx = s * 1.0 * (1 - t) * 0.9
        dy = 0.45 + 0.9 * t
        return dx, dy + 0 * dx
    ys, xs = np.nonzero(hm > 0.55)
    roots = np.stack([xs, ys], 1).astype(float)[rng.choice(len(ys), 3600, replace=False)]
    st = K.flow_strands(rng, roots, field, steps=16, step_px=6, length=(0.5, 1.0), wobble=(0.25, 46.0), stop=K.blur(hm, 5), stop_thresh=(0.05, 0.4))
    yy_, xx_ = np.mgrid[0:h, 0:w].astype(F32)
    lit_hair = np.clip(K.noise(h, w, 14, 40, rng) * 0.8 - 0.55 * (xx_ - cxp) / (1.3 * R) - 0.3 * (yy_ - cyp) / HH, -1, 1)   # lit from the upper left
    K.draw_strands(c, st, under, width=(1.0, 2.0), alpha=(0.6, 1.0), jitter=14, seed=3, clump=lit_hair)
    K.draw_strands(c, [q for q in st if rng.random() < 0.22], "#d68a4a", width=(0.9, 1.4), alpha=(0.4, 0.8), jitter=8, seed=4)
    K.draw_strands(c, [q for q in st if rng.random() < 0.14], "#2a1208", width=(0.9, 1.5), alpha=(0.4, 0.8), jitter=4, seed=5)

    # --- the mob cap: a puffed dome behind a ruffled frill that frames the face
    centre = [(-1.3, 0.34), (-1.42, -0.15), (-1.26, -0.55), (-0.72, -0.76), (0, -0.82), (0.72, -0.76), (1.26, -0.55), (1.42, -0.15), (1.3, 0.34)]
    outer = [(1.52, 0.2), (1.64, -0.6), (1.5, -1.3), (0.9, -1.78), (-0.2, -1.9), (-1.05, -1.78), (-1.55, -1.2), (-1.66, -0.6), (-1.54, 0.2)]
    cm = K.poly_mask(h, w, [P(u, v) for u, v in centre + outer], 2.0, smooth=3)
    K.drop_shadow(c, cm, 4, 16, 14, 0.7)
    cen = np.array([P(u, v) for u, v in K.chaikin(np.array(centre), 3, closed=False)])
    seg = np.hypot(*np.diff(cen, axis=0).T)
    cum = np.concatenate([[0], np.cumsum(seg)])
    cap_c = np.array(P(0, 0.1))        # folds and ruffles point away from the face
    rp, gp = [], []
    for t in np.cumsum(rng.uniform(11, 21, 40)) + 4:
        if t > cum[-1] - 8:
            break          # a ruffle ridge every 16 px across the band; gathers rise from the band over the dome
        i = min(max(int(np.searchsorted(cum, t)), 1), len(cen) - 1)
        p0, tg = cen[i], cen[i] - cen[i - 1]
        tg = tg / (np.linalg.norm(tg) + 1e-6)
        nrm = np.array([tg[1], -tg[0]])
        if np.dot(nrm, p0 - cap_c) < 0:
            nrm = -nrm
        rp.append(np.array([p0 - nrm * 12, p0, p0 + nrm * 22]) + rng.normal(0, 1.4, (3, 2)))
    for t in np.arange(20, cum[-1] - 20, 30.0):
        i = min(max(int(np.searchsorted(cum, t)), 1), len(cen) - 1)
        p0, tg = cen[i], cen[i] - cen[i - 1]
        tg = tg / (np.linalg.norm(tg) + 1e-6)
        nrm = np.array([tg[1], -tg[0]])
        if np.dot(nrm, p0 - cap_c) < 0:
            nrm = -nrm
        ph, ln = rng.uniform(0, 6.3), rng.uniform(120, 210)
        gp.append(np.array([p0 + nrm * (24 + ln * k) + tg * 9 * k * np.sin(ph + 3 * k) for k in np.linspace(0, 1, 10)]))
    frill = K.line_mask(h, w, [tuple(q) for q in cen], 52, 5, smooth=0) * cm
    zc = K.inflate(cm, 48, 0.65) * 58 + K.inflate(cm, 14, 0.6) * 14 + frill * 20
    zc += (K.fold_field(h, w, gp, rng, ridge=19, crease=0, amp=0.7, fine=0.1) + 10 * K.noise(h, w, 60, 60, rng)) * cm * (1 - frill)
    zc += K.fold_field(h, w, rp, rng, ridge=8.5, crease=0, amp=1.7, fine=0) * frill
    pal = ("#86705f", "#ecdfcc", "#fffcf4", "#ffffff")
    col = K.cloth(zc, "silk", pal, seed=15, amp=1.6, sheen=0.1, shadow=0.45) * (0.66 + 0.4 * pool(h, w, 290, 230, 380, 0.5))
    c.over(col, cm)
    c.keep_add(frill, 0.55)
    # a rose ribbon round the base of the dome, tied in a bow at the right
    band = [P(u, v) for u, v in [(-1.58, -0.98), (-0.8, -1.1), (0, -1.13), (0.8, -1.1), (1.58, -0.96)]]
    bm = K.line_mask(h, w, band, 22, 4, smooth=2) * cm
    bx, by = P(0.9, -1.1)
    bow = np.zeros((h, w), F32)
    for sgn in (-1, 1):
        bow = np.maximum(bow, K.ell_mask(h, w, bx + sgn * 36, by - 2 + sgn * 9, 34, 16, 2.0, rot=sgn * 24))
    bow = np.maximum(bow, K.ell_mask(h, w, bx, by, 11, 11, 1.5))
    rm = np.maximum(bm, bow)
    zr = K.inflate(rm, 6, 0.7) * 10 + K.inflate(bow, 10, 0.7) * 8
    rc = K.cloth(zr, "silk", ("#40121c", "#b44656", "#f2a0a0", "#ffe2d8"), seed=16, sheen=0.4, shadow=0.35) * (0.7 + 0.3 * pool(h, w, 290, 230, 380, 0.5))
    K.drop_shadow(c, bow, 3, 6, 4, 0.5)
    c.over(rc, rm)
    rim_light(c, cm, 14, 0.5)
    return hm, cm


def paint_raw():
    t0 = time.time()
    rng = np.random.default_rng(23)
    c = K.Canvas(W_M, H_M)
    h, w = c.h, c.w
    c.rgb = backdrop(h, w, rng)
    body(c, rng)
    kerchief(c, rng)
    info = K.paint_head(c, CX, CY, R, H=HH, age=0.05, jaw=0.9, nose=0.75, lips=0.3, brow=0.3, cheeks=1.0, chin=0.6, skin=K.SKIN["rosy"], blush=0.85, tilt=-5, smile=1.0, eye_size=1.2, seed=6)
    soften_face(c, info)
    nose_and_forehead(c, info)
    face_details(c, info, rng)
    c.keep_add(K.blur(info.mask, 8) * 0.5)           # skin stays smooth: the oil pass must not break it into mosaic patches
    rim_light(c, info.mask, 14, 0.55)
    K.drop_shadow(c, info.mask, 6, 30, 18, 0.75, receiver=np.ones((h, w), F32))
    hair_and_cap(c, info, rng)
    return c, info, time.time() - t0


def paint():
    c, info, _ = paint_raw()
    rgb = K.oil_pass(c.rgb, keep=c.keep, seed=24)
    return K.finish(rgb, seed=34, crack=0.5)


if __name__ == "__main__":
    out = Path("/tmp/claude-0/scratch/portraits")
    out.mkdir(parents=True, exist_ok=True)
    from PIL import Image
    t = time.time()
    c, info, tr = paint_raw()
    Image.fromarray(np.clip(c.rgb, 0, 255).astype(np.uint8)).save(out / "cook_raw.png")
    img = K.finish(K.oil_pass(c.rgb, keep=c.keep, seed=24), seed=34, crack=0.5)
    K.save_preview(img, out / "cook.jpg")
    print("raw", round(tr, 1), "s; total", round(time.time() - t, 1), "s", img.size)
