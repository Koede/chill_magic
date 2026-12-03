"""Paint the Entrance Hall's own pictures for its dressing pass (design bible section 13, 'Art identity'): painted and
stylised, no photographs, in the palette's families. scripts/wing_entrance_hall.gd hangs them.

    python scripts/godot/paint_entrance.py      writes godot/CircleRoom/model/wings/tex/hall_<name>.jpg / .png

  hall_plaster      hand-trowelled plaster, mottled enough to read under candlelight (neutral; tinted in the room)
  hall_banner       a wren-teal wool banner with the gold wren sigil, a border and a fringe line
  hall_hanging      an oxblood hanging for the south gable: the sigil, two borders and the academy's name
  hall_runner       the stair runner: oxblood wool with mustard edges, laid by the metre
  hall_art_0..2     three small paintings for the stair wall: the lighthouse at night, the academy at dusk, the fog wood
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "godot" / "CircleRoom" / "model" / "wings" / "tex"
FONT = ROOT / "godot" / "CircleRoom" / "art" / "fonts" / "IMFellEnglish-Regular.ttf"
SIGIL = ROOT / "assets" / "runes" / "wren_sigil.png"
rng = np.random.default_rng(11)


def noise(h, w, sx, sy):
    """Seamless soft noise, -1 to 1, blobs about sx by sy pixels."""
    f = np.fft.fft2(rng.normal(size=(h, w)))
    ky, kx = np.fft.fftfreq(h)[:, None], np.fft.fftfreq(w)[None, :]
    out = np.real(np.fft.ifft2(f * np.exp(-((kx * sx) ** 2 + (ky * sy) ** 2) * 8)))
    return np.clip(out / (np.abs(out).max() + 1e-9), -1, 1)


def hexrgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float)


def to_img(rgb):
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8))


def plaster():
    """Trowel strokes: broad soft clouds, then smaller crisp-edged patches where the trowel lifted, a few hairlines."""
    n = 1024
    broad = noise(n, n, 160, 120)
    patches = noise(n, n, 40, 26)
    lifted = np.tanh(patches * 4.0) * 0.5 + 0.5            # soft-edged islands
    fine = noise(n, n, 6, 6)
    v = 0.86 + 0.06 * broad + 0.045 * (lifted - 0.5) + 0.012 * fine
    # hairline cracks: a few wandering lines, faint
    im = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(im)
    for _ in range(5):
        x, y = rng.uniform(0, n), rng.uniform(0, n)
        a = rng.uniform(0, np.pi * 2)
        pts = [(x, y)]
        for _ in range(int(rng.integers(8, 20))):
            a += rng.normal(0, 0.5)
            x, y = x + np.cos(a) * 9, y + np.sin(a) * 9
            pts.append((x % n, y % n))
        for p, q in zip(pts, pts[1:]):
            if abs(p[0] - q[0]) < 40 and abs(p[1] - q[1]) < 40:
                d.line([p, q], fill=255, width=1)
    crack = np.asarray(im.filter(ImageFilter.GaussianBlur(0.7)), float) / 255
    v -= 0.07 * crack
    warm = noise(n, n, 220, 220)
    rgb = np.stack([v * (1 + 0.035 * warm), v, v * (1 - 0.05 * warm)], -1) * 255
    to_img(rgb).save(OUT / "hall_plaster.jpg", quality=90)


def wool(h, w, base, k=0.10):
    """Painted wool: the base colour with a soft weave and slow cloudy changes."""
    yy, xx = np.mgrid[0:h, 0:w]
    weave = np.sin(xx * 2 * np.pi / 4.0) * np.sin(yy * 2 * np.pi / 4.0)
    shade = 1.0 + k * noise(h, w, 90, 140) + 0.035 * weave + 0.02 * noise(h, w, 4, 4)
    return hexrgb(base)[None, None, :] * shade[..., None]


def stamp(rgb, img, box, colour):
    """Lay img's alpha onto rgb inside box (x0, y0, x1, y1) in colour, as embroidery: slightly raised and soft."""
    x0, y0, x1, y1 = box
    a = np.asarray(img.resize((x1 - x0, y1 - y0), Image.LANCZOS).split()[-1], float) / 255
    a = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8)), float) / 255
    c = hexrgb(colour)
    region = rgb[y0:y1, x0:x1]
    lit = c * (0.92 + 0.12 * noise(y1 - y0, x1 - x0, 3, 3))[..., None]
    rgb[y0:y1, x0:x1] = region * (1 - a[..., None]) + lit * a[..., None]


