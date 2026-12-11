"""The castle's wren, worked in gold thread, for the East Hall's banners (a decal on the wool: wing_east_hall.gd).
Writes model/wings/tex/banner_wren.png (gold thread, alpha where the thread is) and banner_wren_n.png (its normal map:
the thread stands proud of the cloth, couched in rows).
    python3 scripts/godot/paint_banner_wren.py
"""
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageChops

OUT = Path(__file__).resolve().parents[2] / "godot/CircleRoom/model/wings/tex"
S = 512

def shape() -> Image.Image:
    m = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(m)
    c = S / 2
    d.ellipse([c - 230, c - 230, c + 230, c + 230], outline=255, width=22)      # the roundel
    d.ellipse([c - 196, c - 196, c + 196, c + 196], outline=255, width=6)
    # the wren: a round body, a small head, a fine bill, the short tail cocked straight up, two legs on a sprig
    d.ellipse([c - 110, c - 50, c + 80, c + 95], fill=255)      # body
    d.ellipse([c + 20, c - 100, c + 105, c - 20], fill=255)      # head
    d.polygon([(c + 98, c - 70), (c + 150, c - 64), (c + 98, c - 54)], fill=255)      # bill
    d.polygon([(c - 100, c - 10), (c - 128, c - 120), (c - 100, c - 128), (c - 62, c - 30)], fill=255)      # tail, cocked
    d.line([(c - 15, c + 85), (c - 25, c + 140)], fill=255, width=9)      # legs
    d.line([(c + 25, c + 88), (c + 30, c + 140)], fill=255, width=9)
    d.line([(c - 150, c + 145), (c + 150, c + 140)], fill=255, width=10)      # the sprig
    for k in range(6):      # its leaves, pointed, alternating
        x = c - 135 + k * 52
        up = 1 if k % 2 == 0 else -1
        d.polygon([(x, c + 143), (x + 22, c + 143 - up * 30), (x + 44, c + 141)], fill=255)
    # the eye, the wing's feathers and the tail's bars are left as cloth
    d.ellipse([c + 62, c - 72, c + 78, c - 56], fill=0)
    for k in range(4):
        d.arc([c - 70 + k * 12, c - 20 + k * 10, c + 50 - k * 6, c + 70 - k * 4], 190, 330, fill=0, width=5)
    for k in range(3):
        y = c - 40 - k * 28
        d.line([(c - 118 + k * 6, y), (c - 84 + k * 6, y + 6)], fill=0, width=4)
    return m

def main() -> None:
    m = shape()
    # couched thread: fine rows across the gold, which shade it and give the normal map its ridges
    rows = Image.new("L", (S, S), 0)
    dr = ImageDraw.Draw(rows)
    for y in range(0, S, 6):
        dr.line([(0, y), (S, y + 3)], fill=255, width=3)
    gold = Image.new("RGB", (S, S), (196, 152, 70))
    dark = Image.new("RGB", (S, S), (120, 86, 34))
    col = Image.composite(gold, dark, rows.filter(ImageFilter.GaussianBlur(1)))
    alpha = m.filter(ImageFilter.GaussianBlur(1.2))
    img = col.copy()
    img.putalpha(alpha)
    OUT.mkdir(parents=True, exist_ok=True)
    img.save(OUT / "banner_wren.png")
    # normal: height = the thread (raised, rounded at its edges) plus the rows
    h = ImageChops.multiply(m.filter(ImageFilter.GaussianBlur(3)), rows.filter(ImageFilter.GaussianBlur(1.5)).point(lambda v: 150 + v * 105 // 255))
    px = h.load()
    n = Image.new("RGB", (S, S))
    npx = n.load()
    for y in range(S):
        for x in range(S):
            dx = (px[min(x + 1, S - 1), y] - px[max(x - 1, 0), y]) / 255.0
            dy = (px[x, min(y + 1, S - 1)] - px[x, max(y - 1, 0)]) / 255.0
            nx, ny, nz = -dx * 2.0, dy * 2.0, 1.0
            l = math.sqrt(nx * nx + ny * ny + nz * nz)
            npx[x, y] = (int((nx / l * 0.5 + 0.5) * 255), int((ny / l * 0.5 + 0.5) * 255), int((nz / l * 0.5 + 0.5) * 255))
    n.save(OUT / "banner_wren_n.png")
    print("wrote", OUT / "banner_wren.png")

if __name__ == "__main__":
    main()
