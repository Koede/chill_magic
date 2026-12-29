"""The drawn things in three hand-dressed rooms (29 Dec 2026): what geometry is too coarse for, drawn here with PIL.

    castle_map    the Cartographer's secret map, 7.8 x 1.82 m of paper round three walls of his closet (west, north, east,
                  left to right as you stand in the room and turn), one JPEG a wall. The castle on the north sheet is the real
                  one: every room of data/castle.json where it stands and the size it is, ground floor in brown ink, above it
                  in blue, below it in green. It prints where the pins go (wing_cartographers_closet.gd PINS)
    charm_board   the Charms blackboard: the three charms of First Charms for Gentle Hands with their own runes
    star_rug      the round rug under the crystal ball: the star-glass dome's constellations
    charm_papers  one sheet of small pictures: tarot backs and faces, homework, a spellbook's open pages, a chart

    chute_chalk   the patch of bare plaster in the Copyists' Chute and what is chalked on it
    chute_letters the four painted capitals hung along it, W R E N, the copyists' samples

    great_map     the map on the Cartographer's table, five inks and three hands: the castle's real plan again, the way to the
                  round tower, four pencilled crosses, a cat's paws across the wet ink. Prints where the pins go
                  (wing_cartographers_room.gd PINS)
    globe         the skin of the globe in the corner
    charts        one sheet of the charts on his walls and hung from his ceiling: the coast, the stars (star_glass.gd's
                  own figures), the castle cut through from the cellars to the roofs, the cats' wing, the wood

    python scripts/godot/make_dress_pictures.py
"""
import json
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
GAME = ROOT / "godot" / "CircleRoom"
OUT = GAME / "model" / "polish" / "pictures"
FELL = str(GAME / "art/fonts/IMFellEnglish-Regular.ttf")
HAND = str(GAME / "art/fonts/Caveat-Variable.ttf")
rng = np.random.default_rng(29)
rnd = random.Random(29)


def font(path, px, weight=None):
    f = ImageFont.truetype(path, int(px))
    if weight:
        f.set_variation_by_axes([weight])
    return f