def border(rgb, inset, width, colour):
    h, w, _ = rgb.shape
    m = np.zeros((h, w), bool)
    m[inset:h - inset, inset:inset + width] = True
    m[inset:h - inset, w - inset - width:w - inset] = True
    m[inset:inset + width, inset:w - inset] = True
    m[h - inset - width:h - inset, inset:w - inset] = True
    rgb[m] = rgb[m] * 0.25 + hexrgb(colour) * 0.75


def banner():
    """512 by 1280: 0.9 m by 2.25 m. Teal wool, gold sigil, a mustard border, a swallowtail cut out at the foot."""
    h, w = 1280, 512
    rgb = wool(h, w, "#2F6470")
    border(rgb, 22, 10, "#C9A455")
    border(rgb, 44, 4, "#B98A3C")
    sig = Image.open(SIGIL).convert("RGBA")
    stamp(rgb, sig, (76, 300, 436, 660), "#E3C27A")
    # three small diamonds down the lower half
    for k in range(3):
        cy, cx = 780 + k * 110, w // 2
        yy, xx = np.mgrid[0:h, 0:w]
        dm = (np.abs(xx - cx) / 26 + np.abs(yy - cy) / 38) < 1
        rgb[dm] = rgb[dm] * 0.2 + hexrgb("#C9A455") * 0.8
    # swallowtail foot: alpha cut
    yy, xx = np.mgrid[0:h, 0:w]
    tail = (yy > h - 170) & (np.abs(xx - w / 2) < (yy - (h - 170)) * 1.1)
    a = np.where(tail, 0, 255).astype(np.uint8)
    # a dark band along the top where it wraps the pole
    rgb[:28] *= 0.6
    img = Image.fromarray(np.dstack([np.clip(rgb, 0, 255).astype(np.uint8), a]), "RGBA")
    img.save(OUT / "hall_banner.png")


def hanging():
    """768 by 1024: 1.8 m by 2.4 m. Oxblood wool, a moss and gold border, the sigil, and the academy's name."""
    h, w = 1024, 768
    rgb = wool(h, w, "#5A2F2A", 0.12)
    border(rgb, 18, 16, "#4F6238")
    border(rgb, 40, 6, "#C9A455")
    border(rgb, 54, 3, "#B98A3C")
    sig = Image.open(SIGIL).convert("RGBA")
    stamp(rgb, sig, (184, 170, 584, 570), "#E3C27A")
    img = to_img(rgb)
    d = ImageDraw.Draw(img)
    font = ImageFont.truetype(str(FONT), 74)
    for text, y in (("WRENHAVEN", 640), ("ACADEMY", 730)):
        tw = d.textlength(text, font=font)
        d.text(((w - tw) / 2 + 2, y + 2), text, font=font, fill=(40, 18, 14))
        d.text(((w - tw) / 2, y), text, font=font, fill=(222, 190, 120))
    small = ImageFont.truetype(str(FONT), 34)
    motto = "lux in tempestate"
    tw = d.textlength(motto, font=small)
    d.text(((w - tw) / 2, 852), motto, font=small, fill=(200, 170, 110))
    img = img.filter(ImageFilter.GaussianBlur(0.6))
    img.save(OUT / "hall_hanging.jpg", quality=90)


def runner():
    """256 by 512, tiles along its length: oxblood wool, mustard edges, a thin moss line."""
    h, w = 512, 256
    rgb = wool(h, w, "#6A2F30", 0.08)
    for x0, x1, c in ((0, 22, "#B98A3C"), (234, 256, "#B98A3C"), (30, 36, "#4F6238"), (220, 226, "#4F6238")):
        rgb[:, x0:x1] = rgb[:, x0:x1] * 0.25 + hexrgb(c) * 0.75
    to_img(rgb).save(OUT / "hall_runner.jpg", quality=90)


# ---------------------------------------------------------------- three small paintings, flat shapes and soft edges

