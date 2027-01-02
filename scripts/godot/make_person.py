"""Makes a photoreal person for the game from a recipe (people.py): model/folk/<id>.glb with the VRoid bone
and face-shape names, so everything that moves the other residents (body_motion.gd) moves them too.

Bodies, photographed skins, hair and clothes: the MakeHuman asset packs, CC0. person_fit.py fits them (it says what it needs).
Here they are put into a T-pose, packed into small pictures, given pores, wrinkles and weave, and written out.

Run: python3 scripts/godot/make_person.py <id> [--assets DIR] [--out FILE]"""
import io, json, os, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
FINGERS = {1: 'Thumb', 2: 'Index', 3: 'Middle', 4: 'Ring', 5: 'Little'}
BONES = [('J_Bip_C_Hips', None, 'spine05', ('root', 'pelvis', 'spine05')), ('J_Bip_C_Spine', 'J_Bip_C_Hips', 'spine04', ('spine04',)),
         ('J_Bip_C_Chest', 'J_Bip_C_Spine', 'spine03', ('spine03',)), ('J_Bip_C_UpperChest', 'J_Bip_C_Chest', 'spine02', ('spine02', 'spine01', 'breast')),
         ('J_Bip_C_Neck', 'J_Bip_C_UpperChest', 'neck01', ('neck',)), ('J_Bip_C_Head', 'J_Bip_C_Neck', 'head', ())]      # (Head takes the whole face)
for s in 'LR':
    BONES += [(f'J_Adj_{s}_FaceEye', 'J_Bip_C_Head', 'eye.' + s, ('eye.' + s,)), (f'J_Bip_{s}_Shoulder', 'J_Bip_C_UpperChest', 'clavicle.' + s, ('clavicle.' + s, 'shoulder01.' + s)),
              (f'J_Bip_{s}_UpperArm', f'J_Bip_{s}_Shoulder', 'upperarm01.' + s, ('upperarm01.' + s, 'upperarm02.' + s)),
              (f'J_Bip_{s}_LowerArm', f'J_Bip_{s}_UpperArm', 'lowerarm01.' + s, ('lowerarm01.' + s, 'lowerarm02.' + s)),
              (f'J_Bip_{s}_Hand', f'J_Bip_{s}_LowerArm', 'wrist.' + s, ('wrist.' + s,) + tuple(f'metacarpal{i}.{s}' for i in range(1, 5))),
              (f'J_Bip_{s}_UpperLeg', 'J_Bip_C_Hips', 'upperleg01.' + s, ('upperleg01.' + s, 'upperleg02.' + s)),
              (f'J_Bip_{s}_LowerLeg', f'J_Bip_{s}_UpperLeg', 'lowerleg01.' + s, ('lowerleg01.' + s, 'lowerleg02.' + s)),
              (f'J_Bip_{s}_Foot', f'J_Bip_{s}_LowerLeg', 'foot.' + s, ('foot.' + s,)), (f'J_Bip_{s}_ToeBase', f'J_Bip_{s}_Foot', 'toe2-1.' + s, tuple(f'toe{i}-{k}.{s}' for i in range(1, 6) for k in (1, 2, 3)))]
    for i, n in FINGERS.items():
        for k in (1, 2, 3):
            BONES.append((f'J_Bip_{s}_{n}{k}', f'J_Bip_{s}_Hand' if k == 1 else f'J_Bip_{s}_{n}{k - 1}', f'finger{i}-{k}.{s}', (f'finger{i}-{k}.{s}',)))
NAME = [b[0] for b in BONES]
UP = [NAME.index(b[1]) if b[1] else -1 for b in BONES]
# the skin's pieces on MakeHuman's own 2048 sheet, and where they go on ours of 1024: x, y, w, h -> x, y, scale
SKIN = [((1290, 366, 758, 1386), (0, 0, .738)), ((720, 1630, 425, 418), (562, 0, .8)), ((1160, 1630, 425, 418), (562, 336, .8)), ((1536, 1752, 376, 272), (566, 870, .56)), ((0, 730, 330, 220), (800, 870, .6)), ((540, 50, 480, 215), (562, 672, .9))]


def turn(a, b):
    """the smallest turn that takes direction a to b"""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    v, c = np.cross(a, b), a @ b
    k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + k + k @ k / (1 + c)


def game(p):
    return np.stack([-p[:, 0], p[:, 2], p[:, 1]], 1)       # Blender, facing -Y -> the game, facing -Z


def smooth(p, f):
    n = np.zeros_like(p)
    c = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    for k in range(3):
        np.add.at(n, f[:, k], c)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def relief(im, depth, blur=10):
    """a normal map from a photograph: what is darker than its surroundings lies lower"""
    g = im.convert('L')
    h = np.asarray(g, 'f4') - np.asarray(g.filter(ImageFilter.GaussianBlur(blur)), 'f4')
    h = np.clip(h, -40, 40) / 255 * depth
    x, y = (np.roll(h, 1, 1) - np.roll(h, -1, 1)), (np.roll(h, -1, 0) - np.roll(h, 1, 0))
    n = np.stack([x, y, np.ones_like(h)], -1)
    return Image.fromarray(((n / np.linalg.norm(n, axis=-1, keepdims=True) * .5 + .5) * 255).astype('u1'))


