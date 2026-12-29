#!/usr/bin/env python3
"""The small oils in the halls' gilt frames and the tapestries between them (29 Dec 2026), drawn here with PIL.

Every frame in the castle held the same landscape, and the hangings were a dark rug dyed darker, black on the wall. Now:

    oils.jpg         eight little paintings, four across and two down: the sea stacks at dusk, a lighthouse, a teapot and
                     lemons, a wren, the castle in snow, a path in the wood, a boat at its jetty, a cat on a sill
    tapestries.jpg   four woven hangings side by side: the wren and the rowan, the moon and the lighthouse, the apple tree
                     and the hares, two cats and a candle
    leaves.jpg       eight pages by the castle's copyists, four across and two down, two of them not finished: the
                     Scriptorium's desks, its drying lines and its frames (wing_scriptorium.gd)

room_polish.gd hangs them (data/room_polish.json "hangings", and any fancy_picture_frame_01), no two alike side by side.

    python scripts/godot/make_wall_pictures.py
"""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = Path(__file__).resolve().parents[2] / "godot" / "CircleRoom" / "model" / "polish" / "pictures"
FONTS = OUT.parents[2] / "art" / "fonts"
S = 2      # drawn at twice the size
rnd = random.Random(12)


def noise(w, h, s, seed):
    r = np.random.default_rng(seed)
    a = (r.random((max(2, int(h / s) + 2), max(2, int(w / s) + 2))) * 255).astype(np.uint8)
    return np.asarray(Image.fromarray(a).resize((w, h), Image.BICUBIC)).astype(np.float32) / 255.0


def sky(w, h, stops):
    """a flat-banded sky from top to bottom, its bands' edges a little uneven like laid paint"""
    ys = np.linspace(0, 1, h)[:, None] + (noise(w, h, 90, 3) - 0.5) * 0.05
    a = np.zeros((h, w, 3), np.float32)
    ps = [p for p, _ in stops]
    for c in range(3):
        a[..., c] = np.interp(ys, ps, [s[c] for _, s in stops])
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def ridge(d, w, h, y, amp, col, seed, step=26):
    r = random.Random(seed)
    pts = [(0, h)]
    x = 0
    while x <= w + step:
        pts.append((x, y + math.sin(x / w * 5.0 + seed) * amp * 0.5 + r.uniform(-amp, amp) * 0.4))
        x += step
    d.polygon(pts + [(w + step, h)], fill=col)


def fir(d, x, y, t, col):
    for k in range(4):
        yy = y - t * (0.22 * k + 0.1)
        ww = t * (0.3 - 0.06 * k)
        d.polygon([(x - ww, yy), (x + ww, yy), (x, yy - t * 0.38)], fill=col)
    d.rectangle([x - t * 0.03, y - t * 0.12, x + t * 0.03, y], fill=(70, 48, 36))


def stack(d, x, y, w, h, col, light):
    d.polygon([(x - w * 0.5, y), (x - w * 0.42, y - h * 0.5), (x - w * 0.2, y - h * 0.94), (x + w * 0.12, y - h), (x + w * 0.34, y - h * 0.6), (x + w * 0.5, y)], fill=col)
    d.polygon([(x - w * 0.42, y - h * 0.5), (x - w * 0.2, y - h * 0.94), (x - w * 0.02, y - h * 0.98), (x - w * 0.14, y - h * 0.4), (x - w * 0.24, y), (x - w * 0.5, y)], fill=light)


def waves(d, w, y0, y1, col, n, seed):
    r = random.Random(seed)
    for _ in range(n):
        y = r.uniform(y0, y1)
        k = (y - y0) / max(1.0, y1 - y0)
        ln = 20 + 90 * k
        x = r.uniform(-20, w)
        d.line([(x, y), (x + ln, y)], fill=col, width=max(2, int(2 + 4 * k)))


def bird(d, x, y, r, back=(126, 82, 50), belly=(226, 196, 150), dark=(70, 44, 30), flip=1):
    """a wren: round, tail cocked"""
    f = flip
    d.polygon([(x - f * r * 0.7, y - r * 0.1), (x - f * r * 1.35, y - r * 1.15), (x - f * r * 1.05, y - r * 1.3), (x - f * r * 0.35, y - r * 0.5)], fill=dark)
    d.ellipse([x - r, y - r * 0.8, x + r, y + r * 0.85], fill=back)
    d.ellipse([x - r * 0.35 + f * r * 0.2, y - r * 0.2, x + r * 0.55 + f * r * 0.2, y + r * 0.82], fill=belly)
    hx = x + f * r * 0.72
    d.ellipse([hx - r * 0.55, y - r * 1.15, hx + r * 0.55, y - r * 0.05], fill=back)
    d.polygon([(hx + f * r * 0.45, y - r * 0.72), (hx + f * r * 1.05, y - r * 0.6), (hx + f * r * 0.45, y - r * 0.5)], fill=dark)
    d.arc([hx - r * 0.5, y - r * 1.12, hx + r * 0.5, y - r * 0.4], 200 if f > 0 else 230, 320 if f > 0 else 345, fill=belly, width=int(r * 0.12))
    d.ellipse([hx + f * r * 0.1 - r * 0.09, y - r * 0.75, hx + f * r * 0.1 + r * 0.09, y - r * 0.57], fill=(24, 18, 16))
    d.polygon([(x - f * r * 0.85, y - r * 0.15), (x + f * r * 0.15, y - r * 0.3), (x - f * r * 0.1, y + r * 0.35)], fill=dark)
    for s in (-0.15, 0.2):
        d.line([(x + r * s, y + r * 0.8), (x + r * s, y + r * 1.2)], fill=dark, width=max(2, int(r * 0.08)))


