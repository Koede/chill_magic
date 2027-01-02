"""Scanned furniture for the castle (Poly Haven, CC0), fitted to the seats the rooms were laid out with: model/furniture/
  chairs.glb                  hall_chair (carved, tall back), oak_chair (planked back); seat middle on the origin, back to -z, feet at y 0
  hall_chair / oak_chair .jpg, _nor.jpg, _arm.jpg     their colour, normal and occlusion-roughness-metal maps
Worn by scripts/real_furniture.gd. Run: python3 scripts/godot/make_furniture.py [cache folder]     (needs numpy, pillow and npx)
"""
import json, os, sys, urllib.request
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb_io import add, blank, read, thin, write

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../godot/CircleRoom/model/furniture/')
SRC = (sys.argv[1] if len(sys.argv) > 1 else '/tmp/furniture_src').rstrip('/') + '/'

# scan, name here, triangles kept, quarter turns that bring its back to -z, the scan's seat height, ours, width scale, height scale above the seat
CHAIRS = [('WoodenChair_01', 'hall_chair', 3000, 0, .63, .49, .68, .54),
          ('painted_wooden_chair_02', 'oak_chair', 1246, 1, .56, .50, .76, .74)]


def get(url, path):
    if not os.path.exists(path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        data = urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'asset-fetch'}), timeout=120).read()
        open(path, 'wb').write(data)


def fetch(asset):
    """a Poly Haven model with its 1k pictures, into the cache"""
    get('https://api.polyhaven.com/files/' + asset, SRC + asset + '.json')
    g = json.load(open(SRC + asset + '.json'))['gltf']['1k']['gltf']
    get(g['url'], f'{SRC}{asset}/{asset}.gltf')
    for k, v in g['include'].items():
        get(v['url'], f'{SRC}{asset}/{k}')


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 1e-9)


def chairs():
    out, buf = blank(), bytearray()
    for src, name, keep, turns, seat, ours, wide, above in CHAIRS:
        fetch(src)
        j, acc = read(f'{SRC}{src}/{src}.gltf')
        m = j['meshes'][0]['primitives'][0]
        at = m['attributes']
        a = [acc(at['POSITION']).copy(), acc(at['NORMAL']).copy(), acc(at['TEXCOORD_0']), acc(m['indices'])]
        if keep < len(a[3]) / 3:
            a = thin(a, keep, SRC + name)
        for _ in range(turns):      # the back from -x round to -z
            for k in (0, 1):
                a[k] = np.stack([-a[k][:, 2], a[k][:, 1], a[k][:, 0]], 1)
        p, n = a[0], a[1]
        low = p[:, 1] < seat * .8
        mid = (p[low].min(0) + p[low].max(0)) / 2      # between the feet
        up = np.where(p[:, 1] < seat, ours / seat, above)
        y = np.where(p[:, 1] < seat, p[:, 1] * ours / seat, ours + (p[:, 1] - seat) * above)
        a[0] = np.stack([(p[:, 0] - mid[0]) * wide, y, (p[:, 2] - mid[2]) * wide], 1)
        a[1] = unit(np.stack([n[:, 0] / wide, n[:, 1] / up, n[:, 2] / wide], 1))
        add(out, buf, name, a)
        out['nodes'].append({'name': name, 'mesh': len(out['meshes']) - 1})
        out['scenes'][0]['nodes'].append(len(out['nodes']) - 1)
        print(name, len(a[3]) // 3, 'triangles', a[0].min(0).round(2), a[0].max(0).round(2))
        for k, o in (('diff', ''), ('nor_gl', '_nor'), ('arm', '_arm')):
            pic = Image.open(f'{SRC}{src}/textures/{src}_{k}_1k.jpg').convert('RGB')
            if name == 'oak_chair' and k == 'diff':      # its blue paint off, old oak instead: the same wear and grain, in a ramp of browns
                g = np.asarray(pic.convert('L')).astype(float)
                lo, hi = np.percentile(g, (2, 98))
                t = ((g - lo) / (hi - lo)).clip(0, 1)[..., None]
                pic = Image.fromarray(((1 - t) * np.array([38, 23, 14]) + t * np.array([128, 90, 60])).astype('uint8'))
            pic.save(OUT + name + o + '.jpg', quality=86)
    write(out, buf, OUT + 'chairs.glb')


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    chairs()
