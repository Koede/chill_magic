"""The sleeping wren on the apprentice's shoulder: a ball of brown feathers with the head turned back and tucked, a barred folded
wing, a pale breast and a stiff little tail cocked up. Import it from portrait_apprentice.py only.

paint_wren(c, cx, cy, a, rng, S, lit) paints onto canvas c (2x working scale): (cx, cy) the middle of the body, a the body's half
length in canvas px, lit an (h,w,1) light-pool multiplier. Returns the bird's mask.
"""
import numpy as np

import portrait_kit as K
from portrait_kit import F32, blur, smoothstep

BACK = ("#2a1a10", "#80583a", "#c08e58")        # warm brown back, in light
BREAST = ("#5a4636", "#d2b482", "#f8e4bc")      # buff breast and belly


def paint_wren(c, cx, cy, a, rng, S, lit):
    h, w = c.h, c.w
    xx, yy = np.mgrid[0:h, 0:w].astype(F32)[::-1]
    ex, ey = (xx - cx) / a, (yy - cy) / a                       # bird coordinates: 1 = body half length

    body = K.ell_mask(h, w, cx, cy, 1.0 * a, 0.84 * a, 1.0 * S)
    head = K.ell_mask(h, w, cx - 0.5 * a, cy - 0.5 * a, 0.46 * a, 0.42 * a, 1.0 * S, rot=22)
    wing = K.ell_mask(h, w, cx + 0.02 * a, cy - 0.06 * a, 0.7 * a, 0.36 * a, 1.0 * S, rot=-14)
    # four stiff tail feathers fanned up and to the right from the rump
    tail = np.zeros((h, w), F32)
    tails = []
    t = np.radians(-52)                                     # one short cocked tail of stacked feathers, tapering to a blunt tip
    base = np.array([cx + 0.74 * a, cy - 0.12 * a])
    tip = base + np.array([np.cos(t), np.sin(t)]) * a * 0.95
    nr = np.array([-np.sin(t), np.cos(t)])
    pts = [tuple(base + nr * 0.3 * a), tuple(base + (tip - base) * 0.55 + nr * 0.24 * a), tuple(tip + nr * 0.12 * a), tuple(tip - nr * 0.1 * a),
           tuple(base + (tip - base) * 0.55 - nr * 0.2 * a), tuple(base - nr * 0.3 * a)]
    tail = K.poly_mask(h, w, pts, 1.2 * S, smooth=2)
    tails.append((base, tip))
    bird = np.maximum.reduce([body, head, tail])
    # ---- form: a plump ball, the head lump, the raised wing, flat feathers in the tail
    z = (K.inflate(body, 0.5 * a, 0.7) * 0.95 * a + K.inflate(head, 0.2 * a, 0.7) * 0.55 * a + 0.22 * a * head
         + K.inflate(wing, 0.16 * a, 0.7) * 0.16 * a + K.inflate(tail, 0.05 * a, 0.6) * 0.12 * a)
    lit_u = K.shade_height(z, bird, *BACK, warm=0.3, shadow=0.35, ao=0.5, spec=0.0, k=1.2, ao_r=0.25 * a)
    lit_b = K.shade_height(z, bird, *BREAST, warm=0.25, shadow=0.3, ao=0.4, k=1.2, ao_r=0.25 * a)
    # pale breast and belly toward the front (left) and underneath, a buff throat under the tucked head
    wb = smoothstep(-0.1, 0.6, -ex * 0.8 + ey * 0.55 - 0.1) * (1 - 0.8 * wing) * (1 - tail)
    wb = np.maximum(wb, 0.8 * smoothstep(0.35, 0.9, ey) * body)
    under = lit_u * (1 - wb[..., None]) + lit_b * wb[..., None]
    # barred wing: dark and pale bars across the folded wing, a pale edge on the coverts
    ax = np.array([np.cos(np.radians(-14)), np.sin(np.radians(-14))])
    along = (xx - cx) * ax[0] + (yy - cy) * ax[1]
    bars = smoothstep(0.3, 0.85, np.sin(along / (0.15 * a) * 6.283 + 1.6 * K.noise(h, w, 0.4 * a, 0.4 * a, rng) * 3)) * (0.5 + 0.5 * smoothstep(-0.2, 0.5, K.noise(h, w, 0.3 * a, 0.3 * a, rng)))
    under = under * (1 - 0.34 * (bars * wing)[..., None])
    under = under * (1 - 0.35 * (wing * smoothstep(0.55, 1.0, np.hypot(ex - 0.02, (ey + 0.06) * 1.9)))[..., None])
    # tail bars
    for base, tip in tails:
        d = tip - base
        L = np.hypot(*d)
        tt = ((xx - base[0]) * d[0] + (yy - base[1]) * d[1]) / L ** 2
        under = under * (1 - 0.42 * (smoothstep(0.3, 0.8, np.sin(tt * 6.283 * 3.0 + 0.8)) * tail * (1 - body))[..., None]) * (1 + 0.2 * (tail * (1 - body))[..., None])
    K.drop_shadow(c, bird, int(0.1 * a), int(0.16 * a), 0.2 * a, 0.7)
    rim = blur(np.clip(bird - np.roll(bird, (int(0.09 * a), -int(0.09 * a)), (0, 1)), 0, 1), 1.0 * S)       # green-gold light off the garden
    under = under + rim[..., None] * np.array([150, 170, 70], F32) * 0.55
    c.over(under * lit, bird)
    c.keep_add(bird, 0.9)
    # ---- plumage: short overlapping feather strokes streaming back from the breast, then a few light edges
    ys, xs = np.nonzero(np.maximum(body, head) > 0.5)
    n = int(len(ys) / (S * S) * 0.5)
    roots = np.stack([xs, ys], 1).astype(float)[rng.choice(len(ys), n, replace=False)]

    def flow(x, y):                                  # feathers lie from the breast back toward the tail, curving round the belly
        ux, uy = (x - cx) / a, (y - cy) / a
        return 1.0 + 0 * ux, 0.12 + 0.55 * uy + 0.15 * np.sin(ux * 5)
    st = K.flow_strands(rng, roots, flow, steps=3, step_px=0.1 * a, length=(0.7, 1.0), wobble=(0.12, 0.8 * a), stop=blur(bird, 2.0 * S), stop_thresh=(0.2, 0.6))
    src = under * lit
    K.draw_strands(c, st, src, width=(0.06 * a, 0.12 * a), alpha=(0.6, 1.0), jitter=24, seed=80, taper=0.5)
    hi = [q for q in st if rng.random() < 0.35]
    K.draw_strands(c, hi, src, width=(0.04 * a, 0.07 * a), alpha=(0.3, 0.55), jitter=8, lighten=0.12, seed=81, taper=0.5)
    # fluff along the underside where the belly feathers sit over the shoulder
    ed = np.nonzero((blur(bird, 2 * S) > 0.2) & (bird < 0.5) & (yy > cy + 0.3 * a))
    k = rng.choice(len(ed[0]), min(140, len(ed[0])), replace=False)
    fr = np.stack([ed[1][k], ed[0][k]], 1).astype(float)
    fl = K.flow_strands(rng, fr, lambda x, y: (0.3 + 0 * x, 1.0 + 0 * x), steps=2, step_px=0.1 * a, length=(0.5, 1.0), wobble=(0.3, 0.5 * a))
    K.draw_strands(c, fl, lit_b * lit, width=(0.05 * a, 0.1 * a), alpha=(0.5, 0.9), jitter=10, seed=82)
    # ---- the head: cream stripe over the eye, the closed eye, a hint of bill tucked in the shoulder feathers (after the plumage so they stay)
    # cream stripe over the eye, the closed eye and a hint of the bill tucked in the shoulder feathers
    hx_, hy_ = cx - 0.5 * a, cy - 0.5 * a
    sup = K.line_mask(h, w, [(hx_ - 0.3 * a, hy_ - 0.0 * a), (hx_ - 0.1 * a, hy_ - 0.16 * a), (hx_ + 0.2 * a, hy_ - 0.14 * a)], max(2, int(0.07 * a)), 1.2 * S, smooth=2)
    eye = K.line_mask(h, w, [(hx_ - 0.24 * a, hy_ + 0.08 * a), (hx_ - 0.1 * a, hy_ + 0.14 * a), (hx_ + 0.04 * a, hy_ + 0.08 * a)], max(2, int(0.05 * a)), 0.8 * S, smooth=2)
    bill = K.poly_mask(h, w, [(hx_ - 0.4 * a, hy_ + 0.16 * a), (hx_ - 0.62 * a, hy_ + 0.34 * a), (hx_ - 0.34 * a, hy_ + 0.34 * a)], 0.8 * S)
    for m, col, k in ((sup, (236, 216, 176), 0.85), (eye, (24, 12, 8), 0.95), (bill, (70, 46, 34), 0.8)):
        c.over(np.broadcast_to(np.asarray(col, F32), c.rgb.shape) * lit, m * k)
    c.keep_add(np.maximum(eye, sup * 0.8), 1.0)
    return bird
