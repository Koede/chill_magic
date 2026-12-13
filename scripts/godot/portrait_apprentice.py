"""The young apprentice, asleep: auburn hair with a fringe and a long braid over one shoulder, a green dress with a white collar,
a tiny sleeping wren on her shoulder, a green garden glowing behind her. Built with portrait_kit (+ portrait_apprentice_face and
portrait_apprentice_wren, which hold her face and the bird so no file grows too long).

    python scripts/godot/portrait_apprentice.py      writes /tmp/claude-0/scratch/portraits/apprentice.jpg (preview)
paint() returns the finished PIL image at the apprentice's canvas size (0.72 x 1.02 m at 760 px/m = 547 x 775).

Everything is drawn at 2x (S) and averaged down before the oil pass, so lashes, lips and feathers stay fine at the final size.
All coordinates below are in final-size pixels (547 x 775) and go through sp() / S.
"""
import sys
import time
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import portrait_kit as K
from portrait_kit import F32
import portrait_apprentice_face as AF
import portrait_apprentice_wren as AW

W_M, H_M = 0.72, 1.02
S = 2                                   # working scale
CX, CY, R, HH = 262, 354, 89, 124      # the face: centre, half width, half height (final px)
TILT = 8.0                              # she leans toward the wren, a few degrees clockwise
SKIN = AF.SKIN


def sp(pts):
    return [(x * S, y * S) for x, y in pts]


def pool(h, w, cx, cy, r, floor=0.3):
    """Light falls off from the face: a soft pool of window light, the rest of the picture sinks into shadow."""
    yy, xx = np.mgrid[0:h, 0:w].astype(F32)
    d = np.hypot((xx - cx * S) / (r * S), (yy - cy * S) / (r * S * 1.1))
    return (floor + (1.08 - floor) * np.exp(-d ** 2 * 0.55))[..., None]


# ------------------------------------------------------------------------------------------------------------ garden
def leaf_layer(h, w, rng, n, box, size, hue, glowmap):
    """Painted leaves (two tones and a rib), returned as colour + alpha; lit by the garden glow where the glow is strong."""
    im, al = Image.new("RGB", (w, h), (0, 0, 0)), Image.new("L", (w, h), 0)
    d, da = ImageDraw.Draw(im), ImageDraw.Draw(al)
    for _ in range(n):
        x, y = rng.uniform(box[0], box[2]) * w, rng.uniform(box[1], box[3]) * h
        L = size * rng.uniform(0.7, 1.4)
        wd = L * rng.uniform(0.26, 0.38)
        a = rng.uniform(0, 6.283)
        t = np.linspace(0, 1, 12)
        half = wd * np.sin(np.pi * t) ** 0.75 * (1 - 0.25 * t)
        ax = np.array([np.cos(a), np.sin(a)])
        nx = np.array([-ax[1], ax[0]])
        base = np.array([x, y])[None] + ax[None] * (t[:, None] * L - L / 2)
        top, bot = base + nx[None] * half[:, None], base - nx[None] * half[:, None]
        g = glowmap[int(np.clip(y, 0, h - 1)), int(np.clip(x, 0, w - 1))]
        base_c = np.array(hue, F32) * rng.uniform(0.55, 1.1)
        lit, shade = base_c * (0.7 + 0.9 * g), base_c * (0.38 + 0.5 * g)
        if nx[0] + nx[1] >= 0:       # the half facing the upper left is the lit half
            lit, shade = shade, lit
        cl = lambda v: tuple(int(np.clip(q, 0, 255)) for q in v)
        d.polygon([tuple(p) for p in top] + [tuple(base[-1])] + [tuple(base[0])], fill=cl(lit))
        d.polygon([tuple(p) for p in bot] + [tuple(base[-1])] + [tuple(base[0])], fill=cl(shade))
        d.line([tuple(p) for p in base], fill=cl(base_c * (0.9 + 0.9 * g)), width=max(1, int(S * 0.8)))
        da.polygon([tuple(p) for p in top] + [tuple(p) for p in bot[::-1]], fill=255)
    return np.asarray(im, F32), np.asarray(al, F32) / 255


