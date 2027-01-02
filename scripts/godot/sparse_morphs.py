"""Stores a glb's face shapes (morph targets) by the points they move, not by every point of the head. Nothing is lost: a
smile moves three hundred points of four thousand, and the rest were written out as zeros. A resident from VRoid comes
down by about 5 MB. Files already stored so are left alone.

Run: python3 scripts/godot/sparse_morphs.py [--dry] file.glb ..."""
import json, os, sys
import numpy as np


def slim(path, dry):
    raw = open(path, 'rb').read()
    n = int.from_bytes(raw[12:16], 'little')
    j, data = json.loads(raw[20:20 + n]), raw[28 + n:]
    acc, views = j['accessors'], j['bufferViews']
    morphs = sorted({a for m in j.get('meshes', []) for p in m['primitives'] for t in p.get('targets', []) for a in t.values()})
    used_by = {}
    for i, a in enumerate(acc):
        if 'bufferView' in a:
            used_by.setdefault(a['bufferView'], set()).add(i)
    new = []      # [accessor, the points it moves, by how much]
    for i in morphs:
        a = acc[i]
        if 'sparse' in a or 'bufferView' not in a or a['componentType'] != 5126 or a['type'] != 'VEC3':
            continue
        v = views[a['bufferView']]
        step = v.get('byteStride', 12)
        o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
        x = np.ndarray((a['count'], 3), '<f4', data, o, (step, 4))
        k = np.flatnonzero((x != 0).any(1)).astype('<u4')
        if len(k) == 0:
            k = np.zeros(1, '<u4')      # (an empty list trips some readers)
        if len(k) * 16 < a['count'] * 12 * .8:
            new.append((i, k, x[k].copy()))
    if not new:
        return
    gone = {i for i, _, _ in new}
    drop = {v for v, who in used_by.items() if who <= gone}
    for x in j.get('images', []):
        drop.discard(x.get('bufferView'))
    out, kept, at = bytearray(), [], {}

    def add(b, old):
        out.extend(b'\0' * (-len(out) % 4))
        kept.append({**old, 'byteOffset': len(out), 'byteLength': len(b)})
        out.extend(b)
        return len(kept) - 1
    for i, v in enumerate(views):
        if i not in drop:
            o = v.get('byteOffset', 0)
            at[i] = add(data[o:o + v['byteLength']], v)
    for a in acc:
        if 'bufferView' in a and a['bufferView'] in at:
            a['bufferView'] = at[a['bufferView']]
        for s in (a['sparse']['indices'], a['sparse']['values']) if 'sparse' in a else ():
            s['bufferView'] = at[s['bufferView']]
    for x in j.get('images', []):
        if 'bufferView' in x:
            x['bufferView'] = at[x['bufferView']]
    for i, k, d in new:
        acc[i].pop('bufferView'), acc[i].pop('byteOffset', None)
        acc[i]['sparse'] = {'count': len(k), 'indices': {'bufferView': add(k.tobytes(), {'buffer': 0}), 'componentType': 5125}, 'values': {'bufferView': add(d.astype('<f4').tobytes(), {'buffer': 0})}}
    j['bufferViews'] = kept
    out.extend(b'\0' * (-len(out) % 4))
    j['buffers'] = [{'byteLength': len(out)}]
    js = json.dumps(j, separators=(',', ':'), ensure_ascii=False).encode()
    js += b' ' * (-len(js) % 4)
    whole = b'glTF' + (2).to_bytes(4, 'little') + (28 + len(js) + len(out)).to_bytes(4, 'little') + len(js).to_bytes(4, 'little') + b'JSON' + js + len(out).to_bytes(4, 'little') + b'BIN\0' + bytes(out)
    print(f'{os.path.basename(path)}: {len(raw) / 1e6:.1f} -> {len(whole) / 1e6:.1f} MB, {len(new)} shapes')
    if not dry:
        open(path, 'wb').write(whole)


if __name__ == '__main__':
    for f in sys.argv[1:]:
        if f != '--dry':
            slim(f, '--dry' in sys.argv)