def blobs(w, h, s, seed=1):
    """soft noise 0..1, its blobs about s pixels across"""
    r = np.random.default_rng(seed)
    a = r.random((max(2, int(h / s) + 2), max(2, int(w / s) + 2)))
    im = Image.fromarray((a * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    return np.asarray(im).astype(np.float32) / 255.0


def paper(w, h, base, seed=1, stain=0.1):
    """a sheet of old paper: mottled, a little fibre, browner in patches"""
    n = blobs(w, h, 260, seed) * 0.5 + blobs(w, h, 60, seed + 1) * 0.3 + blobs(w, h, 9, seed + 2) * 0.2
    k = 1.0 + (n - 0.5) * stain * 2.0
    k = k + (np.random.default_rng(seed).random((h, w)) - 0.5) * 0.02
    a = np.stack([np.clip(b * k ** p, 0, 255) for b, p in zip(base, (0.8, 1.0, 1.35))], -1)
    return Image.fromarray(a.astype(np.uint8))


def wobble(pts, amp=1.6, step=14.0):
    """a ruled line as a pen draws it: broken into short steps, each a hair off"""
    out = []
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(1, int(math.hypot(x1 - x0, y1 - y0) / step))
        for i in range(n):
            t = i / n
            out.append((x0 + (x1 - x0) * t + rnd.uniform(-amp, amp), y0 + (y1 - y0) * t + rnd.uniform(-amp, amp)))
    out.append(pts[-1])
    return out


def ink(d, pts, col, w, amp=1.6):
    d.line(wobble(pts, amp), fill=col, width=int(w), joint="curve")


def text(d, xy, s, f, col, anchor="mm"):
    d.text(xy, s, font=f, fill=col, anchor=anchor)


# ------------------------------------------------------------------ the map

PPM = 660      # pixels a metre
WALL_H = 1.82
SHEETS = [("w", 2.4), ("n", 3.0), ("e", 2.4)]
BROWN = (92, 58, 34)
BLUE = (52, 76, 122)
GREEN = (62, 98, 74)
RED = (150, 46, 36)
PENCIL = (74, 72, 72)


def castle_map():
    W = int(sum(s[1] for s in SHEETS) * PPM)
    H = int(WALL_H * PPM)
    im = paper(W, H, (226, 201, 150), 3, 0.13)
    d = ImageDraw.Draw(im, "RGBA")
    x_n = int(2.4 * PPM)      # where the north sheet starts
    k = 0.0181 * PPM      # pixels to a metre of castle
    cx, cy = x_n + 1.5 * PPM, H * 0.475
    mx, mz = 1.0, -14.0      # the castle's middle

    def at(x, z):
        return (cx + (x - mx) * k, cy + (z - mz) * k)

    # the coast: the sea lies south and east, the land's edge runs under the cliff garden and up the east side
    shore = [(-1000, H * 0.80), (0, H * 0.79), (W * 0.1, H * 0.84), (W * 0.2, H * 0.86), at(-52, 30), at(-34, 24), at(-22, 25), at(-14, 36), at(-4, 43), at(12, 42),
             at(24, 40), at(30, 27), at(46, 22), at(60, 21), at(72, 8), at(77, -14), at(74, -38), at(80, -54), at(83, -80), at(84, -100)]
    fine = []
    for a, b in zip(shore, shore[1:]):
        n = max(2, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 26))
        for i in range(n):
            t = i / n
            fine.append((a[0] + (b[0] - a[0]) * t + rnd.uniform(-9, 9), a[1] + (b[1] - a[1]) * t + rnd.uniform(-9, 9)))
    sea = fine + [(fine[-1][0], -200), (W + 200, -200), (W + 200, H + 200), (-1000, H + 200)]
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(sea, fill=255)
    wash = Image.new("RGB", (W, H), (118, 152, 152))
    im.paste(Image.blend(im, wash, 0.42), (0, 0), mask)
    d = ImageDraw.Draw(im, "RGBA")
    for off, a, w in ((0, 255, 5), (15, 120, 3), (32, 80, 2), (52, 50, 2)):      # the shoreline, and its echoes out to sea
        d.line([(x + off * 0.7, y + off * 0.8) for x, y in fine], fill=(*BROWN, a), width=w, joint="curve")
    px = mask.load()
    for _ in range(420):      # waves
        x, y = rnd.randrange(20, W - 60), rnd.randrange(10, H - 20)
        if px[x, y] and px[min(W - 1, x + 40), y] and px[max(0, x - 40), max(0, y - 40)]:
            d.arc([x, y, x + 18, y + 10], 200, 340, fill=(60, 92, 100, 130), width=2)
            d.arc([x + 17, y, x + 35, y + 10], 200, 340, fill=(60, 92, 100, 130), width=2)

    rooms = json.load(open(GAME / "data" / "castle.json"))["rooms"]
    box = {}
    for n, r in rooms.items():
        if r.get("at") and r.get("size") and n not in ("forest", "corvain", "rooftops", "moonwell-pavilion"):
            (x, y, z), (w, _, dd) = r["at"], r["size"]
            box[n] = (x, z, x + w, z + dd, y)
    keep_l, keep_t = at(-56, 0)[0], at(0, -58)[1]
    keep_r, keep_b = at(72, 0)[0], at(0, 40)[1]

    def tree(x, y, s):
        d.line([(x, y), (x, y - s * 0.4)], fill=(*BROWN, 220), width=3)
        for j in range(3):
            yy = y - s * (0.3 + j * 0.28)
            ww = s * (0.42 - j * 0.1)
            d.polygon([(x - ww, yy), (x + ww, yy), (x, yy - s * 0.42)], fill=(104, 128, 88, 225), outline=(*BROWN, 230))

    trees = []
    road = [(x_n + 1.68 * PPM, 0), (x_n + 1.60 * PPM, 0.07 * PPM), (x_n + 1.65 * PPM, 0.16 * PPM), at(8.5, -48)]
    for _ in range(5200):      # the forest, north and west, thinning towards the walls and the shore
        x, y = rnd.randrange(12, W - 12), rnd.randrange(46, H - 12)
        if px[x, y] or px[min(W - 1, x + 46), min(H - 1, y + 30)]:
            continue
        if keep_l - 40 < x < keep_r + 40 and keep_t - 6 < y < keep_b + 30:
            continue
        if abs(x - (x_n + 1.64 * PPM)) < 70 and y < keep_t + 20:
            continue
        if 0.30 * PPM < x < 1.62 * PPM and 0.20 * PPM < y < 0.72 * PPM:      # the title's clearing
            continue
        if any((x - a) ** 2 + ((y - b) * 1.6) ** 2 < 34 ** 2 for a, b, _ in trees):
            continue
        trees.append((x, y, rnd.uniform(34, 52)))
    for x, y, s in sorted(trees, key=lambda t: t[1]):
        tree(x, y, s)
    ink(d, road, (*BROWN, 220), 4)
    ink(d, [(x + 16, y) for x, y in road], (*BROWN, 220), 4)

    small = font(HAND, 25, 600)
    mid = font(HAND, 32, 600)
    # below the floor first, then the ground floor, then what stands above it
    for level in (-1, 0, 1):
        for n, (x0, z0, x1, z1, y) in sorted(box.items(), key=lambda e: e[1][4]):
            lv = -1 if y < -0.5 else (0 if y < 4.0 else 1)
            if lv != level or n in ("cartographers-closet", "copyists-chute", "tune-barrel", "adjourned-game", "playhouse", "vine-house", "cove-lamp", "seal-slip", "tube-exchange", "hour-bay", "weather-bellows"):
                continue
            a, b = at(x0, z0), at(x1, z1)
            col = {-1: GREEN, 0: BROWN, 1: BLUE}[lv]
            court = n in ("garden", "tree-court", "apiary-court", "herb-garth", "orchard-court", "founders-court", "washing-court", "sea-terrace", "fountain-court", "cliff-garden")
            fill = (128, 150, 96, 120) if court else ((186, 140, 92, 105) if lv == 0 else None)
            if fill:
                d.rectangle([a, b], fill=fill)
            ring = [a, (b[0], a[1]), b, (a[0], b[1]), a]
            if lv == -1:      # dashed: under your feet
                for p, q in zip(ring, ring[1:]):
                    L = math.hypot(q[0] - p[0], q[1] - p[1])
                    for i in range(int(L / 13)):
                        t0, t1 = i * 13 / L, min(1.0, (i * 13 + 8) / L)
                        d.line([(p[0] + (q[0] - p[0]) * t0, p[1] + (q[1] - p[1]) * t0), (p[0] + (q[0] - p[0]) * t1, p[1] + (q[1] - p[1]) * t1)], fill=(*col, 235), width=3)
            else:
                ink(d, ring, (*col, 245), 5 if lv == 0 else 3, 1.0)
                if lv == 0 and not court:
                    ink(d, [(p[0] + s[0], p[1] + s[1]) for p, s in zip(ring, ((6, 6), (-6, 6), (-6, -6), (6, -6), (6, 6)))], (*col, 120), 2, 0.8)
            if court:
                for _ in range(int((b[0] - a[0]) * (b[1] - a[1]) / 2600)):
                    x, y2 = rnd.uniform(a[0] + 8, b[0] - 8), rnd.uniform(a[1] + 8, b[1] - 8)
                    d.ellipse([x - 5, y2 - 5, x + 5, y2 + 5], fill=(92, 122, 74, 190), outline=(*BROWN, 160))
    names = {"entrance-hall": "Great Stair", "dining-hall": "Dining Hall", "library": "The Library", "garden": "the Garden", "founders-court": "Founders' Court",
             "hall-of-hours": "Hall of Hours", "herb-garth": "Herb Garth", "sea-terrace": "Sea Terrace", "orchard-court": "Orchard", "lecture-hall": "Lectures",
             "spell-gallery": "Spells", "observatory": "Observatory", "common-room": "Common Room", "tree-court": "Tree Court", "apiary-court": "Bees",
             "cartographers-room": "me", "potion-lab": "Potions", "washing-court": "Washing", "cliff-garden": "Cliff Garden", "fountain-court": "Fountain"}
    for n, s in names.items():
        x0, z0, x1, z1, _ = box[n]
        p = at((x0 + x1) / 2, (z0 + z1) / 2)
        f = small if (x1 - x0) * k < 150 else mid
        l, t, r, b = d.textbbox(p, s, font=f, anchor="mm")
        d.rounded_rectangle([l - 4, t - 1, r + 4, b + 1], 6, fill=(232, 210, 164, 205))
        text(d, p, s, f, (*BROWN, 255))
    # the round tower, with a heart by it
    p = at(-4.7, -3.3)
    d.ellipse([p[0] - 27, p[1] - 27, p[0] + 27, p[1] + 27], fill=(214, 186, 134, 255), outline=(*BLUE, 255), width=5)
    h = (p[0], p[1] - 2)
    d.polygon([(h[0], h[1] + 13), (h[0] - 13, h[1] - 3), (h[0] - 7, h[1] - 11), (h[0], h[1] - 4), (h[0] + 7, h[1] - 11), (h[0] + 13, h[1] - 3)], fill=(*RED, 255))

    # the west sheet: the title, in the first hand, with its flourish
    big = font(FELL, 84)
    text(d, (0.96 * PPM, 0.34 * PPM), "WRENHAVEN", big, (*BROWN, 255))
    text(d, (0.96 * PPM, 0.46 * PPM), "as it really is", font(FELL, 50), (*BROWN, 255))
    ink(d, [(0.46 * PPM, 0.54 * PPM), (1.46 * PPM, 0.54 * PPM)], (*BROWN, 220), 3)
    text(d, (0.96 * PPM, 0.585 * PPM), "not for visitors", font(HAND, 40, 600), (*RED, 235))
    text(d, (0.8 * PPM, 1.62 * PPM), "the cove road, and Corvain", font(HAND, 44, 600), (*BLUE, 235))
    # the east sheet: a wind rose, a sea serpent asleep, the legend of the inks, a note in the third hand
    rx, ry, rr = x_n + (3.0 + 1.62) * PPM, 0.52 * PPM, 0.25 * PPM
    for q in (rr * 1.02, rr * 0.96, rr * 0.42):
        d.ellipse([rx - q, ry - q, rx + q, ry + q], outline=(*BROWN, 230), width=3)
    for i in range(32):      # rhumb lines out over the sea
        a = TAU * i / 32
        if i % 2 == 0:
            d.line([(rx + math.cos(a) * rr * 1.05, ry + math.sin(a) * rr * 1.05), (rx + math.cos(a) * rr * 3.2, ry + math.sin(a) * rr * 3.2)], fill=(*BROWN, 38), width=2)
    for i in range(16):
        a = TAU * i / 16 - math.pi / 2
        L = rr * (0.98 if i % 4 == 0 else (0.72 if i % 2 == 0 else 0.5))
        tip = (rx + math.cos(a) * L, ry + math.sin(a) * L)
        for s, c in ((1, BROWN if i % 4 else RED), (-1, (238, 218, 172))):
            b = a + s * TAU / 32
            d.polygon([(rx, ry), tip, (rx + math.cos(b) * rr * 0.2, ry + math.sin(b) * rr * 0.2)], fill=(*c, 255), outline=(*BROWN, 255))
    text(d, (rx, ry - rr * 1.17), "N", font(FELL, 62), (*BROWN, 255))
    sx, sy = x_n + (3.0 + 0.92) * PPM, 1.16 * PPM      # the serpent: three humps, a head on a pillow of water
    for i, (r, o) in enumerate(((58, 0), (48, 128), (36, 236))):
        for w, c in ((26, (*GREEN, 255)), (16, (142, 168, 130, 255))):
            d.arc([sx + o - r, sy - r, sx + o + r, sy + r], 180, 360, fill=c, width=w)
        d.line([(sx + o - r - 26, sy + 2), (sx + o + r + 22, sy + 2)], fill=(60, 92, 100, 220), width=4)
    d.ellipse([sx - 156, sy - 40, sx - 74, sy + 4], fill=(142, 168, 130, 255), outline=(*GREEN, 255), width=6)
    d.arc([sx - 134, sy - 28, sx - 114, sy - 16], 20, 160, fill=(*BROWN, 255), width=4)
    text(d, (sx - 90, sy - 78), "z z z", font(HAND, 44, 700), (*BLUE, 255))
    lx, ly = x_n + (3.0 + 1.3) * PPM, 1.27 * PPM
    d.rounded_rectangle([lx, ly, lx + 0.82 * PPM, ly + 0.40 * PPM], 10, fill=(232, 210, 164, 225), outline=(*BROWN, 255), width=4)
    for i, (c, s) in enumerate(((BROWN, "underfoot, as you walk"), (BLUE, "overhead"), (GREEN, "underneath"), (RED, "ask about this"))):
        yy = ly + 46 + i * 58
        ink(d, [(lx + 26, yy), (lx + 104, yy)], (*c, 255), 7)
        text(d, (lx + 124, yy - 2), s, font(HAND, 42, 600), (*c, 255), "lm")

    # what the red thread is pinned to, and the pencilled line along the foot
    pins = {"bindery": at(*mid_of(box["bindery"])), "scriptorium": at(*mid_of(box["scriptorium"])), "pillar": at(*mid_of(box["trimmers-cell"])),
            "costumes": at(*mid_of(box["green-room"])), "rope": at(*mid_of(box["ringers-nook"])), "me": at(-20, -53.6)}
    for n in pins:
        if n != "me":
            x, y = pins[n]
            for s in (1, -1):
                ink(d, [(x - 15, y - 15 * s), (x + 15, y + 15 * s)], (*RED, 255), 5, 0.6)
    text(d, (x_n + 0.60 * PPM, H - 58), "And one more I am not telling.", font(HAND, 52, 600), (*PENCIL, 255))
    # the seams: sheets pasted edge to edge, each a shade different, and the folds it was carried in
    a = np.asarray(im).astype(np.float32)
    for i in range(1, 13):
        x = int(i * 0.6 * PPM)
        a[:, x - 2:x + 1] *= 0.86
        a[:, x + 1:x + 4] *= 1.05
    y = H // 2
    a[y - 2:y + 1] *= 0.88
    a[y + 1:y + 4] *= 1.05
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    x = 0
    for name, w in SHEETS:
        im.crop((x, 0, x + int(w * PPM), H)).save(OUT / f"castle_map_{name}.jpg", quality=88)
        x += int(w * PPM)
    for n, p in pins.items():      # on the north sheet: metres from its left edge, metres up from its foot
        print(f'	"{n}": Vector2({(p[0] - x_n) / PPM:.3f}, {(H - p[1]) / PPM:.3f}),')


def mid_of(b):
    return ((b[0] + b[2]) / 2, (b[1] + b[3]) / 2)


TAU = math.tau

# ------------------------------------------------------------------ the blackboard


def chalk(layer, seed=5):
    """a white drawing made chalky: broken by the board's tooth, a little dust about it"""
    a = np.asarray(layer).astype(np.float32) / 255.0
    h, w = a.shape
    tooth = blobs(w, h, 2.2, seed) * 0.6 + blobs(w, h, 5, seed + 1) * 0.4
    dust = np.asarray(layer.filter(ImageFilter.GaussianBlur(5))).astype(np.float32) / 255.0
    return np.clip(a * np.clip(0.35 + tooth * 1.15, 0, 1) + dust * 0.12, 0, 1)


def charm_board():
    W, H = 1536, 1024
    base = np.zeros((H, W, 3), np.float32) + np.array([34, 44, 42], np.float32)
    base *= (0.86 + 0.28 * blobs(W, H, 190, 8))[..., None]
    swipe = blobs(W, H, 340, 9)      # old lessons, not quite wiped away
    base += (np.clip(swipe - 0.55, 0, 1) * 46)[..., None]
    white, gold, rose = (Image.new("L", (W, H), 0) for _ in range(3))
    dw, dg, dr = (ImageDraw.Draw(i) for i in (white, gold, rose))
    text(dw, (W / 2, 82), "Today: ask nicely", font(HAND, 104, 700), 255)
    ink(dw, [(430, 142), (1110, 138)], 255, 6)
    for i, (n, word, note) in enumerate((("luma_light", "Luma", "a warm room"), ("calor_warm", "Calor", "NOT the kettle"), ("veni_fetch", "Veni, gently", "a bird on a wrist"))):
        cx = 280 + i * 488
        r = Image.open(ROOT / "assets" / "runes" / f"rune_{n}.png").convert("RGBA").resize((330, 330), Image.LANCZOS)
        gold.paste(255, (cx - 165, 200), r.getchannel("A"))
        dr.ellipse([cx - 186, 178, cx + 186, 550], outline=210, width=5)
        text(dw, (cx, 640), word, font(HAND, 92, 700), 255)
        text(dw, (cx, 724), note, font(HAND, 60, 500), 220)
    ink(dw, [(90, 792), (1446, 788)], 200, 5)
    text(dw, (100, 860), "Homework: why does Veni work better when you ask?", font(HAND, 62, 600), 235, "lm")
    text(dr, (100, 944), "Sir Stuffington is NOT a target. He is a colleague.", font(HAND, 60, 600), 235, "lm")
    for layer, c in ((white, (232, 232, 222)), (gold, (244, 206, 118)), (rose, (232, 160, 160))):
        a = chalk(layer)[..., None]
        base = base * (1 - a) + np.array(c, np.float32) * a
    Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).save(OUT / "charm_board.jpg", quality=90)


