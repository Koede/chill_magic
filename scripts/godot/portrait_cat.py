"""The hall cat: a plump grey tabby asleep on a red velvet cushion with gold piping and tassels. Built with portrait_kit
(fur is thousands of strands over a shaded underpainting, the cushion is shaded velvet, the face is sculpted by hand).

    python scripts/godot/portrait_cat.py      writes /tmp/claude-0/scratch/portraits/cat.jpg and cat_awake.jpg (previews)
paint(awake=False) returns the PIL image at the cat's canvas size (0.62 x 0.82 m at 760 px/m);
paint(awake=True) is the SAME picture with one amber eye open (everything else, brushwork included, is identical: the eye is
painted over the finished oil layer, so the two frames can be swapped in the room as you walk past).
"""
import sys
import time
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import portrait_kit as K
from portrait_kit import F32
import portrait_cat_face as CF
from portrait_cat_face import make_frame, stripe_set, fur, fur_shade, WHITE, STRIPE

W_M, H_M = 0.62, 0.82
HC, TILT = (236.0, 262.0), 7.0          # head centre (px) and clockwise lean in degrees

GOLD = ("#4a3010", "#c79c3e", "#fff2b4")


# ------------------------------------------------------------------------------------------------------------ cushion
def seam_y(x):
    """The front edge of the pillow: its piping sags in the middle where the cat's weight is."""
    return 556 + 36 * np.clip(1 - ((x - 236) / 275.0) ** 2, 0, 1) ** 1.2


def pool(h, w, cx, cy, rx, ry, floor):
    """Light falls off from the cat's face: a soft pool of window light, the corners sink into shadow."""
    yy, xx = np.mgrid[0:h, 0:w].astype(F32)
    d = ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2
    return (floor + (1.1 - floor) * np.exp(-d * 0.7))[..., None]


def cushion(c, rng, cat_mask):
    """Red velvet cushion seen from slightly above, with a dent under the cat, puckers at the corners and twisted gold piping."""
    h, w = c.h, c.w
    pts = [(-30, 472), (40, 452), (236, 440), (430, 452), (500, 472), (505, 670), (-35, 670)]
    cm = K.poly_mask(h, w, pts, 2.0, smooth=2)
    yy = np.mgrid[0:h, 0:w][0].astype(F32)
    xx = np.mgrid[0:h, 0:w][1].astype(F32)
    sy = seam_y(xx)
    z = K.inflate(cm, 70, 0.7) * 60
    z += np.where(yy > sy, -(yy - sy) * 0.55, (yy - 440) * 0.12)
    z += K.line_mask(h, w, [(x, seam_y(x)) for x in range(-30, 510, 20)], 40, 12, smooth=1) * 22     # the plump seam
    z -= K.blur(cat_mask, 30) * 26                                                                      # the dent under the cat
    paths = K.fan_paths(rng, (-12, 548), 6, -40, 30, 140, sway=8) + K.fan_paths(rng, (484, 548), 6, 150, 220, 140, sway=8)
    paths += K.fan_paths(rng, (236, 600), 5, 235, 305, 60, sway=6)
    z += K.fold_field(h, w, paths, rng, ridge=13, crease=3, amp=1.0, fine=0.12) * cm
    z += 3.0 * K.noise(h, w, 24, 10, rng)
    col = K.cloth(z, "velvet", K.PAL["red_velvet"], seed=8, amp=1.0, sheen=1.0, shadow=0.45, warm=0.2)
    col = col * 1.15 * (0.82 + 0.3 * np.exp(-(((xx - 150) / 300.0) ** 2 + ((yy - 520) / 160.0) ** 2)))[..., None]       # window light from the left
    c.over(col, cm)
    return cm