def garden(c, rng):
    """A walled garden at dusk: a green-gold glow behind the girl, foliage in out-of-focus layers, bokeh, a few blossoms and motes."""
    h, w = c.h, c.w
    c.rgb = K.background(h, w, "#030603", "#0f180c", glow=(0.58, 0.3, 0.5, "#8fb054", 0.9), seed=4)
    yy, xx = np.mgrid[0:h, 0:w].astype(F32)
    glow = np.exp(-(((xx / w - 0.6) / 0.5) ** 2 + ((yy / h - 0.3) / 0.38) ** 2))
    for n, box, size, hue, sig, k in (
            (46, (0.1, 0.0, 1.0, 0.55), 80 * S, (120, 160, 70), 9 * S, 0.55),         # far foliage, a soft haze of leaves
            (40, (0.0, 0.0, 1.0, 0.8), 54 * S, (80, 130, 56), 3.2 * S, 0.5),          # mid
            (16, (-0.06, -0.06, 0.3, 0.5), 110 * S, (40, 74, 36), 4.5 * S, 0.95),     # near leaves at the corners, dark
            (16, (0.74, -0.06, 1.06, 0.45), 104 * S, (40, 74, 36), 4.5 * S, 0.95),
            (14, (-0.06, 0.66, 0.2, 1.0), 96 * S, (34, 62, 30), 4.5 * S, 0.95)):
        col, al = leaf_layer(h, w, rng, n, box, size, hue, glow)
        col, al = K.blur(col, sig), K.blur(al, sig)
        a = np.clip(al * 1.3, 0, 1)[..., None] * k
        c.rgb = c.rgb * (1 - a) + col * a
    # bokeh: soft discs of sun through leaves, and a few motes
    bk = np.zeros((h, w), F32)
    im = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(im)
    for _ in range(46):
        x, y = rng.normal(0.62, 0.22) * w, rng.normal(0.26, 0.17) * h
        r = rng.uniform(5, 15) * S
        d.ellipse([x - r, y - r, x + r, y + r], fill=int(rng.uniform(40, 120)))
    bk = K.blur(np.asarray(im, F32) / 255, 1.5 * S)
    c.rgb = c.rgb + bk[..., None] * np.array([150, 170, 70], F32) * 0.55 * (0.4 + glow)[..., None]
    mo = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(mo)
    for _ in range(70):
        x, y = rng.uniform(0.05, 0.95) * w, rng.uniform(0.04, 0.75) * h
        r = rng.uniform(0.8, 2.0) * S / 2
        d.ellipse([x - r, y - r, x + r, y + r], fill=int(rng.uniform(150, 255)))
    m = np.asarray(mo, F32) / 255
    c.rgb = c.rgb + (K.blur(m, 2.2 * S) * 2.0 + K.blur(m, 0.6))[..., None] * np.array([210, 220, 120], F32) * 0.6
    c.rgb = c.rgb * (0.92 + 0.12 * K.noise(h, w, 60, 60, rng))[..., None]
    vig = 0.22 + 0.95 * np.exp(-(((xx / w - 0.55) / 0.52) ** 2 + ((yy / h - 0.34) / 0.5) ** 2))       # chiaroscuro: the corners sink into the dark
    c.rgb = c.rgb * vig[..., None]


# -------------------------------------------------------------------------------------------------------------- body
def mirror(pts, cx=262):
    return [(2 * cx - x, y) for x, y in pts[::-1]]


