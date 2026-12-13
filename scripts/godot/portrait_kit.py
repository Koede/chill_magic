"""Shared oil painter for the Portrait Hall (design bible section 13, 'Art identity': painted, stylised, never a photograph).

Procedural numpy + Pillow only. Images are float32 arrays (h, w, 3) in 0..255 RGB; masks are float32 (h, w) in 0..1. Pixel
coordinates are (x, y), y DOWN. PX = 760 px per metre. Light comes from the UPPER LEFT (LIGHT) in every helper. Import only
`portrait_kit` (it re-exports the head code from portrait_kit_face.py). Proof of use: portrait_headmaster.py.

Recipe:  c = Canvas(w_m, h_m);  c.rgb = background(...);  bodies: fold_field -> cloth -> c.over(rgb, mask);  head: paint_head;
         brows; hair/beard: shaded mass + flow_strands + draw_strands;  rgb = oil_pass(c.rgb, keep=c.keep, seed);  finish(rgb, seed)

API
 Basics    hx('#rrggbb') -> float32[3]       smoothstep(a, b, x)      noise(h, w, sx, sy=None, r=None) -> about [-1, 1]
           blur(a, sigma)  (h,w) or (h,w,3)
 Masks     poly_mask(h, w, pts, blur_px=1.5, smooth=0)   smooth=3 rounds the corners (Chaikin)   chaikin(pts, it, closed)
           ell_mask(h, w, cx, cy, rx, ry, blur_px=1.5, rot=0)    line_mask(h, w, pts, width, blur_px=1, smooth=0)
           inflate(mask, sigma, power=.8) -> 0..1 pillow height from a flat mask (cushion, cap, hood, hair mass)
 Canvas    Canvas(w_m, h_m): .rgb .keep .w .h   .over(rgb, m) composite an image through a mask   .fill('#hex', m)
           .keep_add(m, k=1) mark pixels the oil pass must leave crisp (paint_head and brows do this for eyes, lips, lines)
           drop_shadow(c, mask, dx=10, dy=14, sigma=12, k=.5, receiver=None)  soft contact shadow, lower right of the mask
 Shading   normals(z, k=1)   lambert(n, wrap=.25) -> 0..1, flat-facing = .55   cast_shadow(z, steps, elev, soft) -> 0..1
           ramp3(t, dark, mid, light, warm=0)   shade_height(z, mask, dark, mid, light, albedo=None, warm=0, shadow=.5, ao=.5,
           spec=0, k=1, wrap=.25, ao_r=7) -> rgb: shade any height field (px units) with a 3-colour ramp, hex strings ok
 Cloth     PAL[name] = (dark, mid, light, sheen): black_wool red_velvet blue_velvet green_wool brown_wool white_linen rose_wool
           fan_paths(rng, anchor, n, a0, a1, length, sway=14)  folds fanning from a point (angles in degrees, 90 = straight down)
           row_paths(rng, n, x0, x1, y0, y1, sway=12, fan=0, cx=None)   folds hanging between y0 and y1 (fan>0 spreads downward)
           fold_field(h, w, paths, rng, ridge=18, crease=5, amp=1, fine=.25) -> height (a ridge + shadow-side crease per path,
             small riding folds and broad swells; ridge is the fold width in px, amp 1.5-2.5 for dramatic cloth)
           cloth(z, kind, palette, seed=0, amp=1, sheen=.5, shadow=.4, warm=0) -> rgb; kind 'velvet' 'wool' 'linen' 'silk'
 Ground    background(h, w, dark, mid, glow=(fx, fy, fr, '#hex', k), curtain=(side, palette, width_frac, dim), stars=0, seed=0)
           glow centre and radius are fractions of the width/height; curtain side 'left' or 'right', palette a PAL key.
 Head      info = paint_head(c, cx, cy, R, H=None, age=.3, jaw=1, nose=1, lips=1, eyes=0, eye_round=.3, brow=1, skin=SKIN['fair'],
                  blush=0, tilt=0, ears=True, cheeks=0, chin=1, iris='#6a7f86', seed=0)
             R = half width in px, H = half height (default 1.3 R). age 0..1 (wrinkles, hollows, bags); eyes 0 = closed lids,
             1 = open; tilt in degrees, + = clockwise; cheeks 0..1 = round young cheeks; jaw < 1 narrows the lower face.
             Bald and uncovered: add hair, cap, beard after. SKIN: fair ruddy tan pale_old rosy = (dark, mid, light).
             info.pt(u, v) -> canvas (x, y) of a face point (u across, + right; v down: -1 crown, 0 eyes, .4 nose base, .58 mouth,
             1 chin); info.mask = full-canvas head alpha; info.R, info.H, info.tilt, info.cx, info.cy.
           brows(c, info, colour, thick=1, n=90, length=.12, tilt_out=0, seed=1, lift=0) many-hair eyebrows
 Strands   flow_strands(rng, roots, field, steps=30, step_px=4, length=(.7, 1), wobble=(.12, 40), stop=None, stop_thresh=(.25, .6))
             roots (n,2) px; field(x, y) -> (dx, dy) flow direction (arrays); stop = mask the strands die outside (ragged ends)
           draw_strands(c, strands, src, width=(1, 2.2), alpha=(.6, 1), jitter=14, lighten=0, seed=0, clump=None, ss=2, taper=.35)
             src = shaded underpainting image to take colour from, or a single colour; lighten shifts brightness (-1..1);
             clump = (h,w) field in -1..1 that brightens whole locks.   volume(mask, sigma, power=.8, size=60) -> mass height
             Hair recipe: z = volume(mask) + fold_field(...) * mask; under = shade_height(z, ...); c.over(under, mask);
             strands over it. Fur, wool and grass work the same way.
 Oil pass  oil_pass(rgb, keep=None, seed=0, dabs=1, weave=1, impasto=1) -> rgb: Kuwahara patches, error-driven brush dabs that
           follow the forms, bristle streaks, impasto light from the upper left, canvas weave. Fine structure (strands, lashes)
           and c.keep stay crisp, so paint hair as strands, never as a smooth blob.
 Finish    finish(rgb, seed, crack=1, edge=.8, varnish=1) -> PIL.Image: brown edge darkening, craquelure, yellowed varnish, bloom
 Utility   save_preview(img, path): full-size JPEG plus '<name>_small.png' 300 px wide (how it reads across the hall)
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

PX = 760          # pixels per metre of canvas
F32 = np.float32
LIGHT = np.array([-0.52, -0.58, 0.63], F32)
LIGHT /= np.linalg.norm(LIGHT)


# ----------------------------------------------------------------------------------------------------------- basics
def hx(s):
    if not isinstance(s, str):
        return np.asarray(s, F32)
    return np.array([int(s[i:i + 2], 16) for i in (1, 3, 5)], F32)


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a + 1e-9), 0, 1)
    return t * t * (3 - 2 * t)


def noise(h, w, sx, sy=None, r=None):
    """Smooth noise in about [-1, 1]; sx, sy are feature sizes in px (about the blob width)."""
    sy = sx if sy is None else sy
    r = r or np.random.default_rng(0)
    f = np.fft.rfft2(r.standard_normal((h, w)).astype(F32))
    ky, kx = np.fft.fftfreq(h)[:, None], np.fft.rfftfreq(w)[None, :]
    out = np.fft.irfft2(f * np.exp(-((kx * sx) ** 2 + (ky * sy) ** 2) * 8), s=(h, w)).astype(F32)
    return out / (np.abs(out).max() + 1e-9)


def _box(a, r, axis):
    n = a.shape[axis]
    pad = [(0, 0)] * a.ndim
    pad[axis] = (r + 1, r)
    c = np.cumsum(np.pad(a, pad, mode="edge"), axis=axis, dtype=F32)
    hi, lo = [slice(None)] * a.ndim, [slice(None)] * a.ndim
    hi[axis], lo[axis] = slice(2 * r + 1, 2 * r + 1 + n), slice(0, n)
    return (c[tuple(hi)] - c[tuple(lo)]) / F32(2 * r + 1)


def blur(a, s):
    """Three box passes per axis: a fast Gaussian look-alike that keeps the edges honest."""
    a = np.asarray(a, F32)
    if s < 0.6:
        return a
    r = max(1, int(round((np.sqrt(4 * s * s + 1) - 1) / 2)))
    for ax in (0, 1):
        for _ in range(3):
            a = _box(a, r, ax)
    return a


# ------------------------------------------------------------------------------------------------------------ masks
def chaikin(pts, it=3, closed=True):
    p = np.asarray(pts, float)
    for _ in range(it):
        q = np.roll(p, -1, 0) if closed else p[1:]
        a = p if closed else p[:-1]
        n = np.empty((len(a) * 2, 2))
        n[0::2], n[1::2] = a * 0.75 + q * 0.25, a * 0.25 + q * 0.75
        p = n if closed else np.vstack([p[:1], n, p[-1:]])
    return p


def _draw_mask(h, w, fn, blur_px):
    im = Image.new("L", (w, h), 0)
    fn(ImageDraw.Draw(im))
    return blur(np.asarray(im, F32) / 255, blur_px)


def poly_mask(h, w, pts, blur_px=1.5, smooth=0):
    p = chaikin(pts, smooth) if smooth else np.asarray(pts, float)
    return _draw_mask(h, w, lambda d: d.polygon([tuple(q) for q in p], fill=255), blur_px)


def ell_mask(h, w, cx, cy, rx, ry, blur_px=1.5, rot=0.0):
    if rot:
        t = np.linspace(0, 2 * np.pi, 72, endpoint=False)
        c, s = np.cos(np.radians(rot)), np.sin(np.radians(rot))
        pts = [(cx + rx * np.cos(a) * c - ry * np.sin(a) * s, cy + rx * np.cos(a) * s + ry * np.sin(a) * c) for a in t]
        return poly_mask(h, w, pts, blur_px)
    return _draw_mask(h, w, lambda d: d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=255), blur_px)


def line_mask(h, w, pts, width, blur_px=1.0, smooth=0):
    p = chaikin(pts, smooth, closed=False) if smooth else np.asarray(pts, float)
    return _draw_mask(h, w, lambda d: d.line([tuple(q) for q in p], fill=255, width=max(1, int(width)), joint="curve"), blur_px)


def inflate(mask, sigma, power=0.8):
    """Turn a flat mask into a pillow: blur it wide, then shape it. Gives cheap believable roundness (0..1)."""
    return np.clip(blur(mask, sigma) * 1.6, 0, 1) ** power * (mask > 0.02)


class Canvas:
    def __init__(self, w_m, h_m):
        self.w, self.h = int(w_m * PX), int(h_m * PX)
        self.rgb = np.zeros((self.h, self.w, 3), F32)
        self.keep = np.zeros((self.h, self.w), F32)        # eyes, lips, lashes: the oil pass leaves these crisp

    def over(self, rgb, m):
        m = m[..., None]
        self.rgb = self.rgb * (1 - m) + rgb * m

    def fill(self, colour, m):
        self.over(np.broadcast_to(hx(colour), self.rgb.shape), m)

    def keep_add(self, m, k=1.0):
        self.keep = np.maximum(self.keep, m * k)


def drop_shadow(c, mask, dx=10, dy=14, sigma=12, k=0.5, receiver=None):
    """Darken what lies below/right of `mask` (the light is upper left): a soft contact shadow, left out under the mask itself."""
    sh = blur(np.roll(np.roll(mask, dy, 0), dx, 1), sigma) * (1 - mask)
    if receiver is not None:
        sh = sh * receiver
    c.rgb *= (1 - k * sh)[..., None]


# --------------------------------------------------------------------------------------------------------- shading
def normals(height, k=1.0):
    gy, gx = np.gradient(np.asarray(height, F32))
    n = np.dstack([-gx * k, -gy * k, np.ones_like(gx)])
    return n / np.linalg.norm(n, axis=2, keepdims=True)


def lambert(n, wrap=0.25):
    """Light value 0..1 for ramp3: a surface facing the viewer is 0.55 (the 'mid' colour), facing the light 0.97, turned away 0.
    wrap softens the shadow side (0.3 = skin, 0 = hard)."""
    d = n @ LIGHT - LIGHT[2]
    return np.clip(0.55 + np.where(d > 0, d * 1.15, d * 1.15 / (1 + 2.2 * wrap)), 0, 1)


def cast_shadow(z, steps=24, elev=0.9, soft=0.25):
    """Ray-march the height field toward the light (upper left); 1 where something taller blocks it (nose, brow, fold)."""
    d = LIGHT[:2] / np.abs(LIGHT[:2]).max()
    sh = np.zeros_like(z)
    for k in range(2, steps + 1):
        dx, dy = int(round(d[0] * k)), int(round(d[1] * k))
        zs = np.roll(np.roll(z, -dy, 0), -dx, 1)
        sh = np.maximum(sh, (zs - z - k * elev * 0.5) / (k * soft + 1.0))
    return np.clip(sh, 0, 1)


def ramp3(t, dark, mid, light, warm=0.0):
    t = np.clip(t, 0, 1)[..., None]
    a = dark + (mid - dark) * smoothstep(0, 0.52, t)
    b = mid + (light - mid) * smoothstep(0.5, 1.0, t)
    out = np.where(t < 0.5, a, b)
    if warm:       # the red of light bleeding through skin in the half-shadow
        out = out + warm * np.exp(-((t - 0.3) / 0.14) ** 2) * np.array([34, 3, -10], F32)
    return out


def shade_height(z, mask, dark, mid, light, albedo=None, warm=0.0, shadow=0.5, ao=0.5, spec=0.0, k=1.0, wrap=0.25, ao_r=7):
    """Lit-from-upper-left shading of a height field with a 3-colour ramp. albedo: optional (h,w,3) multiplier (about 1)."""
    z = np.asarray(z, F32)
    t = lambert(normals(z, k), wrap)
    if ao:
        t = t * (1 - ao * np.clip((blur(z, ao_r) - z) * 0.35, 0, 1))
    if shadow:
        t = t * (1 - shadow * blur(cast_shadow(z), 1.2))
    col = ramp3(t, hx(dark), hx(mid), hx(light), warm)
    if albedo is not None:
        col = col * albedo
    if spec:
        h = LIGHT + np.array([0, 0, 1], F32)
        h = h / np.linalg.norm(h)
        col = col + spec * 255 * (np.clip(normals(z, k) @ h, 0, 1) ** 38)[..., None]
    return col


# ------------------------------------------------------------------------------------------------------------ cloth
PAL = {                      # (dark, mid, light, sheen)
    "black_wool": ("#08080c", "#262833", "#70768e", "#a0a8c4"),
    "red_velvet": ("#26040a", "#7a1320", "#c8432f", "#ff8a6a"),
    "blue_velvet": ("#070b24", "#1c2a62", "#4a64b0", "#93aef0"),
    "green_wool": ("#0c1f14", "#2d5a3c", "#6a9a62", "#a8cc90"),
    "brown_wool": ("#1d0f08", "#5a3220", "#a8704a", "#d8a47a"),
    "white_linen": ("#6e6a68", "#c9c3b6", "#f6f0e2", "#ffffff"),
    "rose_wool": ("#3a1418", "#8a3c40", "#d8908a", "#f0b8aa"),
}


def fan_paths(rng, anchor, n, a0, a1, length, sway=14, steps=14, jitter=0.15):
    """n fold centre lines fanning from `anchor` between angles a0..a1 (degrees, 90 = straight down). Cloth hung from a point."""
    paths = []
    for i in range(n):
        a = np.radians(np.interp(i + rng.uniform(-jitter, jitter), [0, max(n - 1, 1)], [a0, a1]))
        L = length * rng.uniform(0.75, 1.1)
        ph, sw = rng.uniform(0, 6.28), sway * rng.uniform(0.5, 1.3)
        pts = []
        for t in np.linspace(0.0, 1.0, steps):
            d = np.array([np.cos(a), np.sin(a)])
            nrm = np.array([-d[1], d[0]])
            pts.append(np.asarray(anchor, float) + d * L * t + nrm * sw * np.sin(ph + t * 4.2) * t)
        paths.append(np.array(pts))
    return paths


def row_paths(rng, n, x0, x1, y0, y1, sway=12, steps=14, fan=0.0, cx=None):
    """n roughly vertical fold lines hanging from y0 to y1 across x0..x1 (fan > 0 spreads them toward the bottom)."""
    cx = (x0 + x1) / 2 if cx is None else cx
    out = []
    for i in range(n):
        xs = x0 + (x1 - x0) * (i + rng.uniform(0.1, 0.9)) / n
        ph, sw = rng.uniform(0, 6.28), sway * rng.uniform(0.4, 1.2)
        pts = []
        for t in np.linspace(0, 1, steps):
            pts.append((xs + (xs - cx) * fan * t + sw * np.sin(ph + t * 5.0), y0 + (y1 - y0) * t))
        out.append(np.array(pts))
    return out


def _ridge(z, pts, sigma, amp, taper=True):
    """Add a soft ridge along a polyline to z (in place), cropped to its bounding box so a hundred of them stay cheap."""
    h, w = z.shape
    m = int(sigma * 3 + 4)
    x0, y0 = max(0, int(pts[:, 0].min()) - m), max(0, int(pts[:, 1].min()) - m)
    x1, y1 = min(w, int(pts[:, 0].max()) + m), min(h, int(pts[:, 1].max()) + m)
    if x1 <= x0 or y1 <= y0:
        return
    im = Image.new("L", (x1 - x0, y1 - y0), 0)
    d = ImageDraw.Draw(im)
    n = len(pts)
    for i in range(n - 1):
        t = (i + 0.5) / (n - 1)
        f = np.sin(np.pi * min(1, t * 1.15)) ** 0.7 if taper else 1.0
        a, b = pts[i] - (x0, y0), pts[i + 1] - (x0, y0)
        d.line([tuple(a), tuple(b)], fill=int(255 * f), width=max(1, int(sigma * 0.9)))
    g = blur(np.asarray(im, F32) / 255, sigma)
    z[y0:y1, x0:x1] += amp * g / max(g.max(), 1e-3) * 0.9


def fold_field(h, w, paths, rng, ridge=18, crease=5, amp=1.0, fine=0.25):
    """Height of draped cloth: a round ridge on every path, a sharp crease between them, and fine wrinkles on top."""
    z = np.zeros((h, w), F32)
    for i, p in enumerate(paths):
        s = ridge * rng.uniform(0.7, 1.35)
        _ridge(z, np.asarray(p, float), s, amp * rng.uniform(0.6, 1.0) * s * 0.95)
        if crease:
            q = np.asarray(p, float) + np.array([s * 1.15, 0.0])     # the crease sits on the shadow side of each ridge
            _ridge(z, q, crease, -amp * rng.uniform(0.5, 1.0) * s * 0.55)
        for off in (-1.3, 1.2):            # smaller folds riding between the big ones
            _ridge(z, np.asarray(p, float) + np.array([off * s * rng.uniform(0.7, 1.2), 0.0]), s * 0.45, amp * 0.3 * s * rng.uniform(0.5, 1.0))
    z += amp * ridge * 0.5 * noise(h, w, ridge * 5, ridge * 5, rng)      # broad swells between the folds
    if fine:
        z += fine * amp * (noise(h, w, 22, 9, rng) * 5 + noise(h, w, 8, 4, rng) * 2)
    return z


def cloth(z, kind, palette, seed=0, amp=1.0, sheen=0.5, shadow=0.4, warm=0.0):
    """Shade a fold height field as velvet / wool / linen / silk. palette: PAL[...] or (dark, mid, light, sheen) hex strings."""
    r = np.random.default_rng(seed)
    dark, mid, light, shn = (hx(c) for c in palette)
    h, w = z.shape
    z = z * amp
    if kind == "wool":
        z = z + 0.12 * noise(h, w, 2.2, 2.2, r) + 0.2 * noise(h, w, 4, 4, r)       # fuzzy nap
    if kind == "linen":
        yy, xx = np.mgrid[0:h, 0:w].astype(F32)
        z = z + 0.35 * (np.sin(xx * 1.9) * np.sin(yy * 1.9)) + 0.8 * noise(h, w, 18, 1.6, r) + 0.6 * noise(h, w, 1.6, 18, r)
    n = normals(z)
    lam = lambert(n, 0.15 if kind != "velvet" else 0.3)
    lam = lam * (1 - shadow * blur(cast_shadow(z, 28, 0.8), 1.5))
    lam = lam * (1 - 0.5 * np.clip((blur(z, 8) - z) * 0.3, 0, 1))
    col = ramp3(lam, dark, mid, light, warm)
    nz = n[..., 2]
    if kind == "velvet":      # pile catches light at grazing angles, even in shadow: the velvet glow along every fold edge
        rim = (1 - nz) ** 2.2
        col = col + sheen * shn * (rim * (0.25 + 0.75 * lam))[..., None] * 0.9
        col = col * (1 + 0.05 * noise(h, w, 2, 2, r)[..., None])
    elif kind == "silk":
        hv = LIGHT + np.array([0, 0, 1], F32)
        hv /= np.linalg.norm(hv)
        col = col + sheen * shn * (np.clip(n @ hv, 0, 1) ** 14)[..., None] * 0.8
    elif kind == "wool":
        col = col * (1 + 0.07 * noise(h, w, 1.5, 1.5, r)[..., None]) + sheen * 0.25 * shn * (np.clip(n @ LIGHT, 0, 1) ** 4)[..., None] * 0.4
    else:
        col = col * (1 + 0.05 * noise(h, w, 1.5, 1.5, r)[..., None])
    return col.astype(F32)


# ------------------------------------------------------------------------------------------------------ background
def background(h, w, dark, mid, glow=None, curtain=None, stars=0, seed=0):
    """Old-master ground: near-black corners, one warm pool of light, scumbled brush texture, optional curtain and stars."""
    r = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:h, 0:w].astype(F32)
    d, m = hx(dark), hx(mid)
    t = np.clip((yy / h) * 0.55 + 0.1, 0, 1)[..., None]
    rgb = d + (m - d) * t * 0.7
    if glow:
        fx, fy, fr, gc, gk = glow
        g = np.exp(-(((xx - fx * w) / (fr * w)) ** 2 + ((yy - fy * h) / (fr * w * 1.25)) ** 2) * 1.1)
        g = g * (1 + 0.25 * noise(h, w, 90, 90, r))
        rgb = rgb + (hx(gc) - rgb) * (np.clip(g, 0, 1) * gk)[..., None]
    scum = noise(h, w, 70, 12, r) * 0.6 + noise(h, w, 26, 6, r) * 0.4
    rgb = rgb * (1 + 0.14 * scum)[..., None]
    if curtain:
        side, pal, wf, dim = curtain
        x0 = 0 if side == "left" else int(w * (1 - wf))
        x1 = int(w * wf) if side == "left" else w
        paths = row_paths(r, 7, x0, x1, -10, h * 0.9, sway=14, fan=0.2)
        z = fold_field(h, w, paths, r, ridge=34, crease=9, amp=1.0, fine=0.2)
        col = cloth(z, "velvet", PAL[pal] if isinstance(pal, str) else pal, seed + 3, amp=1.0, sheen=0.35, shadow=0.5)
        # drape edge: a wavering vertical line; everything outside the line (toward the frame edge) is curtain
        wob = 0.06 * w * np.sin(np.linspace(0, 1.05, 18) * 4 + 1.0) + 0.05 * w
        ys = np.linspace(0, h * 1.05, 18)
        if side == "right":
            poly = [(x0 + wob[i], ys[i]) for i in range(18)] + [(w + 5, h + 5), (w + 5, 0)]
        else:
            poly = [(x1 - wob[i], ys[i]) for i in range(18)] + [(-5, h + 5), (-5, 0)]
        cm = poly_mask(h, w, poly, 2.5, smooth=2)
        shadowed = col * dim * (0.55 + 0.45 * np.clip(1 - xx / w if side == "left" else xx / w, 0, 1))[..., None]
        rgb = rgb * (1 - cm[..., None]) + shadowed * cm[..., None]
    if stars:
        rgb = paint_stars(rgb, r, stars)
    return rgb.astype(F32)


def paint_stars(rgb, r, n, region=(0.03, 0.02, 0.97, 0.55)):
    """Painted stars: a soft glow, a bright core, and on the bigger ones a four-point cross."""
    h, w = rgb.shape[:2]
    core = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(core)
    for i in range(n):
        x, y = r.uniform(region[0], region[2]) * w, r.uniform(region[1], region[3]) * h
        s = r.choice([1.2, 1.6, 2.2, 3.2], p=[0.45, 0.3, 0.17, 0.08])
        v = int(r.uniform(150, 255))
        d.ellipse([x - s, y - s, x + s, y + s], fill=v)
        if s > 2.0:
            d.line([(x - s * 3.2, y), (x + s * 3.2, y)], fill=int(v * 0.7), width=1)
            d.line([(x, y - s * 3.2), (x, y + s * 3.2)], fill=int(v * 0.7), width=1)
    c = np.asarray(core, F32) / 255
    glow = blur(c, 5) * 3.0
    return rgb + hx("#7f90d0") * np.clip(glow, 0, 1)[..., None] * 0.55 + hx("#fff2c4") * blur(c, 0.8)[..., None] * 0.95


# ------------------------------------------------------------------------------------------------------------ strands
def flow_strands(rng, roots, field, steps=30, step_px=4.0, length=(0.7, 1.0), wobble=(0.12, 40.0), stop=None, stop_thresh=(0.25, 0.6)):
    """Grow one polyline per root by following field(x, y) -> (dx, dy). Each strand wobbles on its own phase, lives a random
    fraction of `steps`, and dies early where the `stop` mask drops below its own threshold (ragged beard and hair edges)."""
    pos = np.asarray(roots, float).copy()
    n = len(pos)
    ph, amp = rng.uniform(0, 6.28, n), wobble[0] * rng.uniform(0.3, 1.3, n)
    per = wobble[1] * rng.uniform(0.7, 1.4, n)
    life = rng.uniform(length[0], length[1], n) * steps
    thr = rng.uniform(stop_thresh[0], stop_thresh[1], n)
    alive = np.ones(n, bool)
    out, nv = [pos.copy()], np.ones(n, int)
    for k in range(steps):
        dx, dy = field(pos[:, 0], pos[:, 1])
        ln = np.hypot(dx, dy) + 1e-9
        dx, dy = dx / ln, dy / ln
        a = amp * np.sin(ph + k * step_px * 6.283 / per)
        c, s = np.cos(a), np.sin(a)
        pos = pos + np.stack([dx * c - dy * s, dx * s + dy * c], 1) * step_px * alive[:, None]
        alive &= (k + 1 < life)
        if stop is not None:
            xi = np.clip(pos[:, 0].astype(int), 0, stop.shape[1] - 1)
            yi = np.clip(pos[:, 1].astype(int), 0, stop.shape[0] - 1)
            alive &= stop[yi, xi] > thr
        nv += alive
        out.append(pos.copy())
    arr = np.stack(out, 1)
    return [arr[i, :nv[i]] for i in range(n) if nv[i] >= 3]


def draw_strands(c, strands, src, width=(1.0, 2.2), alpha=(0.6, 1.0), jitter=14.0, lighten=0.0, seed=0, clump=None, ss=2, taper=0.35):
    """Paint tapered, antialiased hair strokes onto c.rgb. src: a (h,w,3) shaded underpainting to take colour from (or one colour);
    jitter is the per-strand brightness spread in 0..255; clump an optional (h,w) field in -1..1 that lifts whole locks."""
    if not strands:
        return
    r = np.random.default_rng(seed)
    h, w = c.h, c.w
    allp = np.vstack(strands)
    pad = int(width[1] * 2 + 3)
    x0, y0 = max(0, int(allp[:, 0].min()) - pad), max(0, int(allp[:, 1].min()) - pad)
    x1, y1 = min(w, int(allp[:, 0].max()) + pad), min(h, int(allp[:, 1].max()) + pad)
    bw, bh = x1 - x0, y1 - y0
    const = np.ndim(src) == 1 or isinstance(src, str)
    cvec = hx(src) if const else None
    abuck = np.linspace(alpha[0], alpha[1], 3)
    order = r.permutation(len(strands))
    layers = [(Image.new("RGB", (bw * ss, bh * ss)), Image.new("L", (bw * ss, bh * ss))) for _ in abuck]
    draws = [(ImageDraw.Draw(a), ImageDraw.Draw(b)) for a, b in layers]
    for si in order:
        p = strands[si]
        bi = r.integers(0, 3)
        wd = r.uniform(*width)
        xi, yi = np.clip(p[:, 0].astype(int), 0, w - 1), np.clip(p[:, 1].astype(int), 0, h - 1)
        col = (cvec[None, :] + np.zeros((len(p), 3), F32)) if const else src[yi, xi]
        off = r.normal(0, jitter) + lighten * 255
        if clump is not None:
            off += clump[yi[0], xi[0]] * jitter * 1.6
        col = np.clip(col + off + r.normal(0, 2.5, 3), 0, 255)
        dr, dm = draws[bi]
        n = len(p)
        for j in range(n - 1):
            t = j / max(n - 2, 1)
            wj = max(1, int(round(wd * (1 - (1 - taper) * t ** 1.4) * ss)))
            a = ((p[j, 0] - x0) * ss, (p[j, 1] - y0) * ss)
            b = ((p[j + 1, 0] - x0) * ss, (p[j + 1, 1] - y0) * ss)
            cj = tuple(int(v) for v in col[j])
            dr.line([a, b], fill=cj, width=wj)
            dm.line([a, b], fill=255, width=wj)
            if wj >= 3:
                rr = wj / 2 - 0.3
                dr.ellipse([b[0] - rr, b[1] - rr, b[0] + rr, b[1] + rr], fill=cj)
                dm.ellipse([b[0] - rr, b[1] - rr, b[0] + rr, b[1] + rr], fill=255)
    for (lc, lm), a in zip(layers, abuck):
        cov = np.asarray(lm.resize((bw, bh), Image.BOX), F32)[..., None] / 255
        pre = np.asarray(lc.resize((bw, bh), Image.BOX), F32)
        reg = c.rgb[y0:y1, x0:x1]
        c.rgb[y0:y1, x0:x1] = reg * (1 - cov * a) + pre * a


def volume(mask, sigma, power=0.8, size=60.0):
    """Height of a hair or beard mass: a pillow of `size` px built from its mask."""
    return inflate(mask, sigma, power) * size


# ------------------------------------------------------------------------------------------------------------- oil pass
def _luma(rgb):
    return rgb @ np.array([0.3, 0.59, 0.11], F32)


def flow_angle(rgb, sigma=4.0, tens=9.0, default=-35.0):
    """Brush direction (radians) per pixel: along the contours of the picture (structure tensor), a diagonal where it is flat."""
    gy, gx = np.gradient(blur(_luma(rgb), sigma))
    jxx, jyy, jxy = blur(gx * gx, tens), blur(gy * gy, tens), blur(gx * gy, tens)
    coh = np.sqrt((jxx - jyy) ** 2 + 4 * jxy ** 2) / (jxx + jyy + 1e-3)
    wgt = np.clip(coh * 1.4, 0, 1) * np.clip((jxx + jyy) * 0.6, 0, 1)
    h, w = rgb.shape[:2]
    d = np.radians(default + 38 * noise(h, w, 170, 170, np.random.default_rng(5)))      # wandering default direction, no uniform hatching
    vx = wgt * (jxx - jyy) / (np.sqrt((jxx - jyy) ** 2 + 4 * jxy ** 2) + 1e-6) + (1 - wgt) * np.cos(2 * d)
    vy = wgt * (2 * jxy) / (np.sqrt((jxx - jyy) ** 2 + 4 * jxy ** 2) + 1e-6) + (1 - wgt) * np.sin(2 * d)
    return 0.5 * np.arctan2(vy, vx) + np.pi / 2


def _line_blur(a, theta, taps, sigma=None):
    """Average a along the local brush direction: a streaky smear (line integral convolution)."""
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(F32)
    cx, sy = np.cos(theta).astype(F32), np.sin(theta).astype(F32)
    sigma = sigma or taps / 2.0
    acc, ws = 0, 0
    for k in range(-taps, taps + 1):
        wk = np.exp(-0.5 * (k / sigma) ** 2)
        ix = np.clip((xx + k * cx + 0.5).astype(int), 0, w - 1)
        iy = np.clip((yy + k * sy + 0.5).astype(int), 0, h - 1)
        acc = acc + a[iy, ix] * wk
        ws += wk
    return acc / ws


def kuwahara(rgb, rad=2):
    """Flatten into painterly patches: each pixel takes the mean of whichever quadrant around it is calmest."""
    m = _box(_box(rgb, rad, 0), rad, 1)
    v = _box(_box(_luma(rgb) ** 2, rad, 0), rad, 1) - _luma(m) ** 2
    best, bv = m, v
    for dy, dx in ((-rad, -rad), (-rad, rad), (rad, -rad), (rad, rad)):
        mq, vq = np.roll(m, (dy, dx), (0, 1)), np.roll(v, (dy, dx), (0, 1))
        pick = vq < bv
        best = np.where(pick[..., None], mq, best)
        bv = np.where(pick, vq, bv)
    return best


def paint_dabs(rgb, theta, keep, r, strength=1.0, ss=2):
    """Re-paint the picture as visible strokes, large first, then smaller only where the picture still disagrees (error-driven).
    Returns the repainted image and a stroke height map for impasto lighting."""
    h, w = rgb.shape[:2]
    canvas = blur(rgb, 8)
    height = np.zeros((h, w), F32)
    levels = [(10, 28, 9.0, 4.5, 0.0), (6, 15, 5.0, 2.4, 26.0), (3.8, 9, 3.2, 1.2, 40.0)]
    for spacing, length, width, sig, thr in levels:
        ref = blur(rgb, sig) if sig else rgb
        err = np.abs(ref - canvas).sum(2)
        gy, gx = np.mgrid[0:h:spacing, 0:w:spacing]
        xs = np.clip(gx + r.uniform(-spacing * 0.6, spacing * 0.6, gx.shape), 0, w - 1).ravel()
        ys = np.clip(gy + r.uniform(-spacing * 0.6, spacing * 0.6, gy.shape), 0, h - 1).ravel()
        xi, yi = xs.astype(int), ys.astype(int)
        sel = (err[yi, xi] > thr) & (keep[yi, xi] < 0.85)
        xs, ys, xi, yi = xs[sel], ys[sel], xi[sel], yi[sel]
        order = r.permutation(len(xs))
        im = Image.new("RGB", (w * ss, h * ss))
        cov = Image.new("L", (w * ss, h * ss))
        hg = Image.new("L", (w * ss, h * ss))
        d, dc, dh = ImageDraw.Draw(im), ImageDraw.Draw(cov), ImageDraw.Draw(hg)
        for i in order:
            x, y = xs[i], ys[i]
            th = theta[yi[i], xi[i]]
            L = length * r.uniform(0.7, 1.3) * 0.5
            dx, dy = np.cos(th) * L, np.sin(th) * L
            bend = r.normal(0, 0.12) * L
            p = [((x - dx) * ss, (y - dy) * ss), ((x + bend * np.sin(th)) * ss, (y + bend * np.cos(th)) * ss), ((x + dx) * ss, (y + dy) * ss)]
            col = ref[yi[i], xi[i]] + r.normal(0, 1.5 * strength, 3) + r.normal(0, 3.0 * strength)
            colt = tuple(int(np.clip(v, 0, 255)) for v in col)
            wd = max(1, int(round(width * r.uniform(0.8, 1.3) * ss)))
            d.line(p, fill=colt, width=wd, joint="curve")
            dc.line(p, fill=255, width=wd, joint="curve")
            dh.line(p, fill=int(r.uniform(90, 255)), width=wd, joint="curve")
            rr = wd / 2 - 0.2
            for q in (p[0], p[2]):
                d.ellipse([q[0] - rr, q[1] - rr, q[0] + rr, q[1] + rr], fill=colt)
                dc.ellipse([q[0] - rr, q[1] - rr, q[0] + rr, q[1] + rr], fill=255)
        cv = np.asarray(cov.resize((w, h), Image.BOX), F32)[..., None] / 255
        pre = np.asarray(im.resize((w, h), Image.BOX), F32)
        canvas = canvas * (1 - cv) + pre
        height = height * (1 - cv[..., 0] * 0.8) + np.asarray(hg.resize((w, h), Image.BOX), F32) / 255 * cv[..., 0] * (0.7 + 0.1 * len(levels))
    return canvas, height


def oil_pass(rgb, keep=None, seed=0, dabs=1.0, weave=1.0, impasto=1.0):
    """Turn a smooth digital render into a painting: Kuwahara patches, visible brush dabs that follow the forms, bristle streaks,
    impasto highlights lit from the upper left and a canvas weave. Fine structure (hair strands, lashes) and `keep` (h,w: eyes,
    lips) are left crisp: the dabs only repaint the broad, smooth passages (skin, cloth, background)."""
    r = np.random.default_rng(seed)
    h, w = rgb.shape[:2]
    lum0 = _luma(rgb)
    detail = np.clip(blur(np.abs(lum0 - blur(lum0, 1.6)), 2.5) / 7.0 - 0.35, 0, 1)      # hair, lashes, edges
    protect = np.maximum(detail, keep if keep is not None else 0)
    theta = flow_angle(rgb)
    smooth = kuwahara(rgb, 2) * 0.55 + _line_blur(rgb, theta, 4) * 0.45
    paint, hgt = paint_dabs(smooth, theta, protect, r, dabs)
    out = smooth * (1 - 0.85 * dabs) + paint * 0.85 * dabs
    th2 = flow_angle(out)
    streak = _line_blur(r.standard_normal((h, w)).astype(F32), th2, 7, 3.0)
    streak = streak / (streak.std() * 3 + 1e-6)
    hgt = hgt * 1.6 + streak * 0.5
    nrm = normals(blur(hgt, 0.8), 1.0)
    lum = np.clip(_luma(out) / 255, 0, 1)
    out = out * (1 + impasto * 0.22 * (lambert(nrm, 0.0) - 0.55) * (0.5 + 0.7 * lum))[..., None]
    out = out + 255 * impasto * 0.03 * (np.clip(nrm @ (LIGHT + np.array([0, 0, 1], F32)) / 1.6, 0, 1) ** 30 * lum ** 1.5)[..., None]
    if weave:       # canvas tooth, strongest in thin dark paint
        yy, xx = np.mgrid[0:h, 0:w].astype(F32)
        p = 3.3
        xx = xx + 1.6 * noise(h, w, 30, 30, r)
        yy = yy + 1.6 * noise(h, w, 30, 30, r)
        wv = (np.sin(xx * 6.283 / p) * 0.5 + np.sin(yy * 6.283 / p) * 0.5 + 0.35 * np.sin(xx * 6.283 / p) * np.sin(yy * 6.283 / p))
        wv = wv + 0.7 * noise(h, w, 2.5, 2.5, r)
        out = out * (1 + weave * 0.032 * wv * (0.5 + 0.9 * (1 - lum)))[..., None]
    orig = rgb * 0.55 + _line_blur(rgb, theta, 2) * 0.45         # the crisp layer, with just a drag of the brush
    mk = np.clip(protect * 1.1, 0, 1)[..., None]
    return (out * (1 - mk) + orig * mk).astype(F32)


# ---------------------------------------------------------------------------------------------------------------- finish
def _crackle(h, w, cell, r, warp=7.0):
    """Cracks along the edges of a jittered Voronoi net, the way old paint breaks into islands."""
    gh, gw = h // cell + 3, w // cell + 3
    sx = (np.arange(gw)[None, :] + r.uniform(0.1, 0.9, (gh, gw))) * cell
    sy = (np.arange(gh)[:, None] + r.uniform(0.1, 0.9, (gh, gw))) * cell
    yy, xx = np.mgrid[0:h, 0:w].astype(F32)
    xx = xx + warp * noise(h, w, cell * 0.6, cell * 0.6, r)
    yy = yy + warp * noise(h, w, cell * 0.6, cell * 0.6, r)
    ci, cj = np.clip((yy / cell).astype(int), 0, gh - 3) + 1, np.clip((xx / cell).astype(int), 0, gw - 3) + 1
    d1 = np.full((h, w), 1e9, F32)
    d2 = d1.copy()
    for di in (-1, 0, 1):
        for dj in (-1, 0, 1):
            d = np.hypot(xx - sx[ci + di, cj + dj], yy - sy[ci + di, cj + dj])
            d2 = np.minimum(d2, np.maximum(d1, d))
            d1 = np.minimum(d1, d)
    return np.exp(-(((d2 - d1) / 1.3) ** 2))


def finish(rgb, seed, crack=1.0, edge=0.8, varnish=1.0):
    """The old-canvas finish: brown edge darkening, craquelure in two scales, a warm yellowed varnish with a little bloom."""
    r = np.random.default_rng(seed)
    h, w = rgb.shape[:2]
    rgb = np.asarray(rgb, F32)
    yy, xx = np.mgrid[0:h, 0:w].astype(F32)
    e = ((xx / w - 0.5) ** 2 * 1.15 + (yy / h - 0.48) ** 2 * 0.85) ** 0.9
    rgb = rgb * (1 - edge * e * 1.0)[..., None] * (1 + 0.04 * edge * e)[..., None] + np.array([5, 2, 0], F32) * edge * e[..., None] * 3
    if crack:
        zone = smoothstep(-0.25, 0.35, noise(h, w, 160, 160, r))
        c1 = _crackle(h, w, 50, r) * (0.4 + 0.6 * zone)
        c2 = _crackle(h, w, 19, r, 3.0) * zone * zone * 0.4
        cr = np.clip(c1 + c2, 0, 1)
        lit = np.roll(np.roll(cr, 1, 0), 1, 1)
        rgb = rgb * (1 - 0.16 * crack * cr)[..., None] + 14 * crack * np.clip(lit - cr, 0, 1)[..., None]
    lum = np.clip(_luma(rgb) / 255, 0, 1)
    glow = blur(np.clip(lum - 0.62, 0, 1), 7) * 0.5
    rgb = rgb + varnish * 255 * glow[..., None] * np.array([0.5, 0.4, 0.22], F32)
    tone = np.array([1.04, 0.99, 0.9], F32)         # yellowed varnish
    rgb = (rgb * (1 + varnish * (tone - 1)) + varnish * np.array([7, 4, 0], F32))
    rgb = rgb + 1.5 * noise(h, w, 1.2, 1.2, r)[..., None] * 3
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8))


def save_preview(img, path):
    """Save the full-size JPEG and a 300 px wide PNG beside it (how the portrait reads across the hall)."""
    path = Path(path)
    img.save(path, quality=93)
    w, h = img.size
    img.resize((300, int(round(300 * h / w))), Image.LANCZOS).save(path.with_name(path.stem + "_small.png"))


from portrait_kit_face import SKIN, HeadInfo, brows, head_width, paint_head  # noqa: E402,F401  (after the helpers they use)
