"""The castle's globes: an old engraved map of a world nobody has finished charting, drawn for a sphere.
Writes model/furniture/globe.jpg (colour). Run: python3 scripts/godot/make_globe.py"""
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter, sobel

OUT = os.path.join(os.path.dirname(__file__), '../../godot/CircleRoom/model/furniture/')
FONT = os.path.join(os.path.dirname(__file__), '../../godot/CircleRoom/art/fonts/EBGaramond-Italic-Variable.ttf')
W, H, S = 1024, 512, 2
w, h = W * S, H * S
rng = np.random.default_rng(1601)
lon, lat = np.meshgrid((np.arange(w) + .5) / w * 2 * np.pi, np.pi / 2 - (np.arange(h) + .5) / h * np.pi)
P = np.stack([np.cos(lat) * np.cos(lon), np.sin(lat), np.cos(lat) * np.sin(lon)], -1).astype(np.float32)


def noise(freq, seed, octaves=5):
    """smooth noise that closes round the sphere: waves in many directions"""
    r = np.random.default_rng(seed)
    out = np.zeros((h, w), np.float32)
    amp = 1.
    for o in range(octaves):
        for _ in range(9):
            d = r.normal(size=3)
            d /= np.linalg.norm(d)
            out += amp * np.sin(P @ (d * freq * r.uniform(.7, 1.3)).astype(np.float32) + r.uniform(0, 6.28))
        freq *= 2.05
        amp *= .52
    return out / 4.


land_h = noise(2.3, 7) + .12 * noise(26, 9, 2) - .32 - .5 * np.maximum(0, np.abs(np.sin(lat)) - .86) * 6
land = gaussian_filter((land_h > 0).astype(np.float32), 1.0, mode=('nearest', 'wrap'))
coast = np.clip(np.hypot(sobel(land, 0), sobel(land, 1)) * .7, 0, 1)
near = np.clip(gaussian_filter((land_h > 0).astype(np.float32), 16, mode=('nearest', 'wrap')) * 2, 0, 1) * (1 - land)
paper = .5 + .5 * np.clip(noise(5, 3) * .5, -1, 1)
sea = np.array([104, 128, 116]) * (1 - .16 * paper[..., None]) + np.array([26, 22, 8]) * near[..., None]
tints = np.array([[206, 176, 116], [196, 150, 104], [172, 168, 108], [214, 188, 138]], float)      # the old washes, a country to each
which = (np.clip(noise(3.1, 21, 2) * 1.6 + 2, 0, 3.99)).astype(int)
earth = tints[which] * (.9 + .14 * paper[..., None])
border = np.hypot(sobel(which.astype(float), 0), sobel(which.astype(float), 1)) > 0
earth[border] *= .68
pic = sea * (1 - land[..., None]) + earth * land[..., None]
# water lining along every shore
band = gaussian_filter((land_h > 0).astype(np.float32), 9, mode=('nearest', 'wrap')) * (1 - land)
pic *= 1 - .22 * ((np.sin(band * 46) > .55) & (band > .03) & (band < .45))[..., None]
pic *= 1 - .75 * coast[..., None]
im = Image.fromarray(pic.clip(0, 255).astype('uint8'))
d = ImageDraw.Draw(im, 'RGBA')
ink = (58, 40, 24)
for k in range(24):
    d.line([(k * w / 24, h * .04), (k * w / 24, h * .96)], fill=ink + (90,), width=2)
for k in range(1, 12):
    d.line([(0, k * h / 12), (w, k * h / 12)], fill=ink + (90,), width=2)
for k in range(0, w, 16):      # the equator, ruled and ticked
    d.rectangle([k, h / 2 - 5, k + 8, h / 2 + 5], fill=ink + (190,))