def soft_poly(h, w, pts, blur=1.5):
    im = Image.new("L", (w, h), 0)
    ImageDraw.Draw(im).polygon([(float(x), float(y)) for x, y in pts], fill=255)
    return np.asarray(im.filter(ImageFilter.GaussianBlur(blur)), float)[..., None] / 255


def soft_disc(h, w, cx, cy, r, blur=1.5):
    im = Image.new("L", (w, h), 0)
    ImageDraw.Draw(im).ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
    return np.asarray(im.filter(ImageFilter.GaussianBlur(blur)), float)[..., None] / 255


def sky(h, w, top, low, horizon):
    t = (np.arange(h)[:, None, None] / horizon).clip(0, 1) ** 1.2
    return hexrgb(top) * (1 - t) + hexrgb(low) * t + np.zeros((h, w, 3))


def brush(rgb, k=10):
    """Painterly: short dabs of colour change and a canvas tooth."""
    h, w, _ = rgb.shape
    dab = noise(h, w, 5, 2) * 0.5 + noise(h, w, 14, 5) * 0.5
    tooth = noise(h, w, 1.5, 1.5)
    return rgb * (1 + 0.05 * dab + 0.025 * tooth)[..., None] + k * noise(h, w, 30, 30)[..., None]


def ridge(w, base, amp, seed_scale):
    xs = np.arange(w)
    r = noise(1, w * 2, 0.1, 90 * seed_scale)[0, :w]
    return base + amp * r + 0.3 * amp * noise(1, w * 2, 0.1, 20)[0, :w]


def hills(rgb, base, amp, colour, scale=1.0, blur=1.2):
    h, w, _ = rgb.shape
    top = ridge(w, base, amp, scale)
    pts = [(0, h)] + [(x, top[x]) for x in range(w)] + [(w, h)]
    m = soft_poly(h, w, pts, blur)
    return rgb * (1 - m) + hexrgb(colour) * m


def art_lighthouse():
    h, w = 384, 512
    rgb = sky(h, w, "#141A3A", "#3F5F8A", 250)
    clouds = noise(h, w, 70, 18)[..., None]
    rgb = rgb + (clouds > 0.15) * 18 * clouds
    rgb = rgb * (1 - soft_disc(h, w, 360, 80, 22, 2)) + hexrgb("#F2EFE8") * soft_disc(h, w, 360, 80, 22, 2)
    rgb += hexrgb("#F2EFE8") * 0.18 * np.exp(-((np.mgrid[0:h, 0:w][1] - 360) ** 2 + (np.mgrid[0:h, 0:w][0] - 80) ** 2) / 2500)[..., None]
    sea = np.zeros((h, w, 1))
    sea[250:] = 1
    rgb = rgb * (1 - sea) + hexrgb("#1D2F45") * sea * (1 + 0.15 * noise(h, w, 2, 60)[..., None])
    # moon path on the water
    yy, xx = np.mgrid[0:h, 0:w]
    path = ((yy > 252) & (np.abs(xx - 360 + (yy - 250) * 0.1) < 6 + (yy - 250) * 0.25) & (noise(h, w, 1.5, 20) > 0.05))[..., None]
    rgb = rgb + path * 60
    rgb = hills(rgb, 236, 6, "#20283A", 0.5)
    # the headland and the lighthouse
    m = soft_poly(h, w, [(0, 384), (0, 230), (60, 218), (140, 226), (200, 250), (250, 290), (280, 384)])
    rgb = rgb * (1 - m) + hexrgb("#1B1F24") * m
    tower = soft_poly(h, w, [(100, 222), (106, 140), (126, 140), (132, 222)], 0.8)
    rgb = rgb * (1 - tower) + hexrgb("#D8C39A") * 0.8 * tower
    stripe = soft_poly(h, w, [(104, 180), (105, 165), (128, 165), (129, 180)], 0.6)
    rgb = rgb * (1 - stripe) + hexrgb("#8C3B3B") * stripe
    lamp = soft_disc(h, w, 116, 132, 9, 2)
    rgb = rgb * (1 - lamp) + hexrgb("#FFDB99") * lamp
    beam = soft_poly(h, w, [(116, 128), (300, 100), (300, 150)], 6) * 0.22
    rgb = rgb + hexrgb("#FFDB99") * beam
    return brush(rgb)


