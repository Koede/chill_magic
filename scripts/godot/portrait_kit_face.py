"""Sculpted heads for the Portrait Hall painter. Import everything through portrait_kit (it re-exports paint_head, brows,
SKIN, HeadInfo, head_width); do not import this file first. See the API block at the top of portrait_kit.py."""
import numpy as np
from PIL import Image, ImageDraw

from portrait_kit import (F32, LIGHT, blur, cast_shadow, chaikin, draw_strands, ell_mask, hx, lambert, noise, normals, poly_mask,
                          ramp3, smoothstep)

SKIN = {
    "fair": ("#6f3b30", "#d5a07e", "#f8dcbc"),
    "ruddy": ("#6a2a24", "#cc8566", "#f2c6a0"),
    "tan": ("#5e3322", "#b97e58", "#e6b88e"),
    "pale_old": ("#5a403f", "#c79d7f", "#e9c9a8"),
    "rosy": ("#7a3c36", "#e2ac90", "#fde4cc"),
}


def head_width(v, jaw=1.0):
    """Half width (1 = cheekbone) of the face outline at height v: elliptical skull above, a jaw that narrows to the chin below."""
    vv = np.linspace(-1.1, 1.1, 1100)
    top = np.sqrt(np.clip(1 - vv * vv, 0, 1))
    vl = np.clip(vv, 0, 1)
    low = (1 - 0.47 * vl ** 1.8) * np.sqrt(1 - vl ** 9) * (1 - (1 - jaw) * smoothstep(0.15, 0.85, vv))
    ww = np.where(vv < 0, top, low) * (np.abs(vv) <= 1.0)
    k = np.exp(-0.5 * (np.arange(-30, 31) / 9.0) ** 2)
    ww = np.convolve(np.pad(ww, 30, mode="edge"), k / k.sum(), mode="valid")
    return np.interp(np.asarray(v, float), vv, ww)


def _rotate(a, deg, cx, cy):
    """Bilinear rotation of (h,w[,c]) about (cx, cy); positive = clockwise on screen. Outside = 0."""
    h, w = a.shape[:2]
    t = np.radians(deg)
    yy, xx = np.mgrid[0:h, 0:w].astype(F32)
    dx, dy = xx - cx, yy - cy
    sx = cx + dx * np.cos(t) + dy * np.sin(t)
    sy = cy - dx * np.sin(t) + dy * np.cos(t)
    x0, y0 = np.floor(sx).astype(int), np.floor(sy).astype(int)
    fx, fy = (sx - x0), (sy - y0)
    if a.ndim == 3:
        fx, fy = fx[..., None], fy[..., None]

    def g(yi, xi):
        ok = (xi >= 0) & (xi < w) & (yi >= 0) & (yi < h)
        v = a[np.clip(yi, 0, h - 1), np.clip(xi, 0, w - 1)]
        return v * (ok[..., None] if a.ndim == 3 else ok)
    return g(y0, x0) * (1 - fx) * (1 - fy) + g(y0, x0 + 1) * fx * (1 - fy) + g(y0 + 1, x0) * (1 - fx) * fy + g(y0 + 1, x0 + 1) * fx * fy


def _aa_lines(shape, items, ss=3):
    """Antialiased line mask. items: (pts, width_px, value 0..1). Drawn supersampled so lash lines stay clean."""
    h, w = shape
    im = Image.new("L", (w * ss, h * ss), 0)
    d = ImageDraw.Draw(im)
    for pts, wd, val in items:
        pp = [(x * ss, y * ss) for x, y in pts]
        d.line(pp, fill=int(255 * val), width=max(1, int(round(wd * ss))), joint="curve")
    return np.asarray(im.resize((w, h), Image.BOX), F32) / 255


class HeadInfo:
    def __init__(self, cx, cy, R, H, tilt, x0, y0, pw, ph, mask):
        self.cx, self.cy, self.R, self.H, self.tilt = cx, cy, R, H, tilt
        self.x0, self.y0, self.pw, self.ph, self.mask = x0, y0, pw, ph, mask

    def pt(self, u, v):
        """Canvas pixel (x, y) of the face point (u, v): u across (+ = right of image), v down (-1 crown .. 1 chin)."""
        t = np.radians(self.tilt)
        dx, dy = np.asarray(u) * self.R, np.asarray(v) * self.H
        return self.cx + dx * np.cos(t) - dy * np.sin(t), self.cy + dx * np.sin(t) + dy * np.cos(t)


