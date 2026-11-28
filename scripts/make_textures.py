"""Procedural, tileable material textures for Wrenhaven's bedroom (bible 5.3).

Each material gets three maps in assets/textures/<name>/:
  albedo.jpg  colour (sRGB)
  normal.jpg  tangent-space normal map (OpenGL convention: green up, as three.js expects)
  rough.jpg   roughness, white = rough
All original, made from filtered noise. The tiling materials wrap seamlessly on all edges.
The rug and the quilt are whole objects, not tiles.

Needs NumPy and Pillow.   python3 scripts/make_textures.py
"""
import os
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

N = 1024
ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")
rng = np.random.default_rng(5303)
INFO = []


# ---------- tileable noise ----------

def noise(h, w, scale, aniso=(1.0, 1.0), power=2.0):
    """Periodic noise made in the frequency domain, so it always tiles.
    scale ~ feature size in pixels; aniso stretches features (x, y)."""
    fy = np.fft.fftfreq(h)[:, None] * h
    fx = np.fft.rfftfreq(w)[None, :] * w
    r = np.sqrt((fx * aniso[0] * scale / w) ** 2 + (fy * aniso[1] * scale / h) ** 2)
    amp = 1.0 / (1.0 + r ** power)
    amp[0, 0] = 0
    spec = (rng.standard_normal((h, w // 2 + 1)) + 1j * rng.standard_normal((h, w // 2 + 1))) * amp
    x = np.fft.irfft2(spec, (h, w))
    x -= x.min(); x /= x.max()
    return x


def fbm(h, w, scale, octaves=4, aniso=(1, 1)):
    acc = np.zeros((h, w)); a = 1.0; tot = 0
    for _ in range(octaves):
        acc += a * noise(h, w, scale, aniso); tot += a; a *= 0.5; scale /= 2
    return acc / tot


def lerp_col(t, a, b):
    a = np.array(a, float); b = np.array(b, float)
    return a * (1 - t[..., None]) + b * t[..., None]


def ramp(t, stops):
    """Colour ramp: stops = [(pos, (r,g,b)), ...]."""
    t = np.clip(t, 0, 1)
    out = np.zeros(t.shape + (3,))
    for (p0, c0), (p1, c1) in zip(stops, stops[1:]):
        m = (t >= p0) & (t <= p1)
        k = (t[m] - p0) / max(1e-6, p1 - p0)
        out[m] = np.array(c0) * (1 - k[:, None]) + np.array(c1) * k[:, None]
    return out


def normal_from_height(hgt, strength, wrap=True):
    if wrap:
        dx = (np.roll(hgt, -1, 1) - np.roll(hgt, 1, 1)) * 0.5
        dy = (np.roll(hgt, -1, 0) - np.roll(hgt, 1, 0)) * 0.5
    else:
        dy, dx = np.gradient(hgt)
    nx, ny, nz = -dx * strength, dy * strength, np.ones_like(hgt)
    l = np.sqrt(nx ** 2 + ny ** 2 + nz ** 2)
    return np.stack([nx / l, ny / l, nz / l], -1)


def save(name, albedo, height, rough, strength, desc, tiles=True, real_size="", wrap=True):
    d = os.path.join(ROOT, name)
    os.makedirs(d, exist_ok=True)
    alb = np.clip(albedo, 0, 255).astype(np.uint8)
    nrm = normal_from_height(height, strength, wrap)
    nimg = ((nrm * 0.5 + 0.5) * 255).astype(np.uint8)
    r = (np.clip(rough, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(alb).save(os.path.join(d, "albedo.jpg"), quality=90)
    Image.fromarray(nimg).save(os.path.join(d, "normal.jpg"), quality=92)
    Image.fromarray(r).save(os.path.join(d, "rough.jpg"), quality=90)
    INFO.append((name, "tiles" if tiles else "whole object", real_size, desc))
    print(" ", name)
    return alb, nrm


# ---------- wood ----------

def grain_field(h, w, ring_freq, warp_amt, streak_scale):
    """Flat-sawn grain: stretched streaks plus warped growth rings, running along x."""
    streak = noise(h, w, streak_scale, aniso=(1.0, 0.06))
    warp = 0.8 * noise(h, w, 600, power=3) + 0.2 * noise(h, w, 200, aniso=(1.0, 0.3), power=3)
    yy = np.mgrid[0:h, 0:w][0] / h
    rings = 0.5 + 0.5 * np.sin(2 * np.pi * (yy * ring_freq + warp * warp_amt))
    rings = rings ** 1.6
    return streak, rings


def fir_floor():
    """Wide fir floorboards, about 2 m square per tile, 8 boards of 25 cm, staggered joints."""
    h = w = N
    boards = 8
    bh = h // boards
    streak, rings = grain_field(h, w, 26, 2.2, 90)
    fine = noise(h, w, 6, aniso=(1, 0.1))
    t = 0.45 * rings + 0.35 * streak + 0.2 * fine
    albedo = ramp(t, [(0, (196, 146, 96)), (0.5, (174, 120, 72)), (1, (128, 80, 44))])
    height = 0.3 * rings + 0.2 * fine
    rough = 0.55 + 0.2 * fine - 0.1 * rings
    yy, xx = np.mgrid[0:h, 0:w]
    for b in range(boards):
        rows = slice(b * bh, (b + 1) * bh)
        tone = rng.uniform(0.86, 1.1)
        albedo[rows] *= tone
        # one end joint per board, staggered, wrapping around the tile
        j = int(rng.uniform(0, w))
        d = np.minimum(np.abs(xx[rows] - j), w - np.abs(xx[rows] - j))
        seam = d < 2
        albedo[rows][seam] *= 0.45
        height[rows][seam] -= 0.8
        # foot-worn sheen down the middle of the room's boards
    gap = (yy % bh) < 3
    albedo[gap] *= 0.35
    height[gap] -= 1.0
    rough[gap] = 0.9
    wear = fbm(h, w, 300, 3)
    albedo *= (0.92 + 0.12 * wear)[..., None]
    return save("fir_floor", albedo, height, rough, 6, "Wide Douglas fir floorboards, honey-coloured, oiled and gently worn.", real_size="2 m x 2 m")


def cedar_rafter():
    """Hand-hewn western red cedar: warm red-brown, adze facets across the grain."""
    h = w = N
    streak, rings = grain_field(h, w, 14, 3.0, 70)
    t = 0.5 * streak + 0.5 * rings
    albedo = ramp(t, [(0, (150, 84, 52)), (0.5, (126, 66, 40)), (1, (92, 46, 28))])
    # adze marks: shallow scoops in rows along the beam
    xx = np.mgrid[0:h, 0:w][1]
    jitter = noise(h, w, 120)
    scoop = (np.sin(2 * np.pi * (xx / w * 7 + jitter * 0.4)) * 0.5 + 0.5) ** 2
    height = 0.35 * scoop + 0.3 * streak + 0.2 * rings
    albedo *= (0.94 + 0.08 * scoop)[..., None]
    rough = 0.7 + 0.15 * noise(h, w, 20)
    return save("cedar_rafter", albedo, height, rough, 5, "Hand-hewn cedar for the rafters and beams, with adze marks.", real_size="1 m x 1 m (grain along U)")


def madrone():
    """Pacific madrone: smooth, rust-red, hand-planed and polished, very fine grain."""
    h = w = N
    streak, rings = grain_field(h, w, 9, 1.4, 160)
    figure = fbm(h, w, 200, 3)
    t = 0.4 * streak + 0.3 * rings + 0.3 * figure
    albedo = ramp(t, [(0, (170, 78, 50)), (0.55, (142, 58, 36)), (1, (104, 40, 26))])
    height = 0.15 * rings + 0.1 * streak
    rough = 0.28 + 0.12 * noise(h, w, 40)
    return save("madrone", albedo, height, rough, 2.5, "Pacific madrone for the bed: rust-red, planed smooth and polished by hands.", real_size="1 m x 1 m (grain along U)")


def walnut():
    h = w = N
    streak, rings = grain_field(h, w, 12, 2.6, 110)
    t = 0.5 * streak + 0.5 * rings
    albedo = ramp(t, [(0, (122, 86, 60)), (0.5, (92, 62, 42)), (1, (58, 38, 26))])
    height = 0.2 * rings + 0.15 * streak
    rough = 0.38 + 0.12 * noise(h, w, 30)
    return save("walnut", albedo, height, rough, 2.5, "Walnut for the bedside tables.", real_size="1 m x 1 m (grain along U)")


# ---------- walls, roof, metal ----------

def plaster():
    """Limewashed plaster, warm cream, with soft trowel sweeps and brush marks."""
    h = w = N
    blot = fbm(h, w, 400, 4)
    trowel = noise(h, w, 180, aniso=(0.5, 1.6))
    brush = noise(h, w, 10, aniso=(0.15, 1))
    grit = noise(h, w, 2)
    t = 0.55 * blot + 0.25 * trowel + 0.1 * brush + 0.1 * grit
    albedo = ramp(t, [(0, (236, 224, 200)), (0.5, (226, 210, 182)), (1, (204, 186, 156))])
    height = 0.6 * trowel + 0.3 * grit + 0.15 * brush
    rough = 0.88 + 0.08 * grit
    return save("plaster_limewash", albedo, height, rough, 4, "Limewashed plaster walls, warm cream, with trowel and brush marks.", real_size="2 m x 2 m")


def slate():
    """Overlapping slate roof tiles: blue-grey, split faces, staggered courses."""
    h = w = N
    rows, cols = 8, 6
    th, tw = h // rows, w // cols
    yy, xx = np.mgrid[0:h, 0:w]
    tone_map = np.zeros((h, w)); height = np.zeros((h, w))
    cleft = noise(h, w, 40, aniso=(1, 0.4))
    for r in range(rows):
        off = (tw // 2) * (r % 2)
        for c in range(cols + 1):
            x0 = c * tw + off + int(rng.integers(-6, 7))
            m = (yy >= r * th) & (yy < (r + 1) * th) & (((xx - x0) % w) < tw)
            tone_map[m] = rng.uniform(0, 1)
            # each slate thickens toward its lower (exposed) edge
            height[m] = ((yy[m] - r * th) / th) * 0.7
    edge = ((yy % th) < 3) | (((xx - (tw // 2) * ((yy // th) % 2)) % tw) < 2)
    t = 0.6 * tone_map + 0.4 * cleft
    albedo = ramp(t, [(0, (78, 86, 96)), (0.5, (62, 68, 78)), (1, (46, 50, 58))])
    albedo[edge] *= 0.4
    height += 0.25 * cleft
    height[edge] -= 0.6
    rough = 0.6 + 0.25 * cleft
    return save("slate_roof", albedo, height, rough, 8, "Slate roof tiles in staggered courses, for the roof and the hearth surround.", real_size="1.5 m x 1.5 m")


def cast_iron():
    h = w = N
    pits = noise(h, w, 3)
    mottling = fbm(h, w, 200, 3)
    t = 0.6 * mottling + 0.4 * pits
    albedo = ramp(t, [(0, (72, 70, 68)), (0.6, (52, 50, 48)), (1, (36, 35, 34))])
    rust = (fbm(h, w, 120, 3) > 0.72)
    albedo[rust] = albedo[rust] * 0.6 + np.array([88, 48, 30]) * 0.4
    height = 0.7 * pits + 0.3 * mottling
    rough = 0.55 + 0.3 * pits
    return save("cast_iron", albedo, height, rough, 5, "Blackened cast iron for the small hearth, a little pitted, with faint rust.", real_size="0.5 m x 0.5 m")


def copper():
    h = w = N
    ham = noise(h, w, 30)
    patina = fbm(h, w, 150, 4)
    albedo = ramp(0.6 * ham + 0.4 * patina, [(0, (200, 120, 80)), (0.6, (170, 96, 60)), (1, (120, 64, 40))])
    green = patina > 0.75
    albedo[green] = albedo[green] * 0.5 + np.array([92, 140, 118]) * 0.5
    rough = 0.3 + 0.3 * patina
    return save("copper_hammered", albedo, ham, rough, 6, "Hammered copper for the log basket and flashing, with a touch of verdigris.", real_size="0.5 m x 0.5 m")


# ---------- textiles ----------

def weave(h, w, period, warp_col, weft_col, slub=0.3):
    """A plain weave: alternating over-under threads, with uneven (slubby) yarn."""
    yy, xx = np.mgrid[0:h, 0:w]
    px = (xx % period) / period; py = (yy % period) / period
    cx = (xx // period) % 2; cy = (yy // period) % 2
    over = (cx ^ cy).astype(bool)
    warp_h = np.sin(np.pi * px) ** 0.6
    weft_h = np.sin(np.pi * py) ** 0.6
    height = np.where(over, warp_h, weft_h)
    s = noise(h, w, period * 6, aniso=(0.1, 1)) * slub + noise(h, w, period * 6, aniso=(1, 0.1)) * slub
    col = np.where(over[..., None], np.array(warp_col, float), np.array(weft_col, float))
    col = col * (0.8 + 0.25 * height[..., None]) * (1 - 0.15 + s[..., None] * 0.3)
    return col, height


def linen():
    h = w = N
    col, height = weave(h, w, 8, (232, 226, 212), (222, 214, 198), slub=0.4)
    wrinkle = fbm(h, w, 300, 3)
    col *= (0.94 + 0.08 * wrinkle)[..., None]
    rough = np.full((h, w), 0.92)
    return save("linen", col, height + 0.8 * wrinkle, rough, 3, "Natural linen for the sheets and pillowcases.", real_size="0.3 m x 0.3 m")


def wool_knit():
    """A chunky knit for the wool throw: rows of V stitches."""
    h = w = N
    sw, sh = 32, 36
    yy, xx = np.mgrid[0:h, 0:w]
    u = (xx % sw) / sw; v = (yy % sh) / sh
    left = np.abs((u * 2) - (0.5 + 0.5 * v))
    right = np.abs((u * 2 - 1) - (0.5 - 0.5 * v))
    d = np.minimum(left, right)
    height = np.clip(1 - d * 3, 0, 1) ** 0.7
    fuzz = noise(h, w, 2)
    base = np.array((198, 172, 132))
    col = base * (0.7 + 0.35 * height[..., None]) * (0.92 + 0.12 * fuzz[..., None])
    rough = np.full((h, w), 0.97)
    return save("wool_knit", col, height + 0.15 * fuzz, rough, 5, "Chunky oatmeal wool knit for the throw blanket.", real_size="0.6 m x 0.6 m")


def rug():
    """The thick wool rug: a whole rug, not a tile. Madder red field, cream and indigo border."""
    w, h = 1024, 768
    yy, xx = np.mgrid[0:h, 0:w]
    pile = noise(h, w, 2.5)
    clouds = fbm(h, w, 250, 3)
    red, cream, indigo, ochre = (150, 52, 40), (226, 208, 172), (46, 58, 92), (196, 146, 64)
    col = np.zeros((h, w, 3)) + np.array(red, float)
    d = np.minimum.reduce([xx, w - 1 - xx, yy, h - 1 - yy])
    col[d < 70] = indigo
    col[(d >= 22) & (d < 30)] = cream
    col[(d >= 58) & (d < 64)] = cream
    # a stepped diamond running through the border
    bx = np.where((d >= 30) & (d < 58))
    phase = ((xx + yy) % 48 < 24)
    m = (d >= 34) & (d < 54) & (np.abs(((xx - yy) % 48) - 24) < (d - 34) % 20 + 2)
    col[m & phase] = ochre
    # medallion in the field
    cx, cy = w / 2, h / 2
    md = np.abs(xx - cx) / 220 + np.abs(yy - cy) / 150
    col[(md < 1) & (md > 0.86)] = cream
    col[md < 0.6] = indigo
    col[(md < 0.42) & (md > 0.32)] = ochre
    col[md < 0.18] = cream
    # corner lozenges
    for sx in (1, -1):
        for sy in (1, -1):
            kx, ky = cx + sx * 330, cy + sy * 210
            q = np.abs(xx - kx) / 60 + np.abs(yy - ky) / 46
            col[q < 1] = ochre
            col[q < 0.5] = indigo
    col *= (0.82 + 0.25 * pile[..., None]) * (0.9 + 0.15 * clouds[..., None])
    # gentle fading toward cream where feet have walked
    worn = np.clip((clouds - 0.6) * 2, 0, 1)
    col = col * (1 - 0.18 * worn[..., None]) + np.array(cream) * 0.18 * worn[..., None]
    # fringe
    fringe = (xx < 10) | (xx > w - 11)
    col[fringe] = np.array(cream) * (0.75 + 0.3 * (np.sin(yy[fringe] * 1.3) * 0.5 + 0.5))[:, None]
    height = 0.8 * pile + 0.3 * clouds
    rough = np.full((h, w), 0.98)
    return save("wool_rug", col, height, rough, 4, "The thick wool rug by the bed: a whole rug with fringed ends (1024 x 768 = 3 m x 2.25 m).", tiles=False, real_size="3 m x 2.25 m", wrap=False)


def quilt():
    """The patchwork quilt: 8 x 8 squares in faded blues and ochres, one embroidered 'E'."""
    n = N
    k = 8
    s = n // k
    blues = [(86, 112, 140), (120, 146, 170), (64, 84, 112), (150, 170, 186), (96, 128, 150)]
    ochres = [(196, 154, 84), (214, 182, 118), (172, 128, 64), (226, 204, 156), (184, 150, 98)]
    creams = [(232, 222, 198), (220, 208, 182)]
    col = np.zeros((n, n, 3)); height = np.zeros((n, n))
    yy, xx = np.mgrid[0:s, 0:s]
    e_square = (5, 2)
    for r in range(k):
        for c in range(k):
            pal = blues if (r + c) % 2 == 0 else ochres
            a = np.array(pal[rng.integers(len(pal))], float)
            b = np.array((creams + blues + ochres)[rng.integers(12)], float)
            kind = rng.integers(5)
            if kind == 0:
                m = (xx // 10 % 2 == 0)                      # stripes
            elif kind == 1:
                m = ((xx % 18 - 9) ** 2 + (yy % 18 - 9) ** 2) < 14   # dots
            elif kind == 2:
                m = ((xx // 16 + yy // 16) % 2 == 0)         # gingham-ish check
            elif kind == 3:
                m = (np.abs(xx - s / 2) + np.abs(yy - s / 2)) < s * 0.32   # diamond
            else:
                m = np.zeros((s, s), bool)                   # plain
            sq = np.where(m[..., None], b * 0.6 + a * 0.4, a)
            # quilted puff: high in the middle, stitched down at the seams
            puff = np.sin(np.pi * xx / s) * np.sin(np.pi * yy / s)
            sl = (slice(r * s, (r + 1) * s), slice(c * s, (c + 1) * s))
            col[sl] = sq; height[sl] = puff
    # embroider an E on one cream square (bible 5.3, object history 2)
    r, c = e_square
    sl = (slice(r * s, (r + 1) * s), slice(c * s, (c + 1) * s))
    col[sl] = creams[0]
    img = Image.new("L", (s, s), 0)
    dr = ImageDraw.Draw(img)
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf", int(s * 0.62))
    except OSError:
        font = ImageFont.load_default()
    dr.text((s / 2, s / 2), "E", fill=255, font=font, anchor="mm")
    em = np.array(img.filter(ImageFilter.GaussianBlur(0.8))) / 255.0
    col[sl] = col[sl] * (1 - em[..., None]) + np.array((70, 92, 124)) * em[..., None]
    height[sl] += em * 0.3
    # fabric weave and fading
    fine, fh = weave(n, n, 4, (255, 255, 255), (240, 240, 240), slub=0.2)
    col *= fine / 255.0
    fade = fbm(n, n, 400, 3)
    col = col * (0.82 + 0.18 * fade[..., None]) + 18 * (1 - fade[..., None])
    gy, gx = np.mgrid[0:n, 0:n]
    seam = ((gx % s) < 2) | ((gy % s) < 2)
    col[seam] *= 0.7; height[seam] = 0
    height += 0.05 * fh
    rough = np.full((n, n), 0.95)
    return save("patchwork_quilt", col, height, rough, 6, "The patchwork quilt in faded blues and ochres, with the embroidered E square.", tiles=False, real_size="2.2 m x 2.2 m")


def fur():
    h = w = N
    flow = noise(h, w, 4, aniso=(1, 0.12))
    clump = fbm(h, w, 60, 3, aniso=(0.5, 1))
    t = 0.6 * flow + 0.4 * clump
    col = ramp(t, [(0, (120, 124, 130)), (0.5, (172, 176, 182)), (1, (214, 216, 220))])
    return save("fur_silver", col, flow + clump, np.full((h, w), 0.9), 4, "The silver-grey faux fur that Elenwe keeps borrowing.", real_size="0.5 m x 0.5 m")


# ---------- round two ----------

def voronoi(h, w, count, seed_jitter=1.0):
    """Tileable Voronoi: distance to nearest and second-nearest point, and the nearest point's id."""
    pts = rng.random((count, 2)) * [h, w]
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    d1 = np.full((h, w), 1e9); d2 = np.full((h, w), 1e9); idx = np.zeros((h, w), int)
    for k, (py, px) in enumerate(pts):
        dy = np.abs(yy - py); dy = np.minimum(dy, h - dy)
        dx = np.abs(xx - px); dx = np.minimum(dx, w - dx)
        d = np.sqrt(dx * dx + dy * dy)
        closer = d < d1
        d2 = np.where(closer, d1, np.minimum(d2, d))
        idx = np.where(closer, k, idx)
        d1 = np.where(closer, d, d1)
    return d1, d2, idx


def basalt():
    """Dressed basalt blocks for the castle walls: dark grey, coursed, with pale lime mortar."""
    h = w = N
    rows = 6; bh = h // rows
    yy, xx = np.mgrid[0:h, 0:w]
    tone = np.zeros((h, w)); height = np.zeros((h, w))
    for r in range(rows):
        widths = []
        x = 0
        while x < w:
            bw = int(rng.uniform(150, 280)); widths.append((x, min(bw, w - x))); x += bw
        off = int(rng.uniform(0, w))
        for x0, bw in widths:
            m = (yy >= r * bh) & (yy < (r + 1) * bh) & (((xx - off) % w >= x0) & ((xx - off) % w < x0 + bw))
            tone[m] = rng.uniform(0, 1)
            # pillowed faces: each block bulges a little
            cy = (yy[m] - r * bh) / bh; cx = (((xx[m] - off) % w) - x0) / bw
            height[m] = np.sin(np.pi * cy) ** 0.4 * np.sin(np.pi * cx) ** 0.4
        # mortar joints for this course
    pits = noise(h, w, 4)
    grain = fbm(h, w, 80, 4)
    joints = height < 0.15
    t = 0.5 * tone + 0.3 * grain + 0.2 * pits
    albedo = ramp(t, [(0, (74, 74, 76)), (0.5, (58, 58, 62)), (1, (40, 40, 44))])
    albedo[joints] = np.array((176, 168, 150)) * (0.85 + 0.2 * pits[joints, None])
    height = height + 0.25 * pits + 0.2 * grain
    rough = np.where(joints, 0.95, 0.72 + 0.15 * pits)
    return save("basalt_wall", albedo, height, rough, 7, "Dressed basalt blocks with pale lime mortar, for the castle's stone walls and fireplaces.", real_size="2 m x 2 m")


def flagstone():
    """Irregular slate-grey flagstones for corridors and the hearth floor."""
    h = w = N
    d1, d2, idx = voronoi(h, w, 26)
    edge = d2 - d1
    joint = edge < 7
    tones = rng.random(26)
    tone = tones[idx]
    grain = fbm(h, w, 120, 4); pits = noise(h, w, 3)
    t = 0.5 * tone + 0.35 * grain + 0.15 * pits
    albedo = ramp(t, [(0, (132, 126, 116)), (0.5, (108, 104, 98)), (1, (84, 82, 80))])
    albedo[joint] *= 0.45
    height = np.clip(edge / 30, 0, 1) ** 0.5 + 0.2 * grain + 0.1 * pits
    rough = np.where(joint, 0.95, 0.65 + 0.2 * grain)
    return save("flagstone_floor", albedo, height, rough, 6, "Irregular flagstones for corridors, the landing and in front of hearths.", real_size="2 m x 2 m")


def oak():
    """Quarter-sawn oak: pale honey, straight grain with silvery ray flecks."""
    h = w = N
    streak, rings = grain_field(h, w, 40, 0.6, 60)
    flecks = (noise(h, w, 18, aniso=(1, 0.25)) > 0.78).astype(float)
    t = 0.5 * streak + 0.3 * rings
    albedo = ramp(t, [(0, (196, 158, 108)), (0.5, (176, 136, 88)), (1, (140, 104, 64))])
    albedo = albedo * (1 - 0.18 * flecks[..., None]) + np.array((214, 186, 140)) * 0.18 * flecks[..., None]
    height = 0.3 * streak + 0.15 * rings + 0.1 * flecks
    rough = 0.45 + 0.15 * noise(h, w, 30)
    return save("oak", albedo, height, rough, 3, "Quarter-sawn oak with ray flecks, for the study desk, shelves and doors.", real_size="1 m x 1 m (grain along U)")


def brass_aged():
    h = w = N
    brush = noise(h, w, 2, aniso=(1, 0.02))
    tarnish = fbm(h, w, 220, 4)
    albedo = ramp(0.3 * brush + 0.7 * tarnish, [(0, (214, 176, 96)), (0.6, (180, 140, 70)), (1, (120, 92, 52))])
    rough = 0.25 + 0.35 * tarnish
    return save("brass_aged", albedo, 0.5 * brush + 0.3 * tarnish, rough, 2, "Brushed brass, darkened where hands rarely reach: candlesticks, door furniture, lamps.", real_size="0.5 m x 0.5 m")


def leather_tan():
    h = w = N
    d1, d2, _ = voronoi(h, w, 900)
    crease = np.clip((d2 - d1) / 6, 0, 1)
    pores = noise(h, w, 2)
    wear = fbm(h, w, 260, 3)
    albedo = ramp(0.6 * wear + 0.2 * pores + 0.2 * (1 - crease), [(0, (150, 92, 54)), (0.5, (120, 70, 40)), (1, (82, 46, 28))])
    height = crease * 0.8 + 0.2 * pores
    rough = 0.45 + 0.25 * (1 - wear)
    return save("leather_tan", albedo, height, rough, 4, "Worn tan leather for the study's wingback chairs and book bindings.", real_size="0.5 m x 0.5 m")


def velvet_moss():
    """Moss-green wool velvet for the window-seat cushion: pile that shades with direction."""
    h = w = N
    pile = noise(h, w, 2)
    crush = fbm(h, w, 160, 3, aniso=(1, 0.6))
    albedo = ramp(0.7 * crush + 0.3 * pile, [(0, (112, 132, 72)), (0.5, (86, 106, 54)), (1, (58, 74, 38))])
    rough = 0.8 + 0.15 * crush
    return save("velvet_moss", albedo, 0.4 * pile + 0.6 * crush, rough, 2, "Moss-green velvet for the window-seat cushion.", real_size="0.5 m x 0.5 m")


def fern_wallpaper():
    """Hand-blocked wallpaper: sage ground with cream fern fronds in a half-drop repeat."""
    W = H = N
    img = Image.new("RGB", (W, H), (150, 164, 138))
    d = ImageDraw.Draw(img)
    def frond(cx, cy, length, ang, col):
        segs = 16
        for k in range(segs):
            t = k / segs
            x = cx + math.cos(ang) * length * t; y = cy + math.sin(ang) * length * t
            leaf = length * 0.22 * math.sin(math.pi * min(1, t * 1.1 + 0.05))
            for side in (-1, 1):
                a2 = ang + side * 1.0
                x2 = x + math.cos(a2) * leaf; y2 = y + math.sin(a2) * leaf
                for ox in (-W, 0, W):
                    for oy in (-H, 0, H):
                        d.line([x + ox, y + oy, x2 + ox, y2 + oy], fill=col, width=5)
            for ox in (-W, 0, W):
                for oy in (-H, 0, H):
                    d.line([x + ox, y + oy, x + math.cos(ang) * length / segs + ox, y + math.sin(ang) * length / segs + oy], fill=col, width=4)
    import math as _m
    for gx in range(2):
        for gy in range(2):
            cx = gx * W / 2 + W / 4; cy = gy * H / 2 + H / 4 + (H / 4 if gx % 2 else 0)
            frond(cx, cy + 150, 300, -_m.pi / 2 - 0.25, (232, 226, 200))
            frond(cx + 10, cy + 150, 220, -_m.pi / 2 + 0.6, (214, 210, 180))
            frond(cx - 10, cy + 150, 200, -_m.pi / 2 - 1.0, (214, 210, 180))
    arr = np.array(img).astype(float)
    paper = fbm(H, W, 300, 3); speck = noise(H, W, 2)
    arr *= (0.9 + 0.12 * paper[..., None]) * (0.97 + 0.05 * speck[..., None])
    height = 0.1 * speck + 0.1 * (arr.mean(-1) / 255)
    return save("wallpaper_fern", arr, height, np.full((H, W), 0.85), 1.5, "Block-printed fern wallpaper in sage and cream, for the study's walls.", real_size="0.6 m x 0.6 m")


def parchment():
    h = w = N
    blot = fbm(h, w, 300, 4); fibre = noise(h, w, 3, aniso=(1, 0.3)); foxing = (fbm(h, w, 40, 3) > 0.74).astype(float)
    albedo = ramp(0.6 * blot + 0.4 * fibre, [(0, (240, 228, 196)), (0.6, (226, 208, 168)), (1, (196, 170, 124))])
    albedo = albedo * (1 - 0.2 * foxing[..., None]) + np.array((168, 120, 72)) * 0.2 * foxing[..., None]
    return save("parchment", albedo, 0.3 * fibre + 0.2 * blot, np.full((h, w), 0.9), 1.5, "Old paper with foxing, for book pages, notes and the journal.", real_size="0.3 m x 0.3 m")


def starry_ceiling():
    """The enchanted ceiling between the rafters: deep indigo with stars and a faint nebula.
    Use the albedo as the emissive map too."""
    h = w = N
    neb = fbm(h, w, 400, 5)
    albedo = ramp(neb, [(0, (14, 16, 42)), (0.6, (26, 24, 66)), (1, (60, 44, 96))])
    n_st = 1400
    ys = rng.integers(0, h, n_st); xs = rng.integers(0, w, n_st)
    mag = rng.power(4, n_st)
    yy, xx = np.mgrid[-4:5, -4:5]
    for y, x, m in zip(ys, xs, mag):
        r = 0.6 + 2.2 * m ** 3
        spot = np.exp(-(xx ** 2 + yy ** 2) / (2 * r * r)) * (120 + 135 * m)
        tint = np.array((1.0, 0.95, 0.85)) if rng.random() < 0.6 else np.array((0.8, 0.88, 1.0))
        ty = (y + yy) % h; tx = (x + xx) % w
        albedo[ty, tx] = np.maximum(albedo[ty, tx], spot[..., None] * tint)
    return save("starry_ceiling", albedo, neb * 0.1, np.full((h, w), 0.9), 0.5, "The enchanted ceiling: indigo sky, stars and a faint nebula. Use the albedo as the emissive map too.", real_size="3 m x 3 m")


# ---------- preview ----------

def preview(results):
    """A sheet of swatches, each lit from the upper left using its own normal map."""
    cell = 300
    cols = 4
    rows = (len(results) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cell + (cols + 1) * 20, rows * (cell + 44) + 20), (30, 34, 36))
    dr = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 18)
    except OSError:
        font = ImageFont.load_default()
    L = np.array([-0.5, 0.6, 0.62]); L /= np.linalg.norm(L)
    for i, (name, alb, nrm) in enumerate(results):
        a = np.array(Image.fromarray(alb).resize((cell, cell), Image.LANCZOS), float)
        nn = np.array(Image.fromarray(((nrm * 0.5 + 0.5) * 255).astype(np.uint8)).resize((cell, cell), Image.LANCZOS), float) / 127.5 - 1
        shade = np.clip((nn * L).sum(-1), 0, 1) * 0.75 + 0.35
        lit = np.clip(a * shade[..., None], 0, 255).astype(np.uint8)
        x = 20 + (i % cols) * (cell + 20); y = 20 + (i // cols) * (cell + 44)
        sheet.paste(Image.fromarray(lit), (x, y))
        dr.text((x, y + cell + 8), name, fill=(220, 224, 220), font=font)
    out = os.path.join(ROOT, "preview.jpg")
    sheet.save(out, quality=88)
    return out


def main():
    makers = [fir_floor, plaster, rug, quilt, linen, wool_knit, fur, madrone,
              cedar_rafter, walnut, slate, cast_iron, copper,
              basalt, flagstone, oak, brass_aged, leather_tan, velvet_moss, fern_wallpaper, parchment, starry_ceiling]
    results = []
    for f in makers:
        name = f.__name__
        alb, nrm = f()
        results.append((INFO[-1][0], alb, nrm))
    print("preview:", preview(results))
    with open(os.path.join(ROOT, "MANIFEST.md"), "w") as fh:
        fh.write("# Texture manifest\n\nAll textures are original, generated by `scripts/make_textures.py`. No third-party material: yours to use however you like (see assets/CREDITS.md).\n\n"
                 "Each folder holds `albedo.jpg` (sRGB colour), `normal.jpg` (OpenGL-style, green up, as three.js expects) "
                 "and `rough.jpg` (white = rough). 1024 px.\n\n"
                 "| Folder | Kind | Real size of one image | What it is |\n| --- | --- | --- | --- |\n")
        for name, kind, size, desc in INFO:
            fh.write(f"| `{name}/` | {kind} | {size} | {desc} |\n")


if __name__ == "__main__":
    main()
