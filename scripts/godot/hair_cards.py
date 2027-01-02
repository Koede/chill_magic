"""Hair as films and games draw it up close: some hundreds of thin strips, each with a lock of strands painted on it, rooted
where the photographed skin shows hair growing and combed over the head. make_person.py calls it."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

LOCKS = 8


def picture(colour, seed=1, size=1024, wisp=1.0):
    """LOCKS locks side by side, root at the top, tips at the bottom; every strand its own shade"""
    rng = np.random.default_rng(seed)
    S = 2
    w = size // LOCKS
    col = Image.new('RGB', (size * S, size * S), tuple(int(255 * c * .8) for c in colour))
    cut = Image.new('L', (size * S, size * S), 0)
    dc, da = ImageDraw.Draw(col), ImageDraw.Draw(cut)
    for k in range(LOCKS):
        n = int((62 - k * 5) * wisp)
        for i in range(n):
            x0 = (k + .5 + np.clip(rng.normal(0, .17), -.4, .4)) * w
            x1 = (k + .5 + np.clip((x0 / w - k - .5) * rng.uniform(.3, 1.1) + rng.normal(0, .07), -.45, .45)) * w
            bend, long = rng.normal(0, .05) * w, size * rng.uniform(.62, .99)
            t = np.linspace(0, 1, 24)
            x = x0 + (x1 - x0) * t ** 1.4 + bend * np.sin(t * np.pi * rng.uniform(.8, 2))
            y = t * long + rng.uniform(0, .03) * size
            v = np.clip(rng.normal(1, .13), .6, 1.25)
            c = tuple(int(np.clip(255 * q * v, 0, 255)) for q in colour)
            for a in range(23):
                wide = max(1, round(S * (2.6 - 1.7 * t[a])))
                seg = [(x[a] * S, y[a] * S), (x[a + 1] * S, y[a + 1] * S)]
                shade = .62 + .38 * min(1, t[a] * 3)      # darker at the root, where the others lie over it
                dc.line(seg, tuple(int(q * shade) for q in c), wide + 1)
                da.line(seg, 255, wide)
    col, cut = col.resize((size, size), Image.LANCZOS), cut.resize((size, size), Image.BOX)
    grown = col.filter(ImageFilter.GaussianBlur(3))
    out = Image.composite(col, grown, cut.point(lambda q: 255 if q > 40 else 0)).convert('RGBA')
    out.putalpha(cut)
    return out


def comb(p, n, tri, mask, h, seed=3):
    """p, n: the head's points and normals (game space, facing -Z); tri: its faces; mask: how much hair grows at each point.
    Returns points, normals, uvs, faces."""
    rng = np.random.default_rng(seed)
    a, b, c = p[tri[:, 0]], p[tri[:, 1]], p[tri[:, 2]]
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1) * mask[tri].mean(1) ** 1.5
    N = h['count']
    f = rng.choice(len(tri), N, p=area / area.sum())
    q = rng.dirichlet((1, 1, 1), N)
    root = np.einsum('ni,nij->nj', q, p[tri[f]])
    nrm = np.einsum('ni,nij->nj', q, n[tri[f]])
    grow = np.einsum('ni,ni->n', q, mask[tri[f]])
    on = mask > .15
    mid = np.array([0, p[on][:, 1].min() * .45 + p[on][:, 1].max() * .55, p[on][:, 2].mean()])
    half = np.ptp(p[on], axis=0) / 2
    P, NN, U, F = [], [], [], []
    seg = 5
    t = np.linspace(0, 1, seg + 1)
    order = np.argsort(root[:, 1])      # from the nape up, so the top lies over the sides
    for r, i in enumerate(order):
        o, m = root[i], nrm[i] / np.linalg.norm(nrm[i])
        e = (o - mid) / half
        top = np.clip((e[1] - .15) / .5, 0, 1)
        front = np.clip(-e[2], 0, 1)
        side = np.sign(o[0] - h.get('part', -.03)) or 1.
        over = np.array([side * h.get('over', .75), .1, h.get('back', .8)])
        down = np.array([0, -1., .55 * np.clip(1 - e[2], 0, 1)])
        d = over * top + down * (1 - top) + rng.normal(0, h.get('mess', .16), 3)
        d -= m * (d @ m)
        d /= np.linalg.norm(d)
        long = (h['top'] * top + h['side'] * (1 - top)) * rng.uniform(.7, 1.15) * (.55 + .45 * min(1, grow[i] * 1.4))
        up = (h.get('lift', .5) * top + .12 * (1 - top)) * rng.uniform(.5, 1.3)
        layer = rng.uniform(.0015, h.get('thick', .012) * (.35 + .65 * top))
        at, go, line, ns = o - m * .002, d + m * up, [], []
        go /= np.linalg.norm(go)
        for k in range(seg + 1):
            near = np.argmin(((p - at) ** 2).sum(1))
            out = n[near]
            gap = (at - p[near]) @ out
            want = layer * min(1, t[k] * 3) + .001
            if k and gap < want:
                at = at + out * (want - gap)
            line.append(at.copy())
            ns.append(out)
            go = go - out * max(0, go @ out) * .45 + np.array([0, -1, 0]) * h.get('fall', .1) * (1 + 1.2 * (1 - top)) * t[k]
            go /= np.linalg.norm(go)
            at = at + go * long / seg
        line, ns = np.array(line), np.array(ns)
        along = np.gradient(line, axis=0)
        across = np.cross(along, ns)
        across /= np.maximum(np.linalg.norm(across, axis=1, keepdims=True), 1e-9)
        wide = h.get('wide', .016) * rng.uniform(.75, 1.25) * (1 - .25 * t)[:, None] / 2
        lock = rng.integers(0, LOCKS) if rng.random() > front * .5 else rng.integers(LOCKS // 2, LOCKS)
        bulge = ns * wide * .25
        s = len(P) * 3 * (seg + 1)
        soft = ns * .75 + (line - mid) / np.linalg.norm(line - mid, axis=1, keepdims=True) * .6      # lit as one head of hair, not as strips
        soft /= np.linalg.norm(soft, axis=1, keepdims=True)
        tilt = across * .35
        P.append(np.stack([line - across * wide, line + bulge, line + across * wide], 1).reshape(-1, 3))
        NN.append(np.stack([soft - tilt, soft, soft + tilt], 1).reshape(-1, 3))
        u0, u1 = (lock + .04) / LOCKS, (lock + .96) / LOCKS
        U.append(np.stack([np.stack([np.full(seg + 1, u), t * .985 + .005], 1) for u in (u0, (u0 + u1) / 2, u1)], 1).reshape(-1, 2))
        for k in range(seg):
            for j in (0, 1):
                x = s + k * 3 + j
                F += [[x, x + 1, x + 4], [x, x + 4, x + 3]]
    NN = np.concatenate(NN)
    return np.concatenate(P), NN / np.linalg.norm(NN, axis=1, keepdims=True), np.concatenate(U), np.array(F)
