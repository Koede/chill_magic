#!/usr/bin/env python3
"""Shrink the textures inside a .glb without touching geometry, materials or UVs.

  python3 scripts/godot/slim_glb.py godot/CircleRoom/model/CircleRoom.glb [--dry]

- images larger than MAX_SIDE on their long side are scaled down (aspect kept)
- JPEGs are re-encoded at JPEG_Q (progressive, optimised); kept only if smaller
- PNGs whose alpha is fully opaque become JPEGs; PNGs with real alpha stay PNG
  (optimised, quantised-free, so edges and cut-outs look the same)
Safe to re-run: files that are already small are left alone. Rewrites the file in place.

  python3 scripts/godot/slim_glb.py godot/CircleRoom/model/LanternBath.glb --target 28 [--dry]

With --target (a size in MB) the pictures come down only as far as that size asks, instead of by the rules above:
- no picture changes size; a picture the file holds twice is stored once
- every picture gets the smallest encoding whose error stays under one limit, the same for all of them, and that limit
  is the lowest that reaches the target. The error is taken over what the room reads from the picture (colour; a normal
  map's two directions; the roughness and metal channels), in its worst 8x8 blocks rather than on average, and a faint
  picture may not lose its own faint detail either
- pictures with see-through parts, and the normal map of anything mirror-like (water, whose glints move with the least
  change), are only packed tighter, never changed
A file already at or under the target is left alone, so running it again loses nothing more. Needs numpy as well."""
import hashlib, io, json, struct, sys
from PIL import Image

MAX_SIDE, JPEG_Q = 1024, 80

def read(p):
    d = open(p, 'rb').read()
    jl, _ = struct.unpack('<II', d[12:20]); j = json.loads(d[20:20 + jl])
    bl = struct.unpack('<I', d[20 + jl:24 + jl])[0]
    return j, d[28 + jl:28 + jl + bl]

def slim(raw):
    im = Image.open(io.BytesIO(raw)); fmt = im.format
    if max(im.size) > MAX_SIDE:
        s = MAX_SIDE / max(im.size)
        im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)
    b = io.BytesIO()
    if fmt == 'JPEG':
        im.convert('RGB').save(b, 'JPEG', quality=JPEG_Q, optimize=True, progressive=True)
        mime = 'image/jpeg'
    else:
        rgba = im.convert('RGBA')
        if rgba.getchannel('A').getextrema()[0] == 255 and max(im.size) > 64:
            rgba.convert('RGB').save(b, 'JPEG', quality=JPEG_Q, optimize=True, progressive=True)
            mime = 'image/jpeg'
        else:
            im.save(b, 'PNG', optimize=True); mime = 'image/png'
    out = b.getvalue()
    return (out, mime) if len(out) < len(raw) else (raw, None)

# --- --target: only as far as a size asks

QUALITIES = (96, 94, 92, 90, 88, 86, 84, 82, 80, 77, 74, 70, 66, 62, 57, 52, 46, 40)
DETAIL = 18      # a change as big as 1/DETAIL of a picture's own variation counts as 1 step of 255
SHINY = .3       # roughness under this: the normal map is left exactly as it is

def channels(j):
    """What the room reads from each picture: {image: {'colour' and/or channel numbers, 'exact' if none may change}}."""
    reads = {}
    def mark(t, what):
        if t is not None:
            reads.setdefault(j['textures'][t['index']]['source'], set()).update(what)
    for m in j.get('materials', []):
        pbr = m.get('pbrMetallicRoughness', {})
        mark(pbr.get('baseColorTexture'), ['colour']); mark(m.get('emissiveTexture'), ['colour'])
        mark(pbr.get('metallicRoughnessTexture'), [1, 2])
        mark(m.get('normalTexture'), [0, 1]); mark(m.get('occlusionTexture'), [0])
        if pbr.get('roughnessFactor', 1) < SHINY:
            mark(m.get('normalTexture'), ['exact'])
    return reads