def body(c, rng):
    """Green wool dress on sloping shoulders, a neck, and the white linen collar; returns (dress mask, neck mask, collar mask)."""
    h, w = c.h, c.w
    lit = pool(h, w, 230, 520, 380, 0.4)
    dress = sp([(-20, 790), (-20, 612), (14, 576), (70, 546), (140, 524), (200, 510), (262, 504), (324, 510), (384, 524), (454, 546), (510, 576), (560, 616), (565, 790)])
    gm = K.poly_mask(h, w, dress, 2.0, smooth=2)
    paths = (K.fan_paths(rng, (140 * S, 560 * S), 5, 60, 120, 120 * S, sway=7 * S) + K.fan_paths(rng, (420 * S, 560 * S), 5, 60, 120, 120 * S, sway=7 * S)
             + K.row_paths(rng, 5, 60 * S, 500 * S, 650 * S, 790 * S, sway=9 * S, fan=0.2, cx=262 * S))
    zg = K.fold_field(h, w, paths, rng, ridge=30 * S, crease=0, amp=1.0, fine=0.3) + K.inflate(gm, 50 * S, 0.7) * 30 * S
    pal = ("#06120a", "#235236", "#5f9660", "#a2cc90")
    c.over(K.cloth(zg, "wool", pal, seed=3, amp=1.0, sheen=0.3, shadow=0.3) * lit, gm)
    for sx in (-1, 1):       # armhole seams with a thread of lighter piping, where the sleeve is set into the bodice
        seam = [(262 + sx * 158, 548), (262 + sx * 176, 600), (262 + sx * 186, 660), (262 + sx * 180, 740)]
        sm_ = K.line_mask(h, w, [(x * S, y * S) for x, y in seam], 2 * S, 0.9 * S, smooth=3)
        c.rgb = c.rgb * (1 - 0.35 * sm_[..., None]) + np.array([150, 200, 130], F32) * 0.22 * (sm_ * lit[..., 0])[..., None]
    # neck: a soft cylinder in shade under the chin and on the far side
    nx, top, bot, nw = 266, 424, 560, 50
    nm = K.poly_mask(h, w, sp([(nx - nw, top), (nx + nw, top), (nx + nw + 6, 490), (nx + nw + 40, 524), (nx + nw + 40, bot), (nx - nw - 40, bot), (nx - nw - 40, 524), (nx - nw - 6, 490)]), 2.0, smooth=3)
    yy, xx = np.mgrid[0:h, 0:w].astype(F32)
    zn = np.sqrt(np.clip(1 - ((xx - nx * S) / ((nw + 10) * S)) ** 2, 0, 1)) * 60 * S * nm
    sk = [K.hx(q) for q in SKIN]
    ncol = K.shade_height(zn, nm, sk[0] * 0.8, sk[1] * 0.97, sk[2], warm=0.7, shadow=0.0, ao=0.0, k=1.1, wrap=0.45)
    under = 0.3 + 0.7 * K.smoothstep((top + 30) * S, (top + 110) * S, yy)        # the chin shades the top of the neck
    ncol = ncol * under[..., None] * np.array([0.92, 0.86, 0.84], F32)
    c.over(ncol * lit, nm)
    for x0, x1, k in ((222, 238, 0.16), (306, 292, 0.22)):      # the slope of the neck muscles, softly
        ml = K.line_mask(h, w, [(x0 * S, 452 * S), (x1 * S, 520 * S)], 9 * S, 5 * S) * nm
        c.rgb = c.rgb * (1 - k * ml)[..., None] + np.array([120, 50, 44], F32) * (k * 0.4 * ml)[..., None]
    c.rgb = c.rgb * (1 - 0.3 * K.ell_mask(h, w, 264 * S, 548 * S, 20 * S, 9 * S, 5 * S) * nm)[..., None]      # the hollow of the throat
    # collar: two rounded linen lobes (Peter Pan) with a scalloped lace edge, lying on the shoulders and meeting in front
    lobe = [(214, 498), (172, 504), (124, 522), (96, 552), (94, 586), (116, 616), (158, 632), (206, 628), (244, 608), (262, 580), (248, 548), (232, 520)]
    cm = np.zeros((h, w), F32)
    sc_im = Image.new("L", (w, h), 0)
    dr = ImageDraw.Draw(sc_im)
    for pts in (lobe, mirror(lobe)):
        cm = np.maximum(cm, K.poly_mask(h, w, sp(pts), 1.6, smooth=3))
        ol = K.chaikin(np.array(pts, float), 3, True) * S
        dist = np.hypot(ol[:, 0] - 262 * S, ol[:, 1] - 505 * S)
        outer = np.nonzero(dist > 86 * S)[0]
        cen = np.array([np.mean([p[0] for p in pts]), np.mean([p[1] for p in pts])]) * S
        acc = 0.0
        for i in outer[:-1]:
            seg = ol[i + 1] - ol[i]
            acc += np.hypot(*seg)
            if acc > 6.5 * S:
                acc = 0.0
                out = ol[i] - cen
                out = out / np.hypot(*out)
                q = ol[i] + out * 1.5 * S
                dr.ellipse([q[0] - 4.2 * S, q[1] - 4.2 * S, q[0] + 4.2 * S, q[1] + 4.2 * S], fill=255)
    scal = K.blur(np.asarray(sc_im, F32) / 255, 0.8)
    cm = np.maximum(cm, scal)
    cp = (K.fan_paths(rng, (262 * S, 520 * S), 6, 40, 140, 90 * S, sway=4 * S) + K.fan_paths(rng, (130 * S, 540 * S), 3, 30, 80, 50 * S, sway=3 * S)
          + K.fan_paths(rng, (394 * S, 540 * S), 3, 100, 150, 50 * S, sway=3 * S))
    zc = K.fold_field(h, w, cp, rng, ridge=9 * S, crease=2 * S, amp=0.4, fine=0.5) * cm + K.inflate(cm, 16 * S, 0.7) * 9 * S + scal * 1.5 * S
    K.drop_shadow(c, cm, 2 * S, 5 * S, 5 * S, 0.7, receiver=gm)
    K.drop_shadow(c, cm, 0, 4 * S, 4 * S, 0.6, receiver=nm)
    lin = ("#968a84", "#eee4d2", "#fffbf2", "#ffffff")
    cc = K.cloth(zc, "linen", lin, seed=8, amp=1.0, sheen=0.3, shadow=0.3) * (0.66 + 0.34 * lit / lit.max())
    eye = np.zeros((h, w), F32)         # eyelets: a row of tiny holes just inside the scalloped edge
    ed = Image.new("L", (w, h), 0)
    dd = ImageDraw.Draw(ed)
    for pts in (lobe, mirror(lobe)):
        ol = K.chaikin(np.array(pts, float), 3, True) * S
        dist = np.hypot(ol[:, 0] - 262 * S, ol[:, 1] - 505 * S)
        cen = np.array([np.mean([p[0] for p in pts]), np.mean([p[1] for p in pts])]) * S
        acc = 0.0
        for i in np.nonzero(dist > 92 * S)[0][:-1]:
            acc += np.hypot(*(ol[i + 1] - ol[i]))
            if acc > 13 * S:
                acc = 0.0
                inn = cen - ol[i]
                q = ol[i] + inn / np.hypot(*inn) * 8 * S
                dd.ellipse([q[0] - 1.6 * S, q[1] - 1.1 * S, q[0] + 1.6 * S, q[1] + 1.1 * S], fill=255)
    eye = K.blur(np.asarray(ed, F32) / 255, 0.6)
    cc = cc * (1 - 0.35 * eye[..., None]) + np.array([90, 100, 80], F32) * 0.35 * eye[..., None]
    c.over(cc, cm)
    c.keep_add(eye, 0.6)
    for by in (606, 646, 686):             # three pearl buttons down the front of the bodice
        bm = K.ell_mask(h, w, 262 * S, by * S, 5 * S, 5 * S, 0.8)
        K.drop_shadow(c, bm, 1 * S, 2 * S, 2 * S, 0.7)
        zb = K.inflate(bm, 3 * S, 0.6) * 6 * S
        c.over(K.shade_height(zb, bm, "#8a8478", "#e8e0d0", "#ffffff", warm=0, shadow=0, ao=0, k=1.5, spec=0.5) * lit, bm)
    return gm, nm, cm


