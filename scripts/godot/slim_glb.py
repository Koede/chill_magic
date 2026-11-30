#!/usr/bin/env python3
"""Shrink the textures inside a .glb without touching geometry, materials or UVs.

  python3 scripts/godot/slim_glb.py godot/CircleRoom/model/CircleRoom.glb [--dry]

- images larger than MAX_SIDE on their long side are scaled down (aspect kept)
- JPEGs are re-encoded at JPEG_Q (progressive, optimised); kept only if smaller
- PNGs whose alpha is fully opaque become JPEGs; PNGs with real alpha stay PNG
  (optimised, quantised-free, so edges and cut-outs look the same)
Safe to re-run: files that are already small are left alone. Rewrites the file in place."""
import io, json, struct, sys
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

def main():
    p = sys.argv[1]; dry = '--dry' in sys.argv
    j, blob = read(p); bvs = j['bufferViews']
    img_bv = {i['bufferView'] for i in j['images']}
    new = {}
    for i in j['images']:
        bv = bvs[i['bufferView']]; o = bv.get('byteOffset', 0)
        out, mime = slim(blob[o:o + bv['byteLength']])
        new[i['bufferView']] = out
        if mime: i['mimeType'] = mime
    # rebuild the binary chunk, 4-byte aligned, keeping every other bufferView as it was
    chunks, pos = bytearray(), 0
    for k, bv in enumerate(bvs):
        o = bv.get('byteOffset', 0)
        data = new.get(k, blob[o:o + bv['byteLength']])
        chunks += b'\0' * (-len(chunks) % 4)
        bv['byteOffset'] = len(chunks); bv['byteLength'] = len(data); chunks += data
    chunks += b'\0' * (-len(chunks) % 4)
    j['buffers'][0]['byteLength'] = len(chunks)
    js = json.dumps(j, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
    total = 12 + 8 + len(js) + 8 + len(chunks)
    out = struct.pack('<4sII', b'glTF', 2, total) + struct.pack('<II', len(js), 0x4E4F534A) + js \
        + struct.pack('<II', len(chunks), 0x004E4942) + bytes(chunks)
    old = len(open(p, 'rb').read())
    print(f'{p}: {old/1e6:.1f} MB -> {len(out)/1e6:.1f} MB' + (' (dry run)' if dry else ''))
    if not dry: open(p, 'wb').write(out)

main()