# ------------------------------------------------------------------ the rug

FIGURES = [      # the star-glass dome's own (scripts/styles/star_glass.gd FIGURES), y up
    ([[-0.8, -0.5], [0.5, -0.5], [0.7, 0.15], [-0.6, 0.25], [1.25, 0.6], [0.0, 0.85]], [[0, 1], [1, 2], [2, 3], [3, 0], [2, 4], [3, 5], [5, 2]]),
    ([[-1.2, 0.35], [-0.75, 0.4], [0.0, 0.1], [0.45, 0.0], [0.9, 0.85], [-0.2, -0.45], [-0.1, -0.95]], [[0, 1], [1, 2], [2, 3], [3, 4], [1, 5], [5, 3], [5, 6]]),
    ([[-0.8, 0.05], [-0.95, 0.45], [-0.55, 0.55], [-0.2, 0.35], [0.7, 0.3], [1.0, -0.35], [0.2, -0.55], [-0.5, -0.35]], [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 7], [7, 0]])]


def star(d, x, y, r, col, n=8, turn=0.0, inner=0.34):
    pts = []
    for i in range(n * 2):
        a = turn + math.pi * i / n - math.pi / 2
        q = r if i % 2 == 0 else r * inner
        if n == 8 and i % 4 == 2:
            q = r * 0.62
        pts.append((x + math.cos(a) * q, y + math.sin(a) * q))
    d.polygon(pts, fill=col)


def star_rug():
    N = 1536
    c = N / 2
    gold, pale, night, plum = (206, 160, 84), (222, 206, 176), (38, 40, 78), (76, 42, 88)
    im = Image.new("RGB", (N, N), plum)
    d = ImageDraw.Draw(im)
    disc = lambda r, col: d.ellipse([c - r * c, c - r * c, c + r * c, c + r * c], fill=col)
    disc(1.0, (48, 28, 60)); disc(0.965, gold); disc(0.945, plum)
    disc(0.80, gold); disc(0.785, night); disc(0.335, gold); disc(0.32, plum)
    for i in range(24):      # moons and stars round the border
        a = TAU * i / 24
        x, y = c + math.cos(a) * 0.872 * c, c + math.sin(a) * 0.872 * c
        if i % 2:
            star(d, x, y, 40, gold)
        else:
            d.ellipse([x - 34, y - 34, x + 34, y + 34], fill=pale)
            ox, oy = x + math.cos(a + 1.2) * 16, y + math.sin(a + 1.2) * 16
            d.ellipse([ox - 30, oy - 30, ox + 30, oy + 30], fill=plum)
    for j in range(210):
        a, r = rnd.uniform(0, TAU), rnd.uniform(0.36, 0.76)
        x, y, q = c + math.cos(a) * r * c, c + math.sin(a) * r * c, rnd.uniform(2, 5)
        d.ellipse([x - q, y - q, x + q, y + q], fill=pale)
    for f, (pts, segs) in enumerate(FIGURES):
        a = TAU * f / 3 - math.pi / 2
        ox, oy = c + math.cos(a) * 0.565 * c, c + math.sin(a) * 0.565 * c
        t = a + math.pi / 2
        q = [(ox + (px * math.cos(t) + py * math.sin(t)) * 150, oy + (px * math.sin(t) - py * math.cos(t)) * 150) for px, py in pts]
        for i, k in segs:
            d.line([q[i], q[k]], fill=gold, width=7)
        for x, y in q:
            star(d, x, y, 24, pale)
    star(d, c, c, 0.29 * c, gold, 8, 0.0, 0.3)
    star(d, c, c, 0.17 * c, plum, 8, math.pi / 8, 0.5)
    a = np.asarray(im).astype(np.float32)      # wool: rows of knots, wear, the dye uneven
    yy, xx = np.mgrid[0:N, 0:N]
    a *= (0.93 + 0.07 * np.sin(xx * TAU / 6.0) * np.sin(yy * TAU / 6.0))[..., None]
    a *= (0.88 + 0.24 * blobs(N, N, 120, 21) * 0.6 + 0.1 * blobs(N, N, 5, 22))[..., None]
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(OUT / "star_rug.jpg", quality=88)


# ------------------------------------------------------------------ the small papers (one 1024 sheet; UVs in wing_charms.gd)