def error(a, b, use):
    """How far picture b is from a, in steps of 255: its 99th-percentile 8x8 block, half its worst block, or what it
    takes from the picture's own variation (see DETAIL), whichever is most."""
    import numpy as np
    a = np.asarray(a, np.float32)
    d = np.asarray(b, np.float32) - a
    parts = []
    if 'colour' in use:        # brightness counts for more than hue, as it does to the eye
        y = d @ np.array([.299, .587, .114], np.float32)
        cb = d @ np.array([-.169, -.331, .5], np.float32); cr = d @ np.array([.5, -.419, -.081], np.float32)
        parts.append(.7 * y * y + .15 * cb * cb + .15 * cr * cr)
    picked = sorted(c for c in use if c != 'colour')
    if picked:
        parts.append((d[..., picked] ** 2).mean(axis=2))
    e = np.maximum.reduce(parts)
    e = np.pad(e, ((0, -e.shape[0] % 8), (0, -e.shape[1] % 8)), mode='edge')
    blocks = np.sqrt(e.reshape(e.shape[0] // 8, 8, e.shape[1] // 8, 8).mean(axis=(1, 3)))
    read_ = [0, 1, 2] if 'colour' in use else picked
    own = np.sqrt(a[..., read_].reshape(-1, len(read_)).var(axis=0).mean())
    lost = np.sqrt((d[..., read_] ** 2).mean()) / max(own, .05)
    return float(max(np.percentile(blocks, 99), blocks.max() / 2, DETAIL * lost))

def encodings(raw, use):
    """Every way of writing this picture worth weighing: [(error, bytes, mime type)], the untouched one first."""
    im = Image.open(io.BytesIO(raw)); im.load(); jpeg = im.format == 'JPEG'
    mime = 'image/jpeg' if jpeg else 'image/png'
    found = [(0.0, raw, mime)]
    def save(pic, kind, **how):
        b = io.BytesIO(); pic.save(b, kind, **how); return b.getvalue()
    if not jpeg:
        rgba = im.convert('RGBA')
        solid = rgba.getchannel('A').getextrema()[0] == 255
        found.append((0.0, save(rgba.convert('RGB') if solid else rgba, 'PNG', optimize=True), mime))
        if not solid or max(im.size) <= 64:
            return found
    if 'exact' in use:
        return found
    rgb = im.convert('RGB')
    tries = [save(im, 'JPEG', quality='keep', optimize=True, progressive=True)] if jpeg else []
    tries += [save(rgb, 'JPEG', quality=q, subsampling=c, optimize=True, progressive=True) for q in QUALITIES for c in (0, 2)]
    for out in tries:
        if len(out) < len(raw):
            found.append((error(rgb, Image.open(io.BytesIO(out)).convert('RGB'), use), out, 'image/jpeg'))
    return found

def to_target(j, blob, rest, target):
    """New bytes for every picture, as {bufferView: bytes}. rest is what the file weighs without its pictures."""
    reads = channels(j)
    pictures = {}          # one entry for each different picture, however often the file holds it
    for n, i in enumerate(j['images']):
        bv = j['bufferViews'][i['bufferView']]; o = bv.get('byteOffset', 0)
        raw = blob[o:o + bv['byteLength']]
        e = pictures.setdefault(hashlib.sha1(raw).digest(), {'raw': raw, 'use': set(), 'images': []})
        e['use'] |= reads.get(n, {'colour'}); e['images'].append(i)
    for e in pictures.values():
        e['ways'] = encodings(e['raw'], e['use'])
    def pick(limit):
        return [min((w for w in e['ways'] if w[0] <= limit), key=lambda w: len(w[1])) for e in pictures.values()]
    def weigh(limit):
        return rest + sum(len(w[1]) + 3 for w in pick(limit))
    lo, hi = 0.0, 64.0
    if weigh(hi) > target:
        print('the target cannot be reached without shrinking pictures: this is the smallest the ladder gives')
    for _ in range(30):
        mid = (lo + hi) / 2
        lo, hi = (lo, mid) if weigh(mid) <= target else (mid, hi)
    new, lossy = {}, 0
    for e, w in zip(pictures.values(), pick(hi)):
        lossy += w[0] > 0
        for i in e['images']:
            new[i['bufferView']] = w[1]; i['mimeType'] = w[2]
    print(f'{len(j["images"])} pictures, {len(pictures)} different; {lossy} re-encoded with some loss, '
          f'under a common error limit of {hi:.2f} of 255')
    return new

def main():
    p = sys.argv[1]; dry = '--dry' in sys.argv
    target = float(sys.argv[sys.argv.index('--target') + 1]) * 1e6 if '--target' in sys.argv else 0
    j, blob = read(p); bvs = j['bufferViews']
    old = len(open(p, 'rb').read())
    if target:
        if old <= target:
            print(f'{p}: {old/1e6:.1f} MB, already within {target/1e6:g} MB: left alone')
            return
        new = to_target(j, blob, old - sum(bvs[i['bufferView']]['byteLength'] for i in j['images']), target)
    else:
        new = {}
        for i in j['images']:
            bv = bvs[i['bufferView']]; o = bv.get('byteOffset', 0)
            out, mime = slim(blob[o:o + bv['byteLength']])
            new[i['bufferView']] = out
            if mime: i['mimeType'] = mime
    # rebuild the binary chunk, 4-byte aligned, keeping every other bufferView as it was
    chunks, placed = bytearray(), {}
    for k, bv in enumerate(bvs):
        o = bv.get('byteOffset', 0)
        data = new.get(k, blob[o:o + bv['byteLength']])
        if target and k in new and data in placed:      # a repeat points at the first copy
            bv['byteOffset'], bv['byteLength'] = placed[data], len(data)
            continue
        chunks += b'\0' * (-len(chunks) % 4)
        if k in new:
            placed[data] = len(chunks)
        bv['byteOffset'] = len(chunks); bv['byteLength'] = len(data); chunks += data
    chunks += b'\0' * (-len(chunks) % 4)
    j['buffers'][0]['byteLength'] = len(chunks)
    js = json.dumps(j, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
    total = 12 + 8 + len(js) + 8 + len(chunks)
    out = struct.pack('<4sII', b'glTF', 2, total) + struct.pack('<II', len(js), 0x4E4F534A) + js \
        + struct.pack('<II', len(chunks), 0x004E4942) + bytes(chunks)
    print(f'{p}: {old/1e6:.1f} MB -> {len(out)/1e6:.1f} MB' + (' (dry run)' if dry else ''))
    if not dry: open(p, 'wb').write(out)

main()
