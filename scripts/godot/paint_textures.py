"""Paint the castle halls' stylised surface pictures (design bible section 13, 'Art identity'): soft, seamless, drawn joints
and grain, no photographs. They are neutral; scripts/castle.gd gives each its palette colour.

    python scripts/godot/paint_textures.py        writes godot/CircleRoom/model/wings/tex/paint_<family>.jpg
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = Path(__file__).resolve().parents[2] / "godot" / "CircleRoom" / "model" / "wings" / "tex"
FONT = Path(__file__).resolve().parents[2] / "godot" / "CircleRoom" / "art" / "fonts" / "IMFellEnglish-Regular.ttf"
N = 512
rng = np.random.default_rng(7)


def noise(sx, sy):
    """Seamless soft noise, -1 to 1, its blobs about sx by sy pixels."""
    f = np.fft.fft2(rng.normal(size=(N, N)))
    ky, kx = np.meshgrid(np.fft.fftfreq(N), np.fft.fftfreq(N), indexing="ij")
    out = np.real(np.fft.ifft2(f * np.exp(-((kx * sx) ** 2 + (ky * sy) ** 2) * 8)))
    return np.clip(out / (np.abs(out).max() + 1e-9), -1, 1)


def save(name, v, tint=None):
    """v: how light each pixel is, 0 to 1. tint: per-pixel warmth, -1 to 1."""
    v = np.clip(v, 0, 1)
    t = np.zeros_like(v) if tint is None else tint
    rgb = np.stack([v * (1 + 0.05 * t), v, v * (1 - 0.06 * t)], axis=-1)
    Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).save(OUT / f"paint_{name}.jpg", quality=88)


def grain():
    """Timber: long soft streaks up the picture, as the web's oak runs."""
    u = np.arange(N)[None, :] / N
    wob = noise(60, 400) * 0.035
    rings = 0.5 + 0.5 * np.sin(2 * np.pi * (14 * (u + wob) + 1.2 * noise(40, 500)))
    return 0.88 - 0.13 * rings ** 3 + 0.04 * noise(6, 220) + 0.02 * noise(90, 260)


def drawn(paint, blur=1.2):
    """A layer drawn with PIL at double size, wrapped at the edges, 0 to 1."""
    im = Image.new("L", (N * 2, N * 2), 0)
    paint(ImageDraw.Draw(im))
    tiled = Image.new("L", (N * 6, N * 6))
    for x in range(3):
        for y in range(3):
            tiled.paste(im, (x * N * 2, y * N * 2))
    tiled = tiled.resize((N * 3, N * 3), Image.LANCZOS).filter(ImageFilter.GaussianBlur(blur))
    return np.asarray(tiled.crop((N, N, N * 2, N * 2)), float) / 255


def blocks(rows, edges, jitter):
    """Masonry: each course's blocks as (x0, y0, x1, y1, shade) in 0..1, rounded, with room for a joint."""
    out, y = [], 0.0
    heights = np.array(rows) / sum(rows)
    for k, h in enumerate(heights):
        xs = np.sort((np.array(edges[k % len(edges)]) + jitter * k) % 1.0)
        for a, b in zip(xs, np.append(xs[1:], xs[0] + 1)):
            out.append((a, y, b, y + h, rng.uniform(0.0, 1.0)))
        y += h
    return out


def masonry(name, rows, edges, jitter, joint, dark):
    bl = blocks(rows, edges, jitter)
    g, r = joint * N * 2, 16

    def face(d, shade):
        for a, y0, b, y1, s in bl:
            for dx in (-1, 0, 1):
                d.rounded_rectangle([(a + dx) * N * 2 + g, y0 * N * 2 + g, (b + dx) * N * 2 - g, y1 * N * 2 - g], r, fill=int(255 * shade(s)))

    body = drawn(lambda d: face(d, lambda s: 1.0), 1.4)
    tone = drawn(lambda d: face(d, lambda s: 0.35 + 0.65 * s), 1.0)
    lit = np.roll(body, (2, 2), (0, 1)) - np.roll(body, (-2, -2), (0, 1))
    stone = 0.74 + 0.20 * (tone - 0.35) + 0.05 * noise(50, 50) + 0.03 * noise(12, 12) - 0.07 * lit
    save(name, dark + (stone - dark) * body, (tone - 0.6) * body + 0.4 * noise(80, 80))


# ---------------------------------------------------------------- the founders' portrait (entrance hall): asleep, eyes open, yawning

