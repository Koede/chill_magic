#!/usr/bin/env python3
"""Lossless: store each morph target's dense POSITION/NORMAL deltas as glTF sparse accessors (only the vertices that move)."""
import json, struct, sys
import numpy as np
def run(path):
    b = open(path, 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20+n])
    off = 20 + n; bl = struct.unpack('<I', b[off:off+4])[0]; bin_ = b[off+8:off+8+bl]
    bvs, acc = j['bufferViews'], j['accessors']
    new = []   # (bytes) appended views
    done = set()
    for m in j['meshes']:
        for p in m['primitives']:
            for t in p.get('targets', []):
                for k, ai in t.items():
                    if ai in done: continue
                    a = acc[ai]
                    if 'sparse' in a or 'bufferView' not in a or a['type'] != 'VEC3' or a['componentType'] != 5126: continue
                    v = bvs[a['bufferView']]; st = v.get('byteStride', 12)
                    o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
                    arr = np.ndarray((a['count'], 3), '<f4', bin_, o, (st, 4)).copy()
                    nz = np.nonzero(np.any(arr != 0, axis=1))[0].astype('<u4')
                    if nz.size * 16 >= a['count'] * 12: continue
                    vals = arr[nz].astype('<f4')
                    iv = len(bvs) + len(new); new.append(nz.tobytes())
                    vv = len(bvs) + len(new); new.append(vals.tobytes())
                    del a['bufferView']; a.pop('byteOffset', None)
                    a['sparse'] = {'count': int(nz.size), 'indices': {'bufferView': iv, 'componentType': 5125}, 'values': {'bufferView': vv}}
                    done.add(ai)
    for x in new: bvs.append({'buffer': 0, 'byteLength': len(x), 'byteOffset': 0, '_data': x})
    # repack
    used = set()
    for a in acc:
        if 'bufferView' in a: used.add(a['bufferView'])
        if 'sparse' in a: used.add(a['sparse']['indices']['bufferView']); used.add(a['sparse']['values']['bufferView'])
    for i in j.get('images', []):
        if 'bufferView' in i: used.add(i['bufferView'])
    remap = {}; out = bytearray(); nb = []
    for i, v in enumerate(bvs):
        if i not in used: continue
        data = v.pop('_data', None)
        if data is None: data = bin_[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']]
        while len(out) % 4: out.append(0)
        v['byteOffset'] = len(out); out += data; remap[i] = len(nb); nb.append(v)
    for a in acc:
        if 'bufferView' in a: a['bufferView'] = remap[a['bufferView']]
        if 'sparse' in a:
            a['sparse']['indices']['bufferView'] = remap[a['sparse']['indices']['bufferView']]
            a['sparse']['values']['bufferView'] = remap[a['sparse']['values']['bufferView']]
    for i in j.get('images', []):
        if 'bufferView' in i: i['bufferView'] = remap[i['bufferView']]
    for x in j.get('bufferViews', []): pass
    j['bufferViews'] = nb
    while len(out) % 4: out.append(0)
    j['buffers'][0]['byteLength'] = len(out)
    js = json.dumps(j, separators=(',', ':')).encode()
    while len(js) % 4: js += b' '
    res = struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(out)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(out), 0x004E4942) + bytes(out)
    open(path, 'wb').write(res)
    return len(b), len(res)
for p in sys.argv[1:]:
    print(p, run(p))
