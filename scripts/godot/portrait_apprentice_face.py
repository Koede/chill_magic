"""A young woman's sleeping face for the apprentice portrait: a soft, round sculpted head lit from the upper left, painted
with warm skin, blush, closed lids and lashes, a small nose and gentle lips. Import it from portrait_apprentice.py only.

paint_face(c, cx, cy, R, H, tilt, seed, S) -> Face with .pt(u, v) -> canvas (x, y), .mask, .R, .H, .tilt
  (u across with + to the image right, v down: -1 crown, 0 eyes, .4 nose base, .58 mouth, 1 chin; tilt included).
Everything is sized as fractions of R, so S (the working scale of the canvas) only sets line widths.
"""
import numpy as np
from PIL import Image, ImageDraw

import portrait_kit as K
from portrait_kit import F32, blur, hx, noise, smoothstep

SKIN = ("#92483c", "#e6a68a", "#f3cba8")       # shade, light, high: a fair young skin, warm and rosy


class Face:
    def __init__(self, cx, cy, R, H, tilt, mask):
        self.cx, self.cy, self.R, self.H, self.tilt, self.mask = cx, cy, R, H, tilt, mask

    def pt(self, u, v):
        t = np.radians(self.tilt)
        dx, dy = np.asarray(u) * self.R, np.asarray(v) * self.H
        return self.cx + dx * np.cos(t) - dy * np.sin(t), self.cy + dx * np.sin(t) + dy * np.cos(t)


def _smooth_w(v):
    """Half width (1 = cheekbone) at height v: a round skull above, full cheeks, a soft U of a jaw ending in a small round chin."""
    v = np.asarray(v, float)
    up = np.sqrt(np.clip(1 - (np.minimum(v, 0)) ** 2, 0, 1))
    vl = np.clip(v, 0, 1)
    low = (1 - 0.62 * vl ** 1.5) * np.sqrt(np.clip(1 - vl ** 8, 0, 1))
    return np.where(v < 0, up, low) * (np.abs(v) < 1)


def _taper(draw, pts, w0, w1, fill, ss):
    """A stroke whose width runs from w0 to w1 along the polyline: drawn as overlapping discs (clean ends, no joins to fix)."""
    p = np.asarray(pts, float) * ss
    seg = np.hypot(*np.diff(p, axis=0).T)
    cum = np.r_[0, np.cumsum(seg)]
    n = max(int(cum[-1] / 0.6), 2)
    d = np.linspace(0, cum[-1], n)
    x, y = np.interp(d, cum, p[:, 0]), np.interp(d, cum, p[:, 1])
    wd = (w0 + (w1 - w0) * d / cum[-1]) * ss / 2
    for xi, yi, wi in zip(x, y, wd):
        draw.ellipse([xi - wi, yi - wi, xi + wi, yi + wi], fill=fill)


def _rotate(a, deg):
    """Rotate a (h,w,c) float array clockwise on screen about its centre (bicubic, per channel); outside is 0."""
    ch = [np.asarray(Image.fromarray(a[..., i]).rotate(-deg, resample=Image.BICUBIC), F32) for i in range(a.shape[2])]
    return np.dstack(ch)