# -------------------------------------------------------------------------------------------------------------- hair
HAIR_RAMP = ("#4a1c10", "#85381a", "#d27c3a")


def head_uv(x, y, tilt=TILT):
    """Pixel (2x) -> head coordinates (u across in R, v down in H), undoing the tilt, so hair flow follows the leaning head."""
    t = np.radians(tilt)
    dx, dy = x - CX * S, y - CY * S
    rx, ry = dx * np.cos(t) + dy * np.sin(t), -dx * np.sin(t) + dy * np.cos(t)
    return rx / (R * S), ry / (HH * S)


def hair_dir(x, y, part=(-0.45, -1.3)):
    """Hair flow: swept out from the parting over the dome (carried to the right across the fringe), then straight down past the temples."""
    u, v = head_uv(x, y)
    du, dv = (u - part[0]) * 1.5 + 0.4 * K.smoothstep(-1.2, -0.4, v), (v - part[1]) * 0.55 + 0.45
    side = np.clip(K.smoothstep(0.8, 1.2, np.abs(u)) + K.smoothstep(-0.1, 0.5, v) * 0.7, 0, 1)
    dx = (1 - side) * du + side * (-np.sign(u) * (0.1 + 0.5 * K.smoothstep(0.2, 0.9, v)) + 0.06 * np.sin(y / 30.0 / S * 2))
    dy = (1 - side) * dv + side * 1.0
    t = np.radians(TILT)
    return dx * np.cos(t) - dy * np.sin(t), dx * np.sin(t) + dy * np.cos(t)