def founders():
    """Ansel Wren the carpenter, Ingrid Marrow who carved the runes, Corin Sallow the star-reader: painted, dozing in the
    lamplight, each head leaning its own way. Upside down, as the web room's picture is laid."""
    K, W, H_ = 2, 512, 692
    ink = (38, 24, 16)

    def soft(size, draw, blur):
        m = Image.new("L", size, 0)
        draw(ImageDraw.Draw(m))
        return m.filter(ImageFilter.GaussianBlur(blur * K))

    def glaze(im, colour, mask, k):
        im.paste(Image.new("RGB", im.size, colour), (0, 0), mask.point(lambda v: int(v * k)))

    def mix(a, b, t):
        return tuple(int(x + (y - x) * t) for x, y in zip(a, b))

    def head(state, skin, hair, kind, look):
        S = 260 * K
        im, al = Image.new("RGB", (S, S), skin), Image.new("L", (S, S), 0)
        c, d, a = S // 2, ImageDraw.Draw(im), ImageDraw.Draw(al)
        e = lambda dr, x, y, rx, ry, f: dr.ellipse([c + (x - rx) * K, c + (y - ry) * K, c + (x + rx) * K, c + (y + ry) * K], fill=f)
        poly = lambda dr, pts, f: dr.polygon([(c + x * K, c + y * K) for x, y in pts], fill=f)
        dark, light = mix(skin, (70, 30, 18), 0.45), mix(skin, (255, 226, 180), 0.4)
        # neck, ears, the head: a brow, cheeks and a chin rather than one egg
        for dr, f in ((a, 255), (d, mix(skin, dark, 0.5))):
            poly(dr, [(-20, 30), (20, 30), (26, 92), (-26, 92)], f)
        for x in (-47, 47):
            e(a, x, 6, 9, 15, 255); e(d, x, 6, 9, 15, mix(skin, dark, 0.3))
        for dr, f in ((a, 255), (d, skin)):
            e(dr, 0, -18, 46, 46, f); e(dr, 0, 8, 47, 42, f); e(dr, 0, 34, 31, 32, f)
        glaze(im, dark, soft((S, S), lambda m: (poly(m, [(18, -70), (70, -70), (70, 90), (8, 90), (30, 40)], 255)), 16), 0.55)
        glaze(im, light, soft((S, S), lambda m: e(m, -20, -18, 20, 26, 255), 12), 0.6)
        for x in (-24, 25):
            glaze(im, (190, 84, 60), soft((S, S), lambda m, x=x: e(m, x, 22, 14, 10, 255), 8), 0.45)
        glaze(im, dark, soft((S, S), lambda m: (e(m, -18, -4, 15, 8, 255), e(m, 18, -4, 15, 8, 255)), 5), 0.5)      # the eyes are set in
        d = ImageDraw.Draw(im)
        # nose: its shadow, its tip, a nostril
        glaze(im, dark, soft((S, S), lambda m: poly(m, [(3, -8), (13, 20), (2, 25), (-2, 20)], 255), 2.5), 0.75)
        glaze(im, light, soft((S, S), lambda m: e(m, -2, 16, 5, 6, 255), 2), 0.7)
        d = ImageDraw.Draw(im)
        lw = lambda n: max(1, int(n * K))
        arc = lambda x, y, rx, ry, a0, a1, f, n: d.arc([c + (x - rx) * K, c + (y - ry) * K, c + (x + rx) * K, c + (y + ry) * K], a0, a1, fill=f, width=lw(n))
        brow = mix(hair, ink, 0.45)
        for s in (-1, 1):
            x = 18 * s
            poly(d, [(x - 13, -15 - (2 if s > 0 else 0)), (x, -20), (x + 13, -15 - (2 if s < 0 else 0)), (x, -16)], brow)
            if state == 1:
                e(d, x, -3, 10, 6, ink); e(d, x, -2.4, 9, 5, (226, 214, 190)); e(d, x + look, -2.4, 4.4, 4.8, (74, 92, 70)); e(d, x + look, -2.4, 2.2, 2.6, ink); e(d, x + look - 1.4, -4, 1, 1, (255, 250, 235))
                arc(x, -2, 10, 7, 190, 350, ink, 2.2)
            else:
                e(d, x, -3, 11, 7, mix(skin, dark, 0.35)); arc(x, -4, 11, 7, 15, 165, ink, 2.4); arc(x, -8, 11, 7, 20, 160, mix(skin, dark, 0.8), 1.2)
        lips = mix(skin, (150, 56, 48), 0.55)
        if state == 2:
            e(d, 0, 41, 10, 13, (70, 22, 18)); e(d, 0, 47, 7, 5, (158, 74, 64)); arc(0, 41, 11, 14, 0, 360, lips, 2.5)
        else:
            poly(d, [(-14, 37), (-5, 34.5), (0, 36), (5, 34.5), (14, 37), (6, 41.5), (-6, 41.5)], lips); d.line([(c - 14 * K, c + 37 * K), (c, c + 38 * K), (c + 14 * K, c + 37 * K)], fill=mix(lips, ink, 0.6), width=lw(1.6))
        hd, hl = mix(hair, ink, 0.45), mix(hair, (255, 236, 200), 0.28)
        strands = lambda pts, n, f: [d.line([(c + (p + (q - p) * t) * K, c + y * K) for (p, q, y) in pts], fill=f, width=lw(1.4), joint="curve") for t in np.linspace(0, 1, n)]
        if kind == "beard":       # bald crown, long white beard and moustache
            for dr, f in ((a, 255), (d, hair)):
                poly(dr, [(-46, 2), (-38, 34), (-22, 30), (-8, 28), (8, 28), (22, 30), (38, 34), (46, 2), (47, 40), (34, 84), (12, 112), (-10, 112), (-32, 86), (-47, 40)], f)
                e(dr, -44, -14, 11, 20, f); e(dr, 44, -14, 11, 20, f)
            if state == 2:
                e(d, 0, 44, 10, 12, (70, 22, 18))
            strands([(-40, 40, 36), (-34, 34, 70), (-14, 14, 108)], 13, hd); strands([(-38, 38, 40), (-30, 30, 72), (-10, 10, 104)], 8, hl)
            poly(d, [(0, 27), (14, 25), (30, 36), (16, 35), (0, 32), (-16, 35), (-30, 36), (-14, 25)], hl)
        elif kind == "braid":     # dark hair drawn back, a braid over the shoulder
            for dr, f in ((a, 255), (d, hair)):
                poly(dr, [(-56, 34), (-58, -20), (-42, -60), (-14, -74), (14, -74), (42, -60), (58, -20), (54, 34), (45, 30), (46, -6), (36, -32), (6, -46), (-22, -38), (-42, -10), (-46, 30)], f)
                for k in range(7):
                    e(dr, -52 - (k % 2) * 4 + k, 24 + k * 13, 12 - k * 0.6, 10, f if k % 2 else (f if dr is a else mix(hair, hl, 0.5)))
            [arc(0, 4, 52, 74 - n, 200, 340, hl, 1.4) for n in (4, 10, 16, 22)]
        else:                      # grey hair and beard, a soft blue cap
            for dr, f in ((a, 255), (d, hair)):
                e(dr, -44, 4, 9, 24, f); e(dr, 44, 4, 9, 24, f)
                poly(dr, [(-40, 34), (-20, 46), (0, 50), (20, 46), (40, 34), (30, 62), (8, 76), (-8, 76), (-30, 62)], f)
            strands([(-28, 28, 52), (-8, 8, 74)], 9, hd)
            cap = (44, 62, 104)
            for dr, f in ((a, 255), (d, cap)):
                poly(dr, [(-54, -18), (-50, -44), (-26, -74), (14, -84), (46, -72), (64, -44), (54, -18), (0, -30)], f)
            glaze(im, (20, 28, 56), soft((S, S), lambda m: poly(m, [(10, -84), (64, -50), (54, -18), (20, -28)], 255), 8), 0.8)
            d = ImageDraw.Draw(im); poly(d, [(-55, -14), (-50, -28), (0, -38), (50, -28), (55, -14), (0, -25)], (176, 138, 62)); e(d, -12, -58, 5, 5, (214, 176, 92))
        return im, al.filter(ImageFilter.GaussianBlur(0.6 * K))

    for state in range(3):
        rng2 = np.random.default_rng(3)
        y, x = np.mgrid[0:H_ * K, 0:W * K] / K
        glow = np.exp(-(((x - 170) / 260) ** 2 + ((y - 210) / 300) ** 2))[..., None]
        back = np.array([34, 24, 18]) + glow * np.array([72, 50, 28])
        im = Image.fromarray(np.clip(back, 0, 255).astype(np.uint8))
        d = ImageDraw.Draw(im)
        # a window behind them: the sea and the island they landed on
        d.rectangle([372 * K, 40 * K, 490 * K, 210 * K], fill=(58, 80, 98)); d.rectangle([372 * K, 150 * K, 490 * K, 210 * K], fill=(38, 58, 72))
        d.polygon([(388 * K, 152 * K), (410 * K, 118 * K), (428 * K, 112 * K), (452 * K, 132 * K), (470 * K, 152 * K)], fill=(44, 56, 52))
        for t in (372, 430, 490):
            d.line([(t * K, 40 * K), (t * K, 210 * K)], fill=(54, 38, 26), width=5 * K)
        for t in (40, 125, 210):
            d.line([(372 * K, t * K), (490 * K, t * K)], fill=(54, 38, 26), width=5 * K)

        def figure(cx, top, wide, robe, collar):
            d = ImageDraw.Draw(im)
            dk, lt = mix(robe, (12, 8, 6), 0.55), mix(robe, (255, 220, 160), 0.16)
            sh = [(cx - 28, top + 92), (cx - wide * 0.72, top + 132), (cx - wide, top + 210), (cx - wide * 1.06, H_), (cx + wide * 1.06, H_), (cx + wide, top + 210), (cx + wide * 0.72, top + 132), (cx + 28, top + 92)]
            mask = soft(im.size, lambda m: m.polygon([(a * K, b * K) for a, b in sh], fill=255), 1.5)
            glaze(im, robe, mask, 1.0)
            for k, (f, off, w) in enumerate([(dk, 0.55, 20), (lt, -0.5, 14), (dk, -0.12, 10), (dk, 0.86, 22), (lt, 0.3, 8), (dk, -0.8, 12)]):
                fold = soft(im.size, lambda m: m.line([((cx + off * wide * 0.5) * K, (top + 150) * K), ((cx + off * wide * 0.85) * K, (top + 330) * K), ((cx + off * wide) * K, H_ * K)], fill=255, width=w * K), 6)
                glaze(im, f, Image.fromarray(np.minimum(np.asarray(fold), np.asarray(mask))), 0.75)
            d = ImageDraw.Draw(im)
            d.polygon([((cx + a) * K, (top + b) * K) for a, b in [(-44, 104), (-20, 84), (0, 150), (20, 84), (44, 104), (6, 190), (-6, 190)]], fill=collar)
            d.polygon([((cx + a) * K, (top + b) * K) for a, b in [(-20, 84), (20, 84), (0, 150)]], fill=mix(collar, (20, 12, 8), 0.5))

        def place(cx, top, skin, hair, kind, lean, look, size=1.0):
            h, m = head(state, skin, hair, kind, look)
            n = int(h.width * size)
            h, m = h.resize((n, n), Image.LANCZOS).rotate(lean, Image.BICUBIC), m.resize((n, n), Image.LANCZOS).rotate(lean, Image.BICUBIC)
            im.paste(h, (int(cx * K - n / 2), int((top + 40) * K - n / 2)), m)

        figure(118, 236, 112, (52, 74, 66), (150, 128, 92)); place(122, 226, (182, 124, 92), (46, 28, 18), "braid", -7, 2)
        figure(400, 244, 112, (48, 58, 98), (120, 104, 84)); place(396, 232, (158, 104, 78), (120, 112, 104), "cap", 8, -2)
        figure(258, 150, 142, (92, 58, 42), (168, 140, 100)); place(258, 148, (190, 130, 96), (206, 196, 178), "beard", -3, 1, 1.08)
        d = ImageDraw.Draw(im)
        # Ansel's hands, folded over his carpenter's plane
        for sx in (-1, 1):
            d.polygon([((258 + sx * a) * K, b * K) for a, b in [(120, 420), (70, 470), (26, 478), (30, 520), (84, 520), (132, 470)]], fill=(82, 50, 36))
        d.rounded_rectangle([196 * K, 498 * K, 322 * K, 526 * K], 6 * K, fill=(146, 98, 52)); d.rectangle([250 * K, 476 * K, 262 * K, 500 * K], fill=(150, 154, 156)); d.rounded_rectangle([196 * K, 498 * K, 322 * K, 506 * K], 3 * K, fill=(178, 128, 72))
        for hx in (226, 284):
            d.ellipse([(hx - 24) * K, 478 * K, (hx + 24) * K, 516 * K], fill=(184, 124, 92))
            for f in range(4):
                d.rounded_rectangle([(hx - 22 + f * 11) * K, 488 * K, (hx - 13 + f * 11) * K, 516 * K], 4 * K, fill=mix((184, 124, 92), (110, 60, 40), 0.12 * f), outline=(120, 70, 50))
        # old varnish: warm, darker toward the edges, the faintest crackle
        edge = np.clip(np.hypot((x - 256) / 300, (y - 300) / 420), 0, 1.4)[..., None]
        arr = np.asarray(im, float) * (1.04 - 0.42 * edge ** 2) * np.array([1.0, 0.95, 0.84])
        im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
        d = ImageDraw.Draw(im)
        for cx, t in ((118, "I. M."), (258, "A. W."), (400, "C. S.")):
            d.text((cx * K, 660 * K), t, fill=(196, 158, 84), anchor="mm", font=ImageFont.truetype(str(FONT), 26 * K))
        im = im.resize((W, H_), Image.LANCZOS)
        im.transpose(Image.FLIP_TOP_BOTTOM).save(OUT / f"paint_founders_{state}.jpg", quality=90)