def paint_face(c, cx, cy, R, H, tilt=0.0, seed=0, S=2, blush=1.0, smile=0.7):
    r = np.random.default_rng(seed)
    pw, ph = int(R * 1.3), int(H * 1.12)
    sh = (2 * ph, 2 * pw)
    yy, xx = np.mgrid[0:sh[0], 0:sh[1]].astype(F32)
    U, V = (xx - pw) / R, (yy - ph) / H
    ss = 3

    def g(cu, cv, su, sv):
        return np.exp(-0.5 * (((U - cu) / su) ** 2 + ((V - cv) / sv) ** 2))

    def P(u, v):
        return (pw + u * R, ph + v * H)

    def ell(cu, cv, ru, rv):
        return np.sqrt(np.clip(1 - ((U - cu) / ru) ** 2 - ((V - cv) / rv) ** 2, 0, 1))

    wv = _smooth_w(V).astype(F32)
    s2 = np.clip(1 - (U / np.maximum(wv, 1e-3)) ** 2, 0, 1)
    fv = np.sqrt(np.clip(1 - np.abs(V) ** 2.3, 0, 1))
    z = 0.8 * R * fv * s2 ** 0.55 * (wv > 0.01)
    # ---- sculpt: soft, rounded, young. Every amplitude is a fraction of R.
    for s in (-1, 1):
        z += R * 0.018 * g(s * 0.42, -0.24, 0.30, 0.07)                 # brow bone
        z -= R * 0.018 * g(s * 0.40, 0.0, 0.26, 0.10)                    # socket
        z += R * 0.045 * g(s * 0.40, 0.0, 0.19, 0.065)                   # the closed lid over the eyeball
        z += R * 0.10 * g(s * 0.56, 0.32, 0.30, 0.19)                    # round cheek apple
        z += R * 0.03 * g(s * 0.40, 0.17, 0.2, 0.05)                     # the soft pad under the eye
        z -= R * 0.03 * g(s * 0.88, -0.1, 0.14, 0.3)                     # temple
        z += R * 0.04 * ell(s * 0.15, 0.35, 0.07, 0.05)               # nostril wing, a small ball
        z -= R * 0.035 * g(s * 0.085, 0.405, 0.04, 0.022)                # nostril
        z -= R * 0.025 * g(s * 0.64, 0.58, 0.16, 0.12)                   # hollow under the cheekbone, defining the jaw
        z -= R * 0.02 * g(s * 0.33, 0.56, 0.05, 0.04)                    # mouth corner
        z += R * 0.03 * smile * g(s * 0.40, 0.5, 0.1, 0.07)              # cheek bunched by the smile
        z += R * 0.04 * g(s * 0.78, 0.55, 0.2, 0.2)                      # jaw
    z += R * 0.016 * g(0, 0.14, 0.07, 0.16) + R * 0.075 * ell(0, 0.31, 0.1, 0.07) + R * 0.025 * g(0, 0.22, 0.08, 0.1)     # bridge and the round tip
    z -= R * 0.025 * g(0, 0.455, 0.12, 0.03)                            # under the nose
    z += R * 0.045 * g(0, 0.525, 0.17, 0.035) + R * 0.065 * g(0, 0.635, 0.16, 0.045)   # lips
    z -= R * 0.03 * g(0, 0.578, 0.24, 0.012) + R * 0.012 * g(0, 0.465, 0.025, 0.04)    # mouth line, philtrum
    z -= R * 0.02 * g(0, 0.74, 0.16, 0.03)                               # groove under the lip
    z += R * 0.035 * g(0, 0.87, 0.18, 0.08)                              # chin
    z += R * 0.006 * noise(sh[0], sh[1], 24, 24, r)                       # skin is never perfectly smooth
    nz_ = g(0, 0.28, 0.3, 0.16)                                           # the nose is melted into one soft form, not three balls
    z = z * (1 - nz_) + blur(z, 0.035 * R) * nz_
    zs = blur(z, 1.1)

    # ---- lighting: window light from the upper left, a wide soft terminator, warm red in the half shadow
    n = K.normals(zs, 1.8)
    Lf = np.array([-0.42, -0.42, 0.78], F32)
    Lf = Lf / np.linalg.norm(Lf)
    d = n @ Lf
    lam = np.clip((d + 0.04) / 1.1, 0, 1) ** 0.95
    cs = K.cast_shadow(zs, 30, 1.2, 0.4)
    cav = np.clip((blur(zs, 9) - zs) * 0.4, 0, 1)
    t = blur(lam, 1.5) * (1 - 0.12 * blur(cs, 5.0)) * (1 - 0.15 * cav)
    sk = [hx(x) for x in SKIN]
    tt = np.clip(t, 0, 1)[..., None]       # a smooth three-colour ramp with no flat plateau at the mid tone (ramp3 shows one as a hard band)
    col = sk[0] * 0.85 + (sk[1] - sk[0] * 0.85) * smoothstep(0.0, 0.85, tt) + (sk[2] - sk[1]) * smoothstep(0.3, 1.0, tt) * 0.95
    col = col + 0.9 * np.exp(-((tt - 0.3) / 0.16) ** 2) * np.array([34, 3, -10], F32)       # the red of light scattered through skin at the terminator
    col = col * (1 + 0.04 * noise(sh[0], sh[1], 30, 30, r))[..., None]
    edge_t = smoothstep(0.55, 1.0, np.abs(U) / np.maximum(wv, 1e-3)) * (V > -0.5)          # the cheeks turn away from the viewer
    col = col * (1 - 0.26 * edge_t * (1 + 0.4 * (U > 0)))[..., None]
    col = col * (1 - 0.28 * smoothstep(-0.52, -0.2, -V) * (1 - 0.5 * smoothstep(-0.2, 0.0, -V)))[..., None]   # fringe shadow on the forehead
    rim = np.clip(n[..., 0], 0, 1) ** 1.4 * (1 - t) * smoothstep(0.1, 0.9, np.abs(U))            # green garden bounce on the far cheek
    col = col + rim[..., None] * np.array([-14, 4, -8], F32) * 0.8

    def tint(m, colour, k):
        nonlocal col
        m = np.clip(m * k, 0, 1)[..., None]
        lum = np.clip((col @ np.array([0.3, 0.59, 0.11], F32)) / 190.0, 0.4, 1.15)
        col = col * (1 - m) + np.asarray(colour, F32) * lum[..., None] * m

    # ---- colour: blush on the apples, nose and chin; cool lilac round the lids; a few freckles
    for s in (-1, 1):
        tint(g(s * 0.56, 0.38, 0.27, 0.17), (232, 104, 100), (0.8 if s < 0 else 0.6) * blush)
        tint(g(s * 0.4, 0.03, 0.25, 0.09), (190, 124, 128), 0.5)
        tint(g(s * 0.4, -0.06, 0.2, 0.04), (160, 108, 128), 0.4)
        col = col + g(s * 0.38, 0.0, 0.14, 0.035)[..., None] * np.array([30, 20, 14], F32)       # light on the curve of the lid
        tint(g(s * 0.4, 0.14, 0.17, 0.035), (214, 136, 140), 0.2)
        tint(g(s * 0.085, 0.408, 0.036, 0.018), (120, 56, 58), 0.6)
        tint(g(s * 0.17, 0.33, 0.07, 0.05), (232, 118, 110), 0.3)
    tint(g(0, 0.325, 0.085, 0.05), (236, 124, 114), 0.4 * blush)
    tint(g(0.085, 0.2, 0.035, 0.12), (150, 86, 76), 0.38)                      # the shaded side plane of the nose
    col = col + g(-0.05, 0.2, 0.025, 0.1)[..., None] * np.array([26, 18, 12], F32)      # light running down the bridge
    tint(g(0.03, 0.455, 0.1, 0.02), (104, 50, 46), 0.4)                        # the shadow of the nose under it
    for s_ in (-1, 1):
        tint(g(s_ * 0.2, 0.395, 0.06, 0.04), (140, 70, 66), 0.45)                # the crease at each wing of the nostril
    tint(g(0.045, 0.43, 0.14, 0.035), (120, 62, 60), 0.34)                      # the nose's soft shadow on the lip, falling right
    col = col + g(-0.035, 0.285, 0.045, 0.026)[..., None] * np.array([62, 46, 34], F32)    # a light on the tip
    tint(g(0, 0.9, 0.16, 0.05), (232, 130, 122), 0.22 * blush)
    fm = np.zeros(sh, F32)
    for _ in range(22):
        u = r.normal(0, 0.3) if r.random() < 0.4 else r.choice([-1, 1]) * r.uniform(0.28, 0.7)
        fm = np.maximum(fm, g(u, r.uniform(0.16, 0.38), 0.016, 0.012) * r.uniform(0.5, 1))
    tint(fm, (176, 100, 76), 0.2)

    # ---- lips: a bow-shaped upper lip in its own shade, a fuller, lighter lower lip with a gloss, a soft line between
    cl = 0.034 * smile
    up_pts = [(-0.34, 0.568 - cl), (-0.25, 0.532 - cl * 0.5), (-0.15, 0.512), (-0.06, 0.492), (0, 0.503), (0.06, 0.492), (0.15, 0.512),
              (0.25, 0.532 - cl * 0.5), (0.34, 0.568 - cl), (0.22, 0.586 - cl * 0.3), (0.1, 0.581), (0, 0.579), (-0.1, 0.581), (-0.22, 0.586 - cl * 0.3)]
    lo_pts = [(-0.32, 0.572 - cl), (-0.23, 0.62), (-0.11, 0.662), (0, 0.672), (0.11, 0.662), (0.23, 0.62), (0.32, 0.572 - cl), (0.2, 0.584),
              (0.08, 0.582), (0, 0.581), (-0.08, 0.582), (-0.2, 0.584)]
    um = K.poly_mask(sh[0], sh[1], [P(*q) for q in up_pts], 1.2, smooth=2)
    lm = K.poly_mask(sh[0], sh[1], [P(*q) for q in lo_pts], 1.2, smooth=2)
    zl = K.inflate(um, 4.0 * S / 2, 0.7) * 5 * S / 2 + K.inflate(lm, 5.0 * S / 2, 0.7) * 7 * S / 2
    ln_ = K.normals(blur(zl, 1.0), 2.0)
    ll = np.clip(0.45 + 0.9 * (ln_ @ Lf - Lf[2]), 0, 1)
    tint(um * 0.95, (168, 68, 76), 1.0)
    tint(lm * 0.95, (208, 92, 98), 1.0)
    shd = (um * 0.35 + lm * 0.2) * (1 - ll)
    col = col * (1 - shd[..., None] * 0.7) + np.array([110, 44, 52], F32) * shd[..., None] * 0.7
    col = col + (np.clip(ll - 0.55, 0, 1) * lm * 190)[..., None] * np.array([1.0, 0.62, 0.55], F32)       # light on the lower lip
    keep = np.maximum(um, lm) * 0.7
    tint(g(0, 0.7, 0.18, 0.04) * 0.9, (150, 80, 84), 0.3)                                                  # shade under the lip
    items = []                                                         # (points, w0, w1, value): AA marks
    mline = [P(u, 0.576 - 0.034 * smile * (u / 0.3) ** 2 + 0.006 * np.cos(u * 9)) for u in np.linspace(-0.3, 0.3, 13)]
    items.append((mline, 1.5 * S, 1.2 * S, 0.9, (78, 32, 38)))
    for s in (-1, 1):                                                  # dimple at each corner
        items.append(([P(s * 0.33, 0.55 - 0.02 * smile), P(s * 0.36, 0.585 - 0.03 * smile), P(s * 0.345, 0.615 - 0.02 * smile)], 1.0 * S, 0.3 * S, 0.35, (150, 72, 72)))

    # ---- closed lids: a relaxed arc, a lighter lid with a crease above, lashes sweeping down and out
    lash_items = []
    lashes = []
    for s in (-1, 1):
        uc, vc, hw = s * 0.40, 0.045, 0.235
        ts = np.linspace(-1, 1, 17)
        arc = np.array([P(uc + hw * ti, vc + 0.058 * (1 - ti * ti) - 0.03 * s * ti * 0.8) for ti in ts])
        lash_items.append((arc if s < 0 else arc[::-1], 3.2 * S, 0.7 * S, 1.0, (44, 22, 20)))   # thick at the outer corner
        crease = np.array([P(uc + hw * 0.9 * ti, vc - 0.065 - 0.035 * (1 - ti * ti) - 0.03 * s * ti) for ti in ts[1:-1]])
        items.append((crease, 1.5 * S, 0.6 * S, 0.62, (140, 84, 94)))
        lo = np.array([P(uc + hw * 0.8 * ti, vc + 0.052 * (1 - ti * ti) * 0.9 + 0.045 - 0.026 * s * ti * 0.8) for ti in ts[2:-2]])
        items.append((lo, 1.0 * S, 0.4 * S, 0.22, (170, 110, 110)))
        for k in range(9):                                             # lashes: fine curved strokes, longest at the outer end
            tt = -0.35 + 0.15 * k
            i0 = int(np.clip((tt + 1) / 2 * 16, 0, 16))
            p0 = arc[i0]
            ln = (0.055 + 0.07 * smoothstep(-0.4, 1.0, tt)) * R * r.uniform(0.85, 1.15)
            a = np.radians(78 - s * 30 * smoothstep(-0.4, 1, tt) + r.normal(0, 5))
            d = np.array([s * np.cos(a), np.sin(a)])
            curl = np.array([-d[1], d[0]]) * s * 0.16 * ln
            lashes.append(np.array([p0, p0 + d * ln * 0.5 + curl * 0.5, p0 + d * ln + curl]))
        # soft cast shadow of the lash line onto the lid and cheek
        tint(blur(_arc_mask(sh, arc, 5.0 * S / 2), 3.0), (150, 100, 110), 0.3)
    nose_lines = []
    for s in (-1, 1):                                                  # the wing of each nostril, a small comma
        nose_lines.append(([P(s * 0.27, 0.33), P(s * 0.235, 0.375), P(s * 0.16, 0.42), P(s * 0.1, 0.41)], 1.0 * S, 0.4 * S, 0.3, (140, 72, 70)))
    for pts, w0, w1, val, colr in items + lash_items + nose_lines:
        im = Image.new("L", (sh[1] * ss, sh[0] * ss), 0)
        _taper(ImageDraw.Draw(im), chaikin_open(pts), w0, w1, 255, ss)
        m = np.asarray(im.resize((sh[1], sh[0]), Image.BOX), F32) / 255
        mm = m[..., None] * val
        col = col * (1 - mm) + np.asarray(colr, F32) * mm
        keep = np.maximum(keep, m * min(1.0, val + 0.2))
    if lashes:
        im = Image.new("L", (sh[1] * ss, sh[0] * ss), 0)
        d = ImageDraw.Draw(im)
        for L in lashes:
            _taper(d, chaikin_open(L), 1.6 * S * 0.8, 0.5, 235, ss)
        m = np.asarray(im.resize((sh[1], sh[0]), Image.BOX), F32) / 255
        col = col * (1 - m[..., None] * 0.9) + np.array([52, 28, 24], F32) * m[..., None] * 0.9
        keep = np.maximum(keep, m)
    # ---- the sheen of oil on a young cheek, on the lit side only
    hv = K.LIGHT + np.array([0, 0, 1], F32)
    hv = hv / np.linalg.norm(hv)
    col = col + 255 * 0.09 * (np.clip(n @ hv, 0, 1) ** 14 * (1 - 0.7 * cs))[..., None] * np.array([1.0, 0.9, 0.78], F32)
    alpha = np.clip((wv - np.abs(U)) * R / 3.2 + 0.5, 0, 1) * smoothstep(0.0, 0.1, wv)
    # ---- tilt and composite
    stack = np.dstack([col, alpha, keep, z])
    if tilt:
        stack = _rotate(stack, tilt)
    col, alpha, keep, zr = stack[..., :3], np.clip(stack[..., 3], 0, 1), stack[..., 4], stack[..., 5]
    x0, y0 = int(round(cx - pw)), int(round(cy - ph))
    full = np.zeros((c.h, c.w), F32)
    kfull = np.zeros((c.h, c.w), F32)
    layer = np.zeros_like(c.rgb)
    sx0, sy0 = max(0, x0), max(0, y0)
    sx1, sy1 = min(c.w, x0 + 2 * pw), min(c.h, y0 + 2 * ph)
    sl = (slice(sy0, sy1), slice(sx0, sx1))
    pl = (slice(sy0 - y0, sy1 - y0), slice(sx0 - x0, sx1 - x0))
    full[sl], kfull[sl], layer[sl] = alpha[pl], keep[pl], col[pl]
    c.over(layer, full)
    c.keep_add(np.clip(kfull, 0, 1))
    return Face(cx, cy, R, H, tilt, full)