def make_locks(rng, mask, n, field, steps=26, step_px=9.0, lo=0.6):
    """Long centre lines of hair locks, grown from random roots inside the mask along the flow."""
    ys, xs = np.nonzero(mask > 0.6)
    roots = np.stack([xs, ys], 1).astype(float)[rng.choice(len(ys), n, replace=False)]
    roots[:, 1] -= rng.uniform(0, 40 * S, n)
    ls = K.flow_strands(rng, roots, field, steps=steps, step_px=step_px * S / 2, length=(lo, 1.0), wobble=(0.06, 80.0 * S), stop=K.blur(mask, 6 * S), stop_thresh=(0.05, 0.3))
    return [np.asarray(q) for q in ls if len(q) > 5]


def hair_mass(c, mask, rng, ramp, n_strands, n_locks, size=60, sigma=22, shadow_to=None, seed=0, width=(0.9, 2.0), dark=0.12, spec=0.35,
              field=hair_dir, steps=24, step_px=6.0, ridge=9, amp=2.0, hi_col="#f0a860", base=None, ao=0.5, shadow=0.35):
    """One lit mass of hair: locks (ridged ribbons that catch the light), a shaded underpainting, then thousands of strands.
    Returns (under, strands)."""
    h, w = c.h, c.w
    locks = make_locks(rng, mask, n_locks, field)
    z = (K.volume(mask, sigma * S, size=size * S) if base is None else base) + K.fold_field(h, w, locks, rng, ridge=ridge * S, crease=0, amp=amp, fine=0.0) * mask
    under = K.shade_height(z, mask, *ramp, warm=0.3, shadow=shadow, ao=ao, k=1.3, ao_r=10 * S, spec=spec)
    if shadow_to is not None:
        K.drop_shadow(c, mask, 1 * S, 3 * S, 9 * S, 0.5, receiver=shadow_to)
    c.over(under, mask)
    ys, xs = np.nonzero(mask > 0.55)
    roots = np.stack([xs, ys], 1).astype(float)[rng.choice(len(ys), min(n_strands, len(ys)), replace=False)]
    roots[:, 1] -= rng.uniform(0, 30 * S, len(roots))
    st = K.flow_strands(rng, roots, field, steps=steps, step_px=step_px * S / 2, length=(0.5, 1.0), wobble=(0.08, 60.0 * S), stop=K.blur(mask, 5 * S), stop_thresh=(0.05, 0.5))
    clump = K.noise(h, w, 10 * S, 36 * S, rng)
    K.draw_strands(c, st, under, width=(width[0] * S, width[1] * S), alpha=(0.5, 0.95), jitter=10, seed=seed + 1, clump=clump)
    K.draw_strands(c, [q for q in st if rng.random() < dark], under, width=(0.8 * S, 1.3 * S), alpha=(0.4, 0.8), jitter=5, lighten=-0.14, seed=seed + 2)
    hl = np.clip(K.blur(under @ np.array([0.3, 0.59, 0.11], F32), 2 * S) - 150, 0, 255) / 105      # strands only where the underpainting is lit
    hi = [q for q in st if hl[int(np.clip(q[0, 1], 0, h - 1)), int(np.clip(q[0, 0], 0, w - 1))] > rng.uniform(0.2, 0.9)]
    K.draw_strands(c, hi, hi_col, width=(0.7 * S, 1.3 * S), alpha=(0.25, 0.55), jitter=10, seed=seed + 3)
    return under, st


def back_hair(c, rng):
    """The hair behind her neck and shoulders: dark, falling out of sight under the dress."""
    h, w = c.h, c.w
    bm = K.poly_mask(h, w, sp([(176, 320), (168, 400), (170, 520), (180, 600), (262, 600), (350, 600), (358, 520), (356, 400), (348, 320)]), 3 * S, smooth=2)
    ramp = ("#0e0404", "#3c1a0e", "#7a3e1e")
    hair_mass(c, bm, rng, ramp, 3000, 14, size=50, sigma=40, seed=40, spec=0.1, field=lambda x, y: (0.05 * np.sin(y / 60.0) - 0.03 * (x - CX * S) / (R * S), np.ones_like(x)), steps=16, step_px=14)
    return bm