d.line([(0, h / 2 - 6), (w, h / 2 - 6)], fill=ink + (200,), width=2)
d.line([(0, h / 2 + 6), (w, h / 2 + 6)], fill=ink + (200,), width=2)
d.line([(x, h / 2 - math.sin(x / w * 2 * math.pi) * h * 23.5 / 180) for x in range(0, w + 1, 8)], fill=(140, 52, 34, 190), width=4)      # the sun's road
# hills on the land, little inked humps in ranges
hill = noise(4.2, 33, 2)
for _ in range(5200):
    x, y = int(rng.integers(w)), int(rng.integers(int(h * .12), int(h * .88)))
    if land[y, x] > .99 and abs(hill[y, x]) < .05:
        s = rng.uniform(7, 13)
        d.line([(x - s, y + s * .6), (x - s * .2, y - s * .6), (x + s * .8, y + s * .6)], fill=ink + (200,), width=2)
        d.line([(x, y - s * .2), (x + s * .5, y + s * .55)], fill=ink + (110,), width=3)
deep = np.argwhere((gaussian_filter(land, 46, mode=('nearest', 'wrap')) < .05) & (np.abs(lat) < .85))


def sea_spot(taken, gap, wide=0):
    for _ in range(4000):
        y, x = deep[rng.integers(len(deep))]
        if 170 < x < w - 330 and land[y, max(0, x - wide):x + wide + 1].max() < .05 and all(math.hypot(x - a, y - b) > gap for a, b in taken):
            taken.append((x, y))
            return int(x), int(y)
    return None


taken = []
for k in range(3):      # sea serpents, three coils and a head
    at = sea_spot(taken, 330, 110)
    if at is None:
        break
    x, y = at
    for c in range(3):
        r = 30 - 6 * c
        d.arc([x + c * 50 - r, y - r, x + c * 50 + r, y + r], 180, 360, fill=ink + (230,), width=13 - 2 * c)
        d.arc([x + c * 50 - r + 2, y - r + 2, x + c * 50 + r - 2, y + r - 2], 185, 355, fill=(122, 132, 84, 255), width=7 - c)
    d.line([(x - 30, y), (x - 38, y - 46), (x - 66, y - 54)], fill=ink + (230,), width=11, joint='curve')
    d.polygon([(x - 62, y - 64), (x - 92, y - 50), (x - 62, y - 44)], fill=ink + (235,))
    for q in range(5):
        d.arc([x - 60 + q * 44, y, x - 24 + q * 44, y + 14], 0, 180, fill=ink + (150,), width=2)
for k in range(3):      # compass roses and their lines
    at = sea_spot(taken, 300)
    if at is None:
        break
    x, y = at
    for q in range(16):
        a = q * math.pi / 8
        d.line([(x, y), (x + math.cos(a) * 420, y + math.sin(a) * 420)], fill=ink + (48,), width=2)
        r = 46 if q % 4 == 0 else (30 if q % 2 == 0 else 18)
        t = (math.cos(a), math.sin(a))
        d.polygon([(x + t[0] * r, y + t[1] * r), (x - t[1] * 6, y + t[0] * 6), (x + t[1] * 6, y - t[0] * 6)], fill=((140, 52, 34, 235) if q % 4 == 0 else ink + (220,)))
    d.ellipse([x - 24, y - 24, x + 24, y + 24], outline=ink + (200,), width=2)
f = ImageFont.truetype(FONT, 38)
for text in ('Mare Serpentis', 'The Unnamed Sea', 'Hic Dormiunt Lunae'):
    at = sea_spot(taken, 150, 190)
    if at:
        d.text(at, text, font=f, fill=ink + (225,), anchor='mm')
im = im.resize((W, H), Image.LANCZOS)
a = np.asarray(im).astype(float)
age = np.asarray(Image.fromarray(((noise(9, 50) * .5 + .5).clip(0, 1) * 255).astype('uint8')).resize((W, H))).astype(float) / 255
a = a * (.80 + .22 * age[..., None]) * np.array([1., .965, .88])      # a century of varnish
os.makedirs(OUT, exist_ok=True)
Image.fromarray(a.clip(0, 255).astype('uint8')).save(OUT + 'globe.jpg', quality=90)
