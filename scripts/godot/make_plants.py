"""The greenhouse's plants: model/plants/
  plants.glb     anthurium, pachira_trunk, pachira_leaves, calathea, haworthia      Poly Haven scans (CC0), thinned, foot on the origin
                 gerald_jaw_a, gerald_jaw_b, gerald_stalk, gerald_leaf                the great flytrap, modelled here
  <plant>.webp, _nor.jpg, _arm.jpg     a scan's pictures (leaves cut out); trap.jpg, trap_nor.jpg     the flytrap's skin
Worn by scripts/real_plants.gd. Run: python3 scripts/godot/make_plants.py [cache folder]     (needs numpy, scipy, pillow and npx)
"""
import json, math, os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_furniture as F
from glb_io import add, blank, read, thin, write

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../godot/CircleRoom/model/plants/')
# scan, its mesh, name here, triangles kept, its height here, its pictures' middle name, our picture
SCANS = [('anthurium_botany_01', 'anthurium_botany_01_a', 'anthurium', 5200, .80, '', 'anthurium'),
         ('pachira_aquatica_01', 'pachira_aquatica_01_bark_a', 'pachira_trunk', 1500, 0, '_bark', 'pachira_bark'),
         ('pachira_aquatica_01', 'pachira_aquatica_01_leaves_a', 'pachira_leaves', 6000, 0, '_leaves', 'pachira_leaves'),
         ('calathea_orbifolia_01', 'calathea_orbifolia_01_a', 'calathea', 3600, .74, '', 'calathea'),
         ('potted_plant_04', 'potted_plant_04_plant', 'haworthia', 3394, .30, '', 'haworthia')]


def scans(out, buf):
    done = set()
    for src, node, name, keep, high, mid, pic in SCANS:
        F.fetch(src)
        j, acc = read(f'{F.SRC}{src}/{src}.gltf')
        m = j['meshes'][next(n['mesh'] for n in j['nodes'] if n.get('name') == node)]['primitives'][0]
        at = m['attributes']
        a = [acc(at['POSITION']).copy(), acc(at['NORMAL']).copy(), acc(at['TEXCOORD_0']), acc(m['indices'])]
        if keep < len(a[3]) / 3:
            a = thin(a, keep, F.SRC + name, False)
        p = a[0]
        if high:
            foot = p[p[:, 1] < p[:, 1].min() + .12 * np.ptp(p[:, 1])].mean(0)
            p -= np.array([foot[0], p[:, 1].min() + .01, foot[2]])
            p *= high / p[:, 1].max()
        put(out, buf, name, a)
        if pic in done:
            continue
        done.add(pic)
        files = json.load(open(F.SRC + src + '.json'))
        alpha = next((files[k]['1k']['png']['url'] for k in files if k.lower().endswith('alpha') and ('leaves' in mid or not mid)), None)
        col = Image.open(f'{F.SRC}{src}/textures/{src}{mid}_diff_1k.jpg').convert('RGB')
        if alpha:
            F.get(alpha, F.SRC + src + '_alpha.png')
            col.putalpha(Image.open(F.SRC + src + '_alpha.png').convert('L').resize(col.size))
        col.save(OUT + pic + '.webp', quality=90)
        for k, o in (('nor_gl', '_nor'), ('arm', '_arm')):
            Image.open(f'{F.SRC}{src}/textures/{src}{mid}_{k}_1k.jpg').convert('RGB').resize((1024, 1024) if o == '_nor' else (512, 512)).save(OUT + pic + o + '.jpg', quality=85)