def front_hair(c, face, rng):
    """Auburn hair with a side-swept fringe: locks radiate from the parting, frame the face and tuck behind the ears."""
    h, w = c.h, c.w
    P = face.pt
    outer = [(-0.98, 0.95), (-1.14, 0.7), (-1.27, 0.35), (-1.31, -0.05), (-1.28, -0.5), (-1.14, -0.88), (-0.82, -1.17), (-0.4, -1.33), (0.1, -1.37), (0.62, -1.28), (1.0, -1.06), (1.24, -0.7), (1.31, -0.2), (1.27, 0.25), (1.15, 0.6), (1.0, 0.9)]
    window = [(-0.985, 0.8), (-1.0, 0.35), (-0.97, -0.08), (-0.92, -0.3), (-0.78, -0.47), (-0.5, -0.6), (-0.25, -0.63), (0.05, -0.59), (0.35, -0.5), (0.62, -0.4), (0.83, -0.27), (0.95, -0.1), (0.99, 0.3), (0.985, 0.8), (1.1, 1.3), (0, 1.5), (-1.1, 1.3)]
    om = K.poly_mask(h, w, [P(u, v) for u, v in outer], 3 * S, smooth=3)
    wm = K.poly_mask(h, w, [P(u, v) for u, v in window], 2.2 * S, smooth=3)
    hm = om * (1 - wm)
    xx, yy = np.mgrid[0:h, 0:w].astype(F32)[::-1]
    u, v = head_uv(xx, yy)
    dome = 1.0 * R * S * np.sqrt(np.clip(1 - (u / 1.34) ** 2 - ((v + 0.05) / 1.5) ** 2, 0, 1))       # the head under the hair: a round dome
    under, st = hair_mass(c, hm, rng, HAIR_RAMP, 9000, 80, shadow_to=face.mask, seed=50, ridge=7, amp=0.6, base=dome, ao=0.15, shadow=0.0, spec=0.3)
    # wisps of the fringe falling past the hairline onto the forehead, and a few flyaways at the crown
    eu, ev = head_uv(xx, yy)
    edge = np.nonzero((K.blur(hm, 5 * S) > 0.25) & (hm < 0.6) & (face.mask > 0.5) & (ev < 0.2))
    k = rng.choice(len(edge[0]), 380, replace=False)
    wr = np.stack([edge[1][k], edge[0][k]], 1).astype(float)
    wp = K.flow_strands(rng, wr, hair_dir, steps=5, step_px=4 * S, length=(0.4, 1.0), wobble=(0.2, 50.0 * S))
    K.draw_strands(c, wp, under, width=(0.8 * S, 1.5 * S), alpha=(0.5, 0.9), jitter=12, seed=61)
    top = np.nonzero((K.blur(om, 6 * S) > 0.2) & (om < 0.4) & (ev < -0.2))
    k = rng.choice(len(top[0]), 220, replace=False)
    fr = np.stack([top[1][k], top[0][k]], 1).astype(float)
    fl = K.flow_strands(rng, fr, lambda x, y: (np.sin(y / 40.0 / S) * 0.5 + 0.8 * np.sign(x - CX * S) * 0.5, -np.ones_like(x) * 0.4), steps=8, step_px=4 * S, length=(0.5, 1.0), wobble=(0.3, 40.0 * S))
    K.draw_strands(c, fl, "#c87c44", width=(0.5 * S, 0.9 * S), alpha=(0.3, 0.6), jitter=14, seed=62)
    # a few loose tendrils curling down in front of the ears: they break up the outline of the hair
    tr = []
    for sg in (-1, 1):
        for k in range(7):
            tr.append(P(sg * rng.uniform(0.96, 1.08), rng.uniform(-0.15, 0.15)))
    tr = np.array(tr, float)

    def tfield(x, y):
        u_, v_ = head_uv(x, y)
        dx, dy = -np.sign(u_) * (0.25 + 0.6 * np.sin(v_ * 7.0 + u_ * 3.0) ** 2) * 0.6, 1.0 + 0 * x
        t_ = np.radians(TILT)
        return dx * np.cos(t_) - dy * np.sin(t_), dx * np.sin(t_) + dy * np.cos(t_)
    tl = K.flow_strands(rng, tr, tfield, steps=16, step_px=5 * S, length=(0.55, 1.0), wobble=(0.12, 70.0 * S))
    K.draw_strands(c, tl, "#a84e26", width=(1.0 * S, 1.7 * S), alpha=(0.7, 1.0), jitter=14, seed=63, taper=0.15)
    K.draw_strands(c, [q for q in tl if rng.random() < 0.5], "#e49a56", width=(0.5 * S, 0.9 * S), alpha=(0.4, 0.8), jitter=10, seed=64, taper=0.2)
    return hm


