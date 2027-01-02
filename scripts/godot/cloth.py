"""Cloth for the photoreal people: dyes and weaves a photographed garment again, and cuts aprons, shawls, coats and scarves
that no pack has, out of what the person already wears. make_person.py calls it."""
import numpy as np
from PIL import Image, ImageFilter


def weave(kind, size, seed=5, fine=1):
    """how light or dark each thread is, about 1 (size x size)"""
    y, x = np.mgrid[:size, :size]
    rng = np.random.default_rng(seed)

    def wool(r, a):
        im = Image.fromarray(rng.integers(0, 255, (size, size)).astype('u1')).filter(ImageFilter.GaussianBlur(r))
        q = np.asarray(im, 'f4')
        return (q - q.mean()) / (q.std() + 1e-6) * a
    if kind == 'tweed':
        return .9 + .18 * (np.where(x // 5 % 2, x + y, x - y) % 4 < 2) + wool(.7, .09)
    if kind == 'knit':      # columns of small V stitches
        u, w = x % (8 * fine) / (8 * fine) - .5, (y + np.abs(x % (8 * fine) - 4 * fine) * 1.2) % (6 * fine) / (6 * fine)
        return .72 + .36 * np.sqrt(np.clip(1 - (2 * np.abs(u)) ** 2, 0, 1)) * (.55 + .45 * np.sin(w * np.pi)) + wool(.6, .05)
    if kind == 'cord':
        return .78 + .3 * np.abs(np.sin(x * np.pi / 6)) + wool(.6, .04)
    if kind == 'leather':
        return 1 + wool(1.6, .05) + wool(14, .09)
    if kind == 'oil':
        return 1 + wool(20, .05)
    if kind == 'denim':
        return .95 + .12 * ((x + y) % 3 < 1) + wool(.6, .07) + wool(12, .04)
    return .97 + .05 * ((x + y) % 2) + wool(.6, .05) + wool(9, .025)      # plain: linen, wool cloth, flannel


def dye(raw, im, how, seed=5):
    """one treatment: {"fill": [r, g, b], "weave": kind, "pick": which part of the picture, "stripe"/"check": [[r, g, b], ...]}"""
    a = np.asarray(raw.convert('RGB'), 'f4') / 255
    soft = np.asarray(raw.convert('RGB').filter(ImageFilter.GaussianBlur(1.2)), 'f4') / 255
    l = soft @ np.array([.3, .59, .11], 'f4')
    sat = soft.max(-1) - soft.min(-1)
    pick = how.get('pick', 'all')
    k = {'all': lambda: np.ones_like(l), 'dark': lambda: np.clip((.36 - l) / .08, 0, 1), 'light': lambda: np.clip((l - .55) / .08, 0, 1) * np.clip((.2 - sat) / .06, 0, 1),
         'blue': lambda: np.clip((soft[..., 2] - soft[..., 0] * 1.12 - .015) / .02, 0, 1), 'notblue': lambda: 1 - np.clip((soft[..., 2] - soft[..., 0] * 1.12 - .015) / .02, 0, 1),
         'red': lambda: np.clip((soft[..., 0] - soft[..., 2] * 1.12 - .015) / .02, 0, 1)}[pick]()
    S = l.shape[0]
    if 'only' in how:
        q = np.zeros_like(k)
        for x0, y0, x1, y1 in how['only']:
            q[int(y0 * S):int(y1 * S), int(x0 * S):int(x1 * S)] = 1
        k = k * q
    for x0, y0, x1, y1 in how.get('keep', []):
        k[int(y0 * S):int(y1 * S), int(x0 * S):int(x1 * S)] = 0
    on = (l > .03).astype('f4')      # not the empty ground between the pieces
    soften = lambda q: np.asarray(Image.fromarray((q * 255).astype('u1')).filter(ImageFilter.GaussianBlur(S / 40)), 'f4') / 255
    big = soften(l * on) / np.maximum(soften(on), .08)
    lit = (k > .5) & (on > 0)
    mid = np.median(l[lit]) if lit.any() else .5
    # the photograph's folds and seams stay; its own pattern goes when a pattern is given instead
    fold = np.clip((l * .6 + big * .4 if not how.get('flat') else big * .8 + mid * .2) / max(mid, .02), .3, 1.6) ** how.get('fold', .8)
    c = np.ones((S, S, 3), 'f4') * np.array(how['fill'], 'f4')
    y, x = np.mgrid[:S, :S]
    if 'stripe' in how:
        w = how.get('width', 14)
        for i, q in enumerate(how['stripe']):
            at = (x + i * w * .5) % w < w * .28
            c[at] = q
    if 'check' in how:
        w = how.get('width', 34)
        for i, q in enumerate(how['check']):
            q = np.array(q, 'f4')
            for v in (x, y):
                at = ((v + i * w * .37) % w < w * (.4 if i == 0 else .1))
                c[at] = c[at] * .5 + q * .5
    c = c * (weave(how.get('weave', 'plain'), S, seed) * fold)[..., None]
    if how.get('weave') == 'tweed':
        c += (np.random.default_rng(seed).random((S, S, 1)) > .985) * np.array([.2, .12, .04])
    if 'spatter' in how:      # paint that has dried on
        from PIL import ImageDraw
        rng, im2 = np.random.default_rng(seed + 9), Image.fromarray((np.clip(c, 0, 1) * 255).astype('u1'))
        d = ImageDraw.Draw(im2)
        for i in range(how.get('spots', 420)):
            q, r = how['spatter'][i % len(how['spatter'])], min(rng.pareto(2.2) * 1.3 + .8, 9)
            (x0, y0), t = rng.random(2) * S, rng.uniform(.7, 1.4)
            d.ellipse([x0 - r * t, y0 - r, x0 + r * t, y0 + r], fill=tuple(int(255 * v) for v in q))
        c = np.asarray(im2, 'f4') / 255
    k = k[..., None]
    return Image.fromarray(((np.asarray(im.convert('RGB'), 'f4') / 255 * (1 - k) + np.clip(c, 0, 1) * k) * 255).astype('u1'))


def swatch(how, size=512, seed=7):
    """a tile of cloth, 0.4 m across"""
    grey = Image.new('RGB', (size, size), (128, 128, 128))
    return dye(grey, grey, {**how, 'pick': 'all'}, seed)


def clip(P, N, W, F, side):
    """keeps the part of a surface where side(P) > 0, cutting faces along the line"""
    d = side(P)
    P, N, W, d = list(P), list(N), list(W), list(d)
    out, cut = [], {}

    def between(i, j):
        k = (min(i, j), max(i, j))
        if k not in cut:
            t = d[i] / (d[i] - d[j])
            cut[k] = len(P)
            P.append(P[i] + (P[j] - P[i]) * t)
            N.append(N[i] + (N[j] - N[i]) * t)
            W.append(W[i] + (W[j] - W[i]) * t)
            d.append(0.)
        return cut[k]
    for f in F:
        ring = []
        for a in range(3):
            i, j = f[a], f[(a + 1) % 3]
            if d[i] > 0:
                ring.append(i)
            if (d[i] > 0) != (d[j] > 0):
                ring.append(between(i, j))
        for a in range(1, len(ring) - 1):
            out.append([ring[0], ring[a], ring[a + 1]])
    return np.array(P), np.array(N), np.array(W), np.array(out, int).reshape(-1, 3)


def shell(P, N, W, F, sides, out, thick=.004):
    """a layer over a garment: cut to `sides` (each > 0 inside), `out` metres off it, with a back and a rim so it has an edge.
    Its UVs are metres round and down the body."""
    for s in sides:
        P, N, W, F = clip(P, N, W, F, s)
    used, back = np.unique(F, return_inverse=True)
    P, N, W, F = P[used], N[used], W[used], back.reshape(-1, 3)
    N = N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    # a layer lies over what is under it, it does not follow every fold: even the offsets out among neighbours
    near = [[] for _ in P]
    for a, b, c in F:
        near[a] += [b, c]
        near[b] += [a, c]
        near[c] += [a, b]
    Q = P + N * out
    for _ in range(3):
        m = np.array([Q[n].mean(0) if n else Q[i] for i, n in enumerate(near)])
        move = ((m - Q) * N).sum(1)
        Q = Q + N * np.clip(move, 0, .01)[:, None] * .7
    edge = {}
    for f in F:
        for a in range(3):
            e = (f[a], f[(a + 1) % 3])
            edge[e] = 1
    rim = [e for e in edge if (e[1], e[0]) not in edge]
    n = len(Q)
    I = Q - N * thick
    U = np.stack([np.arctan2(Q[:, 0], -Q[:, 2] - .0) * .17 / .4, -Q[:, 1] / .4], 1)
    faces = [F, F[:, ::-1] + n]
    for a, b in rim:
        faces.append(np.array([[b, a, a + n], [b, a + n, b + n]]))
    return np.concatenate([Q, I]), np.concatenate([N, -N]), np.concatenate([W, W]), np.concatenate([U, U]), np.concatenate(faces)


def over(P, N, F, garments, reach=.06, near=.034):
    """the body's own surface let out until it clears what is worn on it: a clean single layer to cut aprons and shawls from.
    garments: points of everything worn under it"""
    G = np.concatenate(garments)
    cells = {}
    for i, k in enumerate(map(tuple, np.floor(G / .06).astype(int))):
        cells.setdefault(k, []).append(i)
    used = np.unique(F)
    up = np.zeros(len(P))
    for i in used:
        k = np.floor(P[i] / .06).astype(int)
        q = [j for a in (-1, 0, 1) for b in (-1, 0, 1) for c in (-1, 0, 1) for j in cells.get((k[0] + a, k[1] + b, k[2] + c), ())]
        if q:
            d = G[q] - P[i]
            h = d @ N[i]
            off = np.linalg.norm(d - h[:, None] * N[i], axis=1)
            h = h[(off < near) & (h < reach) & (h > 0)]
            up[i] = h.max() if len(h) else 0
    e = np.unique(np.sort(np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]), 1), axis=0)
    n = np.bincount(e.ravel(), minlength=len(P))
    Q = P + N * up[:, None]
    for _ in range(10):      # cloth spans hollows, it does not sink into them
        m = np.zeros_like(P)
        np.add.at(m, e[:, 0], Q[e[:, 1]])
        np.add.at(m, e[:, 1], Q[e[:, 0]])
        m /= np.maximum(n, 1)[:, None]
        Q = Q + N * np.clip(((m - Q) * N).sum(1), 0, .01)[:, None]
    return Q