def cat(d, x, y, h, col, eye=(236, 196, 80), flip=1):
    """sitting, seen from the front a little turned"""
    f = flip
    d.arc([x - f * h * 0.1 - h * 0.42, y - h * 0.42, x - f * h * 0.1 + h * 0.42, y + h * 0.06], 0 if f < 0 else 60, 120 if f < 0 else 200, fill=col, width=int(h * 0.09))
    d.ellipse([x - h * 0.27, y - h * 0.62, x + h * 0.27, y + h * 0.02], fill=col)
    d.ellipse([x - h * 0.19, y - h * 0.98, x + h * 0.19, y - h * 0.58], fill=col)
    for s in (-1, 1):
        d.polygon([(x + s * h * 0.18, y - h * 0.8), (x + s * h * 0.17, y - h * 1.08), (x + s * h * 0.03, y - h * 0.93)], fill=col)
        d.ellipse([x + s * h * 0.085 - h * 0.035, y - h * 0.82, x + s * h * 0.085 + h * 0.035, y - h * 0.755], fill=eye)


# ---------------------------------------------------------------- the eight oils

def oil(k, w, h):
    im = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(im)
    hz = h * 0.6
    if k == 0:      # sea stacks at dusk
        im = sky(w, h, [(0, (74, 88, 132)), (0.3, (188, 128, 132)), (0.55, (246, 184, 118)), (1, (250, 206, 140))])
        d = ImageDraw.Draw(im)
        d.ellipse([w * 0.58, hz - h * 0.1, w * 0.68, hz + h * 0.035], fill=(255, 236, 184))
        d.rectangle([0, hz, w, h], fill=(78, 98, 128))
        d.polygon([(w * 0.6, hz), (w * 0.66, hz), (w * 0.74, h), (w * 0.5, h)], fill=(214, 164, 126))
        waves(d, w, hz, h, (112, 126, 146), 34, 1)
        stack(d, w * 0.28, hz + h * 0.07, w * 0.2, h * 0.42, (62, 56, 82), (98, 78, 98))
        stack(d, w * 0.44, hz + h * 0.02, w * 0.08, h * 0.2, (84, 74, 100), (124, 96, 108))
        stack(d, w * 0.85, hz + h * 0.03, w * 0.13, h * 0.26, (74, 66, 94), (128, 94, 104))
    elif k == 1:      # a lighthouse
        im = sky(w, h, [(0, (26, 38, 74)), (0.5, (54, 78, 120)), (1, (92, 122, 150))])
        d = ImageDraw.Draw(im)
        for _ in range(46):
            x, y = rnd.uniform(0, w), rnd.uniform(0, hz * 0.8)
            d.ellipse([x, y, x + 4, y + 4], fill=(224, 226, 214))
        lx, ly = w * 0.64, h * 0.27
        beam = Image.new("L", (w, h), 0)
        ImageDraw.Draw(beam).polygon([(lx, ly), (0, h * 0.02), (0, h * 0.36)], fill=120)
        im.paste((252, 232, 168), mask=beam.filter(ImageFilter.GaussianBlur(5)))
        d.rectangle([0, hz, w, h], fill=(34, 62, 88))
        waves(d, w, hz, h, (74, 110, 132), 36, 2)
        d.polygon([(w * 0.4, h), (w * 0.5, hz + h * 0.02), (w * 0.62, hz - h * 0.05), (w * 0.78, hz), (w, hz + h * 0.1), (w, h)], fill=(46, 54, 58))
        d.polygon([(lx - w * 0.045, hz - h * 0.02), (lx + w * 0.045, hz - h * 0.02), (lx + w * 0.03, h * 0.32), (lx - w * 0.03, h * 0.32)], fill=(236, 226, 206))
        for a in (0.38, 0.5):
            d.rectangle([lx - w * 0.037, h * a, lx + w * 0.037, h * (a + 0.055)], fill=(178, 66, 54))
        d.rectangle([lx - w * 0.028, h * 0.24, lx + w * 0.028, h * 0.32], fill=(255, 238, 170))
        d.polygon([(lx - w * 0.038, h * 0.24), (lx + w * 0.038, h * 0.24), (lx, h * 0.17)], fill=(178, 66, 54))
    elif k == 2:      # a teapot and lemons
        d.rectangle([0, 0, w, h], fill=(66, 84, 82))
        d.rectangle([0, h * 0.66, w, h], fill=(176, 126, 82))
        d.polygon([(0, h * 0.72), (w * 0.62, h * 0.66), (w * 0.7, h), (0, h)], fill=(224, 210, 184))
        d.line([(w * 0.1, h * 0.72), (w * 0.2, h)], fill=(196, 180, 154), width=6)
        d.line([(w * 0.42, h * 0.68), (w * 0.5, h)], fill=(196, 180, 154), width=6)
        d.arc([w * 0.16, h * 0.34, w * 0.36, h * 0.7], 80, 285, fill=(44, 92, 124), width=22)
        d.polygon([(w * 0.56, h * 0.62), (w * 0.72, h * 0.36), (w * 0.69, h * 0.33), (w * 0.54, h * 0.46)], fill=(44, 92, 124))
        d.ellipse([w * 0.26, h * 0.32, w * 0.6, h * 0.8], fill=(58, 112, 146))
        d.ellipse([w * 0.3, h * 0.36, w * 0.42, h * 0.6], fill=(110, 164, 190))
        d.ellipse([w * 0.34, h * 0.28, w * 0.52, h * 0.38], fill=(44, 92, 124))
        d.ellipse([w * 0.41, h * 0.21, w * 0.45, h * 0.29], fill=(228, 186, 90))
        for x, y in ((0.7, 0.74), (0.82, 0.8)):
            d.ellipse([w * (x - 0.075), h * (y - 0.085), w * (x + 0.075), h * (y + 0.085)], fill=(226, 180, 50))
            d.ellipse([w * (x - 0.05), h * (y - 0.065), w * (x + 0.01), h * (y - 0.005)], fill=(250, 220, 118))
        d.ellipse([w * 0.86, h * 0.76, w * 0.92, h * 0.8], fill=(86, 118, 62))
    elif k == 3:      # a wren on a briar
        im = sky(w, h, [(0, (196, 206, 190)), (1, (232, 222, 190))])
        d = ImageDraw.Draw(im)
        d.line([(0, h * 0.86), (w * 0.4, h * 0.74), (w * 0.75, h * 0.76), (w, h * 0.6)], fill=(96, 66, 48), width=16, joint="curve")
        d.line([(w * 0.62, h * 0.75), (w * 0.8, h * 0.95)], fill=(96, 66, 48), width=10)
        for x, y in ((0.1, 0.78), (0.24, 0.9), (0.72, 0.66), (0.86, 0.76), (0.92, 0.54), (0.78, 0.98)):
            d.ellipse([w * x - 34, h * y - 18, w * x + 34, h * y + 18], fill=(92, 122, 78))
        for x, y in ((0.16, 0.92), (0.68, 0.88), (0.9, 0.68), (0.06, 0.92)):
            d.ellipse([w * x - 15, h * y - 15, w * x + 15, h * y + 15], fill=(196, 58, 48))
        bird(d, w * 0.46, h * 0.52, h * 0.19)
    elif k == 4:      # the castle in snow
        im = sky(w, h, [(0, (112, 132, 164)), (0.6, (206, 206, 210)), (1, (232, 222, 214))])
        d = ImageDraw.Draw(im)
        ridge(d, w, h, h * 0.62, 26, (168, 182, 202), 3)
        c = (118, 108, 122)
        for x, t, ww in ((0.3, 0.34, 0.07), (0.44, 0.24, 0.09), (0.56, 0.38, 0.12), (0.7, 0.3, 0.065)):
            d.rectangle([w * (x - ww / 2), h * t, w * (x + ww / 2), h * 0.74], fill=c)
            d.polygon([(w * (x - ww * 0.62), h * t), (w * (x + ww * 0.62), h * t), (w * x, h * (t - 0.17))], fill=(236, 238, 242))
            d.rectangle([w * x - 6, h * (t + 0.08), w * x + 6, h * (t + 0.14)], fill=(255, 212, 120))
        d.rectangle([w * 0.3, h * 0.52, w * 0.7, h * 0.76], fill=(136, 124, 134))
        for x in (0.36, 0.42, 0.5, 0.58, 0.64):
            d.rectangle([w * x - 7, h * 0.6, w * x + 7, h * 0.66], fill=(255, 212, 120))
        ridge(d, w, h, h * 0.76, 22, (240, 242, 246), 5)
        for x, y, t in ((0.08, 0.92, 0.36), (0.18, 0.88, 0.26), (0.86, 0.94, 0.4), (0.95, 0.88, 0.28)):
            fir(d, w * x, h * y, h * t, (58, 82, 84))
        for _ in range(70):
            x, y = rnd.uniform(0, w), rnd.uniform(0, h)
            d.ellipse([x, y, x + 6, y + 6], fill=(250, 250, 252))
    elif k == 5:      # a path in the wood
        im = sky(w, h, [(0, (148, 164, 118)), (0.5, (222, 214, 150)), (1, (120, 128, 80))])
        d = ImageDraw.Draw(im)
        for x in (0.3, 0.38, 0.62, 0.7, 0.52):
            d.rectangle([w * x - 10, 0, w * x + 10, h * 0.62], fill=(150, 148, 106))
        ridge(d, w, h, h * 0.6, 18, (106, 122, 74), 7)
        d.polygon([(w * 0.47, h * 0.6), (w * 0.53, h * 0.6), (w * 0.62, h * 0.78), (w * 0.86, h), (w * 0.3, h), (w * 0.44, h * 0.78)], fill=(206, 176, 120))
        for x, ww in ((0.08, 0.1), (0.24, 0.055), (0.8, 0.06), (0.94, 0.11)):
            d.polygon([(w * (x - ww / 2), 0), (w * (x + ww / 2), 0), (w * (x + ww * 0.7), h * 0.9), (w * (x - ww * 0.7), h * 0.9)], fill=(74, 58, 48))
            d.polygon([(w * (x - ww / 2), 0), (w * (x - ww * 0.2), 0), (w * (x - ww * 0.3), h * 0.9), (w * (x - ww * 0.7), h * 0.9)], fill=(106, 84, 62))
        for _ in range(26):
            x, y = rnd.uniform(0, w), rnd.uniform(-10, h * 0.22)
            d.ellipse([x - 60, y - 34, x + 60, y + 34], fill=rnd.choice([(84, 112, 62), (106, 132, 70), (134, 150, 80)]))
        for _ in range(18):
            x = rnd.choice([rnd.uniform(0, w * 0.3), rnd.uniform(w * 0.78, w)])
            y = rnd.uniform(h * 0.85, h)
            for a in (-0.9, -0.45, 0, 0.45, 0.9):
                d.line([(x, y), (x + math.sin(a) * 60, y - math.cos(a) * 60)], fill=(72, 104, 56), width=7)
    elif k == 6:      # a boat at its jetty
        im = sky(w, h, [(0, (150, 190, 200)), (0.6, (226, 226, 206)), (1, (240, 226, 196))])
        d = ImageDraw.Draw(im)
        ridge(d, w, h, h * 0.44, 20, (134, 158, 156), 9)
        d.rectangle([0, h * 0.5, w, h], fill=(94, 150, 156))
        waves(d, w, h * 0.5, h, (150, 190, 186), 34, 5)
        d.polygon([(0, h * 0.72), (w * 0.46, h * 0.62), (w * 0.46, h * 0.67), (0, h * 0.82)], fill=(142, 104, 72))
        for x, y in ((0.12, 0.7), (0.28, 0.66), (0.44, 0.62)):
            d.rectangle([w * x - 8, h * (y - 0.08), w * x + 8, h * (y + 0.2)], fill=(96, 70, 52))
        d.polygon([(w * 0.5, h * 0.7), (w * 0.92, h * 0.66), (w * 0.84, h * 0.84), (w * 0.58, h * 0.85)], fill=(186, 72, 56))
        d.polygon([(w * 0.5, h * 0.7), (w * 0.92, h * 0.66), (w * 0.9, h * 0.71), (w * 0.52, h * 0.745)], fill=(238, 224, 196))
        d.line([(w * 0.7, h * 0.7), (w * 0.7, h * 0.2)], fill=(96, 70, 52), width=9)
        d.polygon([(w * 0.715, h * 0.22), (w * 0.715, h * 0.62), (w * 0.88, h * 0.6)], fill=(244, 236, 214))
        d.polygon([(w * 0.69, h * 0.28), (w * 0.69, h * 0.62), (w * 0.57, h * 0.62)], fill=(226, 212, 184))
        d.line([(w * 0.5, h * 0.71), (w * 0.44, h * 0.62)], fill=(214, 196, 160), width=5)
    else:      # a cat on a sill
        d.rectangle([0, 0, w, h], fill=(150, 84, 66))
        d.rectangle([w * 0.18, h * 0.06, w * 0.82, h * 0.78], fill=(238, 224, 196))
        win = sky(int(w * 0.58), int(h * 0.64), [(0, (44, 58, 104)), (0.7, (108, 110, 150)), (1, (186, 148, 150))])
        im.paste(win, (int(w * 0.21), int(h * 0.1)))
        d.ellipse([w * 0.3, h * 0.16, w * 0.39, h * 0.28], fill=(250, 240, 206))
        for x in (0.45, 0.62, 0.7):
            d.ellipse([w * x, h * 0.2 * (1 + x), w * x + 6, h * 0.2 * (1 + x) + 6], fill=(240, 236, 214))
        d.rectangle([w * 0.495, h * 0.08, w * 0.51, h * 0.76], fill=(238, 224, 196))
        d.rectangle([w * 0.12, h * 0.76, w * 0.88, h * 0.83], fill=(248, 236, 210))
        cat(d, w * 0.6, h * 0.78, h * 0.44, (38, 32, 40))
        d.rectangle([w * 0.27, h * 0.64, w * 0.36, h * 0.76], fill=(190, 110, 70))
        for a in (-0.7, -0.25, 0.25, 0.7):
            d.ellipse([w * 0.315 + math.sin(a) * 60 - 20, h * 0.58 - math.cos(a) * 40 - 20, w * 0.315 + math.sin(a) * 60 + 20, h * 0.58 - math.cos(a) * 40 + 20], fill=(92, 134, 84))
    # the brush: long soft strokes and a little varnish
    a = np.asarray(im).astype(np.float32)
    st = np.asarray(Image.fromarray((np.random.default_rng(k).random((h, w)) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2)).resize((w * 3, h)).crop((w, 0, w * 2, h))).astype(np.float32) / 255.0
    a = a * (1.0 + (st - 0.5)[..., None] * 0.55) * np.array([1.0, 0.985, 0.94])
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