def braid(c, rng):
    """A long plait over her left shoulder (the viewer's left): overlapping lobes lean alternately left and right, each lit as a
    rounded lock, with strands along each lobe, a rust ribbon and a little tuft at the end."""
    h, w = c.h, c.w
    cl = K.chaikin(np.array([(178, 444), (162, 490), (151, 540), (158, 596), (176, 654), (192, 706)], float) * S, 3, closed=False)
    seg = np.hypot(*np.diff(cl, axis=0).T)
    cum = np.r_[0, np.cumsum(seg)]
    total = cum[-1]
    n = 15
    z = np.zeros((h, w), F32)
    dxm, dym = np.zeros((h, w), F32), np.zeros((h, w), F32)
    full = np.zeros((h, w), F32)
    for i in range(n):
        t = (i + 0.5) / n
        d = t * total
        pos = np.array([np.interp(d, cum, cl[:, 0]), np.interp(d, cum, cl[:, 1])])
        tg = np.array([np.interp(d + 6, cum, cl[:, 0]) - np.interp(d - 6, cum, cl[:, 0]), np.interp(d + 6, cum, cl[:, 1]) - np.interp(d - 6, cum, cl[:, 1])])
        tg = tg / np.hypot(*tg)
        nr = np.array([-tg[1], tg[0]])
        wd = (21 - 6 * t) * S
        sg = 1 if i % 2 == 0 else -1
        ctr = pos + nr * sg * wd * 0.3
        ang = np.arctan2(tg[1], tg[0]) + sg * np.radians(34)
        m = K.ell_mask(h, w, ctr[0], ctr[1], total / n * 0.95, wd * 0.78, 1.0 * S, rot=np.degrees(ang))
        dome = K.inflate(m, wd * 0.7, 0.6) * wd * 1.2
        mm = np.clip(m * 1.6 - 0.2, 0, 1)
        z = z * (1 - mm) + (dome + i * 0.6 * S) * mm
        dxm, dym = dxm * (1 - mm) + np.cos(ang) * mm, dym * (1 - mm) + np.sin(ang) * mm
        full = np.maximum(full, m)
    # the tuft of loose hair below the ribbon
    tip = cl[-1]
    tm = K.poly_mask(h, w, [tuple(tip + (-12 * S, -4 * S)), tuple(tip + (12 * S, -4 * S)), tuple(tip + (17 * S, 26 * S)), tuple(tip + (0, 38 * S)), tuple(tip + (-17 * S, 26 * S))], 2 * S, smooth=2)
    zt = K.inflate(tm, 8 * S, 0.7) * 10 * S
    z = np.maximum(z, zt)
    dxm, dym = dxm * (1 - tm) + 0.1 * tm, dym * (1 - tm) + 1.0 * tm
    bm = np.maximum(full, tm)
    ramp = ("#240b08", "#7a3518", "#d0773a")
    under = K.shade_height(z, bm, *ramp, warm=0.3, shadow=0.3, ao=0.7, k=1.4, ao_r=6 * S, spec=0.3)
    lit = pool(h, w, 200, 520, 330, 0.5)
    K.drop_shadow(c, bm, 3 * S, 6 * S, 6 * S, 0.7)
    c.over(under * lit, bm)

    def field(x, y):
        xi, yi = np.clip(x.astype(int), 0, w - 1), np.clip(y.astype(int), 0, h - 1)
        return dxm[yi, xi], dym[yi, xi]
    ys, xs = np.nonzero(bm > 0.5)
    roots = np.stack([xs, ys], 1).astype(float)[rng.choice(len(ys), 2600, replace=False)]
    st = K.flow_strands(rng, roots, field, steps=7, step_px=4 * S / 2 * 2, length=(0.4, 1.0), wobble=(0.07, 40.0 * S), stop=K.blur(bm, 3 * S), stop_thresh=(0.05, 0.4))
    K.draw_strands(c, st, under * lit, width=(0.7 * S, 1.3 * S), alpha=(0.5, 0.9), jitter=10, seed=70)
    K.draw_strands(c, [q for q in st if rng.random() < 0.18], "#f0a860", width=(0.6 * S, 1.1 * S), alpha=(0.2, 0.5), jitter=8, seed=71)
    # ribbon: a small rust-red silk bow tied round the end of the plait
    by = np.array([tip[0], tip[1] - 2 * S])
    rb = np.zeros((h, w), F32)
    for dx, rot in ((-1, 28), (1, -28)):
        rb = np.maximum(rb, K.ell_mask(h, w, by[0] + dx * 12 * S, by[1] + 2 * S, 12 * S, 6 * S, 1.0 * S, rot=rot * dx))
    rb = np.maximum(rb, K.ell_mask(h, w, by[0], by[1], 6 * S, 7 * S, 1.0 * S))
    rb = np.maximum(rb, K.poly_mask(h, w, [tuple(by + (-4 * S, 3 * S)), tuple(by + (0, 3 * S)), tuple(by + (-6 * S, 22 * S)), tuple(by + (-11 * S, 20 * S))], 1 * S))
    zr = K.inflate(rb, 5 * S, 0.7) * 8 * S + K.noise(h, w, 8 * S, 8 * S, rng) * 1.2 * S
    K.drop_shadow(c, rb, 2 * S, 3 * S, 3 * S, 0.6)
    c.over(K.cloth(zr, "silk", ("#2a0808", "#9a3424", "#e0684a", "#ffb090"), seed=9, sheen=0.7, shadow=0.4) * lit, rb)
    return bm