class Glb:
    def __init__(self):
        self.b, self.j = bytearray(), {'asset': {'version': '2.0', 'generator': 'make_person.py'}, 'scene': 0, 'scenes': [{'nodes': []}], 'nodes': [], 'meshes': [], 'skins': [], 'materials': [],
                                       'textures': [], 'images': [], 'samplers': [{}], 'accessors': [], 'bufferViews': []}

    def view(self, raw):
        self.b += b'\0' * (-len(self.b) % 4)
        self.j['bufferViews'].append({'buffer': 0, 'byteOffset': len(self.b), 'byteLength': len(raw)})
        self.b += raw
        return len(self.j['bufferViews']) - 1

    def acc(self, a, typ, t, box=False):
        a = np.ascontiguousarray(a, t)
        d = {'bufferView': self.view(a.tobytes()), 'componentType': {'<f4': 5126, '<u4': 5125, '<u2': 5123, 'u1': 5121}[t], 'count': len(a), 'type': typ}
        if box:
            d['min'], d['max'] = a.min(0).tolist(), a.max(0).tolist()
        self.j['accessors'].append(d)
        return len(self.j['accessors']) - 1

    def moved(self, d):
        """a face shape, stored by the points that move"""
        k = np.flatnonzero((np.abs(d) > 2e-5).any(1))
        k = (k if len(k) else np.zeros(1, int)).astype('<u4')
        v = d[k].astype('<f4')
        self.j['accessors'].append({'componentType': 5126, 'count': len(d), 'type': 'VEC3', 'min': np.minimum(d.min(0), 0).tolist(), 'max': np.maximum(d.max(0), 0).tolist(),
                                    'sparse': {'count': len(k), 'indices': {'bufferView': self.view(k.tobytes()), 'componentType': 5125}, 'values': {'bufferView': self.view(v.tobytes())}}})
        return len(self.j['accessors']) - 1

    def picture(self, im, name):
        f = io.BytesIO()
        im.save(f, 'PNG') if im.mode == 'RGBA' else im.save(f, 'JPEG', quality=90, subsampling=0)
        self.j['images'].append({'name': name, 'mimeType': 'image/png' if im.mode == 'RGBA' else 'image/jpeg', 'bufferView': self.view(f.getvalue())})
        self.j['textures'].append({'source': len(self.j['images']) - 1, 'sampler': 0})
        return {'index': len(self.j['textures']) - 1}

    def material(self, name, im, rough, bump=None, cut=None, both=False):
        m = {'name': name, 'pbrMetallicRoughness': {'baseColorTexture': self.picture(im, name), 'metallicFactor': 0.0, 'roughnessFactor': rough}}
        if bump is not None:
            m['normalTexture'] = self.picture(bump, name + '_bump')
        if cut is not None:
            m.update({'alphaMode': 'BLEND'} if cut == 'soft' else {'alphaMode': 'MASK', 'alphaCutoff': cut})
        if both:
            m['doubleSided'] = True
        self.j['materials'].append(m)
        return len(self.j['materials']) - 1