def paint_head(c, cx, cy, R, H=None, age=0.3, jaw=1.0, nose=1.0, lips=1.0, eyes=0.0, eye_round=0.3, brow=1.0, skin=None,
               blush=0.0, tilt=0.0, ears=True, cheeks=0.0, chin=1.0, iris="#6a7f86", seed=0, smile=0.0, eye_size=1.0):
    """Sculpt a head as a height field (dome + brow ridge, sockets, lids, nose, cheekbones, lips, chin, ears, wrinkles), tint it,
    rotate by `tilt`, shade it from the upper left with cast shadows, and composite it onto c. Returns HeadInfo."""
    r = np.random.default_rng(seed)
    H = H or R * 1.3
    skin = skin or SKIN["fair"]
    pw, ph = int(R * 1.5), int(H * 1.18)
    sh = (2 * ph, 2 * pw)
    yy, xx = np.mgrid[0:sh[0], 0:sh[1]].astype(F32)
    U, V = (xx - pw) / R, (yy - ph) / H
    A = age

    def g(cu, cv, su, sv):
        return np.exp(-0.5 * (((U - cu) / su) ** 2 + ((V - cv) / sv) ** 2))

    def px(u, v):
        return (pw + u * R, ph + v * H)

    wv = head_width(V, jaw).astype(F32)
    s2 = np.clip(1 - (U / np.maximum(wv, 1e-3)) ** 2, 0, 1)
    fv = np.sqrt(np.clip(1 - np.abs(V) ** 2.2, 0, 1))
    z = 0.95 * R * fv * np.sqrt(s2) * (wv > 0.01)
    # --- sculpt: every number is a fraction of R
    for s in (-1, 1):
        z += R * (0.075 + 0.04 * A) * brow * g(s * 0.42, -0.215, 0.30, 0.05)       # brow ridge
        z -= R * (0.05 + 0.04 * A) * g(s * 0.40, -0.02, 0.25, 0.085)                # eye socket (deeper with age)
        z += R * 0.065 * g(s * 0.40, -0.035, 0.17, 0.058)                         # the lid over the eyeball
        z += R * 0.02 * (0.3 + A) * g(s * 0.41, 0.12, 0.17, 0.035)                # bag under the eye
        z -= R * 0.025 * g(s * 0.41, 0.085, 0.2, 0.014)                           # its upper groove
        z += R * 0.08 * g(s * 0.62, 0.2, 0.26, 0.14)                              # cheekbone
        z -= R * (0.03 + 0.07 * A) * (1 - cheeks) * g(s * 0.55, 0.5, 0.2, 0.13)   # hollow cheek with age
        z += R * 0.07 * cheeks * g(s * 0.5, 0.4, 0.28, 0.17)                      # round young cheek
        z -= R * 0.05 * g(s * 0.86, -0.2, 0.15, 0.2)                              # temple
        z += R * 0.075 * nose * g(s * 0.17, 0.31, 0.07, 0.045)                    # nostril wing
        z -= R * 0.045 * nose * g(s * 0.095, 0.385, 0.045, 0.022)                 # nostril
        z -= R * 0.025 * g(s * 0.3, 0.575, 0.05, 0.03)                            # mouth corner
        z -= R * 0.025 * g(s * 0.13, 0.12, 0.045, 0.16)                           # flank of the nose bridge
        z += R * 0.04 * g(s * 0.27, -0.46, 0.3, 0.14)                             # forehead bulge
    z += R * 0.095 * nose * g(0, 0.12, 0.075, 0.19) + R * 0.15 * nose * g(0, 0.3, 0.115, 0.07)    # nose bridge and tip
    z += R * 0.02 * g(0, -0.2, 0.12, 0.07)                                       # glabella
    z -= R * 0.035 * g(0, 0.455, 0.1, 0.03)                                       # under the nose
    z += R * 0.055 * lips * g(0, 0.525, 0.2, 0.034) + R * 0.075 * lips * g(0, 0.632, 0.18, 0.048)   # lips
    z -= R * 0.04 * g(0, 0.578, 0.26, 0.011)                                      # the mouth line
    z -= R * 0.035 * g(0, 0.72, 0.2, 0.025) - R * 0.07 * chin * g(0, 0.87, 0.24, 0.09)   # chin
    # --- ears sit behind the cheek plane
    eal = np.zeros(sh, F32)
    if ears:
        for s in (-1, 1):
            e = np.clip(1 - ((U - s * 1.02) / 0.14) ** 2 - ((V - 0.1) / 0.27) ** 2, 0, 1)
            ez = R * 0.2 * np.sqrt(e) - R * 0.07 * g(s * 1.0, 0.08, 0.05, 0.14)
            eal = np.maximum(eal, np.clip(e * 12, 0, 1))
            z = np.maximum(z, ez * (np.abs(U) > 0.8))
    # --- wrinkles, as grooves in the paint and darker lines
    grooves = np.zeros(sh, F32)

    def groove(uv, wd=1.6, val=1.0):
        pts = chaikin(np.array([px(u, v) for u, v in uv]), 3, closed=False)
        return (pts, wd, val)
    items = []
    if A > 0.05:
        for k, v0 in enumerate((-0.52, -0.45, -0.38, -0.31)):
            for s in (-1, 1):
                us = np.linspace(0.06, 0.6 - 0.04 * k, 6)
                items.append(groove([(s * u, v0 - 0.02 * (1 - (u / 0.6) ** 2) + 0.01 * r.normal()) for u in us], 2.0, min(1.0, A * r.uniform(0.7, 1.15))))
        for s in (-1, 1):
            items.append(groove([(s * 0.07, -0.29), (s * 0.055, -0.24), (s * 0.065, -0.185)], 1.6, A * 0.8))
            for ang in (-25, 2, 28):                                               # crow's feet
                a = np.radians(ang)
                items.append(groove([(s * 0.6, -0.03), (s * (0.6 + 0.1 * np.cos(a)), -0.03 + 0.15 * np.sin(a)), (s * (0.6 + 0.2 * np.cos(a)), -0.03 + 0.3 * np.sin(a))], 1.6, A * 0.85))
            items.append(groove([(s * 0.22, 0.135), (s * 0.4, 0.152), (s * 0.58, 0.115)], 1.8, A * 0.9))    # under-eye line
            items.append(groove([(s * 0.2, 0.32), (s * 0.3, 0.46), (s * 0.38, 0.62)], 2.0, 0.35 + A * 0.55))  # nasolabial fold
            if A > 0.5:
                items.append(groove([(s * 0.3, 0.6), (s * 0.34, 0.74), (s * 0.3, 0.86)], 1.7, A * 0.55))
    # --- eyes
    tint = []        # (mask, colour, strength) colour blends applied after shading
    lash = []
    for s in (-1, 1):
        ucx, vcy, hw = s * 0.4, -0.035, 0.205 * eye_size
        t = np.linspace(-1, 1, 15)
        slant = 0.02
        if eyes < 0.1:       # closed: the lid edge is a gentle smile, outer corner a touch up
            curve = [(ucx + hw * ti, vcy + 0.04 * (1 - ti * ti) * (1 + 0.3 * (1 - eye_round)) - slant * s * ti * 0.8) for ti in t]
            lash.append((chaikin(np.array([px(*p) for p in curve]), 2, False), 2.8, 0.95))
            lash.append((chaikin(np.array([px(ucx + hw * ti, vcy + 0.04 * (1 - ti * ti) + 0.018) for ti in t[2:-2]]), 2, False), 1.6, 0.25 + 0.4 * A))
            crease = [(ucx + hw * 0.95 * ti, vcy - 0.055 - 0.02 * (1 - ti * ti) - slant * s * ti) for ti in t]
            items.append((chaikin(np.array([px(*p) for p in crease]), 2, False), 1.8, 0.55 + 0.3 * A))
            for k in range(5):         # lashes flick down and out from the outer half of the lid edge
                tt = 0.1 + 0.17 * k
                p0 = np.array(px(ucx + s * hw * tt, vcy + 0.04 * (1 - tt * tt) - slant * tt * 0.8))
                lash.append((np.array([p0, p0 + np.array([s * (1.5 + k * 0.9), 3.0 + 0.6 * k])]), 1.2, 0.8))
        else:                # open: sclera, iris, pupil, catch-light
            op = 0.045 * eyes
            up = [(ucx + hw * ti, vcy - op * (1 - ti * ti) ** 0.8 - slant * s * ti) for ti in t]
            lo = [(ucx + hw * ti, vcy + 0.03 * eyes * (1 - ti * ti) - slant * s * ti) for ti in t[::-1]]
            m = poly_mask(sh[0], sh[1], [px(*p) for p in up + lo], 0.7)
            tint.append((m, np.array([236, 228, 218], F32), 0.95))
            ir = R * 0.085
            ic = px(ucx, vcy - 0.002)
            tint.append((ell_mask(sh[0], sh[1], ic[0], ic[1], ir, ir, 0.8) * m, hx(iris), 0.95))
            tint.append((ell_mask(sh[0], sh[1], ic[0], ic[1], ir * 0.42, ir * 0.42, 0.7) * m, np.array([18, 14, 14], F32), 1.0))
            tint.append((ell_mask(sh[0], sh[1], ic[0] - ir * 0.35, ic[1] - ir * 0.35, ir * 0.18, ir * 0.18, 0.6) * m, np.array([255, 255, 250], F32), 0.9))
            lash.append((chaikin(np.array([px(*p) for p in up]), 2, False), 2.6, 0.95))
    # --- lips and mouth
    upl = g(0, 0.525, 0.2, 0.034)
    lol = g(0, 0.632, 0.18, 0.045)
    sm = smile      # smile > 0 lifts the mouth corners and bunches the cheeks beside them (a sleeper's kind half-smile)
    mouth = _aa_lines(sh, [(chaikin(np.array([px(-0.3, 0.562 - 0.035 * sm), px(-0.2, 0.575 - 0.005 * sm), px(-0.1, 0.581), px(0.0, 0.578), px(0.1, 0.581), px(0.2, 0.575 - 0.005 * sm), px(0.3, 0.562 - 0.035 * sm)]), 2, False), 1.9, 1.0)])
    if sm:
        for s in (-1, 1):
            z = z + R * 0.045 * sm * g(s * 0.38, 0.5, 0.1, 0.07) - R * 0.03 * sm * g(s * 0.33, 0.56, 0.03, 0.03)
    # --- paint the maps
    lm = _aa_lines(sh, lash)
    gm = blur(_aa_lines(sh, items), 1.1)
    z = z - R * 0.04 * gm - R * 0.012 * blur(mouth, 1.2)
    alb = np.ones(sh + (3,), F32)

    def mulc(m, c3, k=1.0):
        nonlocal alb
        alb = alb * (1 + (m * k)[..., None] * (np.asarray(c3, F32) - 1))
    alb *= (1 + 0.04 * noise(sh[0], sh[1], 26, 26, r))[..., None] * (1 + 0.025 * noise(sh[0], sh[1], 7, 7, r))[..., None]
    alb *= (1 - 0.42 * gm - 0.4 * blur(mouth, 0.8))[..., None]
    for s in (-1, 1):
        mulc(g(s * 0.4, -0.03, 0.25, 0.095), (0.86, 0.82, 0.92), 0.5 + A)        # cool violet shadow in the socket
        mulc(g(s * 0.41, 0.105, 0.17, 0.035), (0.93, 0.89, 0.93), 0.2 + 0.6 * A)         # tired bags
        mulc(g(s * 0.095, 0.385, 0.04, 0.02), (0.55, 0.5, 0.5))                  # nostrils
        mulc(g(s * 0.17, 0.32, 0.09, 0.07), (1.03, 0.9, 0.88), 0.5 + A * 0.4)   # red wings of the nose
    mulc(g(0, 0.32, 0.1, 0.06), (1.03, 0.9, 0.88), 0.7)
    if A > 0.5:      # a few age spots
        for _ in range(int(14 * A)):
            u, v = r.uniform(-0.8, 0.8), r.uniform(-0.45, 0.3)
            alb *= (1 - 0.1 * g(u, v, 0.03, 0.025))[..., None]
    # --- lighting
    zs = blur(z, 0.9)
    dark, mid, light = (hx(x) for x in skin)
    lam = lambert(normals(zs, 1.0), 0.28)
    cs = cast_shadow(zs, 26, 1.1, 0.3)
    cav = np.clip((blur(zs, 8) - zs) * 0.45, 0, 1)
    tl = lam * (1 - 0.4 * blur(cs, 2.2)) * (1 - 0.6 * cav)
    col = ramp3(tl, dark, mid, light, warm=0.6) * alb
    n = normals(zs, 1.0)
    bounce = np.clip(n[..., 0], 0, 1) ** 1.5 * (1 - tl) * 0.5      # cool light off the dark room, on the shadow edge
    col = col + bounce[..., None] * np.array([-18, 6, 26], F32)
    hv = LIGHT + np.array([0, 0, 1], F32)
    hv /= np.linalg.norm(hv)
    col = col + 255 * 0.10 * (np.clip(n @ hv, 0, 1) ** 28 * (1 - 0.6 * cs))[..., None] * (0.5 + 0.5 * (1 - gm))[..., None]    # oil sheen
    lum = np.clip((col @ np.array([0.3, 0.59, 0.11], F32)) / 170.0, 0.15, 1.3)[..., None]

    def tinted(m, colour, k):
        nonlocal col
        m = np.clip(m * k, 0, 1)[..., None]
        col = col * (1 - m) + colour * lum * m
    if blush:
        for s in (-1, 1):
            tinted(g(s * 0.55, 0.33, 0.21, 0.15), np.array([222, 110, 104], F32), blush * 0.8)
        tinted(g(0, 0.33, 0.1, 0.06), np.array([222, 120, 108], F32), blush * 0.4)
    tinted(np.clip(upl * 1.7, 0, 1) * smoothstep(0.1, 0.3, 1 - np.abs(U) / 0.3), np.array([178, 88, 82], F32), 0.9 * lips)
    tinted(np.clip(lol * 1.7, 0, 1) * smoothstep(0.1, 0.3, 1 - np.abs(U) / 0.26), np.array([204, 100, 94], F32), 0.9 * lips)
    tinted(mouth, np.array([92, 44, 42], F32), 0.9)
    for m, colr, k in tint:
        tinted(m, colr, k)
    for s in (-1, 1):
        tinted(g(s * 0.4, -0.03, 0.15, 0.045) * (eyes < 0.1), np.array([205, 150, 140], F32), 0.2)     # warm-lilac lid
    if ears:
        tinted(np.clip(eal * 2, 0, 1), np.array([214, 130, 112], F32), 0.35)
    col = col * (1 - 0.88 * lm[..., None]) + np.array([46, 28, 26], F32) * 0.88 * lm[..., None] * lum.clip(0.6, 1)
    alpha = np.clip((wv - np.abs(U)) * R / 1.5 + 0.5, 0, 1) * smoothstep(0.0, 0.12, wv)
    alpha = np.maximum(alpha, eal)
    keep = np.clip(lm * 1.3 + mouth + 0.5 * blur(lm, 2.0) + 0.8 * np.clip(gm * 2.4, 0, 1), 0, 1)
    for m, _, _ in tint:
        keep = np.maximum(keep, m * 0.8)
    # --- tilt, then composite
    if tilt:
        stack = np.dstack([col, alpha, keep])
        stack = _rotate(stack, tilt, pw, ph)
        col, alpha, keep = stack[..., :3], np.clip(stack[..., 3], 0, 1), stack[..., 4]
    x0, y0 = int(round(cx - pw)), int(round(cy - ph))
    full = np.zeros((c.h, c.w), F32)
    kfull = np.zeros((c.h, c.w), F32)
    sx0, sy0 = max(0, x0), max(0, y0)
    sx1, sy1 = min(c.w, x0 + 2 * pw), min(c.h, y0 + 2 * ph)
    px0, py0 = sx0 - x0, sy0 - y0
    sl = (slice(sy0, sy1), slice(sx0, sx1))
    pl = (slice(py0, py0 + sy1 - sy0), slice(px0, px0 + sx1 - sx0))
    full[sl] = alpha[pl]
    kfull[sl] = keep[pl]
    layer = np.zeros_like(c.rgb)
    layer[sl] = col[pl]
    c.over(layer, full)
    c.keep_add(kfull)
    return HeadInfo(cx, cy, R, H, tilt, x0, y0, pw, ph, full)


