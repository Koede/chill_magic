"""Paints the Lantern Bath rules sign (web/bathhouse/rules_sign.png, copied to godot/CircleRoom/art/bath_rules_sign.png).
Re-run: python3 scripts/bath/make_rules_sign.py"""
import random, shutil
from PIL import Image, ImageDraw, ImageFont, ImageFilter
random.seed(7)
W, H = 1024, 640
img = Image.new("RGB", (W, H), (96, 66, 42))
px = img.load()
# wood grain: horizontal streaks
for y in range(H):
    base = 0.5 + 0.5 * __import__("math").sin(y * 0.09 + random.random() * 0.3)
    for x in range(W):
        n = random.random() * 10
        d = int(base * 14 + n)
        r, g, b = px[x, y]; px[x, y] = (r + d, g + d - 3, b + d - 6)
img = img.filter(ImageFilter.GaussianBlur(0.8))
d = ImageDraw.Draw(img)
# painted panel: cream, slightly uneven edge
m = 46
d.rounded_rectangle((m, m, W - m, H - m), 26, fill=(233, 220, 190), outline=(60, 94, 88), width=12)
d.rounded_rectangle((m + 26, m + 26, W - m - 26, H - m - 26), 14, outline=(60, 94, 88), width=3)
# paint mottling
ov = Image.new("RGBA", (W, H), (0, 0, 0, 0)); od = ImageDraw.Draw(ov)
for _ in range(900):
    x, y = random.randint(m, W - m), random.randint(m, H - m)
    od.ellipse((x, y, x + random.randint(6, 40), y + random.randint(3, 14)), fill=(120, 90, 50, random.randint(4, 14)))
img = Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB"); d = ImageDraw.Draw(img)
F = "godot/CircleRoom/art/fonts/IMFellEnglish-Regular.ttf"
head = ImageFont.truetype(F, 66); body = ImageFont.truetype(F, 92); small = ImageFont.truetype(F, 44)
ink, teal = (52, 38, 30), (52, 100, 96)
def ctr(t, y, f, c):
    w = d.textlength(t, font=f); d.text(((W - w) / 2 + random.uniform(-2, 2), y), t, font=f, fill=c)
ctr("~ Bath Rules ~", 82, head, teal)
d.line((200, 170, W - 200, 170), fill=teal, width=3)
for t, y in (("No running", 200), ("Don't eat the bubbles", 308), ("Relaxxx", 416)):
    ctr(t, y, body, ink)
# tiny painted bubbles in the corners
for cx, cy, r in ((120, 540, 16), (150, 520, 9), (880, 128, 12), (906, 150, 7), (860, 540, 14), (120, 130, 10)):
    d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=teal, width=3)
    d.arc((cx - r + 4, cy - r + 4, cx + r - 4, cy + r - 4), 200, 260, fill=(255, 255, 255), width=3)
# worn edge + corner nails
for cx, cy in ((m + 14, m + 14), (W - m - 14, m + 14), (m + 14, H - m - 14), (W - m - 14, H - m - 14)):
    d.ellipse((cx - 9, cy - 9, cx + 9, cy + 9), fill=(70, 62, 55))
img.save("web/bathhouse/rules_sign.png")
shutil.copy("web/bathhouse/rules_sign.png", "godot/CircleRoom/art/bath_rules_sign.png")