# ------------------------------------------------------------------------------------------------------------- assemble
def paint_raw():
    t0 = time.time()
    rng = np.random.default_rng(14)
    c = K.Canvas(W_M * S, H_M * S)
    garden(c, rng)
    back_hair(c, rng)
    gm, nm, cm = body(c, rng)
    K.drop_shadow(c, K.ell_mask(c.h, c.w, CX * S, (CY + 70) * S, R * 0.95 * S, HH * S, 6 * S), 4 * S, 14 * S, 12 * S, 0.5, receiver=nm)
    face = AF.paint_face(c, CX * S, CY * S, R * S, HH * S, tilt=TILT, seed=3, S=S)
    AF.brows(c, face, S=S, lift=0.015)
    hm = front_hair(c, face, rng)
    braid(c, rng)
    AW.paint_wren(c, 402 * S, 494 * S, 40 * S, rng, S, pool(c.h, c.w, 330, 440, 330, 0.7))
    c.skin = np.maximum(face.mask * (1 - K.blur(hm, 1.5 * S)) * (1 - 0.0), nm * (1 - cm) * (1 - hm))
    return c, face, time.time() - t0


def to_final(c):
    """Average the 2x canvas down to final size (box filter) before the oil pass."""
    h, w = c.h // S, c.w // S
    rgb = c.rgb[:h * S, :w * S].reshape(h, S, w, S, 3).mean((1, 3))
    keep = c.keep[:h * S, :w * S].reshape(h, S, w, S).mean((1, 3))
    return rgb.astype(F32), keep.astype(F32)


def oil_with_gentle_skin(c):
    """The oil pass over everything, but skin (face, neck) only gets a drag of the brush and the canvas tooth: dabs and Kuwahara
    patches would smear the lids, nose and lips into blocks. c.skin is the feathered skin mask at 2x."""
    rgb, keep = to_final(c)
    full = K.oil_pass(rgb, keep=keep, seed=23)
    theta = K.flow_angle(rgb)
    gentle = rgb * 0.55 + K._line_blur(rgb, theta, 3) * 0.45
    tex = K.oil_pass(np.full_like(rgb, 128.0), seed=23, dabs=0.0) / 128.0        # just the tooth and the bristle streaks, as a multiplier
    soft = gentle * (1 + 0.45 * (tex - 1))
    r = np.random.default_rng(7)             # patches of warmer and cooler paint, the way skin is laid in with the brush
    patch = (0.04 * K.noise(*rgb.shape[:2], 9, 9, r) + 0.03 * K.noise(*rgb.shape[:2], 24, 8, r))[..., None]
    soft = soft * (1 + patch * np.array([1.0, -0.5, -1.0], F32))
    sm = K.blur(c.skin.reshape(c.h // S, S, c.w // S, S).mean((1, 3)), 1.5)[..., None] * 0.85
    return full * (1 - sm) + soft * sm


def paint():
    c, face, _ = paint_raw()
    return K.finish(oil_with_gentle_skin(c), seed=33, crack=0.45)


if __name__ == "__main__":
    out = Path("/tmp/claude-0/scratch/portraits")
    out.mkdir(parents=True, exist_ok=True)
    t = time.time()
    c, face, tr = paint_raw()
    rgb, keep = to_final(c)
    Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).save(out / "app_raw.png")
    img = K.finish(oil_with_gentle_skin(c), seed=33, crack=0.45)
    K.save_preview(img, out / "apprentice.jpg")
    print("raw", round(tr, 1), "s; total", round(time.time() - t, 1), "s", img.size)
