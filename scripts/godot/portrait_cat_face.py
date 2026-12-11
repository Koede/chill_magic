"""Fur helpers, tabby stripes and the cat's head for portrait_cat.py: ears, a hand-sculpted face (closed lids, nose, lips,
whisker pads), whiskers, and the one open amber eye used by the awake frame. Import portrait_kit first (via portrait_cat)."""
import numpy as np

import portrait_kit as K
from portrait_kit import F32


def hexr(t):
    return tuple(K.hx(c) for c in t)


FUR = hexr(("#2c2622", "#86796a", "#dccdb6"))           # grey tabby: dark, mid, light
STRIPE = hexr(("#0c0a09", "#37312c", "#837b70"))
WHITE = hexr(("#6a625c", "#d8d0c4", "#fffaf0"))
PINK = hexr(("#4a2a2e", "#b08078", "#e9c6b8"))


# ------------------------------------------------------------------------------------------------------ shading + fur
def fur_shade(z, overlays=(), warm=0.12, shadow=0.4, k=1.0):
    """Fur underpainting from a height field: grey tabby ramp, with (ramp, mask) overlays for stripes, white and pink."""
    t = K.lambert(K.normals(z, k), 0.3)
    t = t * (1 - 0.45 * np.clip((K.blur(z, 9) - z) * 0.3, 0, 1))
    t = t * (1 - shadow * K.blur(K.cast_shadow(z, 22, 0.8), 1.2))
    col = K.ramp3(t, *FUR, warm)
    for ramp, m in overlays:
        col = col + (K.ramp3(t, *ramp, warm) - col) * m[..., None]
    return col


def extend(under, mask):
    """Spread the underpainting a little beyond its mask so tufts that stick out of the silhouette take fur colour."""
    s = K.blur(under * mask[..., None], 6)
    e = s / (K.blur(mask, 6)[..., None] + 1e-3)
    return under * mask[..., None] + e * (1 - mask[..., None])


def fur(c, rng, mask, under, field, n, steps, step_px, width, seed, length=(0.5, 1.0), tufts=0, light=0.5, roots_mask=None, rim=0):
    """Strand pass: a base layer taking colour from the underpainting, dark gap strands and light ticking, plus edge tufts."""
    src = extend(under, mask)
    ys, xs = np.nonzero((mask if roots_mask is None else roots_mask) > 0.55)
    roots = np.stack([xs, ys], 1).astype(float)[rng.choice(len(ys), min(n, len(ys)), replace=False)]
    st = K.flow_strands(rng, roots, field, steps=steps, step_px=step_px, length=length, wobble=(0.2, 36.0), stop=K.blur(mask, 6), stop_thresh=(0.03, 0.4))
    K.draw_strands(c, st, src, width=width, alpha=(0.6, 1.0), jitter=15, seed=seed, clump=K.noise(c.h, c.w, 12, 28, rng))
    K.draw_strands(c, [s for s in st if rng.random() < 0.14], src, width=(0.8, 1.4), alpha=(0.4, 0.8), jitter=6, lighten=-0.14, seed=seed + 1)
    K.draw_strands(c, [s for s in st if rng.random() < light * 0.35], src, width=(0.8, 1.3), alpha=(0.3, 0.6), jitter=8, lighten=0.13, seed=seed + 2)
    if tufts:          # fur that breaks the silhouette: roots on the edge, flowing out a little
        edge = np.nonzero((mask > 0.25) & (mask < 0.7))
        k = rng.choice(len(edge[0]), min(tufts, len(edge[0])), replace=False)
        tr = np.stack([edge[1][k], edge[0][k]], 1).astype(float)
        tf = K.flow_strands(rng, tr, field, steps=4, step_px=step_px * 1.1, length=(0.5, 1.0), wobble=(0.25, 24.0))
        K.draw_strands(c, tf, src, width=(0.9, 1.7), alpha=(0.5, 0.95), jitter=10, seed=seed + 3)
    if rim:            # window light catching the tips of the fur on the edge that faces the upper left
        gy, gx = np.gradient(K.blur(mask, 3))
        nl = np.hypot(gx, gy) + 1e-6
        ox, oy = -gx / nl, -gy / nl
        lit = (ox * -0.52 + oy * -0.58) / 0.78
        edge = np.nonzero((mask > 0.2) & (mask < 0.8) & (lit > 0.5))
        if len(edge[0]):
            k = rng.choice(len(edge[0]), min(rim, len(edge[0])), replace=False)
            rr = np.stack([edge[1][k], edge[0][k]], 1).astype(float)
            fld = lambda x, y: (ox[np.clip(y.astype(int), 0, c.h - 1), np.clip(x.astype(int), 0, c.w - 1)] * 0.7 + 0.1, oy[np.clip(y.astype(int), 0, c.h - 1), np.clip(x.astype(int), 0, c.w - 1)] * 0.7 + 0.15)
            rs = K.flow_strands(rng, rr, fld, steps=3, step_px=3.2, length=(0.5, 1.0), wobble=(0.25, 24.0))
            K.draw_strands(c, rs, "#f4e6cf", width=(0.8, 1.4), alpha=(0.35, 0.75), jitter=10, seed=seed + 4)
    return st


