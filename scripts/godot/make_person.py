"""Makes a photoreal person for the game from a recipe (scripts/godot/people/<id>.json): model/folk/<id>.glb with the VRoid bone
and face-shape names, so everything that moves the other residents (body_motion.gd) moves them too.

Bodies, photographed skins, hair and clothes: the MakeHuman asset packs, CC0. person_fit.py fits them (it says what it needs).
Here they are put into a T-pose, packed into small pictures, given pores, wrinkles and weave, and written out.

Run: python3 scripts/godot/make_person.py <id> [--assets DIR] [--out FILE]"""
import io, json, os, subprocess, sys
import numpy as np
from PIL import Image, ImageFilter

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
    recipe = f'{HERE}/people/{who}.json'
    R = json.load(open(recipe))
    A = opt.get('--assets', '/tmp/mp/sys')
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

    def piece(key, mat, pick=None, uv=lambda u: u, face=False, grow=0.):
        """one surface: faces chosen, hidden ones left out, a point for every corner that needs its own UV"""
        lv, tri = D[key + '.lv'], D[key + '.tri'].reshape(-1, 3)
        f = lv[tri]
        ok = ~D[key + '.gone'][f].any(1)
        if pick is not None:
            ok &= pick(D[key + '.uv'][tri].mean(1))
        keep, v = weights(key)
        p = pose(game(D[key + '.p']), keep, v)
        n = smooth(p, f[ok] if key != 'body' else f)
        p = p + n * grow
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

    big = load(R['skin']).convert('RGB')
    # where the photograph shows hair growing on the head: darker than skin, over an area. It is taken down to the hair's own colour
    g = np.asarray(big.convert('L').filter(ImageFilter.GaussianBlur(14)), 'f4')
    yy, xx = np.mgrid[:2048, :2048]
    m = np.clip((R.get('scalp', [178, 120])[0] - g) / (R.get('scalp', [178, 120])[0] - R.get('scalp', [178, 120])[1]), 0, 1) * np.clip((1690 - xx) / 60, 0, 1) * (xx > 1290) * np.clip(1 - ((np.abs(yy - 1060) < 205) & (xx > 1560)), 0, 1)
    scalp = Image.fromarray((m * 255).astype('u1')).filter(ImageFilter.GaussianBlur(6))
    if 'colour' in R['look']['hair']:
        under = np.asarray(big, 'f4')
        flat = np.array(R['look']['hair']['colour'], 'f4') * 150 + np.array([40, 26, 20])
        k = (np.asarray(scalp, 'f4') / 255 * .8)[..., None]
        big = Image.fromarray((under * (1 - k) + (flat + (under - g[..., None]) * .25) * k).clip(0, 255).astype('u1'))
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
        if (q < 0).any():
            print('  skin off the sheet:', (q[:, 0] < 0).sum(), px[q[:, 0] < 0][:3])
            q[q < 0] = 1000
        q /= 1024
        return np.stack([q[:, 0], 1 - q[:, 1]], 1)

    skin = G.material('Face_SKIN', sheet, R.get('skin_rough', .52), relief(sheet, R.get('skin_relief', 5.), 7))

    def on(k):      # faces that lie on those pieces of the skin; the rest of the body is under clothes and is not made
        return lambda c: np.any([(c[:, 0] * 2048 > x) & (c[:, 0] * 2048 < x + w) & ((1 - c[:, 1]) * 2048 > y) & ((1 - c[:, 1]) * 2048 < y + h) for (x, y, w, h), _ in (SKIN[i] for i in k)], 0)
    L = R['look']
    face = [piece('body', skin, on((0, 3, 4, 5)), on_sheet, True)]
    face.append(piece('eyes', G.material('Eye_EYE', tone(load(L['eyes']['map'], 512), L['eyes']).convert('RGB'), .12), lambda c: (c[:, 0] < .86) | (c[:, 1] > .14), face=True))
    face.append(piece('brows', G.material('Brow_HAIR', tone(load(L['brows']['map']), L['brows']), .8, cut='soft', both=True), face=True, grow=.0006))
    face.append(piece('lashes', G.material('Lash_HAIR', tone(load(L['lashes']['map'], 256), L['lashes']), .8, cut='soft', both=True), face=True))
    mouth = G.material('Mouth', load(L['teeth']['map'], 512).convert('RGB'), .3)
    face.append(piece('teeth', mouth, face=True))
    mesh('Face', face, True)
    wear = []
    for key, c in L['clothes'].items():
        raw = load(c['map']).convert('RGB').resize((1024, 1024), Image.LANCZOS)
        im = tone(raw, c)
        if 'tweed' in c:      # the dark cloth is woven again as herringbone tweed; shirt, tie and buttons stay as photographed
            l = np.asarray(raw.convert('L').filter(ImageFilter.GaussianBlur(1)), 'f4') / 255
            y, x = np.mgrid[:1024, :1024]
            rng = np.random.default_rng(5)
            rib = np.where(x // 5 % 2, x + y, x - y) % 4 < 2
            wool = Image.fromarray(rng.integers(0, 255, (1024, 1024)).astype('u1')).filter(ImageFilter.GaussianBlur(.7))
            v = c.get('plain', .9) + .18 * rib + (np.asarray(wool, 'f4') - 127) / 127 * .5
            shade = np.clip((l / c.get('of', .16)), .25, 1.5) ** .8
            cloth = np.array(c['tweed'], 'f4') * (v * shade)[..., None] + (rng.random((1024, 1024, 1)) > .985) * np.array([.2, .12, .04])
            k = np.clip((.36 - l) / .08, 0, 1)[..., None]
            for x0, y0, x1, y1 in c.get('keep', []):
                k[y0:y1, x0:x1] = 0
            im = Image.fromarray(((np.asarray(im, 'f4') / 255 * (1 - k) + np.clip(cloth, 0, 1) * k) * 255).astype('u1'))
        bump = load(c['bump'], 1024).convert('RGB') if 'bump' in c else relief(im, c.get('relief', 6.), 4)
        wear.append(piece(key, G.material(key.capitalize() + '_CLOTH', im, c.get('rough', .85), bump, both=True)))
    wear.append(piece('body', skin, on((1, 2)), on_sheet))
    mesh('Body', wear)
    h = L['hair']
    if 'map' in h:      # a MakeHuman hair piece
        mesh('Hair', [piece('hair', G.material('Hair_HAIR', tone(load(h['map'], 1024), h), .55, load(h['bump'], 1024).convert('RGB') if 'bump' in h else None, cut=h.get('cut', .35), both=True))])
    else:
        import hair_cards
        keep, v = weights('body')
        p = pose(game(D['body.p']), keep, v)
        f = D['body.lv'][D['body.tri'].reshape(-1, 3)]
        c = D['body.uv'][D['body.tri'].reshape(-1, 3)]
        ok = on((0,))(c.mean(1)) & ~D['body.gone'][f].any(1)
        grows = np.zeros(len(p))
        px = np.clip((np.stack([c[..., 0], 1 - c[..., 1]], -1) * 2048).astype(int), 0, 2047)
        grows[f[ok].ravel()] = (np.asarray(scalp, 'f4') / 255)[px[ok][..., 1], px[ok][..., 0]].ravel()
        P, N, U, F = hair_cards.comb(p, smooth(p, f), f[ok], grows, h)
        im = hair_cards.picture(h['colour'])
        one = np.tile(np.array([[NAME.index('J_Bip_C_Head'), 0, 0, 0]]), (len(P), 1))
        w = np.tile(np.array([[255, 0, 0, 0]]), (len(P), 1))
        pr = {'attributes': {'POSITION': G.acc(P, 'VEC3', '<f4', True), 'NORMAL': G.acc(N, 'VEC3', '<f4'), 'TEXCOORD_0': G.acc(U, 'VEC2', '<f4'), 'JOINTS_0': G.acc(one, 'VEC4', 'u1'), 'WEIGHTS_0': G.acc(w, 'VEC4', 'u1')},
              'indices': G.acc(F.reshape(-1, 1), 'SCALAR', '<u4'), 'material': G.material('Hair_HAIR', im, .5, cut=h.get('cut', .4), both=True)}
        G.j['accessors'][pr['attributes']['WEIGHTS_0']]['normalized'] = True
        mesh('Hair', [pr])
        print(f'  hair: {len(F)} triangles')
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