def dent():
    """The great door's dent from a storm-driven log: a shallow hollow, lit from above, not a hole."""
    n = 256
    y, x = np.mgrid[0:n, 0:n] / n * 2 - 1
    r = np.hypot(x * (1 + 0.12 * np.sin(5 * np.arctan2(y, x))), y * (1 + 0.1 * np.sin(3 * np.arctan2(y, x) + 1)))
    hollow = np.clip(1 - r, 0, 1) ** 0.6
    shade = np.clip(-y, -1, 1) * np.exp(-((r - 0.62) / 0.24) ** 2)      # the top lip in shade, the bottom lip catching light
    # kept faint and close to the door's own brown: a strong pale lip read as an orange blob from across the hall
    a = np.clip(0.30 * hollow + 0.30 * np.abs(shade), 0, 1) * (r < 1)
    v = np.where(shade < -0.12, 1.0, 0.0)
    rgb = np.stack([52 + 60 * v, 30 + 36 * v, 18 + 22 * v], -1)
    Image.fromarray(np.dstack([rgb, a * 235]).astype(np.uint8), "RGBA").filter(ImageFilter.GaussianBlur(2)).save(OUT / "paint_dent.png")


def rug():
    """The Entrance Hall's rug, 1.8 by 2.0 m, in the palette's wools: borders, a field of small crosses, and an
    eight-point star that answers the compass rose it reaches to. Already coloured."""
    w, h, k = 896, 1024, 2
    oxblood, deep, mustard, cream, moss, teal = (108, 52, 46), (74, 34, 32), (185, 138, 60), (222, 208, 180), (79, 98, 56), (47, 100, 112)
    im = Image.new("RGB", (w * k, h * k), deep)
    d = ImageDraw.Draw(im)

    def ring(inset, colour):
        d.rectangle([inset * k, inset * k, (w - inset) * k - 1, (h - inset) * k - 1], fill=colour)

    def poly(points, colour):
        d.polygon([(x * k, y * k) for x, y in points], fill=colour)

    def diamond(x, y, rx, ry, colour):
        poly([(x - rx, y), (x, y - ry), (x + rx, y), (x, y + ry)], colour)

    ring(14, cream); ring(24, moss); ring(44, cream); ring(50, mustard); ring(122, cream); ring(128, deep); ring(144, oxblood)
    # the broad border: diamonds turn about, with a pip between each pair
    for along, across in ((w, h), (h, w)):
        count = round((along - 172) / 64)
        step = (along - 172) / count
        for i in range(count + 1):
            u = 86 + i * step
            for v in (86, across - 86):
                x, y = (u, v) if along == w else (v, u)
                diamond(x, y, 27, 27, deep if i % 2 else teal)
                diamond(x, y, 17, 17, cream if i % 2 else mustard)
                diamond(x, y, 7, 7, oxblood)
                if i < count:
                    px, py = (u + step / 2, v) if along == w else (v, u + step / 2)
                    diamond(px, py, 6, 6, deep)
    # the field's little crosses
    for row, y in enumerate(range(190, h - 170, 58)):
        for x in range(190 + (row % 2) * 29, w - 170, 58):
            for rx, ry in ((9, 3), (3, 9)):
                d.rectangle([(x - rx) * k, (y - ry) * k, (x + rx) * k, (y + ry) * k], fill=(150, 92, 66))
    # corner pieces and the star
    cx, cy = w / 2, h / 2
    for sx in (1, -1):
        for sy in (1, -1):
            x, y = cx - sx * (cx - 144), cy - sy * (cy - 144)
            poly([(x, y), (x + sx * 150, y), (x, y + sy * 150)], cream)
            poly([(x, y), (x + sx * 136, y), (x, y + sy * 136)], moss)
            poly([(x, y), (x + sx * 66, y), (x, y + sy * 66)], mustard)
    diamond(cx, cy, 262, 318, cream); diamond(cx, cy, 250, 304, moss); diamond(cx, cy, 214, 262, deep)

    def star(points, outer, inner, turn, colour):
        angles = [turn + i * np.pi / points for i in range(points * 2)]
        poly([(cx + np.sin(a) * (inner if i % 2 else outer), cy - np.cos(a) * (inner if i % 2 else outer)) for i, a in enumerate(angles)], colour)

    star(8, 178, 96, np.pi / 8, teal)
    star(4, 206, 62, np.pi / 4, mustard)
    star(4, 236, 58, 0.0, cream)
    for r, colour in ((50, deep), (38, mustard), (20, oxblood), (8, cream)):
        d.ellipse([(cx - r) * k, (cy - r) * k, (cx + r) * k, (cy + r) * k], fill=colour)
    rgb = np.asarray(im.resize((w, h), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.8)), float)
    # wool: rows of knots, patches the dye took differently, and the middle walked a little pale
    own = np.random.default_rng(11)
    knots = 1 + 0.045 * np.sin(np.arange(h) * np.pi / 3)[:, None] + 0.03 * np.sin(np.arange(w) * np.pi / 4)[None, :]
    patch = np.asarray(Image.fromarray((own.random((16, 14)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255 - 0.5
    fleck = own.normal(0, 0.025, (h // 2, w // 2)).repeat(2, 0).repeat(2, 1)
    y, x = np.mgrid[0:h, 0:w]
    worn = np.exp(-(((x - cx) / 210) ** 2 + ((y - cy) / 520) ** 2))
    rgb = rgb * (knots + 0.10 * patch + fleck)[..., None]
    rgb += (np.array([196, 170, 140]) - rgb) * (0.10 * worn)[..., None]
    Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).save(OUT / "paint_rug.jpg", quality=90)


def main():
    save("plaster", 0.93 + 0.035 * noise(110, 70) + 0.018 * noise(26, 18) + 0.01 * noise(7, 7), 0.4 * noise(150, 150))
    g = grain()
    save("timber", g, 0.3 * noise(120, 300))
    # plain boards, six across
    edge = drawn(lambda d: [d.line([(k * N / 3, 0), (k * N / 3, N * 2)], fill=255, width=7) for k in range(7)], 1.0)
    tone = np.repeat(np.array([0.0, 0.05, -0.03, 0.03, -0.05, 0.02]), N // 6 + 1)[:N][None, :]
    save("boards", g + tone - 0.36 * edge, 0.3 * noise(120, 300))
    # raised panels, two across and one up
    def frame(d, inset, width):
        for x in (0, N):
            d.rectangle([x + inset, inset, x + N - inset, N * 2 - inset], outline=255, width=width)
    deep, lip = drawn(lambda d: frame(d, 92, 12), 1.6), drawn(lambda d: frame(d, 150, 8), 2.0)
    seam = drawn(lambda d: [d.line([(x, 0), (x, N * 2)], fill=255, width=5) for x in (0, N, N * 2)], 0.8)
    save("panel", g - 0.30 * deep + 0.12 * np.roll(deep, (5, 5), (0, 1)) - 0.12 * lip + 0.08 * np.roll(lip, (3, 3), (0, 1)) - 0.22 * seam, 0.3 * noise(120, 300))
    masonry("slate", [1.1, 0.8, 1.2, 0.9], [[0.0, 0.34, 0.72], [0.14, 0.55, 0.83], [0.03, 0.45, 0.66]], 0.07, 0.006, 0.42)
    masonry("stone", [1, 1.15, 0.9, 1.1, 0.95, 1.05], [[0.0, 0.28, 0.61], [0.12, 0.47, 0.79], [0.2, 0.52, 0.7]], 0.11, 0.008, 0.52)
    save("weave", 0.90 + 0.04 * np.sin(np.arange(N)[None, :] * 2 * np.pi * 64 / N) * np.sin(np.arange(N)[:, None] * 2 * np.pi * 64 / N) + 0.03 * noise(60, 60))
    founders()
    dent()
    rug()
    for f in sorted(OUT.glob("paint_*.*g")):
        print(f.name, f.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