# -------------------------------------------------------------------------------------------------- stripes and frame
def taper_mask(h, w, pts, w0, w1, blur=1.4):
    """A brush stripe along a polyline, width w0 at the start tapering to w1 at the end (soft edges)."""
    p = np.asarray(K.chaikin(pts, 2, closed=False))
    d = np.gradient(p, axis=0)
    d = d / (np.linalg.norm(d, axis=1, keepdims=True) + 1e-9)
    n = np.stack([-d[:, 1], d[:, 0]], 1)
    wd = (w0 + (w1 - w0) * np.linspace(0, 1, len(p)))[:, None] / 2
    return K.poly_mask(h, w, np.vstack([p + n * wd, (p - n * wd)[::-1]]), blur)


def stripe_set(h, w, specs, rng):
    """Union of tapered stripes with ragged, uneven edges (a tabby's stripes are never ruler-straight)."""
    m = np.zeros((h, w), F32)
    for pts, w0, w1 in specs:
        m = np.maximum(m, taper_mask(h, w, pts, w0, w1))
    n = K.noise(h, w, 8, 8, rng) * 0.5 + K.noise(h, w, 24, 24, rng) * 0.5
    return np.clip(K.smoothstep(0.15, 0.55, m - 0.3 * (n * 0.5 + 0.5)) * (0.85 + 0.15 * n), 0, 1)


def body_stripes(rng, O, hips):
    """Mackerel stripes running down the flanks from the spine, fanning round the body, some broken; and the whorled
    bullseye marks a tabby carries on each haunch (concentric arcs round the hip)."""
    specs = []
    for th in np.linspace(-68, 68, 13) + rng.uniform(-3, 3, 13):
        t0 = rng.uniform(0.0, 0.3)
        for a, b in ((t0, 1.0),) if rng.random() < 0.5 else ((t0, 0.5), (0.58, 1.0)):
            pts = []
            for t in np.linspace(a, b, 7):
                ang = np.radians(th * (1 + 0.18 * t) + 4 * np.sin(t * 5 + th))
                r = 90 + 180 * t
                pts.append((O[0] + r * np.sin(ang), O[1] + r * np.cos(ang)))
            specs.append((pts, rng.uniform(15, 23), rng.uniform(5, 8)))
    for (hx_, hy_), side in zip(hips, (-1, 1)):
        for rad in (24, 44, 64):
            a0 = rng.uniform(95, 125) if side < 0 else rng.uniform(-85, -55)
            span = rng.uniform(130, 170)
            pts = []
            for a in np.radians(np.linspace(a0, a0 + span * (1 if side < 0 else 1), 9) + (0 if side < 0 else 0)):
                rr = rad * (1 + 0.05 * np.sin(a * 3))
                pts.append((hx_ + rr * np.cos(a), hy_ + rr * np.sin(a)))
            specs.append((pts, 10 - rad / 14, 4))
    return specs