def art_academy():
    h, w = 384, 512
    rgb = sky(h, w, "#5A4A7A", "#E8A86A", 260)
    clouds = noise(h, w, 90, 14)[..., None]
    rgb = rgb + (clouds > 0.2) * 30 * clouds * np.array([1.0, 0.7, 0.5])
    rgb = hills(rgb, 262, 10, "#6A5A70", 0.6)
    rgb = hills(rgb, 300, 8, "#3D4A48", 1.0)
    # the academy on its rise: a long hall, a tower, a slimmer tower, lit windows
    body = soft_poly(h, w, [(190, 300), (190, 230), (330, 230), (330, 300)], 0.8)
    rgb = rgb * (1 - body) + hexrgb("#3A3438") * body
    roof = soft_poly(h, w, [(184, 232), (260, 196), (336, 232)], 0.8)
    rgb = rgb * (1 - roof) + hexrgb("#2A2A33") * roof
    tower = soft_poly(h, w, [(320, 300), (320, 170), (356, 170), (356, 300)], 0.8)
    rgb = rgb * (1 - tower) + hexrgb("#3A3438") * tower
    cap = soft_poly(h, w, [(314, 172), (338, 120), (362, 172)], 0.8)
    rgb = rgb * (1 - cap) + hexrgb("#2F4A5A") * cap
    t2 = soft_poly(h, w, [(196, 300), (196, 200), (216, 200), (216, 300)], 0.8)
    rgb = rgb * (1 - t2) + hexrgb("#3A3438") * t2
    cap2 = soft_poly(h, w, [(192, 202), (206, 168), (220, 202)], 0.8)
    rgb = rgb * (1 - cap2) + hexrgb("#2F4A5A") * cap2
    for x, y in ((230, 250), (252, 250), (274, 250), (296, 250), (334, 190), (334, 230), (204, 230)):
        win = soft_disc(h, w, x, y, 4, 1.2)
        rgb = rgb * (1 - win) + hexrgb("#FFB65C") * win
    rgb = hills(rgb, 330, 6, "#2C3A2E", 1.4)
    return brush(rgb)


def art_wood():
    h, w = 384, 512
    rgb = sky(h, w, "#B8C4BC", "#DDE0D4", 300)
    rgb = hills(rgb, 318, 4, "#7E8F7E", 1.0, 3)
    for depth, (colour, base, height, count) in enumerate((("#9AA8A0", 300, 150, 9), ("#6F857A", 330, 200, 7), ("#3F5A48", 384, 260, 5))):
        for k in range(count):
            cx = (k + 0.5) * w / count + rng.uniform(-20, 20)
            top = base - height * rng.uniform(0.7, 1.0)
            half = 26 + 10 * depth
            pts = [(cx, top)]
            tiers = 5
            for t in range(1, tiers + 1):
                y = top + (base - top) * t / tiers
                pts += [(cx + half * t / tiers * 1.5, y), (cx + half * t / tiers * 0.7, y)]
            pts += [(cx - half * 0.7, base)]
            right = pts[1:]
            left = [(2 * cx - x, y) for x, y in reversed(right)]
            m = soft_poly(h, w, [pts[0]] + right + left, 1.2 + (2 - depth))
            rgb = rgb * (1 - m) + hexrgb(colour) * m
        fog = np.clip((np.arange(h)[:, None, None] - (base - 60)) / 80, 0, 1) * 0.35
        rgb = rgb * (1 - fog) + hexrgb("#DDE0D4") * fog
    path = soft_poly(h, w, [(230, 384), (250, 300), (262, 300), (300, 384)], 3)
    rgb = rgb * (1 - path * 0.6) + hexrgb("#B98A3C") * path * 0.6
    rgb = hills(rgb, 372, 5, "#3A5040", 1.0, 2)
    return brush(rgb, 6)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    plaster()
    banner()
    hanging()
    runner()
    for k, art in enumerate((art_lighthouse, art_academy, art_wood)):
        to_img(art()).save(OUT / f"hall_art_{k}.jpg", quality=90)
    for f in sorted(OUT.glob("hall_*.*g")):
        print(f.name, f.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
