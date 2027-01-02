"""Hair as films and games draw it up close: some hundreds of thin strips, each with a lock of strands painted on it, rooted
where the photographed skin shows hair growing and combed over the head. make_person.py calls it."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

LOCKS = 8


def picture(colour, seed=1, size=1024, wisp=1.0, tips=None):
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
            y = t * long + rng.random() ** 2 * .13 * size
            v = np.clip(rng.normal(1, .13), .6, 1.25)
            c = tuple(int(np.clip(255 * q * v, 0, 255)) for q in colour)
            for a in range(23):
                wide = max(1, round(S * (2.6 - 1.7 * t[a])))
                seg = [(x[a] * S, y[a] * S), (x[a + 1] * S, y[a + 1] * S)]
                shade = .62 + .38 * min(1, t[a] * 3)      # darker at the root, where the others lie over it
                q3 = c if tips is None else tuple(c[j] * (1 - max(0, t[a] * 2 - 1)) + 255 * tips[j] * v * max(0, t[a] * 2 - 1) for j in range(3))
                dc.line(seg, tuple(int(min(255, q * shade)) for q in q3), wide + 1)
                da.line(seg, 255, wide)
    col, cut = col.resize((size, size), Image.LANCZOS), cut.resize((size, size), Image.BOX)
    grown = col.filter(ImageFilter.GaussianBlur(3))
    out = Image.composite(col, grown, cut.point(lambda q: 255 if q > 40 else 0)).convert('RGBA')
    out.putalpha(cut)
    return out


def _ball(mid, r, n, h, rng, squash=(1, .85, .8)):
    """a bun: locks wound round a ball, some tucked and some astray"""
    out = []
    for i in range(n):
        a = rng.normal(0, 1, 3)
        a /= np.linalg.norm(a)
        b = np.cross(a, rng.normal(0, 1, 3) + np.array([0, 0, 2.5]))
        b /= np.linalg.norm(b)
        c = np.cross(a, b)
        t = np.linspace(0, rng.uniform(1.6, 2.8), 7)[:, None]
        k = rng.uniform(.92, 1.06)
        at = (a * np.cos(t) + b * np.sin(t)) * k
        out.append((mid + at * r * np.array(squash), at, .5))
    return out


def comb(p, n, tri, mask, h, seed=3):
    """p, n: the body's points and normals (game space, facing -Z); tri: the head's faces; mask: how much hair grows at each
    point. h: the style (see people.py). Returns points, normals, uvs, faces, and for every point the body point it grew from."""
    rng = np.random.default_rng(h.get('seed', seed))
    a, b, c = p[tri[:, 0]], p[tri[:, 1]], p[tri[:, 2]]
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1) * mask[tri].mean(1) ** 1.5
    N = h['count']
    f = rng.choice(len(tri), N, p=area / area.sum())
    q = rng.dirichlet((1, 1, 1), N)
    root = np.einsum('ni,nij->nj', q, p[tri[f]])
    nrm = np.einsum('ni,nij->nj', q, n[tri[f]])
    grow = np.einsum('ni,ni->n', q, mask[tri[f]])
    on = mask > .15
    hi, lo = p[on].max(0), p[on].min(0)
    mid = np.array([0, lo[1] * .45 + hi[1] * .55, p[on][:, 2].mean()])
    half = (hi - lo) / 2
    style = h.get('style', 'short')
    hang, beard, tied = style == 'hang', style == 'beard', style == 'tied'
    seg = 7 if hang else 6 if tied else 4 if beard else 5
    near_p = p[p[:, 1] > (lo[1] - h.get('drop', .1) - .12)]
    near_n = n[p[:, 1] > (lo[1] - h.get('drop', .1) - .12)]
    # only the outer skin: eye sockets and the mouth's inside would pull hair in
    t = np.linspace(0, 1, seg + 1)
    lines = []
    if tied:      # the knot sits on the head where that direction leaves it
        to = np.array(h.get('knot', [0, .03, .1]), float)
        to /= np.linalg.norm(to)
        knot = mid + to * (((p[on] - mid) @ to).max() + h.get('bun', .04) * .15)
    floor = lo[1] - h.get('drop', .1)
    for i in np.argsort(root[:, 1]):
        o, m = root[i], nrm[i] / np.linalg.norm(nrm[i])
        e = (o - mid) / half
        top = np.clip((e[1] - .15) / .5, 0, 1)
        side = np.sign(o[0] - h.get('part', -.03)) or 1.
        mess = rng.normal(0, h.get('mess', .16), 3)
        hug, fall = .45, h.get('fall', .1) * (1 + 1.2 * (1 - top))
        bangs = h.get('bangs', 0) and e[2] < -.45 and abs(o[0]) < .055 and rng.random() < h.get('bangs', 0)
        if beard:
            d = np.array([o[0] * 2, -1., -.25]) + mess
            long, up = h['long'] * rng.uniform(.6, 1.2) * min(1, .4 + grow[i]), h.get('lift', .25)
            layer = rng.uniform(.001, h.get('thick', .008))
        elif bangs:
            d = np.array([np.sign(o[0]) * .25, -.4, -1.]) + mess
            long, up, layer, fall = h.get('fringe', .075) * rng.uniform(.85, 1.1), .25, rng.uniform(.004, .01), .5
        elif tied:
            d = knot - o + mess * .04
            long, up, layer, hug, fall = np.linalg.norm(knot - o) * 1.12, .05, rng.uniform(.002, h.get('thick', .008)), .9, 0
        elif hang:
            d = np.array([side * (.9 if e[2] < .2 else .5), -.15, h.get('back', .35) if e[2] < .4 else .8]) * top + np.array([0, -1., .25 if e[2] < 0 else .1]) * (1 - top) + mess
            long = (o[1] - floor + .07 * top) * rng.uniform(.88, 1.03)
            up, layer, hug, fall = .12 * top, rng.uniform(.003, h.get('thick', .014)), .6, .55
        else:
            over = np.array([side * h.get('over', .75), .1, h.get('back', .8)])
            down = np.array([0, -1., .55 * np.clip(1 - e[2], 0, 1)])
            d = over * top + down * (1 - top) + mess
            long = (h['top'] * top + h['side'] * (1 - top)) * rng.uniform(.7, 1.15) * (.55 + .45 * min(1, grow[i] * 1.4))
            up = (h.get('lift', .5) * top + .12 * (1 - top)) * rng.uniform(.5, 1.3)
            layer = rng.uniform(.0015, h.get('thick', .012) * (.35 + .65 * top))
        d = d - m * (d @ m)
        d /= max(np.linalg.norm(d), 1e-6)
        at, go, line, ns = o - m * .002, d + m * up, [], []
        go /= np.linalg.norm(go)
        cw, cp = h.get('curl', 0) * rng.uniform(.6, 1.3), rng.uniform(0, 6.28)
        for k in range(seg + 1):
            j = np.argmin(((near_p - at) ** 2).sum(1))
            out = near_n[j]
            gap = (at - near_p[j]) @ out
            want = layer * min(1, t[k] * 3) + .001
            if k and gap < want:
                at = at + out * (want - gap)
            ln = at.copy()
            if cw and k:
                w = t[k] * h.get('turns', 1.6) * 6.28 + cp
                ln = ln + np.cross(go, out) * np.sin(w) * cw + out * (np.cos(w) + 1) * cw
            if hang and not bangs and k:      # it falls beside the face, not over it
                low = np.clip((mid[1] + .02 - ln[1]) / .05, 0, 1) * np.clip((mid[2] - .01 - ln[2]) / .03, 0, 1)
                away = side * max(abs(ln[0]), (.07 + .5 * layer) * low)
                at[0] += away - ln[0]
                ln[0] = away
            line.append(ln)
            ns.append(out if np.linalg.norm(at - near_p[j]) < .03 else (at - mid) * [1, .2, 1] / max(np.linalg.norm((at - mid) * [1, .2, 1]), 1e-6))
            if tied:
                go = knot - at
                go /= max(np.linalg.norm(go), 1e-6)
            go = go - out * max(0, go @ out) * hug + np.array([0, -1, 0]) * fall * (1 if hang else t[k])
            go /= np.linalg.norm(go)
            at = at + go * long / seg
        front = np.clip(-e[2], 0, 1)
        lock = rng.integers(0, LOCKS) if rng.random() > front * .5 else rng.integers(LOCKS // 2, LOCKS)
        lines.append((np.array(line), np.array(ns), lock, m if beard else None, o))
    if tied:
        for at, ns, _ in _ball(knot + to * h.get('bun', .04) * .3, h.get('bun', .04), h.get('wound', 90), h, rng):
            lines.append((at, ns, rng.integers(0, 4), None, knot))
    P, NN, U, F, R = [], [], [], [], []
    s = 0
    for line, ns, lock, _, o in lines:
        k = len(line)
        tt = np.linspace(0, 1, k)
        along = np.gradient(line, axis=0)
        across = np.cross(along, ns)
        across /= np.maximum(np.linalg.norm(across, axis=1, keepdims=True), 1e-9)
        wide = h.get('wide', .016) * rng.uniform(.75, 1.25) * (1 - .25 * tt)[:, None] / 2
        bulge = ns * wide * .25
        away = line - mid
        soft = ns * .75 + away / np.maximum(np.linalg.norm(away, axis=1, keepdims=True), 1e-6) * (.2 if beard else .6)      # lit as one head of hair, not as strips
        soft /= np.maximum(np.linalg.norm(soft, axis=1, keepdims=True), 1e-6)
        tilt = across * .35
        P.append(np.stack([line - across * wide, line + bulge, line + across * wide], 1).reshape(-1, 3))
        NN.append(np.stack([soft - tilt, soft, soft + tilt], 1).reshape(-1, 3))
        u0, u1 = (lock + .04) / LOCKS, (lock + .96) / LOCKS
        U.append(np.stack([np.stack([np.full(k, u), tt * .985 + .005], 1) for u in (u0, (u0 + u1) / 2, u1)], 1).reshape(-1, 2))
        R += [o] * (3 * k)
        for i in range(k - 1):
            for j in (0, 1):
                x = s + i * 3 + j
                F += [[x, x + 1, x + 4], [x, x + 4, x + 3]]
        s += 3 * k
    NN = np.concatenate(NN)
    return np.concatenate(P), NN / np.linalg.norm(NN, axis=1, keepdims=True), np.concatenate(U), np.array(F), np.array(R)