class Frame:
    """The head's local frame: u across (+ to the image right), v down, 0 at the head centre, leaning TILT degrees clockwise."""

    def __init__(self, hc, tilt):
        self.hc, self.tilt = hc, tilt
        self.ca, self.sa = np.cos(np.radians(tilt)), np.sin(np.radians(tilt))

    def P(self, u, v):
        return (self.hc[0] + u * self.ca - v * self.sa, self.hc[1] + u * self.sa + v * self.ca)

    def local(self, x, y):
        dx, dy = x - self.hc[0], y - self.hc[1]
        return dx * self.ca + dy * self.sa, -dx * self.sa + dy * self.ca

    def pts(self, q):
        return [self.P(*p) for p in q]

    def poly(self, h, w, q, blur=1.5, smooth=0):
        return K.poly_mask(h, w, self.pts(q), blur, smooth)

    def ell(self, h, w, u, v, rx, ry, blur=1.5):
        x, y = self.P(u, v)
        return K.ell_mask(h, w, x, y, rx, ry, blur, rot=self.tilt)

    def line(self, h, w, q, width, blur=1.0, smooth=0):
        return K.line_mask(h, w, self.pts(q), width, blur, smooth)

    def taper(self, h, w, q, w0, w1, blur=1.2):
        return taper_mask(h, w, self.pts(q), w0, w1, blur)


def make_frame(hc, tilt):
    return Frame(hc, tilt)


# ----------------------------------------------------------------------------------------------------------- the head
HEAD = [(0, -88), (40, -82), (78, -60), (98, -28), (106, 6), (112, 38), (98, 66), (60, 84), (0, 92), (-60, 84), (-98, 66), (-112, 38), (-106, 6), (-98, -28), (-78, -60), (-40, -82)]
LOWER = [(27, -6), (33, 0), (46, 4), (60, 0), (70, -13)]       # the lid line of the right eye (mirror u for the left)
UPPER = [(70, -13), (62, -21), (48, -25), (34, -19), (27, -6)]


def mir(q, s):
    return [(s * u, v) for u, v in q]


def ears(c, rng, F, hm):
    h, w = c.h, c.w
    for s in (-1, 1):
        em = F.poly(h, w, mir([(100, -30), (98, -98), (90, -136), (68, -118), (32, -82)], s), 1.6, smooth=3)
        im = F.poly(h, w, mir([(90, -44), (89, -94), (85, -120), (68, -106), (46, -78)], s), 2.0, smooth=3)
        z = K.inflate(em, 7, 0.7) * 24 - K.inflate(im, 4, 0.8) * 13
        rim = np.clip(em - K.blur(im, 3), 0, 1) * 0.55
        under = fur_shade(z, [(STRIPE, rim), (PINK, im * 0.8)])
        K.drop_shadow(c, em, 6, 8, 8, 0.6)
        c.over(under, em)
        tip, base = np.array(F.P(s * 84, -134)), np.array(F.P(s * 66, -52))
        d = (tip - base) / np.linalg.norm(tip - base)
        fld = lambda x, y, d=d: (np.full_like(x, d[0]), np.full_like(x, d[1]))
        ys, xs = np.nonzero(im > 0.6)
        r = np.stack([xs, ys], 1).astype(float)[rng.choice(len(ys), 420, replace=False)]
        r = r - d * rng.uniform(0, 22, (len(r), 1))
        st = K.flow_strands(rng, r, fld, steps=4, step_px=4.0, length=(0.5, 1.0), wobble=(0.2, 20.0), stop=K.blur(im, 3), stop_thresh=(0.03, 0.3))
        K.draw_strands(c, st, "#eadacb", width=(1.0, 1.8), alpha=(0.5, 0.9), jitter=14, seed=40 + s, taper=0.3)
        ex = fld
        fur(c, rng, em, under, ex, 700, 4, 3.4, (1.1, 2.0), 45 + s, tufts=60, roots_mask=em * (1 - im))