# ---------------------------------------------------------------- the four hangings

def hanging(k, w, h):
    field, band, line = [((196, 148, 74), (110, 46, 40), (238, 214, 160)), ((48, 74, 110), (196, 156, 92), (232, 220, 186)),
                         ((92, 116, 74), (134, 62, 44), (236, 212, 150)), ((158, 74, 52), (44, 66, 78), (238, 206, 140))][k]
    im = Image.new("RGB", (w, h), band)
    d = ImageDraw.Draw(im)
    m = w * 0.13
    d.rectangle([m * 0.28, m * 0.28, w - m * 0.28, h - m * 0.28], outline=line, width=8)
    n = 13
    for i in range(n):      # a border of lozenges
        for x in (m * 0.64, w - m * 0.64):
            y = m + (h - 2 * m) * (i + 0.5) / n
            r = m * 0.24
            d.polygon([(x, y - r * 1.3), (x + r, y), (x, y + r * 1.3), (x - r, y)], fill=line if i % 2 else field)
    for i in range(7):
        for y in (m * 0.64, h - m * 0.64):
            x = m + (w - 2 * m) * (i + 0.5) / 7
            r = m * 0.24
            d.polygon([(x - r * 1.3, y), (x, y - r), (x + r * 1.3, y), (x, y + r)], fill=line if i % 2 else field)
    d.rectangle([m, m, w - m, h - m], fill=field, outline=line, width=8)
    c = w / 2
    if k == 0:      # the wren and the rowan
        d.line([(c + w * 0.16, h - m), (c + w * 0.1, h * 0.66), (c - w * 0.04, h * 0.5), (c - w * 0.2, h * 0.36)], fill=(92, 52, 38), width=26, joint="curve")
        d.line([(c + w * 0.1, h * 0.66), (c + w * 0.24, h * 0.42), (c + w * 0.2, h * 0.24)], fill=(92, 52, 38), width=20, joint="curve")
        for x, y, a in ((-0.22, 0.34, 0.5), (-0.1, 0.42, -0.5), (0.22, 0.24, 0.2), (0.24, 0.38, -0.8), (-0.02, 0.6, 0.9), (0.2, 0.74, -0.9), (-0.24, 0.24, -0.2)):
            for s in range(-3, 4):      # rowan leaves, seven to a stalk
                px, py = c + w * x + math.cos(a) * s * 34, h * y + math.sin(a) * s * 34
                d.ellipse([px - 12, py - 34, px + 12, py + 34], fill=(74, 104, 66))
        for x, y in ((-0.18, 0.5), (0.12, 0.46), (0.06, 0.78), (-0.2, 0.7)):
            for _ in range(9):
                px, py = c + w * x + rnd.uniform(-34, 34), h * y + rnd.uniform(-26, 26)
                d.ellipse([px - 11, py - 11, px + 11, py + 11], fill=(186, 48, 42))
        bird(d, c - w * 0.05, h * 0.355, w * 0.13, flip=1)
        d.ellipse([c - 40, h * 0.13 - 40, c + 40, h * 0.13 + 40], fill=(244, 222, 160))
    elif k == 1:      # the moon and the lighthouse
        d.ellipse([c - w * 0.16, h * 0.13, c + w * 0.16, h * 0.13 + w * 0.32], fill=(240, 226, 180))
        d.ellipse([c - w * 0.07, h * 0.125, c + w * 0.22, h * 0.125 + w * 0.29], fill=field)
        for x, y in ((-0.26, 0.16), (0.27, 0.12), (-0.22, 0.34), (0.26, 0.33), (-0.05, 0.4), (0.12, 0.2)):
            px, py = c + w * x, h * y
            for a in range(4):
                t = a * math.pi / 4
                d.line([(px - math.cos(t) * 18, py - math.sin(t) * 18), (px + math.cos(t) * 18, py + math.sin(t) * 18)], fill=(240, 226, 180), width=5)
        d.polygon([(c - w * 0.05, h * 0.74), (c + w * 0.05, h * 0.74), (c + w * 0.032, h * 0.47), (c - w * 0.032, h * 0.47)], fill=(236, 226, 206))
        for y in (0.52, 0.6, 0.68):
            d.rectangle([c - w * 0.044, h * y, c + w * 0.044, h * (y + 0.03)], fill=(178, 66, 54))
        d.rectangle([c - w * 0.03, h * 0.43, c + w * 0.03, h * 0.47], fill=(255, 226, 130))
        d.polygon([(c - w * 0.045, h * 0.43), (c + w * 0.045, h * 0.43), (c, h * 0.4)], fill=(178, 66, 54))
        for s in (-1, 1):
            d.polygon([(c + s * w * 0.04, h * 0.45), (c + s * w * 0.35, h * 0.41), (c + s * w * 0.35, h * 0.49)], fill=(214, 190, 122))
        d.polygon([(c - w * 0.2, h * 0.78), (c - w * 0.1, h * 0.73), (c + w * 0.12, h * 0.73), (c + w * 0.22, h * 0.78)], fill=(70, 62, 60))
        for r in range(4):      # the sea in scallops
            y = h * 0.775 + r * h * 0.03
            for i in range(-4, 5):
                x = c + (i + 0.5 * (r % 2)) * w * 0.095
                if abs(x - c) < w * 0.33:
                    d.ellipse([x - w * 0.05, y, x + w * 0.05, y + h * 0.05], fill=(84, 134, 150), outline=(212, 222, 206), width=5)
        d.rectangle([m, h - m, w - m, h - m + 8], fill=line)
        d.rectangle([m + 8, h - m - h * 0.012, w - m - 8, h - m - 2], fill=(84, 134, 150))
    elif k == 2:      # the apple tree and the hares
        d.rectangle([m + 8, h * 0.78, w - m - 8, h - m - 8], fill=(66, 88, 54))
        d.polygon([(c - 30, h * 0.8), (c + 30, h * 0.8), (c + 18, h * 0.4), (c - 18, h * 0.4)], fill=(98, 64, 44))
        for s in (-1, 1):
            d.line([(c, h * 0.56), (c + s * w * 0.2, h * 0.42)], fill=(98, 64, 44), width=18)
            d.line([(c, h * 0.46), (c + s * w * 0.14, h * 0.3)], fill=(98, 64, 44), width=16)
        for x, y, r in ((0, 0.2, 0.17), (-0.18, 0.28, 0.14), (0.18, 0.28, 0.14), (-0.22, 0.4, 0.11), (0.22, 0.4, 0.11), (0, 0.34, 0.16)):
            d.ellipse([c + w * (x - r), h * y - w * r, c + w * (x + r), h * y + w * r], fill=(58, 86, 52))
        for x, y in ((0, 0.16), (-0.12, 0.22), (0.13, 0.21), (-0.24, 0.3), (0.24, 0.3), (-0.05, 0.3), (0.08, 0.32), (-0.2, 0.41), (0.2, 0.42), (0, 0.41)):
            d.ellipse([c + w * x - 21, h * y - 21, c + w * x + 21, h * y + 21], fill=(200, 60, 46))
        for s in (-1, 1):      # a hare each side, sitting up
            x, y = c + s * w * 0.22, h * 0.83
            col = (214, 184, 138)
            d.ellipse([x - 48, y - 120, x + 48, y + 6], fill=col)
            d.ellipse([x - s * 22 - 36, y - 186, x - s * 22 + 36, y - 112], fill=col)
            for e in (-10, 16):
                d.ellipse([x - s * 14 + e - 11, y - 268, x - s * 14 + e + 11, y - 160], fill=col)
            d.ellipse([x - s * 40 - 6, y - 158, x - s * 40 + 6, y - 146], fill=(50, 34, 28))
            d.ellipse([x + s * 44 - 20, y - 36, x + s * 44 + 20, y + 4], fill=(244, 234, 210))
        for i in range(9):
            x, y = m + 40 + (w - 2 * m - 80) * i / 8, h * (0.85 + 0.03 * (i % 2))
            d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=(240, 214, 140))
    else:      # two cats and a candle
        for i in range(24):
            a = i * math.tau / 24
            d.polygon([(c + math.cos(a - 0.05) * w * 0.1, h * 0.3 + math.sin(a - 0.05) * w * 0.1), (c + math.cos(a + 0.05) * w * 0.1, h * 0.3 + math.sin(a + 0.05) * w * 0.1),
                       (c + math.cos(a) * w * (0.3 if i % 2 else 0.22), h * 0.3 + math.sin(a) * w * (0.3 if i % 2 else 0.22))], fill=(236, 186, 92))
        d.polygon([(c - 34, h * 0.32), (c + 34, h * 0.32), (c, h * 0.2)], fill=(255, 232, 160))
        d.ellipse([c - 34, h * 0.29, c + 34, h * 0.29 + 68], fill=(255, 232, 160))
        d.rectangle([c - 30, h * 0.37, c + 30, h * 0.66], fill=(244, 232, 206))
        d.rectangle([c - 90, h * 0.66, c + 90, h * 0.69], fill=(222, 176, 88))
        d.polygon([(c - 60, h * 0.69), (c + 60, h * 0.69), (c + 24, h * 0.8), (c - 24, h * 0.8)], fill=(222, 176, 88))
        d.rectangle([m + 8, h * 0.8, w - m - 8, h - m - 8], fill=(108, 46, 38))
        for s, col in ((-1, (42, 36, 44)), (1, (232, 196, 140))):
            cat(d, c + s * w * 0.21, h * 0.81, h * 0.24, col, eye=(120, 170, 110) if s > 0 else (240, 200, 90), flip=-s)
    # the weave: ribs across, threads down, wool that has faded unevenly
    a = np.asarray(im).astype(np.float32)
    yy, xx = np.mgrid[0:h, 0:w]
    rib = 0.93 + 0.07 * np.sin(yy * math.tau / 10.0 + (np.floor(xx / 8.0) % 2) * math.pi)
    fade = 0.92 + 0.16 * noise(w, h, 220, 40 + k)
    a = a * (rib * fade)[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


# ------------------------------------------------------------------ the copyists' leaves (the Scriptorium)

INKS = {"red": (158, 46, 34), "blue": (38, 66, 132), "green": (54, 104, 70), "gold": (212, 166, 62), "brown": (62, 44, 30)}
LEAVES = [      # initial, its colour, the words, how much is done (1 all of it), what sits in the margin
    ("L", "blue", "avender biscuits, a dozen. Take of butter as much as two eggs weigh, and of lavender as much as you dare. Rub it with sugar until it smells of a windowsill in July. Add flour. Add a little more. Roll it out no thicker than a coin that you would not miss, cut it into moons, and bake them until the kitchen goes quiet. Do not stand and watch. They know.", 0.763, "tuesday"),
    ("O", "red", "wls do not carry letters because they are told to. They carry them because they like to be thanked by name, and because it is a fine thing to be expected somewhere. Always say the name. If you do not know it, say Madam, and look sorry. Keep a crust in the left pocket and never, in any weather, a mouse in the right.", 1.0, "bird"),
    ("T", "green", "he castle has as many stairs as it wants. Those who count them going up should not count them coming down. If a stair creaks, greet it. If it does not creak, greet it anyway, for it may be shy. No one has ever been lost here. Several people have been elsewhere for a while.", 1.0, "snail"),
    ("W", "red", "hen the rain comes from the sea it comes in at the east window first. Put down the blue bowl, and then the copper one, and then sit. It plays best at dusk. The tune is older than the roof, and it is considered good manners to hum the low part.", 1.0, "bird"),
    ("A", "blue", "comet was seen over the lighthouse on the ninth night of the goose moon, by three students, a cook, and a gull. The gull was the first to say so. It had a tail like a dropped ribbon. We have drawn it here from the cook's account, which was the longest.", 1.0, "comet"),
    ("M", "green", "oss for a cough. Mint for a bad letter. Fern seed to be overlooked, but only by aunts. Wild thyme beneath the pillow for a dream with a door in it. Gather them in the morning, ask first, and leave the bee the last one.", 1.0, "sprig"),
    ("B", "red", "e it known that the third drawer sticks. It has always stuck. It was made to stick by a person who loved you before you were born and wished you to stop, now and then, and pull, and laugh.", 0.42, None),
    ("S", "blue", "", 0.0, None),
]


def leaf_page(k, w, h):
    """one page of parchment: ruled lines, a painted initial, the words as far as the copyist has got"""
    S = 2
    W, H = w * S, h * S
    im = Image.new("RGB", (W, H), (236, 222, 190))
    n = noise(W, H, 90, 400 + k)
    a = np.asarray(im).astype(float) * (0.93 + 0.12 * n[..., None])
    im = Image.fromarray(np.clip(a, 0, 255).astype("uint8"))
    d = ImageDraw.Draw(im)
    r = random.Random(900 + k)
    ch, col, words, done, extra = LEAVES[k]
    c = INKS[col]
    font = ImageFont.truetype(str(FONTS / "EBGaramond-Italic-Variable.ttf"), 27 * S)
    big = ImageFont.truetype(str(FONTS / "EBGaramond-Italic-Variable.ttf"), 92 * S)
    x0, y0, x1, y1 = 46 * S, 50 * S, W - 40 * S, H - 60 * S
    step = 33 * S
    for y in range(y0 + step, y1 + 1, step):
        d.line([(x0 - 8 * S, y), (x1 + 8 * S, y)], fill=(206, 184, 150), width=1)
    for x in (x0 - 6 * S, x1 + 6 * S):
        d.line([(x, y0 - 14 * S), (x, y1 + 14 * S)], fill=(206, 184, 150), width=1)
    bw = 92 * S      # the initial's box, three lines deep
    bh = step * 3 - 6 * S
    if k != 7:
        d.rectangle([x0, y0 + 4 * S, x0 + bw, y0 + 4 * S + bh], fill=c, outline=INKS["gold"], width=3 * S)
        for i in range(26):      # white vine work
            px, py = x0 + r.randint(8, bw // S - 8) * S, y0 + r.randint(10, bh // S - 6) * S
            q = r.randint(4, 8) * S
            d.arc([px - q, py - q, px + q, py + q], r.randint(0, 200), r.randint(210, 380), fill=tuple(min(255, v + 80) for v in c), width=S)
        bb = d.textbbox((0, 0), ch, font=big)
        d.text((x0 + (bw - bb[2] - bb[0]) / 2 + S, y0 + 4 * S + (bh - bb[3] - bb[1]) / 2 + S), ch, font=big, fill=(60, 40, 20))
        d.text((x0 + (bw - bb[2] - bb[0]) / 2, y0 + 4 * S + (bh - bb[3] - bb[1]) / 2), ch, font=big, fill=INKS["gold"])
    else:      # a page only ruled, its letter drawn in lead
        d.rectangle([x0, y0 + 4 * S, x0 + bw, y0 + 4 * S + bh], outline=(150, 140, 126), width=S)
        d.text((x0 + 24 * S, y0 - 2 * S), ch, font=big, fill=(188, 172, 146))
    if done > 0:      # a vine down the margin from the initial
        px, py = x0 - 22 * S, y0 + bh
        for i in range(int(46 * min(1.0, done + 0.1))):
            qx, qy = x0 - 22 * S + 7 * S * math.sin(i * 0.55), y0 + bh + i * (y1 - y0 - bh) / 46
            d.line([(px, py), (qx, qy)], fill=INKS["green"], width=2 * S)
            if i % 4 == 1:
                s = 1 if i % 8 == 1 else -1
                d.ellipse([qx + s * 5 * S - 4 * S, qy - 3 * S, qx + s * 5 * S + 4 * S, qy + 3 * S], fill=INKS[r.choice(["red", "blue", "gold", "green"])])
            px, py = qx, qy
    y = y0 + 4 * S
    line = 0
    text = words[: int(len(words) * done)]
    toks = text.split(" ")
    i = 0
    while i < len(toks) and y + step < y1:
        x = x0 + (bw + 9 * S if line < 3 else 0)
        while i < len(toks):
            wd = d.textlength(toks[i] + " ", font=font)
            if x + wd > x1 + 6 * S:
                break
            d.text((x, y - 1 * S), toks[i], font=font, fill=INKS["brown"] if not (line == 0 and i < 2) else c)
            x += wd
            i += 1
        y += step
        line += 1
    if extra == "cat":
        cat(d, x1 - 40 * S, y1 + 34 * S, 40 * S, (70, 58, 48))
    elif extra == "tuesday":      # the copyist's joke, and who told them
        note = ImageFont.truetype(str(FONTS / "EBGaramond-Italic-Variable.ttf"), 23 * S)
        d.text((x0, y1 + 4 * S), "Do NOT attempt on a Tuesday.", font=note, fill=INKS["red"])
        cat(d, x1 - 26 * S, y1 + 34 * S, 40 * S, (70, 58, 48))
    elif extra == "bird":
        bird(d, x1 - 40 * S, y1 + 16 * S, 13 * S)
    elif extra == "snail":
        d.line([(x1 - 76 * S, y1 + 32 * S), (x1 - 26 * S, y1 + 32 * S)], fill=INKS["brown"], width=4 * S)
        d.ellipse([x1 - 66 * S, y1 + 2 * S, x1 - 36 * S, y1 + 32 * S], fill=INKS["gold"], outline=INKS["brown"], width=S)
        d.arc([x1 - 60 * S, y1 + 8 * S, x1 - 42 * S, y1 + 26 * S], 0, 300, fill=INKS["brown"], width=2 * S)
        for s in (0, 7):
            d.line([(x1 - 27 * S, y1 + 31 * S), (x1 - (22 - s) * S, y1 + 18 * S)], fill=INKS["brown"], width=2 * S)
    elif extra == "comet":
        for i in range(7):
            d.line([(x1 - 30 * S, y1 - 20 * S), (x1 - (150 - 9 * i) * S, y1 + (2 + 7 * i) * S)], fill=INKS["gold"], width=S)
        d.ellipse([x1 - 40 * S, y1 - 30 * S, x1 - 20 * S, y1 - 10 * S], fill=INKS["red"], outline=INKS["gold"], width=2 * S)
    elif extra == "sprig":
        for i in range(5):
            q = (x1 - 40 * S + 4 * S * math.sin(i), y1 + 38 * S - i * 11 * S)
            for s in (-1, 1):
                d.ellipse([q[0] + s * 9 * S - 8 * S, q[1] - 4 * S, q[0] + s * 9 * S + 8 * S, q[1] + 4 * S], fill=INKS["green"])
    return im.resize((w, h), Image.LANCZOS)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    w, h = 512, 384
    im = Image.new("RGB", (w * 4, h * 2))
    for k in range(8):
        im.paste(oil(k, w * S, h * S).resize((w, h), Image.LANCZOS), ((k % 4) * w, (k // 4) * h))
    im.save(OUT / "oils.jpg", quality=88)
    w, h = 512, 924
    im = Image.new("RGB", (w * 4, h))
    for k in range(4):
        im.paste(hanging(k, w * S, h * S).resize((w, h), Image.LANCZOS), (k * w, 0))
    im.save(OUT / "tapestries.jpg", quality=87)
    w, h = 420, 588
    im = Image.new("RGB", (w * 4, h * 2))
    for k in range(8):
        im.paste(leaf_page(k, w, h), ((k % 4) * w, (k // 4) * h))
    im.save(OUT / "leaves.jpg", quality=88)
    for n in ("oils", "tapestries", "leaves"):
        print(n, Image.open(OUT / f"{n}.jpg").size, (OUT / f"{n}.jpg").stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