def charm_papers():
    im = paper(1024, 1024, (232, 216, 182), 31, 0.08)
    d = ImageDraw.Draw(im, "RGBA")
    # the cards, 160 x 272 each along the top: a back, then five faces
    night, gold, cream = (36, 40, 84), (212, 168, 84), (238, 224, 192)

    def card(i, name, draw):
        x = i * 168 + 4
        d.rounded_rectangle([x, 4, x + 160, 276], 12, fill=(*cream, 255) if name else (*night, 255))
        d.rounded_rectangle([x + 9, 13, x + 151, 267], 8, outline=(*gold, 255), width=4)
        if name:
            d.rectangle([x + 16, 20, x + 144, 224], fill=(*night, 255))
            text(d, (x + 80, 244), name, font(FELL, 25), (*BROWN, 255))
        draw(x + 80, 122 if name else 140)

    def back(x, y):
        star(d, x, y, 58, gold); star(d, x, y, 26, night)
        for s in (-1, 1):
            d.ellipse([x - 16, y + s * 94 - 16, x + 16, y + s * 94 + 16], fill=gold)
            d.ellipse([x - 8, y + s * 94 - 17, x + 22, y + s * 94 + 13], fill=night)

    def moon(x, y):
        d.ellipse([x - 40, y - 70, x + 40, y + 10], fill=cream); d.ellipse([x - 20, y - 76, x + 52, y - 4], fill=night)
        for k in range(3):
            d.arc([x - 52 + k * 34, y + 52, x - 16 + k * 34, y + 76], 180, 360, fill=(140, 180, 210), width=5)

    def figure(f, s):
        def go(x, y):
            pts, segs = FIGURES[f]
            q = [(x + a * s, y - b * s) for a, b in pts]
            for i, k in segs:
                d.line([q[i], q[k]], fill=gold, width=4)
            for p in q:
                star(d, *p, 13, cream)
        return go

    def sun(x, y):
        for i in range(12):
            a = TAU * i / 12
            d.line([(x + math.cos(a) * 42, y + math.sin(a) * 42), (x + math.cos(a) * 60, y + math.sin(a) * 60)], fill=gold, width=7)
        d.ellipse([x - 36, y - 36, x + 36, y + 36], fill=gold)
        d.arc([x - 16, y - 8, x + 16, y + 18], 20, 160, fill=night, width=4)
        for s in (-1, 1):
            d.ellipse([x + s * 13 - 4, y - 12, x + s * 13 + 4, y - 4], fill=night)

    card(0, "", back)
    for i, (n, f) in enumerate((("The Moon", moon), ("The Star", figure(0, 46)), ("The Wren", figure(1, 46)), ("The Cat", figure(2, 52)), ("The Sun", sun))):
        card(i + 1, n, f)
    # homework: 384 x 512 at (0, 288)
    f = font(HAND, 25, 500)
    text(d, (20, 318), "Charms, first year", font(HAND, 24, 600), (*BLUE, 255), "lm")
    text(d, (20, 354), "Why Veni works better", font(HAND, 38, 700), (*BLUE, 255), "lm")
    text(d, (20, 388), "when you ask nicely", font(HAND, 38, 700), (*BLUE, 255), "lm")
    for i, s in enumerate(("Because nobody likes being grabbed.", "Because a mug is somebody's favourite", "mug, and it knows.", "Because when I shouted it went into", "the lake. (See: my other shoe.)", "Because a thing that comes when it", "is asked will", )):
        text(d, (20, 434 + i * 34), s, f, (*BLUE, 235), "lm")
    ink(d, [(148, 648), (190, 640), (236, 668)], (*BLUE, 235), 3)      # the pen ran off when the bell rang
    text(d, (190, 760), "(finish this!!)", font(HAND, 30, 600), (*RED, 235), "lm")
    # an open spellbook: two pages, 512 x 340 at (400, 288)
    d.rectangle([400, 288, 912, 628], fill=(240, 228, 200, 255))
    for i in range(26):
        a = int(70 * (1 - i / 26))
        d.line([(656 - i, 288), (656 - i, 628)], fill=(90, 62, 36, a)); d.line([(656 + i, 288), (656 + i, 628)], fill=(90, 62, 36, a))
    text(d, (528, 322), "Luma: The Little Light", font(FELL, 22), (*BROWN, 255))
    r = Image.open(ROOT / "assets" / "runes" / "rune_luma_light.png").convert("RGBA").resize((130, 130), Image.LANCZOS)
    im.paste((150, 84, 30), (463, 332), r.getchannel("A"))
    para = "Hold your hand a little above your head, palm up. Say Luma softly, the way you would wake a sleeping cat. A small light will gather above your palm, about the size of a plum, and hover there until you let it go.".split()
    para2 = "Once the light holds steady, try making it brighter by thinking of something you like looking at: the sea at dawn, a page of your favourite book, a friend's face. Keep the word the same. Only the thought changes. If the light flickers, you are thinking of two things at once. Pick one.".split()

    def column(words, x, y, w, fnt, lead):
        line = ""
        for s in words + [None]:
            if s is None or d.textlength(line + " " + s, font=fnt) > w:
                text(d, (x, y), line, fnt, (70, 48, 32, 255), "lm")
                y += lead
                line = s or ""
            else:
                line = (line + " " + s).strip()

    column(para, 420, 476, 216, font(FELL, 16), 18)
    text(d, (784, 322), "Second Lesson", font(FELL, 25), (*BROWN, 255))
    column(para2, 676, 356, 220, font(FELL, 17), 20)
    # the tea-leaf chart: 512 x 340 at (400, 648)
    d.rectangle([406, 654, 906, 982], outline=(*BROWN, 255), width=4)
    text(d, (656, 686), "Leaves, and what they mean by it", font(FELL, 28), (*BROWN, 255))
    for i, (n, s) in enumerate((("a boat", "go"), ("a bird", "news"), ("a heart", "well, now"), ("a blob", "more tea"))):
        x = 472 + i * 123
        for q, c in ((50, (250, 244, 228)), (40, (188, 128, 70)), (33, (206, 150, 90))):
            d.ellipse([x - q, 780 - q, x + q, 780 + q], fill=(*c, 255), outline=(*BROWN, 255), width=2)
        dark = (64, 40, 24, 255)
        if i == 0:
            d.polygon([(x - 20, 788), (x + 20, 788), (x + 12, 800), (x - 12, 800)], fill=dark); d.polygon([(x, 758), (x, 784), (x + 17, 784)], fill=dark)
        elif i == 1:
            d.arc([x - 24, 768, x, 792], 180, 330, fill=dark, width=6); d.arc([x, 768, x + 24, 792], 210, 360, fill=dark, width=6)
        elif i == 2:
            d.polygon([(x, 802), (x - 19, 780), (x - 10, 765), (x, 775), (x + 10, 765), (x + 19, 780)], fill=dark)
        else:
            d.ellipse([x - 17, 766, x + 9, 794], fill=dark); d.ellipse([x - 4, 776, x + 18, 796], fill=dark)
        text(d, (x, 856), n, font(HAND, 33, 700), (*BROWN, 255))
        text(d, (x, 892), s, font(HAND, 31, 500), (*BLUE, 255))
    text(d, (656, 948), "drink first. then look. then be kind about it.", font(HAND, 31, 600), (*RED, 255))
    im.save(OUT / "charm_papers.jpg", quality=92)


# ------------------------------------------------------------------ the copyists' chute


def chute_chalk():
    W, H = 1280, 720
    base = np.asarray(paper(W, H, (138, 118, 88), 41, 0.12)).astype(np.float32)
    cracks = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(cracks)
    for x, y, a in ((60, 720, -1.2), (1230, 0, 2.0), (1280, 520, 2.8)):
        for _ in range(26):
            x2, y2 = x + math.cos(a) * 17, y + math.sin(a) * 17
            d.line([(x, y), (x2, y2)], fill=170, width=2)
            x, y, a = x2, y2, a + rnd.uniform(-0.55, 0.55)
    base *= (1 - 0.45 * np.asarray(cracks).astype(np.float32) / 255.0)[..., None]
    white, red = Image.new("L", (W, H), 0), Image.new("L", (W, H), 0)
    dw, dr = ImageDraw.Draw(white), ImageDraw.Draw(red)
    text(dw, (70, 96), "Books UP, ink DOWN.", font(HAND, 112, 700), 255, "lm")
    text(dr, (70, 214), "Do not ride the cart.", font(HAND, 104, 700), 255, "lm")
    text(dw, (120, 306), "(Wynn did, once. It was fine.)", font(HAND, 70, 600), 235, "lm")
    # the cart, and Wynn in it, going up
    ink(dw, [(560, 672), (1200, 560)], 235, 7)
    c = lambda x, y: (900 + x * 0.985 - y * 0.172, 560 + x * -0.172 + y * 0.985)
    ink(dw, [c(-130, 0), c(-105, 40), c(105, 40), c(130, 0), c(-130, 0)], 255, 8)
    for x in (-70, 70):
        p = c(x, 58)
        dw.ellipse([p[0] - 22, p[1] - 22, p[0] + 22, p[1] + 22], outline=255, width=7)
    p = c(-10, -92)
    dw.ellipse([p[0] - 26, p[1] - 26, p[0] + 26, p[1] + 26], outline=255, width=7)
    dw.arc([p[0] - 13, p[1] - 10, p[0] + 13, p[1] + 14], 10, 170, fill=255, width=5)
    ink(dw, [c(-10, -64), c(-10, -4)], 255, 7)
    ink(dw, [c(-66, -92), c(-10, -44), c(50, -100)], 255, 7)
    for i in range(3):
        ink(dw, [c(-190 - i * 26, -30 + i * 26), c(-250 - i * 34, -30 + i * 26)], 200, 6)
    text(dr, (1130, 432), "wheee", font(HAND, 66, 700), 235)
    for i in range(12):      # the day's loads, in fives
        x = 84 + (i % 5) * 26 + (i // 5) * 164
        if i % 5 == 4:
            ink(dw, [(x - 118, 660), (x - 6, 560)], 235, 7)
        else:
            ink(dw, [(x, 560), (x + 3, 656)], 235, 7)
    text(dw, (76, 508), "today:", font(HAND, 56, 600), 220, "lm")
    for layer, col in ((white, (250, 250, 244)), (red, (156, 40, 30))):
        a = chalk(layer, 15)[..., None]
        base = base * (1 - a) + np.array(col, np.float32) * a
    Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).save(OUT / "chute_chalk.jpg", quality=88)