def head(c, rng, F, body_mask):
    """Ears, then the sculpted head: dome, brow, lids, whisker pads, nose, mouth, fur, stripes, whiskers."""
    h, w = c.h, c.w
    P = F.P
    hm = F.poly(h, w, HEAD, 2.0, smooth=3)
    ears(c, rng, F, hm)
    z = K.volume(hm, 44, size=80)
    z += 7 * F.ell(h, w, 0, -42, 70, 28, 14)
    z += 11 * (F.ell(h, w, -32, 42, 36, 25, 9) + F.ell(h, w, 32, 42, 36, 25, 9))
    z += 8 * F.ell(h, w, 0, 70, 30, 16, 8) + 5 * F.ell(h, w, 0, 2, 12, 30, 8)
    z += 8 * F.ell(h, w, 0, 21, 13, 9, 3)
    for s in (-1, 1):
        z -= 9 * F.ell(h, w, s * 47, -8, 28, 17, 9)
        z += 6 * F.ell(h, w, s * 47, -9, 21, 10, 4)
    z += 3.0 * K.noise(h, w, 7, 7, rng)
    # tabby markings: the forehead M, eye liners, cheek stripes
    sp = []
    for u0, u1, v0, v1, a, b in ((0, 0, -92, -42, 10, 3), (-17, -12, -92, -40, 9, 3), (17, 12, -92, -40, 9, 3), (-34, -26, -86, -42, 8, 2.5), (34, 26, -86, -42, 8, 2.5)):
        sp.append((F.pts([(u0, v0), ((u0 + u1) / 2 + 1, (v0 + v1) / 2), (u1, v1)]), a, b))
    for s in (-1, 1):
        for q, a, b in (([(70, -14), (88, -18), (106, -14)], 6, 2), ([(68, 2), (90, 14), (110, 26)], 7, 2), ([(62, 18), (86, 36), (104, 54)], 7, 2),
                        ([(84, -56), (96, -40), (102, -22)], 6, 2), ([(60, -52), (50, -36), (44, -24)], 7, 3), ([(90, 36), (100, 52), (96, 66)], 5, 2)):
            sp.append((F.pts(mir(q, s)), a, b))
    stripes = stripe_set(h, w, sp, rng) * 0.95
    white = np.clip(F.ell(h, w, 0, 44, 62, 36, 16) + F.ell(h, w, 0, 72, 44, 20, 14) + 0.7 * F.ell(h, w, 0, 4, 10, 26, 6), 0, 1)
    halo = (F.ell(h, w, -47, -8, 32, 20, 8) + F.ell(h, w, 47, -8, 32, 20, 8)) * 0.35
    under = fur_shade(z, [(WHITE, np.clip(white * 0.95 + halo, 0, 1)), (STRIPE, stripes * (1 - white * 0.95))])
    yy_, xx_ = np.mgrid[0:h, 0:w].astype(F32)
    u_, v_ = F.local(xx_, yy_)       # window light from the upper left: the far cheek and jaw roll into shade
    under = under * np.clip(1.1 - 0.36 * K.smoothstep(-70, 110, u_) - 0.18 * K.smoothstep(20, 100, v_), 0.55, 1.1)[..., None]
    K.drop_shadow(c, hm, 4, 12, 12, 0.7, receiver=body_mask)
    c.over(under, hm)
    bx, by = P(0, 14)

    def field(x, y):         # short fur radiates from the bridge of the nose
        dx, dy = x - bx, y - by
        ln = np.hypot(dx, dy) + 1e-6
        return dx / ln, dy / ln * 0.9 + 0.2
    fur(c, rng, hm, under, field, 9500, 5, 3.4, (1.0, 1.9), 61, tufts=500, rim=500)
    features(c, rng, F)
    whiskers(c, rng, F)