def chaikin_open(pts):
    return K.chaikin(np.asarray(pts, float), 2, closed=False)


def _arc_mask(sh, arc, wd):
    im = Image.new("L", (sh[1], sh[0]), 0)
    ImageDraw.Draw(im).line([tuple(p) for p in arc], fill=255, width=max(1, int(wd)), joint="curve")
    return np.asarray(im, F32) / 255


def brows(c, face, colour="#8a4e28", S=2, n=70, lift=0.0, thick=1.0, seed=1):
    """Soft auburn brows from many hairs: thick and upright at the inner end, a long low tail, lifted high for a young face."""
    r = np.random.default_rng(seed)
    strands = []
    for s in (-1, 1):
        for _ in range(n):
            t = r.uniform(0, 1)
            u = s * (0.14 + 0.62 * t)
            vc = -0.235 - 0.075 * np.sin(np.pi * min(1, t * 0.9)) - lift + 0.03 * t
            half = (0.03 * (1 - t) + 0.012) * thick
            v = vc + r.uniform(-1, 1) * half
            ang = np.radians(np.interp(t, [0, 0.35, 0.7, 1], [-65, -30, -6, 22]) + r.normal(0, 8))
            x0, y0 = face.pt(u, v)
            L = face.R * 0.12 * r.uniform(0.6, 1.15) * (1.05 - 0.4 * t)
            d = np.array([s * np.cos(ang), np.sin(ang)])
            rot = np.radians(face.tilt)
            d = np.array([d[0] * np.cos(rot) - d[1] * np.sin(rot), d[0] * np.sin(rot) + d[1] * np.cos(rot)])
            bend = np.array([-d[1], d[0]]) * r.normal(0, 0.12) * L
            q = np.linspace(0, 1, 4)
            strands.append(np.array([[x0 + d[0] * L * a + bend[0] * a * a, y0 + d[1] * L * a + bend[1] * a * a] for a in q]))
    K.draw_strands(c, strands, colour, width=(0.8 * S, 1.3 * S), alpha=(0.35, 0.8), jitter=14, seed=seed, ss=3, taper=0.25)