def chute_letters():
    w, h = 288, 384
    im = Image.new("RGB", (w * 4, h))
    cols = ((58, 74, 130), (150, 46, 40), (52, 104, 74), (124, 70, 120))
    gold, brown = (206, 160, 72), (70, 44, 28)
    for i, (ch, word) in enumerate((("W", "is for the wind"), ("R", "is for the rain"), ("E", "is for the ember"), ("N", "is for the nest"))):
        s = paper(w, h, (236, 222, 190), 60 + i * 5, 0.07)
        d = ImageDraw.Draw(s)
        d.rectangle([30, 28, w - 30, h - 96], fill=gold)
        d.rectangle([38, 36, w - 38, h - 104], fill=cols[i])
        for k in range(4):      # vines from the corners, with leaves
            sx, sy = (1 if k % 2 == 0 else -1), (1 if k < 2 else -1)
            ox, oy = (46 if sx > 0 else w - 46), (44 if sy > 0 else h - 112)
            pts = [(ox + sx * 62 * math.sin(t * 1.5), oy + sy * 86 * (1 - math.cos(t * 1.5)) * 0.9) for t in np.linspace(0, 1, 14)]
            d.line(pts, fill=gold, width=4, joint="curve")
            for j in range(3, 14, 3):
                x, y = pts[j]
                d.ellipse([x - 7, y - 5, x + 7, y + 5], fill=(228, 206, 140))
        f = font(FELL, 218)
        for ox, oy in ((-3, 0), (3, 0), (0, 3), (0, -3)):
            text(d, (w / 2 + ox, (h - 68) / 2 + oy), ch, f, brown)
        text(d, (w / 2, (h - 68) / 2), ch, f, (246, 226, 164))
        text(d, (w / 2, h - 58), word, font(FELL, 30), brown)
        im.paste(s, (i * w, 0))
    im.save(OUT / "chute_letters.jpg", quality=92)


# ------------------------------------------------------------------ the Cartographer's Room

TABLE_PPM = 700
TABLE_MAP = (2.84, 1.66)      # metres
OCHRE = (170, 112, 30)
PLUM = (104, 58, 104)
GARA = str(GAME / "art/fonts/EBGaramond-Italic-Variable.ttf")
COURTS = ("garden", "tree-court", "apiary-court", "herb-garth", "orchard-court", "founders-court", "washing-court", "sea-terrace", "fountain-court", "cliff-garden")
SECRET = ("cartographers-closet", "copyists-chute", "tune-barrel", "adjourned-game", "playhouse", "vine-house", "cove-lamp", "seal-slip", "tube-exchange", "hour-bay", "weather-bellows")
FAR = ("forest", "corvain", "rooftops", "moonwell-pavilion")


def castle_boxes():
    """every room that belongs on a plan: x0, z0, x1, z1, floor, height"""
    box = {}
    for n, r in json.load(open(GAME / "data" / "castle.json"))["rooms"].items():
        if r.get("at") and r.get("size") and n not in FAR:
            (x, y, z), (w, h, dd) = r["at"], r["size"]
            box[n] = (x, z, x + w, z + dd, y, h)
    return box


def dashed(d, pts, col, w, on=9, off=6):
    for p, q in zip(pts, pts[1:]):
        L = math.hypot(q[0] - p[0], q[1] - p[1])
        for i in range(int(L / (on + off)) + 1):
            t0, t1 = min(1.0, i * (on + off) / max(L, 1)), min(1.0, (i * (on + off) + on) / max(L, 1))
            d.line([(p[0] + (q[0] - p[0]) * t0, p[1] + (q[1] - p[1]) * t0), (p[0] + (q[0] - p[0]) * t1, p[1] + (q[1] - p[1]) * t1)], fill=col, width=w)


def heart(d, x, y, s, col):
    d.polygon([(x, y + s), (x - s, y - s * 0.2), (x - s * 0.55, y - s * 0.85), (x, y - s * 0.3), (x + s * 0.55, y - s * 0.85), (x + s, y - s * 0.2)], fill=col)


def rose(d, x, y, r, col, red, pale):
    for q in (r * 1.02, r * 0.95, r * 0.42):
        d.ellipse([x - q, y - q, x + q, y + q], outline=(*col, 230), width=2)
    for i in range(16):
        a = TAU * i / 16 - math.pi / 2
        L = r * (0.98 if i % 4 == 0 else (0.72 if i % 2 == 0 else 0.5))
        tip = (x + math.cos(a) * L, y + math.sin(a) * L)
        for s, c in ((1, col if i % 4 else red), (-1, pale)):
            b = a + s * TAU / 32
            d.polygon([(x, y), tip, (x + math.cos(b) * r * 0.2, y + math.sin(b) * r * 0.2)], fill=(*c, 255), outline=(*col, 255))
    text(d, (x, y - r * 1.2), "N", font(FELL, r * 0.3), (*col, 255))