def brows(c, info, colour="#d9d5cc", thick=1.0, n=90, length=0.12, tilt_out=0.0, seed=1, lift=0.0):
    """Eyebrows as many separate hairs: thick and upward at the inner end, long and low at the tail. lift raises them (v units)."""
    r = np.random.default_rng(seed)
    strands = []
    for s in (-1, 1):
        for _ in range(n):
            t = r.uniform(0, 1)
            u = s * (0.13 + 0.58 * t)
            vc = -0.215 - 0.07 * np.sin(np.pi * min(1, t * 0.85)) - 0.01 * t - lift
            half = (0.045 * (1 - t) + 0.018) * thick
            v = vc + r.uniform(-1, 1) * half
            ang = np.radians(np.interp(t, [0, 0.35, 0.7, 1], [-70, -34, -8, 20]) + r.normal(0, 8) + tilt_out * t)
            x0, y0 = info.pt(u, v)
            L = info.R * length * r.uniform(0.6, 1.15) * (1.05 - 0.4 * t)
            d = np.array([s * np.cos(ang), np.sin(ang)])
            rot = np.radians(info.tilt)
            d = np.array([d[0] * np.cos(rot) - d[1] * np.sin(rot), d[0] * np.sin(rot) + d[1] * np.cos(rot)])
            nrm = np.array([-d[1], d[0]]) * r.normal(0, 0.12) * L
            ts = np.linspace(0, 1, 4)
            strands.append(np.array([[x0 + d[0] * L * q + nrm[0] * q * q, y0 + d[1] * L * q + nrm[1] * q * q] for q in ts]))
    draw_strands(c, strands, colour, width=(1.3, 2.3), alpha=(0.55, 1.0), jitter=16, seed=seed, ss=3, taper=0.25)