def piping(c, rng):
    """Gold twisted cord along the seam, shaded as a round tube with a spiral of light and dark."""
    h, w = c.h, c.w
    pts = [(x, seam_y(x)) for x in range(-30, 511, 12)]
    arc = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(np.array(pts, float), axis=0).T))])
    from PIL import Image, ImageDraw
    sim = Image.new("F", (w, h), 0)
    sd = ImageDraw.Draw(sim)
    for i in range(len(pts) - 1):
        sd.line([pts[i], pts[i + 1]], fill=float(arc[i]), width=13)
    s = np.asarray(sim, F32)
    m = K.line_mask(h, w, pts, 13, 1.0, smooth=2)
    yy = np.mgrid[0:h, 0:w][0].astype(F32)
    z = K.inflate(m, 3.2, 0.8) * 8
    z = z + 0.9 * np.sin(s * 0.62 + (yy - seam_y(np.mgrid[0:h, 0:w][1])) * 0.55) * m          # the twist of the cord
    col = K.shade_height(z, m, *GOLD, warm=0.1, shadow=0.45, ao=0.3, spec=0.5, k=1.6)
    K.drop_shadow(c, m, 3, 7, 4, 0.7)
    c.over(col, m)


def tassel(c, rng, x, y, seed):
    """A gold tassel: a round knob, a bound neck, and a skirt of hanging threads."""
    h, w = c.h, c.w
    skirt = K.poly_mask(h, w, [(x - 11, y + 12), (x + 11, y + 12), (x + 18, y + 50), (x - 18, y + 50)], 1.5, smooth=1)
    zs = K.inflate(skirt, 6, 0.8) * 12
    under = K.shade_height(zs, skirt, "#2c1c06", "#946a22", "#e8c060", ao=0.3, shadow=0.4)
    K.drop_shadow(c, skirt, 4, 6, 5, 0.6)
    c.over(under, skirt * 0.9)
    roots = np.stack([x + rng.uniform(-11, 11, 380), y + rng.uniform(12, 20, 380)], 1)
    st = K.flow_strands(rng, roots, lambda px, py: ((px - x) / 55.0 + 0.03 * np.sin(py / 6), np.ones_like(px)), steps=14, step_px=4.4, length=(0.75, 1.0), wobble=(0.05, 30.0))
    K.draw_strands(c, st, under, width=(1.3, 2.1), alpha=(0.7, 1.0), jitter=26, seed=seed, taper=0.8)
    K.draw_strands(c, [s for s in st if rng.random() < 0.3], "#e6bd58", width=(0.9, 1.3), alpha=(0.4, 0.7), seed=seed + 1, taper=0.8)
    for cy, rr in ((y, 12), (y + 13, 7)):       # knob and bound neck
        km = K.ell_mask(h, w, x, cy, rr, rr * (1.05 if rr > 8 else 0.7), 1.0)
        c.over(K.shade_height(K.inflate(km, rr * 0.45, 0.7) * 11, km, *GOLD, ao=0.2, shadow=0.35, spec=0.6, k=1.5), km)