def folds(im, xs, ys):
    """the creases a sheet was carried in"""
    a = np.asarray(im).astype(np.float32)
    for x in xs:
        a[:, x - 2:x + 1] *= 0.88
        a[:, x + 1:x + 4] *= 1.04
    for y in ys:
        a[y - 2:y + 1] *= 0.88
        a[y + 1:y + 4] *= 1.04
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def great_map():
    rnd.seed(71)
    W, H = int(TABLE_MAP[0] * TABLE_PPM), int(TABLE_MAP[1] * TABLE_PPM)
    im = paper(W, H, (232, 209, 160), 41, 0.12)
    d = ImageDraw.Draw(im, "RGBA")
    box = castle_boxes()
    k = 11.0      # pixels to a metre of castle
    cx, cy, mx, mz = W * 0.52, H * 0.505, 8.0, -10.0

    def at(x, z):
        return (cx + (x - mx) * k, cy + (z - mz) * k)

    m = 34      # the border: two rules and a chequered scale between them
    d.rectangle([m, m, W - m, H - m], outline=(*BROWN, 255), width=5)
    d.rectangle([m + 16, m + 16, W - m - 16, H - m - 16], outline=(*BROWN, 255), width=2)
    for i in range(int((W - 2 * m) / 58)):
        if i % 2 == 0:
            for y in (m + 3, H - m - 15):
                d.rectangle([m + i * 58, y, m + i * 58 + 58, y + 12], fill=(*BROWN, 210))
    for level in (-1, 0, 1):
        for n, (x0, z0, x1, z1, y, _) in sorted(box.items(), key=lambda e: e[1][4]):
            lv = -1 if y < -0.5 else (0 if y < 4.0 else 1)
            if lv != level or n in SECRET:
                continue
            a, b = at(x0, z0), at(x1, z1)
            court = n in COURTS
            col = OCHRE if court else {-1: GREEN, 0: BROWN, 1: BLUE}[lv]
            ring = [a, (b[0], a[1]), b, (a[0], b[1]), a]
            if court:
                d.rectangle([a, b], fill=(150, 160, 92, 95))
                for _ in range(int((b[0] - a[0]) * (b[1] - a[1]) / 1500)):
                    x, y2 = rnd.uniform(a[0] + 6, b[0] - 6), rnd.uniform(a[1] + 6, b[1] - 6)
                    d.arc([x - 5, y2 - 4, x + 5, y2 + 6], 190, 350, fill=(*GREEN, 190), width=2)
                ink(d, ring, (*col, 255), 4, 1.0)
            elif lv == -1:
                dashed(d, ring, (*col, 240), 3)
            else:
                if lv == 0:
                    d.rectangle([a, b], fill=(196, 148, 98, 95))
                    for t in np.arange(0, (b[0] - a[0]) + (b[1] - a[1]), 15.0):      # hatched, as a mason would
                        p = (a[0] + min(t, b[0] - a[0]), a[1] + max(0.0, t - (b[0] - a[0])))
                        q = (a[0] + max(0.0, t - (b[1] - a[1])), a[1] + min(t, b[1] - a[1]))
                        d.line([p, q], fill=(*BROWN, 34), width=1)
                ink(d, ring, (*col, 250), 5 if lv == 0 else 3, 0.9)
    names = {"entrance-hall": "Great Stair", "dining-hall": "Dining Hall", "library": "The Library", "garden": "The Garden", "founders-court": "Founders' Court",
             "hall-of-hours": "Hours", "herb-garth": "Herbs", "sea-terrace": "Sea Terrace", "orchard-court": "Orchard", "lecture-hall": "Lectures",
             "spell-gallery": "Spells", "observatory": "Stars", "common-room": "Common Room", "tree-court": "The Tree", "apiary-court": "Bees",
             "potion-lab": "Potions", "washing-court": "Washing", "cliff-garden": "Cliff Garden", "fountain-court": "Fountain", "greenhouse": "Glass", "study": "Study",
             "pillar-hall": "Pillars", "west-corridor": "West Corridor", "bell-gallery": "Bells"}
    taken = []
    for n, s in names.items():
        if n not in box:
            continue
        x0, z0, x1, z1 = box[n][:4]
        p = at((x0 + x1) / 2, (z0 + z1) / 2)
        f = font(GARA, 27 if (x1 - x0) * k < 150 else 34)
        l, t, r, b = d.textbbox(p, s, font=f, anchor="mm")
        if any(l < e[2] and r > e[0] and t < e[3] and b > e[1] for e in taken):
            continue
        taken.append((l - 6, t - 3, r + 6, b + 3))
        d.rounded_rectangle([l - 5, t - 2, r + 5, b + 2], 6, fill=(238, 219, 174, 215))
        text(d, p, s, f, (*BROWN, 255))
    # the round tower and the heart by it, and where you stand
    tower = at(-4.7, -3.3)
    d.ellipse([tower[0] - 27, tower[1] - 27, tower[0] + 27, tower[1] + 27], fill=(238, 219, 174, 255), outline=(*BLUE, 255), width=5)
    heart(d, tower[0] - 46, tower[1] - 20, 13, (*RED, 255))
    me = at(*mid_of(box["cartographers-room"]))
    d.ellipse([me[0] - 13, me[1] - 13, me[0] + 13, me[1] + 13], outline=(*RED, 255), width=4)
    text(d, (me[0] + 48, me[1]), "you are here", font(HAND, 38, 650), (*RED, 255), "lm")
    # four crosses in pencil
    crosses = [n for n in ("trimmers-cell", "green-room", "ringers-nook", "copyists-chute") if n in box]
    for i, n in enumerate(crosses):
        x, y = at(*mid_of(box[n]))
        for s in (1, -1):
            ink(d, [(x - 10, y - 10 * s), (x + 10, y + 10 * s)], (*PENCIL, 255), 3, 0.5)
    # four crosses again down the margin, for whoever holds the pencil next
    for i in range(4):
        x, y = W - 300, H * 0.565 + i * 58
        for s in (1, -1):
            ink(d, [(x - 10, y - 10 * s), (x + 10, y + 10 * s)], (*PENCIL, 235), 3, 0.5)
        text(d, (x + 26, y), "ask about this", font(HAND, 36, 500), (*PENCIL, 235), "lm")
    # the argument, in three hands
    text(d, (326, 124), "WRENHAVEN", font(FELL, 76), (*BROWN, 255))
    text(d, (326, 192), "drawn from the ground up", font(GARA, 42), (*BROWN, 255))
    text(d, (316, 244), "and then again, correctly", font(HAND, 44, 650), (*BLUE, 255))
    ink(d, [(120, 280), (530, 280)], (*BROWN, 220), 3)
    text(d, (230, H - 330), "this wall MOVES", font(HAND, 40, 600), (*PLUM, 250))
    text(d, (252, H - 284), "it does not", font(GARA, 36), (*BROWN, 250))
    text(d, (232, H - 238), "it did on Tuesday", font(HAND, 40, 600), (*PLUM, 250))
    text(d, (W - 330, H - 122), "paced, not measured", font(GARA, 36), (*BROWN, 245))
    rose(d, W - 210, 190, 86, BROWN, RED, (242, 224, 182))
    lx, ly = 92, H - 176
    for i, (c, s) in enumerate(((BROWN, "walls"), (BLUE, "overhead"), (GREEN, "underneath"), (OCHRE, "open to the sky"), (PLUM, "arguments"))):
        x, y = lx + (i % 3) * 262, ly + (i // 3) * 48 + 20
        ink(d, [(x, y), (x + 44, y)], (*c, 255), 6)
        text(d, (x + 56, y - 2), s, font(HAND, 34, 600), (*c, 255), "lm")
    # someone's cat, across it all while the ink was wet
    x, y, a = W * 0.70, H * 0.93, -2.05
    for i in range(12):
        side = 11 if i % 2 else -11
        px, py = x + math.cos(a + 1.57) * side, y + math.sin(a + 1.57) * side
        c = (*BROWN, max(40, 190 - i * 13))
        d.ellipse([px - 8, py - 6, px + 8, py + 7], fill=c)
        for t in (-0.75, -0.25, 0.25, 0.75):
            q = (px + math.cos(a + t) * 14, py + math.sin(a + t) * 14)
            d.ellipse([q[0] - 3.4, q[1] - 3.4, q[0] + 3.4, q[1] + 3.4], fill=c)
        x += math.cos(a) * 44
        y += math.sin(a) * 44
        a += 0.09
    # a cup stood here
    for q, al in ((58, 60), (55, 90)):
        d.arc([W * 0.085 - q, H * 0.50 - q, W * 0.085 + q, H * 0.50 + q], 20, 330, fill=(120, 74, 34, al), width=5)
    im = folds(im, [W // 4, W // 2, 3 * W // 4], [H // 2])
    im.save(OUT / "great_map.jpg", quality=87)
    for n, p in (("me", me), ("tower", tower)):      # metres from the sheet's middle, x right and z towards you
        print(f'	"{n}": Vector2({(p[0] - W / 2) / TABLE_PPM:.3f}, {(p[1] - H / 2) / TABLE_PPM:.3f}),')


def chart_coast(w, h):
    rnd.seed(5)
    im = paper(w, h, (228, 207, 162), 51, 0.12)
    d = ImageDraw.Draw(im, "RGBA")
    shore = [(-40, h * 0.30), (w * 0.10, h * 0.34), (w * 0.17, h * 0.47), (w * 0.24, h * 0.44), (w * 0.30, h * 0.34), (w * 0.38, h * 0.32), (w * 0.44, h * 0.40), (w * 0.47, h * 0.52),
             (w * 0.53, h * 0.55), (w * 0.57, h * 0.46), (w * 0.64, h * 0.38), (w * 0.74, h * 0.42), (w * 0.80, h * 0.56), (w * 0.87, h * 0.60), (w * 0.93, h * 0.52), (w + 40, h * 0.50)]
    fine = wobble(shore, 5, 13)
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).polygon(fine + [(w + 40, h + 40), (-40, h + 40)], fill=255)
    im.paste(Image.blend(im, Image.new("RGB", (w, h), (112, 150, 154)), 0.5), (0, 0), mask)
    d = ImageDraw.Draw(im, "RGBA")
    for off, a, t in ((0, 255, 4), (10, 130, 2), (22, 90, 2), (38, 55, 2)):
        d.line([(x, y + off) for x, y in fine], fill=(*BROWN, a), width=t, joint="curve")
    px = mask.load()
    cx, cy = w * 0.17, h * 0.78
    for i in range(32):
        a = TAU * i / 32
        d.line([(cx, cy), (cx + math.cos(a) * w, cy + math.sin(a) * w)], fill=(*BROWN, 34), width=1)
    f = font(HAND, 21, 600)
    for _ in range(170):      # soundings, in fathoms
        x, y = rnd.randrange(30, w - 40), rnd.randrange(40, h - 40)
        if px[x, y] and px[x, max(0, y - 34)] and math.hypot(x - cx, y - cy) > 130 and not (x > w * 0.64 and y > h * 0.81) and not (abs(x - w * 0.52) < 50 and abs(y - h * 0.77) < 60):
            text(d, (x, y), str(max(2, int((y - h * 0.4) / 22) + rnd.randrange(4))), f, (56, 84, 96, 200))
    trees = [(rnd.randrange(20, w - 20), rnd.randrange(60, int(h * 0.55)), rnd.uniform(18, 28)) for _ in range(420)]
    for x, y, s in sorted(trees, key=lambda t: t[1]):
        if not px[min(w - 1, x), min(h - 1, y + 20)] and not (w * 0.27 < x < w * 0.47 and y > h * 0.13) and not (w * 0.60 < x < w * 0.80 and y > h * 0.2) and not (w * 0.12 < x < w * 0.88 and y < h * 0.17):
            d.polygon([(x - s * 0.38, y), (x + s * 0.38, y), (x, y - s)], fill=(104, 128, 88, 215), outline=(*BROWN, 220))
    kx, ky = w * 0.355, h * 0.29      # the castle on its cliff
    for x, bw, bh in ((-62, 30, 46), (-30, 60, 32), (32, 26, 62), (60, 34, 38), (-86, 18, 72)):
        d.rectangle([kx + x, ky - bh, kx + x + bw, ky], fill=(238, 219, 174, 255), outline=(*BROWN, 255), width=3)
        d.polygon([(kx + x - 4, ky - bh), (kx + x + bw + 4, ky - bh), (kx + x + bw / 2, ky - bh - 30)], fill=(74, 96, 134, 255), outline=(*BROWN, 255))
    text(d, (kx, ky + 22), "Wrenhaven", font(FELL, 34), (*BROWN, 255))
    vx, vy = w * 0.695, h * 0.34      # the town down its hill
    for i in range(16):
        x, y = vx + (i % 6 - 2.5) * 27 + rnd.uniform(-5, 5), vy - 52 + (i // 6) * 26
        d.rectangle([x - 8, y - 11, x + 8, y], fill=(238, 219, 174, 255), outline=(*BROWN, 255), width=2)
        d.polygon([(x - 11, y - 11), (x + 11, y - 11), (x, y - 22)], fill=(162, 84, 58, 255), outline=(*BROWN, 255))
    text(d, (vx, h * 0.36), "Corvain", font(FELL, 34), (*BROWN, 255))
    hx, hy = w * 0.835, h * 0.60      # the light
    d.polygon([(hx - 9, hy), (hx + 9, hy), (hx + 6, hy - 50), (hx - 6, hy - 50)], fill=(238, 226, 200, 255), outline=(*BROWN, 255))
    d.ellipse([hx - 9, hy - 66, hx + 9, hy - 48], fill=(230, 178, 84, 255), outline=(*BROWN, 255), width=2)
    road = [(kx + 70, ky + 6), (w * 0.47, h * 0.36), (w * 0.52, h * 0.44), (w * 0.56, h * 0.38), (w * 0.61, h * 0.33), (vx - 74, vy - 10)]
    dashed(d, wobble(road, 2, 20), (*RED, 230), 3, 8, 6)
    rose(d, cx, cy, h * 0.12, BROWN, RED, (242, 224, 182))
    sx, sy = w * 0.52, h * 0.80      # a boat, going nowhere in particular
    d.polygon([(sx - 34, sy), (sx + 34, sy), (sx + 22, sy + 15), (sx - 22, sy + 15)], fill=(150, 96, 56, 255), outline=(*BROWN, 255))
    d.polygon([(sx + 2, sy - 6), (sx + 2, sy - 62), (sx + 32, sy - 6)], fill=(242, 230, 202, 255), outline=(*BROWN, 255))
    d.polygon([(sx - 3, sy - 6), (sx - 3, sy - 52), (sx - 26, sy - 6)], fill=(200, 118, 92, 255), outline=(*BROWN, 255))
    text(d, (w * 0.5, h * 0.085), "THE COAST, FROM THE COVE TO CORVAIN", font(FELL, 40), (*BROWN, 255))
    text(d, (w * 0.80, h * 0.86), "a sea nobody has named", font(GARA, 34), (*BLUE, 255))
    text(d, (w * 0.80, h * 0.915), "later", font(HAND, 34, 600), (*PENCIL, 255))
    d.rectangle([10, 10, w - 11, h - 11], outline=(*BROWN, 255), width=4)
    return im


FIGURES = [("The Kettle", [(-0.8, -0.5), (0.5, -0.5), (0.7, 0.15), (-0.6, 0.25), (1.25, 0.6), (0.0, 0.85)], [(0, 1), (1, 2), (2, 3), (3, 0), (2, 4), (3, 5), (5, 2)]),
           ("The Wren", [(-1.2, 0.35), (-0.75, 0.4), (0.0, 0.1), (0.45, 0.0), (0.9, 0.85), (-0.2, -0.45), (-0.1, -0.95)], [(0, 1), (1, 2), (2, 3), (3, 4), (1, 5), (5, 3), (5, 6)]),
           ("The Sleeping Cat", [(-0.8, 0.05), (-0.95, 0.45), (-0.55, 0.55), (-0.2, 0.35), (0.7, 0.3), (1.0, -0.35), (0.2, -0.55), (-0.5, -0.35)],
            [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 7), (7, 0)])]


def chart_sky(w, h):
    rnd.seed(9)
    im = paper(w, h, (226, 205, 160), 61, 0.12)
    d = ImageDraw.Draw(im, "RGBA")
    cx, cy, r = w / 2, h * 0.53, h * 0.41
    gold = (232, 194, 110)
    d.ellipse([cx - r - 14, cy - r - 14, cx + r + 14, cy + r + 14], fill=(206, 172, 112, 255), outline=(*BROWN, 255), width=3)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(30, 44, 86, 255), outline=(*BROWN, 255), width=3)
    for i in range(72):
        a = TAU * i / 72
        q = 12 if i % 6 == 0 else 7
        d.line([(cx + math.cos(a) * (r + 1), cy + math.sin(a) * (r + 1)), (cx + math.cos(a) * (r + q), cy + math.sin(a) * (r + q))], fill=(*BROWN, 255), width=2)
    for q in (0.33, 0.66):
        d.ellipse([cx - r * q, cy - r * q, cx + r * q, cy + r * q], outline=(120, 140, 190, 90), width=2)
    for i in range(12):
        a = TAU * i / 12
        d.line([(cx, cy), (cx + math.cos(a) * r, cy + math.sin(a) * r)], fill=(120, 140, 190, 70), width=1)
    for _ in range(260):
        a, q = rnd.uniform(0, TAU), r * 0.96 * math.sqrt(rnd.random())
        s = rnd.choice((1, 1, 1, 2, 2, 3))
        x, y = cx + math.cos(a) * q, cy + math.sin(a) * q
        d.ellipse([x - s, y - s, x + s, y + s], fill=(226, 226, 236, 220))
    for (n, pts, segs), (ox, oy) in zip(FIGURES, ((-0.42, -0.34), (0.42, -0.24), (-0.02, 0.48))):
        P = [(cx + (ox + x * 0.25) * r, cy + (oy - y * 0.25) * r) for x, y in pts]
        for a, b in segs:
            d.line([P[a], P[b]], fill=(*gold, 215), width=2)
        for x, y in P:
            star(d, x, y, 8, (*gold, 255), 5, 0.3, 0.45)
        text(d, (cx + ox * r, cy + (oy + 0.32) * r), n, font(GARA, 28), (*gold, 255))
    text(d, (cx, h * 0.055), "THE SKY OVER THE TOWERS", font(FELL, 34), (*BROWN, 255))
    d.rectangle([8, 8, w - 9, h - 9], outline=(*BROWN, 255), width=3)
    return im


def chart_section(w, h):
    """the castle cut through and seen from the sea: every room at its own height"""
    rnd.seed(13)
    im = paper(w, h, (232, 212, 170), 71, 0.12)
    d = ImageDraw.Draw(im, "RGBA")
    box = castle_boxes()
    x0, x1 = min(b[0] for b in box.values()), max(b[2] for b in box.values())
    y0, y1 = min(b[4] for b in box.values()), max(b[4] + b[5] for b in box.values())
    kx, ky = (w - 130) / (x1 - x0), (h - 190) / (y1 - y0)

    def at(x, y):
        return (65 + (x - x0) * kx, h - 62 - (y - y0) * ky)
    ground = at(0, 0)[1]
    d.rectangle([12, ground, w - 13, h - 13], fill=(150, 122, 84, 70))
    for n, b in sorted(box.items(), key=lambda e: e[1][1]):
        if n in SECRET or n in COURTS:
            continue
        p, q = at(b[0], b[4] + b[5]), at(b[2], b[4])
        col = GREEN if b[4] < -0.5 else (BROWN if b[4] < 4 else BLUE)
        d.rectangle([p, q], fill=(240, 224, 184, 120), outline=(*col, 235), width=2)
        if b[4] >= 4 and (b[2] - b[0]) * kx > 26:
            d.polygon([(p[0] - 3, p[1]), (q[0] + 3, p[1]), ((p[0] + q[0]) / 2, p[1] - 22)], outline=(*BLUE, 220))
    ink(d, [(12, ground), (w - 13, ground)], (*BROWN, 255), 4, 1.4)
    f = font(HAND, 27, 600)
    text(d, (w - 24, ground - 16), "the ground, more or less", f, (*BROWN, 255), "rm")
    text(d, (24, h - 32), "cellars, and what is under them", f, (*GREEN, 255), "lm")
    text(d, (w / 2, 40), "THE CASTLE, CUT THROUGH", font(FELL, 36), (*BROWN, 255))
    text(d, (w / 2, 72), "it did not mind", font(HAND, 30, 600), (*PLUM, 255))
    d.rectangle([8, 8, w - 9, h - 9], outline=(*BROWN, 255), width=3)
    return im


def chart_cats(w, h):
    rnd.seed(17)
    im = paper(w, h, (214, 196, 150), 81, 0.16)
    d = ImageDraw.Draw(im, "RGBA")
    text(d, (w / 2, 62), "The East Wing", font(FELL, 58), (*BROWN, 255))
    x0, y0, x1, y1 = w * 0.09, h * 0.19, w * 0.91, h * 0.90
    for off, c in ((0, 255), (9, 130)):
        ink(d, [(x0 + off, y0 + off), (x1 - off, y0 + off), (x1 - off, y1 - off), (x0 + off, y1 - off), (x0 + off, y0 + off)], (*BROWN, c), 5 if not off else 2, 1.0)
    for xs in ((x0 + (x1 - x0) * 0.32), (x0 + (x1 - x0) * 0.68)):
        ink(d, [(xs, y0), (xs, y0 + (y1 - y0) * 0.36)], (*BROWN, 255), 4, 1.0)
        ink(d, [(xs, y0 + (y1 - y0) * 0.60), (xs, y1)], (*BROWN, 255), 4, 1.0)
    text(d, (w / 2, h * 0.52), "here be cats", font(HAND, 84, 650), (*RED, 255))

    def cat(x, y, s, flip):
        c = (*rnd.choice((BROWN, (52, 44, 42), OCHRE)), 255)
        d.ellipse([x - s, y - s * 0.55, x + s, y + s * 0.55], fill=c)
        hx = x + flip * s * 0.72
        d.ellipse([hx - s * 0.42, y - s * 0.72, hx + s * 0.42, y + s * 0.08], fill=c)
        for e in (-1, 1):
            d.polygon([(hx + e * s * 0.36, y - s * 0.46), (hx + e * s * 0.08, y - s * 0.66), (hx + e * s * 0.32, y - s * 0.98)], fill=c)
        d.arc([x - flip * s * 1.0 - s * 0.6, y - s * 0.3, x - flip * s * 1.0 + s * 0.6, y + s * 0.62], 20 if flip > 0 else 60, 120 if flip > 0 else 160, fill=c, width=int(s * 0.22))
    for x, y, s, fl in ((0.2, 0.33, 30, 1), (0.24, 0.74, 34, -1), (0.5, 0.30, 26, -1), (0.47, 0.76, 36, 1), (0.78, 0.35, 34, -1), (0.80, 0.72, 28, 1), (0.62, 0.68, 24, -1)):
        cat(w * x, h * y, s, fl)
    return folds(im, [w // 3, 2 * w // 3], [h // 2])


def chart_wood(w, h):
    rnd.seed(23)
    im = paper(w, h, (222, 206, 164), 91, 0.14)
    d = ImageDraw.Draw(im, "RGBA")
    paths = [[(0.02, 0.86), (0.2, 0.74), (0.34, 0.80), (0.48, 0.62), (0.44, 0.44), (0.58, 0.30), (0.78, 0.34), (0.98, 0.22)],
             [(0.48, 0.62), (0.66, 0.70), (0.80, 0.62), (0.92, 0.74)], [(0.44, 0.44), (0.28, 0.40), (0.16, 0.52)]]
    P = [wobble([(x * w, y * h) for x, y in p], 5, 22) for p in paths]
    well = (0.80 * w, 0.62 * h)
    pts = [q for p in P for q in p]
    trees = []
    for _ in range(2600):
        x, y = rnd.randrange(20, w - 20), rnd.randrange(int(h * 0.2), h - 16)
        if any((x - a) ** 2 + (y - 14 - b) ** 2 < 26 ** 2 for a, b in pts) or math.hypot(x - well[0], y - well[1]) < 66 or (abs(x - well[0]) < 74 and 0 < y - well[1] < 96) or (abs(x - w * 0.17) < 150 and -22 < y - h * 0.60 < 46) or any((x - a) ** 2 + ((y - b) * 1.5) ** 2 < 25 ** 2 for a, b, _ in trees):
            continue
        trees.append((x, y, rnd.uniform(26, 40)))
    for x, y, s in sorted(trees, key=lambda t: t[1]):
        d.line([(x, y), (x, y - s * 0.3)], fill=(*BROWN, 230), width=3)
        d.polygon([(x - s * 0.4, y - s * 0.25), (x + s * 0.4, y - s * 0.25), (x, y - s)], fill=(98, 124, 86, 235), outline=(*BROWN, 235))
    for p in P:
        dashed(d, p, (*RED, 235), 4, 12, 9)
    d.ellipse([well[0] - 34, well[1] - 26, well[0] + 34, well[1] + 26], fill=(196, 214, 226, 255), outline=(*BLUE, 255), width=5)
    text(d, (well[0], well[1] + 48), "moonwell", font(GARA, 34), (*BLUE, 255))
    text(d, (w / 2, h * 0.095), "THE WOOD, ON A GOOD DAY", font(FELL, 50), (*BROWN, 255))
    text(d, (w * 0.17, h * 0.60), "do not follow the lights", font(HAND, 32, 600), (*PLUM, 255))
    d.rectangle([8, 8, w - 9, h - 9], outline=(*BROWN, 255), width=3)
    return folds(im, [w // 2], [h // 2])


def globe():
    """an old globe's skin, wrapped once round: seas nobody has named, lands that wander, gold lines (1024 x 512)"""
    w, h = 1024, 512
    im = paper(w, h, (104, 138, 140), 101, 0.16)
    land = np.zeros((h, w), np.float32)
    lat, lon = np.meshgrid(np.linspace(math.pi / 2, -math.pi / 2, h), np.linspace(0, TAU, w, endpoint=False), indexing="ij")
    P = np.stack([np.cos(lat) * np.cos(lon), np.sin(lat), np.cos(lat) * np.sin(lon)], -1)
    r = np.random.default_rng(12)
    for f, a in ((1.6, 1.0), (3.1, 0.55), (6.3, 0.3), (12.0, 0.15), (24.0, 0.07)):      # waves on the ball itself, so it joins at the seam
        for _ in range(7):
            v = r.normal(size=3)
            v /= np.linalg.norm(v)
            land += a / 7 ** 0.5 * np.sin((P @ v) * f * 1.9 + r.uniform(0, TAU)).astype(np.float32)
    a = np.asarray(im).astype(np.float32)
    up = land > 0.42
    soil = np.array([206, 178, 122], np.float32) * (1 - 0.22 * np.clip(land - 0.42, 0, 1))[..., None]
    a = np.where(up[..., None], soil * (0.9 + 0.1 * a[..., :1] / 104), a)
    for t, c in ((0.42, 0.42), (0.36, 0.86), (0.30, 0.92)):      # the shore, and its echoes
        near = np.abs(land - t) < 0.02
        a[near] *= c
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im, "RGBA")
    for i in range(12):
        d.line([(i * w / 12, 0), (i * w / 12, h)], fill=(214, 176, 92, 120), width=1)
    for i in range(1, 6):
        d.line([(0, i * h / 6), (w, i * h / 6)], fill=(214, 176, 92, 230 if i == 3 else 120), width=2 if i == 3 else 1)
    text(d, (w * 0.62, h * 0.41), "later", font(HAND, 30, 600), (*PENCIL, 255))
    im.save(OUT / "globe.jpg", quality=90)


def charts():
    """x, y, w, h in the 2048 sheet: wing_cartographers_room.gd CHARTS holds the same numbers"""
    im = Image.new("RGB", (2048, 1460), (222, 202, 158))
    for f, x, y, w, h in ((chart_coast, 0, 0, 1260, 790), (chart_sky, 1270, 0, 778, 790), (chart_section, 0, 800, 900, 660), (chart_cats, 910, 800, 1138, 660)):
        im.paste(f(w, h), (x, y))
    im.save(OUT / "charts.jpg", quality=87)
    chart_wood(1024, 620).save(OUT / "chart_wood.jpg", quality=87)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    castle_map()
    charm_board()
    star_rug()
    charm_papers()
    chute_chalk()
    chute_letters()
    great_map()
    charts()
    globe()
    for p in sorted(OUT.glob("*.jpg")):
        print(p.name, Image.open(p).size, p.stat().st_size // 1024, "KB")