def features(c, rng, F):
    """Nose, mouth, whisker dots, and the sleeping eyes. All kept crisp through the oil pass."""
    h, w = c.h, c.w
    dark = K.hx("#241512")
    # nose: a small rounded triangle, shaded pink-brown with a wet highlight
    nm = F.poly(h, w, [(-10, 13), (10, 13), (13, 18), (5, 28), (-5, 28), (-13, 18)], 1.0, smooth=3)
    zn = K.inflate(nm, 3.5, 0.7) * 6
    nc = K.shade_height(zn, nm, "#4a2428", "#b8706c", "#f0b8a8", ao=0.3, shadow=0.3, spec=0.3, k=2.0)
    K.drop_shadow(c, nm, 1, 3, 2.5, 0.45)
    c.over(nc, nm)
    rim = np.clip(nm - K.blur(nm, 2.2) * 1.0, 0, 1)
    c.rgb = c.rgb * (1 - 0.5 * rim)[..., None]
    c.keep_add(nm)
    # mouth: philtrum, two small arcs; the soft shadow under the lip
    ml = F.taper(h, w, [(0, 28), (0, 33), (0, 38)], 2.0, 1.4, 0.8)
    for s in (-1, 1):
        ml = np.maximum(ml, F.taper(h, w, mir([(0, 38), (7, 45), (17, 48), (29, 42)], s), 2.6, 1.4, 0.8))
    sh = K.blur(F.ell(h, w, 0, 52, 24, 7, 4), 3)
    c.rgb = c.rgb * (1 - 0.18 * sh)[..., None]
    c.rgb = c.rgb * (1 - 0.88 * ml)[..., None] + K.hx("#3a2222") * 0.88 * ml[..., None]
    c.keep_add(ml)
    # whisker dots
    r = np.random.default_rng(5)
    dots = np.zeros((h, w), F32)
    for s in (-1, 1):
        for row, v in enumerate((36, 44, 52)):
            for col, u in enumerate((20, 31, 42)):
                if r.random() < 0.82:
                    x, y = F.P(s * (u + r.uniform(-2, 2)), v + r.uniform(-2, 2) + col * 1.5)
                    dots = np.maximum(dots, K.ell_mask(h, w, x, y, 1.5, 1.4, 0.7))
    c.rgb = c.rgb * (1 - 0.55 * dots)[..., None] + K.hx("#38302c") * 0.55 * dots[..., None]
    # closed eyes: the lid, its shadow crease, the lash line, the liner flick
    for s in (-1, 1):
        alm = eye_mask(c, F, s)
        lid = K.hx("#b09a8a")
        c.rgb = c.rgb * (1 - 0.14 * alm)[..., None] + lid * 0.14 * alm[..., None]
        crease = F.line(h, w, mir(UPPER, s), 4, 2.0, smooth=2) * alm * 0 + K.blur(F.line(h, w, mir([(68, -14), (60, -24), (48, -29), (34, -23), (26, -9)], s), 3, 1.0, smooth=2), 1.5)
        c.rgb = c.rgb * (1 - 0.32 * crease)[..., None]
        line = F.taper(h, w, mir(LOWER, s), 2.2, 3.4, 0.7)
        line = np.maximum(line, F.taper(h, w, mir([(70, -13), (80, -17), (88, -15)], s), 3.2, 1.0, 0.7))
        under = F.line(h, w, [(s * u, v + 3.2) for u, v in mir(LOWER, s)], 1.6, 0.8, smooth=2)
        c.rgb = c.rgb * (1 - 0.35 * under)[..., None] + K.hx("#e8e0d2") * 0.35 * under[..., None]
        c.rgb = c.rgb * (1 - 0.92 * line)[..., None] + dark * 0.92 * line[..., None]
        c.keep_add(np.maximum(line, alm * 0.5))


def eye_mask(c, F, s, blur=0.8):
    return F.poly(c.h, c.w, mir(LOWER + UPPER[1:-1], s), blur, smooth=2)


def whiskers(c, rng, F):
    """Long pale whiskers sweeping out of the pads (kept below the eyes), and a few short brow whiskers."""
    P = F.P
    out = []
    for s in (-1, 1):
        for i in range(5):
            a = np.array(P(s * (26 + i * 3), 36 + i * 4))
            b = np.array(P(s * (138 + rng.uniform(0, 30)), 26 + (i - 2) * 24 + rng.uniform(-6, 6)))
            ctl = np.array(P(s * 85, 28 + (i - 2) * 9))
            t = np.linspace(0, 1, 22)[:, None]
            out.append((1 - t) ** 2 * a + 2 * (1 - t) * t * ctl + t ** 2 * b)
        for i in range(3):
            a = np.array(P(s * (50 + i * 8), -28 + i * 2))
            b = np.array(P(s * (74 + i * 12), -66 + i * 9))
            ctl = np.array(P(s * (64 + i * 8), -50))
            t = np.linspace(0, 1, 12)[:, None]
            out.append((1 - t) ** 2 * a + 2 * (1 - t) * t * ctl + t ** 2 * b)
    K.draw_strands(c, out, "#e4dccb", width=(0.9, 1.4), alpha=(0.35, 0.7), jitter=8, seed=71, taper=0.05)