def hang(points, W, legs, top, low, mid, turn, out, rows=26, cols=44, flare=.0, folds=0.):
    """cloth hanging from the waist, clear of everything under it and straight down from the widest place. points: what is worn
    there; legs: (points, weights) that say how it moves; turn: from and to, in radians round the body, 0 in front."""
    a = np.arctan2(points[:, 0], -(points[:, 2] - mid))
    r = np.hypot(points[:, 0], points[:, 2] - mid)
    ang = np.linspace(turn[0], turn[1], cols)
    ys = np.linspace(top, low, rows)
    R = np.zeros((rows, cols))
    for j, t in enumerate(ang):
        near = np.abs((a - t + np.pi) % (2 * np.pi) - np.pi) < .17
        for i, y in enumerate(ys):
            q = near & (np.abs(points[:, 1] - y) < .035)
            R[i, j] = r[q].max() if q.any() else 0
    for i in range(1, rows):
        R[i] = np.maximum(R[i], R[i - 1])
    for _ in range(4):
        q = np.pad(R, 1, 'edge')
        R = np.maximum(R * .9 + .1 * q[1:-1, 1:-1], (q[:-2, 1:-1] + q[2:, 1:-1] + q[1:-1, :-2] + q[1:-1, 2:]) / 4)
    k = np.linspace(0, 1, rows)[:, None]
    R = R + out + flare * k + folds * k * np.sin(ang * 13 + .6) * (1 + .4 * np.sin(ang * 5))
    P = np.stack([np.sin(ang) * R, np.broadcast_to(ys[:, None], R.shape), mid - np.cos(ang) * R], -1)
    N = np.cross(np.gradient(P, axis=1), np.gradient(P, axis=0))
    N /= np.linalg.norm(N, axis=-1, keepdims=True)
    out_ = np.stack([np.sin(ang), 0 * ang, -np.cos(ang)], 1)
    N *= np.sign((N * out_).sum(-1).mean())
    far = np.concatenate([np.zeros((rows, 1)), np.cumsum(np.linalg.norm(np.diff(P, axis=1), axis=-1), 1)], 1)
    U = np.stack([(far - far[:, -1:] / 2) / .4, np.broadcast_to((top - ys)[:, None] / .4, R.shape)], -1).reshape(-1, 2)
    P, N = P.reshape(-1, 3), N.reshape(-1, 3)
    lp, lw = legs
    w = np.array([lw[np.argsort(((lp - q) ** 2).sum(1))[:6]].mean(0) for q in P])
    F = []
    for i in range(rows - 1):
        for j in range(cols - 1):
            q = i * cols + j
            F += [[q, q + 1, q + cols], [q + 1, q + cols + 1, q + cols]]
    F = np.array(F)
    c = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    if (c * N[F[:, 0]]).sum() < 0:
        F = F[:, ::-1]
    n, rim = len(P), [(j, j + 1) for j in range(cols - 1)]
    edge = [(i * cols, (i + 1) * cols) for i in range(rows - 1)] + [(i * cols + cols - 1, (i + 1) * cols + cols - 1) for i in range(rows - 1)] + [((rows - 1) * cols + j, (rows - 1) * cols + j + 1) for j in range(cols - 1)]
    G = [F, F[:, ::-1] + n] + [np.array([[x, y, y + n], [x, y + n, x + n]]) for x, y in edge]
    return np.concatenate([P, P - N * .004]), np.concatenate([N, -N]), np.concatenate([w, w]), np.concatenate([U, U]), np.concatenate(G)


