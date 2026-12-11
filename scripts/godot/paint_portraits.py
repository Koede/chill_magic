"""Paint the Portrait Hall's oil portraits (design bible section 13, 'Art identity': painted, stylised, no photographs).
scripts/wing_portrait_hall.gd hangs them in carved frames.

    python scripts/godot/paint_portraits.py      writes godot/CircleRoom/model/wings/tex/portrait_<name>.jpg

Five sleepers, each painted at the aspect of its frame's canvas: the old headmaster (white beard, black gown, red hood),
the cook (cap, apron, pink cheeks), the cat on its cushion (and the same cat with one eye open, which the room swaps in
as you pass), the astronomer (pointed hat, spectacles, a star on the hat) and the young apprentice (braid, green dress, a
sleeping wren on the shoulder). Light comes from the upper left, as from the hall's windows across from them. Every one
is built from soft shapes, shaded, brushed with dabs and a canvas tooth, cracked with a fine craquelure and given a
warm varnish; nothing is a photograph.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "godot" / "CircleRoom" / "model" / "wings" / "tex"
rng = np.random.default_rng(7)
PX = 760          # pixels per metre of canvas


def noise(h, w, sx, sy, r=None):
    r = r or rng
    f = np.fft.fft2(r.normal(size=(h, w)))
    ky, kx = np.fft.fftfreq(h)[:, None], np.fft.fftfreq(w)[None, :]
    out = np.real(np.fft.ifft2(f * np.exp(-((kx * sx) ** 2 + (ky * sy) ** 2) * 8)))
    return np.clip(out / (np.abs(out).max() + 1e-9), -1, 1)


def hx(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float)


class Canvas:
    def __init__(self, w_m, h_m):
        self.w, self.h = int(w_m * PX), int(h_m * PX)
        self.rgb = np.zeros((self.h, self.w, 3))

    def mask(self, fn, blur):
        im = Image.new("L", (self.w, self.h), 0)
        fn(ImageDraw.Draw(im))
        return np.asarray(im.filter(ImageFilter.GaussianBlur(blur)), float)[..., None] / 255

    def fill(self, m, colour, light=0.0):
        """Lay `colour` through mask m; `light` shades it lit from the upper left (+) or from below right (-)."""
        c = hx(colour) if isinstance(colour, str) else np.array(colour, float)
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        g = ((xx / self.w) * -0.55 + (yy / self.h) * -0.45) + 0.5      # 0.5 +- : bright upper left
        shade = 1 + light * (g[..., None] - 0.5) * 1.6
        self.rgb = self.rgb * (1 - m) + c * shade * m

    def poly(self, pts, colour, blur=2.0, light=0.0):
        pts = [(x * self.w, y * self.h) for x, y in pts]
        self.fill(self.mask(lambda d: d.polygon(pts, fill=255), blur), colour, light)

    def ell(self, cx, cy, rx, ry, colour, blur=2.0, light=0.0):
        b = [(cx - rx) * self.w, (cy - ry) * self.h, (cx + rx) * self.w, (cy + ry) * self.h]
        self.fill(self.mask(lambda d: d.ellipse(b, fill=255), blur), colour, light)

    def stroke(self, pts, colour, width, blur=1.2, alpha=1.0):
        pts = [(x * self.w, y * self.h) for x, y in pts]
        m = self.mask(lambda d: d.line(pts, fill=255, width=max(1, int(width * self.w)), joint="curve"), blur) * alpha
        self.fill(m, colour)

    def glaze(self, m_colour, alpha):
        self.rgb = self.rgb * (1 - alpha) + hx(m_colour) * alpha

    def background(self, top, low, window=None):
        t = (np.arange(self.h)[:, None, None] / self.h) ** 1.1
        self.rgb = hx(top) * (1 - t) + hx(low) * t + np.zeros((self.h, self.w, 3))
        self.rgb += 14 * noise(self.h, self.w, 70, 70)[..., None]
        if window:      # a dim curtain fold or a far window glow to give the figure something to sit against
            kind, colour = window
            if kind == "glow":
                self.ell(0.82, 0.3, 0.22, 0.22, colour, blur=60, light=0)
            if kind == "curtain":
                for k in range(5):
                    x = 0.7 + k * 0.06
                    self.stroke([(x, 0), (x + 0.03 * np.sin(k), 0.55), (x - 0.02, 1)], colour, 0.05, blur=14, alpha=0.7)

    def face(self, cx, cy, rx, ry, skin, shadow, blush=0.0, sleep=True, tilt=0.0, nose=1.0, age=0.0):
        """A head, lit upper left, with closed lids, brows, nose and a small mouth. `tilt` leans it (sleepy)."""
        w, h = self.w, self.h
        self.ell(cx, cy + ry * 0.05, rx, ry, shadow, blur=3)
        self.ell(cx - rx * 0.09, cy - ry * 0.04, rx * 0.88, ry * 0.93, skin, blur=9, light=0.5)
        self.ell(cx - rx * 0.28, cy - ry * 0.3, rx * 0.4, ry * 0.3, "#ecc9a2", blur=22, light=0)      # forehead high light
        if blush:
            for sx in (-1, 1):
                self.ell(cx + sx * rx * 0.5, cy + ry * 0.25, rx * 0.26, ry * 0.17, "#d9786a", blur=22 * 1.0, light=0)
            self.rgb = self.rgb * (1 - blush * 0.0) + 0
        ex = rx * 0.42
        ey = cy - ry * 0.02 + tilt * 0.0
        for sx in (-1, 1):
            x0 = cx + sx * ex
            lid = [(x0 + sx * rx * 0.02 + dx * rx * 0.3, ey + (0.035 + 0.045 * (1 - (dx * 2) ** 2)) * ry * (1 if sleep else 0.2)) for dx in np.linspace(-0.5, 0.5, 9)]
            self.stroke(lid, "#3a2418", 0.0065 * 1.1, blur=1.3, alpha=0.95)
            self.stroke([(x, y - ry * 0.07) for x, y in lid], "#a97a62", 0.014, blur=5, alpha=0.5)      # the lid's shadow above the lash line
            self.stroke([(x0 - rx * 0.32, ey - ry * 0.2 + sx * 0.0), (x0, ey - ry * 0.25 - age * 0.01), (x0 + rx * 0.32, ey - ry * 0.17)] if sx > 0 else
                        [(x0 - rx * 0.32, ey - ry * 0.17), (x0, ey - ry * 0.25 - age * 0.01), (x0 + rx * 0.32, ey - ry * 0.2)], "#5a4030", 0.008, blur=2, alpha=0.8)
        self.stroke([(cx + rx * 0.02, ey + ry * 0.05), (cx - rx * 0.05, cy + ry * 0.3 * nose), (cx + rx * 0.1, cy + ry * 0.34 * nose)], "#a8745a", 0.007, blur=3, alpha=0.8)
        self.ell(cx + rx * 0.0, cy + ry * 0.38 * nose, rx * 0.16, ry * 0.05, "#7a4a3a", blur=5)      # under the nose
        self.stroke([(cx - rx * 0.26, cy + ry * 0.6), (cx, cy + ry * 0.64), (cx + rx * 0.24, cy + ry * 0.59)], "#8a4a40", 0.008, blur=1.6)
        self.ell(cx, cy + ry * 0.74, rx * 0.2, ry * 0.07, "#b87a68", blur=8, light=0)      # chin
        if age:
            for k in range(3):
                self.stroke([(cx - rx * 0.6, cy - ry * (0.3 - k * 0.05)), (cx, cy - ry * (0.34 - k * 0.05)), (cx + rx * 0.6, cy - ry * (0.3 - k * 0.05))], "#9a6a55", 0.004, blur=3, alpha=0.3 * age)

    def finish(self, seed):
        r = np.random.default_rng(seed)
        h, w = self.h, self.w
        rgb = self.rgb
        dab = noise(h, w, 5, 2, r) * 0.5 + noise(h, w, 14, 5, r) * 0.5
        tooth = noise(h, w, 1.5, 1.5, r)
        rgb = rgb * (1 + 0.06 * dab + 0.03 * tooth)[..., None]
        # a slow brown darkening round the edges, as old canvases go
        yy, xx = np.mgrid[0:h, 0:w]
        e = ((xx / w - 0.5) ** 2 * 1.1 + (yy / h - 0.5) ** 2 * 0.8) ** 0.9
        rgb = rgb * (1 - 0.8 * e)[..., None]
        # craquelure: a net of fine cracks
        cr = np.zeros((h, w))
        im = Image.new("L", (w, h), 0)
        d = ImageDraw.Draw(im)
        for _ in range(70):
            x, y, a = r.uniform(0, w), r.uniform(0, h), r.uniform(0, 6.28)
            pts = [(x, y)]
            for _ in range(int(r.integers(5, 16))):
                a += r.normal(0, 0.7)
                x, y = x + np.cos(a) * 9, y + np.sin(a) * 9
                pts.append((x, y))
            d.line(pts, fill=255, width=1)
        cr = np.asarray(im.filter(ImageFilter.GaussianBlur(0.7)), float) / 255
        rgb = rgb * (1 - 0.14 * cr)[..., None]
        # varnish: a warm veil, and a bright sheen from the window side
        rgb = rgb * hx("#fff0d8")[None, None, :] / 255 * 1.02 + 6
        out = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8))
        return out


def gown_light(c, pts, colour, fold=0.4):
    c.poly(pts, colour, blur=4, light=0.55)
    for k in range(4):
        x = 0.25 + k * 0.17
        c.stroke([(x, 0.78), (x + 0.03, 0.9), (x - 0.02, 1.0)], "#000000", 0.012, blur=10, alpha=0.35 * fold)


def headmaster():
    c = Canvas(1.02, 1.32)
    c.background("#1d1812", "#3a2a1a", ("curtain", "#4a1c1c"))
    gown_light(c, [(0.02, 1.0), (0.1, 0.72), (0.28, 0.62), (0.72, 0.62), (0.9, 0.72), (0.98, 1.0)], "#15151c")
    c.poly([(0.3, 0.64), (0.5, 0.78), (0.7, 0.64), (0.78, 0.82), (0.5, 0.98), (0.22, 0.82)], "#7a1f22", blur=4, light=0.5)      # the red hood
    c.poly([(0.42, 0.55), (0.58, 0.55), (0.6, 0.68), (0.5, 0.74), (0.4, 0.68)], "#d9b690", blur=5, light=0.4)      # neck
    c.face(0.5, 0.38, 0.17, 0.2, "#d9b08a", "#8a6048", sleep=True, age=1.0)
    c.poly([(0.33, 0.3), (0.5, 0.2), (0.67, 0.3), (0.66, 0.31), (0.34, 0.31)], "#e4e0d8", blur=7, light=0.5)      # white hair
    c.poly([(0.36, 0.5), (0.4, 0.62), (0.5, 0.8), (0.6, 0.62), (0.64, 0.5), (0.6, 0.56), (0.5, 0.6), (0.4, 0.56)], "#ece8e0", blur=6, light=0.6)      # beard
    for k in range(10):
        x = 0.38 + k * 0.025
        c.stroke([(x, 0.58), (x - 0.01 + 0.005 * k, 0.74)], "#b8b0a2", 0.003, blur=1.5, alpha=0.5)
    c.stroke([(0.35, 0.435), (0.65, 0.435)], "#c8c0b0", 0.004, blur=1.2, alpha=0.0)
    c.ell(0.5, 0.13, 0.28, 0.1, "#0e0e12", blur=14)      # a velvet cap, tipped forward in sleep
    c.poly([(0.28, 0.2), (0.4, 0.04), (0.62, 0.05), (0.74, 0.2), (0.5, 0.17)], "#16161e", blur=5, light=0.4)
    return c.finish(1)


def cook():
    c = Canvas(0.82, 1.12)
    c.background("#241a12", "#46301c", ("glow", "#a8642a"))
    c.poly([(0.02, 1.0), (0.08, 0.7), (0.3, 0.6), (0.7, 0.6), (0.92, 0.7), (0.98, 1.0)], "#6a3a30", blur=4, light=0.55)
    c.poly([(0.22, 1.0), (0.26, 0.72), (0.74, 0.72), (0.78, 1.0)], "#e8e0d2", blur=4, light=0.6)      # apron
    c.poly([(0.4, 0.54), (0.6, 0.54), (0.62, 0.66), (0.5, 0.72), (0.38, 0.66)], "#e0ae88", blur=5, light=0.4)
    c.face(0.5, 0.38, 0.19, 0.2, "#e6b794", "#9a6650", blush=1.0, sleep=True)
    c.ell(0.5, 0.18, 0.27, 0.14, "#f0ece4", blur=6, light=0.5)      # cap
    c.ell(0.5, 0.1, 0.2, 0.08, "#faf6ee", blur=8, light=0.5)
    c.poly([(0.3, 0.2), (0.32, 0.4), (0.26, 0.46), (0.28, 0.24)], "#7a4a30", blur=5, light=0.3)      # hair under the cap
    c.poly([(0.7, 0.2), (0.68, 0.4), (0.74, 0.46), (0.72, 0.24)], "#6a3e28", blur=5, light=0.3)
    c.stroke([(0.34, 0.66), (0.5, 0.72), (0.66, 0.66)], "#c8b8a0", 0.012, blur=3, alpha=0.7)      # kerchief
    return c.finish(2)


def cat(awake=False):
    c = Canvas(0.62, 0.82)
    c.background("#1a1612", "#33261a", ("curtain", "#2a3a2c"))
    c.poly([(0.0, 1.0), (0.04, 0.78), (0.3, 0.7), (0.7, 0.7), (0.96, 0.78), (1.0, 1.0)], "#7a2a30", blur=4, light=0.6)      # a velvet cushion
    c.stroke([(0.06, 0.78), (0.3, 0.72), (0.7, 0.72), (0.94, 0.78)], "#d4a850", 0.01, blur=2)      # gold piping
    c.ell(0.5, 0.6, 0.34, 0.2, "#8a8076", blur=5, light=0.6)      # the body, grey tabby
    for k in range(5):
        c.stroke([(0.22 + k * 0.1, 0.45), (0.25 + k * 0.1, 0.58), (0.2 + k * 0.1, 0.7)], "#4a443e", 0.014, blur=3, alpha=0.7)
    c.ell(0.5, 0.36, 0.22, 0.17, "#928880", blur=5, light=0.6)      # head
    c.poly([(0.3, 0.28), (0.3, 0.12), (0.43, 0.22)], "#7a7068", blur=2, light=0.5)      # ears
    c.poly([(0.7, 0.28), (0.7, 0.12), (0.57, 0.22)], "#7a7068", blur=2, light=0.5)
    c.poly([(0.33, 0.25), (0.33, 0.16), (0.4, 0.22)], "#c89a90", blur=2)
    c.poly([(0.67, 0.25), (0.67, 0.16), (0.6, 0.22)], "#c89a90", blur=2)
    c.ell(0.5, 0.45, 0.1, 0.07, "#d8d0c4", blur=6, light=0.5)      # white muzzle
    c.ell(0.5, 0.41, 0.025, 0.018, "#c8786e", blur=1)      # nose
    c.stroke([(0.5, 0.43), (0.5, 0.46), (0.46, 0.475)], "#503832", 0.004, blur=1)
    c.stroke([(0.5, 0.46), (0.54, 0.475)], "#503832", 0.004, blur=1)
    for sx in (-1, 1):
        x = 0.5 + sx * 0.1
        if awake and sx > 0:      # one eye open: amber, with a slit
            c.ell(x, 0.35, 0.045, 0.032, "#e4a830", blur=1.2, light=0)
            c.ell(x, 0.35, 0.008, 0.028, "#12100c", blur=0.8)
            c.stroke([(x - 0.05, 0.325), (x, 0.315), (x + 0.05, 0.325)], "#2a2018", 0.006, blur=1)
        else:
            c.stroke([(x - 0.05, 0.345), (x, 0.365), (x + 0.05, 0.345)], "#2a2018", 0.008, blur=1.1)
        for k in (-1, 0, 1):
            c.stroke([(0.5 + sx * 0.06, 0.45 + k * 0.01), (0.5 + sx * 0.2, 0.44 + k * 0.03)], "#e8e4dc", 0.0025, blur=0.8, alpha=0.8)      # whiskers
    c.stroke([(0.18, 0.62), (0.12, 0.74), (0.3, 0.76)], "#8a8076", 0.05, blur=3)      # tail curled round the cushion
    return c.finish(3)


def astronomer():
    c = Canvas(1.22, 1.52)
    c.background("#0f1220", "#1e2438", ("glow", "#3a4a78"))
    for _ in range(26):      # painted stars on the dark
        x, y, s = rng.uniform(0.04, 0.96), rng.uniform(0.02, 0.5), rng.uniform(0.003, 0.008)
        c.ell(x, y, s, s * (1.22 / 1.52), "#f2e8b8", blur=1.5)
    gown_light(c, [(0.0, 1.0), (0.08, 0.74), (0.28, 0.64), (0.72, 0.64), (0.92, 0.74), (1.0, 1.0)], "#25305a")
    for k in range(8):
        x, y = rng.uniform(0.2, 0.8), rng.uniform(0.78, 0.98)
        c.ell(x, y, 0.012, 0.01, "#d8b858", blur=1.2)
    c.poly([(0.43, 0.56), (0.57, 0.56), (0.6, 0.68), (0.5, 0.74), (0.4, 0.68)], "#d0a47e", blur=5, light=0.4)
    c.face(0.5, 0.4, 0.15, 0.185, "#d6aa84", "#85583f", sleep=True, age=0.5)
    c.poly([(0.36, 0.38), (0.36, 0.56), (0.5, 0.82), (0.64, 0.56), (0.64, 0.38), (0.56, 0.56), (0.5, 0.6), (0.44, 0.56)], "#c8c8cc", blur=6, light=0.6)
    for sx in (-1, 1):      # spectacles pushed up on the sleeping brow
        c.stroke([(0.5 + sx * 0.04, 0.3), (0.5 + sx * 0.11, 0.285), (0.5 + sx * 0.17, 0.3)], "#c8a050", 0.005, blur=1.0)
        self_ring = c.mask(lambda d, sx=sx: d.ellipse([(0.5 + sx * 0.115 - 0.055) * c.w, (0.27 - 0.045) * c.h, (0.5 + sx * 0.115 + 0.055) * c.w, (0.27 + 0.045) * c.h],
                                                      outline=255, width=3), 1.0)
        c.fill(self_ring, "#c8a050")
    c.poly([(0.22, 0.28), (0.78, 0.28), (0.66, 0.2), (0.54, -0.08), (0.46, -0.08), (0.34, 0.2)], "#1c2a58", blur=4, light=0.5)      # the hat
    c.stroke([(0.24, 0.265), (0.76, 0.265)], "#d8b050", 0.012, blur=1.5)
    c.ell(0.5, 0.15, 0.03, 0.025, "#f0d878", blur=2)      # the star on the hat
    return c.finish(4)


def apprentice():
    c = Canvas(0.72, 1.02)
    c.background("#171c14", "#2c3820", ("glow", "#6a8a4a"))
    c.poly([(0.0, 1.0), (0.06, 0.74), (0.28, 0.66), (0.72, 0.66), (0.94, 0.74), (1.0, 1.0)], "#2d5a3c", blur=4, light=0.55)
    c.poly([(0.38, 0.62), (0.62, 0.62), (0.58, 0.76), (0.5, 0.82), (0.42, 0.76)], "#f0e6d0", blur=4, light=0.5)      # white collar
    c.poly([(0.44, 0.56), (0.56, 0.56), (0.58, 0.66), (0.5, 0.71), (0.42, 0.66)], "#e8bf9c", blur=5, light=0.4)
    c.poly([(0.28, 0.2), (0.5, 0.1), (0.72, 0.2), (0.74, 0.46), (0.26, 0.46)], "#6a3a22", blur=6, light=0.4)      # hair behind
    c.face(0.5, 0.38, 0.17, 0.19, "#eac3a0", "#9c6a56", blush=0.6, sleep=True)
    c.poly([(0.32, 0.26), (0.5, 0.14), (0.68, 0.26), (0.6, 0.22), (0.5, 0.2), (0.4, 0.22)], "#7a4426", blur=4, light=0.5)      # fringe
    c.stroke([(0.3, 0.4), (0.26, 0.6), (0.3, 0.82), (0.24, 0.98)], "#7a4426", 0.07, blur=3)      # the braid over the shoulder
    for k in range(6):
        c.stroke([(0.27 - 0.01, 0.46 + k * 0.08), (0.3 + 0.01, 0.5 + k * 0.08)], "#4a2814", 0.01, blur=1.2, alpha=0.6)
    c.ell(0.72, 0.68, 0.07, 0.055, "#7a5a3a", blur=2, light=0.5)      # a sleeping wren on the shoulder
    c.ell(0.78, 0.64, 0.035, 0.03, "#8a6a48", blur=1.5, light=0.5)
    c.stroke([(0.8, 0.645), (0.83, 0.65)], "#3a2a1a", 0.006, blur=0.8)
    c.stroke([(0.65, 0.71), (0.58, 0.74)], "#4a3a28", 0.01, blur=1.5)
    return c.finish(5)


def weave():
    """A tileable plain-weave canvas normal map (256 px, 32 threads across): warp over weft, over and under."""
    n, t = 256, 32
    x = np.arange(n)[None, :] / n * t * np.pi * 2
    y = np.arange(n)[:, None] / n * t * np.pi * 2
    warp = np.sin(x) * (np.sin(y / 2) > 0)
    weft = np.sin(y) * (np.sin(x / 2) <= 0)
    hgt = (warp + weft) * 0.5 + 0.08 * noise(n, n, 3, 3)
    gx = np.roll(hgt, -1, 1) - np.roll(hgt, 1, 1)
    gy = np.roll(hgt, -1, 0) - np.roll(hgt, 1, 0)
    nz = np.ones_like(gx) * 1.8
    ln = np.sqrt(gx ** 2 + gy ** 2 + nz ** 2)
    rgb = np.stack([-gx / ln, gy / ln, nz / ln], -1) * 0.5 + 0.5
    Image.fromarray((rgb * 255).astype(np.uint8)).save(OUT / "canvas_weave.png")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    weave()
    for name, fn in (("headmaster", headmaster), ("cook", cook), ("cat", cat), ("astronomer", astronomer), ("apprentice", apprentice)):
        fn().save(OUT / f"portrait_{name}.jpg", quality=92)
    cat(awake=True).save(OUT / "portrait_cat_awake.jpg", quality=92)
    for f in sorted(OUT.glob("portrait_*.jpg")):
        print(f.name, f.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