# ------------------------------------------------------------------------------------------------------------- body
def body(c, rng, F):
    """The cat's body (a plump mound), tail curled across the front, and the tucked front paws. Returns the masks."""
    h, w = c.h, c.w
    pts = [(150, 300), (106, 334), (76, 392), (58, 456), (64, 508), (112, 536), (236, 546), (360, 536), (408, 508), (414, 456), (396, 392), (366, 334), (322, 300), (236, 284)]
    bm = K.poly_mask(h, w, pts, 2.0, smooth=3)
    hips = [(124, 464), (348, 464)]
    paths = K.fan_paths(rng, (236, 300), 9, 40, 140, 200, sway=20)
    paths += K.fan_paths(rng, (124, 400), 6, 60, 170, 130, sway=14) + K.fan_paths(rng, (348, 400), 6, 10, 120, 130, sway=14)
    z = K.volume(bm, 46, size=96) + K.fold_field(h, w, paths, rng, ridge=17, crease=0, amp=0.9, fine=0.12) * bm
    for hxy in hips:
        z += 34 * K.ell_mask(h, w, hxy[0], hxy[1], 60, 56, 22) * bm
    stripes = stripe_set(h, w, CF.body_stripes(rng, (236, 282), hips), rng)
    white = K.poly_mask(h, w, [(196, 405), (276, 405), (284, 440), (264, 480), (236, 488), (208, 480), (188, 440)], 12, smooth=3) * 0.9
    under = fur_shade(z, [(WHITE, white), (STRIPE, stripes * 0.85 * (1 - white * 0.9))], k=1.5)
    yy_, xx_ = np.mgrid[0:h, 0:w].astype(F32)
    # form light on the mound: lit from the upper left, rolling into shade on the right flank and toward the cushion
    lit = np.clip(1.18 - 0.5 * (xx_ - 110) / 300.0, 0.6, 1.2) * np.clip(1.12 - 0.42 * (yy_ - 330) / 220.0, 0.62, 1.12)
    under = under * lit[..., None]
    K.drop_shadow(c, bm, 8, 12, 14, 0.7)
    c.over(under, bm)

    def field(x, y):         # fur runs down and out from the shoulders, rounding the haunches
        dx, dy = x - 236, y - 230
        ln = np.hypot(dx, dy) + 1e-6
        return dx / ln * 0.7 + 0.1 * np.sin(y / 20.0), dy / ln * 0.55 + 0.45
    fur(c, rng, bm, under, field, 12000, 6, 3.8, (1.1, 2.2), 3, tufts=700, rim=600)

    # tail: lies on the cushion in front, ringed, with a dark tip
    tp = [(414, 470), (402, 510), (346, 545), (240, 562), (136, 552), (94, 522), (82, 484)]
    tpath = K.chaikin(tp, 3, closed=False)
    tm = K.line_mask(h, w, tp, 46, 2.0, smooth=3)
    zt = K.inflate(tm, 14, 0.75) * 46 + 3 * K.noise(h, w, 14, 14, rng)
    rings = np.zeros((h, w), F32)
    for i in range(12, len(tpath) - 6, 5):
        d = tpath[min(i + 1, len(tpath) - 1)] - tpath[i - 1]
        n = np.array([-d[1], d[0]]) / (np.hypot(*d) + 1e-9)
        rings = np.maximum(rings, K.line_mask(h, w, [tuple(tpath[i] - n * 34), tuple(tpath[i] + n * 34)], 14, 2.5))
    tip = K.ell_mask(h, w, tpath[-1][0], tpath[-1][1], 32, 24, 5.0)
    st_t = np.clip(rings * (0.9 + 0.2 * K.noise(h, w, 8, 8, rng)) + tip, 0, 1)
    under_t = fur_shade(zt, [(STRIPE, st_t * tm)], k=2.3, shadow=0.55) * 0.9
    # a tube lit from above: the underside turns toward the cushion's red bounce and darkens
    gy_ = np.gradient(K.blur(tm, 9), axis=0)
    under_t = under_t * (1 - 0.5 * np.clip(-gy_ * 9, 0, 1))[..., None] * (1 + 0.15 * np.clip(gy_ * 9, 0, 1))[..., None]
    c.rgb = c.rgb * (1 - 0.45 * K.blur(tm, 7) * (1 - tm) * bm)[..., None]      # contact shadow where the tail meets the body
    K.drop_shadow(c, tm, 4, 12, 9, 0.75, receiver=None)
    c.over(under_t, tm)

    def tfield(x, y):        # along the tail, taken from the path itself
        d = np.stack([x, y], 1)[:, None, :] - tpath[None, :, :]
        j = np.argmin((d ** 2).sum(2), 1)
        t = tpath[np.minimum(j + 1, len(tpath) - 1)] - tpath[np.maximum(j - 1, 0)]
        t = t / (np.linalg.norm(t, axis=1, keepdims=True) + 1e-9)
        return t[:, 0] * 0.9 - t[:, 1] * 0.15 * 0, t[:, 1] * 0.9 + 0.25
    fur(c, rng, tm, under_t, tfield, 3800, 6, 3.6, (1.1, 2.1), 13, tufts=260)

    # front paws, tucked under the chest
    paws = []
    for px, py, rot in ((184, 380, -10), (290, 382, 10)):
        pm = K.ell_mask(h, w, px, py, 40, 29, 2.0, rot=rot)
        zp = K.inflate(pm, 9, 0.7) * 30
        for dxx in (-14, 0, 14):                  # toe grooves
            zp -= K.line_mask(h, w, [(px + dxx - 2, py + 6), (px + dxx, py + 28)], 3, 1.5) * 5
        pw = K.ell_mask(h, w, px, py + 12, 34, 20, 8.0) * 0.9
        pu = fur_shade(zp, [(WHITE, pw)])
        K.drop_shadow(c, pm, 3, 9, 6, 0.7)
        c.over(pu, pm)
        paws.append((pm, pu))

    def pfield(x, y):
        return (x - 236) / 160.0, np.ones_like(x)
    for pm, pu in paws:
        fur(c, rng, pm, pu, pfield, 1100, 5, 3.4, (1.1, 2.0), 17, tufts=90)
    return bm, tm, paws