def main():
    who = sys.argv[1]
    opt = dict(zip(sys.argv[2::2], sys.argv[3::2]))
    sys.path.insert(0, HERE)
    import cloth, hair_cards, people
    R = people.recipe(who)
    A = opt.get('--assets', '/tmp/mp/sys')
    recipe = f'/tmp/person_{who}.json'
    json.dump(R, open(recipe, 'w'))
    tmp = f'/tmp/person_{who}.npz'
    subprocess.run([sys.executable, HERE + '/person_fit.py', recipe, A, tmp], check=True, stdout=subprocess.DEVNULL)
    D = np.load(tmp)
    theirs = list(D['bones'])
    to = np.full(len(theirs), NAME.index('J_Bip_C_Head'))
    for i, b in enumerate(BONES):
        for j, n in enumerate(theirs):
            if any(n == x or (x in ('neck', 'pelvis', 'breast') and n.startswith(x)) for x in b[3]):
                to[j] = i
    head = {n: game(D['heads'])[i] for i, n in enumerate(theirs)}
    J = np.array([head[b[2]] for b in BONES])
    J[NAME.index('J_Bip_C_Hips')] = (head['upperleg01.L'] + head['upperleg01.R']) / 2 + [0, .03, 0]

    # a T-pose: arms straight out, legs straight down. Turns are worked out along the chain and every point follows its bones
    at, rot = J.copy(), [np.eye(3)] * len(NAME)
    for i, n in enumerate(NAME):
        side = -1. if '_L_' in n else 1.
        if UP[i] >= 0:
            at[i] = at[UP[i]] + rot[UP[i]] @ (J[i] - J[UP[i]])
            rot[i] = rot[UP[i]]
        nxt = {'UpperArm': 'LowerArm', 'LowerArm': 'Hand', 'Hand': 'Middle1', 'UpperLeg': 'LowerLeg', 'LowerLeg': 'Foot'}.get(n.split('_')[-1])
        if nxt:
            d = J[NAME.index(n.rsplit('_', 1)[0] + '_' + nxt)] - J[i]
            rot[i] = turn(d, np.array([side, 0, 0]) if 'Leg' not in n else np.array([d[0] * .25, d[1], 0]))
            if n.endswith('Hand'):      # palms down
                a, b = (rot[i] @ (J[NAME.index(n.replace('Hand', k))] - J[i]) for k in ('Index1', 'Little1'))
                across = a - b
                q = np.arctan2(across[1], -across[2])
                c, s = np.cos(q), np.sin(q)
                rot[i] = np.array([[1, 0, 0], [0, c, s], [0, -s, c]]) @ rot[i]
        elif n.endswith('Foot'):
            rot[i] = np.eye(3)
    M = np.array(rot)

    def weights(key):
        w = np.zeros((len(D[key + '.w']), len(NAME)), 'f4')
        for j in range(len(theirs)):
            w[:, to[j]] += D[key + '.w'][:, j]
        keep = np.argsort(-w, 1)[:, :4]
        v = np.take_along_axis(w, keep, 1)
        return keep, v / np.maximum(v.sum(1, keepdims=True), 1e-9)

    def pose(p, keep, v, flat=False):
        q = np.zeros_like(p)
        for k in range(4):
            m = M[keep[:, k]]
            q += v[:, k:k + 1] * (np.einsum('nij,nj->ni', m, p if flat else p - J[keep[:, k]]) + (0 if flat else at[keep[:, k]]))
        return q

    shapes = list(R['faces'])
    low = min(pose(game(D[k + '.p']), *weights(k))[:, 1].min() for k in R['ground'])
    at[:, 1] -= low
    G = Glb()

    def piece(key, mat, pick=None, uv=lambda u: u, face=False, grow=0., move=None, brim=0.):
        """one surface: faces chosen, hidden ones left out, a point for every corner that needs its own UV"""
        lv, tri = D[key + '.lv'], D[key + '.tri'].reshape(-1, 3)
        f = lv[tri]
        ok = ~D[key + '.gone'][f].any(1)
        if pick is not None:
            ok &= pick(D[key + '.uv'][tri].mean(1))
        keep, v = weights(key)
        p = pose(game(D[key + '.p']), keep, v)
        n = smooth(p, f[ok] if key != 'body' else f)
        p = p + n * grow + (0 if move is None else np.array(move))
        if brim:      # a hat's brim let out
            lo = p[:, 1].min()
            k = np.clip((lo + .05 - p[:, 1]) / .035, 0, 1)[:, None] * [1, 0, 1]
            c = p.mean(0)
            r = np.hypot(*(p - c)[:, [0, 2]].T)
            k = k * np.clip((r - .085) / .025, 0, 1)[:, None]
            p = p + (p - c) * k * brim + np.array([0, 1, 0]) * (k[:, :1] * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 2 + .5)[:, None] * .008)
        tri = tri[ok]
        c = np.concatenate([lv[tri.ravel()][:, None].astype('f8'), uv(D[key + '.uv'][tri.ravel()]).astype('f8').round(6)], 1)
        u, back = np.unique(c, axis=0, return_inverse=True)
        o = u[:, 0].astype(int)
        t = u[:, 1:].copy()
        t[:, 1] = 1 - t[:, 1]
        w8 = np.round(v[o] * 255).astype(int)
        w8[:, 0] += 255 - w8.sum(1)
        pr = {'attributes': {'POSITION': G.acc(p[o], 'VEC3', '<f4', True), 'NORMAL': G.acc(n[o], 'VEC3', '<f4'), 'TEXCOORD_0': G.acc(t, 'VEC2', '<f4'),
                             'JOINTS_0': G.acc(keep[o], 'VEC4', 'u1'), 'WEIGHTS_0': G.acc(w8, 'VEC4', 'u1')}, 'indices': G.acc(back.reshape(-1, 1), 'SCALAR', '<u4'), 'material': mat}
        G.j['accessors'][pr['attributes']['WEIGHTS_0']]['normalized'] = True
        if face:
            pr['targets'] = []
            for s in shapes:
                d = D.get(f'{key}.s.{s}')
                d = np.zeros_like(p) if d is None else pose(game(d), keep, v, True)
                pr['targets'].append({'POSITION': G.moved(d[o])})
        print(f'  {key}: {len(tri)} triangles, {len(o)} points')
        return pr

    def mesh(name, prims, face=False):
        m = {'name': name, 'primitives': prims}
        if face:
            m['extras'] = {'targetNames': shapes}
        G.j['meshes'].append(m)
        G.j['nodes'].append({'name': name, 'mesh': len(G.j['meshes']) - 1, 'skin': 0})
        G.j['scenes'][0]['nodes'].append(len(G.j['nodes']) - 1)

    # bones: only places, no turns, as VRoid's are
    at_local = [at[i] - (at[UP[i]] if UP[i] >= 0 else 0) for i in range(len(NAME))]
    for i, n in enumerate(NAME):
        kids = [k + 1 for k in range(len(NAME)) if UP[k] == i]
        G.j['nodes'].append({'name': n, 'translation': at_local[i].tolist(), **({'children': kids} if kids else {})})
    G.j['nodes'].insert(0, {'name': 'Root', 'children': [1]})
    G.j['scenes'][0]['nodes'].append(0)
    ib = np.tile(np.eye(4, dtype='f4'), (len(NAME), 1, 1))
    ib[:, 3, :3] = -at
    G.j['skins'].append({'joints': list(range(1, len(NAME) + 1)), 'skeleton': 0, 'inverseBindMatrices': G.acc(ib.reshape(-1, 16), 'MAT4', '<f4')})

    # ---- the pictures
    def load(p, size=None):
        im = Image.open(os.path.join(A, p))
        return im.resize((size, size), Image.LANCZOS) if size else im

    def tone(im, how):      # {"grey": 0..1, "mul": [r, g, b], "gamma": g}
        a = np.asarray(im.convert('RGBA'), 'f4') / 255
        c = a[..., :3]
        l = c @ np.array([.3, .59, .11], 'f4')
        c = c + (l[..., None] - c) * how.get('grey', 0)
        c = np.clip(c ** how.get('gamma', 1) * np.array(how.get('mul', [1, 1, 1]), 'f4') + np.array(how.get('add', 0), 'f4'), 0, 1)
        out = Image.fromarray((np.concatenate([c, a[..., 3:]], -1) * 255).astype('u1'))
        return out if im.mode == 'RGBA' else out.convert('RGB')

    def asset(d):      # the picture and bump a MakeHuman piece names
        t = {}
        for f in sorted(os.listdir(os.path.join(A, d))):
            if f.endswith('.mhmat'):
                for l in open(os.path.join(A, d, f), errors='ignore'):
                    q = l.split(None, 1)
                    if len(q) == 2 and q[0] in ('diffuseTexture', 'normalmapTexture'):
                        t.setdefault(q[0], os.path.join(d, os.path.basename(q[1].strip().replace('\\', '/'))))
        for k in list(t):
            if not os.path.exists(os.path.join(A, t[k])):
                t.pop(k)
        return t

    big = load(asset(R['skin'])['diffuseTexture']).convert('RGB')
    if 'skin_old' in R:      # years in between two photographed ages
        big = Image.blend(big.resize((2048, 2048)), load(asset(R['skin_old'][0])['diffuseTexture']).convert('RGB').resize((2048, 2048)), R['skin_old'][1])
    # where hair grows on a head, from a photographed skin that shows it cropped: darker than skin, over an area. What shows of it
    # here is taken to the hair's own colour
    ref = Image.open(os.path.join(A, R['scalp_from'])).convert('RGB').resize((2048, 2048))
    yy, xx = np.mgrid[:2048, :2048]

    def scalp_of(im):
        g = np.asarray(im.convert('L').filter(ImageFilter.GaussianBlur(14)), 'f4')
        a, b = R['scalp']
        m = np.clip((a - g) / (a - b), 0, 1) * np.clip((1690 - xx) / 60, 0, 1) * (xx > 1290) * np.clip(1 - ((np.abs(yy - 1060) < 205) & (xx > 1560)), 0, 1)
        return Image.fromarray((m * 255).astype('u1')).filter(ImageFilter.GaussianBlur(6))
    scalp = scalp_of(ref)
    if R.get('hairline'):      # a younger hairline than the photograph's: lower at the forehead, and down in front of the ears
        side = np.clip((np.abs(yy - 1060) - 165) / 95, 0, 1)
        edge = 1300 + R['hairline'] + 100 * side * side * (3 - 2 * side) + 7 * np.sin(yy / 17.) + 5 * np.sin(yy / 7.3)
        q = np.clip((edge - xx) / 40, 0, 1) * (xx > 1290) * (np.abs(yy - 1060) < 345)
        scalp = Image.fromarray(np.maximum(np.asarray(scalp), (q * 255).astype('u1')))
    # a beard's place, from a photographed one of the same sheet
    g = np.asarray(Image.open(os.path.join(A, R['beard_from'])).convert('L').resize((2048, 2048)).filter(ImageFilter.GaussianBlur(9)), 'f4')
    m = np.clip((140 - g) / 25, 0, 1) * np.clip((xx - 1738) / 20, 0, 1) * np.clip((290 - np.abs(yy - 1060)) / 20, 0, 1)
    beard_mask = Image.fromarray((m * 255).astype('u1')).filter(ImageFilter.GaussianBlur(5))
    col = next((h['colour'] for h in R['look']['hair'] if 'colour' in h), None)
    if col:
        under = np.asarray(big.resize((2048, 2048)), 'f4')
        g = np.asarray(big.resize((2048, 2048)).convert('L').filter(ImageFilter.GaussianBlur(14)), 'f4')
        flat = np.array(col, 'f4') * 150 + np.array([24, 20, 18])
        k = (np.asarray(scalp, 'f4') / 255 * R.get('scalp_dye', .8))[..., None]
        big = Image.fromarray((under * (1 - k) + (flat + (under @ np.array([.3, .59, .11], 'f4') - g)[..., None] * .3) * k).clip(0, 255).astype('u1'))
    big = big.resize((2048, 2048))
    if 'glitter' in R:
        rng, d = np.random.default_rng(5), ImageDraw.Draw(big)
        for _ in range(90):
            x, y = 1800 + rng.normal(0, 16), 1060 + 105 + rng.normal(0, 26)
            r, c = rng.uniform(.8, 2.2), R['glitter'][rng.integers(len(R['glitter']))]
            d.ellipse([x - r, y - r, x + r, y + r], fill=tuple(c))
    sheet = Image.new('RGB', (1024, 1024), big.getpixel((1100, 1500)))
    for (x, y, w, h), (X, Y, k) in SKIN:
        sheet.paste(big.crop((x, y, x + w, y + h)).resize((round(w * k), round(h * k)), Image.LANCZOS), (X, Y))
    sheet = tone(sheet, R.get('skin_tone', {}))

    def on_sheet(u):
        px = np.stack([u[:, 0], 1 - u[:, 1]], 1) * 2048
        q = np.full_like(px, -1)
        for (x, y, w, h), (X, Y, k) in SKIN:
            i = (q[:, 0] < 0) & (px[:, 0] >= x - 2) & (px[:, 0] <= x + w + 2) & (px[:, 1] >= y - 2) & (px[:, 1] <= y + h + 2)
            q[i] = (px[i] - [x, y]) * k + [X, Y]
        for i in np.flatnonzero(q[:, 0] < 0):      # a corner just past the edge of its piece
            best = min((np.hypot(*(np.clip(px[i], [x, y], [x + w, y + h]) - px[i])), n) for n, ((x, y, w, h), _) in enumerate(SKIN))[1]
            (x, y, w, h), (X, Y, k) = SKIN[best]
            q[i] = (np.clip(px[i], [x + 2, y + 2], [x + w - 2, y + h - 2]) - [x, y]) * k + [X, Y]
        q /= 1024
        return np.stack([q[:, 0], 1 - q[:, 1]], 1)

    skin = G.material('Face_SKIN', sheet, R.get('skin_rough', .52), relief(sheet, R.get('skin_relief', 5.), 7))

    def on(k):      # faces that lie on those pieces of the skin; the rest of the body is under clothes and is not made
        return lambda c: np.any([(c[:, 0] * 2048 > x) & (c[:, 0] * 2048 < x + w) & ((1 - c[:, 1]) * 2048 > y) & ((1 - c[:, 1]) * 2048 < y + h) for (x, y, w, h), _ in (SKIN[i] for i in k)], 0)
    L = R['look']

    def made(mat, P, N, U, F, W, moves=None):
        """a surface worked out here rather than fitted: P, N, U, F, with W its weight on every bone"""
        keep = np.argsort(-W, 1)[:, :4]
        v = np.take_along_axis(W, keep, 1)
        w8 = np.round(v / v.sum(1, keepdims=True) * 255).astype(int)
        w8[:, 0] += 255 - w8.sum(1)
        pr = {'attributes': {'POSITION': G.acc(P, 'VEC3', '<f4', True), 'NORMAL': G.acc(N, 'VEC3', '<f4'), 'TEXCOORD_0': G.acc(U, 'VEC2', '<f4'), 'JOINTS_0': G.acc(keep, 'VEC4', 'u1'), 'WEIGHTS_0': G.acc(w8, 'VEC4', 'u1')},
              'indices': G.acc(np.asarray(F).reshape(-1, 1), 'SCALAR', '<u4'), 'material': mat}
        G.j['accessors'][pr['attributes']['WEIGHTS_0']]['normalized'] = True
        if moves is not None:
            pr['targets'] = [{'POSITION': G.moved(d)} for d in moves]
        return pr

    def bone(**k):      # the same bones for every point: bone(J_Bip_C_Head=1)
        def f(n):
            w = np.zeros((n, len(NAME)))
            for b, v in k.items():
                w[:, NAME.index(b)] = v
            return w
        return f

    keep_b, v_b = weights('body')
    bp = pose(game(D['body.p']), keep_b, v_b)
    bf = D['body.lv'][D['body.tri'].reshape(-1, 3)]
    bn = smooth(bp, bf)
    buv = D['body.uv'][D['body.tri'].reshape(-1, 3)]
    ok = on((0,))(buv.mean(1)) & ~D['body.gone'][bf].any(1)
    skull = NAME.index('J_Bip_C_Head')

    def roots(mask):      # how much hair a mask of the skin picture gives each point of the head
        g = np.zeros(len(bp))
        px = np.clip((np.stack([buv[..., 0], 1 - buv[..., 1]], -1) * 2048).astype(int), 0, 2047)
        g[bf[ok].ravel()] = (np.asarray(mask, 'f4') / 255)[px[ok][..., 1], px[ok][..., 0]].ravel()
        return g

    face = [piece('body', skin, on((0, 3, 4, 5)), on_sheet, True)]
    face.append(piece('eyes', G.material('Eye_EYE', tone(load(L['eyes']['map'], 512), L['eyes']).convert('RGB'), .12), lambda c: (c[:, 0] < .86) | (c[:, 1] > .14), face=True))
    face.append(piece('brows', G.material('Brow_HAIR', tone(load(asset(L['brows']['from'])['diffuseTexture']), L['brows']), .8, cut='soft', both=True), face=True, grow=.0006))
    face.append(piece('lashes', G.material('Lash_HAIR', tone(load(asset(L['lashes']['from'])['diffuseTexture'], 256), L['lashes']), .8, cut='soft', both=True), face=True))
    face.append(piece('teeth', G.material('Mouth', load(asset(L['teeth'])['diffuseTexture'], 512).convert('RGB'), .3), face=True))
    for h in L.get('beard', []):
        g = roots(beard_mask)
        P, N, U, F, O = hair_cards.comb(bp, bn, bf[ok], g, {'style': 'beard', 'wide': .008, 'count': 1600, 'curl': .002, 'mess': .22, **h})
        seen = np.flatnonzero(~D['body.gone'] & (v_b[:, 0] > 0) & (bp[:, 1] > at[skull][1] - .1))
        root = np.array([seen[np.argmin(((bp[seen] - o) ** 2).sum(1))] for o in O])
        moves = [pose(game(D[f'body.s.{s}']), keep_b, v_b, True)[root] for s in shapes]
        face.append(made(G.material('Beard_HAIR', hair_cards.picture(h['colour'], 2, 512, 1.2), .6, cut=.35, both=True), P, N, U, F, bone(J_Bip_C_Head=1)(len(P)), moves))
        print(f'  beard: {len(F)} triangles')
    mesh('Face', face, True)

    def without(c):      # parts of a garment that are left off: boxes on its picture
        if 'without' not in c:
            return None
        return lambda m: ~np.any([(m[:, 0] > x0) & (m[:, 0] < x1) & (1 - m[:, 1] > y0) & (1 - m[:, 1] < y1) for x0, y0, x1, y1 in c['without']], 0)
    wear = []
    for key, c in L['clothes'].items():
        t = asset(c['from'])
        src = load(t['diffuseTexture'])
        raw = src.convert('RGB').resize((1024, 1024), Image.LANCZOS)
        im = tone(raw, c)
        for w in c.get('dye', []):
            im = cloth.dye(raw, im, w)
        size = c.get('size', 1024)
        bump = load(t['normalmapTexture'], size).convert('RGB') if 'normalmapTexture' in t and not c.get('dye') else relief(im, c.get('relief', 4.), 4)
        cut = None
        if c.get('holes') and src.mode == 'RGBA':
            im = im.convert('RGBA')
            im.putalpha(src.getchannel('A').resize((1024, 1024), Image.LANCZOS))
            cut = .5 if c['holes'] is True else c['holes']
        wear.append(piece(key, G.material(key.capitalize() + ('_CLOTH' if not c.get('hard') else '_THING'), im.resize((size, size), Image.LANCZOS), c.get('rough', .85), bump, cut=cut, both=True), without(c), grow=c.get('grow', 0.), move=c.get('move'), brim=c.get('brim', 0.)))
    wear.append(piece('body', skin, on((1, 2)), on_sheet))

    # ---- what no pack has: aprons, shawls, coat skirts, scarves, pencils
    def dense(key):
        k, v = weights(key)
        W = np.zeros((len(k), len(NAME)))
        np.put_along_axis(W, k, v, 1)
        p = pose(game(D[key + '.p']), k, v)
        f = D[key + '.lv'][D[key + '.tri'].reshape(-1, 3)]
        return p, smooth(p, f), W, f

    nm = lambda b: at[NAME.index('J_Bip_' + b)]
    hip, chest, neck, knee, sh = nm('C_Hips'), nm('C_UpperChest'), nm('C_Neck'), nm('L_LowerLeg'), nm('R_UpperArm')
    waist = hip[1] + (chest[1] - hip[1]) * .36
    zmid = hip[2]
    swatches = {}

    def cloth_mat(c, name):
        q = json.dumps([c.get(k) for k in ('fill', 'weave', 'stripe', 'check', 'width')])
        if q not in swatches:
            im = cloth.swatch(c)
            swatches[q] = G.material(name + '_CLOTH', im, c.get('rough', .9), relief(im, 4., 4), both=True)
        return swatches[q]

    def layer(src, c, name, sides, out, thick=.004):
        P, N, W, F = src
        r = cloth.shell(P, N, W, F, sides, out, thick)
        wear.append(made(cloth_mat(c, name), r[0], r[1], r[3], r[4], r[2]))
        print(f'  {name}: {len(r[4])} triangles')

    X = L.get('extra', {})
    if any(k in X for k in ('apron', 'coat', 'shawl', 'scarf', 'vest')):
        p, n, W, f = dense('body')
        sk = D['body.skirt']
        legs = (p[sk], W[sk])
        worn, rng = [], np.random.default_rng(1)
        for k in L['clothes']:
            if k not in ('cap', 'hat', 'glasses', 'shoes', 'boots'):
                q = dense(k)
                t = q[0][q[3]]
                worn += [q[0]] + [np.einsum('k,nkj->nj', rng.dirichlet((1, 1, 1)), t) for _ in range(6)]
        skin_f = f[(f < 13380).all(1)]
        skin_f = skin_f[(W[skin_f].sum(1)[:, NAME.index('J_Bip_C_Head')] < 1.5)]
        seen = p[np.unique(skin_f)]
        hull = (cloth.over(p, n, skin_f, worn), n, W, skin_f)
        under = np.concatenate(worn)
        under = under[np.abs(under[:, 0]) < .4]
    if 'vest' in X:      # what an open collar shows under a shirt
        c = X['vest']
        layer((p, n, W, skin_f), c, 'Vest', [lambda P: neck[1] + c.get('top', -.01) + 1.6 * (np.maximum(np.abs(P[:, 0]) - .05, 0)) - P[:, 1], lambda P: P[:, 1] - chest[1] + .1, lambda P: np.where(P[:, 1] > chest[1] + .02, .07, .034) - np.abs(P[:, 0]), lambda P: zmid + .03 - P[:, 2]], -.004, .002)
    if 'coat' in X:      # the skirts of a long coat, open in front
        c = X['coat']
        r = cloth.hang(under, W, legs, waist + c.get('from', .02), knee[1] + c.get('hem', -.1), zmid, (c.get('open', .1), 2 * np.pi - c.get('open', .1)), c.get('off', .008), cols=90, flare=.04, folds=.008)
        wear.append(made(cloth_mat(c, 'Coat'), r[0], r[1], r[3], r[4], r[2]))
    if 'apron' in X:
        c = X['apron']
        off, wrap = c.get('off', .012), c.get('wrap', 1.25)
        r = cloth.hang(under, W, legs, waist, knee[1] + c.get('hem', -.05), zmid, (-wrap, wrap), off, flare=.01, folds=.004)
        wear.append(made(cloth_mat(c, 'Apron'), r[0], r[1], r[3], r[4], r[2]))
        if c.get('bib', True):
            top, w = chest[1] + c.get('top', .03), c.get('bib_half', .115)
            layer(hull, c, 'Apron', [lambda P: P[:, 1] - waist + .01, lambda P: top - P[:, 1], lambda P: w + np.clip(waist + .08 - P[:, 1], 0, 1) * .8 - np.abs(P[:, 0]), lambda P: zmid - .02 - P[:, 2]], off + .008)
            for s in (-1, 1):      # its straps, over the shoulders and down the back
                layer(hull, c, 'Apron', [lambda P: .016 - np.abs(np.abs(P[:, 0]) - w + .006), lambda P: P[:, 0] * s, lambda P: np.where(P[:, 2] < zmid, P[:, 1] - top + .01, P[:, 1] - waist)], off + .009)
        layer(hull, c, 'Apron', [lambda P: P[:, 1] - waist + .02, lambda P: waist + .016 - P[:, 1], lambda P: .3 - np.abs(P[:, 0])], off + .003)
    if 'shawl' in X:
        c = X['shawl']
        fall = c.get('fall', .2)
        src = hull
        if c.get('closed'):      # a cape hangs from the chest and shoulder blades, it does not follow the body back in
            q = hull[0].copy()
            used = np.unique(skin_f)
            used = used[(np.abs(q[used][:, 0]) < .19) & (q[used][:, 1] > waist - .1)]
            for front in (-1, 1):
                i = used[(q[used][:, 2] - zmid) * front > 0]
                was = q[i].copy()
                for a, v in zip(i, was):
                    above = was[(np.abs(was[:, 0] - v[0]) < .035) & (was[:, 1] >= v[1]) & (was[:, 1] < sh[1] + .02), 2]
                    if len(above):
                        q[a, 2] = (above * front).max() * front + front * np.clip(sh[1] - v[1], 0, 1) * .05
            src = (q, smooth(q, skin_f), W, skin_f)
        layer(src, c, 'Shawl', [lambda P: P[:, 1] - (sh[1] - fall - .6 * np.clip(.16 - np.abs(P[:, 0]), 0, 1) * np.where(P[:, 2] < zmid, .55, 1.) + .006 * np.sin(P[:, 0] * 70)), lambda P: abs(sh[0]) + c.get('wide', .09) - np.abs(P[:, 0]), lambda P: neck[1] + (.008 if c.get('closed') else .035) - P[:, 1],
                                  lambda P: np.where((P[:, 2] < neck[2] - .03) & (not c.get('closed')), np.abs(P[:, 0]) - .03 - np.clip(P[:, 1] - chest[1] + .05, 0, 1) * .15, 1.)], c.get('off', .02), .007)
    for i, c in enumerate(X.get('scarf', [])):
        t = np.linspace(np.pi, 3 * np.pi, 41)
        y = neck[1] + .012 + i * .017
        r = .074 + .006 * i - .004 * (i % 2)
        ring = np.stack([np.sin(t) * r, y - .02 * np.cos(t) + .008 * np.sin(2 * t + i), neck[2] - .012 - np.cos(t) * (r + .012)], 1)
        P, N, U, F = cloth.tube(ring, c.get('thick', .021), 1.1)
        wear.append(made(cloth_mat(c, 'Scarf'), P, N, U * 2, F, bone(J_Bip_C_UpperChest=.55, J_Bip_C_Neck=.45)(len(P))))
        if 'end' in c:      # one end hangs down the front
            src = (under,)
            x0 = c.get('at', .05)
            near = lambda yy, xx: src[0][(np.abs(src[0][:, 0] - xx) < .05) & (np.abs(src[0][:, 1] - yy) < .05)][:, 2].min() - .012
            ys = np.linspace(y - .02, y - c['end'], 12)
            path = [[x0, yy, near(yy, x0)] for yy in ys[1:]]
            path = np.array([[x0 * .6, ys[0], neck[2] - .012 - r - .016]] + path)
            path[1:-1, 2] = (path[:-2, 2] + path[1:-1, 2] * 2 + path[2:, 2]) / 4
            P, N, U, F = cloth.tube(path, .0095, 4.2)
            wear.append(made(cloth_mat(c, 'Scarf'), P, N, U * 2, F, bone(J_Bip_C_UpperChest=.6, J_Bip_C_Chest=.4)(len(P))))
    if 'goggles' in X:      # pushed up into the hair
        c = X['goggles']
        o = (at[NAME.index('J_Adj_L_FaceEye')] + at[NAME.index('J_Adj_R_FaceEye')]) / 2 + [0, c.get('up', .088), c.get('in', -.004)]
        t = np.linspace(0, 2 * np.pi, 33)
        on_head = lambda q, n: wear.append(made(cloth_mat(q, n), P, N, U, F, bone(J_Bip_C_Head=1)(len(P))))
        band = np.stack([np.sin(t + np.pi) * .094, o[1] + .0 * t - .025 * (1 + np.cos(t)), o[2] + .1 + np.cos(t) * .108], 1)
        band[:, 1] = o[1] - .03 * (band[:, 2] - o[2]) / .2
        P, N, U, F = cloth.tube(band, .0035, 1.)
        P = P + np.array([0, 1, 0]) * ((P - np.repeat(band, 13, 0))[:, 1:2] * 2.2)
        on_head({'fill': [.16, .1, .06], 'weave': 'leather'}, 'Goggles')
        for s in (-1, 1):
            for r, thick, z, fill in ((.025, .0055, -.004, [.5, .36, .15]), (.027, .007, .008, [.17, .11, .07])):
                P, N, U, F = cloth.tube(np.stack([s * .033 + np.sin(t) * r, o[1] + np.cos(t) * r * .92, o[2] + z + .012 * np.abs(np.sin(t) * r + .0) / r * (s * np.sin(t) > 0) + np.cos(t) * r * .5], 1), thick, 1., 8)
                on_head({'fill': fill, 'weave': 'leather', 'rough': .4}, 'Goggles')
            P = np.array([[s * .033, o[1], o[2] - .004]] + [[s * .033 + np.sin(a) * .024, o[1] + np.cos(a) * .022, o[2] - .002 + np.cos(a) * .012] for a in t])
            N, U = np.tile([0., .45, -.89], (34, 1)), P[:, :2] * 2
            F = np.array([[0, i + 1, i + 2] for i in range(32)])
            on_head({'fill': [.04, .07, .06], 'rough': .08}, 'Lens')
    for c in X.get('stick', []):      # a pencil behind the ear or through a bun: from, to, measured from between the eyes
        o = (at[NAME.index('J_Adj_L_FaceEye')] + at[NAME.index('J_Adj_R_FaceEye')]) / 2
        P, N, U, F = cloth.tube(np.linspace(o + c['from'], o + c['to'], 9), np.array([.0035] * 7 + [.0022, .0004]), 1., 6)
        wear.append(made(cloth_mat({'fill': c['fill'], 'rough': .5}, 'Pencil'), P, N, U, F, bone(J_Bip_C_Head=1)(len(P))))
    mesh('Body', wear)

    for i, h in enumerate(L['hair']):
        if 'from' in h:      # a MakeHuman hair piece
            t = asset(h['from'])
            hp = [piece('hair', G.material('Hair_HAIR', tone(load(t['diffuseTexture'], 1024).convert('RGBA'), h), .55, load(t['normalmapTexture'], 1024).convert('RGB') if 'normalmapTexture' in t else None, cut=h.get('cut', .35), both=True), grow=h.get('grow', 0.))]
        else:
            g = roots(scalp)
            if 'under' in h:      # under a hat only what shows below its rim grows
                g = g * (bp[:, 1] < at[NAME.index('J_Adj_L_FaceEye')][1] + h['under'] + np.clip(bp[:, 2] - at[skull][2], 0, 1) * h.get('tilt', 0))
            P, N, U, F, O = hair_cards.comb(bp, bn, bf[ok], g, h)
            W = bone(J_Bip_C_Head=1)(len(P))
            low = np.clip((at[skull][1] - .03 - P[:, 1]) / .12, 0, .9)      # long hair lies on the shoulders
            W[:, skull] -= low
            W[:, NAME.index('J_Bip_C_UpperChest')] += low
            hp = [made(G.material('Hair_HAIR', hair_cards.picture(h['colour'], 1 + i, tips=h.get('tips')), .5, cut=h.get('cut', .4), both=True), P, N, U, F, W)]
            print(f'  hair: {len(F)} triangles')
        mesh('Hair' + str(i or ''), hp)
    out = opt.get('--out', f'{HERE}/../../godot/CircleRoom/model/folk/{who}.glb')
    G.j['buffers'] = [{'byteLength': len(G.b)}]
    G.b += b'\0' * (-len(G.b) % 4)
    G.j['buffers'] = [{'byteLength': len(G.b)}]
    sys.path.insert(0, HERE)
    from glb_io import write
    write(G.j, G.b, out)
    print(out, round(os.path.getsize(out) / 1e6, 1), 'MB; eyes at', at[NAME.index('J_Adj_L_FaceEye')].round(3), 'hips', at[0].round(3), 'foot', at[NAME.index('J_Bip_L_Foot')].round(3))


if __name__ == '__main__':
    main()
