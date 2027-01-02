"""Turns round the faces that were wound inside out. A renderer draws only the front of a face, and which side is the front
is the order of its three corners: round things from make_maze_rooms.py (columns, basins, lamp cups), and pieces mirrored
before they were exported, had that order backwards while their normals were right, so you looked through their near side
at the inside of the far one. Every face whose normals say one thing and whose corners say the other is turned, in place:
same file size, same names. Only where the normals, taken together, do look outward; meshopt-packed meshes are left alone.
Safe to run again.

Run: python3 scripts/godot/fix_winding.py [--dry] file.glb ..."""
import json, sys
import numpy as np

T = {5120: 'i1', 5121: 'u1', 5122: '<i2', 5123: '<u2', 5125: '<u4', 5126: '<f4'}


def fix(path, dry):
    raw = bytearray(open(path, 'rb').read())
    n = int.from_bytes(raw[12:16], 'little')
    j = json.loads(raw[20:20 + n])
    base = 28 + n

    def view(i, k):
        a = j['accessors'][i]
        v = j['bufferViews'][a['bufferView']]
        if 'extensions' in v or 'sparse' in a or v.get('buffer', 0) != 0:
            return None
        t = np.dtype(T[a['componentType']])
        return np.ndarray((a['count'], k), t, raw, base + v.get('byteOffset', 0) + a.get('byteOffset', 0), (v.get('byteStride') or k * t.itemsize, t.itemsize))

    done, turned, things = set(), 0, 0
    for m in j.get('meshes', []):
        for p in m['primitives']:
            at = p['attributes']
            need = [at['POSITION'], at.get('NORMAL', -1), p.get('indices', -1)]
            if p.get('mode', 4) != 4 or -1 in need or p['indices'] in done or any('bufferView' not in j['accessors'][i] for i in need):
                continue
            P, N, I = view(need[0], 3), view(need[1], 3), view(need[2], 1)
            if P is None or N is None or I is None or I.strides[0] != I.itemsize:
                continue
            done.add(p['indices'])
            I = np.ndarray((len(I) // 3, 3), I.dtype, I)
            q, n = P.astype(np.float64), N.astype(np.float64)
            f = np.cross(q[I[:, 1]] - q[I[:, 0]], q[I[:, 2]] - q[I[:, 0]])
            bad = (np.einsum('ij,ij->i', f, n[I].sum(1)) < 0) & (np.linalg.norm(f, axis=1) > 1e-14)
            used = np.unique(I)
            if bad.any() and ((q[used] - q[used].mean(0)) * n[used]).sum() > 0:
                I[bad] = I[bad][:, [0, 2, 1]]
                turned += int(bad.sum())
                things += 1
    if turned:
        print(f'{path}: {turned} faces turned on {things} pieces')
        if not dry:
            open(path, 'wb').write(raw)
    return turned


if __name__ == '__main__':
    for f in sys.argv[1:]:
        if f != '--dry':
            fix(f, '--dry' in sys.argv)
