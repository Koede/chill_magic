"""Just enough glTF reading and writing for the scripts that put scanned meshes into the game: points, normals, one UV
layer and an index; no materials (the game wears its own)."""
import json, os, subprocess
import numpy as np


def read(path):
    raw = open(path, 'rb').read()
    if raw[:4] == b'glTF':
        n = int.from_bytes(raw[12:16], 'little')
        j, b = json.loads(raw[20:20 + n]), raw[28 + n:]
    else:
        j = json.loads(raw)
        b = open(os.path.dirname(path) + '/' + j['buffers'][0]['uri'], 'rb').read()

    def acc(i):
        a = j['accessors'][i]
        v = j['bufferViews'][a['bufferView']]
        t = {5126: '<f4', 5125: '<u4', 5123: '<u2', 5121: 'u1'}[a['componentType']]
        k = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
        step = v.get('byteStride') or k * np.dtype(t).itemsize
        o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
        return np.stack([np.frombuffer(b, t, k, o + q * step) for q in range(a['count'])]) if step != k * np.dtype(t).itemsize else np.frombuffer(b, t, a['count'] * k, o).reshape(-1, k)
    return j, acc


def pack(path, arrays):
    one, b = {'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': [{'mesh': 0}], 'meshes': [], 'accessors': [], 'bufferViews': []}, bytearray()
    add(one, b, 'mesh', arrays)
    write(one, b, path)


def add(o, b, name, arrays):
    at = {}
    for key, arr, typ, tgt in zip(('POSITION', 'NORMAL', 'TEXCOORD_0', 'i'), arrays, ('VEC3', 'VEC3', 'VEC2', 'SCALAR'), (34962,) * 3 + (34963,)):
        arr = np.ascontiguousarray(arr, '<u4' if key == 'i' else '<f4')
        o['bufferViews'].append({'buffer': 0, 'byteOffset': len(b), 'byteLength': arr.nbytes, 'target': tgt})
        ac = {'bufferView': len(o['bufferViews']) - 1, 'componentType': 5125 if key == 'i' else 5126, 'count': len(arr.reshape(-1, {'VEC3': 3, 'VEC2': 2, 'SCALAR': 1}[typ])), 'type': typ}
        if key == 'POSITION':
            ac['min'], ac['max'] = arr.min(0).tolist(), arr.max(0).tolist()
        o['accessors'].append(ac)
        at[key] = len(o['accessors']) - 1
        b += arr.tobytes()
    i = at.pop('i')
    o['meshes'].append({'name': name, 'primitives': [{'attributes': at, 'indices': i}]})


def write(o, b, path):
    o['buffers'] = [{'byteLength': len(b)}]
    js = json.dumps(o, separators=(',', ':')).encode()
    js += b' ' * (-len(js) % 4)
    open(path, 'wb').write(b'glTF' + (2).to_bytes(4, 'little') + (28 + len(js) + len(b)).to_bytes(4, 'little') + len(js).to_bytes(4, 'little') + b'JSON' + js + len(b).to_bytes(4, 'little') + b'BIN\0' + bytes(b))


def blank():
    return {'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': []}], 'nodes': [], 'meshes': [], 'accessors': [], 'bufferViews': []}


def thin(arrays, keep, tmp, edges=True):
    """the same mesh with about `keep` triangles, thinned by gltfpack along its own UV seams"""
    pack(tmp + 'a.glb', arrays)
    ratio = min(1., keep / (len(arrays[3]) / 3))
    subprocess.run(['npx', '-y', 'gltfpack', '-i', tmp + 'a.glb', '-o', tmp + 'b.glb', '-si', f'{ratio:.4f}', '-noq', '-kv'] + (['-sa'] if edges else []), check=True, stdout=subprocess.DEVNULL)
    j, acc = read(tmp + 'b.glb')
    m = j['meshes'][0]['primitives'][0]
    at = m['attributes']
    return [acc(at['POSITION']).copy(), acc(at['NORMAL']), acc(at['TEXCOORD_0']), acc(m['indices'])]