# ----------------------------------------------------------------------------------------------------------- picture
def paint_raw():
    """Everything except the oil pass. Returns (canvas, frame, seconds)."""
    t0 = time.time()
    rng = np.random.default_rng(23)
    c = K.Canvas(W_M, H_M)
    h, w = c.h, c.w
    c.rgb = K.background(h, w, "#0d0a08", "#2a1e13", glow=(0.40, 0.30, 0.55, "#80603a", 0.8), curtain=("right", "green_wool", 0.24, 0.32), seed=4)
    F = make_frame(HC, TILT)
    cat_guess = K.poly_mask(h, w, [(60, 330), (150, 290), (322, 290), (420, 330), (440, 500), (240, 570), (60, 500)], 6, smooth=2)
    cushion(c, rng, cat_guess)
    piping(c, rng)
    tassel(c, rng, 16, 566, 31)
    tassel(c, rng, 456, 566, 32)
    bm, tm, paws = body(c, rng, F)
    CF.head(c, rng, F, bm)
    c.rgb = c.rgb * pool(h, w, 205, 300, 310, 360, 0.5)          # chiaroscuro: one pool of window light, the rest sinks
    return c, F, time.time() - t0


_CACHE = {}


def paint(awake=False):
    """The finished portrait. Both versions share one oil pass; the awake one adds the open eye afterwards."""
    if "oil" not in _CACHE:
        c, F, _ = paint_raw()
        _CACHE["oil"] = (K.oil_pass(c.rgb, keep=c.keep, seed=21), F)
    rgb, F = _CACHE["oil"]
    if awake:
        c2 = K.Canvas(W_M, H_M)
        c2.rgb = rgb.copy()
        CF.open_eye(c2, F, np.random.default_rng(77))
        rgb = c2.rgb
    return K.finish(rgb, seed=31)


if __name__ == "__main__":
    out = Path("/tmp/claude-0/scratch/portraits")
    out.mkdir(parents=True, exist_ok=True)
    from PIL import Image
    t = time.time()
    c, F, tr = paint_raw()
    Image.fromarray(np.clip(c.rgb, 0, 255).astype(np.uint8)).save(out / "cat_raw.png")
    t1 = time.time()
    _CACHE["oil"] = (K.oil_pass(c.rgb, keep=c.keep, seed=21), F)
    t2 = time.time()
    for name, aw in (("cat.jpg", False), ("cat_awake.jpg", True)):
        K.save_preview(paint(aw), out / name)
    print("raw", round(tr, 1), "s; oil", round(t2 - t1, 1), "s; total", round(time.time() - t, 1), "s")