def put(out, buf, name, a):
    add(out, buf, name, a)
    out['nodes'].append({'name': name, 'mesh': len(out['meshes']) - 1})
    out['scenes'][0]['nodes'].append(len(out['nodes']) - 1)
    print(name, len(a[3]) // 3, 'triangles', a[0].min(0).round(2), a[0].max(0).round(2))


class Shape:
    """grids of points joined into one mesh, smooth all over"""
    def __init__(self):
        self.p, self.n, self.uv, self.i, self.at = [], [], [], [], 0

    def grid(self, p, uv, loop=False):
        """p: rows x cols x 3, its front where (along a row) x (down the rows) points; `loop`: a row closes on itself"""
        r, c = p.shape[:2]
        q = np.pad(p, ((1, 1), (0, 0), (0, 0)), 'edge')
        dv = q[2:] - q[:-2]
        if loop:
            du = np.stack([p[:, (k + 1) % (c - 1)] - p[:, (k - 1) % (c - 1)] for k in range(c)], 1)
        else:
            q = np.pad(p, ((0, 0), (1, 1), (0, 0)), 'edge')
            du = q[:, 2:] - q[:, :-2]
        n = np.cross(du, dv)
        bad = np.linalg.norm(n, axis=2) < 1e-10
        n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-12)
        for k in (0, r - 1):      # a row drawn to one point looks the way its ring does
            if bad[k].any():
                m = n[1 if k == 0 else r - 2].mean(0)
                n[k] = m / max(np.linalg.norm(m), 1e-9)
        k = np.arange(r * c).reshape(r, c) + self.at
        a, b, d, e = k[:-1, :-1].ravel(), k[:-1, 1:].ravel(), k[1:, :-1].ravel(), k[1:, 1:].ravel()
        self.p.append(p.reshape(-1, 3)), self.n.append(n.reshape(-1, 3)), self.uv.append(uv.reshape(-1, 2))
        self.i.append(np.stack([a, b, e, a, e, d], 1).ravel())
        self.at += r * c

    def tube(self, path, rad, sides, uv0, uv1, flat=1.):
        """a stalk or a tooth along `path` (points), `rad` thick at each; its picture between uv0 and uv1"""
        path, rad = np.asarray(path, float), np.asarray(rad, float)
        t = np.gradient(path, axis=0)
        t /= np.linalg.norm(t, axis=1, keepdims=True)
        side = np.cross(t, [0, 0, 1.])
        side /= np.maximum(np.linalg.norm(side, axis=1, keepdims=True), 1e-6)
        up = np.cross(side, t)
        a = np.linspace(0, 2 * np.pi, sides + 1)
        ring = side[:, None] * np.cos(a)[None, :, None] + up[:, None] * (np.sin(a) * flat)[None, :, None]
        v = np.linspace(0, 1, len(path))
        uv = np.stack(np.broadcast_arrays(uv0[0] + (uv1[0] - uv0[0]) * (a / (2 * np.pi))[None], uv0[1] + (uv1[1] - uv0[1]) * v[:, None]), -1)
        self.grid(path[:, None] + ring * rad[:, None, None], uv, True)

    def arrays(self):
        p, n, uv, i = (np.concatenate(x) for x in (self.p, self.n, self.uv, self.i))
        t = i.reshape(-1, 3)
        f = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
        turn = (f * n[t].sum(1)).sum(1) < 0
        t[turn] = t[turn][:, ::-1]
        t = t[np.linalg.norm(f, axis=1) > 1e-10]
        return [p, n, uv, t.ravel()]