# --------------------------------------------------------------------------------------------------- the open eye
def open_eye(c, F, rng):
    """Paint the right eye open on the finished picture: amber iris, vertical slit pupil, catch-lights, lid rims."""
    h, w = c.h, c.w
    orig = c.rgb.copy()
    alm = eye_mask(c, F, 1, 0.9)
    big = np.clip(K.blur(alm, 2.4) * 2.4, 0, 1)
    yy, xx = np.mgrid[0:h, 0:w].astype(F32)
    u, v = F.local(xx, yy)
    u0, v0 = 47.5, -9.0
    r = np.hypot((u - u0) / 22.0, (v - v0) / 17.0)
    th = np.arctan2((v - v0) / 17.0, (u - u0) / 22.0)
    stops = [0.0, 0.3, 0.5, 0.7, 0.9, 1.0, 1.1]
    cols = np.array([hex_(x) for x in ("#f6e690", "#f0d060", "#e8aa2a", "#d0841c", "#a8541a", "#5a2c10", "#2a1408")], F32)
    iris = np.stack([np.interp(r, stops, cols[:, k]) for k in range(3)], -1)
    fib = 1 + 0.16 * np.sin(th * 21 + 3 * np.sin(th * 5) + r * 5) + 0.08 * np.sin(th * 47)
    iris = iris * fib[..., None]
    pup = 1 - K.smoothstep(0.78, 1.12, np.hypot((u - u0) / 3.7, (v - v0) / 15.0))
    col = iris * (1 - pup[..., None]) + K.hx("#08050a") * pup[..., None]
    inner = F.poly(h, w, [(24, -7), (32, -14), (36, -5), (30, 0)], 2.0)
    col = col + (K.hx("#d9a8a0") - col) * (inner * 0.7)[..., None]
    top = K.blur(np.clip(alm - np.roll(alm, 8, 0), 0, 1), 2.2)
    col = col * (1 - 0.62 * top)[..., None]
    bot = K.blur(np.clip(alm - np.roll(alm, -4, 0), 0, 1), 1.6)
    col = col + 38 * bot[..., None] * np.array([1.0, 0.8, 0.45], F32)
    for (cu, cv, ru, rv, a) in ((39.5, -16.5, 4.4, 3.2, 0.95), (55.5, -3.5, 2.2, 1.8, 0.5)):
        cl = F.ell(h, w, cu, cv, ru, rv, 0.9)
        col = col + (np.array([255, 250, 240], F32) - col) * (cl * a)[..., None]
    c.rgb = c.rgb * (1 - big[..., None]) + K.hx("#1c1210") * big[..., None]
    c.rgb = c.rgb * (1 - alm[..., None]) + col * alm[..., None]
    c.keep_add(big)
    # a dark upper liner, a pale lower rim, and fur lapping over the corners so the eye sits in the face
    c.rgb = c.rgb * (1 - 0.9 * F.taper(h, w, UPPER[::-1], 3.2, 1.6, 0.7))[..., None] + K.hx("#140c0a") * 0.9 * F.taper(h, w, UPPER[::-1], 3.2, 1.6, 0.7)[..., None]
    pale = F.line(h, w, [(u_, v_ + 3.4) for u_, v_ in LOWER], 1.8, 0.8, smooth=2)
    c.rgb = c.rgb * (1 - 0.45 * pale)[..., None] + K.hx("#ece4d4") * 0.45 * pale[..., None]
    band = np.nonzero((big > 0.05) & (big < 0.6))
    k = rng.choice(len(band[0]), 90, replace=False)
    roots = np.stack([band[1][k], band[0][k]], 1).astype(float)
    ex, ey = F.P(47, -8)

    def fld(x, y):
        dx, dy = x - ex, y - ey
        ln = np.hypot(dx, dy) + 1e-6
        return dx / ln, dy / ln
    st = K.flow_strands(rng, roots, fld, steps=3, step_px=3.0, length=(0.6, 1.0), wobble=(0.2, 20.0))
    K.draw_strands(c, st, orig, width=(0.9, 1.5), alpha=(0.55, 0.95), jitter=8, seed=83)


def hex_(s):
    return K.hx(s)