def tube(path, r, flat=1., ring=12, repeat=.4):
    """a soft roll along a path: points, normals, uvs, faces"""
    path = np.asarray(path, float)
    n = len(path)
    go = np.gradient(path, axis=0)
    go /= np.linalg.norm(go, axis=1, keepdims=True)
    up = np.array([0, 1., 0])
    P, N, U = [], [], []
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    for i in range(n):
        a = np.cross(up, go[i])
        a = a / np.linalg.norm(a) if np.linalg.norm(a) > .3 else np.array([1., 0, 0]) if not i else was
        was = a = a if not i or a @ was > 0 or np.linalg.norm(path[-1] - path[0]) < .01 else -a
        b = np.cross(go[i], a)
        for k in range(ring + 1):
            t = 2 * np.pi * k / ring
            rr = (r[i] if np.ndim(r) else r) * (1 + .1 * np.sin(far[i] * 55 + 3 * t) + .05 * np.sin(far[i] * 120 - 2 * t))
            P.append(path[i] + a * np.cos(t) * rr * flat + b * np.sin(t) * rr)
            N.append(a * np.cos(t) / flat + b * np.sin(t))
            U.append([far[i] / repeat, k / ring * 2 * np.pi * np.mean(r) / repeat])
    F = []
    for i in range(n - 1):
        for k in range(ring):
            q = i * (ring + 1) + k
            F += [[q, q + ring + 1, q + 1], [q + 1, q + ring + 1, q + ring + 2]]
    N, F, P = np.array(N), np.array(F), np.array(P)
    c = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    if (c * N[F[:, 0]]).sum() < 0:
        F = F[:, ::-1]
    return P, N / np.linalg.norm(N, axis=1, keepdims=True), np.array(U), F