def jaw(teeth, offset, size=1.):
    """the upper half of the trap, opening downward, its hinge behind: a skin, a rolled lip, a hollow, and the long lashes.
    The head's middle is the origin and it looks to +z, as the web's two half balls did (0.4 wide, 0.32 high, 0.46 long)"""
    s = Shape()
    a = np.linspace(0, 2 * np.pi, 65)
    ca, sa = np.cos(a), np.sin(a)
    front = np.clip(sa, 0, 1)
    wide = .43 * (1 + .05 * np.cos(2 * a)) * np.where(sa < 0, 1 - .22 * (-sa) ** 2, 1)
    long = np.where(sa > 0, .50, .34)
    sag = -.035 * front ** 2 + .03 * np.abs(ca) ** 3      # the lip's line is not ruled: it dips in front
    rows, uv = [], []

    def ring(k, h, v, rib=0.):
        k = np.broadcast_to(k, a.shape)
        out = k * (1 + rib * np.cos(18 * a) * np.clip(k * 1.6 - .6, 0, 1))
        rows.append(np.stack([ca * wide * out, h + sag * k ** 3, sa * long * out], 1))
        uv.append(np.stack([a / (2 * np.pi), np.full_like(a, v)], 1))

    for t in np.linspace(0, 1, 13):      # the outside, from the crown down; two lobes either side of a shallow seam
        th = t * np.pi / 2
        seam = -.045 * np.exp(-(ca * np.sin(th) / .16) ** 2) * np.cos(th * .8)
        ring(np.sin(th) ** .92, .33 * np.cos(th) ** .85 + seam + .004, .02 + .44 * t, .012)
    for q in np.linspace(.25, 1, 4) * np.pi:      # the lip, rolled out
        ring(1.0 + .035 * np.sin(q), -.016 * (1 - np.cos(q)) / 1.0 * .9, .46 + .06 * q / np.pi, .012)
    for t in np.linspace(.06, 1, 11):      # the hollow
        th = (1 - t) * np.pi / 2
        ring(.955 * np.sin(th), -.022 * (1 - t) + .265 * np.cos(th) ** .9, .53 + .45 * t, -.006)
    s.grid(np.stack(rows), np.stack(uv), True)
    for k in range(teeth):      # lashes round the front and sides
        b = math.radians(-22 + 224 * (k + offset) / (teeth - 1 + 2 * offset * 0 + .0001))
        if not -math.radians(24) < b < math.radians(204):
            continue
        i = (b % (2 * math.pi)) / (2 * math.pi) * 64
        w, l, g = (np.interp(i, range(65), x) for x in (wide, long, sag))
        at = np.array([math.cos(b) * w * 1.01, g - .012, math.sin(b) * l * 1.01])
        out = np.array([math.cos(b), 0, math.sin(b)])
        r = np.random.default_rng(k + 7)
        n = (.17 + .05 * max(0, math.sin(b))) * r.uniform(.86, 1.1)
        u = np.linspace(0, 1, 8)
        path = at + out * (n * .42 * np.sin(u * 2.0))[:, None] + np.array([0, -1, 0]) * (n * u ** 1.15)[:, None] - out * (n * .26 * u ** 3)[:, None] + np.cross(out, [0, 1, 0]) * (r.uniform(-.02, .02) * u ** 2)[:, None]
        s.tube(path, .0135 * (1 - u) ** .7 + .0012, 7, (k / teeth, .40), (k / teeth + .03, .30))
    for x, z in ((-.13, .1), (-.16, .26), (-.06, .2), (.13, .1), (.16, .26), (.06, .2)):      # the hairs that must be touched twice
        h = .255 * math.sqrt(max(0, 1 - (x / .41) ** 2 - (z / .47) ** 2))
        s.tube([[x, h, z], [x * .98, h - .035, z + .004], [x * .95, h - .07, z + .012]], [.004, .003, .001], 5, (.1, .9), (.12, .92))
    a = s.arrays()
    return [a[0] * size, a[1], a[2], a[3]]


def stalk():
    s = Shape()
    key = np.array([[0, .66, 0], [-.07, .92, -.05], [-.1, 1.2, -.06], [-.03, 1.5, .0], [.03, 1.76, .13], [.02, 1.95, .29], [0, 2.02, .42]])
    from scipy.interpolate import CubicSpline
    u = np.linspace(0, 1, 26)
    path = CubicSpline(np.linspace(0, 1, len(key)), key)(u)
    s.tube(path, np.interp(u, [0, .08, .3, .7, .9, 1], [.19, .13, .095, .075, .09, .13]), 18, (0, .02), (.35, .30))
    for side in (-1, 1):      # the leafy wings a flytrap's stalk carries
        t = np.gradient(path, axis=0)
        t /= np.linalg.norm(t, axis=1, keepdims=True)
        lat = np.cross(t, [0, 0, 1.])
        lat /= np.linalg.norm(lat, axis=1, keepdims=True)
        w = .17 * np.sin(np.clip((u - .05) / .72, 0, 1) * np.pi) ** .8 * (1 + .07 * np.sin(u * 47 + side))
        c = np.linspace(0, 1, 5)
        rows = path[:, None] + side * lat[:, None] * (np.interp(u, [0, 1], [.1, .07])[:, None] * .7 + w[:, None] * c[None])[..., None] + np.array([0, 0, 1.]) * (.05 * c[None] ** 2 * np.sin(u * 19 + side)[:, None] + .03 * c[None])[..., None]
        s.grid(rows, np.stack(np.broadcast_arrays(.4 + .3 * c[None] * (1 if side > 0 else .9), .02 + .3 * u[:, None]), -1))
    return s.arrays()


def leaf():
    """a low leaf: a broad winged stem that arches out over the pot, from the heart to where its own small trap hangs (0, 0.05, 1.36)"""
    s = Shape()
    t, c = np.linspace(0, 1, 22), np.linspace(-1, 1, 9)
    w = .035 + .17 * np.sin(np.clip(t * 1.02, 0, 1) ** 1.25 * np.pi) ** .8
    w *= 1 + .035 * np.sin(t * 60)
    y = .30 * np.sin(t * np.pi * .86) - .12 * t ** 3
    z = 1.36 * t - .06 * np.sin(t * np.pi)
    rows = np.zeros((22, 9, 3))
    rows[..., 0] = c[None] * w[:, None]
    rows[..., 1] = y[:, None] + .32 * np.abs(c[None]) ** 1.5 * w[:, None] + .012 * np.abs(c[None]) * np.sin(t * 23)[:, None]
    rows[..., 2] = z[:, None]
    s.grid(rows, np.stack(np.broadcast_arrays(.5 + .2 * c[None], .02 + .36 * t[:, None]), -1))
    s.tube(np.stack([np.zeros(22), y - .012, z], 1), np.interp(t, [0, .5, 1], [.032, .02, .012]), 8, (0, .02), (.3, .36))      # the rib beneath
    return s.arrays()


def skin():
    """u round the trap, v: 0 the crown, 0.46 to 0.52 the lip, then the hollow to its floor"""
    n = 1024
    u, v = np.meshgrid((np.arange(n) + .5) / n, (np.arange(n) + .5) / n)
    r = np.random.default_rng(3)
    def cloud(su, sv):
        x = gaussian_filter(r.normal(size=(n, n)), (sv, su), mode=('nearest', 'wrap'))
        return x / x.std()
    mott, fine, fibre = cloud(50, 50), cloud(3, 3), cloud(1.6, 26)
    bend = .004 * cloud(30, 30)
    vein = np.exp(-(np.abs(((u + bend) * 54) % 1 - .5) / .07) ** 2)
    tiny = np.exp(-(np.abs(((u + bend * 2 + .03 * np.sin(v * 40)) * 54 + .5 + v * 9) % 1 - .5) / .06) ** 2) * .4
    out = np.stack([88 + 16 * mott, 122 + 13 * mott, 42 + 8 * mott], -1) + 6 * fine[..., None] + 7 * fibre[..., None]
    out += (vein + tiny)[..., None] * np.array([26, 30, 20])
    blush = np.clip((v - .30) / .16, 0, 1) ** 1.6 * (.75 + .2 * np.clip(mott, -1, 1))
    out = out * (1 - blush[..., None] * .55) + blush[..., None] * .55 * np.array([176, 62, 40])
    lip = np.exp(-((v - .485) / .018) ** 2)[..., None]
    out = out * (1 - .8 * lip) + .8 * lip * np.array([196, 168, 84])
    deep = np.clip((v - .5) / .35, 0, 1)[..., None]
    inn = np.array([188, 62, 58]) * (1 - deep) + np.array([118, 16, 30]) * deep + 9 * mott[..., None] + 6 * fine[..., None]
    gland = np.zeros((n, n))
    gland[r.integers(n * 52 // 100, n, 5200), r.integers(0, n, 5200)] = 1
    gland = gaussian_filter(gland, 1.6, mode=('nearest', 'wrap'))
    gland /= gland.max()
    inn += gland[..., None] * np.array([90, 50, 52]) - vein[..., None] * np.array([26, 12, 12])
    k = np.clip((v - .505) / .02, 0, 1)[..., None]
    col = out * (1 - k) + inn * k
    Image.fromarray(col.clip(0, 255).astype('uint8')).save(OUT + 'trap.jpg', quality=88)
    h = 2.2 * vein + tiny + .5 * fibre * (v < .5) + .35 * fine + gland * 4
    h = gaussian_filter(h, 1.)
    dx, dy = np.roll(h, -1, 1) - np.roll(h, 1, 1), np.gradient(h, axis=0) * 2
    nn = np.stack([-dx * .9, dy * .9, np.ones_like(h)], -1)
    nn /= np.linalg.norm(nn, axis=2, keepdims=True)
    Image.fromarray(((nn * .5 + .5) * 255).astype('uint8')).save(OUT + 'trap_nor.jpg', quality=88)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(F.SRC, exist_ok=True)
    out, buf = blank(), bytearray()
    scans(out, buf)
    put(out, buf, 'gerald_jaw_a', jaw(20, 0))
    put(out, buf, 'gerald_jaw_b', jaw(19, .5))
    put(out, buf, 'gerald_stalk', stalk())
    put(out, buf, 'gerald_leaf', leaf())
    skin()
    write(out, buf, OUT + 'plants.glb')
